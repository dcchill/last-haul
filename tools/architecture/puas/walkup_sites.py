"""Residential side entries, short cross courts and deep rail lodgings."""
import re
from .city_plan import Storey, surveyed, validate, require
from .lunch_sites import Grid, number


def block(frame,brief):
    required={"id","title","parcel","trade","seed"}
    require(isinstance(brief,dict) and required<=brief.keys()<=required|{"fit","rise","history","office","base"},
            "walkup requires a named occupation")
    key,seed,title,trade=(brief[k] for k in ("id","seed","title","trade"))
    require(type(key) is str and re.fullmatch("[a-z][a-z0-9_]{2,42}",key)
            and type(title) is str and re.fullmatch("[A-Za-z][A-Za-z '&.-]{2,22}",title)
            and type(seed) is int and 0<=seed<=2147483647 and trade in ("porters","rooms","tenement")
            and brief["parcel"]==frame["parcel_id"],"invalid walkup identity")
    q=frame["proposal"]
    site,e=frame["site"],frame["entry"]
    w,d=frame["width"],frame["depth"]
    retained=brief.get("base")=="retaining"
    require(retained==("base" in brief) and frame["issues"]==(["undercroft review"] if retained else []),
            "unresolved walkup frame or wrong foundation")
    require(frame["review_only"] is True and not site["fixture"] and q["family"]=="walkup"
            and q["proposed_storeys"] in (3,4) and q["proposed_access"]=="partial" and
            not site["reversed"] and frame["radius"]==0
            and not frame["upper_extension"]["required"] and not frame["upper_extension"]["bridge_review"]
            and d==frame["level_depth_m"]==frame["total_depth_m"],"needs regular residential frontage")
    deep=12.86<=w<=17.21 and 21.1<=d<=(49.1 if retained else 33.25)
    require(deep or 22.95<=w<=41.55 and 11.51<=d<=15.83,"unsupported walkup dimensions")
    p=surveyed(key,frame["parcel_id"],site["edge"],w,d,frame["origin"][1],site["shift_m"],site["setback_m"])
    require(all(p[k]==frame[k] for k in ("survey_sha256","origin","yaw")) and
            all(site[k]==p["site"][k] for k in ("id","frontage","boundary_id","footprint")),"repeat survey")
    lo,hi=frame["grade"]["floor_clearance_m"]
    require(.07999<=lo<=hi<=(4.11 if retained else 1.80) and all(abs(p["origin"][1]-y-v)<.00003 for y,v in
            zip(frame["grade"]["terrain_m"],(hi,lo))),"unsupported walkup grade")
    require(e and e["kind"]=="slab" and e["standard_slope"] and e["street"]==site["frontage"]["street"]
            and e["floor_y_m"]==p["origin"][1] and e["door_xz_m"]==[e["offset_m"],-.15]
            and .99<=w/2-abs(e["offset_m"])<=(2.04 if retained else 1.355)
            and 0<=e["drop_m"]<=e["length_m"]*.32
            and e["gap_m"]>=e["length_m"]+.21 and e["max_walk_step_m"]<=.12,"entry misses side hall")
    party={}
    for wall in frame["party_walls"]:
        if wall["ground"] or wall["full_depth"]:party.setdefault(wall["wall"],wall["owner"])
    for k,side in (("rear","rear"),("west","left"),("east","right")):
        edge=frame["returns"][side]
        if isinstance(edge,str) and edge.startswith(("blocked by ","oblique ")):party.setdefault(k,edge.split()[-1])
    x=e["offset_m"]
    hall=max(2.25,w*.5-abs(x)+.570)
    office_max=w-8.38-(hall-2.25)
    h=brief.get("rise",3.63 if deep else 3.754)
    office=brief.get("office",min(4.665,office_max) if deep else 5.624)
    require("front" not in party and number(h,3.52,3.811) and number(office,4.438,min(6.28,office_max)),
            "insufficient space for the caretaker")
    history=brief.get("history",title+" kept one flat for the caretaker after a rail crew moved away.")
    require(isinstance(history,str) and 12<=len(history.strip())<=450,"missing residence history")
    p.update(title=title,seed=seed,archetype="walkup/1",access="partial",usage="residential",party=party,
          history=history,construction="Common brick bearing walls, white oak stair enclosure and plaster partitions",
          roof="Standing seams behind a zinc cap with iron scuppers",loot_table="office_desk",
          spawn=[x,-e["drop_m"],e["length_m"]+.211],lamps=[[x,2.57,.41]],
          aprons=[dict(portal="entry",span=min(1.804,e["span_m"]),length=e["length_m"],drop=e["drop_m"])],
          service=dict(entry=x,rise=h,side=1 if x<0 else -1,deep=deep,trade=trade,office=office,
                     foundation=round(hi+.15,5),levels=q["proposed_storeys"]))
    if retained:
        from .walkup_grade import retaining
        retaining(p,frame,hall)
    return p


