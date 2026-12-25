"""Lay out the Cove in projected metres. No mesh generation or donor street import."""

import csv
import gzip
import hashlib
import json
import math
import re
from collections import Counter
from html import escape
from pathlib import Path

import numpy as np
from shapely import affinity, union_all
from shapely.geometry import LineString, Point, Polygon, box

from . import cove_redevelopment as redevelopment

ROOT = Path(__file__).resolve().parents[3]
DOC = ROOT / "Documentation/Architecture/Richmond"
REVIEW = DOC / "woodlands/redevelopment"
SRC = ROOT / "data/puas/richmond"
OUT = ROOT / "data/puas/woodlands"
MODELS = ROOT / "assets/puas/downtown"
DEM = ROOT / "data/terrain"
CORE = box(-2172, 248, -2115, 333)
LIMIT = [-2670, -165, -2040, 460]
RUINS = {"Mill": [-2632, 72], "Warehouse": [-2100, 94], "Shops": [-2246, 42]}

# The supplied square plan is traced at about 0.49 m/px. Register the red
# rows to Road 34. Keep the actual southern turn to the creek crossing.
# fmt: off
STREETS = {
    'East Main': (9.6,[(-2339,-114),(-2341,-94),(-2340,-82),(-2335,-60),(-2334,-42),
                       (-2334,98.7),(-2334,196),(-2334,304),(-2334,366),(-2338,394),(-2338,417),
                       (-2334,425),(-2319,427),(-2294,431)]),
    'Market': (7.2,[(-2541,94),(-2494,97),(-2480,100),(-2403,98.7),(-2334,98.7),
                   (-2268,100),(-2234,100),(-2145,107),(-2137,107)]),
    'Cary': (8.4,[(-2612,150),(-2604,151),(-2590,154),(-2575,161),(-2550,179),(-2536,187),
                  (-2521,192),(-2506,195),(-2486,196),(-2408,196),(-2334,196),(-2271,196),
                  (-2240,196),(-2140,195)]),
    'Hotel': (6.2,[(-2495,302),(-2479,309),(-2460,312),(-2413,312),(-2382,306),(-2334,304),
                   (-2274,304),(-2223,304),(-2213,306),(-2205,311),(-2193,321),(-2181,326),
                   (-2176,327)]),
    'Franklin': (6.4,[(-2416,-3),(-2412,6),(-2409,20),(-2407,38),(-2403,98.7),(-2408,196),
                      (-2413,312),(-2413,352),(-2411,373),(-2408,379)]),
    'Court': (5.9,[(-2268,3),(-2268,100),(-2271,196),(-2274,304),(-2274,362),(-2279,403)]),
    'Orchard': (5.7,[(-2268,3),(-2223,-14),(-2215,-14),(-2210,-5),(-2206,9),(-2206,20),
                     (-2210,33),(-2223,58),(-2230,79),(-2234,100),(-2240,196)]),
    'Hill': (5.4,[(-2335,-60),(-2298,-65),(-2284,-65),(-2271,-62),(-2239,-49)]),
    'North': (5.6,[(-2416,-3),(-2406,-9),(-2393,-13),(-2334,-13)]),
    'Exchange': (5.8,[(-2409,24),(-2334,24)]),
    'Porter': (5.2,[(-2334,3),(-2268,3)]),
    'School bend': (5.6,[(-2206,18),(-2196,21),(-2172,19),(-2160,19),(-2134,24)]),
    'Mill': (5.6,[(-2541,94),(-2535,46),(-2531,35),(-2520,23),(-2486,-11),(-2477,-18),
                  (-2468,-21),(-2449,-20),(-2433,-18),(-2425,-15),(-2416,-3)]),
    'Heights': (5.1,[(-2433,-18),(-2434,-48),(-2431,-57),(-2425,-63),(-2416,-67),(-2372,-85),
                     (-2358,-88),(-2341,-88)]),
    'West': (5.3,[(-2541,94),(-2550,130),(-2569,166)]),
    'Ridge': (5.1,[(-2605,151),(-2601,109),(-2596,92),(-2588,83),(-2579,79),(-2568,78),(-2539,80)]),
    'Pine': (5.5,[(-2408,47),(-2458,52),(-2473,56),(-2482,64),(-2486,78),(-2488,98),
                  (-2486,196),(-2490,270),(-2492,289),(-2495,302),(-2504,311),(-2520,317)]),
    'Shop lane': (4.7,[(-2487,149),(-2405.6,149)]),
    'South lane': (5.1,[(-2488,251),(-2410,254),(-2334,254)]),
    'Grove': (5.4,[(-2560,173),(-2569,193),(-2572,207),(-2569,219),(-2562,230),(-2549,244),
                  (-2534,253),(-2527,261),(-2522,272),(-2518,292),(-2520,317),(-2513,334),
                  (-2502,350),(-2490,364),(-2479,371)]),
    'Bottom': (4.6,[(-2408,379),(-2378,380),(-2336,384)]),
    'Hollow': (4.8,[(-2520,317),(-2551,322),(-2575,333),(-2583,334)]),
    'Bank': (5.2,[(-2334,364),(-2274,362),(-2245,356),(-2231,355),(-2216,357),(-2171,369),
                  (-2163,368),(-2158,364)]),
    'Creek': (5.4,[(-2336,421),(-2322,411),(-2308,407),(-2279,403),(-2250,396),(-2227,389),(-2182,383)]),
    'Storage': (5.4,[(-2240,165),(-2206,165),(-2200,167),(-2197,172),(-2197,196)]),
    'Back lane': (4.8,[(-2272,258),(-2220,258)]),
    'Church': (5.3,[(-2213,196),(-2218,204),(-2220,218),(-2220,258),(-2223,304),(-2220,357)]),
    'Yard': (4.7,[(-2193,196),(-2193,228),(-2192,239),(-2185,244),(-2170,244),(-2157,244),(-2142,244)]),
}
LINKS = {
    'Hill track':[(-2239,-49),(-2229,-44),(-2220,-29),(-2215,-14)],
    'Receiving':[(-2385,98.7),(-2385,145),(-2390,149),(-2406,149)],
    'Stock rooms':[(-2385,143),(-2369,143)],
    'Hotel yard':[(-2164,327),(-2176,327),(-2178,303),(-2176,278),(-2172,274),(-2167,274)],
    'Mill yard':[(-2596,92),(-2602,87)],
    'Warehouse':[(-2137,107),(-2124,105)],
    'Green':[(-2142,216),(-2123,216),(-2104,220),(-2080,217),(-2072,220)],
    'Chapel return':[(-2146,343),(-2120,345),(-2092,334)],
    'Docks':[(-2197,172),(-2171,172),(-2159,168)],
    'Printing':[(-2408,41),(-2398,41),(-2398,91),(-2382,91)],
    'East court':[(-2293,100),(-2293,149),(-2296,196)],
}
# The shop-front origin is the centre of the wall. Positive local Z points
# into the public way. Entry ramps and ground fittings move with the wall.
SITES = {
    'Market': [
        ('n18_cafe',-2158,113,176),('n18_arcade',-2169,112,176),
        ('n18_studio',-2180,111.3,176),
        ('franklin_grist',-2313,88,0),('franklin_glow',-2302,88,0),
        ('franklin_clark',-2294,88,0),('franklin_porter',-2282,88,0),
    ],
    'East Main': [
        ('east_cary_harbor',-2325,116,-90),('east_cary_wick',-2325,126,-90),
        ('east_cary_elm',-2325,133,-90),('franklin_ives',-2322,143,-90),
        ('east_s13_harper',-2325,151,-90),('east_s13_pantry',-2324,172,-90),
        ('main_1821',-2324,53,-90),('main_1809',-2324,33,-90),('main_1813',-2325,17,-90),
        ('east_cary_hicks',-2323,256,-90),('east_cary_linden',-2325,266,-90),
        ('east_cary_ash',-2325,273,-90),('east_cary_cates',-2325,279,-90),
        ('east_main_halyard',-2323,290,-90),('n18_116',-2344,270,90),
        ('franklin_reid',-2346,279,90),('franklin_arcade',-2352,291,90),
    ],
    'Cary': [
        ('cary_bonded',-2165,207,180),('cary_moss',-2183,207,180),
        ('franklin_view',-2205,206.8,180),('franklin_orchard',-2228,185,0),
        ('franklin_pot',-2253,184,0),('n18_hall',-2253,207,180),
        ('main_1891',-2372,205,180),('east_cary_overland',-2384,205,180),
        ('east_s13_exchange',-2393,205,180),('east_s13_garnet',-2320,208,180),
        ('east_cary_chandler',-2305,206,180),
    ],
    'Franklin':[('n18_102',-2397,172,-90),('east_main_turn',-2420,280,87.5),('franklin_ferry',-2416,121,87)],
    'Hotel':[('east_main_davis',-2304,317,180),('east_s13_finch',-2244,318,180)],
    'Exchange':[('east_main_freshet',-2368,37,180)],
    'Shop lane':[('n19_101',-2447,160,180)],
}
ROW = ['main_'+str(i) for i in (1783,1785,1787,1789,1791,1793,1795,1799,1801)]
# fmt: on


