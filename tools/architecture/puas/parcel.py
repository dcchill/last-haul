"""Check authored parcels against GeoWorld's local geometry without changing the survey."""
from __future__ import annotations

import argparse
from itertools import combinations, pairwise
import json
from math import ceil, dist, isfinite
from pathlib import Path


# GeoWorld rounds local geometry to mm. Only allow that error at shared boundaries.
EPS = 0.001
SIDES = ("front", "right", "rear", "left")


def test_block(width=9, depth=14):
    """The two known boundaries of the isolated review lot. No generated network."""
    system = dict(units="metres", x="east", y="up (game height)", z="south (image rows grow with +z)",
                  origin={"mode": "center"}, local_bounds=[-40, -40, 40, 40])

    def boundary(name, span, z):
        return dict(id=name, category="road", width=dict(game_m=span, source="fixture"),
                    structure=dict(bridge=False, tunnel=False, layer=0),
                    points_original=[[-40, -0.12, z], [40, -0.12, z]])

    rear = -depth - 5
    roads = dict(schema="lasthaul-geo/1", coordinate_system=system, fixture=True,
                 roads=[boundary("quay", 11, 9.3), boundary("lane", 5, rear - 2.5)])
    h = width / 2
    side = h + 2
    lot = dict(id="wharf-17", fixture=True, frontage="quay", service="lane",
               floor_y=0, setbacks=[3.8, 2, 5, 2],
               corners=[[-side, -0.03, 3.8], [side, -0.03, 3.8],
                        [side, -0.03, rear], [-side, -0.03, rear]],
               footprint=[[-h, 0], [h, 0], [h, -depth], [-h, -depth]])
    return roads, [lot]


def _require(ok, reason):
    if not ok:
        raise ValueError(reason)


def _numbers(values, n, label):
    _require(isinstance(values, list) and len(values) == n
             and all(type(v) in (int, float) and isfinite(v) for v in values),
             f"{label} needs {n} finite coordinates")
    return values


def _by_id(rows, label):
    _require(isinstance(rows, list), f"expected {label} array")
    indexed = {}
    for row in rows:
        key = row.get("id") if isinstance(row, dict) else None
        _require(isinstance(key, str) and key.strip(), f"missing {label} ID")
        _require(key not in indexed, f"duplicate {label} {key}")
        indexed[key] = row
    return indexed


def _edges(poly):
    return pairwise(poly + poly[:1])


def _inset(a, b, p):
    """Perpendicular distance in x,z, positive inside a clockwise parcel."""
    return ((b[1]-a[1])*(p[0]-a[0]) - (b[0]-a[0])*(p[1]-a[1])) / dist(a, b)


def _project(a, b, p):
    """Clamped projection on a finite segment, retaining t for height interpolation."""
    x, z = b[0]-a[0], b[1]-a[1]
    t = max(0, min(1, ((p[0]-a[0])*x + (p[1]-a[1])*z) / (x*x + z*z)))
    return dist(p, (a[0]+x*t, a[1]+z*t)), t


def _gap(a, b, c, d):
    if _inset(a, b, c) * _inset(a, b, d) < 0 and _inset(c, d, a) * _inset(c, d, b) < 0:
        return 0
    return min(_project(a, b, c)[0], _project(a, b, d)[0],
               _project(c, d, a)[0], _project(c, d, b)[0])


def _shared(a, b, c, d):
    """Length of collinear contact, excluding corner-only contact."""
    if max(abs(_inset(a, b, p)) for p in (c, d)) > EPS:
        return 0
    return abs(_project(a, b, c)[1] - _project(a, b, d)[1]) * dist(a, b)


