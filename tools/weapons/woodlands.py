"""Exterior art generator. Run with Python 3.11, bpy 4.3, numpy 1.26, scipy.
Read the frozen reference snapshot, never the outputs from an earlier run.
Only material bindings, texture data and the scene hierarchy survive export.
"""
import argparse
import io
import json
from pathlib import Path
import struct
import subprocess

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
REFERENCE = "fcdb0ea1bbd65d8f58a305a05e11b80a00a04a8f"
TYPES = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}


class Scene:
    def __init__(self, blob):
        size = struct.unpack_from('<I', blob, 12)[0]
        self.doc = json.loads(blob[20:20+size])
        self.data = memoryview(blob)[28+size:]
        self.views = self.doc.pop('bufferViews')
        self.inputs = self.doc.pop('accessors')
        self.doc.update(bufferViews=[], accessors=[])
        self.output = bytearray()
        for image in self.doc.get('images', []):
            if 'bufferView' in image:
                view = self.views[image['bufferView']]
                start = view.get('byteOffset', 0)
                image['bufferView'] = self.view(self.data[start:start+view['byteLength']])

    def read(self, index):
        a = self.inputs[index]
        v = self.views[a['bufferView']]
        cols = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
        dtype = np.dtype(TYPES[a['componentType']])
        start = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        return np.ndarray((a['count'], cols), dtype, self.data, start,
                          (v.get('byteStride', cols*dtype.itemsize), dtype.itemsize))

    def view(self, data, **args):
        views = self.doc['bufferViews']
        views.append(dict(buffer=0, byteLength=len(data), byteOffset=len(self.output), **args))
        self.output.extend(data)
        self.output.extend(bytes(-len(data) % 4))
        return len(views)-1

    def write(self, values, name):
        values = np.asarray(values)
        size = values.shape[-1]
        assert np.isfinite(values).all() and len(values)
        kind = 5126 if size > 1 else (5123 if values.max() < 65536 else 5125)
        data = values.astype(TYPES[kind]).tobytes()
        entry = dict(bufferView=self.view(data, target=34963 if size == 1 else 34962),
                     componentType=kind, count=len(values), type=['','SCALAR','VEC2','VEC3','VEC4'][size])
        if name == 'POSITION':
            entry.update(min=values.min(axis=0).tolist(), max=values.max(axis=0).tolist())
        self.doc['accessors'].append(entry)
        return len(self.doc['accessors'])-1

    def save(self, path):
        self.doc['buffers'] = [dict(byteLength=len(self.output))]
        self.doc['asset']['generator'] = 'Last Haul / Woodlands exterior lofts'
        header = json.dumps(self.doc, separators=(',', ':')).encode()
        header += b' ' * (-len(header) % 4)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(struct.pack('<4sIII4s', b'glTF', 2, 28+len(header)+len(self.output),
                                     len(header), b'JSON') + header +
                         struct.pack('<I4s', len(self.output), b'BIN') + self.output)


def reference(path):
    return Scene(subprocess.check_output(['git','show',f'{REFERENCE}:{path.as_posix()}'], cwd=ROOT))


def islands(xyz, triangles):
    """Group coincident silhouette samples even across split normals and UV seams."""
    points, ids = np.unique(xyz.round(6), axis=0, return_inverse=True)
    faces = ids[triangles]
    roots = np.arange(len(points))
    while True:
        previous = roots.copy()
        np.minimum.at(roots, faces, roots[faces].min(axis=1)[:,None])
        roots = roots[roots]
        if np.array_equal(previous, roots):
            break
    for root in np.unique(roots):
        subset = roots[faces[:,0]] == root
        used, local = np.unique(faces[subset], return_inverse=True)
        yield points[used], local.reshape(-1,3), triangles[subset]


from scipy.spatial import ConvexHull, cKDTree
from scipy.ndimage import gaussian_filter
from woodlands_trim import decorate
import fast_simplification
import mcubes


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-15)


def envelope(vertices, samples):
    """Retain each visual anchor and full silhouette extents."""
    return ((vertices-vertices.min(0))/np.maximum(np.ptp(vertices, axis=0), 1e-12)
            * np.ptp(samples, axis=0) + samples.min(0))


