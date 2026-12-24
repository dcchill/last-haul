"""Street office of a Richmond lodging house with a secure side gallery.

Views 04, 05 and 08 supply the sash rhythm, valance and wall clock.
The kitchen at the foot of the guest stair belongs to the innkeeper.
The public part comprises arrivals, the clerk's room and luggage storage.
"""
from copy import deepcopy
from math import ceil
import re
from .city_plan import Storey,validate
from .city_furnish import put, parts
from .lunch_furnish import LevelRoom, check_top
from .lunch_sites import Grid
from .row_house_sites import check
from .site_program import FIELDS,check_brief
from .plan import require

RATES={"packet":("TRANSFER","TRUNK","TRAIN","BOAT"),
       "weekly":("SUNDAY","RENT","BATH","MEAL"),
       "travel":("UPRIVER","DRAY","STAGE","POST")}


def program(frame,b):
    check_brief(b)
    q,e=frame["proposal"],frame["entry"]
    w,d=frame["width"],frame["depth"]
    require(not set(b)-{"id","title","seed","trade","parcel","fit","number","rise","history"}
            and b["trade"] in RATES and re.fullmatch("[A-Za-z ']{3,19}",b["title"])
            and type(b["number"]) is int and 100<=b["number"]<=9999 and len(b["history"])>=32,
            "incomplete hotel brief")
    require(frame["parcel_id"]==b["parcel"] and q["family"]=="boarding_house"
            and q["proposed_access"]=="partial" and q["proposed_storeys"] in (3,4)
            and not frame["radius"] and not frame["upper_extension"]["bridge_review"]
            and 9.1<=w<=16.7 and 19.36<=d<=49.42 and d==frame["level_depth_m"]==frame["total_depth_m"]
            and e and e["kind"] in ("slab","stair") and abs(e["offset_m"])<=w*.5-.99,
            "unqualified lodging section")
    rise=b.get("rise",3.474)
    require(3.288<=rise<=3.684,"hotel ceiling outside register")
    p={k:deepcopy(frame[k]) for k in FIELDS}
    x=e["offset_m"]
    a=dict(portal="entry",span=e["span_m"],length=e["length_m"],drop=e["drop_m"])
    if e["kind"]=="stair":
        from .site_flight import flight
        a=flight(e)
    party={}
    for joint in frame["party_walls"]:
        if joint["ground"]:
            party.setdefault(joint["wall"],joint["owner"])
    require("front" not in party,"blocked lobby")
    p.update(site=deepcopy(frame["site"]),id=b["id"],title=b["title"],seed=b["seed"],
             schema="puas/2",archetype="boarding_house/1",usage="residential",access="partial",
             review_only=True,fixture=False,history=b["history"],condition="",party=party,
             construction="Pressed brick, single loaded side passage with a timber stair, pinned canopy and cast clock case",
             roof="Standing seam zinc behind raised brick copings with a glazed stair lantern",
             spawn=[x,-a["drop"],a["length"]+.261],aprons=[a],lamps=[[x,2.656,.639]],
             overrides={},rooms=[],walls=[],floors=[],volumes=[],openings=[],stairs=[],joinery=[],
             fixtures=[],searches=[],objectives=[],loot_table="office_desk",
             service=dict(entry=x,side=1 if x<0 else -1,number=b["number"],trade=b["trade"],
                       levels=q["proposed_storeys"],rise=rise,base=round(frame["grade"]["floor_clearance_m"][1]+.262,4),
                       drops=[round(frame["origin"][1]-h,4) for h in frame["grade"]["corners_y_m"]]))
    g=Grid(p)
    ground(g)
    for j in range(1,g.s["levels"]):
        guest_floor(g,j)
    p["stairs"]=[dict(id="gallery",state="sealed",floors=[l["id"] for l in p["floors"]],
                      rect=g.rect(.144,-13.085,2.711,-7.981))]
    g.s["register"]=g.x((4.321+w-1.318)/2)
    require(w-5.639>=3.543,"no clear key board between doors")
    furnish(g)
    check(p, check_top)
    return validate(p)


