"""The Woodlands road network: the traced fragments become clean, graded splines.

build_features.py traces the roads from a map screenshot. A thick drawn road thins to
two or three parallel strands with rungs between them, and every strand arrives in
dozens of short pieces. This module

  1. redraws the pieces, closes the ladders and thins them again, so each road is one
     centreline;
  2. joins the chains that meet and prunes loose stubs;
  3. smooths every chain and resamples it to control points every CTRL metres;
  4. gives each chain a long profile: smooth, no steeper than MAX_GRADE, and equal to
     its neighbours where chains meet;
  5. classifies the roads (paved main roads, gravel lanes).

build(raw, h, x0, z0, cell) returns the dictionary written to
data/terrain/woodlands_roads.json, which scripts/world/road/road_network.gd reads:

    {"nodes": [[x, y, z], ...],
     "roads": [{"id", "cls", "w": half width, "a", "b": end nodes, "p": [[x, y, z], ...]}]}

The profile is solved here, not at run time, so the terrain is graded to exactly the
heights the road mesh is built at. scripts/world/road/road_profile.gd solves the same
problem for roads drawn in the editor; keep the two in step (tests/test_roads.gd).
"""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

import build_features as bf

PIXEL = 2.0            # metres per pixel of the redrawn roads
CLOSE = 3              # pixels each strand grows by, so a ladder's rungs fill in
HOLE = 160             # a gap this many pixels or fewer is a ladder cell, not a loop
JOIN = 9.0             # chain ends this close (metres) are one junction
SPUR = 28.0            # a dead-end stub shorter than this is noise
MIN_CHAIN = 12.0       # shortest road kept
FIT = 1.2              # metres of freedom when simplifying the thinned line
SMOOTH_M = 14.0        # Gaussian sigma along the road, metres: sets the tightest bend
CTRL = 6.0             # metres between control points
STEP = 2.0             # metres between profile samples
PROFILE_SIGMA = 40.0   # sigma of the long profile, metres
PIN = 60.0             # metres over which a chain eases onto its junction height
MAX_GRADE = {"main": 0.07, "gravel": 0.10}   # steepest rise over run
MAIN_LENGTH = 400.0    # a chain this long, on the big network, is a main road
HALF = {"main": 3.3, "gravel": 2.4}
ALONG = 8.0            # a short dead end this close to another road is a stray strand
ALONG_LENGTH = 160.0

# The north climb gains 94 m in a 1 km map trace. At 7% that put the lower
# junction 32 m above the valley and ruled out its gravel link. Follow the
# surveyed contours between the same junctions, from the ridge down to the cove.
RIDGE = (-447, -1886)
VALLEY = (-505, -1152)
LANE = (-333, -1039)
SWITCHBACKS = [
    (-467, -1870), (-522, -1821), (-573, -1821), (-599, -1825),
    (-623, -1790), (-645, -1804), (-666, -1795), (-666, -1772),
    (-646, -1760), (-627, -1765), (-585, -1798), (-528, -1772),
    (-499, -1785), (-477, -1758), (-496, -1731), (-550, -1758),
    (-574, -1760), (-594, -1726), (-646, -1707), (-649, -1662),
    (-624, -1633), (-574, -1635), (-543, -1685), (-522, -1703),
    (-490, -1668), (-440, -1694), (-400, -1670), (-340, -1694),
    (-283, -1674), (-266, -1650), (-287, -1626), (-315, -1614),
    (-362, -1546), (-440, -1540), (-465, -1510), (-470, -1430),
    (-467, -1360), (-456, -1300), (-415, -1225), (-390, -1194),
    (-413, -1162), (-469, -1156),
]


def _joins(p, a, b):
    """Match traced endpoints in either direction, independent of road IDs."""
    ends = p[[0, -1]]
    return any(np.all(np.linalg.norm(ends - pair, axis=1) < JOIN) for pair in ((a, b), (b, a)))


def _alignment(p):
    if not _joins(p, RIDGE, VALLEY):
        return p
    bends = SWITCHBACKS if np.linalg.norm(p[0] - RIDGE) < JOIN else SWITCHBACKS[::-1]
    return _fit(np.vstack([p[0], bends, p[-1]]))


def _disk(r: int) -> np.ndarray:
    y, x = np.mgrid[-r:r + 1, -r:r + 1]
    return x * x + y * y <= r * r


def _arc(p: np.ndarray) -> np.ndarray:
    return np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]


def _resample(p: np.ndarray, step: float) -> np.ndarray:
    d = _arc(p)
    n = max(int(round(d[-1] / step)), 1)
    t = np.linspace(0, d[-1], n + 1)
    return np.c_[np.interp(t, d, p[:, 0]), np.interp(t, d, p[:, 1])]


