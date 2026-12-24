"""Road and railway structures on the imported bridge centre lines.

GeoWorld samples bare earth even on bridges. Design deck levels in the same
world frame, respecting the imported layer order and three highway abutments.
"""
from collections import defaultdict
from math import atan2

import numpy as np
import shapely as sh


def xyz(points, y):
    return np.column_stack([points[:,0], np.broadcast_to(y, len(points)), points[:,1]])


def polygons(shape):
    return [p for p in sh.get_parts(shape) if p.geom_type == "Polygon" and p.area > .00001]


class Solids:
    def __init__(self, aoi):
        self.faces = defaultdict(list)
        self.aoi = aoi

    def surface(self, key, points):
        self.faces[key].append(points.reshape(-1,3,3))

    def slab(self, top, side, shape, height, low, high, gap=2.):
        """Closed decks, stringers and flanges clipped to the inner survey edge."""
        for poly in polygons(self.aoi.intersection(shape)):
            poly = sh.orient_polygons(poly.segmentize(gap))
            tris = sh.get_parts(sh.constrained_delaunay_triangles(poly))
            p = sh.get_coordinates(tris).reshape(-1,4,2)[:,:3]
            p[~sh.is_ccw(sh.get_exterior_ring(tris))] = p[~sh.is_ccw(sh.get_exterior_ring(tris)),::-1]
            pts = p.reshape(-1,2)
            y = height(pts)
            self.surface(top, xyz(pts, y + high))
            self.surface(side, xyz(pts, y + low).reshape(-1,3,3)[:,::-1])
            for ring in [poly.exterior,*poly.interiors]:
                u = sh.get_coordinates(ring)
                y = height(u)
                a = xyz(u,y+high)
                b = xyz(u,y+low)
                self.surface(side,np.stack([a[:-1],b[:-1],a[1:],a[1:],b[:-1],b[1:]],axis=1))

    def boxes(self, key, centers, across, widths, depths, heights):
        # Independent local frames, clockwise front faces in Godot.
        centers = np.asarray(centers).reshape(-1,3)
        across = np.asarray(across).reshape(-1,2)
        dx = xyz(across,0)*widths/2
        dz = xyz(np.column_stack([-across[:,1],across[:,0]]),0)*depths/2
        dy = np.broadcast_to([0,heights/2,0],centers.shape)
        verts = np.stack([centers + sx*dx + sz*dz + sy*dy for sy in (-1,1)
                          for sx,sz in [(-1,-1),(1,-1),(1,1),(-1,1)]],axis=1)
        inside = sh.contains_xy(self.aoi,verts[:,:,0],verts[:,:,2]).all(axis=1)
        verts = verts[inside]
        indices = np.array([[4,5,6,7],[3,2,1,0],[4,0,1,5],[5,1,2,6],[6,2,3,7],[7,3,0,4]])
        self.surface(key,verts[:,indices[:,[0,1,2,0,2,3]]])

    def finish(self):
        pieces = []
        for key, parts in self.faces.items():
            faces = np.vstack(parts).astype("float32")
            normals = np.cross(faces[:,2]-faces[:,0],faces[:,1]-faces[:,0])
            length = np.linalg.norm(normals,axis=1)
            good = length > 1e-7
            if not good.any():
                continue
            vertices = faces[good].reshape(-1,3)
            normals = np.repeat(normals[good]/length[good,None],3,axis=0)
            pieces.append((key,vertices,normals,np.zeros((len(vertices),2)),np.arange(len(vertices))))
        return pieces


