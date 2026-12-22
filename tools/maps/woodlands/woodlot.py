"""Cook the Woodlands stream from the store's approved firs and CC0 glTF scans.

Use the same Python environment as store_verge.py. Pass an external download
cache. Only named sources with an individual license record are requested.
"""
from pathlib import Path
import sys
import json
import hashlib
import struct
import subprocess
import shutil
import numpy as np
from PIL import Image
from scipy.spatial.transform import Rotation
from scipy.ndimage import distance_transform_edt
from store_verge import read, simplify, normalize, TARGET as VERGE

ROOT = VERGE.parent / 'woodlot'
GROUND = ['forest_ground_06','forest_leaves_02','grass_ground','gravel_floor_03','gravel_road','mossy_rock','gravel_stones']
SCANS = {
    'dead_tree_trunk_02': ('windfall', [0], 1180),
    'tree_stump_01': ('stump', [0], 860),
    'rock_moss_set_01': ('stone', [0,1,4], 328),
    'dry_branches_medium_01': ('twig', [0,1], 186),
    'grass_bermuda_01': ('sod', [3,4,7], 84),
    'tree_small_02': ('hardwood', [0], 2300),
}
FURNITURE = ['painted_wooden_chair_02','sofa_03','painted_wooden_cabinet_02','modern_arm_chair_01','bar_chair_round_01']


def fetch(path, url, checksum=None):
    path.parent.mkdir(exist_ok=True,parents=True)
    if not path.exists():
        subprocess.run(['curl','-A','LastHaul/1.0 local production','--retry','2','-fsSL',url,'-o',path],check=True)
    if checksum and hashlib.md5(path.read_bytes()).hexdigest()!=checksum:
        raise ValueError(path)


def acquire(cache):
    for key in GROUND + list(SCANS) + FURNITURE:
        record = cache / (key+'.json')
        fetch(record,'https://api.polyhaven.com/files/'+key)
        files = json.loads(record.read_bytes())
        src = cache/key
        if key in GROUND:
            items = {key+'_'+c.lower()+'.jpg': files[c]['1k' if c=='arm' else '2k']['jpg'] for c in ['Diffuse','nor_gl','arm']}
        else:
            gltf = files['gltf']['1k']['gltf']
            items = {key+'.gltf':gltf,**gltf['include']}
            if key in SCANS:
                for slot in files:
                    if 'alpha' in slot.lower():
                        items['alpha.png'] = files[slot]['1k']['png']
        for name,entry in items.items():
            fetch(src/name,entry['url'],entry['md5'])
            if key in GROUND:
                shutil.copyfile(src/name,ROOT/name)
            if key in FURNITURE:
                target = ROOT/key/name
                target.parent.mkdir(exist_ok=True,parents=True)
                shutil.copyfile(src/name,target)


def shoots(v):
    """Retain individual spray positions on the original terminal branches.

    The full-resolution leaves cover two million triangles. Sample occupied
    cells and fit the paired, cut-out leaf scans along each growth direction.
    """
    rng = np.random.default_rng(451)
    sample = v[::13]
    _, ix = np.unique(np.floor(sample/.177),axis=0,return_index=True)
    points = sample[ix]
    axis = normalize(points-[0,2.32,.69]+rng.normal(0,.62,points.shape))
    tangent = normalize(np.cross(axis,rng.normal(size=points.shape)))
    center = np.repeat(points,2,axis=0)
    axis = np.repeat(axis,2,axis=0)
    across = np.stack([tangent,np.cross(axis[::2],tangent)],axis=1).reshape(-1,3)
    size = rng.uniform(.26,.44,(len(axis),1))
    verts = np.stack([center+size*(axis*y+across*x) for x,y in
                      [(-.23,-.43),(.23,-.43),(.23,.57),(-.23,.57)]],axis=1)
    norms = normalize(center-[0,2.22,.69] + rng.normal(0,.39,center.shape))
    uv = np.tile([[.008,.996],[.437,.996],[.437,.01],[.008,.01]],(len(axis),1))
    ids = np.arange(len(axis))[:,None]*4 + [0,1,2,0,2,3]
    return verts.reshape(-1,3),np.repeat(norms,4,axis=0),uv,ids.reshape(-1,3)


