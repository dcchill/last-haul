"""A bowed trade hall with a configurable second lease above the dispatch yard.

Photo 30 informs the stall covers, photo 55 the riveted seats, and 02 the
street wall. Every survey must leave space for both the side collectors and
the full rear cart apron. A landlocked site requires a different dock.
"""
from copy import deepcopy
import re
from .city_plan import Storey,validate
from .market_hall import exchange
from . import market_furnish
from .plan import require

TRADES={
    "garden":([["seed","fruit"],["canning","cider"]],
        "Growers rented tables before the early train. The dispatch office has the last weights from a delivery of apples."),
    "cooperative":([["bread","pots"],["coffee","grain"]],
        "A mill cooperative shared the upper bid room with a potter. The wash station still has a delivery waiting for collection."),
    "stores":([["spice","cider"],["brooms","seed"]],
        "Dry goods dealers sublet the back rooms. A handcart was left at the old bonded store when the clerk stopped taking orders."),
    "pantry":([["canning","grain"],["bread","pots"]],
        "An evening market sold bagged meal and jars of fruit. Porters left their collection slips in the old trading office.")
}


def broker_floor(p):
    w,d=p["width"]/2,p["depth"]
    z=p["market"]["service"]
    p["depth"]=7.50
    u=Storey(p,"factors",3.619)
    p["depth"]=d
    p["volumes"][-1]["rect"][1::2]=[-d,z]
    for r in p["walls"][-4:]:
        r["z"]+=z
    u.room("publishers","office",[-w+.3,-d+.3,-1.25,z-.3],False)
    u.room("exchange","records",[-1.03,-d+.3,w-2.40,z-.3],False)
    u.room("stairhead","landing",[w-2.18,-d+.3,w-.3,z-.3],False)
    for wall,at,src,dst in (("dealing",-1.03,"exchange","publishers"),
                            ("stairleaf",w-2.18,"stairhead","exchange")):
        u.wall(wall,"east",at,z-3.75,6.90,.22)
        u.cut(wall,wall,dst,-d+1.122,0,1.153,2.16,"door","sealed",src)
    for key,l,r in (("publishers",-w+.53,-1.5),("exchange",-.8,w-2.591)):
        n=max(2,round((r-l)/3.22))
        pitch=(r-l)/n
        for i in range(n):
            axis=l+(i+.5)*pitch
            u.cut(f"{key}_dock_{i}","rear",key,axis,.923,min(1.738,pitch*.55),1.794)
            u.cut(f"{key}_rail_{i}","front",key,axis,1.493,min(1.763,pitch*.561),1.216)
    u.cut("stair_daylight","east","stairhead",z-5.94,1.419,1.261,1.424)
    u.cut("press_daylight","west","publishers",z-3.78,.952,1.937,1.81)
    p["market"]["extra"]=3.619
    p["stairs"][0]["floors"].append("factors")


def program(frame,brief):
    require(frame["proposal"]["family"]=="market_hall" and
            frame["proposal"]["proposed_access"]=="partial" and brief["parcel"]==frame["parcel_id"]
            and frame["proposal"]["proposed_storeys"] in (2,3)
            and set(brief)<={"id","title","trade","seed","parcel","fit","bays","history"}
            and re.fullmatch("[A-Za-z &'.-]{3,24}",brief["title"])
            and brief["trade"] in TRADES,"invalid trading floor")
    w,d=frame["width"],frame["depth"]
    e=frame["entry"]
    raised=brief.get("fit",{}).get("flight",False)
    require(e and ((raised and e["kind"]=="stair") or
            (not raised and e["kind"]=="slab" and not e["landing_m"] and e["standard_slope"])) and
            18.3<=w<=24 and 18.5<=d<=24.0 and w/2-abs(e["offset_m"])>=1.0 and
            frame["level_depth_m"]==frame["total_depth_m"]==d and frame["radius"]==0,
            "unsupported exchange site or entry")
    party={}
    for n in frame["party_walls"]:
        if n["ground"] and n["wall"] in ("west","east") and min(n["ground"]["end_gaps_m"])<1.5:
            require(min(n["ground"]["end_gaps_m"])>=.15,"oversailing party wall")
            party[n["wall"]]=n["owner"]
        elif n["ground"]:
            require(min(n["ground"]["end_gaps_m"])>=(2.115 if n["wall"]=="rear" else 1.5),
                    "no exposed cart yard or side walk")
    p={k:deepcopy(frame[k]) for k in ("site","origin","yaw","parcel_id","survey_sha256","width","depth","radius")}
    p.update(schema="puas/2",id=brief["id"],review_only=True,fixture=False,condition="",
             rooms=[],volumes=[],floors=[],openings=[],walls=[],fixtures=[],searches=[],objectives=[],overrides={},
             spawn=[e["offset_m"],-e["drop_m"],e["length_m"]+.26],
             aprons=[dict(portal="entry",span=e["span_m"],length=e["length_m"],drop=e["drop_m"])])
    if raised:
        from .site_flight import flight
        p["aprons"]=[flight(e)]
    exchange(p,brief.get("bays"),deepcopy(frame["grade"]["floor_clearance_m"]))
    vendors,story=TRADES[brief["trade"]]
    p.update(title=brief["title"],seed=brief["seed"],trade=brief["trade"],
             history=brief.get("history",story))
    p["market"].update(sign=brief["title"].upper(),tenants=deepcopy(vendors[:p["market"]["bays"]]))
    if frame["proposal"]["proposed_storeys"]==3:
        broker_floor(p)
    # The rear cart dock still needs daylight. Close all lights against the
    # neighboring shops, including both floors of the raised broker wing.
    p["party"]=party
    p["openings"]=[o for o in p["openings"] if o["a"]!="exterior" or o["wall"] not in party]
    market_furnish.fit(p)
    return validate(p)


