"""Compare authored Richmond assemblies with each other, the imported survey and baked ground."""
import argparse

from itertools import combinations, product
import json
import math
import struct

import numpy as np
import shapely as sh

from .city_plan import OUT
from .plan import digest
from .streets import Ground, PACKAGE
from .streets_audit import DATA, RECEIPT, ROOT, Surface, file_hash, packet, read, require

DEST = DATA / "lots.json"
FACES = {"front": (0, 1), "rear": (0, -1), "east": (1, 0), "west": (-1, 0)}
SIGNS = np.array(list(product((-1., 1.), repeat=3)))
TOL = .002


def rotation(yaw):
    a = math.radians(yaw)
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]])


def triangles(path):
    """Read exactly the static, untransformed, indexed glTF subset used by the city compiler."""
    buf = path.read_bytes()
    magic, ver, length, text, tag = struct.unpack_from("<4sIII4s", buf)
    require((magic, ver, length, tag) == (b"glTF", 2, len(buf), b"JSON"), "Unexpected GLB header")
    d = json.loads(buf[20:20+text])
    start = 28+text
    require(struct.unpack_from("<I4s", buf, start-8) == (length-start, b"BIN\0"), "Missing geometry buffer")

    def get(i, components):
        a = d["accessors"][i]
        v = d["bufferViews"][a["bufferView"]]
        require(v["buffer"] == 0 and "byteStride" not in v and "sparse" not in a and
                a["type"] == ("VEC3" if components == 3 else "SCALAR"), "Unsupported GLB accessor")
        dtype = {5126: "<f4"} if components == 3 else {5125: "<u4", 5123: "<u2", 5121: "<u1"}
        return np.frombuffer(buf, dtype[a["componentType"]], a["count"] * components,
                             start+v.get("byteOffset", 0)+a.get("byteOffset", 0)).reshape(-1, components)

    scene = d["scenes"][d["scene"]]
    require(len(scene["nodes"]) == len(d["nodes"]) and "animations" not in d, "Nonstatic assembly")
    for index in scene["nodes"]:
        node = d["nodes"][index]
        require(set(node) == {"name", "mesh"}, "Unexpected GLB transform, child or modifier")
        parts = []
        for primitive in d["meshes"][node["mesh"]]["primitives"]:
            require(primitive.get("mode", 4) == 4, "Nontriangular GLB")
            p = get(primitive["attributes"]["POSITION"], 3)
            idx = get(primitive["indices"], 1).reshape(-1, 3)
            require(np.isfinite(p).all() and len(idx), "Empty or invalid GLB geometry")
            parts.append(p[idx])
        yield node["name"], np.vstack(parts)


def hull(points):
    return sh.convex_hull(sh.multipoints(points.reshape(-1, 2)))


def shapes(points):
    """Handle vertical faces and plate edges, whose XZ projections are lines."""
    return sh.convex_hull(sh.multipoints(points))


def n(value):
    return round(float(value), 5)


def span(values):
    return [n(np.min(values)), n(np.max(values))]


