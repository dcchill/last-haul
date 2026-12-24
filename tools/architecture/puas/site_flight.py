"""Survey a raised entrance when a split-level candidate has a full-depth floor.

Use the original parcel, facade and centered rectangle. Re-scan only the
full-height solution. The new approach must still pass every ground test.
"""
from copy import deepcopy
from math import ceil
from .plan import require


def survey(study, frame):
    from . import fit_site as fit, site_frame as site
    key=frame["parcel_id"]
    upper=frame["upper_extension"]
    require(frame["entry"] and upper["required"] and upper["feasible"]
            and not upper["bridge_review"], "no clear raised building pad")
    source=study._sites[key]
    local=fit.outward(source)
    x,w=frame["site"]["shift_m"],frame["width"]/2
    depth=frame["total_depth_m"]
    floor=upper["full_depth_floor_y_m"]
    rect=fit.Rectangle(x-w,x+w,depth)
    raw,_,_=fit.scan(study.roads,source,local,rect,[(depth,floor)])
    require(raw and raw["kind"]=="stair","missing raised approach")
    result=deepcopy(frame)
    result["depth"]=result["level_depth_m"]=depth
    result["origin"][1]=floor
    outline=result["site"]["footprint"]=site.footprint(result,depth)
    require(outline==upper["footprint"],"changed building limits")
    grade=result["grade"]=site.ground(study.roads.surface,result,outline,floor)
    require(grade["floor_clearance_m"][0]>=.07999,"rear slab touches ground")
    result["entry"]=site.approach(study.roads,result,raw)
    result["upper_extension"].update(required=False,feasible=False,depth_m=0,
        floor_y_m=round(floor+upper["rise_m"],6),minimum_rise_m=.3,
        clearance_under_slab_m=fit.number(floor+upper["rise_m"]-.30-grade["terrain_m"][1]))
    result["party_walls"]=site._walls(result,study._sites)
    result["issues"]=[i for i in result["issues"] if i!="split floor"]+["stair design"]
    return result


def flight(entry):
    """Use half-rise contact under each tread, aligned with the sealed landing."""
    length,flat,drop=(entry[k] for k in ("length_m","landing_m","drop_m"))
    count=ceil(drop/.175)
    require(entry["kind"]=="stair" and .9<=flat<length and drop<=.55*(length-flat)
            and 2<=count<=17 and .267<=(length-flat)/count<=.426,
            "arrival needs a different flight")
    return dict(portal="entry",span=entry["span_m"],length=length,landing=flat,drop=drop,steps=count)
