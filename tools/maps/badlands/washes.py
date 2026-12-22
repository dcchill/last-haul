"""Bake River Bend's wash system against the shipped mesh and navigation triangles.

Run from the root with numpy, scipy, scikit-image, shapely and Pillow installed.
The generated stream uses the same length-prefixed mesh protocol as bend.py.
This is deliberately a separate opt-in layer for the raid, never the trial DEM.
"""
import argparse
import gzip
import hashlib
import io
import json
import struct
from pathlib import Path

import numpy as np
import shapely
from scipy import ndimage as ndi
from scipy.interpolate import CubicSpline
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes

ROOT = Path(__file__).resolve().parents[3]
LAND = ROOT / "data/terrain"
DOC = ROOT / "Documentation/Environment/Badlands"
PLAN = json.loads((LAND / "river_bend.json").read_text())
# Local lows in the deployed bed, not the pre-road DEM. Maximum water depth
# is less than WaterBody.WADE_LIMIT even with a full basin. X/Z in metres.
PANS = {
    "channel": (656, -1624), "quarry": (1024, 1632), "canyon": (640, -1088),
    "fuel": (-560, -296), "ellisside": (-96, 56), "mercy": (848, 968),
    "plateau": (1168, -976), "freight": (-1416, -768),
}
SITES = {"window": (176, 264), "cut": (1232, 1304), **PANS}
TRAILS = {
    "window": [(-140, 380), (-108, 365), (-64, 363), (-33, 355), (-10, 356),
               (24, 349), (52, 341), (72, 331), (92, 310), (112, 304), (136, 277),
               (148, 264), (161, 262), (177, 264), (191, 265)],
    "cut": [(1139, 1425), (1149, 1423), (1171, 1418), (1176, 1404), (1177, 1385),
            (1186, 1376), (1188, 1362), (1199, 1338), (1216, 1336), (1228, 1323),
            (1232, 1312), (1232, 1303), (1232, 1288), (1234, 1270)],
}
# Separate 512 x 256 m atlas pages at half-metre resolution.
PAGES = {"window": (-192, 160), "cut": (960, 1200)}


def block(stream, a):
    raw = np.ascontiguousarray(a).tobytes()
    stream.write(struct.pack("<I", len(raw)))
    stream.write(raw)


def array(data, columns=3, dtype="<f4"):
    size, = struct.unpack("<I", data.read(4))
    return np.frombuffer(data.read(size), dtype).reshape((-1, columns))


def xyz(xz, height):
    return np.column_stack((xz[:, 0], height, xz[:, 1]))


