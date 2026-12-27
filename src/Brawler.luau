-- The exact Blender vertices, triangle indices and UVs live in child modules.
-- Keep the Studio-native rig intact until the complete skin is available.
local Brawler={}
local V=Vector3.new
local chars="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local lookup={}
for i=1,#chars do lookup[chars:byte(i)]=i-1 end
local function decode(s)
	local n=math.floor((#s-#(s:match('=+$') or ''))*.75)
	local b=buffer.create(n)
	local j=0
	for i=1,#s,4 do
		local a,d,e,f=s:byte(i,i+3)
		local v=lookup[a]*262144+lookup[d]*4096+(lookup[e] or 0)*64+(lookup[f] or 0)
		buffer.writeu8(b,j,bit32.rshift(v,16))
		if j+1<n then buffer.writeu8(b,j+1,bit32.band(bit32.rshift(v,8),255)) end
		if j+2<n then buffer.writeu8(b,j+2,bit32.band(v,255)) end
		j+=3
	end
	return b
end
local function enamel(api)
	local data=require(script:WaitForChild("Enamel"))
	local colors,idx=decode(data[1]),decode(data[2])
	local size=Vector2.new(512,256)
	local pixels=buffer.create(512*256*4)
	for i=0,512*256-1 do
		buffer.copy(pixels,4*i,colors,buffer.readu8(idx,i)*3,3)
		buffer.writeu8(pixels,4*i+3,255)
	end
	local image=assert(api:CreateEditableImage({Size=size}),'D07 atlas allocation')
	image:WritePixelsBuffer(Vector2.zero,size,pixels)
	return image,idx
end
-- Same palette as the packed GLB. Keep the color atlas if PBR isn't available.
local function finish(api,image,idx)
	local function channel(values,chip)
		local pixels=buffer.create(512*256*4)
		for i=0,512*256-1 do
			local code=buffer.readu8(idx,i)
			local value=code%16==15 and chip or values[1+math.floor(code/16)]
			buffer.writeu32(pixels,4*i,0xff000000+math.round(value*255)*65793)
		end
		local size=Vector2.new(512,256)
		local img=assert(api:CreateEditableImage({Size=size}))
		img:WritePixelsBuffer(Vector2.zero,size,pixels)
		return Content.fromObject(img)
	end
	return api:CreateSurfaceAppearanceAsync({
		ColorMap=Content.fromObject(image),
		RoughnessMap=channel({.43,.55,.48,.27,.52,.77,.36,.58},.36),
		MetalnessMap=channel({.24,.66,.82,.94,.18,.02,.05,.52},.88)
	})
end
local function segment(api,limb,image)
	local b=decode(require(script:WaitForChild(limb.Name)))
	local nv,nt=buffer.readu16(b,0),buffer.readu16(b,2)
	assert(buffer.len(b)==28+nv*6+nt*12)
	local function vec(i)
		return V(buffer.readf32(b,i),buffer.readf32(b,i+4),buffer.readf32(b,i+8))
	end
	local mesh=assert(api:CreateEditableMesh(),'D07 mesh allocation')
	local ids,uvs={},{}
	local i=28
	for v=0,nv-1 do
		ids[v]=mesh:AddVertex(V(buffer.readi16(b,i)/4096,buffer.readi16(b,i+2)/4096,buffer.readi16(b,i+4)/4096))
		i+=6
	end
	for _=1,nt do
		local face=mesh:AddTriangle(ids[buffer.readu16(b,i)],ids[buffer.readu16(b,i+4)],ids[buffer.readu16(b,i+8)])
		local corners={}
		for k=1,3 do
			local key=buffer.readu16(b,i+2)
			if not uvs[key] then
				uvs[key]=mesh:AddUV(Vector2.new(buffer.readu8(b,i+2)/255,buffer.readu8(b,i+3)/255))
			end
			corners[k]=uvs[key]
			i+=4
		end
		mesh:SetFaceUVs(face,corners)
		local normal=mesh:AddNormal()
		mesh:SetFaceNormals(face,{normal,normal,normal})
	end
	mesh:RemoveUnused()
	local part=api:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
	part.Name='D07_'..limb.Name
	part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false
	part.Color=Color3.fromRGB(255,255,255)
	part.TextureContent=Content.fromObject(image)
	part.Size=vec(16)
	part.CFrame=CFrame.new(limb:WaitForChild('Joint').Position+vec(4))
	return part
end
function Brawler.install(model)
	local api=game:GetService('AssetService')
	local staged={}
	local style='MESH'
	local ok,err=pcall(function()
		local image,idx=enamel(api)
		for _,limb in model:GetChildren() do
			staged[limb]=segment(api,limb,image)
		end
		local painted,appearance=pcall(finish,api,image,idx)
		if painted and appearance then
			for _,part in staged do appearance:Clone().Parent=part end
			style='MESH + PBR'
		end
	end)
	if not ok then
		for _,part in staged do part:Destroy() end
		warn('MECHFIGHT | D07 native shell active',err)
		return false
	end
	for limb,part in staged do
		for _,old in limb:GetChildren() do
			if old.Name~='Joint' and old.Name~='Sensor' then old:Destroy() end
		end
		part.Parent=limb
	end
	return style
end
return Brawler
