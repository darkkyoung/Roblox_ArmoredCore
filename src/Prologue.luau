-- Chapter presentation. Effects and camera recoil use the pilot's existing pools.
local P={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local K,T=Enum.KeyCode,Enum.UserInputType
local clamp=math.clamp
local function unit(t)return clamp(t,0,1)end
-- 1050 x 590 concept board. Keep the world visible on the right. All text
-- stays native so Korean glyphs, time and armour remain sharp at any scale.
local function missionReport(parent,elapsed,actor,resumed,leave)
    local rgb=Color3.fromHex
    local orange,white,muted='FF831C','FAFAF7','D5D5D5'
    local function tile(root,key,x,y,w,h,tint,alpha,angle)
        local p=Instance.new('Frame')
        p.Name=key;p.BackgroundColor3=rgb(tint);p.BackgroundTransparency=alpha or 0
        p.BorderSizePixel=0;p.Position=UDim2.fromOffset(x,y);p.Size=UDim2.fromOffset(w,h)
        p.Rotation=angle or 0;p.Parent=root
        return p
    end
    local report=tile(parent,'AfterAction',0,0,1,1,'0D1119',1)
    report.Size=UDim2.fromScale(1,1);report.ZIndex=12
    local veil=tile(report,'Shade',0,0,1,1,'0C1019',.02)
    local grad=Instance.new('UIGradient')
    grad.Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.42,.049),
        NumberSequenceKeypoint.new(.63,.21),NumberSequenceKeypoint.new(1,1)})
    grad.Parent=veil
    local board=tile(report,'Report',0,0,410,590,'0D1119',1)
    board.AnchorPoint=Vector2.new(0,.5)
    local zoom=Instance.new('UIScale');zoom.Parent=board
    local function label(key,x,y,w,h,value,px,tint,heavy)
        local l=Instance.new('TextLabel')
        l.Name=key;l.Position=UDim2.fromOffset(x,y);l.Size=UDim2.fromOffset(w,h)
        l.Text=value;l.TextSize=px;l.TextColor3=rgb(tint)
        l.TextXAlignment=Enum.TextXAlignment.Left;l.BackgroundTransparency=1
        l.Font=heavy and Enum.Font.GothamBlack or Enum.Font.GothamBold
        l.Parent=board
        return l
    end
    local badge=tile(board,'Anvil',35,56,42,25,white,1)
    for i,row in {{0,0,43},{3,3,38},{8,6,27},{15,9,16},{17,12,12},{17,15,12},{14,18,18},{11,21,24}} do
        tile(badge,'Forge',row[1],row[2],row[3],3,white)
    end
    tile(board,'Rule',89,51,1,35,muted,.33)
    label('Unit',103,47,309,21,'FORGE FEDERATION',16,white,true)
    label('Title',103,68,260,19,'작전 종료 보고서',14,muted)
    label('Chapter',35,108,295,24,'CHAPTER 00',19,orange,true)
    label('Mission',32,130,355,57,'조난 신호',48,white,true)
    label('Success',35,187,270,33,'임무 완료',27,orange,true)
    local function check(x,y)
        tile(board,'Check',x,y+6,8,3,orange,0,45)
        tile(board,'Check',x+4,y+4,15,3,orange,0,-48)
    end
    check(153,198)
    for _,y in {232,370,456} do tile(board,'Line',35,y,349,1,muted,.38) end
    label('Heading',36,241,264,30,'작전 결과',22,white,true)
    for i,goal in {'화물칸 확보','강하 포드 탑승','행성 착륙 성공'} do
        local y=280+(i-1)*30
        local tick=tile(board,'Complete',42,y,19,19,orange)
        tile(tick,'Interior',1,1,17,17,'141720')
        check(43,y+3)
        label('Objective'..i,76,y-4,290,26,goal,18,white)
    end
    tile(board,'Divide',201,385,1,57,muted,.65)
    label('ClockLabel',38,381,162,21,resumed and '재개 후 임무 시간' or '임무 시간',15,muted)
    label('ArmorLabel',231,381,144,21,'남은 장갑',15,muted)
    local minutes=math.floor(elapsed/60)
    label('MissionTime',37,402,162,41,string.format('%02d:%02d',minutes,math.floor(elapsed)%60),minutes>99 and 30 or 37,white,true)
    label('RemainingArmor',230,402,156,41,string.format('%d%%',math.round(100*actor.hp/actor.maxHp)),37,white,true)
    tile(board,'Brief',35,473,354,31,'12151D',.09)
    tile(board,'Next',35,473,92,31,'393B41',.04)
    tile(board,'Slash',134,474,5,29,orange,0,29)
    label('NextTitle',46,473,82,31,'다음 작전',15,white)
    label('Destination',154,473,235,31,'CHAPTER 01  채굴 시설 확보',15,white)
    local back=Instance.new('TextButton')
    back.Name='Hangar';back.Text='';back.BorderSizePixel=0;back.BackgroundColor3=rgb(orange)
    back.Position=UDim2.fromOffset(35,524);back.Size=UDim2.fromOffset(272,46)
    back.Parent=board
    local caption=label('ReturnLabel',56,524,194,46,'격납고로 복귀',23,'090D13',true)
    caption.ZIndex=2
    tile(back,'Arrow',226,22,25,3,'090D13')
    for _,side in {-1,1} do tile(back,'Tip',237,22+side*5,15,3,'090D13',0,-side*43) end
    back.Activated:Connect(leave)
    local frame=label('FrameID',0,0,218,29,'/   '..actor.frame.code..'  /  '..actor.frame.name,16,white)
    frame.Parent=report;frame.AnchorPoint=Vector2.new(1,0);frame.TextXAlignment=Enum.TextXAlignment.Right
    frame.TextStrokeTransparency=.45
    local idScale=Instance.new('UIScale');idScale.Parent=frame
    return function(size,age)
        local sc=math.min(size.X/916,size.Y/590)
        zoom.Scale=sc;idScale.Scale=sc
        local reveal=unit(age/.38)
        local left=math.max(0,(size.X-1050*sc)*.072)
        board.Position=UDim2.new(0,left-23*sc*(1-reveal)^3,.5,0)
        veil.Size=UDim2.new(0,left+568*sc,1,0)
        frame.Position=UDim2.new(1,-25*sc,0,math.max(48,34*sc))
        veil.BackgroundTransparency=.02+.42*(1-reveal)^2
    end
