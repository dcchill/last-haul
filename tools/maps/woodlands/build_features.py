#!/usr/bin/env python3
"""Roads and streams of the Woodlands, traced from a map screenshot.

    python tools/maps/woodlands/build_features.py

tools/maps/woodlands/roads_rivers_reference.png is a map of Cades Cove with the
roads drawn white and the streams blue. It was registered to the height grid by
fitting its streams to the valleys of the survey data (a similarity transform,
constants below). The lines are thinned to one pixel, traced, simplified and
written to data/terrain/woodlands_features.json in world metres:

    {"roads": [{"w": half width, "p": [[x, z], ...]}, ...], "rivers": [...]}

Run before build_dem.py, which carves the stream beds and bakes the road and
river mask the terrain shader reads. Widths come from the existing height grid. Needs numpy, scipy
and Pillow.
"""
import gzip
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[3]
SRC = ROOT / "tools/maps/woodlands/roads_rivers_reference.png"
OUT = ROOT / "data/terrain/woodlands_features.json"

# Screenshot pixel (relative to its fitted centre) -> world metres.
CENTRE = (796.0, 494.0)
SCALE, THETA, TX, TZ = 6.25196, 0.021344, 1938.49, -93.45
# The ground the lines may lie on (DemTerrain.extent(), less a margin).
X0, X1, Z0, Z1 = -4480.0, 5480.0, -6980.0, 9180.0


def keep_large(m: np.ndarray, size: int) -> np.ndarray:
    lab, n = ndi.label(m, structure=np.ones((3, 3)))
    sizes = ndi.sum(m, lab, range(1, n + 1))
    ok = np.zeros(n + 1, bool)
    ok[1:] = sizes >= size
    return ok[lab]


def masks():
    im = np.array(Image.open(SRC).convert("RGB")).astype(int)
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    blue = keep_large((b > r + 50) & (b > g + 15), 25)
    # The cross roads are thin and grey-green (about 160, 175, 165): anything pale that
    # is not tinted towards red or blue.
    white = keep_large((r > 118) & (g > 130) & (b > 118) & (abs(r - b) < 30) & (g - r < 30), 120)
    blue[425:490, 610:670] = False  # the location pin
    # Labels sit on or beside the roads: Scott Mountain, the two information centres.
    label = np.zeros(white.shape, bool)
    for y0, y1, x0, x1 in ((25, 70, 1105, 1270), (338, 392, 1122, 1220), (722, 762, 160, 272),
                           (880, 988, 700, 960)):
        label[y0:y1, x0:x1] = True
    white &= ~label
    blue[390:420, 985:1030] = False  # two ponds
    # The round information icons sit on road ends: cut out anything thick.
    thick = ndi.binary_dilation(ndi.binary_erosion(white, iterations=3), iterations=6)
    white &= ~thick
    close = np.ones((3, 3), bool)
    return (ndi.binary_closing(blue, close, iterations=2),
            ndi.binary_closing(keep_large(white, 40), close, iterations=3))


def thin(m: np.ndarray) -> np.ndarray:
    """Zhang-Suen thinning."""
    img = np.pad(m.astype(np.uint8), 1)
    while True:
        changed = False
        for step in (0, 1):
            p = [np.roll(np.roll(img, dy, 0), dx, 1) for dy, dx in
                 ((1, 0), (1, -1), (0, -1), (-1, -1), (-1, 0), (-1, 1), (0, 1), (1, 1))]
            p2, p3, p4, p5, p6, p7, p8, p9 = p
            n = sum(p)
            seq = [p2, p3, p4, p5, p6, p7, p8, p9, p2]
            a = sum(((seq[i] == 0) & (seq[i + 1] == 1)).astype(np.uint8) for i in range(8))
            if step == 0:
                c = (p2 * p4 * p6 == 0) & (p4 * p6 * p8 == 0)
            else:
                c = (p2 * p4 * p8 == 0) & (p2 * p6 * p8 == 0)
            kill = (img == 1) & (n >= 2) & (n <= 6) & (a == 1) & c
            if kill.any():
                img[kill] = 0
                changed = True
        if not changed:
            return img[1:-1, 1:-1].astype(bool)


