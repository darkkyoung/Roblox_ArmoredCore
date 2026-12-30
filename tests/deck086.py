"""Trace the runtime layout that is not present in the Studio edit tree."""
from pathlib import Path
import subprocess,struct,json,base64
import numpy as np
from collections import Counter
exec(Path('tests/check_place.py').read_text().split('sources,instances,current=inspect')[0])
_,_,prior=inspect(Path('dist/Mechfight-v0.8.5.rbxl').read_bytes())
source,_,now=inspect(Path('dist/Mechfight-v0.8.6.rbxl').read_bytes())
codes='Bulkhead Breach Strafe Loom Dam Carcass Husk Peel CraneFall Shear Seal'.split()
assert set(now)-set(prior)=={x.encode() for x in codes} and not set(prior)-set(now)
for name,value in prior.items():
    if name in (b'CargoDeck',b'Prologue'):continue
    assert now[name].replace(b'0.8.6',b'0.8.5')==value,name
a=prior[b'Prologue'].decode().splitlines()
b=now[b'Prologue'].decode().splitlines()
assert [s for s in a if 'deck.leaks' not in s]==[s for s in b if 'Deck.damage(' not in s and "local focus=stage=='foot'" not in s]
print('PASS preserved gameplay, collision geometry, arsenal, ship encounters and cinematic timeline')
def tree_name(x):return x.findtext('Properties/string[@name="Name"]')
doc=ET.parse('build/inspect.rbxlx')
base=next(x for x in doc.iter('Item') if tree_name(x)=='Foundry07')
def position(node):
    return 'v('+','.join(p.text for p in node.find('Properties/CoordinateFrame')[:3])+')'
joints=[];sensors=[]
for limb in base.findall('Item'):
    for p in limb.findall('Item'):
        if tree_name(p)=='Joint':joints.append((tree_name(limb),position(p)))
        if tree_name(p)=='Sensor':sensors.append(position(p))
assert len(joints)==14 and len(sensors)==4
names=codes+'EscapePod Fracture Manifold Shrapnel Freighter Clamp Freight Pallet Console Truss Hoist PowerUnit ToolChest ServoArm ServoBase'.split()+[k for k,p in joints]
meta={}
def txt(path):return Path('tests',path+'.luau').read_text()+'\n'
code=txt('stubs')+txt('pose_math')+txt('presentation').split('local function make()')[0].replace('local rs=services.ReplicatedStorage','local modules={}\nlocal rs=services.ReplicatedStorage')
code+='local meshes={}\n'
for k in names:
    key=k.encode()
    data=base64.b64decode(json.loads(now[key][7:]))
    nv,nt,*m=struct.unpack_from('<HH6f',data)
    xyz=np.frombuffer(data,dtype='<i2',count=3*nv,offset=28).reshape(-1,3)/4096+m[:3]
    tris=np.frombuffer(data,dtype='<u2',offset=28+6*nv).reshape(nt,6)[:,::2]
    x,y,z=xyz[tris].transpose(1,0,2)
    assert (np.linalg.norm(np.cross(y-x,z-x),axis=1)>1e-6).all(),k
    assert 0<nt<10000 and np.max(np.abs(np.ptp(xyz,axis=0)-m[3:]))<.0004
    if k in codes:
        lo,hi=xyz.min(0)*4,xyz.max(0)*4
        print(k,nt,lo.round(2),hi.round(2))
        if k=='Loom':assert lo[1]+30.754>20
        if k=='Peel':assert hi[1]<.7
        if k in ['Carcass','Husk']:assert max(abs(lo[0]),hi[0],abs(lo[2]),hi[2])<8.2
        if k in ['Bulkhead','Breach']:assert hi[2]<3.35 and hi[0]<=20.01
    meta[k]=nt
    code+='meshes.'+k+'={v(%s,%s,%s),v(%s,%s,%s)}\n'%tuple(m)
code+='local joints={'+','.join(k+'='+p for k,p in joints)+'}\nlocal sensors={'+','.join(sensors)+'}\n'
code+=txt('trace086').split('local function build(')[0]
code+="local M=require('./ShipMotor')\n"
for var,module in [('D',now[b'Distress']),('previous',prior[b'CargoDeck']),('current',now[b'CargoDeck']),('noImage',now[b'CargoDeck'])]:
    code+='local '+var+'=(function()\n'+module.decode()+'\nend)()\n'
code+='local function build('+txt('trace086').split('local function build(')[1]
Path('build/trace086.luau').write_text(code)
text=subprocess.check_output(['luau','build/trace086.luau'],text=True)
mask=next(line.split('\t')[2] for line in text.splitlines() if line.startswith('MASK'))
Path('build/soot086.rgba').write_bytes(bytes.fromhex(mask))
text='\n'.join(line for line in text.splitlines() if not line.startswith('MASK'))
Path('build/Deck086.tsv').write_text(text)
report={}
for version in ['085','086']:
    rows=[r.split('\t') for r in text.splitlines() if r.split('\t')[1]==version]
    parts=[p for p in rows if p[0]=='P']
    instances=Counter(p[3] for p in parts if p[3]!='.')
    lights=[p for p in rows if p[0]=='L']
    emitters=next(int(p[2]) for p in rows if p[0]=='E')
    if version=='086':
        assert instances['Breach']==7 and instances['Loom']==8 and instances['Dam']==1
        assert instances['CraneFall']==1 and instances['Shear']==3 and instances['Seal']==5
        assert instances['Husk']==instances['Carcass']==2 and instances['EscapePod']==6
    count=sum(meta[n]*i for n,i in instances.items())
    print(version,instances)
    report[version]={'parts':len(parts),'lights':len(lights),'mesh_triangles':count,'emitters':emitters,
                    'mesh_parts':sum(instances.values())}
banks,active,rate=next(map(int,r[2:]) for r in rows if r[0]=='A')
report['086'].update(controlled_lights=banks,peak_controlled=active,peak_rate=rate)
print(report)
Path('build/stats086.json').write_text(json.dumps(report,indent=2))
assert report['086']['parts']<report['085']['parts'] and report['086']['mesh_triangles']<report['085']['mesh_triangles']
print('PASS two runtime maps, partial fittings, BASIC, image budget failure, four checkpoints, route arrows, 201 samples and bounded smoke')
