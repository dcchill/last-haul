"""Three storeys on a measured party-wall lot. No changes to the Rowan plan."""
from math import ceil
import re

from .city_plan import Storey, surveyed, validate
from .lunch_sites import Grid, number
from .plan import require


TRADE={"chemist":("pharmacy","pharmacy_shelf"),"stationer":("stationery","office_desk"),
       "lamps":("lamps",""),"tailor":("alterations","")}


def base(frame,brief):
    require(isinstance(brief,dict) and {"id","title","trade","parcel","seed"}<=brief.keys()<=
            {"id","title","trade","parcel","seed","history","rise","courses","split","fit"},
            "incomplete shop flat brief")
    name,trade,title,seed=(brief[k] for k in ("id","trade","title","seed"))
    require(isinstance(name,str) and re.fullmatch("[a-z][a-z0-9_]{2,43}",name) and
            isinstance(title,str) and re.fullmatch("[A-Za-z][A-Za-z '&.-]{2,24}",title)
            and type(seed) is int and 0<=seed<=2147483647 and isinstance(trade,str) and
            trade in TRADE and brief["parcel"]==frame["parcel_id"],"invalid shop flat tenancy")
    site=frame["site"]
    proposal=frame["proposal"]
    access=proposal["proposed_access"]
    w,d=frame["width"],frame["depth"]
    require(5.06<=w<=12.52 and 16.35<=d<=31.12 and frame["review_only"] is True and
        not site["fixture"] and not site["reversed"] and proposal["family"]=="shop_flat" and
        proposal["proposed_storeys"]==3 and access in {"inaccessible","partial"} and frame["radius"]==0
        and d==frame["level_depth_m"]==frame["total_depth_m"] and not frame["upper_extension"]["required"]
        and not frame["upper_extension"]["bridge_review"],"shop requires a regular three-storey lot")
    occupied=access=="partial"
    require(occupied==bool(TRADE[trade][1]),"unfitted retail occupation for reserved access")
    p=surveyed(name,frame["parcel_id"],site["edge"],w,d,frame["origin"][1],site["shift_m"],site["setback_m"])
    require(all(p[k]==frame[k] for k in ("survey_sha256","yaw","origin")) and
            all(site[k]==p["site"][k] for k in ("footprint","boundary_id","id","frontage")),
            "repeat shop flat survey")
    grade=frame["grade"]
    low,high=grade["floor_clearance_m"]
    require(.07999<=low<=high<2.92 and all(abs(p["origin"][1]-v-t)<.00003 for v,t in
            zip(grade["terrain_m"],(high,low))),"shop flat unsupported at grade")
    owners={}
    for row in frame["party_walls"]:
        if row["ground"] or row["full_depth"]:owners.setdefault(row["wall"],row["owner"])
    for wall,key in (("east","right"),("west","left"),("rear","rear")):
        edge=frame["returns"][key]
        if isinstance(edge,str) and edge.startswith(("blocked by ","oblique ")):
            owners.setdefault(wall,edge.split()[-1])
    require("front" not in owners,"shared frontage")
    rise=brief.get("rise",3.798 if occupied else 3.94)
    bays=brief.get("courses",max(3,round(w/2.119)))
    require(number(rise,3.725,4.054) and type(bays) is int and 3<=bays<=7
            and 1.682<=w/bays<=3.548,"shop flat street height or bay spacing")
    e=frame["entry"]
    if occupied:
        require(e and w>=5.18 and d>=20.26 and high<=1.683 and e["kind"]=="slab" and
                e["street"]==site["frontage"]["street"] and e["standard_slope"] and
                e["door_xz_m"]==[e["offset_m"],-.15] and e["floor_y_m"]==p["origin"][1]
                and 0<=e["drop_m"]<=e["length_m"]*.32 and e["gap_m"]>=e["length_m"]+.209
                and e["max_walk_step_m"]<=.12 and abs(e["offset_m"])<=w/2-1.016,
                "shop flat storage or access unresolved")
        x=e["offset_m"]
        p["spawn"]=[x,-e["drop_m"],e["length_m"]+.211]
        p["aprons"]=[dict(portal="entry",span=min(1.787,e["span_m"]),drop=e["drop_m"],length=e["length_m"])]
    else:
        require(e is None and "split" not in brief,"street access to a closed shop")
        x=-w*.231
        p["aprons"]=[]
    story=brief.get("history",title+" began as a family "+TRADE[trade][0]+" shop. "+
        ("The upper store still holds the lease files." if occupied else "The proprietor shuttered the windows."))
    require(isinstance(story,str) and 12<=len(story.strip())<=450,"missing shop flat history")
    p.update(title=title,seed=seed,archetype="shop_flat/1",usage="commercial",history=story,access=access,
       construction="Timber joists across common brick walls, shop lights under upper double hung windows",
       roof="Stepped parapet, standing seams and two chimney stacks",
       stairs=[],party=owners,lamps=[[x,2.654,.433]],loot_table=TRADE[trade][1],
       service=dict(entry=x,side=1 if x<0 else -1,rise=rise,bays=bays,trade=trade,
          foundation=round(high+.148,5),approach=e["gap_m"] if e else site["frontage"]["gap_m"],
          curb=[round(p["origin"][1]-v,5) for v in grade["corners_y_m"][:2]]))
    return p


