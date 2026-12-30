-- Exercise all 23 real geometry buffers and the material decoder against the original CPU API doubles.
local ctor=Instance.new
Instance.new=function(n)
    if n=='MeshPart' then return part() end
    return ctor(n)
end
function api:CreateEditableImage(opts)
    assert(opts.Size.X==512 and opts.Size.Y==512)
    local img={SourceType='Object',Destroy=noop}
    table.insert(images,img)
    function img:WritePixelsBuffer(at,size,buf)
        assert(buffer.len(buf)==512*512*4 and buffer.readu8(buf,3)==255)
        self.first=buffer.readu8(buf,0)
    end
    return img
end
local C,View=modules.Combat,modules.FieldView
local scene=obj('Foundry',{})
local count=0
for i=1,4 do
    local g=C.new(1,1,1,2,i)
    View.load(scene,g.arena)
    if i==2 then
        local function fracture(at,broken) count+=1;if count==2 then assert(broken) end end
        g.arena:set(1,57);View.sync(g.arena,fracture)
        g.arena:set(1,0);View.sync(g.arena,fracture);View.sync(g.arena,fracture)
        assert(count==2)
        View.sync(C.new(2,1,1,1,i).arena,fracture)
    end
    View.close()
end
assert(peak==1 and active==0 and #images==4 and baked==23)
print('PASS all arena views, material clone and scratch meshes',baked,triangles,peak)
