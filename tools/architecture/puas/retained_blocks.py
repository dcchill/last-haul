"""Bank, Governor and Shockoe Valley. Stepped lease blocks and transfer stores.

Street rectangles remain the surveyed public floor. The bonded or upper
leases can only extend to the measured second rectangle, over solid fill.
"""
from copy import deepcopy
from . import city_credentials, city_furnish, site_program
from .city_plan import Storey
from .freight_depot_sites import sign_in, stores, table
from .lunch_furnish import LevelRoom
from .plan import require
from .row_house_sites import built, check

FIREPROOF="way/236488177"
ANNUITY="way/224757096"
AGENCY="way/236488175"
GRANARY="way/236488187"
SHIPPERS="way/225586238"
WAY="way/358975549"
WEIGH="way/225102326"
# The two split designs span the full second rectangle. Each rise includes
# the composite slab and an allowance for the high side of the retaining wall.
SCHEMES={
    FIREPROOF: ("office_slab",10,5.18,3.545,"ribbed",
        "Title records moved to the high side. Screens are down over the old checking line."),
    ANNUITY: ("office_slab",7,4.43,3.852,"banded",
        "The company sealed the benefit desk and dropped the rolled sun shades over the cash room."),
    AGENCY: ("office_slab",7,4.32,3.473,"limestone",
        "A service closure at the low end has left the claims entrance on the uphill walk barred."),
    GRANARY: ("office_slab",10,5.84,3.614,"arcade",
        "The public valuation queue crosses the old sample room. Only the numbered ledgers remain."),
    SHIPPERS: ("freight_depot",4,5.46,4.079,"tobacco",
        "Floor cranes are out of service. Dock leaves are stopped and the truck bumpers remain."),
    WAY: ("freight_depot",3,4.91,3.574,"cartway",
        "The receiving desk still has the last driver's signed return. Uncollected freight lines the passage."),
    WEIGH: ("freight_depot",4,5.36,3.886,"bonded",
        "Clerks left protested weights at the far end of the scale room. The bonded store is sealed.")
}