class Survey:
    def __init__(self):
        with gzip.open(LAND / "river_bend_0.gz") as stream:
            points = array(stream)
            core = (abs(points[:, 0]) <= 2600) & (abs(points[:, 2]) <= 2600)
            self.y = points[core, 1].reshape(651, 651)
            self.normal = array(stream)[core].reshape(651, 651, 3)
            self.uv = array(stream, 2)[core].reshape(651, 651, 2)
            self.z, self.x = np.mgrid[-2600:2601:8, -2600:2601:8]
            assert np.array_equal(points[core][:, [0, 2]], np.c_[self.x.ravel(), self.z.ravel()])
        with np.load(Path(__file__).parent / "source/river_bend.npz") as raw:
            self.flow = raw["flow"][425:1076, 425:1076]
        with gzip.open(LAND / "river_bend_nav.gz") as stream:
            navigable = array(stream)[:, [0, 2]]
            self.nav = shapely.polygons(navigable[array(stream, 3, "<i4")])
            self.index = shapely.STRtree(self.nav)
        self.area = shapely.Polygon(PLAN["edge"])
        self.boundary = shapely.contains_xy(self.area, self.x, self.z)
        self.slope = np.hypot(*np.gradient(self.y, 8))
        self.roads = {name: np.array(road["centreline_xyz"])[:, [0, 2]] for name, road in PLAN["roads"].items()}
        self.road = cKDTree(np.vstack(list(self.roads.values())))
        self.lots = cKDTree([b["anchor"] for b in [*PLAN["blocks"].values(), *PLAN["buildings"].values()]])
        self.special = cKDTree([row[1:4:2] for row in PLAN["stops"]] +
                               [row[::2] for row in PLAN["spawns"]] + [row[2:5:2] for row in PLAN["exits"]])

    def sample(self, xz):
        # Exact triangle diagonal used by the terrain collider.
        x, z = (xz / 8 + 325).T
        i, j = x.astype(int), z.astype(int)
        u, v = x - i, z - j
        a, b, c, d = self.y[j, i], self.y[j, i+1], self.y[j+1, i], self.y[j+1, i+1]
        return np.where(u+v <= 1, a+(b-a)*u+(c-a)*v, d+(c-d)*(1-u)+(b-d)*(1-v))

    def clear(self, xz, clearance):
        for center in xz:
            footprint = shapely.Point(center).buffer(clearance)
            assert self.area.contains(footprint)
            assert not len(self.index.query(footprint, predicate="intersects")), ("nav", center)
        assert self.road.query(xz)[0].min() > clearance + 5
        assert self.special.query(xz)[0].min() > clearance + 3
        assert self.lots.query(xz)[0].min() > clearance + 12

    def pans(self):
        sites = []
        for key, center in PANS.items():
            self.clear([center], 8)
            i, j = (np.array(center) // 8 + 325)
            # Water reaches only connected triangles in a local hollow.
            tiles = self.y[j-3:j+4, i-3:i+4]
            labels, _ = ndi.label(tiles < tiles[3, 3] + .31, [[0,1,1],[1,1,1],[1,1,0]])
            wet = labels == labels[3, 3]
            assert tiles[wet].min() >= tiles[3, 3] - .015
            assert not (wet[[0,-1], :].any() or wet[:, [0,-1]].any()), key
            # Send actual y samples with a dry border. Mask disconnected lows.
            bank = ndi.binary_dilation(wet, [[0,1,1],[1,1,1],[1,1,0]])
            patch = np.where(bank, tiles, tiles[3, 3] + 5)
            sites.append(dict(name=key, at=center, bed=np.round(patch.astype(float), 5).ravel().tolist()))
        return sites


def trail_atlas(survey):
    atlas = np.zeros((1024, 1024), dtype=np.uint8)
    paths = {}
    for row, (key, points) in enumerate(TRAILS.items()):
        knots = np.r_[0., np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1))]
        s = np.arange(0, knots[-1], .25)
        p = CubicSpline(knots, points, axis=0)(s)
        h = survey.sample(p)
        grade = np.abs(np.diff(h)) * 4
        print(key, int(knots[-1]), "m. Maximum trail grade", grade.max(), "at", p[grade.argmax()])
        assert grade.max() < .6
        paths[key] = xyz(p, h)[::8].round(3).tolist()
        raster = np.zeros((512, 1024), dtype=np.uint8)
        pixels = np.floor((p - PAGES[key]) * 2).astype(int)
        assert (pixels > 10).all() and (pixels < [1014, 502]).all()
        raster[pixels[:, 1], pixels[:, 0]] = 1
        distance = ndi.distance_transform_edt(1 - raster)
        atlas[512*row:512*row+512] = np.clip(255 - 38 * distance, 0, 255)
    return atlas, paths


def feeder(survey):
    # A buried termination at the North string, through the Line crew stop to
    # the flood relay. Stay to the west of Array track and Freight bridge.
    points = [(-1710, 334), (-1715, 230), (-1730, 71), (-1750, -85),
              (-1750, -211), (-1754, -282), (-1730, -432), (-1703, -535),
              (-1670, -618), (-1616, -694), (-1580, -747), (-1580, -844)]
    knots = np.r_[0., np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1))]
    p = np.concatenate([np.linspace(a, b, int(np.ceil((b-a)/36)), endpoint=False)
                        for a,b in zip(knots, knots[1:])] + [[knots[-1]]])
    spline = CubicSpline(knots, points, axis=0)
    poles = spline(p)
    survey.clear(poles, 1)
    yaw = np.degrees(np.arctan2(-spline(p, 1)[:,1], spline(p, 1)[:,0]))
    return np.column_stack((xyz(poles, survey.sample(poles)), yaw)).round(4).tolist()


