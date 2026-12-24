"""East Cary. Measured transfer house and street service desk."""
from copy import deepcopy
from . import city_credentials, site_flight, site_program
from .city_plan import Storey
from .city_furnish import parts, put
from .lunch_furnish import LevelRoom
from .plan import require
from .row_house_sites import built, check


def service(frame,brief,usage,roof,construction,history):
    site_program.check_brief(brief)
    prop=frame["proposal"]
    e=frame["entry"]
    require(set(brief)=={"id","title","parcel","fit","seed","credential"}
            and brief["parcel"]==frame["parcel_id"] and prop["proposed_access"]=="conditional"
            and e and not frame["upper_extension"]["required"] and not frame["radius"],
            "unresolved service tenancy")
    a=site_flight.flight(e) if e["kind"]=="stair" else dict(portal="entry",
        landing=0,span=e["span_m"],length=e["length_m"],drop=e["drop_m"])
    p={k:deepcopy(frame[k]) for k in site_program.FIELDS}
    p.update(schema="puas/2",fixture=False,review_only=True,site=deepcopy(frame["site"]),
        id=brief["id"],seed=brief["seed"],title=brief["title"],usage=usage,
        access="conditional",credential=deepcopy(brief["credential"]),condition=brief["id"]+"_access",
        history=history,archetype=prop["family"]+"/1",roof=roof,construction=construction,
        party={v["wall"]:v["owner"] for v in frame["party_walls"]},
        rooms=[],walls=[],openings=[],floors=[],volumes=[],stairs=[],fixtures=[],joinery=[],searches=[],
        objectives=[],overrides={},loot_table="tool_cabinet",
        spawn=[e["offset_m"],-e["drop_m"],e["length_m"]+.28],
        aprons=[a],lamps=[[e["offset_m"],2.765,.391]],
        dock=dict(grade=deepcopy(frame["grade"]),returns=deepcopy(frame["returns"]),posts=[]))
    return p


def sign_in(r,x,z,yaw):
    t=r.add("directory","kit/office_desk",x,z,yaw,solid=("metal",2,.7875,.9472))
    t.update(terminal=[.212,1.1225,.053],operator=parts._point(t,.212,1.387))
    put(t,"valley_props/chipped_ceramic_mug",-.803,.7875,.177,13)
    put(t,"homestead/loose_pages",-.521,.7875,-.082,7)


def table(r,x,z,yaw):
    f=r.add("ledger","kit/office_desk",x,z,yaw,solid=("metal",2,.7875,.9472))
    put(f,"valley_props/portable_radio",-.689,.7875,-.123,-9)
    put(f,"homestead/loose_pages",-.013,.7875,.021,15)
    put(f,"valley_props/chipped_ceramic_mug",.721,.7875,-.013,8)
    return f


def stores(r,x,z,yaw):
    shelf=r.add("cartons","valley_props/shelf_metal",x,z,yaw,solid=("metal",1.964,2,.627))
    put(shelf,"valley_props/tool_box",.497,1.9441,.012,-5)
    put(shelf,"merchants/supply_carton",-.698,1.9435,-.014,-6)
    put(shelf,"merchants/supply_carton",-.33,1.9435,.015,4)