def program(frame,brief):
    site_program.check_brief(brief)
    key=frame["parcel_id"]
    q=frame["proposal"]
    require(key in SCHEMES and brief["parcel"]==key,"unassigned retaining wall")
    family,levels,rise,pitch,style,history=SCHEMES[key]
    e=frame["entry"]
    access="conditional" if key in (GRANARY,WEIGH,WAY) else "inaccessible"
    up=frame["upper_extension"]
    split=key in (WEIGH,GRANARY)
    require(q["family"]==family and q["proposed_storeys"]==levels and q["proposed_access"]==access
            and (access=="conditional")==bool(e) and not frame["radius"]
            and set(brief)=={"seed","id","title","parcel","fit"}|({"credential"} if e else set())
            and brief["fit"]=={"upper_rise":rise} and up["rise_m"]==rise and not up["bridge_review"]
            and frame["depth"]==frame["level_depth_m"] and split==up["required"]
            and (not split or up["feasible"] and up["clearance_under_slab_m"]>=.07999),
            "recheck retained floor, upper extension or reserved access")
    p={k:deepcopy(frame[k]) for k in site_program.FIELDS}
    party={}
    for i,row in enumerate(frame["party_walls"]):
        party[row["wall"]+("_"+str(i) if row["wall"] in party else "")]=row["owner"]
    bank=family=="office_slab"
    p.update(schema="puas/2",fixture=False,review_only=True,site=deepcopy(frame["site"]),
        id=brief["id"],seed=brief["seed"],title=brief["title"],usage="commercial" if bank else "industrial",
        access=access,condition="",history=history,archetype=family+"/1",
        roof="Setback plant roof and raised intake screen" if bank else "Standing seams with a freight overrun",
        construction=("Precast frame and framed anodized screens, " if bank else "Masonry mill with iron ties, ")+style,
        party=party,rooms=[],walls=[],openings=[],floors=[],volumes=[],stairs=[],fixtures=[],joinery=[],
        searches=[],objectives=[],overrides={},loot_table=("office_desk" if bank else "tool_cabinet") if e else "",
        aprons=[],lamps=[],block=dict(style=style,grade=deepcopy(frame["grade"]),
            blind=sorted({o["wall"] for o in frame["party_walls"]}),
            extension=deepcopy(up),full=frame["total_depth_m"],levels=levels))
    f=Storey(p,"street",rise)
    if e:
        x=e["offset_m"]
        require(e["kind"]=="slab" and abs(x-p["width"]*.5*(1 if key==WEIGH else -1))<1.025,
                "trusted entrance moved")
        p.update(credential=deepcopy(brief["credential"]),condition=brief["id"]+"_access",
            spawn=[x,-e["drop_m"],e["length_m"]+.28],lamps=[[x,2.763,.412]],
            aprons=[dict(portal="entry",length=e["length_m"],span=e["span_m"],drop=e["drop_m"],landing=0)])
        {GRANARY:valuation,WAY:cartway,WEIGH:bonded}[key](f,x)
    else:
        closed(f)
    core=p["block"]["core"]
    for i in range(1,levels):
        high(p,i,pitch)
    p["stairs"].append(dict(id="service",state="sealed",floors=[s["id"] for s in p["floors"]],rect=core))
    if e:
        r={a["id"]:LevelRoom(p,a) for a in p["rooms"] if a["reachable"]}
        {GRANARY:books,WAY:cargo,WEIGH:scales}[key](r)
        for room in r.values():
            l,b,w,v=room.rect
            nx,nz=max(1,round((w-l)/4.21)),max(1,round((v-b)/4.21))
            for i in range(nx):
                for j in range(nz):
                    room.light(l+(w-l)*(i+.5)/nx,b+(v-b)*(j+.5)/nz,shadow=i==j==0)
        check(p)
    city_credentials.route(p)
    site_program.validate_fit(p,frame,brief)
    p["views"]=site_program.check_views(p,views(p))
    return p


def closed(f):
    p=f.p
    key=p["parcel_id"]
    w,d=p["width"]*.5,p["depth"]
    f.room("sealed","warehouse" if key==SHIPPERS else "office",[-w+.30,.30-d,w-.30,-.30],False)
    # At Cary the closed street leaves are one level below the lease slab.
    # Model their recesses in the retaining wall. The uphill exchange has
    # its door in the main storey and only a short stoop at the head.
    gates=p["block"]["closed_front"]=[]
    if key==AGENCY:
        f.cut("staff","front","sealed",-7.938,0,1.464,2.581,"door","sealed")
        gates.append(dict(x=-7.938,y=0,span=1.464,treads=2,rise=.128))
    elif key==FIREPROOF:
        for x in (-3.747,3.747):
            gates.append(dict(x=x,y=-5.636,span=2.138,treads=1,rise=.156))
    elif key==ANNUITY:
        gates.append(dict(x=22.318,y=-3.714,span=2.217,treads=3,rise=.155))
    else:
        for j,y in enumerate((-2.861,-2.861,-2.912,-3.214,-3.211,-2.607,-2.607,-2.607)):
            gates.append(dict(x=round(-27.84+j*7.76,3),y=y,span=4.386))
    p["block"]["core"]=[-2.61,-10.731,2.61,-4.613] if key==FIREPROOF else [-2.61,-8.152,2.61,-2.856]
    elevations(f,0,"sealed",[-w,-d,w,0])