def ledge(key, survey, stream):
    """Rock units in metres. Carve through the softer member and let the
    underlying D8 rill run unmodified between the remaining abutments."""
    center = np.array(SITES[key])
    arch = key == "window"
    survey.clear([center], 32)
    level = survey.sample(center[None, :])[0]
    step = .35 if arch else .29
    extent = np.array([17, 26, 32]) if arch else np.array([24, 20, 25])
    base = [-extent[0], -8., -extent[2]]
    x, y, z = np.ogrid[base[0]:extent[0]:step, -8:extent[1]:step, base[2]:extent[2]:step]
    # Strata and vertical joints run continuously between the lobes.
    bedding = y + x*.047 - z*.033 + .28*np.sin(.43*x + .37*z)
    lamina = .15*np.sin(2.6*bedding) + .33*np.sin(.96*bedding)
    lamina += .18*np.tanh(3*np.sin(.55*bedding))
    rib = (x + z*.69 + y*.061 + .29*np.sin(y*.47))
    fracture = .77*np.exp(-abs(np.sin(rib*.41))*6) + .31*np.exp(-abs(np.sin(1.1*rib))*4)
    rng = np.random.default_rng(581 if arch else 1207)
    texture = np.zeros_like(bedding)
    for wavelengths, power in [([10,15,10], .78), ([4,6,3], .39), ([1.4,1.7,1.9], .15), ([.7,.7,.7], .06)]:
        field = rng.standard_normal(np.ceil(np.array(texture.shape)*step/wavelengths).astype(int)+3)
        texture += ndi.zoom(field, np.array(texture.shape)/field.shape, order=2)*power

    def block_field(cx, cy, cz, rx, ry, rz, tilt=0.):
        # A squarish weathered face with a slumped base and tapering crown.
        return (((np.abs((x-cx-(z-cz)*tilt)/rx)**3.4 + np.abs((z-cz)/rz)**3.4
                  + np.abs((y-cy)/ry)**4.3)**(1/3.4))-1)*min(rx, ry, rz) + .04*y

    if arch:
        stone = np.minimum.reduce([
            block_field(-.5, 5, -4, 6.3, 11, 19, .085),
            block_field(-1, 6, -12, 7, 14, 8, -.16),
            block_field(1, 4, 13, 5.5, 11.1, 8.9, .23),
            block_field(-1, 2, 18, 8, 7.4, 8, .16),
            block_field(-7.8, 3, -16, 3.6, 9.1, 7, .13),
            block_field(-8, 1, 13, 4.5, 5.5, 4.9, -.27),
        ])
        # A broader foot opening with asymmetrical springing.
        shaft = np.abs(z-.45*np.sin(x*.4)-y*.105) / (7.2+.037*x)
        void = (1 - (shaft**2.5 + np.maximum((y-.9-.13*x)/10.7, 0.)**2.15)**.43)*6
    else:
        stone = np.minimum.reduce([
            block_field(.6, 2, .8, 8.6, 7.2, 11.1),
            block_field(-7.8, 3, 2, 6.2, 10, 12.4, -.19),
            block_field(9, 5, -5, 8.7, 10.3, 12, -.09),
            block_field(13, 2.5, 3, 6.5, 8.3, 13, .17),
            block_field(-14, 2, -3, 7.5, 8, 8, .12),
            block_field(-14, 1, 9, 6.1, 5.6, 8, -.32),
            block_field(-10.4, 3, -10, 6.5, 7, 8.9, .18),
            block_field(9, .8, 8, 5.6, 6.8, 10.2, .17),
            block_field(-9.8, .5, 13.2, 4.4, 6.8, 7.5, .19),
        ])
        # Undercut near the soft seam. The winding tunnel climbs at both
        # mouths and has two clear exits with uninterrupted ground.
        width = 3.1 + .016*z*z + .48*np.sin(z*.61)
        shaft = np.abs(x-1.08*np.sin(.32*z)+.075*y) / width
        void = (1 - (shaft**2.9 + np.maximum((y-.012*z*z)/5.4, 0.)**3)**.34)*4.6
    surface = np.maximum(stone, void) + texture*.61 + lamina*.77 + fracture*.53
    # Remove spurious disconnected grains. Seal subgrade roots.
    solid = surface < 0
    labels, _ = ndi.label(solid)
    main = np.argmax(np.bincount(labels.ravel())[1:])+1
    surface[solid & (labels != main)] = .05
    # Remove thin necks that leave implausible cap fragments.
    opened = ndi.binary_opening(surface<0, iterations=3)
    labels, _ = ndi.label(opened)
    main = np.argmax(np.bincount(labels.ravel())[1:])+1
    surface[~ndi.binary_dilation(labels==main, iterations=2)] = 1.
    surface[:,0,:] = 1
    for axis in range(3):
        assert (surface.take([0,-1], axis=axis) > 0).all()
    verts, faces, normals, _ = marching_cubes(surface, 0., spacing=(step,)*3, allow_degenerate=False)
    verts += np.array(base) + [center[0], level, center[1]]
    normals = -normals
    # Moving a local surface a kilometre into the map can collapse adjacent
    # samples in the delivered float32 precision. Weld only exact matches.
    verts = verts.astype("<f4")
    _, retain, mapping = np.unique(verts, axis=0, return_index=True, return_inverse=True)
    if len(retain) < len(verts):
        keep = np.sort(retain)
        faces = np.searchsorted(keep, retain[mapping.ravel()[faces]])
        faces = faces[np.all(np.diff(np.sort(faces, axis=1), axis=1) != 0, axis=1)]
        verts, normals = verts[keep], normals[keep]
    # Both sides of every edge must have a face in the collision mesh.
    edges = faces[:, [[0,1], [1,2], [2,0]]].reshape(-1, 2)
    _, uses = np.unique(np.sort(edges,axis=1), axis=0, return_counts=True)
    assert np.all(uses == 2)
    # Godot uses clockwise front faces.
    a, b, c = verts[faces].transpose(1, 0, 2)
    assert np.all(np.linalg.norm(np.cross(c-a,b-a),axis=1) > 0)
    if (np.cross(c-a,b-a)*normals[faces[:,0]]).sum() < 0:
        faces = faces[:,::-1]
    for buf in (verts, normals, np.zeros((len(verts),2))):
        block(stream, buf.astype("<f4"))
    block(stream, faces.astype("<i4"))
    print(key, "triangles", len(faces), "height", verts[:,1].max()-level)


