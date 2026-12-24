"""Screen surveyed building outlines for planning. Never issues a lot or counts a game building."""

from __future__ import annotations

import json
from itertools import pairwise
from math import dist

import rasterio
from shapely import (
    LineString,
    Point,
    Polygon,
    STRtree,
    get_coordinates,
    get_parts,
    segmentize,
)

from tools.geo.geoworld.dem import Heightfield
from tools.geo.geoworld.grid import GridSpec

from .parcel import _by_id, _require


def _sample(terrain, coords):
    x, z = zip(*coords)
    return terrain.game_y(terrain.sample_elevation(x, z))


def _bearing(a, b):
    return [(p - q) / dist(a, b) for p, q in zip(a, b)]


def _move(p, direction, length):
    return [x + u * length for x, u in zip(p, direction)]


def _access(shape, axis, center, roads, lines, road_tree, obstacles, building_tree, key, terrain, aoi):
    """Cast from the middle of a side of the oriented envelope through the outer wall.

    Use the nearest corridor in either direction, including roads that cannot
    serve the lot. A highway, bridge, or railway is an obstacle, never an access.
    """
    ray = LineString([center, _move(center, axis, shape.length + 36)])
    hits = get_coordinates(shape.intersection(ray))
    if not len(hits):
        return None
    wall_distance = max(ray.project(Point(p)) for p in hits)
    start = list(ray.interpolate(wall_distance).coords[0])
    path = LineString([start, _move(start, axis, 30)])
    hits = []
    for i in road_tree.query(path, predicate="intersects"):
        road = roads[i]
        d = path.intersection(road_tree.geometries[i]).distance(Point(start))
        hits.append((d, road["id"], i))
    if not hits:
        return None
    distance, road_id, i = min(hits)
    r = roads[i]
    if (
        distance < 0.84
        or r["category"] != "road"
        or r["osm_highway_or_railway"] in {"motorway", "motorway_link", "primary_link", "trunk", "trunk_link"}
        or any(r["structure"].get(k) for k in ("layer", "bridge", "tunnel", "ford"))
    ):
        return None
    curb = _move(start, axis, distance)
    route = LineString([start, curb]).buffer(0.42, cap_style="flat")
    if not aoi.covers(route) or any(
        obstacles[j] != key for j in building_tree.query(route, predicate="intersects")
    ):
        return None
    # Ignore grazing corner hits. Require the road tangent to follow the facade within 20 degrees.
    line = lines[i]
    t = line.project(Point(curb))
    a = line.interpolate(max(t - 1, 0)).coords[0]
    b = line.interpolate(t + 1).coords[0]
    if dist(a, b) == 0 or abs(sum(u * v for u, v in zip(axis, _bearing(a, b)))) > 0.342:
        return None
    wall_y, curb_y = _sample(terrain, [start, curb])
    return {
        "road": road_id,
        "street": r["name"],
        "use": r["osm_highway_or_railway"],
        "wall_xyz": [round(start[0], 3), round(float(wall_y), 3), round(start[1], 3)],
        "curb_xyz": [round(curb[0], 3), round(float(curb_y), 3), round(curb[1], 3)],
        "gap_m": round(distance, 3),
        "rise_m": round(float(wall_y - curb_y), 3),
    }


def _fits(shape, front, axis, terrain):
    # Envelope of the 9 x 14 m shop, excluding setbacks, overhangs and any site work.
    tangent = -axis[1], axis[0]
    street = front["wall_xyz"][::2]
    for inset in (0.1, 0.5, 1, 2):
        corners = [
            _move(_move(street, tangent, dx), axis, -inset - dz)
            for dx, dz in ((-4.5, 0), (4.5, 0), (4.5, 14), (-4.5, 14))
        ]
        envelope = Polygon(corners)
        if shape.covers(envelope):
            y = _sample(terrain, list(segmentize(envelope.exterior, 1).coords))
            return {"envelope_xz": corners, "envelope_relief_m": round(float(y.max() - y.min()), 3)}
    return {}


def _interior_lines(aoi, records, lines):
    """Context for the survey sheet. These clips must never replace the original data for fitting."""
    for r, line in zip(records, lines):
        parts = [
            list(g.coords)
            for g in get_parts(aoi.intersection(line))
            if g.geom_type == "LineString" and g.length > 0
        ]
        if parts:
            yield {
                "road": r["id"],
                "name": r["name"],
                "kind": r["osm_highway_or_railway"],
                "xz": parts,
                "width_m": r["width"]["game_m"],
                "width_source": r["width"]["source"],
                "layer": r["structure"]["layer"],
            }