def rings(profile, simple_caps=False):
    """Skin closed paths, with independent centres for the two cap fans."""
    rows, n, _ = profile.shape
    pts = np.vstack([profile.reshape(-1,3), profile[0].mean(0), profile[-1].mean(0)])
    a = np.arange(n*(rows-1))
    b = a // n*n + (a+1)%n
    c = np.arange(n)
    d = (c+1)%n
    last = n*(rows-1)
    faces = np.vstack([np.stack([a,b,b+n],1), np.stack([a,b+n,a+n],1),
                       np.stack([c*0+last+n,d,c],1),
                       np.stack([c*0+last+n+1,last+c,last+d],1)])
    if simple_caps:
        # Small flat faces need a broad centre, without a pinched fan.
        k = np.arange(1,n-1)
        fan = np.stack([np.zeros_like(k),k,k+1],1)
        return pts[:-2], np.vstack([faces[:-2*n],fan[:,::-1],fan+last])
    return pts, faces


def extruded(samples, soft, large, density):
    """Fit a new rounded extrusion or turned surface to two planar outlines."""
    for axis in range(3):
        cross = np.roll(samples, 2-axis, axis=1)
        levels = np.unique(cross[:,2])
        if len(levels) != 2:
            continue
        a,b = [cross[cross[:,2]==z,:2] for z in levels]
        if len(a) != len(b) or len(a) < 3:
            continue
        if not np.allclose(a,b,atol=1e-6):
            continue
        hull = ConvexHull(a)
        if len(hull.vertices) != len(a):
            continue
        path = a[hull.vertices]
        mid = path.mean(0)
        radius = np.linalg.norm(path-mid, axis=1)
        depth = levels[1]-levels[0]
        shortest = min(depth, *np.ptp(path,axis=0))
        lathe = len(path) >= 6 and np.std(radius) < .025*radius.mean()
        tiny = max(np.ptp(samples,axis=0)) < .022
        # Distinct curvature for cast cases, soft mouldings and turned trim.
        if lathe:
            sides = max(16, min(64, 4*round(density*7)))
            angles = np.arange(sides)*2*np.pi/sides
            outline = np.stack([np.cos(angles),np.sin(angles)],1)*radius.mean()+mid
        else:
            steps = max(2,min(7,round(3.2*density)))
            t = np.linspace(0,1,steps+1)[:,None,None]
            prev = np.roll(path,1,axis=0)-path
            nxt = np.roll(path,-1,axis=0)-path
            reach = np.minimum(np.linalg.norm(prev,axis=1),np.linalg.norm(nxt,axis=1))
            reach = np.minimum(reach*.395,shortest*(.075 if tiny else (.42 if soft else .21)))[:,None]
            outline = (path + (1-t)**2*unit(prev)*reach + t**2*unit(nxt)*reach)
            outline = outline.transpose(1,0,2).reshape(-1,2)
        inset = min(shortest*(.04 if tiny else (.21 if soft else .115)),depth*.22)
        # A shallow crown and recessed seam separate the rim from the central panel.
        steps = max(2,min(5,round(2.8*density)))
        lip = [(inset*(1-np.cos(t)),inset*(1-np.sin(t))) for t in np.linspace(0,np.pi/2,steps+1)]
        if large and depth > shortest*1.2:
            lip += [(inset*1.21,0), (inset*1.45,inset*.23),
                    (inset*1.79,inset*.23), (inset*2.02,0)]
        sections = lip + [(depth-z,r) for z,r in reversed(lip)]
        if soft and large:
            sections.insert(len(lip),(depth*.50,-shortest*.033))
        loops = []
        # Offset perpendicular to the outline, avoiding stretched cap bevels.
        e = unit(np.roll(outline,-1,axis=0)-outline)
        normal = unit(e+np.roll(e,1,axis=0))[:,[1,0]]*[1,-1]
        for z,r in sections:
            xy = outline-normal*r
            loops.append(np.column_stack((xy,np.full(len(xy),levels[0]+z))))
        v,f = rings(np.array(loops),tiny)
        return envelope(np.roll(v,axis-2,axis=1),samples), f
    return None


def scan(points, faces, dims, axis):
    """Rasterize depth crossings at cell centres, along the shortest dimension."""
    order = np.roll(np.arange(3), 2-axis)
    shape = dims[order]
    field = np.zeros(shape, np.int16)
    scaled = ((points-points.min(0))/np.ptp(points,axis=0)*dims)[:,order]
    for a,b,c in scaled[faces]:
        d,e = b-a,c-a
        det = d[0]*e[1]-d[1]*e[0]
        if abs(det) < 1e-10:
            continue
        lo = np.minimum(np.minimum(a,b),c).astype(int)
        hi = np.minimum(np.ceil(np.maximum(np.maximum(a,b),c)).astype(int),shape)
        i,j = np.mgrid[lo[0]:hi[0],lo[1]:hi[1]]
        x,y = i+.500013-a[0],j+.500047-a[1]
        u,v = (x*e[1]-y*e[0])/det,(y*d[0]-x*d[1])/det
        keep = (u>=0)&(v>=0)&(u+v<=1)
        z = np.rint(a[2]+d[2]*u[keep]+e[2]*v[keep]).astype(int)
        mask = z < shape[2]
        field[i[keep][mask],j[keep][mask],z[mask]] += 1
    return (field.cumsum(axis=2,dtype=np.int16)%2).transpose(np.argsort(order))


