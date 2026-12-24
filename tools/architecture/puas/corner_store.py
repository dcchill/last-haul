"""Franklin & Nineteenth, left-handed corner store study on the measured lot.

The sales floor wraps a private stair on the return. Staff reach deliveries
through the tea room. The top apartment steps back from the covered cart room.
"""
from .city_plan import Storey, surveyed, validate
from .plan import require

WAY = "way/207696487"
KEY = "main_corner"
SURVEY = "0854d6ee3c88cfe73031d7f8a6f2316a9c3cf4bb495325ec4920e2b5e292123c"
PARTY = {"east":"way/207696495", "rear":"way/207696517"}


def site(frame=None):
    """Replay the SiteFrames elevation and orientation with the standard library."""
    p=surveyed(KEY, WAY, 3, 11.94284, 23.97351, 12.769, .04699, .25)
    require(p["survey_sha256"]==SURVEY and p["site"]["frontage"]["road"]=="way/1121026530",
            "Repeat East Franklin survey")
    if frame is not None:
        require(all(frame[k]==p[k] for k in ("parcel_id","origin","width","depth","survey_sha256","yaw"))
                and all(frame["site"][k]==v for k,v in p["site"].items())
                and frame["review_only"] is True and not frame["issues"]
                and frame["depth"]==frame["level_depth_m"]==frame["total_depth_m"]
                and frame["grade"]["floor_clearance_m"][0]>=.08
                and {r["wall"]:r["owner"] for r in frame["party_walls"]}==PARTY
                and frame["returns"]["left"]["road"]=="way/6034193",
                "Requires the measured left return with two blind walls")
        e=frame["entry"]
        require(e["kind"]=="slab" and e["floor_y_m"]==p["origin"][1] and
                (e["offset_m"],e["span_m"],e["length_m"],e["drop_m"])==(-4.95142,1.84,3.,.247),
                "Verify the relocated entry with the original streets")
    return p


def street(p):
    w,d=p["width"]/2,p["depth"]
    l,r,b=-w+.30,w-.30,-d+.30
    f=Storey(p,"street",4.35)
    f.room("sales","market",[l,-11.52,r,-.30])
    f.room("stair","private_lobby",[l,-17.88,-2.56,-11.72],False)
    f.room("blend","kitchen",[-2.36,-17.88,r,-11.72])
    f.room("receiving","stockroom",[l,b,.92,-18.08])
    f.room("office","office",[1.12,b,r,-18.08])
    f.wall("trade","front",0,-11.52,r-l,.2)
    f.wall("cart","front",0,-17.88,r-l,.2)
    f.wall("demise","east",-2.36,-14.8,6.16,.2)
    f.wall("accounts","east",1.12,(b-18.08)/2,-18.08-b,.2)
    f.cut("entry","front","sales",p["spawn"][0],0,1.24,2.52,"passage","open")
    f.cut("tenant","west","stair",-12.71,0,1.28,2.46,"door","sealed")
    f.cut("delivery","west","receiving",-20.41,0,1.64,2.54,"door","sealed")
    f.cut("tea","trade","blend",.30,0,1.93,2.48,"passage","open","sales")
    f.cut("stores","cart","receiving",-.62,0,1.56,2.38,"passage","open","blend")
    f.cut("books","cart","office",3.38,0,1.16,2.27,"door","operable","blend")
    for i,x in enumerate((-2.44,.72,3.88)):
        f.cut("display_"+str(i),"front","sales",x,.52,2.769,3.1,"shopfront")
    # Leave the full door width and a turning landing clear of the internal
    # west display plinth. Its top projects 62 mm past the glass at both ends.
    for i,z in enumerate((-2.681,-5.57,-9.24)):
        f.cut("show_"+str(i),"west","sales",z,.52,1.94 if i==0 else 2.761,3.1,"shopfront")
    f.cut("landing","west","stair",-16.514,1.864,1.135,1.743)
    f.cut("packing","west","receiving",-22.67,2.064,1.233,1.26)


def lease(p,key,h,depth,rooms):
    """Side stair links a floor of rented studios and a shorter apartment above."""
    w=p["width"]/2
    d=p["depth"]
    p["depth"]=depth
    f=Storey(p,key,h)
    p["depth"]=d
    # Terminate the two upper wall runs at the diagonal bearing pier.
    q=p["bevel"]
    for r in p["walls"][-4:]:
        if r["face"]=="front":
            r.update(span=2*w-q,x=q/2)
        elif r["face"]=="west":
            r.update(span=depth-.30-q,z=(-depth+.30-q)*.5)
    f.room(key+"_front",rooms[0],[-w+.3,-11.52,w-.3,-.3],False)
    f.room(key+"_stair","landing",[-w+.3,-17.88,-2.56,-11.72],False)
    f.room(key+"_middle",rooms[1],[-2.36,-17.88,w-.3,-11.72],False)
    f.wall("landing","front",0,-11.52,2*w-.6,.20)
    f.wall("studio","east",-2.36,-14.80,6.16,.20)
    f.cut(key+"_foyer","landing",key+"_stair",-3.266,0,1.04,2.17,"door","sealed",key+"_front")
    f.cut(key+"_inner","studio",key+"_stair",-12.48,0,1.09,2.12,"door","sealed",key+"_middle")
    if len(rooms)==3:
        f.room(key+"_back",rooms[2],[-w+.3,-depth+.30,w-.3,-18.08],False)
        f.wall("work","front",0,-17.88,2*w-.6,.20)
        f.cut(key+"_service","work",key+"_back",.49,0,1.25,2.17,"door","sealed",key+"_middle")
    for i in range(4):
        f.cut(key+"_front_"+str(i),"front",key+"_front",-3.395+i*2.548,.752,1.195,1.997)
    for i,z in enumerate((-2.657,-5.222,-7.784,-10.257,-12.735,-16.62,-19.61,-22.238)):
        if abs(z)>=depth-1.25:
            continue
        dest="front" if i<4 else "stair" if i<6 else "back"
        f.cut(key+"_west_"+str(i),"west",key+"_"+dest,z,.92 if dest=="stair" else .752,
              1.135,1.751 if dest=="stair" else 1.997)


def program(frame=None, *, attic_rise=3.54, bevel=1.245):
    p=site(frame)
    require(3.51<=attic_rise<=3.79 and 1.173<=bevel<=1.31,"unreviewed attic or corner")
    p.update(seed=191431,title="Moss Tea & Grocery",archetype="corner_store/2",access="partial",
             usage="commercial",loot_table="food_supply",party=PARTY.copy(),
             history="A tea blender added grocery shelves and a pickup counter on Franklin. "
                     "The side stair to the studios and the apartment remains barred.",
             construction="Brick piers and cast lintels below an angled lime return",
             roof="Sheet metal falling to Nineteenth, stepped back over the receiving room",
             spawn=[-4.95142,-.247,3.26],lamps=[[-4.95142,2.926,.56],[-6.49,2.83,-12.71],
                                              [-6.483,2.82,-20.41]],
             bevel=bevel,aprons=[dict(portal="entry",span=1.84,length=3.,drop=.247)],
             stairs=[dict(id="private",floors=["street","studio","flat"],state="sealed",
                          rect=[-5.576,-17.781,-2.682,-11.781])])
    street(p)
    lease(p,"studio",3.68,p["depth"],("studio","office","archive"))
    lease(p,"flat",attic_rise,18.18,("living","bedroom"))
    return validate(p)


def compiled(frame=None,**opts):
    from .corner_furnish import fit
    p=program(frame,**opts)
    fit(p)
    return validate(p)