def ground(g,f):
    w,b=g.width,g.back
    deep=g.s["deep"]
    hall=g.s.get("hall",2.25)
    split=-5.72
    C=hall+.16+g.s["office"]+.16
    g.s["caretaker"]=C
    # The public hall is beside a locked stair to the upper leases.
    g.cross(f,"desk",split,0,C-.16)
    g.divide(f,"core",hall+.16,b,-.3)
    g.divide(f,"flat",C,b,-.3)
    f.room("lobby","vestibule",g.rect(0,split,hall,-.3))
    f.room("tenants","private_stair",g.rect(0,b,hall,split-.16),False)
    f.room("office","management",g.rect(hall+.16,split,C-.16,-.3))
    g.door(f,"entry","front","lobby",g.s["entry"],"exterior",1.204)
    g.door(f,"tenant","desk","tenants",g.x(1.169),"lobby",1.168,"sealed")
    g.door(f,"rent","core","lobby",-1.506,"office",1.381)
    g.door(f,"flat","flat","office",-1.506,"living",1.213,"operable")
    g.door(f,"bench","desk","repair",g.x(hall+1.196),"office",1.322)
    repair=b
    store_back=b
    if g.s.get("paired"):
        # A locked service passage at the end of the private stair reaches
        # the wash floor and the linen store on the lane.
        store_back=-.693*g.p["depth"]
        length=(store_back+b-.16)*.5
        g.cross(f,"rear_service",store_back,hall+.16,w)
        f.room("laundry","private_laundry",g.rect(hall+.16,b,C-.16,store_back-.16),False)
        f.room("sheets","linen_store",g.rect(C,b,w,store_back-.16),False)
        g.door(f,"laundry","core","tenants",length,"laundry",1.255,"sealed")
        g.door(f,"sheets","flat","laundry",length,"sheets",1.238,"sealed")
    if deep:
        repair=-11.546
        g.cross(f,"plant",repair,hall+.16,C-.16)
        f.room("plant","boiler_room",g.rect(hall+.16,store_back,C-.16,repair-.16),False)
        g.door(f,"boiler","plant","plant",g.x(hall+1.246),"repair",1.163,"sealed")
    f.room("repair","maintenance",g.rect(hall+.16,repair,C-.16,split-.16))
    if deep:
        D=-10.674
        E=-14.361
        U=C+3.281
        f.room("living","living_room",g.rect(C,split,w,-.3))
        g.cross(f,"dining",split,C,w)
        f.room("kitchen","kitchen",g.rect(C,D,w,split-.16))
        g.door(f,"meal","dining","kitchen",g.x(w-1.009),"living",1.367)
        g.cross(f,"bath",D,C,w)
        g.cross(f,"sleep",E,C,w)
        g.divide(f,"wet",U+.16,E,D-.16)
        f.room("bath","washroom",g.rect(C,E,U,D-.16))
        f.room("passage","passage",g.rect(U+.16,E,w,D-.16))
        g.door(f,"quiet","bath","passage",g.x(w-.812),"kitchen",1.207)
        g.door(f,"bath","wet","bath",D-1.253,"passage",1.123,"operable")
        f.room("bedroom","bedroom",g.rect(C,-19.266,w,E-.16))
        g.door(f,"bed","sleep","bedroom",g.x(w-.854),"passage",1.234)
        g.cross(f,"reserve",-19.266,C,w)
        f.room("reserve","private_store",g.rect(C,store_back,w,-19.426),False)
        g.door(f,"reserve","reserve","reserve",g.x(w-1.143),"bedroom",1.071,"sealed")
    else:
        # Broad lots give each quiet room its own street windows.
        U=C+5.591
        V=U+6.778
        g.cross(f,"quiet",split,C,V-.16)
        g.divide(f,"breakfast",U,b,-.3)
        g.divide(f,"family",V,b,-.3)
        f.room("living","living_room",g.rect(C,split,U-.16,-.3))
        f.room("kitchen","kitchen",g.rect(C,b,U-.16,split-.16))
        g.door(f,"meal","quiet","kitchen",g.x(U-1.151),"living",1.321)
        f.room("bedroom","bedroom",g.rect(U,split,V-.16,-.3))
        g.door(f,"sleep","breakfast","living",-1.413,"bedroom",1.322)
        f.room("bath","washroom",g.rect(U,b,U+3.437,split-.16))
        g.divide(f,"linen",U+3.597,b,split-.16)
        f.room("linen","linen_store",g.rect(U+3.597,b,V-.16,split-.16),False)
        g.door(f,"bath","quiet","bath",g.x(U+2.389),"bedroom",1.108,"operable")
        g.door(f,"linen","quiet","linen",g.x(U+4.998),"bedroom",1.118,"sealed")
        f.room("family","flat",g.rect(V,b,w,-.3),False)
        g.door(f,"family","family","bedroom",-2.734,"family",1.126,"sealed")


