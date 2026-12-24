"""Produce a counter shop from one measured site and an explicit tenancy.

Section selection, room boundaries, contents and views use dimensions in the
resolved street frame. The exporter accepts neither parcel-specific openings
nor a substituted walk, floor height, access class or frontage.
"""
from copy import deepcopy
from itertools import combinations
from math import ceil
import re

from . import city_credentials, city_wallfit, sight_clearance, site_program
from .city_furnish import inside, parts, put, stock_check
from .city_plan import Storey, require, validate
from .lunch_furnish import LevelRoom
from .outfitter_furnish import tools


TRADES={
    "stationer":("wine","PAPER","RULED    LEDGERS","Rag paper, book cloth and ruled ledgers supplied the river clerks."),
    "optician":("pine","LENSES","BIFOCAL    PAIRS","A lens fitter kept repaired frames in order of collection."),
    "cameras":("cast","FILM","CONTACT    PRINTS","Studio apprentices developed film for the river survey crews."),
}


def program(frame,brief):
    """Offline replay. All GIS decisions belong to the caller's recorded frame."""
    site_program.check_brief(brief)
    spec=frame["proposal"]
    access=spec["proposed_access"]
    w,d=frame["width"],frame["depth"]
    levels=spec["proposed_storeys"]
    e=frame["entry"]
    rise=frame["upper_extension"]["rise_m"]
    trade=brief.get("trade","stationer")
    ink,stock,job,history=TRADES.get(trade,("","","",""))
    # Measured blind retaining walls can carry a locked display shop. Taller
    # exposed lower storeys and publicly traversable entries need a new design.
    retained=("undercroft review" in frame["issues"] and access=="inaccessible"
              and 1.2<=max(frame["grade"]["floor_clearance_m"])<=2.15
              and all(isinstance(frame["returns"][q],str) for q in ("left","right")))
    allowed={"shallow or narrow plan","extended approach"}
    if retained:
        allowed.add("undercroft review")
    require(trade in TRADES and re.fullmatch(r"[A-Za-z0-9][ A-Za-z0-9.&'-]{1,27}",brief["title"])
            and not set(brief)-{"id","parcel","title","trade","seed","fit","credential"},
            "unknown stock or invalid sign")
    require(frame["parcel_id"]==frame["site"]["id"]==brief["parcel"]
            and spec["family"]=="counter_shop" and access in {"full","inaccessible","conditional"}
            and levels in (1,2) and not frame["radius"] and 3.68<=rise<=4.25
            and d==frame["level_depth_m"]==frame["total_depth_m"]
            and not frame["upper_extension"]["bridge_review"]
            and not frame["upper_extension"]["required"]
            and not set(frame["issues"])-allowed
            and 4.45<=w<=14.5 and 6.45<=d<=27 and frame["review_only"]
            and not frame["site"]["fixture"],"unsupported section, grade or survey")
    require(bool(spec["need"])==("credential" in brief)==(access=="conditional")
            and bool(e)==(access!="inaccessible"),"occupancy and credential disagree")
    if e:
        require(e["kind"]=="slab" and not e["landing_m"] and e["road"]==frame["site"]["frontage"]["road"]
                and e["floor_y_m"]==frame["origin"][1] and e["gap_m"]>e["length_m"]+.39
                and e["toe_m"][1]<=.02 and w/2-abs(e["offset_m"])>=.92,
                "unsolved street approach")
    p={k:deepcopy(frame[k]) for k in site_program.FIELDS}
    p.update(schema="puas/2",fixture=False,review_only=True,site=deepcopy(frame["site"]),
        id=brief["id"],seed=brief["seed"],title=brief["title"],access=access,usage="commercial",
        archetype="counter_shop/1",history=history,
        construction="Cast shopfront with plate glass, pressed metal spandrels and brick bearing walls.",
        roof="Stepped parapet over a seamed tin roof with two chimney stacks and rear drainage.",
        party={q["wall"]:q["owner"] for q in frame["party_walls"] if q["ground"]},
        counter=dict(trade=trade,ink=ink,stock=stock,job=job,grade=frame["grade"],
                     returns=frame["returns"],party=frame["party_walls"]),
        rooms=[],volumes=[],floors=[],openings=[],walls=[],fixtures=[],searches=[],objectives=[],
        overrides={},condition="",loot_table="tool_cabinet" if e else "",aprons=[],stairs=[],lamps=[])
    street=Storey(p,"street",rise)
    half=w*.5-.30
    rear=-d+.30
    if not e:
        if retained:
            p["counter"]["retained"]="front" if frame["grade"]["rise_per_m_inward"]>0 else "rear"
            p["construction"]+=" A solid brick plinth keeps the sloping yard below the shop floor."
        shuttered(p,street,levels,half,rear)
    else:
        axis=e["offset_m"]
        hand=1 if axis>=0 else -1  # Direction from stair wall to sales wall.
        p["counter"].update(hand=hand)
        if levels==1:
            transverse(p,street,half,rear,hand,axis)
        else:
            longitudinal(p,street,half,rear,hand,axis,rise)
        p.update(aprons=[dict(portal="entry",span=e["span_m"],length=e["length_m"],
                              drop=e["drop_m"],landing=0)],
                 spawn=[axis,-e["drop_m"],e["length_m"]+.29])
        if access=="conditional":
            p.update(condition=p["id"]+"_collection",credential=deepcopy(brief["credential"]))
            door=next(o for o in p["openings"] if o["id"]=="entry")
            door.update(condition=p["condition"],reader=[axis-hand*(door["width"]*.5+.29),1.415,.114])
        fit(p)
    city_credentials.route(p)
    site_program.validate_fit(p,frame,brief)
    p["views"]=site_program.check_views(p,views(p))
    return p


