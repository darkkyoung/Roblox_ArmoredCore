-- Client-only scenery. Authoritative shape and life of a crate always come from Arena.
local R=game:GetService('ReplicatedStorage')
local Lighting=game:GetService('Lighting')
local Mesh=require(R:WaitForChild('Brawler'))
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local View={}
local api=game:GetService('AssetService')
local cache,images,template={},nil,nil
local env,parked,model,current,crates={},{},nil,nil,{}
local white=rgb(255,255,255)
local palette={Box=rgb(255,175,28),Ground1=rgb(65,75,86),Ground2=rgb(68,87,97),Ground3=rgb(183,116,67),
    Ground4=rgb(202,220,229),Ice=rgb(151,188,206),Outcrop=rgb(134,78,45),Stack=rgb(166,57,38),StackB=rgb(44,101,112),
    Furnace=rgb(164,68,24),Gantry=rgb(184,88,22),Drill=rgb(205,110,26),Radar=rgb(198,224,237),Truss=rgb(184,72,25)}
local function atlas()
    local d=require(R:WaitForChild('ArenaAtlas'))
    local n=d[1]
    local function read(list)
        local s={}
        for _,key in list do s[#s+1]=require(R:WaitForChild(key)) end
        return Mesh.unpackField(table.concat(s))
    end
    local lut,ix,norm=Mesh.unpackField(d[2]),read(d[3]),read(d[4])
    local set={}
    local ok,err=pcall(function()
        local size=Vector2.new(n,n)
        local pixels=buffer.create(n*n*4)
        for channel=1,4 do
            local img=assert(api:CreateEditableImage({Size=size}))
            set[channel]=img
            for k=0,n*n-1 do
                local q=buffer.readu8(ix,k)*5
                local dest=k*4
                if channel==1 then
                    buffer.copy(pixels,dest,lut,q,3)
                elseif channel==4 then
                    local x,y=buffer.readu8(norm,2*k),buffer.readu8(norm,2*k+1)
                    local z=math.sqrt(math.max(0,16256.25-(x-127.5)^2-(y-127.5)^2))
                    buffer.writeu8(pixels,dest,x);buffer.writeu8(pixels,dest+1,y)
                    buffer.writeu8(pixels,dest+2,math.floor(127.5+z))
                else
                    buffer.fill(pixels,dest,buffer.readu8(lut,q+channel+1),3)
                end
                buffer.writeu8(pixels,dest+3,255)
            end
            img:WritePixelsBuffer(Vector2.zero,size,pixels)
            if task then task.wait() end
        end
        local dummy=Instance.new('MeshPart')
        Mesh.coatField(api,{dummy},set,true)
        template=dummy:FindFirstChildOfClass('SurfaceAppearance'):Clone()
        dummy:Destroy()
    end)
    if ok then images=set else for _,v in set do v:Destroy() end;warn('MECHFIGHT | Field materials unavailable',err) end
end
local function prep(key)
    if cache[key]~=nil then return end
    local ok,p=pcall(function()
        local data=Mesh.unpackField(require(R:WaitForChild('Field_'..key)))
        local obj=Mesh.fieldSegment(api,data,{static=0,fixed=0})
        if template then template:Clone().Parent=obj end
        obj.Color=template and white or palette[key] or rgb(85,97,106)
        return obj
    end)
    if ok then cache[key]=p else cache[key]=false;warn('MECHFIGHT | Proxy',key,p) end
end
local function put(parent,key,size,cf,color,neon)
    local part=cache[key] and cache[key]:Clone() or Instance.new('Part')
    part.Name=key;part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false
    part.Size=size;part.CFrame=cf
    if not cache[key] then
        part.Color=color or palette[key] or rgb(73,85,96)
        part.Material=neon and Enum.Material.Neon or key=='Snow' and Enum.Material.Snow or key=='Sand' and Enum.Material.Sand or Enum.Material.Metal
    end
    part.Parent=parent
    return part
end
local function lamp(part,color,power,range)
    local l=Instance.new('PointLight');l.Color=color;l.Range=range;l.Brightness=power;l.Parent=part
end
local function decorate(p)
    local k,x,y,z,w,h,d,r=table.unpack(p)
    local cf=C(x,y,z)*A(0,r,0)
    if k=='Ring' and not cache[k] then return end
    put(model,k,V(w,h,d),cf)
    if k=='Furnace' then
        local lip=put(model,'Smelter',V(19,6.3,.33),cf*C(0,-5.6,d*.51),rgb(255,121,23),true)
        lamp(lip,rgb(255,109,34),3.4,38)
        for i=-5,5 do put(model,'Grate',V(.55,7,.8),lip.CFrame*C(1.62*i,1,.35),rgb(66,39,28)) end
    elseif k=='Truss' or k=='Gantry' then
        for j=-1,1 do
            local bulb=put(model,'Flood',V(9,.45,2.5),cf*C(j*w*.3,(k=='Truss' and -.53 or .22)*h,0),rgb(255,231,190),true)
            lamp(bulb,rgb(255,224,182),1.65,49)
        end
    end
end
local function fallbackFloor(a)
    local m=a.map;local tint=palette[m.floor[1]]
    local key=m.id==4 and 'Snow' or m.id==3 and 'Sand' or 'Steel'
    for j=1,#m.rows-1 do
        local z=-m.depth+(j-.5)*m.step
        local l,r=a:edges(z)
        local w=(r-l)/m.cols
        local row=m.rows[j];local other=m.rows[j+1]
        local shift=math.max(math.abs(row[1]-other[1]),math.abs(row[2]-other[2]))
        for i=1,m.cols do
            local x=l+w*(i-.5)
            local normal=V(a:height(x-2,z)-a:height(x+2,z),4,a:height(x,z-2)-a:height(x,z+2)).Unit
            local right=normal:Cross(V(0,0,1)).Unit
            local cf=CFrame.fromMatrix(V(x,a:height(x,z)-.43,z),right,normal)
            put(model,key,V(w+shift*.66+1.3,.8,m.step+2),cf,tint)
        end
    end
end
function View.close()
    if model then model:Destroy();model=nil end
    current=nil;crates={}
    for p,parent in parked do p.Parent=parent end
    table.clear(parked)
    for k,v in env do Lighting[k]=v end
    table.clear(env)
end
local function resetCrates(a)
    for _,b in a.boxes do
        local p=put(model,b.key,V(b.w*2,b.hi-b.lo,b.d*2),C(b.x,(b.hi+b.lo)/2,b.z))
        if b.slot then
            crates[b.slot]={box=b,part=p,life=b.hp}
            for _,side in {-1,1} do
                put(p,'Fuse',V(b.w*.95,.38,.26),C(b.x,b.hi-1.5,b.z+side*(b.d+.07)),rgb(255,201,46),true)
                put(p,'Fuse',V(.26,.38,b.d*.95),C(b.x+side*(b.w+.07),b.hi-1.5,b.z),rgb(255,201,46),true)
            end
        end
    end
end
function View.load(scene,a)
    if not a then return end
    View.close()
    local m=a.map
    if not images then local ok,err=pcall(atlas);if not ok then warn(err) end end
    prep(m.floor[1])
    for _,b in m.boxes do prep(b.key) end
    for _,p in m.props do prep(p[1]) end
    for _,p in scene:GetChildren() do
        if p:IsA('Model') and p.Name~='Foundry07' and p.Name~='Breaker12' then
            parked[p]=scene;p.Parent=nil
        end
    end
    model=Instance.new('Model');model.Name=m.name;current=m.id
    for _,k in {'ClockTime','Ambient','OutdoorAmbient','Brightness','ExposureCompensation','FogColor','FogStart','FogEnd'} do env[k]=Lighting[k] end
    local theme=({
        {15.7,rgb(62,60,62),rgb(121,133,148),2.5,-.18,rgb(116,102,87)},
        {19.1,rgb(83,91,110),rgb(119,138,159),2.7,.08,rgb(27,42,69)},
        {16.2,rgb(104,79,67),rgb(157,133,105),2.85,-.24,rgb(224,159,110)},
        {10.3,rgb(87,103,126),rgb(145,164,193),2.5,-.48,rgb(187,210,232)}
    })[current]
    Lighting.ClockTime=theme[1];Lighting.Ambient=theme[2];Lighting.OutdoorAmbient=theme[3]
    Lighting.Brightness=theme[4];Lighting.ExposureCompensation=theme[5]
    Lighting.FogStart=154;Lighting.FogEnd=305;Lighting.FogColor=theme[6]
    if cache[m.floor[1]] then decorate(m.floor) else fallbackFloor(a) end
    for _,p in m.props do decorate(p) end
    resetCrates(a)
    if current>=3 then
        put(model,current==3 and 'Sand' or 'Snow',V(670,6,670),C(0,-3.85,0),palette[m.floor[1]])
    end
    -- Recessed edge beacons mark the limit where low snow or the wharf opens out.
    for j=1,#m.rows do
        local z=-m.depth+(j-1)*m.step
        for _,s in {-1,1} do
            local x=m.rows[j][s==-1 and 1 or 2]
            local y=a:height(x,z)
            put(model,'Post',V(1.35,5,1.35),C(x,y+1.96,z),rgb(46,55,63))
            put(model,'Edge',V(1.43,.53,1.43),C(x,y+4.3,z),current==4 and rgb(255,117,20) or rgb(255,188,46),true)
        end
    end
    model.Parent=workspace
    print('MECHFIGHT 0.9 |',m.name,'PBR',template~=nil,'floor mesh',not not cache[m.floor[1]])
end
function View.sync(a,fx)
    if not a or a.map.id~=current then return end
    for i,r in crates do
        local life=a.damage[i]
        if life==r.life then continue end
        local b=r.box
        if life==0 then
            r.part.Parent=nil
            fx(V(b.x,b.lo+4.6,b.z),true)
        else
            r.part.Parent=model
            r.part.Color=life==b.hp and (template and white or palette.Box) or life<=b.hp*.5 and rgb(150,83,54) or rgb(217,171,121)
            for _,item in r.part:GetChildren() do
                if item.Name=='Fuse' then item.Color=life==b.hp and rgb(255,201,46) or rgb(255,58,22) end
            end
            if life<r.life then fx(V(b.x,b.hi,b.z),false) end
        end
        r.life=life
    end
end
return View
