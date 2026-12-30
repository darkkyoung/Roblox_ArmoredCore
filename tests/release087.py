"""Check the embedded release against 0.8.6. No Studio or XML required."""
import hashlib
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
from package087 import base,target,chunks,prop,names,strings,changes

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
assert hashlib.sha256(a).hexdigest()=='c80df83400374c48b42d114f1ec21ef947b904b6e19fd3a4b66cc12e64e4b794'
old,now=extract(a),extract(b)
assert old.keys()==now.keys()
diff={k for k in old if old[k]!=now[k]}
assert diff=={k.split('.')[0] for k in changes},diff
for p in Path('src').glob('*.luau'):
    assert p.read_bytes()==now[p.stem.split('.')[0]],p
for key in ['Brawler','Atmosphere']:
    assert old[key].replace(b'0.8.6',b'0.8.7')==now[key]
for key in ['Combat','ShipMotor','BalanceConfig','Distress','DuelNet','DuelHub','MatchQueue','MatchService','Rig','Motion','Audio','Boarding','Finish','Solo']:
    assert old[key]==now[key]
pilot=now['Pilot']
for p,q in [(b'local function camera(dt',b'local function steering'),(b'local function steering',b'local enemy08'),
            (b'local function event(',b'local occluded'),(b'Input.InputBegan:Connect',b'local function event('),
            (b'    elseif not paused and not g.result then\n        steering(dt)',b'\tif g.result then')]:
    def region(s):return s[s.index(p):s.index(q,s.index(p))]
    original=region(old['Pilot'])
    changed=region(pilot)
    if b'-- Pick an unobstructed camera' in changed:
        changed=changed[:changed.index(b'-- Pick an unobstructed camera')]
    changed=changed.replace(b'if key==K.V and not g.result then',b'if key==K.V then')
    changed=b''.join(line for line in changed.splitlines(True) if b'ui:shot()' not in line)
    assert original==changed,p
assert b'h.save(5)' in now['Prologue'] and b'escape.hold' in now['Prologue']
print('PASS',len(now),'scripts, changed',sorted(diff),'preserved combat, input, effects, rig, physics and network')
print(target,len(b),hashlib.sha256(b).hexdigest())