def program(frame,brief):
    if frame["parcel_id"]!="way/266954829":
        from . import retained_blocks
        require(frame["proposal"]["family"]=="freight_depot","wrong transfer family")
        return retained_blocks.program(frame,brief)
    p=service(frame,brief,"industrial",
        "Raked seams beneath the enclosed freight hoist, tank on a riveted trestle.",
        "Brick piers, composite timber bents and diagonal hangers at the loading platforms.",
        "The inbound night shift left the return pallets in a weigh lane. The freight lift remains pinned.")
    require(p["parcel_id"]=="way/266954829" and 39.22<=p["width"]<=39.23
            and p["depth"]==29 and p["party"]=={"west":"way/266954828"}
            and p["dock"]["returns"]["rear"]["gap_m"]>11
            and frame["proposal"]["proposed_storeys"]==4 and p["aprons"][0].get("steps")==7,
            "lost dispatch or turning court")
    x=p["width"]/2-.30
    f=Storey(p,"street",5.15)
    f.room("dispatch","office",[12.96,-10.3,x,-.3])
    f.room("receiving","warehouse",[-x,-22.58,12.8,-.3])
    f.room("returns","stockroom",[12.96,-22.58,x,-10.46])
    f.room("quay","loading",[-12.47,-28.7,x,-22.74])
    f.room("core","stair_hall",[-x,-28.7,-12.63,-22.74],False)
    f.wall("bent","east",12.96,-11.44,22.28,.16)
    f.wall("orders","front",(12.96+x)/2,-10.3,x-12.96,.16)
    f.wall("load","front",0,-22.58,x*2,.16)
    f.wall("hoist","east",-12.47,-25.72,5.96,.16)
    u=p["spawn"][0]
    f.cut("entry","front","dispatch",u,0,1.173,2.419,"door","conditional")
    p["openings"][-1].update(reader=[u-1.031,1.451,.122],condition=p["condition"])
    f.cut("audit","bent","receiving",-7.977,0,1.624,2.536,"passage","open","dispatch")
    f.cut("watch","bent","receiving",-3.73,1.097,4.676,1.791,"window","glazed","dispatch")
    f.cut("call","orders","returns",17.882,0,1.28,2.358,"door","operable","dispatch")
    f.cut("spares","bent","receiving",-16.522,0,2.814,3.321,"passage","open","returns")
    f.cut("out","load","quay",-9.295,0,3.981,3.715,"passage","open","receiving")
    f.cut("in","load","quay",3.275,0,3.981,3.715,"passage","open","receiving")
    f.cut("lift","hoist","core",-26.711,0,1.471,2.471,"door","sealed","quay")
    f.cut("freight","front","receiving",-9.684,0,4.541,3.574,"door","sealed")
    f.cut("pickup","front","receiving",3.228,0,4.541,3.574,"door","sealed")
    f.cut("rail","rear","quay",3.228,0,4.412,3.763,"door","sealed")
    for i,a in enumerate((-16.14,-3.228,9.684,15.331)):
        f.cut("bay_"+str(i),"front","dispatch" if i==3 else "receiving",a,1.164,3.168 if i==3 else 3.972,2.467)
    for i,z in enumerate((-2.94,-7.78,-13.872,-19.438,-25.725)):
        f.cut("side_"+str(i),"east",("dispatch","dispatch","returns","returns","quay")[i],
              z,1.453 if i<2 else 2.344,3.414,1.489)
    for i,a in enumerate((-9.684,-3.228,9.684,16.14)):
        f.cut("court_"+str(i),"rear","quay",a,1.428,3.334,1.751)
    upper=["lease","attic","loft"]
    p["stairs"].append(dict(id="crew",floors=["street",*upper],state="sealed",
                            rect=[-19.194,-28.56,-15.314,-22.89]))
    for i,key in enumerate(upper,1):
        u=Storey(p,key,3.841)
        u.room(key,"warehouse",[-x,-28.7,x,-.3],False)
        for face,n,pitch in (("front",6,6.456),("rear",6,6.456),("east",5,5.648)):
            for j in range(n):
                if face=="rear" and j==0:
                    continue
                a=-(j+.5)*pitch-.38 if face=="east" else (j-2.5)*pitch
                for s in (-1,1):
                    u.cut(f"{key}_{face}_{j}_{s+1}",face,key,a+s*pitch*.186,.817,
                          pitch*.317,2.112 if i==3 else 2.283)
    fit(p)
    city_credentials.route(p)
    site_program.validate_fit(p,frame,brief)
    p["views"]=site_program.check_views(p,views(p))
    return p


