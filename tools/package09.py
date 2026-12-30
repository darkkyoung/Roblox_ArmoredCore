"""Append arena ModuleScripts to the signed-off 0.8.8 place. No model re-import."""
from pathlib import Path
from itertools import accumulate
from struct import pack,unpack_from
from package088 import chunks,names,prop,string,strings,lib,ct,hashlib
base=Path('dist/Mechfight-v0.8.8.rbxl')
target=Path('dist/Mechfight-v0.9.rbxl')
def refs(buf,n):
    assert len(buf)==4*n
    words=[int.from_bytes(buf[i::n],'big') for i in range(n)]
    return list(accumulate((w>>1)^-(w&1) for w in words))
def encode(values):
    joined=bytearray()
    prev=0
    for val in values:
        d=val-prev;prev=val
        joined.extend(pack('>I',(d<<1)^(d>>31)))
    return b''.join(joined[i::4] for i in range(4))
def compressed(tag,data):
    out=ct.create_string_buffer(lib.LZ4_compressBound(len(data)))
    n=lib.LZ4_compress_default(data,out,len(data),len(out))
    assert n
    return pack('<4sIII',tag,n,len(data),0)+out.raw[:n]
def files():
    d={p.name.split('.')[0].encode():p.read_bytes() for p in Path('src').glob('*.luau')}
    for glob in ('ArenaData.luau','ArenaAtlas.luau','Field_*.luau','PBR*.luau'):
        for p in Path('build').glob(glob):d[p.stem.encode()]=p.read_bytes()
    return d
def build():
    src=base.read_bytes()
    assert hashlib.sha256(src).hexdigest()=='879634c8d8be7b5bbcd68d328d41684288e46d54538b0db29c9fc93ce3fe8f72'
    scripts=files()
    labels=names(src)
    classids={};ids={}
    for tag,b,_ in chunks(src):
        if tag!=b'INST':continue
        k=unpack_from('<I',b)[0];cls,off=string(b,4)
        count=unpack_from('<I',b,off+1)[0]
        classids[cls]=k
        ids[k]=refs(b[off+5:off+5+4*count],count)
    cl=classids[b'ModuleScript'];rs=ids[classids[b'ReplicatedStorage']][0]
    old=set(sum((labels[classids[c]] for c in [b'ModuleScript',b'Script',b'LocalScript']),[]))
    more=sorted(scripts.keys()-old)
    assert len(more)==35,(len(more),more)
    start=max(max(i) for i in ids.values())+1
    newids=list(range(start,start+len(more)))
    blob=bytearray(src[:20]+pack('<I',unpack_from('<I',src,20)[0]+len(more))+src[24:32])
    for tag,b,raw in chunks(src):
        if tag==b'INST' and unpack_from('<I',b)[0]==cl:
            off=string(b,4)[1]+1
            assert b[off-1]==0 and b[off+4:]==encode(ids[cl])
            v=ids[cl]+newids
            raw=compressed(tag,b[:off]+pack('<I',len(v))+encode(v))
        elif tag==b'PROP':
            k,key,off=prop(b)
            if key==b'Source' or k==cl:
                assert key in (b'Source',b'Name') and b[off-1]==1
                data=strings(b,off)
                if key==b'Source':
                    data=[scripts.pop(n,orig) for n,orig in zip(labels[k],data,strict=True)]
                if k==cl:
                    data.extend(more if key==b'Name' else [scripts.pop(n) for n in more])
                change=b[:off]+b''.join(pack('<I',len(v))+v for v in data)
                if b!=change:raw=compressed(tag,change)
        elif tag==b'PRNT':
            count=unpack_from('<I',b,1)[0]
            children=refs(b[5:5+4*count],count)
            parents=refs(b[5+4*count:],count)
            assert encode(children)+encode(parents)==b[5:]
            index=children.index(rs)
            children[index:index]=newids
            parents[index:index]=[rs]*len(more)
            raw=compressed(tag,b[:1]+pack('<I',len(children))+encode(children)+encode(parents))
        blob.extend(raw)
    assert not scripts,scripts.keys()
    list(chunks(bytes(blob)))
    target.write_bytes(blob)
    print(target,len(blob),hashlib.sha256(blob).hexdigest())
if __name__=='__main__':build()