def layer(src, doc, data, node, part, limit):
    mat = doc['materials'][part['material']]
    slot = mat['name']
    pbr = mat['pbrMetallicRoughness']
    tex = pbr['baseColorTexture']
    for channel, binding in [('color',tex),('arm',pbr['metallicRoughnessTexture']),('normal',mat['normalTexture'])]:
        image = doc['images'][doc['textures'][binding['index']]['source']]
        source = src/image['uri']
        dest = ROOT/(slot+'_'+channel)
        if channel=='color' and (src/'alpha.png').exists() and (slot.endswith('leaves') or slot.startswith('grass')):
            rgb = Image.open(source)
            rgb.putalpha(Image.open(src/'alpha.png').convert('L'))
            rgb.save(dest.with_suffix('.png'))
        else:
            shutil.copyfile(source,dest.with_suffix('.jpg'))
    rot = Rotation.from_quat(node.get('rotation',[0,0,0,1]))
    attrs = part['attributes']
    v = rot.apply(read(doc,data,attrs['POSITION']))
    n = rot.apply(read(doc,data,attrs['NORMAL']))
    uv = read(doc,data,attrs['TEXCOORD_'+str(tex.get('texCoord',0))])
    xf = tex.get('extensions',{}).get('KHR_texture_transform',{})
    uv = uv * xf.get('scale',[1,1])+xf.get('offset',[0,0])
    ids = read(doc,data,part['indices']).reshape(-1,3)
    if slot.endswith('leaves'):
        v,n,uv,ids = shoots(v)
    else:
        v,n,uv,ids = simplify(v,n,uv,ids,limit)
    if slot.startswith('tree_small'):
        v[:,2] -= v[:,1]*.136
        v *= [1.63,1.99,1.63]
    return slot,v,n,uv,ids


def firs():
    raw = (VERGE/'plants.glb').read_bytes()
    length = int.from_bytes(raw[12:16],'little')
    doc = json.loads(raw[20:20+length])
    data = raw[28+length:]
    for node in doc['nodes'][:2]:
        layers = []
        for part in doc['meshes'][node['mesh']]['primitives']:
            slot = doc['materials'][part['material']]['name']
            v,n,uv = (read(doc,data,part['attributes'][a]) for a in ['POSITION','NORMAL','TEXCOORD_0'])
            ids = read(doc,data,part['indices']).reshape(-1,3)
            if slot.endswith('_twig'):
                # Pair the two photographed sprays at each tip. Keep full
                # whorls through the crown, selecting by branch, never by face.
                rng = np.random.default_rng(360)
                tips = v.reshape(-1,8,3)
                ix = rng.choice(len(tips),min(1950,len(tips)),replace=False)
                scale = min(1.55,(len(tips)/len(ix))**.34)
                at = tips[ix].mean(axis=1,keepdims=True)
                v = (at+(tips[ix]-at)*scale).reshape(-1,3)
                uv = uv.reshape(-1,8,2)[ix].reshape(-1,2)
                n = n.reshape(-1,8,3)[ix].reshape(-1,3)
                ids = ids[:len(ix)*4]
            else:
                v,n,uv,ids = simplify(v,n,uv,ids,1400)
            layers.append((slot,v*[.68,.60,.68],n,uv,ids))
        yield node['name'],layers


