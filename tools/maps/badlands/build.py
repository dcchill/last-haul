"""Bake the cropped GeoWorld ground, surface coverage, greyboxes and habitats.

Run with tools/geo/.venv/Scripts/python.exe. All distances are metres.
"""
from collections import Counter, defaultdict
import gzip
import io
import math
import struct
import sys
import json
from pathlib import Path

import numpy as np
import shapely as shp

from PIL import Image
from rasterio.features import rasterize
from rasterio.transform import from_bounds
from scipy import ndimage as ndi
from scipy.spatial import Delaunay

from survey import SOURCE, ROOT, CACHE, PLAY, SKY, VECTORS, PBF, elevation, features, crop
from geoworld import classify

OUT = ROOT / "data/terrain"
STEP, TILE = 8, 512
X0, Z0, X1, Z1 = -5632, -5376, 7680, 6656
RNG = np.random.default_rng(71265)
COUNTS = Counter()
# Each block is length-prefixed so Godot can bulk-load typed arrays.
def block(f, a):
    b = a if isinstance(a,bytes) else np.ascontiguousarray(a).tobytes()
    f.write(struct.pack("<I",len(b)))
    f.write(b)


def classify_map():
    layers = defaultdict(list)
    blocks = []
    strips = []
    for t, g in features():
        air = t.get("aeroway")
        inside = PLAY.intersects(g)
        if g.geom_type == "Polygon":
            a = classify.classify_area(t)
            if a and a["kind"] == "building" and g.area > 4:
                if not inside and g.area < 64:
                    continue
                h = classify.parse_width_m(t.get("height"))
                levels = classify.parse_width_m(t.get("building:levels"))
                if not h and levels:
                    h = 3.4 * levels
                if not h:
                    h = (14 if air == "hangar" or a["cls"] == "hangar" else
                         10 if g.area>1800 else 6.8 if g.area>520 else 4.2 if g.area>100 else 3.2)
                blocks.append((g,h,inside))
                layers["buildings"].append(g)
                COUNTS["buildings" if inside else "skyline"] += 1
            elif a and a["kind"] == "waterbody":
                if t.get("intermittent") != "yes" and t.get("seasonal") != "yes":
                    layers["water"].append(g)
                    COUNTS["pools"] += 1
                    continue
                layers["wash"].append(g)
                layers["basin"].append(g)
                COUNTS["seasonal_basins"] += inside
            elif air in ("apron","helipad") or t.get("amenity") == "parking":
                layers["concrete" if air else "road"].append(g)
            continue
        if classify.structure_info(t)["tunnel"]:
            continue
        if air in ("runway","taxiway","stopway"):
            width = classify.parse_width_m(t.get("width")) or (22 if air=="taxiway" else 46)
            layers["concrete"].append(g.buffer(width/2,cap_style="flat"))
            if air == "runway":
                strips.append([*g.coords[0],*g.coords[-1],width])
            COUNTS[air] += inside
            continue
        c = classify.classify_line(t)
        if not c:
            continue
        w = classify.width_for(t,c["width_key"],classify.DEFAULT_ROAD_WIDTH_M)[0]
        if c["category"]=="waterway":
            layers["wash"].append(g.buffer(max(2,w)))
            COUNTS["surface_channels"] += inside
        else:
            key = "track" if c["surface"]=="unpaved" else "road"
            layers[key].append(g.buffer(max(.8,w*.5),quad_segs=3))
            COUNTS["roads"] += inside
    layers["sediment"] = layers["wash"] + layers["track"]
    assert len(strips)==2
    return layers, blocks, strips


def burn(features, bounds, shape, all_touched=False):
    if not len(features):
        return np.zeros(shape,'u1')
    # South-positive coordinates. Rasterio's first row is the north edge.
    x,z,u,v = bounds
    return rasterize(features, out_shape=shape, transform=from_bounds(x,v,u,z,shape[1],shape[0]),
                     default_value=255, all_touched=all_touched, dtype="uint8")


