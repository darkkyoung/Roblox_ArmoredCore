-- Only two casting mouths and every other relief valve emit continuously.
local Mill={}
local lights={}
local function emitter(part,steam)
	local e=Instance.new('ParticleEmitter')
	e.Texture=steam and 'rbxasset://textures/particles/smoke_main.dds' or 'rbxasset://textures/particles/sparkles_main.dds'
	e.LightEmission=steam and .09 or .97
	e.LightInfluence=steam and .76 or 0
	e.Rate=steam and 3 or 21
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
-- A low, hot layer at the molten lip followed by a cooler, slower plume above it.
-- Place the sources just in front of the refractory stack, clear of the inner wall.
local function convection(mouth)
	local sign=mouth.Position.Z>0 and -1 or 1
	for _,side in {-1,1} do
		local port=Instance.new('Attachment')
		port.Name='ThermalVent'
		port.Position=Vector3.new(7.7*side,2.65,3.1*sign)
		port.Parent=mouth
		for layer=1,2 do
			local hot=layer==1
			local e=Instance.new('ParticleEmitter')
			e.Name=hot and 'HotAir' or 'FurnaceHaze'
			e.Texture='rbxasset://textures/particles/smoke_main.dds'
			e.Color=hot and ColorSequence.new(Color3.fromRGB(255,148,57),Color3.fromRGB(190,59,18))
				or ColorSequence.new(Color3.fromRGB(138,98,74),Color3.fromRGB(70,75,82))
			e.LightEmission=hot and .72 or .035
			e.LightInfluence=hot and .08 or .72
			e.Rate=hot and 5 or 2.4
			e.Lifetime=hot and NumberRange.new(.76,1.58) or NumberRange.new(2.5,4.2)
			e.Speed=hot and NumberRange.new(3,6.2) or NumberRange.new(4.1,6.8)
			e.SpreadAngle=Vector2.new(14,15)
			e.Acceleration=Vector3.new(side*.8,1.4,.24*sign)
			e.Rotation=NumberRange.new(-180,180)
			e.RotSpeed=NumberRange.new(-28,28)
			e.Size=hot and NumberSequence.new(2,6.3) or NumberSequence.new(3.2,10.5)
			e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),
				NumberSequenceKeypoint.new(hot and .2 or .41,hot and .8 or .77),NumberSequenceKeypoint.new(1,1)})
			e.Parent=port
		end
	end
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
			buffer.writeu8(data,4*(x+64*y)+3,math.round(191*a*a*(3-2*a)))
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
			pad.Size=Vector3.new(6.65,.025,8.25)
			local mark=Instance.new('Decal')
			mark.Face=Enum.NormalId.Top
			mark.ColorMapContent=content
			mark.Parent=pad
			table.insert(contacts,{unit=unit,side=side,sole=sole,rest=sole.CFrame.Position.Y,pad=pad,mark=mark})
			pad.Parent=scene
		end
	end
end
function Mill.rebind(model,unit)
    for _,c in contacts do
        if c.unit~=(unit or 'Foundry07') then continue end
        local sole
        for _,p in model:WaitForChild(c.side):GetChildren() do
            if p.Name~='Joint' and (not sole or p.CFrame.Position.Y<sole.CFrame.Position.Y) then sole=p end
        end
        c.sole=sole;c.rest=sole.CFrame.Position.Y;c.previous=nil
    end
end
function Mill.ground(arena)
	for _,c in contacts do
		local cf=c.sole.CFrame
		if cf==c.previous then continue end
		c.previous=cf
		local p=cf.Position
		local look=cf.LookVector
		local h=arena and arena:height(p.X,p.Z) or 0
        if arena then
            local n=Vector3.new(arena:height(p.X-1,p.Z)-arena:height(p.X+1,p.Z),2,arena:height(p.X,p.Z-1)-arena:height(p.X,p.Z+1)).Unit
            c.pad.CFrame=CFrame.fromMatrix(Vector3.new(p.X,h+.09,p.Z),look:Cross(n).Unit,n)
        else
            c.pad.CFrame=CFrame.new(p.X,.084,p.Z)*CFrame.Angles(0,math.atan2(-look.X,-look.Z),0)
        end
		c.mark.Transparency= .03+.84*math.clamp((p.Y-h-c.rest)/1.34,0,1)
	end
end
function Mill.init(scene)
	local ok,err=pcall(soles,scene)
	if not ok then warn('MECHFIGHT | contact mask skipped',err) end
	-- Older Studio builds lack this property. LightingStyle and shadows live in the place.
	local lighting=game:GetService('Lighting')
	local ao=pcall(function() lighting.AmbientOcclusionIntensity=1.15 end)
	print('MECHFIGHT 0.9 | Iron Pit',lighting.LightingStyle,'contacts',#contacts,'AO control',ao)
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
		elseif p.Name=='FurnaceMouth' then convection(p) end
	end
end
function Mill.step(t)
	for i,l in lights do l.Brightness=1.9+.53*math.noise(5*t,i+.3,.8)+.11*math.sin(17*t+i) end
end
return Mill