def read(path):
    return json.loads(path.read_text())


def grid(x, z):
    a = math.radians(128.65)
    return (
        -2300 + math.cos(a) * (x - 260) + math.sin(a) * (z - 270),
        208 - math.sin(a) * (x - 260) + math.cos(a) * (z - 270),
    )


def survey():
    east = read(SRC / "east.json")
    with (DOC / "east/coverage.csv").open() as stream:
        ledger = {r["id"]: r for r in csv.DictReader(stream)}
    keys = east["properties"]
    assert len(ledger) == len(keys) == 49 and set(keys) == set(ledger)
    # The east boundary left two finished designs without a site. Recover
    # those original assemblies only. The other 18 western designs have
    # distinct deployed IDs and are already counted under their live keys.
    sources = read(SRC / "stage.json")["properties"]
    assigned = {r["source"] for r in ledger.values()}
    recovered = [k for k in sources if k not in assigned]
    assert len(sources) == len(set(sources)) == 51 and len(assigned) == 49
    assert set(recovered) == {"cary_bonded", "cary_moss"}
    keys = keys + recovered
    assert [(b["way"], b["piers"]) for b in read(SRC / "streets.json")["bridges"][3:]] == [
        ("way/" + str(k), n)
        for k, n in [(175298408, 10), (38232908, 4), (38232910, 5), (45088311, 14), (601107599, 7), (175298414, 3)]
    ]
    plans, rows = {}, []
    for key in keys:
        stem = MODELS / ("east" if key.startswith("east_") else "") / key
        plan, spec = read(stem.with_suffix(".json")), read(stem.with_suffix(".assembly.json"))
        for path, field in [(MODELS / (key + ".glb"), "geometry"), (stem.with_suffix(".json"), "manifest")]:
            assert hashlib.sha256(path.read_bytes()).hexdigest() == spec[field + "_sha256"], path
        if key in recovered:
            ledger[key] = {
                "id": key,
                "title": plan["title"],
                "source": key,
                "lot": plan["site"]["id"],
                "street": "East Cary Street",
                "access": plan["access"],
                "status": "review",
            }
        assert plan["id"] == key and not plan["fixture"] and plan["access"] == ledger[key]["access"]
        plans[key] = plan
        rule = plan.get("credential") or read(SRC / "issuers.json")["passes"].get(plan["condition"])
        if plan["access"] == "conditional":
            assert ledger[rule["source"]]["access"] in ("partial", "full")
        x, y, z = plan["origin"]
        a, b = grid(x, z)
        rows.append(
            dict(
                ledger[key],
                plan=str(stem.relative_to(ROOT)) + ".json",
                seed=plan["seed"],
                model=str((MODELS / (key + ".glb")).relative_to(ROOT)),
                use=plan["archetype"],
                deployment="WestEnd/Blocks/" + key,
                binding="runtime.json#" + key,
                frontage=(f"redevelopment/fronts/{key}_clear.jpg" if key in redevelopment.PROPERTY_SLOTS
                          else f"sites/fronts-{len(rows) // 10 + 1}.jpg"),
                review="open",
                origin=plan["origin"],
                yaw=plan["yaw"],
                previous=[round(a, 4), round(y + 214.5, 5), round(b, 4)],
                previous_yaw=round(plan["yaw"] + 128.65, 5),
                rooms=sum(r["reachable"] for r in plan["rooms"]),
                searches=len(plan["searches"]),
                credential=json.dumps(rule),
                groups=json.dumps(spec["groups"]),
            )
        )
        if key in recovered:
            rows[-1].update(previous="", previous_yaw="")
    return plans, rows


