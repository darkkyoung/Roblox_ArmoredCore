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
-- Shared LUT supplied by Blender. Height gradients use OpenGL (+Y) tangent space.
local function finish(api,image,idx)
	local lut=decode(require(script:WaitForChild("Enamel"))[3])
	local w,h=512,256
	local function upload(pixels)
		local size=Vector2.new(w,h)
		local img=assert(api:CreateEditableImage({Size=size}),'D07 channel allocation')
		img:WritePixelsBuffer(Vector2.zero,size,pixels)
		return Content.fromObject(img)
	end
	local heights=buffer.create(w*h)
	local rough,metal=buffer.create(w*h*4),buffer.create(w*h*4)
	for i=0,w*h-1 do
		local at=3*buffer.readu8(idx,i)
		buffer.writeu32(rough,4*i,0xff000000+buffer.readu8(lut,at)*65793)
		buffer.writeu32(metal,4*i,0xff000000+buffer.readu8(lut,at+1)*65793)
		buffer.writeu8(heights,i,buffer.readu8(lut,at+2))
	end
	local maps={ColorMap=Content.fromObject(image)}
	maps.RoughnessMap=upload(rough)
	maps.MetalnessMap=upload(metal)
	local function normalLayer()
		local pixels=buffer.create(w*h*4)
		local read=buffer.readu8
		for y=0,h-1 do
			for x=0,w-1 do
				local i=y*w+x
				local dx=(x%128==0 or x%128==127) and 0 or read(heights,i-1)-read(heights,i+1)
				local dy=(y%128==0 or y%128==127) and 0 or read(heights,i+w)-read(heights,i-w)
				local k=127/math.sqrt(dx*dx+dy*dy+105*105)
				local r,g,b=math.round(128+k*dx),math.round(128+k*dy),math.round(128+k*105)
				buffer.writeu32(pixels,4*i,0xff000000+r+256*g+65536*b)
			end
		end
		maps.NormalMap=upload(pixels)
		local sa=assert(api:CreateSurfaceAppearanceAsync(maps))
		if sa.NormalMapContent.SourceType==Enum.ContentSourceType.None then
			sa:Destroy()
			error('missing normal layer')
		end
		return sa
	end
	local ok,result=pcall(normalLayer)
	if ok then return result,true end
	warn('D07 | retrying PBR without normal map',result)
	maps.NormalMap=nil
	return api:CreateSurfaceAppearanceAsync(maps),false
end
local function geometry(limb)
	local b=decode(require(script:WaitForChild(limb.Name)))
	local function vec(i)
		return V(buffer.readf32(b,i),buffer.readf32(b,i+4),buffer.readf32(b,i+8))
	end
	return b,vec(4),vec(16)
end
local function populate(mesh,b)
	local nv,nt=buffer.readu16(b,0),buffer.readu16(b,2)
	assert(buffer.len(b)==28+nv*6+nt*12)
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
end

-- A mutable EditableMesh reserves its full capacity regardless of the limb size.
-- Snapshot before creating the next limb. Never link the scratch object to a part.
local options={CollisionFidelity=Enum.CollisionFidelity.Box}
local function snapshot(api,mesh,b,counts)
	populate(mesh,b)
	local source=Content.fromObject(mesh)
	local ok,part=pcall(function()
		local result,content=api:CreateDataModelContentAsync(source)
		assert(result==Enum.CreateContentResult.Success and content,tostring(result))
		return api:CreateMeshPartAsync(content,options)
	end)
	if ok and part then
		counts.static+=1
		return part
	end
	-- Older Studio clients can keep a compact, topology-locked copy instead.
	if counts.fixed==0 then warn('D07 | static conversion unavailable, trying fixed size',part) end
	local fixed=assert(api:CreateEditableMeshAsync(source,{FixedSize=true}),'fixed-size copy failed')
	if not fixed.FixedSize then fixed:Destroy();error('unbounded copy rejected') end
	local made,copy=pcall(function()
		return api:CreateMeshPartAsync(Content.fromObject(fixed),options)
	end)
	if not made or not copy then fixed:Destroy();error(tostring(copy)) end
	counts.fixed+=1
	return copy