def _ring(points, label):
    _require(isinstance(points, list) and len(points) >= 3, f"{label} needs a footprint")
    for p in points:
        _numbers(p, 2, label)
    edges = list(_edges(points))
    _require(all(dist(a, b) > EPS for a, b in edges), f"{label} degenerate edge")
    for i, (a, b) in enumerate(edges):
        for j in range(i + 1, len(edges)):
            c, d = edges[j]
            if j == i + 1 or (i == 0 and j == len(edges) - 1):
                _require(_shared(a, b, c, d) <= EPS, f"{label} backtracking edge")
            else:
                _require(_gap(a, b, c, d) > EPS, f"{label} self-intersection")
    return points


def _inside(poly, p):
    return all(_inset(a, b, p) >= -EPS for a, b in _edges(poly))


def _overlap(first, second):
    # Separating axes for convex lots. Conservatively reserve concave existing structures.
    for poly in (first, second):
        for a, b in _edges(poly):
            lo = [_inset(a, b, p) for p in first]
            hi = [_inset(a, b, p) for p in second]
            if min(max(lo), max(hi)) - max(min(lo), min(hi)) <= EPS:
                return False
    return True


def _corridors(roads):
    cs = roads.get("coordinate_system", {})
    _require(roads.get("schema") == "lasthaul-geo/1" and cs.get("units") == "metres"
             and cs.get("x") == "east" and cs.get("z", "").startswith("south")
             and cs.get("y", "").startswith("up") and cs.get("origin", {}).get("mode") in ("center", "nw"),
             "need GeoWorld geometry/roads.json in local east/up/south metres")
    corridors = {}
    for name, row in _by_id(roads.get("roads"), "road").items():
        width = row.get("width", {})
        span, = _numbers([width.get("game_m")], 1, f"{name} width")
        _require(span > 0, f"{name} width must be positive")
        _require(bool(width.get("source")), f"{name} missing width source")
        points = row.get("points_original")
        _require(isinstance(points, list) and len(points) > 1, f"{name} needs original road vertices")
        for p in points:
            _numbers(p, 3, name)
        segments = []
        for (x, y, z), (u, v, w) in pairwise(points):
            _require((x, z) != (u, w), f"{name} degenerate road segment")
            segments.append(((x, z), (u, w), y, v))
        corridors[name] = span / 2, segments
    return corridors


def _access(lot, index, row, corridor, terrain=None):
    """Check both curb joins at 1 m intervals, including the ends of the lot."""
    key = "frontage" if index == 0 else "service"
    label = f"{lot['id']} {key} {row['id']}"
    structure = row.get("structure", {})
    _require(row.get("category") == "road" and not any(structure.get(k) for k in
             ("bridge", "tunnel", "ford", "layer")), f"{label} needs an at-grade road")
    radius, segments = corridor
    p, q = lot["corners"][index:index+2]
    n = ceil(dist(p, q))
    falls = []
    stations = lot.get("aprons", {}).get("front" if index == 0 else "rear")
    if stations:
        from .wharf_site import world
        samples = []
        for station in stations:
            u, y, v = station["curb"]
            x, z = world(lot, u, v)
            samples.append([x, y+lot["floor_y"], z])
    else:
        samples = [[a+(b-a)*i/n for a, b in zip(p, q)] for i in range(n+1)]
    for x, y, z in samples:
        gap, road_y = min((gap, y0+t*(y1-y0)) for a, b, y0, y1 in segments
                          for gap, t in [_project(a, b, (x, z))])
        _require(abs(gap-radius) <= 0.15, f"{label} misses road edge by {gap-radius:.3f} m")
        if terrain is not None:
            # Sparse centreline vertices miss local grade changes and the road's crossfall.
            # The curb samples come from the original GeoWorld heightfield at the pavement edge.
            road_y = float(terrain.game_y(terrain.sample_elevation([x], [z]))[0])
        _require(-EPS <= y-road_y <= 0.18+EPS, f"{label} curb height or reverse drainage")
        falls.append(y-road_y)
    return dict(game_m=radius*2, width_source=row["width"]["source"],
                curb_drop_m=[round(min(falls), 4), round(max(falls), 4)])


