local M=require('../build/ShipMotor')
local D=require('../src/Distress')
local C=require('../src/Combat')
local s=D.start(M,1)
local a=s.g.a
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
walk(0,98);advance(120,{punch=true,yaw=0});assert(s.debris.open)
walk(0,160);walk(80,160);walk(80,300);assert(s.cut=='refit')
s.cut=nil;s:equip();walk(80,360);walk(0,360);walk(0,530)
assert(s.cp==3 and s.cut=='intro')
print('PASS motor equivalence, claw, bends, patrol, refit, combat door')
s=D.start(M,2);a=s.g.a
local scout=s.actors[1]
assert(scout.arrival==0 and not s:target())
a.x=-24;a.z=D.z(440)
advance(20,{yaw=-math.pi/2,pitch=.5,fire=true})
assert(s.bonus==0)
advance(15,{yaw=-math.pi/2,pitch=-.54,fire=true})
assert(s.bonus==3)
assert(scout.arrival>0 and not s:target())
advance(230,{yaw=0,pitch=0,fire=true});assert(s.bonus<3 and s.ammo>=45)
advance(30,{})
assert(not scout.arrival and scout.x>=-2)
s=D.start(M,3);a=s.g.a
advance(180,{});assert(s.g.time==0)
s.wait=nil;advance(700,{yaw=0,fire=true});assert(s.wait=='guard',tostring(s.lesson))
s.wait=nil;advance(80,{guard=true});assert(s.wait=='switch' and a.hp==1000)
s.wait=nil;advance(180,{punch=true});assert(s.wait=='dash')
s.wait=nil;advance(1,{dash=true})
for i=1,16000 do
    local b=s:target()
    local d=b and M.relative(a,b) or 99
    s:tick({z=b and d>13 and 1 or 0,punch=d<15,fire=d>=15,yaw=b and M.follow(a,b,M.dt) or a.yaw})
    if s.phase=='exit' then break end
    assert(not s.dead)
end
assert(s.exit.open and s.cp==4 and #s.actors==4)
s=D.start(M,4);a=s.g.a
walk(0,725);walk(16,794);assert(s.cut=='drop')
print('PASS salvage, guided freeze, guard, punch, waves, checkpoints and pod')
