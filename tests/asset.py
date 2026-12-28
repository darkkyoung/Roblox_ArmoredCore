"""Compare the downloadable glTF to the mesh streams assembled for the RBXL."""
from pathlib import Path
from struct import unpack_from
from base64 import b64decode
import json
def inspect(path):
    data=Path(path).read_bytes()
    assert data[:4]==b'glTF' and unpack_from('<I',data,8)[0]==len(data)
    doc=json.loads(data[20:20+unpack_from('<I',data,12)[0]])
    maps=doc['materials'][0]['pbrMetallicRoughness']
    assert len(doc['images'])==3 and 'normalTexture' in doc['materials'][0] and 'baseColorTexture' in maps and 'metallicRoughnessTexture' in maps
    assert len(doc['meshes'])==14
    total=0
    for part in doc['meshes']:
        file=Path('build',part['name']+'.luau')
        packed=b64decode(json.loads(file.read_text()[7:]))
        nv,nt=unpack_from('<HH',packed)
        assert len(packed)==28+6*nv+12*nt
        assert sum(doc['accessors'][p['indices']]['count'] for p in part['primitives'])==nt*3
        total+=nt
    print('PASS',path,total,'triangles, UV paint and metallic/roughness material')
inspect('models/D07.glb')
inspect('build/D07.glb')

# Confirm the glTF for Studio has the same payload, no pose rotations, and
# the embedded client mesh has matching positions, UVs and triangle winding.
gltf=json.loads(Path('dist/D07_Studio.gltf').read_text())
payload=b64decode(gltf['buffers'][0]['uri'].split(',')[1])
glb=Path('models/D07.glb').read_bytes()
assert payload==glb[28+unpack_from('<I',glb,12)[0]:][:len(payload)]
assert len(gltf['nodes'])==14 and len(gltf['images'])==3
def view(i):
    item=gltf['bufferViews'][i]
    start=item.get('byteOffset',0)
    return payload[start:start+item['byteLength']]
for im in gltf['images']:
    assert view(im['bufferView'])==Path('models',im['name']+'.png').read_bytes()
def stream(i,fmt):
    from struct import iter_unpack
    a=gltf['accessors'][i]
    return list(iter_unpack(fmt,view(a['bufferView'])))
def oriented(tri):
    return min(tuple(tri[i:]+tri[:i]) for i in range(3))
for node in gltf['nodes']:
    assert 'rotation' not in node and 'matrix' not in node
    name=node['name']
    assert name.startswith('D07_') and name==gltf['meshes'][node['mesh']]['name']
    part=gltf['meshes'][node['mesh']]['primitives'][0]
    pos=stream(part['attributes']['POSITION'],'<fff')
    uv=stream(part['attributes']['TEXCOORD_0'],'<ff')
    ids=stream(part['indices'],'<HHH')
    b=b64decode(json.loads(Path('build',name[4:]+'.luau').read_text()[7:]))
    nv,nt,*bounds=unpack_from('<HH6f',b)
    from collections import Counter
    expected=Counter()
    for face in ids:
        tri=[]
        for i in face:
            xyz=tuple(round((pos[i][k]-bounds[k])*4096) for k in range(3))
            tri.append(xyz+tuple(round(v*255) for v in uv[i]))
        expected[oriented(tri)]+=1
    actual=Counter()
    for t in range(nt):
        tri=[]
        for j in range(3):
            i,u,v=unpack_from('<HBB',b,28+nv*6+t*12+j*4)
            tri.append(unpack_from('<hhh',b,28+6*i)+(u,v))
        actual[oriented(tri)]+=1
    assert actual==expected,(name,len(actual-expected))
print('PASS 14 Studio import nodes, three source PNGs and all oriented triangles with UVs')
