-- Generate reusable alpha masks in memory. Native stock materials remain underneath.
local Finish={}
local N=160
local types={
	Shoulder='TBLR', Yoke='F', RearCap='B', Radiator='BT', Hatch='B', Door='B',
	Rib='FLR', Pump='TLR', Fist='TBLR', Casing='TL', Toe='TF', Plate='FLR',
	Brow='TF', Heel='B', HipSkirt='LR', Scanner='TBLR', ChestVent='F',
	Calf='B', Mantle='TFB', Bulwark='F', Buckler='LR', JointSkin='B', Apron='F',
	Bridge='FB', Trolley='FB', ShieldPanel='FBLR', Shutter='FB', ValvePanel='LR',
	Bay='LR', FireBand='FB', Endwall='FB', Ladle='FB', Refractory='FB', Lintel='FB',
}
local function pixels(style,seed)
	local data=buffer.create(N*N*4)
	local random=Random.new(seed*31)
	for y=0,N-1 do
		for x=0,N-1 do
			local i=(x+y*N)*4
			local u,v=x/N,y/N
			local edge=math.min(u,v,1-u,1-v)
			local g=random:NextNumber()
			local cloud=math.noise(u*4,v*5,seed+.28)
			local pit=math.noise(u*23,v*21,seed+.67)
			local grit=pit*.4+cloud*.36+g*.25
			local r,b,c,alpha=29,26,25,math.clamp(grit*118,0,83)
			if style=='floor' then
				local oil=math.noise(4*u,5*v,seed+.4)+.32*pit
				alpha=math.clamp(36+88*cloud+27*g-220*edge,0,99)+math.max(0,grit*67)
				if oil>.33 then
					r,b,c=23,26,26
					alpha=math.clamp((oil-.27)*480,0,147)
					if oil>.46 and math.noise(15*u,v*47,seed+.1)>.16 then
						r,b,c,alpha=165,170,166,46
					end
				end
			elseif style=='scale' then
				local streak=math.noise(32*u,2*v,seed+.1)
				local rust=grit+.3*streak+.19*(1-v)
				if rust>.32 then r,b,c=103,51,24 end
				alpha=math.clamp(rust*238+52*(1-v),0,191)
			else
				local seam=math.max(0,.086-edge)*6
				if grit+seam>.53 then
					r,b,c,alpha=61,47,36,205
					if grit+seam>.69 or g>.95 then r,b,c,alpha=148,147,138,214 end
				elseif g>.988 then r,b,c,alpha=48,39,35,165 end
			end
			buffer.writeu8(data,i,r);buffer.writeu8(data,i+1,b);buffer.writeu8(data,i+2,c)
			buffer.writeu8(data,i+3,math.clamp(math.floor(alpha),0,255))
		end
		if y%40==39 then task.wait() end
	end
	if style~='scale' then
		for _=1,46 do
			local x,y=random:NextInteger(0,N-1),random:NextInteger(0,N-1)
			local slope=random:NextNumber(-.79,.79)
			for j=0,random:NextInteger(3,34) do
				local t=y+math.floor(j*slope)
				if t>=0 and t<N and x+j<N and random:NextNumber()>.24 then
					buffer.writeu32(data,(t*N+x+j)*4,style=='floor' and 0x43232121 or 0x9A989DA6)
				end
			end
		end
	end
	return data
end
function Finish.paint(scene)
	local api=game:GetService('AssetService')
	local faces={T=Enum.NormalId.Top,F=Enum.NormalId.Front,B=Enum.NormalId.Back,L=Enum.NormalId.Left,R=Enum.NormalId.Right}
	local maps={}
	local size=Vector2.new(N,N)
	local function get(style,k)
		local key=style..k
		if not maps[key] then
			local img=api:CreateEditableImage({Size=size})
			assert(img,'Texture memory unavailable')
			img:WritePixelsBuffer(Vector2.zero,size,pixels(style,k))
			maps[key]=Content.fromObject(img)
		end
		return maps[key]
	end
	local count=0
	for _,group in scene:GetChildren() do
		local unit=group.Name=='Breaker12' or group.Name=='Foundry07'
		for _,p in group:GetDescendants() do
			if not p:IsA('BasePart') then continue end
			local ground=p.Name=='Slab' and p.Size.X<20
			local sides=ground and 'T' or types[p.Name]
			if not sides or (not unit and p.Name=='Rib') then continue end
			local style=ground and 'floor' or (unit and 'wear' or 'scale')
			local map=get(style,1+math.floor(math.abs(p.Position.X*4.13+p.Position.Z*3.8+p.Position.Y*9.2))%(ground and 4 or 2))
			for i=1,#sides do
				local decal=Instance.new('Decal')
				decal.Name='Patina'
				decal.Face=faces[sides:sub(i,i)]
				decal.ColorMapContent=map
				decal.Transparency=ground and .06 or .12
				decal.LocalTransparencyModifier=p.LocalTransparencyModifier
				decal.Parent=p
				count+=1
				if count%45==0 then task.wait() end
			end
		end
	end
	return count
end
return Finish
