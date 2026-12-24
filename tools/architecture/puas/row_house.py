"""A Franklin Street dressmaker's house and the section study for the Grace rows.

Only the reviewed Franklin frame has an exporter. The wider, split, and
closed plans can be studied without allocating doors or gameplay identifiers.
"""
from math import ceil, isfinite
from .city_plan import Storey, surveyed, validate, require


WAY="way/207711436"
SOURCE="b9d669cb5faedda3763dba9106fd70f1185ee357eeca2fc7fc4d5eb81074cfea"
KEY="franklin_row"


def section(frame, *, rise=3.49, storeys=None):
    """Fit a stair, structural spans, levels and occupancy to a screened site frame.

    Measure interior dimensions after masonry, preserving the solver's orientation.
    Keep grade changes in the floor schedule even on inaccessible sites. No
    inferred door locations or back exits on a failed or unscreened street ray.
    """
    brief=frame["proposal"]
    live=brief["proposed_access"]
    count=brief["proposed_storeys"] if storeys is None else storeys
    w,d=frame["width"],frame["depth"]
    require(frame["review_only"] is True and frame["site"]["fixture"] is False
            and frame["parcel_id"]==frame["site"]["id"] and brief["family"]=="row_house"
            and live in ("full","conditional","inaccessible")
            and type(count) is int and count in (2,3)
            and all(type(x) in (float,int) and isfinite(x) for x in (rise,w,d))
            and 3.285<=rise<=3.601 and 4.98<=w<=15.2 and 10.3<=d<=27.4
            and d==frame["level_depth_m"] and d<=frame["total_depth_m"]
            and frame["grade"]["floor_clearance_m"][0]>=.07999,
            "unreviewed row house frame or section")
    rear=frame["upper_extension"]
    split=d<frame["total_depth_m"]
    require(split==rear["required"] and not rear["bridge_review"] and
            (not split or (rear["feasible"] and rise>=rear["minimum_rise_m"])),
            "unsolved extension at upper floor")
    e=frame["entry"]
    require((live=="inaccessible")== (e is None) and (live=="conditional")==bool(brief["need"]),
            "entry and occupancy disagree")
    approach=None
    if e:
        require(e["floor_y_m"]==frame["origin"][1] and e["kind"]=="slab"
                and e["road"]==frame["site"]["frontage"]["road"]
                and 0<=e["drop_m"]<=.32*e["length_m"] and e["gap_m"]>e["length_m"]+.4
                and w*.5-abs(e["offset_m"])>=.92 and e["toe_m"][1]<=.02,
                "unsupported house threshold")
        approach=dict(axis=e["offset_m"],length=e["length_m"],drop=e["drop_m"],
                      span=e["span_m"],street=e["street"],ray=e["ray_xyz"])
    # Divide short broad sites around a stair and cross hall. The narrow
    # houses instead put the rooms in sequence beside the stair.
    clear=w-.60
    central=clear>=8 and (not e or abs(e["offset_m"])<clear*.22)
    hand=0 if central else (-1 if e and e["offset_m"]<0 else 1)
    width=1.824 if central else max(1.47,min(1.805,clear*.317))
    band=(clear-width-(.32 if central else .16))/(2 if central else 1)
    side=(clear-width)*.5*hand
    run=round(max(5.46,rise/.678),4)
    toe=round(min(3.27,d-.3-run-1.925),4)
    require(toe>=2.34 and band>=2.70,"inadequate stair approaches or frontage")
    flight=[round(side-width*.5,5),round(-toe-run,5),round(side+width*.5,5),-toe]
    height=frame["origin"][1]
    levels=[]
    for i in range(count):
        levels.append(dict(y_m=round(height,5),rise_m=rise if i==0 else 3.234,
                           depth_m=frame["total_depth_m"] if i else d,
                           stair_to_next=("uphill" if not i else "return") if i+1<count else None))
        height+=levels[-1]["rise_m"]
    return dict(site=frame["parcel_id"],access=live,entry=approach,condition=brief["need"],
        approach_review="closed stoop" if not e else "cross hall" if abs(e["offset_m"]-side)>.46 else "direct",
        front_bands=2 if central else 1,bay_width_m=round(band,5),hand=hand,
        stair_rect=flight,steps=ceil(rise/.193),levels=levels,grade=frame["grade"],
        party=[dict(owner=q["owner"],wall=q["wall"],gaps=q["ground"]["end_gaps_m"])
               for q in frame["party_walls"] if q["ground"]],returns=frame["returns"],
        review=list(frame["issues"]))