def windows(g,f,side,name,start,stop,*,pitch=2.477,base=.94,height=1.779):
    if side in g.p["party"]:return
    n=max(1,round((stop-start)/pitch))
    for j in range(n):
        t=start+(stop-start)*(j+.5)/n
        f.cut(f.key+"_"+side+"_"+name+"_"+str(j),side,name,
              g.x(t) if side in ("front","rear") else t,base,min(1.296,(stop-start)*.548/n),height)


def ground(g):
    w,b=g.width,g.back
    f=Storey(g.p,"street",3.958)
    span=min(w*.525,5.841) if g.s["trade"]!="weekly" else min(w*.484,5.033)
    g.s["clerk_span"]=span
    f.room("arrival","reception",g.rect(0,-7.351,w,-.3))
    f.room("gallery","private_stair",g.rect(0,b,2.94,-7.511),False)
    # The clerk and luggage rooms open separately, behind the concierge.
    # The foot of the stair is reached only behind a bolted residents' door.
    g.cross(f,"desk",-7.351,0,w)
    g.divide(f,"stair_wall",3.10,b,-7.511)
    g.cross(f,"kitchen",-13.514,3.10,w)
    f.room("clerk","office",g.rect(3.10,-13.514,span+2.19,-7.511))
    f.room("baggage","stockroom",g.rect(span+2.35,-13.514,w,-7.511))
    g.divide(f,"partition",span+2.35,-13.514,-7.511)
    # Keep the service wing single-loaded. Every private room opens
    # directly on the corridor clear of the stair's bottom landing.
    uses=("kitchen","dining","laundry","bath","linen","duty_room")
    n=max(1,round((-b-13.674)/5.758))
    for i in range(n):
        key="service_"+str(i)
        z=-13.674+(b+13.674)*i/n
        end=-13.674+(b+13.674)*(i+1)/n
        if i:
            g.cross(f,"service_wall_"+str(i),z,3.1,w)
            z-=.16
        f.room(key,uses[i],g.rect(3.10,end,w,z),False)
        g.door(f,"staff_"+str(i),"stair_wall","gallery",z-1.548,key,1.152,"sealed")
        windows(g,f,g.wall,key,end+.161,z-.165,pitch=3.638)
        if i==n-1:windows(g,f,"rear",key,3.1,w)
    g.door(f,"entry","front","arrival",g.s["entry"],"exterior",1.236,"operable")
    g.door(f,"private","desk","gallery",g.x(1.423),"arrival",1.214,"sealed")
    g.door(f,"account","desk","clerk",g.x(4.321),"arrival",1.313)
    g.door(f,"porter","desk","baggage",g.x(w-1.318),"arrival",1.332)
    windows(g,f,"front","arrival",max(2.24,g.S*g.s["entry"]+w/2+1.012),w,base=.732,height=2.279)
    windows(g,f,"rear","gallery",0,2.94)
    windows(g,f,g.wall,"arrival",-6.767,-.613,pitch=3.08,base=1.842,height=1.304)
    windows(g,f,g.wall,"baggage",-13.199,-7.664,base=2.224,height=.817)
    windows(g,f,g.opposite,"gallery",b+.36,-7.833,pitch=3.873)
    windows(g,f,g.opposite,"arrival",-6.841,-.543,base=2.312,height=.845)


def guest_floor(g,j):
    f=Storey(g.p,"rooms_"+str(j),g.s["rise"])
    b,w=g.back,g.width
    spine=f.key+"_gallery"
    f.room(spine,"private_stair",g.rect(0,b,2.94,-.3),False)
    g.divide(f,"party",3.10,b,-.3)
    windows(g,f,"front",spine,0,2.94)
    windows(g,f,"rear",spine,0,2.94)
    windows(g,f,g.opposite,spine,b+.12,-.62,pitch=4.834)
    n=round((-b-.3)/5.177)
    if g.wall in g.p["party"]:
        # With a back party wall only the street suites get sleeping space.
        # The owner's other rooms hold the parlor, baths and linen.
        n=4
    g.s["keys"]=n-1 if g.wall not in g.p["party"] else 1
    for k in range(n):
        key=f.key+"_suite_"+str(k+1)
        front=-.30+(b+.3)*k/n
        back=b if k==n-1 else -.14+(b+.3)*(k+1)/n
        if k:g.cross(f,"room_"+str(k),front+.16,3.10,w)
        use="bedroom" if k!=1 else "linen"
        if g.wall in g.p["party"]:
            use=("bedroom","bath","parlor","linen")[k]
        f.room(key,use,g.rect(3.10,back,w,front),False)
        g.door(f,key+"_latch","party",spine,front-1.292,key,1.066,"sealed")
        if not k:windows(g,f,"front",key,3.10,w)
        if k==n-1:windows(g,f,"rear",key,3.10,w)
        windows(g,f,g.wall,key,back+.157,front-.157,pitch=2.474)


