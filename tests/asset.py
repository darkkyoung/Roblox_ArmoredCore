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
    assert len(doc['images'])==2 and 'baseColorTexture' in maps and 'metallicRoughnessTexture' in maps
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