def resolve(*,width=None,depth=15.84,rise=3.49):
    """Reclip entry and both courts, including setbacks from nonparty neighbors."""
    from .site_frame import SiteFrames, world
    import shapely as sh
    frames=SiteFrames()
    p=frames.resolve(WAY,width=width,depth=depth,upper_rise=rise)
    w,d=p["width"]/2,p["depth"]
    def clearance(a,b):
        face=sh.LineString([world(p,*v) for v in (a,b)])
        return round(min(face.distance(g) for k,g in frames.roads.originals.items() if k!=WAY),5)
    p["courts"]={"east":clearance((w,0),(w,-d))}
    # The back wall meets the blind party line at its western corner.
    # Check the actual rear equipment strip and window spans for clear depth.
    yard=sh.Polygon([world(p,x,z) for x,z in ((-w,-d),(w,-d),(w,-d-2.43),(-w,-d-2.43))])
    require(frames.roads.originals[WAY].covers(yard) and not frames.roads.obstacles(WAY,yard),
            "wash yard outside parcel")
    return p


def placement(frame, rise):
    s=section(frame,rise=rise)
    e=s["entry"]
    w,d=frame["width"],frame["depth"]
    require(s["site"]==WAY and frame["survey_sha256"]==SOURCE and s["hand"]==1
            and len(s["levels"])==2 and s["access"]=="full" and s["approach_review"]=="direct"
            and not s["review"] and 6.37<=w<=6.66744 and 15.31<=d<=15.94
            and frame["courts"]["east"]>=2.85 and e["street"]=="East Franklin Street"
            and [(q["wall"],q["owner"]) for q in s["party"]]==
                [("west","way/207711429"),("rear","way/207711438")]
            and min(s["party"][1]["gaps"])>=2.55,"wrong dressmaker's envelope")
    p=surveyed(KEY,WAY,3,w,d,frame["origin"][1],.12004,.25)
    require(all(p[k]==frame[k] for k in ("origin","yaw","survey_sha256"))
            and all(p["site"][k]==frame["site"][k] for k in p["site"]),"shifted Franklin survey")
    entry=e["axis"]
    p.update(title="Bellamy House",seed=17343,archetype="row_house/1",access="full",usage="residential",
        history="Two sisters took in alterations above the parlor. A queue of washed uniforms still awaits collection.",
        construction="Bearing brick row end with an iron-railed stoop and a wash court behind the kitchen.",
        roof="Standing seam front and rear pitches with a shorter service roof, brick flues and copper gutters.",
        party={"west":"way/207711429"},row=s,loot_table="house_kitchen",
        aprons=[dict(portal="entry",span=e["span"],landing=1.268,length=e["length"],drop=e["drop"],steps=4)],
        spawn=[entry,-e["drop"],e["length"]+.26],lamps=[[entry,2.403,.68]],
        stairs=[dict(id="flight",floors=["street","upper"],a="hall",b="landing",state="open",
                     rect=s["stair_rect"],travel="-z",steps=s["steps"])])
    return p