def shopfront(p,f,l,r,axis,*,closed=False):
    width=1.43 if closed else min(1.179,round(2*(min(r-axis,axis-l)-.069),4))
    require(width>=1.022,"front door overlaps the stair or jamb")
    state="sealed" if closed else "conditional" if p["access"]=="conditional" else "open"
    f.cut("entry","front","sales",axis,0,width,2.467 if closed else 2.365,
          "passage" if state=="open" else "door",state)
    p["lamps"].append([axis,2.773,.431])
    count=0
    margin=.519 if state=="conditional" else .242
    for left,right in ((l+.127,axis-width*.5-margin),(axis+width*.5+margin,r-.127)):
        if right-left<.583:
            continue
        bays=ceil((right-left)/3.05)
        size=(right-left+.213)/bays-.213
        for j in range(bays):
            x=left+size*.5+j*(size+.213)
            f.cut(f"shopfront_{count}","front","sales",x,.608,size,2.248,"shopfront")
            count+=1
    require(count>0,"no display clear of the door")


def windows(p,f,face,room,left,right,*,high=False):
    bays=max(1,round((right-left)/1.923))
    pitch=(right-left)/bays
    width=min(1.372,pitch-.464)
    require(width>=.728,"too narrow for sash")
    for i in range(bays):
        form="arch" if not high and (p["seed"]+i)%3!=0 else "sash"
        f.cut(f"{room}_{face}_{form}_{i}",face,room,left+(i+.5)*pitch,
              2.142 if high else .876,width,1.015 if high else 1.982)


def exposed(p,face):
    key={"east":"right","west":"left","rear":"rear"}[face]
    ray=p["counter"]["returns"][key]
    return (face not in p["party"] and isinstance(ray,dict) and ray["gap_m"]>1.45)


def shuttered(p,f,levels,x,z):
    p["counter"]["type"]="locked display"
    depth=round(z*.415,5)
    f.room("sales","showroom",[-x,depth,x,-.3],False)
    f.room("storage","stockroom",[-x,z,x,depth-.16],False)
    f.wall("blind","front",0,depth,2*x,.16)
    f.cut("store","blind","storage",.124,0,1.102,2.135,"door","sealed","sales")
    axis=(x-.925)*(1 if p["seed"]%2 else -1) if x<2.48 else -.158
    shopfront(p,f,-x,x,axis,closed=True)
    # Closures retain the old stoop. Never declare a usable entry here.
    p["counter"]["steps"]=stoop(p)
    if levels>1:
        upper=Storey(p,"loft",3.425)
        upper.room("reserve","former_office",[-x,z,x,-.3],False)
        windows(p,upper,"front","reserve",-x,x)
        p["stairs"].append(dict(id="back",state="sealed",floors=["street","loft"],
                                rect=[-x,z,-x+1.46,depth-.16]))
    if exposed(p,"rear"):
        windows(p,f,"rear","storage",-x,x,high=True)