def sculpt(points, faces, target, soft, casing):
    """Re-draw complex silhouettes as a new continuous volume, then contour it."""
    size = np.ptp(points, axis=0)
    # Thin panels need enough depth samples for a rolled edge.
    span = np.clip(np.sqrt(target)*2.8, 30, 470)
    dims = np.maximum(np.round(size/size.max()*span).astype(int),14)
    edges = np.sort(np.stack([faces,np.roll(faces,-1,axis=1)],2).reshape(-1,2),axis=1)
    closed = np.all(np.unique(edges,axis=0,return_counts=True)[1]==2)
    if closed:
        filled = scan(points,faces,dims,dims.argmin())
    else:
        filled = sum(scan(points,faces,dims,i) for i in range(3)) >= 2
    if filled.mean() < .004:
        return panel(points)
    if casing:
        # Sculpt the broad side panels as a continuous swept shell. Keep the
        # vertical outline, and round the crown into two broad side flats.
        x,y,z = np.ogrid[0:dims[0],0:dims[1],0:dims[2]]
        x = (x+.5)/dims[0]
        y = (y+.5)/dims[1]
        z = abs(2*(z+.5)/dims[2]-1)
        crown = np.maximum(0,y-.56)/.42
        foot = np.maximum(0,.21-y)/.21
        ends = np.maximum(0,abs(x-.5)-.46)/.04
        radius = 1-.32*crown**1.4-.17*foot-.18*ends**2
        radius -= .042*np.exp(-((y-.32)/.035)**2)
        filled = filled.any(axis=2,keepdims=True) & (z < radius)
    field = np.pad(filled.astype('f'),5)
    sigma = min(1.8 if soft else 1.25, dims.min()*(.092 if soft else .068))
    # Keep fine openings on complex castings. The broad pass gives mouldings
    # a softer shoulder, the narrow one keeps the silhouette legible.
    broad = gaussian_filter(field, sigma*1.32)
    field = .65*gaussian_filter(field, sigma*.68) + .35*broad
    v,f = mcubes.marching_cubes(field, .475)
    if not len(f):
        return panel(points)
    if len(f) > target:
        v,f = fast_simplification.simplify(v,f.astype(np.int32), target_count=int(target), agg=5)
    # Relax staircase marks on oblique contours without shrinking the bounds.
    edges = np.stack((f,np.roll(f,-1,axis=1)),2).reshape(-1,2)
    left,right = edges.T
    count = np.maximum(np.bincount(left,minlength=len(v)),1)
    for strength in (.46,.34,-.31):
        avg = np.column_stack([np.bincount(left,col[right],minlength=len(v))/count for col in v.T])
        v += strength*(avg-v)
    return envelope(v,points), f.astype(int)


def panel(points):
    """Give thin decorative inlays a rolled perimeter and a back face."""
    centre = points.mean(0)
    basis = np.linalg.svd(points-centre,full_matrices=True)[2]
    basis[2] = np.cross(basis[0],basis[1])
    xy = ((points-centre)@basis.T)[:,:2]
    path = xy[ConvexHull(xy).vertices]
    h = np.ptp(xy,axis=0).min()*.015
    loops = [np.column_stack((path*s,np.full(len(path),z*h))) for s,z in
             [(.93,-1),(1,-.6),(1,.6),(.93,1)]]
    v,f = rings(np.array(loops))
    return v@basis+centre,f


