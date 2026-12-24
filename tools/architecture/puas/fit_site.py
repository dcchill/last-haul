"""Survey-only floor and entrance feasibility for Richmond's 200 study addresses.

This tool emits no game plans or geometry. Read the full checked survey and
Godot surface packet. Never promote an entry to an installed property here.
"""
from __future__ import annotations

import argparse
from collections import Counter
from dataclasses import dataclass
from math import atan2, ceil, degrees
from time import perf_counter
import json

import numpy as np
import shapely as sh

from . import allocation
from .streets import Ground, PACKAGE
from .streets_audit import RECEIPT, Surface, file_hash, packet, read, require

OUTPUT = allocation.DOCS / "fit_sites.json"
# Design allowances for ranking. The final fit always uses actual issued geometry.
FRONT = .25
RETURN = .15
TOE = .92
CLEAR = .42
LENGTHS = np.arange(.75, 5.001, .25)
RUN = .32


def number(x):
    return round(float(x), 5)


def vector(values):
    return [number(v) for v in values]


@dataclass(frozen=True)
class Frame:
    edge: int
    center: np.ndarray
    axis: np.ndarray
    out: np.ndarray
    merged: tuple[int, ...]

    def points(self, uv):
        return np.asarray(uv) @ np.stack([self.axis, self.out]) + self.center

    def local(self, geom):
        return sh.transform(geom, lambda pts: (pts-self.center) @ np.stack([self.axis, self.out]).T)

    def area(self, left, back, right, front):
        return sh.Polygon(self.points([(left, front), (right, front), (right, back), (left, back)]))


def outward(site):
    """Match the ray origin to an original edge, respecting either ring order.

    The original ray follows the enclosing rectangle. It need not be
    perpendicular to the mapped facade. Keep only consecutive, straight
    segments in this run, excluding parallel but recessed wings.
    """
    ring = np.asarray(site["footprint_xz"], dtype=float)
    front = site["front"]
    mark = np.array(front["wall_xyz"])[::2]
    target = np.array(front["curb_xyz"])[::2]-mark
    edges = np.diff(ring, axis=0)
    lengths = np.linalg.norm(edges, axis=1)
    polygon = sh.Polygon(ring, site["holes"])
    require(np.array_equal(ring[0],ring[-1]) and np.isfinite(ring).all() and
            polygon.is_valid and polygon.area > 0 and (lengths > 0).all() and
            np.linalg.norm(target) > 0, "invalid outline or survey direction")
    axis = edges / lengths[:,None]
    if polygon.exterior.is_ccw:
        axis = -axis
    outward = axis[:,::-1]*[-1,1]
    error = sh.distance(sh.linestrings(np.stack([ring[:-1],ring[1:]],axis=1)), sh.Point(mark))
    facing = outward @ target / np.linalg.norm(target)
    candidates = np.flatnonzero((error<=.002) & (facing>.5))
    require(len(candidates), "unresolved outward segment")
    i = int(max(candidates, key=lambda k:(facing[k],lengths[k],-k)))
    center = ring[i:i+2].mean(axis=0)
    off = np.abs((ring-center) @ outward[i])
    run = [i]
    for direction in (-1,1):
        k = (i+direction)%len(lengths)
        while (k not in run and max(off[k:k+2])<=.012 and
               float(outward[k] @ outward[i]) > .9999):
            run.append(k)
            k = (k+direction)%len(lengths)
    return Frame(i, center, axis[i], outward[i], tuple(sorted(run)))


@dataclass(frozen=True)
class Rectangle:
    left: float
    right: float
    depth: float

    @property
    def width(self):
        return self.right - self.left

    @property
    def shift(self):
        return (self.left+self.right)/2

    @property
    def area(self):
        return self.width*self.depth

    def footprint(self, frame, depth=None):
        return frame.area(self.left,-FRONT-(depth or self.depth),self.right,-FRONT)


