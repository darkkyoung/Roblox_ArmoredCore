local Players=game:GetService('Players')
local Input=game:GetService('UserInputService')
local Run=game:GetService('RunService')
local RS=game:GetService('ReplicatedStorage')
local Sound=game:GetService('SoundService')
local Gui=game:GetService('GuiService')
local Starter=game:GetService('StarterGui')
local Combat=require(RS:WaitForChild('Combat'))
local Rig=require(RS:WaitForChild('Rig'))
local Panel=require(RS:WaitForChild('Panel'))
local scene=workspace:WaitForChild('Foundry')
if not game:IsLoaded() then game.Loaded:Wait() end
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
local ash=Color3.fromRGB(133,130,123)
local effects={}
local function fxPart()
	local f=Instance.new('Part')
	f.Anchored=true;f.CanCollide=false;f.CanQuery=false;f.CanTouch=false;f.CastShadow=false
	f.Size=V(.1,.1,.1);f.Transparency=1;f.Material=Enum.Material.Neon;f.Parent=pit
	return f
end
for i=1,136 do effects[i]={part=fxPart(),life=0} end
local cursor=0
local function effect(p,v,color,length,width,life,smoke)
	cursor=cursor%#effects+1
	local e=effects[cursor]
	e.pos=p;e.v=v;e.life=life;e.full=life;e.width=width;e.length=length;e.smoke=smoke
	e.part.Color=color;e.part.Material=smoke and Enum.Material.SmoothPlastic or Enum.Material.Neon
	e.part.Shape=smoke and Enum.PartType.Ball or Enum.PartType.Block
	e.part.Transparency=1
end
local function sparks(pos,n,tint,power)
	for _=1,n do
		local vel=V(rng:NextNumber(-1,1),rng:NextNumber(-.32,1.25),rng:NextNumber(-1,1))*power
		effect(pos,vel,rng:NextNumber()<.36 and white or tint,rng:NextNumber(.38,1.85),rng:NextNumber(.055,.17),rng:NextNumber(.12,.46))
	end
end
local function puff(pos,n,scale)
	for _=1,n do
		effect(pos,V(rng:NextNumber(-5,5),rng:NextNumber(1,6),rng:NextNumber(-5,5)),ash,0,scale*rng:NextNumber(.7,1.7),.58,true)
	end
end
local function animateFX(dt)
	for _,e in effects do
		if e.life<=0 then continue end
		e.life-=dt
		local f=e.part
		if e.life<=0 then f.Transparency=1;continue end
		local t=1-e.life/e.full
		if e.smoke then
			e.pos+=e.v*dt;f.CFrame=C(e.pos);f.Transparency=.63+t*.37
			local w=e.width*(1+t*1.6);f.Size=V(w,w,w)
		elseif e.v.Magnitude>.001 then
			e.v-=V(0,58*dt,0);e.pos+=e.v*dt
			f.CFrame=CFrame.lookAt(e.pos,e.pos+e.v);f.Size=V(e.width,e.width,e.length*(1-t*.7));f.Transparency=t*t
		else
			f.CFrame=e.pos;f.Size=V(e.width,e.width,e.length);f.Transparency=t
		end
	end
end
local flash=fxPart();local light=Instance.new('PointLight')
light.Color=orange;light.Range=17;light.Brightness=0;light.Parent=flash
local function flare(pos,power)
	flash.Position=pos;light.Brightness=power
end
-- Reuse shipped nonmusical impact sounds, with independent voices for overlap.
local sounds={}
for _,file in {'action_jump_land.mp3','impact_explosion_03.mp3','woodmetal2.mp3'} do
	local bank={idx=0}
	for i=1,5 do
		local s=Instance.new('Sound');s.SoundId='rbxasset://sounds/'..file;s.Volume=0;s.Parent=Sound
		bank[i]=s
	end
	table.insert(sounds,bank)
end
local function play(index,volume,pitch)
	local bank=sounds[index]
	bank.idx=bank.idx%5+1
	local s=bank[bank.idx]
	if index==3 and not s.IsLoaded then s=sounds[1][bank.idx] end
	s.Volume=volume;s.PlaybackSpeed=pitch*rng:NextNumber(.95,1.05)
	s.TimePosition=0;s:Play()
