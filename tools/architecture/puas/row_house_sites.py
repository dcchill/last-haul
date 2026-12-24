"""Measured Richmond row houses with side or centre halls and service returns."""
from copy import deepcopy
from itertools import combinations
from math import ceil
import re

from . import city_wallfit, row_house, site_program, sight_clearance
from .city_plan import Storey, require
from .city_furnish import parts, put, inside, stock_check
from .counter_sites import edge,stoop
from .lunch_furnish import LevelRoom
from .row_house_furnish import pull


def program(frame,brief):
    site_program.check_brief(brief)
    rise=frame["upper_extension"]["rise_m"]
    design=row_house.section(frame,rise=rise)
    e=design["entry"]
    require(design["site"]==brief["parcel"] and frame["depth"]==frame["total_depth_m"]
            and not frame["radius"] and len(design["levels"])==2 and design["access"] in ("full","inaccessible")
            and not set(design["review"])-{"extended approach"} and (not e or not frame["entry"]["landing_m"]),
            "house needs a split level or unsolved site")
    require(not set(brief)-{"id","parcel","title","seed","fit","paint"}
            and re.fullmatch(r"[A-Za-z0-9][ A-Za-z0-9.&'-]{1,24}",brief["title"])
            and brief.get("paint","pine") in ("pine","wine","cast","cream"),"invalid house brief")
    p={k:deepcopy(frame[k]) for k in site_program.FIELDS}
    p.update(schema="puas/2",fixture=False,review_only=True,site=deepcopy(frame["site"]),
        id=brief["id"],title=brief["title"],seed=brief["seed"],usage="residential",
        roof="Standing seams and a capped brick chimney over a plaster ceiling.",
        history="A home office above the dining room kept accounts for the neighboring shops.",
        construction="Raised masonry house with double hung sashes and timber stair.",
        archetype="row_house/1",access=design["access"],row=deepcopy(design),
        party={q["wall"]:q["owner"] for q in design["party"]},condition="",
        rooms=[],volumes=[],floors=[],walls=[],openings=[],fixtures=[],searches=[],objectives=[],
        overrides={},aprons=[],stairs=[],lamps=[],joinery=[],loot_table="house_kitchen" if e else "")
    a,end,b,start=design["stair_rect"]
    axis=e["axis"] if e else (a+b)*.5
    p["row"].update(axis=axis,paint=brief.get("paint","pine"))
    if e:
        p.update(spawn=[axis,-e["drop"],e["length"]+.271],
                 aprons=[dict(portal="entry",span=e["span"],landing=0,length=e["length"],drop=e["drop"])])
        p["stairs"].append(dict(id="flight",state="open",floors=["street","upper"],a="hall",b="landing",
                                travel="-z",steps=design["steps"],rect=design["stair_rect"]))
        p["lamps"].extend([[a+.325,2.54+i*rise*.361,start-.594+(end-start)*.3635*i] for i in range(3)])
    else:
        p["row"]["steps"]=stoop(p)
        p["stairs"].append(dict(id="flight",state="sealed",floors=["street","upper"],
                                rect=design["stair_rect"]))
    p["lamps"].append([axis,2.596,.409])
    layout(p,rise,bool(e))
    if e:
        fit(p)
    site_program.validate_fit(p,frame,brief)
    p["views"]=site_program.check_views(p,views(p))
    return p


def windows(level,room,face,l,r,*,high=False):
    count=max(1,int((r-l)/2.071+.25))
    pitch=(r-l)/count
    for i in range(count):
        key=room+"_"+face+("_arch_" if room=="parlor" and face=="front" else "_sash_")
        level.cut(key+str(i),face,room,l+(i+.5)*pitch,1.382 if high else .846,
                  min(pitch-1.03,1.169),1.046 if high else 1.679)


