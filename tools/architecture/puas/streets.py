"""Bake the bounded, imported Richmond road and ground survey. No procedural street graph."""
from __future__ import annotations

import argparse
from dataclasses import dataclass
from hashlib import sha256
import json
from pathlib import Path

import numpy as np
import shapely as sh

from .boundary import compile_boundary
from .sites import load_terrain


ROOT = Path(__file__).resolve().parents[3]
DATA = ROOT / "data/puas/richmond"
PACKAGE = ROOT / "tools/geo/generated_maps/richmond_survey"
EXTRACT = ROOT / "tools/geo/cache/extracts/osm_api_551795745124_eb9885.json"
EXTRACT_SHA = "51cd5824e2a87c3f8c793cbfcddf812e6544808210cf8a53d5cf3afc949aeabf"
TILE = 128
MAIN = (243.605, 294.582)
PILOT = (128, 256)
MM = .004


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def snap(shape):
    return sh.set_precision(shape, MM)


def merge(shapes):
    return snap(sh.union_all(list(shapes), grid_size=MM))


@dataclass
class Street:
    record: dict
    line: sh.LineString
    strip: sh.Polygon

    @property
    def key(self):
        return self.record["id"]

    @property
    def kind(self):
        return self.record["osm_highway_or_railway"]

    @property
    def elevated(self):
        return self.record["structure"]["bridge"]

    @property
    def motorway(self):
        return self.kind.startswith("motorway")

    @property
    def width(self):
        return self.record["width"]["game_m"]


def footways(grid, aoi, path):
    """The same GeoWorld OSM cache includes separate surveyed footways and crossings."""
    if sha256(path.read_bytes()).hexdigest() != EXTRACT_SHA:
        raise ValueError("Street markings require the matching original OSM extract")
    ways = [f for f in read(path)["features"] if f["tags"].get("highway") in ("pedestrian", "footway")
            and f["geometry"]["type"] == "LineString" and not f["tags"].get("bridge")]
    lines = np.array([sh.LineString(f["geometry"]["coordinates"]) for f in ways])
    mapped = sh.transform(lines, lambda p: np.column_stack(grid.lonlat_to_local(*p.T)))
    return [(ways[i]["id"], ways[i]["tags"], mapped[i]) for i in np.where(sh.intersects(mapped, aoi))[0]]


