"""Convert one reviewed survey candidate to city_plan coordinates without issuing a lot.

load_cary() reads the held-out proposal with the Python standard library. Use
the GIS environment from fit_site to recheck or shorten individual rectangles.
All distances are metres and Y is absolute outside local building frames.
"""
from __future__ import annotations

import argparse
from copy import deepcopy
from itertools import pairwise
import json
from math import atan2, cos, degrees, dist, isfinite, radians, sin
from pathlib import Path

from . import allocation
from .city_plan import world
from .plan import digest
from .streets_check import RECEIPT, file_hash, read, require, verify_streets

STUDY = allocation.DOCS / "fit_sites.json"
CARY = allocation.DOCS / "cary_frames.json"
GROUP = "Cary at 13th"
USAGE = "Held-out review only. No authorized buildings, routes or census entries."


def position(frame, rectangle, floor):
    """Orient +X to the viewer's right and +Z outwards, independently of ring order."""
    from . import fit_site as fit
    x,z = frame.points([rectangle.shift,-fit.FRONT])
    return dict(origin=[round(float(x),6),floor,round(float(z),6)],
                yaw=round(-degrees(atan2(frame.axis[1],frame.axis[0])),7))


def footprint(p, depth):
    w = p["width"]*.5
    return [world(p,x,z) for x,z in ((-w,0),(w,0),(w,-depth),(-w,-depth))]


def trim(r, width, depth):
    """Keep the selected center and facade plane fixed. Only accept subrectangles."""
    from . import fit_site as fit
    w = fit.number(r.width) if width is None else width
    d = r.depth if depth is None else depth
    for name,v,limit in (("width",w,fit.number(r.width)),("depth",d,r.depth)):
        require(type(v) in (int,float) and isfinite(v) and 3<v<=limit,
                f"{name} must exceed 3 m and fit the selected {limit:g} m span")
    if (w,d)==(fit.number(r.width),r.depth):
        return r
    return fit.Rectangle(r.shift-w*.5,r.shift+w*.5,d)


def ground(surface, p, points, floor):
    """Use the rounded city_plan polygon and every clipped triangle vertex."""
    import shapely as sh
    from . import fit_site as fit
    shape = sh.Polygon(points)
    _,ys,pieces = surface.clip(shape)
    require(shape.is_valid and shape.difference(sh.union_all(pieces)).area<=.0001,
            "missing support for proposed level")
    corners = [surface.height(*v) for v in points]
    a,b,c,d = corners
    depth = dist(points[0],points[3])
    return dict(terrain_m=fit.vector((ys.min(),ys.max())), corners_y_m=fit.vector(corners),
                rise_per_m_x=fit.number((b+c-a-d)/(2*p["width"])),
                rise_per_m_inward=fit.number((c+d-a-b)/(2*depth)),
                floor_clearance_m=fit.vector((floor-ys.max(),floor-ys.min())))