def understory(survey, bare, trails, sites, road, catchment, moisture, vigor, hotspot):
    """Spread from seed traps on the lee side of dry fans and braided banks."""
    rng = np.random.default_rng(84891)
    drainage = np.clip((catchment - .12) * 2.35, 0., 1.)
    riparian = np.clip(moisture * 1.64, 0., 1.)
    verge = np.exp(-np.maximum(road - 15., 0.) / 18.)
    refuge = np.maximum.reduce([drainage, riparian, hotspot, .72 * verge])
    # Wind leaves elongated islands and bare openings between them. Lower
    # rates on sun-facing slopes keep the large dry exposures intact.
    chance = (.016 + .48 * refuge**1.6) * (.36 + .64 * vigor)
    j, i = np.nonzero((rng.random(bare.shape) < chance) & ~bare)
    count = rng.poisson(4 + 11 * refuge[j, i] + 10 * riparian[j, i])
    centre = np.c_[survey.x[j, i], survey.z[j, i]] + rng.uniform(-3., 3., (len(i), 2))
    direction = rng.normal(.39, .62, len(i))
    axis = np.repeat(np.c_[np.cos(direction), np.sin(direction)], count, axis=0)
    length, width = rng.normal(size=(2, len(axis)))
    p = np.repeat(centre, count, axis=0) + axis * (length * 2.24)[:, None]
    p += axis[:, ::-1] * [-1., 1.] * (.81 * width)[:, None]
    i, j = np.rint(p / 8 + 325).astype(int).T
    keep = ~bare[j, i] & (trails.query(p)[0] > 1.65) & (sites.query(p)[0] > 1.45)
    keep &= (survey.road.query(p)[0] > 11.) & (survey.lots.query(p)[0] > 47.)
    keep &= (survey.special.query(p)[0] > 18.) & (survey.slope[j, i] < .48)
    keep &= ~((abs(p[:, 0]-1232) < 8) & (abs(p[:, 1]-1304) < 13))
    # Skip the two surveyed footings whose final grade is applied in Godot.
    keep &= ~((abs(p[:, 0]-1302) < 73) & (abs(p[:, 1]+2057) < 85))
    p, i, j = p[keep], i[keep], j[keep]
    near, basin = cKDTree(list(PANS.values())).query(p)
    rise = survey.sample(p) - survey.sample(np.array(list(PANS.values())))[basin]
    damp = (moisture[j, i] > .23) | ((near < 19.) & (rise < .85))
    r = rng.random(len(i))
    # Ricegrass, stone flakes, small saltbush and yucca. At the waterline
    # replace upland species with rushes and leave the channel centre bare.
    kind = np.select([r < .55, r < .78, r < .91], [3, 4, 2], default=1)
    kind[damp & (r < .75)] = 5
    kind[damp & (r >= .75)] = 4
    size = rng.uniform(.31, .94, len(i)) * (.8 + .42 * vigor[j, i])
    size[kind == 4] *= .53
    size[kind == 2] *= .62
    live = ((near > 18.) | (rise > .095)) & (survey.sample(p) > 8.6)
    # Lower, denser second growth where the retreating water strands
    # plant litter. Follow the actual waterline height, not a radial ring.
    edges = []
    for centre in PANS.values():
        offsets = rng.uniform(-13., 13., (3400, 2))
        fringe = centre + offsets
        elevation = survey.sample(fringe) - survey.sample(np.array([centre]))[0]
        shelter = np.sin(fringe[:, 0]*.53 + fringe[:, 1]*.31) + np.cos(fringe[:, 1]*.96)
        edges.append(fringe[(elevation > .21) & (elevation < .79) & (shelter > .18)])
    fringe = np.vstack(edges)
    plants = rng.choice([3, 4, 5], len(fringe), p=[.26, .31, .43])
    widths = rng.uniform(.31, .83, len(fringe))
    widths[plants == 4] *= .52
    return np.vstack((p[live], fringe)), np.r_[kind[live], plants], np.r_[size[live], widths]