def high(p,i,pitch):
    # Footprint is the actual street floor. Each upper plate has a separate
    # volume and four matching runs, including its recessed returns.
    key=p["parcel_id"]
    w,d=p["width"]*.5,p["block"]["full"]
    a,b,r,v=-w,-d,w,0
    if key==FIREPROOF and i>=7:
        v,r,b=-4.161,w-2.281,1.915-d
    elif key==AGENCY and i>=4:
        r=w-(3.443 if i>=6 else 1.931)
        v=-1.998 if i>=6 else 0
    elif key==ANNUITY and i>=5:
        a,v=3.57-w,-2.22
    elif key==GRANARY and i>=8:
        v,r,b=-1.064,w-1.41,3.44-d
    elif key==SHIPPERS and i==3:
        a,r=-w+6.26,w-6.26
    elif key==WAY and i==2:
        b=-36.565
    elif key==WEIGH and i==3:
        b,v=5.595-d,-1.076
    name="floor_"+str(i+1)
    floor=Storey(p,name,pitch)
    rect=p["volumes"][-1]["rect"]=[a,b,r,v]
    for wall in p["walls"][-4:]:
        x,z,s={"front":((a+r)*.5,v,r-a),"rear":((a+r)*.5,b,r-a),
               "west":(a,(b+v)*.5,v-b-.6),"east":(r,(b+v)*.5,v-b-.6)}[wall["face"]]
        wall.update(x=x,z=z,span=s)
    floor.room(name,"office" if p["usage"]=="commercial" else "warehouse",
               [a+.30,b+.30,r-.30,v-.30],False)
    elevations(floor,i,name,rect)


def elevations(f,i,room,rect):
    p=f.p
    key=p["parcel_id"]
    pitch={FIREPROOF:3.78,ANNUITY:6.14,AGENCY:4.276,GRANARY:5.051,WAY:4.587,WEIGH:5.488,SHIPPERS:6.733}[key]
    left,back,right,front=rect
    for side,first,last in (("front",left,right),("rear",left,right),("west",back,front),("east",back,front)):
        if side in p["block"]["blind"]:
            continue
        count=max(2,round((last-first)/pitch))
        span=(last-first)/count
        for j in range(count):
            pos=first+(j+.5)*span
            if (key==AGENCY and i==0 and side=="front" and abs(pos+7.938)<3
                    or key==FIREPROOF and side=="east" and j%6 in (1,2)
                    or key==ANNUITY and side=="front" and j in (3,4)
                    or key==GRANARY and side=="rear" and j<2
                    or key==SHIPPERS and j%4==0
                    or key==WAY and side=="west" and j<2
                    or key==WEIGH and side=="front" and j==0):
                continue
            # Separate mullion pairs for old storage floors. Single grouped
            # bays keep the long office elevations visually continuous.
            pair=key in (SHIPPERS,WEIGH)
            sill=.743 if key in (ANNUITY,AGENCY,GRANARY) else 1.112
            for k in range(2 if pair else 1):
                u=pos+((k-.5)*.372*span if pair else 0)
                width=span*(.32 if pair else .787 if key==ANNUITY else .643)
                f.cut(f"{room}_{side}_{j}_{k}",side,room,u,sill,width,
                      min(2.171 if i else 2.715,p["floors"][-1]["clear"]-sill-.137))


def entry(f,x,room):
    f.cut("entry","front",room,x,0,1.175,2.417,"door","conditional")
    f.p["openings"][-1].update(reader=[x+(-1.027 if x>0 else 1.027),1.421,.122],
                                condition=f.p["condition"])


def valuation(f,x):
    p=f.p
    w,d=p["width"]/2-.30,p["depth"]-.30
    require(15.11<w<15.12 and d==7.7,"valuation core fit")
    f.room("lobby","reception",[-w,-d,-8.31,-.3])
    f.room("accounts","office",[-8.15,-d,-.09,-.3])
    f.room("sample","meeting_room",[.07,-d,6.943,-.3])
    f.room("vault","records_office",[7.103,-d,11.639,-.3])
    f.room("cars","stair_hall",[11.799,-d,w,-.3],False)
    p["block"]["core"]=[11.933,-7.535,13.613,-1.396]
    entry(f,x,"lobby")
    for wall,u,src,dst,z in (("screen",-8.31,"lobby","accounts",-5.595),
            ("public",-.09,"accounts","sample",-2.037),
            ("ledger_wall",6.943,"sample","vault",-5.019)):
        f.wall(wall,"west",u,-4,7.4,.16)
        f.cut("to_"+dst,wall,dst,z,0,1.477,2.487,"passage","open",src)
    f.cut("counter","screen","accounts",-2.461,1.078,2.468,1.607,"window","glazed","lobby")
    p["openings"][-1]["sign"]="VALUATIONS"
    f.wall("service","west",11.639,-4,7.4,.16)
    f.cut("lift_1","service","cars",-2.194,0,1.357,2.421,"door","sealed","vault")
    f.cut("fire","service","cars",-5.887,0,1.297,2.361,"door","sealed","vault")
    for i,(room,u) in enumerate((("lobby",-10.645),("accounts",-5.741),("accounts",-2.265),
            ("sample",1.986),("sample",5.117),("vault",9.377))):
        f.cut("street_"+str(i),"front",room,u,.913,2.492,2.538)