def approach(roads, p, raw):
    """Recheck the surveyed door ray in the rounded Godot frame at the real portal."""
    import numpy as np
    import shapely as sh
    from . import fit_site as fit
    x = raw["offset_m"]
    angle = radians(p["yaw"])
    axis = np.array([cos(angle),-sin(angle)])
    normal = np.array([sin(angle),cos(angle)])
    # Recover the wall face exactly as in lots.approach, from the center
    # of a 300 mm wall in the door's local axes.
    face = np.array(p["origin"])[::2]+x*axis
    gap = roads.corridor(p["parcel_id"],face,normal,p["site"]["frontage"])
    require(isinstance(gap,dict) and gap["road"]==raw["road"],"screened approach moved off road")
    frame = fit.Frame(p["site"]["edge"],face+normal*fit.FRONT,axis,normal,())
    t = roads.landing(p["parcel_id"],frame,0.,raw["length_m"],gap["gap_m"])
    require(t is not None,"landing fails in rounded frame")
    ys,peak,_,_,_ = t
    length,start = raw["length_m"],raw["landing_m"]
    floor = p["origin"][1]
    delta = floor-raw["drop_m"]-ys
    require(peak<=floor+.12 and delta.max()<=.02 and raw["drop_m"]/(length-start)<=.55,
            "apron fails toe or grade in rounded frame")
    path = sh.LineString([face-.45*normal,face+(gap["gap_m"]-.26)*normal])
    sweep = path.buffer(fit.CLEAR,cap_style="flat")
    _,ground_y,parts = roads.surface.clip(sweep)
    require(roads.g.aoi.covers(sweep) and not roads.obstacles(p["parcel_id"],sweep) and
            ground_y.max()<=floor+.12 and sweep.difference(sh.union_all(parts)).area<=.0001,
            "unsupported or blocked door corridor")
    centers = sh.get_coordinates(path.segmentize(.1))
    distances = (centers-face)@normal
    levels,missing = roads.surface.sample(centers)
    slope = np.clip((distances-start)/(length-start),0,1)
    walk = np.where(distances>length,levels,np.maximum(levels,floor-raw["drop_m"]*slope))
    max_step = np.abs(np.diff(walk)).max()
    require(not missing.max() and max_step<=.12,"excessive step at approach")

    def xyz(xz, y):
        return [round(float(xz[0]),6),float(y),round(float(xz[1]),6)]

    curb = face+gap["gap_m"]*normal
    return dict(raw, gap_m=gap["gap_m"], toe_m=fit.vector((delta.min(),delta.max())),
                max_walk_step_m=fit.number(max_step),
                span_m=fit.TOE*2, standard_slope=raw["kind"]=="slab",
                door_xz_m=[x,-.15], landing_xz_m=[x,start*.5],
                landing_xyz=xyz(world(p,x,start*.5),floor),
                ray_xyz=[xyz(face,floor),xyz(curb,roads.surface.height(*curb))])


class _Study:
    """Read the planning sheet and check its underlying survey before any selection."""

    def __init__(self):
        inputs = allocation.read_inputs()
        briefs,_ = allocation.allocate(*inputs)
        receipt = read(STUDY)
        self.boundary = inputs[1]["id"]
        require(receipt["schema"]=="puas-richmond-fit-study/1" and
                receipt["boundary_id"]==self.boundary==read(RECEIPT)["boundary"] and
                receipt["sites_sha256"]==inputs[0]["sites_sha256"] and
                receipt["proposal_sha256"]==file_hash(allocation.OUTPUT) and
                allocation.sheet(briefs)==allocation.OUTPUT.read_text() and
                receipt["streets_sha256"]==file_hash(RECEIPT) and not receipt["conflicts"],
                "refresh survey or resolve planning conflicts before selecting a frame")
        self._briefs = {b["site"]:b for b in briefs}
        self._rows = {r["site"]:r for r in receipt["sites"]}
        self._sites = {s["osm_id"]:s for s in inputs[2]["sites"]}
        self.licensing = inputs[2]["licensing"]
        require(len(receipt["sites"])==len(self._rows)==200 and self._briefs.keys()==self._rows.keys(),
                "incomplete candidate list")

    def cary(self):
        selected = {k:v for k,v in self._briefs.items() if v["group"]==GROUP}
        require(len(selected)==20,"incomplete Cary study group")
        allocation.check_window(GROUP,list(selected.values()))
        return selected


