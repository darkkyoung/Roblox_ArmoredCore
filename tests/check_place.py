"""Verify the compiled binary chunks, embedded sources and Rojo XML hierarchy."""
import ctypes as ct
import ctypes.util
import hashlib
from pathlib import Path
from struct import unpack_from
from xml.etree import ElementTree as ET
from collections import Counter

place=Path("dist/Mechfight-v0.8.7.rbxl").read_bytes()
def inspect(place):
    assert place[:16]==b'<roblox!\x89\xff\r\n\x1a\n\0\0'
    classes,instances=unpack_from('<II',place,16)
    library=ct.CDLL(ctypes.util.find_library('lz4'))
    unpack=library.LZ4_decompress_safe
    unpack.argtypes=[ct.c_char_p,ct.c_void_p,ct.c_int,ct.c_int]
    i=32
    chunks=Counter()
    classcounts={}
    sources=[]
    modules={}
    def string(b,offset):
        n=unpack_from('<I',b,offset)[0]
        return b[offset+4:offset+4+n],offset+4+n
    while i<len(place):
        label,compressed,size,zero=unpack_from('<4sIII',place,i)
        i+=16
        buf=place[i:i+(compressed or size)]
        i+=len(buf)
        if compressed:
            block=ct.create_string_buffer(size)
            assert unpack(buf,block,len(buf),size)==size
            buf=block.raw
        assert len(buf)==size and zero==0
        chunks[label]+=1
        if label==b'INST':
            key=unpack_from('<I',buf)[0]
            name,o=string(buf,4)
            classcounts[key]=(name,unpack_from('<I',buf,o+1)[0])
        elif label==b'PROP':
            key=unpack_from('<I',buf)[0]
            prop,o=string(buf,4)
            if classcounts[key][0]==b'ModuleScript' and prop in (b'Name',b'Source'):
                values=[]
                j=o+1
                for _ in range(classcounts[key][1]):
                    v,j=string(buf,j)
                    values.append(v)
                modules[prop]=values
            if prop==b'Source':
                assert buf[o]==1
                o+=1
                for j in range(classcounts[key][1]):
                    source,o=string(buf,o)
                    sources.append(source)
        elif label==b'PRNT':
            assert unpack_from('<I',buf,1)[0]==instances
        elif label==b'END\0':
            assert buf==b'</roblox>' and i==len(place)
    assert chunks[b'PRNT']==chunks[b'END\0']==1
    assert classes==len(classcounts) and sum(v for k,v in classcounts.values())==instances
    return sources, instances, dict(zip(modules[b'Name'],modules[b'Source']))

sources,instances,current=inspect(place)
old,_,legacy=inspect(Path("dist/Mechfight-v0.3.rbxl").read_bytes())
previous,_,baseline=inspect(Path('dist/Mechfight-v0.3.3.rbxl').read_bytes())
prior,_,v04=inspect(Path("dist/Mechfight-v0.4.rbxl").read_bytes())
_,_,v05=inspect(Path("dist/Mechfight-v0.5.rbxl").read_bytes())
assert current[b'BalanceConfig']==Path("src/BalanceConfig.luau").read_bytes()
assert v05[b'Combat']==v04[b'Combat']
for name in ("Audio","Finish"):
    assert current[name.encode()]==v05[name.encode()]
    assert current[name.encode()]==v04[name.encode()]
for name in ("Audio",):
    source=Path("src",name+".luau").read_bytes()
    assert source in previous and source in sources,name
print("PASS v0.5 byte-identical finishing and sound + embedded BalanceConfig")
Path("build/legacy-brawler.luau").write_bytes(next(b for b in old if b"function Brawler.install(" in b))
Path('build/legacy-enamel.luau').write_bytes(legacy[b'Enamel'])
import json
# UVs changed. Compare all positions, pivots, bounds and oriented triangle indices.
from base64 import b64decode
def geometry(blob):
    raw=b64decode(json.loads(blob[7:]))
    nv,nt=unpack_from('<HH',raw)
    start=28+nv*6
    assert len(raw)==start+nt*12
    return raw[:start],raw[start::4],raw[start+1::4]