class Lot:
    def __init__(self, path, sites):
        p = self.p = read(path)
        self.name, self.key = p["id"], p["parcel_id"]
        self.origin, self.axes = np.array(p["origin"]), rotation(p["yaw"])
        self.floor = self.origin[1]
        self.foot = sh.Polygon(p["site"]["footprint"])
        self.lot = self.foot.union(sh.Polygon(p["yard"]["ring"])) if p.get("yard") else self.foot
        site = sites[self.key]
        require(path.stem == self.name and p["schema"] == "puas/2" and p["fixture"] is False and
                p["site"]["fixture"] is False and p["site"]["id"] == self.key and
                p["site"]["boundary_id"] == read(RECEIPT)["boundary"] and
                p["survey_sha256"] == digest(site) and not site["exclude"] and not site["conflicts"] and
                self.lot.is_valid and self.foot.area > 0, f"Invalid site or survey for {self.name}")
        spec, glb = path.with_suffix(".assembly.json"), path.with_suffix(".glb")
        a = read(spec)
        self.files = {str(f.relative_to(ROOT)): file_hash(f) for f in (path, spec, glb)}
        require(file_hash(path) == a["manifest_sha256"] and file_hash(glb) == a["geometry_sha256"],
                f"Rebuild stale assembly {self.name}")
        self.groups = {key: pts @ self.axes + self.origin for key, pts in triangles(glb)}
        require(sorted(self.groups) == a["groups"], "Incomplete GLB assembly")
        self.envelopes = {k: hull(v[:, :, [0, 2]]) for k, v in self.groups.items()}
        self.solids = a["solids"]
        self.centers = np.array([s[1] for s in self.solids]) @ self.axes + self.origin
        self.halves = np.array([s[2] for s in self.solids]) * .5
        self.basis = np.array([s[3] for s in self.solids]) @ self.axes
        require((self.halves > 0).all() and np.allclose(self.basis @ self.basis.swapaxes(1, 2),
                np.eye(3), atol=1e-5), "Invalid collision dimensions or axes")
        self.boxes = (SIGNS * self.halves[:, None]) @ self.basis + self.centers[:, None]
        self.bodies = shapes(self.boxes[:, :, [0, 2]])
        self.vehicles = set()
        for item in p.get("streetscape", []):
            if item["kind"] in {"car_rust", "delivery_van"}:
                where = np.array(item["at"]) @ self.axes + self.origin
                self.vehicles.update(np.flatnonzero((np.linalg.norm((self.centers-where)[:, [0, 2]], axis=1) < .3)
                                                     & (self.halves.max(axis=1) > 1.0)))
        self.occupied = sh.union_all([*self.envelopes.values(), *self.bodies]).convex_hull

    def overlaps(self, obstacle, roads=False):
        """Narrow the projected hit to actual exported faces and Godot collision volumes."""
        groups = {}
        if not self.occupied.intersects(obstacle):
            return groups
        sh.prepare(obstacle)
        for name, envelope in self.envelopes.items():
            if envelope.intersects(obstacle):
                pts = self.groups[name]
                projection = shapes(pts[:, :, [0, 2]])
                hit = sh.intersects(obstacle, projection)
                if hit.any():
                    groups[name] = span(pts[hit, :, 1])
        indices = np.flatnonzero(sh.intersects(obstacle, self.bodies))
        for i in indices:
            if not roads or i not in self.vehicles:
                groups[f"solid/{i}"] = span(self.boxes[i, :, 1])
        return groups


def conflicts(a, b):
    """Check actual projected triangles against their neighbors, including eaves above the walls."""
    warnings, clearance = [], []
    if not a.occupied.intersects(b.occupied):
        return warnings, clearance
    for left, lshape in a.envelopes.items():
        for right, rshape in b.envelopes.items():
            if not lshape.intersects(rshape):
                continue
            p, q = a.groups[left], b.groups[right]
            # Keep only faces that could meet the other group's bounds.
            common = lshape.intersection(rshape)
            lo, hi = np.asarray(common.bounds).reshape(2, 2)

            def select(pts):
                flat = pts[:, :, [0, 2]]
                return pts[np.all((flat.min(axis=1) <= hi+1e-6) & (flat.max(axis=1) >= lo-1e-6), axis=1)]

            p, q = select(p), select(q)
            if not len(p) or not len(q):
                continue
            i, j = sh.STRtree(shapes(q[:, :, [0, 2]])).query(shapes(p[:, :, [0, 2]]), predicate="intersects")
            if len(i):
                # Vertical ranges conservatively enclose the common portion of both triangles.
                y, z = p[i, :, 1], q[j, :, 1]
                gap = np.maximum(y.min(axis=1)-z.max(axis=1), z.min(axis=1)-y.max(axis=1))
                row = dict(a=left, b=right, minimum_vertical_separation_m=n(gap.min()))
                (warnings if gap.min() < TOL else clearance).append(row)
    i, j = sh.STRtree(b.bodies).query(a.bodies, predicate="intersects")
    for k, m in zip(i, j):
        if solid_hit(a.boxes[k], b.boxes[m], a.basis[k], b.basis[m]):
            warnings.append(dict(a=f"solid/{k}", b=f"solid/{m}"))
    return warnings, clearance