class Ground:
    """World-space sample service shared by the mesh compiler and building fits."""

    def __init__(self, package=PACKAGE, extract=EXTRACT):
        package = Path(package)
        roads = read(package / "geometry/roads.json")
        manifest = read(package / "manifest.json")
        boundary = compile_boundary(roads, manifest, read(DATA / "trace.json"))
        if boundary.fixture or boundary.id != read(DATA / "boundary.json")["id"]:
            raise ValueError("The downtown ground requires the locked Richmond survey")
        self.boundary = boundary
        # Allow for final float32 vertex storage without enlarging the authorised extent.
        self.aoi = snap(boundary.polygon.buffer(-.012, join_style="mitre"))
        self.terrain = load_terrain(package, manifest)
        self.streets = []
        for rec in sorted(roads["roads"], key=lambda r: r["id"]):
            line = sh.LineString([(x, z) for x, _, z in rec["points_original"]])
            radius = rec["width"]["game_m"] / 2
            if self.aoi.distance(line) <= radius + 7.5:
                self.streets.append(Street(rec, line, snap(line.buffer(radius, quad_segs=5))))
        self.tags = {f["id"]: f["tags"] for f in read(extract)["features"]}
        buildings = read(package / "geometry/buildings.json")["buildings"]
        self.outlines = [sh.Polygon(row["footprint"], row["holes"]) for row in buildings]
        self.walls = merge(s for s in self.outlines if s.distance(self.aoi) < 25.)
        self.footways = footways(self.terrain.grid, self.aoi, extract)
        self.crossings = [(k, t, g) for k, t, g in self.footways if t.get("footway") == "crossing"]
        # Only 3.3 m of the Shockoe Slip bridge abutment remains in the crop.
        self.at_grade = [s for s in self.streets if not s.elevated or s.key == "way/185937323"]
        self.highways = [s for s in self.at_grade if s.motorway]
        self.urban = [s for s in self.at_grade if not s.motorway and s.kind != "service"]
        # Ease inside sidewalk corners, conserving carriageway widths and all
        # mapped centre lines. Do not extend a turning apron through a wall.
        corridor = merge(s.strip for s in self.urban)
        corners = corridor.buffer(1.4,quad_segs=5).buffer(-1.4,quad_segs=5)
        eased = corners.difference(self.walls.buffer(.52))
        self.street = merge([corridor,eased])
        self.paved = merge([self.street,*(s.strip for s in self.at_grade if s.kind == "service" or s.motorway)])
        self.setts = merge(s.strip for s in self.at_grade if s.record["surface"]["tag"]
                           in {"sett", "cobblestone", "unhewn_cobblestone"})
        ramps = [g for _, _, g in self.crossings]
        ramps += [s.strip for s in self.at_grade if s not in self.urban]
        self._ramps = sh.STRtree(ramps)
        self._kerbs = sh.STRtree(sh.get_parts(self.street.boundary))
        sh.prepare(self.paved)

    def raised(self, xz):
        """Chamfered granite front edge, lowered at crossings and driveway mouths."""
        p = sh.points(xz)
        result = np.zeros(len(xz))
        outside = np.flatnonzero(~sh.intersects(self.paved, p))
        if not len(outside):
            return result
        hits, distance = self._kerbs.query_nearest(p[outside], max_distance=2., all_matches=False,
                                                   return_distance=True)
        idx = outside[hits[0]]
        # The inner sidewalk returns to the measured DEM by two metres from the gutter.
        result[idx] = .09 * np.clip(distance / .055, 0, 1) * np.clip((2. - distance) / 1.55, 0, 1)
        if len(idx):
            hits, d = self._ramps.query_nearest(p[idx], max_distance=2.25, all_matches=False,
                                                return_distance=True)
            result[idx[hits[0]]] *= np.clip((d - .75) / 1.5, 0, 1)
        return result

    def samples(self, xz):
        xz = np.asarray(xz, dtype=float)
        return self.terrain.sample_y(*xz.T) + self.raised(xz)

    def height(self, x, z):
        if not self.boundary.polygon.covers(sh.Point(x, z)):
            raise ValueError("Ground query outside the downtown boundary")
        return float(self.samples([[x, z]])[0])


def boxes(bounds, pitch):
    for x in range(int(np.floor(bounds[0]/pitch))*pitch, int(np.ceil(bounds[2]/pitch))*pitch, pitch):
        for z in range(int(np.floor(bounds[1]/pitch))*pitch, int(np.ceil(bounds[3]/pitch))*pitch, pitch):
            yield x, z


def components(geom):
    return [p for p in sh.get_parts(geom) if p.geom_type == "Polygon" and p.area > 0]


def tiles_for(shape):
    return [(x, z) for x, z in boxes(shape.bounds, TILE)
            if shape.intersection(sh.box(x, z, x + TILE, z + TILE)).area > 0]


def offset_stripe(line, distance, width, dashed):
    edge = line.offset_curve(distance)
    if not dashed:
        yield edge.buffer(width / 2, cap_style="flat")
        return
    from shapely.ops import substring
    for path in sh.get_parts(edge):
        for t in np.arange(.8, path.length - .45, 9.0):
            yield substring(path, t, t + 3.).buffer(width / 2, cap_style="flat")


def markings(ground):
    """Use only imported lanes and crossing tags. Stop lane paint short of junctions."""
    yellow, white = [], []
    lanes = ground.urban + ground.highways
    lines = [s.line for s in lanes]
    tree = sh.STRtree(lines)
    for s in lanes:
        count = int(s.record.get("lanes") or 1)
        if count < 2 or s.strip.disjoint(ground.aoi):
            continue
        clipping = []
        for i in tree.query(s.line, predicate="intersects"):
            other = lanes[i]
            if other.key == s.key or other.record["name"] == s.record["name"]:
                continue
            if other.kind != "residential" or not s.motorway:
                clipping.append(other.strip.buffer(2.25))
        gap = merge(clipping)
        inner = s.strip.buffer(-.35).difference(gap)
        for j in range(1, count):
            d = s.width * (j/count - .5)
            # Two eastbound, three westbound lanes on the five-lane section of Main.
            split = count//2 if s.record["name"] != "East Main Street" else (count+1)//2
            if not s.record["oneway"] and j == split:
                for offset in (d-.099, d+.099):
                    yellow += [part.intersection(inner) for part in offset_stripe(s.line, offset, .107, False)]
            else:
                white += [part.intersection(inner) for part in offset_stripe(s.line, d, .121, True)]
    for _, tags, path in ground.crossings:
        if tags.get("crossing") == "unmarked" or tags.get("crossing:markings") == "no":
            continue
        if tags.get("crossing:markings") in ("zebra", "ladder", "ladder:paired"):
            for d in np.arange(.45, path.length-.25, .88):
                a, b = path.interpolate(d-.21), path.interpolate(d+.21)
                white.append(sh.LineString([a,b]).buffer(1.35, cap_style="flat"))
        else:
            for offset in (-1.24, 1.24):
                white.extend(offset_stripe(path, offset, .16, False))
    return merge(yellow), merge(white)


