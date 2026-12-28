"""Blender 4.3.2, run from the project root. Design coordinates x, height, depth (front = -Z in Roblox)."""
from pathlib import Path
import bpy,bmesh,math,struct,base64,json
from mathutils import Vector, Matrix, Euler
import numpy as np
from math import sin,cos,pi,radians
root=Path.cwd()
import sys
out=root/('build' if '--no-render' in sys.argv else 'models');out.mkdir(exist_ok=True)
build=root/'build';build.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
# Reuse the original UV layout. Atlas texels 4..123 span a face, including bevels.
colors=['C85418','333942','646A70','A8B0B4','DDD1AC','171B21','FFBC35','923811']
paint,black,steel,chrome,ivory,rubber,amber,oxide=range(8)
def rgb(c):return np.array(list(bytes.fromhex(c)))
rng=np.random.default_rng(77)
N=128
palette=[];tiles=[];channels=[]
y,x=np.mgrid[:N,:N]
edge=np.minimum.reduce([x,y,N-1-x,N-1-y])
def noise(nx,ny):
    # Smooth, aperiodic variation without a dependency on SciPy inside Blender.
    g=rng.normal(size=(ny+1,nx+1))
    i,u=np.divmod(x*nx,N);j,v=np.divmod(y*ny,N)
    s=u/N;t=v/N
    return (1-t)*((1-s)*g[j,i]+s*g[j,i+1])+t*((1-s)*g[j+1,i]+s*g[j+1,i+1])
for m,col in enumerate(colors):
    # Soot in panel margins, broad cloudy enamel, longitudinal tooling marks on steel.
    field=noise(4,4)*1.25+noise(12,14)*.67+noise(51,42)*.34
    if m in (chrome,steel):field=field*.51+noise(3,103)*.91
    patina=noise(19,23)+.48*noise(49,50)
    values=np.clip(np.rint(7+field-3.8*np.exp(-np.maximum(edge-4,0)/6)),0,12).astype(np.uint8)
    if m in (paint,oxide,steel,black,ivory):
        mask=(edge<8.4+patina*1.65)&(patina>.28+(edge-4)*.15)
        cuts=np.zeros_like(mask)
        for i in range(8):
            a,b=rng.integers(9,109,size=2)
            slope=rng.uniform(-.75,.75)
            cuts|=(abs(y-a-(x-b)*slope)<.6)&(x>b)&(x-b<rng.integers(5,24))&(patina>-.7)
        values[mask]=13
        values[mask&(patina>1.12)]=14
        values[cuts]=13
        values[(mask&(patina>1.55))|(cuts&(patina>.55))]=15
    if m==amber:values[:]=7
    tiles.append(values+16*m)
    palette.extend([np.clip(rgb(col)*(1+(i-7)*.035),0,255) for i in range(13)]+[rgb('693F2B'),rgb('545557'),rgb('898B88')])
    rough=[.39,.49,.39,.23,.5,.8,.32,.62][m]
    metallic=[.035,.59,.91,.97,.03,0,.04,.24][m]
    # Signed relief is encoded as an unsigned height. The same LUT feeds Blender and Luau.
    channels.extend([(round(255*(rough+(7-i)*.013)),round(255*metallic),124+i) for i in range(13)]+[(185,46,113),(129,206,104),(84,240,96)])
idx=np.vstack([np.hstack(tiles[i:i+4]) for i in (0,4)])
palette=np.array(palette,dtype='uint8')
channels=np.array(channels,dtype='uint8')
W,H=4*N,2*N
def image(name,pixels,data=False):
    im=bpy.data.images.new(name,width=W,height=H,alpha=False)
    if data:im.colorspace_settings.name='Non-Color'
    rgba=np.ones((H,W,4),dtype=np.float32);rgba[:,:,:3]=pixels[::-1]
    im.pixels.foreach_set(rgba.ravel());im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack()
    return im
