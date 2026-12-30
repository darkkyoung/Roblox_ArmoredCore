local Players=game:GetService('Players')
local Input=game:GetService('UserInputService')
local Run=game:GetService('RunService')
local RS=game:GetService('ReplicatedStorage')
local Sound=game:GetService('SoundService')
local Gui=game:GetService('GuiService')
local Starter=game:GetService('StarterGui')
local Combat=require(RS:WaitForChild('Combat'))
local Net=require(RS:WaitForChild('DuelNet'))
local wire=RS:WaitForChild('DuelWire')
local match
local story,starting,boarding
local checkpoint=1
local function curtain()
    local gui=Instance.new('ScreenGui')
    gui.Name='Transit';gui.IgnoreGuiInset=true;gui.DisplayOrder=90;gui.ResetOnSpawn=false
    local v=Instance.new('TextLabel');v.BackgroundColor3=Color3.fromRGB(3,5,7);v.TextColor3=Color3.fromRGB(244,170,74)
    v.Font=Enum.Font.GothamBold;v.TextSize=18;v.Text='MECHFIGHT    /    v0.9';v.Size=UDim2.fromScale(1,1);v.Parent=gui
    gui.Parent=Players.LocalPlayer:WaitForChild('PlayerGui')
    return gui
end
local loading=curtain()
local opening=loading.Parent:FindFirstChild('FirstFrame')
if opening then opening:Destroy() end
local dedicated,online=false,false
local Rig=require(RS:WaitForChild('Rig'))
local Panel=require(RS:WaitForChild('Panel'))
local Finish=require(RS:WaitForChild('Finish'))
local Audio=require(RS:WaitForChild('Audio'))
local Mill=require(RS:WaitForChild('Atmosphere'))
local Dock=require(RS:WaitForChild('Dock'))
local hall=workspace:WaitForChild('FoundryDock')
local scene=workspace:WaitForChild('Foundry')
local Deck=require(RS:WaitForChild('CargoDeck'))
if not game:IsLoaded() then game.Loaded:Wait() end
local sight=game.PlaceId and Deck.sight(scene)
local Field=game.PlaceId and require(RS:WaitForChild('FieldView'))
local throwable
local shell=scene:WaitForChild('Foundry07')
local Brawler=require(RS:WaitForChild('Brawler'))
local pristine=shell:Clone()
local detailed=Brawler.install(shell)
local d07=shell:Clone()
local rigs={Rig.new(scene:WaitForChild('Foundry07'),false),Rig.new(scene:WaitForChild('Breaker12'),true)}
local ui=Panel.new(Players.LocalPlayer)
pcall(function() Starter:SetCoreGuiEnabled(Enum.CoreGuiType.All,false) end)
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,clamp=math.sin,math.cos,math.clamp
local rng=Random.new(71)
local pit=Instance.new('Folder')
pit.Name='TransientFX';pit.Parent=workspace
local white=Color3.fromRGB(255,233,167)
local orange=Color3.fromRGB(255,144,37)
local blue=Color3.fromRGB(155,232,244)
local ash=Color3.fromRGB(155,151,143)
local shrapnel=Color3.fromRGB(86,70,58)
local function fadePart(p,value)
	p.LocalTransparencyModifier=value
	for _,d in p:GetChildren() do
		if d.Name=='Patina' then d.LocalTransparencyModifier=value end
		if d:IsA('SurfaceGui') then d.Enabled=value==0 end
	end
end
local effects={}
local function fxPart()
	local f=Instance.new('Part')
	f.Anchored=true;f.CanCollide=false;f.CanQuery=false;f.CanTouch=false;f.CastShadow=false
	f.Size=V(.1,.1,.1);f.Transparency=1;f.Material=Enum.Material.Neon;f.Parent=pit
	return f
end
for i=1,136 do effects[i]={part=fxPart(),life=0} end
local cursor=0
local function effect(p,v,color,length,width,life,chip)
	cursor=cursor%#effects+1
	local e=effects[cursor]
	e.pos=p;e.v=v;e.life=life;e.full=life;e.width=width;e.length=length;e.chip=chip;e.bounced=false
	e.part.Color=color;e.part.Material=chip and Enum.Material.Metal or Enum.Material.Neon
	
	e.part.Transparency=1
end
local function sparks(pos,n,tint,power)
	for _=1,n do
		local vel=V(rng:NextNumber(-1,1),rng:NextNumber(-.32,1.25),rng:NextNumber(-1,1))*power
		effect(pos,vel,rng:NextNumber()<.36 and white or tint,rng:NextNumber(.22,.88),rng:NextNumber(.035,.095),rng:NextNumber(.12,.46))
	end
end
-- Pooled dust and vapour bursts. Emitters move while their existing particles stay behind.
local plumes={}
local plumeIndex=0
for i=1,14 do
	local root=fxPart()
	local smoke=Instance.new('ParticleEmitter')
	smoke.Enabled=false;smoke.Rate=0;smoke.LockedToPart=false
	smoke.Texture='rbxasset://textures/particles/smoke_main.dds'
	smoke.Color=ColorSequence.new(ash,Color3.fromRGB(78,76,73))
	smoke.LightInfluence=.52;smoke.LightEmission=.087
	smoke.SpreadAngle=Vector2.new(66,66)
	smoke.Speed=NumberRange.new(2,8);smoke.Drag=1.7
	smoke.Lifetime=NumberRange.new(.38,.88)
	smoke.Rotation=NumberRange.new(-180,180);smoke.RotSpeed=NumberRange.new(-72,72)
	smoke.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.56),NumberSequenceKeypoint.new(.45,.75),NumberSequenceKeypoint.new(1,1)})
	smoke.Parent=root;plumes[i]={root,smoke}
end
local function puff(pos,n,scale)
	plumeIndex=plumeIndex%#plumes+1
	local pair=plumes[plumeIndex]
	pair[1].Position=pos
	pair[2].Size=NumberSequence.new(scale*.87,scale*3.8)
	pair[2]:Emit(n)
end
local function shards(pos,n,away)
	for _=1,n do
		local velocity=V(rng:NextNumber(-16,16),rng:NextNumber(6,26),rng:NextNumber(-16,16))+away*rng:NextNumber(1,13)
		effect(pos,velocity,shrapnel,rng:NextNumber(.32,.76),rng:NextNumber(.12,.39),rng:NextNumber(.47,1.03),true)
	end
