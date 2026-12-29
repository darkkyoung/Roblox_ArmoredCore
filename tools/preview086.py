"""Build a review scene from the actual two Luau layout traces and mesh blobs.
Run from repo root after tools/build.sh. Blender preview only, not the Studio
renderer. Point flux and built-in Metal are approximations. No actors or FX.
blender -b -t 8 --python-exit-code 1 -P tools/preview086.py -- --save
blender -b -t 8 --python-exit-code 1 -P tools/preview086.py -- --old
"""
import bpy, bmesh, os, sys, math, struct, base64, json
import numpy as np
from mathutils import Vector as V, Matrix as M
from pathlib import Path
from functools import lru_cache
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
ver='085' if '--old' in args else '086'
quick='--proof' in args
base=Path.cwd()
bpy.ops.wm.open_mainfile(filepath=str(base/'build/Damage086.blend'))
atlas=bpy.data.objects['Husk'].active_material
atlas.use_fake_user=True
for obj in list(bpy.data.objects):bpy.data.objects.remove(obj,do_unlink=True)
for col in list(bpy.data.collections):bpy.data.collections.remove(col)
s=bpy.context.scene
eevee='--cycles' not in args
s.render.engine='BLENDER_EEVEE_NEXT' if eevee else 'CYCLES'
s.eevee.taa_render_samples=5 if quick else 16
s.cycles.device='CPU'
s.cycles.samples=int(os.environ.get('SAMPLES',6 if quick else 48))
s.cycles.use_denoising=False
s.cycles.use_adaptive_sampling=True
s.cycles.adaptive_threshold=.08 if quick else .045
s.cycles.max_bounces=1;s.cycles.diffuse_bounces=0;s.cycles.glossy_bounces=1
s.cycles.sample_clamp_indirect=3
s.render.resolution_percentage=100
s.render.resolution_x=int(os.environ.get('WIDTH',640 if quick else 1440))
s.render.resolution_y=round(s.render.resolution_x*9/16)
s.render.image_settings.file_format='JPEG'
s.render.image_settings.quality=94
s.render.film_transparent=False
s.use_nodes=True
ct=s.node_tree;ct.nodes.clear()
color=ct.nodes.new('CompositorNodeRLayers')
glow=ct.nodes.new('CompositorNodeGlare');glow.glare_type='FOG_GLOW';glow.quality='HIGH'
glow.threshold=1.18;glow.size=7;glow.mix=-.61;glow.location=(320,0)
end=ct.nodes.new('CompositorNodeComposite');end.location=(600,0)
ct.links.new(color.outputs['Image'],glow.inputs[0]);ct.links.new(glow.outputs[0],end.inputs[0])
s.view_settings.view_transform='AgX'
s.view_settings.look='AgX - Medium High Contrast'
s.view_settings.exposure=.45
s.world=bpy.data.worlds.new('CARGO 07 • ambient')
s.world.use_nodes=True
s.world.node_tree.nodes['Background'].inputs[0].default_value=(.16,.23,.38,1)
B=M(((1,0,0,0),(0,0,-1,-400),(0,1,0,0),(0,0,0,1)))
def vec(num):return V(map(float,num.split()))
def transform(cols):
    p,x,y,z=map(vec,cols)
    return B@M.Translation(p)@M([x,y,z]).transposed().to_4x4()
def rgb(code):
    return tuple(((a/255+.055)/1.055)**2.4 for a in bytes.fromhex(code))