def solid_hit(a, b, frame_a, frame_b):
    """Separating axes for two arbitrarily oriented Godot BoxShape3Ds."""
    cross = np.cross(frame_a[:, None], frame_b[None, :]).reshape(-1, 3)
    axes = np.vstack([frame_a, frame_b, cross])
    axes = axes[np.linalg.norm(axes, axis=1) > 1e-6]
    axes /= np.linalg.norm(axes, axis=1)[:, None]
    x, y = a @ axes.T, b @ axes.T
    return bool(np.all((x.min(axis=0) < y.max(axis=0)-TOL) & (x.max(axis=0) > y.min(axis=0)+TOL)))


def slab_check(surface, lot, i):
    """Compare the collision slab with each underlying ground triangle. Include all cut vertices."""
    top = lot.boxes[i, [2, 3, 6, 7]]
    shape = hull(top[:, [0, 2]])
    xz, y, _ = surface.clip(shape)
    up = lot.basis[i, 1]
    signed = top[0, 1] - np.sum((xz-top[0, [0, 2]])*up[[0, 2]], axis=1)/up[1] - y
    return dict(solid=int(i), above_surface_m=span(signed),
                minimum_embedment_m=n(2*lot.halves[i, 1]/up[1]-signed.max()))


def approach(lot, door, env):
    """Audit straight street access in the same world frame used by Godot and the survey."""
    name = door["id"]
    issues = []
    result = dict(portal=name, issues=issues)
    surface, g, all_lots, retained, signals = env
    w = next(r for r in lot.p["walls"] if r["id"] == door["run"])
    out = np.array(FACES[door["wall"]]) @ lot.axes[np.ix_([0, 2], [0, 2])]
    right = np.array([out[1], -out[0]])
    center = np.array(door["at"]) @ lot.axes + lot.origin
    face = center[[0, 2]] + .5*w["thickness"]*out
    width = .84
    if door["width"] < width or door["height"] < 1.75:
        issues.append("undersize portal")
    apron = next((r for r in lot.p["aprons"] if r["portal"] == name), None)
    if apron is None:
        issues.append("needs separate check of the exterior landing")
        return result
    length, drop, extent = (apron[k] for k in ("length", "drop", "span"))
    landing = apron.get("landing", 0)
    run = length-landing
    start = face+landing*out
    require(0 <= landing < length and extent > 0 and drop >= 0, "Invalid exterior ramp")
    toe = face+length*out
    edge = sh.LineString([toe-extent*.5*right, toe+extent*.5*right])
    _, y, _ = surface.clip(edge)
    offset = center[1]-drop-y
    result.update(apron_grade=n(drop/run), toe_above_paving_m=span(offset))
    if offset.max() > .02 or drop/run > .55 or extent < width:
        issues.append("ramp slope, width or toe step")
    # Both top edges must match the plan in 3D. A written apron cannot substitute for an actual collider.
    expected = np.array([[p[0], level, p[1]] for pos, level in ((start, center[1]), (toe, center[1]-drop))
                         for p in (pos-right*extent/2, pos+right*extent/2)])
    tops = lot.boxes[:, [2, 3, 6, 7]]
    if landing:
        result["landing_m"] = landing
        walk = sh.LineString([face, start]).buffer(width/2, cap_style="flat")
        flat = sh.union_all(lot.bodies[np.max(np.abs(tops[:, :, 1]-center[1]),axis=1) < TOL])
        if not flat.buffer(TOL).covers(walk):
            issues.append("missing physical landing")
    discrepancy = np.linalg.norm(tops[:, :, None]-expected[None, None], axis=3).min(axis=1).max(axis=1)
    slab = discrepancy.argmin()
    if discrepancy[slab] > TOL:
        issues.append("no matching physical ramp")
    else:
        result["apron_solid"] = int(slab)

    ray = sh.LineString([face, face+out*30])
    hits = [(sh.Point(face).distance(ray.intersection(r.strip)), r.key, r)
            for r in g.at_grade if ray.intersects(r.strip)]
    if not hits:
        issues.append("no street within 30 m")
        return result
    distance, way, road = min(hits)
    result.update(way=way, street=road.record["name"], wall_to_street_m=n(distance))
    if road.motorway or road.record["category"] != "road" or road.kind in {"primary_link", "trunk_link", "trunk"} or any(
            road.record["structure"].get(k) for k in ("layer", "bridge", "tunnel", "ford")):
        issues.append("street unsuitable for access")
    if distance < length+.4:
        issues.append("no landing at curb")
        return result
    # Include the wall thickness and the landing. Stop inside the sidewalk at the curb.
    end = face+(distance-.26)*out
    path = sh.LineString([face-.45*out, end])
    sweep = path.buffer(width/2, cap_style="flat")
    if not g.aoi.covers(sweep):
        issues.append("approach outside survey")
        return result
    for key, other in retained.items():
        if other.intersects(sweep):
            issues.append("approach crosses "+key)
    if sweep.intersects(signals):
        issues.append("signal pole in approach")
    xz, ground_y, clips = surface.clip(sweep)
    gap = sweep.difference(sh.union_all(clips)).area
    result["missing_ground_m2"] = n(gap)
    if gap > .0001:
        issues.append("gap in footway")
    def walk_y(p):
        s = (p-face) @ out
        terrain, _ = surface.sample(p)
        return np.where(s > length, terrain, np.maximum(terrain, center[1]-drop*np.clip((s-landing)/run, 0, 1)))

    line = sh.get_coordinates(path.segmentize(.1))
    levels = walk_y(line)
    result["max_rise_per_station_m"] = n(np.abs(np.diff(levels)).max())
    if result["max_rise_per_station_m"] > .12 or ground_y.max() > center[1]+.12:
        issues.append("steep approach")
    # Vertical interval over the complete, clipped overlap with each candidate body.
    for other in all_lots:
        for i in np.flatnonzero(sh.intersects(other.bodies, sweep)):
            if other is lot and i == slab and discrepancy[i] <= TOL:
                continue
            overlap = other.bodies[i].intersection(sweep)
            high = other.boxes[i, :, 1].max()
            low = other.boxes[i, :, 1].min()
            pts, _, _ = surface.clip(overlap)
            floor = walk_y(pts)
            if high > floor.min()+.025 and low < floor.max()+1.75:
                issues.append(f"approach blocked by {other.name} solid/{i}")
    return result