def world(x, z, yaw, u, v):
    a = math.radians(yaw)
    return (x + math.cos(a) * u + math.sin(a) * v, z - math.sin(a) * u + math.cos(a) * v)


def footprint(p, x, z, yaw):
    poly = Polygon(p["site"]["footprint"])
    return affinity.translate(
        affinity.rotate(poly, p["yaw"] - yaw, origin=p["origin"][::2]), x - p["origin"][0], z - p["origin"][2]
    )


def topo():
    raw = read(DEM / "woodlands.json")
    with gzip.open(DEM / "woodlands_height.gz") as source:
        dem = np.frombuffer(source.read(), dtype="<u2").reshape(-1, raw["nx"])
    assert (raw["x0"], raw["z0"], raw["spacing"], raw["step"]) == (-4500, -7000, 4, 0.02)
    return dem * 0.02


def geography():
    roads = {
        r["id"]: (r["w"], LineString([v[::2] for v in r["p"]]))
        for r in read(DEM / "woodlands_roads.json")["roads"]
    }
    rivers = union_all([LineString(r["p"]) for r in read(DEM / "woodlands_features.json")["rivers"]])
    text = (ROOT / "scripts/world/terrain/cove_settlements.gd").read_text()
    stores = {}
    for title, *v in re.findall(r'\["([^"]+)",(-?\d+),(-?\d+),(-?\d+),(\d+),(\d+),(?:true|false)\]', text):
        x, z, t, w, d = map(int, v)
        if t % 2:
            w, d = d, w
        stores[title] = box(x - w / 2, z - d / 2, x + w / 2, z + d / 2)
    assert len(stores) == 26
    return roads, rivers, stores