def grade(ground, kind):
    # Inferred profiles. The public survey has no deck-height measurements.
    if kind == "rail":
        return lambda p: 15.84 - .0085*p[:,1]
    if kind == "ramp":
        return lambda p: 22.32 - .00007*(250.913-145.)**2 - .118*(p[:,1]-250.913)
    lines = [next(s.line for s in ground.streets if s.key == key)
             for key in ("way/601107599", "way/45088311", "way/175298408")]
    approach = sh.STRtree(lines)
    starts = np.array([np.array(line.coords)[[0,1] if i==0 else [-1,-2]] for i,line in enumerate(lines)])
    axis = starts[:,1] - starts[:,0]
    axis /= np.linalg.norm(axis,axis=1)[:,None]
    centers = starts[:,0]
    levels = ground.terrain.sample_y(*centers.T)

    def freeway(p):
        z = p[:,1]
        design = 22.32 - .00007*(z-145.)**2
        near = z < 85.
        if not near.any():
            return design
        # Project lateral station onto the surveyed abutment edge. Preserve its
        # crossfall at the join and ease it out over the first span.
        q = p[near]
        which = approach.nearest(sh.points(q))
        along = axis[which]
        s = np.sum((q-centers[which])*along,axis=1)
        across = q-s[:,None]*along
        initial = ground.terrain.sample_y(*across.T)
        base = levels[which]
        blend = np.clip(s/98.,0,1)
        tangent = base + (design[near]-base)*blend
        tangent += (initial-base)*np.clip(1-s/38.,0,1)
        design[near] = np.maximum(ground.terrain.sample_y(*q.T),tangent)
        return design
    return freeway


def axes(line, distance):
    p = sh.get_coordinates(sh.line_interpolate_point(line,distance))
    a = sh.get_coordinates(sh.line_interpolate_point(line,np.maximum(0.,distance-.05)))
    b = sh.get_coordinates(sh.line_interpolate_point(line,distance+.05))
    right = np.column_stack([(b-a)[:,1],(a-b)[:,0]])
    right /= np.linalg.norm(right,axis=1)[:,None]
    return p, right


def plate(line, shift, width):
    return line.offset_curve(shift, join_style="mitre").buffer(width/2,cap_style="flat",join_style="mitre")


def support_frames(mesh, ground, route, line, height, pier_clearance, piers):
    """Fit bearing shelves below the girder flanges. Never pierce a surface street."""
    count = max(1, round(line.length/25.))
    successes = []
    preferred = (np.arange(count)+.5)*line.length/count
    if route.key == "way/601107599":
        # The northern abutment and Franklin crossing disallow two nominal supports.
        preferred = np.r_[18.,48.,preferred[2:]]
    for nominal in preferred:
        for shift in (0,2,-2,4,-4,6,-6,8,-8,10,-10,12,-12):
            d = nominal+shift
            if d < 3 or d>line.length-3 or (successes and d-successes[-1]<9):
                continue
            center, right = axes(line, np.array([d]))
            p = sh.Point(center[0])
            if not pier_clearance.covers(p) or any(p.distance(sh.Point(q[:2]))<3.1 for q in piers):
                continue
            width = min(1.82,route.width*.37)
            cap = route.width*.86
            top = height(center)[0]-1.38
            floor = ground.height(*center[0])
            if top-floor < 3.5:
                continue
            column_h = top-floor-.46
            mark = xyz(center,floor+column_h*.5-.36)
            mesh.boxes("stem",mark,right,width,1.28,column_h+.72)
            mesh.boxes("stem",xyz(center,floor+.035),right,width+.28,1.55,.64)
            mesh.boxes("stem",xyz(center,top-.51),right,width+.34,1.55,.22)
            mesh.boxes("pier",xyz(center,top-.14),right,cap,1.57,.60)
            mesh.boxes("pier",xyz(center,top+.176),right,cap+.096,1.639,.075)
            for sign in (-1,1):
                bearing = center+right*sign*cap*.317
                mesh.boxes("girder",xyz(bearing,top+.249),right,.49,.68,.13)
            piers.append([*center[0],floor-.3,top-.44,width,1.28,atan2(-right[0,1],right[0,0])])
            successes.append(d)
            break
    stations = [0.,*successes,line.length]
    return len(successes),round(max(np.diff(stations)),2)


