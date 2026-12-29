-- Chapter presentation. Effects and camera recoil use the pilot's existing pools.
local P={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local K,T=Enum.KeyCode,Enum.UserInputType
local clamp=math.clamp
local function unit(t)return clamp(t,0,1)end
local function uiFor(player)
    local gui=Instance.new('ScreenGui')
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
    local goal=label(.028,.165,.29,.05,16,'FFB453')
    goal.AnchorPoint=Vector2.new(0,.5);goal.TextXAlignment=Enum.TextXAlignment.Left
    goal.BackgroundTransparency=1;goal.TextStrokeTransparency=.34
    local sub=label(.5,.765,.62,.054,19)
    sub.BackgroundTransparency=1;sub.TextStrokeTransparency=.22
    local hint=label(.5,.45,.26,.083,19,'FFDC36')
    hint.Size=UDim2.fromOffset(212,41)
    local scale=Instance.new('UIScale');scale.Parent=hint
    local icon=Instance.new('Frame');icon.BackgroundColor3=Color3.fromHex('252F39');icon.BorderSizePixel=0
    icon.Size=UDim2.fromOffset(36,54);icon.Position=UDim2.new(0,-45,.5,-27);icon.Parent=hint
    local curve=Instance.new('UICorner');curve.CornerRadius=UDim.new(.48,0);curve.Parent=icon
    local stroke=Instance.new('UIStroke');stroke.Color=Color3.fromHex('F9FAF1');stroke.Thickness=2;stroke.Parent=icon
    local click=Instance.new('Frame');click.Size=UDim2.fromOffset(15,21);click.BorderSizePixel=0
    click.BackgroundColor3=Color3.fromHex('FFE332');click.Parent=icon
    local rounded=Instance.new('UICorner');rounded.Parent=click
    local waypoint=label(.5,.33,.12,.036,14,'9CFFFF')
    waypoint.BackgroundTransparency=1;waypoint.TextStrokeTransparency=.15
    local measure=Instance.new('UIScale');measure.Parent=waypoint
    waypoint.Size=UDim2.fromOffset(93,22)
    local function show(l,t)l.Visible=t~=nil and t~='';l.Text=t or '' end
    return {scale=scale,measure=measure,gui=gui,shade=shade,goal=goal,sub=sub,hint=hint,click=click,icon=icon,waypoint=waypoint,show=show}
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
local function descent(root,part)
    local o=Instance.new('Model');o.Name='Orbit';o.Parent=root
    local function b(name,x,y,z,w,h,d,c,lit)return part(o,name,C(x,y,z),w,h,d,c,lit)end
    local world=b('Planet',0,1914,-2290,1000,1000,1000,'4A8BB9')
    world.Shape=Enum.PartType.Ball
    local rim=b('Air',0,1914,-2290,1015,1015,1015,'76D3FF',true)
    rim.Shape=Enum.PartType.Ball;rim.Transparency=.72
    b('Carrier',0,2500,-2250,195,24,40,'434852')
    for j=-4,4 do
        b('Hull',j*20,2501,-2249,18,29,45,'646570')
        b('Band',j*20,2501,-2226,14,6,.6,'AB531E')
        b('Beacon',j*20,2508,-2226,12,.72,.8,'FFF2D4',true)
    end
    b('Bridge',-51,2520,-2252,36,14,24,'344050')
    local pods={}
    for i=-2,2 do
        local pod=Instance.new('Model');pod.Parent=o
        pod.PrimaryPart=part(pod,'Capsule',C(),6,9,6,'B85A22')
        for _,j in {-1,1} do
            part(pod,'Rail',C(j*3,0,0),1,9,6.5,'263444')
            part(pod,'Retro',C(j*2,5,0),1.2,2,1.2,'FFBE72',true)
        end
        pods[i]=pod
    end
    -- A separate ground set masks the transition through cloud.
    local ground=C(0,1000,-3000)
    local pad=part(o,'Dust',ground*C(0,-1,0),600,2,600,'B08458')
    pad.Material=Enum.Material.Sand
    for i=1,32 do
        local p=part(o,'Basalt',ground*A(0,i*2.4,0)*C(0,-5,-96-i%6*14)*A(i*.3,.5,.6),52,30+i%7*9,58,'745B4E')
        p.Material=Enum.Material.Slate
    end
    for i=-1,1 do
        part(o,'Silo',ground*C(i*19,20,74),15,40,15,'686158')
        part(o,'Mast',ground*C(i*19,43,74),1,14,1,'4B4141')
        part(o,'Marker',ground*C(i*19,51,74),1.5,2,1.5,'FF6823',true)
    end
    return pods,ground
end
local hints={track='Q   /   자동 추적 켜기',view='V   /   1인칭 전환',fire='좌클릭   /   기관포 발사',guard='우클릭 유지   /   가드',switch='F   /   유압 펀치 전환',punch='좌클릭   /   강타',dash='SHIFT   /   돌진',claw='좌클릭   /   잔해 제거'}
function P.start(h,cp)
    local RS=game:GetService('ReplicatedStorage')
    local D=require(RS.Distress)
    local M=require(RS.ShipMotor)
    local Deck=require(RS.CargoDeck)
    local Board=require(RS.Boarding)
    local s=D.start(M,cp)
    local g,a=s.g,s.g.a
    local deck=Deck.build(D,s,h.loader,h.template)
    local gui=uiFor(h.player)
    local show=gui.show
    local Input=h.input
    local paused,first,tracking,melee=false,false,true,cp==1
    local keys={}
    local stage=cp==1 and 'wake' or cp==3 and 'intro' or 'play'
    local pitch=0
    local t,lag,yaw,tick,ko=0,0,0,0,0
    local stride=0
    local foot=V(0,0,D.z(8))
    local pilot,board,voice,pods,ground,capsule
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
        if name~='play' then pitch=0;a.pitch=0 end
    end
    local function shot(at,focus,fov)
        cam.CFrame=CFrame.lookAt(at,focus);cam.Focus=C(focus);cam.FieldOfView=fov or 61
    end
    local function pos(x,y,d)return V(x,y,D.z(d))end
    local function load()
        for _,b in s.actors do
            if models[b.id] then continue end
            if b.infantry then
                models[b.id]=Deck.soldier(deck.root)
            else
                local m=(b.kind=='light' and h.scout or h.enemy):Clone()
                m.Parent=deck.root;models[b.id]=m;rigs[b.id]=h.Rig.new(m,false)
            end
        end
    end
    local launcherOn=false
    local function draw(dt)
        load()
        local active=s.bonus>0 and not s.lesson and s.phase~='exit'
        if active~=launcherOn and h.launcher then
            launcherOn=active
            local old=rigs[1]
            hero:Destroy()
            hero=(active and h.launcher or h.template):Clone();hero.Parent=deck.root
            models[1]=hero;rigs[1]=h.Rig.new(hero,false)
            rigs[1].feet=old.feet;rigs[1].guard=old.guard
            rigs[1]:cockpit(stage=='play' and first)
        end
        if stage=='intro' then
            local f=unit((t-.72)/1.9)
            s.chief.z=D.z(635-24*f);s.chief.walk=24*f
            s.chief.vz=f>0 and f<1 and 12 or 0
            if t>=.45 and t-dt<.45 then h.play('servo',.69,.68) end
        end
        local gate=deck.blast
        local lift=stage=='intro' and unit((t-.32)/.86) or ((s.phase=='cargo' or s.phase=='armed') and 0 or 1)
        gate.door:PivotTo(gate.closed+V(0,21*lift,0))
        gate.light.Brightness=stage=='intro' and 3 or .15
        for _,r in deck.pads do r.light.Brightness=0 end
        rigs[1]:draw(a,dt,ko,false)
        if s.phase=='cargo' then
            for i,n in deck.clamps do
                local cf=C(a.x,6.8,a.z)*A(0,-a.yaw,0)*A(a.pitch,0,0)
                n:PivotTo(cf*C(i==1 and -4.12 or 4.12,0,-1-(i==2 and 4*unit(a.punch/.25)*unit((.55-a.punch)/.15) or 0)))
            end
        end
        for _,m in s.actors do
            local r=rigs[m.id]
            local age=m.down and g.time-m.down or 0
            if m.bay or m.lift then
                local port=m.bay and deck.bays[m.bay] or deck.pads[m.lift]
                if not m.arrival and not m.entered then m.entered=g.time end
                local elapsed=m.arrival or (2.2+g.time-m.entered)
                port.light.Brightness=elapsed>0 and elapsed<2.2 and (2+math.sin(elapsed*18)) or .18
                if m.bay then
                    local open=unit(elapsed/.65)*unit((3-elapsed)/.8)
                    port.door:PivotTo(port.closed+V(0,open*19,0))
                elseif m.arrival then
                    local shift=unit(elapsed/.65)*8
                    for side,leaf in port.leaves do leaf.CFrame=port.cf*C(side*(4+shift),-.13,0) end
                    port.plate.CFrame=port.cf*C(0,m.rise-.19,0)
                    if elapsed<.65 and dt>0 and elapsed%.09<dt then h.sparks(port.cf.Position,4,h.orange,13) end
                else port.plate.CFrame=port.cf*C(0,-.19,0) end
                if elapsed>0 and not m.warned then
                    m.warned=true;h.play('ring',.37,.77);h.play('servo',.52,.71)
                end
                if m.arrival and r then r.feet={} end
            end
            if r then r:draw(m,dt,age,false)
            else models[m.id]:PivotTo(C(m.x,m.hp>0 and 0 or 1,m.z)*A(m.hp>0 and 0 or -1.52,-m.yaw,0)) end
        end
        for _,item in s.loot do
            if not item.model then item.model=Deck.loot(deck.root,item) end
            if item.taken and not item.removed then
                item.removed=true;item.model:Destroy();h.sparks(V(item.x,3,item.z),21,h.orange,19);h.play('shell',.47,1.24)
            end
        end
    end
    local self={state=s}
    a.yaw=cp==1 and math.pi or 0
    draw(.016)
    if cp==1 then
        pilot=Board.pilot(h.player,deck.root)
        if pilot then pilot:PivotTo(C(foot+V(0,3,0))) end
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
        if board then board.model:Destroy() end
        deck.root:Destroy();blur:Destroy();gui.gui:Destroy();h.panel:show(false)
        Input.MouseBehavior=Enum.MouseBehavior.Default;Input.MouseIconEnabled=true
    end
    function self:lost()
        if stage=='play' or stage=='foot' then paused=true end
        table.clear(keys)
    end
    function self:key(input,down)
        local k=input.KeyCode
        if input.UserInputType==T.MouseButton1 then k='fire'
        elseif input.UserInputType==T.MouseButton2 then k='guard'
        elseif k==K.LeftShift or k==K.RightShift then k='dash' end
        if not down then keys[k]=nil;return end
        if k==K.P then paused=not paused;table.clear(keys);return end
        if paused then
            if k==K.R then self.restart=s.cp elseif k==K.Backspace then self.leave=true end
            return
        end
        if stage~='play' and stage~='foot' then return end
        if s.wait then
            local expected=({claw='fire',fire='fire',punch='fire',guard='guard',track=K.Q,view=K.V,switch=K.F,dash='dash'})[s.wait]
            if k~=expected then return end
            local w=s.wait;s.wait=nil;table.clear(keys)
            if w=='switch' then melee=true;s.wait='punch';h.play('servo',.4,1);return end
            if w=='guard' then keys.autoGuard=true end
            if w=='claw' then a.queued=.135 end
            if w=='fire' then melee=false end
            if w=='dash' then self.explainAt=g.time+.55 end
            if w=='track' then tracking=true;s.wait='view';return end
            if w=='view' then s.notice='V 시점 변경   /   F 기관포 전환';s.untilTime=g.time+5 end
        end
        if k==K.F and s.phase~='cargo' and not s.lesson then
            melee=not melee;keys.fire=nil;keys.tap=nil;h.play('servo',.22,melee and .76 or 1.24)
        elseif k==K.V and stage=='play' then first=not first;rigs[1]:cockpit(first)
        elseif k==K.Q then tracking=not tracking
        elseif k=='dash' then keys.boost=true
        elseif k=='fire' and not keys.guard then keys.tap=true;keys.fire=true
        elseif k=='guard' then keys.guard=true;keys.tap=nil;a.queued=0
        else keys[k]=true end
    end
    local function step(dt)
        local x=(keys[K.D] and 1 or 0)-(keys[K.A] and 1 or 0)
        local y=(keys[K.W] and 1 or 0)-(keys[K.S] and 1 or 0)
        if stage=='foot' then
            foot+=V(x,0,-y)*dt*12/math.max(1,math.sqrt(x*x+y*y))
            foot=V(clamp(foot.X,-20,20),0,clamp(foot.Z,D.z(27),D.z(0)))
            if pilot then
                local moving=x~=0 or y~=0
                if moving then stride+=dt*12 end
                local facing=moving and math.atan2(-x,y) or 0
                Board.pose(pilot,C(foot+V(0,3,0))*A(0,facing,0),moving and math.sin(stride) or 0,0)
            end
            if (foot-pos(0,0,35)).Magnitude<11 then
                set('board');board=Board.new(C(a.x,0,a.z)*A(0,math.pi,0),h.player,Deck.part,h.play,pilot)
            end
            return
        end
        if stage~='play' or s.wait or s.dead then return end
        local target=s:target()
        local lock=target and tracking and melee and s.phase~='cargo' and M.relative(a,target)<66 and M.trace(a.x,a.z,target.x-a.x,target.z-a.z,0)==1
        local delta=Input:GetMouseDelta()
        pitch=M.elevate(pitch,delta.Y)
        if not lock then
            yaw=M.wrap(yaw+M.manual(a,g.b,delta.X,(keys[K.Right] and 1 or 0)-(keys[K.Left] and 1 or 0),dt,tracking and target~=nil))
        end
        lag+=dt
        while lag>=M.dt do
            lag-=M.dt
            if lock then yaw=M.follow(a,target,M.dt) end
            local u={x=x,z=y,yaw=yaw,pitch=pitch,guard=keys.guard or keys.autoGuard,dash=keys.boost,
                fire=not melee and (keys.tap or keys.fire) and not keys.guard,punch=melee and keys.tap}
            local live=g.stop<=0
            s:tick(u)
            if self.explainAt and g.time>=self.explainAt and not s.dead then
                self.explainAt=nil;tracking=false;s.wait='track'
            end
            if live then keys.tap=nil;keys.boost=nil end
            if s.lesson~='catch' then keys.autoGuard=nil end
            if s.phase=='cargo' and not s.debris.open and a.z<D.z(94) and a.punchCD<=0 and a.dash<=0 and not s.clawShown then
                s.clawShown=true;s.wait='claw';a.vx=0;a.vz=0
            end
            if s.cut then
                local name=s.cut;s.cut=nil;set(name)
                if name=='intro' then
                    for _,m in s.actors do if m.hp>0 then m.hp=0;m.down=g.time end end
                    a.x=0;a.z=D.z(529);a.yaw=0;a.vx=0;a.vz=0;a.kx=0;a.kz=0
                    a.dash=0;a.boostCD=0;a.queued=0;a.punchCD=0;a.hot=false;a.heat=0;a.punch=0;a.gunCD=0;a.energy=100;a.stun=0
                    s:boss();yaw=0;melee=false
                elseif name=='drop' then
                    pods,ground=descent(deck.root,Deck.part)
                    a.x=16;a.z=D.z(802);a.yaw=0;h.play('servo',.7,.7)
                end
                break
            end
            if s.wait or s.dead then lag=0;table.clear(keys);break end
        end
        if s.cp~=cp then cp=s.cp;h.save(cp) end
    end
    local function cut(dt)
        if stage=='wake' then
            if voice then pcall(function()voice.Volume=.1+.7*unit(t/4)end) end
            if t>=1 and t-dt<1 then h.play('crash',.49,.63) end
            if t>=4 and t-dt<4 then h.play('ring',.38,.6) end
            gui.shade.BackgroundTransparency=unit((t-3.4)/2.6)
            blur.Size=19*(1-unit((t-4)/4))
            show(gui.sub,t<.4 and '' or t<3.6 and '경고. 바르켄 제국 병력이 함내에 침입했습니다.' or '전 승무원은 즉시 대피하십시오.')
            gui.sub.TextTransparency=1-unit((t-.4)*1.3)
            shot(pos(-6,1+4*unit((t-5)/3),1),pos(0,5,35),75)
            if t>=8 then
                if not pilot then pilot=Board.pilot(h.player,deck.root) end
                gui.sub.TextTransparency=0;set('foot')
            end
        elseif stage=='foot' then
            shot(foot+V(3.5,6.5,10),foot+V(0,5,-13))
            show(gui.goal,'WASD   /   07번 기체 앞으로 이동')
        elseif stage=='board' then
            board.step(unit(t/8))
            if t>6 then
                board.model.Parent=nil
                local u=unit((t-6)/2)
                a.yaw=math.pi*(1-u*u*(3-2*u))
                for i,n in deck.clamps do n:PivotTo(C(a.x,0,a.z)*A(0,-a.yaw,0)*C(i==1 and -4.12 or 4.12,6.8,-1)) end
            end
            if t>=8 then board.model:Destroy();board=nil;a.yaw=0;set('play') end
        elseif stage=='refit' then
            local f=unit(t/2)*unit((6-t)/2)
            a.x=80;a.z=D.z(300);a.yaw=0
            shot(pos(80+math.sin(t*.64)*13,8,324),pos(80,7,300),48)
            for _,arm in deck.arms do
                arm[1]:PivotTo(arm[2]+V(arm[3]*(5-4*f),3-4*f,0))
                if t>2 and t<4 and dt>0 then h.sparks(pos(80+arm[3]*5,7,301),2,h.orange,15) end
            end
            show(gui.sub,t<3 and '비상 개조   /   작업용 집게 분리' or 'M01  유압 펀치     +     R01  회전 기관포')
            if t>=3 and s.phase=='cargo' then
                s:equip();equip(true);melee=false;h.play('shell',.68,.74);h.save(2);cp=2
            end
            if t>=6 then yaw=0;set('play') end
        elseif stage=='intro' then
            show(gui.sub,'바르켄 제국    /    12   BREAKER')
            shot(pos(11-2*t,4+1.1*t,590+t*2),pos(0,7,611),51)
            if t>=2.8 then
                set('play')
                rigs[1]:draw(a,dt,0,false)
                h.camera(dt,M.relative(a,s.chief),a,first,M,rigs[1])
            end
        elseif stage=='drop' then
            if t<3 then
                deck.podDoor.Position=pos(16,24-16*unit((t-.8)/1.4),792)
                shot(pos(-3,6,766),pos(16,9,800))
                if t>=2 and t-dt<2 then h.play('shell',.78,.6) end
            elseif t<9 then
                if t-dt<3 then h.play('crash',.8,.78);hero:Destroy() end
                local q=t-3
                for i,p in pods do p:PivotTo(C(i*27,2478-q*(7+i*.8),-2218+q*12)*A(-q*.12,.17*i,.12*i)) end
                shot(V(38,2491,-2102+q*6),V(0,2494-q*11,-2230),57)
                gui.shade.BackgroundColor3=Color3.fromHex('FFDFB3');gui.shade.BackgroundTransparency=1-unit(t-8)
            else
                gui.shade.BackgroundTransparency=unit(t-9)
                local alt=math.max(0,12-t)^2*8
                local at=ground*C(0,alt,0)
                if not capsule then
                    capsule=deck.root.Sockets:FindFirstChild('EscapePod'):Clone();capsule.Parent=deck.root
                    hero=h.template:Clone();hero.Parent=deck.root
                end
                capsule:PivotTo(at)
                hero:PivotTo(at*C(0,7,0)*A(0,math.pi,0))
                deck.podDoor.CFrame=at*C(0,8+16*unit(t-12),10)
                shot((ground*C(24,9+alt,39)).Position,(at*C(0,8,0)).Position,58)
                if t>=12 and t-dt<12 then h.play('crash',.88,.67);h.puff(at.Position+V(0,2,9),37,11) end
                if t>=13 then show(gui.sub,'CHAPTER 00   /   강하 성공    •    튜토리얼 완료') end
                if t>=16 then self.complete=true end
            end
        end
    end
    function self:frame(dt)
        cam.CameraType=Enum.CameraType.Scriptable
        Input.MouseBehavior=paused and Enum.MouseBehavior.Default or Enum.MouseBehavior.LockCenter
        Input.MouseIconEnabled=paused
        if paused then
            freeze(true)
            show(gui.sub,'일시 정지    P 계속    R 체크포인트    Backspace 격납고')
            return
        end
        local size=cam.ViewportSize
        gui.scale.Scale=clamp(math.min(size.X/980,size.Y/630),.5,1.18)
        gui.measure.Scale=clamp(size.Y/740,.76,1.24)
        g.inside=first
        step(dt)
        local stopped=stage=='play' and s.wait~=nil
        freeze(stopped)
        if stopped then dt=0 end
        tick+=dt;t+=dt
        for _,label in {gui.goal,gui.sub,gui.hint,gui.waypoint} do show(label,nil) end
        gui.shade.BackgroundTransparency=1;glow.Enabled=false;second.Enabled=false
        for k,door in deck.hatches do
            local want=s[k].open and 1 or 0
            if door.lift~=want then door.lift+=clamp(want-door.lift,-dt*1.2,dt*1.2) end
            door.m:PivotTo(door.cf+V(0,23*door.lift,0))
        end
        if s.broke then s.broke=nil;h.play('crash',.7,.85);h.sparks(pos(0,5,110),32,h.orange,30) end
        if tick%.35<dt then
            for i,l in deck.lamps do l.Brightness=math.sin(tick*3+i)>.6 and .28 or 1.45 end
            for _,v in deck.leaks do if (v-V(a.x,0,a.z)).Magnitude<70 then h.sparks(v,3,h.orange,12) end end
        end
        if s.dead then ko+=dt;if ko>=2 then self.restart=s.cp end end
        if stage~='drop' or t<3 then draw(dt) end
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
        if not stopped then h.camera(dt,dist,a,first,M,rigs[1],depth) end
        local node=D.route[s.route]
        local msg
        if s.dead then msg='기체 대파   /   체크포인트 복구 중'
        elseif b and b.infantry and dist<40 then msg='아래로 조준   ·   좌클릭으로 보병 격퇴'
        elseif s.phase=='cargo' then msg=not s.debris.open and 'WASD 이동   •   마우스로 방향 조절' or '집게로 교전 후 정비실로 이동'
        elseif s.phase=='armed' then msg='주 화물칸 진입   /   F 무장 전환'
        elseif s.phase=='exit' then msg='비상 탈출   /   04번 강하 포드로 이동'
        elseif s.phase=='resupply' then msg='증원 접근 중   /   보급 상자를 부숴 탄약 확보'
        else msg=s.phase=='boss' and '화물칸 확보   /   BREAKER' or '잔여 병력 격퇴   /   '..(s.phase=='wave' and '2' or '3')..' · 3' end
        show(gui.goal,msg)
        g.rounds=s.phase~='cargo' and (launcherOn and ('R04   × '..s.bonus) or (s.ammo..' / 96')) or nil
        local nearby
        for _,item in s.loot do
            if not item.taken and (a.x-item.x)^2+(a.z-item.z)^2<36^2 then
                nearby=({repair='장갑 수리',ammo='기관포 탄약',salvo='R04 일제 발사기'})[item.kind];break
            end
        end
        if s.dead then show(gui.sub,msg)
        elseif g.time<(s.untilTime or 0) then show(gui.sub,s.notice)
        elseif nearby and not s.wait and not s.lesson then show(gui.sub,'아래로 조준해 공격   ·   '..nearby)
        elseif not s.wait and s.phase~='cargo' and s.ammo<13 and s.bonus==0 then show(gui.sub,'탄약 부족    •    F 근접 전환    /    상자를 부숴 보급') end
        if node and (s.phase=='cargo' or s.phase=='armed' or s.phase=='exit') then
            local v=pos(node[1],6,node[2]);local pt,inside=cam:WorldToViewportPoint(v);local size=cam.ViewportSize
            local _,theta=M.relative(a,{x=v.X,z=v.Z})
            local x=inside and clamp(pt.X/size.X,.14,.86) or theta>0 and .85 or .15
            gui.waypoint.Position=UDim2.fromScale(x,inside and clamp(pt.Y/size.Y-.12,.25,.55) or .38)
            show(gui.waypoint,(inside and '◇   ' or theta>0 and '우측   ›   ' or '‹   좌측   ')..math.floor((v-V(a.x,6,a.z)).Magnitude)..' ST')
        end
        if s.wait then
            local w=s.wait
            gui.shade.BackgroundTransparency=.79
            local target=w=='fire' and hero.Rotor or w=='claw' and deck.clamps[2] or w=='dash' and hero.BootR or hero.Ram
            glow.Adornee=target;glow.Enabled=w~='track' and w~='view'
            if w=='guard' then second.Adornee=models[s.chief.id].Ram;second.Enabled=true end
            local loc=w=='fire' and rigs[1].muzzle or rigs[1].fist
            local pt=cam:WorldToViewportPoint(loc);local size=cam.ViewportSize
            gui.hint.Position=UDim2.fromScale(clamp(pt.X/size.X+.23,.27,.83),clamp(pt.Y/size.Y-.1,.31,.66))
            gui.icon.Visible=w=='guard' or w=='fire' or w=='claw' or w=='punch'
            gui.click.Position=UDim2.fromOffset(w=='guard' and 19 or 2,3)
            show(gui.hint,w=='view' and first and 'V   /   3인칭 전환' or hints[w])
        end
        g.ship=true;g.shipWeapon=s.phase=='cargo' and '작업용 집게' or (not melee and launcherOn and '일제 발사기   [F]' or nil);g.noTarget=not b;g.assist=b and tracking and not melee and M.assist(a,b)
        local aimed=crate and M.vertical(a,{kind='supply'},depth,melee) and (not melee or depth<17)
            or b and math.abs(ang)<.83 and M.vertical(a,b,dist,melee)
                and (melee and dist<=a.tool.reach or not melee and dist<=a.gun.reach and math.abs(math.sin(ang)*dist)<4.1)
                and M.trace(a.x,a.z,b.x-a.x,b.z-a.z,0)==1
        h.panel:update(g,dist,first,tracking,false,false,dt,aimed,g.time,melee,-1,h.style)
    end
    return self
end
return P
