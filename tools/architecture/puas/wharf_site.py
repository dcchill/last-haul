"""The 19th Street study. Fit a detached shop between two surveyed corridors.

Use the OSM footprint only for site alignment. Never move or carve either road,
the bare-earth surface or a neighboring structure to resolve a failed check.
"""

from __future__ import annotations

from itertools import pairwise
from math import atan2, cos, degrees, hypot, radians, sin

from shapely import LineString, Point, Polygon

from .parcel import _by_id, _require, validate_block
from .sites import _sample

OUTLINE = "way/426916243"
STREET = "way/6038398"
LANE = "way/749357732"
HALF = 6.5
FLOOR = 10.38
SETBACK = 10.0


def world(lot, x, z):
    """Godot Basis(Vector3.UP, yaw) applied to a point on the authored lot."""
    t = radians(lot["yaw"])
    return [lot["origin"][0] + cos(t) * x + sin(t) * z, lot["origin"][2] - sin(t) * x + cos(t) * z]


def _local(lot, p):
    t = radians(lot["yaw"])
    dx, dz = p[0] - lot["origin"][0], p[2] - lot["origin"][2]
    return [cos(t) * dx - sin(t) * dz, sin(t) * dx + cos(t) * dz]


def _road(lot, row, terrain, front):
    # Preserve each surveyed kink. In the rear, the service loop turns away at
    # vertex 6. End our cross sections before the bend rather than extrapolating.
    points = row["points_original"]
    points = points[:4][::-1] if front else points[6:8]
    line = LineString([_local(lot, p) for p in points])
    _require(
        all(abs(y - p[1]) < 0.002 for p, y in zip(points, _sample(terrain, [p[::2] for p in points]))),
        "original street stations differ from terrain",
    )
    half = row["width"]["game_m"] / 2
    edges = line.buffer(half, join_style="mitre", cap_style="flat").boundary
    xs = {x / 2 for x in range(-40 if front else -25, 41)}
    xs.update(x for x, _ in line.coords if -20 < x < 20 and front)
    sections = []
    for x in sorted(xs):
        cut = LineString([(x, -50), (x, 30)])
        sides = cut.intersection(edges)
        _require(sides.geom_type == "MultiPoint" and len(sides.geoms) == 2, "ambiguous road profile")
        near, far = sorted((p.y for p in sides.geoms), reverse=not front)
        zx = [near, cut.intersection(line).y, far]
        ys = _sample(terrain, [world(lot, x, z) for z in zx])
        section = {"x": x}
        for key, y, z in zip(("ground", "center", "far"), ys, zx):
            section[key] = [x, float(y) - lot["floor_y"], z]
        section["curb"] = [x, section["ground"][1] + lot["curb_rise_m"], near]
        sections.append(section)
    return sections


def _patch(lot, terrain):
    x0, z0 = -20, -50
    heights = []
    for z in range(z0, 31):
        row = _sample(terrain, [world(lot, x, z) for x in range(x0, 21)])
        heights.append([round(float(y) - lot["floor_y"], 5) for y in row])
    return {"x0": x0, "z0": z0, "step": 1, "heights": heights}


def _joins(lot):
    out = []
    for side, order in (("front", (0, -1)), ("rear", (-1, 0))):
        for i in order:
            x, y, z = lot["aprons"][side][i]["curb"]
            a, b = world(lot, x, z)
            out.append([a, lot["floor_y"] + y, b])
    return out


