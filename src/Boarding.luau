-- Same first-person entry for the freighter, practice and both duel seats.
-- Never reparent the player's character or drive the server from a movie.
local B={duration=6.3}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local function group(root,name)
    local o=Instance.new('Model');o.Name=name;o.Parent=root;return o
end
function B.prepare(loader,part)
    if B.cache then return end
    -- Thin instrument pods stay at the periphery after the camera locks onto
    -- the head sensor. The centre and the reticle always remain unobstructed.
    B.instruments={}
    for _,side in {-1,1} do
        local rim=group(nil,'Sensor hood')
        rim.PrimaryPart=part(rim,'Rail',C(),.09,.92,.11,'1C252E')
        local function detail(x,y,w,h,color,lit)
            local p=part(rim,'Bezel',C(side*x,y,.05),w,h,.042,color,lit)
            p.CastShadow=false
        end
        detail(-.043,0,.015,.69,'BA642C')
        detail(-.16,-.38,.39,.147,'1C242D')
        for j=1,5 do detail(-.054*j,-.36,.033,.024,j==1 and 'FFB54B' or '72B6C8',true) end
        rim.PrimaryPart.CastShadow=false
        B.instruments[side]=rim
    end
    local library=group(nil,'Flight suit')
    local cache=group(library,'Sockets')
    for _,key in {'Gauntlet','Bracer'} do
        local socket=group(cache,key)
        part(socket,'Origin',C(),.1,.1,.1,'101419').Transparency=1
    end
    local ok,err=pcall(loader.fittings,library)
    if not ok then warn('Flight suit fallback',err) end
    B.cache=cache;B.library=library
end
function B.inset(camera)
    if not B.instruments then return end
    for side,rim in B.instruments do
        if camera then
            local half=math.tan(math.rad(camera.FieldOfView*.5))*1.25
            local width=half*camera.ViewportSize.X/math.max(1,camera.ViewportSize.Y)
            rim:PivotTo(camera.CFrame*C(side*(width-.013),.444-half,-1.25)*A(0,0,-side*.13))
            if not rim.Parent then rim.Parent=workspace end
        elseif rim.Parent then rim.Parent=nil end
    end
end
local function cockpit(model,part)
    local cab=group(model,'Pressure cabin')
    local function p(name,cf,w,h,d,color,lit)
        local obj=part(cab,name,cf,w,h,d,color,lit)
        obj.CastShadow=false
        return obj
    end
    cab.PrimaryPart=p('Mount',C(),.05,.05,.05,'111111');cab.PrimaryPart.Transparency=1
    p('Dash',C(0,-1.65,-2.1)*A(-.32,0,0),5.8,.64,1.21,'262F37')
    p('Instrument',C(0,-1.37,-1.89)*A(-.53,0,0),1.33,.51,.35,'141C23')
    p('Overhead',C(0,1.58,-1.79),5,.38,.61,'202832')
    p('Harness',C(0,-1.94,.18),2.8,.55,2.57,'14181E')
    local lights={}
    for _,j in {-1,1} do
        p('Rib',C(j*2.31,.06,-1.87)*A(0,0,j*.21),.26,3.69,.4,'394655')
        p('Glass seal',C(j*2.14,.06,-1.8)*A(0,0,j*.21),.07,3.7,.4,'B85B21')
        p('Throttle',C(j*1.06,-1.26,-1.63)*A(-.22,0,0),.19,.99,.19,'121B23')
        p('Switch',C(j*1.06,-.79,-1.72),.21,.14,.23,'A44224')
        p('Panel',C(j*1.82,-1.04,-1.85)*A(-.5,-j*.34,0),1.04,1.18,.41,'28333F')
        for k=1,4 do
            local at=C(j*1.82,-1.04,-1.85)*A(-.5,-j*.34,0)
            table.insert(lights,p('Breaker',at*C(-.49+.202*k,.25,.223),.155,.135,.052,'75E8FE',true))
            p('Vent',at*C(0,-.47+.112*k,.22),.66,.056,.052,'121921')
        end
        for k=1,6 do
            table.insert(lights,p('Diagnostics',C(j*(.06+.087*k),-1.26,-1.76)*A(-.53,0,0),.06,.14,.05,'FFAF49',true))
        end
    end
    local shutter=p('Sensor cover',C(0,0,-2.58),8.8,4.44,.19,'101820')
    local light=Instance.new('PointLight');light.Range=4;light.Color=Color3.fromHex('95DEFA')
    light.Brightness=.85;light.Parent=cab.PrimaryPart
    return cab,lights,shutter