def parking(ground, foot):
    """Fit full individual striped bays only beside tagged parking aisles."""
    from .streets_bridges import axes
    aisles = [s for s in ground.at_grade if ground.tags[s.key].get("service") == "parking_aisle"
              and s.strip.intersects(ground.aoi)]
    deck = merge(s.strip.buffer(6.68, quad_segs=3) for s in aisles)
    deck = deck.difference(foot.union(ground.walls.buffer(.41))).intersection(ground.aoi)
    allowed = deck.difference(ground.paved.buffer(.15))
    sh.prepare(allowed)
    occupied = {}
    stalls = []
    markers = []
    for street in aisles:
        for d in np.arange(3.25,street.line.length-2.9,2.71):
            centers, axes_x = axes(street.line,np.array([d]))
            base = centers[0]
            for sign in (-1,1):
                outward = axes_x[0]*sign
                run = np.array([-outward[1],outward[0]])
                near = base + outward * max(2.95, street.width*.5+.28)
                end = near + outward*5.06
                bay = sh.Polygon([near-run*1.325,near+run*1.325,end+run*1.325,end-run*1.325])
                cells = list(boxes(bay.bounds, 12))
                if not allowed.covers(bay) or any(bay.intersects(q) for cell in cells for q in occupied.get(cell, [])):
                    continue
                for cell in cells:
                    occupied.setdefault(cell, []).append(bay)
                stalls.append(bay)
                markers.extend([sh.LineString([near+run*i,end+run*i]).buffer(.04, cap_style="flat")
                                for i in (-1.355,1.355)])
    ground.bays = stalls
    return deck, merge(markers)


def districts(ground):
    """Disjoint surfaces. All base triangles follow the same elevation source."""
    street = ground.street
    paved = ground.paved
    walk = merge(line.buffer(1.04, quad_segs=3) for _, tags, line in ground.footways
                 if tags.get("footway") != "crossing" and not tags.get("tunnel"))
    # Ramps do not sprout sidewalks. Blocks and pedestrian paths retain their existing lines.
    shoulder = merge(s.strip.buffer(1.2, quad_segs=3) for s in ground.highways)
    gutter = street.buffer(.055, quad_segs=3)
    curb = street.buffer(.256, quad_segs=3)
    foot = street.buffer(6.45, quad_segs=4).union(walk).difference(shoulder)
    landings = ground.walls.buffer(1.32,quad_segs=3).intersection(street.buffer(9.20))
    foot = merge([foot,landings])
    carpark, stalls = parking(ground, foot)
    apron = merge(s.strip.buffer(2.2, quad_segs=3) for s in ground.at_grade if s.kind == "service")
    divider = street.buffer(1.9, quad_segs=3)
    # Project diagonal of the fall line separates the formal office blocks from the Slip.
    shockoe = sh.Polygon([(-610,550),(109,-365),(945,315),(350,1080)])
    yellow, white = markings(ground)
    available = ground.aoi
    out = []

    def take(key, extent, paint=0):
        nonlocal available
        here = available.intersection(snap(extent))
        if here.area > 0:
            out.append((key, paint, sh.STRtree(components(here))))
            available = available.difference(here)

    take("sett", ground.setts)
    take("asphalt", yellow.intersection(paved), 1)
    take("asphalt", white.intersection(paved), 2)
    take("asphalt", paved)
    take("granite", gutter)
    take("granite", curb)
    # A narrow first band keeps the transition from the raised curb to the original
    # survey in the mesh even on a long diagonal block.
    for band in (divider.intersection(foot), foot):
        take("brick", band.intersection(shockoe))
        take("concrete", band)
    take("asphalt",stalls,2)
    take("asphalt",carpark)
    take("gravel", apron.union(shoulder))
    take("concrete", ground.walls.buffer(2.65,quad_segs=3))
    take("yard", ground.aoi)
    return out


