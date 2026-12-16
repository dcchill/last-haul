"""Surface illustration toolkit for the Last Haul game renderer. NumPy + SciPy."""
from collections import defaultdict
import json
from pathlib import Path
import struct

import numpy as np
from scipy.spatial.transform import Rotation


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-12)


class Artwork:
    def __init__(self):
        self.layers = defaultdict(list)

    def stroke(self, key, material, rows, axis=0, curve=1., steps=20, bevel=0., shade=1., warp=None):
        """Loft closed, opaque superellipse strokes in illustration space."""
        rows = np.array(rows, dtype=float)
        if rows[0, 0] > rows[-1, 0]:
            rows = rows[::-1].copy()
        if bevel:
            ends = []
            for i, d in [(0, 1), (-1, -1)]:
                end = rows[i].copy()
                width = min(bevel, .55*min(end[3:]), .42*abs(rows[i+d, 0]-end[0]))
                rows[i, 0] += d*width
                mid = end.copy()
                mid[0] += d*.293*width
                end[3:] -= width
                mid[3:] -= .293*width
                ends.append([end, mid])
            rows = np.vstack([ends[0], rows, ends[1][::-1]])
        angle = np.arange(steps)*2*np.pi/steps
        a = np.stack([np.cos(angle), np.sin(angle)], axis=-1)
        a[np.abs(a)<1e-10] = 0
        a = np.sign(a)*np.abs(a)**curve
        rings = np.empty((len(rows), steps, 3))
        rings[:, :, axis] = rows[:, :1]
        for k in range(2):
            rings[:, :, (axis+k+1)%3] = rows[:, k+1, None] + rows[:, k+3, None]*a[:, k]
        if warp:
            warp(rings)
        ids = np.arange(len(rows)*steps).reshape(-1, steps)
        i, j = ids[:-1].ravel(), np.roll(ids[:-1], -1, axis=1).ravel()
        sides = np.vstack([np.stack([i,j,j+steps],1), np.stack([i,j+steps,i+steps],1)])
        vertices = rings.reshape(-1,3)
        # Split the end normals to keep broad caps flat.
        for face, reverse in [(rings[0],True), (rings[-1],False)]:
            outer = np.arange(steps)+len(vertices)
            cap = np.stack([outer, np.roll(outer, -1), np.full(steps, len(vertices)+steps)],1)
            sides = np.vstack([sides, cap[:,::-1] if reverse else cap])
            vertices = np.vstack([vertices, face, face.mean(0)])
        self.layers[key].append((material, vertices, sides, shade))

    def panel(self, key, material, center, extent, edge=.7, curve=.22, steps=16, axis=0, **kwargs):
        if max(extent) < 30:
            steps = 8 if curve < .9 else 12
        x,y,z = np.roll(center, -axis)
        w,h,d = np.roll(extent, -axis)*.5
        self.stroke(key, material, [(x-w,y,z,h,d),(x+w,y,z,h,d)], axis, curve, steps, edge, **kwargs)

    def group(self, keys):
        groups = defaultdict(list)
        for key in keys:
            for material, points, faces, shade in self.layers[key]:
                groups[material].append((points,faces,shade))
        return groups


def surface(parts, family):
    """Angle-weighted smooth normals, edge tint, and continuous planar projections."""
    xyz,tri,color = [],[],[]
    n=0
    for v,t,c in parts:
        xyz.append(v)
        tri.append(t+n)
        color.append(np.full(len(v),c))
        n+=len(v)
    xyz,tri = np.vstack(xyz),np.vstack(tri)
    pts = xyz[tri]
    edges=unit(np.roll(pts,-1,axis=1)-pts)
    face=unit(np.cross(edges[:,0],edges[:,1]))
    if np.any(np.linalg.norm(face,axis=1)<.99):
        raise ValueError('Collapsed face')
    weights=np.arccos(np.clip((-edges*np.roll(edges,1,axis=1)).sum(2),-1,1))
    total=np.zeros_like(xyz)
    np.add.at(total,tri,face[:,None,:]*weights[:,:,None])
    normals=unit(total)
    bend=np.zeros(len(xyz))
    np.maximum.at(bend,tri,1.-np.sum(normals[tri]*face[:,None,:],axis=2))
    x,y,z=xyz.T
    rubbed=np.clip(3*np.sqrt(bend),0,1)*np.clip(.47+.25*np.sin(.12*x+.4*z)+.31*np.cos(.31*y+.1*x),0,1)
    cavity=np.clip(.23-.015*y+.1*np.sin(.036*x),0,1)
    tint=np.concatenate(color)*(1-.115*cavity+.46*rubbed)
    plane=np.argmax(np.abs(face),axis=1)
    # Split only the UV seams. Neighbours on two projections keep identical normals.
    unique,ix=np.unique(tri*3+plane[:,None],return_inverse=True)
    source,side=np.divmod(unique,3)
    u=np.where(side==0,z[source]+420,x[source])
    v=np.where(side==1,z[source],y[source])
    scale,mid={'wood':(3.7,1465),'resin':(2.9,1680),'metal':(3.52,267)}[family]
    uv=np.column_stack(((u*scale+91)/2048., (mid-v*scale)/2048.))
    mask=np.column_stack((rubbed,cavity))
    return (xyz[source],normals[source],uv,mask[source],
            np.repeat(np.minimum(tint[source,None],1.),3,axis=1),ix.reshape(-1,3))


