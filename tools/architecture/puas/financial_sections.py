"""Check proposed Financial District sections against the clipped street surface.

Run with the survey interpreter. The output is evidence for designing a
retained podium. It cannot be dispatched as a playable site program.
"""
from __future__ import annotations

import argparse
from itertools import pairwise
import json
from math import ceil, floor

from . import site_frame
from .city_plan import world
from .plan import digest, require


OUTPUT=site_frame.STUDY.parent/"studies"/"financial_sections.json"
OFFICE="way/263127150"
CHAMBERS="way/113038421"
RISE=4.84


def grid(length, cells, *, centered=False):
    return [round(length*(i/cells-(.5 if centered else 0)),6) for i in range(cells+1)]


def measured(frame,surface,rect):
    """Allow all terrain triangle vertices within this envelope to affect the sill."""
    import shapely as sh
    l,b,r,f=rect
    require(l<r and b<f,"invalid foundation bay")
    outline=sh.Polygon([world(frame,u,v) for u,v in ((l,b),(r,b),(r,f),(l,f))])
    _,heights,pieces=surface.clip(outline)
    require(outline.is_valid and outline.difference(sh.union_all(pieces)).area<=.0001,
            "unsupported foundation bay")
    # Never let report rounding raise a minimum or lower a maximum.
    return [floor(heights.min()*1000)/1000,ceil(heights.max()*1000)/1000]


def schedule(frame,surface):
    """Preserve the full ground rectangle. Only the two studied profiles have designs."""
    key=frame["parcel_id"]
    office=key==OFFICE
    family="office_slab" if office else "civic_chambers"
    q=frame["proposal"]
    rise=frame["upper_extension"]["rise_m"]
    w,d=frame["width"],frame["depth"]
    e=frame["entry"]
    grade=frame["grade"]
    require(key in (OFFICE,CHAMBERS) and q["family"]==family and q["proposed_access"]=="conditional"
            and q["proposed_storeys"]==(8 if office else 4) and frame["site"]["id"]==key
            and not frame["site"]["fixture"] and frame["review_only"] and not frame["radius"]
            and q["group"]=="Bank and Governor","unreviewed section")
    require(e and e["kind"]=="slab" and e["road"]==frame["site"]["frontage"]["road"]
            and e["offset_m"]>0 and e["toe_m"][1]<=.02 and e["slope"]<=.32
            and frame["origin"][1]==e["floor_y_m"] and e["length_m"]+.4<e["gap_m"],
            "unsupported entry")
    require(d==frame["total_depth_m"]==frame["level_depth_m"] and rise==RISE
            and not frame["upper_extension"]["bridge_review"]
            and not frame["upper_extension"]["required"]
            and set(frame["issues"])<= {"undercroft review","extended approach"}
            and grade["floor_clearance_m"][0]>=.07999
            and (grade["rise_per_m_x"]>.07 if office else grade["rise_per_m_inward"]<-.08),
            "recheck split, undercroft or orientation")
    nx,nz=(8,7) if office else (4,8)
    require(5.83<w/nx<6.22 and 6.1<d/nz<6.74,"changed bay spacing")
    x=grid(w,nx,centered=True)
    depth=grid(d,nz)
    origin=frame["origin"][1]
    bands=[]
    blocked={row["wall"] for row in frame["party_walls"] if row["ground"]}
    require(blocked==({"rear"} if office else set()),"changed party wall")
    # The low strip rises away from Main in the slab. In chambers it rises
    # from the service court to Old 14th. Inspect each entire band including
    # both edges. A strip crossing the hill cannot borrow the low corner Y.
    for i in range(8):
        if office:
            rect=[x[i],-d,x[i+1],0]
        else:
            rect=[x[0],-depth[nz-i],x[-1],-depth[nz-i-1]]
        low,high=measured(frame,surface,rect)
        # A raised service landing needs 80 mm margin, a 300 mm slab above
        # it and at least 2.48 m clear. Step on 150 mm increments from grade.
        y=ceil((high+.08)*1000/150)*.15
        height=round(origin-.30-y,4)
        bands.append(dict(rect=rect,terrain_y_m=[low,high],
                          exposed_height_m=round(origin-low,4),
                          buried_to_y_m=round(low-.32,4),
                          service_y_m=round(y,4) if height>=2.48 else None,
                          clear_m=height if height>=2.48 else None))
    # Secondary rooms behind the retaining wall remain sealed. Record where
    # high-level vents can fit without crossing coping or a blind lease line.
    vents=[]
    for wall in ("front","east","rear","west"):
        if wall in blocked:
            continue
        stations=depth if wall in ("east","west") else x
        for i,(a,b) in enumerate(pairwise(stations)):
            inset=.068
            if wall in ("east","west"):
                u=w/2 if wall=="east" else -w/2
                rect=[u-inset,-b,u+inset,-a]
            else:
                z=0 if wall=="front" else -d
                rect=[a,z-inset,b,z+inset]
            low,high=measured(frame,surface,rect)
            # Leave space at the top for the transfer beam and grade curb.
            sill=origin-1.68
            if sill>=high+.31:
                vents.append(dict(wall=wall,bay=i,hill_y_m=high,sill_y_m=round(sill,4),height_m=.734))
    require(any(b["clear_m"] for b in bands) and vents,"no resolved service bay")
    # Keep a two-bay service core independent of the front lobby and of
    # adjacent public rooms. One side takes the enclosed stair, one the lift.
    col,row=(3,2) if office else (1,4)
    core=[x[col],-depth[row+2],x[col+2],-depth[row]]
    storeys=q["proposed_storeys"]
    module=3.823 if office else 4.067
    levels=[round(origin+y,5) for y in (0,*[rise+i*module for i in range(storeys)])]
    return dict(frame_sha256=digest(frame),width_m=w,depth_m=d,levels_and_roof_y_m=levels,
        x_axis_m=x,inward_m=depth,reserved_core_rect_m=core,entry=e,blind_walls=sorted(blocked),
        downhill_bands=bands,possible_vent_bays=vents)


def records(survey):
    records={}
    for key,row in survey._briefs.items():
        if row["family"] not in ("office_slab","civic_chambers") or row["group"]!="Bank and Governor":
            continue
        f=survey.resolve(key,upper_rise=RISE)
        result=dict(family=row["family"],issues=f["issues"],width_m=f["width"],
                    ground_depth_m=f["depth"],depth_m=f["total_depth_m"],
                    minimum_rise_m=f["upper_extension"]["minimum_rise_m"])
        if key in (OFFICE,CHAMBERS):
            result["section"]=schedule(f,survey.roads.surface)
        records[key]=result
    return dict(schema="puas-financial-sections/1",review_only=True,production_credit=0,
                source="USGS and © OpenStreetMap contributors. See ../Survey.md.",
                boundary=survey.boundary,sites=records,sites_sha256=digest(records))


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write",action="store_true")
    args=parser.parse_args()
    result=records(site_frame.SiteFrames())
    if args.write:
        OUTPUT.write_text(json.dumps(result,indent=2,ensure_ascii=False,allow_nan=False)+"\n")
    require(json.loads(OUTPUT.read_text())==result,"stale financial sections")
    for key,value in result["sites"].items():
        if "section" in value:
            section=value["section"]
            print(key,len(section["possible_vent_bays"]),"vent positions",
                  [r["clear_m"] for r in section["downhill_bands"]])