def unique_rows(x):
    """Keep the first occurrence ordering deterministic when indexing a tile."""
    x = np.ascontiguousarray(x)
    records = x.view(np.dtype((np.void, x.dtype.itemsize*x.shape[-1]))).ravel()
    _, first, index = np.unique(records, return_index=True, return_inverse=True)
    return x[first], index


def packed_ground(ground, layers, tile):
    x, z = tile
    region = sh.box(x,z,x+TILE,z+TILE)
    mask = ground.aoi.intersection(region,grid_size=MM)
    # Node every surface boundary against the same lattice before triangulation.
    # Separate overlays can round the same edge differently at a T-junction.
    network = [mask.boundary]
    for i in range(0,TILE+1,2):
        network.append(sh.LineString([(x+i,z),(x+i,z+TILE)]))
        network.append(sh.LineString([(x,z+i),(x+TILE,z+i)]))
    groups, areas, finishes = {}, {}, []
    for name, paint, extent in layers:
        intersects = sorted(extent.query(region))
        if not intersects:
            continue
        clipped = sh.MultiPolygon(extent.geometries[intersects]).intersection(region,grid_size=MM).buffer(0)
        if clipped.area == 0:
            continue
        network.append(clipped.boundary)
        finishes.append((name, paint, clipped))
    rings = sh.get_parts(sh.union_all(network,grid_size=MM))
    cells = sh.get_parts(sh.polygonize(rings))
    probes = sh.point_on_surface(cells)
    remaining = sh.covers(mask,probes)
    for name, paint, extent in finishes+[("yard",0,mask)]:
        sh.prepare(extent)
        hits = remaining & sh.covers(extent, probes)
        if not hits.any():
            continue
        remaining[hits] = False
        regions = cells[hits]
        areas[name] = areas.get(name, 0) + sh.area(regions).sum()
        whole = (sh.area(regions) == 4.) & (sh.get_num_coordinates(regions)==5)
        blocks = []
        if whole.any():
            corners = sh.bounds(regions[whole])[:,None,:2] + np.array([[0.,0.],[2.,0.],[2.,2.],[0.,2.]])
            blocks.append(corners[:,[0,1,2,0,2,3]].reshape(-1,3,2))
        if not whole.all():
            tris = sh.get_parts(sh.constrained_delaunay_triangles(regions[~whole]))
            blocks.append(sh.get_coordinates(tris).reshape(-1,4,2)[:,:3])
        for triangles in blocks:
            triangles = np.round(triangles,3)
            # Godot uses clockwise faces. Positive determinant in X/Z faces up.
            a,b = (triangles[:,1:] - triangles[:,:1]).transpose(1,0,2)
            winding = a[:,0]*b[:,1] - a[:,1]*b[:,0]
            if np.any(np.abs(winding)<1.e-9):
                raise ValueError(f"Zero area face on {name} in {tile}")
            triangles[winding < 0] = triangles[winding < 0,::-1]
            pts = triangles.reshape(-1,2)
            q = np.column_stack([pts, np.full(len(pts), paint)])
            groups.setdefault(name, []).append(q)
    pieces = []
    for name, blocks in groups.items():
        vertices, index = unique_rows(np.vstack(blocks))
        xz = vertices[:,:2]
        if not sh.contains_xy(ground.boundary.polygon, *xz.T).all():
            raise ValueError(f"{name} escaped survey {tile}")
        y = ground.samples(xz)
        pos = np.column_stack([xz[:,0], y, xz[:,1]])
        # Smooth finite differences across the shared DEM. Kerb lips have their own profile.
        r = .033 if name == "granite" else .42
        sample = ground.samples if name == "granite" else lambda q: ground.terrain.sample_y(*q.T)
        dx = sample(xz-[r,0]) - sample(xz+[r,0])
        dz = sample(xz-[0,r]) - sample(xz+[0,r])
        normals = np.column_stack([dx,np.full(len(dx),2*r),dz])
        normals /= np.linalg.norm(normals,axis=1)[:,None]
        verge = np.zeros(len(y))
        if name == "asphalt":
            hits, distance = ground._kerbs.query_nearest(sh.points(xz),max_distance=3.,all_matches=False,
                                                        return_distance=True)
            verge[hits[0]] = np.clip(1.-distance/2.8,0.,1.)
        uv = np.column_stack([vertices[:,2],verge])
        pieces.append((name,pos,normals,uv,index))
    return pieces, areas


