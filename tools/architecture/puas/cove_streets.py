"""Offline street sections, frontage grading and joined pavement for Woodlands.

All dimensions are metres. Partition the surface once, then share the vertices
between the material groups, streaming tiles, the collider and the Recast bake.
Requires Shapely >= 2.1, SciPy and NumPy.
"""

import math
from collections import defaultdict

import numpy as np
import shapely as sh
from scipy.interpolate import RBFInterpolator
from shapely.geometry import LineString, Point, box

from .cove_redevelopment import REGIONAL_PATHS


def terrain(dem, points):
    x, z = ((np.asarray(points) + [4500, 7000]) / 4).T
    i, j = x.astype(int), z.astype(int)
    u, v = x - i, z - j
    a, b, c, d = dem[j, i], dem[j, i + 1], dem[j + 1, i], dem[j + 1, i + 1]
    return np.where(u + v <= 1, a + (b - a) * u + (c - a) * v, d + (c - d) * (1 - u) + (b - d) * (1 - v))


def landings(plan):
    for a in plan["aprons"]:
        o = next(o for o in plan["openings"] if o["id"] == a["portal"])
        dx, dz = {"front": (0, 1), "rear": (0, -1), "west": (-1, 0), "east": (1, 0)}[o["wall"]]
        u, _, v = o["at"]
        yield a, u + dx * a["length"], v + dz * a["length"], dx, dz


