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
function Mill.init(scene)
	for _,p in scene:WaitForChild('HotWorks'):GetChildren() do
		if p.Name=='Firebox' then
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
	for i,l in lights do l.Brightness=2.77+.83*math.noise(5*t,i+.3,.8)+.22*math.sin(17*t+i) end
end
return Mill
