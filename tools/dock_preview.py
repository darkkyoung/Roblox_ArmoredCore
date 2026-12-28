"""Offline visual check. Run on models/FoundryDock.blend after building; Studio lighting is separate."""
from pathlib import Path
import bpy,xml.etree.ElementTree as ET
from mathutils import Vector as V, Matrix as M
from math import pi
root=Path.cwd()
scene=bpy.context.scene
props={o.name:o for o in scene.objects}
for ob in props.values():ob.hide_render=True
with bpy.data.libraries.load(str(root/'models/Mechfight-v0.4.blend')) as (lib,data):
    data.collections=[n for n in lib.collections if n[:3] in ('L03','D07','H09','S14')]
for i,code in enumerate(('L03','D07','H09','S14','D07')):
    col=next(c for c in data.collections if c.name.startswith(code))
    for obj in col.objects:
        dupe=obj.copy();scene.collection.objects.link(dupe)
        x=(1.5-(i if i<4 else 1))*17
        dest=(-29,-33+i*22,.067) if i<4 else (24,-6,.067)
        dupe.matrix_world=M.Translation(dest)@M.Rotation(-pi/2 if i<4 else 1.14,4,'Z')@M.Translation((-x,0,0))@M.LocRotScale(obj.location,obj.rotation_euler,obj.scale)
swap=M(((1,0,0),(0,0,-1),(0,1,0)))
def point(x,y,z):return swap@V((x,y,z-400))
def mat(rgb,glow=False):
    key=rgb+str(glow)
    if key in bpy.data.materials:return bpy.data.materials[key]
    m=bpy.data.materials.new(key);m.use_nodes=True
    bs=m.node_tree.nodes['Principled BSDF']
    c=tuple((i/255)**2.2 for i in bytes.fromhex(rgb))+(1,)
    bs.inputs['Base Color'].default_value=c
    if glow:
        bs.inputs['Emission Color'].default_value=c;bs.inputs['Emission Strength'].default_value=3.7
    bs.inputs['Roughness'].default_value=.62
    return m
def light(p,w,c,sz):
    d=bpy.data.lights.new('Worklight','AREA');d.energy=w;d.color=c;d.size=sz
    o=bpy.data.objects.new('Worklight',d);scene.collection.objects.link(o);o.location=p
def get(o,n):return o.findtext('Properties/*[@name="'+n+'"]')
def frame(o):
    a=[float(j.text) for j in o.find('Properties/CoordinateFrame')]
    rot=M((a[3:6],a[6:9],a[9:12]))
    return M.Translation(point(*a[:3]))@(swap@rot@swap.transposed()).to_4x4()
xml=ET.parse('build/FoundryDock.rbxmx')
for model in xml.findall('.//Item[@class="Model"]'):
    kind=get(model,'Name')
    if kind in props:
        part=props[kind].copy();scene.collection.objects.link(part);part.hide_render=False
        part.matrix_world=frame(model.find('Item'));continue
    for o in model.findall('Item[@class="Part"]'):
        if get(o,'Transparency')=='1':continue
        a,b,c=[float(k.text) for k in o.find('Properties/Vector3')]
        rot=frame(o)
        if get(o,'shape')=='2':
            bpy.ops.mesh.primitive_cylinder_add(vertices=32,radius=.5,depth=1)
            transform=rot@M.Rotation(pi/2,4,'Y')@M.Diagonal((b,c,a,1))
        else:
            bpy.ops.mesh.primitive_cube_add(size=1)
            transform=rot@M.Diagonal((a,c,b,1))
        ob=bpy.context.object;ob.matrix_world=transform
        ob.data.materials.append(mat('%06x'%(int(get(o,'Color3uint8'))&0xffffff),get(o,'Material')=='288'))
        if o.find('Item[@class="SurfaceLight"]') is not None:
            light(rot.translation+V((0,0,-.27)),2400,(1,.75,.53) if a<10 else (.69,.83,1),8)
        t=o.find('.//Item[@class="TextLabel"]')
        if t is not None:
            txt=get(t,'Text')
            bpy.ops.object.text_add()
            ob=bpy.context.object;ob.data.body=txt;ob.data.align_x='CENTER';ob.data.align_y='CENTER'
            ob.data.size=min(b*.93,a/len(txt)*1.38);ob.data.materials.append(mat('F6DDB6',True))
            ob.matrix_world=rot@M.Translation((0,-c*.55,0))@M.Rotation(pi/2,4,'X')
for y in (-44,-12,17,42):light((0,y,29.5),3600,(.75,.83,1),12)
light((13,-9,13),1800,(1,.71,.49),9)
scene.world=bpy.data.worlds.new('Overcast');scene.world.use_nodes=True
scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.42,.49,.62,1)
scene.render.engine='CYCLES';scene.cycles.samples=32;scene.cycles.max_bounces=2;scene.cycles.use_denoising=False
scene.render.resolution_x=1400;scene.render.resolution_y=788;scene.render.resolution_percentage=100
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam
scene.render.image_settings.file_format='JPEG';scene.render.image_settings.quality=93
for title,loc,target,lens in [('Dock',(1,-52,8.3),(-23,6,8),18),('Garage',(-1,.9,11.85),(24,.9,6.95),25)]:
    cam.data.lens=lens;cam.location=loc;cam.rotation_euler=(V(target)-cam.location).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath=str(root/'docs'/(title+'-v0.5.jpg'))
    bpy.ops.render.render(write_still=True)
