-- The escape bay, orbital miniature, and full-size landing pad are distinct sets.
-- All props belong to this chapter. Restore the player's lighting even on abort.
local F={duration=19.26}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi=math.sin,math.cos,math.pi
local function group(root,name)
    local m=Instance.new('Model');m.Name=name;m.Parent=root;return m
end
function F.new(deck,part,h,a,rig,hero,gui)
    local dir=require(game:GetService('ReplicatedStorage'):WaitForChild('Direction'))
    local ease=dir.ease
    local start=C(a.x,0,a.z)
    local beginYaw=a.yaw
    local gap=math.sqrt((16-a.x)^2+(-1203-a.z)^2)
    local bay=C(16,0,-1203)
    local world=group(deck.root,'Descent')
    local orbit=group(world,'Exosphere')
    local pad=group(world,'Wadi')
    local space=C(0,2700,-2490)
    local ground=C(3300,940,-2740)
    local function steel(root,key,cf,w,y,d,color,lit)
        return part(root,key,cf,w,y,d,color,lit)
    end
    local function sky(key,cf,w,y,d,c,lit)
        return steel(orbit,key,space*cf,w,y,d,c,lit)
    end
    local function globe(key,cf,size,color,alpha)
        local p=sky(key,cf,size,size,size,color,true)
        p.Shape=Enum.PartType.Ball;p.Transparency=alpha or 0
    end
    local rng=Random.new(718)
    -- Enclose the entire lens sweep, including the oblique chase close-up.
    for _,side in {-1,1} do
        sky('Void',C(0,0,780*side),1570,1570,5,'030610',true)
        sky('Void',C(780*side,0,0),5,1570,1570,'030610',true)
        sky('Void',C(0,780*side,0),1570,5,1570,'030610',true)
    end
    for i=1,346 do
        local d=rng:NextNumber(.28,1.48)
        sky('Star',A(0,-1.86+rng:NextNumber(0,3.72),0)*C(0,rng:NextNumber(-473,430),-652),d,d,.3,i%7==0 and 'FFD497' or '9DACD3',true)
    end
    local center=C(-73,-927,-398)
    globe('Terminator',center,1610,'5799DD',.84)
    globe('Mesosphere',center,1597,'A2DDFF',.55)
    globe('Surface',center,1584,'214670',0)
    for i=1,29 do
        sky('Cloud band',center*A(.13+i%4*.053,0,(i-15)*.032)*C(0,793,0),rng:NextNumber(12,43),.9,4,'6599AE',true).Transparency=.34
    end
    local freighter=deck.carrier:FindFirstChild('Freighter')
    if freighter then
        local mesh=freighter:Clone()
        mesh.Size=mesh.Size*21
        mesh.CFrame=space*C((freighter.Position-deck.carrier.Origin.Position)*21)
        mesh.Parent=orbit
    else
        sky('Spine',C(),264,28,36,'333E50')
        for j=-3,3 do
            sky('Freight',C(j*26,-3,0),23,29,63,j%2==0 and '9D4624' or '667381')
            sky('Clamp',C(j*26,-6,32),17,10,2,'242C38')
        end
        sky('Prow',C(-118,6,0)*A(0,0,.16),40,34,55,'68707B')
        sky('Tower',C(77,22,0),21,32,27,'444C59')
        sky('Bridge',C(77,39,0),42,6,35,'8193A7')
    end
    local rim=sky('Hull lighting',C(8,-12,47),.15,.15,.15,'FFC799',true)
    local source=Instance.new('PointLight');source.Range=58;source.Brightness=3;source.Color=Color3.fromHex('FCC190');source.Parent=rim
    for j=-3,3 do
        sky('Bay strip',C(j*26,.7,35.25),13,.61,.38,'FFBE77',true)
        sky('Bay ramp',C(j*26,-21,17),16,.75,12,'151D28')
        sky('Lower beacon',C(j*26,-21.5,23),13,.54,.48,'75FFFF',true)
    end
    for _,side in {-1,1} do
        for _,y in {-9.66,13.65} do
            for i=0,4 do
                local width=19-i*3
                local exhaust=sky('Ion exhaust',C(155+i*7,y,side*24.36),13,width,width,'67C5FF',true)
                exhaust.Shape=Enum.PartType.Cylinder;exhaust.Transparency=.12+i*.18
            end
        end
    end
    -- The door closes on an illuminated crosshead and two independent clamps.
    local function gate(parent,leaf,at)
        local details={}
        local function mount(cf,w,h,d,color,lit)
            local obj=steel(parent,'Pressure seal',leaf.CFrame*cf,w,h,d,color,lit)
            table.insert(details,{obj,cf,h})
        end
        for _,side in {-1,1} do
            mount(C(side*6.8,0,0),1.22,16.21,1.44,'28333B')
            mount(C(side*5.66,0,0),.23,15.86,1.32,'E6DDC0')
            for j=-2,2 do
                mount(C(side*6.73,j*2.89,0),1.92,.75,1.61,'4D5960')
                mount(C(side*6.73,j*2.89,0),.64,.25,1.78,'FFE0AB',true)
            end
            mount(C(side*2.67,-.28,0)*A(0,0,side*.32),1.2,7.63,1.37,'7D371E')
            mount(C(side*2.44,4.3,0),4.64,.32,1.49,'A8F3FF',true)
            mount(C(0,side*6.33,0),10.6,1.28,1.46,'364655')
        end
        mount(C(0,.95,0),9.4,1.76,1.52,'1C2730')
        for j=-3,3 do mount(C(j*1.18,.95,0)*A(0,0,-.29),.66,1.15,1.54,'C79143') end
        mount(C(0,3.2,0),8,.58,1.54,'17222D')
        local function adjust(pos,open)
            open=open or 0
            local h=math.max(.02,17*(1-open))
            if open>0 then
                leaf.Size=V(15.7,h,1)
                leaf.Transparency=open>=.999 and 1 or 0
            end
            leaf.CFrame=pos*C(0,8.5*open,0)
            for _,r in details do
                local obj,f=r[1],r[2]
                if open>0 then
                    local y=f.Position.Y
                    local height=math.max(0,math.min(r[3],8.5-y+r[3]*.5-17*open))
                    obj.Transparency=height<.05 and 1 or 0
                    obj.Size=V(obj.Size.X,math.max(.02,height),obj.Size.Z)
                    obj.CFrame=pos*C(0,17*open+(height-r[3])*.5,0)*f
                else obj.CFrame=pos*f end
            end
        end
        adjust(at)
        return adjust
    end
    local closeBay=gate(world,deck.podDoor,bay*C(0,24,11))
    for _,side in {-1,1} do
        for j=1,6 do
            steel(world,'Rail',bay*C(3.7*side,1.1+j*2.7,-5.78),6.45,1.12,.61,'263138')
            steel(world,'Lock',bay*C(4.15*side,1.1+j*2.7,-5.39),2.75,.22,.19,'E4A74C',true)
        end
        steel(world,'Guide',bay*C(.29*side,10,-5.37),.25,16,.44,'101925')
    end
    local pods={}
    local podTemplate=deck.root.Sockets:FindFirstChild('EscapePod')
    for j=-2,2 do
        local model=podTemplate:Clone()
        model.Name='Forge lifeboat';model.Parent=world
        local door=steel(model,'Seal',C(),15.7,17,1,'A85424')
        local hatch=gate(model,door,model:GetPivot()*C(0,8.5,10))
        local jets={}
        local function mount(cf,w,y,d,c,lit)
            local item=steel(model,'Skirt',model:GetPivot()*cf,w,y,d,c,lit)
            return item
        end
        for _,side in {-1,1} do
            mount(C(side*6.94,8.4,10.6),.39,16,1,'5F6E79')
            mount(C(side*6.94,8,11.109),.27,14,.11,'FFBD60',true)
            for k=1,4 do
                local jet=mount(C(side*9.75,-1-k*1.3,-3),3-.54*k,4,3-.54*k,k==1 and 'AFF5FF' or 'FF9041',true)
                jet.Shape=Enum.PartType.Ball
                table.insert(jets,{jet,k})
            end
            mount(C(side*8.7,15,-2.7),1.6,8,3.4,'5D6D80')
        end
        mount(C(0,16,10.2),11,.52,.86,'E5F9FF',true)
        if j==0 then
            mount(C(0,16.8,10),15.85,1.2,1.7,'313841')
            mount(C(0,14.7,3),4.56,.37,1.54,'FFD69C',true)
            mount(C(0,15.46,3),5.84,1.19,2.27,'2D3035')
            mount(C(0,18.23,3),2.33,4.6,1.84,'464450')
            for _,side in {-1,1} do
                mount(C(side*7.74,8,9.79),1.24,16,1.9,'303237')
                mount(C(side*8.51,2,9.4),2.63,4.1,3.25,'65503C')
                mount(C(side*8.5,2.51,11.05),2,.34,.25,'E38941',true)
            end
        end
        local flames=mount(C(0,.4,0),19,4,18,'FD732D',true)
        flames.Shape=Enum.PartType.Ball
        local trail=Instance.new('ParticleEmitter')
        trail.Texture='rbxasset://textures/particles/smoke_main.dds';trail.LockedToPart=false
        trail.Lifetime=NumberRange.new(.14,.46);trail.Speed=NumberRange.new(14,28)
        trail.Color=ColorSequence.new(Color3.fromHex('FFDB92'),Color3.fromHex('D45028'))
        trail.Size=NumberSequence.new(13,4);trail.Transparency=NumberSequence.new(.25,1)
        trail.LightEmission=.96;trail.Rate=0;trail.Parent=flames
        table.insert(deck.smoke,trail)
        local node={}
        function node.retire() model:Destroy() end
        function node.move(at,open,heat,power,dt)
            model:PivotTo(at)
            if open>0 then hatch(at*C(0,8.5,10),open) end
            flames.Transparency=1-.85*heat
            trail.Rate=heat*92
            for _,pair in jets do pair[1].Transparency=1-power*(1-pair[2]*.15) end
        end
        pods[j]=node
        node.move(space*C(j*26,-45,17),0,0,0,0)
    end
    local function groundProp(name,cf,w,y,d,c,lit)
        return steel(pad,name,ground*cf,w,y,d,c,lit)
    end
    local sand=groundProp('Ochre',C(0,-2,0),1180,4,1180,'BB8860')
    sand.Material=Enum.Material.Sand
    for i=1,91 do
        local phi=i*2.4
        local r=rng:NextNumber(112,354)
        local w=rng:NextNumber(15,69)
        local height=47+(r-105)*.64
        if math.abs(sin(phi))<.57 then height*=.29 end
        local rock=groundProp('Strata',A(0,phi,0)*C(0,-8,r)*A(-.26,.2,i*.12),w,height,w*1.14,
            ({'633D34','814A3C','AF7653','A66750'})[1+i%4])
        rock.Material=Enum.Material.Slate
    end
    for i=1,67 do
        local p=groundProp('Shale',A(0,i*2.4,0)*C(0,-.31,31+i%17*4)*A(i*.45,i,.2),1+i%4,1.1+i%3*.55,1+i%6,'87543C')
        p.Material=Enum.Material.Rock
    end
    -- Relay lights, mineral silos and an aerial ore conveyor foreshadow the mine.
    for i=-1,1 do
        local x=i*18-11
        local frame=C(x,0,111+math.abs(i)*12)
        for k=0,4 do
            local silo=groundProp('Silo',frame*C(0,3.45+k*7,0)*A(0,0,pi/2),7,14,14,k%2==0 and '8D755F' or '585356')
            silo.Shape=Enum.PartType.Cylinder
        end
        groundProp('Tower',frame*C(0,39,0),1.1,12,1.1,'322D32')
        groundProp('Signal',frame*C(0,45.67,0),1.7,2,1.7,'FF5323',true)
    end
    for i=0,5 do
        groundProp('Pylon',C(20+i*16,8,95),2,16,2,'464149')
        groundProp('Marker',C(20+i*16,17.69,95),1.2,.55,1.2,'FFD689',true)
    end
    groundProp('Ore line',C(55,16,95),108,3,4,'4B4C4C')
    groundProp('Ore trim',C(55,16.5,92.8),108,.56,.54,'E28D3C')
    local sun=groundProp('Moon',C(-139,112,441),119,119,119,'FFF0D3',true)
    sun.Shape=Enum.PartType.Ball;sun.Transparency=.29
    for j=1,7 do
        local at=C(68,0,128)
        groundProp('Crane',at*C(0,j*6-1.5,0),4,9,5,'663F2A')
        groundProp('Safety',at*C(0,j*6+2,0),4.3,.42,5.3,'D39C52')
        groundProp('Truss',at*C(j*4,43,0)*A(0,0,j%2==1 and -.73 or .73),1,6,2,'9E6943')
        if j==7 then groundProp('Sign',at*C(0,47,0),2.3,1,2,'FF5836',true) end
    end
    groundProp('Boom',C(80,46,128),47,1.4,4,'6B4740')
    -- The mine on the far rim is also visible behind the open lifeboat.
    -- A broken berm keeps the foreground separate from the flat sand.
    for i=1,36 do
        local a=i*pi/18
        local r=12.8+rng:NextNumber(0,2.2)
        if cos(a)>.75 then continue end
        local rock=groundProp('Impact berm',A(0,a,0)*C(0,.02,r)*A(.16,.15,.09),
            2.9,rng:NextNumber(.45,1.64),rng:NextNumber(2.5,5.1),i%2==0 and '875944' or '996844')
        rock.Material=Enum.Material.Rock
    end
    for j=-1,1 do
        local x=j*23-17
        local rise=({34,53,39})[j+2]
        local cf=C(x,0,-103-math.abs(j)*5)
        local ore=groundProp('Extractor',cf*C(0,rise*.5,0)*A(0,0,pi/2),rise,14,14,'604943')
        ore.Shape=Enum.PartType.Cylinder
        for _,y in {rise-9,rise-2} do
            local band=groundProp('Collar',cf*C(0,y,0)*A(0,0,pi/2),1.48,15,15,'383A3D')
            band.Shape=Enum.PartType.Cylinder
        end
        for _,side in {-1,1} do
            groundProp('Riser',cf*C(side*5.46,rise*.5,4.3),1.12,rise+1,1.68,'4D3D34')
            groundProp('Work light',cf*C(side*5.46,rise-4.1,5.18),.76,1.87,.19,'FFB766',true)
        end
        groundProp('Beacon',cf*C(0,rise+.35,0),.86,.91,.86,'FF6D3C',true)
    end
    for i=0,5 do
        local x=i*18-60
        groundProp('Pier',C(x,11.8,-95),2,23.6,2.2,'574339')
        groundProp('Brace',C(x+3,20,-95)*A(0,0,-.77),1.15,10,1.82,'654939')
    end
    groundProp('Ore conveyor',C(-15,23,-95),111,3.4,4.4,'483838')
    groundProp('Sunward rail',C(-15,24.45,-92.72),111,.52,.23,'C17D4B')
    local sun=groundProp('Dusk',C(139,60,-291),39,39,39,'FFE195',true)
    sun.Shape=Enum.PartType.Ball;sun.Transparency=.08
    -- Keep the wind-blown layer local to the landing set.
    local dust={}
    for i=1,8 do
        local holder=groundProp('Wash',A(0,i*pi/4,0)*C(0,.45,11.6)*A(-.16,0,0),1,1,1,'AE7251')
        holder.Transparency=1;holder.CastShadow=false
        local cloud=Instance.new('ParticleEmitter')
        cloud.Texture='rbxasset://textures/particles/smoke_main.dds'
        cloud.EmissionDirection=Enum.NormalId.Back
        cloud.SpreadAngle=Vector2.new(26,12)
        cloud.Lifetime=NumberRange.new(1.23,2.67);cloud.Speed=NumberRange.new(12,34);cloud.Drag=2.2
        cloud.Color=ColorSequence.new(Color3.fromHex('C48659'),Color3.fromHex('E5BA8E'))
        cloud.Rotation=NumberRange.new(-180,180);cloud.RotSpeed=NumberRange.new(-38,38)
        cloud.Size=NumberSequence.new(4,14);cloud.Transparency=NumberSequence.new(.54,1)
        cloud.LightInfluence=.36;cloud.Rate=0;cloud.Parent=holder
        table.insert(deck.smoke,cloud);table.insert(dust,cloud)
    end
    local function fill(x,y,z,c,range,b)
        local p=groundProp('Bounce',C(x,y,z),.1,.1,.1,c)
        p.Transparency=1;p.CastShadow=false
        local l=Instance.new('PointLight');l.Color=Color3.fromHex(c);l.Range=range;l.Brightness=b;l.Parent=p
        return l
    end
    local wash=fill(0,3,9,'FF8534',34,0)
    fill(2,20,31,'FFDDB3',46,2.05)
    fill(20,14,9,'FF964D',28,2.52)
    fill(0,12,6,'FFAC52',17,1.62)
    local light=game:GetService('Lighting')
    local air=light.Air
    local oldDensity,oldHaze=air and air.Density,air and air.Haze
    local oldColor,oldDecay=air and air.Color,air and air.Decay
    local outside,exposure=light.OutdoorAmbient,light.ExposureCompensation
    local oldTime,oldAmbient=light.ClockTime,light.Ambient
    local self={}
    function self.restore()
        if air then air.Density=oldDensity;air.Haze=oldHaze end
        if air then air.Color=oldColor;air.Decay=oldDecay end
        light.OutdoorAmbient=outside;light.ExposureCompensation=exposure
        light.ClockTime=oldTime;light.Ambient=oldAmbient
    end
    local prev=0
    local parked
    local function angle(at,target,zoom,bump)
        dir.camera(CFrame.lookAt(at.Position,target.Position)*(bump or C()),zoom)
    end
    local function portraitCamera(age)
        local size=workspace.CurrentCamera.ViewportSize
        local factor=math.max(1,1.67*size.Y/math.max(1,size.X))
        local push=ease(age/7)
        angle(ground*C(2.5+.6*push,4.85+.24*push,46.5-.46*push),ground*C(0,7.55,20.25),
            math.deg(2*math.atan(math.tan(math.rad(20.5))*factor)))
    end
    local lastPose=-1
    function self.hold(age,dt)
        portraitCamera(age)
        if age-lastPose<1/30 then return end
        lastPose=age
        rig.clip={0,.061*sin(age*2.27),0,0,-3*ease(age/1.52),0,
            1.5*sin(age*1.5),7*ease(age/1.93),0,0,0,0,-6*ease(age/1.41),0,0}
        rig:draw(parked,math.max(dt,1/30),0,false)
    end
    function self.step(t,dt)
        local skipped=t-prev>.5
        local function cue(u,sound,pitch)
            if not skipped and prev<u and t>=u then h.play(sound,.67,pitch);return true end
        end
        if t<3.35 then
            local move=ease(t/1.42)
            local face=ease((t-1.03)/.96)
            local yaw=beginYaw*(1-ease(t/.44))+pi*face
            local at=start:Lerp(bay,move)*A(0,-yaw,0)
            local jolt=dir.shock(t-2.62,.95)*dir.shock(t-3.06,1.38)
            local actor=table.clone(a)
            actor.x=at.Position.X;actor.z=at.Position.Z;actor.yaw=yaw;actor.pitch=0
            actor.walk=move*gap+face*7
            actor.vx=0;actor.vz=-16*sin(move*pi);actor.punch=0;actor.guard=false
            rig:draw(actor,dt,0,false)
            local view=at*C(0,11.27+.18*sin(move*19),-1.8)*A(-.09*sin(face*pi),0,.025*sin(move*16))
            dir.camera(view*jolt,78+7*ease((t-2.94)/.4))
            closeBay(bay*C(0,24-16*ease((t-2.03)/.59),11))
            cue(.4,'step',.74);cue(.95,'step',.69);cue(1.92,'servo',.88);cue(2.62,'shell',.57);cue(3.06,'crash',.68)
            gui.show(gui.sub,t<2.06 and '04   /   강하 포드 진입' or '고정 완료     •     사출')
            gui.shade.BackgroundTransparency=1-ease((t-3.06)/.29)
        elseif t<9.4 then
            if prev<3.35 then
                hero.Parent=world;rig:cockpit(false)
                if air then air.Density=0;air.Haze=0 end
                light.ClockTime=0;light.Ambient=Color3.fromHex('697893')
            end
            local q=t-3.35
            local centerPod
            for j,node in pods do
                local u=math.max(0,q-math.abs(j)*.29)
                local at=space*C(j*(26+u*3),-44-u*14-u^2*2.77,17+u*11)*A(-.065*u,.21*j+.04*u,.09*sin(u*2+j))
                node.move(at,0,ease((u-3.15)/1.9),0,dt)
                if j==0 then centerPod=at end
            end
            cue(3.54,'air',.6);cue(4.23,'shell',.58);cue(6.6,'air',.54);cue(8,'crash',.53)
            if q<3.36 then
                angle(space*C(82-q*19,-69-q*5,290-q*6),space*C(0,-24-q*12,0),56, A(0,0,-.06+.034*q))
            else
                local u=q-3.36
                angle(centerPod*C(15-u*5,-5,55-u*6),centerPod*C(0,10,0),57+u*4,A(0,0,.18-.16*u)*dir.shock(u-1,.4))
            end
            gui.shade.BackgroundTransparency=ease(q/.36)*(1-ease((t-8.81)/.59))
            if q>4.7 then gui.shade.BackgroundColor3=Color3.fromHex('FFDAAB') end
        else
            if prev<9.4 then
                self.restore()
                orbit:Destroy()
                for j,p in pods do if j~=0 then p.retire() end end
                light.ClockTime=17.58;light.Ambient=Color3.fromHex('645051')
                light.OutdoorAmbient=Color3.fromHex('BC9885');light.ExposureCompensation=-.12
                if air then
                    air.Density=.339;air.Haze=2.41
                    air.Color=Color3.fromHex('FFD0AA');air.Decay=Color3.fromHex('AE7361')
                end
                hero.Parent=deck.root;rig.feet={};rig:cockpit(false)
            end
            -- Residual downward velocity at contact, a damped suspension
            -- stroke, then the ram locks and the shutter retracts.
            local left=math.max(0,12.74-t)
            local impact=math.max(0,t-12.74)
            local stroke=math.exp(-7*impact)*sin(impact*22)
            local alt=left*left*9.1+left*7.8-.64*stroke
            local at=ground*C(-left*left*1.53,alt,-left*left*2.7)*A(-.023*left,.12*left,.038*left-.019*stroke)
            local open=ease((t-13.64)/1.24)
            local jets=ease((t-10.19)/.83)*(1-ease((t-12.73)/.31))
            pods[0].move(at,open,0,jets,dt)
            wash.Brightness=jets*(1-ease(left/1.32))*4.61
            cue(10.31,'air',.71)
            if t>=10.31 and t<11.89 then gui.show(gui.sub,'04   /   역추진 가동') end
            if cue(12.34,'air',.54) then for _,c in dust do c:Emit(4) end end
            if cue(12.74,'crash',.56) then
                for i,c in dust do
                    c:Emit(12)
                    h.puff((ground*A(0,i*.7854,0)*C(0,1,11)).Position,5,2.45)
                end
            end
            cue(12.93,'hammer',.62);cue(13.45,'air',.82)
            cue(13.64,'servo',.72);cue(14.88,'shell',.97)
            local inside=t>=14.04 and t<15.42
            if rig.inside~=inside then rig:cockpit(inside) end
            local walk=ease((t-15.06)/3.74)
            local turn=ease((walk-.33)/.54)
            local stride=walk*20.25+turn*3.15
            local actor=table.clone(a)
            local pose=at*C(9.77*turn,.48*(1-ease((walk-.42)/.16)),20.25*walk)
            actor.x=pose.Position.X;actor.z=pose.Position.Z;actor.rise=pose.Position.Y
            actor.yaw=pi-.72*ease((walk-.29)/.18)+1.02*ease((walk-.71)/.29)
            actor.pitch=0;actor.walk=stride;actor.dash=0
            local speed=10.5*math.sqrt(math.max(0,sin(walk*pi)))
            actor.vx=sin(actor.yaw)*speed;actor.vz=-cos(actor.yaw)*speed
            actor.punch=0;actor.guard=false;actor.flash=0;actor.hurt=0
            rig.clip=dir.sample('Land',t-12.39)
            if skipped then rig.feet={} end
            rig:draw(actor,dt,0,false)
            for _,u in {15.98,16.81,17.49,18.21} do
                if cue(u,'step',.68) and walk>.55 then
                    h.puff(V(actor.x,.43+ground.Position.Y,actor.z),5,1.55)
                end
            end
            if t<11.88 then
                local q=t-9.4
                angle(ground*C(45-q*6.4,12+alt*.62,70-q*7.8),at*C(0,6,0),59-q*3.6,A(0,0,-.068+.024*q))
            elseif t<14.04 then
                local q=t-11.88
                angle(ground*C(-22+q*3,3.45,42-2.9*q),at*C(0,8.55,0),48,dir.shock(t-12.74,1.73))
            elseif inside then
                local look=ease((t-14.04)/1.38)
                dir.camera(ground*C(0,11.69,2.15+look*3.2)*A(0,pi,0)*A(-.23+.34*look,.069*(1-look),0),75-7*look)
            else
                local u=ease((t-15.42)/3.74)
                local size=workspace.CurrentCamera.ViewportSize
                local factor=math.max(1,1.67*size.Y/math.max(1,size.X))
                local view=ground*C(-12+14.5*u,3.25+1.6*u,38+8.5*u)
                local aim=ground*C(0,8.3-.75*u,5+15.25*u)
                angle(view,aim,math.deg(2*math.atan(math.tan(math.rad((51-10*u)/2))*factor)))
                if t>=F.duration then parked=actor;portraitCamera(0) end
            end
            gui.shade.BackgroundColor3=Color3.fromHex('FFDAAB')
            gui.shade.BackgroundTransparency=ease((t-9.4)/.78)
        end
        prev=t
    end
    return self
end
return F