def bonded(f,x):
    p=f.p
    w=p["width"]/2-.30
    require(21.74<w<21.75 and p["depth"]==5,"weigh room fit")
    for i,(key,l,r,use) in enumerate((
            ("lifts",-w,-18.223,"stair_hall"),("holds",-18.063,-11.338,"stockroom"),
            ("scales",-11.178,5.371,"warehouse"),("claims",5.531,13.61,"office"),
            ("inbound",13.77,w,"reception"))):
        f.room(key,use,[l,-4.7,r,-.30],bool(i))
        if i:
            f.wall("bay_"+key,"west",l-.16,-2.5,4.4,.16)
            f.cut("port_"+key,"bay_"+key,key,-2.536,0,1.498 if i!=2 else 2.174,2.472,"passage" if i>1 else "door",
                  "open" if i>1 else "sealed",prev)
        prev=key
    p["block"]["core"]=[-21.454,-4.418,-18.481,-1.235]
    entry(f,x,"inbound")
    f.cut("freight","front","holds",-14.709,0,4.02,3.576,"door","sealed")
    f.cut("pickup","front","scales",-7.188,0,4.12,3.576,"door","sealed")
    for i,(u,room) in enumerate(((-2.791,"scales"),(2.768,"scales"),(8.952,"claims"),(16.524,"inbound"))):
        f.cut("light_"+str(i),"front",room,u,1.277,3.241,2.331)


def cartway(f,x):
    p=f.p
    w=p["width"]/2-.30
    require(3.5<w<3.51 and p["depth"]==41,"transfer desk fit")
    spans=[(-8.195,-.3,"dispatch","office"),(-20.575,-8.355,"lift","warehouse"),
           (-32.41,-20.735,"repack","stockroom"),(-40.7,-32.57,"quay","loading")]
    for i,(b,v,room,use) in enumerate(spans):
        f.room(room,use,[-w if i<3 else -.754,b,w,v])
        if i:
            f.wall(room,"front",0,v+.16,w*2,.16)
            f.cut("to_"+room,room,room,.863 if i==3 else -1.913 if i==1 else 1.866,0,
                  1.725,2.514,"passage","open",prev)
        prev=room
        for side in ("west","east"):
            if i==3 and side=="west":
                continue
            f.cut(side+"_"+room,side,room,b+(v-b)*.65 if i<3 else -36.182,2.127,3.067,1.46)
    f.room("stair","stair_hall",[-w,-40.7,-.914,-32.57],False)
    f.wall("riser","east",-.754,-36.635,8.13,.16)
    f.cut("service","riser","stair",-37.267,0,1.133,2.387,"door","sealed","quay")
    p["block"]["core"]=[-3.384,-36.221,-1.047,-32.708]
    entry(f,x,"dispatch")
    f.cut("freight","front","dispatch",1.174,0,3.819,3.551,"door","sealed")
    f.cut("rail","rear","quay",1.373,0,3.664,3.558,"door","sealed")
    f.cut("watch","lift","lift",1.387,1.087,2.758,1.559,"window","glazed","dispatch")


