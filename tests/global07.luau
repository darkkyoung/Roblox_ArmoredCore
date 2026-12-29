-- The CLI runner injects the two server modules with a deterministic task scheduler.
local C=require('../src/Combat')
local Net=require('../src/DuelNet')
local Hub=require('../src/DuelHub')
local now=100
local ids=0
local function guid() ids+=1;return 'guid-'..ids end
local task,Enum={},{SortDirection={Ascending=1}}
local pending={}
function task.spawn(fn,...)
    local co=coroutine.create(fn)
    local ok,err=coroutine.resume(co,...)
    assert(ok,tostring(err))
end
function task.wait(n)
    table.insert(pending,{at=now+n,co=coroutine.running()})
    coroutine.yield()
end
function task.delay(n,fn) task.spawn(function() task.wait(n);fn() end) end
local function advance(n)
    for _=1,n*2 do
        now+=.5
        for i=#pending,1,-1 do
            if pending[i].at<=now then
                local ok,err=coroutine.resume(table.remove(pending,i).co)
                assert(ok,tostring(err))
            end
        end
    end
end
local function clone(v)
    if type(v)~='table' then return v end
    local r={};for k,x in v do r[k]=clone(x) end;return r
end
local function memory()
    local db={}
    local obj={}
    function obj:SetAsync(k,v,ttl,sort)
        db[k]={value=clone(v),expires=now+ttl,key=k,sortKey=sort}
        return true
    end
    function obj:GetAsync(k)
        local item=db[k]
        if item and item.expires>now then return clone(item.value),item.sortKey end
    end
    function obj:UpdateAsync(k,fn,ttl)
        local v,sort=fn(self:GetAsync(k))
        if v==nil then return nil end
        self:SetAsync(k,v,ttl,sort);return clone(v),sort
    end
    function obj:GetRangeAsync(dir,n,lower,upper)
        assert(dir==1)
        local rows={}
        for _,v in db do
            if v.expires>now and v.sortKey<upper.sortKey and
                (not lower or v.sortKey>lower.sortKey or (v.sortKey==lower.sortKey and v.key>lower.key)) then
                table.insert(rows,clone(v))
            end
        end
        table.sort(rows,function(a,b)
            if a.sortKey==b.sortKey then return a.key<b.key end
            return a.sortKey<b.sortKey
        end)
        while #rows>n do table.remove(rows) end
        return rows
    end
    return obj
end
local Q=INJECT_QUEUE
local Service=INJECT_SERVICE
local map,rooms=memory(),memory()
local function clock()return math.floor(now)end
local q=Q.new(map,rooms,guid,clock)
local function ticket(uid,region)
    return {uid=uid,token=guid(),at=now,region=region,job=tostring(uid)}
end
local a,b,c=ticket(1,'EA'),ticket(2,'SEA'),ticket(3,'EU')
assert(Q.region('KR')=='EA' and Q.region('JP')=='EA' and Q.region('BR')=='LAT')
assert(not Q.rank(a,b,now+14) and Q.rank(a,b,now+15)==2)
assert(not Q.rank(a,c,now+31))
a.world=true;assert(not Q.rank(a,c,now+31))
c.world=true;assert(Q.rank(a,c,now+30)==3)
assert(not Q.rank(a,c,now+120))
assert(q:add(a) and q:add(b) and not q:add(ticket(1,'EA')))
q:cancel(b);assert(not q:pair(a,b) and q:poll(a)=='waiting')
local replacement=ticket(2,'EA');assert(q:add(replacement))
q:cancel(b);assert(q:poll(replacement)=='waiting')
assert(q:pair(a,replacement) and not q:pair(a,replacement))
assert(q:poll(a)=='travel')
local good={41,42,43,42,41,40,800}
assert(Q.gate(good,good))
assert(not Q.gate(good,{129,129,129,129,129}))
assert(not Q.gate(good,{21,29,40,43,110,105,100}))
assert(not Q.gate(good,{}))
print('PASS regional tiers, opt-in, expired/duplicate tickets, canceled claim rollback, ping gap, jitter and missing data')
map,rooms=memory(),memory()
local left={Name='Alpha',UserId=11,code='KR',ping=42}
local right={Name='Beta',UserId=12,code='JP',ping=63}
local function server(job,arena)
    local log,travel={},{}
    local function send(p,k,id,...)
        log[p]=log[p] or {};log[p][k]={id=id,...}
    end
    local service
    local hub=Hub.new(C,Net,function(p,k,id,...)
        if k=='back' then
            if (...)~='leave' then service:back(p,...) end
        else send(p,k,id,...) end
    end)
    local env={now=clock,guid=guid,job=job,arena=arena,map=map,rooms=rooms,
        country=function(p)return p.code end,ping=function(p)return p.ping end,
        arrival=function(p)return p.payload end,send=send,
        teleport=function(p,id,data)
            travel[p]={id=id,data=data,n=(travel[p] and travel[p].n or 0)+1}
        end}
    service=Service.new(env,Q,hub,Hub.loadout)
    local function post(p,kind,id,data)
        task.spawn(service.message,service,p,kind,id or 0,data)
    end
    return {s=service,m=post,log=log,travel=travel,hub=hub}