atlas=image('D07_Paint',palette[idx]/255)
mr=np.ones((H,W,3));mr[:,:,1:]=channels[idx,:2]/255
metal=image('D07_ORM',mr,True)
h=channels[idx,2].astype(float)
dx=np.roll(h,1,axis=1)-np.roll(h,-1,axis=1)
dy=np.roll(h,-1,axis=0)-np.roll(h,1,axis=0)
dx[:,::N]=dx[:,N-1::N]=dy[::N,:]=dy[N-1::N,:]=0
normal=np.stack((dx,dy,np.full_like(h,105)),axis=-1)
normal/=np.linalg.norm(normal,axis=-1,keepdims=True)
bump=image('D07_Normal',np.floor(128+127*normal+.5)/255,True)
mat=bpy.data.materials.new('Foundry | baked enamel and steel');mat.use_nodes=True
tree=mat.node_tree;bs=tree.nodes.get('Principled BSDF')
def tex(im,y):
    n=tree.nodes.new('ShaderNodeTexImage');n.image=im;n.location=(-680,y);return n.outputs[0]
tree.links.new(tex(atlas,290),bs.inputs['Base Color'])
sep=tree.nodes.new('ShaderNodeSeparateColor');sep.location=(-350,-90)
tree.links.new(tex(metal,-70),sep.inputs[0])
for i,n in [(1,'Roughness'),(2,'Metallic')]:tree.links.new(sep.outputs[i],bs.inputs[n])
nm=tree.nodes.new('ShaderNodeNormalMap');nm.location=(-350,-400)
tree.links.new(tex(bump,-430),nm.inputs['Color'])
tree.links.new(nm.outputs['Normal'],bs.inputs['Normal'])
def pack(b):return base64.b64encode(b).decode()
def module(n,body):
    path=build/(n+'.luau')
    path.write_text('return '+body+'\n')
    assert path.stat().st_size<195000,(n,path.stat().st_size)
module('Enamel','{"'+pack(palette.tobytes())+'","'+pack(idx.tobytes())+'","'+pack(channels.tobytes())+'"}')
V=Vector
# Actual mapping x,-z,y; front is +Y. Camera views from +Y.
swap=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
parts={};origins={};proxy={}
def group(name,p):
    global limb
    limb=name;parts[name]=[];origins[name]=p;proxy[name]=[]
def add(mesh,m,c,R,size,cyl=False):
    mesh.transform(Matrix.Translation(c)@R.to_4x4())
    bmesh.ops.recalc_face_normals(mesh,faces=list(mesh.faces))
    for f in mesh.faces:f.material_index=m
    parts[limb].append(mesh)
    proxy[limb].append([colors[m],list(c),list(size),[a for row in R for a in row],cyl,m==amber])
def box(m,c,s,b=.05,r=(0,0,0),taper=1,shift=0):
    mesh=bmesh.new();bmesh.ops.create_cube(mesh,size=1)
    for v in mesh.verts:
        v.co=V([a*d for a,d in zip(v.co,s)])
        if v.co.y>0:v.co.x=v.co.x*taper+shift
    if b:bmesh.ops.bevel(mesh,geom=list(mesh.edges),offset=min(b,min(s)*.40),segments=1,affect='EDGES',clamp_overlap=True)
    add(mesh,m,c,Euler(tuple(map(radians,r)),'ZYX').to_matrix(),s)
def rod(m,a,b,d,n=10):
    a,b=V(a),V(b);L=(b-a).length
    mesh=bmesh.new();bmesh.ops.create_cone(mesh,cap_ends=True,segments=n,radius1=d*.5,radius2=d*.5,depth=L)
    mesh.transform(Matrix.Rotation(pi/2,4,'Y'))
    add(mesh,m,(a+b)/2,V((1,0,0)).rotation_difference(b-a).to_matrix(),(L,d,d),True)
def cyl(m,c,d,l,axis=0,n=12):
    q=V((0,0,0));q[axis]=l/2;rod(m,V(c)-q,V(c)+q,d,n)