def noise(shape, scale):
    raw = RNG.standard_normal((math.ceil(shape[0]/scale),math.ceil(shape[1]/scale))).astype("f")
    return ndi.zoom(raw,np.divide(shape,raw.shape),order=3)


def at(field, p):
    return ndi.map_coordinates(field, [(p[:,1]-Z0)/STEP,(p[:,0]-X0)/STEP],order=1,mode="nearest")


def ground(directory,layers,fiction=False):
    y = elevation(directory,X0,Z0,X1,Z1,STEP) if directory else np.load(SOURCE/'ellis.npz')['elevation']
    bounds = (X0-4,Z0-4,X1+4,Z1+4)
    developed = burn(layers["road"]+layers["concrete"]+layers["buildings"],bounds,y.shape,True)
    wash = burn(layers["wash"],bounds,y.shape,True)
    # Small cuts in open drainage, with culverts omitted. Never cut through paving.
    bare = 1-ndi.maximum_filter(developed,3).astype("f")/255
    wash = ndi.gaussian_filter(wash.astype("f")/255,.65)
    patch = noise(y.shape,19)*.6 + noise(y.shape,4)*.42 + noise(y.shape,75)*.75
    y += bare * (.10*noise(y.shape,1) - wash*.58)
    if fiction:
        from works import works
        works(y,developed)
    datum = math.floor(y.min())
    y -= datum
    dz,dx = np.gradient(y,STEP)
    grade = np.hypot(dx,dz)
    rock = np.clip((grade-.11)*3 + patch*.21,0,1)
    hollow = ndi.gaussian_filter(y,3)-y
    shade = np.clip(.74+patch*.108-hollow*.062, .27,.99)
    print("Survey",y.shape,datum,round(y.max(),2),flush=True)
    return y, datum, dx, dz, (rock, shade, wash), developed


def perimeter(poly, step):
    points = []
    for a,b in zip(poly.exterior.coords,list(poly.exterior.coords)[1:]):
        points.extend(np.linspace(a,b,math.ceil(math.dist(a,b)/step),endpoint=False))
    return np.asarray(points)


def tessellate(y):
    # Shared vertices on BOTH sides of the green edge. A clear strip around
    # each perimeter guarantees its edges occur in the Delaunay mesh.
    z,x = np.mgrid[Z0:Z1:STEP,X0:X1:STEP]
    inner = shp.contains_xy(PLAY.buffer(-3.3),x,z)
    outer = SKY.buffer(-18).difference(PLAY.buffer(5))
    coarse = shp.contains_xy(outer,x[::6,::6],z[::6,::6])
    p = np.concatenate([np.c_[x[inner],z[inner]],np.c_[x[::6,::6][coarse],z[::6,::6][coarse]],
                        perimeter(PLAY,6),perimeter(SKY,32)])
    tri = Delaunay(p)
    centre = p[tri.simplices].mean(axis=1)
    mask = shp.contains_xy(SKY,*centre.T)
    faces, centre = tri.simplices[mask], centre[mask]
    play = shp.contains_xy(PLAY,*centre.T)
    a,b,c = p[faces].transpose(1,0,2)
    q,r = b-a,c-a
    area = (q[:,0]*r[:,1]-q[:,1]*r[:,0])*.5
    print("area errors m2",area.min(),PLAY.area-area[play].sum(),SKY.area-area.sum(),flush=True)
    assert abs(PLAY.area-area[play].sum())<.1 and abs(SKY.area-area.sum())<.1
    keep = area>.0001
    faces,centre,play = faces[keep],centre[keep],play[keep]
    pos = np.c_[p[:,0],at(y,p),p[:,1]].astype("<f4")
    COUNTS.update(play_triangles=int(play.sum()),sky_triangles=int((~play).sum()))
    # Reuse the *rendered* triangles for plant roots and player footing.
    def heights(xz):
        ids = tri.find_simplex(xz)
        assert np.all(ids>=0)
        tr = tri.transform[ids]
        bary = np.einsum('nij,nj->ni',tr[:,:2],xz-tr[:,2])
        h = pos[tri.simplices[ids],1]
        return h[:,2]+((h[:,:2]-h[:,2:])*bary).sum(axis=1)
    return p, pos, faces, centre, play, heights


