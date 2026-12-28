-- Generate reusable alpha masks in memory. Native stock materials remain underneath.
local Finish={}
local N=160
local beams={Girder='LR',Flange='LR',Brace='LR',EndRib='FB',Beam='FB',RailBase='LR',Reinforce='FB'}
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
				-- Dust in saw-cuts, chipped aggregate and broad irregular oil pools.
				local aggregate=math.noise(77*u,75*v,seed+.8)
				local joint=math.max(0,1-edge*37)
				local oil=math.noise(3.1*u+.19*pit,4.7*v,seed+.4)+.2*pit
				local track=math.noise(u*64,v*1.35,seed+.6)
				r,b,c=26,27,27
				alpha=math.clamp(17+24*cloud+26*g+42*aggregate+joint*115+30*track,0,178)
				if oil>.31 and edge>.04 then
					r,b,c=16,20,23
					alpha=math.clamp((oil-.29)*455+27*aggregate,0,144)
					if oil>.46 and track>.24 then r,b,c,alpha=105,112,115,47 end
				elseif g>.974 and aggregate>.11 then
					r,b,c,alpha=154,143,119,85
				end
			elseif style=='scale' or style=='beam' then
				local streak=math.noise(45*u,2*v,seed+.1)
				local grain=math.noise(127*u,5*v,seed+.2)
				local seam=math.max(0,1-edge*18)
				local run=math.noise(10*u,3*v,seed+.5)+.58*streak+.19*pit
				local rust=cloud*.44+.37*run+.2*g+seam*.23+.15*v
				local beam=style=='beam'
				r,b,c=20,24,29
				alpha=math.clamp(18+28*grain+21*g+95*seam+65*run,0,168)
				if rust>(beam and .51 or .39) then
					r,b,c=99,48,24
					alpha=math.clamp((rust-.29)*308+grain*37,15,192)
				elseif streak>.36 and grain>.1 then
					r,b,c,alpha=139,144,142,beam and 52 or 29
				end
			else
				local seam=math.max(0,.086-edge)*6
				if grit+seam>.53 then
					r,b,c,alpha=61,47,36,205
					if grit+seam>.69 or g>.95 then r,b,c,alpha=94,91,82,176 end
				elseif g>.988 then r,b,c,alpha=48,39,35,165 end
			end
			buffer.writeu8(data,i,r);buffer.writeu8(data,i+1,b);buffer.writeu8(data,i+2,c)
			buffer.writeu8(data,i+3,math.clamp(math.floor(alpha),0,255))
		end
		if y%40==39 then task.wait() end
	end
	if style=='wear' or style=='floor' then
		for _=1,(style=='floor' and 25 or 13) do
			local x,y=random:NextInteger(0,N-1),random:NextInteger(0,N-1)
			local slope=random:NextNumber(-.79,.79)
			for j=0,random:NextInteger(3,34) do
				local t=y+math.floor(j*slope)
				if t>=0 and t<N and x+j<N and random:NextNumber()>.24 then
					buffer.writeu32(data,(t*N+x+j)*4,style=='floor' and 0x43232121 or 0x78585751)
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
			local beam=not unit and beams[p.Name]
			local sides=ground and 'T' or beam or types[p.Name]
			if not sides or (not unit and p.Name=='Rib') then continue end
			local style=ground and 'floor' or beam and 'beam' or (unit and 'wear' or 'scale')
			local map=get(style,1+math.floor(math.abs(p.Position.X*4.13+p.Position.Z*3.8+p.Position.Y*9.2))%(ground and 6 or 2))
			for i=1,#sides do
				local decal=Instance.new('Decal')
				decal.Name='Patina'
				decal.Face=faces[sides:sub(i,i)]
				decal.ColorMapContent=map
				decal.Transparency=ground and .055 or (beam and .19 or .12)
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
