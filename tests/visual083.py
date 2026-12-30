"""Exercise the atlas, silhouette changes and unchanged pivots from serialized places."""
from pathlib import Path
from base64 import b64decode
from xml.etree import ElementTree as ET
import json,struct,hashlib
from PIL import Image
import numpy as np
exec(Path('tests/check_place.py').read_text().split('sources,instances,current=inspect')[0])
_,_,model=inspect(place)
prev,_,old=inspect(Path('dist/Mechfight-v0.8.2.rbxl').read_bytes())
for n in (b'Enamel',b'Strip1',b'Strip2',b'Strip3',b'Strip4'):
    assert model[n]!=old[n]
for n in ('D07_ORM','D07_Normal','D07_Paint'):
    m=Image.open('build/'+n+'.png')
    assert m.size==(1024,512)
    assert any(abs(lo-hi)>(45 if n=='D07_Normal' else 150) for lo,hi in m.getextrema())
# The earlier client should have the exact same input handlers and recoil curves.
pilot=next(u for u in prev if b'local function camera(dt,d,a,view' in u)
src=Path('src/Pilot.client.luau').read_bytes()
# Strip E integration only. All other inputs, predictions and recoil must still match.
src=b''.join(x for x in src.splitlines(True) if not any(token in x for token in (b'elseif key==K.E then',b"if k=='lift' then",b"elseif k=='hurl' then")))
for token in (b' and not g.a.carry',b'held.grab or ',b'grab=held.grab==true,',b'held.grab=nil;'):
    src=src.replace(token,b'')
src=src.replace(b'if key==K.V and not g.result then',b'if key==K.V then')
src=b''.join(x for x in src.splitlines(True) if b'ui:shot()' not in x)
for start,stop in [(b'Input.InputBegan:Connect',b'local cameraClearance'),(b'local function steering',b'local enemy08'),(b'local function event(',b'local occluded=')]:
    assert src[src.index(start):src.index(stop)]==pilot[pilot.index(start):pilot.index(stop)]
r=ET.parse('build/inspect.rbxlx')
foundry=next(i for i in r.findall(".//Item") if i.findtext('Properties/string[@name="Name"]')=='Foundry07')
joints={i.findtext('Properties/string[@name="Name"]'):tuple(float(x.text) for x in next(o for o in i.findall('Item') if o.findtext('Properties/string[@name="Name"]')=='Joint').find('Properties/CoordinateFrame')[:3]) for i in foundry.findall('Item')}
assert joints['Head']==(0,11.5,47.78) and joints['Hull']==(0,8.7,48)
assert joints['Gun']==(-4.12,6.72,48) and joints['Drive']==(4.12,6.72,48)
def decode(k):
    data=b64decode(json.loads(model[k.encode()][7:]))
    nv,nt,*info=struct.unpack_from('<HH6f',data)
    assert nv and 0<nt<10000 and len(data)==28+6*nv+12*nt and min(info[3:])>0
    p=np.frombuffer(data,dtype='<i2',count=3*nv,offset=28).reshape((-1,3)).astype(float)/4096
    assert np.max(abs(np.ptp(p,axis=0)-info[3:]))<.0004,k
    tr=np.frombuffer(data,dtype='<u2',offset=28+6*nv).reshape((-1,6))[:,::2]
    a,b,c=p[tr].transpose(1,0,2)
    assert np.all(np.linalg.norm(np.cross(b-a,c-a),axis=1)>1e-6),k
    return nt
keys=set()
for n in joints:
    codes=['M02','M03','M04'] if n in ('Drive','Ram') else ['R02','R03','R04'] if n in ('Gun','Rotor') else ['H09','L03','S14']
    for k in [n]+[c+'_'+n for c in codes]:
        assert model[k.encode()]!=old[k.encode()]
        keys.add(k)
for n in ['Hull','Head','ArmL','ArmR','ShinL','ShinR']:
    variants=['VK%d_%s'%(r,n) for r in range(1,4)]
    assert len(set(model[k.encode()] for k in variants+[n]))==4
    keys.update(variants)
keys.update('Clamp EscapePod Freight Gauntlet Bracer Freighter Marine Greave ServoArm ServoBase Kit Manifold Fracture Shrapnel Pallet Console Hoist PowerUnit ToolChest Truss'.split())
counts={k:decode(k) for k in keys}
assert len(counts)==94 and counts['EscapePod']>4000
assert b'Placard' not in model[b'CargoDeck'] and b'RETROFIT' not in model[b'CargoDeck']
assert r.find(".//Item[@class='ReplicatedFirst']/Item[@class='LocalScript']") is not None
print("PASS all",len(counts),"embedded meshes, nondegenerate quantized triangles, largest",max(counts.values()),"triangles")
print("PASS new PBR streams, unchanged pilot input, effects, steering and equipment anchors")
