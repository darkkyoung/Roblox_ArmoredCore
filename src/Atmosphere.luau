-- Only two casting mouths and every other relief valve emit continuously.
local Mill={}
local lights={}
local function emitter(part,steam)
	local e=Instance.new('ParticleEmitter')
	e.Texture=steam and 'rbxasset://textures/particles/smoke_main.dds' or 'rbxasset://textures/particles/sparkles_main.dds'
	e.LightEmission=steam and .09 or .97
	e.LightInfluence=steam and .76 or 0
	e.Rate=steam and 3 or 16
	e.SpreadAngle=Vector2.new(24,24)
	e.Acceleration=Vector3.new(1.4,steam and 2 or -3,.32)
	e.Lifetime=NumberRange.new(1.3,steam and 3.8 or 2.5)
	e.Speed=NumberRange.new(steam and 1.3 or 5,steam and 3.7 or 12)
	e.RotSpeed=NumberRange.new(-35,35)
	e.Rotation=NumberRange.new(0,360)
	e.Color=ColorSequence.new(steam and Color3.fromRGB(163,166,171) or Color3.fromRGB(255,204,96),steam and Color3.fromRGB(95,99,104) or Color3.fromRGB(253,78,11))
	e.Size=NumberSequence.new(steam and 2.4 or .58,steam and 11 or .12)
	e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.19,steam and .72 or .04),NumberSequenceKeypoint.new(1,1)})
	e.Parent=part
end
-- The casting floor is level. One shared feathered mask adds sole contact
-- even where a hardware shadow map is culled. No collision or hit-test geometry.
local contacts={}
local function soles(scene)
	local api=game:GetService('AssetService')
	local size=Vector2.new(64,64)
	local img=assert(api:CreateEditableImage({Size=size}),'no contact mask budget')
	local data=buffer.create(64*64*4)
	for y=0,63 do
		for x=0,63 do
			local d=math.sqrt(((x-31.5)/31.5)^2+((y-31.5)/31.5)^2)
			local a=math.clamp((1-d)*1.5,0,1)
			buffer.writeu8(data,4*(x+64*y)+3,math.round(142*a*a*(3-2*a)))
		end
	end
	img:WritePixelsBuffer(Vector2.zero,size,data)
	local content=Content.fromObject(img)
	for _,unit in {'Foundry07','Breaker12'} do
		for _,side in {'BootL','BootR'} do
			local boot=scene:WaitForChild(unit):WaitForChild(side)
			local sole
			for _,p in boot:GetChildren() do
				if p.Name~='Joint' and (not sole or p.CFrame.Position.Y<sole.CFrame.Position.Y) then sole=p end
			end
			if not sole then continue end
			local pad=Instance.new('Part')
			pad.Name='SoleShadow'
			pad.Transparency=1
			pad.Anchored=true
			pad.CanCollide=false;pad.CanTouch=false;pad.CanQuery=false;pad.CastShadow=false
			pad.Size=Vector3.new(6.4,.025,7.95)
			local mark=Instance.new('Decal')
			mark.Face=Enum.NormalId.Top
			mark.ColorMapContent=content
			mark.Parent=pad
			table.insert(contacts,{sole=sole,rest=sole.CFrame.Position.Y,pad=pad,mark=mark})
			pad.Parent=scene
		end
	end
end
function Mill.ground()
	for _,c in contacts do
		local cf=c.sole.CFrame
		if cf==c.previous then continue end
		c.previous=cf
		local p=cf.Position
		local look=cf.LookVector
		c.pad.CFrame=CFrame.new(p.X,.084,p.Z)*CFrame.Angles(0,math.atan2(-look.X,-look.Z),0)
		c.mark.Transparency=.08+.76*math.clamp((p.Y-c.rest)/1.34,0,1)
	end
end
function Mill.init(scene)
	local ok,err=pcall(soles,scene)
	if not ok then warn('MECHFIGHT | contact mask skipped',err) end
	-- Older Studio builds lack this property. LightingStyle and shadows live in the place.
	local lighting=game:GetService('Lighting')
	local ao=pcall(function() lighting.AmbientOcclusionIntensity=1.15 end)
	print('MECHFIGHT 0.3.2 | Iron Pit',lighting.LightingStyle,'contacts',#contacts,'AO control',ao)
	for _,p in scene:WaitForChild('HotWorks'):GetChildren() do
		if p.Name=='Diffuser' then
			-- Sparse suspended dust under the high-bay fixtures.
			local dust=Instance.new('ParticleEmitter')
			dust.Texture='rbxasset://textures/particles/smoke_main.dds'
			dust.EmissionDirection=Enum.NormalId.Bottom
			dust.SpreadAngle=Vector2.new(42,42)
			dust.LightInfluence=.48;dust.LightEmission=.2
			dust.Color=ColorSequence.new(Color3.fromRGB(210,218,221))
			dust.Size=NumberSequence.new(.18,.39)
			dust.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.37,.63),NumberSequenceKeypoint.new(1,1)})
			dust.Rate=3;dust.Speed=NumberRange.new(2.2,3.2);dust.Lifetime=NumberRange.new(5,8)
			dust.Parent=p
		elseif p.Name=='Firebox' then
			local l=p:FindFirstChildOfClass('PointLight')
			if l then table.insert(lights,l) end
			emitter(p,false)
		elseif p.Name=='SteamRiser' and p.Position.Z>0 then
			local a=Instance.new('Attachment')
			a.Position=Vector3.new(0,p.Size.Y*.5,0);a.Parent=p;emitter(a,true)
		elseif p.Name=='FurnaceMouth' then emitter(p,true) end
	end
end
function Mill.step(t)
	for i,l in lights do l.Brightness=2.1+.48*math.noise(5*t,i+.3,.8)+.11*math.sin(17*t+i) end
end
return Mill
