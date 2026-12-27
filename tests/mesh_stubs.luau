-- CPU checks for the embedded asset. Exercise the production decoder, including failed allocation.
local script={WaitForChild=function(_,n)return n end}
local triangles,objects,texture=0,0,nil
local Content={fromObject=function(o)return o end}
local function warn(...)print(...)end
local api={}
services.AssetService=api
function api:CreateEditableImage(opts)
 return {WritePixelsBuffer=function(_,start,size,data)
  assert(buffer.len(data)==512*256*4)
  assert(buffer.readu8(data,3)==255)
  texture=data
 end}
end
function api:CreateSurfaceAppearanceAsync(maps)
 assert(maps.ColorMap and maps.MetalnessMap and maps.RoughnessMap)
 if failPbr then error('PBR unavailable') end
 return {Clone=function()return {}end}
end
function api:CreateEditableMesh()
 objects+=1
 if failSkin and objects==5 then return nil end
 local vertices,face,uv={},0,0
 local mesh={}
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
function api:CreateMeshPartAsync(mesh)
 return setmetatable({Destroy=noop,GetChildren=function()return {}end},{
  __newindex=function(p,k,value)
   if k=='Parent' then table.insert(value.raw,p) end
   rawset(p,k,value)
  end})
end
