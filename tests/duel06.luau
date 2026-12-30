local C=require('../src/Combat')
local Net=require('../src/DuelNet')
local Hub=require('../src/DuelHub')
local l,r,j,k={Name='Alpha'},{Name='Bravo'},{Name='Charlie'},{Name='Delta'}
local one={2,1,1,3,4}
local two={3,2,3,5,6}
local function input(n,x,yaw)
    return {seq=n,x=x or 0,z=0,yaw=yaw or 0}
end
local function fixture()
    local messages={}
    local hub=Hub.new(C,Net,function(p,kind,id,...)
        if not messages[p] then messages[p]={} end
        messages[p][kind]={id=id,...}
    end)
    return hub,messages
end
local function pair(hub,a,b,A,B)
    hub:message(a,'join',0,A or one)
    hub:message(b,'join',0,B or two)
    local m=hub.links[a]
    assert(m==hub.links[b] and m.phase=='loading')
    return m
end
local function ready(hub,m)
    for _,p in m.players do hub:message(p,'ready',m.id) end
    assert(m.phase=='count')
    for _=1,3 do hub:step(1) end
    assert(m.phase=='live' and m.g.time==0)
end
local hub,msg=fixture()
hub:message(l,'join',0,{0,1,1,1,1});assert(not hub.line)
hub:message(l,'join',0,{1,2,3,7,1});assert(not hub.line)
hub:message(l,'join',0,one);hub:message(l,'join',0,two)
assert(hub.line.player==l and not hub.links[l])
hub:message(l,'cancel',0);assert(not hub.line)
hub:message(l,'join',0,one);hub:step(121);assert(not hub.line)
local m=pair(hub,l,r)
hub:message(l,'ready',m.id);hub:step(1)
assert(m.phase=='loading')
hub:step(36);assert(not next(hub.links))
m=pair(hub,l,r)
hub:message(r,'cancel',0);assert(not next(hub.links))
m=pair(hub,l,r)
ready(hub,m)
local second=pair(hub,j,k)
ready(hub,second)
assert(second.id~=m.id)
for _,p in {l,r} do
    local prep=msg[p].prepare
    assert(prep[1]==(p==l and 1 or 2) and prep[2][4]==3 and prep[3][5]==6)