_,_,v082=inspect(Path('dist/Mechfight-v0.8.2.rbxl').read_bytes())
for k in 'Combat ShipMotor BalanceConfig Distress Rig Motion Direction Boarding PilotArms Audio Finish DuelNet DuelHub MatchQueue MatchService'.split():
    assert v082[k.encode()]==current[k.encode()],k
assert v082[b'Flight']==inspect(Path('dist/Mechfight-v0.8.6.rbxl').read_bytes())[2][b'Flight']
print('PASS v0.8.2 motion, boarding, story, combat, rig, FX audio and PvP modules unchanged')
assets=list(json.loads(Path('build/proxy.json').read_text()))
assert len(assets)==14
for k in assets:
    assert geometry(baseline[k.encode()])==geometry(v082[k.encode()]),k
    assert geometry(v082[k.encode()])!=geometry(current[k.encode()]),k
Path('build/OldCombat.luau').write_bytes(v05[b'Combat'].replace(b'local bot=ai(g,b,a,h)',b'local bot=ai(g,b,a,h);g.recorded=bot'))
extra=[k.decode() for k in current if b'_' in k and not k.startswith(b'VK')]
assert len(extra)==84,len(extra)
for k in extra:
    if not k.startswith('Shell_'):
        geometry(current[k.encode()])
        assert ('Shell_'+k) in extra
for k in assets:
    assert baseline[k.encode()]==v082[k.encode()]
    assert current[k.encode()]!=v082[k.encode()]
newkeys=['VK%d_%s'%(r,k) for r in range(1,4) for k in ['ArmL','ArmR','Head','Hull','ShinL','ShinR']]
newkeys+=['Marine','Greave','Manifold','Fracture','Pallet','Shrapnel','ServoArm','ServoBase','Kit']
assert len(set(current[k.encode()] for k in newkeys))>=25
for k in newkeys: geometry(current[k.encode()])
assets+=newkeys
for k in "Bulkhead Breach Loom Dam Strafe Peel Carcass Husk CraneFall Shear Seal".split():
    geometry(current[k.encode()]);assets.append(k)
for name in ['Hoist','Truss','ToolChest','PowerUnit','Console']:
    geometry(current[name.encode()])
    assets.append(name)
assets+=extra
assets+=['Freighter','Bracer','Gauntlet','Motion','ShipMotor','Clamp','Freight','EscapePod']
assets+=['Enamel' ,'Strip1','Strip2','Strip3','Strip4']
assert sorted(sources)==sorted(f.read_bytes() for f in [*Path('src').glob('*.luau'),*[Path('build',k+'.luau') for k in assets]])
xml=ET.parse('build/inspect.rbxlx')
assert len(xml.findall('.//Item'))==instances
def children(el):
    return {i.findtext('Properties/string[@name="Name"]'):i for i in el.findall('Item')}
rs=children(children(xml)['ReplicatedStorage'])
assert rs['DuelWire'].attrib['class']=='RemoteEvent' and rs['DuelNet'].attrib['class']=='ModuleScript'
server=children(children(xml)['ServerScriptService'])
assert server['DuelHub'].attrib['class']=='ModuleScript' and server['Solo'].attrib['class']=='Script'
assert all(server[name].attrib["class"]=="ModuleScript" for name in ["MatchQueue","MatchService"])
_,_,v08=inspect(Path('dist/Mechfight-v0.8.rbxl').read_bytes())
Path('build/Base08.luau').write_bytes(v08[b'Combat'].replace(b"require('./BalanceConfig')",b"require('../src/BalanceConfig')"))
_,_,v07=inspect(Path("dist/Mechfight-v0.7.rbxl").read_bytes())
for key in (b"BalanceConfig",b"Finish",b"Audio",b"MatchQueue",b"MatchService"):
    assert current[key]==v07[key]==v08[key],key
for key in (b"Clamp",b"Freight",b"EscapePod"):
    geometry(current[key])
