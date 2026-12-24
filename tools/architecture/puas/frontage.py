"""Resolve measured frontage runs and blind party-wall intervals, before fitting a recipe.

Use original survey edges, including short returns and split segments. These
are wall constraints on mapped outlines. No OSM building becomes an instance.
"""
from itertools import pairwise
from math import dist, isfinite
import argparse
import json

if __package__:
    from . import allocation, parcel
else:
    import allocation, parcel

EPS = parcel.EPS
OUTPUT = allocation.DOCS/"frontages.json"


def spans(a, b, neighbors):
    """Return non-overlapping blocked intervals in metres along directed AB."""
    length = dist(a,b)
    if length <= EPS:
        raise ValueError("degenerate facade run")
    intervals = []
    for key, points in neighbors:
        for c,d in pairwise(points):
            if parcel._shared(a,b,c,d) <= EPS:
                continue
            start,end = sorted(length * parcel._project(a,b,p)[1] for p in (c,d))
            intervals.append((start,end,key))
    result = []
    for start,end,key in sorted(intervals):
        if result and start < result[-1][1] - EPS:
            raise ValueError("more than one footprint at the same wall station")
        if result and start - result[-1][1] <= EPS and result[-1][2] == key:
            result[-1][1] = end
        else:
            result.append([start,end,key])
    return result


def check_opening(run, center_m, width_m, jamb_m):
    """Consume full rough-opening width. A fitting cannot pierce a party wall."""
    if not all(isfinite(v) for v in (center_m,width_m,jamb_m)) or width_m <= 0 or jamb_m < 0:
        raise ValueError("invalid opening dimensions")
    reach = width_m/2+jamb_m
    left,right = center_m-reach,center_m+reach
    if left < 0 or right > run["length_m"]:
        raise ValueError("jamb outside wall")
    for start,end,key in run["blind_m"]:
        if left < end and right > start:
            raise ValueError(f"opening or jamb crosses party wall with {key}")


def walls(site, others):
    """Separate the run containing the entry ray from returns and back walls."""
    ring = site["footprint_xz"]
    if ring[0] != ring[-1] or site["holes"]:
        raise ValueError("open ring or courtyard requires separate inner returns")
    parcel._ring(ring[:-1],site["osm_id"])
    front = site["front"]
    origin,curb = (front[p][::2] for p in ("wall_xyz","curb_xyz"))
    # Positive u faces the observer's right, along the wall as seen from the road.
    x,z = curb[0]-origin[0],curb[1]-origin[1]
    u = z/dist(origin,curb),-x/dist(origin,curb)
    def local(p):
        dx,dz = p[0]-origin[0],p[1]-origin[1]
        return dx*u[0]+dz*u[1], -dx*u[1]+dz*u[0]
    runs = []
    street = []
    for i,(a,b) in enumerate(pairwise(ring)):
        length = dist(a,b)
        l,r = sorted((local(a),local(b)))
        faces = (r[0]-l[0]) > .98*length and max(abs(l[1]),abs(r[1])) < .15
        blocked = spans(a,b,others)
        if faces:
            if blocked:
                raise ValueError(f"street wall covered by neighbor {blocked}")
            street.append((l[0],r[0],i))
        runs.append(dict(edge=i,start_xz=a,end_xz=b,length_m=round(length,5),front=faces,
                         blind_m=[[round(p,5),round(q,5),key] for p,q,key in blocked]))
    street.sort()
    if not street or not street[0][0] < 0 < street[-1][1] or any(
            abs(b-c)>EPS for (_,b,_),(c,_,_) in pairwise(street)):
        raise ValueError("separate facade runs require a corner or stepped recipe")
    return runs


def compile_study():
    source = allocation.read_inputs()
    briefs,_ = allocation.allocate(*source)
    program,boundary,survey,_ = source
    sites = {s["osm_id"]:s for s in survey["sites"]}
    group = program["study_windows"][0]
    row = [b for b in briefs if b["group"] == group and sites[b["site"]]["front"]["road"] == "way/47969575"]
    row.sort(key=lambda b:b["wall_x"])
    records = []
    for b in row:
        key = b["site"]
        site = sites[key]
        others = [(k,s["footprint_xz"]) for k,s in sites.items() if k!=key]
        runs = walls(site,others)
        if records:
            last = records[-1]["site"]
            if not any(k == last for wall in runs for _,_,k in wall["blind_m"]):
                raise ValueError(f"broken frontage between {last} and {key}")
        records.append(dict(site=key,study=b["family"],wall_xyz=site["front"]["wall_xyz"],
                            curb_xyz=site["front"]["curb_xyz"],runs=runs))
    if not records:
        raise ValueError("missing Main Street study")
    return dict(schema="puas-richmond-frontage/1",boundary_id=boundary["id"],licensing=survey["licensing"],
                road="way/47969575",usage="Constraints only. No fitted lots or issued city buildings.",
                wall_rise_m=round(records[-1]["wall_xyz"][1]-records[0]["wall_xyz"][1],3),
                curb_rise_m=round(records[-1]["curb_xyz"][1]-records[0]["curb_xyz"][1],3),
                frontage_m=round(sum(r["length_m"] for s in records for r in s["runs"] if r["front"]),3),
                sites=records)


def verify():
    study = compile_study()
    if study != json.loads(OUTPUT.read_text(encoding="utf-8")):
        raise ValueError("stale East Main wall intervals")
    return study


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write",action="store_true")
    if parser.parse_args().write:
        OUTPUT.write_text(json.dumps(compile_study(),indent=2,allow_nan=False)+"\n",encoding="utf-8")
    record = verify()
    print(len(record["sites"]),record["frontage_m"],record["wall_rise_m"],record["curb_rise_m"])
