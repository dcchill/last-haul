"""Bake a playable surface and two visual-only bands from the audited USGS mosaic."""
import gzip
import json
from dataclasses import asdict
from pathlib import Path
import sys

import numpy as np
from scipy import ndimage

from plan import ROADS, SITES, INSERTIONS, EXITS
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
        stamp(pts, dist, target, 20)
        dx, dz, dy = np.diff(np.asarray(pts),axis=0).T
        runs = np.hypot(dx, dz)
        grades[name] = dict(length=round(float(runs.sum()), 1),
                            max_pct=round(float(100*max(abs(dy)/runs)), 2))
    return dist, target, grades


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
    meta = dict(sites=sites, roads=ROADS, insertions=INSERTIONS, exits=EXITS,
                lake_level=ICE, far_origin=[-X,-Z], version=1)
    (DATA/"whiteout.json").write_text(json.dumps(meta,indent=2)+"\n", encoding="utf8")
    report = dict(roads=grades, pad_cut_fill_m=pads,
                  lake_area_m2=int(4*mask[:,:,1].sum()),
                  height_m=[round(float(n),2) for n in (h.min(), h.max())],
                  changed_over_25cm_pct=round(100*float((abs(h-raw)>.25).mean()),2))
    (DOCS/"grading.json").write_text(json.dumps(report,indent=2)+"\n",encoding="utf8")
    np.savez(cache/"site.npz", h=h, raw=raw, mask=mask)
    print({k:v for k,v in report.items() if k != "pad_cut_fill_m"})


if __name__ == "__main__":
    bake(Path(sys.argv[1]))