def slash(x,y,z,w,h,angle=-29):
    for i in (-1,1):box(ivory,(x+i*w*.8,y,z),(w,h,.034),0,(0,0,angle))
group('Hull',(0,8.7,0))
# Load spine and abdominal armour
cyl(black,(0,-1.6,0),2.95,1.35,1)
cyl(steel,(0,-1.99,0),3.15,.25,1)
box(black,(0,-2.32,0),(3.7,1.13,2.15),.26,taper=1.17)
box(paint,(0,-2.41,-1.08),(1.32,1.17,.59),.16,taper=1.46)
for i in range(3):box(steel,(0,-1.53+i*.47,-1.15),(1.33+i*.14,.41,.56),.09,taper=1.13)
for a in [-1,1]:
    rod(chrome,(a*.93,-1.96,-.96),(a*1.72,-.23,-1.21),.29)
    rod(black,(a*1.38,-1,-1.12),(a*1.84,-.01,-1.22),.49)
    cyl(steel,(a*1.76,-2.41,0),1.41,.96)
box(black,(0,.73,0),(4.38,2.59,3.05),.46,taper=1.34)
box(steel,(0,1.54,0),(5.35,1.42,2.98),.3,taper=.83)
box(oxide,(0,.55,-1.49),(3.62,1.95,1.01),.25,taper=1.29)
box(paint,(0,.76,-1.72),(3.2,2.13,.95),.27,taper=1.33)
slash(.63,.85,-2.21,.32,1.07)
for a in (-1,1):
    for y in (.14,1.47):cyl(steel,(1.36*a,y,-2.204),.112,.048,2,6)
box(black,(0,-.24,-2.06),(2.08,.36,.32),.08)
for i in range(5):box(steel,(-.72+i*.36,-.23,-2.23),(.21,.18,.04),0)
for a in (-1,1):
    box(paint,(a*2.13,.84,-.98),(1.15,2.43,1.86),.25,(0,a*-19,0),1.12,a*.33)
    box(black,(a*1.97,1.82,.03),(.6,.96,3.49),.16,(0,0,-a*12))
    # exhaust and rear cooling block
    box(black,(a*1.78,.5,1.57),(1.12,3.43,1.34),.21)
    box(paint,(a*1.79,.84,1.96),(1.27,2.55,.77),.15)
    for i in range(4):box(rubber,(a*1.79,.52+.31*i,2.36),(.8,.142,.08),0)
    cyl(steel,(a*1.78,-1.05,1.64),1.11,.61,1)
    cyl(rubber,(a*1.78,-1.36,1.64),.92,.16,1)
    cyl(amber,(a*1.78,-1.45,1.64),.65,.04,1)
    rod(chrome,(a*2.16,-.58,1.38),(a*1.23,-2.35,.74),.25)
box(steel,(0,.45,1.71),(2.69,3.22,.88),.28)
box(paint,(0,1.16,2.13),(2.56,1.48,.45),.14)
slash(0,1.19,2.366,.24,.87,29)
cyl(black,(0,-.35,2.21),1.69,.48,2,16)
cyl(rubber,(0,-.35,2.48),1.42,.1,2,16)
for i in range(8):
    t=pi*i/4
    box(steel,(.43*sin(t),-.35+.43*cos(t),2.55),(.16,.53,.08),0,(0,0,-45*i-23))
cyl(oxide,(0,-.35,2.57),.52,.16,2)
group('Head',(0,11.5,-.22))
cyl(steel,(0,-.56,0),1.4,.96,1)
box(black,(0,.15,0),(1.96,1.55,1.88),.22)
box(paint,(0,.62,-.01),(1.95,.68,2.06),.19,taper=.77)
box(oxide,(0,-.23,-.82),(1.62,.72,.55),.13,taper=1.15)
box(rubber,(0,.19,-.94),(1.91,.59,.44),.09)
for a in (-1,1):
    box(amber,(a*.42,.2,-1.173),(.41,.24,.074),.027)
    cyl(steel,(a*.99,.14,.03),.94,.28)
    cyl(black,(a*1.14,.14,.03),.67,.12)
    box(chrome,(a*.57,.07,.968),(.69,.135,.05),0)
