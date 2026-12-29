"""Render the packed production arms. Run after tools/build.sh.
-- --proof uses a small image for review, --only name ... selects views."""
from pathlib import Path
import bpy
assert Path(bpy.data.filepath).stem in ('Mechfight-v0.8.4','Mechfight-v0.8.5')
archived=Path(bpy.data.filepath).stem=='Mechfight-v0.8.4'
exec(Path('tools/preview083.py').read_text())
proof='--proof' in sys.argv
s.cycles.samples=7 if proof else 52
s.render.resolution_percentage=48 if proof else 100
s.render.image_settings.quality=96
s.cycles.max_bounces=3
s.world.node_tree.nodes.get('Background').inputs[0].default_value=(.17,.208,.268,1)
def want(name):
    if archived and name not in ('Pilot01-085','Guard04-085'):return False
    return '--only' not in sys.argv or name in sys.argv
def save(name,w,h):
    if archived:name='Before'+name
    s.render.resolution_x=w;s.render.resolution_y=h
    s.render.filepath=str((Path('/tmp') if proof else Path.cwd()/'docs')/(name+'.jpg'))
    bpy.ops.render.render(write_still=True)
C=Matrix.Translation
X=lambda theta:Matrix.Rotation(theta,4,'X')
Y=lambda theta:Matrix.Rotation(theta,4,'Y')
Z=lambda theta:Matrix.Rotation(theta,4,'Z')
# Local +x, +up, -forward to Blender's +x, +forward, +up
B=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
def model(item,g):
    item.matrix_world=B@g@B.transposed()
    item.hide_render=False
saved={ob:ob.matrix_world.copy() for ob in s.objects}
tools={}
for obj in saved:
    family,limb=obj.name.split('_',1)
    if limb not in ('Gun','Rotor','Drive','Ram'):continue
    tools[('M01' if limb in ('Drive','Ram') else 'R01') if family=='D07' else family,limb]=obj
assert len(tools)==16
def hide():
    for ob in saved:ob.hide_render=True
def move(code,m):
    if code.startswith('R'):
        model(tools[code,'Gun'],m)
        model(tools[code,'Rotor'],m@C((0,0,-3.17)))
    else:
        model(tools[code,'Drive'],m)
        model(tools[code,'Ram'],m@C((0,0,-5.4 if code=='M03' else -5)))
stage()
cam=s.camera
floor=bpy.data.objects['Plane']
# Orthographic product views. The origin is the wrist, not the mesh bounds.
for x in [-16.5,-5.5,5.5,16.5]:key(x)
for family,name in [('M','Melee085'),('R','Ranged085')]:
    if not want(name):continue
    hide()
    for j in range(4):
        code=family+'0'+str(j+1)
        theta=(-1.08 if family=='M' else 1.08)
        move(code,C(((1.5-j)*11,3.1,0))@Y(theta)@C((0,0,3.3)))
    bpy.context.view_layer.update()
    snap('/tmp/'+name if proof else name,(0,65,40),(0,0,3.02),44.3,2120,498)
if want('Forge085'):
    for ob,m in saved.items():
        ob.hide_render=False
        x={'D07':8.5,'L03':25.5,'H09':-8.5,'S14':-25.5}[ob.users_collection[0].name[:3]]
        pivot=V((x,0,0))
        ob.matrix_world=C(pivot)@Z(.39)@C(-pivot)@m
    for ob in list(s.objects):
        if ob.type=='LIGHT':ob.hide_render=True
    for x in (25.5,8.5,-8.5,-25.5):key(x)
    bpy.context.view_layer.update()
    snap('/tmp/Forge085' if proof else 'Forge085',(0,90,25),(0,.4,6.3),67,2120,606)
for ob in list(s.objects):
    if ob.type=='LIGHT':ob.hide_render=True
# Match the head-mounted eye at rest in Rig:draw() and Pilot.camera().
# Camera and wrist transforms here are relative to the pitch-aligned mount.
floor.location.z=-8
if not any(want(v+'0'+str(i)+'-085') for v in ['Pilot','Guard'] for i in range(1,5)):
    sys.exit(0)
# A softly focused exhibition bay for the pose sheets only. These props
# never enter the armature, ship, or game export.
def finish(name,rgb,glow=0):
    mat=bpy.data.materials.new(name)
    mat.use_nodes=True
    mat.cycles.emission_sampling="NONE"
    bs=mat.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=(*rgb,1)
    bs.inputs['Metallic'].default_value=.31
    if glow:
        bs.inputs['Emission Color'].default_value=(*rgb,1)
        bs.inputs['Emission Strength'].default_value=glow
    return mat
