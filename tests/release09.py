"""Verify RBXL referents, coverage, meshes, UVs and embedded deployment scripts; produce isolated Luau fixtures."""
import sys,base64,struct
from pathlib import Path
sys.path.insert(0,'tools')
from package09 import target,base,chunks,prop,string,strings,files,names,hashlib
def i32(buf,index=0):return struct.unpack_from('<I',buf,index)[0]
def restore(data,n):
    prev=0
    for i in range(n):
        a,b,c,d=data[i::n]
        val=(a<<24)|(b<<16)|(c<<8)|d
        prev+=-(val//2+1) if val&1 else val//2
        yield prev
def inspect(place):
    labels=names(place);classes={};ids={};mods={};code={};parents={}
    count=i32(place,20)
    for tag,buf,_ in chunks(place):
        if tag==b'INST':
            cls,off=string(buf,4);k=i32(buf);n=i32(buf,off+1);off+=5
            ids[k]=list(restore(buf[off:off+4*n],n));classes[cls]=k
        elif tag==b'PROP':
            k,key,i=prop(buf)
            if key==b'Source':
                for idx,name,src in zip(ids[k],labels[k],strings(buf,i),strict=True):
                    assert name not in code
                    code[name]=src;mods[name]=idx
        elif tag==b'PRNT':
            assert count==i32(buf,1)
            parents=dict(zip(restore(buf[5:5+count*4],count),restore(buf[5+count*4:],count)))
    assert len(classes)==i32(place,16) and len(parents)==count==sum(map(len,ids.values()))
    assert set(parents)==set(sum(ids.values(),[]))
    for n in parents:
        route=set()
        while n!=-1:
            assert n not in route;route.add(n);n=parents[n]
    return code,mods,parents,ids[classes[b'ReplicatedStorage']][0]
old,prior,root,_=inspect(base.read_bytes())
data=target.read_bytes()
code,mods,parents,rs=inspect(data)
assert all(parents[k]==v for k,v in root.items())
assert all(mods[k]==v for k,v in prior.items())
localfiles=files()
for name,src in localfiles.items():assert code[name]==src,name
for name,src in old.items():
    if name not in localfiles:assert code[name]==src
for key in code.keys()-old.keys():assert parents[mods[key]]==rs
assert len(code)==len(old)+35
for key in [b'BalanceConfig',b'Boarding',b'ShipMotor',b'Direction',b'Motion',b'Audio']:assert old[key]==code[key]
def literal(buf):return base64.b64decode(buf.split(b'"')[1],validate=True)
tri=0;num=0
for name,src in code.items():
    if not name.startswith(b'Field_'):continue
    b=literal(src)
    nv,nt=struct.unpack_from('<HH',b)
    assert len(b)==28+nv*6+nt*12 and 0<nt<20000
    coords=list(struct.iter_unpack('<hhh',b[28:28+nv*6]))
    for i in range(nt):
        idx=struct.unpack_from('<HxxHxxHxx',b,28+nv*6+i*12)
        a,c,d=[coords[j] for j in idx]
        u=[q-p for p,q in zip(a,c)];v=[q-p for p,q in zip(a,d)]
        cross=[u[j]*v[j-1]-v[j]*u[j-1] for j in range(3)]
        assert any(cross),(name,idx,i)
    tri+=nt;num+=1
assert num==23
print('PASS rbxl',len(data),hashlib.sha256(data).hexdigest(),len(parents),'instances',num,'meshes',tri,'unique triangles')
for key in ['ShipMotor','Motion']:
    Path('build',key+'.luau').write_bytes(code[key.encode()])
def tests(keys):
    text='local mode="mock"\n'+Path('tests/stubs.luau').read_text()+'\n'+Path('tests/pose_math.luau').read_text()
    text+='\nlocal modules={}\nlocal require=function(name) assert(modules[name],name);return modules[name] end\n'
    text+=Path('tests/mesh_stubs.luau').read_text()+'\n'
    for name in keys:text+='modules.'+name+'=(function()\n'+code[name.encode()].decode()+'\nend)()\n'
    return text.replace("require('.","error('.")
modules='BalanceConfig ArenaData Arena Combat ShipMotor DuelNet Motion PilotArms Direction Boarding Distress CargoDeck Flight Rig Prologue'.split()
Path('build/Screen09.luau').write_text(tests(modules)+Path('tests/presentation.luau').read_text())
keys=['BalanceConfig','ArenaData','Arena','Combat','Brawler','ArenaAtlas']+[k.decode() for k in sorted(code) if k.startswith((b'PBR',b'Field_'))]+['FieldView']
if Path('tests/field09.luau').exists():Path('build/Field09.luau').write_text(tests(keys)+Path('tests/field09.luau').read_text())
# The legacy comparison tests use the actual historical combat modules.
for v,path in [('0.5','OldCombat'),('0.8','Base08')]:
    source=inspect(Path('dist/Mechfight-v'+v+'.rbxl').read_bytes())[0][b'Combat']
    if v=='0.5':
        source=source.replace(b'local bot=ai(g,b,a,h)',b'local bot=ai(g,b,a,h);g.recorded=bot')
    else:
        source=source.replace(b"require('./BalanceConfig')",b"require('../src/BalanceConfig')")
    Path('build',path+'.luau').write_bytes(source)