def layout(p,rise,live):
    row=p["row"]
    x=p["width"]*.5-.3
    z=-p["depth"]+.3
    a,end,b,_=row["stair_rect"]
    side=row["hand"] or 1
    central=not row["hand"]
    # Primary rooms face the street beside the entrance. On a centre-hall
    # site a second room opens from the opposite side of the stair.
    l,r=(-x,a-.16) if side>0 else (b+.16,x)
    require(r-l>=2.69,"front rooms too narrow")
    axis=row["axis"]
    door=min(1.137,round(min(axis-a,b-axis)*2-.177,5))
    require(door>=1.021,"entry outside stair hall")
    s=Storey(p,"street",rise)
    s.room("hall","stair_hall",[a,end,b,-.3],live)
    s.cut("entry","front","hall",axis,0,door,2.207,"door","operable" if live else "sealed")
    def passage(f,key,wall,target,origin,q,w=1.209,shut=False):
        kind="door" if shut or not live else "passage"
        state="sealed" if not live else "operable" if shut else "open"
        f.cut(key,wall,target,q,0,w,2.175,kind,state,origin)
    s.wall("aisle","east" if side>0 else "west",a if side>0 else b,(end-.3)*.5,-end-.3,.16)
    s.wall("return","front",0,end,x*2,.16)
    s.room("parlor","living_room",[l,-4.958,r,-.3],live)
    s.room("dining","dining_room",[l,end,r,-5.118],live)
    s.wall("supper","front",(l+r)*.5,-4.958,r-l,.16)
    passage(s,"vestibule","aisle","parlor","hall",-1.784)
    u=r-.883 if side>0 else l+.883
    passage(s,"supper","supper","dining","parlor",u)
    passage(s,"galley","return","kitchen","dining",u)
    if central:
        s.wall("other","west",b,(end-.3)*.5,-end-.3,.16)
        s.room("study","office",[b+.16,end,x,-.3],live)
        passage(s,"study_door","other","study","hall",-1.827)
        windows(s,"study","front",b+.16,x)
        passage(s,"breakfast","return","kitchen","study",b+1.183)
    windows(s,"parlor","front",l,r)
    s.room("kitchen","kitchen",[-x,z,x,end-.16],live)
    if "rear" not in p["party"]:
        # In a shallow return the suspended cabinets and fridge run along
        # the rear wall. Reserve it all the way past the edge of the hood.
        l0,r0=-x,x
        if live and end-.16-z<=5.559:
            if side>0:
                l0+=5.126
            else:
                r0-=5.126
        if r0-l0>1.83:
            windows(s,"kitchen","rear",l0,r0,high=True)
    t=Storey(p,"upper",3.234)
    windows(t,"bedroom","front",-x,x)
    t.room("bedroom","bedroom",[-x,-3.794,x,-.3],live)
    t.wall("night","front",0,-3.794,2*x,.16)
    if not live:
        t.room("lodging","guest_room",[-x,z,x,-3.954],False)
        passage(t,"guest_entry","night","lodging","bedroom",u)
        if "rear" not in p["party"]:
            windows(t,"lodging","rear",-x,x)
        return
    # Use a separate washroom at the rear on a deep house. The shallow
    # plan puts the bathroom parallel to the stair instead.
    deep=end-z>=6.038
    split=end-2.281 if deep else z
    row["deep"]=deep
    t.room("landing","landing",[a,split,b,end])
    t.wall("string","east" if side>0 else "west",a if side>0 else b,
           (split-3.954)/2,-split-3.954,.16)
    passage(t,"landing_gate","string","workroom","landing",end-1.112)
    if central:
        t.wall("other","west",b,(split-3.954)/2,-split-3.954,.16)
        name="guest" if deep else "bath"
        t.room(name,"guest_room" if deep else "bathroom",[b+.16,split,x,-3.954])
        passage(t,"inner","other",name,"landing",end-1.16,1.117,True)
    if deep:
        t.wall("return","front",0,split,x*2,.16)
        sep=.049*side
        t.wall("wet","east" if side>0 else "west",sep,(z+split-.16)*.5,split-.16-z,.16)
        dry=(-x,sep-.16) if side>0 else (sep+.16,x)
        wet=(sep,x) if side>0 else (-x,sep)
        # With a centre hall, both doors connect through the adjacent rooms.
        if central:
            dry=(-x,1.08)
            wet=(1.24,x)
            p["walls"][-1]["x"]=1.24
        t.room("rear_room","guest_room",[dry[0],z,dry[1],split-.16])
        t.room("bath","bathroom",[wet[0],z,wet[1],split-.16])
        passage(t,"return_door","return","rear_room","workroom",(l+r)*.5,1.119,True)
        passage(t,"wash","return","bath","guest" if central else "landing",
                (wet[0]+wet[1])*.5 if central else (a+b)*.5,1.102,True)
        if "rear" not in p["party"]:
            windows(t,"rear_room","rear",*dry)
    elif not central:
        require(r-l>=5.723,"no return for short house")
        if side<0:
            t.wall("wet","east",r-2.704,(split-3.954)/2,-split-3.954,.16)
            t.room("bath","bathroom",[r-2.704,z,r,-3.954])
            r-=2.864
        else:
            t.wall("wet","west",l+2.704,(split-3.954)/2,-split-3.954,.16)
            t.room("bath","bathroom",[l,z,l+2.704,-3.954])
            l+=2.864
        passage(t,"wash","wet","workroom","bath",z+1.696,1.112,True)
    t.room("workroom","office",[l,split,r,-3.954])
    passage(t,"bedroom_entry","night","workroom","bedroom",u,1.143,True)
    if not deep and "rear" not in p["party"]:
        windows(t,"workroom","rear",l,r)