end
local function burst(pos,dir,tint,radius)
	-- White core, hot fragments and a short transverse flare.
	for i=0,6 do
		local theta=i*math.pi/7
		local tangent=V(-dir.Z*cos(theta),sin(theta),dir.X*cos(theta))
		effect(CFrame.lookAt(pos,pos+tangent),V(0,0,0),i%2==0 and white or tint,radius*(i==0 and 2.8 or rng:NextNumber(.65,1.6)),radius*.107,.093)
	end
end
local function animateFX(dt,arena)
    local cameraFrame=workspace.CurrentCamera.CFrame
	for _,e in effects do
		if e.life<=0 then continue end
		e.life-=dt
		local f=e.part
		if e.life<=0 then f.Transparency=1;continue end
		local t=1-e.life/e.full
		if e.v.Magnitude>.001 then
			e.v-=V(0,(e.chip and 78 or 61)*dt,0);e.pos+=e.v*dt
			local floor=arena and arena:height(e.pos.X,e.pos.Z) or 0
            if e.pos.Y<floor+.12 and e.v.Y<0 then
				e.pos=V(e.pos.X,floor+.13,e.pos.Z)
				e.v=V(.67*e.v.X,-.34*e.v.Y,.67*e.v.Z)
				if e.bounced then e.life=0;f.Transparency=1;continue end
				e.bounced=true
			end
			if e.chip then
				f.CFrame=C(e.pos)*A(t*19,t*27,t*12)
				f.Size=V(e.width,.092,e.length);f.Transparency=t^5
			else
				f.CFrame=CFrame.lookAt(e.pos,e.pos+e.v);f.Size=V(e.width,e.width,e.length*(1-t*.7));f.Transparency=t*t
			end
		else
			f.CFrame=e.pos;f.Size=V(e.width,e.width,e.length);f.Transparency=t
        end
        -- Fade sparks and chips as they approach the lens. Leave long ballistic tracers alone.
        if cameraFrame and e.length<10 then
            local range=(f.CFrame.Position-cameraFrame.Position).Magnitude
            f.Transparency=math.max(f.Transparency,clamp((4-range)/3,0,1))
        end
	end
end
local flash=fxPart();local light=Instance.new('PointLight')
light.Color=orange;light.Range=17;light.Brightness=0;light.Parent=flash
local function flare(pos,power)
	flash.Position=pos;light.Brightness=power
end
Audio.init(Sound)
local play=Audio.play
Mill.init(scene)
task.defer(function()
	local ok,reason=pcall(Finish.paint,scene)
	if not ok then warn('MECHFIGHT | Using base materials only',reason) end
end)
local ready,paused,first,tracking=true,false,false,true
local choice={2,1,1,1,1}
local g=Combat.new()
local dock=Dock.new(Players.LocalPlayer,Combat,Input,detailed,choice)
local yaw,lag,ko,shake,kick,fovKick,clock=0,0,0,0,0,0,0
local held={}
local K,T=Enum.KeyCode,Enum.UserInputType
local punch,dash=false,false
local melee=false
local changeTime=-1
local ventTimer=0
local proximity=0
local pitch=0
local function clear()
	table.clear(held);punch=false;dash=false
end
local function reset()
	g=Combat.new(choice[1],choice[2],choice[3],dock.opponent,dock.map);lag=0;ko=0;yaw=0;pitch=0;shake=0;kick=0;fovKick=0
	Net.stock(g)
    if throwable then throwable.close();throwable=nil end
    if sight then sight() end
    ready=false;paused=false;melee=false;changeTime=-1;clear()
	for _,r in rigs do r.clip=nil;r.feet={};r.guard=0;r.hoist=0;r.toss=nil;r.rendered=false;r.settled=false end
	for _,pair in plumes do pair[2]:Clear() end
	light.Brightness=0;proximity=0
	for _,e in effects do e.life=0;e.part.Transparency=1 end
end
local flights={}
local function clearFlights()
    for _,f in flights do f.part:Destroy() end
    table.clear(flights)
end
local function begin()
    clearFlights()
    reset()
    rigs[1]:cockpit(first)
    ui:show(true)
    ui:practice(dock.training)
end
local Board=require(RS:WaitForChild('Boarding'))
local function embark(callback)
    Board.inset(nil)
    if not game.PlaceId then callback();return end
    clear()
    local a=g.a
    rigs[1].feet={};rigs[1].rendered=false;rigs[1]:draw(a,.016,0,false)
    local ok,b=pcall(function()
        local root=C(a.x,a.rise or 0,a.z)*A(0,-a.yaw,0)
        return Board.new(root,Players.LocalPlayer,require(RS.CargoDeck).part,play,rigs[1],a)
    end)
    if not ok then warn(b);callback();return end
    boarding={movie=b,t=0,after=callback}
end
dock.start=function()
    reset();embark(begin)
end
-- Build from the same unposed, forward-facing template as the pilot.
-- The combat yaw turns the red opponent toward the pilot on the first tick.
local rival=scene:WaitForChild('Breaker12')
local installed
local function fitRival(index,enemy,paint,mark)
    if index==installed then return end
    local model=pristine:Clone()
    model.Name='Breaker12'
    Brawler.install(model,enemy,paint,mark)
    local rig=Rig.new(model,false)
    Mill.rebind(model,'Breaker12')
    rival:Destroy()
    rival=model;model.Parent=scene;rigs[2]=rig;installed=index
end
local function mount(view)
    if not Field then return end
    local screen=curtain()
    screen:FindFirstChildOfClass('TextLabel').Text='MECHFIGHT    /    '..view.arena.map.name..'    ·    전장 준비 중'
    local ok,err=pcall(Field.load,scene,view.arena)
    screen:Destroy()
    if not ok then Field.close();error(err) end
end
dock.prepare=function(index)
    fitRival(index,Combat.new(nil,nil,nil,index).b,'932F27','F5F4EB')
    mount(Combat.new(nil,nil,nil,index,dock.map))
end
local function returnHome(garage)
    if Field then Field.close() end
    Board.inset(nil)
    if boarding then boarding.movie.close();boarding=nil end
    match=nil
    dock:setQueue(nil)
    clearFlights();reset()
    ready=true;first=false;rigs[1]:cockpit(false)
    ui:show(false)
    dock:home()
    if garage then dock:open() end