NB = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)]


def trace(sk: np.ndarray):
    """Pixel chains between junctions and ends, as lists of (x, y)."""
    h, w = sk.shape
    pts = set(zip(*[a.tolist() for a in np.nonzero(sk)[::-1]]))

    def nbrs(p):
        return [(p[0] + dx, p[1] + dy) for dy, dx in NB if (p[0] + dx, p[1] + dy) in pts]

    deg = {p: len(nbrs(p)) for p in pts}
    nodes = {p for p, d in deg.items() if d != 2}
    seen_edges = set()
    out = []

    def walk(start, nxt):
        chain = [start, nxt]
        prev, cur = start, nxt
        while cur not in nodes:
            options = [q for q in nbrs(cur) if q != prev and q not in chain[-3:]]
            if not options:
                break
            # prefer the straight 4-neighbour continuation
            options.sort(key=lambda q: abs(q[0] - cur[0]) + abs(q[1] - cur[1]))
            prev, cur = cur, options[0]
            chain.append(cur)
            if cur == start:
                break
        return chain

    for s in nodes:
        for n in nbrs(s):
            key = (s, n)
            if key in seen_edges:
                continue
            chain = walk(s, n)
            seen_edges.add((chain[-1], chain[-2]))
            seen_edges.add(key)
            out.append(chain)
    # Closed loops with no junction.
    used = {p for c in out for p in c}
    for p in list(pts - used):
        if p in used:
            continue
        chain = walk(p, nbrs(p)[0])
        used.update(chain)
        out.append(chain)
    return out


def rdp(p: np.ndarray, eps: float) -> np.ndarray:
    if len(p) < 3:
        return p
    a, b = p[0], p[-1]
    d = b - a
    n = np.hypot(*d)
    dist = np.abs(d[0] * (p[:, 1] - a[1]) - d[1] * (p[:, 0] - a[0])) / n if n > 0 else np.hypot(*(p - a).T)
    i = int(np.argmax(dist))
    if dist[i] <= eps:
        return np.array([a, b])
    return np.vstack([rdp(p[:i + 1], eps)[:-1], rdp(p[i:], eps)])


def chaikin(p: np.ndarray) -> np.ndarray:
    if len(p) < 3:
        return p
    q = [p[0]]
    for a, b in zip(p[:-1], p[1:]):
        q += [a * 0.75 + b * 0.25, a * 0.25 + b * 0.75]
    q.append(p[-1])
    return np.array(q)


def to_world(p: np.ndarray) -> np.ndarray:
    u = (p[:, 0] + 0.5 - CENTRE[0]) * SCALE
    w = (p[:, 1] + 0.5 - CENTRE[1]) * SCALE
    c, s = np.cos(THETA), np.sin(THETA)
    return np.c_[TX + c * u - s * w, TZ + s * u + c * w]


def lines(mask: np.ndarray, min_spur: int):
    out = []
    sk = thin(mask)
    ends = set()
    for y, x in zip(*np.nonzero(sk)):
        if sk[max(y - 1, 0):y + 2, max(x - 1, 0):x + 2].sum() == 2:
            ends.add((int(x), int(y)))
    done = set()
    for chain in trace(sk):
        key = frozenset(chain[1:-1]) if len(chain) > 2 else frozenset(chain)
        if key & done or (not key):
            continue
        done |= key
        # Short stubs ending in the air are noise; short links between junctions are not.
        if len(chain) < min_spur and (chain[0] in ends or chain[-1] in ends):
            continue
        if len(chain) < 2:
            continue
        p = rdp(np.array(chain, float), 1.1)
        p = to_world(chaikin(chaikin(p)))
        # Keep the parts that lie on the ground grid.
        inside = (p[:, 0] > X0) & (p[:, 0] < X1) & (p[:, 1] > Z0) & (p[:, 1] < Z1)
        run = []
        for q, ok in zip(p, inside):
            if ok:
                run.append(q)
            elif len(run) > 1:
                out.append(np.array(run))
                run = []
            else:
                run = []
        if len(run) > 1:
            out.append(np.array(run))
    return [[[round(float(x), 1), round(float(z), 1)] for x, z in l] for l in out]