end
local ready,paused,first,tracking=true,false,false,true
local g=Combat.new()
local yaw,lag,ko,shake,kick,fovKick,clock=0,0,0,0,0,0,0
local held={}
local K,T=Enum.KeyCode,Enum.UserInputType
local punch,dash=false,false
local ventTimer=0
local function clear()
	table.clear(held);punch=false;dash=false
end
local function reset()
	g=Combat.new();lag=0;ko=0;yaw=0;shake=0;kick=0;fovKick=0
	ready=false;paused=false;clear()
	for _,r in rigs do r.feet={} end
	for _,e in effects do e.life=0;e.part.Transparency=1 end
end
local function stop()
	if not ready and not g.result then paused=true end
	clear()
end
Input.WindowFocusReleased:Connect(stop)
Gui.MenuOpened:Connect(stop)
Input.InputBegan:Connect(function(input,used)
	if used or Gui.MenuIsOpen or Input:GetFocusedTextBox() then return end
	local key=input.KeyCode
	if key==K.V then
		first=not first;rigs[1]:cockpit(first)
	elseif key==K.Q then tracking=not tracking
	elseif key==K.Space and ready then reset()
	elseif key==K.R and (paused or g.result) then reset()
	elseif key==K.P and not ready and not g.result then paused=not paused;clear()
	elseif not paused and not ready and not g.result then
		if input.UserInputType==T.MouseButton1 then held.fire=true
		elseif input.UserInputType==T.MouseButton2 then punch=true
		elseif key==K.LeftShift or key==K.RightShift then dash=true
		elseif key~=K.Unknown then held[key]=true end
	end
end)
Input.InputEnded:Connect(function(input)
	held[input.KeyCode]=nil
	if input.UserInputType==T.MouseButton1 then held.fire=false end
end)
local function key(k) return held[k] and 1 or 0 end
local function event(e)
	local a,b=e.a,e.b
	local near=a==g.a
	local dir=V(sin(a.yaw),0,-cos(a.yaw))
	local pos=V(a.x,7.55,a.z)
	local vol=near and 1 or clamp(32/(pos-V(g.a.x,7.55,g.a.z)).Magnitude,.18,.84)
	local model=rigs[a.id]
	local k=e.kind
	if k=='gun' then
		local to=b and V(b.x,7.8,b.z)-dir*2.8 or pos+dir*e.v
		local from=model.muzzle
		local len=(to-from).Magnitude
		if len>.15 then effect(CFrame.lookAt((from+to)*.5,to),V(0,0,0),white,len,.092,.074) end
		flare(from,2.35);sparks(from,4,orange,8)
		if b or e.v<219 then sparks(to,6,orange,18) end
		play(3,.21*vol,1.32)
		if near then shake=math.max(shake,.14);kick+=.004 end
	elseif k=='step' then
		local boot=V(a.x,.34,a.z)+V(cos(a.yaw),0,sin(a.yaw))*(a.steps%2==0 and 2.2 or -2.2)
		puff(boot,3,1.35);play(1,.59*vol,.57)
		if near then shake=math.max(shake,.22) end
	elseif k=='dash' then
		puff(V(a.x,1,a.z),11,2.2);play(2,.35*vol,1.35)
		if near then fovKick=8;shake=.39 end
	elseif k=='wind' then
		play(3,.37*vol,.68)
	elseif k=='ram' then
		if b then
			local contact=V(b.x,7.9,b.z)-dir*3.2
			sparks(contact,37,orange,36);flare(contact,6);puff(contact,5,1.26)
			play(2,.68*vol,.85);play(3,.95*vol,.76)
			shake=1.38;kick=near and -.037 or .078;fovKick=-3
		else play(1,.37*vol,.78) end
	elseif k=='hit' or k=='block' or k=='parry' then
		ui:feedback(e)
		if not near then shake=math.max(shake,.3) end
		if k~='hit' then sparks(V(b.x,8,b.z)-dir*4,12,blue,22);play(3,.48,1.7) end
	elseif k=='hot' then puff(pos,10,1.36)
	elseif k=='ko' then
		sparks(pos,65,orange,40);puff(pos,12,3);flare(pos,9)
		shake=1.8;play(2,.9,.62)
	end
end
local occluded={}
for _,model in scene:WaitForChild('Cover'):GetChildren() do
	local pivot=model:WaitForChild('Mold').Position
	table.insert(occluded,{x=pivot.X,z=pivot.Z,parts=model:GetChildren(),fade=false})