def rectangles(shape, step=.5):
    """Generate inset candidates anchored at the frontage in its own frame.

    Sweep each straight edge event from both sides and intersect the surviving
    intervals at increasing trial depths. This retains multiple possibilities
    after a notch. A final containment test catches any skipped sliver.
    """
    require(step>0 and shape.is_valid, "invalid sweep input")
    inset = shape.buffer(-RETURN,join_style="mitre")
    if inset.is_empty:
        return []
    x0,z0,x1,_ = inset.bounds
    cuts = -sh.get_coordinates(inset)[:,1]-FRONT
    regular = np.arange(0,-z0-FRONT,step)
    probes = np.unique(np.r_[regular, cuts-.0001, cuts+.0001])
    depths = probes[(probes>=0)&(probes<-z0-FRONT)]
    if not len(depths):
        return []
    lines = np.empty((len(depths),2,2))
    lines[:,:,0] = [x0-1,x1+1]
    lines[:,:,1] = -depths[:,None]-FRONT
    intersections = sh.intersection(sh.linestrings(lines),inset)
    present = [(x0,x1)]
    result = []
    sh.prepare(inset)
    for depth, sections in zip(depths,intersections):
        if sections.is_empty:
            break
        pieces = [p.bounds[::2] for p in sh.get_parts(sections) if p.length > 0]
        present = [(max(a,c),min(b,d)) for a,b in present for c,d in pieces
                   if min(b,d)-max(a,c)>=2.65]
        if not present:
            break
        if depth<5:
            continue
        for a,b in present:
            r = Rectangle(number(a+.025),number(b-.025),number(depth))
            if inset.covers(sh.box(r.left,-FRONT-r.depth,r.right,-FRONT)):
                result.append(r)
    return sorted(result,key=lambda r:(-r.area,-r.width,abs(r.shift),r.left))


def alternatives(rects):
    """Retain deep, wider and shorter options without rewarding tiny entrance-only fits."""
    if not rects:
        return []
    options = [rects[0]]
    for wanted in (.84,.64):
        for r in rects:
            if (r.area>=.55*rects[0].area and (r.depth <= wanted*rects[0].depth or
                    r.width > options[-1].width+1.25) and r not in options):
                options.append(r)
                break
    return options


class Streets:
    """Use every mapped blocker, including exteriors outside the 200-site study."""
    def __init__(self):
        self.surface = Surface()
        self.g = g = Ground()
        keys = [s["osm_id"] for s in read(PACKAGE/"geometry/buildings.json")["buildings"]]
        self.originals = dict(zip(keys,g.outlines,strict=True))
        signals = [sh.Point(x,z).buffer(.16) for kind,x,_,z,*_ in
                   read(packet("streets_fittings.json")) if kind=="signal"]
        self.block_ids = keys+["signal"]*len(signals)
        self.blockers = sh.STRtree(g.outlines+signals)
        self.roads = sh.STRtree([s.strip for s in g.streets])

    def obstacles(self, key, area):
        return sorted({self.block_ids[i] for i in self.blockers.query(area,predicate="intersects")
                       if self.block_ids[i]!=key})

    def corridor(self, key, at, normal, named=None):
        """First corridor crossing determines access, even for a disallowed road."""
        ray = sh.LineString([at,at+30*normal])
        hits = self.roads.query(ray,predicate="intersects")
        if not len(hits):
            blockers = self.obstacles(key,ray.buffer(CLEAR,cap_style="flat"))
            return "blocked by "+blockers[0] if blockers else "no street"
        origin = sh.Point(at)
        distance, road, ix = min((origin.distance(ray.intersection(self.g.streets[i].strip)),
                                  self.g.streets[i].key, i) for i in hits)
        street = self.g.streets[ix]
        if distance < .4:
            return "at curb"
        path = sh.LineString([at,at+normal*(distance-.26)])
        sweep = path.buffer(CLEAR,cap_style="flat")
        if not self.g.aoi.covers(sweep):
            return "boundary"
        obstacles = self.obstacles(key,sweep)
        if obstacles:
            return "blocked by "+obstacles[0]
        if (street.motorway or street.kind in ("trunk","trunk_link","primary_link") or
                street.record["category"]!="road" or
                any(street.record["structure"].get(k) for k in ("layer","tunnel","ford","bridge"))):
            return "restricted "+road
        if named and road!=named["road"]:
            prefix = "other segment " if street.record["name"]==named["street"] else "cross street "
            return prefix+road
        s = street.line.project(sh.Point(at+distance*normal))
        tangent = np.subtract(street.line.interpolate(s+1).coords[0],
                              street.line.interpolate(max(0,s-1)).coords[0])
        if not np.linalg.norm(tangent) or abs(tangent@normal)>.342*np.linalg.norm(tangent):
            return "oblique "+road
        if sweep.intersects(self.g.paved):
            return "crosses pavement"
        return dict(road=road,street=street.record["name"],gap_m=number(distance))

    def returns(self,key,frame,r):
        result = {}
        for label,x,z,n in (("rear",r.shift,-FRONT-r.depth,-frame.out),
                            ("left",r.left,-FRONT-r.depth*.5,-frame.axis),
                            ("right",r.right,-FRONT-r.depth*.5,frame.axis)):
            result[label] = self.corridor(key,frame.points([x,z]),n)
        return result

    def landing(self,key,frame,x,length,gap):
        face = frame.points([x,-FRONT])
        toe = face+length*frame.out
        point = sh.LineString([toe-TOE*frame.axis, toe+TOE*frame.axis])
        ramp = frame.area(x-TOE,-FRONT,x+TOE,length-FRONT)
        if (not enough_walk(length,gap) or not self.g.aoi.covers(ramp) or ramp.intersects(self.g.paved)
                or self.obstacles(key,ramp)):
            return None
        _, edge, _ = self.surface.clip(point)
        if np.ptp(edge)>.14:
            return None
        end = face+(gap-.26)*frame.out
        route = sh.LineString([face,end])
        walk = route.buffer(CLEAR,cap_style="flat")
        _,ground,clips = self.surface.clip(walk)
        if walk.difference(sh.union_all(clips)).area > .0001:
            return None
        return edge,ground.max(),sh.get_coordinates(route.segmentize(.1)),ramp,walk