def load_terrain(package, manifest):
    grid = GridSpec.from_dict(manifest["grid"])
    cs = manifest["coordinate_system"]
    with rasterio.open(package / "terrain/elevation.tif") as dem:
        _require(
            dem.crs == grid.crs
            and dem.transform.almost_equals(grid.affine_proj)
            and (dem.width, dem.height) == (grid.px_w, grid.px_h),
            "terrain is misaligned",
        )
        _require(dem.dataset_mask().all(), "unresolved missing heights in survey")
        return Heightfield(grid, dem.read(1), cs["y_offset_elevation_m"], cs["vertical_scale"])


def screen_sites(package, roads, manifest, boundary):
    """Keep only intact outlines inside the AOI. Consider all neighbors for obstruction."""
    boundary.check_survey(roads)
    source = json.loads((package / "geometry/buildings.json").read_text(encoding="utf-8"))
    _require(
        source["schema"] == roads["schema"] and source["coordinate_system"] == roads["coordinate_system"],
        "building outlines and roads use different surveys",
    )
    buildings = _by_id(source["buildings"], "building")
    _require(len(buildings) == manifest["layers"]["counts"]["buildings"], "incomplete building import")
    terrain = load_terrain(package, manifest)
    keys = sorted(buildings)
    shapes = [Polygon(buildings[k]["footprint"], buildings[k]["holes"]) for k in keys]
    _require(all(s.is_valid for s in shapes), "invalid imported footprint")
    building_tree = STRtree(shapes)
    records = sorted(roads["roads"], key=lambda r: r["id"])
    road_ids = [r["id"] for r in records]
    lines = [LineString([(x, z) for x, y, z in r["points_original"]]) for r in records]
    road_tree = STRtree([line.buffer(r["width"]["game_m"] / 2) for line, r in zip(lines, records)])
    sites = []
    crossing = []
    for key, shape in zip(keys, shapes):
        if not boundary.polygon.covers(shape):
            if boundary.polygon.intersects(shape):
                crossing.append(key)
            continue
        r = buildings[key]
        y = _sample(terrain, list(segmentize(shape.exterior, 1).coords))
        site = {
            "osm_id": key,
            "use": r["class"],
            "footprint_xz": r["footprint"],
            "holes": r["holes"],
            "area_m2": round(shape.area, 2),
            "perimeter_y_m": [round(float(y.min()), 3), round(float(y.max()), 3)],
            "relief_m": round(float(y.max() - y.min()), 3),
            "conflicts": [],
            "exclude": [],
        }
        sites.append(site)
        for tree, names in ((building_tree, keys), (road_tree, road_ids)):
            for i in tree.query(shape, predicate="intersects"):
                if names[i] != key and shape.intersection(tree.geometries[i]).area > 0.001:
                    site["conflicts"].append(names[i])
        site["conflicts"].sort()
        if site["conflicts"]:
            site["exclude"].append("overlap")
        if shape.area < 100 or min(r["size_local_m"]) < 4:
            site["exclude"].append("size")
        if r["clipped_at_edge"] or r["class"] in {"garage", "shed", "guardhouse", "construction"}:
            site["exclude"].append("type_or_clip")
        if site["exclude"]:
            continue
        rect = shape.minimum_rotated_rectangle
        center = rect.centroid.coords[0]
        context = (center, records, lines, road_tree, keys, building_tree, key, terrain, boundary.polygon)
        choices = []
        for a, b in pairwise(rect.exterior.coords):
            axis = _bearing([(a[0] + b[0]) / 2, (a[1] + b[1]) / 2], center)
            front = _access(shape, axis, *context)
            if not front or front["use"] == "service" or not front["street"]:
                continue
            rear = _access(shape, [-u for u in axis], *context)
            fit = _fits(shape, front, axis, terrain)
            choices.append(dict(front=front, rear=rear, **fit))
        if choices:
            site.update(
                min(
                    choices,
                    key=lambda c: ("envelope_xz" not in c, not c["rear"], c["front"]["gap_m"], c["front"]["road"]),
                )
            )
    summary = {
        "whole": len(sites),
        "crossings": len(crossing),
        "screened": sum(not s["exclude"] for s in sites),
        "fronts": sum("front" in s for s in sites),
        "opposite": sum(bool(s.get("rear")) for s in sites),
        "opposite_with_envelope": sum("envelope_xz" in s and bool(s["rear"]) for s in sites),
    }
    return {
        "schema": "puas-richmond-planning/1",
        "boundary_id": boundary.id,
        "licensing": manifest["licensing"],
        "usage": "Survey only. Parcel design, authority and game placement remain open.",
        "summary": summary,
        "crossing_ids_excluded": crossing,
        "sites": sites,
        "context_roads": list(_interior_lines(boundary.polygon, records, lines)),
    }