def controls(rows, plans, dem, world, apron, limit):
    # A soft control inside each wall prevents uphill ground breaking
    # through a room. Hold steps and column feet much more tightly.
    samples = []
    for r in rows:
        p = plans[r["id"]]
        x, y, z = r["destination"]

        def anchor(u, v, h, weight, x=x, y=y, z=z, yaw=r["turn"]):
            a, b = world(x, z, yaw, u, v)
            samples.append([a, b, y + h, weight])

        for a, u, v, dx, dz in landings(p):
            for lateral in (-0.35, 0, 0.35):
                anchor(u + lateral * dz, v + lateral * dx, -a["drop"] - 0.012, 0.08)
        for f in p.get("streetscape", []):
            u, h, v = f["at"]
            if f["kind"] in ("weeds", "grass"):
                continue
            anchor(u, v, h, 0.42 if "maple" in f["kind"] else 0.09)
        for u in [-0.42 * p["width"], 0.42 * p["width"]]:
            for v in [-0.5, -p["depth"] + 0.4]:
                original = terrain(dem, [world(x, z, r["turn"], u, v)])[0]
                anchor(u, v, np.clip(original - y, -0.77, -0.29), 12.0)
    # Regularise the surface toward the unaltered survey between parcels.
    for x in range(-2630, -2090, 14):
        for z in range(-120, 442, 14):
            samples.append([x, z, dem[(z + 7000) // 4, (x + 4500) // 4], 95.0])
    # Continue the sparse ground controls along the new developed strips,
    # rather than grading the entire larger district envelope.
    x0,z0,x1,z1 = limit
    candidates = np.array([(x,z) for x in range(x0,x1,14)
                           for z in range(z0,z1,14)
                           if not (-2630 <= x < -2090 and -120 <= z < 442)])
    close = distances(apron,candidates) < 28
    for (x,z),y in zip(candidates[close],terrain(dem,candidates[close])):
        samples.append([x,z,y,95.0])
    s = np.array(samples)
    return RBFInterpolator(s[:, :2], s[:, 2], smoothing=s[:, 3], kernel="thin_plate_spline")


def smooth(t):
    t = np.clip(t, 0, 1)
    return (3 - 2 * t) * t * t


def distances(geom, points):
    # Use the nearest boundary segment instead of walking every parcel
    # for each vertex. Points inside the polygon have zero area distance.
    edges = []
    for ring in sh.get_parts(geom.boundary if geom.geom_type.endswith("Polygon") else geom):
        pts = sh.get_coordinates(ring)
        edges.extend(sh.linestrings(np.stack((pts[:-1],pts[1:]),axis=1)))
    tree = sh.STRtree(edges)
    samples = sh.points(points)
    d = sh.distance(tree.geometries[tree.nearest(samples)],samples)
    if geom.geom_type.endswith("Polygon"):
        sh.prepare(geom)
        d[sh.intersects(geom,samples)] = 0
    return d


def deck(rows, plans, plots, paths, lots, dem, world, links, regional, sites, blocks, limit):
    # The carriageways join before offsetting the curb. Protect both
    # existing regional ribbons and keep their centreline and grades.
    streets = {k: p.buffer(w / 2, cap_style="flat") for k, (w, p) in paths.items() if k not in REGIONAL_PATHS}
    road = sh.union_all(list(streets.values())).buffer(2.6).buffer(-2.6).simplify(0.035)
    protected = sh.union_all([regional[i][1].buffer(regional[i][0] + 0.1) for i in (4, 8, 17, 25, 34, 40, 41)])
    shell = sh.union_all([*plots.values(),*blocks.values()])
    pads = sh.union_all(list(lots.values()))
    foot = sh.union_all([p.buffer(2.2, join_style="mitre") for p in plots.values()])
    # Leave a flat landing beyond each ramp before the yard blends into
    # the slope. The rear dispatch door at 1809 opens onto the hillside.
    for r in rows:
        x, _, z = r["destination"]
        for _, u, v, _, _ in landings(plans[r["id"]]):
            pad = Point(world(x, z, r["turn"], u, v)).buffer(2.25)
            if not foot.contains(pad):
                foot = foot.union(pad)
    # Walks follow developed frontages. The end of the mill run and the
    # creek approach get a gravel verge, without a kerb in the meadow.
    walks = sh.union_all(
        [streets[k].buffer(2.2) for k in ("Market", "East Main", "Court", "Hotel", "Cary", "Franklin", "Exchange")]
    )
    walks = walks.intersection(pads.buffer(15)).union(pads.buffer(0.85, join_style="mitre"))
    walks = walks.union(box(-2419, 92, -2339, 105)).union(box(-2346, 50, -2339, 190))
    surfaces = {k:sh.union_all(v) for k,v in sites["paving"].items()}
    # The continuous front walk on Cary turns into Road 34. Hold it
    # through side-street entrances even where there is no shop apron.
    spine = streets["Cary"].buffer(2.36).intersection(box(-2408,180,-2140,211))
    walks = sh.union_all([walks,spine,surfaces["concrete"]])
    # Gravel aprons for the two large eastern commercial yards. Their
    # driveways meet the service lane, clear of the historic delivery run.
    yards = sh.union_all([box(-2191, 115, -2149, 180), box(-2190, 202, -2150, 237)])
    vehicle = sh.union_all(sites["cuts"])
    apron = sh.union_all([foot, walks, road.buffer(1.25), yards, *surfaces.values()])
    apron = apron.union(surfaces["concrete"].buffer(.46)).union(vehicle.buffer(.38))
    apron = apron.buffer(1.2).buffer(-1.2).difference(protected).simplify(0.045)
    apron = apron.difference(box(-2172, 248, -2115, 333))
    curb = road.buffer(0.27).difference(road).intersection(walks).difference(vehicle)
    access = sh.union_all([LineString(line).buffer(2.65) for line in links.values()])
    brick = box(-2415, 90, -2280, 200).union(box(-2409, 196, -2268, 253)).union(spine.buffer(1.1))
    cross = []
    paint = []
    for (x, z), direction in [
        ((-2334, 98.7), "both"),
        ((-2334, 196), "both"),
        ((-2334, 304), "east"),
        ((-2408, 196), "east"),
        ((-2271, 196), "east"),
        ((-2213, 196), "east"),
    ]:
        for j in range(-5, 6):
            if direction == "both":
                for side in [-1, 1]:
                    cross.append(
                        box(x + j * 0.78 - 0.18, z + side * 8 - 1.28, x + j * 0.78 + 0.18, z + side * 8 + 1.28)
                    )
            for side in [1, -1] if direction == "both" else [1]:
                cross.append(
                    box(x + side * 8 - 1.28, z + j * 0.65 - 0.17, x + side * 8 + 1.28, z + j * 0.65 + 0.17)
                )
    cuts = sh.union_all([access,vehicle,sh.union_all(cross).buffer(1.7),protected.buffer(2.5)])
    # Local lanes and minor bends are unstriped. Paint follows the
    # developed runs, stopping clear of junctions and open shoulders.
    for k in ("Market", "East Main", "Cary", "Hotel"):
        line = paths[k][1]
        other = sh.union_all([p for n, p in streets.items() if n != k]).buffer(6.5)
        for dist in np.arange(4, line.length - 4, 7.0):
            stripe = LineString([line.interpolate(dist), line.interpolate(dist + 2.6)])
            if k=="East Main" and not -10 < stripe.centroid.y < 364:
                continue
            if k=="Cary" and stripe.centroid.x < -2490:
                continue
            if stripe.disjoint(other):
                paint.append(stripe.buffer(0.063, cap_style="flat"))
    yellow, white = sh.union_all(paint), sh.union_all(cross)
    # No second layer under shop floors. Elevation interpolation retains a
    # short overlap under the masonry, including at oblique corner parcels.
    skin = apron.difference(shell.buffer(-0.18))
    layers = [
        ("white", white.intersection(road).union(surfaces["paint"])),
        ("yellow", yellow.intersection(road)),
        ("asphalt", road.difference(streets["Field Lane"]).union(surfaces["asphalt"].difference(walks))),
        ("granite", curb),
        ("brick", walks.intersection(brick)),
        ("concrete", walks),
        ("yard", foot.union(surfaces["yard"])),
        ("gravel", apron),
    ]
    deck_area = skin
    shapes = []
    for name, area in layers:
        patch = skin.intersection(area)
        skin = skin.difference(area)
        shapes.append((name, patch))
    # Node all edges in the same operation to prevent cracks wherever a
    # crossing, material seam, tile edge or grading break meets another edge.
    # Clipping a yard against a walk can yield a GeometryCollection
    # with polygons and isolated lines. Its boundary is undefined. Keep
    # each polygon's own rings or whole approach cells can disappear.
    lines = [p.boundary for _, patch in shapes for p in sh.get_parts(patch) if p.area > 0]
    lines.extend(apron.buffer(-margin).simplify(0.06).boundary for margin in (0.5, 1.22))
    x0,z0,x1,z1 = limit
    lines.extend(LineString([(x,z0),(x,z1)]) for x in range(x0,x1,3))
    lines.extend(LineString([(x0,z),(x1,z)]) for z in range(z0,z1,3))
    parts = sh.get_parts(sh.polygonize([sh.union_all(lines, grid_size=0.002)]))
    parts = parts[sh.area(parts) > 0.0001]
    centres = sh.point_on_surface(parts)
    triangles = []
    labels = []
    for name, p in shapes:
        sh.prepare(p)
        chosen = sh.covers(p, centres)
        tris = sh.get_parts(sh.constrained_delaunay_triangles(parts[chosen]))
        if not len(tris):
            continue
        xy = sh.get_coordinates(tris).reshape(-1, 4, 2)[:, :3, :]
        # Clockwise front faces in Godot's right-handed X,Y,Z space.
        triangles.append(xy[:, ::-1, :])
        labels.extend([name] * len(xy))
        parts, centres = parts[~chosen], centres[~chosen]
    # A sample can land exactly on a seam. Catch missing interior cells
    # in the finished surface, including those under a single approach.
    tris = np.concatenate(triangles)
    # Check the triangulation itself, allowing for the 2 mm snap grid.
    holes = deck_area.buffer(-.004).difference(sh.coverage_union_all(sh.polygons(tris)))
    assert holes.area < .05, ("uncovered pavement", holes.area, holes.bounds)
    points, indices = np.unique(tris.reshape(-1, 2), axis=0, return_inverse=True)
    indices = indices.reshape(-1, 3)
    heights = controls(rows, plans, dem, world, apron, limit)
    grid = np.array([(x,z) for x in range(math.floor(x0/4)*4,x1+4,4)
                     for z in range(math.floor(z0/4)*4,z1+4,4)])
    near = distances(apron,grid)
    keep = (near < 12) & (distances(protected,grid) > 1.5)
    keep &= ~sh.intersects_xy(box(-2174, 246, -2113, 336), grid[:, 0], grid[:, 1])
    keep &= (grid[:, 1] < 433) | (grid[:, 1] > 510)
    grid = grid[keep]
    original = terrain(dem, grid)
    level = heights(grid)
    inside = distances(apron.boundary,grid)
    depth = 0.16 + 0.13 * smooth(inside / 3)
    dst = np.round((original + (level - depth - original) * smooth((12 - near[keep]) / 9)) / 0.02) * 0.02
    # Rooms are level even when the hillside behind them rises. Reserve
    # all four corners of every intersecting DEM cell beneath the slab.
    samples = sh.points(grid)
    for r in rows:
        floor = r["destination"][1]
        poly = plots[r["id"]]
        under = sh.dwithin(samples, poly, 4.9)
        dst[under] = np.minimum(dst[under], np.floor((floor - 0.18) * 50) / 50)
    subgrade = dem.copy()
    subgrade[(grid[:, 1] + 7000) // 4, (grid[:, 0] + 4500) // 4] = dst
    ground = terrain(subgrade, points)
    border = distances(apron.boundary,points)
    dr = distances(road.boundary,points)
    outside = distances(road,points)
    rise = 0.09 * smooth(outside / 0.24) * smooth(distances(cuts,points) / 1.2)
    rise *= smooth((2.3 - distances(walks,points)) / 2.3)
    # Controls are measured at the walking surface, above the gutter.
    rise -= 0.09
    h = heights(points) + rise
    # Feather out through the verge below grade. Transitions at existing
    # road edges finish flush with the DEM instead of a double surface.
    rim = distances(protected,points)
    h = (
        ground
        + np.maximum(0.048, h - ground) * smooth(border / 1.18)
        - 0.032 * (1 - smooth(border / 0.45)) * smooth(rim)
    )
    vertices = np.column_stack((points[:, 0], h, points[:, 1], np.clip(1.0 - dr / 2, 0, 1)))
    tiles = defaultdict(lambda: defaultdict(list))
    for tri, name in zip(indices, labels):
        a, b, c = points[tri]
        cross = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(cross) < 0.00001:
            continue
        x, z = np.floor((a + b + c) / 288).astype(int)
        tiles[f"Tile_{x}_{z}"][name].extend((tri if cross > 0 else tri[::-1]).tolist())
    fixtures = []
    # Reuse the installed 8 pedestrian signals, 15 manholes and 52 inlets.
    for z in (98.7, 196):
        for sx in (-1, 1):
            for sz in (-1, 1):
                fixtures.append(
                    ["signal", -2334 + sx * 6.15, z + sz * (5.25 if z < 100 else 5.75), 0 if sz < 0 else math.pi]
                )
    for path, count, drains in [
        ("Market", 4, 14),
        ("East Main", 4, 12),
        ("Hotel", 2, 6),
        ("Cary", 2, 6),
        ("Franklin", 1, 4),
        ("Court", 1, 4),
        ("Pine", 1, 4),
        ("Mill", 0, 2),
    ]:
        w, line = paths[path]
        for i in range(count):
            fixtures.append(["cover", *line.interpolate((0.5 + i) / count, normalized=True).coords[0], 0])
        for i in range(drains // 2):
            d = line.length * (i + 0.5) / (drains // 2)
            a, b = line.interpolate(d - 0.5), line.interpolate(d + 0.5)
            angle = math.atan2(a.y - b.y, b.x - a.x)
            for side in (-1, 1):
                u, v = world(*line.interpolate(d).coords[0], math.degrees(angle), 0, side * (w / 2 - 0.31))
                fixtures.append(["drain", u, v, angle])
    assert len(fixtures) == 75
    print(
        "Streets",
        len(tiles),
        "tiles",
        len(indices),
        "faces",
        len(grid),
        "grades",
        "cut/fill",
        np.round([min(dst - original), max(dst - original)], 2),
        "area",
        round(apron.area),
    )
    # Reserve the paved strips and buildings only. Keep undergrowth and
    # the local tree stream in the irregular yards and vacant land.
    mask = []
    for z in range(z0,z1,2):
        runs = apron.intersection(LineString([(x0,z),(x1,z)]))
        for run in sh.get_parts(runs):
            if run.is_empty:
                continue
            a, _, b, _ = run.bounds
            mask.append([round(a, 2), z, round(b - a, 2)])
    return {
        "mask": mask,
        "vertices": vertices.round(5).tolist(),
        "tiles": tiles,
        "cuts": np.column_stack((grid[:, 0], dst, grid[:, 1])).round(3).tolist(),
        "fittings": fixtures,
    }
