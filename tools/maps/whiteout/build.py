"""Bake a playable surface and two visual-only bands from the audited USGS mosaic."""
import gzip
import json
from dataclasses import asdict
from pathlib import Path
import sys

import numpy as np
from scipy import ndimage

from plan import ROADS, SITES, INSERTIONS, EXITS, WALKS, STAIR_START
from survey import SCALE, BASE, X, Z, ROOT, DOCS

DATA = ROOT / "data/terrain"
ICE = 7.0
X_GRID, Z_GRID = np.meshgrid(*[np.arange(-600, 601, 2, dtype=np.float32)]*2)


def blend(a, b, t):
    return a + (b-a)*t


def smooth(a, b, v):
    u = np.clip((v-a)/(b-a), 0, 1)
    return u*u*(3-2*u)


def rect_distance(x, z, w, d):
    return np.hypot(np.maximum(abs(X_GRID-x)-w/2, 0), np.maximum(abs(Z_GRID-z)-d/2, 0))


def stamp(line, distances, targets, radius):
    for (x, z, y), (x1, z1, y1) in zip(line, line[1:]):
        lo = lambda a, b: max(0, int((min(a,b)-radius+600)//2))
        hi = lambda a, b: min(601, int((max(a,b)+radius+600)//2)+2)
        r = np.s_[lo(z,z1):hi(z,z1), lo(x,x1):hi(x,x1)]
        dx, dz = x1-x, z1-z
        u, v = X_GRID[r]-x, Z_GRID[r]-z
        t = np.clip((u*dx + v*dz)/(dx*dx+dz*dz), 0, 1)
        d = np.hypot(u-t*dx, v-t*dz)
        win = d < distances[r]
        targets[r][win] = (y + t*(y1-y))[win]
        distances[r][win] = d[win]


def roads():
    dist = np.full_like(X_GRID, 1000)
    target = np.zeros_like(dist)
    grades = {}
    for name, pts in ROADS.items():
        stamp(pts, dist, target, 80)
        dx, dz, dy = np.diff(np.asarray(pts),axis=0).T
        runs = np.hypot(dx, dz)
        if np.any(runs <= 0) or np.any(abs(dy) > .15*runs):
            raise ValueError(name + " exceeds the 15% road grade")
        grades[name] = dict(length=round(float(runs.sum()), 1),
                            max_pct=round(float(100*max(abs(dy)/runs)), 2))
    return dist, target, grades


def stairs():
    """Ascending flights with two-metre landings, all bends on grid vertices."""
    result = {}
    for name, index in STAIR_START.items():
        a, b = sorted(WALKS[name][index:index+2], key=lambda p: p[2])
        x, z, y = a
        dx, dz, rise = b[0]-x, b[1]-z, b[2]-y
        assert dx*dz == 0 and all(v % 2 == 0 for v in (x, z, dx, dz))
        length = abs(dx+dz)
        count = (length+11)//10  # at most 8 m of steps before a rest
        run = length - 2*(count-1)
        assert rise/run <= .4, name
        points = [a]
        for i in range(1, count):
            climbed = 2*round(i*run/(2*count))
            for offset in (0, 2):
                t = (climbed+2*(i-1)+offset)/length
                points.append((round(x+dx*t), round(z+dz*t), round(y+rise*climbed/run, 2)))
        result[name] = points + [b]
    return result


def ease_banks(surface, free, road, path):
    """Spread excess grade across each bank using the two collision triangles."""
    # A flat verge can leave the first unpinned triangle steeper than its
    # neighbours, especially on diagonal cuts. Redistribute just the excess
    # over a 60% bank, never moving pavement, landings or the outer scarp.
    a, b = surface[:-1,:-1], surface[:-1,1:]
    c, d = surface[1:,:-1], surface[1:,1:]
    delta = np.zeros_like(surface)
    # Keep most of the fall off the first cell beside a swept surface.
    margin = np.minimum(road-4.8, path-3.25)
    limit = (.64+.56*smooth(0, 3, margin))[:-1,:-1]
    velocity = np.zeros_like(surface)
    for _ in range(220):
        delta.fill(0)
        for corner, change in ((a, delta[:-1,:-1]), (d, delta[1:,1:])):
            dx, dz = b-corner, c-corner
            excess = np.maximum(0, 1-limit/np.maximum(np.hypot(dx, dz), .01))
            x, z = dx*excess, dz*excess
            change += x+z
            delta[:-1,1:] -= x
            delta[1:,:-1] -= z
        velocity *= .88
        velocity += .11*delta
        surface[free] += velocity[free]


def footways(h, mask):
    """Relax the banks between fixed civil grades on the final centimetre grid."""
    road, level, _ = roads()
    path = np.full_like(h, 1000)
    bed = np.zeros_like(h)
    flights = stairs()
    for name, line in WALKS.items():
        if name in flights:
            i = STAIR_START[name]
            steps = flights[name]
            if line[i] != steps[0]:
                steps = steps[::-1]
            # Recess the stringers but leave both ends flush with the snow.
            cut = []
            for a, b in zip(steps, steps[1:]):
                cells = (abs(b[0]-a[0])+abs(b[1]-a[1]))//2
                for j in range(cells):
                    x,z,y = [blend(u,v,j/cells) for u,v in zip(a,b)]
                    cut.append((x,z,y-.24 if cut else y))
            line = line[:i] + cut + line[i+1:]
        stamp(line, path, bed, 56)

    # The garage bays open onto a ploughed drive wide enough for a truck.
    drive = rect_distance(28, 46, 36, 1)
    path = np.minimum(path, np.maximum(0, drive-1.9))
    # Carry the pavement grade through the verge, then let the first
    # partially covered cell take only its share of the bank.
    lane = smooth(6.8, 4.8, road)
    # Let walks join the crossfall of the road and finish flush on the
    # apron. Otherwise the nearest segment stamps a ridge at each junction.
    fixed = blend(bed, level, lane)
    pad = np.full_like(h, 1000)
    for s in SITES.values():
        if s.code != "A03":
            r = rect_distance(s.x, s.z, *s.size)
            pad = np.minimum(pad, r)
            fixed[r <= 3.5] = s.y
    keep = mask[:,:,1] > 0
    for x, z in [*INSERTIONS.values(), *EXITS.values()]:
        keep |= np.hypot(X_GRID-x, Z_GRID-z) <= 5
    fixed[keep] = h[keep]
    reach = np.minimum(np.minimum(road, pad), path+24)
    weight = smooth(80, 34, reach)*smooth(550, 524, np.maximum(abs(X_GRID), abs(Z_GRID)))
    pinned = keep | (pad <= 3.5) | (lane == 1) | (path <= 3.25)
    surface = np.where(pinned, fixed, h)
    # Diffuse only across unpinned vertices. Fade the displacement at the
    # outer limit so the new cut cannot simply move the cliff outwards.
    free = (~pinned) & (weight > 0)
    velocity = np.zeros_like(h)
    for iteration in range(200):
        avg = ndimage.uniform_filter(surface, 3)
        if iteration >= 120:
            # A mean alone concentrates the drop on the corners of large
            # platforms. Share steep changes between opposite neighbours.
            high = ndimage.maximum_filter(surface, 3)
            low = ndimage.minimum_filter(surface, 3)
            avg = blend(avg, (low+high)*.5, .85*smooth(1.6, 3.2, high-low))
        # Damped relaxation carries cuts across the full width of a valley.
        velocity *= .90 if iteration < 120 else .55
        velocity += blend(avg, level, lane) - surface
        surface[free] += velocity[free]
    surface = blend(h, surface, weight)
    ease_banks(surface, free, road, path)
    h[:] = np.rint(surface*100)/100
    # Audit both triangles beside the carriageway. The last section of
    # Freight Road is intentionally buried under the perimeter rockfall.
    verge = (road <= 16) & (np.maximum(abs(X_GRID), abs(Z_GRID)) < 548)
    for corner in (h[:-1,:-1], h[1:,1:]):
        slope = np.hypot(h[:-1,1:]-corner, h[1:,:-1]-corner)/2
        if np.any(slope[verge[:-1,:-1]] >= np.tan(np.radians(42))):
            raise ValueError("Unwalkable bank within 16 m of a road")
    assert not np.any((path < 3) & (mask[:,:,1] > 0))
    # A narrow strip of swept aggregate inside a wider compacted verge.
    # Both masks exclude rocks and trees and give firm footing in snow.
    mask[:,:,2] = np.maximum(mask[:,:,2], smooth(3.85, 1.55, path)*(1-mask[:,:,0]))
    mask[:,:,0] = np.maximum(mask[:,:,0], .81*smooth(2.95, .95, path))


def boundaries(h):
    # Vary the break line and crest using the survey. Keep the final collision
    # edge beyond the crest, exactly on the unmodified backdrop.
    x, z = X_GRID, Z_GRID
    gap = 600 - np.maximum(abs(x), abs(z))
    rng = np.random.default_rng(1773)
    def fracture(scale):
        a = ndimage.gaussian_filter(rng.normal(size=h.shape).astype("f"), scale)
        return np.clip(a/a.std(),-2,2)
    edge = 21 + 4*fracture(13) + 1.5*fracture(4) + 0.85*fracture(1)
    edge = np.maximum(edge, 13)
    spur = np.clip((fracture(18)+.9)*.44, 0, 1)
    height = np.minimum(247-h, 10.5 + spur*(8 + 2.1*fracture(2)) + 1.1*fracture(.7))
    # Keep a continuous scarp even at the low eastern shoulder. Gravel
    # tapers out at its foot so it cannot produce a ramp up the face.
    ramp = smooth(edge+1.7, edge-.9, gap)*smooth(0, edge-3, gap)
    scree = smooth(edge+28,edge+5,gap)*smooth(edge,edge+4,gap)*(1-ramp)*smooth(0,edge,gap)
    return h + ramp*height + scree*(.8+spur)*(1.5+fracture(1.6))


def grade(raw):
    h = raw.copy()
    distance, elevation, grades = roads()
    # Spillway sill and upstream impoundment. Flood only terrain connected to
    # the survey's low channel south of the dam. No water plane through hills.
    sill = rect_distance(450, -194, 196, 6)
    h = blend(h, np.maximum(h, 10.5), smooth(9, 0, sill))
    labels, _ = ndimage.label(h < ICE)
    wet = labels == labels[250, 512]
    assert wet[250,512] and h[250,512] < ICE and not wet[0].any() and not wet[-1].any()
    h[wet] = ICE
    apron = np.zeros_like(h)
    pads = {}
    for s in SITES.values():
        if s.code == "A03":
            continue
        w, d = s.size
        r = rect_distance(s.x, s.z, w, d)
        floor = r < 0.1
        assert not np.any(wet & floor), s.code + " in reservoir"
        delta = s.y-raw[floor]
        pads[s.code] = [round(float(delta.min()), 2), round(float(delta.max()), 2)]
        # Allow a broad flat landing and a variable embankment, narrow at cuts.
        mask = smooth(11+np.minimum(abs(raw-s.y)*0.6, 7), 4, r)
        h = blend(h, s.y, mask)
        apron = np.maximum(apron, mask)
    bank = smooth(13+np.minimum(abs(h-elevation)*0.6, 6), 5, distance)
    h = blend(h, elevation, bank*(1-apron))
    # The north/south valley crossing serves the dam, not the frozen water.
    assert (distance[wet] > 5).all()
    assert (abs(h[wet]-ICE) < .005).all()
    road = smooth(5, 3, distance)
    for x, z in list(EXITS.values())[:3]:
        point = np.hypot(X_GRID-x, Z_GRID-z)
        y = h[(z+600)//2, (x+600)//2]
        h = blend(h, y, smooth(10, 5, point))
        apron = np.maximum(apron, smooth(7, 4, point))
    # The old southern road ends under a rockfall.
    h = boundaries(h)
    road *= smooth(584,552,Z_GRID)
    # Compact the snow on the insertion landings. Keep the underlying approach
    # grade beyond a few metres and the visible markers out of the road mask.
    for x, z in INSERTIONS.values():
        point = np.hypot(X_GRID-x, Z_GRID-z)
        y = h[round((z+600)/2), round((x+600)/2)]
        h = blend(h, y, smooth(6, 2.5, point))
    mask = np.stack([road, wet.astype('f'), apron], axis=2)
    return h, mask, grades, pads


def sample(m, x, z, step, count):
    # PixelIsArea. Vertex on the corner between four one-metre source cells.
    # Filter the distant mountains with a regular subgrid across each footprint.
    u = np.arange(count)*step+x+X
    v = np.arange(count)*step+z+Z
    taps = [-1, 0] if step == 2 else [-step//3, -1, 0, step//3-1]
    a = np.zeros((count,count), dtype='f')
    for dz in taps:
        for dx in taps:
            a += m[np.ix_((v+dz).clip(0,19999),(u+dx).clip(0,19999))]
    a = (a/len(taps)**2-BASE)*SCALE
    if not np.isfinite(a).all():
        raise ValueError("NoData encountered in terrain")
    return a


def seam(inner, outer, start_x, start_z, ratio):
    # Fine band terminates on the coarser polyline. Match the quantized endpoints.
    stride = (len(inner)-1)//ratio
    x, z = start_x, start_z
    square = outer[z:z+stride+1, x:x+stride+1]
    ticks = np.arange(len(inner))
    for i in (0, -1):
        inner[i, :] = np.interp(ticks, ticks[::ratio], square[i,:])
        inner[:, i] = np.interp(ticks, ticks[::ratio], square[:,i])


def bake(cache):
    m = np.load(cache / "survey.npy", mmap_mode="r")
    if m.shape != (20000,20000):
        raise ValueError("Run survey.py first")
    far = sample(m, -X, -Z, 40, 501)
    mid = sample(m, -3000, -3000, 10, 601)
    raw = sample(m, -600, -600, 2, 601)
    h, mask, grades, pads = grade(raw)
    far = np.rint(far*25)/25
    seam(mid, far, (X-3000)//40, (Z-3000)//40, 4)
    mid = np.rint(mid*25)/25
    seam(h, mid, 240, 240, 5)
    # Heights use 1 cm on the playable grid and 4 cm in the two scenery bands.
    h = np.rint(h*100)/100
    mask = np.rint(mask*255)/255
    export(h, mask, mid, far)
    report = dict(roads=grades, pad_cut_fill_m=pads,
                  lake_area_m2=int(4*mask[:,:,1].sum()),
                  height_m=[round(float(n),2) for n in (h.min(), h.max())],
                  changed_over_25cm_pct=round(100*float((abs(h-raw)>.25).mean()),2))
    (DOCS/"grading.json").write_text(json.dumps(report,indent=2)+"\n",encoding="utf8")
    np.savez(cache/"site.npz", h=h, raw=raw, mask=mask)
    print({k:v for k,v in report.items() if k != "pad_cut_fill_m"})


def regrade(source):
    """Reuse the pre-footway bake when the original four TIFFs are offline."""
    from hashlib import sha256
    packed = source.read_bytes()
    # Repeatedly smoothing an already graded map erodes the survey.
    if sha256(packed).hexdigest() != "1278acba37acc46fca138926f5633449eee67492a74810caea80ef200236d823":
        raise ValueError("Expected the original whiteout_height.gz from d22419c3")
    data = gzip.decompress(packed)
    n = 601**2
    heights = np.frombuffer(data, "<i2", 2*n+501**2).astype("f")
    h = heights[:n].reshape(601,601)/100
    mid = heights[n:2*n].reshape(601,601)/25
    far = heights[2*n:].reshape(501,501)/25
    # Building footprints, impoundment and extractions are unchanged.
    mask = np.frombuffer(data, "u1", 3*n, len(data)-3*n).reshape(601,601,3).astype("f")/255
    distance, _, _ = roads()
    mask[:,:,0] = smooth(5, 3, distance)*smooth(584,552,Z_GRID)
    export(h, mask, mid, far)
    from atlas import schedule
    schedule()


def export(h, mask, mid, far):
    footways(h, mask)
    from perimeter import audit
    if audit(h,58):
        raise ValueError("A continuous route crosses the outer scarp")
    for s in SITES.values():
        if s.code != "A03":
            sel = rect_distance(s.x,s.z,*s.size) < 0.1
            if np.max(abs(h[sel]-s.y)) > .02:
                raise ValueError(s.code + " platform not level")
    data = bytearray()
    for grid, scale in ((h,100),(mid,25),(far,25)):
        q = np.rint(grid*scale)
        assert q.min() >= -32768 and q.max() <= 32767
        data.extend(q.astype("<i2").tobytes())
    data.extend(np.rint(mask*255).astype("u1").tobytes())
    (DATA/"whiteout_height.gz").write_bytes(gzip.compress(data, 7, mtime=0))
    sites = {k:asdict(s) for k,s in SITES.items()}
    meta = dict(sites=sites, roads=ROADS, walks=WALKS, stairs=stairs(), insertions=INSERTIONS, exits=EXITS,
                lake_level=ICE, far_origin=[-X,-Z], version=1)
    (DATA/"whiteout.json").write_text(json.dumps(meta,indent=2)+"\n", encoding="utf8", newline="\n")
    from snowline import bake as snowline
    snowline(meta)


if __name__ == "__main__":
    if sys.argv[1] == "--regrade":
        regrade(Path(sys.argv[2]))
    else:
        bake(Path(sys.argv[1]))