def built(r,key,x,z,a,size,surface="wood"):
    item=parts._place(r.id,key,"joinery/"+key,x,z,a,y=r.datum,solid=(surface,*size))
    r.plan["joinery"].append(item)


def fit(p):
    rooms={q["id"]:LevelRoom(p,q) for q in p["rooms"]}
    s=p["row"]["hand"] or 1
    for r in rooms.values():
        l,b,e,f=r.rect
        x,z=(l+e)*.5,(b+f)*.5
        if r.id=="hall":
            r.add("mat","main_street/entry_mat",x,-1.716)
            r.light(x,-1.616,warm=True)
        elif r.id=="landing":
            r.light(x,z,warm=True)
        elif r.id=="parlor":
            r.add("sofa","valley_props/sofa",edge(r,-s,.561),z,s*90,y=.002,
                  solid=("wood",2.014,.931,.946,-.013))
            r.add("landscape","homestead/landscape",edge(r,-s,.014),z,s*90,y=1.664)
            r.add("lamp","homestead/standard",edge(r,-s,.519),f-.745,43*s,solid=("metal",.368,1.494,.368))
            r.add("rug","homestead/braid",x,z,y=.001)["span"]=[2.194,2.932]
            if e-l>3.72:
                r.add("low","homestead/reading",edge(r,-s,1.846),z,s*90,solid=("wood",1.1,.44,.6))
                r.add("pages","homestead/loose_pages",edge(r,-s,1.846),z,s*87,y=.44)
            if e-l>5:
                r.add("visitor","parlor/mid_century_lounge_chair",edge(r,s,2.059),f-1.116,s*-131,
                      solid=("wood",.862,1.045,.896))
            r.light(x,z,warm=True,shadow=True)
        elif r.id=="dining":
            a=edge(r,-s,1.149)
            r.add("table","homestead/dining",a,z,y=.001,solid=("wood",1.619,.991,1.666))
            for sign in (-1,1):
                r.add("meal_"+str(sign+1),"homestead/place",a+.439*sign,z-.163*sign,178 if sign>0 else 3,y=.767)
            r.add("mug","main_street/coffee",a+.168,z+.119,y=.765)
            r.add("plates","homestead/plate_shelf",edge(r,-s,.014),z,s*90,y=1.775)
            r.light(a,z,warm=True)
        elif r.id=="kitchen":
            kitchen(r,s)
        elif r.id in ("study","workroom"):
            hand=-1 if r.id=="study" else s
            key="ledger" if r.id=="workroom" else "type"
            zz=f-2.263
            desk=r.add(key,"kit/office_desk",edge(r,-hand,.571),zz,90*hand,solid=("metal",2,.7875,.9472))
            put(desk,"valley_props/portable_radio",.672,.788,-.218)
            put(desk,"homestead/loose_pages",-.136,.788,.098,-8)
            put(desk,"valley_props/torn_shipping_envelope",.511,.79,.222,11)
            put(desk,"valley_props/chipped_ceramic_mug",-.702,.788,.29,-21)
            a,c=parts._point(desk,-.407,1.107)
            r.add(key+"_chair","valley_props/chair",a,c,hand*-84,solid=("wood",.534,.982,.598,-.008))
            r.post(key+"_paper",edge(r,-hand,.004),zz,90*hand,y=1.697,
                   cards=[["RENT","COLLECT","FRIDAY"]] if key=="type" else [["CUT","LINING","TUES"]])
            r.light(edge(r,-hand,1.384),zz,warm=True,shadow=True)
            r.light(x,b+1.448,warm=True)
            if r.id=="study":
                r.add("couch","valley_props/sofa",edge(r,-hand,.56),b+1.818,hand*90,y=.002,
                      solid=("wood",2.014,.931,.946,-.013))
                r.add("print","homestead/sorrel",edge(r,-hand,.018),b+1.811,hand*90,y=1.776)
            elif f-b>6.592 and (p["row"]["deep"] or not p["row"]["hand"]):
                built(r,"bolts",edge(r,-hand,.38),b+2.189,hand*90,(1.694,1.942,.642))
                r.post("cutlist",edge(r,-hand,.004),b+2.189,90*hand,y=2.361,label="PIECE WORK",
                       cards=[["BLUE","JACKET","3"],["CHECK","SHIRT","8"],["PAID","LINING","16"],["RETURN","CUTS","4"]])
        elif r.id=="bedroom":
            r.add("double","valley_props/bed_double",edge(r,-s,1.176),-1.836,s*90,
                  solid=("wood",1.644,.684,2.06))
            r.add("quilt","homestead/double",edge(r,-s,1.176),-1.836,s*90)
            r.add("stand","valley_props/nightstand",edge(r,-s,.461),-.711,s*90,
                  solid=("wood",.5,.564,.556,.018))
            r.add("tea","main_street/coffee",edge(r,-s,.461),-.752,24,y=.564)
            r.add("fern","homestead/fern",edge(r,-s,.031),-1.877,s*90,y=1.678)
            r.add("linen","valley_props/dresser",edge(r,s,.347),-1.788,-90*s,
                  solid=("wood",1.2,1.728,.578,.018))
            r.add("runner","homestead/braid",x,-1.925,y=.001)["span"]=[1.151,1.989]
            r.light(edge(r,-s,2.119),-1.769,warm=True,shadow=True)
            if e-l>7.47:
                r.light(edge(r,s,1.976),-1.769,warm=True)
                r.add("reading","parlor/mid_century_lounge_chair",edge(r,s,3.168),f-1.221,-125*s,
                      solid=("wood",.862,1.045,.896))
                r.add("portrait","homestead/landscape",x,b+.043,y=1.779)
        elif r.id in ("guest","rear_room"):
            u=edge(r,-s if r.id=="rear_room" else 1,.831)
            a=u+(s if r.id=="rear_room" else -1)*.916
            c=f-2.174 if r.id=="guest" else b+1.926
            r.add(r.id+"_single","valley_props/bed_single",u,c,solid=("wood",1.044,.686,2.06))
            r.add(r.id+"_quilt","homestead/single",u,c)
            r.add(r.id+"_stand","valley_props/nightstand",a,c-.871,solid=("wood",.5,.564,.556,.018))
            r.add(r.id+"_radio","valley_props/portable_radio",a,c-.871,-6,y=.564)
            r.light(x,z,warm=True)
            if r.id=="rear_room" and f-b>6.741:
                r.add("spare","valley_props/dresser",e-.376,b+3.986,-90,
                      solid=("wood",1.2,1.728,.578,.018))
                r.add("child_print","homestead/sorrel",l+.024,b+3.074,90,y=1.713)
                r.add("weave","homestead/braid",x,b+4.061,y=.001)["span"]=[1.001,1.772]
                r.light(x,b+1.871,warm=True,shadow=True)
        elif r.id=="bath":
            # Keep the shallow-house bathroom's appliances clear of the side
            # hall doorway at its rear. Deep houses have a front entry instead.
            back=p["row"]["deep"]
            yaw=0 if back else 180
            a=1 if back else -1
            c=b if back else f
            built(r,"shower",edge(r,a,.652),c+a*.623,yaw,(1.181,2.109,1.098),"concrete")
            built(r,"wc",edge(r,-a,.839),c+a*.429,yaw,(.461,.827,.795),"concrete")
            built(r,"basin",l+.313,c+a*2.364,90,(1.636,.901,.594),"concrete")
            r.light(x,z,shadow=True)
            if f-b>6.361:
                built(r,"washstand_bath",e-.418,c+a*4.463,-90,(1.398,.872,.709))
                r.post("soap",e-.004,c+a*4.477,-90,y=1.793,cards=[["SHEETS","SOAP","RINSE"]])
                r.light(x,c+a*1.664,shadow=True)
                r.add("towel","valley_props/paper_towel_dispenser",l+.063,c+a*3.657,90,y=1.259)
    p["searches"].append(pull(next(f for f in p["fixtures"] if f["id"]=="linen")))
    check(p)


