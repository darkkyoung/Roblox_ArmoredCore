"""Verify Forge surface work and gameplay invariants on the shipped RBXL pair."""
import json
import struct
from base64 import b64decode
from pathlib import Path
import numpy as np

exec(Path('tests/check_place.py').read_text().split('sources,instances,current=inspect')[0])
sources,_,current=inspect(Path('dist/Mechfight-v0.8.4.rbxl').read_bytes())
previous,_,old=inspect(Path('dist/Mechfight-v0.8.3.rbxl').read_bytes())
for body in sources:
    if body not in current.values():
        assert body.replace(b'0.8.4',b'0.8.3') in previous
assert old.keys()==current.keys()
# Only skins, their simplified shells, the atlas rows, and version text may differ.
prefixes=('L03_','','H09_','S14_')
changed={p+n for p in prefixes for n in ('ArmL','ArmR','Head','Hull','ShinL','ShinR')}
changed.update(['M02_Ram','M04_Ram'])
for n in changed:assert current[n.encode()]!=old[n.encode()],n
allowed=changed|{'Shell_'+n for n in changed}|{'Strip3','Strip4'}
for key,source in current.items():
    if key.decode() not in allowed:
        assert source.replace(b'0.8.4',b'0.8.3')==old[key], key
    if key.startswith(b'Shell_'):
        assert b'C9BD99' not in source,key
assert all(s[0]!='C9BD99' for parts in json.loads(Path('build/proxy.json').read_bytes()).values() for s in parts)
print('PASS v0.8.4 archive',len(changed),'revised meshes, unmodified Varken, controls, combat and cinematics')

def raw(blob):
    return b64decode(json.loads(blob[7:]))

def atlas(data):
    pixels=b''.join(raw(data[f'Strip{i}'.encode()]) for i in range(1,5))
    return np.frombuffer(pixels,dtype='u1').reshape(512,1024)

paint=atlas(current)
delta=paint!=atlas(old)
# Slot 6 shares space with both factions' sensors. Preserve their filter margins.
assert delta.any() and not delta[:256].any() and not delta[:,:538].any() and not delta[:,768:].any()

def check_print(key,slot,side):
    data=raw(current[key.encode()])
    nv,nt=struct.unpack_from('<HH',data)
    p=np.frombuffer(data,dtype='<i2',count=3*nv,offset=28).reshape(-1,3).astype(float)/4096
    corners=np.frombuffer(data,dtype='<u2',offset=28+nv*6).reshape(nt,6)
    uv=corners[:,1::2]
    u=(uv&255)*(1024/255)
    v=(uv>>8)*(512/255)
    x=512+32+112*(slot%2)
    y=256+6+84*(slot//2)
    face=((u>=x)&(u<x+104)&(v>=y)&(v<y+76)).all(axis=1)
    assert face.sum()==6,(key,slot,face.sum())
    assert np.count_nonzero(paint[y:y+76,x:x+104]==30)>700
    # Read the six triangles of the stamped octagon after UV8 quantization.
    xyz=p[corners[face,::2]]
    a,b,c=xyz.transpose(1,0,2)
    assert (np.cross(b-a,c-a)[:,2]*side>0).all(),key
    assert np.corrcoef(xyz[:,:,0].ravel(),u[face].ravel())[0,1]*side>.999,key
    assert np.corrcoef(xyz[:,:,1].ravel(),v[face].ravel())[0,1]<-.999,key

for current in (current,inspect(place)[2]):
    paint=atlas(current)
    for i,prefix in enumerate(prefixes):
        check_print(prefix+'Hull',0,-1)
        check_print(prefix+'ArmL',i+2,1)
        check_print(prefix+'ArmR',i+2,-1)
print('PASS 4 chest marks, 8 shoulder numbers with correct facing and upright UVs, preserved optics')