def street(g,f,front,hall,edge,active):
    x=g.s["entry"]
    g.door(f,"entry","front",front,x,"exterior",1.20,"open" if active else "sealed")
    axis=g.S*x+g.width/2
    for name,l,r in (("outer",.063,axis-.787),("inner",axis+.787,edge-.073)):
        if r-l<.819:continue
        n=max(1,ceil((r-l)/2.683))
        step=(r-l)/n
        for i in range(n):
            f.cut(name+str(i),"front",front,g.x(l+(i+.5)*step),.608,step-.169,2.272,"shopfront")
    mid=g.x((edge+.16+g.width)/2)
    if active:
        f.cut("stair_display","front",hall,mid,.669,1.079,2.21,"shopfront")
    else:
        g.door(f,"tenant","front",hall,mid,"exterior",1.081,"sealed")
    require(any(o["kind"]=="shopfront" and o["b"]==front for o in g.p["openings"]),
            "insufficient width for a shop display")


def attic(g,f):
    w,d=g.width,g.back
    f.room("attic","private_store",g.rect(0,d,w,-.3),False)
    for i in range(g.s["bays"]):
        step=w/g.s["bays"]
        f.cut("attic_light"+str(i),"front","attic",g.x(step*(i+.5)),.812,min(1.253,step-.518),1.693)


def closed(g,shop,flat,top):
    end=g.width-1.683
    for floor,front,rear,core in ((shop,"display","work","stair"),(flat,"parlor","bed","landing")):
        split=round(g.back*(.617 if floor is shop else .474),5)
        g.cross(floor,"rooms",split,0,end)
        g.divide(floor,"stair",end+.16,g.back,-.3)
        floor.room(front,TRADE[g.s["trade"]][0] if floor is shop else "sitting",g.rect(0,split,end,-.3),False)
        floor.room(rear,"workroom" if floor is shop else "bedroom",g.rect(0,g.back,end,split-.16),False)
        floor.room(core,"private_stair",g.rect(end+.16,g.back,g.width,-.3),False)
        g.door(floor,"lease_"+front,"stair",front,-4.451,core,1.139,"sealed")
        g.door(floor,"rear_"+front,"rooms",rear,g.x(end*.611),front,1.093,"sealed")
    street(g,shop,"display","stair",end,False)
    for o in g.p["openings"]:
        if o["kind"]=="shopfront":
            g.p["lamps"].append([o["u"],o["at"][1]+1.892,-.433])
    g.upper_lights(flat,"parlor","landing",end)
    g.p["stairs"]=[dict(id="private",floors=["street","flat","attic"],state="sealed",
                        rect=g.rect(end+.16,g.back,g.width,-.3))]
    attic(g,top)


def retail(g,shop,split):
    w,d=g.width,g.back
    edge=w-1.683
    cut=-8.301
    g.s.update(shop=edge,split=split)
    g.divide(shop,"stair",edge+.16,cut,-.30)
    g.cross(shop,"shop",cut,0,w)
    g.cross(shop,"stock",split,0,w)
    shop.room("hall","stair_hall",g.rect(edge+.16,cut,w,-.30))
    shop.room("sales","retail",g.rect(0,cut,edge,-.30))
    g.door(shop,"vestibule","stair","sales",-1.292,"hall",1.559)
    street(g,shop,"sales","hall",edge,True)
    side=w>=6.20
    room=w if not side else min(6.173,w-2.358)
    g.s["counter"]=room
    shop.room("counter","dispensary" if g.s["trade"]=="chemist" else "paper_counter",
              g.rect(0,split,room,cut-.16))
    g.door(shop,"orders","shop","counter",g.x(min(edge-.733,2.758)),"sales",1.318)
    if side:
        g.divide(shop,"screen",room+.16,split,cut-.16)
        shop.room("work","consultation" if g.s["trade"]=="chemist" else "printshop",
                  g.rect(room+.16,split,w,cut-.16))
        g.door(shop,"consult","screen","counter",split+3.351,"work",1.205)
        if split< -17.61:
            g.door(shop,"staff","screen","counter",cut-1.64,"work",1.221)
    # On a deep lot, reserve wrapping and dispatch at the back of the shop.
    rear=d
    if split-d>8.437:
        rear=round(split-4.865,5)
        g.cross(shop,"receiving",rear,0,w)
        shop.room("shipping","receiving",g.rect(0,d,w,rear-.16))
        g.door(shop,"receiving","receiving","shipping",g.x(w-1.54),"reserve",1.352)
    shop.room("reserve","stockroom",g.rect(0,rear,w,split-.16))
    g.door(shop,"stock","stock","reserve",g.x(room-1.206),"counter",1.235,"operable")
    g.p["stairs"]=[dict(id="stairs",floors=["street","flat"],state="open",a="hall",b="landing",
                  rect=g.rect(edge+.16,cut+.046,w,cut+6.205),steps=22,travel="-z"),
                  dict(id="hatch",floors=["flat","attic"],state="sealed",
                       rect=g.rect(edge+.392,-9.995,w-.208,-8.743))]
    left=g.p["stairs"][0]["rect"][0]
    for j in range(3):
        g.p["lamps"].append([left+.215,2.372+j*g.s["rise"]*.36,cut+5.611-j*2.239])
    g.p["lamps"].append([g.x(w-.367),g.s["rise"]+2.215,-9.167])


