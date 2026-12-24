"""Sealed lodging courts. Flat-roofed narrow houses use two stair lanterns.

The dining room and an enclosed reception take the public edge. A narrow
former cart yard lights the kitchen windows. The service drop puts the
cellar against the lane. No open service leaf or phantom step at street level.
"""
from math import ceil
import re
from .lodgings import compile_lodging
from .plan import require

USES={
    "rooms":("ROOMS",["WEEKLY","RATES","NO CREDIT","FRONT","BELL"],
             "The canal pilots let the beds by the week. The last boarding keeper bolted the two leaves from outside."),
    "rail":("HOTEL",["TRAINMEN","CHANGE","AT SIX","LEFT BAGS","OFFICE"],
            "An overnight stop for freight crews. The left luggage office was vacated soon after the station closed.")
}


def program(frame,brief):
    if frame['proposal']['proposed_access']=='partial':
        from . import lodging_office
        return lodging_office.program(frame,brief)
    q=frame["proposal"]
    require(q["family"]=="boarding_house" and q["proposed_access"]=="inaccessible"
            and brief["parcel"]==frame["parcel_id"] and not frame["entry"]
            and 3<=q["proposed_storeys"]<=4 and set(brief)<={"id","title","number","trade","seed","parcel","fit","bays","rise","history"}
            and re.fullmatch("[A-Za-z ']{3,16}",brief["title"]) and brief["trade"] in USES
            and type(brief["number"]) is int and 100<=brief["number"]<=9999,
            "unsupported rooming house")
    w,d=frame["width"],frame["depth"]
    require(frame["level_depth_m"]==frame["total_depth_m"]==d and frame["radius"]==0
            and 11.5<=w<=19 and 20.5<=d<=44,
            "boarding house needs a deeper lot or a smaller return")
    grade=frame["grade"]
    wall=frame["site"]["frontage"]
    floor=frame["origin"][1]
    y=floor-wall["wall_xyz"][1]
    steps=ceil(y/.175)
    require(0<steps<=4,"raised site needs a separate terrace")
    available=wall["gap_m"]-.635-.322*(steps-1)
    require(available>=1.05,"short boarding stoop")
    party={}
    for seam in frame["party_walls"]:
        if seam["ground"] and min(seam["ground"]["end_gaps_m"])<1.65:
            require(seam["wall"] in ("east","west"),"missing guest room light")
            party[seam["wall"]]=seam["owner"]
    cat,notice,story=USES[brief["trade"]]
    name=brief["title"].upper()
    fittings=dict(lightwell=True,boots=[round(floor-a,5) for a in grade["corners_y_m"][:2]],
                  lower=[round(floor-a,5) for a in reversed(grade["corners_y_m"][2:])],
                  canopy=round(min(2.426,wall["gap_m"]-.692),5),
                  name=name,category=cat,marquee=name+"     /     "+cat,notice=list(notice))
    s=dict(frame=frame,id=brief["id"],title=brief["title"],history=brief.get("history",story),
           survey=frame["survey_sha256"],levels=q["proposed_storeys"],number=brief["number"],
           seed=brief["seed"],clearance=grade["floor_clearance_m"],street_drop=round(y,5),
           landing=round(min(1.562,available),5),party=party,suites=1,fittings=fittings)
    p=compile_lodging(s,bays=brief.get("bays"),rise=brief.get("rise",3.425))
    occupied=sorted((o["u"]-o["width"]/2,o["u"]+o["width"]/2)
                    for o in p["openings"] if o["run"]=="rooms_1_front")
    candidates=[(b+c)/2 for (_,b),(c,_) in zip(occupied,occupied[1:]) if c-b>=.877 and c<0]
    require(candidates,"no spandrel for projecting sign")
    p["lodging"]["blade"]=round(min(candidates),5)
    p["construction"]="Pressed brick on a stone cellar with a suspended iron canopy and two stair lanterns"
    return p


def views(p):
    if p['access']=='partial':
        from . import lodging_office
        return lodging_office.views(p)
    w,d=p["width"]/2,p["depth"]
    m=p["lodging"]
    h=sum(f["height"] for f in p["floors"])
    a=m["board"]
    x=m["blade"]
    y=1.61-m["drop"]
    grade=sum(m["lower"])/2
    return {
       "front":[-.65,y,max(w*1.56,h*1.04),0,h*.469,0,66],
       "street":[-w-5.55,y,w*.848,-.392,h*.372,-.65,72],
       "approach":[2.611,y,3.416,0,1.711,.11,71],
       "threshold":[-.686,1.61,1.247,.32,1.406,-.11,76],
       "bell":[.727,1.591,.691,.945,1.406,.024,58],
       "weekly":[a+.469,y+.211,1.106,a,1.501,.164,63],
       "blade":[x+6.571,y,4.563,x,5.85,1.018,58],
       "canopy":[-.114,y,3.323,.054,3.011,1.203,70],
       "rear":[-2.262,1.65-grade,-d-max(w*1.61,h*1.096),.183,(h-grade)*.471,-d,67],
       "service":[.971,1.606-grade,-d-2.846,-1.121,-grade*.411,-d,71],
       "east":[w+d*.711,1.644,-d*.128,w,h*.4,-d*.453,73],
       "west":[-w-d*.68,1.612,-d*.801,-w,h*.381,-d*.457,72],
       "roof":[-w-4,h+13.1,7.66,.083,h-.459,-d*.403,63],
       "drain":[-w+1.504,.508-m["boots"][0],1.233,-w+.382,.358-m["boots"][0],.31,59]
    }