box(paint,(0,.82,.18),(.38,.39,1.66),.08)
for s,a in [('L',-1),('R',1)]:
    group('Arm'+s,(4.12*a,9.23,0))
    cyl(steel,(-.68*a,.12,0),2.18,2.14)
    box(black,(0,-1.31,0),(1.6,2.54,1.82),.29,taper=1.12)
    box(steel,(a*.66,-1.23,-.15),(.5,2.26,1.88),.14)
    for z in (-.92,.92):rod(chrome,(-a*.22,-.36,z),(a*.04,-2.46,z),.32)
    cyl(steel,(0,-2.51,0),1.62,2.02)
    cyl(black,(1.03*a,-2.51,0),1.23,.17)
    box(black,(0,.18,0),(2.84,1.95,3.15),.26,taper=.74,shift=-.34*a)
    box(paint,(0,.71,0),(2.99,2.08,3.29),.34,taper=.65,shift=-.33*a)
    box(paint,(1.23*a,.14,0),(.52,1.43,2.46),.18,(0,0,a*26))
    for z in (-.39,.39):box(oxide,(-.33*a,1.95,z),(.24,.69,.22),.05)
    box(paint,(-.33*a,2.26,0),(.26,.25,1.01),.07)
    for z in (-1.645,1.645):
        for x in (-.82,.66):cyl(black,(x*a,.6,z),.135,.062,2,6)
    for z in [-1.66,1.66]:
        box(black,(.04*a,.075,z),(1.77,.16,.075),.02)
        for i in (-1,0,1):box(ivory,(a*.51+.25*i,.08,z*1.02),(.12,.165,.022),0,(0,0,-26))
    group('Thigh'+s,(a*1.87,6.24,0))
    box(black,(0,-1.54,0),(1.63,3.16,1.67),.22,taper=1.11)
    box(steel,(0,-1.81,0),(1.92,.49,1.93),.11)
    box(paint,(a*.33,-1.13,-.65),(1.36,2.49,1.33),.22,taper=1.32,shift=a*.18)
    box(oxide,(a*.92,-1.19,.27),(.48,2.28,1.77),.16)
    rod(chrome,(-.52*a,-.26,-.86),(-.52*a,-2.78,-.86),.36)
    for z in (-.42,.46):rod(steel,(z,-.24,1.04),(z,-2.8,.74),.34)
    group('Shin'+s,(a*2.05,3.6,-1))
    cyl(black,(0,0,0),1.89,2.04)
    cyl(steel,(a*.99,0,0),1.55,.39)
    cyl(black,(a*1.2,0,0),1.07,.18)
    box(steel,(0,0,-.91),(1.5,1.41,.67),.23,taper=1.19)
    box(black,(0,-1.72,0),(1.91,2.84,2.01),.25)
    box(paint,(0,-1.74,-.79),(2.41,2.39,1.36),.26,taper=.74)
    slash(.18*a,-1.76,-1.485,.217,.87)
    for j in (-1,1):
        box(paint,(a*.99*j,-1.85,.12),(.54,2.29,1.89),.16,(0,0,9*a*j))
        rod(chrome,(j*.64,-.2,.89),(j*.64,-3.18,1.07),.24)
    box(oxide,(0,-1.62,1.07),(1.09,1.94,.49),.11)
    for i in range(3):box(black,(0,-1.9+i*.3,1.32),(.82,.15,.09),0)
    group('Boot'+s,(a*2.22,1,0))
    box(rubber,(0,-.7,-.38),(2.66,.6,4.08),.16)
    box(steel,(0,-.36,-.41),(2.68,.65,4.01),.15)
    box(black,(0,.13,.16),(2.28,1.32,2.35),.23)
    box(paint,(0,.05,-1.19),(2.48,1.01,2.17),.21,(11,0,0),.82)
    for j in (-1,0,1):box(steel,(j*.77,-.28,-2.31),(.71,.87,.47),.11)
    box(paint,(0,.11,1.14),(2.39,.86,.95),.13)