ROAD_HALF_WIDTH = 3.3


def height_grid():
    meta = json.loads((ROOT / "data/terrain/woodlands.json").read_text())
    raw = gzip.decompress((ROOT / "data/terrain/woodlands_height.gz").read_bytes())
    h = np.frombuffer(raw, "<u2").reshape(meta["nz"], meta["nx"]).astype(np.float32)
    return meta, h * meta["step"] + meta["base_elevation"]


SNAP_REACH = 28.0
SNAP_STEP = 8.0
BRIDGE_REACH = 80.0


def resample(p: np.ndarray, step: float) -> np.ndarray:
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
    n = max(int(round(d[-1] / step)), 1)
    t = np.linspace(0, d[-1], n + 1)
    return np.c_[np.interp(t, d, p[:, 0]), np.interp(t, d, p[:, 1])]


def snapper():
    """Moves a point to the nearest channel of the survey: the drawn streams are
    a few tens of metres off the real valley floors. The result depends only on the
    point, so lines that meet still meet."""
    meta, h = height_grid()
    valley = ndi.gaussian_filter(h, 3) - ndi.gaussian_filter(h, 15)
    r = int(SNAP_REACH / meta["spacing"])
    oy, ox = np.mgrid[-r:r + 1, -r:r + 1]
    off = np.c_[ox.ravel(), oy.ravel()] * meta["spacing"]
    cost = np.hypot(*off.T) * 0.012

    def snap(pt):  # returns the displacement
        i = int(round((pt[0] - meta["x0"]) / meta["spacing"]))
        j = int(round((pt[1] - meta["z0"]) / meta["spacing"]))
        if i < r or j < r or i >= meta["nx"] - r or j >= meta["nz"] - r:
            return np.zeros(2)
        win = valley[j - r:j + r + 1, i - r:i + r + 1].ravel() + cost
        return off[int(np.argmin(win))]
    return snap


def snap_line(p: np.ndarray, snap) -> np.ndarray:
    q = resample(p, SNAP_STEP)
    d = np.array([snap(pt) for pt in q])
    # The nearest channel flips from one valley to the next between samples: smooth the
    # pull, then the line, so streams meander instead of zigzagging. Ends stay put, so
    # junctions stay joined.
    q = q + smooth(d, 24)
    return smooth(q, 16)


def smooth(q: np.ndarray, passes: int) -> np.ndarray:
    q = q.copy()
    for _ in range(passes):
        if len(q) < 3:
            break
        q[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
    return q


def spline(p: np.ndarray, step: float) -> np.ndarray:
    """Catmull-Rom through p, sampled about every `step` metres."""
    if len(p) < 3:
        return resample(p, step)
    P = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(P) - 2):
        n = max(int(np.hypot(*(P[i + 1] - P[i])) / step), 1)
        t = (np.arange(n) / n)[:, None]
        a, b, c, d = P[i - 1], P[i], P[i + 1], P[i + 2]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(p[-1:])
    return np.vstack(out)