def seats(r,x,z,n,angle=0):
    for j in range(n):
        r.add(f"{r.id}_waiting_{j}","parlor/mid_century_lounge_chair",x+1.094*j,z,
              angle+3*(j%2),solid=("wood",.862,1.045,.896))


def workshop(r,key,x,z,angle):
    bench=r.add(key,"valley_props/shopbench",x,z,angle,solid=("metal",2.45,.90,.82))
    city_furnish.put(bench,"valley_props/tool_box",.541,.901,-.074,13)
    city_furnish.put(bench,"homestead/loose_pages",-.467,.901,.084,-12)


def ledger_chair(r,x,z):
    r.add(r.id+"_clerk","valley_props/chair",x,z,178,solid=("wood",.534,.982,.598,-.008))


def bulletin(r,key,x,z,yaw,title,cards):
    r.post(key,x,z,yaw,label=title,cards=cards,y=1.788)


def books(rooms):
    r=rooms["lobby"]
    sign_in(r,-12.962,-7.091,0)
    r.add("entry_mat","main_street/entry_mat",-14.191,-1.241)
    seats(r,-12.056,-1.212,3,180)
    bulletin(r,"routine",-12.963,-7.696,0,"VALUATIONS",[
        ["BOOKS","9 TO 3","MON"],["FEE","DESK","CASH"],["GRAIN","CALL","12"],["LIFTS","OFF","LINE"]])
    r.add("clock","lunch_room/wall_clock",-15.096,-4.146,90,y=2.416)
    r=rooms["accounts"]
    built(r,"intake",-7.72,-2.461,-90,(3.611,1.074,.816))
    table(r,-3.877,-7.105,0)
    ledger_chair(r,-4.212,-5.863)
    r.add("caller","valley_props/chair",-6.445,-2.349,-96,solid=("wood",.534,.982,.598,-.008))
    r.post("void",-3.483,-7.696,y=1.614,cards=[["RED","INK","VOID"]])
    r.add("print","homestead/sorrel",-1.772,-7.637,y=1.893)
    r=rooms["sample"]
    built(r,"board",3.324,-4.077,90,(1.59,.782,4.124))
    for j in range(3):
        for sign in (-1,1):
            r.add(f"visitor_{sign+1}_{j}","valley_props/chair",2.061+j*1.254,-4.077+sign*1.271,
                  (180 if sign>0 else 0)+3*j,solid=("wood",.534,.982,.598,-.008))
    r.add("land","homestead/landscape",3.211,-7.679,y=1.999)
    built(r,"grain",2.112,-7.38,0,(3.256,1.064,.594))
    r=rooms["vault"]
    stores(r,9.219,-7.281,0)
    r.add("staff","merchants/staff_plate",11.635,-4.071,-90,y=1.691)
    built(r,"records",7.377,-2.294,90,(3.552,2.427,.488))
    r.add("change","valley_props/bench",9.574,-.756,180,solid=("wood",1.8,.87,.568,-.018))


def cargo(rooms):
    r=rooms["dispatch"]
    sign_in(r,-2.878,-3.655,90)
    table(r,2.864,-5.957,-90)
    ledger_chair(r,1.735,-6.386)
    r.add("seats","valley_props/bench",3.079,-2.557,-90,solid=("wood",1.8,.87,.568,-.018))
    r.add("mat","main_street/entry_mat",-2.513,-1.32)
    bulletin(r,"receiving",-3.498,-6.638,90,"WAY FREIGHT",[
        ["CRATE","C 13","HOLD"],["DOCK","KEY","RAIL"],["FORKS","BOTH","DOWN"],["MAINS","OFF","9 PM"]])
    r=rooms["lift"]
    for i,x in enumerate((1.762,1.732,-1.792)):
        built(r,"case_"+str(i),x,-10.144-3.769*i,0,(2.512,2.054,2.374))
    built(r,"scales",-1.897,-12.614,90,(1.599,1.655,1.534),"metal")
    r.add("pallet","valley_props/pallet_stack",2.725,-17.113,-4,solid=("wood",1.21,.7,1.012))
    r=rooms["repack"]
    stores(r,-3.076,-22.81,90)
    workshop(r,"claims",-3.007,-27.117,90)
    r.add("tools","valley_props/tool_chest",-3.135,-29.233,90,solid=("metal",.814,.966,.482))
    r.post("strap",-3.498,-27.021,90,y=1.562,cards=[["STRAPS","TWICE","PER BOX"]])
    built(r,"case_3",1.889,-26.291,0,(2.512,2.054,2.374))
    for j in range(2):
        r.add("stack_"+str(j),"valley_props/pallet_stack",2.642,-29.011-1.188*j,6-j*4,
              solid=("wood",1.21,.7,1.012))
    r=rooms["quay"]
    r.add("pallet_out","valley_props/pallet_stack",2.689,-36.571,4,solid=("wood",1.21,.7,1.012))
    r.add("maintenance","valley_props/lockout_station",-.737,-35.247,90,y=1.431)
    r.post("dock",3.498,-38.170,-90,y=1.624,cards=[["DOCK","CHAIN","HOLD"]])


