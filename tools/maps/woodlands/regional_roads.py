"""Bake Woodlands regional connections onto the recorded survey.

The original road IDs, water mask, terrain and map stay the survey source.
Pass the pre-correction survey revision to reproduce the localized patch.
All heights are world metres, as represented in woodlands_roads.json.
"""
import argparse
import gzip
import io
import json
from pathlib import Path
import subprocess

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

import rasterize
import road_network as spline

ROOT = Path(__file__).resolve().parents[3]
TERRAIN = "data/terrain/"
ART = "assets/terrain/"
X0, Z0, CELL = -4500, -7000, 4
STEP = .02


def source(ref, path):
    if ref is None:
        return (ROOT / path).read_bytes()
    return subprocess.check_output(["git", "show", f"{ref}:{path}"], cwd=ROOT)


def bake(ref=None):
    meta = json.loads(source(ref, TERRAIN + "woodlands.json"))
    assert (meta["x0"], meta["z0"], meta["spacing"], meta["step"]) == (X0, Z0, CELL, STEP)
    ground = np.frombuffer(gzip.decompress(source(ref, TERRAIN + "woodlands_height.gz")), "<u2")
    h = ground.reshape(meta["nz"], meta["nx"]).astype(np.float32) * STEP
    net = json.loads(source(ref, TERRAIN + "woodlands_roads.json"))
    assert len(net["roads"]) == 40 and len(net["nodes"]) == 34, "Use the pre-correction survey"
    nodes, roads = net["nodes"], net["roads"]
    for id, point in {3: (4656.31, -767.14), 22: (3824.6, -893.6),
                      23: (-2577.4, 2829.4), 26: (5463., -496.4),
                      29: (-121.4, -3201.6), 31: (-2089.4, 1280.4),
                      33: (-1619.4, 1554.4)}.items():
        assert np.linalg.norm(np.array(nodes[id])[::2] - point) < .5, (id, "survey anchor changed")
    initial = h.copy()
    mask = np.array(Image.open(io.BytesIO(source(ref, ART + "woodlands_features.png"))).convert("RGB"))
    additions = []

    def node(point):
        nodes.append([float(v) for v in point])
        return len(nodes) - 1

    def sampled(points):
        return ndi.map_coordinates(initial, [(points[:, 1] - Z0) / CELL,
                                              (points[:, 0] - X0) / CELL], order=1)

    def connect(a, b, bends, cls, visual=False):
        start, end = np.array(nodes[a]), np.array(nodes[b])
        line = np.array([start[[0, 2]], *bends, end[[0, 2]]])
        p = spline._fit(line)
        p[0], p[-1] = line[0], line[-1]
        s = spline._arc(p)
        raw = sampled(p)
        y = ndi.gaussian_filter1d(raw, 7, mode="nearest")
        y += spline._ease(s, np.array([start[1] - y[0]]), np.array([end[1] - y[-1]]), 26)[:, 0]
        y[0], y[-1] = start[1], end[1]
        limit = .075 if cls == "main" else .10
        y = spline._limit_grade(y, s, limit, True, True)
        assert np.max(np.abs(np.diff(y) / np.diff(s))) <= limit + 1e-4
        # A short visual continuation may sit behind the crest. Keep the
        # playable roads close to their original ground and away from water.
        deviation = abs(y - raw).max()
        assert deviation < (14 if visual else 8.5), (a, b, deviation, p[np.argmax(abs(y-raw))], y[np.argmax(abs(y-raw))], raw[np.argmax(abs(y-raw))])
        t = np.linspace(0, s[-1], int(np.ceil(s[-1] / spline.CTRL)) + 1)
        pts = np.column_stack([np.interp(t, s, p[:, 0]), np.interp(t, s, y),
                               np.interp(t, s, p[:, 1])])
        road = {"id": len(roads), "cls": cls, "w": spline.HALF[cls], "a": a, "b": b,
                "p": np.round(pts, 3).tolist()}
        if visual:
            road["visual_only"] = True
        roads.append(road)
        additions.append(road)
        print(road["id"], cls, round(s[-1]), "m", "max cut/fill", round(float(deviation), 2))

    # Split the original Road 34 at its existing sampled junction. Its
    # historic portion retains ID 34, the northern continuation keeps
    # every original vertex and its profile at the new node.
    historic = roads[34]
    split = min(range(len(historic["p"])),
                key=lambda i: np.linalg.norm(np.array(historic["p"][i])[::2] - [-2125.69, -220.39]))
    assert np.linalg.norm(np.array(historic["p"][split])[::2] - [-2125.69, -220.39]) < .5
    junction = node(historic["p"][split])
    old_end = historic["b"]
    roads.append(dict(historic, id=len(roads), a=junction, b=old_end, p=historic["p"][split:]))
    historic["b"] = junction
    historic["p"] = historic["p"][:split+1]
    # The paved approach follows the surveyed bunker lane before reaching
    # East Main. The local deck supplies the continuation through town.
    connect(node([-2339, 238.0, -114]), junction,
            [(-2337, -139), (-2324, -167), (-2285, -180),
             (-2218, -187), (-2170, -218)], "main")
    # Reconnect the existing county alignments along the valley shoulder.
    connect(31, 33, [(-2094, 1298), (-2087, 1317), (-2055, 1328),
                     (-1970, 1340), (-1840, 1380), (-1700, 1450)], "gravel")
    connect(22, 3, [(3950, -885), (4060, -870), (4170, -840),
                    (4280, -825), (4430, -810), (4480, -798), (4540, -815), (4580, -811), (4610, -812), (4630, -792)], "gravel")

    # Beyond the existing barriers, keep the road on surveyed ground.
    # These three extensions have no road collider or navigation queries.
    connect(29, node([-30, 489, -3330]),
            [(-100, -3210), (-80, -3218), (-48, -3240), (-30, -3280)], "main", True)
    connect(23, node([-2555, 268, 3060]),
            [(-2595, 2875), (-2600, 2920), (-2580, 2970), (-2560, 3020)], "gravel", True)
    connect(26, node([5486, 350, -437]),
            [(5480, -483), (5489, -466)], "gravel", True)

    # The existing valley fork opens toward the east. Traffic arriving
    # from the Cove otherwise has to make a hairpin to reach the relay.
    # Retain both original arms for east-bound traffic and give the
    # southern route a short at-grade connector through the dry fork.
    def split_road(id, index):
        road = roads[id]
        junction = node(road["p"][index])
        roads.append(dict(road, id=len(roads), a=junction, p=road["p"][index:]))
        road["b"] = junction
        road["p"] = road["p"][:index+1]
        return junction

    cove_fork = split_road(6, 7)
    relay_fork = split_road(20, 29)
    connect(cove_fork, relay_fork, [(-1955, 1142), (-1951, 1153),
                                   (-1951, 1168)], "gravel")

    # Use the original terrain grading and signed-distance rasterization.
    # Existing shoulders have priority, including the pinned junctions.
    rasterize._grade_roads(h, additions, X0, Z0, CELL)
    old_weight = np.clip((mask[:, :, 0].astype(np.float32) - 70) / 55, 0, 1)
    h = h * (1 - old_weight) + initial * old_weight
    road_sd = rasterize._signed(additions, h.shape, X0, Z0, CELL, 16)
    main_sd = rasterize._signed([r for r in additions if r["cls"] == "main"], h.shape, X0, Z0, CELL, 16)
    add_mask = rasterize.mask_image(road_sd, np.full(h.shape, 99, dtype=np.float32), main_sd, CELL)
    mask[:, :, 0] = np.maximum(mask[:, :, 0], add_mask[:, :, 0])
    mask[:, :, 2] = np.maximum(mask[:, :, 2], add_mask[:, :, 2])
    # The existing through route is continuous from the northern county
    # line via East Main, the creek and the relay approach to the southern
    # county. Surface the ordinary gravel legs at a six-metre carriageway;
    # preserve the alternate ford (8), the eastern county road and all nodes.
    highway = [roads[i] for i in (4, 17, 20, 36, 42, 45, 49)]
    before_highway = h.copy()
    for road in highway:
        road["cls"] = "main"
        road["w"] = spline.HALF["main"]
        p = np.asarray(road["p"], dtype=float)
        arc = spline._arc(p[:, ::2])
        if road["id"] in (36, 45):
            p[:, 1] = spline._limit_grade(p[:, 1], arc, .078, True, True)
        if road["id"] == 17:
            # A short single-span deck above the surveyed stream. The
            # approach grades climb on both banks; the stream bed stays
            # open under the central three segments. Road 8 remains a ford.
            first, last = 16, 20
            rise = np.interp(arc, arc[[12, first, last, len(arc)-1]], [0., .90, .90, 0.])
            p[:, 1] += rise
            road["span"] = [first, last]
        road["p"] = np.round(p, 3).tolist()
        print("Highway", road["id"], "max grade", round(float(np.max(abs(np.diff(p[:,1])/np.diff(arc)))),4))
    rasterize._grade_roads(h, highway, X0, Z0, CELL)
    # Preserve all other carriageways, including the old creek ford and
    # the spur to the relay. Only the widened shoulders are blended.
    other_sd = rasterize._signed([r for r in roads if r not in highway], h.shape, X0, Z0, CELL, 16)
    protect = np.clip((2.5-other_sd)/2.5,0,1)
    h = h*(1-protect)+before_highway*protect
    first,last = roads[17]["span"]
    span = dict(roads[17], p=roads[17]["p"][first:last+1])
    span_sd = rasterize._signed([span], h.shape, X0, Z0, CELL, 16)
    # Restore the true channel beneath the deck where the old ford had
    # raised its bed. The surveyed stream mask itself is unchanged.
    river_sd = (0.5-mask[:,:,1].astype(np.float32)/255)*rasterize.RANGE
    # The restoration stops inside the span instead of reaching the
    # abutments, where the graded approach must meet the deck exactly.
    p = np.asarray(span["p"])[[0,-1],::2]
    direction = p[1]-p[0]
    length = np.linalg.norm(direction)
    x = X0+np.arange(h.shape[1])*CELL
    z = Z0+np.arange(h.shape[0])*CELL
    along = ((x-p[0,0])[None,:]*direction[0]+(z-p[0,1])[:,None]*direction[1])/length
    inside = np.clip((along-3.5)/3.5,0,1)*np.clip((length-along-3.5)/3.5,0,1)
    restore = np.clip((3-span_sd)/3,0,1)*np.clip((3-river_sd)/3,0,1)*inside
    h = h*(1-restore)+(before_highway-.68)*restore
    highway_sd = rasterize._signed(highway, h.shape, X0, Z0, CELL,16)
    highway_mask = rasterize.mask_image(highway_sd,np.full(h.shape,99,dtype=np.float32),highway_sd,CELL)
    mask[:,:,0] = np.maximum(mask[:,:,0],highway_mask[:,:,0])
    mask[:,:,2] = np.maximum(mask[:,:,2],highway_mask[:,:,2])
    road_sd = np.minimum(road_sd,highway_sd)
    # The survey map is 16 m/pixel. Preserve all existing relief and water
    # pixels, adding only the new road strokes in the original road colour.
    chart = np.array(Image.open(io.BytesIO(source(ref, ART + "woodlands_map.png"))).convert("RGB"))
    visible = ndi.minimum_filter(road_sd, size=4)[::4, ::4] < 2
    assert visible.shape == chart.shape[:2]
    chart[visible] = [219, 204, 158]
    quantized = np.round(h / STEP).astype("<u2")
    (ROOT / TERRAIN / "woodlands_height.gz").write_bytes(gzip.compress(quantized.tobytes(), 6, mtime=0))
    (ROOT / TERRAIN / "woodlands_roads.json").write_text(json.dumps(net, separators=(",", ":")) + "\n")
    Image.fromarray(mask).save(ROOT / ART / "woodlands_features.png", optimize=True)
    Image.fromarray(chart).save(ROOT / ART / "woodlands_map.png", optimize=True)
    print("Modified", np.count_nonzero(quantized != ground.reshape(h.shape)), "height samples")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base-ref", required=True, help="Pre-correction Woodlands survey revision")
    bake(parser.parse_args().base_ref)