def enough_walk(length, gap):
    return gap>=length+(.48 if length<=3. else 1.55)


def slope(y, low, high, length):
    """Separate a standard sloping slab from a review requiring stair geometry."""
    if y<high or high-low>.14:
        return None
    drop = ceil((y-low+.021)*1000)/1000
    if drop<=length*RUN:
        return "slab",drop,0.
    landing = .9
    if drop <= .55*(length-landing) and drop>=.30:
        return "stair",drop,landing
    return None


def options(surface,fp,r,frame):
    _,y,_ = surface.clip(fp)
    low, high = float(y.min()),float(y.max())
    grades = []
    for depth in dict.fromkeys((r.depth,12.,8.,5.)):
        if depth>r.depth or (depth!=r.depth and depth>r.depth-3.5):
            continue
        peak = high if depth==r.depth else surface.clip(r.footprint(frame,depth))[1].max()
        floor = ceil((peak+.08)*1000)/1000
        if grades and grades[-1][1] <= floor+.05:
            continue
        grades.append((depth,floor))
    return low,high,grades


def scan(roads,site,frame,r,levels):
    """Rank with cheap point probes. Confirm the finite-width apron and aisle on actual triangles."""
    key = site["osm_id"]
    xs = np.linspace(r.left+1.02,r.right-1.02,min(39,ceil((r.width-2.04)/.5)+1))
    ring = np.array(site["footprint_xz"])
    spans = (ring[np.array(frame.merged)[:,None]+[0,1]]-frame.center) @ frame.axis
    rays = {}
    reasons = Counter()
    for x in xs:
        if not spans.min()+TOE<=x<=spans.max()-TOE:
            reasons["recessed wing"] += 1
            continue
        ray = roads.corridor(key,frame.points([x,-FRONT]),frame.out,site["front"])
        if isinstance(ray,str):
            reasons[ray] += 1
        elif ray["gap_m"] < LENGTHS[0]+.48:
            reasons["short walk"] += 1
        else:
            rays[x] = ray
    coords = [(x,l) for x in rays for l in LENGTHS if enough_walk(l,rays[x]["gap_m"])]
    probes = [(x+dx,l-FRONT) for x,l in coords for dx in (-TOE,0.,TOE)]
    ranked = []
    if probes:
        values,missing = roads.surface.sample(frame.points(probes))
        for ix,(x,l) in enumerate(coords):
            sl = slice(3*ix,3*ix+3)
            if missing[sl].max():
                reasons["missing ground"] += 1
                continue
            low,high = values[sl].min(),values[sl].max()
            for i,(depth,floor) in enumerate(levels):
                fit = slope(floor,low,high,l)
                if not fit:
                    continue
                kind,drop,start = fit
                # Prefer the whole depth, then smaller changes to ground level,
                # with curb space and a setback from both party walls.
                score = (kind=="stair",i,l>3.,drop/(l-start)+.045*abs(x-r.shift)/r.width
                         +.032/(rays[x]["gap_m"]-l),abs(x-r.shift),x,l)
                ranked.append((score,x,l,i))
    if rays and not ranked:
        reasons["grade or crossfall"] += len(rays)
    for score,x,l,i in sorted(ranked):
        route = rays[x]
        test = roads.landing(key,frame,x,l,route["gap_m"])
        if not test:
            reasons["apron or footway"] += 1
            continue
        ys,peak,path,ramp,walk = test
        depth,floor = levels[i]
        fit = slope(floor,ys.min(),ys.max(),l)
        if not fit or peak>floor+.12:
            reasons["grade or crossfall"] += 1
            continue
        kind,drop,start = fit
        stations = (path-frame.points([x,-FRONT])) @ frame.out
        terrain,gaps = roads.surface.sample(path)
        steps = np.where(stations>l,terrain,
                         np.maximum(terrain,floor-drop*np.clip((stations-start)/(l-start),0,1)))
        rise = np.abs(np.diff(steps)).max()
        if gaps.max() or rise>.12:
            reasons["walk step"] += 1
            continue
        result = dict(**route,kind=kind,offset_m=number(x-r.shift),length_m=number(l),landing_m=start,
                      drop_m=number(drop),toe_m=vector([floor-drop-ys.max(),floor-drop-ys.min()]),
                      slope=number(drop/(l-start)),floor_y_m=floor,level_depth_m=depth,
                      max_walk_step_m=number(rise))
        return result, reasons, (ramp,walk)
    return None,reasons,()