end
ui.refit=function(garage)
    if ready or (match and match.loading) or not (paused or g.result) then return end
    if match then
        if garage and not g.result then return end
        if dedicated or not g.closed then wire:FireServer('leave',match.id,garage==true) end
    end
    returnHome(garage and not dedicated)
    if dedicated then dock:setQueue('격납고 복귀 중…',false) end
end
dock.join=function(build)
    build=table.clone(build);build[6]=dock.map
    if not online then wire:FireServer('join',0,table.clone(build));return end
    local slots={}
    for i=1,4 do slots[i]=dock.slots[i] or false end
    wire:FireServer('join',0,{kit=build,slots=slots,bot=dock.opponent})
end
dock.expand=function() wire:FireServer('expand',0) end
dock.cancelQueue=function()
    dock:setQueue('대기 취소 중…',false)
    wire:FireServer('cancel',0)
end
local notices={
    badPing='핑 조건 초과  ·  격납고 복귀 중…',
    region='같은 권역 검색 중…',near='인접 권역까지 검색 중…',world='전 세계 검색 중…',
    unknown='지역 미확인  ·  현재 서버 우선',reconnect='매칭 서비스 재연결 중…',pair='상대 확인 중…',
    depart='전용 결투 서버로 이동 중…',returning='공용 격납고 복귀 중…',retry='서버 이동 재시도 중…',
    stranded='서버 이동 실패  ·  복귀를 다시 눌러줘',admit='결투 참가 확인 중…',
    peer='상대 입장 대기 중…',probe='양쪽 핑과 연결 안정성 확인 중…',
    missing='상대 입장 실패',ping='핑 조건 초과',signal='핑 측정 실패',assembly='기체 준비 실패',
    expired='상대 연결 만료',duplicate='이전 대기 종료 후 다시 시도해줘',transport='이동 실패  ·  다시 신청해줘',
    unavailable='매칭 서비스 연결 실패',cooldown='잠시 후 다시 신청해줘',timeout='대기 시간 종료',
    invalid='장비를 다시 선택해줘',cancel='대전 취소',
}
local playStory
local function receive(kind,id,x,y,z,name,map)
    if kind=='saveFailed' then dock:message('챕터 저장 실패  ·  이번 접속에서만 유지');return end
    if kind=='resumeChapter' then checkpoint=id;return end
    if kind=='progress' then
        checkpoint=id
        dock.busy=false
        if id==5 then dock:home() end
        if loading then loading:Destroy();loading=nil end
        if id<5 and not match and not dedicated then playStory(id) end
        return
    end
    if kind=='route' then
        if loading then loading:Destroy();loading=nil end
        if match then returnHome(false) end
        local retry
        if x=='stranded' then
            retry=function()
                dock:setQueue(notices.returning,false)
                wire:FireServer('retryHome',0)
            end
        end
        dock:setQueue(notices[x] or '준비 중…',y,z,retry)
        return
    elseif kind=='restore' then
        online=not x.studio;dedicated=x.arena==true
        dock:setQueue(nil)
        if x.bot then dock.opponent=x.bot end
        dock.slots=x.slots or {}
        if x.kit then
            dock.map=x.kit[6] or dock.map
            x.kit=table.clone(x.kit);x.kit[6]=nil
            if not dock:updateBuild(x.kit) then
                if dedicated then wire:FireServer('fault',0) end
                return
            end
            dock.saved=table.clone(x.kit)
        end
        dock:home()
        if x.kit and x.chapter and not dedicated then wire:FireServer('readChapter',1) end
        if not dedicated and not x.kit and x.chapter then
            dock.busy=true;wire:FireServer('readChapter',0)
            return
        end
        if loading then loading:Destroy();loading=nil end
        if dedicated then
            dock:setQueue(notices.peer,false);wire:FireServer('installed',0)
        elseif x.requeue then
            dock:setQueue((notices[x.reason] or '매칭 실패')..'  ·  재검색 중…',true)
            dock.join(dock.saved)
        elseif x.garage then dock:open()
        elseif notices[x.reason] then dock:message(notices[x.reason]) end
        return
    end
    if kind=='waiting' then return end
    if kind=='back' then
        if not dock.waiting and (not match or match.id~=id) then return end
        if match and match.loading then match.aborted=true;return end
        returnHome(false)
        dock:message(notices[x] or '대전 취소')
        return
    end
    if kind=='prepare' then
        if not dock.waiting and not (match and g.result) then wire:FireServer('leave',id);return end
        local state={id=id,seat=x,seq=0,elapsed=0,history={},loading=true}
        match=state
        dock:setQueue('상대 기체 준비 중…',false)
        local view=Net.view(Combat,x,y,z,map or 1)
        local other=x==1 and z or y
        local ok,err=pcall(fitRival,'P'..table.concat(other,'-'),view.b,dock:colors(other))
        if ok and match==state and not state.aborted then ok,err=pcall(mount,view) end
        state.loading=false
        if match~=state then return end
        if state.aborted or not ok then
            if not ok then warn('Duel assembly',err);wire:FireServer('leave',id) end
            returnHome(false);dock:message('결투 준비 취소');return
        end
        clearFlights();reset();g=view;g.rival=name;g.count='상대 준비 중';yaw=g.a.yaw
        dock:versus();ui:show(true);ui:practice(false)
        ui:show(false)
        embark(function()
            if match==state then ui:show(true);wire:FireServer('ready',id) end
        end)
        return
    end
    if not match or match.id~=id then return end
    if kind=='ping' then
        g.ms=x;g.peerMs=y
        match.latency=match.latency and match.latency*.75+x*.25 or x
    elseif kind=='count' then g.count=tostring(x)
    elseif kind=='go' then g.count=nil;match.live=true;clear()
    elseif kind=='state' or kind=='over' then
        Net.receive(g,match.seat,x)
        if kind=='over' then
            match.live=false;g.reason=y;g.count=nil;paused=false;clear()
            table.clear(match.history)
        else
            g.remaining=z
            while match.history[1] and match.history[1].seq<=y do table.remove(match.history,1) end
        end
    elseif kind=='vote' then
        g.vote=x==match.seat and '상대의 재경기 응답 대기 중' or '[ R ]   상대가 재경기를 요청했습니다'
    elseif kind=='closed' then g.closed=true end
