"""Check the embedded release against 0.8.7. No Studio or XML required."""
import hashlib
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
from package088 import base,target,chunks,prop,names,strings,changes

def extract(data):
    labels=names(data)
    result={}
    for tag,b,_ in chunks(data):
        if tag!=b'PROP':continue
        k,name,i=prop(b)
        if name!=b'Source':continue
        assert b[i-1]==1
        for mod,source in zip(labels[k],strings(b,i),strict=True):
            key=mod.decode()
            assert key not in result
            result[key]=source
    return result
a,b=base.read_bytes(),target.read_bytes()
assert hashlib.sha256(a).hexdigest()=='d9eeb46e4a5d5f63e6dc63592e7051e238142f91f29990079a20f16149479665'
old,now=extract(a),extract(b)
assert old.keys()==now.keys()
diff={k for k in old if old[k]!=now[k]}
assert diff=={k.split('.')[0] for k in changes},diff
for p in Path('src').glob('*.luau'):
    assert p.read_bytes()==now[p.stem.split('.')[0]],p
for key in ['Brawler','Atmosphere']:
    assert old[key].replace(b'0.8.7',b'0.8.8')==now[key]
for key in ['Combat','ShipMotor','BalanceConfig','MatchQueue','MatchService','Motion','Audio','Boarding','Finish','Solo']:
    assert old[key]==now[key]
def frozen(data):
    for tag,b,raw in chunks(data):
        if tag!=b'PROP' or prop(b)[1]!=b'Source':
            yield raw
assert list(frozen(a))==list(frozen(b))
for start,stop in [(b'local function victoryShot', b'local function steering'),(b"elseif k=='hit'", b'local occluded=')]:
    def region(src):return src[src.index(start):src.index(stop,src.index(start))]
    assert region(old['Pilot'])==region(now['Pilot'])
assert b'Net.duelStep' in now['DuelHub'] and b'Net.duelStep' in now['Pilot']
print('PASS 0.8.8',len(now),'scripts, changed',sorted(diff),'all non-script chunks identical')

# No changes to the legacy attack keys, steering or recoil while not carrying.
def normalize(data):
    data=b''.join(line for line in data.splitlines(True) if not any(t in line for t in
         (b'elseif key==K.E then',b"if k=='lift' then",b"elseif k=='hurl' then")))
    for token in (b' and not g.a.carry',b'held.grab or ',b'grab=held.grab==true,',b'held.grab=nil;'):
        data=data.replace(token,b'')
    return data
for start,stop in [(b'Input.InputBegan:Connect',b'local cameraClearance'),(b'local function steering',b'local enemy08')]:
    assert region(old['Pilot'])==normalize(region(now['Pilot'])),start
print('PASS original controls, steering, hit feedback and victory sequence')