def populate(survey, paths, stream):
    """Fit dry and damp communities with shared support and camera LOD.

    No arbitrary occupancy for airside, moving dunes or sightlines over the
    plains. Bias to riparian cover, concave pockets and the alluvial toe.
    """
    rng = np.random.default_rng(38041)
    S = survey
    sites = cKDTree(list(SITES.values()))
    trails = cKDTree(np.vstack(list(paths.values()))[:, [0, 2]])
    tiled = np.c_[S.x.ravel(), S.z.ravel()]
    toe = np.clip((S.uv[:,:,0] + .3) * .44, 0, 1)
    shelter = np.clip(.47 - S.normal[:,:,2], .1, 1)
    moisture = np.clip(S.uv[:,:,1], 0, 1)
    water = (moisture > .999) & (S.y < 8.6)
    drainage = np.clip(np.log1p(S.flow) / 7, 0, 1)
    catchment = ndi.gaussian_filter(drainage, .79)
    vigor = np.clip(.6*shelter + .41*toe + .64*catchment + moisture, 0, 1)
    dry = (S.uv[:,:,1] > -1.01) & (S.uv[:,:,0] < 12.) & (S.slope < .62)
    bare = (~S.boundary) | ~dry | water
    # Broad disturbances. Keep grading clear even if fill compaction was
    # not encoded for a local structure or runway end.
    bare |= (S.x > -1508) & (S.x < -1020) & (S.z > -564) & (S.z < 1396)
    for yard in PLAN["yards"]:
        a, _, b = yard["anchor"]
        radius = np.hypot(*yard["pad"])*.5 + 8
        bare |= np.hypot(S.x-a, S.z-b) < radius
    def distance(tree):
        return tree.query(tiled, distance_upper_bound=120)[0].reshape(S.y.shape)
    road = distance(S.road)
    bare |= (road < 15) | (distance(S.lots) < 52) | (distance(S.special) < 23)
    hotspot = np.maximum(np.exp(-distance(sites)**2 / 1080), np.exp(-distance(trails)**2 / 98))
    # Drainage, aspect, slope and altitude structure the plant communities.
    scatter = (.009 + .13*catchment**2 + .24*moisture + .048*toe + .79*hotspot)
    scatter *= np.clip(1.25-S.y/490, .6, 1)*vigor
    hubs = np.argwhere((rng.uniform(size=S.y.shape) < scatter) & ~bare)
    hz, hx = hubs.T
    n = rng.poisson(3 + hotspot[hz,hx]*16 + 6*moisture[hz,hx])
    flat = np.repeat(np.c_[S.x[hz,hx],S.z[hz,hx]] + rng.uniform(-4,4,(len(n),2)), n, axis=0)
    offsets = rng.standard_normal(flat.shape)*rng.uniform(.65, 3., (len(flat),1))
    p = flat + offsets
    i, j = np.rint(p/8 + 325).astype(int).T
    keep = ~bare[j,i] & (trails.query(p)[0] > 1.04) & (sites.query(p)[0] > 1.36)
    p, i, j = p[keep], i[keep], j[keep]
    near, index = cKDTree(list(PANS.values())).query(p)
    beds = S.sample(np.array(list(PANS.values())))
    depth = beds[index] - S.sample(p)
    wet = (moisture[j,i] > .24) | ((near < 14) & (depth > -.81))
    # Leave scoured through-routes free of the taller plants.
    r = rng.random(len(p))
    kind = np.select([r < .21, r < .44, r < .65, r < .81], [0,1,2,3], default=4)
    kind[(kind == 0) & (shelter[j,i] < .34)] = 1
    kind[wet & (kind <= 1)] = 5
    kind[(near < 19) & (depth > -.42) & (kind != 4)] = 5
    kind[(near < 19) & (depth > -.12)] = 5
    size = rng.uniform(.48, 1.18, len(p)) * (.79 + .34*vigor[j,i])
    # Keep the warm lips coarser than the sheltered wet centre.
    rims = []
    for a,b in PANS.values():
        offsets = rng.normal(0, 8, size=(860,2))
        bank = offsets + [a,b]
        rise = S.sample(bank)-S.sample(np.array([[a,b]]))[0]
        rims.append(bank[(rise>.217)&(rise<.68)&(np.abs(offsets).max(axis=1)<17)][::2])
    rim = np.vstack(rims)
    p = np.vstack((p,rim))
    size = np.r_[size,rng.uniform(.23,.81,len(rim))]
    kind = np.r_[kind,rng.choice([4,5],len(rim),p=[.61,.39])]
    # No desert shrubs under the roof. Loose colluvium in the shade.
    under = (abs(p[:,0]-1232)<7) & (abs(p[:,1]-1304)<12)
    kind[under] = 4
    size[under] *= .68
    # Flood scour leaves open cuts with a dense fringe of seedling cohorts.
    # Do this after the established plants so their positions and scale survive.
    recruits, species, scales = understory(S, bare, trails, sites, road, catchment,
                                           moisture, vigor, hotspot)
    p = np.vstack((p, recruits))
    kind = np.r_[kind, species]
    size = np.r_[size, scales]
    heights = S.sample(p) - size*.043
    angles = rng.uniform(-np.pi, np.pi, len(p))
    groups = np.c_[kind, np.floor(p / 126)].astype(int)
    order = np.lexsort(groups.T[::-1])
    groups = groups[order]
    data = np.column_stack((xyz(p, heights), angles, size))[order]
    splits = np.flatnonzero(np.any(np.diff(groups, axis=0), axis=1)) + 1
    # The seed and kind order are independent of loot, wildlife and AI.
    for indices in np.split(np.arange(len(order)), splits):
        if len(indices) < 3:
            continue
        k = groups[indices[0],0]
        t = data[indices]
        stream.write(bytes([k+1]))
        c, s = np.cos(t[:,3])*t[:,4], np.sin(t[:,3])*t[:,4]
        zero = np.zeros_like(s)
        block(stream, np.c_[c,zero,s,t[:,0],zero,t[:,4],zero,t[:,1],-s,zero,c,t[:,2]].astype("<f4"))
    stream.write(bytes([0]))
    print("Habitat candidates", np.bincount(kind), "in", len(splits)+1, "spatial groups")