end
wire.OnClientEvent:Connect(receive)
dock.apply=function(nextChoice,paint,accent)
    local same=true
    for j=1,5 do if choice[j]~=nextChoice[j] then same=false end end
    if same then return true,detailed end
    local candidate=Combat.new(nextChoice[1],nextChoice[2],nextChoice[3],dock.opponent)
    local model=pristine:Clone()
    local ok,style,rig=pcall(function()
        local result=Brawler.install(model,candidate.a,paint,accent)
        return result,Rig.new(model,false)
    end)
    if not ok then
        model:Destroy();error(style)
    end
    Mill.rebind(model)
    shell:Destroy();shell=model;model.Parent=scene
    rigs[1]=rig;detailed=style;g=candidate;choice=table.clone(nextChoice)
    play('servo',.23,.97)
    return true,detailed
end
local function stop()
    dock.drag=false
    if story then story:lost();return end
    if boarding then return end
	if not ready and not g.result and not g.count then paused=true end
	clear()
end
Input.WindowFocusReleased:Connect(stop)
Gui.MenuOpened:Connect(stop)
Input.InputBegan:Connect(function(input,used)
	if used or Gui.MenuIsOpen or Input:GetFocusedTextBox() then return end
	if story then story:key(input,true);return end
    if boarding then
        if input.KeyCode==K.Space then boarding.t=Board.duration end
        return
    end
    if starting then return end
    if ready then dock:input(input);return end
    if g.count or (match and match.loading) then return end
	local key=input.KeyCode
	if key==K.V and not g.result then
		first=not first;rigs[1]:cockpit(first)
	elseif key==K.Q then tracking=not tracking
	
	elseif key==K.R and (paused or g.result) then
        if match then
            if g.result and not g.closed then wire:FireServer('again',match.id) end
        else begin() end
	elseif key==K.P and not ready and not g.result then paused=not paused;clear()
	elseif not paused and not ready and not g.result then
		if input.UserInputType==T.MouseButton1 then
			if not held.guard then
				if melee then punch=true;held.saw=g.a.mid==3 else held.fire=true;held.tap=true end
			end
		elseif input.UserInputType==T.MouseButton2 then
			held.guard=true;held.saw=false;held.tap=false;punch=false;g.a.queued=0
		elseif key==K.E then held.grab=true
		elseif key==K.F then
			melee=not melee;changeTime=g.time;held.saw=false;held.cancel=true
			held.fire=false;held.tap=false;punch=false;g.a.queued=0
			play('servo',.22,melee and .76 or 1.24)
		elseif key==K.LeftShift or key==K.RightShift then dash=true
		elseif key~=K.Unknown then held[key]=true end
	end
end)
Input.InputEnded:Connect(function(input)
    if story then story:key(input,false);return end
	if input.UserInputType==T.MouseButton1 then dock.drag=false end
	held[input.KeyCode]=nil
	if input.UserInputType==T.MouseButton1 then held.fire=false;held.saw=false
	elseif input.UserInputType==T.MouseButton2 then held.guard=false end
end)
local function key(k) return held[k] and 1 or 0 end
local function event(e,actor,session)
    local g=session or g
	local a,b=e.a,e.b
	local near=a==g.a
    local inside=session and session.inside or not session and first
	local dir=V(sin(a.yaw),0,-cos(a.yaw))
	local pos=V(a.x,(a.rise or 0)+7.55,a.z)
	local vol=near and 1 or clamp(32/(pos-V(g.a.x,(g.a.rise or 0)+7.55,g.a.z)).Magnitude,.18,.84)
	local model=actor or rigs[a.id]
	local k=e.kind
    if k=='lift' then play('servo',.54*vol,.73)
    elseif k=='hurl' then play('air',.65*vol,.84);if near then shake=.28 end end
    if near and (k=='gun' or ((k=='pellet' or k=='launch') and e.first)) then ui:shot() end
	if k=='launch' then
        local from=model.muzzle
        local to=V(e.x,e.y or 7.7,e.z)
        local part=fxPart();part.Color=orange;part.Size=V(.36,.36,1.54)
        table.insert(flights,{part=part,from=from,to=to,start=g.time,duration=e.v})
        if e.first then
            flare(from,4);puff(from,6,1.2);play('cannon',.51*vol,.63)
            if near then shake=.35 end
        end
    elseif k=='blast' then
        local at=V(e.x,e.y or 7.7,e.z)
        sparks(at,16,orange,27);burst(at,dir,orange,2.8);puff(at,5,1.78);flare(at,3)
        play('shell',.29,.75)
    elseif k=='pellet' then
        local from=model.muzzle
        local to=V(a.x+e.x*e.v,e.y or 7.55,a.z+e.z*e.v)
        local len=(to-from).Magnitude
        if len>.15 then effect(CFrame.lookAt((from+to)*.5,to),V(0,0,0),white,len,.068,.087) end
        if e.first then
            play('cannon',.54*vol,.71);burst(from,dir,orange,1.8);puff(from,4,1.3)
            flare(from,4)
            if near then shake=.41;kick+=.014 end
        end
        if b or e.v<a.gun.reach then sparks(to,5,orange,18) end
    elseif k=='gun' then
		local to=b and V(b.x,e.y or 7.8,b.z)-dir*2.8 or V(a.x,e.y or 7.55,a.z)+dir*e.v
		local from=model.muzzle
		local len=(to-from).Magnitude
		if len>.15 then effect(CFrame.lookAt((from+to)*.5,to),V(0,0,0),white,len,.092,.074) end
		flare(from,2.35);sparks(from,4,orange,8);burst(from,dir,orange,.88);puff(from,2,.67)
		if b or e.v<a.gun.reach-1 then sparks(to,8,orange,20);shards(to,2,dir*-1);burst(to,dir,orange,.68) end
		play('cannon',.28*vol,a.rid==2 and 1.17 or .9)
		if near then shake=math.max(shake,.14);kick+=.004 end
	elseif k=='step' then
		local boot=V(a.x,(a.rise or 0)+.34,a.z)+V(cos(a.yaw),0,sin(a.yaw))*(a.steps%2==0 and 2.2 or -2.2)
		puff(boot,4,1.3);play('step',.46*vol,.71);play('servo',.074*vol,.86)
		if near then shake=math.max(shake,.22) end
	elseif k=='dash' then
		puff(V(a.x,(a.rise or 0)+1,a.z),11,2.2);play('air',.52*vol,.77);play('servo',.39*vol,.65);sparks(V(a.x,(a.rise or 0)+.47,a.z),18,orange,17)
		if near then fovKick=8;shake=.39 end
	elseif k=='wind' then
		play('servo',.42*vol,.87);play('air',.24*vol,1.31)
	elseif k=='ram' then
		if b and a.mid==3 then
            sparks(model.fist,19,orange,22);play('ring',.27,1.63);shake=.36;flare(model.fist,2.8)
        elseif b then
            local contact=(V(b.x,(b.rise or 0)+7.9,b.z)-dir*3.2):Lerp(model.fist,.31)
			sparks(contact,42,orange,36);flare(contact,6.4);puff(contact,8,1.88)
			burst(contact,dir,orange,3.3);shards(contact,13,dir*-1)
			puff(V(b.x,(b.rise or 0)+.36,b.z),7,1.78)
			play('hammer',.79*vol,a.mid==2 and .62 or a.mid==4 and .71 or .82);play('shell',.6*vol,.63)
			shake=1.38;kick=near and -.037 or .078;fovKick=-3
		else play('air',.39*vol,.84) end
	elseif k=='hit' or k=='block' or k=='parry' then
		ui:feedback(e)
		if not near then
            shake=math.max(shake,.3)
            if inside then
                local blocked=k~='hit'
                local force=blocked and .44 or math.clamp((e.v or 0)/130,.32,1)
                kick+=.043*force;shake=math.max(shake,force*.83);fovKick=-2.6*force
                local c=workspace.CurrentCamera.CFrame
                if c then sparks(c.Position+c.LookVector*5+c.RightVector*(g.time%2>1 and 1.6 or -1.6),blocked and 14 or 7,blocked and blue or orange,12) end
            end
        end
		if k~='hit' then local posBlock=V(b.x,(b.rise or 0)+8,b.z)-dir*4
			sparks(posBlock,20,blue,22);burst(posBlock,dir,blue,2)
			play('ring',k=='parry' and .74 or .34,k=='parry' and 1.44 or 1.09) end
	elseif k=='hot' then puff(pos,10,1.36);play('air',.68*vol,.66)
	elseif k=='ko' then
		sparks(pos,65,orange,40);puff(pos,12,3);flare(pos,9)
		shards(pos,25,dir);burst(pos,dir,white,5.2);shake=1.8;play('crash',.92,.89)
	end
