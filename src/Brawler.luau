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
-- Allocate a complete set first. A failed attempt cannot consume the next tier's budget.
local function reserve(api)
	for _,tier in {{1024,4},{512,4},{512,3},{512,1}} do
		local w,n=tier[1],tier[2]
		local size=Vector2.new(w,w/2)
		local images={}
		local ok=pcall(function()
			for i=1,n do
				images[i]=assert(api:CreateEditableImage({Size=size}),'image allocation')
			end
		end)
		if ok then return images,w end
		for _,image in images do image:Destroy() end
	end
	error('no D07 texture budget')
end

local sourceIds,sourceColors
local function bake(images,w)
	local info=require(script:WaitForChild('Enamel'))
	local colors,lut=decode(info[1]),decode(info[2])
	local h,tile=w/2,w/4
	local step=1024/w
	local size=Vector2.new(w,h)
	local pixels=buffer.create(w*h*4)
	local heights=buffer.create(w*h)
	local ids=buffer.create(w*h)
	for row=0,3 do
		local strip=decode(require(script:WaitForChild('Strip'..(row+1))))
		assert(buffer.len(strip)==131072)
		if step==1 then
			buffer.copy(ids,131072*row,strip)
		else
			for y=0,63 do
				for x=0,511 do
					buffer.writeu8(ids,(64*row+y)*512+x,buffer.readu8(strip,2048*y+2*x))
				end
			end
		end
	end
	for i=0,w*h-1 do
		local offset=3*buffer.readu8(ids,i)
		buffer.copy(pixels,4*i,colors,offset,3)
		buffer.writeu8(pixels,4*i+3,255)
		buffer.writeu8(heights,i,buffer.readu8(lut,offset+2))
	end
	images[1]:WritePixelsBuffer(Vector2.zero,size,pixels)
    sourceIds,sourceColors=ids,colors
	if #images==1 then return end
	for channel=2,3 do
		for i=0,w*h-1 do
			local j=3*buffer.readu8(ids,i)+channel-2
			buffer.writeu32(pixels,i*4,0xff000000+buffer.readu8(lut,j)*65793)
		end
		images[channel]:WritePixelsBuffer(Vector2.zero,size,pixels)
	end
	if not images[4] then return end
	-- +Y tangent-space relief. Keep all finite differences inside a material island.
	local read=buffer.readu8
	for y=0,h-1 do
		for x=0,w-1 do
			local i=y*w+x
			local dx=(x%tile==0 or x%tile==tile-1) and 0 or read(heights,i-1)-read(heights,i+1)
			local dy=(y%tile==0 or y%tile==tile-1) and 0 or read(heights,i+w)-read(heights,i-w)
			local k=127/math.sqrt(dx*dx+dy*dy+105*105)
			local r,g,b=math.round(128+k*dx),math.round(128+k*dy),math.round(128+k*105)
			buffer.writeu32(pixels,4*i,0xff000000+r+256*g+65536*b)
		end
	end
	images[4]:WritePixelsBuffer(Vector2.zero,size,pixels)
end
local imperial={Hull=true,Head=true,ArmL=true,ArmR=true,ShinL=true,ShinR=true}
local function keyFor(name,a)
    if not a then return name end
    if a.variant and imperial[name] then return a.variant..'_'..name end
    if name=='Drive' or name=='Ram' then return a.mid==1 and name or 'M0'..a.mid..'_'..name end
    if name=='Gun' or name=='Rotor' then return a.rid==1 and name or 'R0'..a.rid..'_'..name end
    return a.frame.code=='D07' and name or a.frame.code..'_'..name
end
local function geometry(limb,a)
    local b=decode(require(script:WaitForChild(keyFor(limb.Name,a))))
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

local function coat(api,staged,images,normal)
	local maps={
		ColorMap=Content.fromObject(images[1]),
		RoughnessMap=Content.fromObject(images[2]),
		MetalnessMap=Content.fromObject(images[3]),
		NormalMap=normal and Content.fromObject(images[4]) or nil,
	}
	local surface=assert(api:CreateSurfaceAppearanceAsync(maps))
	local ok,err=pcall(function()
		assert(pbrReady(surface),'incomplete PBR channels')
		for _,part in staged do
			local copy=surface:Clone()
			copy.Parent=part
			assert(pbrReady(copy),'PBR clone lost a map')
			if normal then assert(copy.NormalMapContent.SourceType~=Enum.ContentSourceType.None,'normal clone') end
		end
	end)
	surface:Destroy()
	if not ok then error(err,0) end
end