@lru_cache(None)
def palette(code,kind):
    m=bpy.data.materials.new(kind+' • '+code)
    m.use_nodes=True
    m.diffuse_color=(*rgb(code),1)
    n=m.node_tree.nodes;link=m.node_tree.links.new
    p=n.get('Principled BSDF')
    p.inputs['Base Color'].default_value=m.diffuse_color
    if kind in ('Neon','Text'):
        p.inputs['Emission Color'].default_value=m.diffuse_color
        p.inputs['Emission Strength'].default_value=4.5 if kind=='Neon' else .68
        m.cycles.emission_sampling='NONE'
    elif kind=='Spall':
        im=bpy.data.images.new('Spall • 128',128,128,alpha=True)
        data=np.frombuffer((base/'build/soot086.rgba').read_bytes(),np.uint8).reshape(128,128,4)[::-1].astype('f')/255
        data[:,:,:3]**=2.2
        im.pixels.foreach_set(data.ravel());im.update();im.pack()
        tex=n.new('ShaderNodeTexImage');tex.image=im;tex.location=(-480,0)
        link(tex.outputs['Color'],p.inputs['Base Color'])
        link(tex.outputs['Alpha'],p.inputs['Alpha'])
        p.inputs['Roughness'].default_value=.91
    else:
        p.inputs['Metallic'].default_value=.44
        p.inputs['Roughness'].default_value=.46
        # Use shared world-space scale to approximate Roblox's built-in Metal.
        tn=n.new('ShaderNodeTexCoord');tn.location=(-920,-180)
        noise=n.new('ShaderNodeTexNoise');noise.location=(-660,-180)
        noise.inputs['Scale'].default_value=2.5;noise.inputs['Detail'].default_value=3.
        link(tn.outputs['Object'],noise.inputs['Vector'])
        bump=n.new('ShaderNodeBump');bump.location=(-340,-200)
        bump.inputs['Strength'].default_value=.25;bump.inputs['Distance'].default_value=.057
        link(noise.outputs[0],bump.inputs['Height']);link(bump.outputs['Normal'],p.inputs['Normal'])
        link(noise.outputs[0],p.inputs['Roughness'])
    return m
@lru_cache(None)
def asset(key):
    data=base64.b64decode(json.loads((base/f'build/{key}.luau').read_text()[7:]))
    nv,nt,*dim=struct.unpack_from('<HH6f',data)
    p=np.frombuffer(data,dtype='<i2',count=3*nv,offset=28).reshape(-1,3)/4096
    tri=np.frombuffer(data,dtype='<u2',offset=28+6*nv).reshape(nt,6)
    me=bpy.data.meshes.new('MF • '+key)
    me.from_pydata(p.tolist(),[],tri[:,::2].tolist());me.update()
    u=tri[:,1::2].reshape(-1)
    uv=me.uv_layers.new()
    uv.data.foreach_set('uv',np.stack(((u&255)/255,1-(u>>8)/255),axis=1).astype('f').ravel())
    me.materials.append(atlas)
    return me,V(dim[3:])
@lru_cache(None)
def primitive(shape,code,kind):
    m=bpy.data.meshes.new(shape+' • '+code)
    if kind=='Spall':
        m.from_pydata([(-.5,.5,-.5),(-.5,.5,.5),(.5,.5,.5),(.5,.5,-.5)],[],[(0,1,2,3)])
        m.update();m.uv_layers.new().data.foreach_set('uv',[0.,0.,0.,1.,1.,1.,1.,0.])
    else:
        bm=bmesh.new()
        if shape=='Cylinder':
            bmesh.ops.create_cone(bm,cap_ends=True,segments=20,radius1=.5,radius2=.5,depth=1,matrix=M.Rotation(math.pi/2,4,'Y'))
        else:bmesh.ops.create_cube(bm,size=1)
        bm.to_mesh(m);bm.free()
    m.materials.append(palette(code,kind));return m
@lru_cache(None)
def collection(name):
    c=bpy.data.collections.new(name)
    s.collection.children.link(c);return c
def put(name,data,matrix,section):
    o=bpy.data.objects.new(name,data);collection(section).objects.link(o);o.matrix_world=matrix
    return o
def region(y):
    return next(k for a,k in [(100,'01  Hangar'),(245,'02  Transfer'),(339,'03  Retrofit'),(500,'04  Boarding'),(660,'05  Hold'),(740,'06  Access'),(900,'07  Pods'),(9999,'08  Exterior')] if y<a)