def tiles(centre, playable, size):
    grid = np.floor(centre/size).astype(int)
    keys = grid[:,0]*10000+grid[:,1]*2+playable
    order = keys.argsort(kind="stable")
    for ids in np.split(order, np.where(np.diff(keys[order]))[0]+1):
        i = ids[0]
        yield grid[i]*size, bool(playable[i]), ids


def make_masks(layers):
    trees = [shp.STRtree(layers[key]) for key in ["road","concrete","sediment","water"]]
    def mask(origin, high):
        # Two samples per axis for subpixel road coverage. Include a gutter
        # because each triangle belongs to its centroid's tile.
        pad, scale = (16,1) if high else (80,4)
        size = (TILE+pad*2)//scale
        x,z = origin-pad
        bb = (x,z,x+size*scale,z+size*scale)
        rect = shp.box(*bb)
        bands = []
        for tree in trees:
            geoms = tree.geometries[tree.query(rect)]
            pixels = burn(geoms, bb,(size*2,size*2))
            bands.append(pixels.reshape(size,2,size,2).mean(axis=(1,3),dtype="f").astype("u1"))
        if not any(b.any() for b in bands):
            return b""
        # Data texture. The alpha channel stores water coverage.
        data = io.BytesIO()
        Image.fromarray(np.stack(bands,axis=2)).save(data,format="PNG",compress_level=2)
        return data.getvalue()
    return mask


def terrain(f, layers, mesh, dx,dz,colors):
    p,pos,faces,centre,play,_ = mesh
    normal = np.c_[-at(dx,p),np.ones(len(p)),-at(dz,p)]
    normal /= np.linalg.norm(normal,axis=1)[:,None]
    rgba = np.stack([at(a,p) for a in colors]+[np.ones(len(p))],axis=1)
    mask = make_masks(layers)
    for origin,high,ids in tiles(centre,play,TILE):
        vertices,indices = np.unique(faces[ids].ravel(),return_inverse=True)
        f.write(struct.pack("<Bii",1 if high else 2,*origin))
        block(f, pos[vertices])
        block(f, normal[vertices].astype("<f4"))
        block(f, rgba[vertices].astype("<f4"))
        block(f, indices.astype("<i4"))
        block(f, mask(origin,high))
    f.write(b"\0")

def buildings(f,blocks,y):
    groups = defaultdict(list)
    for geom,h,inside,*floor in blocks:
        # No block detail or colliders on the horizon. Retain the street rotation.
        g = geom.simplify(.16) if inside else geom.minimum_rotated_rectangle
        if g.geom_type!="Polygon" or g.is_empty:
            continue
        g = shp.orient_polygons(g)
        points = np.array(g.exterior.coords)[:-1]
        ground_y = at(y,points)
        base = float(ground_y.min())-1.1
        roof = float(ground_y.max())+h
        if floor:
            base = float(ground_y.min())+floor[0]
        centre = points.mean(axis=0)
        key = (inside,*np.floor(centre/TILE).astype(int))
        verts = groups[key]
        for ring in [g.exterior,*g.interiors]:
            for (x,z),(u,v) in zip(ring.coords,list(ring.coords)[1:]):
                verts.extend([(x,base,z),(u,base,v),(x,roof,z),(x,roof,z),(u,base,v),(u,roof,v)])
        if inside:
            for tri in shp.constrained_delaunay_triangles(g).geoms:
                coords = list(tri.exterior.coords)[:3]
                if not tri.exterior.is_ccw:
                    coords.reverse()
                verts.extend((x,roof,z) for x,z in coords)
                if floor:
                    verts.extend((x,base,z) for x,z in reversed(coords))
        else:
            verts.extend((points[i,0],roof,points[i,1]) for i in (0,1,2,0,2,3))
    for (inside,_,_),verts in groups.items():
        a = np.array(verts,"<f4").reshape(-1,3,3)
        n = np.cross(a[:,2]-a[:,0],a[:,1]-a[:,0])
        d = np.linalg.norm(n,axis=1)
        keep = d>1e-4
        f.write(bytes([1 if inside else 2]))
        block(f,a[keep])
        block(f,np.repeat(n[keep]/d[keep,None],3,axis=0))
    f.write(b"\0")