def layout(plans, rows, street_paths=None, new_sites=None):
    dem = topo()
    roads, _, _ = geography()
    paths = street_paths or {name: (w, LineString(line)) for name, (w, line) in STREETS.items()}
    if street_paths is None:
        paths["Historic approach"] = (6.6, roads[34][1])
    sites = {key: (name, x, z, yaw) for name, group in SITES.items() for key, x, z, yaw in group}
    assert len(sites) == sum(map(len, SITES.values())) and not set(ROW) & sites.keys()
    for key in ROW:
        p = plans[key]
        x, z = grid(*p["origin"][::2])
        sites[key] = ("East Main", x - 60, z - 106.2, p["yaw"] + 128.65)
    assert sites.keys() == plans.keys(), plans.keys() ^ sites.keys()
    if new_sites:
        sites.update(new_sites)
    plots, walks = {}, {}
    for r in rows:
        k = r["id"]
        p = plans[k]
        name, x, z, yaw = sites[k]
        x, z, yaw = round(x, 4), round(z, 4), round(yaw, 5)
        poly = footprint(p, x, z, yaw)
        w, path = paths[name]
        front = Point(x, z)
        reach = front.distance(path)
        assert path.distance(Point(world(x, z, yaw, 0, reach))) < 1.7, k
        grade = dem[round((z + 7000) / 4), round((x + 4500) / 4)]
        drop = next((a["drop"] for a in p["aprons"]), None)
        if drop is None:
            drop = -np.mean([f["at"][1] for f in p.get("streetscape", [])]) if p.get("streetscape") else 0.42
        y = round(float(grade + drop), 4)
        if k in ROW:
            y = round(p["origin"][1] + 217.66, 4)
        face = p.get("spawn", [0, 0, 0])[0]
        entry = next(
            (
                o
                for o in p["openings"]
                if o["a"] == "exterior" and o["wall"] == "front" and o["kind"] in ("passage", "door")
            ),
            None,
        )
        if entry:
            face = entry["at"][0]
        walk = LineString([world(x, z, yaw, face, t) for t in (0, reach - w / 2)])
        r.update(
            destination=[x, y, z],
            turn=yaw,
            route=name,
            setback=round(reach - w / 2, 3),
            approach=[[round(a, 4), round(b, 4)] for a, b in walk.coords],
            footprint=[[round(u, 4), round(v, 4)] for u, v in poly.exterior.coords[:-1]],
            aprons=json.dumps(p["aprons"]),
        )
        plots[k], walks[k] = poly, walk
    return plots, walks, paths