def project(name,layers):
    """Orthographic textured splats from three bearings for the distant stand."""
    res = 512
    img = np.zeros((res,3*res,4),dtype=np.uint8)
    points = np.vstack([part[1] for part in layers])
    r = np.linalg.norm(points[:,[0,2]],axis=1).max()+.03
    h = points[:,1].max()+.03
    quads,coords,tri,normals = [],[],[],[]
    rng = np.random.default_rng(97)
    for j in range(3):
        theta = j*np.pi/3
        right = np.array([np.cos(theta),0.,np.sin(theta)])
        depth = np.cross(right,[0.,1.,0.])
        coords.extend([((j+x)/3,y) for x,y in [(0,1),(1,1),(1,0),(0,0)]])
        quads.extend([right*x+[0,y,0] for x,y in [(-r,0),(r,0),(r,h),(-r,h)]])
        normals.extend([[0,1,0]]*4)
        tri.extend(4*j+np.array([[0,1,2],[0,2,3]]))
        z = np.full((res,res),-1e9)
        for slot,v,n,uv,ids in layers:
            root = VERGE if slot.startswith('fir_') else ROOT
            path = next(root.glob(slot+'_color.???'))
            tex = np.asarray(Image.open(path).convert('RGBA'))
            a,b,c = v[ids].transpose(1,0,2)
            area = np.linalg.norm(np.cross(b-a,c-a),axis=1)
            samples = np.repeat(ids,np.clip(np.ceil(area*res**2/(r*h)*1.6),3,820).astype(int),axis=0)
            for cut in range(0,len(samples),150000):
                ix = samples[cut:cut+150000]
                w = rng.dirichlet([1,1,1],len(ix))[:,:,None]
                q = (v[ix]*w).sum(axis=1)
                u,t = ((uv[ix]*w).sum(axis=1)%1 * tex.shape[0]).astype(int).T
                rgb = tex[t,u].copy()
                x = np.clip(((q@right/(2*r)+.5)*res).astype(int),0,res-1)
                y = np.clip(((1-q[:,1]/h)*res).astype(int),0,res-1)
                d = q@depth
                mask = (rgb[:,3]>60)&(d>z[y,x])
                x,y,d,colors = x[mask],y[mask],d[mask],rgb[mask]
                z[y,x] = d
                colors[:,3] = 255
                colors[:,:3] = colors[:,:3] * np.clip(.46+.36*(1-y/res)+.32*d/r,.30,1.)[:,None]
                img[y,j*res+x] = colors
    dist,nearest = distance_transform_edt(img[:,:,3]==0,return_indices=True)
    img[dist<1.5] = img[tuple(nearest[:,dist<1.5])]
    Image.fromarray(img).save(ROOT/(name+'_horizon.png'))
    return [(name+'_horizon',np.array(quads),np.array(normals),np.array(coords),np.array(tri))]


def write_glb(groups, destination=None):
    doc = dict(asset={'version':'2.0'},scenes=[{'nodes':[]}],scene=0,nodes=[],meshes=[],materials=[],accessors=[],bufferViews=[])
    data = bytearray()
    def add(values,index=False):
        values = np.ascontiguousarray(values,dtype='<u4' if index else '<f4')
        item = dict(bufferView=len(doc['bufferViews']),componentType=5125 if index else 5126,
                    count=len(values),type='SCALAR' if index else 'VEC'+str(values.shape[1]))
        if not index:
            item.update(min=values.min(axis=0).tolist(),max=values.max(axis=0).tolist())
        doc['bufferViews'].append(dict(buffer=0,byteOffset=len(data),byteLength=values.nbytes))
        data.extend(values.tobytes())
        doc['accessors'].append(item)
        return len(doc['accessors'])-1
    for key,layers in groups.items():
        prim = []
        for slot,v,n,uv,ids in layers:
            mat = {'name':slot}
            if mat not in doc['materials']:
                doc['materials'].append(mat)
            prim.append(dict(material=doc['materials'].index(mat),indices=add(ids.ravel(),True),
                             attributes=dict(POSITION=add(v),NORMAL=add(n),TEXCOORD_0=add(uv))))
        doc['scenes'][0]['nodes'].append(len(doc['nodes']))
        doc['nodes'].append(dict(name=key,mesh=len(doc['meshes'])))
        doc['meshes'].append(dict(name=key,primitives=prim))
        print(key, [len(p[-1]) for p in layers])
    doc['buffers']=[dict(byteLength=len(data))]
    header=json.dumps(doc,separators=(',',':')).encode()
    header+=b' '*(-len(header)%4)
    with (destination or ROOT/'woodlot.glb').open('wb') as f:
        f.write(struct.pack('<4sIII4s',b'glTF',2,28+len(header)+len(data),len(header),b'JSON'))
        f.write(header)
        f.write(struct.pack('<I4s',len(data),b'BIN\0'))
        f.write(data)