end
local proximity=0
local function camera(dt,d)
	local a=g.a
	local cam=workspace.CurrentCamera
	if not cam then return end
	cam.CameraType=Enum.CameraType.Scriptable
	local active=not paused and not ready and not g.result and not Gui.MenuIsOpen
	Input.MouseBehavior=active and Enum.MouseBehavior.LockCenter or Enum.MouseBehavior.Default
	Input.MouseIconEnabled=not active
	local face=C(a.x,0,a.z)*A(0,-a.yaw,0)
	local step=math.min(1,math.sqrt(a.vx*a.vx+a.vz*a.vz)/20)
	local bounce=math.abs(cos(a.walk*math.pi/6.4))*step
	local blend=clamp((34-d)/22,0,1)
	proximity+=(blend*blend*(3-2*blend)-proximity)*(1-math.exp(-dt*13))
	local eye=first and V(0,9.52-.16*bounce,-2.48) or V(8.5+7.5*proximity,15.6+6.4*proximity-.22*bounce,24-11*proximity)
	local target=V(0,7.7,-math.max(10.4,d))
	local at=face:PointToWorldSpace(eye)
	local focus=face:PointToWorldSpace(target)
	-- Hide only scenery behind the pilot that crosses the chase camera ray.
	local _,block=Combat.trace(a.x,a.z,at.X-a.x,at.Z-a.z,3.8)
	for _,r in occluded do
		local fade=not first and block~=nil and block.x==r.x and block.z==r.z
		if fade~=r.fade then
			for _,p in r.parts do p.LocalTransparencyModifier=fade and .89 or 0 end
			r.fade=fade
		end
	end
	local amp=shake*(first and .71 or 1)
	cam.CFrame=CFrame.lookAt(at,focus)*A(kick+amp*.014*sin(clock*92),amp*.011*sin(clock*121),amp*.017*sin(clock*67))
	cam.Focus=C(focus)
	cam.FieldOfView=(first and 79 or 66)+fovKick
	shake*=math.exp(-dt*10);kick*=math.exp(-dt*15);fovKick*=math.exp(-dt*8)
end
Run:BindToRenderStep('IronPitPilot',Enum.RenderPriority.Camera.Value+5,function(dt)
	dt=math.min(dt,.1)
	if paused then dt=0 end
	clock+=dt
	if not paused and not ready and not g.result then
		if not tracking then
			yaw=Combat.wrap(yaw+Input:GetMouseDelta().X*.0036+(key(K.Right)-key(K.Left))*dt*2.32)
		end
		lag+=dt
		local u={x=key(K.D)-key(K.A),z=key(K.W)-key(K.S),fire=held.fire,guard=held[K.F]}
		while lag>=Combat.dt do
			lag-=Combat.dt
			if tracking then
				local _,delta=Combat.relative(g.a,g.b)
				yaw=Combat.wrap(g.a.yaw+clamp(delta,-Combat.dt*3.85,Combat.dt*3.85))
			end
			u.yaw=yaw;u.punch=punch;u.dash=dash
			local canConsume=g.stop<=0
			Combat.step(g,u)
			if canConsume then punch=false;dash=false end
		end
	end
	if g.result then ko+=dt end
	rigs[1]:draw(g.a,dt,ko);rigs[2]:draw(g.b,dt,ko)
	light.Brightness*=math.exp(-dt*24)
	ventTimer-=dt
	if ventTimer<=0 then
		ventTimer=.12
		for _,m in {g.a,g.b} do
			if m.hot or m.hp<310 then
				local origin=C(m.x,0,m.z)*A(0,-m.yaw,0)
				puff(origin:PointToWorldSpace(V(2.4,m.hp<=0 and 7 or 11.7,2)),2,m.hp<=0 and 2.5 or 1.12)
			end
		end
	end
	for _,e in g.events do event(e) end
	table.clear(g.events);animateFX(dt)
	local d,angle=Combat.relative(g.a,g.b)
	camera(dt,d)
	local clearShot=math.abs(angle)<1.5 and math.abs(sin(angle)*d)<4.1 and Combat.trace(g.a.x,g.a.z,g.b.x-g.a.x,g.b.z-g.a.z,0)==1
	ui:update(g,d,first,tracking,ready,paused,dt,clearShot,g.time)
end)
