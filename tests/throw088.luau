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
local hub,log=fixture()
local m=pair(hub,l,r,one,one)
ready(hub,m)
local g=m.g
local function press(user,seq,yaw)
    local cmd=input(seq,0,yaw);cmd.grab=true
    hub:message(user,'input',m.id,cmd)
    hub:step(1/30)
end
press(l,1,0);assert(not g.a.carry)
g.a.x=16;g.a.z=47
g.b.x=16;g.b.z=40
press(l,2,0);press(r,1,math.pi)
assert(g.a.carry==1 and not g.b.carry and g.scrap[1].owner==1)
local view=Net.view(C,2,one,one,m.map)
Net.receive(view,2,log[r].state[1])
assert(view.b.carry==1 and view.scrap[1].owner==2)
g.b.z=-2
for i=1,9 do hub:step(1/30) end
press(l,3,0);assert(g.scrap[1].arc and not g.a.carry)
for i=1,33 do hub:step(1/30) end
assert(g.b.hp==892 and g.a.hp==1000)
press(l,4,0);assert(not g.a.carry)
Net.receive(view,2,log[r].state[1]);assert(view.a.hp==892 and not view.b.carry)
local function toss(x,z,guard,hp)
    local g=C.duel(one,one);Net.stock(g)
    g.a.x=x;g.a.z=z;g.b.x=x;g.b.z=z-49;g.scrap[1].x=x;g.scrap[1].z=z-3;g.b.hp=hp or 1000
    for n=1,160 do
        Net.duelStep(C,g,{grab=n==1 or n==33},{guard=guard})
    end
    return g
end
assert(toss(40,48,false).b.hp==1000)
local blocked=toss(0,40,true);assert(blocked.b.hp>892 and blocked.b.hp<1000)
assert(toss(0,40,false,90).result=='WIN')
print('PASS E ownership, range, second seat, damage, cooldown, obstruction, guard, KO')