def clearance(survey, paths):
    """Exclude existing dry shrubs from new wet beds and the walking strip.

    Key removals by their original transform, so a different delivery cannot
    silently apply the old index to a shrub elsewhere.
    """
    src = io.BytesIO(b"".join(gzip.decompress((LAND/f"river_bend_{i}.gz").read_bytes())
                               for i in range(PLAN["chunks"])))
    def skip_mesh():
        for _ in range(4):
            src.seek(struct.unpack("<I", src.read(4))[0], 1)
    for _ in range(3):
        skip_mesh()
    for _ in range(struct.unpack("<I",src.read(4))[0]):
        skip_mesh()
    pans = cKDTree(list(PANS.values()))
    beds = survey.sample(np.array(list(PANS.values())))
    trail = cKDTree(np.vstack(list(paths.values()))[:,[0,2]])
    groups = {}
    n = 0
    while code := src.read(1)[0]:
        transforms = array(src,12)
        n += 1
        if code not in (2,3,4,6):
            continue
        p = transforms[:,[3,11]].astype(float)
        d, nearest = pans.query(p)
        in_wet = (d<19) & (transforms[:,7]<beds[nearest]+.41)
        in_cave = (abs(p[:,0]-1232)<6) & (abs(p[:,1]-1304)<13)
        removed = np.nonzero(in_wet | in_cave | (trail.query(p)[0]<1.64))[0]
        if len(removed):
            groups[n] = np.c_[removed,p[removed]].tolist()
    return groups


