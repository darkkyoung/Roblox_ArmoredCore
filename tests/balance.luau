local C=require('../src/Combat')
local function close(a,b)
    assert(math.abs(a-b)<1e-6,tostring(a)..' ~= '..tostring(b))
end
local function run(g,n,u,v)
    for _=1,n do C.step(g,u or {},v or {}) end
end
for i,f in C.frames do
    local g=C.new(i,1,1,i)
    local a,b=g.a,g.b
    assert(a.hp==f.hp and b.hp==f.hp and a.frame==b.frame)
    assert(b.tool==C.tools[b.profile.melee] and b.gun==C.guns[b.profile.ranged])
    a.energy=35;a.heat=70
    run(g,1,{z=1})
    close(-a.vz,C.dt*C.drive.accel*f.accel/100)
    run(g,119,{z=1})
    close(-a.vz,f.speed);close(a.energy,35+f.regen);close(a.heat,70-f.cool)
    run(g,1,{dash=true})
    close(-a.vz,C.drive.dashSpeed*f.dash/100)
    local dash=-a.vz
    g=C.new(i)
    g.b.z=35;run(g,30,{guard=true})
    run(g,65,{guard=true},{punch=true})
    assert(g.a.hp==f.hp-math.floor(172*(100-f.guard)/100))
    local blocked=f.hp-g.a.hp
    g=C.new(2,1,1,i);g.b.z=35
    run(g,33,{punch=true})
    close(-g.b.kz,76*(100-f.resist)/75)
    print('PASS',f.code,'walk',f.speed,'boost',dash,'guard damage',blocked,'push',-g.b.kz)
end
-- Exercise both sides of each loadout, independent of the idle-target path test.
local count=0
for j=1,4 do
    for f=1,4 do
        for m=1,4 do
            for r=1,4 do
                local g=C.new(f,m,r,j)
                for tick=1,120*40 do
                    local d,ang=C.relative(g.a,g.b)
                    local limit=C.dt*C.drive.turn*g.a.frame.turn/100
                    C.step(g,{yaw=g.a.yaw+math.clamp(ang,-limit,limit),
                        fire=d>16,punch=d<=16,z=d>14 and 1 or 0,dash=d>35 and d<45})
                    for _,a in {g.a,g.b} do
                        assert(a.hp>=0 and a.hp<=a.maxHp and a.energy>=0 and a.energy<=100)
                        assert(a.heat>=0 and a.heat<=100 and math.abs(a.x)<=67 and math.abs(a.z)<=81)
                    end
                    table.clear(g.events)
                    if g.result then break end
                end
                assert(g.result,'unresolved '..j..'/'..f..'/'..m..'/'..r)
                count+=1
            end
        end
    end
end
print('PASS complete loadout vs AI duels',count)
local g=C.new(2,1,1,1)
g.b.z=18;g.a.flash=.06;C.step(g,{})
assert(g.b.dash>0 and math.abs(g.b.vx)>60,'Swift lateral dodge')
g=C.new(2,1,1,3);g.b.z=20;g.a.gunCD=.1;C.step(g,{})
assert(g.b.guard,'Anvil advance under guard')
g=C.new(2,1,1,4);g.b.z=26;C.step(g,{})
assert(g.b.dash>0 and g.b.vz<0,'Kiln breaks contact')
local p=C.bots[2]
p.hp=1750;p.meleePct=150;p.rangedPct=200
g=C.new()
assert(g.b.maxHp==1750 and g.b.hp==1750 and g.a.hp==1000)
run(g,1,{},{fire=true})
assert(g.a.hp==962)
g=C.new();g.b.z=35
run(g,65,{},{punch=true})
assert(g.a.hp==646)
print('PASS bot decisions, independent HP and damage overrides')
