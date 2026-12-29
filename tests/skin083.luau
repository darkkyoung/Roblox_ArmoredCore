-- Runs with the actual serialized modules and allocation doubles in smoke.py.
local function assertVarken(rank)
    local frame=Combat.new(rank==1 and 1 or 2,1,1).a
    frame.variant='VK'..rank
    local model=pristine:Clone()
    assert(Brawler.install(model,frame,'9D2630','DDCC9D')=='MESH + PBR + N')
    local unique=0
    for _,x in model:GetChildren() do
        for _,p in x:GetChildren() do
            if p.Name:sub(1,3)==frame.variant then
                assert(p.Name==frame.variant..'_'..x.Name)
                assert(p.material and p.material.NormalMapContent==images[4] and p.material.ColorMapContent==images[5])
                unique+=1
            end
        end
    end
    assert(unique==6)
end
for n=1,3 do assertVarken(n) end
assert(active==0 and peak==1 and live==5)
local keys={'Marine','Greave','Manifold','Fracture','Kit','ServoArm','ServoBase','Shrapnel','Pallet','EscapePod','Freight','Clamp','Bulkhead','Breach','Loom','Dam','Carcass','Husk','Strafe','Peel','CraneFall','Shear','Seal'}
Brawler.preload(keys)
local after=objects
for n=1,3 do assertVarken(n) end
Brawler.preload(keys)
for _,k in keys do
    local parent=obj(k,{})
    for i=1,8 do
        local p,offset=Brawler.detail(k,parent,cf())
        assert(p.Name==k and p.Anchored and not p.CanQuery and not p.CanCollide and p.material.NormalMapContent==images[4])
        assert((p.CFrame.Position-offset).Magnitude<.0001)
        if k=='Marine' or k=='Greave' then assert(p.material.ColorMapContent==images[5]) end
    end
    assert(#parent.raw==8)
end
assert(after==objects and live==5 and active==0 and peak==1)
print('PASS 3 Varken variants, shared tint, 184 warm prop clones, zero extra geometry allocations')
local function element(key)
    for _,v in created do if v.Name==key then return v end end
    error(key)
end
local px,py=.69,.42
local camera=workspace.CurrentCamera
camera.WorldToViewportPoint=function()
    return v(px*camera.ViewportSize.X,py*camera.ViewportSize.Y,31),true
end
local g2=Combat.new()
g2.ship=true;g2.b.name='12 / BREAKER';g2.rounds='12 / 96'
ui:practice(false)
for _,size in {{854,480},{960,720},{1366,768},{1704,700},{1920,1080},{2560,1440}} do
    camera.ViewportSize={X=size[1],Y=size[2]}
    local function pass()
        ui:update(g2,31,true,false,false,false,.016,false,6,false,2,'MESH + PBR + N')
    end
    px=.69;py=.42;pass()
    assert(element('PilotTarget').Visible and element('Rounds').Text=='12 / 96')
    px=.5;py=.5;pass()
    assert(not element('PilotTarget').Visible)
    g2.hideMark=true;px=.64;pass();assert(not element('PilotTarget').Visible)
    g2.hideMark=false
    local scale=math.clamp(math.min(size[1]/1040,size[2]/665),.4,1.33)
    local left,right=element('Foundry'),element('Power')
    local function checkCluster()
        assert(math.abs((.5-left.Position.x)*size[1]-240*scale)<.001)
        assert(math.abs((right.Position.x-.5)*size[1]-240*scale)<.001)
        assert(left.Position.y==.974 and right.Position.y==.974)
        assert(left.Position.x*size[1]+148*scale<size[1]*.5-88*scale)
    end
    checkCluster()
    ui:update(g2,31,false,false,false,false,.016,false,6,false,2,'MESH + PBR + N')
    assert(left.Position.x==.025 and right.Position.x==.975)
    ui:update(g2,31,true,false,false,true,.016,false,6,false,2,'MESH + PBR + N')
    assert(left.Position.y==.952 and right.Position.y==.952)
    pass()
    checkCluster()
    assert(size[1]*.025+255*scale<size[1]*.5-88*scale)
    assert(size[2]*.625+119*scale<size[2]*.98-39*scale)
end
print('PASS 6 HUD sizes, cockpit instruments, view changes, reticle keep-out, guides and pause')