def verify_support(lot, rows, terrain):
    """Check the apron rises, ground cover and profile attachments on the real DEM."""
    _require(
        lot["floor_y"] == lot["origin"][1]
        and lot["curb_rise_m"] == 0.09
        and lot["corners"] == _joins(lot)
        and lot["terrain"] == _patch(lot, terrain),
        "mismatched grade, curb or terrain binding",
    )
    _require(
        lot["footprint"] == [world(lot, x, z) for x, z in ((-4.5, 0), (4.5, 0), (4.5, -14), (-4.5, -14))],
        "footprint does not match the wharf frame",
    )
    # Sample between the mesh stations too. The raised tread and its retained
    # stone base must fully cover the existing ground without grading the DEM.
    deck = lot["floor_y"] - 0.03
    positions = [world(lot, x / 4, z / 4) for z in range(-76, 16) for x in range(-26, 27)]
    levels = [deck] * len(positions)
    pitches = {}
    for side, key, z0 in (("front", "frontage", 3.8), ("rear", "service", -19.0)):
        stations = _road(lot, rows[lot[key]], terrain, side == "front")
        apron = [s for s in stations if abs(s["x"]) <= HALF]
        _require(
            lot["aprons"][side] == apron and lot["extended_road"][side] == stations,
            f"{side} does not match surveyed road or curb",
        )
        slopes = [(deck - lot["floor_y"] - s["curb"][1]) / abs(s["curb"][2] - z0) for s in apron]
        _require(min(slopes) > 0 and max(slopes) <= 0.1, f"{side} apron reverses drainage or is too steep")
        pitches[side] = [round(min(slopes), 5), round(max(slopes), 5)]
        for left, right in pairwise(apron):
            for t in (0, 0.5, 1):
                x, y, z = (a + t * (b - a) for a, b in zip(left["curb"], right["curb"]))
                for j in range(81):
                    positions.append(world(lot, x, z0 + (z - z0) * j / 80))
                    levels.append(deck + (y + 0.03) * j / 80)
    depths = levels - _sample(terrain, positions)
    _require(min(depths) > 0 and max(depths) < 0.8, "retained apron burial or unsupported slab")
    lot["support"] = {
        "samples": len(depths),
        "slope": pitches,
        "fill_m": [round(float(min(depths)), 4), round(float(max(depths)), 4)],
    }


def check_patch(lot, boundary):
    patch = [world(lot, x, z) for x, z in ((-20, -50), (20, -50), (20, 30), (-20, 30))]
    boundary.check_polygon(patch, "wharf terrain")
    lot["patch_margin_m"] = round(Polygon(patch).distance(boundary.polygon.boundary), 3)


def wharf(roads, buildings, boundary, terrain):
    rows = _by_id(roads["roads"], "road")
    existing = _by_id(buildings["buildings"], "building")
    outline = existing[OUTLINE]["footprint"]
    wall = Point([(a + b) / 2 for a, b in zip(outline[0], outline[-2])])
    street = rows[STREET]
    a, b = [p[::2] for p in street["points_original"][1:3]]
    line = LineString([a, b])
    axis = line.interpolate(line.project(wall))
    dx, dz = a[0] - b[0], a[1] - b[1]
    offset = (SETBACK + street["width"]["game_m"] / 2) / hypot(dx, dz)
    lot = {
        "id": "s19_wharf",
        "schema": "puas-richmond-lot/1",
        "foundation": "retained_aprons/1",
        "origin": [axis.x + dz * offset, FLOOR, axis.y - dx * offset],
        "yaw": degrees(atan2(-dz, dx)),
        "frontage": STREET,
        "service": LANE,
        "floor_y": FLOOR,
        "curb_rise_m": 0.09,
        "replacement": {"id": OUTLINE, "reason": "Original iron shop and service court within one surveyed site"},
        "licensing": boundary.record["licensing"],
        "setbacks": [SETBACK, 2, 19.5, 2],
    }
    lot["footprint"] = [world(lot, x, z) for x, z in ((-4.5, 0), (4.5, 0), (4.5, -14), (-4.5, -14))]
    lot["terrain"] = _patch(lot, terrain)
    lot["extended_road"] = {
        "front": _road(lot, street, terrain, True),
        "rear": _road(lot, rows[LANE], terrain, False),
    }
    lot["aprons"] = {
        key: [s for s in stations if abs(s["x"]) <= HALF] for key, stations in lot["extended_road"].items()
    }
    lot["corners"] = _joins(lot)
    check_patch(lot, boundary)
    return validate_block(roads, [lot], buildings=buildings, boundary=boundary, terrain=terrain)[lot["id"]]
