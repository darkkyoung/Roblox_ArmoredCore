"""Read back the compressed Blender library and compare all five props to embedded modules."""
import bpy,struct,json,base64
from pathlib import Path
assert len(bpy.context.scene.objects)==5
total=0
for ob in bpy.context.scene.objects:
    name=ob.name
    raw=base64.b64decode(json.loads(Path('build',name+'.luau').read_text()[7:]))
    nv,nt,x,y,z=struct.unpack_from('<HH3f',raw)
    mesh=ob.data;mesh.calc_loop_triangles()
    assert (nv,nt)==(len(mesh.vertices),len(mesh.loop_triangles))
    for i,vertex in enumerate(mesh.vertices):
        pt=vertex.co
        q=struct.unpack_from('<hhh',raw,28+6*i)
        assert max(abs(t/4096-v) for t,v in zip(q,(pt.x-x,pt.z-y,-pt.y-z)))<.00013
    for j,t in enumerate(mesh.loop_triangles):
        for k,loop in enumerate(t.loops):
            vi,u,v=struct.unpack_from('<HBB',raw,28+nv*6+j*12+k*4)
            uv=mesh.uv_layers.active.data[loop].uv
            assert mesh.loops[loop].vertex_index==vi and abs(uv.x-u/255)<.002 and abs(1-uv.y-v/255)<.002
    images=[n.image for n in ob.active_material.node_tree.nodes if n.type=='TEX_IMAGE']
    assert len(images)==3 and all(i.packed_file and tuple(i.size)==(1024,512) for i in images)
    total+=nt
print('PASS 5 dock meshes, UVs and packed PBR atlas',total)
