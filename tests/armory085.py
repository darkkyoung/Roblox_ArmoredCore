"""Inspect real place bytes rather than Blender's object statistics."""
from pathlib import Path
import numpy as np
import csv, json, math
from base64 import b64decode
from itertools import product

exec(Path('tests/check_place.py').read_text().split('sources,instances,current=inspect')[0])
src,_,current=inspect(Path('dist/Mechfight-v0.8.5.rbxl').read_bytes())
latest,_,shipped=inspect(place)
previous,_,old=inspect(Path('dist/Mechfight-v0.8.4.rbxl').read_bytes())
assert old.keys()==current.keys()
for key in (b'CargoDeck',b'Prologue'):
    assert current[key]==old[key]
for f in Path('src').glob('*.luau'):
    data=f.read_bytes()
    assert data in latest,f
    if f.name=='Pilot.client.luau':
        body=next(s for s in src if b'local function camera(dt,d,a,view' in s)
    elif f.stem in ('CargoDeck','Prologue','Flight','Panel','Rig','Distress','DuelNet','DuelHub'):
        body=current[f.stem.encode()]
    else:
        body=data.replace(b'0.8.8',b'0.8.5')
    assert body in src,f
    if f.stem not in ('Brawler','Panel'):
        assert body.replace(b'0.8.5',b'0.8.4') in previous,f
print('PASS historical armory comparison, current embedded sources and unchanged gameplay modules')
def raw(model,name):
    return b64decode(json.loads(model[name.encode()][7:]))
def decode(model,name):
    data=raw(model,name)
    nv,nt,*m=unpack_from('<HH6f',data)
    p=np.frombuffer(data,dtype='<i2',offset=28,count=3*nv).reshape(-1,3)/4096+m[:3]
    t=np.frombuffer(data,dtype='<u2',offset=28+nv*6).reshape(nt,6)
    return p,t[:,::2],t[:,1::2]

def atlas(model):
    return np.frombuffer(b''.join(raw(model,'Strip'+str(i)) for i in range(1,5)),dtype='u1').reshape(512,1024)
paint=atlas(current)
delta=paint!=atlas(old)
assert old[b'Enamel']==current[b'Enamel']
assert delta.any() and not delta[:260].any() and not delta[:,:42].any() and not delta[:,252:].any()
for i,n in product(range(1,4),['Head','Hull','ArmL','ArmR','ShinL','ShinR']):
    k='VK%d_%s'%(i,n)
    for a,b in zip(decode(current,k)[:2],decode(old,k)[:2]):assert np.array_equal(a,b),k

frames=['L03','D07','H09','S14']
melee=['M0%d'%i for i in range(1,5)]
ranged=['R0%d'%i for i in range(1,5)]
def keys(f):
    pref='' if f in ('D07','M01','R01') else f+'_'
    limbs=['Hull','Head']+[x+y for x in ['Arm','Thigh','Shin','Boot'] for y in 'LR']
    if f in melee:limbs=['Drive','Ram']
    if f in ranged:limbs=['Gun','Rotor']
    return [pref+n for n in limbs]
def counts(model):
    d={}
    for f in frames+melee+ranged:
        blocks=[raw(model,n) for n in keys(f)]
        d[f]=np.sum([[*unpack_from('<HH',u),len(u)] for u in blocks],axis=0)
    return d
for f in frames+melee+ranged:
    for k in keys(f):assert shipped[k.encode()]==current[k.encode()]
for k in (b'Enamel',b'Strip1',b'Strip2',b'Strip3',b'Strip4'):assert shipped[k]==current[k]
before,after=map(counts,[old,current])
for f in frames+melee+ranged:
    print(f,'vertices / triangles / packed bytes',before[f],after[f])
    if f in frames:assert (before[f]>after[f]).all(),f
rows=[]
for combination in product(frames,melee,ranged):
    prev,now=[sum(d[f] for f in combination) for d in [before,after]]
    assert (prev>now).all(),(combination,prev,now)
    drop=(prev[1]-now[1])*100/prev[1]
    rows.append([*combination,prev[1],now[1],round(drop,2),prev[0],now[0],prev[2],now[2]])