# Placement data grouped by species and cell for distance culling. Trees are
# concentrated at drainage margins, yucca on broken slopes, scrub on the fans.
SPECIES = ["mesquite","creosote","bursage","yucca","stone","galleta"]
SPAWNS = [(-2152,-440,128), (720,880,-102), (2064,1296,65), (-3648,568,-78)]


def scatter(f,layers,mesh,dx,dz,colors,developed,stream=False):
    cells = defaultdict(io.BytesIO)
    heights = mesh[-1]
    shape = dx.shape
    exclusion = burn(layers["track"]+layers["water"]+layers["basin"],
                     (X0-4,Z0-4,X1+4,Z1+4),shape,True)
    occupied = np.maximum(developed, exclusion)
    wash = ndi.maximum_filter(colors[2],size=9)
    runoff = ndi.gaussian_filter(wash,2)
    patches = noise(shape,8)*.4 + noise(shape,2)*.48
    # Clear the flight strips and leave an open shoulder along all pavement.
    runway = ndi.maximum_filter(burn(layers["concrete"],(X0-4,Z0-4,X1+4,Z1+4),shape,True),size=18)
    # Generate random patches, then a small satellite population around the
    # parent plants. Keep the individual offsets independent of the mesh grid.
    x,z,u,v = PLAY.bounds
    p = RNG.uniform([x,z],[u,v],(480000,2))
    p = np.concatenate([p, p[:190000]+RNG.normal(0,2.9,(190000,2))])
    p = p[shp.contains_xy(PLAY.buffer(-3),*p.T)]
    allowed = (at(occupied,p)<1) & (at(runway,p)<1)
    for sx,sz,_ in SPAWNS:
        allowed &= (p[:,0]-sx)**2+(p[:,1]-sz)**2>3.5**2
    p = p[allowed]
    grade = np.hypot(at(dx,p),at(dz,p))
    wet = at(runoff,p)
    density = np.clip(.66+at(patches,p)*.42,.15,1)
    # Keep dry, exposed bluffs sparsely planted.
    density *= np.clip(1.25-grade*1.8,.18,1)
    r = RNG.random(len(p))
    kind = np.where(r<.32,1,np.where(r<.68,2,4))
    kind[(r>.68)&(r<.69+np.clip(grade*.56,0,.18))] = 3
    kind[(RNG.random(len(p))<np.clip(wet*.19-.017,0,.14)) & (grade<.20)] = 0
    keep = (RNG.random(len(p))<density) | (kind==4)
    p,kind = p[keep],kind[keep]
    # Galleta clumps spread into open ground on the gentler parts of the fans.
    offsets = RNG.normal(0,1.8,(len(p),2))
    q = p+offsets
    clump = (at(occupied,q)<1) & (at(runway,q)<1) & (at(colors[0],q)<.28)
    clump &= shp.contains_xy(PLAY.buffer(-2),*q.T)
    for sx,sz,_ in SPAWNS:
        clump &= (q[:,0]-sx)**2+(q[:,1]-sz)**2>1.3**2
    kind = np.concatenate([kind,np.full(clump.sum(),5)])
    p = np.concatenate([p,q[clump]])
    if stream:
        # Keep a little windblown scrub on unpaved lots. Avoid entrances,
        # roads, walls and all clearance envelopes, including the helipad.
        from works import PLATS
        pts = RNG.uniform([x,z],[u,v],(185000,2))
        lot=shp.union_all(PLATS[:4]+PLATS[6:8]+PLATS[9:])
        pts=pts[shp.contains_xy(lot,*pts.T)]
        keep = burn(layers['buildings']+layers['road']+layers['track']+layers['concrete']+layers['water'],
                    (X0-4,Z0-4,X1+4,Z1+4),shape,True)
        pts=pts[at(keep,pts)<1]
        p = np.concatenate([p,pts])
        kind = np.concatenate([kind,RNG.choice([1,2,3,5],len(pts),p=[.27,.32,.07,.34])])
    for species,name in enumerate(SPECIES):
        q = p[kind==species]
        if not len(q):
            continue
        # Order by a local neighbourhood for fast TIN interpolation.
        q = q[np.lexsort((q[:,0],np.floor(q[:,1]/32)))]
        if species==0:
            from scipy.spatial import cKDTree
            pairs = cKDTree(q).query_pairs(5.5,output_type="ndarray")
            q = np.delete(q,np.unique(pairs[:,1]),axis=0)
        n = len(q)
        COUNTS[name] = n
        y = heights(q)
        scale = RNG.uniform(.63,1.33,n)
        if species==4:
            scale *= .31+RNG.random(n)**3*(1.55+1.67*at(colors[0],q))
        angle = RNG.uniform(-np.pi,np.pi,n)
        c,s = np.cos(angle)*scale,np.sin(angle)*scale
        zero = np.zeros(n)
        # Native Godot MultiMesh layout, three rows of a 3x4 transform.
        transforms = np.column_stack([c,zero,s,q[:,0],zero,scale*RNG.uniform(.77,1.15,n),zero,y,
                                      -s,zero,c,q[:,1]]).astype("<f4")
        for _,_,ids in tiles(q,np.zeros(n,bool),384 if species==0 else 128 if species in (4,5) else 192):
            dest = f
            if stream and species>0:
                key=tuple(np.floor(q[ids].mean(axis=0)/512).astype(int))
                dest=cells[key]
            dest.write(bytes([species+1]))
            block(dest,transforms[ids])
    f.write(b"\0")
    index=[]
    if stream:
        with (OUT/'badlands_cells.gz').open("wb") as chunks:
            for (gx,gz),buf in sorted(cells.items()):
                data = gzip.compress(buf.getvalue()+b'\0',compresslevel=3,mtime=0)
                index.append([int(gx)*512+256,int(gz)*512+256,chunks.tell(),len(data)])
                chunks.write(data)
    return index