# Keep v0.2's left cannon / right ram sockets and reach.
group('Gun',(-4.12,6.96,0))
cyl(steel,(0,0,-1.14),2.44,3.77,2)
cyl(black,(0,0,-2.65),2.74,1.16,2)
box(paint,(0,.91,-1.27),(2.65,1.34,3.43),.25,taper=.7)
box(oxide,(-1.04,0,-1.25),(.64,1.98,2.9),.15)
for i in range(4):box(black,(0,1.59,-1.94+i*.44),(1.08,.08,.21),0)
cyl(steel,(0,0,-3.02),2.57,.48,2)
group('Rotor',(-4.12,6.96,-3.17))
for i in range(6):
    t=pi*i/3;c=(.624*sin(t),.624*cos(t))
    cyl(steel,(*c,-2.05),.46,4.31,2,8)
    cyl(chrome,(*c,-4.01),.53,.45,2,8)
    cyl(rubber,(*c,-4.243),.364,.027,2,8)
for z in (-.24,-2.54,-3.65):cyl(black,(0,0,z),1.99,.43,2)
cyl(chrome,(0,0,-2.54),2.01,.15,2)
group('Drive',(4.12,6.84,0))
box(black,(0,0,-1.15),(2.41,2.36,3.58),.34)
box(paint,(0,.86,-1.34),(2.76,1.57,3.58),.32,taper=.76)
box(oxide,(1.14,-.28,-1.27),(.63,1.8,3.21),.19)
cyl(steel,(0,0,-2.82),2.46,.58,2)
cyl(black,(0,0,-3.14),2.09,.26,2)
cyl(chrome,(0,0,-3.64),1.38,1.21,2)
for x in (-.71,.71):cyl(chrome,(x,0,-2.1),.46,3.08,2)
group('Ram',(4.12,6.84,-5))
# Telescopic shaft ends inside the drive at full extension. Rear segment is nested at rest.
cyl(steel,(0,0,2.98),1.06,5.42,2)
box(black,(0,0,0),(2.9,2.79,2.8),.41)
box(paint,(.23,.94,0),(2.85,1.36,2.81),.32,taper=.83)
for i in range(4):
    x=(i-1.5)*.707
    box(steel,(x,.16,-1.46),(.69,1.71,1.09),.16)
    box(black,(x,-.69,-1.16),(.68,.99,1.1),.13)