def meadow(groups, count, seed):
    """Spread rooted stolons on the soil, retaining the source's folds and UVs."""
    rng = np.random.default_rng(seed)
    parts = [[],[],[],[]]
    base = 0
    for i in range(count):
        slot,v,n,uv,ids = groups['sod'+str(rng.integers(3))]
        rot = Rotation.from_rotvec([0,rng.random()*6.283,0])
        point = rng.uniform(-.33,.33,3)
        point[1] = -.008
        size = rng.uniform(1.5,3.2)
        if count<6:
            size *= 1.48
        world = point + rot.apply(v)*[size,size*1.25,size]
        for dst,src in zip(parts,[world,normalize(rot.apply(n)+[0,1.44,0]),uv,ids+base]):
            dst.append(src)
        base += len(v)
    return [(slot,*(np.vstack(rows) for rows in parts))]


def hayfield(seed):
    """Bow and taper individual blades along the photographs in the verge atlas."""
    rng = np.random.default_rng(seed)
    verts,norms,uv,faces = [],[],[],[]
    for base in rng.uniform(-.43,.43,(19,3)):
        h = rng.uniform(.14,.38)
        base[1] = -.023
        for i in range(5):
            u,lo,hi = [(.045,.04,.965),(.155,.25,.77),(.374,.30,.69),
                       (.678,.2,.8),(.933,.13,.935)][i]
            a = rng.random()*np.pi*2
            side = np.array([np.cos(a),0,np.sin(a)])
            lean = np.cross(side,[0,1,0])*h*rng.uniform(.2,.83)
            root = base + side*rng.uniform(-.048,.048)
            length = h*rng.uniform(.63,1.21)
            start = len(verts)
            for t,r in [(0,.011),(.54,.008),(1,.0018)]:
                for sign in (-1,1):
                    verts.append(root + side*r*sign + lean*t*t + [0,length*t,0])
                    norms.append([0,1,0])
                    uv.append([u+sign*.006,hi+(lo-hi)*t])
            for j in (0,2):
                faces.extend(start+j+np.array([[0,1,2],[1,3,2]]))
    return [('grass_medium_02',np.array(verts),np.array(norms),np.array(uv),np.array(faces))]


def current():
    """Short wind waves and oblique interference. Bake the periodic slope field."""
    rng = np.random.default_rng(844)
    yy,xx = np.mgrid[0:512,0:512]*np.pi/256
    normal = np.zeros((512,512,3))
    normal[:,:,2] = 1
    for i in range(46):
        a,b = int(rng.integers(-21,22)),int(rng.integers(6,68))
        wave = np.cos(xx*a+yy*b+rng.uniform(0,2*np.pi))/(a*a+b*b)**.5
        normal[:,:,0] += wave*.084*a
        normal[:,:,1] += wave*.067*b
    pixels = normal/np.linalg.norm(normal,axis=2,keepdims=True)
    Image.fromarray(((pixels*.5+.5)*255).astype('uint8')).save(ROOT/'current.png')


def bake(cache):
    ROOT.mkdir(parents=True,exist_ok=True)
    acquire(cache)
    current()
    groups = dict(firs())
    for key,(label,indices,count) in SCANS.items():
        src = cache/key
        doc = json.loads((src/(key+'.gltf')).read_bytes())
        data = (src/(key+'.bin')).read_bytes()
        for i,j in enumerate(indices):
            node = doc['nodes'][j]
            groups[label+str(i)] = [layer(src,doc,data,node,p,count) for p in doc['meshes'][node['mesh']]['primitives']]
    for key in ['fir0','fir1','hardwood0']:
        groups[key+'_far'] = project(key,groups[key])
    singles = {k:groups.pop(k)[0] for k in ['sod0','sod1','sod2']}
    for i,count in enumerate([14,10,4]):
        groups['sod'+str(i)] = meadow(singles,count,107+i)
    groups["rough0"] = hayfield(132)
    groups["rough1"] = hayfield(371)
    write_glb(groups)


if __name__=='__main__':
    bake(Path(sys.argv[1]))