end
local buildA={kit={3,4,1,3,6},slots={false,{1,2,3,4,5},false,false},bot=4}
local buildB={kit={4,1,2,1,3}}
local function lobbies()
    local A,B=server(guid()),server(guid())
    A.m(left,'hello');B.m(right,'hello')
    A.m(left,'join',0,buildA);B.m(right,'join',0,buildB)
    return A,B
end
local function cross()
    local A,B=lobbies()
    A.s:scan();B.s:scan();advance(3)
    local id=A.travel[left].id
    assert(id and id==B.travel[right].id and A.travel[left].n==1 and B.travel[right].n==1)
    A.s:remove(left);B.s:remove(right)
    local D=server(guid(),id)
    D.m(left,'hello');D.m(right,'hello')
    assert(D.log[left].restore[1].kit[1]==3 and D.log[left].restore[1].slots[2][4]==4)
    D.m(left,'installed');D.m(right,'installed')
    for _=1,7 do D.s:probe();advance(.5) end
    return D,id
end
local D,id=cross()
local m=D.hub.links[left]
assert(m and m==D.hub.links[right])
local rogue={Name='Guest',UserId=33}
D.m(rogue,'hello');assert(D.travel[rogue] and not D.log[rogue].restore)
D.m(left,'ready',m.id);D.m(right,'ready',m.id)
for _=1,3 do D.hub:step(1) end
assert(m.phase=='live')
D.m(left,'leave',m.id)
assert(D.log[right].over and D.travel[left].data.kit[5]==6)
D.m(right,'leave',m.id,true)
assert(D.travel[right].data.garage and not D.travel[right].id)
left.payload=D.travel[left].data
local L=server(guid());L.m(left,'hello')
assert(L.log[left].restore[1].slots[2][3]==3 and L.log[left].restore[1].bot==4)
left.payload=nil
print('PASS distinct lobbies -> same private match, roster, refit, loadout/presets, forfeit and public return')
right.ping=202
D=cross()
assert(not D.hub.links[left] and D.travel[left].data.requeue and D.travel[right].data.requeue)
left.payload=D.travel[left].data;right.payload=D.travel[right].data
local A,B=lobbies()
A.s:scan();advance(3)
assert(not A.travel[left] and not B.travel[right])
advance(28);A.s:scan();advance(3)
id=A.travel[left].id
D=server(guid(),id)
for _,p in {left,right} do D.m(p,'hello');D.m(p,'installed') end
for _=1,7 do D.s:probe() end
assert(not D.travel[left].data.requeue and not D.travel[right].data.requeue)
left.payload=nil;right.payload=nil;right.ping=55
print('PASS high RTT rejects both before battle, opponent cooldown and bounded requeue')
right.code='BR'
A,B=lobbies()
advance(30);A.m(left,'expand');A.s:scan();advance(3)
assert(not A.travel[left])
B.m(right,'expand');B.s:scan();advance(3)
assert(A.travel[left].id==B.travel[right].id)
for delay=1,3 do
    local nonce=A.travel[left].data.nonce
    A.s:failed(left,nonce);A.s:failed(left,nonce);advance(delay*2)
end
assert(A.travel[left].n==3 and A.log[left].back[1]=='transport')
D=server(guid(),B.travel[right].id);D.m(right,'hello')
assert(D.travel[right] and not D.hub.links[right])
print('PASS explicit bilateral world search, failed teleport retries, stale callbacks and stranded peer recovery')
-- One client never arrives. The waiting player returns, without a win or loss.
advance(4);right.code='JP'
A,B=lobbies();A.s:scan();advance(3)
D=server(guid(),A.travel[left].id)
D.m(left,'hello');D.m(left,'installed');advance(66);D.s:probe()
assert(D.travel[left].data.reason=='missing' and D.travel[left].data.requeue)
assert(not D.hub.links[left] and not D.log[left].over)
local F=server(guid())
F.m(left,'hello');F.m(left,'join',0,buildA);F.m(left,'cancel')
advance(4);F.s:scan()
assert(not F.travel[left] and F.log[left].back[1]=='cancel')
F.m(left,'join',0,buildA);advance(121)
assert(F.log[left].back[1]=='timeout' and not F.travel[left])
print('PASS missing arrival, cancel, renewal and queue timeout')