def stoop(p):
    ray=p["site"]["frontage"]
    drop=round(p["origin"][1]-ray["wall_xyz"][1],4)
    retained=p.get("counter",{}).get("retained")
    if retained:
        # The plinth is buried on all faces. Estimate the final tread from
        # the surveyed crossfall and curb, then check both ends in test.
        grade=p["counter"]["grade"]
        if retained=="front":
            drop+=min(ray["rise_m"],max(0.,grade["rise_per_m_inward"]*3.5))
            drop=round(drop,4)
        elif ray["rise_m"]<0:
            drop=min(drop,.17)
    count=ceil(drop/.18)
    landing=.54 if ray["gap_m"]>1.82 else .405
    run=.289
    length=round(landing+run*(count-1),5)
    require(0<drop<=(2.15 if retained else 1.65) and length+.735<=ray["gap_m"],
            "closed stair needs site review")
    return dict(drop=drop,count=count,landing=landing,run=run,length=length,width=1.766)


def transverse(p,f,x,z,s,axis):
    """Single-storey broad plot. A cross aisle links counter, workroom and receiving."""
    require(x>5.85 and -9<z and abs(axis)>x*.64,"single storey needs a broad end shop")
    a,b=x*.117,-x*.415
    p["counter"].update(type="cross aisle")
    def span(key,use,l,r):
        f.room(key,use,[min(s*l,s*r),z,max(s*l,s*r),-.3])
    span("sales","retail",a,x)
    span("office","office",b,a-.16)
    span("receiving","stockroom",-x,b-.16)
    for mark,u,first,last in [("orders",a,"sales","office"),("reserve",b,"office","receiving")]:
        f.wall(mark,"east" if s==1 else "west",s*u,(z-.3)*.5,-z-.3,.16)
        f.cut(mark+"_entry",mark,last,-2.462,0,1.364,2.301,"passage","open",first)
    shopfront(p,f,min(s*a,s*x),max(s*a,s*x),axis)
    for name,l,r in (("office",b,a-.16),("receiving",-x,b-.16)):
        windows(p,f,"front",name,min(l*s,r*s),max(l*s,r*s),high=name=="receiving")


