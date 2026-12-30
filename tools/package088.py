"""Build the script-only 0.8.8 release from the immutable 0.8.7 place.
Preserve every non-Source chunk (including instance IDs and parentage) verbatim.
Run from the repository root with Python 3 and liblz4.
"""
from pathlib import Path
from struct import pack,unpack_from
import ctypes as ct
import ctypes.util
import hashlib

base=Path("dist/Mechfight-v0.8.7.rbxl")
target=Path("dist/Mechfight-v0.8.8.rbxl")
changes=['Panel','Prologue','Flight','CargoDeck','Pilot.client','Atmosphere','Brawler','DuelNet','DuelHub','Distress','Rig']
lib=ct.CDLL(ctypes.util.find_library('lz4'))
def chunks(data):
    assert data[:16]==b'<roblox!\x89\xff\r\n\x1a\n\0\0'
    i=32
    while i<len(data):
        start=i
        label,n,size,zero=unpack_from('<4sIII',data,i)
        i+=16
        buf=data[i:i+(n or size)]
        i+=len(buf)
        if n:
            out=ct.create_string_buffer(size)
            assert lib.LZ4_decompress_safe(buf,out,n,size)==size
            buf=out.raw
        assert len(buf)==size and not zero
        yield label,buf,data[start:i]
    assert i==len(data) and label==b'END\0' and buf==b'</roblox>'
def string(b,i):
    end=i+4+unpack_from('<I',b,i)[0]
    assert end<=len(b)
    return b[i+4:end],end
def strings(b,i):
    out=[]
    while i<len(b):
        v,i=string(b,i)
        out.append(v)
    return out
def prop(b):
    k=unpack_from('<I',b)[0]
    name,i=string(b,4)
    return k,name,i+1
def names(data):
    return {k:strings(b,i) for tag,b,_ in chunks(data) if tag==b'PROP'
            for k,name,i in [prop(b)] if name==b'Name'}
def build():
    original=base.read_bytes()
    assert hashlib.sha256(original).hexdigest()=='d9eeb46e4a5d5f63e6dc63592e7051e238142f91f29990079a20f16149479665'
    classes=names(original)
    edits={s.split('.')[0].encode():Path('src',s+'.luau').read_bytes() for s in changes}
    result=bytearray(original[:32])
    for label,b,raw in chunks(original):
        if label==b'PROP':
            k,key,i=prop(b)
            if key==b'Source':
                assert b[i-1]==1
                scripts=strings(b,i)
                assert len(scripts)==len(classes[k])
                for j,name in enumerate(classes[k]):
                    if name in edits:
                        scripts[j]=edits.pop(name)
                new=b[:i]+b''.join(pack('<I',len(s))+s for s in scripts)
                if new!=b:
                    out=ct.create_string_buffer(lib.LZ4_compressBound(len(new)))
                    n=lib.LZ4_compress_default(new,out,len(new),len(out))
                    assert n>0
                    raw=pack('<4sIII',label,n,len(new),0)+out.raw[:n]
        result.extend(raw)
    assert not edits
    list(chunks(bytes(result)))
    target.write_bytes(result)
    print(target,len(result),hashlib.sha256(result).hexdigest())
if __name__=='__main__':build()
