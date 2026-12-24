"""Read the actual checked Godot surface packet for assembly fitting and survey audits."""
import argparse
import json
import struct

import numpy as np
import shapely as sh

from .streets_check import DATA, WORK, ROOT, RECEIPT, file_hash, read, require, verify_streets


def packet(name):
    path = WORK / name
    require(file_hash(path) == read(RECEIPT)["buffers"][name],
            f"Regenerate the checked offline ground packet before use: {path}")
    return path


class Surface:
    """Index upward faces at their packed Godot precision, in absolute GeoWorld X/Y/Z."""
    def __init__(self):
        verify_streets()
        receipt = read(RECEIPT)
        faces = []
        with packet("streets.bin").open("rb") as source:
            magic, tiles, pilot = struct.unpack("<4sII", source.read(12))
            require((magic, tiles, pilot) == (b"ST01", receipt["tiles"], 0) and
                    source.read(64).decode() == receipt["boundary"], "Not the full city ground")
            for _ in range(tiles):
                _, _, parts = struct.unpack("<iiI", source.read(12))
                for _ in range(parts):
                    _, n, indices = struct.unpack("<16sII", source.read(24))
                    vertices = np.frombuffer(source.read(12*n), "<f4").reshape(-1, 3)
                    source.seek(20*n, 1)
                    idx = np.frombuffer(source.read(4*indices), "<i4").reshape(-1, 3)
                    faces.append(vertices[idx])
            require(not source.read(1), "Trailing data in ground packet")
        self._index(np.vstack(faces))
        require(len(self.faces) == receipt["ground_faces"], "Missing collision faces")

    def _index(self, faces):
        self.faces = faces.astype(float)
        self.normals = np.cross(self.faces[:, 2]-self.faces[:, 0], self.faces[:, 1]-self.faces[:, 0])
        require(np.all(self.normals[:, 1] > 0), "Invalid ground winding")
        self.tree = sh.STRtree(sh.polygons(self.faces[:, :, [0, 2]]))

    def elevations(self, ids, xz):
        p = self.faces[ids, 0]
        n = self.normals[ids]
        return p[:, 1] - np.sum(n[:, [0, 2]] * (xz-p[:, [0, 2]]), axis=1) / n[:, 1]

    def sample(self, xz):
        """Return triangle plane Y and horizontal distance to the triangle for each point."""
        p = np.asarray(xz, dtype=float).reshape(-1, 2)
        require(np.isfinite(p).all(), "Nonfinite ground query")
        hits, distance = self.tree.query_nearest(sh.points(p), all_matches=False, return_distance=True)
        require(len(hits[0]) == len(p), "Incomplete ground lookup")
        y, gap = np.empty((2, len(p)))
        y[hits[0]] = self.elevations(hits[1], p[hits[0]])
        gap[hits[0]] = distance
        return y, gap

    def height(self, x, z):
        y, gap = self.sample([[x, z]])
        require(gap[0] == 0., "No ground face at this station")
        return float(y[0])

    def clip(self, geom):
        """Find every clipped face vertex, including extrema between regular survey stations."""
        ids = self.tree.query(geom, predicate="intersects")
        require(len(ids), "No ground below this geometry")
        clips = sh.intersection(self.tree.geometries[ids], geom)
        xz, index = sh.get_coordinates(clips, return_index=True)
        return xz, self.elevations(ids[index], xz), clips


def summarize(surface, points, reference):
    y, gap = surface.sample(points)
    delta = np.abs(y-reference)
    return dict(stations=len(y), misses=int(np.count_nonzero(gap)), worst_gap_m=round(float(max(gap)), 6),
                abs_difference_m_p50_p95_max=np.percentile(delta, [50, 95, 100]).round(5).tolist(),
                largest_difference_at_xz=points[delta.argmax()].round(4).tolist())