def build():
    survey = Survey()
    pans = survey.pans()
    atlas, paths = trail_atlas(survey)
    poles = feeder(survey)
    stream = io.BytesIO()
    manifest = dict(pans=pans, feeder=poles, paths=paths, clear=clearance(survey,paths))
    block(stream, np.frombuffer(json.dumps(manifest, separators=(",",":")).encode(), dtype="u1"))
    block(stream, atlas)
    for name in ("window", "cut"):
        ledge(name, survey, stream)
    populate(survey, paths, stream)
    assert stream.tell() < 24 * 1024**2, "Godot wash buffer exceeded"
    return gzip.compress(stream.getvalue(), compresslevel=9, mtime=0)


def delivered():
    with gzip.open(LAND / "river_bend_washes.gz") as stream:
        meta = json.loads(stream.read(struct.unpack("<I",stream.read(4))[0]))
        for _ in range(9):  # Footpath raster and two mesh payloads
            stream.read(struct.unpack("<I",stream.read(4))[0])
        cells = []
        while kind := stream.read(1)[0]:
            a = array(stream,12)
            cells.append(np.column_stack((a[:,3],a[:,11], np.full(len(a),kind-1))))
        assert not stream.read()
    return meta, np.vstack(cells)


def verify(payload):
    assert payload == (LAND / "river_bend_washes.gz").read_bytes(), "stale or different wash delivery"
    print(len(payload), hashlib.sha256(payload).hexdigest(), "identical recomputation")
    survey = Survey()
    meta, plants = delivered()
    xy = plants[:,:2]
    print("delivered",len(xy),np.bincount(plants[:,2].astype(int)))
    print("cleared",sum(len(v) for v in meta["clear"].values()),"in",len(meta["clear"]),"groups")
    measured = [tree.query(xy)[0].min() for tree in (survey.road, survey.lots, survey.special)]
    assert np.all(np.array(measured) > [9, 46, 17])
    assert np.all(plants[(abs(xy[:,0]-1232)<7)&(abs(xy[:,1]-1304)<12),2] == 4)
    print("minimum plant buffers, road / lots / stops and insertion or exit points", np.round(measured, 2))
    for name, path in meta["paths"].items():
        path = np.array(path)
        assert cKDTree(path[:,[0,2]]).query(xy)[0].min() > 1.
        assert abs(path[:,1] - survey.sample(path[:,[0,2]])).max() < .001
        print("clear path",name,len(path))
    poles = np.array(meta["feeder"])
    print("poles",len(poles),"total span",np.linalg.norm(np.diff(poles[:,:3],axis=0),axis=1).sum())
    # Test all three conductors at 25 samples per span against the DEM.
    yaw = np.radians(poles[:,3])
    side = np.c_[np.sin(yaw),np.zeros(len(yaw)),np.cos(yaw)]
    for offset in [-1.49, 0, 1.49]:
        endpoints = poles[:,:3] + offset*side
        a,b = endpoints[:-1],endpoints[1:]
        t = np.linspace(0,1,25)[None,:,None]
        line = a[:,None,:]*(1-t)+b[:,None,:]*t
        distance = np.linalg.norm(a-b,axis=1)[:,None]
        line[:,:,1] += (10.358 if offset else 11.028) - distance*.112*t[0,:,0]*(1-t[0,:,0])
        line = line.reshape(-1,3)
        gap = np.min(line[:,1]-survey.sample(line[:,[0,2]]))
        assert gap > 5.
        print("wire clearance",offset,round(float(gap),3))
    for kind, point in [("road",survey.road.data[1]),("building",survey.lots.data[5]),
                        ("outside cordon",[2560,2560])]:
        try:
            survey.clear([point],8)
        except AssertionError:
            print("unsafe",kind,"correctly rejected",point)
        else:
            raise AssertionError(kind)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify", action="store_true", help="compare and test the delivered layer without modifying it")
    if parser.parse_args().verify:
        verify(build())
    else:
        (LAND / "river_bend_washes.gz").write_bytes(build())