def program(frame=None,*,rise=3.49):
    p=placement(resolve(rise=rise) if frame is None else frame,rise)
    x,end,w,start=p["row"]["stair_rect"]
    d=p["depth"]-.3
    xmin=-p["width"]/2+.3
    a=x-.16
    entry=p["spawn"][0]
    s=Storey(p,"street",rise)
    s.room("hall","stair_hall",[x,end,w,-.3])
    s.room("parlor","living_room",[xmin,-5.20,a,-.3])
    s.room("dining","dining_room",[xmin,end,a,-5.36])
    s.room("kitchen","kitchen",[xmin,-d,a,end-.16])
    s.room("laundry","utility_room",[x,-d,w,end-.16])
    s.wall("aisle","east",x,-p["depth"]/2,d-.3,.16)
    s.wall("dining","front",(a+xmin)*.5,-5.2,a-xmin,.16)
    s.wall("service","front",0,end,2*w,.16)
    s.cut("entry","front","hall",entry,0,1.143,2.255,"door","operable")
    s.cut("parlor_entry","aisle","parlor",-1.94,0,1.411,2.312,"passage","open","hall")
    route=a-.907
    s.cut("supper","dining","dining",route,0,1.402,2.314,"passage","open","parlor")
    s.cut("galley","service","kitchen",route,0,1.401,2.267,"passage","open","dining")
    s.cut("linen","aisle","kitchen",-10.457,0,1.263,2.171,"passage","open","laundry")
    # Surveyed west party line. Return lights face the open passage and rear court.
    s.cut("entry_light","east","hall",-1.897,1.121,.982,1.373)
    s.cut("sink_light","rear","kitchen",-1.617,1.032,1.287,1.401)
    s.cut("wash_light","rear","laundry",(x+w)*.5,1.138,1.021,1.411)
    s.cut("drying_light","east","laundry",-12.668,1.231,1.143,1.416)
    u=Storey(p,"upper",3.234)
    head=-3.84
    split=end-2.241
    u.room("bedroom","bedroom",[xmin,head,w,-.3])
    u.room("workroom","sewing_room",[xmin,split,a,head-.16])
    u.room("landing","landing",[x,split,w,end])
    u.room("guest","guest_room",[xmin,-d,.214,split-.16])
    u.room("bath","bathroom",[.374,-d,w,split-.16])
    u.wall("aisle","east",x,(head-.16+split)*.5,head-.16-split,.16)
    u.wall("linen","front",0,head,w*2,.16)
    u.wall("back","front",0,split,w*2,.16)
    u.wall("wet","east",.374,(-d+split-.16)/2,d+split-.16,.16)
    u.cut("pass","aisle","workroom",(end+split)*.5,0,1.398,2.254,"passage","open","landing")
    u.cut("night","linen","workroom",route,0,1.159,2.21,"door","operable","bedroom")
    u.cut("guest_entry","back","guest",-.905,0,1.125,2.19,"door","operable","workroom")
    u.cut("wash","back","bath",(x+w)*.5,0,1.108,2.188,"door","operable","landing")
    u.cut("sidelight","east","landing",(end+split)*.5,.947,1.067,1.652)
    u.cut("guest_light","rear","guest",-1.533,.823,1.135,1.674)
    u.cut("bath_light","east","bath",-13.422,1.481,.835,1.006)
    for i,axis in enumerate((xmin+1.046,a-.955)):
        s.cut(f"parlor_arch_{i}","front","parlor",axis,.747,1.042,1.991)
        u.cut(f"room_{i}","front","bedroom",axis,.821,1.033,1.652)
    u.cut("room_2","front","bedroom",entry,.821,1.013,1.652)
    return validate(p)


def compiled(frame=None,*,rise=3.49):
    from .row_house_furnish import fit
    return fit(program(frame,rise=rise))


# Eye heights relative to the Franklin threshold. The rear camera is in
# the enclosed yard, the west return is inspected above the party wall.
VIEWS={
    "street":[6.078,1.098,8.383,.076,3.378,-.245,64],
    "front":[.124,1.085,10.481,.138,3.979,-.123,55],
    "approach":[-2.058,.964,5.058,1.02,1.531,.237,62],
    "porch":[2.323,1.193,2.727,2.313,1.473,.084,64],
    "entry_trim":[.893,1.94,2.067,2.476,2.363,.783,47],
    "east":[5.028,1.401,-14.993,3.135,2.774,-8.846,76],
    "west":[-4.196,8.373,-11.194,-2.675,5.853,-6.562,76],
    "rear":[2.886,1.542,-18.321,-.651,1.655,-15.64,77],
    "yard":[-2.876,1.496,-17.971,.023,1.781,-16.413,72],
    "roof":[7.987,14.865,3.277,.194,6.789,-7.787,61],
    "hall":[2.231,1.636,-.952,2.062,2.881,-6.855,69],
    "landing":[2.215,5.088,-10.221,2.047,3.566,-7.648,76],
    "parlor":[.561,1.602,-1.159,-2.242,1.212,-3.551,74],
    "sitting":[-1.826,1.507,-4.411,-.564,1.583,-.465,68],
    "dining":[.673,1.619,-5.899,-1.644,1.169,-7.234,67],
    "kitchen":[.546,1.641,-9.611,-1.822,1.288,-13.198,73],
    "cooker":[-1.007,1.456,-13.417,-2.627,1.078,-13.171,61],
    "laundry":[2.026,1.613,-10.004,1.978,1.371,-14.916,69],
    "soap":[2.481,1.456,-13.626,2.132,.987,-15.195,52],
    "bedroom":[.914,5.146,-3.278,-1.885,4.711,-1.872,73],
    "dresser":[1.022,5.014,-1.378,2.674,4.427,-1.93,62],
    "workroom":[.387,5.135,-9.932,-1.864,4.643,-6.503,69],
    "sewing":[-1.231,4.986,-6.077,-2.451,4.504,-6.341,61],
    "shuttle":[-1.744,4.845,-6.359,-2.49,4.468,-6.566,42],
    "rolls":[-.718,5.036,-9.81,-2.65,4.639,-9.541,57],
    "guest":[-.423,5.146,-11.684,-1.758,4.558,-13.909,73],
    "bath":[2.209,5.093,-11.769,1.42,4.718,-14.374,72],
    "medicine":[1.601,5.069,-14.073,1.197,4.783,-15.332,53],
}