def apartment(g,f):
    w,d=g.width,g.back
    edge=w-1.683
    cut=-10.286
    kitchen=-14.781
    bed=-18.186
    # Cross hall, rear sleeping room and a separate laundry if the back is deep.
    if d> -21.46:bed=-17.646
    g.divide(f,"string",edge+.16,cut,-.3)
    g.cross(f,"breakfast",cut,0,w)
    f.room("living","parlor",g.rect(0,cut,edge,-.30))
    f.room("landing","landing",g.rect(edge+.16,cut,w,-8.255))
    g.door(f,"landing","string","living",-9.252,"landing",1.447)
    for i in range(g.s["bays"]-1):
        step=edge/(g.s["bays"]-1)
        f.cut("flat_light"+str(i),"front","living",g.x(step*(i+.5)),.779,min(1.276,step-.488),1.819)
    for name,z in (("wash",kitchen),("bedroom",bed)):
        g.cross(f,name,z,0,w)
    f.room("kitchen","kitchen",g.rect(0,kitchen,w,cut-.16))
    g.door(f,"breakfast","breakfast","kitchen",g.x(w-.763),"landing",1.264)
    wet=min(3.642,w-1.588)
    g.s["wet"]=wet
    g.divide(f,"bath",wet+.16,bed,kitchen-.16)
    f.room("bath","washroom",g.rect(0,bed,wet,kitchen-.16))
    f.room("passage","passage",g.rect(wet+.16,bed,w,kitchen-.16))
    g.door(f,"wash","wash","passage",g.x(w-.758),"kitchen",1.204)
    g.door(f,"bath","bath","bath",kitchen-.983,"passage",1.102,"operable")
    rear=d
    if bed-d>7.557:
        rear=round(bed-4.476,5)
        g.cross(f,"study",rear,0,w)
        f.room("study","study",g.rect(0,d,w,rear-.16))
        g.door(f,"study","study","study",g.x(w-.824),"bedroom",1.244)
    f.room("bedroom","bedroom",g.rect(0,rear,w,bed-.16))
    g.door(f,"bedroom","bedroom","bedroom",g.x(w-.758),"passage",1.211)


def lights(g,levels):
    p=g.p
    for key,f in levels.items():
        for r in p["rooms"]:
            if r["floor"]!=key:continue
            l,b,u,a=r["rect"]
            if "rear" not in p["party"] and abs(b-g.back)<.001:
                n=max(1,int((u-l)/2.251))
                for i in range(n):
                    axis=l+(u-l)*(i+.5)/n
                    h,base=(.656,2.154) if r["reachable"] else (1.687,.876)
                    f.cut(r["id"]+"_rear"+str(i),"rear",r["id"],axis,base,min(1.268,(u-l)/n-.608),h)
            if r["reachable"]:continue
            for face,ext in (("east",u),("west",l)):
                if face in p["party"] or abs(abs(ext)-g.width/2)>.001:continue
                n=max(1,int((a-b)/4.417))
                for i in range(n):
                    axis=b+(a-b)*(i+.5)/n
                    f.cut(r["id"]+"_"+face+str(i),face,r["id"],axis,.981,1.148,1.587)


def program(frame,brief):
    p=base(frame,brief)
    g=Grid(p)
    shop=Storey(p,"street",g.s["rise"])
    flat=Storey(p,"flat",3.376)
    top=Storey(p,"attic",3.213)
    if p["access"]=="inaccessible":
        closed(g,shop,flat,top)
    else:
        d=p["depth"]
        split=brief.get("split",max(16.32,min(18.417,d-5.554)))
        require(number(split,16.201,min(d-3.886,19.552)),"shop stock room clearance")
        retail(g,shop,-split)
        apartment(g,flat)
        attic(g,top)
    lights(g,dict(street=shop,flat=flat,attic=top))
    validate(p)
    if p["access"]=="partial":
        from .shop_flat_sites_furnish import fit
        fit(p)
    return validate(p)


def views(plan):
    from .shop_flat_sites_views import poses
    return poses(plan)