def furnish(g):
    rows={r["id"]:LevelRoom(g.p,r) for r in g.p["rooms"] if r["reachable"]}
    r=rows["arrival"]
    w=g.width
    weekly=g.s["trade"]=="weekly"
    x=g.x(w*(.434 if weekly else .546))
    desk=r.add("hotel","valley_props/shopbench",x,-4.427,0,solid=("wood",2.45,.90,.82))
    desk.update(terminal=[.447,1.201,-.022],operator=parts._point(desk,.447,1.408))
    put(desk,"homestead/loose_pages",-.523,.90,-.103,11)
    r.add("reception_chair","valley_props/chair",x-.303,-5.481,4,solid=("wood",.534,.982,.598,-.008))
    r.add("welcome","main_street/entry_mat",g.s["entry"],-1.217)
    if not weekly:r.add("case","valley_props/suitcase",g.x(w-.463),-4.626,-86*g.S,solid=("wood",.468,.962,.272))
    r.add("waiting","valley_props/bench",g.x(w-.433),-3.121,-90*g.S,solid=("wood",1.8,.87,.568,-.018))
    r.add("porch_lamp","homestead/standard",g.x(w-.521),-1.663,26,solid=("metal",.368,1.494,.368))
    r.add("guest","parlor/mid_century_lounge_chair",g.x(w-1.726),-1.317,170*g.S,solid=("wood",.862,1.045,.896))
    r.add("time","lunch_room/wall_clock",g.x(.031),-5.923,90*g.S,y=1.824)
    letters=RATES[g.s["trade"]]
    r.post("schedule",g.x(.011),-4.114,90*g.S,y=1.639,label="PORTER    /    CALLS",
           cards=[[str(k+31),a,t] for k,(a,t) in enumerate(zip(letters,("5 AM","6 AM","9 AM","4 PM")))])
    # A writing table opposite the bench, under the inner left window.
    writing=r.add("writing","lunch_room/two_top",g.x(w-2.527),-2.456,
                  solid=("metal",.757,.757,.757))
    put(writing,"valley_props/torn_shipping_envelope",-.062,.7588,.108,8)
    put(writing,"valley_props/chipped_ceramic_mug",.206,.757,-.187,19)
    r.add("writer","lunch_room/cafe_chair",g.x(w-2.712),-1.656,165,
          solid=("metal",.442,.831,.483,-.038))
    r=rows["clerk"]
    u=3.10
    z=-12.811
    desk=r.add("ledger","kit/office_desk",g.x(u+1.433),z,solid=("metal",2,.7875,.9472))
    put(desk,"homestead/loose_pages",-.142,.7875,.14,13)
    put(desk,"valley_props/portable_radio",.691,.788,-.129,-6)
    put(desk,"valley_props/torn_shipping_envelope",.462,.79,.218,-9)
    r.add("keeper","valley_props/chair",g.x(u+1.433)-.322,z+1.181,165,solid=("wood",.534,.982,.598,-.008))
    r.post("bill",g.x(u+1.433),-13.505,y=1.764,label="ROOM   REGISTER",
           cards=[[str((j%(g.s["levels"]-1)+1)*100+min(j+1,g.s["keys"])) if j<(g.s["levels"]-1)*g.s["keys"] else "DESK","TERM",t] for j,t in enumerate(("CASH","PAID","HELD","HELD"))])
    r.add("vault","valley_props/steel_locker",g.x(g.s["clerk_span"]+1.682),-9.168,-90*g.S,
          solid=("metal",.9,1.95,.582,.041))
    r.add("spare","valley_props/bench",g.x(3.54),-9.968,90*g.S,solid=("wood",1.8,.87,.568,-.018))
    r.add("files","valley_props/steel_locker",g.x(g.s["clerk_span"]+1.682),-10.179,-90*g.S,
          solid=("metal",.9,1.95,.582,.041))
    r.add("hills","lunch_room/home" if weekly else "lunch_room/hills",g.x(g.s["clerk_span"]+1.118),-13.496,y=1.801)
    r=rows["baggage"]
    for j in range(1 if weekly else 2):
        shelf=r.add("cartons" if not j else "trunks","valley_props/shelf_metal",
                    g.x(g.s["clerk_span"]+2.797),-8.898-2.161*j,90*g.S,solid=("metal",1.964,2,.627))
        for i in range(j+1):
            put(shelf,"merchants/supply_carton",.277-.778*i,1.9435,.006,4-i*9)
    if weekly:
        sideboard=r.add("linen","valley_props/shopbench",g.x(g.s["clerk_span"]+2.954),-11.303,90*g.S,
                        solid=("wood",2.45,.90,.82))
        put(sideboard,"valley_props/wash_bottle",-.793,.9,-.113,17)
        put(sideboard,"merchants/paper_bag",-.462,.9,.041,12)
        put(sideboard,"main_street/break_room",.586,.9,-.135)
        r.add("ladder","valley_props/stepladder",g.x(w-.724),-10.831,-27,
              solid=("metal",.576,1.55,.913,-.026))
    for i in range(2 if weekly else 3):
        r.add(f"cabin_{i}","valley_props/suitcase",g.x(w-.593-.662*i),-12.94+.254*(i%2),-32+i*23,
              solid=("wood",.468,.962,.272))
    r.post("load",g.x(w-1.322),-13.503,y=1.638,label="WASH   BILLS" if weekly else "LEFT   BAGS",
           cards=[[str(i+4),n,"HELD" if i%2 else "OUT"] for i,n in enumerate(letters)])
    for name,r in rows.items():
        l,b,a,f=r.rect
        nx=max(1,ceil((a-l)/4.31))
        for i in range(nx):
            for j in range(2):
                r.light(l+(a-l)*(i+.5)/nx,b+(f-b)*(j+.5)/2,warm=name=="arrival" or name=="clerk" and j==1,shadow=i==nx//2 and not j)


def views(p):
    g=Grid(p)
    h=sum(f["height"] for f in p["floors"])
    w,d=p["width"]/2,p["depth"]
    x=g.s["entry"]
    y=1.636-p["aprons"][0]["drop"]
    y2=1.621-sum(g.s["drops"][2:])/2
    m=g.x(g.width*(.434 if g.s["trade"]=="weekly" else .546))
    a=g.x(g.width-1.568)
    return dict(front=[.118,y,h*1.217,0,h*.43,0,64],
            street=[x-g.S*9.86,y,11.14,.117,h*.372,-1.183,72],
            approach=[x+g.S*1.61,y,4.171,x,1.914,-.154,71],
            threshold=[x,1.62,1.264,x,1.453,-3.143,69],
            clock=[x+g.S*4.719,y,2.991,x+g.S*1.205,4.208,.651,39],
            east=[w+d*.658,1.615,-d*.197,w,h*.337,-d*.46,73],
            west=[-w-d*.711,1.635,-d*.759,-w,h*.36,-d*.476,69],
            rear=[-1.261,y2,-d-h*1.163,0,h*.383,-d,66],
            cellar=[w-1.652,y2,-d-1.764,w-.413,-.326,-d-.027,72],
            roof=[w+6.314,h+max(14,d*.641),3.727,0,h,-d*.436,72],
            arrival=[x,1.568,-1.125,m,1.438,-4.656,72],
            desk=[m+.921,1.531,-3.417,m,1.119,-4.419,67],
            keys=[g.s["register"],1.623,-5.798,g.s["register"],1.58,-7.347,61],
            clerk=[g.x(4.418),1.572,-8.356,g.x(5.161),1.276,-12.415,68],
            drawer=[g.x(4.117),1.456,-11.374,g.x(4.532),1.157,-12.977,66],
            baggage=[a,1.575,-8.358,g.x(g.width-2.172),1.206,-12.416,68],
            tags=[g.x(g.width-1.064),1.634,-12.118,g.x(g.width-1.237),1.404,-13.392,67])