class SiteFrames(_Study):
    """Keep one checked terrain index in memory across a batch of proposals."""

    def __init__(self):
        from . import fit_site as fit
        super().__init__()
        self.roads = fit.Streets()

    def resolve(self, osm_id, *, width=None, depth=None, upper_rise=4.2):
        """Use the selected rectangle or a smaller centered span.

        depth limits the entire fit. The returned depth is always the real
        street level depth. A split site's additional depth is never passed
        to a single-level Storey. A 300 mm slab and 80 mm terrain margin
        inform the optional rear extension screen.
        """
        import numpy as np
        import shapely as sh
        from . import fit_site as fit
        require(type(upper_rise) in (int,float) and isfinite(upper_rise) and upper_rise>0,
                "invalid rise for upper floor")
        require(osm_id in self._briefs,"outside the reviewed proposal")
        site = self._sites[osm_id]
        require(not site["exclude"] and not site["conflicts"],"unresolved site")
        roads = self.roads
        row,_ = fit.study(roads,site,self._briefs[osm_id])
        require(row==self._rows[osm_id],"stale selected candidate "+osm_id)
        require("candidate" in row,", ".join(row["issues"]) or "no selected candidate")
        frame = fit.outward(site)
        polygon = roads.originals[osm_id]
        candidates = fit.alternatives(fit.rectangles(frame.local(polygon)))
        selected = candidates[row["candidate"]]
        r = trim(selected,width,depth)
        _,_,levels = fit.options(roads.surface,r.footprint(frame),r,frame)
        entry = row["entry"]
        if row["access"]!="inaccessible":
            if r is not selected:
                entry,_,_ = fit.scan(roads,site,frame,r,levels)
            require(entry,"no screened approach at the requested dimensions")
        front,floor = (entry["level_depth_m"],entry["floor_y_m"]) if entry else levels[0]
        edge = site["footprint_xz"][frame.edge:frame.edge+2]
        reverse = bool(np.subtract(*edge)@frame.axis>0)
        p = dict(position(frame,r,floor),parcel_id=osm_id,review_only=True,radius=0,
                 survey_sha256=digest(site),width=width if width is not None else fit.number(r.width),
                 depth=front,level_depth_m=front,total_depth_m=r.depth,
                 site=dict(id=osm_id,fixture=False,boundary_id=self.boundary,edge=frame.edge,
                           raw_edge_xz=deepcopy(edge),frontage=deepcopy(site["front"]),
                           reversed=reverse,shift_m=round(r.shift,8),setback_m=fit.FRONT,
                           front_segments=list(frame.merged)))
        points = p["site"]["footprint"] = footprint(p,front)
        outline = footprint(p,r.depth)
        shape = sh.Polygon(outline)
        require(polygon.covers(shape) and roads.g.aoi.covers(shape) and
                not shape.intersects(roads.g.paved) and not roads.obstacles(osm_id,shape),
                "rounded plan conflicts with neighboring lot or street")
        p["grade"] = ground(roads.surface,p,points,floor)
        require(p["grade"]["floor_clearance_m"][0]>=.07999,"street floor too low")
        p["entry"] = approach(roads,p,entry) if entry else None
        p["returns"] = roads.returns(osm_id,frame,r)
        bridges = [s.key for s in roads.g.streets if s.elevated and s.strip.intersects(shape)]
        split = front<r.depth
        complete = ground(roads.surface,p,outline,levels[0][1]) if split else p["grade"]
        clearance = floor+upper_rise-.30-complete["terrain_m"][1]
        minimum = round(levels[0][1]+.30-floor,6)
        p["upper_extension"] = dict(required=split,feasible=split and not bridges and upper_rise>=minimum,
            rise_m=upper_rise,depth_m=fit.number(r.depth-front),floor_y_m=round(floor+upper_rise,6),
            full_depth_floor_y_m=levels[0][1],footprint=outline,bridge_review=bridges,
            clearance_under_slab_m=fit.number(clearance),minimum_rise_m=minimum)
        issues = []
        if entry and entry["kind"]=="stair":
            issues.append("stair design")
        if entry and entry["length_m"]>3:
            issues.append("extended approach")
        if r.width<3.9 or r.depth<8:
            issues.append("shallow or narrow plan")
        if split:
            issues.append("split floor")
            if not p["upper_extension"]["feasible"]:
                issues.append("upper extension blocked")
        if complete["floor_clearance_m"][1]>1.8:
            issues.append("undercroft review")
        if r.area/polygon.area<.65:
            issues.append("secondary mass review")
        if bridges:
            issues.append("bridge clearance")
        if row["cross_street"] and not any(isinstance(v,dict) and v["street"]==row["cross_street"]
                                           for v in p["returns"].values()):
            issues.append("corner return unresolved")
        p["issues"] = issues
        p["proposal"] = _proposal(self._briefs[osm_id])
        p["party_walls"] = _walls(p,self._sites)
        return p


def _proposal(brief):
    return {k:brief[k] for k in ("district","group","family","proposed_storeys","proposed_access",
                                   "need","corner_review","repeat_review","shared_edge")}


