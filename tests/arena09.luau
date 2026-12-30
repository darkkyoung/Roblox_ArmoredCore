local C=require('../src/Combat')
local Net=require('../src/DuelNet')
local Hub=require('../src/DuelHub')
local function kit(id,rid)return {2,1,rid or 1,1,1,id}end
local function round(id,rid)
    local g=C.duel(kit(id,rid),kit(id),id);Net.stock(g);return g
end
for map=1,4 do
    local g=round(map)
    local arena=g.arena
    assert(g.a.rise==0 and g.b.rise==0 and C.sight(g.a,g.b)<1)
    local low,high=100,-100
    for _,v in g.scrap do assert(arena:trace(v.x,v.z,0,0,1)==1,'scrap '..map) end
    for z=-arena.map.depth+6,arena.map.depth-6,3 do
        local x0,x1=arena:edges(z)
        for x=x0+6,x1-6,3 do
            local y=arena:height(x,z)
            low=math.min(low,y);high=math.max(high,y)
            assert(math.abs(arena:height(x+.1,z)-y)<.15)
            assert(math.abs(arena:height(x,z+.1)-y)<.15)
        end
    end
    assert(low==0 and math.abs(high-({0,10,14,12})[map])<.01)
    local g2=round(map)
    local a=g2.a
    for i=1,2900 do
        C.predict(a,{x=math.sin(i*.007),z=math.cos(i*.006),dash=i%160==1,yaw=i*.005})
        assert(arena:inside(a.x,a.z,5.8),'edge '..map..' '..i)
        assert(arena:trace(a.x,a.z,0,0,4.79)==1,'collision '..map..' '..i)
        assert(math.abs(arena:height(a.x,a.z)-a.rise)<.0001)
    end
    print('PASS bounds, collision, pickups and terrain',map,low,high)
end
local function fixture(rid)
    local g=round(2,rid)
    g.a.x=-14;g.a.z=19;g.b.x=-14;g.b.z=-34
    g.arena:clip(g.a);g.arena:clip(g.b)
    local f,b=g.arena:trace(-14,19,0,-53,0)
    assert(f<1 and b.slot)
    return g,b
end
for gun=1,4 do
    local g,b=fixture(gun)
    local view=Net.view(C,2,kit(2,gun),kit(2),2)
    for i=1,740 do
        Net.duelStep(C,g,{fire=true},{})
        if g.arena.damage[b.slot]==0 then break end
        assert(g.b.hp==1000)
    end
    assert(g.arena.damage[b.slot]==0,'weapon '..gun)
    Net.receive(view,2,Net.snapshot(g))
    assert(view.arena.damage[b.slot]==0 and C.sight(view.b,view.a)==1)
    assert(round(2).arena.damage[b.slot]==108)
    assert(g.arena:trace(-14,19,0,-53,0)==1)
    for _=1,520 do Net.duelStep(C,g,{z=1},{}) end
    assert(g.a.z<-15)
    print('PASS server destruction, remote cover and passage',gun)
end
local g,b=fixture(1)
g.a.z=7
for i=1,88 do Net.duelStep(C,g,{punch=i==1},{}) end
assert(g.arena.damage[b.slot]==0 and g.b.hp==1000)
g,b=fixture(1)
g.scrap[1].x=-14;g.scrap[1].z=15
for i=1,170 do Net.duelStep(C,g,{grab=i==1 or i==32},{}) end
assert(g.arena.damage[b.slot]==0,'thrown scrap')
print('PASS melee and thrown steel, damage isolated to first obstruction')
local l,r={Name='A'},{Name='B'}
local log={}
local hub=Hub.new(C,Net,function(p,k,id,...) if k=='prepare' then log[p]={...} end end)
assert(not Hub.loadout(kit(0)) and not Hub.loadout(kit(5)) and not Hub.loadout(kit(0/0)))
for _,v in {{1,1},{2,2},{3,3},{4,4},{4,2}} do
    hub:message(l,'join',0,kit(v[1]));hub:message(r,'join',0,kit(v[2]))
    local m=hub.links[l];local id=m.map
    assert((id==v[1] or id==v[2]) and log[l][5]==id and log[r][5]==id)
    m.phase='over';m.votes={}
    if id==2 then m.g.arena:set(1,0) end
    for _,p in {l,r} do hub:message(p,'again',m.id) end
    assert(m.map==id and m.phase=='loading' and (id~=2 or m.g.arena.damage[1]==108))
    hub:remove(l)
end
print('PASS both seat assignments, mixed map choices and rematch restoration')
for map=1,4 do
    for bot=1,4 do
        local sim=C.new(2,1,1,bot,map)
        for i=1,2400 do
            C.step(sim,{});table.clear(sim.events)
            if sim.a.hp<1000 then break end
        end
        print('bot contact',map,bot,math.floor(sim.time*10)/10,sim.a.hp)
        assert(sim.a.hp<1000,'bot route '..map..'/'..bot..' at '..sim.b.x..','..sim.b.z)
    end
end