def scene_nodes(path):
    """Read just the hierarchy and game transforms from the GLB JSON header."""
    with path.open('rb') as f:
        magic,ver,_,size,kind=struct.unpack('<4sIII4s', f.read(20))
        if (magic,ver,kind)!=(b'glTF',2,b'JSON'):
            raise ValueError(path)
        src=json.loads(f.read(size))
    doc={key:src[key] for key in ('nodes','scenes','scene')}
    for node in doc['nodes']:
        node.pop('mesh',None)
    return doc


def write_glb(target, doc, art, names, offset, palette, texture, make_surface=surface, *, trim_texture=None):
    """Emit fresh buffers, optionally retaining an artist's own UV layout."""
    blob=bytearray()
    def array(data,kind):
        index=kind=='SCALAR'
        values=data.astype('<u4' if index else '<f4')
        view=len(doc['bufferViews'])
        doc['bufferViews'].append(dict(buffer=0,byteOffset=len(blob),byteLength=values.nbytes,
                                        target=34963 if index else 34962))
        blob.extend(values.tobytes())
        entry=dict(bufferView=view,componentType=5125 if index else 5126,count=len(values),type=kind)
        if kind=='VEC3':
            entry.update(min=values.min(0).tolist(),max=values.max(0).tolist())
        doc['accessors'].append(entry)
        return len(doc['accessors'])-1

    doc.update(asset={'version':'2.0','generator':'Last Haul exterior art'},meshes=[],materials=[],
               images=[{'uri':texture+'_'+s+'.png'} for s in ('albedo','orm','normal')],
               textures=[{'source':i} for i in range(3)],bufferViews=[],accessors=[])
    if trim_texture:
        doc['images'].extend({'uri':trim_texture+'_'+s+'.png'} for s in ('albedo','orm','normal'))
        doc['textures'].extend({'source':i} for i in range(3,6))
    mats={}
    world={}
    def visit(i,parent):
        node=doc['nodes'][i]
        local=np.eye(4)
        local[:3,:3]=Rotation.from_quat(node.get('rotation',[0,0,0,1])).as_matrix()*node.get('scale',[1]*3)
        local[:3,3]=node.get('translation',[0]*3)
        world[i]=parent@local
        for j in node.get('children',[]): visit(j,world[i])
    for i in doc['scenes'][doc['scene']]['nodes']: visit(i,np.eye(4))
    count=0
    for i,node in enumerate(doc['nodes']):
        if node['name'] not in names: continue
        primitives=[]
        matrix=world[i]
        for key,parts in art.group(names[node['name']]).items():
            label,family,gain,roughness=palette[key]
            if key not in mats:
                mats[key]=len(mats)
                base = 3 if trim_texture and family=='steel' else 0
                pbr=dict(baseColorTexture={'index':base},baseColorFactor=[*gain,1.],
                         metallicRoughnessTexture={'index':base+1},metallicFactor=1.,roughnessFactor=roughness)
                doc['materials'].append(dict(name=label,pbrMetallicRoughness=pbr,
                                             normalTexture={'index':base+2},occlusionTexture={'index':base+1}))
            pos,normal,uv,mask,tint,faces=make_surface(parts,family)
            pos=pos[:,[2,1,0]]*[1.,1.,-1.]+offset
            pos=(pos*.001-matrix[:3,3])@np.linalg.inv(matrix[:3,:3]).T
            normal=unit((normal[:,[2,1,0]]*[1.,1.,-1.])@matrix[:3,:3])
            attrib=dict(POSITION=array(pos,'VEC3'),NORMAL=array(normal,'VEC3'),
                        TEXCOORD_0=array(uv,'VEC2'),TEXCOORD_1=array(mask,'VEC2'),COLOR_0=array(tint,'VEC3'))
            primitives.append(dict(attributes=attrib,indices=array(faces.ravel(),'SCALAR'),material=mats[key]))
            count+=len(faces)
        if not primitives: raise ValueError(node['name'])
        node['mesh']=len(doc['meshes'])
        doc['meshes'].append(dict(name=node['name'],primitives=primitives))
    doc['buffers']=[dict(byteLength=len(blob))]
    raw=json.dumps(doc,separators=(',',':'),allow_nan=False).encode()
    raw+=b' '*(-len(raw)%4)
    with target.open('wb') as f:
        f.write(struct.pack('<4sIII4s',b'glTF',2,28+len(raw)+len(blob),len(raw),b'JSON'))
        f.write(raw)
        f.write(struct.pack('<I4s',len(blob),b'BIN\0'))
        f.write(blob)
    print(target.name,count,'triangles',len(doc['meshes']),'mesh nodes')
    return count
