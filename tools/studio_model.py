"""Prepare a single-file glTF for the optional pre-imported D07_Studio rig."""
import base64,json,struct
from pathlib import Path
raw=Path('models/D07.glb').read_bytes()
n=struct.unpack_from('<I',raw,12)[0]
doc=json.loads(raw[20:20+n])
payload=raw[28+n:28+n+doc['buffers'][0]['byteLength']]
doc['buffers'][0]['uri']='data:application/octet-stream;base64,'+base64.b64encode(payload).decode()
for node in doc['nodes']:
    # Never bake the presentation stance into the leg meshes.
    node.pop('rotation',None)
    node['name']='D07_'+node['name']
    doc['meshes'][node['mesh']]['name']=node['name']
doc['scenes'][0]['name']='D07_Studio'
Path('dist/D07_Studio.gltf').write_text(json.dumps(doc,separators=(',',':'))+'\n')