end
local occluded={}
for _,model in scene:WaitForChild('Cover'):GetChildren() do
	local pivot=model:WaitForChild('Mold').Position
	table.insert(occluded,{x=pivot.X,z=pivot.Z,parts=model:GetChildren(),fade=false})
end
local cameraClearance=1
local function camera(dt,d,a,view,motor,rig,depth)
    local first=if motor then view else first
	local cam=workspace.CurrentCamera
	if not cam then return end
	cam.CameraType=Enum.CameraType.Scriptable
	local active=motor~=nil or not paused and not ready and not g.count and not g.result and not Gui.MenuIsOpen
	Input.MouseBehavior=active and Enum.MouseBehavior.LockCenter or Enum.MouseBehavior.Default
	Input.MouseIconEnabled=not active
	local face=C(a.x,a.rise or 0,a.z)*A(0,-a.yaw,0)
	local step=math.min(1,math.sqrt(a.vx*a.vx+a.vz*a.vz)/20)
	local bounce=math.abs(cos(a.walk*math.pi/6.4))*step
	local blend=clamp((34-d)/22,0,1)
	proximity+=(blend*blend*(3-2*blend)-proximity)*(1-math.exp(-dt*13))
	local elevation=a.pitch or 0
    local look=face*A(elevation,0,0)
    local distance=math.clamp(depth or d,8,180)
    local focus=face:PointToWorldSpace(V(0,Combat.height(a,distance),-distance))
    local back=18.4-8.16*proximity
    local eye=V(7.3+5.5*proximity,clamp(14.7+4.4*proximity-.22*bounce-sin(elevation)*back,3,motor and 16.5 or 27),back*cos(elevation))
    local at=face:PointToWorldSpace(eye)
    if first then
        at=(rig or rigs[1]).eye or face:PointToWorldSpace(V(0,11.2,-1.8))
        focus=at+look.LookVector*distance
    end
    -- Keep the camera in front of the two casting mouths and the valve banks.
	if not first then
		local dx,dz=at.X-a.x,at.Z-a.z
		local fraction=motor and motor.trace(a.x,a.z,dx,dz,2.65) or a.arena and math.min(a.arena:limit(a.x,a.z,dx,dz,1.7),(a.arena:trace(a.x,a.z,dx,dz,1.6,11+a.rise,at.Y))) or math.min(1,(74-math.sign(dx)*a.x)/math.max(.001,math.abs(dx)),(85-math.sign(dz)*a.z)/math.max(.001,math.abs(dz)))
        cameraClearance=math.min(fraction,cameraClearance+(fraction-cameraClearance)*(1-math.exp(-dt*12)))
        if cameraClearance<1 then
            at=V(a.x+dx*cameraClearance,math.min(motor and 16.5 or 27+(a.rise or 0),math.max(at.Y,(17+(a.rise or 0))*(1-cameraClearance))+5*(1-cameraClearance)),a.z+dz*cameraClearance)
        end
        if a.arena then at=V(at.X,math.max(at.Y,a.arena:height(at.X,at.Z)+2),at.Z) end
    else
        cameraClearance=1
	end
	-- Hide only scenery behind the pilot that crosses the chase camera ray.
	local _,block
    if not a.arena then _,block=Combat.trace(a.x,a.z,at.X-a.x,at.Z-a.z,3.8) end
	for _,r in occluded do
		local fade=not first and block~=nil and block.x==r.x and block.z==r.z
		if fade~=r.fade then
			for _,p in r.parts do fadePart(p,fade and .89 or 0) end
			r.fade=fade
		end
	end
	local amp=shake*(first and .71 or 1)
	cam.CFrame=CFrame.lookAt(at,focus)*A(kick+amp*.014*sin(clock*92),amp*.011*sin(clock*121),amp*.017*sin(clock*67))
	cam.Focus=C(focus)
	cam.FieldOfView=(first and 79 or 66)+fovKick
    Board.inset(first and cam or nil)
	shake*=math.exp(-dt*10);kick*=math.exp(-dt*15);fovKick*=math.exp(-dt*8)
