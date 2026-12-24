"""Survey optional curb work, using the actual frontage edge and rendered terrain.

Each request is a specific part of the street design. Omitting a request leaves
that section clear. Never move an opening or a ramp to make room for street art.
The pilot corner retains its separately authored return on 18th Street.
"""
from math import cos, sin, dist, radians, isfinite
from .city_plan import world
from .plan import digest, require

# Preferred setback from the road, footprint radius and reserve to either side.
PARTS={"forked_maple":(1.03,.724,2.63),"pasture_maple":(1.03,.724,2.81),
       "lamp":(.65,.234,1.58),"bin":(.698,.362,.92),"hoop":(.712,.479,.488),
       "hydrant":(.642,.327,1.018)}
SIZE={"forked_maple":.555,"pasture_maple":.593}


def section(ground,frame,x,z,yaw,span):
    angle=radians(yaw)
    def height(u,v):
        a,b=world(frame,x+u*cos(angle)+v*sin(angle),z-u*sin(angle)+v*cos(angle))
        return ground.height(a,b)-frame["origin"][1]
    center=height(0,0)
    corners=[(u*span,v*span) for u in (-1,1) for v in (-1,1)]
    heights=[height(*c) for c in corners]
    slopes=[sum(c[i]*h for c,h in zip(corners,heights))/(4*span*span) for i in (0,1)]
    err=max(abs(h-center-u*slopes[0]-v*slopes[1]) for (u,v),h in zip(corners,heights))
    require(max(map(abs,slopes))<.14 and err<.044,"uneven grate or curb")
    return round(center,5),[round(s,6) for s in slopes]


def design(frame,items,roads):
    import numpy as np
    import shapely as sh
    angle=radians(frame["yaw"])
    out=np.array((sin(angle),cos(angle)))
    key=frame["parcel_id"]
    placements=[]
    reserved=[]
    require(isinstance(items,list) and items,"empty frontage")
    for request in items:
        require(isinstance(request,dict) and set(request)<={"part","axis","turn","junction"},
                "unsupported verge request")
        kind=request["part"]
        x=request["axis"]
        yaw=request.get("turn",0)
        require(kind in PARTS and all(type(a) in (float,int) and isfinite(a) for a in (x,yaw)),
                "unknown or misplaced curb fitting")
        back,radius,reserve=PARTS[kind]
        require(abs(x)+radius+.36<frame["width"]*.5,"verge reaches beyond frontage")
        if frame["entry"]:
            door=frame["entry"]
            require(abs(door["offset_m"]-x)>door["span_m"]*.5+radius+1.02,"occupied entrance path")
        face=np.array(world(frame,x,0))
        ray=roads.corridor(key,face,out,frame["site"]["frontage"])
        require(isinstance(ray,dict),"street fitting has no frontage")
        z=round(ray["gap_m"]-back,4)
        require(z-radius>=1.918,"insufficient clear walk")
        pos=world(frame,x,z)
        footprint=sh.Point(pos).buffer(radius+.038)
        require(roads.g.aoi.covers(footprint) and not roads.obstacles(key,footprint)
                and not roads.roads.query(footprint,predicate="intersects").size,"obstructed street fitting")
        require(all(dist(pos,xy)>reserve+space for xy,space in reserved),"overlapping street fittings")
        reserved.append((pos,reserve))
        y,slopes=section(roads.surface,frame,x,z,yaw,radius)
        item=dict(kind=kind,at=[x,y,z],yaw=yaw,scale=SIZE.get(kind,1.),slopes=slopes)
        if "junction" in request:
            labels=request["junction"]
            require(kind=="lamp" and isinstance(labels,list) and len(labels)==2 and
                    all(isinstance(s,str) and s.strip() and len(s)<=16 for s in labels),"invalid lamp blades")
            item["junction"]=labels
        placements.append(item)
    return dict(schema="puas-verge/1",parcel=key,frame=digest(frame),requests=items,items=placements)


def bind(p,row):
    verge=row.get("verge")
    if not verge:
        return
    require(verge["schema"]=="puas-verge/1" and verge["frame"]==p["survey_frame"]
            and verge["parcel"]==p["parcel_id"] and len(verge["items"])==len(verge["requests"])>0,
            "stale verge record")
    for item,request in zip(verge["items"],verge["requests"]):
        require(item["kind"] in PARTS and item["kind"]==request["part"]
                and item["at"][0]==request["axis"] and item["yaw"]==request.get("turn",0)
                and item["scale"]==SIZE.get(item["kind"],1.) and len(item["slopes"])==2
                and len(item["at"])==3 and all(map(isfinite,item["at"]+item["slopes"]))
                and item.get("junction")==request.get("junction"),"changed curb fixture")
    p["streetscape"]=verge["items"]