def surface_data(v, f):
    """Angle-weighted normals and a convexity mask for the finish shader."""
    a,b,c = v[f].transpose(1,0,2)
    normal = unit(np.cross(b-a,c-a))
    n = np.zeros_like(v)
    mean = np.zeros_like(v)
    samples = np.zeros(len(v))
    for i in range(3):
        x,y,z = v[np.roll(f,-i,axis=1)].transpose(1,0,2)
        u,w = unit(y-x),unit(z-x)
        angle = np.arccos(np.clip((u*w).sum(1),-1,1))
        np.add.at(n,f[:,i],normal*angle[:,None])
        np.add.at(mean,f[:,i],-u-w)
        np.add.at(samples,f[:,i],2)
    n = unit(n)
    curvature = (n*mean).sum(1)/np.maximum(samples,1)
    mask = np.clip(curvature*3.5,0,1)
    return n, np.stack([mask, np.clip(-curvature*3,0,1),np.zeros_like(mask),np.ones_like(mask)],1)


def transfer(v, f, xyz, tri, uv, palette, atlas):
    """Project texture coordinates from the nearest reference patch."""
    old = xyz[tri].astype(float)
    tree = cKDTree(old.mean(1))
    if palette:
        # One swatch per triangle. Do not interpolate through adjacent swatches.
        which = tree.query(v[f].mean(1))[1]
        swatches = uv[tri[:,0]][which]
        return swatches.repeat(3,axis=0)
    candidates = tree.query(v,k=min(12,len(old)))[1].reshape(len(v),-1)
    a,b,c = np.moveaxis(old[candidates],2,0)
    u,w,d = b-a,c-a,v[:,None]-a
    dot = lambda x,y: (x*y).sum(-1)
    aa,ab,bb,ad,bd = dot(u,u),dot(u,w),dot(w,w),dot(u,d),dot(w,d)
    det = np.maximum(aa*bb-ab*ab,1e-30)
    i = (ad*bb-bd*ab)/det
    j = (bd*aa-ad*ab)/det
    blend = np.maximum(np.stack([1-i-j,i,j],2),0)
    blend /= blend.sum(-1,keepdims=True)
    dist = np.linalg.norm((old[candidates]*blend[...,None]).sum(2)-v[:,None],axis=2)
    pick = np.arange(len(v)),dist.argmin(1)
    patch = uv[tri[candidates[pick]]]
    projected = (patch*blend[pick][...,None]).sum(1)
    if not atlas:
        return projected
    # A triangle straddling UV islands must never interpolate across unrelated
    # artwork. Project those corners into a single local atlas triangle.
    corners = projected[f]
    split = np.ptp(corners,axis=1).max(1) > .022
    query = v[f[split]]
    if len(query):
        chosen = tree.query(query.mean(1))[1]
        ref = old[chosen]
        basis = ref[:,1:] - ref[:,:1]
        weights = (query-ref[:,:1]) @ np.linalg.pinv(basis)
        bary = np.maximum(np.concatenate([1-weights.sum(2,keepdims=True),weights],2),0)
        bary /= bary.sum(2,keepdims=True)
        corners[split] = bary @ uv[tri[chosen]]
    return corners.reshape(-1,2)