end
-- Pick an unobstructed camera side once per decision. Both network seats
-- see the same winner. The visual pose is a copy, never a simulation input.
local function victoryShot(winner,other)
    local best,score=winner.yaw,-math.huge
    for j=0,31 do
        local delta=Combat.wrap(j*math.pi/16)
        local yaw=winner.yaw+delta
        local dx,dz=sin(yaw),-cos(yaw)
        local x,z=winner.x+dx*26,winner.z+dz*26
        local distance=g.arena and g.arena:trace(winner.x,winner.z,dx*26,dz*26,2.3) or Combat.trace(winner.x,winner.z,dx*26,dz*26,2.3)
        local ox,oz=other.x-winner.x,other.z-winner.z
        local along=clamp(ox*dx+oz*dz,0,26)
        local gap=math.sqrt((ox-dx*along)^2+(oz-dz*along)^2)
        local wall=g.arena and (g.arena:limit(winner.x,winner.z,dx*26,dz*26,1)-1)*26 or math.min(73-math.abs(x),85-math.abs(z))
        local merit=math.min(0,wall)*5+distance*110+math.min(gap,10)*4-math.abs(delta)*3
        if merit>score then score=merit;best=yaw end
    end
    return best
end
local function medalPose(m,age,yaw,champion)
    local clone=table.clone(m)
    local function smooth(t)
        t=clamp(t,0,1)
        return t*t*(3-2*t)
    end
    local settle=smooth(age/.42)
    clone.vx*=1-settle;clone.vz*=1-settle;clone.pitch*=1-settle
    clone.flash=math.max(0,m.flash-age)
    clone.hurt=math.max(0,m.hurt-age)
    clone.punch=age<.13 and m.punch or 0
    clone.guard=false;clone.dash=0
    if not champion then return clone,nil end
    local turn=Combat.wrap(yaw-m.yaw)
    clone.yaw=m.yaw+turn*smooth((age-.21)/.95)
    local salute=smooth((age-.57)/.53)-.78*smooth((age-1.75)/.73)
    local piston=smooth((age-.9)/.24)-smooth((age-1.17)/.27)
    local rise=smooth((age-.35)/.47)
    local breath=.046*sin(3.1*age)
    local strength=({.89,1,1.18,.96})[({L03=1,D07=2,H09=3,S14=4})[m.frame.code]] or 1
    -- Cock the right shoulder, lift the striking arm, lock and vent.
    -- Heavy tools have less travel so that they never cross the visor.
    local arc=m.mid==2 and 29 or m.mid==3 and 41 or 55
    local pose={-.29*salute,-.47*(1-rise)+breath+.18*piston,0,-8*(1-rise)+3*salute,
        10*salute,3*salute,-5+8*rise+3*piston,-8*salute,0,
        -9*salute,34*salute,10*salute,-16*rise,arc*salute+6*piston*strength,270*rise}
    return clone,pose
end
local function podium(dt)
    local draw=g.result=='DRAW'
    local slot=g.result=='LOSS' and 2 or 1
    local champion,other=slot==1 and g.a or g.b,slot==1 and g.b or g.a
    local before=ko
    ko+=dt;g.ceremonyTime=ko
    if not g.podium then
        g.podium=victoryShot(champion,other)
        Board.inset(nil);rigs[1]:cockpit(false)
        Input.MouseBehavior=Enum.MouseBehavior.Default;Input.MouseIconEnabled=true
        for _,r in occluded do
            if r.fade then
                for _,p in r.parts do fadePart(p,0) end
                r.fade=false
            end
        end
    end
    local left,lp=medalPose(g.a,ko,g.podium,not draw and slot==1)
    local right,rp=medalPose(g.b,ko,g.podium,not draw and slot==2)
    rigs[1].clip=lp;rigs[2].clip=rp
    if not draw then
        if before<.64 and ko>=.64 then play('servo',.44,.81) end
        if before<1.13 and ko>=1.13 then
            play('shell',.38,.73);play('air',.29,.84)
            for _,side in {-1,1} do
                local root=C(champion.x,(champion.rise or 0)+9.38,champion.z)*A(0,-g.podium,0)
                puff((root*C(side*4,0,1.69)).Position,4,1.28)
            end
        end
    end
    if before<.46 and ko>=.46 then play('ring',.28,draw and .84 or g.result=='WIN' and 1.14 or .64) end
    return left,right
end
local function podiumCamera()
    local cam=workspace.CurrentCamera
    local size=cam.ViewportSize
    local u=clamp(ko/2.45,0,1)
    u=1-(1-u)^3
    local m=g.result=='LOSS' and g.b or g.a
    local spot=V(m.x,(m.rise or 0)+4.48,m.z)
    local yaw=g.podium
    local dist=25.7-3.8*u
    local eye=V(m.x+sin(yaw)*dist,(m.rise or 0)+9.72-4.54*u,m.z-cos(yaw)*dist)
    local fov=math.max(49-2*u,math.deg(2*math.atan(.43*size.Y/math.max(size.X,1))))
    if g.result=='DRAW' then
        local x,z=(g.a.x+g.b.x)*.5,(g.a.z+g.b.z)*.5
        local span=Combat.relative(g.a,g.b)
        spot=V(x,4+(g.arena and g.arena:height(x,z) or 0),z)
        -- A high oblique view for a close double KO. Use a pulled back
        -- overhead framing for long-distance equal armour decisions.
        local range=math.min(53,24+span*.48)
        eye=V(x*.68,range,z*.68+8)
        fov=clamp(math.deg(2*math.atan((span*.65+15)/range)),64,114)
    end
    if g.arena then eye=V(eye.X,math.max(eye.Y,g.arena:height(eye.X,eye.Z)+2),eye.Z) end
    cam.CameraType=Enum.CameraType.Scriptable
    cam.CFrame=CFrame.lookAt(eye,spot)
    cam.Focus=C(spot);cam.FieldOfView=fov