def check(plots, walks, paths, limit=LIMIT, street_names=STREETS):
    _, rivers, stores = geography()
    problems = []
    for k, p in plots.items():
        if not p.is_valid or p.intersects(CORE) or not box(*limit).contains(p):
            problems.append((k, "protected"))
        for t, q in plots.items():
            if t < k and p.intersection(q).area > 0.02:
                problems.append((k, t, round(p.intersection(q).area, 2)))
            if t != k and q.distance(walks[k]) < 0.7:
                problems.append((k, "entrance", t))
        for name, (w, path) in paths.items():
            if p.distance(path) < w / 2 + 1.5:
                problems.append((k, name, round(p.distance(path) - w / 2, 1)))
        for name, line in LINKS.items():
            if p.distance(LineString(line)) < 2.4:
                problems.append((k, name, round(p.distance(LineString(line)), 1)))
    scars = {
        s["id"].capitalize(): Point(RUINS[s["id"].capitalize()]).buffer(1.36 * s["radius"])
        for s in read(SRC / "blasts.json")
    }
    occupied = union_all(
        [*plots.values(), *[line.buffer(w / 2) for n, (w, line) in paths.items() if n in street_names]]
    )
    assert occupied.disjoint(CORE) and occupied.distance(rivers) > 4
    assert all(occupied.disjoint(p) for p in [*scars.values(), *stores.values()])
    assert all(LineString(line).distance(rivers) > 6 for line in LINKS.values())
    print("Conflicts", problems)
    assert not problems


def lots(rows, plots):
    bounds = {}
    for r in rows:
        key = r["id"]
        # Extend each frontage to the curb. Keep the original shell polygon,
        # including the rounded corner at Deane.
        front = affinity.translate(plots[key], *world(0, 0, r["turn"], 0, r["setback"]))
        bounds[key] = plots[key].union(front).convex_hull
    return bounds


