"""Run in Blender on the saved library, not on the staging scene."""
import bpy,struct,json,base64
from pathlib import Path
cols=bpy.context.scene.collection.children
assert len(cols)==4
assert len(bpy.context.scene.objects)==56
for col in cols:
    assert len(col.objects)==14
    total=0
    for ob in col.objects:
        assert ob.type=='MESH' and abs(ob.location.x)<32 and abs(ob.location.y)<9
        key=ob.name.removeprefix('D07_')
        assert key in ('Drive','Ram','Rotor','Gun') or key.split('_')[0] in (col.name[:3],*col.name.split(' ')) or col.name.startswith('D07')
        mesh=ob.data
        mesh.calc_loop_triangles()
        data=base64.b64decode(json.loads(Path('build',key+'.luau').read_text()[7:]))
        nv,nt,x,y,z=struct.unpack_from('<HH3f',data)
        assert nv==len(mesh.vertices) and nt==len(mesh.loop_triangles)
        total+=nt
        for i,vertex in enumerate(mesh.vertices):
            pt=vertex.co
            real=struct.unpack_from('<hhh',data,28+i*6)
            assert all(abs(q/4096-a)<.00013 for q,a in zip(real,(pt.x-x,pt.z-y,-pt.y-z)))
        uv=mesh.uv_layers.active.data
        for j,t in enumerate(mesh.loop_triangles):
            for k,l in enumerate(t.loops):
                vi,u,v=struct.unpack_from('<HBB',data,28+nv*6+j*12+k*4)
                assert mesh.loops[l].vertex_index==vi and abs(uv[l].uv.x-u/255)<.002 and abs(1-uv[l].uv.y-v/255)<.002
        images=[node.image for node in ob.active_material.node_tree.nodes if node.type=='TEX_IMAGE']
        assert len(images)==3
        for im in images:
            assert im.packed_file and tuple(im.size)==(1024,512)
            assert im.packed_file.data==Path('models',im.name+'.png').read_bytes()
    print('PASS packed Blender mesh, UV and PBR',col.name,total)
