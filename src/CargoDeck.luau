-- Client-only set. One source of truth for bulkheads, physical limits and camera rays.
local Deck={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local color=Color3.fromHex
local dark,iron,steel,amber,red,cream='1A212A','394452','667481','D87620','FF402A','FFDB9B'
local function group(root,key)
    local o=Instance.new('Model');o.Name=key;o.Parent=root;return o
end
local function box(parent,name,cf,w,h,d,tint,lit)
    local p=Instance.new('Part')
    p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
    p.Size=V(w,h,d);p.CFrame=cf;p.Color=color(tint)
    p.Material=lit and Enum.Material.Neon or Enum.Material.Metal
    p.CastShadow=not lit;p.Parent=parent;return p
end
Deck.part=box
local function lamp(p,tint,r,power)
    local l=Instance.new('PointLight');l.Color=color(tint);l.Range=r;l.Brightness=power;l.Parent=p;return l
end
local function sign(o,cf,w,h,msg,tint)
    -- Painted on a structural surface. No opaque floating backing boards.
    local p=box(o,'Stencil',cf,w,h,.035,dark)
    p.Transparency=1;p.CastShadow=false
    local g=Instance.new('SurfaceGui');g.Face=Enum.NormalId.Back
    g.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize;g.CanvasSize=Vector2.new(math.floor(42*w),math.floor(42*h))
    g.LightInfluence=.34;g.MaxDistance=135;g.Parent=p
    local l=Instance.new('TextLabel');l.Size=UDim2.fromScale(1,1);l.BackgroundTransparency=1;l.TextScaled=true
    l.TextWrapped=false;l.Text=msg;l.TextColor3=color(tint or cream);l.Font=Enum.Font.GothamBlack;l.Parent=g
end
local function detail(o,key,parent,cf)
    if o.loader.detail then return o.loader.detail(key,parent,cf) end
end
function Deck.build(D,s,loader,template,small)
    local o={root=group(workspace,'MF08 • CARGO 07'),smoke={},bays={},pads={},clamps={},arms={},lamps={},leaks={},hatches={}}
    o.loader=loader;o.cover={};o.wrecks={}
    if loader.preload then
        loader.preload({'Marine','Greave','ServoArm','ServoBase','Manifold','Fracture','Shrapnel','Kit'})
    end
    local scenery=group(o.root,'Structure')
    local sockets=group(o.root,'Sockets')
    local function prop(key,cf)
        local n=group(sockets,key)
        box(n,'Origin',cf,.1,.1,.1,dark).Transparency=1
        return n
    end
    local function part(cf,w,h,d,tint,lit,name)return box(scenery,name or 'Panel',cf,w,h,d,tint,lit)end
    local function at(x,y,t)return C(x,y,D.z(t))end
    local function light(cf,tint,range,b,flash)
        local p=part(cf,5,.42,1.1,tint,true)
        local l=lamp(p,tint,range,b)
        if flash then table.insert(o.lamps,l) end
    end
    local rng=Random.new(208)
    local function tube(parent,cf,length,diam,tint)
        local p=box(parent,'Conduit',cf,length,diam,diam,tint)
        p.Shape=Enum.PartType.Cylinder;return p
    end
    local function bay(x,t)
        local cf=at(x,0,t)
        for _,j in {-1,1} do
            -- Cut two 16 x 16 wells across the seams of the aft floor tiles.
            if t==640 and (x==0 or x==-40*j) then
                part(cf*C(j*10,-.39,-13.5),19.95,.76,12.96,iron,false,'Slab')
                part(cf*C(j*10,-.39,14.5),19.95,.76,10.96,iron,false,'Slab')
                local width=x==0 and 15 or 9
                part(cf*C(j*width*.5,-.39,1),width-.04,.76,16,iron,false,'Slab')
            else
                part(cf*C(j*10,-.39,0),19.95,.76,39.9,iron,false,'Slab')
                part(cf*C(j*13,.008,0),.35,.032,39.9,'B28B42')
                part(cf*C(j*15,.008,0),.65,.04,39.9,dark)
            end
            part(cf*C(j*13,31,0),1.4,1.8,40,dark)
        end
        part(cf*C(0,33,0),40,2,40,dark)
        -- Different overhead services: coolant, tool power, cargo crane, ejection buses.
        local cabin=t>=720
        local shop=t>=240 and t<=340
        local line=cabin and '497F88' or shop and 'B9672C' or t>=500 and '7B8991' or '584339'
        if t<500 or cabin then
            local j=(x/40)%2==0 and -1 or 1
            for k=1,2 do
                tube(scenery,cf*C(j*(14+1.27*k),28.88,0)*A(0,math.pi/2,0),39.98,k==1 and .74 or 1.27,k==1 and line or iron)
            end
            for _,i in {-1,1} do
                part(cf*C(j*15.84,28.12,11*i),5.42,.48,.82,steel)
                part(cf*C(j*17.91,30.25,11*i),.51,4.1,.82,iron)
            end
        end
        part(cf*C(0,30,18),40,1.5,1.5,steel,false,'Beam')
        if t>=520 and t<=640 or t>=760 or t==280 or t==320 or (x==0 and t==40) then
            local tint=t>=520 and 'D7E6FF' or cream
            light(cf*C(0,24,0),tint,46,t>=520 and 2.2 or 1.9)
            for _,j in {-1,1} do part(cf*C(0,24,j*1.8),9,.28,.9,tint,true) end
            part(cf*C(0,24.6,0),11,.72,6,dark)
            part(cf*C(0,28,0),.5,7,.5,iron)
        else
            -- Recess emergency lamps in the underside of a hanging service channel.
            part(cf*C(-10,23.98,0),.32,13.95,.4,iron)
            part(cf*C(-10,16.59,0),2.61,.857,1.14,dark)
            local relay=part(cf*C(-10,16.09,0),1.92,.38,.87,'FF5930',true)
            part(cf*C(6,25.56,0),.373,11.91,.41,steel)
            part(cf*C(6,19.57,0),7.83,.571,2.13,dark)
            table.insert(o.lamps,lamp(relay,'FF6033',27,1.05))
            light(cf*C(6,19,0),'B7D7EE',41,1.32)
            for _,j in {-1,1} do
                for k=-1,1 do
                    part(cf*C(j*12.8,.045,k*12),.16,.055,5,'7AC0D2',true)
                end
                part(cf*C(6,19.5,j*.95),7.5,.32,.28,steel)
            end
        end
    end
    if small then bay(0,40) else
        for i,row in D.tiles do
            for _,x in row do bay(x*40,(i-1)*40) end
        end
    end
    local function shutter(cf,span,height)
        local door=group(o.root,'Shutter')
        for j=1,6 do
            box(door,'Segment',cf*C(0,(j-.5)*height/6,0),span,height/6-.05,1.25,iron)
        end
        for _,j in {-1,1} do
            box(door,'Safety',cf*C(j*(span/2-1),height/2,0),1.25,height,1.36,amber)
            part(cf*C(j*(span/2+1),height/2,0),2,height,2.2,steel)
        end
        part(cf*C(0,height+1,0),span+4,2.2,2.3,dark)
        local beacon=part(cf*C(0,height+1,0),7,.45,2.5,red,true)
        return {door=door,closed=door:GetPivot(),light=lamp(beacon,red,22,.28),height=height}
    end
    for i,port in D.bays do
        local cf=at(port.x,0,port.d)*A(0,port.side and math.pi/2 or port.dir==1 and math.pi or 0,0)
        o.bays[i]=shutter(cf,19,17)
        for _,j in {-1,1} do
            part(cf*C(15*j,15,0),11,34,2,iron)
            part(cf*C(10*j,11,-9),1,23,18,iron)
        end
        part(cf*C(0,25,0),21,14,2,dark)
        part(cf*C(0,11,-18),21,24,2,dark)
        part(cf*C(0,-.5,-9),21,1,18,steel)
        part(cf*C(0,22,-9),21,1,18,dark)
        light(cf*C(0,16,-8),red,20,1.5)
    end
    -- Aft EVAC hatch doubles as Breaker's entrance. No freestanding gate.
    o.signal=lamp(part(at(0,20.5,659),8,.54,1.4,red,true),red,34,.15)
    o.head=part(C(0,-100,0),.17,.17,.17,'D8EBFF')
    o.head.Transparency=1
    local beamLamp=Instance.new('SpotLight')
    beamLamp.Angle=75;beamLamp.Range=52;beamLamp.Brightness=2.15
    beamLamp.Color=color('DBE9FF');beamLamp.Face=Enum.NormalId.Front;beamLamp.Parent=o.head
    o.headlight=beamLamp
    o.flash=lamp(part(at(-13,12,13),.2,.2,.2,'FFAA56',true),'FFB06A',43,0)
    o.carrier=prop('Freighter',C(0,-120,0))
    for i,spot in D.lifts do
        local cf=at(spot[1],0,spot[2])
        part(cf*C(0,-18,0),17,.3,17,dark)
        local pad=part(cf*C(0,.16,8),4,.13,.42,red,true)
        local leaves={}
        for _,j in {-1,1} do
            part(cf*C(j*8.2,-9,0),.4,18,16,dark)
            part(cf*C(0,-9,j*8.2),16,18,.4,dark)
            leaves[j]=part(cf*C(j*4,-.13,0),7.96,.24,15.96,iron)
        end
        local signal=lamp(pad,red,24,0)
        for _,j in {-1,1} do
            part(cf*C(j*8,.15,0),.4,.1,17,amber)
            part(cf*C(0,.15,j*8),17,.1,.4,amber)
            part(cf*C(j*8,8,-8),1,16,1,steel)
        end
        local plate=part(cf*C(0,-17,0),15,.38,15,steel)
        o.pads[i]={cf=cf,plate=plate,light=signal,leaves=leaves}
    end
    local cells={}
    for i,row in D.tiles do
        for _,x in row do cells[x*40*2048+D.z(40*(i-1))]=true end
    end
    local wall=0
    for _,b in s.boxes do
        if not b.wall or (small and b.z< -499) then continue end
        local portal=false
        for _,port in D.bays do
            if b.x==port.x and b.z==D.z(port.d) then portal=true end
        end
        if portal then continue end
        wall+=1
        local side=b.h>b.w
        local neighbour=(b.x+(side and 20 or 0))*2048+b.z+(side and 0 or 20)
        local cf=C(b.x,0,b.z)*A(0,(side and math.pi/2 or 0)+(cells[neighbour] and 0 or math.pi),0)
        local station=-b.z-400
        local damaged=station<220 or station>380 and station<500 or station>520 and station<660
        local service=station>=240 and station<=340
        local rail=station>=700 and '397884' or service and 'C57631' or '85462C' 
        part(cf*C(0,15,0),40,34,1.7,iron)
        for _,j in {-1,1} do
            part(cf*C(j*18,15,0),2.2,30,3.6,dark,false,'Girder')
            part(cf*C(j*18,6,0),2.35,1,3.8,amber)
            part(cf*C(j*9,9,0),16,13,1.95,'303A46')
        end
        part(cf*C(0,20,0),40,2,2.1,steel)
        part(cf*C(0,2,0),40,1,2.3,dark)
        part(cf*C(0,2.7,0),40,.2,2.42,'A16531')
        part(cf*C(0,23,0),38,1,2.5,rail)
        part(cf*C(0,4.1,1.066),34,.21,.136,rail)
        for _,j in {-1,1} do
            part(cf*C(j*16.58,18.3,1.53)*A(0,0,j*.64),.973,6.19,.919,steel)
            part(cf*C(j*15.72,6.9,1.116),.463,3.782,.357,dark)
        end
        if damaged and (wall%3==1 or station==40) then
            local hole=cf*C(wall%2==0 and 3 or -4,11.17,1.015)*A(0,0,.174*(wall%5-2))
            if not detail(o,'Fracture',scenery,hole) then
                for i=1,4 do part(hole*C(i*1.28-3.02,i%2,0)*A(0,0,.397*i),1.97,4.13,.62,dark) end
            end
            -- Hot remnants and a narrow oil stain at the foot of the tear.
            part(hole*C(-1.223,.237,.389),1.388,.195,.168,'E76123',true)
            if wall%2==0 then
                table.insert(o.leaks,(hole*C(1.27,-4,1.26)).Position)
                lamp(part(hole*C(1.28,-4.33,1.36),.193,.203,.138,'FCA159',true),'FF662A',9,.83)
            end
        elseif wall%2==0 or service then
            detail(o,'Manifold',scenery,cf*C(6,10,1.116))
            part(cf*C(-7.85,11.19,1.158),10.285,.146,.26,steel)
            part(cf*C(-7.85,11.86,1.155),10.285,.518,.26,rail)
            if wall%4==0 then
                sign(scenery,cf*C(-7.85,8.9,1.034),8.6,3.91,station>=700 and '04' or station>=500 and 'A7' or service and '03' or '02','B7C7CB')
            end
        else
            for k=1,3 do tube(scenery,cf*C(0,6.146+1.16*k,1.354),33.7,.773,k==2 and rail or steel) end
            for _,j in {-1,1} do part(cf*C(j*8.2,8.4,1.642),.659,5.27,.63,dark) end
        end
    end
    local function beam(x,t)
        local cf=at(x,25,t)
        part(cf,94,3,3,amber,false,'Bridge')
        part(cf*C(0,1.7,0),94,.4,4,dark)
        prop('Hoist',cf*C(20,-2,0))
        for j=-3,3 do prop('Truss',cf*C(12*j,3,0)) end
    end
    beam(0,35)
    for i,p in D.cargo do
        if p[2]<=90 or small then continue end
        local cf=at(p[1],5.35,p[2])
        local key=(i==2 or i==3 or i==10) and 'Pallet' or 'Freight'
        local n=prop(key,cf)
        box(n,'Proxy',cf,14,10.5,16,iron)
        o.cover[#o.cover+1]={model=n,x=p[1],z=D.z(p[2])}
    end
    if not small then
        beam(0,585);beam(80,308)
        -- Edge damage and high suspended freight keep all existing paths clear.
        for _,j in {-1,1} do
            part(at(j*87,21,573)*A(.07,0,j*.09),17,2,113,dark)
            for i=1,5 do
                local bracket=at(j*93,14,510+i*21)
                part(bracket*A(0,0,j*.5),2.1,18,2.4,steel)
                part(bracket*C(-j*4,5,0),5,.32,1,'D6E6FF',true)
                part(bracket*C(-j*3,10,0),10,.48,1.5,amber)
            end
            for i=1,6 do
                local endWall=at(j*(21+11*i),12,657)
                part(endWall*A(0,0,j*.14),5.2,23,2.7,dark)
                part(endWall*C(0,4,1.5),2.6,.45,.26,'DA5D33',true)
            end
            part(at(j*36,23,594)*A(0,0,j*.29),2,18,2,'A95B26')
        end
        -- Work lights on the crane and the EVAC sill give the red armour a cool edge.
        light(at(0,23.05,584),'D2E5FF',39,1.18)
        light(at(81,23.04,307),'F7DEB4',33,1.23)
        for _,j in {-1,1} do
            local cross=at(56*j,16.2,655.32)
            part(cross,31,5.15,1.03,iron)
            sign(scenery,cross*C(0,0,.536),24,3.083,j<0 and 'AFT HOLD' or 'LIFT  /  02')
        end
        for _,turn in {{0,160,-1},{80,360,1}} do
            for i=-1,1 do
                for _,j in {-1,1} do
                    part(at(turn[1]+i*4,.05,turn[2]+j*2)*A(0,turn[3]*j*.65,0),.73,.08,5.4,'F2B455',true)
                end
            end
        end
        for _,k in {'entry','exit','shop','debris'} do
            local b=s[k];local cf=C(b.x,0,b.z);local m=group(o.root,k)
            for _,j in {-1,1} do
                part(cf*C(18*j,12,0),3,24,3,'A95723')
                part(cf*C(16*j,8,0),.54,15,.8,cream,true)
            end
            if k=='debris' then
                box(m,'Fallen',cf*C(0,4,0)*A(0,0,.09),36,8,3,steel)
                for j=-3,3 do box(m,'Lock',cf*C(j*4,4,1.7)*A(0,0,.4),2,5,.4,amber) end
            else
                for j=1,8 do box(m,'Shutter',cf*C(0,j*2.6-1.3,0),34,2.48,1.4,iron) end
                sign(m,cf*C(0,11.73,.741),15.6,2.08,k=='exit' and 'EVAC   /   04' or k=='shop' and '03   REFIT' or 'CARGO   A')
                for _,j in {-1,1} do
                    box(m,'Spline',cf*C(j*12.6,10.36,.941),1.51,20.67,.502,dark)
                    for i=1,4 do box(m,'Pawl',cf*C(j*12.6,4.74*i-1,.998),2.33,1.48,.74,steel) end
                end
            end
            o.hatches[k]={m=m,cf=m:GetPivot(),lift=b.open and 1 or 0}
        end
        for _,p in {{0,117},{18,167},{79,226},{0,458},{-27,45},{34,76},{58,630},{-12,710}} do
            local cf=at(p[1],0,p[2])
            local node=part(cf*C(-8,2,0),1,.2,1,amber,true)
            local smoke=Instance.new('ParticleEmitter')
            smoke.Texture='rbxasset://textures/particles/smoke_main.dds'
            smoke.Color=ColorSequence.new(color('63707A'));smoke.Size=NumberSequence.new(4.5)
            smoke.Transparency=NumberSequence.new(.84,1);smoke.Speed=NumberRange.new(3,5)
            smoke.Lifetime=NumberRange.new(1.3,2.6);smoke.Rate=6;smoke.Parent=node
            table.insert(o.smoke,smoke)
            table.insert(o.leaks,node.Position)
            if not detail(o,'Shrapnel',scenery,cf*C(-8,0,0)*A(0,p[2]*.41,0)) then
                part(cf*C(-8,.282,0)*A(.23,1.153,.08),3.51,.511,1.742,dark)
            end
            local scorch=part(cf*C(-8,.066,0)*A(0,p[2],math.pi/2),.04,5.3,7,'272A2D')
            scorch.Shape=Enum.PartType.Cylinder;scorch.Transparency=.31;scorch.CastShadow=false
            for j=1,4 do
                part(cf*C(rng:NextNumber(-11,-4),.15,rng:NextNumber(-4,4))*A(.098,j*.88,j*.071),rng:NextNumber(.5,2.18),.302,rng:NextNumber(.67,1.667),j%3==0 and '90441F' or dark)
            end
            for j=1,4 do part(cf*C(j*1.5,28-j,0)*A(0,0,j*.19),.25,7+j*1.4,.2,dark) end
        end
        for _,p in {{-41,30},{39,60},{-36,86},{40,8}} do
            local wreck=template:Clone();wreck.Parent=o.root
            local dest=at(p[1],4,p[2])*A(0,p[1],1.34)
            local lost=wreck:FindFirstChild(p[1]<0 and 'ArmR' or 'ArmL')
            if lost then lost:PivotTo(lost:GetPivot()*C(0,-2.26,-1.8)*A(.87,0,.493)) end
            detail(o,'Shrapnel',scenery,at(p[1]*.77,.05,p[2]+2))
            wreck:PivotTo(dest)
            for _,v in wreck:GetDescendants() do
                if v:IsA('BasePart') then
                    v.Color=color('745958')
                    if v.Material==Enum.Material.Neon then v.Material=Enum.Material.Metal;v.Color=color(dark) end
                end
            end
        end
        for i=1,5 do
            local origin=at(-16+i*2.45,30,21+i%2*2)
            part(origin*A(.59,0,.12*i),.18,10,.18,'171C22')
            part(origin*C(0,-5,0)*A(.43,.17*i,1.22),.48,8,.67,steel)
        end
        part(at(-34,12,52)*A(0,0,-.94),4,46,4,amber)
        prop('Hoist',at(-24,9,50)*A(.2,0,.85))
        for _,j in {-1,1} do
            part(at(j*12,9,36),2,18,3,amber)
            part(at(j*12,2,36),3.4,4,4,dark)
            local cf=at(80+j*15,0,300)
            local orient=A(0,j<0 and 0 or math.pi,0)
            if not detail(o,'ServoBase',scenery,cf*orient) then
                part(cf*C(0,2,0),6,4,7,dark)
                part(cf*C(0,7,0)*A(0,0,-j*.36),3,12,3,amber)
            end
            local arm=group(o.root,'Welder')
            local hub=cf*C(-j*3.36,11.89,0)*orient
            arm.PrimaryPart=box(arm,'Pivot',hub,.1,.1,.1,iron)
            arm.PrimaryPart.Transparency=1
            if not detail(o,'ServoArm',arm,hub) then
                box(arm,'Boom',cf*C(-j*4,11,0)*A(0,0,j*.5),10,2,2,amber)
                box(arm,'Joint',cf*C(-j*8,9,0),3,3,3,dark)
                box(arm,'Chuck',cf*C(-j*9,8,0),3,1.3,1.4,steel)
            end
            local pin=(cf*orient*C(2.21,9.136,0)).Position
            local ram=tube(scenery,hub,6,.83,steel)
            table.insert(o.arms,{arm,arm:GetPivot(),j,pin,ram})
            prop('Console',cf*C(j*4,0,5));prop('PowerUnit',cf*C(j*5,0,-9))
            prop('ToolChest',cf*C(-j*2,0,-14))
        end
        part(at(80,.02,300),24,.08,22,'715134')
        -- Two painted walk lanes and an inset maintenance ring. No hanging signs.
        for _,j in {-1,1} do
            for k=0,6 do part(at(80+j*10.75,.082,293+k*2.32)*A(0,j*.418,0),2.051,.053,.965,'EFB158') end
            for k=0,4 do
                part(at(j*7.81,.063,67+k*5.219),.383,.048,2.521,'DFAD56')
                part(at(80+j*7.81,.063,258+k*5.219),.383,.048,2.521,'DFAD56')
            end
        end
        for i=1,6 do
            local x=(i-3.5)*32;local cf=at(x,0,803)
            local n=prop('EscapePod',cf)
            box(n,'Proxy',cf*C(0,10,-8),20,20,4,amber)
            for _,j in {-1,1} do
                box(n,'Proxy',cf*C(j*10,10,0),3,20,16,iron)
                part(cf*C(j*7,8,9),.42,15,.6,i==4 and 'F6FFFF' or amber,true)
                part(cf*C(j*8,.12,15),1,.22,18,steel)
            end
            part(cf*C(0,.18,14),14,.4,11,iron)
            part(cf*C(0,19.55,9.484),12.5,2.7,1.12,iron)
            sign(scenery,cf*C(0,19.55,10.07),8.51,2.09,'POD   0'..i,i==4 and 'A3F8FF' or cream)
            if i~=4 then part(cf*C(0,8,7),15,16,1.5,steel) end
        end
        for _,j in {-1,1} do
            for i=0,3 do
                part(at(16+j*6.36,8.44+i*1.006,799),.354,.664,.351,i==3 and cream or '6BE5EE',true)
            end
            part(at(16+j*6,13,804),.53,9,.46,'78DBEB',true)
            part(at(16+j*6,2,794),.52,3,.42,'F9EB8A',true)
        end
        o.podDoor=part(at(16,24,792),15,16,.8,amber)
        light(at(16,12,789),'D6F4FF',28,3)
        light(at(0,11,679),'E4FBFF',37,4)
        for j=1,6 do part(at(0,18,662+j*5),30,.4,1,'E7FFFF',true) end
        for i=1,2 do
            local n=prop('Clamp',C(0,-60,0));o.clamps[i]=n
            box(n,'Proxy',C(0,-60,0),2,2,3,steel)
            for _,j in {-1,1} do box(n,'Proxy',C(j*1.1,-60,-2.4)*A(0,j*.24,0),.64,1.4,3,amber) end
        end
    end
    local ok,err=pcall(loader.fittings,o.root)
    if not ok then warn('Ship proxy mode',err) end
    for _,n in sockets:GetChildren() do
        local p=n:FindFirstChild(n.Name)
        if p and (n.Name=='EscapePod' or n.Name=='Freight' or n.Name=='Pallet') then
            p.Size*=2;p.Position=n.Origin.Position+(p.Position-n.Origin.Position)*2
        end
        n.PrimaryPart=n.Origin
    end
    return o
end
function Deck.drive(arm,pose)
    arm[1]:PivotTo(pose)
    local tip=(pose*C(-3.88,.62,0)).Position
    local pin=arm[4]
    local d=(pin-tip).Magnitude
    if d>.025 then
        arm[5].Size=V(d,.83,.83)
        arm[5].CFrame=CFrame.lookAt((tip+pin)*.5,tip)*A(0,math.pi/2,0)
    end
end
function Deck.loot(o,p)
    local m=group(o.root,'Supply');local cf=C(p.x,2.25,p.z)
    local c=p.kind=='ammo' and 'FDD245' or p.kind=='repair' and '57FFB9' or '65DFFF'
    if not detail(o,'Kit',m,cf) then
        box(m,'Case',cf,7,4.5,5,dark)
        box(m,'Lid',cf*C(0,2,0),7.3,.63,5.3,steel)
    end
    for _,j in {-1,1} do
        box(m,'Band',cf*C(j*2,0,0),.33,4.62,5.19,c,true)
        local face=cf*A(0,j==1 and 0 or math.pi,0)
        box(m,'Tag',face*C(0,0,2.49),3.44,1.64,.23,dark)
        if p.kind=='repair' then
            box(m,'Kit cross',face*C(0,0,2.624),1.261,.365,.055,c,true)
            box(m,'Kit cross',face*C(0,0,2.622),.363,1.224,.052,c,true)
        else
            sign(m,face*C(0,0,2.629),3.142,1.261,p.kind=='salvo' and 'R04' or 'AMMO',c)
        end
    end
    box(m,'Latch',cf*C(0,2.38,0),1.221,.125,.33,c,true)
    return m
end
function Deck.soldier(o)
    local m=group(o.root,'바르켄 보병')
    local function p(x,y,z,w,h,d,tint,lit) return box(m,'Armor',C(x,y,z),w,h,d,tint,lit) end
    m.PrimaryPart=p(0,0,0,.1,.1,.1,dark);m.PrimaryPart.Transparency=1
    local suit=detail(o,'Marine',m,C())
    if not suit then
        p(0,3,0,2.3,2,1.4,'6D2827');p(0,4.8,0,1.68,1.62,1.56,dark)
        p(.83,3.5,-1.64,.7,.7,3.4,dark)
    end
    for _,j in {-1,1} do
        local leg,offset=detail(o,'Greave',m,C(j*.64,1,0))
        if not leg then leg=p(j*.64,1,0,1,2.1,1.1,dark) end
        leg.Name=j<0 and 'LegL' or 'LegR'
        -- Greave bounds are not symmetric about their hinge.
        if offset then leg:SetAttribute('SocketOffset',offset) end
        p(j*.34,4.893,-1.169,.699,.113,.073,red,true).CFrame*=A(0,0,j*.227)
        if not suit then p(j*1.23,3,-.61,.7,.9,2.3,steel) end
    end
    return m
end
-- Expose passing corners without changing the shot, collision map or aim.
function Deck.clearView(o,eye,a,chase)
    for _,entry in o.cover do
        local fade=false
        if chase then
            local dx,dz=eye.X-a.x,eye.Z-a.z
            local t=math.clamp(((entry.x-a.x)*dx+(entry.z-a.z)*dz)/math.max(.01,dx*dx+dz*dz),0,1)
            fade=math.abs(entry.x-a.x-dx*t)<8.54 and math.abs(entry.z-a.z-dz*t)<9.46 and (8+(eye.Y-8)*t)<12.91
        end
        if fade~=entry.fade then
            entry.fade=fade
            for _,p in entry.model:GetChildren() do
                if p:IsA('BasePart') and p.Name~='Origin' then p.LocalTransparencyModifier=fade and .83 or 0 end
            end
        end
    end
end
function Deck.burn(o,m,body,age,h)
    local last=o.wrecks[m.id]
    if not last then
        for _,p in body:GetDescendants() do
            if not p:IsA('BasePart') then continue end
            if p.Material==Enum.Material.Neon then p.Material=Enum.Material.Metal;p.Color=color(dark)
            elseif p:IsA('MeshPart') then
                p.Color=color('806B60')
                local coat=p:FindFirstChildOfClass('SurfaceAppearance')
                if coat then coat.Color=color('876D61') end
            else p.Color=color('574741') end
        end
        if not m.infantry then
            detail(o,'Shrapnel',o.root,C(m.x,.08,m.z)*A(0,m.yaw,0))
            h.sparks(V(m.x,5,m.z),9,h.orange,12)
        end
        last=-1
    end
    if not m.infantry and age<3 and age-last>.41 then
        h.puff(V(m.x,5.19,m.z),2,1.133)
        last=age
    end
    o.wrecks[m.id]=last
end
function Deck.trooper(body,m,age)
    local phase=(m.walk or 0)*1.52
    local run=m.arrival and m.arrival>.65 and 1 or 0
    local down=math.min(1,age*2.8)
    local cf=C(m.x,down+.11*run*math.abs(math.sin(phase)),m.z)*A(0,-m.yaw,0)*A(-1.52*down-.05*run,0,.035*run*math.cos(phase))
    body:PivotTo(cf)
    for _,side in {-1,1} do
        local p=body[side<0 and 'LegL' or 'LegR']
        local offset=p:IsA('MeshPart') and p:GetAttribute('SocketOffset') or V(0,0,0)
        p.CFrame=cf*C(.64*side,2,0)*A(side*run*.69*math.sin(phase),0,0)*C(0,-1,0)*C(offset)
    end
end
return Deck