end
local function steering(dt)
    local delta=Input:GetMouseDelta()
    pitch=Combat.elevate(pitch,delta.Y)
    if not (tracking and melee and not g.a.carry) then
        local mouse=delta.X
        yaw=Combat.wrap(yaw+Combat.manual(g.a,g.b,mouse,key(K.Right)-key(K.Left),dt,tracking))
    end
end
local function networkFrame(dt)
    local m=match
    if not m.live or g.result then return g.a,g.b end
    if not paused then
        steering(dt)
        if tracking and melee and not g.a.carry then yaw=Combat.follow(g.a,g.b,dt) end
    end
    m.elapsed+=dt
    local guard=held.guard==true
    if m.elapsed>=1/30 or held.grab or punch or dash or held.tap or held.cancel or guard~=(m.lastGuard==true) then
        m.lastGuard=guard
        m.seq+=1
        local cmd={seq=m.seq,grab=held.grab==true,pitch=pitch,x=key(K.D)-key(K.A),z=key(K.W)-key(K.S),yaw=yaw,
            ticks=math.max(1,math.round(m.elapsed/Combat.dt)),melee=melee,lock=tracking and melee and not g.a.carry and not paused,
            guard=guard,dash=dash,tap=punch or held.tap==true,
            hold=held.fire==true or held.saw==true,cancel=held.cancel==true or paused}
        wire:FireServer('input',m.id,cmd)
        table.insert(m.history,cmd)
        if #m.history>6 then table.remove(m.history,1) end
        m.elapsed=0;held.grab=nil;punch=false;dash=false;held.tap=false;held.cancel=false
    end
    local actor=Net.forecast(Combat,g,m.history)
    -- Smooth displayed motion between snapshots. Never feed these poses back into damage tests.
    local function blend(index,target)
        local last=m[index]
        local weight=1-math.exp(-dt*45)
        if last and math.abs(last.x-target.x)+math.abs(last.z-target.z)<9 then
            for _,k in {'x','z','walk','spin'} do target[k]=last[k]+(target[k]-last[k])*weight end
            target.yaw=Combat.wrap(last.yaw+Combat.wrap(target.yaw-last.yaw)*weight)
        end
        if target.arena then target.rise=target.arena:height(target.x,target.z) end
        m[index]=target
        return target
    end
    blend('pilot',actor)
    actor.yaw=yaw;actor.pitch=pitch
    local other=table.clone(g.b)
    -- Bounded visual lead for ordinary walking. Never rewind hits, dashes or hit stop.
    if m.latency and g.stop<=0 and other.stun<=0 and other.dash<=0 and other.punch<=0 then
        local lead=math.min(m.latency/2000,.05)
        local x,z=other.vx*lead,other.vz*lead
        if other.arena then
            other.x+=x;other.z+=z;other.arena:clip(other)
        elseif Combat.trace(other.x,other.z,x,z,4.8)==1 then
            other.x=clamp(other.x+x,-67,67);other.z=clamp(other.z+z,-81,81)
        end
    end
    return actor,blend('enemy',other)
end
local function updateFlights(g)
    for i=#flights,1,-1 do
        local f=flights[i]
        local t=(g.time-f.start)/f.duration
        if t>=1 or g.result then
            f.part:Destroy();table.remove(flights,i)
        else
            local at=f.from:Lerp(f.to,t)+V(0,7*sin(math.pi*t),0)
            f.part.CFrame=CFrame.lookAt(at,f.to)
            f.part.Transparency=0
        end
    end
end
local function save(n)
    checkpoint=math.max(checkpoint,n)
    wire:FireServer('writeChapter',n)
end
local enemy08,scout08,chief08
local function imperial(rank)
    local model=pristine:Clone()
    local m=Combat.new(rank==1 and 1 or 2,1,1).a
    m.variant='VK'..rank
    Brawler.install(model,m,'9D2630','DDCC9D')
    -- Real luminous optics on both the mesh and the fallback frame.
    local head=model:WaitForChild('Head')
    local pivot=C(head:WaitForChild('Joint').Position)
    local part=require(RS.CargoDeck).part
    if rank==1 then
        local lens=part(head,'Optic',pivot*C(0,.33,-1.475)*A(0,math.pi/2,0),.074,.56,.56,'FF4032',true)
        lens.Shape=Enum.PartType.Cylinder
    else
        for _,j in {-1,1} do
            part(head,'Optic',pivot*C(j*.435,.319,-1.427)*A(0,0,j*.227),.913,.112,.046,'FF3D32',true)
        end
        if rank==3 then part(head,'Optic',pivot*C(0,-.036,-1.447),.113,.597,.035,'FF5232',true) end
    end
    return model
end
playStory=function(cp)
    if starting or match or boarding then return end
    starting=true;dock:versus();dock.busy=true
    clearFlights();reset();ui:show(false);ui:practice(false)
    local black=curtain()
    local ok,res=pcall(function()
        if not enemy08 then
            scout08=imperial(1)
            chief08=imperial(3)
            enemy08=imperial(2)
        end
        return require(RS.Prologue).start({
            loader=Brawler,template=d07,enemy=enemy08,chief=chief08,scout=scout08,Rig=Rig,player=Players.LocalPlayer,
            input=Input,finish=Finish,panel=ui,style=detailed,play=play,orange=orange,save=save,
            sparks=sparks,puff=puff,event=event,camera=camera,
            fracture=function(at)
                for i=-4,4 do
                    effect(at+V(1.71*i,rng:NextNumber(-2,2),0),V(i*4,rng:NextNumber(6,19),-rng:NextNumber(6,22)),shrapnel,3.4,1.43,.88,true)
                end
                puff(at,12,2.4);shards(at,16,V(0,0,-1));shake=.54
            end,
            freeze=function(on) for _,pair in plumes do pair[2].TimeScale=on and 0 or 1 end end,
            fx=function(dt,sim)
                light.Brightness*=math.exp(-dt*24);animateFX(dt);updateFlights(sim)
            end},cp)
    end)
    starting=false;black:Destroy();dock.busy=false
    if ok then story=res else
        warn('Chapter 00',res);returnHome(false);dock:message('챕터 로딩 실패  ·  출력 확인')
    end