def longitudinal(p,f,x,z,s,axis,rise):
    """Side flight. Short parcels leave a turning bay, deep ones add a packing room."""
    width=min(1.796,round(x-abs(min(abs(axis),.08))-.74,5))
    width=min(1.796,max(1.382,width))
    shop=x*2-width-.16
    require(shop>=2.63 and -z>=10.97,"no stair and working aisle")
    sep=s*(-x+width+.16)
    edge=s*x
    l,r=sorted((sep,edge))
    a,b=sorted((-edge,sep-.16*s))
    run=round(max(5.60,rise/.686),5)
    toe=round(min(6.91,max(3.12,-z*.292),-z-2.22-run),5)
    require(toe>=2.92,"no headroom at rear stair")
    end=round(-toe-run,5)
    pack=end-z>7.08
    p["counter"].update(type="packing floor" if pack else "side stair",stair_side=-s)
    f.room("hall","stair_hall",[a,end,b,-.30])
    f.room("sales","retail",[l,end,r,-.30])
    f.wall("string","east" if s>0 else "west",sep,(end-.3)*.5,-end-.3,.16)
    f.wall("transom","front",0,end,x*2,.16)
    f.cut("vestibule","string","hall",-1.443,0,1.32,2.423,"passage","open","sales")
    shopfront(p,f,l,r,axis)
    f.cut("stair_light","front","hall",(a+b)*.5,.704,width-.367,2.009)
    gate=(l+r)*.5
    if pack:
        split=round(end-.427*(end-z),5)
        f.room("packing","packing_room",[-x,split,x,end-.16])
        f.wall("transfer","front",0,split,2*x,.16)
        f.cut("packing_entry","transom","packing",gate,0,1.369,2.241,"passage","open","sales")
        f.room("receiving","stockroom",[-x,z,x,split-.16])
        f.cut("stock_entry","transfer","receiving",s*x*.239,0,1.292,2.311,"passage","open","packing")
    else:
        f.room("receiving","stockroom",[-x,z,x,end-.16])
        f.cut("stock_entry","transom","receiving",gate,0,1.323,2.266,"passage","open","sales")
    if exposed(p,"rear"):
        windows(p,f,"rear","receiving",-x,x,high=True)
    upper=Storey(p,"loft",3.421)
    head=round(-toe-.546,5)
    upper.wall("accounts","front",0,head,2*x,.16)
    upper.room("office","office",[-x,head,x,-.3])
    upper.room("landing","landing",[a,z,b,end])
    upper.room("repair","workshop",[l,z,r,head-.16])
    upper.wall("string","east" if s>0 else "west",sep,(head-.16+z)/2,head-.16-z,.16)
    upper.cut("work_entry","string","landing",end-1.075,0,1.319,2.244,"passage","open","repair")
    upper.cut("accounts_entry","accounts","repair",gate,0,1.143,2.203,"door","operable","office")
    windows(p,upper,"front","office",-x,x)
    if exposed(p,"rear"):
        windows(p,upper,"rear","repair",l,r)
        windows(p,upper,"rear","landing",a,b)
    stairwall="west" if s>0 else "east"
    if exposed(p,stairwall):
        windows(p,upper,stairwall,"landing",z,end)
    p["stairs"].append(dict(id="loft",floors=["street","loft"],a="hall",b="landing",
        state="open",rect=[a,end,b,-toe],travel="-z",steps=ceil(rise/.192)))
    p["lamps"].extend([[a+.32,2.46+i*rise*.36,-toe-.594-run*.3635*i] for i in range(3)])


def edge(r,sign,gap):
    return r.rect[2 if sign>0 else 0]-sign*gap


def rack(r,key,x,z,yaw):
    f=r.add(key,"valley_props/shelf_metal",x,z,yaw,solid=("metal",1.964,2,.627))
    put(f,"market/case_pack",-.428,1.9435,.02,8)
    put(f,"merchants/supply_carton",.512,1.9435,.05,-11)


def counter(r,s,across):
    l,b,e,f=r.rect
    z=(b+f)*.5 if across else max(-6.84,(b+f)*.5)
    x=edge(r,s,.531)
    till=r.add("till","kit/office_desk",x,z,-90*s,kind="checkout",solid=("metal",2,.7875,.9472))
    # Register mounted transversely on a shallower standing desk. Feet sit
    # at +.985 in the imported register's own frame. The screen faces local +Z.
    put(till,"main_street/point_of_sale",-1.121,-.1975,.051,90)
    till.update(terminal=[.199,1.1525,.241],operator=parts._point(till,.199,1.314))
    r.post("orders",edge(r,s,.004),z,-90*s,y=1.992,label=r.plan["title"].upper(),
           cards=[[r.plan["counter"]["stock"],"ORDER  29","PAID"],["CREW","COLLECT","MONDAY"],
                  ["STOCK","LOW","REORDER"],["RETURNS","CALL","BY  SIX"]])
    r.add("clock","lunch_room/wall_clock",edge(r,s,.017),z+.997,-90*s,y=1.805)
    r.light(edge(r,s,1.187),z,warm=True,shadow=True)
    if not across:
        r.add("clock_perch","valley_props/bench",edge(r,s,.412),z-2.398,-90*s,
              solid=("wood",1.80,.87,.568,-.019))
        r.add("print","homestead/landscape",edge(r,s,.014),z-2.363,-90*s,y=1.753)
    if e-l>4.35:
        pos=edge(r,-s,.543)
        if across:
            pos=edge(r,s,1.76)
            spot=b+.613
            yaw=0
        else:
            spot=z
            yaw=90*s
        table=r.add("samples","valley_props/shopbench",pos,spot,yaw,solid=("wood",2.45,.90,.82))
        put(table,"homestead/loose_pages",-.966,.9,.02,-12)
        put(table,"merchants/supply_carton",.916,.9,-.03,8)
    r.light((l+e)/2,f-1.285,warm=True)
    if not across:
        r.light((l+e)/2,b+1.357,warm=True)


