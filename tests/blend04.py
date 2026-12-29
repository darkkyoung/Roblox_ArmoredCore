"""Run in Blender on the saved library, not on the staging scene."""
import bpy,struct,json,base64
from pathlib import Path
scene=bpy.context.scene
name=Path(bpy.data.filepath).stem
ship=name=='Chapter00'
damage=name=='Damage086'
enemy=name=='Varken083'
cols=[scene.collection] if ship or damage else scene.collection.children
assert len(cols)==(1 if ship or damage else 3 if enemy else 4)
assert len(scene.objects)==(11 if damage else 16 if ship else 42 if enemy else 56)
for col in cols:
    assert len(col.objects)==(11 if damage else 16 if ship else 14)
    total=0
    for ob in col.objects:
        assert ob.type=='MESH'
        key=ob.name.removeprefix('D07_')
        if damage:
            assert all(abs(a-4)<1e-6 for a in ob.scale)
        elif ship:
            if key=='Greave_R':key='Greave'
            if key in ('Pallet','EscapePod','Freight'):assert abs(ob.scale.x-2)<.0001
        elif enemy:
            code,limb=key.split('_')
            assert code==col.name[:3]
            if limb in ('BootL','BootR','ThighL','ThighR'):
                key=('L03_' if code=='VK1' else '')+limb
            if limb in ('Gun','Rotor','Drive','Ram'):key=limb
        else:
            assert abs(ob.location.x)<32 and abs(ob.location.y)<9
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
        paint='Varken_Paint' if enemy or key in ('Marine','Greave') else 'D07_Paint'
        assert {im.name for im in images}=={paint,'D07_Normal','D07_ORM'}
        for im in images:
            assert im.packed_file and tuple(im.size)==(1024,512)
            assert im.packed_file.data==Path('build',im.name+'.png').read_bytes()
    print('PASS packed Blender mesh, UV and PBR',col.name,total)