end
local function uiFor(player)
    local gui=Instance.new('ScreenGui')
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    gui.Name='DistressCall';gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false;gui.DisplayOrder=21
    gui.Parent=player:WaitForChild('PlayerGui')
    local function label(x,y,w,h,n,tint)
        local l=Instance.new('TextLabel');l.AnchorPoint=Vector2.new(.5,.5);l.Position=UDim2.fromScale(x,y)
        l.Size=UDim2.fromScale(w,h);l.TextColor3=Color3.fromHex(tint or 'FFF2D6')
        l.Font=Enum.Font.GothamBold;l.TextScaled=true;l.TextWrapped=true;l.BorderSizePixel=0
        l.BackgroundColor3=Color3.fromHex('10171D');l.BackgroundTransparency=.12;l.Text=''
        local bound=Instance.new('UITextSizeConstraint');bound.MaxTextSize=n;bound.Parent=l
        l.Parent=gui;return l
    end
    local shade=label(.5,.5,1,1,14);shade.BackgroundColor3=Color3.fromRGB(0,0,0)
    local goal=label(.025,.167,.325,.048,18,'FFE7BF')
    goal.AnchorPoint=Vector2.new(0,.5);goal.TextXAlignment=Enum.TextXAlignment.Left
    goal.Name='Objective';goal.BackgroundTransparency=.15;goal.TextStrokeTransparency=.38
    local inset=Instance.new('UIPadding');inset.PaddingLeft=UDim.new(0,12);inset.PaddingRight=UDim.new(0,8);inset.Parent=goal
    local fade=Instance.new('UIGradient')
    fade.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.85,.03),NumberSequenceKeypoint.new(1,.8)})
    fade.Parent=goal
    local sub=label(.5,.765,.62,.054,19)
    sub.BackgroundTransparency=1;sub.TextStrokeTransparency=.22
    local hint=label(.5,.45,.26,.083,21,'FFDC36')
    hint.Size=UDim2.fromOffset(246,46)
    local scale=Instance.new('UIScale');scale.Parent=hint
    local icon=Instance.new('Frame');icon.BackgroundColor3=Color3.fromHex('252F39');icon.BorderSizePixel=0
    icon.Size=UDim2.fromOffset(36,54);icon.Position=UDim2.new(0,-45,.5,-27);icon.Parent=hint
    local curve=Instance.new('UICorner');curve.CornerRadius=UDim.new(.48,0);curve.Parent=icon
    local stroke=Instance.new('UIStroke');stroke.Color=Color3.fromHex('F9FAF1');stroke.Thickness=2;stroke.Parent=icon
    local click=Instance.new('Frame');click.Size=UDim2.fromOffset(15,21);click.BorderSizePixel=0
    click.BackgroundColor3=Color3.fromHex('FFE332');click.Parent=icon
    local rounded=Instance.new('UICorner');rounded.Parent=click
    local waypoint=label(.5,.33,.12,.036,16,'ACFFFF')
    waypoint.BackgroundTransparency=.21;waypoint.TextStrokeTransparency=.42
    local measure=Instance.new('UIScale');measure.Parent=waypoint
    waypoint.Size=UDim2.fromOffset(144,28)
    local function trim(parent,xy,wh,tint,rotate)
        local b=Instance.new('Frame');b.AnchorPoint=Vector2.new(.5,.5)
        b.Position=xy;b.Size=wh;b.Rotation=rotate or 0;b.BackgroundColor3=Color3.fromHex(tint)
        b.BorderSizePixel=0;b.Parent=parent
        return b
    end
    trim(goal,UDim2.fromOffset(-11,0),UDim2.new(0,3,1,0),'FFAC44').AnchorPoint=Vector2.new(0,0)
    waypoint.Name='Destination'
    trim(waypoint,UDim2.fromScale(.5,1),UDim2.fromScale(.73,.074),'5CBCC5')
    local pointer=trim(waypoint,UDim2.new(.5,0,1,12),UDim2.fromOffset(18,18),'1F3642',45)
    trim(pointer,UDim2.fromScale(.5,.5),UDim2.fromOffset(10,10),'6AE5EF')
    trim(pointer,UDim2.fromScale(.5,.5),UDim2.fromOffset(5,5),'18303A')
    trim(hint,UDim2.fromScale(0,.5),UDim2.fromOffset(3,46),'FFCE24')
    local skip=label(.88,.92,.2,.032,14);skip.BackgroundTransparency=1;skip.TextStrokeTransparency=.3
    skip.Text='Space   건너뛰기'
    local pickup=Instance.new('CanvasGroup')
    pickup.Name='NewWeapon';pickup.Parent=gui;pickup.AnchorPoint=Vector2.new(.5,.5)
    pickup.Position=UDim2.fromScale(.5,.39);pickup.Size=UDim2.fromOffset(382,131)
    pickup.BackgroundColor3=Color3.fromHex('101B25');pickup.BackgroundTransparency=.08
    pickup.Visible=false;pickup.BorderSizePixel=0
    local zoom=Instance.new('UIScale');zoom.Parent=pickup
    trim(pickup,UDim2.fromScale(.5,.01),UDim2.fromOffset(382,3),'F5993C')
    local function line(text,y,sz,tint)
        local l=label(.713,y,.542,.247,sz,tint)
        l.Parent=pickup;l.Text=text;l.BackgroundTransparency=1;l.TextXAlignment=Enum.TextXAlignment.Left
        return l
    end
    line('신규 무장 획득',.24,15,'FFAC50')
    local name=line('',.485,22,'FFF2DC')
    local qty=line('',.744,16,'93E6EE')
    local preview=Instance.new('ViewportFrame');preview.Size=UDim2.fromScale(.433,1)
    preview.BackgroundTransparency=1;preview.Ambient=Color3.fromHex('C1CAD7');preview.LightColor=Color3.fromHex('FFE8C0')
    preview.LightDirection=V(.6,-1,-.66);preview.Parent=pickup
    local eye=Instance.new('Camera');eye.FieldOfView=39;eye.Parent=preview;preview.CurrentCamera=eye
    local model
    local function award(id,rig,rounds)
        if model then model:Destroy() end
        model=Instance.new('Model');model.Parent=preview
        for _,limb in {'Gun','Rotor'} do
            local copy=rig[limb]:Clone();copy.Parent=model
            for _,p in copy:GetDescendants() do
                if p.Name=='Joint' or p:IsA('SurfaceAppearance') then p:Destroy()
                elseif p:IsA('BasePart') then p.LocalTransparencyModifier=0 end
            end
        end
        name.Text=id==4 and 'R04   일제 발사기' or 'R01   회전 기관포'
        qty.Text=id==4 and '3회 사용 후 기관포 복귀' or ('탄약 '..rounds..'발   ·   유압 펀치 장착')
    end
    local function spin(age,size)
        pickup.Visible=model~=nil and age<1.65
        if not pickup.Visible then return end
        zoom.Scale=clamp(math.min(size.X/990,size.Y/655),.62,1.24)*(.93+.07*unit(age/.14))
        pickup.GroupTransparency=1-unit(age/.12)*unit((1.65-age)/.35)
        local center=model:GetPivot().Position
        local angle=age*.52-.72
        eye.CFrame=CFrame.lookAt(center+V(10.5*math.cos(angle),4,10.5*math.sin(angle)),center)
    end
    local function show(l,t)
        l.Visible=t~=nil and t~=''
        if l==goal and t then
            local size=workspace.CurrentCamera.ViewportSize
            local fs=clamp(size.Y*.023,13,18)
            l.Size=UDim2.fromOffset(math.min(size.X*.37,math.max(120,fs*(utf8.len(t)*.97+3.2))),fs*2.13)
        end
        l.Text=t or ''
    end
    return {scale=scale,measure=measure,gui=gui,shade=shade,goal=goal,sub=sub,hint=hint,click=click,icon=icon,
        waypoint=waypoint,show=show,skip=skip,award=award,spin=spin}
