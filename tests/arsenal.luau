local C=require('../src/Combat')
local old=require('../build/OldCombat')
local ticks=0
for n=1,20 do
    local l,r=old.new(),C.new(2,1,1)
    -- Replay the old AI's exact input stream on a D07 with the v0.5 bot stats.
    -- This isolates changes to the duel itself from the new opponent decisions.
    local b=r.b; b.profile=nil
    b.frame=table.clone(b.frame);b.frame.speed=16
    b.tool=table.clone(b.tool);b.tool.dmg=172;b.tool.cd=1.72
    b.gun=table.clone(b.gun);b.gun.dmg=14;b.gun.cd=.19
    for i=1,6000 do
        local u={x=math.sin(i*.003*n),z=math.cos(i*.007),yaw=n+i*.002,guard=i%350<48,
            dash=i%149==0,punch=i%97==4,fire=i%120>34}
        old.step(l,u);C.step(r,u,l.recorded)
        for _,k in {'a','b'} do
            for key,value in l[k] do if type(value)~='table' then assert(r[k][key]==value,key) end end
        end
        assert(l.result==r.result and l.time==r.time and l.stop==r.stop and #l.events==#r.events)
        for j,e in l.events do
            assert(e.kind==r.events[j].kind and e.v==r.events[j].v)
        end
        table.clear(l.events);table.clear(r.events)
        ticks+=1
        if l.result then break end
    end
end
print('PASS v0.5 D07/M01/R01 matched inputs and target stats, exact replay',ticks)
local function test(m,r,dist,cover)
    local g=C.new(2,m,r)
    g.b.z=48-dist
    if cover then g.a.x=40;g.b.x=40 end
    local counts={}
    for i=1,105 do
        C.step(g,{fire=i==1 and r~=nil,punch=i==1 and m~=nil})
        for _,e in g.events do
            if e.a==g.a then counts[e.kind]=(counts[e.kind] or 0)+1 end
        end
        table.clear(g.events)
    end
    return counts,1000-g.b.hp
end
for r=1,4 do
    local _,damage=test(nil,r,42,true)
    assert(damage==0,'cover '..r)
    local events,hp=test(nil,r,14)
    if r==1 then assert(events.gun==1 and hp==19)
    elseif r==2 then assert(events.gun==3 and hp==123)
    elseif r==3 then assert(events.pellet==7 and hp==203)
    else assert(events.launch==4 and events.blast==4 and hp>0) end
    print('PASS ranged',r,hp)
end
for m=1,4 do
    local events,hp=test(m,nil,13)
    assert(events.ram==(m==3 and 3 or 1) and hp>0)
    print('PASS melee',m,hp)
end
local g=C.new(2,1,2)
C.step(g,{fire=true})
for i=1,60 do C.step(g,{cancel=i==1}) end
assert(g.b.hp==959)
print('PASS burst cancellation')
