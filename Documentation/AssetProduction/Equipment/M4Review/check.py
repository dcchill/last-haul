"""Audit the standalone review GLB and its animation contract."""
from pathlib import Path
import json, struct, numpy as np
folder=Path(__file__).parent
b=(folder/'depot.glb').read_bytes()
magic,version,total,length,kind=struct.unpack_from('<4sIII4s',b)
assert magic==b'glTF' and version==2 and total==len(b) and kind==b'JSON'
j=json.loads(b[20:20+length])
def read(i):
    a=j['accessors'][i]
    v=j['bufferViews'][a['bufferView']]
    assert 'byteStride' not in v
    start=28+length+v.get('byteOffset',0)+a.get('byteOffset',0)
    dtype={5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
    n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
    x=np.frombuffer(b,dtype,a['count']*n,start).reshape(-1,n)
    assert np.isfinite(x).all()
    return x
nodes={n['name']:n for n in j['nodes']}
for name,(x,y,z) in json.loads((folder/'rig.json').read_text()).items():
    assert np.allclose(nodes[name].get('translation',[0,0,0]),[x,z,-y])
assert all('bufferView' in im for im in j['images'])
result=dict(triangles=0,surfaces=0,collapsed_uv=0,zero_area=0)
for mesh in j['meshes']:
    for p in mesh['primitives']:
        a=p['attributes']
        pos,n,t,uv=[read(a[k]) for k in ('POSITION','NORMAL','TANGENT','TEXCOORD_0')]
        assert p.get('mode',4)==4
        assert np.allclose(np.linalg.norm(n,axis=1),1,atol=.001)
        assert np.allclose(np.linalg.norm(t[:,:3],axis=1),1,atol=.001)
        idx=read(p['indices']).reshape(-1,3)
        result['triangles']+=len(idx)
        result['surfaces']+=1
        u,v,w=uv[idx].transpose(1,0,2)
        result['collapsed_uv']+=int((abs(np.linalg.det(np.stack([v-u,w-u],1)))<1e-12).sum())
        x,y,z=pos[idx].transpose(1,0,2)
        result['zero_area']+=int((np.linalg.norm(np.cross(y-x,z-x),axis=1)<1e-13).sum())
print(result)
assert not result['zero_area'] and not result['collapsed_uv']

def world_bounds(i,parent):
    node=j['nodes'][i]
    assert not set(node).intersection(('matrix','rotation','scale'))
    offset=parent+np.asarray(node.get('translation',[0,0,0]))
    if 'mesh' in node:
        for primitive in j['meshes'][node['mesh']]['primitives']:
            yield read(primitive['attributes']['POSITION'])+offset
    for child in node.get('children',[]):
        yield from world_bounds(child,offset)
points=np.concatenate([p for root in j['scenes'][0]['nodes'] for p in world_bounds(root,np.zeros(3))])
# Integration envelope only, allowing a small margin for trim.
old=np.array([.050589,.25939,.84])
ratio=np.ptp(points,axis=0)/old
print('Relative extent XYZ',ratio)
assert np.max(abs(ratio-1)) < .04