end
function B.new(root,player,part,play,rig,actor,approach)
    local rs=game:GetService('ReplicatedStorage')
    local dir=require(rs:WaitForChild('Direction'))
    local m=group(workspace,'Boarding')
    local pilot=require(rs:WaitForChild('PilotArms')).new(m,part,B.cache)
    local ladder=group(m,'Access')
    local hatch=part(ladder,'Canopy',root,4.8,3.7,.36,'BC4A17')
    local front=root*A(0,math.pi,0)
    for _,j in {-1,1} do
        part(ladder,'Rail',front*C(1.24*j,4.56,5.5)*A(-.399,0,0),.16,9,.2,'DB962F')
    end
    for i=-4,4 do part(ladder,'Step',front*C(0,4.3+i*.88,5.61-i*.37),2.75,.149,.21,'A7B0B7') end
    local deck=ladder:GetPivot()
    local cab,lights,cover=cockpit(m,part)
    cab.Parent=nil
    local gui=Instance.new('ScreenGui');gui.Name='Startup';gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false;gui.DisplayOrder=20
    gui.Parent=player:WaitForChild('PlayerGui')
    local mask=Instance.new('Frame')
    mask.BackgroundColor3=Color3.fromHex('05080B');mask.BorderSizePixel=0
    mask.Size=UDim2.fromScale(1,1);mask.Parent=gui
    local function label(x,y,w,h,size)
        local l=Instance.new('TextLabel');l.Font=Enum.Font.GothamBold;l.TextScaled=true
        l.AnchorPoint=Vector2.new(.5,.5);l.Position=UDim2.fromScale(x,y);l.Size=UDim2.fromScale(w,h)
        l.BackgroundTransparency=1;l.TextColor3=Color3.fromHex('B4F7FA');l.TextStrokeTransparency=.4
        local bound=Instance.new('UITextSizeConstraint');bound.MaxTextSize=size;bound.Parent=l;l.Parent=gui
        return l
    end
    local text=label(.5,.62,.48,.044,19)
    local skip=label(.88,.92,.2,.032,14);skip.Text='Space   건너뛰기'
    local bars={}
    for i=1,20 do
        local bar=Instance.new('Frame');bar.BorderSizePixel=0;bar.Size=UDim2.fromScale(.009,.004)
        bar.BackgroundColor3=text.TextColor3;bar.Position=UDim2.fromScale(.39+.011*(i-1),.65);bar.Parent=gui
        bars[i]=bar
    end
    local last=-1
    local seated=false
    local movie={model=m}
    function movie.close()
        if not m then return end
        rig.clip=nil;rig:cockpit(false);rig.rendered=false
        gui:Destroy();cab:Destroy();m:Destroy();m=nil
    end
    function movie.step(t)
        local f=dir.ease((t-2.92)/.31)
        mask.BackgroundTransparency=1-f*(1-dir.ease((t-3.39)/.38))
        local ready=dir.ease((t-4.03)/1.53)
        text.Visible=t>=4.02 and t<6.17
        text.Text=actor.frame.code..(t<4.78 and '    /    동력 연결' or t<5.56 and '    /    센서 동기화' or '    /    가동 완료')
        for i,v in bars do v.Visible=text.Visible and i<=ready*20 end
        for _,e in {{0,'servo',.83},{.72,'shell',1.29},{1.28,'step',1.3},{1.85,'shell',1.4},{2.36,'step',1.1},{2.78,'air',1.3},
            {3.65,'step',.71},{3.98,'servo',.54},{4.38,'shell',.66},{4.57,'ring',1.45},{4.85,'servo',.55},{5.5,'step',.7},{5.86,'air',1.3}} do
            if last<e[1] and t>=e[1] and t-last<1.2 then play(e[2],.39,e[3]) end
        end
        local delta=last<0 and .016 or math.max(0,t-last)
        last=t
        rig.clip=dir.sample('Boot',t)
        if t<3.28 then
            rig:draw(actor,delta,0,false)
            if last<.71 then ladder:PivotTo(deck+V(0,3.8*(1-dir.ease(t/.54)),0)) end
            hatch.CFrame=front*C(0,10.2,2.85)*A(-1.54*dir.ease(t/.76),0,0)*C(0,-1.85,0)
            local offset=C()
            if approach then offset=approach:Lerp(front,dir.ease(t/.58)) end
            local origin=approach and offset or front
            local pose=dir.sample('Climb',t)
            pilot:pose(origin,pose,.37,dir.shock(t-.79,.28)*dir.shock(t-1.38,.24)*dir.shock(t-2.39,.34),76)
        else
            if not seated then
                seated=true;ladder:Destroy();cab.Parent=m
                rig:cockpit(true)
                if approach then actor.yaw=0 end
            end
            rig:draw(actor,delta,0,false)
            local sensor=C(rig.eye or V(actor.x,11.2,actor.z))*A(0,-actor.yaw,0)
            local takeover=dir.ease((t-5.79)/.5)
            local controls=sensor*C(0,-takeover*.77,takeover*.59)
            cab:PivotTo(controls)
            cover.CFrame=sensor*C(0,4.66*dir.ease((t-4.96)/.96),-2.58)
            for i,p in lights do p.Transparency=ready*20>=i and 0 or .94 end
            local pose=dir.sample('Seat',t-3.28)
            for _,k in {8,11} do
                pose[k]-=takeover*.77;pose[k+1]+=takeover*.59
            end
            pilot:pose(sensor,pose,.15,dir.shock(t-3.65,.45)*dir.shock(t-4.38,.47)*dir.shock(t-5.48,.64),76+3*ready)
        end
    end
    return movie
end
return B