def scales(rooms):
    r=rooms["inbound"]
    sign_in(r,17.756,-4.067,0)
    r.add("mat","main_street/entry_mat",20.837,-1.253)
    r.add("waiting","valley_props/bench",16.445,-.741,180,solid=("wood",1.8,.87,.568,-.018))
    bulletin(r,"checks",17.805,-4.696,0,"WEIGH TICKETS",[
        ["SCALE","C","DOWN"],["CANS","10 LB","EACH"],["CASH","CLOSED","3 PM"],["APPEAL","DESK","2"]])
    r.add("days","lunch_room/wall_clock",19.252,-4.684,y=2.241)
    r=rooms["claims"]
    table(r,10.443,-4.097,0)
    ledger_chair(r,10.049,-2.922)
    seats(r,7.324,-1.053,3,180)
    r.add("chart","homestead/sorrel",7.439,-4.641,y=1.747)
    r.post("numbers",10.172,-4.696,y=1.746,cards=[["CLAIM","1886","VOID"]])
    r=rooms["scales"]
    built(r,"scales",-1.641,-1.166,180,(1.599,1.655,1.534),"metal")
    built(r,"case_0",-3.739,-1.657,0,(2.512,2.054,2.374))
    built(r,"case_1",2.242,-1.573,0,(2.512,2.054,2.374))
    workshop(r,"weights",-7.741,-4.177,0)
    r.add("repair","valley_props/tool_chest",-9.814,-4.341,0,solid=("metal",.814,.966,.482))
    r.post("sticker",-7.743,-4.696,y=1.61,cards=[["TEST","15 LB","MASS"]])
    r=rooms["holds"]
    stores(r,-16.096,-4.252,0)
    r.add("hold","valley_props/pallet_stack",-13.862,-3.982,4,solid=("wood",1.21,.7,1.012))
    r.add("keyring","valley_props/lockout_station",-18.038,-1.076,90,y=1.692)