def chart(y,layers,bounds,size,overview=False):
    x,z,u,v = bounds
    width = size
    height = round(width*(v-z)/(u-x))
    scale = (u-x)/width
    xx = np.arange(width)*scale+x+scale/2
    zz = np.arange(height)*scale+z+scale/2
    h = at(y,np.stack(np.meshgrid(xx,zz),axis=-1).reshape(-1,2)).reshape(height,width)
    dz,dx = np.gradient(h,scale)
    relief = np.clip(.94+(dx*.64+dz*.8)*.92,.48,1.27)
    colour = np.array([205,174,130])+np.clip(h[:,:,None]/460,0,1)*[-46,-44,-34]
    colour *= relief[:,:,None]
    colour[(h%25)<np.minimum(3,np.hypot(dx,dz)*scale)] *= .82
    def paint(geoms,tint,strength=1,touch=True):
        mask = burn(geoms,bounds,h.shape,touch)>0
        colour[mask] = colour[mask]*(1-strength)+np.asarray(tint)*strength
    paint(layers["wash"],[114,146,146],.87)
    paint(layers["water"],[51,114,135])
    paint(layers["track"],[151,109,73])
    paint(layers["road"],[236,216,180])
    paint(layers["concrete"],[136,136,126])
    paint(layers["buildings"],[61,68,63])
    if overview:
        paint([SKY],[245,201,60],.26)
        paint([PLAY],[42,195,110],.29)
        paint([SKY.boundary.buffer(10)],[255,215,86])
        paint([PLAY.boundary.buffer(14)],[45,255,128])
    else:
        paint([shp.box(*bounds).difference(PLAY)],[45,52,51],.70,False)
        paint([PLAY.boundary.buffer(7)],[255,222,153])
    return Image.fromarray(np.clip(colour,0,255).astype("u1"))


