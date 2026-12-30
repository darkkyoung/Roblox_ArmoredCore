"""Blender 4.3. Build editable, instanced sets, pack PBR, then export evaluated triangular meshes."""
import bpy,bmesh,sys,math,random,struct,base64
from pathlib import Path
from mathutils import Matrix,Vector
sys.path.insert(0,str(Path('tools').absolute()))
from arena_data import layouts,ground,lua,out
from math import pi,cos,sin
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.name='MECHFIGHT • Arena studies'
mat=bpy.data.materials.new('MF | Kiln / shared atlas')
mat.use_nodes=True
nodes=mat.node_tree.nodes;link=mat.node_tree.links.new
shader=nodes.get('Principled BSDF')
for i,(name,target) in enumerate(zip(['Color','Roughness','Metalness','Normal'],['Base Color','Roughness','Metallic','Normal'])):
    tex=nodes.new('ShaderNodeTexImage');tex.location=(-680,520-i*340)
    tex.image=bpy.data.images.load(str((out/(name+'.png')).absolute()))
    if i:tex.image.colorspace_settings.name='Non-Color'
    tex.image.pack();src=tex.outputs[0]
    if i==3:
        bump=nodes.new('ShaderNodeNormalMap');bump.location=(-335,-318);link(src,bump.inputs['Color']);src=bump.outputs[0]
    link(src,shader.inputs[target])
vtx=[];faces=[];colors=[]
def point(x,y,z):return (x,-z,y)
def poly(pairs,idx,tile):
    offset=len(vtx);vtx.extend([point(*p) for p in pairs])
    for face in idx:
        faces.append([j+offset for j in face]);colors.append(tile)
def section(x,y,z,w,h,d,tile,tip=1,b=.09,dx=0,dz=0):
    # chamfered industrial castings
    p=[]
    for layer in range(2):
        width=w/2*(tip if layer else 1);dep=d/2*(tip if layer else 1)
        cut=min(width,dep)*b
        for u,v in [(-width+cut,-dep),(width-cut,-dep),(width,-dep+cut),(width,dep-cut),(width-cut,dep),(-width+cut,dep),(-width,dep-cut),(-width,-dep+cut)]:
            p.append((x+u+dx*layer,y+h*(layer-.5),z+v+dz*layer))
    poly(p,[list(range(8)),list(range(15,7,-1))]+[[j,j+8,8+(j+1)%8,(j+1)%8] for j in range(8)],tile)
def box(x,y,z,w,h,d,tile,ang=0):
    p=[(x+u*cos(ang)+v*sin(ang),y+k,z+v*cos(ang)-u*sin(ang)) for k in (-h/2,h/2) for u,v in [(-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2)]]
    poly(p,[[0,1,2,3],[7,6,5,4],[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0]],tile)
def cyl(x,y,z,r,h,tile,top=1,n=12,axis=1):
    p=[]
    for k in [0,1]:
        for j in range(n):
            a=j*2*pi/n;u=r*cos(a)*(top if k else 1);v=r*sin(a)*(top if k else 1);l=h*(k-.5)
            p.append((x+u,y+l,z+v) if axis==1 else (x+l,y-u,z+v) if axis==0 else (x+u,y-v,z+l))
    poly(p,[list(range(n)),list(range(n*2-1,n-1,-1))]+[[j,j+n,n+(j+1)%n,(j+1)%n] for j in range(n)],tile)
def brace(a,b,w,t):
    v=Vector(b)-Vector(a);pos=(Vector(a)+Vector(b))/2;rot=Vector((0,1,0)).rotation_difference(v)
    poly([tuple(rot@Vector((x*w/2,k*v.length/2,z*w/2))+pos) for k in [-1,1] for x,z in [(-1,-1),(1,-1),(1,1),(-1,1)]],[[0,1,2,3],[7,6,5,4],[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0]],t)