def rank(row):
    """An unobstructed primary entry outranks a larger footprint needing a custom route."""
    access = row.get("entry")
    tier = 0 if not access else int(access["kind"]=="stair")
    if row["access"]!="inaccessible" and not access:
        tier=2
    cost = -row["coverage"]
    if access:
        # Giving up more than a fifth of a wing warrants considering
        # a split storey. Long projecting steps also consume sidewalk.
        cost += .20*(access["level_depth_m"]<row["depth_m"]) + .05*(access["length_m"]>3)
    return tier, cost, row["relief_m"], row["edge"]


def study(roads,site,brief):
    key = site["osm_id"]
    base = dict(site=key,group=brief["group"],family=brief["family"],access=brief["proposed_access"],
                street=brief["street"],cross_street=brief["corner_review"])
    polygon = roads.originals[key]
    require(polygon.equals_exact(sh.Polygon(site["footprint_xz"],site["holes"]),1e-7),
            "survey outline changed "+key)
    if site["holes"]:
        return dict(**base,issues=["courtyard requires inner returns"]),()
    try:
        frame = outward(site)
    except ValueError as exc:
        return dict(**base,issues=[str(exc)]),()
    choices = []
    for index,r in enumerate(alternatives(rectangles(frame.local(polygon)))):
        footprint = r.footprint(frame)
        if (not polygon.covers(footprint) or not roads.g.aoi.covers(footprint) or
                footprint.intersects(roads.g.paved) or roads.obstacles(key,footprint)):
            continue
        low,high,grades = options(roads.surface,footprint,r,frame)
        access,reasons,external = scan(roads,site,frame,r,grades)
        issues = []
        if not access and base["access"]!="inaccessible":
            issues.append("no screened entrance")
        if base["access"]=="inaccessible":
            access = None
        if access and access["kind"]=="stair":
            issues.append("stair design")
        if access and access["length_m"]>3:
            issues.append("extended approach")
        if r.width<3.9 or r.depth<8:
            issues.append("shallow or narrow plan")
        if access and access["level_depth_m"]<r.depth:
            issues.append("split floor")
        if grades[0][1]-low>1.8:
            issues.append("undercroft review")
        if r.area/polygon.area < .65:
            issues.append("secondary mass review")
        if any(s.elevated and s.strip.intersects(footprint) for s in roads.g.streets):
            issues.append("bridge clearance")
        returns = roads.returns(key,frame,r)
        if base["cross_street"] and not any(
                isinstance(v,dict) and v["street"]==base["cross_street"] for v in returns.values()):
            issues.append("corner return unresolved")
        reviewed = dict(**base,edge=frame.edge,front_segments=list(frame.merged),candidate=index,
                        yaw=number(-degrees(atan2(frame.axis[1],frame.axis[0]))),
                        shift_m=number(r.shift),setback_m=FRONT,width_m=number(r.width),depth_m=r.depth,
                        coverage=number(r.area/polygon.area),terrain_m=vector([low,high]),
                        relief_m=number(high-low),primary_floor_y_m=grades[0][1],
                        entry=access,returns=returns,issues=issues,
                        rejected=dict(sorted(reasons.items())))
        reserved = (footprint,) if base["access"]=="inaccessible" else (footprint,*external)
        choices.append((reviewed,reserved))
        # No narrower rectangle can improve on the best primary fit in its tier.
        if rank(reviewed)[0]==0 and rank(reviewed)[1]==-reviewed["coverage"]:
            break
    if not choices:
        return dict(**base,issues=["no checked rectangle"]),()
    selected, reserved = min(choices,key=lambda item:rank(item[0]))
    if len(choices)>1:
        selected["alternatives"] = [dict(depth_m=row["depth_m"],width_m=row["width_m"],
                coverage=row["coverage"],issues=row["issues"],entry=row["entry"])
                for row,_ in choices if row is not selected]
    return selected,reserved