def upper(ground):
    sources = [s for s in ground.streets if s.elevated and s.line.intersection(ground.aoi).length > 4.]
    rail_area = sh.union_all([s.strip for s in sources if s.kind=="rail"])
    import json
    from .streets import DATA
    buildings = json.loads((DATA/"sites.json").read_text())["sites"]
    walls = sh.union_all([sh.Polygon(b["footprint_xz"],b["holes"]) for b in buildings])
    clear = ground.aoi.buffer(-6.8).difference(ground.paved.buffer(1.48)).difference(walls.buffer(1.8))
    safe_for_road = clear.difference(rail_area.buffer(1.86))
    sh.prepare(clear)
    sh.prepare(safe_for_road)
    piers, records, packets = [], [], []
    for kind in ["rail","road","ramp"]:
        routes = [s for s in sources if ("rail" if s.kind == "rail" else
                  "ramp" if s.record["structure"]["layer"] == 2 else "road") == kind]
        if not routes:
            continue
        mesh = Solids(ground.aoi)
        height = grade(ground,kind)
        railway = kind == "rail"
        decks = [s.line.buffer(s.width/2,cap_style="flat",join_style="mitre") for s in routes]
        deck = sh.union_all(decks)
        mesh.slab("gravel" if railway else "asphalt","pier",deck,height,-.37,0.,1.35)
        # Two steel rails above sleeper seats. Roads receive a cast traffic barrier.
        if not railway:
            edges = deck.difference(deck.buffer(-.255,join_style="mitre"))
            for edge in sh.get_parts(edges):
                # Leave the abutments and exit throat traversable.
                trim = sh.union_all([sh.Point(x,z).buffer(r) for x,z,r in (
                    (71.95,-33.745,6.6),(84.242,-28.63,5.),(91.94,-26.41,1.78),(73.151,250.913,1.85))])
                rim = edge.difference(trim)
                mesh.slab("pier","pier",rim,height,-.035,.82)
                mesh.slab("granite","pier",rim.buffer(.028),height,.82,.885)
        for route in routes:
            line = route.line.intersection(ground.aoi)
            if line.geom_type != "LineString":
                raise ValueError(f"Split bridge needs separate framing {route.key}")
            girders = np.linspace(-.29*route.width,.29*route.width, max(2,round(route.width/2.45)))
            for shift in girders:
                mesh.slab("girder","girder",plate(line,shift,.143),height,-1.052,-.345)
                mesh.slab("girder","girder",plate(line,shift,.362),height,-1.113,-1.052)
                mesh.slab("girder","girder",plate(line,shift,.367),height,-.457,-.368)
            centers, right = axes(line,np.arange(3.,line.length-2.,5.7))
            mesh.boxes("girder",xyz(centers,height(centers)-.774),right,route.width*.63,.165,.431)
            if railway:
                for shift in (-.752,.752):
                    mesh.slab("rail","rail",plate(line,shift,.114),height,.112,.145)
                    mesh.slab("rail","rail",plate(line,shift,.052),height,.145,.253)
                    mesh.slab("steel","rail",plate(line,shift,.076),height,.253,.301)
                centers, right = axes(line,np.arange(.4,line.length-.1,.635))
                mesh.boxes("tie",xyz(centers,height(centers)+.055),right,2.44,.219,.125)
            count, gap = support_frames(mesh, ground, route, line, height, clear if railway else safe_for_road, piers)
            samples = sh.get_coordinates(line.segmentize(1.))
            y = height(samples)
            projected = ground.terrain.sample_y(*samples.T)
            records.append(dict(way=route.key,structure=kind,layer=route.record["structure"]["layer"],
                                length_m=round(line.length,3), piers=count, longest_support_interval_m=gap,
                                deck_y_m=np.round([min(y),max(y)],3).tolist(),
                                min_centerline_bare_earth_clearance_m=round(float(min(y-projected)),3)))
        packet = mesh.finish()
        for label, p, *_ in packet:
            if not sh.contains_xy(ground.boundary.polygon,p[:,0],p[:,2]).all():
                raise ValueError(f"Bridge escaped {label}")
        packets.append(packet)
    return packets, piers, records
