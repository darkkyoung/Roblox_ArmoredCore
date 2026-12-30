-- Add an instance tree and pivots to the existing CPU doubles.
local rawNew=Instance.new
vec.__div=function(a,k)return a*(1/k)end
local tree={}
local meta={}
local function children(s)
    local t={}
    for _,v in tree[s] or {} do if v.Parent==s then table.insert(t,v) end end
    return t
end
function meta:__index(k)
    if k=='Parent' then return self._parent end
    if k=='Position' and self.CFrame then return self.CFrame.Position end
    if k=='GetChildren' then return children end
    if k=='FindFirstChild' or k=='WaitForChild' then return function(self,key)
        for _,d in children(self) do if d.Name==key then return d end end
    end end
    if k=='GetPivot' then return function(o)
        if o.PrimaryPart then return o.PrimaryPart.CFrame end
        if o.pivot then return o.pivot end
        local p=v(0,0,0)
        local n=0
        for _,child in children(o) do
            if child.ClassName=='Part' and child.CFrame then p+=child.CFrame.Position;n+=1 end
        end
        return cf(p/math.max(1,n))
    end end
    if k=='PivotTo' then return function(o,p)
        local base=o:GetPivot()
        for _,child in children(o) do
            if child.ClassName=='Part' and child.CFrame then child.CFrame=child==o.PrimaryPart and p or p*base:ToObjectSpace(child.CFrame) end
        end
        o.pivot=p
    end end
    if k=='GetDescendants' then return function(o)return children(o)end end
    if k=='IsA' then return function(o,cls)return cls==o.ClassName or cls=='BasePart' and o.ClassName=='Part' end end
    if k=='Clone' then return function(o)
        local m=Instance.new(o.ClassName)
        for _,a in {'Name','CFrame','Color','Size','Transparency','Material','Shape','Mesh'} do m[a]=rawget(o,a) end
        for _,ch in children(o) do
            local copy=ch:Clone();copy.Parent=m
            if ch==o.PrimaryPart then m.PrimaryPart=copy end
        end
        return m
    end end
    if k~='CFrame' then return self:FindFirstChild(k) end
end
function meta:__newindex(k,v)
    if k=='Parent' then
        rawset(self,'_parent',v)
        if v then tree[v]=tree[v] or {};table.insert(tree[v],self) end
    else rawset(self,k,v) end
end
Instance.new=function(cls)
    local o=rawNew(cls)
    o.Destroy=function(obj)obj.Parent=nil end
    if cls=='Part' then o.Transparency=0 end
    return setmetatable(o,meta)
end
UDim2.new=noop
local rs=services.ReplicatedStorage
for k in modules do rs[k]=k end
workspace.CurrentCamera.WorldToViewportPoint=function(_,p)return v(620,370,1),true end
local function make()
    local m=Instance.new('Model')
    for _,name in {'Hull','Head','Gun','Rotor','Drive','Ram','BootR','ArmL','ArmR','ThighL','ThighR','ShinL','ShinR','BootL'} do
        local n=Instance.new('Model');n.Name=name;n.Parent=m
        local joint=Instance.new('Part');joint.CFrame=cf();joint.Name='Joint';joint.Transparency=1;joint.Parent=n
        local piece=Instance.new('Part');piece.Name=name;piece.Parent=n;piece.Mesh=name
        piece.CFrame=cf();piece.Size=v(1,1,1)
    end
    return m