def upper(g,f):
    key=f.key
    w,b=g.width,g.back
    count=2 if g.s["deep"] else max(3,int(w/6.91))
    core=g.s.get("hall",2.25)
    rear=b+1.937
    if g.s.get("paired"):
        from .walkup_grade import paired
        paired(g,f,core)
        return
    hall=key+"_corridor"
    g.divide(f,"stair",core+.16,b,-.3)
    f.room(key+"_stair","private_stair",g.rect(0,b,core,-.3),False)
    g.cross(f,"landing",rear,core+.16,w)
    f.room(hall,"private_hall",g.rect(core+.16,b,w,rear-.16),False)
    g.door(f,hall,"stair",key+"_stair",b+.871,hall,1.169,"sealed")
    L=core+.16
    for j in range(count):
        R=core+.16+(w-core-.16)*(j+1)/count
        n=key+"_flat"+str(j)
        if j+1<count:g.divide(f,n,R,rear,-.3)
        f.room(n,"flat",g.rect(L,rear,R-(.16 if j+1<count else 0),-.3),False)
        g.door(f,n,"landing",hall,g.x((L+R)*.5),n,1.146,"sealed")
        g.p["directory"][n]=str(1+int(key[-1]))+chr(65+j)
        L=R


def daylight(g,levels):
    for r in g.p["rooms"]:
        f=levels[r["floor"]]
        l,b,u,a=r["rect"]
        for side,edge,t,v in (("front",a+.3,l,u),("rear",b-g.back,l,u),
                              ("east",u-g.width/2,b,a),("west",l+g.width/2,b,a)):
            if abs(edge)>.001 or side in g.p["party"] or r["id"]=="lobby":continue
            if r["use"]=="private_hall" and side!="rear":continue
            if side!="front" and r["reachable"]:continue
            q=max(1,int((v-t)/2.331))
            if side in ("east","west"):q=max(1,int((v-t)/4.159))
            for i in range(q):
                step=(v-t)/q
                f.cut(f'{r["id"]}_{side}{i}',side,r["id"],t+step*(i+.5),.871,
                      min(1.318,step-.579),1.764)


def program(frame,brief):
    p=block(frame,brief)
    g=Grid(p)
    levels={"street":Storey(p,"street",g.s["rise"])}
    ground(g,levels["street"])
    p["directory"]={"living":"1A"}
    if not g.s["deep"]:p["directory"]["family"]="1B"
    for i in range(1,g.s["levels"]):
        key="lease"+str(i)
        levels[key]=Storey(p,key,3.235)
        upper(g,levels[key])
    p["stairs"]=[dict(id="tenant",floors=list(levels),state="sealed",rect=g.rect(0,-11.142,2.25,-5.88))]
    daylight(g,levels)
    validate(p)
    from .walkup_sites_furnish import fit
    fit(p)
    return validate(p)


def views(p):
    from .walkup_sites_furnish import cameras
    return cameras(p)