def overlay(rows, plots, walks, paths, grey, sites, street_plan, limit):
    from scipy.ndimage import gaussian_filter

    roads, rivers, stores = geography()
    frame = box(*limit)
    low_x,low_z,high_x,high_z=limit
    width,height=high_x-low_x,high_z-low_z
    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{low_x} {low_z} {width} {height}" width="{width*2}" height="{height*2}">',
        f'<rect x="{low_x}" y="{low_z}" width="{width}" height="{height}" fill="#e7ead9"/>',
    ]

    def trace(p, color, w=0.6, label="", fill="none"):
        if p.is_empty:
            return
        if hasattr(p, "geoms"):
            for g in p.geoms:
                trace(g, color, w, label, fill)
            return
        line = p.exterior if p.geom_type == "Polygon" else p
        pts = " ".join(f"{x:.2f},{z:.2f}" for x, z in line.coords)
        parts.append(
            f'<polyline points="{pts}" stroke="{color}" stroke-width="{w}" fill="{fill}"><title>{escape(label)}</title></polyline>'
        )

    def text(x, z, s, size=7):
        parts.append(
            f'<text font-family="sans-serif" font-size="{size}" x="{x}" y="{z}" fill="#233b39">{s}</text>'
        )

    def patch(x, z, w, h):
        parts.append(f'<rect x="{x}" y="{z}" width="{w}" height="{h}" fill="#fcfaf2" opacity=".94"/>')

    for x in range(-2592, -1960, 96):
        for z in range(-96, 470, 96):
            trace(box(x, z, x + 96, z + 96), "#d2d7cb", 0.4)
    # Contours from the survey in 2 m steps, simplified only for display.
    dem = gaussian_filter(topo()[1705:1869, 457:634], 1)
    for h in range(220, 245, 2):
        v, u = np.where((dem[:-1, :-1] < h) & (dem[1:, :-1] >= h) | (dem[:-1, :-1] >= h) & (dem[1:, :-1] < h))
        for group in np.split(np.argsort(u), np.where(np.diff(np.sort(u)) > 1)[0] + 1):
            if len(group) < 3:
                continue
            coords = []
            for i in group:
                a, b = u[i], v[i]
                p = (a * 4 - 2672, (b + (h - dem[b, a]) / (dem[b + 1, a] - dem[b, a])) * 4 - 180)
                if coords and abs(coords[-1][1] - p[1]) > 8:
                    if len(coords) > 2:
                        trace(LineString(coords).simplify(0.9), "#c1cbae", 0.65, str(h))
                    coords = []
                coords.append(p)
            if len(coords) > 2:
                trace(LineString(coords).simplify(0.9), "#c1cbae", 0.65, str(h))
    trace(rivers.intersection(frame), "#6f9fab", 6)
    for i, (w, path) in roads.items():
        trace(path.intersection(frame), "#8b826d", 2 * w, "Road " + str(i))
    for name, points, width in sites["greens"]:
        trace(LineString(points).buffer(width).intersection(frame), "#c5d9ba", .1, name, "#d1dfbf")
    for key,p in sites["bounds"].items():
        trace(p.simplify(.32),"#a5ae91",.31,key)
    for kind, areas in sites["paving"].items():
        if kind!="paint":
            trace(union_all(areas).simplify(.13),"#998a72",.15,kind,"#c6bba9" if kind!="concrete" else "#ece2cd")
    for x,z,_,size,_ in sites["trees"]:
        trace(Point(x,z).buffer(2.32*size,quad_segs=2),"#639164",.22,"Canopy","#9bb580")
    for name, (w, line) in street_plan.items():
        trace(LineString(line), "#aa9a7f", w, name)
        trace(LineString(line), "#ede7db", 0.5)
    for name, line in LINKS.items():
        trace(LineString(line), "#bdac8d", 3.8, name)
    trace(LineString([(-2334,99),(-2334,196),(-2140,195),(-2143,254)]),"#ffe0a1",2.35,"Shopping route")
    for name, p in stores.items():
        if p.intersects(frame):
            trace(p, "#82361e", 0.5, name, "#b9532f")
    trace(CORE, "#b9532f")
    for s in read(SRC / "blasts.json"):
        k = s["id"].capitalize()
        trace(Point(RUINS[k]).buffer(s["radius"]), "#996b5f", 0.65, k, "#bf9481")
    for k, p in lots(rows, plots).items():
        trace(p, "#a99b83", 0.45, k, "#ddd3bc")
    for r in rows:
        k = r["id"]
        family = r["use"].split("/")[0]
        color = (
            "#457c55"
            if family in ("walkup", "row_house", "boarding_house")
            else "#81566a"
            if family in ("workshop", "loft_conversion")
            else "#a7722a"
            if family in ("neighborhood_hall", "counting_house")
            else "#225763"
        )
        trace(plots[k], color, 0.32, k + " · " + r["title"] + " · " + r["access"], color)
        trace(walks[k], "#d66832", 1.15)
    for k, p in grey.items():
        trace(p, "#6a7475", 0.45, k, "#b9bdb6" if k.startswith("house") else "#959e9e")
        s = sites["sites"][k]
        trace(LineString(s["entry"]),"#c88144",.78,k)
        if "drive" in s:
            trace(LineString(s["drive"]),"#9a7b54",1,k)
    for feed in sites["poles"]:
        trace(LineString([r[:2] for r in feed]),"#5f4d37",.64,"Distribution")
    for boundary in sites["fences"]:
        trace(LineString(boundary),"#794e2c",.87)
    patch(low_x+2, low_z+2, high_x-low_x-4, 45)
    text(low_x+10, low_z+18, "WOODLANDS    /    Regional districts and Historic Main Street", 10)
    text(low_x+10,low_z+34,"N ↑    50 m")
    text(low_x+115,low_z+34,"96 m navigation grid    ·    2 m contours    ·    metres X / Z")
    trace(LineString([(low_x+55,low_z+32),(low_x+105,low_z+32)]), "#233b39", 2)
    for i, (s, c) in enumerate(
        [
            ("Historic", "#b9532f"),
            ("Trade", "#225763"),
            ("Housing", "#457c55"),
            ("Works", "#81566a"),
            ("Halls / offices", "#a7722a"),
            ("Frontage", "#ddd3bc"),
            ("Approach", "#d66832"),
            ("Ruin", "#bf9481"),
            ("Studies", "#959e9e"),
            ("Homes", "#b9bdb6"),
        ]
    ):
        x = high_x-350 + (i % 5) * 69
        z = low_z+10 + (i // 5) * 16
        trace(box(x, z, x + 6, z + 6), c, 0.5, "", c)
        text(x + 9, z + 5, s, 6)
    for x, z, s in [
        (-2650, 31, "Mill"),
        (-2391, 106, "East Main"),
        (-2230, 198, "Cary"),
        (-2212, 347, "Hotel"),
        (-2659, -109, "Outside survey · Richmond interchange excluded"),
        (-2659, -96, "Gold · shopping route      Brown · utilities / drives"),
        (-2659, -83, "Green · yards, drainage and woodland"),
        (-2450, 249, "Common"),
        (-2125, 55, "Warehouse"),
        (-2115, 292, "Historic Main St"),
        (-2115, 302, "−2143 / 290"),
        (-2520, 445, "Floodplain"),
        (-2120, -74, "Road 34"),
    ]:
        text(x, z, s)
    (REVIEW / "plan.svg").write_text("\n".join(parts + ["</svg>"]) + "\n")


if __name__ == "__main__":
    from .cove_infill import fit

    plans, rows = survey()
    # Resolve the immutable pin identities against their original street
    # plan before fitting their new addresses.
    plots, walks, paths = layout(plans, rows)
    roads, rivers, stores = geography()
    scars = [Point(RUINS[s["id"].capitalize()]).buffer(1.36 * s["radius"]) for s in read(SRC / "blasts.json")]
    grey, _ = fit(paths, lots(rows, plots), CORE, rivers, scars, LINKS, roads)
    street_plan = redevelopment.streets(STREETS, roads)
    paths = redevelopment.paths(street_plan, roads)
    plots, walks, paths = layout(plans, rows, paths, dict(redevelopment.property_positions(paths)))
    check(plots, walks, paths, redevelopment.DISTRICT, street_plan)
    grey, blocks = redevelopment.redistribute_studies(grey, plots, paths, CORE, rivers, scars, stores, LINKS)
    print(len(grey), "greyboxes")
    REVIEW.mkdir(exist_ok=True)
    import sys
    from .cove_sites import survey_sites
    sites = survey_sites(rows, plans, plots, walks, paths, grey, blocks, LINKS, roads, rivers)
    overlay(rows, plots, walks, paths, blocks, sites, street_plan, redevelopment.DISTRICT)

    if "--plan" in sys.argv:
        sys.exit()
    from .cove_streets import deck

    data = deck(rows, plans, plots, paths, lots(rows, plots), topo(), world, LINKS, roads, sites, blocks, redevelopment.DISTRICT)
    data["grounds"] = {k: sites[k] for k in ("trees","herbs","poles","fences","equipment","bays")}
    record = {
        "grey": grey,
        "sites": sites["sites"],
        "properties": list(plans),
        "placements": {r["id"]: [*r["destination"], r["turn"]] for r in rows},
        "roads": list(street_plan.values()),
        "links": list(LINKS.values()),
        "ruins": RUINS,
        "edge": list(box(*redevelopment.DISTRICT).exterior.coords)[:-1],
        "regional": [
            [[round(x,3),round(z,3)] for x,z in roads[34][1].coords],
            [[-2142, 24], [-2134, 24]],
            [[-2146, 107], [-2137, 107]],
            [[-2149, 195], [-2140, 195]],
            [[-2142, 244], [-2150, 244]],
            [[-2165, 366], [-2158, 364]],
            [[-2191, 384], [-2182, 383]],
            [[round(x, 3), round(z, 3)] for x, z in roads[41][1].coords],
            [[round(x, 3), round(z, 3)] for x, z in paths["Outer county road"][1].coords],
            [[round(x, 3), round(z, 3)] for x, z in roads[4][1].coords],
            [[round(x, 3), round(z, 3)] for x, z in roads[17][1].coords],
        ],
    }
    (OUT / "district.json").write_text(json.dumps(record, indent=2) + "\n")
    data["layout"] = hashlib.sha256((OUT / "district.json").read_bytes()).hexdigest()
    (ROOT / ".godot/cove_streets.json").write_text(json.dumps(data, allow_nan=False, separators=(",", ":")))
    with (DOC / "woodlands/manifest.csv").open("w", newline="") as file:
        writer = csv.DictWriter(file, fieldnames=list(rows[0]), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)
    print(Counter(r["access"] for r in rows), sum(r["rooms"] for r in rows), sum(r["searches"] for r in rows))