end
local function segment(api,b,counts)
	local mesh=assert(api:CreateEditableMesh(),'scratch mesh allocation failed')
	local ok,part=pcall(snapshot,api,mesh,b,counts)
	mesh:Destroy()
	if not ok then error(part,0) end
	return part
end
local function align(part,limb,offset,size)
	part.Name='D07_'..limb.Name
	part.CastShadow=true;part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false
	part.Color=Color3.fromRGB(255,255,255)
	part.Size=size
	part.CFrame=CFrame.new(limb:WaitForChild('Joint').Position+offset)
end

local function pbrReady(sa)
	return sa and sa.ColorMapContent.SourceType~=Enum.ContentSourceType.None
		and sa.MetalnessMapContent.SourceType~=Enum.ContentSourceType.None
		and sa.RoughnessMapContent.SourceType~=Enum.ContentSourceType.None
end

local function coat(api,staged,image,idx)
	local surface,normal=finish(api,image,idx)
	assert(pbrReady(surface),'incomplete PBR channels')
	for _,part in staged do
		local copy=surface:Clone()
		copy.Parent=part
		assert(pbrReady(copy),'PBR clone lost a map')
		if normal then assert(copy.NormalMapContent.SourceType~=Enum.ContentSourceType.None,'normal clone') end
	end
	surface:Destroy()
	return normal
end

-- Optional static asset path: D07_Studio.gltf imported as separate MeshParts.
-- The file has identity node rotations, so applying the rig transform exactly once is sufficient.
local function imported(template,limbs,staged)
	local normal=true
	for _,limb in limbs do
		local key='D07_'..limb.Name
		local source=assert(template:FindFirstChild(key,true),'missing '..key)
		assert(source:IsA('MeshPart') and pbrReady(source:FindFirstChildOfClass('SurfaceAppearance')),key..' needs PBR')
		local part=source:Clone()
		local sa=part:FindFirstChildOfClass('SurfaceAppearance')
		normal=normal and sa.NormalMapContent.SourceType~=Enum.ContentSourceType.None
		staged[limb]=part
		local _,offset,size=geometry(limb)
		align(part,limb,offset,size)
	end
	return normal
end

local function discard(staged)
	for _,part in staged do part:Destroy() end
	table.clear(staged)
end
local function prepare(model,staged)
	local limbs=model:GetChildren()
	assert(#limbs==14,'incomplete D07 skeleton')
	local rs=game:GetService('ReplicatedStorage')
	local template=rs:FindFirstChild('D07_Studio') or workspace:FindFirstChild('D07_Studio')
	if template then
		if template.Parent==workspace then template.Parent=rs end
		local ok,detail=pcall(imported,template,limbs,staged)
		if ok then
			print('MECHFIGHT 0.3.2 | D07 imported 14/14 | PBR Normal='..tostring(detail))
			return detail and 'MESH + PBR + N' or 'MESH + PBR'
		end
		discard(staged)
		warn('D07 | template not usable, loading embedded model',detail)
	end
	local api=game:GetService('AssetService')
	local counts={static=0,fixed=0}
	for _,limb in limbs do
		local b,offset,size=geometry(limb)
		local ok,part=pcall(segment,api,b,counts)
		if not ok then error(limb.Name..' | '..tostring(part),0) end
		staged[limb]=part
		align(part,limb,offset,size)
	end
	local image,idx=enamel(api)
	for _,part in staged do part.TextureContent=Content.fromObject(image) end
	local painted,reason=pcall(coat,api,staged,image,idx)
	if not painted then
		warn('MECHFIGHT 0.3.2 | D07 color only',reason)
		for _,part in staged do
			local sa=part:FindFirstChildOfClass('SurfaceAppearance')
			if sa then sa:Destroy() end
		end
	end
	print(('MECHFIGHT 0.3.2 | D07 static=%d fixed=%d PBR=%s Normal=%s'):format(counts.static,counts.fixed,tostring(painted),tostring(painted and reason)))
	return painted and (reason and 'MESH + PBR + N' or 'MESH + PBR') or 'MESH'
end

function Brawler.install(model)
	local staged={}
	local ok,style=pcall(prepare,model,staged)
	if not ok then
		discard(staged)
		warn('MECHFIGHT 0.3.2 | D07 BASIC',style)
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