box(steel,(-1.35,-.39,-.66),(.96,1.43,1.56),.21,(0,0,-32))
objects=[]
total=0
for limb,meshes in parts.items():
    coords=[];faces=[];uv=[]
    for mesh in meshes:
        mesh.verts.index_update();mesh.normal_update()
        offset=len(coords);coords.extend([v.co.copy() for v in mesh.verts])
        for f in mesh.faces:
            m=f.material_index; axis=max(range(3),key=lambda j:abs(f.normal[j]))
            u,v=[j for j in range(3) if j!=axis]
            if axis==0:u,v=2,1
            points=[l.vert.co for l in f.loops]
            def norm(j):
                a=[p[j] for p in points]
                return [(k-min(a))/max(.01,max(a)-min(a)) for k in a]
            for x,y in zip(norm(u),norm(v)):
                uv.append(((m%4+.031+.938*x)/4,1-(m//4+.031+.938*(1-y))/2))
            faces.append([l.vert.index+offset for l in f.loops])
        mesh.free()
    data=bpy.data.meshes.new(limb);data.from_pydata([swap@p for p in coords],[],faces);data.update()
    layer=data.uv_layers.new()
    for l,p in zip(layer.data,uv):l.uv=p
    data.materials.append(mat)
    obj=bpy.data.objects.new(limb,data);scene.collection.objects.link(obj)
    obj.location=swap@V(origins[limb]);objects.append(obj)
    if limb.startswith(('Shin','Thigh')):
        a=-1 if limb.endswith('L') else 1
        knee=V((a*2.045,3.62,-math.sqrt(3.22**2-2.62**2-.175**2)))
        hip=V((a*1.87,6.24,0));foot=V((a*2.22,1,0))
        u,v=(hip,knee) if limb.startswith('Thigh') else (knee,foot)
        obj.location=swap@u
        z=(swap@(u-v)).normalized()
        x=V((0,1,0)).cross(z).normalized()
        obj.rotation_euler=Matrix([x,z.cross(x),z]).transposed().to_euler()
    data.calc_loop_triangles();total+=len(data.loop_triangles)
    lo=np.min(np.array(coords),axis=0);hi=np.max(np.array(coords),axis=0)
    center=(lo+hi)*.5
    buf=bytearray(struct.pack('<HH6f',len(coords),len(data.loop_triangles),*center,*(hi-lo)))
    for p in coords:buf.extend(struct.pack('<3h',*[round((p[k]-center[k])*4096) for k in range(3)]))
    for tri in data.loop_triangles:
        assert tri.area>.000001
        for i in tri.loops:
            u,v=uv[i]
            buf.extend(struct.pack('<HBB',data.loops[i].vertex_index,round(u*255),round((1-v)*255)))
    module(limb,'"'+pack(buf)+'"')
    print(limb,len(coords),len(data.loop_triangles))
print('Triangles',total)
(build/'proxy.json').write_text(json.dumps(proxy))
# Save editable rigid segments with their pivots and packed textures before staging the photo.
for obj in objects:obj.select_set(True)
bpy.context.view_layer.objects.active=objects[0]
bpy.ops.export_scene.gltf(filepath=str(out/'D07.glb'),export_format='GLB',use_selection=True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out/'D07.blend'),compress=True)
if "--no-render" not in sys.argv:
    scene.render.engine='CYCLES';scene.cycles.samples=64;scene.cycles.use_denoising=False;scene.cycles.max_bounces=3
    scene.render.resolution_x=1000;scene.render.resolution_y=1080;scene.render.resolution_percentage=100
    scene.world=bpy.data.worlds.new('Hangar');scene.world.use_nodes=True
    scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.21,.24,.31,1)
    scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast'
    bpy.ops.mesh.primitive_plane_add(size=400,location=(0,0,-.014))
    floor=bpy.data.materials.new('Floor');floor.diffuse_color=(.085,.105,.13,1);bpy.context.object.data.materials.append(floor)
    def aim(obj,tgt=(0,0,6.2)):obj.rotation_euler=(V(tgt)-obj.location).to_track_quat('-Z','Y').to_euler()
    for loc,power,size,color in [((6,8,20),2400,9,(1,.84,.71)),((-9,3,11),1500,8,(.68,.82,1)),((4,-9,14),3400,6,(.78,.89,1)),((-8,-7,7),880,6,(1,.45,.21))]:
        bpy.ops.object.light_add(type='AREA',location=loc);o=bpy.context.object;aim(o);o.data.energy=power;o.data.shape='DISK';o.data.size=size;o.data.color=color
    bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam
    cam.data.type='ORTHO';cam.data.ortho_scale=17.6
    scene.render.image_settings.file_format='JPEG';scene.render.image_settings.quality=92
    for name,loc in [('D07',(-14,29,14)),('D07-back',(15,-31,15))]:
        cam.location=loc;aim(cam,(0,.94,6.15));scene.render.filepath=str(root/'docs'/(name+'.jpg'))
        bpy.ops.render.render(write_still=True)