def _ease(s: np.ndarray, a: np.ndarray, b: np.ndarray, reach: float) -> np.ndarray:
    """Offsets that decay from `a` at the start and `b` at the end of arc length s."""
    s = s[:, None]
    return a * np.exp(-s / reach) + b * np.exp(-(s[-1] - s) / reach)


def _redraw(raw: list):
    """The raw lines as a mask with ladders closed. Returns (mask, x0, z0)."""
    pts = np.vstack([np.array(r["p"], float) for r in raw])
    x0, z0 = pts.min(0) - 40
    nx, nz = (pts.max(0) - pts.min(0) + 80) // PIXEL + 2
    im = Image.new("L", (int(nx), int(nz)), 0)
    draw = ImageDraw.Draw(im)
    for r in raw:
        draw.line([((x - x0) / PIXEL, (z - z0) / PIXEL) for x, z in r["p"]], fill=255, width=1)
    m = ndi.binary_dilation(np.array(im) > 0, _disk(CLOSE))
    lab, n = ndi.label(~m)  # fill small enclosed gaps only: the loop road must stay a loop
    area = np.bincount(lab.ravel(), minlength=n + 1)
    small = area <= HOLE
    small[0] = False
    small[lab[0, 0]] = False
    return m | small[lab], x0, z0


def _chains(m: np.ndarray, x0: float, z0: float):
    """Thins the mask and returns (nodes, chains): node positions in metres and chains
    of [node a, node b, polyline] with the ends at their nodes."""
    skeleton = bf.thin(m)
    traced = []
    done = set()
    for chain in bf.trace(skeleton):
        key = frozenset(chain[1:-1]) if len(chain) > 2 else frozenset(chain)
        if not key or key & done:
            continue
        done |= key
        if len(chain) >= 2:
            traced.append(chain)
    ends = np.array([c[k] for c in traced for k in (0, -1)], float)
    tree = cKDTree(ends)
    pairs = tree.query_pairs(JOIN / PIXEL, output_type="ndarray")
    n = len(ends)
    _, label = connected_components(
        coo_matrix((np.ones(len(pairs)), (pairs[:, 0], pairs[:, 1])), shape=(n, n)), directed=False)
    count = label.max() + 1
    centre = np.zeros((count, 2))
    np.add.at(centre, label, ends)
    centre /= np.bincount(label, minlength=count)[:, None]
    nodes = np.c_[x0 + (centre[:, 0] + 0.5) * PIXEL, z0 + (centre[:, 1] + 0.5) * PIXEL]
    chains = []
    for k, c in enumerate(traced):
        a, b = int(label[2 * k]), int(label[2 * k + 1])
        p = np.c_[x0 + (np.array(c, float)[:, 0] + 0.5) * PIXEL, z0 + (np.array(c, float)[:, 1] + 0.5) * PIXEL]
        p[0], p[-1] = nodes[a], nodes[b]
        chains.append([a, b, p])
    return nodes, chains


def _length(p: np.ndarray) -> float:
    return float(_arc(p)[-1])


def _tidy(nodes: np.ndarray, chains: list) -> list:
    """Drops loops at a single junction and loose stubs, and joins chains through nodes
    where only two meet."""
    chains = [c for c in chains if not (c[0] == c[1] and _length(c[2]) < 60.0) and _length(c[2]) > 0.5]
    for _ in range(4):
        degree = np.bincount([e for c in chains for e in c[:2]], minlength=len(nodes))
        keep = [c for c in chains
                if not (_length(c[2]) < SPUR and (degree[c[0]] == 1 or degree[c[1]] == 1))]
        if len(keep) == len(chains):
            break
        chains = keep
    # A short dead end that runs along another road is a stray strand of the same road.
    for _ in range(3):
        degree = np.bincount([e for c in chains for e in c[:2]], minlength=len(nodes))
        drop = None
        for i, c in enumerate(chains):
            if _length(c[2]) > ALONG_LENGTH or (degree[c[0]] > 1 and degree[c[1]] > 1):
                continue
            others = np.vstack([d[2] for j, d in enumerate(chains) if j != i])
            mid = _resample(c[2], 4.0)[2:-2]
            if len(mid) == 0:
                continue
            near = cKDTree(others).query(mid)[0]
            if np.mean(near < ALONG) > 0.7:
                drop = i
                break
        if drop is None:
            break
        chains = [c for k, c in enumerate(chains) if k != drop]
    # Join through nodes of degree two.
    changed = True
    while changed:
        changed = False
        at = {}
        for i, c in enumerate(chains):
            for e in (c[0], c[1]):
                at.setdefault(e, []).append(i)
        for node, who in at.items():
            if len(who) != 2 or who[0] == who[1]:
                continue
            i, j = who
            ci, cj = chains[i], chains[j]
            if ci[0] == ci[1] or cj[0] == cj[1]:
                continue
            pi = ci[2] if ci[1] == node else ci[2][::-1]
            ai = ci[0] if ci[1] == node else ci[1]
            pj = cj[2] if cj[0] == node else cj[2][::-1]
            bj = cj[1] if cj[0] == node else cj[0]
            chains = [c for k, c in enumerate(chains) if k not in (i, j)]
            chains.append([ai, bj, np.vstack([pi, pj[1:]])])
            changed = True
            break
    return chains