def emit(output, tile, pieces):
    import struct
    output.write(struct.pack("<iiI", *tile,len(pieces)))
    for name, vertices, normals, uv, index in pieces:
        output.write(struct.pack("<16sII",name.encode("ascii"),len(vertices),index.size))
        for data in (vertices,normals,uv):
            if not np.isfinite(data).all():
                raise ValueError(f"Nonfinite vertex in {name}")
            output.write(np.asarray(data,dtype="<f4").tobytes())
        output.write(np.asarray(index,dtype="<i4").tobytes())


def bake(pilot=False):
    import struct
    import time
    from .streets_fittings import stations, fit
    start = time.monotonic()
    ground = Ground()
    layers = districts(ground)
    fixtures = stations(ground)
    fittings = []
    print("Districts", [(s,p,round(sh.area(x.geometries).sum())) for s,p,x in layers], flush=True)
    tiles = [PILOT] if pilot else tiles_for(ground.aoi)
    scratch = ROOT / "temp/puas"
    scratch.mkdir(exist_ok=True, parents=True)
    path = scratch / ("streets_pilot.bin" if pilot else "streets.bin")
    area = vertices = faces = 0
    with path.open("wb") as f:
        f.write(struct.pack("<4sII", b"ST01",len(tiles),int(pilot)))
        f.write(ground.boundary.id.encode("ascii"))
        for i, tile in enumerate(tiles):
            pieces, areas = packed_ground(ground, layers, tile)
            fittings.extend(fit(fixtures,pieces,tile,TILE))
            vertices += sum(len(p[1]) for p in pieces)
            faces += sum(p[4].size//3 for p in pieces)
            area += sum(areas.values())
            emit(f, tile, pieces)
            if i%10 == 0:
                print(f"{i+1}/{len(tiles)} {faces:,} faces {time.monotonic()-start:.2f}s", flush=True)
    print(f"{vertices:,} vertices, {faces:,} faces, {area:.3f} m², {time.monotonic()-start:.2f}s")
    if not pilot:
        records, piers = bridges(ground, scratch)
        (scratch / "streets_fittings.json").write_text(json.dumps(fittings))
        full = dict(boundary=ground.boundary.id, tiles=len(tiles), ground_faces=faces, area_m2=round(area,3),
                    bridges=records, piers=len(piers), parking_bays=len(ground.bays), crossing_paths=len(ground.crossings),
                    street_fittings={k:sum(r[0]==k for r in fittings) for k in fixtures},
                    elevated_exclusions=[s.key for s in ground.streets if s.elevated and
                                         s.line.intersection(ground.aoi).length < 4. and s.line.intersects(ground.aoi)],
                    ways=sorted(s.key for s in ground.streets if s.line.intersects(ground.aoi)),
                    estimated_widths=sum(s.record['width']['source'] != 'tag' for s in ground.streets
                                         if s.line.intersects(ground.aoi)),
                    survey_sha256=ground.boundary.survey, cache_sha256=EXTRACT_SHA)
        print(full["street_fittings"], "parking", len(ground.bays))
        (scratch / "streets_report.json").write_text(json.dumps(full,indent=2)+"\n")
    if not pilot and abs(area - ground.aoi.area) > 8:
        raise ValueError("Unresolved ground coverage")


def bridges(ground, scratch):
    import struct
    from .streets_bridges import upper
    packets, piers, records = upper(ground)
    with (scratch / "streets_bridges.bin").open("wb") as f:
        f.write(b"BR01"+ground.boundary.id.encode("ascii"))
        f.write(struct.pack("<II",len(packets),len(piers)))
        for i, pieces in enumerate(packets):
            emit(f,(i,0),pieces)
        f.write(np.array(piers,dtype="<f4").tobytes())
    print(f"{len(records)} elevated ways, {len(piers)} piers")
    return records,piers


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pilot",action="store_true")
    bake(parser.parse_args().pilot)
