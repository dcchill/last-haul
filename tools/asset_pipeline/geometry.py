"""Read-only GLB inventory. Geometry, animations, and metadata remain byte-identical."""
import json
import struct
import numpy as np
from PIL import Image, ImageDraw
from core import ROOT, check, confined, sha


def atlas_maps(doc, asset):
    """All selected slots must use one opaque UV0 base/normal/ORM set."""
    check(set(asset['substrates'])==set(asset['slots']), 'E_SUBSTRATE declare every selected slot')
    def image(ref):
        check('index' in ref and ref.get('texCoord',0)==0 and not ref.get('extensions'), 'E_ATLAS UV0')
        tex = doc['textures'][ref['index']]
        name = doc['images'][tex['source']].get('uri','')
        check(name.lower().endswith('.png') and name.lower() not in ('basecolor.png','normal.png','orm.png'),
              'E_ATLAS requires distinct sibling PNGs outside the generated names')
        return name
    maps = {}
    for mat in doc['materials']:
        if mat.get('name') not in asset['slots']:
            continue
        pbr = mat.get('pbrMetallicRoughness',{})
        current = dict(basecolor=image(pbr.get('baseColorTexture',{})),
                       normal=image(mat.get('normalTexture',{})),
                       orm=image(pbr.get('metallicRoughnessTexture',{})))
        check(mat.get('alphaMode','OPAQUE')=='OPAQUE' and image(mat.get('occlusionTexture',{}))==current['orm']
              and len(set(current.values()))==3 and (not maps or current==maps),'E_ATLAS incompatible slots')
        maps = current
    return maps


def inspect(asset, surfaces=None):
    source = confined(ROOT/'assets',asset['source'][7:])
    check(source.stat().st_size <= 256*2**20,'E_SIZE')
    with source.open('rb') as stream:
        magic,version,total,n,label = struct.unpack('<4sIII4s',stream.read(20))
        check((magic,version,total,label)==(b'glTF',2,source.stat().st_size,b'JSON'),'E_GLB')
        doc = json.loads(stream.read(n))
        length,kind = struct.unpack('<I4s',stream.read(8))
        check(kind==b'BIN\0' and len(doc['buffers'])==1 and 'uri' not in doc['buffers'][0],'E_BUFFER')
        data = stream.read(length)
    files = [source,source.with_suffix('.glb.import')]
    for im in doc.get('images',[]):
        if 'uri' in im:
            name = im['uri']
            check('/' not in name and '\\' not in name and '%' not in name and
                  name.lower().endswith(('.png','.jpg','.jpeg')), 'E_IMAGE_URI')
            files.append(confined(source.parent,name))
    for name in asset['references']:
        check(name.startswith('Documentation/'),'E_REFERENCE')
        path = confined(ROOT/'Documentation',name[14:])
        with Image.open(path) as ref:
            ref.verify()
        files.append(path)
    if asset['condition']:
        files += [ROOT/p for p in ['assets/loot/helmet_steel.res','scripts/art/item_models.gd',
                  'scripts/inventory/item_stack.gd','shaders/loot.gdshader','shaders/loot_wear.gdshaderinc',
                  'data/items.json','assets/loot/grain.png','assets/loot/wear/patina.png','assets/loot/wear/fibre.png']]
    deps = {p.relative_to(ROOT).as_posix():sha(p) for p in files}

    def array(index):
        a = doc['accessors'][index]
        view = doc['bufferViews'][a['bufferView']]
        dtype = np.dtype({5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']])
        width = {'SCALAR':1,'VEC3':3,'VEC2':2}[a['type']]
        return np.ndarray((a['count'],width),dtype,data,
                          view.get('byteOffset',0)+a.get('byteOffset',0),
                          (view.get('byteStride',width*dtype.itemsize),dtype.itemsize))

    mats = [m.get('name','') for m in doc['materials']]
    check(set(asset['slots'])<=set(mats),'E_SLOTS')
    stats = dict(nodes=len(doc['nodes']),skins=len(doc.get('skins',[])),slots=mats,
                 animations=len(doc.get('animations',[])),uv=[],triangles=0,vertices=0,
                 source_sha256=sha(source),vertex_splits=0)
    bounds = []
    for mesh in doc['meshes']:
        for prim in mesh['primitives']:
            attrs = prim['attributes']
            points = array(attrs['POSITION'])
            faces = (array(prim['indices']) if 'indices' in prim else np.arange(len(points))).reshape(-1,3)
            check(prim.get('mode',4)==4 and faces.max()<len(points) and np.isfinite(points).all(),'E_MESH')
            stats['triangles'] += len(faces)
            stats['vertices'] += len(points)
            bounds.append([points.min(0).tolist(),points.max(0).tolist()])
            if 'material' not in prim or mats[prim['material']] not in asset['slots']:
                continue
            check('NORMAL' in attrs and 'TEXCOORD_0' in attrs,'E_UV needs reviewed source')
            normals = array(attrs['NORMAL'])
            check(np.isfinite(normals).all() and np.min(np.linalg.norm(normals,axis=1))>.5,'E_NORMALS')
            coords = array(attrs['TEXCOORD_0'])
            check(np.isfinite(coords).all(),'E_UV nonfinite')
            uv = coords[faces]
            delta = uv[:,1:]-uv[:,0:1]
            signed = np.linalg.det(delta)
            triangles = points[faces]
            if surfaces is not None:
                surfaces.append((triangles,uv))
            area = np.linalg.norm(np.cross(triangles[:,1]-triangles[:,0],
                                           triangles[:,2]-triangles[:,0]),axis=1)
            ratios = np.sqrt(abs(signed)/np.maximum(area,1e-12))
            # Conservative occupancy on 128px grid. Shared edges can overcount.
            hit = Image.new('I',(128,128))
            draw = ImageDraw.Draw(hit)
            for t in uv:
                draw.polygon((t*127).flatten().tolist(),fill=1)
            stats['uv'].append(dict(slot=mats[prim['material']],bounds=[float(coords.min()),float(coords.max())],
                mirrored=int((signed<0).sum()),collapsed=int((abs(signed)<1e-10).sum()),
                density_px_m=(np.percentile(ratios,[5,50,95])*asset['size']).tolist(),
                overlap_or_wrap=bool(abs(signed).sum()*.5>np.asarray(hit).mean()+.01 or
                                     coords.min()<0 or coords.max()>1),
                uv2='TEXCOORD_1' in attrs,tangents='TANGENT' in attrs))
    check(stats['uv'],'E_UNUSED')
    stats['primitive_bounds_local'] = bounds
    stats['policy'] = 'UV0 tile/detail only, UV2 unchanged, unique lettering prohibited'
    if asset['policy']=='atlas':
        stats['atlas'] = atlas_maps(doc,asset)
        stats['skipped_uv'] = sum(u['collapsed'] for u in stats['uv'])
        check(stats['skipped_uv']<=asset.get('collapsed_uv_limit',0)
              and not any(u['overlap_or_wrap'] for u in stats['uv']), 'E_UV review atlas layout')
        stats['policy'] = 'Preserve authored UV0, skip audited collapsed triangles, UV2 unchanged'
    return deps,stats


def bends(tri):
    """Yield signed bends and both UV edge references, excluding open/non-manifold edges."""
    from collections import defaultdict
    edges = defaultdict(list)
    normal = np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])
    normal /= np.maximum(1e-10,np.linalg.norm(normal,axis=1,keepdims=True))
    for i,t in enumerate(tri):
        for a,b in ((0,1),(1,2),(2,0)):
            key = tuple(sorted((tuple(t[a]),tuple(t[b]))))
            edges[key].append((i,a,b))
    for pair in edges.values():
        if len(pair)==2:
            (i,a,b),(j,_,_) = pair
            v = tri[i,b]-tri[i,a]
            yield np.dot(np.cross(normal[i],normal[j]),v)/max(1e-9,np.linalg.norm(v)),pair