def _fit(p: np.ndarray) -> np.ndarray:
    """A smooth road through the thinned pixels, ends held where they are."""
    p = bf.rdp(p, FIT)
    p = _resample(p, STEP)
    s = _arc(p)
    q = np.c_[ndi.gaussian_filter1d(p[:, 0], SMOOTH_M / STEP, mode="nearest"),
              ndi.gaussian_filter1d(p[:, 1], SMOOTH_M / STEP, mode="nearest")]
    q += _ease(s, p[0] - q[0], p[-1] - q[-1], 20.0)
    return q


def _limit_grade(y: np.ndarray, s: np.ndarray, grade: float, pin_a: bool = False,
                 pin_b: bool = False, passes: int = 12) -> np.ndarray:
    """Clamps the rise between samples. A pinned end (a junction height) never moves:
    its neighbours give way instead, so the road cannot jump at the junction."""
    lim = grade * np.diff(s)
    first = 1
    last = len(y) - 2 if pin_b else len(y) - 1
    for _ in range(passes):
        for n in range(first, len(y)):
            if pin_b and n == len(y) - 1:
                continue
            y[n] = min(max(y[n], y[n - 1] - lim[n - 1]), y[n - 1] + lim[n - 1])
        for n in range(len(y) - 2, -1, -1):
            if pin_a and n == 0:
                continue
            y[n] = min(max(y[n], y[n + 1] - lim[n]), y[n + 1] + lim[n])
    return y


def _classify(chains: list) -> list:
    """Paved main roads: the long chains of the biggest network, and the short chains
    that join main roads at both ends (a road cut up by junctions). The rest are gravel."""
    n = len(chains)
    index = {}
    rows, cols = [], []
    for i, c in enumerate(chains):
        for e in c[:2]:
            for j in index.get(e, []):
                rows.append(i)
                cols.append(j)
            index.setdefault(e, []).append(i)
    _, comp = connected_components(coo_matrix((np.ones(len(rows)), (rows, cols)), shape=(n, n)), directed=False)
    length = np.array([_length(c[2]) for c in chains])
    big = comp == int(np.argmax(np.bincount(comp, weights=length)))
    main = big & (length >= MAIN_LENGTH)
    for _ in range(4):
        touches = {}
        for i, c in enumerate(chains):
            if main[i]:
                for e in c[:2]:
                    touches[e] = touches.get(e, 0) + 1
        for i, c in enumerate(chains):
            if big[i] and not main[i] and touches.get(c[0], 0) and touches.get(c[1], 0):
                main[i] = True
    return ["main" if m else "gravel" for m in main]


STEEPEST = 0.20  # a gravel connector that would need more than this is not a road


def _profiles(chains: list, kinds: list, node_count: int, ground, order: list) -> tuple:
    """Heights for every chain, meeting at shared node heights. `ground(p)` is the
    surveyed ground under points p (N x 2). The longest chains set the junction heights
    and shorter ones conform to them; a dead end is not pinned, so it climbs only as
    steeply as it may. Returns (heights per chain, node heights, which chains are kept)."""
    s_of, smooth_of = [], []
    for _, _, p in chains:
        s = _arc(p)
        s_of.append(s)
        smooth_of.append(ndi.gaussian_filter1d(ground(p), PROFILE_SIGMA / STEP, mode="nearest"))
    degree = np.bincount([e for c in chains for e in c[:2]], minlength=node_count)
    node_y = np.full(node_count, np.nan)
    keep = [True] * len(chains)
    grade = [MAX_GRADE[k] for k in kinds]
    for i in order:
        a, b, _ = chains[i]
        y, s = smooth_of[i], s_of[i]
        room = grade[i] * 0.85 * s[-1]
        for node, own, other in ((a, y[0], b), (b, y[-1], a)):
            if degree[node] < 2 or not np.isnan(node_y[node]):
                continue
            near = node_y[other] if degree[other] > 1 else np.nan
            node_y[node] = own if np.isnan(near) else float(np.clip(own, near - room, near + room))
        if degree[a] > 1 and degree[b] > 1 and abs(node_y[b] - node_y[a]) > room:
            need = abs(node_y[b] - node_y[a]) / (0.85 * s[-1])
            if need > STEEPEST:
                keep[i] = False
            else:
                grade[i] = need
    out = []
    for i, ((a, b, _), s, y) in enumerate(zip(chains, s_of, smooth_of)):
        pin_a = degree[a] > 1 and not np.isnan(node_y[a])
        pin_b = degree[b] > 1 and not np.isnan(node_y[b])
        ea = np.array([node_y[a] - y[0] if pin_a else 0.0])
        eb = np.array([node_y[b] - y[-1] if pin_b else 0.0])
        y = y + _ease(s, ea, eb, PIN)[:, 0]
        if pin_a:
            y[0] = node_y[a]
        if pin_b:
            y[-1] = node_y[b]
        y = _limit_grade(y, s, grade[i], pin_a, pin_b)
        out.append(y)
        if not pin_a:
            node_y[a] = y[0]
        if not pin_b:
            node_y[b] = y[-1]
    return out, node_y, keep