def design(path, scene, requested):
    pieces = []
    atlas_pixels = None
    if path.stem.startswith('vektor_m45'):
        image = next(i for i in scene.doc['images'] if 'albedo' in i['name'].lower())
        view = scene.doc['bufferViews'][image['bufferView']]
        start = view['byteOffset']
        atlas_pixels = np.asarray(Image.open(io.BytesIO(scene.output[start:start+view['byteLength']])))
    for mesh in scene.doc['meshes']:
        for p in mesh['primitives']:
            attr = p['attributes']
            xyz = scene.read(attr['POSITION'])
            uv = scene.read(attr['TEXCOORD_0'])
            material = scene.doc['materials'][p['material']]['name'].lower()
            label = mesh['name'].lower()+' '+material
            soft = any(s in label for s in ('rubber','wood','polymer','grip','stock','saddle','molded','pad','composite','bakelite'))
            palette = material.startswith('qt_')
            shapes = []
            for pts,f,t in islands(xyz,scene.read(p['indices']).reshape(-1,3)):
                size = np.ptp(pts,axis=0)
                if len(pts)<3:
                    continue
                area = np.sum(size*np.roll(size,1))
                score = (area**.39)*(len(pts)**.34)
                shapes.append((pts.astype(float),f,t,score))
            pieces.append((p,xyz,uv,soft,palette,shapes,label))
    weight = sum(s[-1] for piece in pieces for s in piece[-2])
    count = 0
    for p,xyz,uv,soft,palette,shapes,label in pieces:
        coords,triangles,normals,colors,textures = [],[],[],[],[]
        offset = 0
        for pts,faces,original,score in shapes:
            target = int(max(130,requested*score/weight))
            large = target > 460
            result = panel(pts) if len(pts)<4 or min(np.ptp(pts,axis=0))<1e-7 else extruded(pts,soft,large,np.sqrt(target/340))
            if result is None:
                casing = path.stem in ('pistol','m1911') and 'action' in label and len(pts)>100
                result = sculpt(pts,faces,target,soft,casing)
            v,f = result
            a,b,c = v[f].transpose(1,0,2)
            f = f[np.linalg.norm(np.cross(b-a,c-a),axis=1)>1e-14]
            # Quadric collapse can leave an isolated pair of opposing faces.
            _, inverse, copies = np.unique(np.sort(f,1),axis=0,return_inverse=True,return_counts=True)
            f = f[copies[inverse]==1]
            if not len(f):
                continue
            used, remap = np.unique(f,return_inverse=True)
            v,f = v[used],remap.reshape(-1,3)
            trim = list(decorate(v,f,path.parent.name,label,soft,palette,target,rings))
            body = len(v)
            for extra,indices in trim:
                f = np.vstack([f,indices+len(v)])
                v = np.vstack([v,extra])
            n,mask = surface_data(v,f)
            if np.any(np.linalg.norm(n,axis=1)<.99):
                raise ValueError(f'{path}: invalid normal in {label}')
            mask[body:,1] = np.maximum(mask[body:,1],.68)
            atlas = 'vektor m45 pbr' in label
            if atlas and atlas_pixels is not None:
                # Keep the colour of each moulding continuous where the old
                # faceted UV islands alternated between dark and olive swatches.
                coords_uv = uv[original].mean(1) % 1
                pixels = (coords_uv * atlas_pixels.shape[1::-1]).astype(int)
                swatches = atlas_pixels[pixels[:,1],pixels[:,0],:3].astype(float)
                same = np.linalg.norm(swatches-np.median(swatches,axis=0),axis=1) < 32
                if same.mean() > .6:
                    original = original[same]
            tex = transfer(v,f,xyz,original,uv,palette,atlas)
            if palette or atlas:
                # Weld only corners sharing the same UV.
                keys = np.column_stack((f.ravel(),tex))
                _,keep,idx = np.unique(keys,axis=0,return_index=True,return_inverse=True)
                sel = f.ravel()[keep]
                v,n,mask,tex,f = v[sel],n[sel],mask[sel],tex[keep],idx.reshape(-1,3)
            coords.append(v)
            normals.append(n)
            textures.append(tex)
            colors.append(mask[:,:2])
            triangles.append(f+offset)
            offset += len(v)
            count += len(f)
        attrs = dict(POSITION=coords,NORMAL=normals,TEXCOORD_0=textures,TEXCOORD_1=colors)
        p['attributes'] = {key:scene.write(np.vstack(vals).astype('f'),key) for key,vals in attrs.items()}
        p['indices'] = scene.write(np.vstack(triangles).reshape(-1,1),'indices')
    return count


def budget(path, category):
    if category:
        return {'scope':7500, 'experimental_optic':8400, 'electronics':4500,
                'grip':3800, 'guard':6800, 'stock':6500, 'chassis':9000,
                'rail_cover':2000, 'compact_optic':4800}.get(category,3200)
    if path.stem.removesuffix('_split') == path.parent.name:
        return 22000 if path.stem in ('pistol','m1911','coachgun') else 38500
    if path.stem == 'receiver':
        return 28500 if path.parent.name=='parallax' else 14500
    return 6300 if path.stem.startswith(('stock','barrel','handguard','scope')) else 3200


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--output',type=Path,required=True)
    parser.add_argument('--match',default='')
    args = parser.parse_args()
    catalog = Path('assets/weapons/attachments/manifest.json')
    raw = (ROOT/catalog).read_text(encoding='utf8')
    rows = json.loads(raw)
    parts = {row['model']: row for row in rows if row.get('model')}
    paths = subprocess.check_output(['git','ls-tree','-r','--name-only',REFERENCE,'assets/weapons'],cwd=ROOT,text=True)
    for name in paths.splitlines():
        if not name.endswith('.glb') or args.match not in name:
            continue
        path = Path(name)
        row = parts.get(name,{})
        scene = reference(path)
        target = budget(path,row.get('category'))
        count = design(path,scene,target)
        scene.save(args.output/path)
        print(name,count,target,flush=True)
        if row:
            row['triangles'] = count
    if not args.match:
        (args.output/catalog).write_text(json.dumps(rows,indent=2,ensure_ascii=False)+'\n',encoding='utf8')


if __name__ == '__main__':
    main()

