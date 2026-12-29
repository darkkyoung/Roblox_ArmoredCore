-- CPU-only allocation and material checks. The baseline is allowed 8 live
-- flexible meshes, the patch just one. No GPU, no increasing the cap on failure.
local script={WaitForChild=function(_,n)return n end}
local triangles,objects,active,peak,baked,locked,discarded=0,0,0,0,0,0,0
local images={}
local Content={fromObject=function(o)return o end}
local function warn(...)print(...)end
local api={}
services.AssetService=api
local function surface(color,rough,metal,normal)
 local a={NormalMapContent=normal or {SourceType="None"},ColorMapContent=color,RoughnessMapContent=rough,MetalnessMapContent=metal}
 function a:Clone() return surface(color,rough,metal,normal) end
 function a:Destroy()if self.Parent then self.Parent.material=nil end end
 function a:IsA(name)return name=='SurfaceAppearance' end
 return setmetatable(a,{__newindex=function(t,k,v)
  if k=='Parent' then v.material=t end
  rawset(t,k,v)
 end})
end
local function part(material)
 local p={material=material}
 function p:IsA(name)return name=='MeshPart' end
 function p:Clone()
  local copy=part(self.material and self.material:Clone())
  for _,key in {'Name','Anchored','CanQuery','CanCollide','CanTouch','Size','CFrame','Color','Material','Transparency','CastShadow'} do
   copy[key]=self[key]
  end
  return copy
 end
 function p:Destroy()discarded+=1 end
 function p:GetChildren()return {self.material}end
 function p:FindFirstChildOfClass(name)assert(name=='SurfaceAppearance');return self.material end
 return setmetatable(p,{__newindex=function(t,k,v)
  if k=='Parent' then table.insert(v.raw,t) end
  rawset(t,k,v)
 end})
end
function workspace:FindFirstChild()return nil end
function services.ReplicatedStorage:FindFirstChild(name)
 assert(name=='D07_Studio')
 if mode~='import' and mode~='invalid' then return nil end
 return {FindFirstChild=function(_,key,recursive)
  assert(recursive and key:sub(1,4)=='D07_')
  if mode=='invalid' and key=='D07_Gun' then return nil end
  local map={SourceType='Uri'}
  return part(surface(map,map,map))
 end}
end
local shadowMask
local live=0
local freed=0
function api:CreateEditableImage(opts)
 if opts.Size and opts.Size.X==64 then
  return {WritePixelsBuffer=function(_,_,_,data)
   assert(buffer.len(data)==16384 and buffer.readu8(data,3)==0 and buffer.readu8(data,4*(32*64+32)+3)==191)
   shadowMask=true
  end}
 end
 local width=opts.Size.X
 assert(width==1024 or width==512)
 if mode=='budget' and live==3 or mode=='low' and width==1024 and live==2 or mode=='color' and live==1 then return nil end
 live+=1
 local image={SourceType='Object',width=width}
 function image:Destroy()
  assert(not self.dead)
  self.dead=true;live-=1;freed+=1
 end
 function image:WritePixelsBuffer(start,size,data)
  assert(buffer.len(data)==width*width*2 and size.X==width and size.Y==width/2)
  assert(buffer.readu8(data,3)==255)
  self.data=buffer.create(buffer.len(data))
  buffer.copy(self.data,0,data)
  table.insert(images,self)
 end
 return image
end
function api:CreateSurfaceAppearanceAsync(maps)
 assert((maps.ColorMap==images[1] or maps.ColorMap==images[5] or maps.ColorMap==images[6]) and maps.MetalnessMap==images[3] and maps.RoughnessMap==images[2])
 if maps.NormalMap then
  assert(maps.NormalMap==images[4])
  if mode=='normal' then error('normal unavailable') end
 end
 if mode=='paint' then error('PBR unavailable') end
 return surface(maps.ColorMap,maps.RoughnessMap,maps.MetalnessMap,maps.NormalMap)
end
function api:CreateEditableMesh()
 objects+=1
 if active>=(mode=='legacy' and 8 or 1) or mode=='basic' and objects==5 then return nil end
 active+=1;peak=math.max(peak,active)
 local vertices,face,uv={},0,0
 local mesh={}
 function mesh:Destroy()assert(not self.dead);active-=1;self.dead=true end
 function mesh:AddVertex(v)table.insert(vertices,v);return #vertices end
 function mesh:AddTriangle(a,b,c)
  assert(vertices[a] and vertices[b] and vertices[c])
  assert((vertices[b]-vertices[a]):Cross(vertices[c]-vertices[a]).Magnitude>.000001)
  triangles+=1;face+=1;return face
 end
 function mesh:AddUV()uv+=1;return uv end
 function mesh:SetFaceUVs(f,ids)assert(f==face and #ids==3 and ids[1]<=uv)end
 function mesh:AddNormal()return face end
 function mesh:SetFaceNormals(f,ids)assert(f==face and ids[1]==face)end
 mesh.RemoveUnused=noop
 return mesh
end
function api:CreateDataModelContentAsync(mesh)
 assert(active==1 and not mesh.dead)
 if mode=='fixed' then error('no static conversion') end
 baked+=1
 return Enum.CreateContentResult.Success,{SourceType='Opaque'}
end
function api:CreateEditableMeshAsync(mesh,options)
 assert(active==1 and not mesh.dead and options.FixedSize)
 locked+=1
 return {FixedSize=true}
end
function api:CreateMeshPartAsync(mesh,options)
 assert(mode=='legacy' or mesh.SourceType=='Opaque' or mesh.FixedSize)
 assert(options.CollisionFidelity==Enum.CollisionFidelity.Box)
 return part()
end