def bridge(lines: list, reach: float = BRIDGE_REACH, cone: float = 0.5) -> list:
    """Joins loose stream ends to the nearest stream ahead of them, so a stream that
    the map draws in dashes runs on."""
    pts = np.vstack(lines)
    owner = np.concatenate([[k] * len(l) for k, l in enumerate(lines)])
    tree = cKDTree(pts)
    extra = []
    for k, l in enumerate(lines):
        for end, nxt in ((l[0], l[1]), (l[-1], l[-2])):
            near = [i for i in tree.query_ball_point(end, 6.0) if owner[i] != k]
            if near:
                continue
            ahead = (end - nxt) / max(np.hypot(*(end - nxt)), 1e-6)
            best = None
            for i in tree.query_ball_point(end, reach):
                if owner[i] == k:
                    continue
                v = pts[i] - end
                d = np.hypot(*v)
                if d < 6.0 or (v @ ahead) / d < cone:
                    continue
                if best is None or d < best[0]:
                    best = (d, pts[i])
            if best:
                extra.append(resample(np.array([end, best[1]]), SNAP_STEP))
    return lines + extra


def connected(ls: list, min_length: float) -> list:
    """Which lines belong to a network at least min_length metres long (lines that touch
    count as one network)."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    pts = np.vstack(ls)
    owner = np.concatenate([[k] * len(l) for k, l in enumerate(ls)])
    pairs = cKDTree(pts).query_pairs(9.0, output_type="ndarray")
    a, b = owner[pairs[:, 0]], owner[pairs[:, 1]]
    n = len(ls)
    _, comp = connected_components(coo_matrix((np.ones(len(a)), (a, b)), shape=(n, n)), directed=False)
    length = np.array([np.hypot(*np.diff(l, axis=0).T).sum() for l in ls])
    total = np.bincount(comp, weights=length)
    return [total[c] >= min_length for c in comp]


def elevations():
    """Surveyed ground height lookup (metres above sea level) from the built grid."""
    meta = json.loads((ROOT / "data/terrain/woodlands.json").read_text())
    raw = gzip.decompress((ROOT / "data/terrain/woodlands_height.gz").read_bytes())
    h = np.frombuffer(raw, "<u2").reshape(meta["nz"], meta["nx"]).astype(np.float32)
    h = h * meta["step"] + meta["base_elevation"]

    def at(x: float, z: float) -> float:
        i = int(np.clip((x - meta["x0"]) / meta["spacing"], 0, meta["nx"] - 1))
        j = int(np.clip((z - meta["z0"]) / meta["spacing"], 0, meta["nz"] - 1))
        return float(h[j, i])
    return at


def stream_half_width(elev: float) -> float:
    """Wide on the cove floor, a trickle high on the slopes."""
    t = float(np.clip((elev - 540.0) / 260.0, 0, 1))
    t = t * t * (3 - 2 * t)
    return round(3.0 + (1.3 - 3.0) * t, 2)


def main() -> None:
    blue, white = masks()
    at = elevations()
    snap = snapper()
    raw = [snap_line(np.array(l), snap) for l in lines(blue, 8)]
    rivers = []
    for l in bridge(raw):
        mid = l[len(l) // 2]
        l = spline(smooth(l, 4), 4.0)
        rivers.append({"w": stream_half_width(at(*mid)), "p": [[round(float(x), 1), round(float(z), 1)] for x, z in l]})
    # Roads: resample so a loose end can meet a road mid-way, close the gaps the map
    # leaves (labels, icons), then drop what is still a loose fragment.
    road_lines = [resample(np.array(l), SNAP_STEP) for l in lines(white, 12) if len(l) > 1]
    road_lines = [l for l in road_lines if len(l) > 1]
    road_lines = bridge(road_lines, 160.0, 0.6)
    roads = []
    keep = connected(road_lines, 150.0)
    for l, ok in zip(road_lines, keep):
        if not ok:
            continue
        l = spline(smooth(l, 6), 5.0)
        roads.append({"w": ROAD_HALF_WIDTH, "p": [[round(float(x), 1), round(float(z), 1)] for x, z in l]})
    data = {"roads": roads, "rivers": rivers}
    OUT.write_text(json.dumps(data, separators=(",", ":")) + "\n", newline="\n")
    for k, v in data.items():
        length = sum(np.hypot(*np.diff(np.array(l["p"]), axis=0).T).sum() for l in v)
        print(k, len(v), "lines, %.1f km" % (length / 1000))


if __name__ == "__main__":
    main()