def views(p):
    w,d=p["width"]*.5,p["depth"]
    t=p["spawn"][0]
    m=p["market"]
    a,z=m["cart"],m["service"]
    q=1 if t>0 else -1
    ht=8.743 if "extra" not in m else 11.96
    drop=-p["spawn"][1]
    y=1.58-drop
    poses={
        "front":[1.27,y,w*1.382,0,4.052,-.43,66],
        "street":[q*(w+6.273),y,w*.92,t*.511,3.956,-1.423,71],
        "approach":[t-q*2.756,y,3.533,t,1.913,-.116,67],
        "threshold":[t,y+.107,2.483,t-q*.411,1.515,-1.366,71],
        "west":[-w-max(d*.735,ht),1.636,-d*.771,-w,ht*.395,-d*.452,69],
        "east":[w+max(d*.735,ht),1.255,-d*.165,w,ht*.393,-d*.545,69],
        "rear":[-4.2,.731,-d-max(w*1.386,ht),-.914,ht*.471,-d,69],
        "roof":[-w-2.6,23.354,11.618,-.467,3.327,-d*.447,62],
        "dock":[a+2.528,.821,-d-4.412,a,1.351,-d-.167,64],
        "market":[0,1.59,-1.52,0,1.633,z,72],
        "return":[0,1.625,z+.617,-4.78,2.378,-2.48,73],
        "truss":[-7.12,1.62,-1.73,-.75,5.82,-8.76,78],
        "cart":[a,1.631,z-.976,-w+2.38,1.206,-d+2.34,72],
        "wash":[.096,1.616,z-.973,1.523,1.161,-d+2.92,73],
        "dispatch":[4.613,1.61,z-1.032,3.306,1.237,-d+2.797,71],
        "register":[5.021,1.612,-d+1.726,3.628,1.127,-d+1.837,68],
        "cartons":[-w+1.966,1.634,-d+1.47,-w+.718,1.18,-d+1.72,71],
        "pantry":[-1.303,1.617,-d+2.842,-2.87,1.10,-d+2.779,68],
        "ledger":[w-4.335,1.635,z-1.199,w-2.899,1.138,z-1.302,69]
    }
    apron=p["aprons"][0]
    if "steps" in apron:
        landing=apron["landing"]
        poses["threshold"]=[t,1.614,landing-.174,t-q*.411,1.516,-1.697,70]
        poses["approach"]=[t-q*1.879,y,apron["length"]+.528,t,1.723,-.41,71]
        poses["flight"]=[t,1.631-drop*.5,(landing+apron["length"])*.5,t,1.472,-.813,69]
    if next(f["yaw"] for f in p["fixtures"] if f["id"]=="ledger")==180:
        poses["ledger"]=[w-4.592,1.635,z-2.824,w-3.446,1.152,z-.72,69]
        poses["wash"]=[-.625,1.578,z-2.648,1.441,1.106,z-2.087,68]
        poses["packing"]=[a,1.567,z-1.65,-w+.95,1.049,z-2.4,68]
    poses["weights"]=[4.87,1.708,-d+2.26,2.26,1.664,-d+2.014,52]
    for stall in p["fixtures"]:
        if stall["asset"]=="joinery/vendor":
            x,_,v=stall["at"]
            dx,dz=({90:(1.718,.411),-90:(-1.718,.472),0:(-.197,1.643)})[stall["yaw"]]
            poses["stall_"+stall["trade"]]=[x+dx,1.51,v+dz,x,1.231,v,66]
    return poses