def _check_lot(lot, bounds, corridors, rows, terrain=None):
    name = lot["id"]
    corners = lot.get("corners")
    _require(isinstance(corners, list) and len(corners) == 4, f"{name} needs four surveyed corners")
    x0, z0, x1, z1 = bounds
    poly = []
    for p in corners:
        x, _, z = _numbers(p, 3, name)
        _require(x0 <= x <= x1 and z0 <= z <= z1, f"{name} outside map bounds")
        poly.append((x, z))

    setbacks = _numbers(lot.get("setbacks"), 4, f"{name} setbacks")
    _require(min(setbacks) >= 0 and min(setbacks[::2]) >= 0.84, f"{name} insufficient approach clearance")
    footprint = _ring(lot.get("footprint"), name)
    for i, (a, b) in enumerate(_edges(poly)):
        _require(dist(a, b) > EPS and all(_inset(a, b, p) > EPS for p in poly if p not in (a, b)),
                 f"{name} needs convex corners ordered front-left, front-right, rear-right, rear-left")
        _require(min(_inset(a, b, p) for p in footprint) >= setbacks[i]-EPS,
                 f"{name} violates {SIDES[i]} setback")

    floor, = _numbers([lot.get("floor_y")], 1, f"{name} floor")
    if lot.get("foundation") == "retained_aprons/1":
        _require(terrain is not None and not lot["fixture"], f"{name} missing surveyed apron support")
        from .wharf_site import verify_support
        verify_support(lot, rows, terrain)
    else:
        _require(not lot.get("aprons") and not lot.get("foundation"), f"{name} unsupported foundation")
        for p in corners + lot.get("samples", []):
            x, y, z = _numbers(p, 3, name)
            _require(_inside(poly, (x, z)) and -EPS <= floor-y <= 0.18+EPS,
                     f"{name} unsupported grade at {p}, revise foundation or approach")
        if terrain is not None:
            from shapely import Polygon, segmentize
            from .sites import _sample
            grade = _sample(terrain, list(segmentize(Polygon(poly).exterior, 1).coords)
                            + list(segmentize(Polygon(footprint).exterior, 1).coords))
            _require(all(-EPS <= floor-y <= .18+EPS for y in grade), f"{name} flat lot does not fit terrain")

    for road, (radius, segments) in corridors.items():
        for a, b, _, _ in segments:
            if any(min(c[i] for c in poly) >= max(a[i], b[i])+radius-EPS or
                   max(c[i] for c in poly) <= min(a[i], b[i])-radius+EPS for i in (0, 1)):
                continue
            _require(not _inside(poly, a) and all(_gap(a, b, c, d) >= radius-EPS for c, d in _edges(poly)),
                     f"{name} encroaches on {road}")

    lot["contacts"] = {}
    for key, index in (("frontage", 0), ("service", 2)):
        road = lot.get(key)
        _require(road in rows, f"{name} unknown {key} {road}")
        lot["contacts"][key] = _access(lot, index, rows[road], corridors[road], terrain)
    return poly


