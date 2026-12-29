-- One queue per place and protocol version. Only the server sees tickets and manifests.
local Q={nearAfter=15,worldAfter=30,timeout=120,maxPing=150,maxGap=80,maxJitter=60}
local regions={
    EA='KR JP CN HK MO TW MN KP', SEA='SG MY TH ID PH LA VN KH BN MM TL',
    OC='AU NZ FJ PG NC VU TO WS', SA='IN PK BD LK NP BT MV',
    ME='AE IL SA JO QA BH KW OM IQ IR TR LB SY YE AM AZ GE',
    EU='IE IS GB PT ES AD FR BE NL LU DE CH AT IT DK NO SE FI PL CZ HU SK SI HR RS BA ME AL MK GR BG RO MD UA BY LT LV EE RU CY MT LI MC SM VA XK',
    CA='KZ UZ KG TM TJ AF', AF='ZA NA BW MZ ZW LS SZ MG MU AO KE TZ UG NG GH SN CM CD ET MA DZ EG TN LY SD CI RW ZM',
    NA='CA US MX GT BZ CR PA HN SV NI CU JM HT DO PR TT BS BB',
    LAT='BR AR CL CO PE BO EC PY UY VE GY SR GF',
}
local nearby={EA='SEA',SEA='EA OC SA',OC='SEA',SA='SEA ME CA',ME='SA EU CA AF',
    EU='ME CA AF',CA='ME EU SA',AF='EU ME',NA='LAT',LAT='NA'}
local byCode={}
for key,list in regions do for c in list:gmatch('%u%u') do byCode[c]=key end end
function Q.region(code)
    return byCode[code] or (type(code)=='string' and code:match('^%u%u$') and 'local-'..code or 'unknown')
end
function Q.rank(a,b,now)
    if a.uid==b.uid or now-math.min(a.at,b.at)>=Q.timeout or a.room or b.room then return end
    if (a.avoid==b.uid and now<a.untilAt) or (b.avoid==a.uid and now<b.untilAt) then return end
    if a.region==b.region and (a.region~='unknown' or a.job==b.job) then return 1 end
    local age=now-math.max(a.at,b.at)
    if age>=Q.nearAfter and string.find(' '..(nearby[a.region] or '')..' ',' '..b.region..' ',1,true) then return 2 end
    if age>=Q.worldAfter and a.world and b.world then return 3 end
end
function Q.stats(samples)
    if #samples<5 then return end
    local t=table.clone(samples);table.sort(t)
    return t[math.ceil(#t/2)],t[#t-1]-t[2]
end
function Q.gate(left,right)
    local a,ja=Q.stats(left)
    local b,jb=Q.stats(right)
    if not a or not b then return false,'signal' end
    if math.max(a,b)>Q.maxPing or math.abs(a-b)>Q.maxGap or math.max(ja,jb)>Q.maxJitter then
        return false,'ping'
    end
    return true
end
-- A ticket is fenced by a fresh token on every join. An old lobby cannot release a new ticket.
function Q.new(map,rooms,guid,clock)
    local self={}
    local hidden=1e12
    local function edit(ticket,change,ttl)
        local v=map:UpdateAsync(tostring(ticket.uid),function(old)
            if not old or old.token~=ticket.token or old.dead then return nil end
            local nextValue=change(table.clone(old))
            if nextValue then
                return nextValue,(nextValue.room or nextValue.dead) and hidden or nextValue.at
            end
            return nil
        end,ttl or 35)
        return v
    end
    function self:add(t)
        local v=map:UpdateAsync(tostring(t.uid),function(old)
            if old and not old.dead and old.token~=t.token and clock()-old.at<Q.timeout then return nil end
            return t,t.at
        end,35)
        return v and v.token==t.token
    end
    function self:cancel(t)
        return edit(t,function(v) v.dead=true;return v end,2)
    end
    function self:expand(t)
        return edit(t,function(v)
            if v.room or clock()-v.at<Q.worldAfter then return nil end
            v.world=true;return v
        end)
    end
    local function unlock(t,id)
        return edit(t,function(v)
            if v.room~=id then return nil end
            v.room=nil;v.locked=nil;return v
        end)
    end
    function self:poll(t,refresh)
        local v
        if refresh then v=edit(t,function(old)return old end)
        else v=map:GetAsync(tostring(t.uid)) end
        if not v or v.token~=t.token or v.dead then return 'lost' end
        if v.room then
            local room=rooms:GetAsync(v.room)
            if room and not room.failed and (room.left.token==t.token or room.right.token==t.token) then
                return 'travel',v.room
            end
            if room and room.failed then return 'lost' end
            if clock()-v.locked>=16 then unlock(t,v.room) end
            return 'locking'
        end
        return 'waiting',v.world
    end
    function self:pair(a,b)
        local id=guid()
        local function lock(t)
            local v=edit(t,function(old)
                if old.room or clock()-old.at>=Q.timeout then return nil end
                old.room=id;old.locked=clock();return old
            end)
            return v and v.room==id
        end
        if not lock(a) then return false end
        if not lock(b) then unlock(a,id);return false end
        -- Readers only depart after both claims have succeeded and the manifest is published.
        if clock()-math.min(a.at,b.at)>=Q.timeout then unlock(a,id);unlock(b,id);return false end
        rooms:SetAsync(id,{left=a,right=b,created=clock()},150)
        return true
    end
    function self:scan(job)
        -- Elect one scanner per three-second window. Ticket claims also guard overlapping scans.
        local key='scan/'..math.floor(clock()/3)
        local winner=rooms:UpdateAsync(key,function(old)
            if old then return nil end
            return job
        end,10)
        if winner~=job then return end
        local list={}
        local cursor=nil
        repeat
            local page=map:GetRangeAsync(Enum.SortDirection.Ascending,100,cursor,{sortKey=hidden})
            for _,row in page do
                if not row.value.dead and not row.value.room then table.insert(list,row.value) end
            end
            if #page<100 then break end
            cursor={key=page[#page].key,sortKey=page[#page].sortKey}
        until #list>=500
        local used={}
        local now=clock()
        for i,a in list do
            if used[i] then continue end
            local best,score=nil,4
            for j=i+1,#list do
                if used[j] then continue end
                local r=Q.rank(a,list[j],now)
                if r and r<score then best,score=j,r end
                if score==1 then break end
            end
            if best then
                used[i]=true;used[best]=true
                local b=list[best]
                task.spawn(function()
                    local ok,err=pcall(self.pair,self,a,b)
                    if not ok then warn('MECHFIGHT pair',err) end
                end)
            end
        end
    end
    return self
end
return Q