local atlas
local function skin(api,staged)
    if atlas then
        for _,part in staged do
            part.TextureContent=atlas.color
            if atlas.sa then atlas.sa:Clone().Parent=part end
        end
        return atlas.sa~=nil,atlas.normal,atlas.w
    end
	local images,w=reserve(api)
	local ok,reason=pcall(bake,images,w)
	if not ok then
		for _,im in images do im:Destroy() end
		error(reason,0)
	end
	for _,part in staged do part.TextureContent=Content.fromObject(images[1]) end
	for n=#images,3,-1 do
		local coated,err=pcall(coat,api,staged,images,n==4)
		if coated then
            local _,sample=next(staged)
            atlas={color=sample.TextureContent,sa=sample:FindFirstChildOfClass('SurfaceAppearance'):Clone(),normal=n==4,w=w}
            return true,n==4,w
        end
		warn('D07 | material layer unavailable',n,err)
		for _,part in staged do
			local sa=part:FindFirstChildOfClass('SurfaceAppearance')
			if sa then sa:Destroy() end
		end
		images[n]:Destroy()
	end
	if images[2] then images[2]:Destroy() end
	atlas={color=Content.fromObject(images[1]),w=w,normal=false}
    return false,false,w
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
local library={}
-- Keep one private color image per combatant. Display rigs and props use the original.
local palettes={}
local function tint(api,staged,paint,accent,id)
    local custom=palettes[id]
    local w=atlas.w
    if not custom then
        local img=assert(api:CreateEditableImage({Size=Vector2.new(w,w/2)}),'paint budget')
        custom={img=img,content=Content.fromObject(img)}
        palettes[id]=custom
    end
    if custom.main~=paint or custom.trim~=accent then
        local lut=buffer.create(256*4)
        for code=0,255 do
            local slot=math.floor(code/32)
            local shade=code%32
            local tintColor
            if (slot==0 or slot==7) and shade<24 then tintColor=paint end
            if (slot==4 and shade<24) or code==30 then tintColor=accent end
            local k=(slot==7 and .68 or 1)*(1+.026*(shade-13))
            if code==30 then k=.84 end
            for ch=0,2 do
                local value=buffer.readu8(sourceColors,code*3+ch)
                if tintColor then
                    value=math.clamp(math.round(k*tonumber(tintColor:sub(ch*2+1,ch*2+2),16)),0,255)
                end
                buffer.writeu8(lut,4*code+ch,value)
            end
            buffer.writeu8(lut,4*code+3,255)
        end
        local pixels=buffer.create(w*w*2)
        for i=0,w*w/2-1 do
            buffer.writeu32(pixels,4*i,buffer.readu32(lut,buffer.readu8(sourceIds,i)*4))
        end
        custom.img:WritePixelsBuffer(Vector2.zero,Vector2.new(w,w/2),pixels)
        custom.main,custom.trim=paint,accent
    end
    if atlas.sa and not custom.sa then
        local maps={ColorMap=custom.content,MetalnessMap=atlas.sa.MetalnessMapContent,
            RoughnessMap=atlas.sa.RoughnessMapContent}
        if atlas.normal then maps.NormalMap=atlas.sa.NormalMapContent end
        custom.sa=assert(api:CreateSurfaceAppearanceAsync(maps))
    end
    for _,part in staged do
        local sa=part:FindFirstChildOfClass('SurfaceAppearance')
        if sa then sa:Destroy() end
        part.TextureContent=custom.content
        if custom.sa then custom.sa:Clone().Parent=part end
    end
end
-- Never allocate or yield in an enemy spawn / loot callback. All fitting
-- templates are prepared under the load curtain, then cloned by reference.
local fittings={}
local function prefab(key)
    local api=game:GetService('AssetService')
    local b,offset,size=geometry({Name=key})
    local part=segment(api,b,{static=0,fixed=0})
    part.Size=size;part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false
    part.Color=Color3.fromRGB(255,255,255);part.Name=key
    skin(api,{part})
    if (key=='Marine' or key=='Greave') and palettes.Varken then
        tint(api,{part},'9D2630','DDCC9D','Varken')
    end
    return {part,offset}
end
function Brawler.preload(keys)
    if not atlas then return end
    for _,key in keys do
        if not fittings[key] then
            local ok,result=pcall(prefab,key)
            if ok then fittings[key]=result else warn('Fitting fallback',key,result) end
        end
    end
end
function Brawler.detail(key,parent,cf)
    local entry=fittings[key]
    if not entry then return nil end
    local part=entry[1]:Clone()
    part.CFrame=cf*CFrame.new(entry[2]);part.Parent=parent
    return part,entry[2]