def accounts(r,s,across):
    l,b,e,f=r.rect
    if across:
        x,z,a=(l+e)/2,b+.575,0
    else:
        x,z,a=edge(r,-s,.579),f-1.391,90*s
    desk=r.add("ledger","kit/office_desk",x,z,a,solid=("metal",2,.7875,.9472))
    put(desk,"homestead/loose_pages",-.078,.788,.177,-16)
    put(desk,"valley_props/portable_radio",.624,.788,-.271,14)
    put(desk,"main_street/coffee",-.691,.788,.236,25)
    put(desk,"valley_props/torn_shipping_envelope",.526,.79,.189,-6)
    u,v=parts._point(desk,-.351,1.084)
    r.add("clerk","valley_props/chair",u,v,a+173,solid=("wood",.534,.982,.598,-.008))
    u,v=parts._point(desk,.035,-.565 if across else -.571)
    r.post("bank",u,v,a,y=1.662,cards=[["ACCOUNT","DEPOSIT","TRIP  4"]])
    r.light((l+e)/2,(b+f)/2,shadow=True)
    if not across:
        r.add("chair","parlor/mid_century_lounge_chair",edge(r,s,.688),f-.853,
              -63*s,solid=("wood",.862,1.045,.896))
        r.add("fern","homestead/fern",edge(r,s,.016),f-.935,-90*s,y=1.753)
        r.light(edge(r,-s,1.281),f-1.332,warm=True)
        if f-b>4.938:
            r.add("file","valley_props/steel_locker_damaged",edge(r,-s,.439),b+1.134,
                  90*s,solid=("metal",.9,1.95,.58,.041))


def stock(r,s,across):
    l,b,e,f=r.rect
    x=(l+e)/2 if across else edge(r,-s,1.746)
    rack(r,"cartons",x,b+.408,0)
    if not across:
        if e-l>4.54:
            r.add("freight","valley_props/crate",edge(r,s,.932),b+.608,-4,
                  solid=("wood",1.213,1.195,1.042))
        if e-l>6.64:
            rack(r,"parts",x+s*2.152,b+.408,0)
        if f-b>4.44:
            rack(r,"archive",edge(r,-s,.431),b+2.454,90*s)
            r.add("locker","valley_props/steel_locker",edge(r,s,.432),b+2.68,-90*s,
                  solid=("metal",.9,1.95,.58,.041))
    else:
        r.add("tools","valley_props/tool_chest",x,f-.437,180,solid=("metal",1.133,1.238,.587,.0245))
        r.add("freight","valley_props/crate",edge(r,-s,.737),b+2.723,-3,
              solid=("wood",1.213,1.195,1.042))
    r.light((l+e)*.5,(b+f)*.5,yaw=90)
    r.post("collect",edge(r,-s,.004),f-.657,90*s,y=1.521,cards=[["FREIGHT",r.plan["counter"]["stock"],"CASE  14"]])