def views(p):
    w,d=p["width"]*.5,p["block"]["full"]
    key=p["parcel_id"]
    h=sum(f["height"] for f in p["floors"])
    sill=-p["block"]["grade"]["floor_clearance_m"][1]
    views=dict(front=[-.244*w,h*.35,max(.879*w,h*.828),0,h*.429,-.437,68],
        east=[w+max(.67*h,.519*d),h*.776,-d*.51,w,h*.392,-d*.49,81],
        west=[-w-max(.61*h,.504*d),h*.755,-d*.724,-w,h*.415,-d*.38,81],
        rear=[.37*w,h*.997,-d-max(.77*w,.818*h),.043*w,h*.469,-d,77],
        street=[w+2.792,1.614+p["block"]["grade"]["corners_y_m"][1]-p["origin"][1],5.666,.4*w,4.695,-2.324,84],
        roof=[.873*w,h+max(1.134*w,.441*d),-d*.863,0,h,-d*.481,76])
    if p["access"]=="inaccessible":
        gate=p["block"]["closed_front"][1 if key==FIREPROOF else 0]
        x,y=gate["x"],gate["y"]
        views.update(front=[-.229*w,h*.33,max(1.115*w,h*1.091),0,(h+y)*.5,-.243,69],
                     approach=[x-1.715,y+1.324,4.972,x,y+1.874,.013,74],
                     lock=[x-.305,y+1.451,1.38,x,y+(.913 if y<0 else 1.095),.17,52],
                     cladding=[-w*.271,1.668,2.692,-w*.111,4.776,.071,72],
                     service=[w+2.477,sill+2.931,-d*.391,w,1.177,-d*.164,72])
        if key==SHIPPERS:
            views["cladding"]=[2.936,-2.396,3.228,0,.666,.4,75]
        if key==ANNUITY:
            views["service"]=[-w-2.836,1.366,-d*.689,-w,4.417,-d*.271,71]
        return views
    x=p["spawn"][0]
    u=x-1.027 if x>0 else x+1.027
    views.update(approach=[x+.497,1.556+p["spawn"][1],p["spawn"][2]+1.834,x,1.893,.03,69],
                 reader=[(x+u)*.5,1.515,.993,u,1.433,.118,57])
    if key==GRANARY:
        views.update(lobby=[-14.017,1.614,-2.047,-9.76,1.519,-5.871,73],
            queue=[-10.619,1.639,-3.283,-8.284,1.235,-2.48,58],
            directory=[-13.452,1.527,-5.455,-12.75,1.109,-6.965,54],
            accounts=[-1.525,1.644,-2.032,-6.969,1.349,-5.839,73],
            sample=[1.011,1.627,-1.439,4.199,1.053,-5.169,75],
            grain=[2.825,1.521,-5.965,2.093,1.044,-7.332,53],
            vault=[10.575,1.638,-2.53,7.736,1.363,-5.675,74],
            records=[8.831,1.533,-2.461,7.574,1.166,-2.344,48],
            ledger=[-3.234,1.455,-5.584,-3.186,.709,-6.689,51],
            archive=[9.794,1.446,-5.695,9.532,1.049,-6.901,56],
            court=[w+3.281,4.107,-d*.695,w,5.842,-d*.5,81])
    elif key==WAY:
        views.update(dispatch=[-2.559,1.626,-1.651,2.195,1.374,-6.254,73],
            directory=[-1.118,1.524,-3.718,-2.706,1.156,-3.876,56],
            lift=[-1.889,1.628,-9.367,.469,1.352,-18.014,71],
            repack=[1.649,1.612,-21.949,-1.952,1.351,-29.367,73],
            quay=[1.132,1.636,-33.746,1.364,1.436,-40.671,72],
            dial=[-.566,1.451,-12.337,-1.957,1.211,-12.765,58],
            ledger=[1.421,1.358,-6.59,2.56,.673,-6.612,54],
            ropes=[-1.783,1.553,-26.16,-3.125,1.138,-27.098,59],
            cartons=[-1.445,1.39,-22.602,-2.764,1.115,-23.276,52],
            service=[-.824,.61,-43.694,1.479,.96,-41.081,71])
    else:
        views.update(inbound=[20.801,1.664,-1.156,15.753,1.308,-3.946,72],
            directory=[17.648,1.485,-2.431,17.977,1.142,-3.991,56],
            claims=[12.839,1.613,-2.119,8.145,1.237,-3.148,77],
            scales=[4.145,1.623,-3.765,-5.618,1.214,-1.945,72],
            holds=[-11.961,1.611,-1.759,-16.128,1.022,-3.972,72],
            ledger=[11.392,1.341,-2.597,11.153,.657,-3.821,56],
            dial=[-1.967,1.474,-2.846,-1.414,1.193,-1.282,53],
            pallet=[-12.877,1.361,-2.638,-13.636,.525,-3.615,59],
            bolts=[-13.791,.119,1.789,-14.906,.445,.01,69])
    return views

