-- The escape bay, orbital miniature, and full-size landing pad are distinct sets.
-- All props belong to this chapter. Restore the player's lighting even on abort.
local F={duration=13.6}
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
    for i=1,132 do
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
        local function adjust(pos)
            leaf.CFrame=pos
            for _,r in details do r[1].CFrame=pos*r[2] end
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
    local pod={}
    local podTemplate=deck.root.Sockets:FindFirstChild('EscapePod')
    do
        local model=podTemplate:Clone()
        model.Name='Forge lifeboat';model.Parent=world
        local door=steel(model,'Seal',C(),15.7,17,1,'A85424')
        local hatch=gate(model,door,model:GetPivot()*C(0,8.5,10))
        local function mount(cf,w,y,d,c,lit)
            local item=steel(model,'Skirt',model:GetPivot()*cf,w,y,d,c,lit)
            return item
        end
        for _,side in {-1,1} do
            mount(C(side*6.94,8.4,10.6),.39,16,1,'5F6E79')
            mount(C(side*6.94,8,11.109),.27,14,.11,'FFBD60',true)
            mount(C(side*8.7,15,-2.7),1.6,8,3.4,'5D6D80')
        end
        mount(C(0,16,10.2),11,.52,.86,'E5F9FF',true)
        do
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
        function pod.move(at,open,heat)
            model:PivotTo(at)
            if open>0 then
                -- Keep every seal on the same rigid door through separation.
                local u=math.min(1,open/.89)
                local spin=ease(u)
                local y=math.max(8.5+7*u-15.7*u*u,1.12+8.5*cos(spin*pi/2))
                hatch(ground*C(-18*u,y,10+17*u)*A(0,.39*spin,0)*A(-pi/2*spin,0,0))
            end
            flames.Transparency=1-.85*heat
            trail.Rate=heat*92
        end
        pod.move(space*C(0,-45,17),0,0)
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
        angle(ground*C(-7.5+.25*push,4.85+.24*push,46.5-.46*push),ground*C(-9.2,7.55,20.25),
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
        elseif t<5.6 then
            if prev<3.35 then
                hero.Parent=world;rig:cockpit(false)
                if air then air.Density=0;air.Haze=0 end
                light.ClockTime=0;light.Ambient=Color3.fromHex('697893')
            end
            local q=t-3.35
            local at=space*C(0,-13-35*q-12*q*q,-37*q)*A(-.11*q,.085*q,.048*sin(q*5))
            pod.move(at,0,ease((q-.46)/1.3))
            angle(at*C(22-q*7,36-q*8,49-q*6),at*C(0,5,0),58+6*q,A(0,0,.14-.091*q)*dir.shock(q-1.48,.54))
            cue(3.45,'air',.65);cue(4.83,'crash',.52)
            if q>1.8 then gui.shade.BackgroundColor3=Color3.fromHex('FFDAAB') end
            gui.shade.BackgroundTransparency=ease(q/.15)*(1-ease((q-2)/.25))
        else
            if prev<5.6 then
                self.restore()
                orbit:Destroy()
                light.ClockTime=17.58;light.Ambient=Color3.fromHex('645051')
                light.OutdoorAmbient=Color3.fromHex('BC9885');light.ExposureCompensation=-.12
                if air then
                    air.Density=.339;air.Haze=2.41
                    air.Color=Color3.fromHex('FFD0AA');air.Decay=Color3.fromHex('AE7361')
                end
                hero.Parent=deck.root;rig.feet={};rig:cockpit(false)
            end
            local impact=t-7.04
            local left=math.max(0,-impact)
            local alt=left*108-1.08*ease(impact/.055)
            local at=ground*C(-left*8,alt,-left*11)*A(-.053*left,.07*left,.065*left)
            local opening=math.max(0,t-7.85)
            pod.move(at,opening,0)
            wash.Brightness=impact>=0 and 4*math.exp(-7*impact) or 0
            cue(5.71,'air',.6)
            if cue(7.04,'crash',.52) then
                for i,c in dust do
                    c:Emit(14)
                    h.puff((ground*A(0,i*.7854,0)*C(0,1,11)).Position,5,2.45)
                end
            end
            cue(7.12,'hammer',.61);cue(7.68,'air',.87)
            if cue(7.85,'shell',.89) then
                for _,side in {-1,1} do
                    h.sparks((ground*C(7*side,8,11)).Position,16,h.orange,22)
                    h.puff((ground*C(6*side,5,11)).Position,5,1.81)
                end
            end
            if cue(8.74,'crash',.82) then h.puff((ground*C(-18,1,27)).Position,7,2) end
            local walk=ease((t-8.55)/2.6)
            local actor=table.clone(a)
            local pose=ground*C(0,alt+1.14*ease(impact/.055)*(1-ease(walk/.52)),20.25*walk)
            actor.x=pose.Position.X;actor.z=pose.Position.Z;actor.rise=pose.Position.Y
            actor.yaw=pi;actor.pitch=0;actor.walk=walk*20.25;actor.dash=0
            actor.vx=0;actor.vz=walk>=1 and 0 or 11.7*sin(walk*pi)
            actor.punch=0;actor.guard=false;actor.flash=0;actor.hurt=0
            rig.clip=dir.sample('Land',math.max(0,impact+.35)*1.37)
            if skipped then rig.feet={} end
            rig:draw(actor,dt,0,false)
            for _,u in {9.28,9.84,10.39,10.94} do
                if cue(u,'step',.68) and walk>.5 then h.puff(V(actor.x,.43+ground.Position.Y,actor.z),5,1.55) end
            end
            if t<6.67 then
                angle(ground*C(40-left*9,14+alt*1.21,56),at*C(0,5,0),68,A(0,0,-.11*left))
            elseif t<8.58 then
                local jolt=dir.shock(impact,1.86)*dir.shock(t-7.85,.86)
                angle(ground*C(19-4*impact,3.2,46-2*impact),ground*C(0,9+left*48,2),51,jolt)
            else
                -- Root stops at 11.15. Only the dolly moves into report framing.
                local side=ease((t-11.15)/2.45)
                local size=workspace.CurrentCamera.ViewportSize
                local factor=math.max(1,1.67*size.Y/math.max(1,size.X))
                local view=ground*C(12-9*walk-10.5*side,3.25+1.6*walk,41+5.5*walk)
                local aim=ground*C(-9.2*side,8.3-.75*walk,5+15.25*walk)
                angle(view,aim,math.deg(2*math.atan(math.tan(math.rad((51-10*walk)/2))*factor)))
                if t>=F.duration then parked=actor;portraitCamera(0) end
            end
            gui.shade.BackgroundColor3=Color3.fromHex('FFDAAB')
            gui.shade.BackgroundTransparency=ease((t-5.6)/.24)
        end
        prev=t
    end
    return self
end
return F