alloy=finish('Deck',(.093,.13,.156))
shadow=finish('Runway',(.026,.037,.051))
gold=finish('Enamel',(.76,.284,.038))
fluor=finish('Wall lights',(.61,.89,1),3.3)
pilot=finish('Door lights',(1,.296,.057),3.2)
def prop(x,y,z,w,d,h,mat):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,z))
    ob=bpy.context.object
    ob.scale=(w,d,h)
    ob.data.materials.append(mat)
    ob.visible_diffuse=False
    ob.visible_glossy=False
    ob.visible_shadow=False
prop(0,45,2,168,2,82,shadow)
prop(0,29,19,142,61,2,shadow)
for i in range(-6,7):
    prop(i*10,42,4,9.84,.7,26,alloy)
    prop(i*10,40,4,8.8,.5,24.85,shadow)
    prop(i*10,39.61,-4.3,9.9,.25,.267,gold)
    prop(i*10,39.8,7.1,6,.48,.179,fluor)
    prop(i*10,39.18,-4.3,1.6,.42,.24,pilot)
    prop(i*10+5,40,3,.952,1.62,25,alloy)
    for z in (10.4,11.9,13.4):prop(i*10,39.52,z,8,.29,1.18,alloy)
for i in range(5):
    y=12+i*6
    prop(0,y,15,140,1.1,2,alloy)
    prop(0,y,-7.916,160,.117,.03,shadow)
    for x in (-29,-13,13,29):
        prop(x,y,13.91,7,.341,.176,fluor)
for a in (-1,1):
    x=a*6.5
    prop(x*.5,36,0,6.44,1.7,16,alloy)
    prop(x*.5,35.081,-.063,6.218,.4,13.41,shadow)
    for i in range(8):
        prop(x*.5,34.66,4.9-i*1.616,6.124,.568,1.45,alloy)
    prop(x,35,.03,1,3.9,17,shadow)
    prop(x*.961,32.97,-.14,.169,.17,13.439,pilot)
    prop(x*1.15,19.9,-7.93,.177,39,.04,gold)
    prop(x*1.091,19.9,-7.93,.037,39,.04,gold)
    for i in range(7):
        y=10+i*4
        prop(x*1.318,y,-7.919,.18,1.422,.036,fluor)
        prop(a*25,y,1,1.22,1.576,35,alloy)
        prop(a*24.3,y,2,.27,.593,6.2,fluor)
    light(a*10,26,10,4600,7,(.49,.73,.96),(a*11,36,-2))
    light(a*8,29,-2,780,3,(1,.28,.064),(a*6,34,1))
prop(0,34.284,7.8,16,2,1.6,shadow)
prop(0,33.216,7.6,12,.23,.163,pilot)
light(0,18,7,2500,9,(.56,.735,1),(0,22,-7))
light(1,1,6,1270,7,(1,.87,.72),(0,5,-3.5))
light(-9,4,3,1170,4,(.67,.825,1),(-2,4,-3))
light(8,7,-1,740,3,(.95,.58,.32),(3,5,-3))
light(-3,.5,-.5,277,5,(.72,.87,1),(-3,4,-3))
cam.data.type='PERSP';cam.data.sensor_fit='VERTICAL';cam.data.sensor_height=24
cam.data.lens=12/math.tan(math.radians(79)*.5)
cam.matrix_world=B@C((0,-.3,-1.58))
s.cycles.max_bounces=2
s.cycles.samples=7 if proof else 64
s.cycles.use_adaptive_sampling=True
s.cycles.adaptive_min_samples=12
s.cycles.adaptive_threshold=.078
cam.data.dof.use_dof=True
cam.data.dof.focus_distance=4.63
cam.data.dof.aperture_fstop=.104
for j in range(1,5):
    for guard in [0,1]:
        name=('Guard' if guard else 'Pilot')+'0'+str(j)+'-085'
        if not want(name):continue
        hide()
        for a in (-1,1):
            base=C((a*(4.25-.91*guard),-4.72+1.76*guard,-1.08-1.17*guard))
            if a<0:
                g=base@C((0,.24+.6*guard,0))@X(.075+.54*.29*guard)@Y(-.052-.15*guard)
                move('R0'+str(j),g)
            else:
                g=base@C((-.62*.29*guard,.12,0))@X(.045+.8*.29*guard)@Y(.1+.27*.29*guard)
                move('M0'+str(j),g)
        bpy.context.view_layer.update()
        save(name,1344,756)
