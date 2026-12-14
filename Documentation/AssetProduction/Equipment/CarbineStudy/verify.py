"""Compare the staged game export with the native Blender study."""
from pathlib import Path
import json
import struct

def read(file):
    with file.open('rb') as f:
        assert f.read(4)==b'glTF'
        f.seek(12)
        size, kind=struct.unpack('<I4s',f.read(8))
        assert kind==b'JSON'
        return json.loads(f.read(size))

def nodes(doc):
    return {n['name']:([n.get(k) for k in ['rotation','translation','scale','matrix']],
                        sorted(doc['nodes'][i]['name'] for i in n.get('children',[])))
            for n in doc['nodes']}

root=Path(__file__).resolve().parent
source=read(root.parents[4]/'last-haul-staging/atelier-02/current/export/rifle_m4_carbine.glb')
new=read(root/'field07.glb')
assert nodes(source)==nodes(new), 'Node transform or hierarchy change'
assert not new.get('cameras')
print('Matching node transforms and hierarchy',len(nodes(new)))
for doc in [source,new]:
    ps=[p for m in doc['meshes'] for p in m['primitives']]
    for p in ps:
        assert p.get('mode',4)==4
        assert {'NORMAL','TANGENT','TEXCOORD_0','TEXCOORD_1'} <= p['attributes'].keys()
    print('Surfaces',len(ps),'triangles',sum(doc['accessors'][p['indices']]['count']//3 for p in ps))
    print('Normal mapped',sum('normalTexture' in doc['materials'][p['material']] for p in ps))