end
workspace.BulkMoveTo=function(_,pieces,frames)
    assert(#pieces==14 and #frames==14)
    for i,p in pieces do p.CFrame=frames[i] end
end
local function fittings(root)
    for _,socket in root.Sockets:GetChildren() do
        local item=Instance.new('Part');item.Name=socket.Name;item.Mesh=socket.Name
        item.CFrame=socket.Origin.CFrame;item.Size=v(1,1,1);item.Parent=socket
        for _,p in socket:GetChildren() do if p.Name=='Proxy' then p:Destroy() end end
    end
end
modules.Boarding.prepare({fittings=fittings},modules.CargoDeck.part)
local saved=1
local finalSaves=0
local images,inside,frozen=0,false,false
local args={player={WaitForChild=noop},template=make(),launcher=make(),enemy=make(),scout=make(),Rig=modules.Rig,
 panel={show=noop,update=noop},input=input,loader={fittings=fittings},finish={},play=noop,
 sparks=noop,puff=noop,event=noop,fx=noop,camera=function(_,_,_,view) images+=1;inside=view end,freeze=function(v) frozen=v end,save=function(n) saved=n;if n==5 then finalSaves+=1 end end}
args.chief=make()
local story=modules.Prologue.start(args,1)
local sim=story.state
local function frame(n) for _=1,n do story:frame(1/30) end end
local function send(k,down)
    story:key({KeyCode=k,UserInputType=k=='fire' and 'MouseButton1' or k=='guard' and 'MouseButton2' or 'Keyboard'},down)
end
frame(250);send('W',true);frame(330);send('W',false)
send('W',true);frame(125);assert(sim.wait=='claw')
local function checkFreeze(view)
    local before,clock=images,sim.g.time
    frame(18)
    assert(before>0 and images==before and inside==view and frozen and clock==sim.g.time)
end
checkFreeze(true)
send('fire',true);frame(34);assert(sim.debris.open)
send('W',false);send('fire',false)
local a=sim.g.a
assert(a.hp==650)
a.x=0;a.z=-544;frame(3);send('fire',true);frame(35);send('fire',false)
assert(sim.repaired and a.hp==1000)
a.z=-700;a.x=0;frame(200);assert(saved==2)
send('F',true);frame(2);assert(a.rid==1 and sim.ammo==10)
send('V',true);frame(2);assert(not inside)
a.z=-826;a.x=0;frame(75)
send('E',true);frame(10);assert(a.carry)
send('E',false);send('E',true);frame(35);assert(not a.carry)
assert(sim.actors[2].hp==0)
for _,b in sim.actors do b.hp=0 end
frame(2);assert(sim.rangeClear)
a.z=-924;a.x=0;frame(25);assert(saved==3 and not sim.wait and sim.chief.z<modules.Distress.z(660))
frame(311);assert(sim.wait=='dash' and sim.rushed)
checkFreeze(false)
send('Q',true);frame(2);assert(sim.wait=='dash')
send('P',true);send('guard',true);frame(3);assert(sim.wait=='dash')
send('P',true)
send('D',true);send('LeftShift',true);frame(1);assert(a.dash>0 and a.vx>0)
send('D',false);frame(85);assert(sim.wait=='guard');checkFreeze(false)
send('guard',true);frame(4);assert(a.guard)
send('guard',false);frame(6)
send('V',true);send('F',true);frame(2)
send('fire',true);frame(4);assert(sim.wait=='track');checkFreeze(true)
send('Q',true);frame(5);assert(not sim.wait and a.rid==1)
sim.chief.hp=1
sim.chief.z=a.z-13;sim.chief.x=a.x;sim.chief.vx=0;sim.chief.vz=0;sim.chief.guard=false
frame(20)
assert(sim.phase=='relief' and not sim.exit.open)
frame(122);assert(not sim.wait and not sim.actors[#sim.actors].arrival)
story:close()
services.Lighting.Air={Density=.27,Haze=1.44}
services.Lighting.ClockTime=14.2
story=modules.Prologue.start(args,4)
story.state.g.a.x=16;story.state.g.a.z=modules.Distress.z(modules.Distress.apron)
local lastHero,previous
local originalDraw=modules.Rig.draw
modules.Rig.draw=function(r,a,...)
    if a.id==1 then lastHero=a;previous=(previous or 0)+1 end
    return originalDraw(r,a,...)
end
frame(234);assert(services.Lighting.ClockTime==0)
local parked=previous
frame(366)
assert(parked==previous and lastHero.x<100 and finalSaves==0,'hero appeared before separation')
frame(22)
assert(lastHero.x==3300 and math.abs(lastHero.rise-940)<.15,'hero missing after hatch')
frame(185)
local locked=lastHero.z
frame(74)
assert(math.abs(locked-lastHero.z)<.01 and math.abs(locked+2719.75)<.1)
frame(34)
modules.Rig.draw=originalDraw
assert(not story.complete and saved==5 and finalSaves==1)
local function findReport()
    for i=#created,1,-1 do
        local f=created[i]
        if f.Name=='AfterAction' then return f end
    end
    error('No AfterAction')
end
local active=findReport()
assert(active.Report.Mission.Text=='조난 신호' and active.Report.RemainingArmor.Text=='100%')
assert(active.Report.ClockLabel.Text=='재개 후 임무 시간')
assert(input.MouseIconEnabled and input.MouseBehavior==Enum.MouseBehavior.Default)
frame(23);assert(not story.complete)
active.Report.Hangar.Activated.fn();assert(story.complete)
story:close()
assert(services.Lighting.ClockTime==14.2 and services.Lighting.Air.Density==.27)
story=modules.Prologue.start(args,4)
story.state.g.a.x=16;story.state.g.a.z=modules.Distress.z(modules.Distress.apron)
story.state.g.a.hp=423
frame(173);send('Space',true);frame(1);assert(not story.complete and saved==5)
assert(findReport().Report.RemainingArmor.Text=='42%')
send('Space',false);frame(2);send('Return',true);assert(story.complete)
story:close();assert(services.Lighting.ClockTime==14.2 and services.Lighting.Air.Haze==1.44)
for _,at in {1,126,230,459,560,619,806} do
    story=modules.Prologue.start(args,4)
    story.state.g.a.x=16;story.state.g.a.z=modules.Distress.z(modules.Distress.apron)
    frame(at);send('Space',true);frame(3);assert(not story.complete)
    assert(findReport().Report.Hangar and services.Lighting.ClockTime>17)
    send('Space',true);assert(story.complete)
    story:close();assert(services.Lighting.ClockTime==14.2)
end
print('PASS landing, report, actual armour, hangar click, Space/Return, direct skip and interrupted descent')
story=modules.Prologue.start(args,1)
send('Space',true);frame(2);send('W',true);frame(64);send('Space',true);frame(4)
assert(story.state.g.time>0 and inside);story:close()
story=modules.Prologue.start(args,3)
send('Space',true);frame(230);assert(story.state.wait=='dash')
story:close()
print('PASS chapter playback, both views, 3 conditional guides, pause, skip, restored lighting')
-- The same shared entry runs on either side of the network duel. Skip goes
-- directly to the final pose without replaying a burst of all twelve cues.
for _,seat in {1,2} do
    local who=modules.Combat.duel({2,1,1},{2,1,1})
    local actor=seat==1 and who.a or who.b
    local rig=modules.Rig.new(make(),false)
    local start=cf(actor.x,0,actor.z)*CFrame.Angles(0,-actor.yaw,0)
    local sounds=0
    local function sound()sounds+=1 end
    local movie=modules.Boarding.new(start,args.player,modules.CargoDeck.part,sound,rig,actor)
    for i=0,189 do movie.step(i/30) end
    assert(sounds>=10 and rig.inside)
    local eye=workspace.CurrentCamera
    assert(math.abs(eye.CFrame.LookVector.Z-(seat==1 and -1 or 1))<.001)
    assert((rig.eye-eye.CFrame.Position).Magnitude<.02)
    modules.Boarding.inset(eye)
    for _,strut in modules.Boarding.instruments do
        assert(strut.Parent==workspace)
        local localFrame=eye.CFrame:ToObjectSpace(strut:GetPivot())
        assert(math.abs(localFrame.Position.X)>1.5 and localFrame.Position.Z<0)
    end
    modules.Boarding.inset(nil);movie.close()
    sounds=0
    movie=modules.Boarding.new(start,args.player,modules.CargoDeck.part,sound,rig,actor)
    movie.step(modules.Boarding.duration);movie.close()
    assert(not rig.inside and not rig.clip and sounds==0)
end
for name,c in modules.Motion do
    if name~='fps' then
        for _,row in c do assert(#row==15) end
    end
end
print('PASS shared boarding for duel seats 1 and 2, cockpit handoff, skip and motion tracks')

-- Exercise the fitted (non-proxy) deck layout via the same client functions.
-- Real mesh buffers and allocation limits are checked separately in skin083.
do
    local D,Deck=modules.Distress,modules.CargoDeck
    local sim=D.start(modules.ShipMotor,1)
    local totals={}
    local function detail(key,parent,pose)
        totals[key]=(totals[key] or 0)+1
        local offset=v(.04,.07,.16)
        local p=Deck.part(parent,key,pose*cf(offset),1,1,1,'273849')
        function p:IsA(cls) return cls=='MeshPart' or cls=='BasePart' end
        function p:SetAttribute(k,val) self[k]=val end
        function p:GetAttribute(k) return self[k] end
        return p,offset
    end
    local o=Deck.build(D,sim,{fittings=fittings,detail=detail},make())
    assert(#o.cover==6 and #o.arms==2 and totals.ServoArm==2 and totals.ServoBase==2)
    assert(totals.Manifold>0 and totals.Fracture>0 and totals.Shrapnel>=12)
    local pods=0
    for _,item in o.root.Sockets:GetChildren() do
        if item.Name=='EscapePod' then
            pods+=1
            assert(item.EscapePod.Size.X==2)
        end
    end
    assert(pods==6)
    assert(o.hatches.shop.m.Stencil.Transparency==1 and not o.hatches.shop.m.Stencil.CanQuery)
    for _,arm in o.arms do
        local goal=arm[2]+v(1.2,-1.4,0)
        Deck.drive(arm,goal)
        assert((arm[1].PrimaryPart.Position-goal.Position).Magnitude<.001)
        assert(math.abs((arm[5].Position-arm[4]).Magnitude*2-arm[5].Size.X)<.001)
    end
    for _,entry in o.cover do
        local player={x=entry.x,z=entry.z+14}
        local cargo=entry.model[entry.model.Name]
        local eye=v(entry.x,10,entry.z-3)
        Deck.clearView(o,eye,player,true)
        assert(cargo.LocalTransparencyModifier==.83 and not entry.model.Origin.LocalTransparencyModifier)
        Deck.clearView(o,eye,player,false)
        assert(cargo.LocalTransparencyModifier==0)
    end
    for _,p in sim.loot do assert(Deck.loot(o,p).Kit) end
    local suit=Deck.soldier(o)
    local m={id=3,x=6,z=10,yaw=0,infantry=true,arrival=0}
    Deck.trooper(suit,m,0)
    assert((suit.LegL.Position-v(5.4,1.07,10.16)).Magnitude<.0001)
    m.arrival=2;m.walk=.87
    Deck.trooper(suit,m,0)
    assert(math.abs(suit.LegL.Position.Z-suit.LegR.Position.Z)>.8)
    local sparks,puffs=0,0
    local fx={sparks=function()sparks+=1 end,puff=function()puffs+=1 end}
    m.infantry=false
    local previous=totals.Shrapnel
    for _,age in {0,.1,.54,4} do Deck.burn(o,m,make(),age,fx) end
    assert(totals.Shrapnel==previous+1 and sparks==1 and puffs==2)
    o.root:Destroy()
    print('PASS fitted chapter deck, 6 cover fades, weld anchors, supplies, articulated infantry, wreck FX and 6 pod mounts')
end
do
    local root=Instance.new('Model')
    local beam=modules.CargoDeck.part(root,'Beam',cf(0,13,10)*CFrame.Angles(0,.48,0),16,2,2,'976332')
    beam.LocalTransparencyModifier=.12
    local sight=modules.CargoDeck.sight(root)
    sight(v(0,17,20),v(0,9,0))
    assert(beam.LocalTransparencyModifier==1)
    sight(v(18,17,20),v(18,9,0))
    assert(beam.LocalTransparencyModifier==.12)
    sight(v(0,13,10),v(0,9,0))
    assert(beam.LocalTransparencyModifier==1)
    sight()
    assert(beam.LocalTransparencyModifier==.12)
    print('PASS oblique unqueryable beam and near lens fade, ray exit, first-person restoration')
end