end
function Brawler.fittings(dock)
    if not atlas then return end
    for _,socket in dock:WaitForChild('Sockets'):GetChildren() do
        local key=socket.Name
        if not fittings[key] then Brawler.preload({key}) end
        if Brawler.detail(key,socket,socket:WaitForChild('Origin').CFrame) then
            for _,old in socket:GetChildren() do if old.Name=='Proxy' then old:Destroy() end end
        end
    end
end
local function prepare(model,staged,a,paint,accent)
	local limbs=model:GetChildren()
	assert(#limbs==14,'incomplete D07 skeleton')
	local rs=game:GetService('ReplicatedStorage')
	local template=rs:FindFirstChild('D07_Studio') or workspace:FindFirstChild('D07_Studio')
	if template and not a then
		if template.Parent==workspace then template.Parent=rs end
		local ok,detail=pcall(imported,template,limbs,staged)
		if ok then
			print('MECHFIGHT 0.9 | D07 imported 14/14 | PBR Normal='..tostring(detail))
			return detail and 'MESH + PBR + N' or 'MESH + PBR'
		end
		discard(staged)
		warn('D07 | template not usable, loading embedded model',detail)
	end
	local api=game:GetService('AssetService')
	local counts={static=0,fixed=0}
	for _,limb in limbs do
		local key=keyFor(limb.Name,a)
        -- A cached static part also owns its registration and bounds.
        -- Refit, rematch and display copies never decode that mesh again.
        local entry=library[key]
        local ok,part,offset,size
        if entry then
            ok,part,offset,size=true,entry.part:Clone(),entry.offset,entry.size
        else
            local b
            b,offset,size=geometry(limb,a)
            ok,part=pcall(segment,api,b,counts)
            if ok and counts.fixed==0 then
                library[key]={part=part:Clone(),offset=offset,size=size}
            end
        end
		if not ok then error(limb.Name..' | '..tostring(part),0) end
		staged[limb]=part
		align(part,limb,offset,size)
        if a then part.Name=key end
    end
    local painted,normal,w=skin(api,staged)
    if paint and (paint~='B84B16' or accent~='C9BD99') then tint(api,staged,paint,accent,a.variant and 'Varken' or a.id) end
	print(('MECHFIGHT 0.9 | %s static=%d fixed=%d PBR=%s Normal=%s Atlas=%dx%d'):format(a and a.frame.code or "D07",counts.static,counts.fixed,tostring(painted),tostring(normal),w,w/2))
	return painted and (normal and 'MESH + PBR + N' or 'MESH + PBR') or 'MESH'
end

-- A pristine local template avoids double posing the sensors after a rematch.
function Brawler.proxy(model,a)
    for _,limb in model:GetChildren() do
        local key=keyFor(limb.Name,a)
        if key==limb.Name then continue end
        local pos=limb:WaitForChild('Joint').Position
        local data=require(script:WaitForChild('Shell_'..key))
        for _,p in limb:GetChildren() do if p.Name~='Joint' then p:Destroy() end end
        for _,r in data do
            local p=Instance.new('Part')
            p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
            p.Size=V(r[5],r[6],r[7])
            p.Color=Color3.fromHex(r[1])
            p.Material=r[18]==1 and Enum.Material.Neon or Enum.Material.Metal
            if r[17]==1 then p.Shape=Enum.PartType.Cylinder end
            p.CFrame=CFrame.new(pos+V(r[2],r[3],r[4]))*CFrame.new(0,0,0,table.unpack(r,8,16))
            p.Parent=limb
        end
    end
end
function Brawler.install(model,a,paint,accent)
	local staged={}
	local ok,style=pcall(prepare,model,staged,a,paint,accent)
	if not ok then
		discard(staged)
		warn('MECHFIGHT 0.9 | BASIC',style)
        if a then
            local proxy=table.clone(a)
            proxy.variant=nil
            Brawler.proxy(model,proxy)
        end
        if paint then
            for _,limb in model:GetChildren() do
                for _,p in limb:GetChildren() do
                    if p.Color==Color3.fromHex('B84B16') or p.Color==Color3.fromHex('863315') then
                        p.Color=Color3.fromHex(paint)
                    elseif p.Color==Color3.fromHex('C9BD99') then p.Color=Color3.fromHex(accent) end
                end
            end
        end
		return false
	end
	for limb,part in staged do
		for _,old in limb:GetChildren() do
			if old.Name~='Joint' and (old.Name~='Sensor' or (a and (a.variant or (a.frame.code~='D07' and limb.Name=='Hull')))) then old:Destroy() end
		end
		part.Parent=limb
	end
	return style
end
Brawler.unpackField=decode;Brawler.fieldSegment=segment;Brawler.coatField=coat
return Brawler