def validate_block(roads: dict, lots: list[dict], *, buildings: dict | None = None,
                   boundary=None, terrain=None) -> dict:
    """Return parcel records keyed by ID. Real surveys need a compiled Richmond boundary."""
    corridors = _corridors(roads)
    rows = {row["id"]: row for row in roads["roads"]}
    if boundary is not None:
        boundary.check_survey(roads)
    else:
        _require(roads.get("fixture") is True, "real surveys require a boundary from the PUAS boundary tool")
    cs = roads["coordinate_system"]
    bounds = _numbers(cs.get("local_bounds"), 4, "map bounds")
    reserved = {}
    if buildings is not None:
        _require(buildings.get("schema") == roads["schema"] and buildings.get("coordinate_system") == cs,
                 "retained structures use a different survey")
        records = _by_id(buildings.get("buildings"), "building")
        for uid, record in records.items():
            points = record.get("footprint", [])
            if points and points[0] == points[-1]:
                points = points[:-1]
            reserved[uid] = _ring(points, uid)

    results, outlines, shared = {}, {}, {}
    replacements = set()
    for uid, row in sorted(_by_id(lots, "lot").items()):
        fixture = bool(roads.get("fixture") or row.get("fixture") or (boundary and boundary.fixture))
        lot = dict(row, fixture=fixture, neighbors=[])
        prior_boundary = lot.pop("boundary_id", None)
        if not fixture:
            _require(prior_boundary in (None, boundary.id), f"{uid} belongs to a different boundary")
            _require(buildings is not None and terrain is not None
                     and terrain.grid.to_dict() == boundary.record["grid"]
                     and terrain.vscale == cs["vertical_scale"] and terrain.y_offset == cs["y_offset_elevation_m"],
                     f"{uid} needs retained buildings and terrain from this survey")
        poly = _check_lot(lot, bounds, corridors, rows, terrain)
        if boundary is not None:
            boundary.check_polygon(poly, f"{uid} lot")
            boundary.check_polygon(lot["footprint"], f"{uid} footprint")
            if "terrain" in lot:
                from .wharf_site import check_patch
                check_patch(lot, boundary)
            if not fixture:
                lot["boundary_id"] = boundary.id
        replace = lot.get("replacement", {})
        if replace:
            from shapely import Polygon
            key = replace["id"]
            _require(not fixture and key in reserved and key not in replacements and replace["reason"].strip()
                     and not records[key].get("clipped_at_edge")
                     and Polygon(reserved[key], records[key].get("holes")).covers(Polygon(lot["footprint"])),
                     f"{uid} invalid or repeated replacement {key}")
            boundary.check_polygon(reserved[key], f"{uid} replacement source")
            replacements.add(key)
        for key, points in reserved.items():
            if key == replace.get("id"):
                continue
            _require(not _overlap(poly, points), f"{uid} conflicts with retained {key}")
        results[uid], outlines[uid], shared[uid] = lot, poly, {}

    for a, b in combinations(results, 2):
        pa, pb = outlines[a], outlines[b]
        _require(not _overlap(pa, pb), f"overlapping lots {a}, {b}")
        for i, first in enumerate(_edges(pa)):
            for j, second in enumerate(_edges(pb)):
                if _shared(*first, *second) <= EPS:
                    continue
                results[a]["neighbors"].append(b)
                results[b]["neighbors"].append(a)
                fa, fb = results[a]["footprint"], results[b]["footprint"]
                if min(_gap(*u, *v) for u in _edges(fa) for v in _edges(fb)) >= 0.84-EPS:
                    continue
                _require(i in (1, 3) and j in (1, 3) and
                         any(_shared(*u, *v) >= 0.84 for u in _edges(fa) for v in _edges(fb)),
                         f"{a}, {b} leave a blocked gap or invalid party wall")
                shared[a][SIDES[i]] = b
                shared[b][SIDES[j]] = a
    for uid, lot in results.items():
        _require(shared[uid] == lot.get("party", {}), f"{uid} party walls do not match {shared[uid]}")
    return results


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Test lots only. For surveyed parcels use python -m tools.architecture.puas.boundary.")
    parser.add_argument("roads", type=Path, help="GeoWorld geometry/roads.json")
    parser.add_argument("lots", type=Path, help="parcel array in the same local coordinates")
    parser.add_argument("--buildings", type=Path, help="GeoWorld retained geometry/buildings.json")
    args = parser.parse_args()
    retained = args.buildings or args.roads.with_name("buildings.json")
    with args.roads.open() as source, args.lots.open() as plan:
        result = validate_block(json.load(source), json.load(plan),
                                buildings=json.loads(retained.read_text()) if args.buildings or retained.exists() else None)
    print(json.dumps(result, sort_keys=True, indent=2))