def _projection(wall,a,b,half,depth):
    """Overlap along a nominal wall and the signed transverse gap at both ends."""
    side = wall in ("west","east")
    sign = -1 if wall in ("rear","west") else 1
    start,end = (-depth,0) if side else (-half,half)
    face = sign*half if side else (-depth if wall=="rear" else 0)
    (u,v),(x,y) = sorted((a[::-1],b[::-1]) if side else (a,b))
    lo,hi = max(start,u),min(end,x)
    if lo>=hi:
        return None
    gaps = [sign*(v+(y-v)*(t-u)/(x-u)-face) for t in (lo,hi)]
    return dict(interval_m=[round(lo,6),round(hi,6)], overlap_m=round(hi-lo,6),
                end_gaps_m=[round(g,6) for g in gaps])


def _walls(p,sites):
    """One record per exact common survey segment of at least two metres."""
    site = p["site"]
    angle = radians(p["yaw"])
    c,s = cos(angle),sin(angle)
    ox,_,oz = p["origin"]

    def local(point):
        x,z = point[0]-ox,point[1]-oz
        return [round(c*x-s*z,6),round(s*x+c*z,6)]

    result = []
    for owner in p["proposal"]["shared_edge"].split():
        edges = {frozenset((tuple(a),tuple(b))):i for i,(a,b) in
                 enumerate(pairwise(sites[owner]["footprint_xz"]))}
        for i,(a,b) in enumerate(pairwise(sites[p["parcel_id"]]["footprint_xz"])):
            k = frozenset((tuple(a),tuple(b)))
            if k not in edges or dist(a,b)<2:
                continue
            u,v = local(a),local(b)
            sign = -1 if site["reversed"] else 1
            nx,nz = sign*(u[1]-v[1]),sign*(v[0]-u[0])
            wall = max(dict(west=-nx,east=nx,front=nz,rear=-nz).items(),key=lambda e:e[1])[0]
            result.append(dict(owner=owner,owner_edge=edges[k],edge=i,wall=wall,local_xz=[u,v],
                               ground=_projection(wall,u,v,p["width"]/2,p["depth"]),
                               full_depth=_projection(wall,u,v,p["width"]/2,p["total_depth_m"])))
    require({r["owner"] for r in result}==set(p["proposal"]["shared_edge"].split()),
            "party wall owner missing")
    return result


def _sources():
    here = Path(__file__).resolve().parent
    paths = [STUDY, RECEIPT, allocation.PHOTOS, allocation.OUTPUT]
    paths += [allocation.DATA / name for name in ("program.json","sites.json","boundary.json")]
    paths += [here / name for name in ("allocation.py","site_frame.py","fit_site.py","streets_audit.py")]
    return {path.relative_to(allocation.ROOT).as_posix():file_hash(path) for path in paths}


def snapshot(study):
    """Replay the twenty held-out placements only. No building, geometry or gameplay IDs."""
    frames = {k:study.resolve(k) for k in study.cary()}
    return dict(schema="puas-richmond-frame-study/1",group=GROUP,usage=USAGE,review_only=True,
                boundary_id=study.boundary,inputs=_sources(),licensing=study.licensing,
                records_sha256=digest(frames),frames=frames)


