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
-- Hull assets are encoded at 1/4 scale. Keep both dimensions and socket
-- offset in step, so an asymmetric torn edge never moves its mounting point.
local function hull(o,key,parent,cf)
    local p,offset=detail(o,key,parent,cf)
    if p then
        p.Size*=4
        p.CFrame=cf*C(offset*4)
    end
    return p
end

-- One small floor mask per client, even on a checkpoint restart. The
-- supporting geometry stays in place if the image budget is exhausted.
local patina,attempted
local function residue()
    if attempted then return patina end
    attempted=true
    local image
    local ok,value=pcall(function()
        local api=game:GetService('AssetService')
        local size=Vector2.new(128,128)
        image=api:CreateEditableImage({Size=size})
        if not image then return end
        local data=buffer.create(65536)
        for y=0,127 do
            for x=0,127 do
                local u,v=(x-63.5)/63.5,(y-63.5)/63.5
                local d=math.sqrt(u*u+v*v)
                local ash=math.noise(u*6,v*6,8.74)*.22+math.noise(u*23,v*23,4.1)*.103
                local stripe=math.noise(u*47,v*3,9.2)
                local edge=math.max(0,1-d)^2
                local alpha=math.clamp((.82-d+ash+.21*stripe)*2.7,0,1)*math.min(1,edge*16)
                local i=(y*128+x)*4
                buffer.writeu8(data,i,math.clamp(18+ash*62+20*stripe,4,62))
                buffer.writeu8(data,i+1,math.clamp(14+ash*39,4,42))
                buffer.writeu8(data,i+2,math.clamp(13+ash*31,5,33))
                buffer.writeu8(data,i+3,math.floor(226*alpha))
            end
        end
        image:WritePixelsBuffer(Vector2.zero,size,data)
        return Content.fromObject(image)
    end)
    if ok then patina=value elseif image then image:Destroy() end
    return patina
end
local function soot(parent,cf,w,d)
    local ink=residue()
    if not ink then return end
    local pad=box(parent,'Spall',cf*C(0,.031,0),w,.05,d,dark)
    pad.Transparency=1;pad.CastShadow=false
    local mask=Instance.new('Decal')
    mask.Name='Char';mask.Face=Enum.NormalId.Top;mask.ColorMapContent=ink;mask.Parent=pad
end
local function leak(o,cf,heat)
    table.insert(o.leaks,{pos=cf.Position,heat=heat})
end
local function fog(o,hot)
    local p=box(o.root,'Vent',C(0,-50,0),.14,.14,.14,dark)
    p.Transparency=1;p.CastShadow=false
    local function emitter(flame)
        local f=Instance.new('ParticleEmitter')
        f.Texture='rbxasset://textures/particles/smoke_main.dds'
        f.LockedToPart=false;f.Enabled=false
        f.Color=flame and ColorSequence.new(color('FFCA54'),color('D52B12')) or ColorSequence.new(color('29262A'),color('818A93'))
        f.Size=flame and NumberSequence.new(1.72,.21) or NumberSequence.new(1.28,5.55)
        f.Transparency=flame and NumberSequence.new(.19,1) or NumberSequence.new(.54,1)
        f.Speed=flame and NumberRange.new(2.7,5.85) or NumberRange.new(2.35,4.23)
        f.Lifetime=flame and NumberRange.new(.25,.63) or NumberRange.new(1.75,2.69)
        f.Rotation=NumberRange.new(-180,180);f.RotSpeed=NumberRange.new(-36,36)
        f.SpreadAngle=Vector2.new(15,15);f.LightEmission=flame and .97 or .047
        f.Rate=flame and 9 or 5
        f.Parent=p
        table.insert(o.smoke,f)
        return f
    end
    local l=lamp(p,'FF6327',15,0)
    l.Enabled=false
    return {anchor=p,smoke=emitter(false),fire=hot and emitter(true),light=l}
