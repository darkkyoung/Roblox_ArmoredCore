"""Verify the compiled binary chunks, embedded sources and Rojo XML hierarchy."""
import ctypes as ct
import ctypes.util
import hashlib
from pathlib import Path
from struct import unpack_from
from xml.etree import ElementTree as ET
from collections import Counter

place=Path("dist/Mechfight-v0.3.1.rbxl").read_bytes()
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
    return sources, instances

sources,instances=inspect(place)
old,_=inspect(Path("dist/Mechfight-v0.3.rbxl").read_bytes())
for name in ("Pilot.client","Combat","Rig","Audio","Atmosphere","Finish","Solo.server"):
    source=Path("src",name+".luau").read_bytes()
    assert source in old and source in sources,name
print("PASS unchanged v0.3 player input, camera, combat, rig, sound, world and server scripts")
Path("build/legacy-brawler.luau").write_bytes(next(b for b in old if b"function Brawler.install(" in b))
import json
assets=list(json.loads(Path('build/proxy.json').read_text()))+['Enamel']
assert sorted(sources)==sorted(f.read_bytes() for f in [*Path('src').glob('*.luau'),*[Path('build',k+'.luau') for k in assets]])
xml=ET.parse('build/inspect.rbxlx')
assert len(xml.findall('.//Item'))==instances
def children(el):
    return {i.findtext('Properties/string[@name="Name"]'):i for i in el.findall('Item')}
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