for line in (base/'build/Deck086.tsv').read_text().splitlines():
    r=line.split('\t')
    if r[1]!=ver:continue
    if r[0]=='P':
        key,shape,code,kind=r[3:7]
        if r[2]=='Spall':kind='Spall'
        elif float(r[7])>=.97:continue
        mat=transform(r[9:13]);scale=vec(r[8])
        if key!='.':
            mesh,dim=asset(key)
            scale=V(a/b for a,b in zip(scale,dim))
        else:mesh=primitive(shape,code,kind)
        ob=put(r[2],mesh,mat@M.Diagonal((*scale,1)),region(mat.translation.y))
        if kind in ('Neon','Spall'):ob.visible_shadow=False
    elif r[0]=='L' and float(r[4])>0:
        power,radius=float(r[4]),float(r[3])
        data=bpy.data.lights.new('Grid','POINT')
        data.use_shadow=not eevee
        data.energy=power*(2630 if eevee else 4900);data.color=rgb(r[2]);data.shadow_soft_size=min(2,radius*.042)
        data.use_custom_distance=True;data.cutoff_distance=radius
        put('Circuit • '+r[2],data,B@M.Translation(vec(r[5])),'09  Lamps')
    elif r[0]=='T':
        size=vec(r[4]);mat=transform(r[5:9])
        t=bpy.data.curves.new(r[2],'FONT');t.body=r[2];t.align_x='CENTER';t.align_y='CENTER'
        t.size=min(size.y*1.18,size.x/max(1,len(r[2])*.67))
        t.materials.append(palette(r[3],'Text'))
        put('Stencilled '+r[2],t,mat@M.Translation((0,0,.021)),region(mat.translation.y))
# Approximate ambient diffuse under a closed roof. The published atlas
# remains unmodified. Neon and text are already emissive.
for m in bpy.data.materials:
    if not m.use_nodes or m.name.startswith(('Neon','Text')):continue
    t=m.node_tree
    p=t.nodes.get('Principled BSDF')
    if not p:continue
    oc=t.nodes.new('ShaderNodeAmbientOcclusion');oc.samples=3;oc.location=(-730,590)
    oc.inputs['Distance'].default_value=5
    oc.inputs['Color'].default_value=(.17,.231,.348,1)
    mix=t.nodes.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.location=(-290,570)
    mix.inputs[0].default_value=1
    color=p.inputs['Base Color']
    if color.is_linked:t.links.new(color.links[0].from_socket,mix.inputs[1])
    else:mix.inputs[1].default_value=color.default_value
    t.links.new(oc.outputs[0],mix.inputs[2])
    t.links.new(mix.outputs[0],p.inputs['Emission Color'])
    p.inputs['Emission Strength'].default_value=1
    m.cycles.emission_sampling='NONE'
# Locations in horizontal ship space, height, lengthwise station, focal length.
shots={
    'Hangar':((-14,6,1),(-38,8,38),22),
    'Break':((-33,9,37),(-60,12,40),21),
    'Turn':((0,10,116),(0,12,181),23),
    'Refit':((80,9,259),(80,10,310),23),
    'Path':((2,8,90),(-6,12,123),20),
    'Bay':((-56,12,593),(-98,10,563),24),
    'Hold':((0,12,539),(49,10,606),21),
    'Pods':((-36,8,742),(-34,11,795),14),
    'Rupture':((-57,9,758),(-85,10,793),22),
    'Wreck':((21,6,33),(39,6,65),24),
}
if ver=='085':shots={'Before':shots['Turn']}
def xyz(p):return V((p[0],p[2],p[1]))
for k,(eye,look,lens) in shots.items():
    data=bpy.data.cameras.new(k);data.lens=lens;data.clip_end=1200.
    cam=put(k,data,M.Translation(xyz(eye)),'10  Cameras')
    cam.rotation_euler=(xyz(look)-xyz(eye)).to_track_quat('-Z','Y').to_euler()
    if k==next(iter(shots)):s.camera=cam
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_perspective='CAMERA'
        area.spaces.active.overlay.show_overlays=False
bpy.context.view_layer.update()
if '--save' in args and ver=='086':
    bpy.ops.outliner.orphans_purge(do_recursive=True)
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(base/'build/Cargo07.blend'),compress=True)
for k in shots:
    if '--only' in args and k not in args:continue
    s.camera=collection('10  Cameras').objects[k]
    s.render.filepath=str((Path('/tmp') if quick else base/'docs')/(k+'086.jpg'))
    bpy.ops.render.render(write_still=True)