print("PASS v0.7 balance, finish, sound and matchmaking unchanged; 3 chapter meshes")
_,_,v06=inspect(Path("dist/Mechfight-v0.6.rbxl").read_bytes())
for key in (b"BalanceConfig",b"Finish",b"Audio"):
    assert current[key]==v06[key],key
print("PASS v0.6 balance, sound and finish byte-identical")
scene=children(children(xml)['Workspace'])['Foundry']
assert children(children(children(xml)['StarterPlayer'])['StarterPlayerScripts'])['Pilot'].attrib['class']=='LocalScript'
assert len(children(scene)['Cover'].findall('Item'))==4
assert len(xml.findall('.//Item[@class="Part"]'))>1800
for name in ['Foundry07','Breaker12']:
    groups=children(children(scene)[name])
    assert set(groups)==set('Hull Head ArmL ArmR Gun Rotor Drive Ram ThighL ThighR ShinL ShinR BootL BootR'.split())
    for limb in groups.values():
        assert 'Joint' in children(limb)
        for p in limb.findall('Item'):
            assert p.attrib['class']=='Part' and p.findtext('Properties/bool[@name="Anchored"]')=='true'
print('PASS',len(sources),'embedded scripts,',instances,'instances,',len(place),'bytes')
print('SHA256',hashlib.sha256(place).hexdigest())

def prop(item,name):
    return item.findtext(f'Properties/*[@name="{name}"]')
lighting=children(xml)['Lighting']
assert prop(lighting,'Technology')=='4'
assert prop(lighting,'LightingStyle')=='0' and prop(lighting,'PrioritizeLightingQuality')=='true'
assert prop(lighting,'GlobalShadows')=='true' and prop(lighting,'TimeOfDay')=='14:12:00'
lights=scene.findall('.//Item[@class="SurfaceLight"]')
assert Counter(prop(o,'Name') for o in lights)=={'Skylight':3,'Fill':3,'Pour':2}
for panel in scene.findall('.//Item[@class="Part"]'):
    for lamp in panel.findall('Item[@class="SurfaceLight"]'):
        x,y,z=[float(i.text) for i in panel.find('Properties/CoordinateFrame')[:3]]
        name=prop(lamp,'Name')
        if name=='Pour':
            assert prop(lamp,'Face')==('5' if z>0 else '2')
        else:
            assert prop(lamp,'Face')=='4' and x*x+y*y+24**2 < float(prop(lamp,'Range'))**2
            assert x*float(panel.findtext('Properties/CoordinateFrame/R01'))>0
            assert float(prop(lamp,'Brightness'))<=1.92
            assert (prop(lamp,'Shadows')=='true')==(name=='Skylight')
print('PASS 56 chassis + weapon modules, 18 Varken modules and 9 fittings, Realistic, 3 shadow keys, 3 fills, 2 inward pours')

hall=children(children(xml)['Workspace'])['FoundryDock']
spawn=children(children(hall)['Apron'])['Arrival']
assert spawn.attrib['class']=='SpawnLocation' and prop(spawn,'Enabled')=='true'
assert len(xml.findall('.//Item[@class="SpawnLocation"]'))==1
sockets=children(hall)['Sockets'].findall('Item')
assert set(prop(o,'Name') for o in sockets)=={'Hoist','Console','ToolChest','Truss','PowerUnit'}
assert all('Origin' in children(e) for e in sockets)
assert all(prop(o,'Anchored')=='true' for o in hall.findall('.//Item[@class="Part"]'))
print('PASS dock spawn, anchored floor and fittings',len(sockets))

_,_,v081=inspect(Path('dist/Mechfight-v0.8.1.rbxl').read_bytes())
for key in (b'Combat',b'ShipMotor',b'BalanceConfig',b'DuelNet',b'DuelHub',b'MatchQueue',b'MatchService',b'Audio',b'Finish'):
    assert current[key]==v081[key],key
for name in ('Freighter','Bracer','Gauntlet'):
    geometry(current[name.encode()])
print('PASS 0.8.1 combat motors, balance, PvP, matchmaking and audio identical. 3 new Blender assets verified')
