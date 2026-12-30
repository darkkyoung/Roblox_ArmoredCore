-- Server only. FIFO matchmaking, isolated arenas, authoritative fixed-step simulation.
local Hub={}
local function integer(v,lo,hi)
    return type(v)=='number' and v>=lo and v<=hi and v%1==0
end
local function loadout(t)
    if type(t)~='table' then return end
    local result={}
    for i=1,5 do
        if not integer(t[i],1,i<=3 and 4 or 6) then return end
        result[i]=t[i]
    end
    if t[6]~=nil and not integer(t[6],1,4) then return end
    result[6]=t[6]
    return result
end
Hub.loadout=loadout
local function stick(yaw)
    return {x=0,z=0,pitch=0,yaw=yaw,seq=0,ack=0,age=0}
end
function Hub.new(C,Net,send)
    local self={links={},matches={},limits={},nextId=0}
    local function both(m,kind,...)
        for _,p in m.players do send(p,kind,m.id,...) end
    end
    local function release(m)
        self.matches[m]=nil
        for _,p in m.players do self.links[p]=nil end
    end
    local function done(m,reason)
        m.phase='over';m.age=0;m.votes={}
        both(m,'over',Net.snapshot(m.g),reason)
    end
    local function drop(m,p,reason)
        local other=m.players[p==m.players[1] and 2 or 1]
        if m.phase=='live' then
            m.g.result=p==m.players[1] and 'LOSS' or 'WIN'
            done(m,reason)
        end
        release(m)
        if m.phase=='over' then
            send(other,'closed',m.id)
        else
            send(other,'back',m.id,reason)
        end
    end
    function self:remove(p)
        self.limits[p]=nil
        if self.line and self.line.player==p then self.line=nil end
        local m=self.links[p]
        if m then drop(m,p,'disconnect') end
    end
    local function begin(m)
        self.nextId+=1;m.id=self.nextId
        m.phase='loading';m.age=0;m.ready={};m.lag=0;m.tick=0
        m.input={stick(0),stick(math.pi)}
        if not m.map then
            local x,y=m.kits[1][6] or 1,m.kits[2][6] or 1
            m.map=(x==y or math.random(2)==1) and x or y
        end
        m.g=C.duel(m.kits[1],m.kits[2],m.map)
        Net.stock(m.g)
        for seat,p in m.players do
            send(p,'prepare',m.id,seat,m.kits[1],m.kits[2],m.players[3-seat].Name,m.map)
        end
    end
    local function accept(m,seat,v)
        local s=m.input[seat]
        if type(v)~='table' or not integer(v.seq,s.seq+1,2147483647)
            or not integer(v.x,-1,1) or not integer(v.z,-1,1)
            or type(v.yaw)~='number' or not (math.abs(v.yaw)<=math.pi+.001) then return end
        if v.pitch~=nil and (type(v.pitch)~='number' or not (math.abs(v.pitch)<=C.pitchLimit)) then return end
        s.pitch=v.pitch or 0
        local melee=v.melee==true
        if melee~=s.melee or v.cancel==true or v.guard==true then
            s.tap=false;s.cancel=true
        end
        s.seq=v.seq;s.age=0;s.x=v.x;s.z=v.z;s.yaw=v.yaw
        s.melee=melee;s.lock=melee and v.lock==true
        s.guard=v.guard==true;s.hold=v.hold==true
        s.grab=s.grab or v.grab==true
        s.tap=s.tap or v.tap==true;s.dash=s.dash or v.dash==true
    end
    function self:message(p,kind,id,data)
        local budget=self.limits[p] or 100
        if budget<1 then return end
        self.limits[p]=budget-1
        local m=self.links[p]
        if kind=='join' and not m then
            if self.line and self.line.player==p then return end
            local kit=loadout(data)
            if not kit then send(p,'back',0,'invalid');return end
            if not self.line then
                self.line={player=p,kit=kit,age=0}
                send(p,'waiting',0)
            else
                local q=self.line;self.line=nil
                m={players={q.player,p},kits={q.kit,kit}}
                self.matches[m]=true;self.links[p]=m;self.links[q.player]=m
                begin(m)
            end
            return
        end
        if kind=='cancel' then
            if self.line and self.line.player==p then self.line=nil end
            if m and (m.phase=='loading' or m.phase=='count') then drop(m,p,'cancel') end
            if not self.links[p] then send(p,'back',0,'cancel') end
            return
        end
        if not m or id~=m.id then return end
        local seat=p==m.players[1] and 1 or 2
        if kind=='leave' then
            drop(m,p,'forfeit')
            send(p,'back',id,'leave')
        elseif kind=='ready' and m.phase=='loading' then
            m.ready[seat]=true
            if m.ready[1] and m.ready[2] then
                m.phase='count';m.age=0;m.count=3;both(m,'count',3)
            end
        elseif kind=='input' and m.phase=='live' then
            accept(m,seat,data)
        elseif kind=='again' and m.phase=='over' then
            m.votes[seat]=true
            if m.votes[1] and m.votes[2] then begin(m)
            else both(m,'vote',seat) end
        end
    end
    local function control(s,a,b,consume)
        if s.age>.35 then
            s.grab=false;s.x=0;s.z=0;s.guard=false;s.hold=false;s.dash=false;s.tap=false;s.lock=false
            s.yaw=a.yaw;s.pitch=a.pitch;s.cancel=true
        end
        local yaw
        if s.lock and not a.carry then
            yaw=C.follow(a,b,C.dt)
        else
            -- Manual aiming may turn quickly but may not teleport the body through a full turn.
            local maxTurn=C.dt*12*a.frame.turn/100
            yaw=C.wrap(a.yaw+math.clamp(C.wrap(s.yaw-a.yaw),-maxTurn,maxTurn))
        end
        local pitch=s.pitch
        local u={grab=s.grab,x=s.x,z=s.z,yaw=yaw,pitch=pitch,guard=s.guard,dash=s.dash,cancel=s.cancel,
            fire=not s.guard and not s.melee and (s.hold or s.tap),
            punch=not s.guard and s.melee and (s.tap or (s.hold and a.mid==3))}
        if consume then
            if s.cancel or s.guard then a.queued=0 end
            s.grab=false;s.tap=false;s.dash=false;s.cancel=false;s.ack=s.seq
        end
        return u
    end
    local function simulate(m,dt)
        m.lag+=math.min(dt,.25)
        for _,s in m.input do s.age+=dt end
        while m.lag>=C.dt do
            m.lag-=C.dt;m.tick+=1
            local g=m.g
            local take=g.stop<=0
            local left=control(m.input[1],g.a,g.b,take)
            local right=control(m.input[2],g.b,g.a,take)
            Net.duelStep(C,g,left,right)
            if g.result then done(m,'ko');return end
            if m.tick%4==0 then
                local state=Net.snapshot(g)
                for side,p in m.players do send(p,'state',m.id,state,m.input[side].ack,180-m.age) end
            end
        end
    end
    function self:step(dt)
        for p,n in self.limits do self.limits[p]=math.min(100,n+75*dt) end
        if self.line then
            self.line.age+=dt
            if self.line.age>120 then send(self.line.player,'back',0,'timeout');self.line=nil end
        end
        for m in self.matches do
            m.age+=dt
            if m.phase=='loading' and m.age>35 then
                both(m,'back','timeout');release(m)
            elseif m.phase=='count' then
                local n=3-math.floor(m.age)
                if n<=0 then m.phase='live';m.age=0;both(m,'go')
                elseif n~=m.count then m.count=n;both(m,'count',n) end
            elseif m.phase=='live' then
                simulate(m,dt)
                if m.phase=='live' and m.age>=180 then
                    local l,r=m.g.a,m.g.b
                    local diff=l.hp*r.maxHp-r.hp*l.maxHp
                    m.g.result=diff==0 and 'DRAW' or (diff>0 and 'WIN' or 'LOSS')
                    done(m,'time')
                end
            elseif m.phase=='over' and m.age>=30 then
                both(m,'closed');release(m)
            end
        end
    end
    return self
end
return Hub