def repair(r,s):
    l,b,e,f=r.rect
    r.add("tools","valley_props/tool_chest",edge(r,s,.391),f-2.082,-90*s,
          solid=("metal",1.133,1.238,.587,.0245))
    r.add("vise","valley_props/industrial_workbench",edge(r,s,.449),f-3.672,-90*s,
          solid=("metal",1.81,1.90,.78))
    bench=r.add("finishing","valley_props/shopbench",edge(r,s,.515),f-5.849,-90*s,
                solid=("wood",2.45,.90,.82))
    put(bench,"valley_props/chipped_ceramic_mug",-.939,.90,-.182,102)
    put(bench,"merchants/supply_carton",.871,.90,-.089,-11)
    r.add("worker","homestead/pegboard",edge(r,s,.009),f-5.911,-90*s,y=2.282)
    if f-b>10.661:
        rack(r,"reserve",edge(r,s,.444),b+1.626,-90*s)
    if e-l>4.823:
        r.add("sorting","valley_props/industrial_workbench",edge(r,-s,.479),f-2.433,90*s,
              solid=("metal",1.81,1.90,.78))
        r.add("sample_art","homestead/sorrel",edge(r,-s,.014),f-2.38,90*s,y=2.327)
    for i in range(ceil((f-b)/4.661)):
        r.light((l+e)/2,f-1.953-i*4.173,shadow=i==1)


def fit(p):
    s=p["counter"]["hand"]
    rooms={room["id"]:LevelRoom(p,room) for room in p["rooms"]}
    across=len(p["floors"])==1
    counter(rooms["sales"],s,across)
    accounts(rooms["office"],s,across)
    stock(rooms["receiving"],s,across)
    if not across:
        repair(rooms["repair"],s)
        r=rooms["hall"]
        l,b,e,f=r.rect
        r.light((l+e)*.5,f-1.227,warm=True)
        r=rooms["landing"]
        l,b,e,f=r.rect
        r.light((l+e)*.5,f-1.051,warm=True,shadow=True)
        if f-b>4:
            r.light((l+e)*.5,b+1.412,warm=True)
            r.add("locker_room","valley_props/steel_locker",edge(r,-s,.483),b+.492,
                  solid=("metal",.9,1.95,.58,.041))
        if "packing" in rooms:
            r=rooms["packing"]
            l,b,e,f=r.rect
            bench=r.add("packing_desk","valley_props/shopbench",edge(r,-s,.482),(b+f)*.5,90*s,
                        solid=("wood",2.45,.90,.82))
            put(bench,"valley_props/tool_box",.389,.9006,-.107,-8)
            put(bench,"merchants/supply_carton",-.723,.90,-.089,-11)
            r.add("pallet","valley_props/pallet_stack",edge(r,s,.672),b+1.522,
                  solid=("wood",1.21,.7,1.012))
            r.light((l+e)/2,(b+f)*.5,yaw=90)
            r.post("shift",edge(r,-s,.004),(b+f)*.5,90*s,y=1.733,cards=[["CASES","SEAL","BY FIVE"]])
    p["searches"].append(tools(next(f for f in p["fixtures"] if f["id"]=="tools")))
    specialist(p,rooms)
    check(p)


def check(p):
    bounds=parts._sources()
    rooms={r["id"]:r for r in p["rooms"] if r["reachable"]}
    keep=[]
    fixed={}
    for f in p["fixtures"]:
        level=rooms[f["room"]]["floor"]
        stock_check(f,bounds)
        if "size" in f:
            rect=parts._bounds(f)
            require(inside(rect,rooms[f["room"]]["rect"]),"fixture extends outside "+f["id"])
            fixed[f["id"]]=(level,rect)
        if f["id"]=="till":
            x,z=f["operator"]
            keep.append((level,"terminal",[x-.391,z-.391,x+.391,z+.391]))
    for a,b in combinations(fixed,2):
        require(fixed[a][0]!=fixed[b][0] or not parts._intersects(fixed[a][1],fixed[b][1]),a+" overlaps "+b)
    for search in p["searches"]:
        room=rooms[search["room"]]
        x,z=search["stand"]
        area=[x-.39,z-.39,x+.39,z+.39]
        require(inside(area,room["rect"]),"blocked approach "+search["id"])
        keep.append((room["floor"],search["id"],area))
    for o in p["openings"]:
        if o["kind"] not in ("passage","door"):
            continue
        x,y,z=o["at"]
        a,b=o["width"]*.5+.019,(1.24 if o["kind"]=="door" else .764)
        if o["wall"] in ("east","west"):
            a,b=b,a
        keep.append((o["floor"],o["id"],[x-a,z-b,x+a,z+b]))
    for floor,name,rect in keep:
        for key,(level,area) in fixed.items():
            require(level!=floor or not parts._intersects(area,rect),f"{key} blocks {name}")
    city_wallfit.check(p)
    sight_clearance.check(p)


