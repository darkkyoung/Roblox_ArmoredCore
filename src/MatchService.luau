-- Cross-server lifecycle. The combat hub never receives input from a public lobby.
local Service={}
function Service.new(e,Q,hub,loadout)
    local queue=Q.new(e.map,e.rooms,e.guid,e.now)
    local users,waiting,active={},{},{}
    local arena=e.arena
    local launched,closing,deadline=false,false,nil
    local function send(p,...)
        if users[p] then e.send(p,...) end
    end
    local function status(p,code,canCancel,world)
        send(p,'route',0,code,canCancel==true,world==true)
    end
    local function clearTicket(p,t)
        if waiting[p]==t then waiting[p]=nil end
        task.spawn(function() pcall(queue.cancel,queue,t) end)
    end
    local function failRoom(id)
        pcall(function()
            e.rooms:UpdateAsync(id,function(r)
                if not r then return nil end
                r.failed=true;return r
            end,90)
        end)
    end
    local function travel(p,id,data)
        local u=users[p]
        if not u or u.travel then return end
        local trip={id=id,data=data or {},tries=0}
        u.travel=trip
        status(p,id and 'depart' or (trip.data.reason=='ping' and 'badPing' or 'returning'))
        local attempt
        local function failed(nonce)
            if users[p]~=u or u.travel~=trip or trip.nonce~=nonce then return end
            trip.nonce=nil
            if trip.tries<3 then
                status(p,'retry')
                task.delay(2*trip.tries,attempt)
            else
                u.travel=nil
                if id then
                    task.spawn(failRoom,id)
                    send(p,'back',0,'transport')
                else
                    u.retry=trip.data
                    status(p,'stranded')
                end
            end
        end
        trip.failed=failed
        attempt=function()
            if users[p]~=u or u.travel~=trip then return end
            trip.tries+=1
            local nonce=e.guid()
            trip.nonce=nonce
            local payload=table.clone(trip.data);payload.nonce=nonce
            local ok,why=pcall(e.teleport,p,id,payload)
            if not ok then warn('MECHFIGHT teleport',why);failed(nonce)
            else task.delay(24,function()failed(nonce)end) end
        end
        task.spawn(attempt)
    end
    local function home(p,reason,requeue,garage)
        local u=users[p]
        if not u or u.travel or u.leaving then return end
        u.leaving=true
        local t=active[p]
        active[p]=nil
        local data={reason=reason,garage=garage==true}
        if t then
            data.kit=t.kit;data.slots=t.slots;data.bot=t.bot
            if requeue and not t.retried then data.requeue=true;data.avoid=t.other end
        end
        travel(p,nil,data)
    end
    local function abort(reason)
        if closing or launched then return end
        closing=true
        for p in active do home(p,reason,true) end
    end
    local function cleanSlots(slots)
        local result={}
        if type(slots)=='table' then
            for i=1,4 do
                local kit=loadout(slots[i])
                result[i]=kit or false
            end
        end
        return result
    end
    local function bot(v)
        return type(v)=='number' and v>=1 and v<=4 and v%1==0 and v or 2
    end
    local function init(p,u)
        if arena then
            status(p,'admit')
            local ok,r=pcall(function()
                return e.rooms:UpdateAsync(arena,function(m)
                    if not m or m.failed or (m.job and m.job~=e.job) or e.now()-m.created>110 then return nil end
                    if m.left.uid~=p.UserId and m.right.uid~=p.UserId then return nil end
                    m.job=e.job;return m
                end,150)
            end)
            if users[p]~=u then return end
            if not ok or not r or r.job~=e.job then home(p,'missing');return end
            local a,b=r.left,r.right
            if a.uid~=p.UserId then a,b=b,a end
            if a.uid~=p.UserId then home(p,'missing');return end
            local t=table.clone(a)
            t.other=b.uid;t.samples={};active[p]=t
            if closing or launched then home(p,'missing',true);return end
            deadline=deadline or e.now()+65
            send(p,'restore',0,{kit=t.kit,slots=t.slots,bot=t.bot,arena=true})
        else
            local ok,data=pcall(e.arrival,p)
            if users[p]~=u then return end
            if not ok or type(data)~='table' then data={} end
            -- Return payload is only a convenience. Validate it like a fresh selection.
            local kit=loadout(data.kit)
            u.boot=true
            if kit and data.requeue==true then
                u.resume=true;u.avoid=type(data.avoid)=='number' and data.avoid or nil
            end
            send(p,'restore',0,{kit=kit,slots=cleanSlots(data.slots),bot=bot(data.bot),
                reason=type(data.reason)=='string' and data.reason or nil,garage=data.garage==true,
                requeue=u.resume==true})
        end
    end
    local function search(p,u,data)
        if not u.boot or waiting[p] or u.travel then return end
        local kit=type(data)=='table' and loadout(data.kit)
        if not kit then send(p,'back',0,'invalid');return end
        local now=e.now()
        if u.nextJoin and now<u.nextJoin then send(p,'back',0,'cooldown');return end
        u.nextJoin=now+3
        local t={uid=p.UserId,job=e.job,kit=kit,slots=cleanSlots(data.slots),bot=bot(data.bot),
            at=now,token=e.guid(),retried=u.resume==true,avoid=u.avoid,untilAt=now+30}
        u.resume=nil;u.avoid=nil
        waiting[p]=t
        status(p,'region',true)
        local ok,code=pcall(e.country,p)
        if waiting[p]~=t then return end
        t.region=Q.region(ok and code or nil)
        local added,result=pcall(queue.add,queue,t)
        if waiting[p]~=t then clearTicket(p,t);return end
        if not added or not result then
            clearTicket(p,t);send(p,'back',0,added and 'duplicate' or 'unavailable');return
        end
        local refresh=e.now()+12
        local errors=0
        while waiting[p]==t do
            local age=e.now()-now
            if age>=Q.timeout then clearTicket(p,t);send(p,'back',0,'timeout');return end
            local renew=e.now()>=refresh
            local good,phase,value=pcall(queue.poll,queue,t,renew)
            if waiting[p]~=t then return end
            if good then
                errors=0
                if renew then refresh=e.now()+12 end
                if phase=='lost' then clearTicket(p,t);send(p,'back',0,'expired');return end
                if phase=='travel' then
                    clearTicket(p,t)
                    travel(p,value)
                    return
                end
                if phase=='locking' then status(p,'pair')
                elseif value then status(p,'world',true)
                elseif t.region=='unknown' then status(p,'unknown',true,age>=Q.worldAfter)
                else status(p,age>=Q.nearAfter and 'near' or 'region',true,age>=Q.worldAfter) end
            else
                errors+=1
                if errors>=3 then clearTicket(p,t);send(p,'back',0,'unavailable');return end
                status(p,'reconnect',true)
            end
            task.wait(2.5)
        end
    end
    local self={}
    function self:message(p,kind,id,data)
        local u=users[p]
        if kind=='hello' and not u then
            u={};users[p]=u
            init(p,u);return
        end
        if not u or u.travel then return end
        if not arena then
            if kind=='join' then search(p,u,data)
            elseif kind=='cancel' and waiting[p] then
                clearTicket(p,waiting[p]);send(p,'back',0,'cancel')
            elseif kind=='expand' and waiting[p] and not u.expanding then
                local t=waiting[p]
                if e.now()-t.at<Q.worldAfter or u.expanded==t.token or (u.expandAt and e.now()<u.expandAt) then return end
                u.expandAt=e.now()+3
                u.expanding=true
                local ok,v=pcall(queue.expand,queue,t)
                u.expanding=nil
                if waiting[p]==t and ok and v and v.world then u.expanded=t.token;status(p,'world',true) end
            end
            return
        end
        local t=active[p]
        if kind=='retryHome' and u.retry then
            local retry=u.retry;u.retry=nil;travel(p,nil,retry)
        elseif t and kind=='installed' and not t.installed and not launched then
            t.installed=true;status(p,'peer')
        elseif t and kind=='fault' and not launched then abort('assembly')
        elseif t and launched then
            if kind=='leave' then
                local m=hub.links[p]
                if m and m.id~=id then return end
                if m then hub:message(p,'leave',id) end
                home(p,'home',false,data)
            elseif kind=='ready' or kind=='input' or kind=='again' then hub:message(p,kind,id,data) end
        end
    end
    function self:back(p,reason)
        home(p,reason,false)
    end
    function self:failed(p,nonce)
        local trip=users[p] and users[p].travel
        if trip and nonce then trip.failed(nonce) end
    end
    function self:remove(p)
        users[p]=nil
        if waiting[p] then clearTicket(p,waiting[p]) end
        if active[p] then active[p]=nil;abort('missing') end
        hub:remove(p)
    end
    local scanning=false
    function self:scan()
        if arena or not next(waiting) or scanning then return end
        scanning=true
        local ok,why=pcall(queue.scan,queue,e.job)
        scanning=false
        if not ok then warn('MECHFIGHT scan',why) end
    end
    local samples=0
    function self:probe()
        if not arena or closing or launched or not deadline then return end
        if e.now()>=deadline then abort('missing');return end
        local pilots={}
        for p,t in active do if t.installed then table.insert(pilots,p) end end
        if #pilots~=2 then return end
        local a,b=pilots[1],pilots[2]
        if active[a].other~=b.UserId or active[b].other~=a.UserId then abort('missing');return end
        samples+=1
        for _,p in pilots do
            local ms=e.ping(p)
            if ms and ms>0 then table.insert(active[p].samples,ms) end
            status(p,'probe')
        end
        if samples<7 then return end
        local pass,reason=Q.gate(active[a].samples,active[b].samples)
        if not pass then abort(reason);return end
        launched=true
        for _,p in pilots do hub:message(p,'join',0,active[p].kit) end
    end
    return self
end
return Service
