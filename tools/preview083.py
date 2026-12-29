"""Blender contact prints for the actual game libraries. Run once per .blend."""
import bpy,sys,math
from mathutils import Vector,Matrix
from pathlib import Path
V=Vector
s=bpy.context.scene
s.render.engine='CYCLES';s.cycles.samples=76;s.cycles.use_denoising=False;s.cycles.max_bounces=3
s.render.resolution_percentage=100;s.render.image_settings.file_format='JPEG';s.render.image_settings.quality=95
s.world=bpy.data.worlds.new('Bay');s.world.use_nodes=True
s.world.node_tree.nodes.get('Background').inputs[0].default_value=(.24,.29,.37,1)
s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast'
def light(x,y,z,power,size,rgb,focus):
    bpy.ops.object.light_add(type='AREA',location=(x,y,z));o=bpy.context.object
    o.rotation_euler=(V(focus)-o.location).to_track_quat('-Z','Y').to_euler()
    o.data.energy=power;o.data.shape='DISK';o.data.size=size;o.data.color=rgb
def stage():
    bpy.ops.mesh.primitive_plane_add(size=300,location=(0,0,-.026))
    f=bpy.data.materials.new('Graphite');f.diffuse_color=(.046,.061,.081,1);bpy.context.object.data.materials.append(f)
    bpy.ops.object.camera_add();s.camera=bpy.context.object
def snap(name,eye,focus,scale,w,h):
    c=s.camera;c.location=eye;c.rotation_euler=(V(focus)-c.location).to_track_quat('-Z','Y').to_euler()
    c.data.type='ORTHO';c.data.ortho_scale=scale
    s.render.resolution_x=w;s.render.resolution_y=h
    s.render.filepath=str(Path.cwd()/'docs'/(name+'.jpg'))
    bpy.ops.render.render(write_still=True)
def key(x):
    for dx,y,z,power,size,color in [(6,10,17,2750,9,(1,.84,.71)),(-7,3,13,1350,8,(.68,.82,1)),(3,-9,14,3000,7,(.78,.89,1)),(-7,-6,7,830,5,(1,.64,.38))]:
        light(x+dx,y,z,power,size,color,(x,0,6))
if 'Mechfight-v0.8.3' in bpy.data.filepath:
    for col,x in zip(list(s.collection.children),[25.5,8.5,-8.5,-25.5]):
        pivot=V((x,0,0))
        for obj in col.objects:obj.matrix_world=Matrix.Translation(pivot)@Matrix.Rotation(.47,4,'Z')@Matrix.Translation(-pivot)@obj.matrix_world
        key(x)
    stage()
    snap('Forge083',(0,90,26),(0,.4,6.3),67,1800,526)
    snap('Turbine083',(11,-31,15),(8.5,-1,8),15,1192,795)
elif 'Varken' in bpy.data.filepath:
    for x in (19,1,-17):key(x)
    stage()
    snap('Varken083',(0,90,24),(0,.5,6.4),54,1640,585)
elif 'Chapter00' in bpy.data.filepath:
    for obj in s.objects:
        if obj.name not in ('Marine','Greave','Greave_R','ServoBase','ServoArm','Shrapnel','Kit','Manifold','Fracture'):
            obj.hide_render=True
    for x in (-10,2,13):key(x)
    stage()
    snap('Deck083',(5.8,76,25),(0,0,6.34),37,1560,712)