def _check_frame(p,row,brief,source):
    """Reconstruct the signed frame and match the checked planning record without GIS."""
    key = row["site"]
    site = p["site"]
    ring = source["footprint_xz"]
    edge = ring[row["edge"]:row["edge"]+2]
    reverse = sum(a*d-b*c for (a,b),(c,d) in pairwise(ring))>0
    (x,z),(u,v) = edge[::-1] if reverse else edge
    angle = atan2(v-z,u-x)
    shift,back = site["shift_m"],site["setback_m"]
    anchor = [(x+u)/2+shift*cos(angle)+back*sin(angle),
              (z+v)/2+shift*sin(angle)-back*cos(angle)]
    raw = row["entry"]
    y = raw["floor_y_m"] if raw else row["primary_floor_y_m"]
    depth = raw["level_depth_m"] if raw else row["depth_m"]
    require("id" not in p and "schema" not in p and p["review_only"] is True and
            p["parcel_id"]==site["id"]==key and p["survey_sha256"]==digest(source) and
            site["fixture"] is False and site["frontage"]==source["front"] and
            site["edge"]==row["edge"] and site["raw_edge_xz"]==edge and
            site["front_segments"]==row["front_segments"] and site["reversed"] is reverse and
            p["proposal"]==_proposal(brief) and p["returns"]==row["returns"] and
            set(row["issues"])<=set(p["issues"]), "mismatched site "+key)
    require(abs(shift-row["shift_m"])<.000006 and back==row["setback_m"] and
            dist(p["origin"][::2],anchor)<.000001 and p["origin"][1]==y and
            p["yaw"]==round(-degrees(angle),7) and p["width"]==row["width_m"] and
            p["radius"]==0 and p["depth"]==p["level_depth_m"]==depth and
            p["total_depth_m"]==row["depth_m"] and site["footprint"]==footprint(p,depth),
            "mismatched placement "+key)
    up = p["upper_extension"]
    require(up["required"]==(depth<row["depth_m"]) and
            up["footprint"]==footprint(p,row["depth_m"]) and up["rise_m"]==4.2 and
            up["full_depth_floor_y_m"]==row["primary_floor_y_m"] and
            up["feasible"]==(up["required"] and not up["bridge_review"] and
                              up["rise_m"]>=up["minimum_rise_m"]) and
            p["grade"]["floor_clearance_m"][0]>=.07999 and
            abs(p["grade"]["floor_clearance_m"][0]+p["grade"]["terrain_m"][1]-y)<.00002,
            "mismatched ground or upper floor "+key)
    e = p["entry"]
    require(bool(e)==bool(raw)==(row["access"]!="inaccessible"),"mismatched entry "+key)
    if not e:
        return
    a,b = e["ray_xyz"]
    x = e["offset_m"]
    require(all(e[k]==v for k,v in raw.items() if k not in ("toe_m","gap_m","max_walk_step_m")) and
            abs(e["gap_m"]-raw["gap_m"])<.00002 and dist(e["toe_m"],raw["toe_m"])<.0001 and
            e["door_xz_m"]==[x,-.15] and e["landing_xz_m"]==[x,e["landing_m"]*.5] and
            e["landing_xyz"][::2]==world(p,*e["landing_xz_m"]) and e["landing_xyz"][1]==y and
            a[::2]==world(p,x,0) and a[1]==y and b[::2]==world(p,x,e["gap_m"]) and
            e["max_walk_step_m"]<=.12 and e["toe_m"][1]<=.02, "mismatched approach "+key)


def _checked(record):
    study = _Study()
    verify_streets()
    frames = record["frames"]
    require(record["schema"]=="puas-richmond-frame-study/1" and record["review_only"] is True
            and record["group"]==GROUP and record["usage"]==USAGE and
            record["boundary_id"]==study.boundary and record["licensing"]==study.licensing and
            record["inputs"]==_sources(),"stale or unverified frame study")
    require(digest(frames)==record["records_sha256"],"changed frame study")
    require(frames.keys()==study.cary().keys(),"wrong Cary roster")
    for key,p in frames.items():
        _check_frame(p,study._rows[key],study._briefs[key],study._sites[key])
        require(p["site"]["boundary_id"]==study.boundary and
                p["party_walls"]==_walls(p,study._sites),"mismatched boundary or wall "+key)
    return frames


def load_cary():
    """Return verified, review-only frames keyed by the full OSM ID. No GIS imports."""
    return _checked(read(CARY))


if __name__=="__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    actions = parser.add_mutually_exclusive_group()
    actions.add_argument("--write",action="store_true",help="replace the frame study after GIS checks")
    actions.add_argument("--replay",action="store_true",help="repeat GIS tests and compare the frames")
    args = parser.parse_args()
    if args.write or args.replay:
        candidate = snapshot(SiteFrames())
        _checked(candidate)
        if args.write:
            CARY.write_text(json.dumps(candidate,allow_nan=False,indent=2,ensure_ascii=False)+"\n",
                            encoding="utf-8")
        else:
            require(candidate==read(CARY),"stale GIS frame study")
    print(f"{len(load_cary())} held-out frames for {GROUP}. {USAGE}")