def kitchen(r,s):
    l,b,e,f=r.rect
    z=(b+f)/2
    deep=f-b>5.559
    x=edge(r,-s,.417)
    c=z if deep else b+.421
    k=edge(r,-s,1.531) if not deep else x
    sink=r.add("pantry","valley_props/kitchen_counter",k,c,90*s if deep else 0,
               solid=("wood",2.43,.903,.696,.022))
    put(sink,"valley_props/coffee_maker",-.968,.903,-.055,6)
    put(sink,"valley_props/wash_bottle",.117,.903,-.094,18)
    put(sink,"lunch_room/dish_drain",-.361,.903,.105)
    a=edge(r,-s,.467 if deep else 4.344)
    r.add("icebox","valley_props/fridge",a,c+1.871 if deep else b+.472,90*s if deep else 0,
          solid=("metal",.752,1.8,.78,.034))
    oven=r.add("oven","valley_props/stove",x if deep else edge(r,-s,3.278),c-1.787 if deep else c,
               90*s if deep else 0,y=-.0185,solid=("metal",.761,.9445,.649))
    oven["center"][1]+=.0185
    oven["flue"]=r.ceiling+.0185
    put(oven,"lunch_room/cook_pot",-.162,.963,.112)
    r.light(edge(r,-s,1.396),z,shadow=True)
    r.light(edge(r,s,1.724),z,warm=True)
    if deep:
        u=edge(r,s,1.289)
        r.add("breakfast","homestead/breakfast",u,b+2.119,y=.001,solid=("wood",1.619,.991,1.666))
        r.add("breakfast_place","homestead/place",u,b+2.28,y=.767)
        built(r,"washstand",edge(r,s,.418),f-2.265,-90*s,(1.398,.872,.709))
        r.post("laundry",edge(r,s,.004),f-2.251,-90*s,y=1.522,cards=[["WASH","BLUE","SEPARATE"]])