def fit(p):
    rooms={r["id"]:LevelRoom(p,r) for r in p["rooms"] if r["reachable"]}
    r=rooms["dispatch"]
    sign_in(r,13.631,-4.679,90)
    table(r,15.176,-9.689,0)
    r.add("clerk","valley_props/chair",14.841,-8.524,155,solid=("wood",.534,.982,.598,-.008))
    r.add("queue","valley_props/bench",15.118,-.713,180,solid=("wood",1.8,.87,.568,-.018))
    r.post("tickets",15.134,-10.296,y=1.765,label="DISPATCH",cards=[
        ["PIER","SIX","READY"],["BOX 72","CHECK","SEAL"],["PICKUP","LATE","4 PM"],["CAR 1","HOLD","CALL"]])
    r.add("clock","lunch_room/wall_clock",16.544,-10.28,y=2.225)
    for z in (-2.61,-7.065):
        for x in (14.834,17.895):
            r.light(x,z,shadow=z<-6 and x<15)
    r=rooms["returns"]
    stores(r,15.172,-21.993,0)
    r.add("freight_tools","valley_props/industrial_workbench",18.764,-16.435,-90,
          solid=("metal",1.81,1.9,.78))
    for j in range(3):
        r.add("steel_"+str(j),"valley_props/steel_locker",13.378,-11.327-1.003*j,90,
              solid=("metal",.90,1.95,.582,.041))
    r.add("crew_bench","valley_props/bench",15.132,-10.883,180,solid=("wood",1.8,.87,.568,-.018))
    r.post("hand",12.964,-19.352,90,y=1.661,cards=[["CASE","172","OPEN"]])
    for z in (-12.61,-16.828,-20.157):
        for x in (14.834,17.895):
            r.light(x,z)
    r=rooms["receiving"]
    for x in (-12.912,-6.456,0,6.456):
        for z in (-5.948,-11.596,-17.244):
            built(r,"post_"+str(len(p["dock"]["posts"])),x,z,0,(.334,4.44,.342))
            p["dock"]["posts"].append([x,z])
    for i in range(5):
        for z in (-2.94,-8.772,-14.42,-20.068):
            r.light((i-2.5)*6.456,z,yaw=90,shadow=i==1 and z==-8.772)
    for i,(x,z) in enumerate(((-16.171,-4.01),(-3.236,-7.769),(9.761,-13.778),(-16.413,-16.442),(-3.394,-18.4))):
        built(r,"consignment_"+str(i),x,z,0,(2.512,2.054,2.374))
    built(r,"scales",.884,-8.145,0,(1.599,1.655,1.534),"metal")
    for i,(x,z) in enumerate(((-15.535,-8.775),(10.064,-2.391),(-.518,-14.41),(8.768,-17.49))):
        r.add("pack_"+str(i),"valley_props/pallet_stack",x,z,5-i*3,solid=("wood",1.21,.7,1.012))
    bench=r.add("claims","valley_props/shopbench",-18.706,-10.213,90,solid=("metal",2.45,.9,.82))
    put(bench,"valley_props/tool_box",-.548,.901,-.054,8)
    put(bench,"homestead/loose_pages",.37,.901,.094,-9)
    r.add("tools","valley_props/tool_chest",-18.758,-12.454,90,solid=("metal",.814,.966,.482))
    r.post("issues",-19.30842,-10.284,90,y=1.733,label="HOLDS",cards=[
        ["CAR 4","NORTH","SHIFT"],["TRACK","NINE","5 PM"],["SCALE","CERT","2025"],["CARGO","DUE","12"]])
    r=rooms["quay"]
    for i in range(6):
        r.light(-10.148+5.453*i,-25.624)
    for i,(x,z) in enumerate(((15.141,-26.957),(10.628,-24.449),(-2.768,-24.346))):
        built(r,"quay_"+str(i),x,z,0,(2.512,2.054,2.374))
    check(p)


def views(p):
    return dict(front=[-.112,.291,23.03,-1,7.118,-1.16,68],
        street=[29.4,.705,13.04,8.129,5.281,-.018,69],
        approach=[17.152,.596,4.87,18.592,1.184,-.15,71],
        reader=[18.512,1.49,.734,17.561,1.45,.124,59],
        east=[41.524,3.718,-7.881,19.63,8.178,-13.4,77],
        west=[-35.33,14.312,-28.102,-19.451,8.129,-17.64,73],
        rear=[13.474,4.491,-50.486,2.992,7.129,-29.5,67],
        roof=[-29.729,46.861,-35.2,1.5,16.283,-16,73],
        hoist=[-29.19,29.16,-34.27,-15.5,22.28,-25.09,54],
        canopy=[-7.328,.418,3.118,-10.192,2.987,.496,81],
        loading=[-10.878,.612,3.674,-9.684,.471,.083,69],
        port=[1.495,1.646,-33.173,3.228,1.322,-29.23,68],
        dispatch=[18.326,1.616,-1.419,14.751,1.404,-6.89,74],
        register=[15.162,1.529,-4.91,13.659,1.124,-4.91,63],
        paperwork=[15.718,1.524,-8.293,15.443,1.023,-9.812,62],
        receiving=[11.466,1.618,-7.745,-8.313,1.381,-13.748,74],
        returns=[17.763,1.612,-12.124,15.629,1.389,-21.577,68],
        cartons=[15.51,1.579,-20.361,15.578,1.108,-21.698,51],
        quay=[-9.595,1.637,-24.707,1.369,1.325,-25.142,72],
        roller=[-8.281,1.567,-5.186,-9.684,3.738,-3.847,58],
        dial=[.293,1.588,-6.781,.876,1.373,-8.422,52],
        wraps=[-4.918,1.524,-15.929,-3.511,1.116,-17.584,54],
        aisle=[-9.631,1.612,-21.746,-9.63,1.018,-1.174,63])