assert len(rows)==64
with Path('build/Armory085.csv').open('w',newline='') as out:
    w=csv.writer(out,lineterminator='\n')
    w.writerow(['frame','melee','ranged','triangles_084','triangles_085','reduction_pct','vertices_084','vertices_085','mesh_bytes_084','mesh_bytes_085'])
    w.writerows(rows)
metrics=np.array([r[3:] for r in rows])
print('PASS 64 reductions, means',metrics.mean(0),'min/max %',metrics[:,2].min(),metrics[:,2].max())
print('Largest mesh before/after',*[max(len(decode(model,n)[1]) for code in frames+melee+ranged for n in keys(code)) for model in [old,current]])
def position(k,n):
    if k in melee:return np.array([0,0,-5.4 if k=='M03' else -5]) if n.endswith('Ram') else np.zeros(3)
    return np.array([0,0,-3.17]) if n.endswith('Rotor') else np.zeros(3)
def project(k,xyz,guard):
    # Rig:draw and Pilot.camera, zero speed and no hit, recoil or pitch.
    gun=k in ranged
    side=-1 if gun else 1
    origin=np.array([side*(4.25-.91*guard),-4.72+1.76*guard,-1.08-1.17*guard])
    if gun:
        origin+=[0,.24+.6*guard,0]
        x,y=.075+.54*.29*guard,-.052-.15*guard
    else:
        origin+=[-.62*.29*guard,.12,0]
        x,y=.045+.8*.29*guard,.1+.27*.29*guard
    c,s=math.cos,math.sin
    rot=np.array([[1,0,0],[0,c(x),-s(x)],[0,s(x),c(x)]])@np.array([[c(y),0,s(y)],[0,1,0],[-s(y),0,c(y)]])
    p=xyz@rot.T+origin-[0,-.3,-1.58]
    # All vertices must stay on the same side even behind the camera.
    assert (p[:,0]*side>0).all()
    p=p[p[:,2]<-.01]
    return p[:,:2]/(-p[:,2:3]*math.tan(math.radians(79/2)))*[9/16,1]
for i,k in enumerate(melee+ranged):
    first,second=keys(k)
    n=first if k in ('M03','R01') else second
    p,tr,uv=decode(current,n)
    u=(uv&255)*(1024/255)
    v=(uv>>8)*(512/255)
    x,y=42+106*(i%2),260+50*(i//2)
    face=((u>=x)&(u<x+104)&(v>=y)&(v<y+48)).all(axis=1)
    assert face.sum()==6,(k,face.sum())
    assert np.count_nonzero(paint[y:y+48,x:x+104]==30)>300
    xyz=p[tr[face]]
    a,b,c=xyz.transpose(1,0,2)
    assert (np.cross(b-a,c-a)[:,1]>0).all(),k
    assert np.corrcoef(xyz[:,:,0].ravel(),u[face].ravel())[0,1]>.999,k
    assert np.corrcoef(xyz[:,:,2].ravel(),v[face].ravel())[0,1]>.999,k
    mark=project(k,xyz.reshape(-1,3)+position(k,n),0)
    assert np.max(abs(mark))<.96,(k,mark)
    # The HUD is up to 240 scaled pixels wide per side. On narrower
    # screens the outer edge of a tool can crop, but not underneath a gauge.
    for width,height in [(854,480),(960,720),(1366,768),(1704,700),(1920,1080),(2560,1440)]:
        scale=max(.4,min(width/1040,height/665,1.33))
        nearest=abs(mark[:,0]).min()*height*(16/9)*.5
        assert nearest>240*scale,(k,width,height,nearest)
    points=np.concatenate([decode(current,l)[0]+position(k,l) for l in keys(k)])
    if k in ranged:
        assert abs(points[:,2].min()+[7.42,7.76,6.72,6.4][i-4])<.0003,k
    # Every vertex must stay on its own side of the sightline, including
    # the edges of the raised guard at rest. No clipping to screen bounds.
    gap=min(abs(project(k,points,g)[:,0]).min() for g in np.linspace(0,1,11))
    assert gap>.01,(k,gap)
    print(k,'max ID extent',round(abs(mark).max(),4),'min horizontal clearance as fraction of half width',round(gap,4))
print('PASS eight outward and upright stamps, optics, all four tip distances and centered eye line')