def check(p, check_stock=stock_check):
    bounds=parts._sources()
    fixed={}
    rooms={q["id"]:q for q in p["rooms"]}
    for f in p["fixtures"]+p["joinery"]:
        r=rooms[f["room"]]
        if not f["asset"].startswith("joinery/"):
            check_stock(f,bounds)
        if "size" in f:
            rect=parts._bounds(f)
            require(inside(rect,r["rect"]),"fixture outside "+f["id"])
            fixed[f["id"]]=(r["floor"],rect)
    for a,b in combinations(fixed,2):
        require(fixed[a][0]!=fixed[b][0] or not parts._intersects(fixed[a][1],fixed[b][1]),a+" intersects "+b)
    keep=[]
    for o in p["openings"]:
        if o["kind"] not in ("door","passage"):
            continue
        x,y,z=o["at"]
        a,b=o["width"]*.5+.034,.776 if o["kind"]=="passage" else 1.174
        if o["wall"] in ("east","west"):
            a,b=b,a
        keep.append((o["floor"],o["id"],[x-a,z-b,x+a,z+b]))
    for f in p["searches"]:
        x,z=f["stand"]
        r=rooms[f["room"]]
        area=[x-.382,z-.382,x+.382,z+.382]
        require(inside(area,r["rect"]),"stance "+f["id"])
        keep.append((r["floor"],f["id"],area))
    for level,key,area in keep:
        for name,(storey,rect) in fixed.items():
            require(level!=storey or not parts._intersects(area,rect),key+" blocked by "+name)
    city_wallfit.check(p)
    sight_clearance.check(p)