end
local function pa(root)
    local v=Instance.new('AudioTextToSpeech');v.Parent=root
    v.VoiceId='1';v.Text='Emergency. Hostile boarding detected. All crew, evacuate immediately.'
    v.Volume=.12
    local out=Instance.new('AudioDeviceOutput');out.Parent=root
    local w=Instance.new('Wire');w.SourceInstance=v;w.TargetInstance=out;w.Parent=root
    v:Play()
    return v
end
local hints={track='Q   /   근접 자동 추적',guard='우클릭 유지   /   가드',dash='A · D  +  Shift   /   회피',claw='좌클릭   /   잔해 제거'}
local routeNames={'잔해 제거','수리 보급품','정비 구역','장비 개조','사격 통로','교전 위치','격벽','주 화물칸','포드 구역','04번 포드'}
function P.start(h,cp)
    local RS=game:GetService('ReplicatedStorage')
    local D=require(RS.Distress)
    local M=require(RS.ShipMotor)
    local Deck=require(RS.CargoDeck)
    local Net=require(RS.DuelNet)
    local Board=require(RS.Boarding)
    local Dir=require(RS.Direction)
    local Flight=require(RS.Flight)
    local Arms=require(RS.PilotArms)
    local s=D.start(M,cp)
    local g,a=s.g,s.g.a
    local deck=Deck.build(D,s,h.loader,h.template)
    local sight=Deck.sight(deck.root)
    local debrisView=Deck.throwView(deck.root)
    local gui=uiFor(h.player)
    local show=gui.show
    local Input=h.input
    local paused,first,tracking,melee=false,true,false,cp==1
    local keys={}
    local stage=cp==1 and 'wake' or cp==3 and 'intro' or 'play'
    local pitch=0
    local t,lag,yaw,tick,ko=0,0,0,0,0
    local stride=0
    local foot=V(0,0,D.z(8))
    local pilot,board,voice,escape
    local footYaw,footPitch,limp=0,0,0
    local booted,seenView,walked=nil,false,false
    local pickupTime,refitTime,changed=-100,-100,-1
    local skip=false
    local report,reportAge
    local resumed=cp>1
    local elapsed=0
    local lights=game:GetService('Lighting')
    local ambient=lights.Ambient
    local suit=C(foot)
    local aftershock=-100
    local lastStamp=0;local stamp=-100
    local function boom()
        aftershock=tick
        local breach=stage=='play' and V(a.x-11,14,a.z-17) or V(-10,14,-423)
        deck.flash.Parent.Position=breach
        deck.flash.Brightness=6
        h.play('crash',.51,.59)
        h.puff(breach,11,2)
        h.sparks(breach,32,h.orange,23)
    end
    local cam=workspace.CurrentCamera
    local models,rigs={},{}
    local hero=h.template:Clone();hero.Parent=deck.root
    models[1]=hero;rigs[1]=h.Rig.new(hero,false)
    local original={}
    for _,key in {'Gun','Rotor','Drive','Ram'} do
        for _,p in hero[key]:GetChildren() do
            if p:IsA('BasePart') then original[p]=p.Transparency end
        end
    end
    local function equip(on)
        for p,v in original do p.Transparency=on and v or 1 end
        for _,n in deck.clamps do
            for _,p in n:GetChildren() do if p.Name~='Origin' then p.Transparency=on and 1 or 0 end end
        end
    end
    equip(cp>1)
    local function mark()
        local glow=Instance.new('Highlight')
        glow.FillTransparency=.9;glow.FillColor=Color3.fromHex('FFDA22');glow.OutlineColor=glow.FillColor
        glow.Parent=deck.root;glow.Enabled=false;return glow
    end
    local glow,second=mark(),mark()
    local blur=Instance.new('BlurEffect');blur.Size=0;blur.Parent=cam
    local function set(name)
        t=0;stage=name;table.clear(keys)
        rigs[1]:cockpit(name=='play' and first)
        lag=0
        if name~='play' then sight();Deck.clearView(deck,cam.CFrame.Position,a,false);pitch=0;a.pitch=0;Board.inset(nil) end
        if name=='foot' then gui.shade.BackgroundTransparency=1;blur.Size=0 end
    end
    local function shot(at,focus,fov,bump)
        cam.CFrame=CFrame.lookAt(at,focus)*(bump or C());cam.Focus=C(focus);cam.FieldOfView=fov or 61
    end
    local function pos(x,y,d)return V(x,y,D.z(d))end
    local function load()
        for _,b in s.actors do
            if models[b.id] then continue end
            if b.infantry then
                models[b.id]=Deck.soldier(deck)
                local bar=Instance.new('BillboardGui')
                bar.Adornee=models[b.id].PrimaryPart;bar.StudsOffsetWorldSpace=V(0,6.7,0)
                bar.Size=UDim2.fromOffset(38,4);bar.AlwaysOnTop=false;bar.MaxDistance=108;bar.Parent=models[b.id]
                local bg=Instance.new('Frame');bg.Size=UDim2.fromScale(1,1);bg.BackgroundColor3=Color3.fromHex('201B1B')
                bg.BorderSizePixel=0;bg.Parent=bar
                b.bar=Instance.new('Frame');b.bar.BackgroundColor3=Color3.fromHex('FF7959');b.bar.BorderSizePixel=0;b.bar.Parent=bg
            else
                local m=(b.kind=='light' and h.scout or b.kind=='boss' and h.chief or h.enemy):Clone()
                m.Parent=deck.root;models[b.id]=m;rigs[b.id]=h.Rig.new(m,false)
            end
        end
    end
    local function draw(dt)
        load()
        if stage=='intro' then
            local f=Dir.ease((t-1.09)/2.52)
            local chief=s.chief
            chief.z=D.z(674-63*f);chief.walk=63*f
            chief.vz=math.min(20,150*f*(1-f))
            rigs[chief.id].march=f
            rigs[chief.id].clip=Dir.sample('Breaker',t)
            deck.signal.Brightness=1.3+2*math.abs(math.sin(t*6))
        else
            deck.signal.Brightness=s.exit.open and 0 or .18
        end
        local warning=s.reinforce and g.time-s.reinforce
        if warning and warning<4.3 then
            deck.signal.Brightness=1.9+1.6*math.sin(warning*11)
            if not s.siren then s.siren=true;h.play('servo',.85,.55);h.play('ring',.44,.65) end
        end
        for _,r in deck.pads do r.light.Brightness=warning and warning<4.3 and deck.signal.Brightness or 0 end
        local actor=rigs[1]
        if stage=='refit' then
            actor.clip=Dir.sample('Refit',t)
            actor.install=6*(1-Dir.ease((t-2.64)/.92))
        elseif stage=='wake' or stage=='foot' then
            actor.clip=Dir.sample('Boot',0)
        elseif stage~='board' then actor.clip=nil;actor.install=nil end
        if stage~='board' then actor:draw(a,dt,ko,false) end
        deck.headlight.Enabled=stage=='play' and not s.dead
        deck.head.CFrame=C(actor.eye or V(a.x,11,a.z))*A(0,-a.yaw,0)*A(a.pitch-.18,0,0)
        if s.phase=='cargo' or stage=='refit' then
            for i,n in deck.clamps do
                local side=i==1 and -1 or 1
                local socket=i==1 and actor.leftSocket or actor.rightSocket
                local cf=socket or C(a.x,6.8,a.z)*A(0,-a.yaw,0)*C(side*4.12,0,0)
                local slide=stage=='refit' and Dir.ease((t-1.54)/.95) or 0
                local reach=actor.inside and 2.05 or 1
                n:PivotTo(cf*C(side*slide*6,slide*.8,-reach-(i==2 and 4*unit(a.punch/.25)*unit((.55-a.punch)/.15) or 0)))
            end
        end
        for _,m in s.actors do
            local r=rigs[m.id]
            local age=m.down and g.time-m.down or 0
            if m.retired then continue end
            if r then r:draw(m,dt,age,false)
            else
                Deck.trooper(models[m.id],m,age)
                m.bar.Parent.Parent.Enabled=not m.arrival and m.hp>0
                m.bar.Size=UDim2.fromScale(unit(m.hp/m.maxHp),1)
            end
            if m.down and age>1.1 and not m.retired then
                for _,p in models[m.id]:GetDescendants() do
                    if p:IsA('BasePart') then p.LocalTransparencyModifier=unit((age-1.1)/.95) end
                end
                if age>2.05 then m.retired=true;models[m.id].Parent=nil end
            end
            if m.down and age<3.1 then Deck.burn(deck,m,models[m.id],age,h) end
        end
        for _,item in s.loot do
            if not item.model then item.model=Deck.loot(deck,item) end
            if item.taken and not item.removed then
                item.removed=true;item.model:Destroy();h.sparks(V(item.x,3,item.z),21,h.orange,19);h.play('shell',.47,1.24)
            end
        end
    end
    local self={state=s}
    a.yaw=cp==1 and math.pi or 0
    lights.Ambient=Color3.fromHex('393E4A')
    rigs[1]:cockpit(stage=='play' and first)
    draw(.016)
    if cp==1 then
        pilot=Arms.new(deck.root,Deck.part,Board.cache)
        local ok,v=pcall(pa,deck.root)
        if ok then voice=v end
    end
    task.defer(function()pcall(h.finish.paint,deck.root)end)
    local frozen=false
    local function freeze(on)
        if on==frozen then return end
        frozen=on
        if h.freeze then h.freeze(on) end
        for _,smoke in deck.smoke do smoke.TimeScale=on and 0 or 1 end
    end
    function self:close()
        freeze(false)
        Board.inset(nil)
        if board then board.close() end
        if escape then escape.restore() end
        lights.Ambient=ambient
        deck.root:Destroy();blur:Destroy();gui.gui:Destroy();h.panel:show(false)
        Input.MouseBehavior=Enum.MouseBehavior.Default;Input.MouseIconEnabled=true
    end
    function self:lost()
        if report then return end
        paused=true
        table.clear(keys)
    end
    function self:key(input,down)
        local k=input.KeyCode
        if input.UserInputType==T.MouseButton1 then k='fire'
        elseif input.UserInputType==T.MouseButton2 then k='guard'
        elseif k==K.LeftShift or k==K.RightShift then k='dash' end
        if not down then keys[k]=nil;return end
        if report then
            if k==K.Return or k==K.Space or k==K.Backspace then self.complete=true end
            return
        end
        if k==K.P then paused=not paused;table.clear(keys);return end
        if paused then
            if k==K.R then self.restart=s.cp elseif k==K.Backspace then self.leave=true end
            return
        end
        if stage~='play' and stage~='foot' then
            if k==K.Space then skip=true end
            return
        end
        if stage=='foot' then keys[k]=true;return end
        if s.wait then
            local w=s.wait
            if w=='dash' and (k==K.A or k==K.D or k==K.W or k==K.S) then keys[k]=true;return end
            if k~=({claw='fire',guard='guard',track=K.Q,dash='dash'})[w] then return end
            s.wait=nil
            if w=='track' then tracking=true;return end
            if w=='dash' then keys.guard=nil;keys.evade=true end
            if w=='guard' then s.guardUntil=g.time+.21 end
        end
        if k==K.F and s.phase~='cargo' then
            melee=not melee;changed=g.time;keys.fire=nil;keys.tap=nil;a.queued=0
            h.play('servo',.22,melee and .76 or 1.24)
        elseif k==K.V then first=not first;seenView=true;rigs[1]:cockpit(first)
        elseif k==K.E and g.scrap then keys.grab=true
        elseif k==K.Q and (not s.lessons or s.lessons.track) then tracking=not tracking
        elseif k=='dash' then keys.boost=true
        elseif k=='fire' and not keys.guard then keys.tap=true;keys.fire=true
        elseif k=='guard' then keys.guard=true;keys.tap=nil;a.queued=0
        else keys[k]=true end
    end
    local function step(dt)
        local x=(keys[K.D] and 1 or 0)-(keys[K.A] and 1 or 0)
        local y=(keys[K.W] and 1 or 0)-(keys[K.S] and 1 or 0)
        if stage=='foot' then
            local mouse=Input:GetMouseDelta()
            footYaw=M.wrap(footYaw+mouse.X*.0036)
            footPitch=clamp(footPitch-(mouse.Y or 0)*.003,-.88,.98)
            local moving=x~=0 or y~=0
            limp+=((moving and 1 or 0)-limp)*(1-math.exp(-dt*15))
            if moving then
                local prev=stride
                stride+=dt*8.4
                if math.floor(prev/math.pi)<math.floor(stride/math.pi) then h.play('step',.22,math.sin(stride)>0 and 1.15 or 1.4) end
                local face=A(0,-footYaw,0)
                foot+=(face.RightVector*x+face.LookVector*y)*dt*(9.4-2.3*math.sin(stride))/math.max(1,math.sqrt(x*x+y*y))
            end
            foot=V(clamp(foot.X,-20,20),0,clamp(foot.Z,D.z(28),D.z(0)))
            suit=C(foot)*A(0,-footYaw,0)
            if (foot-pos(0,0,35)).Magnitude<10.3 then
                set('board');pilot.model:Destroy()
                board=Board.new(C(a.x,0,a.z)*A(0,math.pi,0),h.player,Deck.part,h.play,rigs[1],a,suit*C(0,0,-9.5))
            end
            return
        end
        if stage~='play' or s.wait or s.dead then return end
        local target=s:target()
        local lock=target and not a.carry and tracking and melee and s.phase~='cargo' and M.relative(a,target)<66 and M.trace(a.x,a.z,target.x-a.x,target.z-a.z,0)==1
        local delta=Input:GetMouseDelta()
        pitch=M.elevate(pitch,delta.Y)
        if not lock then
            yaw=M.wrap(yaw+M.manual(a,g.b,delta.X,(keys[K.Right] and 1 or 0)-(keys[K.Left] and 1 or 0),dt,tracking and target~=nil))
        end
        lag+=dt
        while lag>=M.dt do
            lag-=M.dt
            if lock then yaw=M.follow(a,target,M.dt) end
            local u={x=keys.evade and (x==0 and 1 or x) or x,z=keys.evade and 0 or y,grab=keys.grab,
                yaw=yaw,pitch=pitch,guard=keys.guard or g.time<(s.guardUntil or 0),dash=keys.boost,tracking=tracking,
                fire=not melee and (keys.tap or keys.fire) and not keys.guard,punch=melee and keys.tap}
            local live=g.stop<=0
            s:tick(u)
            if live then keys.evade=nil;keys.grab=nil;keys.tap=nil;keys.boost=nil end
            if (x~=0 or y~=0) and a.walk>1.5 then walked=true end
            if s.phase=='cargo' and not s.debris.open and math.cos(a.yaw)>.2 and a.pitch<.28 and a.z<D.z(94) and a.punchCD<=0 and a.dash<=0 and not s.clawShown then
                s.clawShown=true;s.wait='claw';a.vx=0;a.vz=0
            end
            if s.cut then
                local name=s.cut;s.cut=nil;set(name)
                if name=='intro' then
                    for _,m in s.actors do if m.hp>0 then m.hp=0;m.down=g.time end end
                    a.x=0;a.z=D.z(529);a.yaw=0;a.vx=0;a.vz=0;a.kx=0;a.kz=0
                    a.dash=0;a.boostCD=0;a.queued=0;a.punchCD=0;a.hot=false;a.heat=0;a.punch=0;a.gunCD=0;a.energy=100;a.stun=0
                    s:boss();yaw=0;melee=false;tracking=false
                elseif name=='refit' then
                    a.x=0;a.z=D.z(300);a.yaw=0;a.vx=0;a.vz=0;a.kx=0;a.kz=0;a.punch=0;a.dash=0;a.queued=0;a.guard=false
                    rigs[1].feet={}
                elseif name=='drop' then
                    rigs[1]:cockpit(true)
                    escape=Flight.new(deck,Deck.part,h,a,rigs[1],hero,gui)
                    h.play('servo',.7,.7)
                end
                break
            end
            if s.wait or s.dead then
                lag=0
                if s.wait=='dash' then
                    local kept={}
                    for _,code in {K.W,K.A,K.S,K.D} do kept[code]=keys[code] end
                    keys=kept
                else table.clear(keys) end
                break
            end
        end
        if s.cp~=cp then cp=s.cp;h.save(cp) end
    end
    local function waypoint(v,name,origin,heading)
        local pt,inside=cam:WorldToViewportPoint(v)
        local size=cam.ViewportSize
        local theta=M.wrap(math.atan2(v.X-origin.X,origin.Z-v.Z)-heading)
        local x=inside and clamp(pt.X/size.X,.135,.865) or theta>0 and .86 or .14
        local y=inside and clamp(pt.Y/size.Y-.11,.28,.63) or .42
        if math.abs(x-.5)<.13 then y=math.min(y,.335) end
        gui.waypoint.Position=UDim2.fromScale(x,y)
        local dist=math.floor((v-origin).Magnitude+.5)
        local arrow=inside and '' or theta>0 and '  ▶' or '◀  '
        local marker=name..'   '..dist..' ST'
        gui.waypoint.Size=UDim2.fromOffset(22+16*utf8.len(name)+8.9*(#tostring(dist)+4)+(inside and 0 or 18),27)
        show(gui.waypoint,theta>0 and (marker..arrow) or (arrow..marker))
    end
    local function cut(dt)
        local function cross(at)return t-dt<at and t>=at end
        if stage=='wake' then
            if voice then pcall(function()voice.Volume=.1+.7*unit(t/4)end) end
            if cross(1) or cross(6.43) then boom() end
            if cross(4) then h.play('ring',.38,.6) end
            local q=math.max(0,t-3.58)
            gui.shade.BackgroundTransparency=Dir.ease((t-3.24)/1.84)*(1-.72*math.exp(-((q-1.07)^2)/.016))
            blur.Size=17*(1-Dir.ease((t-4)/3.42))
            show(gui.sub,t<.4 and '' or t<3.6 and '경고. 바르켄 제국 병력이 함내에 침입했습니다.' or '전 승무원은 즉시 대피하십시오.')
            gui.sub.TextTransparency=1-unit((t-.4)*1.3)
            pilot:pose(C(foot),Dir.sample('Wake',q),-.075,Dir.shock(tick-aftershock,.85),76)
            if t>=8.05 then
                gui.sub.TextTransparency=0;set('foot')
                if voice then pcall(function()voice:Stop()end) end
            end
        elseif stage=='foot' then
            if cross(.81) or t>3 and (t-3)%5<dt then boom() end
            pilot:limp(suit,stride,limp,footPitch,Dir.shock(tick-aftershock,.92))
            show(gui.goal,'WASD    07번 기체에 탑승')
            waypoint(pos(0,8,35),'탑승',foot+V(0,4.5,0),footYaw)
        elseif stage=='board' then
            board.step(t)
            if t>=Board.duration then
                board.close();board=nil;a.yaw=0;yaw=0;booted=g.time
                set('play')
            end
        elseif stage=='refit' then
            local close=Dir.ease(t/1.36)
            local pull=Dir.ease((t-1.54)/.95)
            local dock=Dir.ease((t-2.64)/.92)
            local release=Dir.ease((t-3.91)/.79)
            local shock=Dir.shock(t-1.48,.34)*Dir.shock(t-3.55,.58)
            if t<2.61 then
                shot(pos(-15+t*2,8.7,313+t*1.9),pos(-4,7.4,302),55-9*close,shock)
            elseif t<4.13 then
                shot(pos(-12,6.27+1.25*dock,310),pos(-5,6.43,302),43,shock)
            else
                shot(pos(-1+9*(t-4.13),6.78,320),pos(0,8,300),49,shock)
            end
            for _,arm in deck.arms do
                local side=arm[3]
                local offset=5-5*close+5.8*(pull-dock)+5*release
                Deck.drive(arm,(arm[2]+V(side*offset,2-3.4*close+.8*pull-.8*dock+3*release,-1.25))*A(0,0,side*.14*(pull-dock)))
                if math.abs(t-1.53)<.17 or math.abs(t-3.55)<.21 then
                    h.sparks(pos(0+side*4.6,6.8,301),3,h.orange,14)
                end
            end
            if cross(.23) or cross(2.56) then h.play('servo',.62,.73) end
            if cross(1.5) or cross(3.55) then h.play('shell',.67,.71) end
            if cross(4.4) then h.play('air',.53,1.35) end
            show(gui.sub,t<2.54 and '비상 개조   /   작업용 집게 분리' or 'M01  유압 펀치     +     R01  회전 기관포')
            if t>=2.57 and s.phase=='cargo' then
                s:equip();equip(true);melee=true;h.save(2);cp=2
            end
            if t>=5.38 then
                yaw=0;rigs[1].clip=nil;rigs[1].install=nil
                gui.award(1,hero,s.ammo);pickupTime=g.time;refitTime=g.time
                set('play')
            end
        elseif stage=='intro' then
            local boss=s.chief
            local reveal=Dir.ease((t-1.1)/2.52)
            if cross(.34) then
                h.play('servo',.71,.54)
                for _,j in {-1,1} do h.puff(pos(j*8,1.3,656),14,3.8) end
            end
            local count=math.floor(reveal*10)
            if count>lastStamp and t<4 then
                lastStamp=count;stamp=t
                h.play('step',count==10 and .78 or .43,.59)
                h.puff(V(boss.x+(count%2==0 and -2.22 or 2.22),.8,boss.z+2.2),7,1.65)
            end
            local rumble=Dir.shock(t-stamp,count==10 and .91 or .37)
            if cross(3.89) then h.play('servo',.62,.93) end
            if cross(4.18) then h.play('shell',.64,.58);h.sparks(rigs[boss.id].fist,12,h.orange,17) end
            if t<1.94 then
                shot(pos(-8+t,3.7,625-t),pos(0,8.2,663),51-t*3,rumble)
            elseif t<3.46 then
                shot(pos(10-4*reveal,2.4+3*reveal,575+reveal*14),V(0,6.8,boss.z),43,rumble)
            else
                shot(pos(8-(t-3.46)*4,8.33,595-(t-3.46)*1.6),pos(0,9.2,611),43+4*(t-3.46),rumble)
            end
            if t>=2.37 then show(gui.sub,'바르켄 제국    /    12   BREAKER') end
            if t>=4.96 then
                boss.z=D.z(611);boss.vz=0;boss.walk=0;boss.steps=0
                rigs[boss.id].clip=nil;rigs[boss.id].march=nil;rigs[boss.id].feet={}
                set('play')
                rigs[1]:draw(a,dt,0,false)
                h.camera(dt,M.relative(a,boss),a,first,M,rigs[1])
            end
        elseif stage=='drop' then
            escape.step(t,dt)
            if t>=Flight.duration then
                -- Record the checkpoint on arrival even if the pilot leaves the report open.
                h.save(5)
                gui.skip.Visible=false;show(gui.sub,nil)
                Input.MouseBehavior=Enum.MouseBehavior.Default;Input.MouseIconEnabled=true
                reportAge=0
                report=missionReport(gui.gui,elapsed,a,resumed,function() self.complete=true end)
                report(cam.ViewportSize,reportAge)
            end
        end
    end
    function self:frame(dt)
        cam.CameraType=Enum.CameraType.Scriptable
        if report then
            reportAge+=dt
            report(cam.ViewportSize,reportAge)
            escape.hold(reportAge,dt)
            return
        end
        Input.MouseBehavior=paused and Enum.MouseBehavior.Default or Enum.MouseBehavior.LockCenter
        Input.MouseIconEnabled=paused
        if paused then
            freeze(true)
            gui.sub.TextTransparency=0
            show(gui.sub,'일시 정지    P 계속    R 체크포인트    Backspace 격납고')
            return
        end
        local size=cam.ViewportSize
        gui.scale.Scale=clamp(math.min(size.X/980,size.Y/630),.5,1.18)
        gui.measure.Scale=clamp(math.min(size.X/954,size.Y/683),.66,1.24)
        if skip then
            skip=false
            if stage=='drop' then t=Flight.duration end
            t=({wake=8.06,board=Board.duration,refit=5.39,intro=4.97})[stage] or t
        end
        g.inside=first
        step(dt)
        local stopped=stage=='play' and s.wait~=nil
        freeze(stopped)
        if stopped then dt=0 end
        if stage=='play' or stage=='foot' then elapsed+=dt end
        tick+=dt;t+=dt
        for _,label in {gui.goal,gui.sub,gui.hint,gui.waypoint} do show(label,nil) end
        gui.shade.BackgroundTransparency=1;glow.Enabled=false;second.Enabled=false
        gui.skip.Visible=stage~='foot' and stage~='play' and stage~='board' and (stage~='drop' or t<Flight.duration-.35)
        deck.flash.Brightness*=math.exp(-dt*8)
        if s.repaired and deck.service~=1 then
            deck.service=math.min(1,(deck.service or 0)+dt*2.1)
            deck.serviceRail:PivotTo(deck.serviceBase+V(0,-5*deck.service,0))
        end
        if (s.rangeClear or s.cp>=3) and deck.unlocked~=1 then
            deck.unlocked=math.min(1,(deck.unlocked or 0)+dt*2.3)
            deck.barricade:PivotTo(deck.barrierBase+V(0,-4*deck.unlocked,0))
        end
        for k,door in deck.hatches do
            if k=='debris' then
                if s.debris.open and not door.removed then door.removed=true;door.m:Destroy() end
                continue
            end
            local want=s[k].open and 1 or 0
            if k=='exit' and stage=='intro' then
                door.lift=Dir.ease((t-.38)/1.05)*(1-Dir.ease((t-2.28)/1.09))
            elseif k=='exit' and s.reinforce and not s.exit.open then
                local f=g.time-s.reinforce
                door.lift=Dir.ease((f-.12)/.77)*(1-Dir.ease((f-3.34)/.87))
            elseif door.lift~=want then door.lift+=clamp(want-door.lift,-dt*1.2,dt*1.2) end
            door.m:PivotTo(door.cf+V(0,23*door.lift,0))
        end
        if s.broke then s.broke=nil;if h.fracture then h.fracture(pos(0,5,110)) end;h.play('crash',.7,.85);h.sparks(pos(0,5,110),32,h.orange,30) end
        if tick%.35<dt then
            for i,l in deck.lamps do l.Brightness=math.sin(tick*3+i)>.6 and .18 or .98 end
            local focus=stage=='foot' and foot or V(a.x,8,a.z)
            Deck.damage(deck,focus,tick,h,stage=='drop')
        end
        if s.dead then ko+=dt;if ko>=2 then self.restart=s.cp end end
        if stage~='drop' then draw(dt) else deck.headlight.Enabled=false end
        gui.spin(stage=='play' and not stopped and g.time-pickupTime or 4,size)
        for _,e in g.events do
            local actor=e.a
            local r=rigs[actor.id] or {muzzle=V(actor.x,3.55,actor.z),fist=V(actor.x,3,actor.z)}
            h.event(e,r,g)
        end
        table.clear(g.events)
        if not stopped then h.fx(dt,g) end
        local live=stage=='play'
        h.panel:show(live)
        if not live then cut(dt);return end
        local b=s:target()
        local dist,ang=70,0
        if b then dist,ang=M.relative(a,b) end
        local depth=dist
        local crate
        for _,item in s.loot do
            if item.taken then continue end
            local d,angle=M.relative(a,item)
            if d<math.min(depth,95) and math.abs(angle)<.8 and math.abs(math.sin(angle)*d)<4
                and M.trace(a.x,a.z,item.x-a.x,item.z-a.z,0)==1 then
                depth=d;crate=item
            end
        end
        if not stopped then
            h.camera(dt,dist,a,first,M,rigs[1],depth)
            Deck.clearView(deck,cam.CFrame.Position,a,not first)
            if first then sight() else sight(cam.CFrame.Position,V(a.x,9,a.z)) end
        end
        if not stopped and not s.dead and (s.phase=='exit' or s.phase=='cargo') then
            if tick%7.85<dt then boom() end
            cam.CFrame*=Dir.shock(tick-aftershock,s.phase=='exit' and .65 or .2)
        end
        local leg=s.phase=='exit' and math.min(10,s.route) or s.route
        local node=D.route[leg]
        local repair=s.debris.open and not s.repaired
        local range=s.phase=='armed' and not s.rangeClear and a.z<D.z(368)
        local msg
        if s.dead then msg='기체 대파   /   체크포인트 복구 중'
        elseif s.phase=='cargo' then msg=not s.debris.open and '통로를 막은 잔해 제거' or repair and '수리 보급품 파괴' or '정비실로 이동'
        elseif s.phase=='armed' then msg=range and '상부 통로 보병 격퇴' or '주 화물칸 진입'
        elseif s.phase=='exit' then msg='비상 탈출   /   04번 강하 포드로 이동'
        elseif s.phase=='relief' then
            local left=0
            for _,enemy in s.actors do if enemy.hp>0 then left+=1 end end
            msg='바르켄 증원 격퇴   /   '..left..'대 남음'
        else msg='화물칸 확보   /   BREAKER' end
        show(gui.goal,not s.wait and not s.dead and msg or nil)
        g.ammoCount=s.ammo;g.salvoCount=0
        local best,nearest=math.huge,nil
        g.nearest=nil
        for i,r in g.scrap or {} do
            local d=M.relative(a,r)
            if not r.owner and not r.arc and (r.ready or 0)<=g.time and d<best then
                best=d;nearest=r;g.nearest=i
            end
        end
        if g.scrap then debrisView.paint(Net,M,g,rigs,first)
        elseif debrisView and s.cp>=2 then debrisView.close();debrisView=nil;g.pick=nil end
        if not s.wait then
            if s.dead then show(gui.sub,msg)
            elseif a.carry then show(gui.sub,'마우스로 착지점 조준    •    E   던지기')
            elseif g.time<(s.untilTime or 0) then show(gui.sub,s.notice)
            elseif repair then show(gui.sub,'보급품에 접근해 좌클릭   •   장갑 수리')
            elseif s.phase=='cargo' and not s.debris.open and a.z<D.z(94) then show(gui.sub,'잔해를 보고 좌클릭')
            elseif s.phase=='cargo' and booted and g.time-booted<4.5 and not seenView then
                show(gui.sub,'V    시점 전환    •    WASD    이동')
            elseif s.phase=='cargo' and not walked then show(gui.sub,'WASD    기체 이동      •      마우스    상하좌우 조준')
            elseif range and s.ammo==0 then show(gui.sub,nearest and '노란 잔해에 접근해 E   •   들어 올리기' or '잔해 재확보 중')
            elseif s.phase=='armed' and not s.rangeClear and melee and g.time-refitTime>1.65 then show(gui.sub,'F    회전 기관포로 전환')
            elseif range then show(gui.sub,g.pick and '좌클릭  사격    •    E  잔해 들기' or '보병을 조준해 좌클릭   •   짧게 끊어 사격')
            elseif crate and depth<34 then show(gui.sub,'보급품 파괴   •   '..(crate.kind=='repair' and '장갑 수리' or '기관포 탄약'))
            elseif (s.phase=='boss' or s.phase=='relief') and s.ammo==0 and not melee then show(gui.sub,'탄약 소진   •   F    유압 펀치') end
        end
        if s.phase=='cargo' and not s.debris.open and not walked then show(gui.goal,nil) end
        if not s.wait and not s.dead then
            if repair then
                glow.Adornee=s.loot[1].model;glow.Enabled=true
                waypoint(pos(0,5,153),'수리 보급품',V(a.x,6,a.z),a.yaw)
            elseif range then
                if nearest and s.ammo==0 and not a.carry and not g.pick then
                    waypoint(V(nearest.x,2,nearest.z),'투척용 잔해',V(a.x,6,a.z),a.yaw)
                end
            elseif node and (s.phase=='cargo' or s.phase=='armed' or s.phase=='exit') then
                waypoint(pos(node[1],6,node[2]),routeNames[leg],V(a.x,6,a.z),a.yaw)
            end
        end
        if s.wait then
            local w=s.wait
            gui.shade.BackgroundTransparency=.73
            local foe=s.chief and models[s.chief.id]
            glow.Adornee=w=='claw' and deck.clamps[2] or w=='track' and foe or w=='dash' and foe.Ram or hero.Ram
            glow.Enabled=true
            if w=='claw' then second.Adornee=deck.hatches.debris.m;second.Enabled=true end
            if w=='guard' then second.Adornee=hero.Gun;second.Enabled=true end
            local loc=w=='claw' and deck.clamps[2]:GetPivot().Position
                or w=='dash' and rigs[s.chief.id].fist or w=='track' and V(s.chief.x,8,s.chief.z) or rigs[1].fist
            local pt,inView=cam:WorldToViewportPoint(loc)
            local x,y=.5,.67
            if inView then
                x=clamp(pt.X/size.X+(pt.X>size.X*.5 and -.136 or .16),.26,.79)
                y=clamp(pt.Y/size.Y-.1,.29,.68)
                if math.abs(x-.5)<.13 then y=.665 end
            end
            gui.hint.Position=UDim2.fromScale(x,y)
            gui.icon.Visible=w=='guard' or w=='claw'
            gui.click.Position=UDim2.fromOffset(w=='guard' and 19 or 2,3)
            show(gui.hint,hints[w])
        end
        g.hideMark=stopped or a.carry~=nil or (b and b.infantry)
        g.ship=true;g.shipWeapon=s.phase=='cargo' and '작업용 집게' or nil;g.noTarget=not b;g.assist=b and tracking and not melee and M.assist(a,b)
        local aimed=crate and M.vertical(a,{kind='supply'},depth,melee) and (not melee or depth<17)
            or b and math.abs(ang)<.83 and M.vertical(a,b,dist,melee)
                and (melee and dist<=a.tool.reach or not melee and dist<=a.gun.reach and math.abs(math.sin(ang)*dist)<4.1)
                and M.trace(a.x,a.z,b.x-a.x,b.z-a.z,0)==1
        h.panel:update(g,dist,first,tracking,false,false,dt,aimed,g.time,melee,changed,h.style)
    end
    return self
end
return P