def conflicts(ids,reservations):
    """Keep primary footprints and approach slabs private. Foot traffic can share a path."""
    tree = sh.STRtree([sh.union_all(items) for items in reservations])
    result = []
    for i,j in tree.query(tree.geometries,predicate="intersects").T:
        if i>=j:
            continue
        for a,u in enumerate(reservations[i]):
            for b,v in enumerate(reservations[j]):
                if (a!=2 or b!=2) and u.intersects(v):
                    result.append([ids[i],ids[j],["floor","ramp","walk"][a],["floor","ramp","walk"][b]])
    return sorted(result)


def summary(rows):
    terms = [v for r in rows for v in r.get("returns",{}).values()]
    blocked = lambda v:isinstance(v,str) and v.startswith("blocked")
    return dict(count=len(rows),rectangles=sum("width_m" in r for r in rows),
                approaches=sum(bool(r.get("entry")) for r in rows if r["access"]!="inaccessible"),
                closed=sum(r["access"]=="inaccessible" for r in rows),
                adjusted=sum(bool(r.get("candidate")) for r in rows),
                standard_grade=sum((r.get("entry") or {}).get("kind")=="slab" for r in rows),
                center_rays=dict(total=len(terms),clear=sum(isinstance(v,dict) for v in terms),
                                 blocked=sum(blocked(v) for v in terms),
                                 blocked_rear=sum(blocked(r["returns"]["rear"]) for r in rows if "returns" in r)),
                corners=sum(bool(r["cross_street"]) for r in rows),
                other_segments=sum(any(k.startswith("other segment") for k in r.get("rejected",{})) for r in rows),
                cross_streets=sum(any(k.startswith("cross street") for k in r.get("rejected",{})) for r in rows),
                review=dict(sorted(Counter(s for r in rows for s in r["issues"]).items())))


def report():
    inputs = allocation.read_inputs()
    briefs,_ = allocation.allocate(*inputs)
    require(len(briefs)==200 and allocation.sheet(briefs)==allocation.OUTPUT.read_text(),
            "review proposal.csv before screening")
    sites={s["osm_id"]:s for s in inputs[2]["sites"]}
    roads = Streets()
    results = [study(roads,sites[b["site"]],b) for b in briefs]
    records,shapes = zip(*results)
    groups = {g:summary([r for r in records if r["group"]==g]) for g in inputs[0]["study_windows"]}
    return dict(schema="puas-richmond-fit-study/1",usage="Planning only. No authorized buildings or game routes.",
                boundary_id=inputs[1]["id"],proposal_sha256=file_hash(allocation.OUTPUT),
                streets_sha256=file_hash(RECEIPT),sites_sha256=inputs[0]["sites_sha256"],
                licensing=inputs[2]["licensing"],parameters=dict(front_m=FRONT,side_m=RETURN,apron_m=2*TOE,
                walk_m=2*CLEAR,max_run_m=number(max(LENGTHS)),max_grade=RUN),
                summary=summary(records),windows=groups,
                conflicts=conflicts([r["site"] for r in records],shapes),sites=list(records))


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write",action="store_true",help="Replace only the planning report.")
    args=parser.parse_args()
    start=perf_counter()
    result=report()
    if args.write:
        OUTPUT.write_text(json.dumps(result,indent=2,allow_nan=False,ensure_ascii=False)+"\n",encoding="utf-8")
    else:
        require(result==read(OUTPUT),"stale fit study")
    print(result["summary"],result["windows"],len(result["conflicts"]),"cross-lot conflicts")
    print(f"{perf_counter()-start:.2f} s")