end
dock.chapter=function() playStory(checkpoint==5 and 1 or checkpoint) end
Run:BindToRenderStep('MechfightPilot' ,Enum.RenderPriority.Camera.Value+5,function(dt)
	dt=math.min(dt,.1)
	if paused and not match then dt=0 end
	clock+=dt
	dock:tick()
    if starting then return end
    if boarding then
        boarding.t+=dt
        local ok,err=pcall(boarding.movie.step,math.min(Board.duration,boarding.t))
        if not ok then warn('Boarding',err) end
        if not ok or boarding.t>=Board.duration then
            local done=boarding.after;boarding.movie.close();boarding=nil
            first=true;rigs[1]:cockpit(true);done()
        end
        return
    end
    if story then
        Audio.mix(0,false,false)
        local ok,err=pcall(story.frame,story,dt)
        if not ok then warn('Chapter 00',err) end
        if not ok or story.leave or story.complete or story.restart then
            local restart,done=story.restart,story.complete
            story:close();story=nil
            if restart then task.defer(playStory,restart) else
                returnHome(false)
                if done then
                    local transit=curtain()
                    local panel=transit:FindFirstChildOfClass('TextLabel')
                    panel.Text=''
                    task.spawn(function()
                        for i=1,36 do
                            task.wait(.021)
                            panel.BackgroundTransparency=i/36
                        end
                        transit:Destroy()
                    end)
                    dock:message('CHAPTER 00 완료  ·  강하 성공')
                end
            end
        end
        return
    end
    if ready then
        Audio.mix(0,false,false)
        local rig=rigs[1]
        if not rig.rendered or rig.showYaw~=dock.yaw then
            rig.feet={};rig.rendered=false;rig.showYaw=dock.yaw
            local preview=table.clone(g.a)
            preview.arena=nil;preview.rise=0;preview.x=24;preview.z=406;preview.yaw=dock.yaw
            rig:draw(preview,dt,0,true)
            Mill.ground()
        end
        return
    end
    Mill.step(clock);Audio.mix(g.a.z,first,paused and not match)
    local pilotPose,enemyPose=g.a,g.b
    if match then
        pilotPose,enemyPose=networkFrame(dt)
    elseif not paused and not g.result then
        steering(dt)
		lag+=dt
		local u={x=key(K.D)-key(K.A),z=key(K.W)-key(K.S),guard=held.guard}
		while lag>=Combat.dt do
			lag-=Combat.dt
            if tracking and melee and not g.a.carry then yaw=Combat.follow(g.a,g.b,Combat.dt) end
			u.fire=not melee and (held.fire or held.tap) and not held.guard
			u.pitch=pitch;u.yaw=yaw;u.punch=punch or (melee and held.saw);u.cancel=held.cancel;u.dash=dash
			local canConsume=g.stop<=0
			u.grab=held.grab;Net.duelStep(Combat,g,u)
			if canConsume then held.grab=nil;held.cancel=false;held.tap=false;punch=false;dash=false end
		end
	end
	if g.result then pilotPose,enemyPose=podium(dt) end
	rigs[1]:draw(pilotPose,dt,ko,ready);rigs[2]:draw(enemyPose,dt,ko,ready)
	Mill.ground(g.arena)
	light.Brightness*=math.exp(-dt*24)
	ventTimer-=dt
	if ventTimer<=0 then
		ventTimer=.12
		for _,m in {g.a,g.b} do
			if m.hot or m.hp<310 then
				local origin=C(m.x,m.rise or 0,m.z)*A(0,-m.yaw,0)
				puff(origin:PointToWorldSpace(V(2.4,m.hp<=0 and 7 or 11.7,2)),2,m.hp<=0 and 2.5 or 1.12)
			end
		end
	end
	for _,e in g.events do event(e) end
	if Field then
        Field.sync(g.arena,function(pos,broken)
            sparks(pos,broken and 19 or 3,orange,18)
            if broken then
                puff(pos,14,2.4);shards(pos,23,V(0,1,0));play('crash',.57,.79)
            end
        end)
    end
    table.clear(g.events);animateFX(dt,g.arena)
    updateFlights(g)
	local d,angle=Combat.relative(pilotPose,enemyPose)
    g.assist=tracking and not melee and Combat.assist(pilotPose,enemyPose)
    if g.result then podiumCamera() else camera(dt,d,pilotPose) end
	if sight then
        if not g.arena and not first and not g.result and not ready then sight(workspace.CurrentCamera.CFrame.Position,V(pilotPose.x,9,pilotPose.z)) else sight() end
        if g.result or ready then
            if throwable then throwable.close();throwable=nil end
        elseif g.scrap then
            throwable=throwable or Deck.throwView(scene)
            throwable.paint(Net,Combat,g,rigs,first,pilotPose)
        end
    end
    local clearShot=math.abs(angle)<1.5 and math.abs(sin(angle)*d)<4.1 and Combat.sight(g.a,g.b)==1
	if g.a.rid==3 then clearShot=math.abs(angle)<.219+math.atan2(4.1,d) and Combat.sight(g.a,g.b)==1 end
    clearShot=clearShot and d<=g.a.gun.reach
    if melee then clearShot=d<=g.a.tool.reach and math.abs(angle)<.83 and Combat.sight(g.a,g.b)==1 end
	ui:update(g,d,first,tracking,ready,paused,dt,clearShot and Combat.vertical(pilotPose,enemyPose,d,melee),g.time,melee,changeTime,detailed)
end)

-- Reserve a single scratch mesh at a time. Let the avatar walk while the racks fill.
task.defer(function()
    local ok,reason=pcall(function()
        local slots={{1,3,2},{2,1,1},{3,2,3},{4,4,4}}
        for i,loadout in slots do
            local display=pristine:Clone()
            local m=Combat.new(table.unpack(loadout)).a
            m.x=-29;m.z=433-(i-1)*22;m.yaw=math.pi*.5
            display.Name=m.frame.code
            Brawler.install(display,m)
            local rig=Rig.new(display,false)
            display.Parent=hall
            rig:draw(m,1/60,0,true)
            if #rig.parts<=18 then dock:thumbnail(i,rig,m.x,m.z) end
            task.wait()
        end
        if game.PlaceId then Board.prepare(Brawler,require(RS.CargoDeck).part) end
        Brawler.fittings(hall)
    end)
    if not ok then warn('Dock displays',reason) end
    dock.busy=false;dock:home()
    dock:setQueue('격납고 연결 중…',false)
    wire:FireServer('hello',0)
    local painted,err=pcall(Finish.paint,hall)
    if not painted then warn('Dock surface wear',err) end
end)