def views(p):
    w,d=p["width"]*.5,p["depth"]
    h=sum(f["height"] for f in p["floors"])
    axis=p["row"]["axis"]
    s=p["row"]["hand"] or 1
    y=1.63-(p["aprons"][0]["drop"] if p["aprons"] else p["row"]["steps"]["drop"])
    v=dict(street=[w+1.83,y,max(w*1.447,8.925),0,3.417,-.247,68],
           front=[-.13,y,max(w*1.822,9.311),0,3.816,-.265,63],
           approach=[axis+1.118,y+.112,4.261,axis,1.485,-.178,69],
           porch=[axis-.429,1.361,1.537,axis,1.363,.096,72],
           west=[-w-3.677,h+2.68,-d*.744,-w+.141,h*.58,-d*.441,76],
           east=[w+3.574,h+1.717,-d*.217,w-.157,h*.58,-d*.571,76],
           roof=[w+4.143,h+max(d*.751,7.647),-.031,0,h+.242,-d*.5,77],
           rear=[w*.443,h+1.853,-d-8.04,0,h*.55,-d+.451,65])
    fixtures={f["id"]:f for f in p["fixtures"]+p["joinery"]}
    for room in p["rooms"]:
        if not room["reachable"]:
            continue
        l,b,e,f=room["rect"]
        x,z=(l+e)*.5,(b+f)*.5
        base=0 if room["floor"]=="street" else p["floors"][1]["y"]
        eye=base+1.626
        name=room["id"]
        if name=="hall":
            v[name]=[x,eye,f-.562,x,3.136,b+.537,76]
        elif name=="landing":
            v[name]=[x,eye,b+.374,x,2.52,f+3.905,72]
        elif name=="bath":
            key=fixtures["shower"]
            v[name]=[x,eye,f-.702 if p["row"]["deep"] else b+.972,key["at"][0],base+.987,key["at"][2],76]
        else:
            key=dict(parlor="sofa",dining="table",kitchen="pantry",study="type",workroom="ledger",
                     bedroom="double").get(name,name+"_single")
            u,_,t=fixtures[key]["at"]
            ex=e-.635 if u<=x else l+.635
            ez=b+.692 if t>z else f-.672
            if name=="kitchen":
                ex=x
            v[name]=[ex,eye,ez,u,base+.942,t,76]
    if p["aprons"]:
        fixtures={f["id"]:f for f in p["fixtures"]+p["joinery"]}
        for name,key in (("handle","wc"),("desk","ledger"),("dishes","pantry"),("wardrobe","linen")):
            anchor=fixtures[key]
            a,b=parts._point(anchor,.144,1.776)
            u,y,t=anchor["at"]
            v[name]=[a,y+1.468,b,u,y+(.61 if key=="wc" else .956),t,62]
    return v