end
local g=m.g
-- The spawn blocks now protect the centre. Use the east firing alley.
g.a.x=19;g.b.x=19
assert(not g.b.profile and g.b.maxHp==1260 and g.b.tool==C.tools[2])
hub:message(l,'input',m.id,{seq=1,x=0,z=0,yaw=0/0,fire=true})
hub:message(l,'input',m.id,{seq=1,x=2,z=0,yaw=0})
hub:message(r,'input',second.id,input(1,1))
assert(m.input[1].seq==0 and m.input[2].seq==0)
local cmd=input(1,1)
cmd.damage=99999;cmd.hp=0;cmd.lock=true;cmd.hold=true
hub:message(l,'input',m.id,cmd)
hub:message(l,'input',m.id,input(1,-1))
hub:step(1/30)
assert(g.a.hp==1000 and g.b.hp==1241 and g.a.vx>0 and not m.input[1].lock)
assert(second.g.a.hp==1000 and second.g.b.hp==1260)
local lview=Net.view(C,1,one,two,m.map)
local rview=Net.view(C,2,one,two,m.map)
Net.receive(lview,1,msg[l].state[1]);Net.receive(rview,2,msg[r].state[1])
assert(lview.a.x==rview.b.x and lview.b.hp==rview.a.hp)
assert(lview.events[1].a==lview.a and rview.events[1].a==rview.b)
assert(msg[l].state[2]==1 and msg[r].state[2]==0)
assert(g.a.yaw==0)
for _=1,30 do hub:step(1/30) end
assert(g.a.vx==0 and g.a.gunCD==0)
hub:remove(r)
assert(msg[l].over[1][6]=='WIN' and msg[l].closed and not hub.links[l])
hub:message(k,'leave',second.id)
assert(msg[j].over[1][6]=='WIN' and not next(hub.links))
print('PASS queue, cancellation, timeout, readiness, two concurrent duels, invalid input rejection, disconnect and forfeit')
-- Both perspectives receive every weapon event. Run the actual Hub with batched input and delay.
local events={}
for w=1,4 do
    local A,B={2,w,w,1,1},{2,1,1,2,2}
    hub,msg=fixture()
    m=pair(hub,l,r,A,B);ready(hub,m)
    local a,b=Net.view(C,1,A,B,m.map),Net.view(C,2,A,B,m.map)
    m.g.b.z=35;m.g.a.x=19;m.g.b.x=19
    local last
    for tick=1,1500 do
        local v=input(tick)
        v.melee=tick<=45;v.lock=true;v.tap=tick==1;v.hold=tick>45
        hub:message(l,'input',m.id,v)
        hub:step(1/30)
        local packet=m.phase=='over' and 'over' or 'state'
        local state=msg[l][packet][1]
        if state~=last then
            assert(state==msg[r][packet][1])
            last=state
            Net.receive(a,1,state);Net.receive(b,2,state)
            assert(a.a.hp==b.b.hp and b.a.hp==a.b.hp and a.a.z==b.b.z)
            assert(#a.events==#b.events)
            for i,e in a.events do
                assert(e.kind==b.events[i].kind and e.a.id~=b.events[i].a.id)
                events[e.kind]=true
            end
            table.clear(a.events);table.clear(b.events)
        end
        if m.phase=='over' then break end
    end
    assert(a.result=='WIN' and b.result=='LOSS' and m.phase=='over')
    local old=m.id
    hub:message(l,'again',old);assert(m.phase=='over')
    hub:message(r,'again',old);assert(m.phase=='loading' and m.id~=old)
    ready(hub,m)
    hub:message(r,'input',old,input(1,1));assert(m.input[2].seq==0)
    assert(m.g.b.hp==1000)
    m.age=179.99;hub:step(.02)
    assert(m.g.result=='DRAW' and m.phase=='over')
    hub:step(31);assert(not next(hub.links))
end
for _,kind in {'hit','ram','ko','pellet','gun','blast','launch'} do assert(events[kind],kind) end
print('PASS mirrored authoritative KO, all weapon types, effects, double rematch consent, stale round and clock draw')
local sim=C.duel(one,two)
local a,b=sim.a,sim.b
assert(C.assist(a,b))
local raw=C.manual(a,b,10,0,.01,false)
assert(C.manual(a,b,10,0,.01,true)==raw*.75)
b.x=8
assert(C.manual(a,b,0,0,.01,true)==0 and C.follow(a,b,C.dt)>0)
b.x=14;assert(not C.assist(a,b))
a.x=40;b.x=40;assert(not C.assist(a,b))
a.x=0;b.x=0;a.gun=C.guns[3];assert(not C.assist(a,b))
hub,msg=fixture();m=pair(hub,l,r);ready(hub,m)
m.g.b.x=32
cmd=input(1);cmd.lock=true;cmd.melee=true
hub:message(l,'input',m.id,cmd);hub:step(1/30)
local angle=m.g.a.yaw;assert(angle>0)
cmd=input(2,0,angle);cmd.lock=true;cmd.hold=true
hub:message(l,'input',m.id,cmd)
for i=1,7 do hub:step(1/30) end
assert(math.abs(m.g.a.yaw-angle)<1e-6 and m.g.b.hp==1260)
print('PASS assist cone, range, cover, 25% mouse reduction, melee track and ranged no auto-rotation')
-- Two 30 Hz input streams with 50 ms and 100 ms of one-way delay. Reconcile at rest.
hub,msg=fixture();m=pair(hub,l,r);ready(hub,m)
local views={Net.view(C,1,one,two,m.map),Net.view(C,2,one,two,m.map)}
local queue,history,ack={},{ {},{} },{0,0}
local function enqueue(t,action)
    queue[t]=queue[t] or {}
    table.insert(queue[t],action)
end
for t=1,420 do
    for _,fn in queue[t] or {} do fn() end
    if t%2==0 and t<=360 then
        for i,p in {l,r} do
            local cmd=input(t/2,t<=80 and 1 or 0,i==1 and 0 or math.pi)
            cmd.ticks=4;cmd.z=t<=112 and 1 or 0
            cmd.guard=t>=126 and t<=135
            cmd.dash=t==80
            table.insert(history[i],cmd)
            enqueue(t+3*i,function()hub:message(p,'input',m.id,cmd)end)
        end
    end
    hub:step(1/60)
    if t%2==0 then
        for i,p in {l,r} do
            local packet=msg[p].state
            enqueue(t+3*i,function()
                local view=views[i]
                Net.receive(view,i,packet[1])
                assert(packet[2]>=ack[i])
                ack[i]=packet[2]
                while history[i][1] and history[i][1].seq<=ack[i] do table.remove(history[i],1) end
                local forecast=Net.forecast(C,view,history[i])
                assert(forecast.hp==view.a.hp and forecast.z==forecast.z)
            end)
        end
    end
end
for i,view in views do
    local a=i==1 and m.g.a or m.g.b
    assert(ack[i]==180 and #history[i]==0 and math.abs(a.x)>2 and math.abs(a.z)<48)
    assert(a.x==view.a.x and a.z==view.a.z)
end
m.g.a.hp=900;m.g.b.hp=1000;m.age=179.99;hub:step(.02)
assert(m.g.result=='WIN') -- 900/1000 > 1000/1260
print('PASS asymmetric simulated input/snapshot delay, movement reconciliation and armor-ratio tiebreak')

hub,msg=fixture()
m=pair(hub,l,r,one,one);ready(hub,m)
m.g.a.x=19;m.g.b.x=19
for _,pitch in {0/0,math.huge,1.5,-2,'0'} do
    local bad=input(1);bad.pitch=pitch;bad.hold=true
    hub:message(l,'input',m.id,bad)
    assert(m.input[1].seq==0)
end
local high=input(1);high.pitch=.65;high.hold=true
hub:message(l,'input',m.id,high);hub:step(1/30)
local mirror=Net.view(C,2,one,one,m.map)
Net.receive(mirror,2,msg[r].state[1])
assert(mirror.b.pitch==.65 and mirror.a.hp==1000 and mirror.events[1].y>13)
local level=input(2);level.pitch=0;level.hold=true
hub:message(l,'input',m.id,level)
for _=1,5 do hub:step(1/30) end
assert(m.g.b.hp<1000)
print('PASS pitch validation, authoritative high miss, seat 2 ray height, level hit')