def views(p):
    w,d=p["width"]*.5,p["depth"]
    h=sum(v["height"] for v in p["floors"])
    axis=next(o["u"] for o in p["openings"] if o["id"]=="entry")
    y=1.57-p["aprons"][0]["drop"] if p["aprons"] else 1.32
    if p["counter"].get("retained")=="front":
        y=1.62-p["counter"]["steps"]["drop"]
    v=dict(street=[w+.84,y,8.62,0,h*.421,-.22,65],
           front=[-.14,y,max(w*1.53,8.412),0,h*.498,-.19,59],
           approach=[axis+.411,y+.194,3.71,axis,1.954,-.12,72],
           rear=[w+.54,h+2.881,-d-6.114,.043,h*.654,-d+.317,65],
           west=[-w-3.231,h+2.117,-d*.76,-w+.04,h*.61,-d*.47,72],
           east=[w+2.643,h+1.881,-d*.19,w-.126,h*.596,-d*.48,74],
           roof=[w*1.224,h+d*.775,-d*.16,.057,h,-d*.5,78])
    if p["condition"]:
        x,y,z=next(o["reader"] for o in p["openings"] if "reader" in o)
        v["reader"]=[x-.397,y-.22,1.211,x,y,z,54]
    for o in p["openings"]:
        if o["kind"]=="shopfront":
            u=o["u"]
            v["display"]=[u+.259,1.493,1.057,u,1.039,-.661,59]
            break
    if p["access"]=="inaccessible":
        v["lock"]=[axis+.31,1.375,.883,axis,1.056,.012,56]
        steps=p["counter"]["steps"]
        if p["counter"].get("retained")=="front":
            v["approach"]=[axis+.431,y,steps["length"]+1.6,axis,.81,-.12,74]
            v["plinth"]=[w-.712,y-.31,1.763,w*.618,-.71,.05,59]
        v["stoop"]=[axis+1.825,1.36-steps["drop"],steps["length"]+1.376,axis,-.053,.293,69]
        if p["counter"]["trade"]=="cameras":
            v["camera"]=[u+.847,1.558,1.737,u-.112,2.174,-.412,32]
        return v
    s=p["counter"]["hand"]
    for room in p["rooms"]:
        l,b,e,f=room["rect"]
        x=(l+e)*.5
        h=next(row["y"] for row in p["floors"] if row["id"]==room["floor"])
        key=room["id"]
        z=(b+f)*.5
        eye=h+1.622
        if key=="hall":
            v[key]=[x,eye,f-.644,x,2.849,b+.392,74]
        elif key=="landing":
            v[key]=[x,eye,f-1.675,x,2.874,f+3.52,76]
        elif key=="sales":
            o=next(q for q in p["fixtures"] if q["id"]=="till")
            u,a,t=o["at"]
            v[key]=[x-s*.502,eye,f-.748,u,1.149,t,74]
            v["counter"]=[*o["operator"][:1],1.469,o["operator"][1],u,1.059,t,56]
            if e-l<=4.35:
                wall=l if s>0 else e
                v["stock"]=[wall+s*1.49,1.47,t-.376,wall,1.321,t,69]
            else:
                g=next(q for q in p["fixtures"] if q["id"]=="samples")
                x,z=parts._point(g,0,1.347)
                v["stock"]=[x,1.48,z,g["at"][0],1.226,g["at"][2],68]
        elif key=="office":
            o=next(q for q in p["fixtures"] if q["id"]=="ledger")
            u,a,t=o["at"]
            if p["stairs"]:
                v[key]=[x+s*.721,eye,b+.653,u,h+1.088,t,72]
            else:
                v[key]=[x+.6,eye,f-.924,u,h+1.088,t,72]
        elif key=="receiving":
            u,a,t=next(q["at"] for q in p["fixtures"] if q["id"]=="cartons")
            v[key]=[x+s*.479,eye,f-.499,u,h+1.285,t,81]
        else:
            v[key]=[x,eye,f-.689,x+s*(1 if key=="repair" else -1),h+1.288,z,77]
    if any(q["id"]=="proofs" for q in p["fixtures"]):
        h=p["floors"][0]["height"]
        v["portrait"]=[1.214,h+1.609,-5.638,-1.021,h+1.255,-3.218,71]
        v["enlarger"]=[-.961,h+1.537,-9.794,.766,h+1.356,-10.412,63]
        v["wash"]=[-1.337,h+1.601,-18.471,.614,h+1.297,-17.837,68]
    if any(q["id"]=="patient" for q in p["fixtures"]):
        v["exam"]=[1.847,1.606,-2.888,.005,1.058,-3.864,65]
        v["waiting"]=[-4.009,1.587,-2.347,-1.802,1.142,-4.996,71]
    return v