def masks(asset, folder):
    """Raster signed manifold edges on both sides of UV seams on reviewed atlases."""
    from scipy.ndimage import gaussian_filter
    surfaces = []
    _,geo = inspect(asset,surfaces)
    check(not any(u['collapsed'] or u['overlap_or_wrap'] for u in geo['uv']),
          'E_UNIQUE needs unique UVs or a tiling policy')
    n = asset['size']
    layers = [Image.new('L',(n,n)) for _ in range(3)]
    convex,cavity,contact = [ImageDraw.Draw(im) for im in layers]
    for tri,uv in surfaces:
        axis = int(np.argmax(np.ptp(tri.reshape(-1,3),axis=0)))
        span = tri[:,:,axis]
        # Restrict handling to the central band. Keep recessed faces quiet.
        band = np.exp(-((span.mean(1)-span.mean())/(np.ptp(span)*.29+1e-8))**2)
        for i,t in enumerate(tri):
            contact.polygon((uv[i]*(n-1)).flatten().tolist(),fill=int(64+168*band[i]))
        for bend,pair in bends(tri):
            if abs(bend)<.09:
                continue
            brush = convex if bend>0 else cavity
            for face,a,b in pair:
                brush.line((uv[face,[a,b]]*(n-1)).flatten().tolist(),fill=min(255,int(370*abs(bend))),
                           width=max(1,n//512))
    blurred = [gaussian_filter(np.asarray(im,dtype='f')/255,n/840) for im in layers]
    Image.fromarray((np.stack(blurred,2)*255).astype('uint8')).save(folder/'geometry_masks.png')
    return blurred
