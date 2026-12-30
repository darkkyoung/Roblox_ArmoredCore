local M=require('../build/ShipMotor')
local D=require('../src/Distress')
local C=require('../src/Combat')
local s=D.start(M,1)
local a=s.g.a
assert(not s:target(), 'no targeting through closed doors')
local function advance(n,u)
    for i=1,n do s:tick(u);table.clear(s.g.events) end
end
for i=1,90 do
    local input={z=1,yaw=0}
    if i==1 then s.test=C.new().a end
    C.predict(s.test,input);s:tick(input)
    assert(a.vz==s.test.vz and a.walk==s.test.walk)
end
local function walk(x,t)
    for i=1,1200 do
        local ang=math.atan2(x-a.x,a.z-D.z(t))
        if (a.x-x)^2+(a.z-D.z(t))^2<4 or s.cut then return end
        local d=s:target()
        local fight=d and M.relative(a,d)<15
        s:tick({yaw=ang,z=1,punch=fight})
        assert(not s.dead)
    end
    error('blocked '..a.x..' '..a.z)
end
assert(a.hp==650 and #s.actors==0)
walk(0,99)
advance(1,{punch=true,yaw=0});advance(140,{})
assert(s.debris.open and s.broke and not s.repaired)
advance(340,{z=1,yaw=0})
assert(a.z>=D.z(144))
advance(1,{punch=true,yaw=0});advance(140,{})
assert(s.repaired and a.hp==a.maxHp)
walk(0,160);walk(0,300);assert(s.cut=='refit')
s.cut=nil;s:equip()
assert(s.ammo==10 and #s.actors==3 and a.rid==1)
walk(0,360);walk(0,426);advance(100,{yaw=0})
assert(s:target() and s:target().infantry)
advance(250,{fire=true,pitch=.38})
assert(s.ammo==0 and not s.rangeClear)
advance(1,{grab=true,pitch=0});assert(a.carry)
advance(30,{})
advance(1,{grab=true});advance(150,{})
assert(not a.carry and s.actors[2].hp==0)
advance(250,{z=1,yaw=0});assert(a.z>=D.z(439))
advance(140,{z=-1,yaw=0});advance(80,{})
for _,m in s.actors do
    if m.hp>0 then
        walk(m.x,416)
        advance(80,{yaw=0})
        advance(1,{grab=true});assert(a.carry)
        advance(35,{yaw=0,pitch=.3})
        advance(1,{grab=true});advance(160,{})
        assert(m.hp<=0)
    end
end
assert(s.rangeClear and not s.g.scrap and s.ammo==48)
walk(0,490);walk(0,530);assert(s.cut=='intro')
print('PASS walked damaged start to boss through repair, refit, empty gun, three throws and barriers')
s=D.start(M,2);a=s.g.a
a.x=0;a.z=D.z(426)
advance(250,{})
for _,m in s.actors do
    local d,t=M.relative(a,m)
    local yaw=a.yaw+t
    for i=1,120 do
        if m.hp<=0 then break end
        advance(1,{fire=true,yaw=yaw,pitch=math.atan2(-8,d-1.8)})
    end
    assert(m.hp<=0)
end
assert(s.rangeClear and s.ammo==48)
print('PASS accurate fire alone can clear the gallery')
s=D.start(M,3);a=s.g.a
advance(1000,{})
assert(s.rushed and s.wait=='dash' and a.hp==1000)
s.wait=nil;advance(1,{x=1,dash=true});advance(300,{})
assert(s.wait=='guard' and a.hp==1000)
s.wait=nil;advance(68,{guard=true});assert(a.guard)
advance(2,{punch=true});assert(s.wait=='track')
s.wait=nil
for i=1,7000 do
    local b=s.chief
    if b.hp<=0 or s.dead then break end
    local d,t=M.relative(a,b)
    advance(1,{yaw=a.yaw+t,tracking=true,z=d>12 and 1 or 0,fire=d>15,punch=d<15})
end
assert(s.phase=='relief' and s.cp==3 and not s.exit.open and #s.actors==3)
assert(not s:target() and s.actors[2].arrival and s.actors[3].arrival)
advance(365,{})
assert(s.actors[2].arrival==nil and s.actors[3].arrival and not s.exit.open)
for i=1,8000 do
    local b=s:target()
    if s.phase=='exit' or s.dead then break end
    if b then
        local d,t=M.relative(a,b)
        advance(1,{yaw=a.yaw+t,tracking=true,z=d>12 and 1 or 0,fire=d>15,punch=d<15})
    else advance(1,{}) end
end
assert(s.actors[2].hp==0 and s.actors[3].hp==0)
assert(s.phase=='exit' and s.exit.open and s.cp==4 and not s.dead)
walk(0,655);walk(0,703);walk(16,D.apron);assert(s.cut=='drop')
print('PASS rush, dodge, guard, tracking, BREAKER KO, reinforcements and evacuation')