def specialist(p,rooms):
    """Fit the deep negative room or side-by-side consulting suite where space permits."""
    sale,office=rooms["sales"],rooms["office"]
    l,b,e,f=sale.rect
    left,back,right,front=office.rect
    trade=p["counter"]["trade"]
    if p["counter"]["hand"]!=-1:
        return
    if (trade=="optician" and len(p["floors"])==1 and 5.71<e-l<5.81
            and 6.03<f-b<6.15 and 3.28<right-left<3.36):
        sale.add("waiting","valley_props/bench",e-.39,b+1.66,-90,solid=("wood",1.8,.87,.568,-.019))
        sale.add("panorama","lunch_room/hills",e-.017,b+1.66,-90,y=1.80)
        sale.light(e-1.439,b+1.554,warm=True)
        office.add("patient","parlor/mid_century_lounge_chair",left+.59,back+2.52,90,
                   solid=("wood",.862,1.045,.896))
        office.post("appointments",right-.005,back+1.947,-90,y=1.72,label="SIGHT TESTS",
                    cards=[["HILL","9 AM","READING"],["BELL","10 AM","FITTING"],
                           ["KNAPP","NOON","RECHECK"],["PARK","3 PM","REPAIR"]])
        office.add("study","homestead/landscape",left+.015,front-.725,90,y=1.728)
        office.light(left+.83,back+2.442,warm=True)
    if (trade=="cameras" and "repair" in rooms and 4.39<e-l<4.51 and 12.47<f-b<12.56
            and 6.35<right-left<6.42 and 7.12<front-back<7.2
            and 15.98<rooms["repair"].rect[3]-rooms["repair"].rect[1]<16.11):
        for i,key in enumerate(("fern","sorrel")):
            sale.add("study"+str(i),"homestead/"+key,l+.016,-7.97-1.89*i,90,y=1.753)
        sale.add("valley","lunch_room/hills",e-.017,-3.592,-90,y=1.741)
        sale.post("prints",l+.005,-3.774,90,y=1.795,label="PRINT ORDERS",
                  cards=[["PARK","5 BY 7","6 COPIES"],["BELL","8 BY 10","MATTE"],
                         ["PERRY","WEDDING","HOLD"],["ROSS","PROOFS","PAID"]])
        chair=next(q for q in p["fixtures"] if q["id"]=="chair")
        chair.update(at=[left+.991,chair["at"][1],-3.18],yaw=90)
        office.add("river","lunch_room/hills",right-.017,-4.12,-90,y=1.722)
        office.light(left+.84,-3.043,warm=True)
        lab=rooms["repair"]
        for key,z in (("proofs",-10.42),("wash",-17.83)):
            table=lab.add(key,"valley_props/shopbench",e-.529,z,-90,solid=("wood",2.45,.90,.82))
            put(table,"homestead/loose_pages",-.898,.9,.02,-11)
        rack(lab,"reagents",l+.46,-17.162,90)
        lab.post("baths",l+.005,-19.45,90,y=1.646,label="FILM ROOM",
                 cards=[["FIRST","DEVELOP","7 MIN"],["SECOND","STOP","30 SEC"],
                        ["THIRD","FIX","5 MIN"],["FINAL","WASH","10 MIN"]])