def main():
    global SPAWNS
    CACHE.mkdir(exist_ok=True,parents=True)
    if not VECTORS.exists() and not (SOURCE/VECTORS.name).exists():
        crop(PBF)
    layers, blocks, strips = classify_map()
    original = layers
    fiction = "--geographic" not in sys.argv
    dest = OUT if fiction else CACHE/"geographic"
    dest.mkdir(exist_ok=True,parents=True)
    if fiction:
        import layout, works
        SPAWNS = layout.SPAWNS
        layers, blocks, strips = layout.plan_layers(original)
        COUNTS.update(original_buildings=COUNTS["buildings"],original_skyline=COUNTS["skyline"])
        COUNTS.pop('stopway',None)
        COUNTS["buildings"]=len(works.UNITS)
        COUNTS["walk_in"]=sum(b[-1] for b in works.UNITS)
        COUNTS["skyline"]=len(blocks)
        COUNTS["runway"],COUNTS["taxiway"]=1,2
        COUNTS["roads"]=len(works.PATHS)
        COUNTS["pools"]=len(layers["water"])
    print(COUNTS,flush=True)
    raw = Path(sys.argv[sys.argv.index('--dem')+1]) if '--dem' in sys.argv else None
    y, datum, dx, dz, colors, occupied = ground(raw,layers,fiction)
    mesh = tessellate(y)
    if fiction:
        if '--rooms' in sys.argv:
            # Preserve terrain, vegetation, regions and FIELD OS data when only
            # the fitted interiors change. Use the same triangle interpolator.
            old = json.loads((dest / "badlands_plan.json").read_text())
            assert [list(b) for b in works.UNITS] == [u[:3]+u[4:] for u in old["units"]]
            rooms = list(works.design_rooms())
            meta = json.loads((dest / "badlands.json").read_text())
            meta["counts"]["navigation_triangles"] = works.navigation(mesh[-1], rooms)
            old["rooms"] = [r for _, r, _ in rooms]
            old["staging"] = works.staging()
            (dest / "badlands_plan.json").write_text(json.dumps(old,separators=(',',':'))+'\n')
            (dest / "badlands.json").write_text(json.dumps(meta,indent=2)+"\n")
            print("Refitted",len(rooms),"rooms,",meta["counts"]["navigation_triangles"],"nav triangles")
            return
        COUNTS["navigation_triangles"]=works.export(mesh,original,layers)
        from regions import bake as bake_regions
        bake_regions()
        blocks+=works.solids()
    origin = np.array(SPAWNS)[:,:2]
    assert shp.contains_xy(PLAY,*origin.T).all()
    assert not shp.intersects_xy(shp.union_all([b[0] for b in blocks if b[2]]).buffer(1),*origin.T).any()
    feet = mesh[-1](origin)
    print("Footing",feet,flush=True)
    print("Terrain",COUNTS,flush=True)
    with gzip.GzipFile(filename=str(CACHE/"badlands.gz"),mode="wb",compresslevel=5,mtime=0) as f:
        terrain(f,layers,mesh,dx,dz,colors)
        print("Greyboxes",flush=True)
        buildings(f,blocks,y)
        print("Vegetation",flush=True)
        cells=scatter(f,layers,mesh,dx,dz,colors,occupied,fiction)
    (CACHE/"badlands.gz").replace(dest/"badlands.gz")
    meta = dict(cells=cells,datum=datum,spacing=STEP,backdrop_spacing=STEP*6,area_km2=round(PLAY.area/1e6,3),
                backdrop_km2=round((SKY.area-PLAY.area)/1e6,3),bounds=PLAY.bounds,
                edge=np.round(PLAY.exterior.coords,3).tolist(),horizon=np.round(SKY.exterior.coords,3).tolist(),
                strips=strips,spawns=[[x,round(h,3),z,a] for (x,z,a),h in zip(SPAWNS,feet)],counts=COUNTS)
    (dest/"badlands.json").write_text(json.dumps(meta,indent=2,default=int)+"\n")
    print(COUNTS,flush=True)
    chart(y,layers,PLAY.bounds,2048).save((CACHE if fiction else dest)/"ellis.png")
    if not fiction:
        chart(y,layers,(-5650,-5350,7610,6680),1500,True).save(dest/"extent.jpg",quality=94)


if __name__=="__main__":
    main()
