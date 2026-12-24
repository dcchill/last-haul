"""Re-screen a controlled opening on a surveyed wall beyond the radio cordon."""
from copy import deepcopy
from math import isfinite

from .plan import require
from .city_plan import world


def survey(study,frame,x):
    from . import fit_site as fit, site_frame
    from shapely import Point
    key=frame["parcel_id"]
    source=study._sites[key]
    require(frame["proposal"]["proposed_access"]=="conditional" and frame["entry"]
            and type(x) in (int,float) and isfinite(x)
            and abs(x)+1.02<=frame["width"]/2,"controlled entrance lacks full apron clearance")
    # Limit the entrance scan to a 2.04 m strip about this one jamb axis.
    # The building rectangle, story datum, and placement stay unchanged.
    axis=frame["site"]["shift_m"]+x
    strip=fit.Rectangle(axis-1.02001,axis+1.02001,frame["depth"])
    levels=[(frame["depth"],frame["origin"][1])]
    raw,_,_=fit.scan(study.roads,source,fit.outward(source),strip,levels)
    require(raw and raw["kind"]=="slab","no supported radio approach on this facade")
    raw["offset_m"]=x
    result=deepcopy(frame)
    e=result["entry"]=site_frame.approach(study.roads,result,raw)
    require(e["road"]==frame["entry"]["road"] and e["length_m"]>=1.15
            and min(study.roads.g.aoi.boundary.distance(Point(world(frame,x,z)))
                    for z in (0.,1.,e["length_m"]))>=18.25,"radio cordon crosses threshold")
    return result