def inspect(lot, env, originals):
    surface, g, all_lots, retained, signals = env
    own = originals[lot.key]
    issues, neighbors = [], []
    f = lot.foot
    xz, y, clips = surface.clip(f)
    holes = f.difference(sh.union_all(clips)).area
    above = lot.floor-y
    if holes > .0001:
        issues.append("missing floor support")
    if above.min() < 0:
        issues.append("paving penetrates ground floor")
    if not own.buffer(TOL).covers(lot.lot):
        issues.append("footprint or yard leaves source envelope")
    if not g.aoi.covers(lot.occupied) and lot.overlaps(lot.occupied.difference(g.aoi)):
        issues.append("exported geometry outside survey")
    if lot.overlaps(signals):
        issues.append("signal pole in exported geometry")
    roads = lot.overlaps(g.paved, roads=True)
    if roads or lot.lot.intersects(g.paved):
        issues.append("intrusion into street")
    spans = [s.key for s in g.streets if s.elevated and lot.overlaps(s.strip)]
    if spans:
        issues.append("bridge clearance review required")
    for key, poly in originals.items():
        if key == lot.key or not lot.occupied.intersects(poly):
            continue
        hit = lot.overlaps(poly.buffer(-TOL))
        if not hit:
            continue
        active = next((a for a in all_lots if a.key == key), None)
        party = key in lot.p.get("party", {}).values()
        conflict = lot.overlaps(active.lot.buffer(-TOL)) if active else hit
        neighbors.append(dict(osm_id=key, party=party, revised=bool(active), original_projection=hit,
                              unresolved_projection=conflict))
        if conflict:
            issues.append(f"intrusion into {key}")
    # Foundations and yard slabs, excluding steep stairs, railings and exterior ramps.
    support = []
    for i, (kind, at, size, _) in enumerate(lot.solids):
        if (kind == "concrete" and at[1] < 0 and min(size[0], size[2]) > 1.5 and size[1] > .35 and
                lot.lot.buffer(TOL).covers(lot.bodies[i].centroid)):
            s = slab_check(surface, lot, i)
            support.append(s)
            if s["minimum_embedment_m"] < -TOL or s["above_surface_m"][0] < -TOL:
                issues.append(f"unsupported or buried foundation {i}")
    if not support:
        issues.append("foundation not verified")
    access = [approach(lot, o, env) for o in lot.p["openings"] if o["kind"] in ("door", "passage") and
              o["a"] == "exterior" and o["state"] in ("open", "operable", "conditional")]
    if lot.p["access"] == "inaccessible" and access or lot.p["access"] != "inaccessible" and not access:
        issues.append("access designation mismatch")
    issues.extend(a["portal"]+": "+i for a in access for i in a["issues"])
    return dict(id=lot.name, parcel=lot.key, files=lot.files, faces=sum(len(v) for v in lot.groups.values()),
                solids=len(lot.solids), vehicle_solids=sorted(map(int, lot.vehicles)), terrain_y_m=span(y),
                floor_clearance_m=span(above), nearest_street_m=n(lot.lot.distance(g.paved)),
                escaped_footprint_m2=n(lot.lot.difference(own).area), uncovered_ground_m2=n(holes),
                closest_ground_xz=xz[above.argmin()].round(4).tolist(), support=support,
                road_conflicts=roads, elevated_review=spans, neighbors=neighbors,
                access=lot.p["access"], approaches=access, issues=issues)