def build(raw: list, h: np.ndarray, x0: float, z0: float, cell: float) -> dict:
    """The cleaned, graded network for the ground grid h (metres, origin x0 z0)."""
    mask, mx, mz = _redraw(raw)
    nodes, chains = _chains(mask, mx, mz)
    chains = _tidy(nodes, chains)
    chains = [c for c in chains if _length(c[2]) >= MIN_CHAIN]
    chains = [[a, b, _fit(p)] for a, b, p in chains]
    # Append the valley link so existing road IDs (including Station 07's) stay stable.
    chains.sort(key=lambda c: _joins(c[2], VALLEY, LANE))

    def ground(p: np.ndarray) -> np.ndarray:
        # Across the road as well as along it, so cuts and fills balance.
        t = np.gradient(p, axis=0)
        t /= np.maximum(np.hypot(*t.T), 1e-6)[:, None]
        n = np.c_[-t[:, 1], t[:, 0]]
        total = 0
        for off, wt in ((-3.0, 1), (0.0, 2), (3.0, 1)):
            q = p + n * off
            total = total + wt * ndi.map_coordinates(
                h, [(q[:, 1] - z0) / cell, (q[:, 0] - x0) / cell], order=1, mode="nearest")
        return total / 4.0

    # Chains the grade rules out leave their neighbours dead ends: solve again without them.
    for _ in range(3):
        used = sorted({e for c in chains for e in c[:2]})
        renumber = {old: new for new, old in enumerate(used)}
        chains = [[renumber[a], renumber[b], p] for a, b, p in chains]
        nodes = np.array([nodes[u] for u in used])
        # The gravel link doesn't turn the adjoining valley lanes into main roads.
        if _joins(chains[-1][2], VALLEY, LANE):
            kinds = _classify(chains[:-1]) + ["gravel"]
        else:
            kinds = _classify(chains)
        # Use traced lengths for junction priority. Extra switchbacks must not
        # change which road sets the ridge height at the top of the climb.
        order = sorted(range(len(chains)), key=lambda i: -_length(chains[i][2]))
        aligned = [[a, b, _alignment(p)] for a, b, p in chains]
        ys, node_y, keep = _profiles(aligned, kinds, len(used), ground, order)
        if all(keep):
            chains = aligned
            break
        chains = [c for c, k in zip(chains, keep) if k]
    node_xz = nodes
    roads = []
    for k, ((a, b, p), y, cls) in enumerate(zip(chains, ys, kinds)):
        s = _arc(p)
        n = max(int(round(s[-1] / CTRL)), 1)
        t = np.linspace(0, s[-1], n + 1)
        pts = np.c_[np.interp(t, s, p[:, 0]), np.interp(t, s, y), np.interp(t, s, p[:, 1])]
        roads.append({"id": k, "cls": cls, "w": HALF[cls], "a": a, "b": b,
                      "p": [[round(float(x), 2), round(float(v), 3), round(float(z), 2)] for x, v, z in pts]})
    return {"nodes": [[round(float(x), 2), round(float(y), 3), round(float(z), 2)]
                      for (x, z), y in zip(node_xz, node_y)],
            "roads": roads}


def save(net: dict, path, base: float) -> None:
    """Writes the network with heights as the game's world y: elevation less `base`."""
    import json
    out = {"nodes": [[x, round(y - base, 3), z] for x, y, z in net["nodes"]],
           "roads": [dict(r, p=[[x, round(y - base, 3), z] for x, y, z in r["p"]]) for r in net["roads"]]}
    path.write_text(json.dumps(out, separators=(",", ":")) + "\n", newline="\n")
