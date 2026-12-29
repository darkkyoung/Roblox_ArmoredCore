local C=require('../src/Combat')
local Old=require('../build/Base08')
local ticks=0
local function compare(m,n)
    for k,v in n do
        if type(v)=='number' or type(v)=='boolean' then assert(v==m[k],k) end
    end
end
for f=1,4 do
    for t=1,4 do
        for r=1,4 do
            local kit={f,t,r}
            local a=C.duel(kit,kit)
            local old=Old.duel(kit,kit)
            for i=1,720 do
                local p={yaw=0,z=i<340 and 1 or 0,dash=i==35,fire=i<160,punch=i>=340 and i%55==11}
                local q={yaw=math.pi,z=i<330 and 1 or 0,guard=i>270 and i<415,fire=i<120,punch=i>420 and i%73==19}
                Old.step(old,p,q);C.step(a,p,q)
                compare(a.a,old.a);compare(a.b,old.b)
                assert(a.stop==old.stop and a.result==old.result and a.time==old.time)
                ticks+=1
                if old.result then break end
            end
        end
    end
end
print('PASS v0.8 flat aim replay, all 64 kits, ticks',ticks)
for r=1,4 do
    for _,pitch in {-1.1,0,1.1} do
        for _,melee in {false,true} do
            local kit={2,r,r}
            local g=C.duel(kit,kit)
            g.b.z=melee and 36 or 16
            for i=1,180 do C.step(g,{yaw=0,pitch=pitch,fire=not melee,punch=melee},{}) end
            assert((g.b.hp<1000)==(pitch==0),tostring(r)..' '..tostring(melee)..' '..pitch)
        end
    end
end
print('PASS pitch down, level and up with all 8 weapons')