assets={}
def save(name,export=True):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vtx,[],faces);mesh.update();mesh.materials.append(mat)
    uv=mesh.uv_layers.new(name='Atlas')
    for face,t in zip(mesh.polygons,colors):
        axis=max(range(3),key=lambda i:abs(face.normal[i]))
        a,b=[k for k in range(3) if k!=axis]
        ps=[vtx[j] for j in face.vertices]
        def norm(p,i):
            mn=min(v[i] for v in ps);mx=max(v[i] for v in ps)
            return (p[i]-mn)/max(.00001,mx-mn)
        for idx,p in zip(face.loop_indices,ps):
            # Continuous UV across each pair of terrain triangles.
            if name.startswith('Ground') and t in (9,11,13,0):
                f=face.index//2
                if f<len(rows)*20-20:
                    tri=face.index%2
                    u,v=([(0,0),(0,1),(1,0)] if tri==0 else [(1,0),(0,1),(1,1)])[idx-face.loop_start]
                else:u,v=norm(p,a),norm(p,b)
            else:u,v=norm(p,a),norm(p,b)
            uv.data[idx].uv=((t%4+.023+.954*u)/4,1-(t//4+.023+.954*(1-v))/4)
    bm=bmesh.new();bm.from_mesh(mesh)
    bmesh.ops.triangulate(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free();mesh.update()
    lo=[min(p[i] for p in vtx) for i in range(3)]
    size=[max(p[i] for p in vtx)-lo[i] for i in range(3)]
    assert min(size)>0 and len(mesh.polygons)<20000,(name,size)
    for v in mesh.vertices:v.co=tuple((v.co[i]-lo[i])/size[i]-.5 for i in range(3))
    mesh.update()
    vtx.clear();faces.clear();colors.clear()
    assets[name]=mesh
    if not export:return
    buf=bytearray(struct.pack('<HHffffff',len(mesh.vertices),len(mesh.polygons),0,0,0,1,1,1))
    for v in mesh.vertices:
        buf.extend(struct.pack('<hhh',*[round(a*4096) for a in (v.co.x,v.co.z,-v.co.y)]))
    for f in mesh.polygons:
        for i in f.loop_indices:
            u,v=mesh.uv_layers[0].data[i].uv
            buf.extend(struct.pack('<HBB',mesh.loops[i].vertex_index,round(u*255),round((1-v)*255)))
    Path('build/Field_'+name+'.luau').write_text('return "'+base64.b64encode(buf).decode()+'"\n')
    print(name,len(mesh.polygons))
def pod(x,y,z,t):
    section(x,y,z,14,7,7,t,1,.07)
    for s in (-1,1):
        for i in range(-5,6):
            box(x+i*1.12,y,z+s*3.55,.37,6.2,.23,t if i%3 else 0)
        for k in (-1,1):
            box(x,y+k*3.43,z+s*3.6,14,.41,.42,1)
            box(x+s*6.94,y,z+k*3.45,.5,7,.5,6)
            box(x+s*7.02,y,z+k*1.36,.29,6.4,.22,6)
        box(x,y+1.54,z+s*3.74,7,1.4,.16,4 if t==2 else 6)
        box(x+s*7.08,y+1,z,.24,1.45,5,4 if t==2 else 1)
    for k in (-1,1):box(x,y+3.54,z+k*2,12,.15,.7,1)
pod(0,0,0,2);save('Box')
for k,t in enumerate([3,5,0]):pod(0,7.25*k,0,t)
save('Stack')
# Alternate stack has perpendicular doors
for k,t in enumerate([5,0]):pod(0,7.25*k,0,t)
vtx[:]=[(p[1],-p[0],p[2]) for p in vtx];save('StackB')
section(0,0,0,15,12,11,0,.96)
for y in [-5,5]:section(0,y,0,16,1.27,12,1)
for s in [-1,1]:
    for d in [-1,1]:
        box(6*s,0,d*5.6,1.1,12.4,.9,6);box(d*7.55,3.6,0,.45,1.2,9.8,4)
    box(0,3.6,5.7*s,11,1.2,.51,4)
    box(0,.4,5.75*s,6.4,3,.54,14)
    box(0,2.52,6*s,4,.44,.35,2)
for x in [-4,4]:cyl(x,6,0,2.8,1,6,n=16);cyl(x,6.57,0,2,.34,1)
save('Mold')
section(0,0,0,13,5,15,1,.81)
for z in [-3.8,3.8]:
    cyl(0,7,z,3.58,12,0)
    for y in [2,8,12]:cyl(0,y,z,3.88,1.12,7)
    cyl(0,14,z,2.6,3,6)
for s in [-1,1]:
    section(5*s,7,0,2.4,14,13,0,.85)
    box(s*6.23,7,0,.3,3,10,14);box(5*s,14,0,2.1,.52,10,4)
save('Pump')
box(0,0,0,1,4,12,0);box(0,2,0,1.5,.46,12,6)
for i in [-1,1]:box(i*.65,1.33,0,.28,.8,10,4)
save('Seam')
box(0,13,0,15,33,2,1)
for i in [-1,1]:
    for y in [2,11,23,30]:box(0,y,i*1.1,15,.54,1.08,7 if y==11 else 6)
    for x in [-6,6]:section(x,14,i*1.4,1.9,33,2.3,0)
    for j in range(3):cyl(0,5+j*1.64,i*1.64,.69,15,3 if j==1 else 6,n=8,axis=0)
    box(0,19,i*1.21,9,6,.55,14)
    box(0,22,i*1.7,8,.72,.65,6)
save('FoundryWall')
section(0,7,0,24,20,6,3,.88)
box(0,5,3.22,18,12,2,1);box(0,5,4.28,16,9,.7,15)
for s in [-1,1]:
    cyl(10*s,9,3.5,1.43,21,6)
    for j in [3,13,17]:cyl(10*s,j,3.5,1.64,1,7)
for i in range(13):box((i-6)*1.26,10,5,.34,4+sin(i),1,1)
for y in [12,16]:box(0,y,3.68,21,1.8,3,0)
box(0,14,4,18,1.53,2.6,4)
save('Furnace')
for i in range(72):
    a=i*2*pi/72
    box(24*sin(a),0,24*cos(a),1.93,.05,.48,6 if i%6==0 else 2,a)
    if i%6==0:box(22*sin(a),0,22*cos(a),.47,.05,2.8,6,a)
save('Ring')
def truss(y):
    for s in [-1,1]:
        for k in [-1,1]:box(0,y+3*k,4*s,120,1.13,1.35,7)
        for i in range(16):brace((-60+i*7.5,y+3*(-1)**i,4*s),(-60+(i+1)*7.5,y-3*(-1)**i,4*s),.84,0)
    for x in range(-57,58,9):box(x,y-3,0,.88,.81,8,6)
truss(0);save('Truss')
truss(43)
for s in [-1,1]:
    for k in [-1,1]:brace((55*s,0,6*k),(48*s,43,3*k),3,7)
    section(54*s,2,0,11,6,14,1,.8)
box(14,41,0,19,6,12,2);box(12,36,0,11,6,8,0)
for x in [10,17]:cyl(x,28,0,.37,18,6)
box(13,19,0,13,3,4,4)
save('Gantry')
section(0,0,0,164,27,37,0,.91,.31)
section(0,18,0,135,13,32,5,.82,.34)
for i in range(-6,7):
    for s in [-1,1]:
        box(i*10,7,18*s,8,6,2,14)
        box(i*10,14,16*s,6,1.1,2,2)
        box(i*10,-5,18*s,3,12,3,6)
save('Hull')
for name,stone,cap in [('Outcrop',8,9),('Ice',10,11)]:
    for i,(x,z,h,r) in enumerate([(0,0,16,8),(-5,3,9,4),(4,-3,12,4),(4,4,7,4),(-4,-5,9,3.4)]):
        section(x,h/2,z,2*r,h,2*r,stone,.78,.59,1.1,-.8)
        section(x+1.1,h+.56,z-.8,1.62*r,1.35,1.62*r,cap,.72,.54,.3,-.1)
    save(name)
section(0,4,0,23,9,17,12,.9,.38)
section(0,10,0,22,4,17,5,1,.32);section(0,12.3,0,23,1.1,17.5,11,.95,.31)
for s in (-1,1):
    box(0,6,s*8.17,14,2.3,1.5,1);box(0,6,s*8.98,11,.59,.15,2)
    box(s*10.64,6,0,1.12,4,6,14)
    for k in (-1,1):box(6*k,5,s*8.3,1.5,10,1.6,6)
for x in (-4,4):box(x,12.9,0,5,.6,6,14)
save('Bunker')
cyl(0,5,0,12,10,12,.86)
cyl(0,14,0,6,15,5)
for y in (8,18,21):cyl(0,y,0,8,2,6)
for j in range(7):
    a,b=-.57+j*.3,-.57+(j+1)*.3
    cyl(0,30+7.6*(sin(a)+sin(b)),0,15*cos(a),15.2*(sin(b)-sin(a)),11 if j%2 else 6,cos(b)/cos(a),16)
save('Radar')
cyl(0,7,0,6,14,7)
for y in [2,10,13]:cyl(0,y,0,6.4,1.23,1)
cyl(0,15,0,6,3,6,.59)
for k in [-1,1]:cyl(6*k,7,0,.65,14,6)
save('Silo')
section(0,5,0,21,10,15,0,.94);section(0,14,0,13,10,10,7,1.6)
for s in [-1,1]:
    box(0,5,7.6*s,15,6,.77,14)
    for x in [-8,8]:brace((x,0,6*s),(x*1.16,18,6*s),1.44,6)
section(0,19,0,23,2,18,1);box(0,20,0,18,.7,12,14)
save('Crusher')
cyl(0,24,0,4,50,6)
for i in range(8):cyl(0,4+i*5,0,7,3,3,.62)
for s in [-1,1]:
    for k in [-1,1]:brace((14*s,0,14*k),(5*s,62,5*k),2.7,7)
    for j in range(6):
        u=14-1.5*j
        brace((-u,10*j,u*s),(u-1.5,10*j+10,(u-1.5)*s),1.4,6)
for y in [23,45,60]:section(0,y,0,34-y*.29,3,34-y*.29,0)
section(0,65,0,14,9,14,7,.86);save('Drill')
maps=layouts()
for m in maps:
    idx=m['id'];rows=m['rows'];cols=m['cols'];step=m['step'];depth=m['depth']
    def pt(j,i):
        row=rows[j]
        return (row[0]+(row[1]-row[0])*i/cols,row[i+2],j*step-depth)
    for j in range(len(rows)-1):
        for i in range(cols):
            t=[13,0,9,11][idx-1]
            if idx==2 and i<4:t=13
            if idx==4 and i>=16:t=12
            poly([pt(j,i),pt(j,i+1),pt(j+1,i),pt(j+1,i+1)],[[0,2,1],[1,2,3]],t)
    # Close the rim all the way to the scenery base, including sloped banks.
    rim=([pt(0,i) for i in range(cols)]+[pt(j,cols) for j in range(len(rows)-1)]+
         [pt(len(rows)-1,i) for i in range(cols,0,-1)]+[pt(j,0) for j in range(len(rows)-1,0,-1)])
    for a,b in zip(rim,rim[1:]+rim[:1]):
        bottom=-15 if idx==2 else -3
        poly([a,b,(b[0],bottom,b[2]),(a[0],bottom,a[2])],[[0,1,2,3]],[0,1,8,10][idx-1])
    # Mark the haulage lane with long paired inlaid strips and breaks.
    if idx<3:
        for s in (-1,1):
            for z in range(-int(depth)+3,int(depth)-2,6):
                for b,t,w in [(0,1,1.05),(.44,6,.13),(-.44,6,.13),(2,2,.31)]:
                    if t==2 and z%24==3:continue
                    x=s*(14+b)
                    # The quay ramp can cross a lane. Drape each marking over the deck.
                    pts=[(x+u,ground(m,x+u,z+k)+(.045 if b==0 else .075),z+k)
                         for u,k in [(-w/2,-2.94),(w/2,-2.94),(w/2,2.94),(-w/2,2.94)]]
                    poly(pts,[[0,3,2,1]],t)
    size=[max(p[i] for p in vtx)-min(p[i] for p in vtx) for i in range(3)]
    center=[min(p[i] for p in vtx)+size[i]*.5 for i in range(3)]
    if size[2]==0:raise RuntimeError('zero thickness')
    spec=['Ground'+str(idx),center[0],center[2],-center[1],size[0],size[2],size[1],0]
    m['floor']=spec
    save(spec[0])
    col=bpy.data.collections.new('0%d | '%idx+m['name']);scene.collection.children.link(col)
    items=[spec]+m['props']+[[q['key'],q['x'],(q['lo']+q['hi'])/2,q['z'],2*q['w'],q['hi']-q['lo'],2*q['d'],0] for q in m['boxes']]
    for key,x,y,z,w,h,d,ang in items:
        o=bpy.data.objects.new(key,assets[key]);col.objects.link(o)
        o.location=(x+((idx-1)%2)*430,-z-((idx-1)//2)*430,y);o.scale=(w,d,h);o.rotation_euler.z=ang
    if idx>=3:
        # Survey render equivalents of the low exterior slabs in FieldView.
        box(0,-3.85,0,416,6,416,9 if idx==3 else 11)
        save('SurveyBase'+str(idx),export=False)
        key='SurveyBase'+str(idx)
        o=bpy.data.objects.new(key,assets[key]);col.objects.link(o)
        o.location=(((idx-1)%2)*430,-430,-3.85);o.scale=(416,416,6)
    for b in m['boxes']:b['hp']=int(b['hp'])
Path('build/ArenaData.luau').write_text('return '+lua(maps)+'\n')
sun=bpy.data.lights.new('Late sun','SUN');sun.energy=2.8;sun.angle=.18
o=bpy.data.objects.new('Late sun',sun);scene.collection.objects.link(o);o.rotation_euler=(.45,-.44,-.45)
scene.world=bpy.data.worlds.new('Haze');scene.world.color=(.35,.42,.52)
cam=bpy.data.cameras.new('Survey');cam.type='ORTHO';cam.ortho_scale=304
camob=bpy.data.objects.new('Survey',cam);scene.collection.objects.link(camob);scene.camera=camob
camob.location=(0,-166,360);camob.rotation_euler=(.43,0,0)
scene.render.engine='CYCLES';scene.cycles.use_denoising=False;scene.cycles.samples=5
scene.render.resolution_percentage=100;scene.render.resolution_x=960;scene.render.resolution_y=780
scene.render.image_settings.file_format='PNG'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str((out/'Mechfight-Arenas.blend').absolute()),compress=True)
if '--preview' in sys.argv:
    for i in range(4):
        camob.location=(430*(i%2),-430*(i//2)-166,360);cam.ortho_scale=212 if i==0 else 300
        scene.render.filepath=str((out/('Arena%d.png'%(i+1))).absolute())
        bpy.ops.render.render(write_still=True)