def topology(faces, outline):
    """Every internal edge must have exactly one opposing edge with identical XYZ."""
    # Collapse only byte-identical vertices, including the height at each material and tile edge.
    vertices = np.ascontiguousarray(faces.reshape(-1,3),dtype="<f4")
    vertices[vertices == 0] = 0.
    _, first, ids = np.unique(vertices.view("V12").ravel(),return_index=True,return_inverse=True)
    points = vertices[first]
    tail = ids.astype(np.uint64)
    head = np.roll(tail.reshape(-1,3),-1,axis=1).ravel()
    edges = np.minimum(tail,head)*len(first) + np.maximum(tail,head)
    sort = np.argsort(edges)
    ordered = edges[sort]
    pairs = ordered[:-1] == ordered[1:]
    require(not np.any(pairs[1:] & pairs[:-1]), "Ground edge used by more than two faces")
    require(np.array_equal(tail[sort[:-1][pairs]],head[sort[1:][pairs]]), "Overlapping ground faces")
    open_edge = sort[~(np.r_[pairs,False] | np.r_[False,pairs])]
    ends = np.stack([points[tail[open_edge]],points[head[open_edge]]],axis=1)
    outside = sh.line_merge(sh.multilinestrings(ends[:,:,[0,2]]))
    require(outside.geom_type == "LineString" and outside.is_ring and
            outline.boundary.buffer(.01).covers(outside), "Open ground seam or unpaired tile edge")
    area = sh.Polygon(outside).area
    require(abs(area-outline.area)<1., "Ground perimeter differs from the inset survey")
    return dict(vertices=len(first), paired_edges=int(pairs.sum()), boundary_edges=len(open_edge),
                area_m2=round(area,4), boundary_rings=1)


def audit():
    from .streets import Ground
    from .streets_bridges import grade
    g = Ground()
    surface = Surface()
    inset = g.aoi.buffer(-.05)
    roads = np.vstack([sh.get_coordinates(r.line.intersection(inset).segmentize(1)) for r in g.at_grade])
    sites = read(DATA / "sites.json")["sites"]
    walls = np.vstack([sh.get_coordinates(sh.Polygon(s["footprint_xz"]).boundary.segmentize(1)) for s in sites])
    rng = np.random.default_rng(230371)
    sample = rng.uniform(g.aoi.bounds[:2], g.aoi.bounds[2:], size=(440000, 2))
    sample = sample[sh.contains_xy(g.aoi, *sample.T)]
    crossings = []
    for span in read(RECEIPT)["bridges"]:
        bridge = next(s for s in g.streets if s.key == span["way"])
        h = grade(g, span["structure"])
        line = bridge.line.intersection(g.aoi)
        for road in g.at_grade:
            for p in sh.get_parts(line.intersection(road.line)):
                if p.geom_type != "Point" or p.distance(line.boundary) <= 2:
                    continue
                xz = sh.get_coordinates(p)
                clearance = float(h(xz)[0]) - surface.height(p.x, p.y) - 1.113
                crossings.append(dict(bridge=bridge.key, road=road.key, xyz=[round(p.x, 4),
                                      round(surface.height(p.x, p.y), 4), round(p.y, 4)],
                                      estimated_girder_clearance_m=round(clearance, 4)))
    return dict(schema="puas-richmond-ground-audit/1", streets_sha256=file_hash(RECEIPT),
                audit_sha256=file_hash(ROOT / "tools/architecture/puas/streets_audit.py"),
                contact_topology=topology(surface.faces,g.aoi),
                street_axes_vs_raw_dem=summarize(surface, roads, g.terrain.sample_y(*roads.T)),
                building_rings_vs_design=summarize(surface, walls, g.samples(walls)),
                random_gaps_vs_design=summarize(surface, sample, g.samples(sample)),
                grade_crossings=sorted(crossings, key=lambda c: c["estimated_girder_clearance_m"]))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    output = DATA / "streets_audit.json"
    report = audit()
    if parser.parse_args().write:
        output.write_text(json.dumps(report, indent=2)+"\n")
    else:
        require(report == read(output), "Stale ground audit")
    print({k: v for k, v in report.items() if k != "grade_crossings"})
    print(len(report["grade_crossings"]), "span crossings, lowest", report["grade_crossings"][0])