def audit():
    g = Ground()
    surface = Surface()
    sites = {s["osm_id"]: s for s in read(DATA / "sites.json")["sites"]}
    originals = {s["osm_id"]: poly for s, poly in
                 zip(read(PACKAGE / "geometry/buildings.json")["buildings"], g.outlines, strict=True)}
    files = sorted(p for p in OUT.glob("*.json") if not p.name.endswith(".assembly.json"))
    lots = [Lot(p, sites) for p in files]
    keys = {lot.key for lot in lots}
    require(lots and len(keys) == len(lots), "Missing or duplicate placement")
    retained = {k: v for k, v in originals.items() if k not in keys}
    signals = sh.union_all([sh.Point(x, z).buffer(.16) for kind, x, _, z, *_ in
                            read(packet("streets_fittings.json")) if kind == "signal"])
    env = surface, g, lots, retained, signals
    entries = [inspect(lot, env, originals) for lot in lots]
    pairs = []
    for a, b in combinations(lots, 2):
        if a.occupied.distance(b.occupied) > 1:
            continue
        warnings, clearance = conflicts(a, b)
        if a.lot.intersection(b.lot).area > .0001:
            warnings.append("overlapping footprint or yard")
        pairs.append(dict(a=a.name, b=b.name, footprint_gap_m=n(a.lot.distance(b.lot)),
                          separate_vertical_layers=clearance, issues=warnings))
    return dict(schema="puas-richmond-lot-audit/1", boundary=g.boundary.id, streets_sha256=file_hash(RECEIPT),
                tools={str(p.relative_to(ROOT)): file_hash(p) for p in
                       [ROOT / "tools/architecture/puas" / n for n in ("lots.py", "streets_audit.py")]},
                licensing=read(RECEIPT)["licensing"], placements=entries, adjacent=pairs,
                unresolved=sum(len(v["issues"]) for v in entries+pairs))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true", help="Record the current placement audit, including open cases")
    report = audit()
    if parser.parse_args().write:
        DEST.write_text(json.dumps(report, indent=2, ensure_ascii=False)+"\n", encoding="utf-8")
    else:
        require(report == read(DEST), "Stale lot audit")
    for row in report["placements"]:
        print(row["id"], row["floor_clearance_m"], row["issues"])
    print(report["adjacent"])
    require(report["unresolved"] == 0, "Unresolved lot conflicts")