end
-- Select a bounded set of emitters only at the ship's existing 350 ms tick.
-- Old smoke drifts away in world space when a pooled anchor changes bays.
function Deck.damage(o,eye,tick,fx,off)
    -- Hysteresis keeps adjoining light banks stable as the pilot turns back.
    for _,bank in o.power do
        local enabled=bank.lamp.Enabled
        local visible=(eye-bank.pos).Magnitude<(enabled and bank.off or bank.on)
        if visible~=enabled then bank.lamp.Enabled=visible end
    end
    local near={}
    if not off then
        for _,v in o.leaks do
            local d=(v.pos-eye).Magnitude
            if d<99 then
                v.distance=d
                local at=1
                while near[at] and near[at].distance<=d do at+=1 end
                if at<=3 then table.insert(near,at,v);near[4]=nil end
            end
        end
    end
    for i,r in o.vents do
        local src=near[i]
        local on=src~=nil
        local flame=on and src.heat and r.fire~=nil
        if on then
            if r.site~=src then r.anchor.CFrame=C(src.pos) end
            if i<=2 and src.distance<69 and math.sin(10*tick+i*9.1)>.1 and fx then
                fx.sparks(src.pos,3,fx.orange,10)
            end
            if flame then r.light.Brightness=1.72+.62*math.sin(13*tick+2*i) end
        end
        if r.site~=src then
            r.site=src;r.light.Enabled=flame;r.smoke.Enabled=on
            if r.fire then r.fire.Enabled=flame end
        end
    end
end
function Deck.build(D,s,loader,template,small)
    local o={root=group(workspace,'MF08 • CARGO 07'),smoke={},bays={},pads={},clamps={},arms={},lamps={},leaks={},hatches={}}
    o.loader=loader;o.cover={};o.wrecks={};o.vents={};o.power={}
    if loader.preload then
        loader.preload({'Marine','Greave','ServoArm','ServoBase','Manifold','Fracture','Shrapnel','Kit',
            'Bulkhead','Breach','Loom','Dam','Strafe','Peel','Carcass','Husk','CraneFall','Shear','Seal'})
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
    -- Emergency doors, pad signals and scripted lights run independently.
    local function supply(p,tint,range,b)
        local l=lamp(p,tint,range,b)
        table.insert(o.power,{lamp=l,pos=p.Position,on=range+130,off=range+155})
        return l
    end
    local function light(cf,tint,range,b,flash,indirect)
        local p=part(cf,5,.42,1.1,tint,true)
        if indirect then p.Transparency=1 end
        local l=supply(p,tint,range,b)
        if flash then table.insert(o.lamps,l) end
    end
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
        -- Seal the hairline floor seams. Stop before both moving lift wells.
        if t~=640 then part(cf*C(0,-.829,0),40,.133,40,dark) end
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
        if t>=520 and t<=640 or t>=720 or t==280 or t==320 or (x==0 and t==40) then
            local tint=t>=520 and 'D7E6FF' or cream
            light(cf*C(0,24,0),tint,46,t>=520 and 2.2 or 1.9)
            for _,j in {-1,1} do part(cf*C(0,24,j*1.8),9,.28,.9,tint,true) end
            part(cf*C(0,24.48,0),11,.78,6,dark)
            part(cf*C(0,28.3,0),.5,7.55,.5,iron)
        else
            -- Recess emergency lamps in the underside of a hanging service channel.
            part(cf*C(-10,24.51,0),.32,15.2,.4,iron)
            part(cf*C(-10,16.59,0),2.61,.857,1.14,dark)
            local relay=part(cf*C(-10,16.09,0),1.92,.38,.87,'FF5930',true)
            part(cf*C(6,25.83,0),.373,12.68,.41,steel)
            part(cf*C(6,19.57,0),7.83,.571,2.13,dark)
            table.insert(o.lamps,supply(relay,'FF6033',27,1.05))
            light(cf*C(6,19.12,0),'B7D7EE',41,1.32)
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
        part(cf*C(0,19,-8),.42,5.8,.54,steel,false,'Alarm conduit')
        part(cf*C(0,16.36,-8),6,.46,1.52,dark)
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
    local source=part(at(-13,12,13),.2,.2,.2,'FFAA56',true,'Impact light')
    source.Transparency=1
    o.flash=lamp(source,'FFB06A',43,0)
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
        local rail=station>=700 and '498E9C' or service and 'E99B45' or 'A04725'
        -- Only outward-facing walls receive through-cuts. The bright hull
        -- behind the opening is a second, sealed pressure layer.
        local strike=(station==40 and b.x==-60) or (station==100 and b.x==40)
            or (station==180 and b.x==0) or (station==440 and b.x==20)
            or (station==560 and b.x==-100) or (station==600 and b.x==100)
            or (station==760 and b.x==-100)
        local shell=hull(o,strike and 'Breach' or 'Bulkhead',scenery,cf)
        if not shell then
            -- Narrow fallback bands never cut an actual escape route.
            part(cf*C(0,15,0),40,34,1.7,iron)
            for _,j in {-1,1} do
                part(cf*C(j*18,15,0),2.2,30,3.6,dark,false,'Girder')
                part(cf*C(j*18,6,0),2.35,1,3.8,amber)
                part(cf*C(j*9,9,0),16,13,1.95,'303A46')
            end
            part(cf*C(0,20,0),40,2,2.1,steel)
            part(cf*C(0,2,0),40,1,2.3,dark)
        end
        part(cf*C(0,23.96,1.144),35.1,1.08,.34,rail)
        part(cf*C(0,2.81,1.212),34.77,.192,.211,rail)
        if strike then
            if not shell and not detail(o,'Fracture',scenery,cf*C(0,13.58,1.05)) then
                part(cf*C(0,13.42,1.05)*A(0,0,-.16),15,8,.5,'140F0F')
                for j=-2,2 do part(cf*C(j*3.1,12.38,1.374)*A(0,0,j*.35),.51,5.37,.312,steel) end
            end
            if station==180 or station==560 or station==100 then
                local right=station==180
                local x=right and 7.943 or -8.577
                hull(o,'Shear',scenery,cf*C(x,16.64,2.11)*A(-.14,0,right and -.38 or .215))
            end
            local fire=cf*C(-3.19,9.51,1.04)
            leak(o,fire,station~=560 and station~=760)
            -- Individual faults sit behind the curling steel. A cold
            -- auxiliary strip outlines the remaining power bus.
            local depth=shell and -2.741 or 1.4
            local hot=station~=560 and station~=760
            local shift=station==180 and -1.44 or station==440 and 2.41 or 0
            local glow=part(cf*C(shift-.36,12.29-shift*.4,depth)*A(0,0,-.171*shift),
                6.55,.31,.15,hot and 'FF5A1C' or '9FC6E7',true,'FurnaceFault')
            supply(glow,hot and 'FF5820' or '70B5FF',19,hot and 2.52 or 1.82)
            for j=0,2 do
                part(cf*C((hot and 2.56 or -3.446)+j*.71,15+shift,depth),.321,2.59,.21,hot and 'FFD081' or 'D6E6FF',true,'Fault')
            end
            part(cf*C(3.09,12.026,.756)*A(0,0,.36),.456,.196,.531,'FFA031',true,'Fault')
            part(cf*C(-3.12,9.503,.801),.57,.235,.58,'FF7827',true,'Fault')
            hull(o,'Peel',scenery,cf*C(-3.71,0,4.221)*A(0,-.27,0))
            soot(scenery,cf*C(-2.8,0,6.15)*A(0,-.27,0),17,17)
        elseif damaged and wall%4==1 then
            local hole=cf*C(wall%2==0 and 3 or -4,11.17,1.015)*A(0,0,.174*(wall%5-2))
            if not detail(o,'Fracture',scenery,hole) then
                for i=1,4 do part(hole*C(i*1.28-3.02,i%2,0)*A(0,0,.397*i),1.97,4.13,.62,dark) end
            end
            part(hole*C(-1.223,.237,.389),1.388,.195,.168,'E76123',true)
            leak(o,hole*C(1.27,-4,1.26),false)
        elseif wall%11==0 or service then
            detail(o,'Manifold',scenery,cf*C(6,10,1.116))
            part(cf*C(-7.85,11.19,1.158),10.285,.146,.26,steel)
            part(cf*C(-7.85,11.86,1.155),10.285,.518,.26,rail)
            sign(scenery,cf*C(-7.85,8.9,1.034),8.6,3.91,station>=700 and '04' or station>=500 and 'A7' or service and '03' or '02','B7C7CB')
        elseif damaged and wall%2==0 then
            local hit=cf*C(0,11.49+wall%5,.94)*A(0,0,(wall%7-3)*.136)
            hull(o,'Strafe',scenery,hit)
            if wall%6==0 then
                part(hit*C(.51,.02,.097),.83,.211,.146,'EE6733',true)
                leak(o,hit*C(.51,.02,.38),false)
            end
        elseif wall%3==1 then
            for k=1,2 do tube(scenery,cf*C(0,6.146+1.16*k,1.354),33.7,.773,k==2 and rail or steel) end
            for _,j in {-1,1} do part(cf*C(j*8.2,8.4,1.642),.659,5.27,.63,dark) end
        end
    end
    local function beam(x,t)
        local cf=at(x,25,t)
        part(cf,94,3,3,amber,false,'Bridge')
        part(cf*C(0,1.7,0),94,.4,4,dark)
        for _,j in {-1,1} do
            part(cf*C(j*39,4.35,0),1.45,6.12,2.45,steel,false,'Gantry tie')
        end
        prop('Hoist',cf*C(20,-2,0))
        for j=-3,3 do prop('Truss',cf*C(12*j,3,0)) end
    end
    beam(0,35)
    for i,p in D.cargo do
        if p[2]<=90 or small then continue end
        local key=(i==2 or i==3 or i==10) and 'Pallet' or 'Freight'
        local cf=at(p[1],key=='Pallet' and 5.21 or 5.28,p[2])
        local n=prop(key,cf)
        box(n,'Proxy',cf,14,10.5,16,iron)
        o.cover[#o.cover+1]={model=n,x=p[1],z=D.z(p[2])}
    end
    if not small then
        beam(0,585);beam(0,308)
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
            part(at(j*36,23.45,594)*A(0,0,j*.29),2,18,2,'A95B26')
        end
        -- Work lights on the crane and the EVAC sill give the red armour a cool edge.
        light(at(0,23.34,584),'D2E5FF',39,1.18)
        light(at(1,23.34,307),'F7DEB4',33,1.23)
        for _,j in {-1,1} do
            local cross=at(56*j,16.2,655.32)
            part(cross,31,5.15,1.03,iron)
            sign(scenery,cross*C(0,0,.536),24,3.083,j<0 and 'AFT HOLD' or 'LIFT  /  02')
        end
        -- Forward chevrons in the new central corridor.
        for _,index in {2,5} do
            local turn=D.route[index]

            for i=-1,1 do
                for _,j in {-1,1} do
                    part(at(j*2,.05,turn[2]+i*4)*A(0,j*.64,0),.73,.08,5.4,'F2B455',true)
                end
            end
        end
        for _,k in {'entry','exit','shop','debris'} do
            local b=s[k];local cf=C(b.x,0,b.z);local m=group(o.root,k)
            for _,j in {-1,1} do
                part(cf*C(18*j,12,0),3,24,3,'A95723')
                part(cf*C(16.33*j,8,0),.54,15,.8,cream,true)
            end
            if k=='debris' then
                if not hull(o,'Dam',m,cf) then
                    box(m,'Fallen',cf*C(0,4,0)*A(0,0,.09),36,8,3,steel)
                end
                for _,j in {-1,1} do
                    box(m,'Caution',cf*C(j*8.6,6.73,1.527)*A(0,0,-j*.227),6.411,.308,.132,'F2993E',true)
                end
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
        -- A low safety rail separates the defenders from the pilot.
        o.barricade=group(o.root,'Cargo lock')
        for i=-2,2 do
            box(o.barricade,'Bollard',at(i*7.5,1.46,446),7.31,2.92,2.35,dark)
            box(o.barricade,'Stripe',at(i*7.5,2.62,444.78),6.93,.34,.17,amber,true)
        end
        o.barrierBase=o.barricade:GetPivot()
        o.serviceRail=group(o.root,'Repair lock')
        for i=-2,2 do
            box(o.serviceRail,'Stop',at(i*7.7,2,150),7.5,4,1,iron)
            box(o.serviceRail,'Stripe',at(i*7.7,3.66,149.41),7.5,.47,.21,'FF9932',true)
        end
        o.serviceBase=o.serviceRail:GetPivot()
        -- Smoke emerges from ripped insulation and broken equipment,
        -- never from empty walk lanes. Floor gouges are shallow and inert.
        for i,p in {{-8,117},{11,155},{11,226},{-7,455},{-27,45},{26,76},{58,630},{-12,710},{-23,4},{-31,329},{-73,528}} do
            local cf=at(p[1],0,p[2])*A(0,p[2]*.41,0)
            if not detail(o,'Shrapnel',scenery,cf) then
                part(cf*C(0,.282,0)*A(.23,1.153,.08),3.51,.511,1.742,dark)
            end
            local spark=cf*C(0,.754,.79)
            part(spark,.683,.143,.398,'EB6029',true)
            leak(o,spark,i%3~=0)
            soot(scenery,cf,10.6,15.7)
            if i%2==1 then hull(o,'Peel',scenery,cf*C(-1.196,0,3.127)) end
        end
        -- Wrecks stay on their four original cargo collision envelopes.
        for i=5,8 do
            local p=D.cargo[i]
            local cf=at(p[1],0,p[2])*A(0,({.53,-.65,1.13,-1.14})[i-4],0)
            local fallen=i==6 or i==7
            local body=hull(o,fallen and 'Husk' or 'Carcass',scenery,cf)
            if not body then
                -- In BASIC mode use static salvage, never four complete live rigs.
                part(cf*C(0,3.42,0)*A(.14,.04,.396),7.82,4.81,4.618,'733619')
                part(cf*C(-1.13,6.211,.531)*A(.47,-.14,.46),2.742,1.827,2.177,dark)
                for j=-1,1,2 do
                    part(cf*C(j*1.98,1.39,3.011)*A(.23,j*.167,.027),2.43,2.489,5.18,iron)
                    tube(scenery,cf*C(j*4.12,3.31,.813),2.18,2.29,steel)
                end
            end
            detail(o,'Shrapnel',scenery,cf*C(-1,.05,5.83))
            local fault=cf*C(3.31,fallen and 3.966 or 4.324,fallen and -.575 or -.713)
            leak(o,fault,i~=7)
            soot(scenery,cf*C(0,0,-1.11),19.54,22.2)
        end
        -- Ceiling rack failures mark the first impact, second turn, cargo
        -- gantry and sealed port pod. Lowest tips are above combat clearance.
        for i,p in {{-12,20,.32},{23,86,-.53},{-6,132,.66},{8,200,.043},
            {-9,355,1.82},{8,451,.57},{-52,555,-.26},{-75,725,.415}} do
            local cf=at(p[1],30.754,p[2])*A(0,p[3],0)
            if not hull(o,'Loom',scenery,cf) then
                tube(scenery,cf*C(1,-3.55,0)*A(0,0,1.36),6.96,.25,iron)
            end
            local endcap=cf*C(0,-9.257,0)
            part(endcap,.226,.229,.258,'FF7831',true,'Short')
            leak(o,endcap,false)
        end
        local bent=at(-34,12,52)*A(0,0,-.94)
        if not hull(o,'CraneFall',scenery,bent) then
            for j=-1,1,2 do part(bent*C(1.53*j,0,0),.65,46,3.51,amber) end
            part(bent,3.45,45,.65,steel)
        end
        soot(scenery,at(-49,0,52),18,12)
        prop('Hoist',at(-24,9,50)*A(.2,0,.85))
        for _,j in {-1,1} do
            part(at(j*12,11.8,36),2,23.7,3,amber)
            part(at(j*12,2,36),3.4,4,4,dark)
            local cf=at(j*15,0,300)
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
        part(at(0,.02,300),24,.08,22,'715134')
        -- Two painted walk lanes and an inset maintenance ring. No hanging signs.
        for _,j in {-1,1} do
            for k=0,6 do part(at(j*10.75,.082,293+k*2.32)*A(0,j*.418,0),2.051,.053,.965,'EFB158') end
            for k=0,4 do
                part(at(j*7.81,.063,67+k*5.219),.383,.048,2.521,'DFAD56')
                part(at(j*7.81,.063,258+k*5.219),.383,.048,2.521,'DFAD56')
            end
        end
        for i=1,6 do
            local x=(i-3.5)*32;local cf=at(x,0,D.pod)
            local n=prop('EscapePod',cf)
            box(n,'Proxy',cf*C(0,10,-8),20,20,4,amber)
            for _,j in {-1,1} do
                box(n,'Proxy',cf*C(j*10,10,0),3,20,16,iron)
                part(cf*C(j*7.65,8,8.71),1.31,16,1.65,dark,false,'Pod jamb')
                part(cf*C(j*7.08,8,9.49),.42,15,.6,i==4 and 'F6FFFF' or amber,true)
                part(cf*C(j*8,.12,15),1,.22,18,steel)
            end
            part(cf*C(0,.18,14),14,.4,11,iron)
            -- The rising shutter of 04 used to cover its number.
            local plate=i==4 and 13.337 or 9.484
            if i~=4 then
                -- Seat the ID bracket on the lintel even without an EscapePod mesh.
                part(cf*C(0,19.55,7.07),18.9,1.8,4.36,dark,false,'Pod lintel')
            end
            if i==4 then
                part(cf*C(0,24.551,12.42),16.57,14.926,1.041,dark)
                for _,j in {-1,1} do
                    part(cf*C(8.43*j,23.932,12.28),1.16,16.15,2.628,steel)
                    part(cf*C(7.47*j,22.672,13.09),.34,9.34,.34,'98F9FF',true)
                    part(cf*C(9.872*j,21.73,9.24),2.92,2.984,8.82,iron)
                end
                for j=0,3 do
                    part(cf*C(0,23.733+j*1.986,13.192),12.75,1.072,.709,iron)
                end
            end
            part(cf*C(0,19.55,plate),12.5,2.7,1.12,iron)
            sign(scenery,cf*C(0,19.55,plate+.586),8.51,2.09,'POD   0'..i,
                i==4 and 'A3F8FF' or i==1 and 'FF6943' or cream)
            if i==1 then
                -- A failed door on the port side contrasts with live pod 04.
                local hinge=cf*C(-.283,7.624,7.157)*A(.14,-.062,.114)
                if not hull(o,'Seal',scenery,hinge) then part(hinge,15,16,1.5,'3B3335') end
                detail(o,'Fracture',scenery,hinge*C(-1.635,2.741,1.151))
                part(hinge*C(-2.187,2.725,1.482),1.628,.22,.184,'FF682F',true)
                hull(o,'Strafe',scenery,hinge*C(.216,-1.519,1.006)*A(0,0,-.52))
                hull(o,'Peel',scenery,cf*C(0,.437,14.29)*A(0,.28,0))
                leak(o,hinge*C(1.42,.552,2.45),true)
                soot(scenery,cf*C(0,.401,14.286),12.535,10.32)
            elseif i~=4 and not hull(o,'Seal',scenery,cf*C(0,8,7)) then
                part(cf*C(0,8,7),15,16,1.5,steel)
            end
        end
        for _,j in {-1,1} do
            part(at(16+j*6.57,10,D.pod-4.0),.45,5,.65,dark)
            part(at(16+j*7.56,10,D.pod-4.0),1.96,.68,.53,steel)
            part(at(16+j*7.23,13,D.pod+1),2.68,9.55,1.19,dark)
            part(at(16+j*6,2,D.pod-9.0),.81,4,.8,steel)
            for i=0,3 do
                part(at(16+j*6.36,8.44+i*1.006,D.pod-4.0),.354,.664,.351,i==3 and cream or '6BE5EE',true)
            end
            part(at(16+j*6,13,D.pod+1),.53,9,.46,'78DBEB',true)
            part(at(16+j*6,2,D.pod-9.38),.52,3,.42,'F9EB8A',true)
        end
        o.podDoor=part(at(16,24,D.pod-11.0),15,16,.8,amber)
        -- These are fill sources in the driving lane, not visible luminaires.
        light(at(16,12,D.pod-14.0),'D6F4FF',28,3,false,true)
        light(at(0,11,679),'E4FBFF',37,4,false,true)
        for _,j in {-1,1} do
            part(at(j*14.65,18.44,679.5),1.25,.74,28,iron,false,'Evac rail')
            for _,d in {668,691} do
                part(at(j*14.65,25.32,d),.71,13.72,1.2,steel,false,'Evac hanger')
            end
        end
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
    if not small then
        o.vents={fog(o,true),fog(o,true),fog(o,false)}
        Deck.damage(o,V(s.g.a.x,7,s.g.a.z),0)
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
    local m=group(o.root,'Supply');local cf=C(p.x,2.215,p.z)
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
    for _,piece in m:GetChildren() do
        if piece:IsA('BasePart') then
            piece.Size*=1.48
            local foot=V(p.x,0,p.z)
            piece.CFrame=C(foot+(piece.Position-foot)*1.48)*piece.CFrame.Rotation
        end
    end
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
-- Local-only reusable geometry. One silhouette per pile and one arc for our pilot.
local function scatter(parent)
    local m=group(parent,'Scrap')
    local core=box(m,'Beam',C(),3.66,1.54,2.43,iron)
    m.PrimaryPart=core
    for _,side in {-1,1} do
        box(m,'Rib',C(side*1.32,0,0),.34,1.95,2.82,steel)
        box(m,'Cut',C(side*1.83,0,0),.075,.88,1.93,dark)
        box(m,'Index',C(side*.57,.83,.1),.52,.14,1.84,amber)
    end
    box(m,'Flange',C(0,-.88,0),3.92,.29,2.59,'363F46')
    return m
end
function Deck.throwView(root)
    local groupFX=group(root,'ThrowGuide')
    local piles,dots,origin={},{},{}
    local outline=Instance.new('Highlight')
    outline.FillTransparency=.89;outline.FillColor=color('FFE153');outline.OutlineColor=outline.FillColor
    outline.DepthMode=Enum.HighlightDepthMode.Occluded;outline.Enabled=false;outline.Parent=groupFX
    local function dot(i,cf,w,d,c)
        local f=dots[i]
        if not f then
            f=box(groupFX,'Trajectory',cf,w,.118,d,c,true)
            f.CastShadow=false;dots[i]=f
        end
        f.CFrame=cf;f.Transparency=.12
    end
    local function paint(Net,motor,g,rigs,first,preview)
        local pick=not g.a.carry and Net.pick(motor,g,g.a)
        g.pick=pick
        outline.Enabled=false
        for i,r in g.scrap or {} do
            if not piles[i] then piles[i]=scatter(groupFX) end
            local m=piles[i]
            if r.owner then
                local rig=rigs[r.owner]
                local a=r.owner==1 and g.a or g.b
                local pt=rig.fist or V(a.x,(a.rise or 0)+7,a.z)
                local target=C(pt)*A(0,-a.yaw,0)*C(-.44,.88,-.96)
                local t=math.clamp((g.time-r.lift)/.18,0,1)
                local pose=C(r.x,(r.rise or 0)+1.14,r.z):Lerp(target,t)
                origin[i]=pose.Position
                m:PivotTo(pose*A(.13,.23,.16))
            elseif r.arc then
                local p=r.arc
                local phase=math.min(p.limit,p.age/p.duration)
                local pt=V(Net.point(p,phase))
                if origin[i] then
                    pt+=(origin[i]-V(p.x,(p.start or 0)+8.4,p.z))*math.max(0,1-3.2*phase/math.max(.01,p.limit))
                end
                m:PivotTo(C(pt)*A(p.age*9,0,p.age*6))
            elseif g.time>=(r.ready or 0) then
                origin[i]=nil
                m:PivotTo(C(r.x,(r.rise or 0)+1.04,r.z)*A(0,i*.62,0))
                if pick==i or (g.ship and g.ammoCount==0 and not g.a.carry and not pick and g.nearest==i) then
                    outline.Adornee=m;outline.Enabled=true
                end
            else m:PivotTo(C(0,-120,0)) end
        end
        for i=#(g.scrap or {})+1,#piles do piles[i]:PivotTo(C(0,-120,0)) end
        if not g.a.carry then
            for _,f in dots do f.Transparency=1 end
            return
        end
        local r=Net.path(motor,preview or g.a,g.ship)
        for i=1,16 do
            local t=r.limit*i/17
            local point=V(Net.point(r,t))
            local extra=math.max(0,1-i*3.2/17)
            if origin[g.a.carry] then point+=(origin[g.a.carry]-V(r.x,(r.start or 0)+8.4,r.z))*extra end
            dot(i,C(point),.29,.29,'FFE062')
        end
        local endPt=V(Net.point(r,r.limit))
        local block=r.limit<.999
        local base=C(endPt)*A(0,-g.a.yaw,0)*A(block and math.pi/2 or 0,0,0)
        for i=1,18 do
            dot(16+i,base*A(0,i*math.pi/9,0)*C(0,block and 0 or -1.08,block and 2 or 4.4),block and .55 or 1.17,.19,block and 'FF6339' or 'FFCF36')
        end
    end
    return {paint=paint,close=function()groupFX:Destroy() end}
end
-- Camera ornaments are often CanQuery=false. Index them once by position
-- and test the actual optical path against expanded oriented boxes.
function Deck.sight(root)
    local cells,hidden={},{}
    local function cell(x,z)return x*10000+z end
    local function index(p)
        if not p:IsA('BasePart') or (p.Transparency or 0)>=1 or p.Position.Y<8 then return end
        local size=p.Size
        local radius=size.Magnitude*.5+2
        if radius>205 then return end
        local pos=p.Position
        local item={part=p,half=size*.5+V(1.16,1.16,1.16)}
        for x=math.floor((pos.X-radius)/24),math.floor((pos.X+radius)/24) do
            for z=math.floor((pos.Z-radius)/24),math.floor((pos.Z+radius)/24) do
                local k=cell(x,z)
                cells[k]=cells[k] or {};table.insert(cells[k],item)
            end
        end
    end
    for _,obj in root:GetChildren() do
        if obj.Name~='Foundry07' and obj.Name~='Breaker12' and obj.Name~='Cover' then
            if obj:IsA('BasePart') then index(obj) end
            for _,p in obj:GetDescendants() do index(p) end
        end
    end
    local function axis(q,d,r,lo,hi)
        if math.abs(d)<.0001 then return math.abs(q)<=r and lo or 2,hi end
        local a,b=(-r-q)/d,(r-q)/d
        return math.max(lo,math.min(a,b)),math.min(hi,math.max(a,b))
    end
    local frame=0
    return function(eye,target)
        frame+=1
        if eye then
            local diff=target-eye
            for j=0,3 do
                local point=eye+diff*(j/3)
                local bucket=cells[cell(math.floor(point.X/24),math.floor(point.Z/24))]
                if not bucket then continue end
                for _,item in bucket do
                    if item.check==frame then continue end
                    item.check=frame
                    local p=item.part
                    if not p.Parent then continue end
                    local cf=p.CFrame
                    local q,d=cf:VectorToObjectSpace(eye-cf.Position),cf:VectorToObjectSpace(diff)
                    local r=item.half
                    local lo,hi=axis(q.Y,d.Y,r.Y,0,1)
                    if lo<=hi then lo,hi=axis(q.X,d.X,r.X,lo,hi) end
                    if lo<=hi then lo,hi=axis(q.Z,d.Z,r.Z,lo,hi) end
                    if lo<=hi then
                        if not hidden[p] then item.old=p.LocalTransparencyModifier or 0;hidden[p]=item end
                        item.hit=frame;p.LocalTransparencyModifier=1
                    end
                end
            end
        end
        for p,item in hidden do
            if item.hit~=frame then
                if p.Parent then p.LocalTransparencyModifier=item.old end
                hidden[p]=nil
            end
        end
    end
end
return Deck
