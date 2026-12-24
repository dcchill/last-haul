"""Repair tenancies. Use only the actual curb approach and survey frame supplied."""
from copy import deepcopy
from itertools import combinations
from math import ceil
import re

from . import city_credentials, city_wallfit, sight_clearance, site_flight, site_program
from .city_furnish import inside, parts, put, stock_check
from .city_plan import Storey, require
from .counter_sites import edge, stoop
from .lunch_furnish import LevelRoom
from .workshop_furnish import HANDLES, search


TRADES={
    "motors":("pine","MOTORS","A river crew left a burned-out pump motor for rewinding."),
    "dynamo":("wine","DYNAMOS","Dispatch serviced carriage dynamos for the rail depot."),
    "starters":("cast","STARTERS","The shop rebuilt starters for the freight company."),
}

CALLS={
    "motors": ("BARGE", "PUMP", "VANE", "RETURN"),
    "dynamo": ("CAR 12", "DEPOT", "RELAY", "CHARGE"),
    "starters": ("VAN 23", "FREIGHT", "RING", "PINION"),
}


def program(frame,brief):
    """A clear-span shop, a deep winding loft or a tram shed with paired bays."""
    site_program.check_brief(brief)
    q=frame["proposal"]
    access=q["proposed_access"]
    w,d=frame["width"],frame["depth"]
    e=frame["entry"]
    rise=frame["upper_extension"]["rise_m"]
    trade=brief.get("trade","motors")
    # A shallow, broad frame puts the winding shop and store alongside each
    # other. Its high-side entrance must leave the alley end for the stair.
    cross=(28<=w<=34 and 13.55<=d<=15.41 and e and access=="conditional"
           and e["offset_m"]<1.45-w/2 and frame["grade"]["rise_per_m_x"]<-.046
           and not frame["party_walls"] and isinstance(frame["returns"]["right"],dict)
           and frame["returns"]["right"]["gap_m"]>1.49
           and max(frame["grade"]["floor_clearance_m"])<=3.25)
    raised=(brief.get("fit",{}).get("flight") and e and access=="partial"
            and e["kind"]=="stair" and max(frame["grade"]["floor_clearance_m"])<=2.24)
    allowed=({"undercroft review"} if cross else
             {"undercroft review","extended approach","stair design"} if raised else set())
    require(trade in TRADES and not set(brief)-{"id","parcel","seed","title","trade","fit","credential"}
            and re.fullmatch(r"[A-Za-z0-9][ A-Za-z0-9.&'-]{1,26}",brief["title"]),"unknown repair tenancy")
    require(frame["site"]["id"]==frame["parcel_id"]==brief["parcel"]
            and q["family"]=="workshop" and access in {"partial","conditional","inaccessible","full"}
            and q["proposed_storeys"]==2 and not frame["radius"] and 4.13<=rise<=4.37
            and not set(frame["issues"])-allowed and not frame["upper_extension"]["bridge_review"]
            and not frame["upper_extension"]["required"]
            and frame["level_depth_m"]==frame["total_depth_m"]==d
            and (cross or (5.42<=w<=19.5 and 14<=d<=42.1)) and frame["review_only"]
            and not frame["site"]["fixture"],"unsupported workshop section, mass or grade")
    require(bool(q["need"])==("credential" in brief)==(access=="conditional")
            and bool(e)==(access!="inaccessible"),"workshop access or credential mismatch")
    if e:
        require((raised or e["kind"]=="slab" and not e["landing_m"]) and e["road"]==frame["site"]["frontage"]["road"]
                and e["floor_y_m"]==frame["origin"][1] and e["gap_m"]>e["length_m"]+.39
                and e["toe_m"][1]<=.02 and w/2-abs(e["offset_m"])>=.919 and (cross or d>=22.5),
                "unsolved workshop approach")
    color,sign,history=TRADES[trade]
    p={k:deepcopy(frame[k]) for k in site_program.FIELDS}
    p.update(schema="puas/2",fixture=False,review_only=True,site=deepcopy(frame["site"]),id=brief["id"],
        seed=brief["seed"],title=brief["title"],access=access,archetype="workshop/1",usage="industrial",
        history=history,construction="Masonry shear walls, capped timber posts and an iron transfer beam over each shutter.",
        roof="Raised office parapet, seamed rear repair roof with two banks of ventilators.",
        party={a["wall"]:a["owner"] for a in frame["party_walls"] if a["ground"]},
        rooms=[],volumes=[],floors=[],walls=[],openings=[],fixtures=[],searches=[],objectives=[],
        overrides={},condition="",loot_table="tool_cabinet" if e else "",aprons=[],stairs=[],lamps=[],
        plant=dict(grade=deepcopy(frame["grade"]),trade=trade,ink=color,sign=sign,
                   order=10+brief["seed"]%90,call=list(CALLS[trade]),
                   returns=deepcopy(frame["returns"]),posts=[],beams=[]))
    f=Storey(p,"street",rise)
    axis=e["offset_m"] if e else -(w/2-1.431)
    s=1 if axis>0 else -1
    p["plant"].update(hand=s,axis=axis)
    x,z=w/2-.30,-d+.30
    if e:
        apron=dict(site_flight.flight(e),portal="shop") if raised else dict(
            portal="shop",span=e["span_m"],length=e["length_m"],drop=e["drop_m"],landing=0)
        p.update(aprons=[apron],spawn=[axis,-e["drop_m"],e["length_m"]+.29])
        if access=="conditional":
            p.update(credential=deepcopy(brief["credential"]),condition=p["id"]+"_service")
        if cross:
            transverse(p,f,x,z,rise)
        else:
            layout(p,f,x,z,s,rise,access=="partial")
        if raised:
            p["construction"]+=" The raised service landing stands above a vented brick plinth."
    else:
        locked(p,f,x,z)
    street(p,f,x,axis,s)
    city_credentials.route(p)
    if e:
        fit(p)
    site_program.validate_fit(p,frame,brief)
    p["views"]=site_program.check_views(p,views(p))
    return p


def light(f,face,room,l,r,high=False):
    n=max(1,round((r-l)/2.414))
    pitch=(r-l)/n
    for i in range(n):
        key=room+"_"+face+("_arch_" if i%2==0 and not high else "_sash_")+str(i)
        f.cut(key,face,room,l+pitch*(i+.5),2.244 if high else .937,
              min(1.561,pitch-.471),1.087 if high else 1.905)


def street(p,f,x,axis,s):
    controlled=bool(p["condition"])
    state="conditional" if controlled else "sealed" if p["access"]=="inaccessible" else "open"
    width=min(1.342,round(2*(x-abs(axis)-.083),5))
    require(width>=1.02,"no room for inset shop door")
    f.cut("shop","front","intake",axis,0,width,2.39,"passage" if state=="open" else "door",state)
    if controlled:
        p["openings"][-1].update(reader=[axis-s*(width/2+.296),1.391,.127],condition=p["condition"])
    p["lamps"].append([axis,2.743,.445])
    if "east_loft" in p["plant"]:
        rooms={r["id"]:r["rect"] for r in p["rooms"]}
        n=0
        for key,count in (("intake",1),("work",2),("parts",2)):
            l,_,r,_=rooms[key]
            a=axis+width/2+.625 if key=="intake" else l+.468
            pitch=(r-.338-a+.787)/count
            require(2.1<=pitch-.787<=6.9,"unusable carriage bay")
            for i in range(count):
                f.cut("shutter_"+str(n),"front",key,a+(i+.5)*pitch-.3935,0,pitch-.787,
                      3.33,"door","sealed")
                n+=1
        l,_,r,_=rooms["hall"]
        light(f,"front","hall",l,r,True)
        return
    lo=-x+.138
    hi=abs(axis)-width/2-(.625 if controlled else .351)
    n=max(1,ceil((hi-lo)/4.891))
    pitch=(hi-lo+.514)/n
    require(pitch-.514>=1.33,"no loading shutter clear of entry")
    for i in range(n):
        f.cut("shutter_"+str(i),"front","intake",s*(lo+pitch*(i+.5)-.257),0,pitch-.514,3.33,"door","sealed")
    if x-abs(axis)>2.238:
        a,b=sorted((s*(abs(axis)+width*.5+.261),s*(x-.113)))
        light(f,"front","intake",a,b)


def locked(p,f,x,z):
    cut=round(z*.448,5)
    p["plant"].update(steps=stoop(p),type="closed depot",loft=p["depth"])
    f.room("intake","workshop",[-x,cut,x,-.30],False)
    f.room("store","stockroom",[-x,z,x,cut-.16],False)
    f.wall("blind","front",0,cut,2*x,.16)
    f.cut("private","blind","store",0,0,1.189,2.314,"door","sealed","intake")
    upper=Storey(p,"loft",3.526)
    upper.room("lease","office",[-x,z,x,-.30],False)
    light(upper,"front","lease",-x,x)
    p["stairs"].append(dict(id="back",state="sealed",floors=["street","loft"],
                            rect=[-x,z,-x+1.531,cut-.16]))
    if "rear" not in p["party"]:
        light(f,"rear","store",-x,x,True)
        light(upper,"rear","lease",-x,x)


def transverse(p,f,x,z,rise):
    """An alley-side loft over the spares room, with a lower repair shed to its west."""
    left=-x+7.25
    right=x-10.99
    hall=x-1.723
    string=hall-.16
    sep=-6.944
    toe=-4.22
    end=toe-max(6.515,rise/.653)
    top=-5.932
    require(right-left>9.31 and end-z>=2.354,"short alley return")
    p["plant"].update(type="cross shop",split=toe+.16,finish=z,loft=p["depth"],east_loft=right-.07)
    p["construction"]+=" Retained alley foundation, transverse winding hall and separate receiving court."
    p["roof"]="Low tin roof with a high return over the alley, ventilator hoods and paired parapets."
    f.room("intake","workshop",[-x,sep,left,-.3])
    f.room("shipping","packing_room",[-x,z,left,sep-.16])
    f.room("work","repair",[left+.16,z,right,-.3])
    f.room("parts","stockroom",[right+.16,z,string,-.3])
    f.room("hall","stair_hall",[hall,z,x,-.3])
    f.wall("court","front",(left-x)/2,sep,left+x,.16)
    f.cut("receiving","court","shipping",(left-x)/2,0,1.729,2.49,"passage","open","intake")
    for run,a,b,u in (("rewind","intake","work",left),("cores","work","parts",right),
                      ("string","parts","hall",string)):
        f.wall(run,"west",u,(z-.3)/2,-z-.3,.16)
        f.cut(run+"_gate",run,b,-1.677,0,1.452,2.416,"passage","open",a)
    # Offset the exterior runs and the plan volume together. The survey and
    # the full-width ground-storey envelope never move.
    start=p["plant"]["east_loft"]
    width=p["width"]
    p["width"]=width*.5-start
    shift=width*.5-p["width"]*.5
    upper=Storey(p,"loft",3.805)
    p["width"]=width
    p["volumes"][-1]["rect"]=[start,-p["depth"],width/2,0]
    for wall in p["walls"]:
        if wall["floor"]=="loft":
            wall["x"]+=shift
    a=start+.3
    upper.room("contracts","office",[a,top,string,-.30])
    upper.room("testing","test_bench",[a,z,string,top-.16])
    upper.room("gallery","landing",[hall,z,x,end])
    upper.wall("string","west",string,(z-.3)/2,-z-.3,.16)
    upper.wall("contracts","front",(a+string)*.5,top,string-a,.16)
    upper.cut("gallery_gate","string","gallery",(end+z)/2,0,1.468,2.391,"passage","open","testing")
    upper.cut("accounts","contracts","testing",(a+string)*.5,0,1.315,2.309,"door",
              "operable","contracts")
    light(upper,"front","contracts",a,string)
    light(upper,"east","gallery",z,end)
    light(upper,"west","testing",z,top-.16,True)
    p["stairs"].append(dict(id="stair",state="open",floors=["street","loft"],a="hall",b="gallery",
                            rect=[hall,end,x,toe],steps=ceil(rise/.184),travel="-z"))
    for i in range(3):
        p["lamps"].append([(hall+x)/2,2.57+i*rise*.356,toe-.618-(toe-end)*.354*i])


def layout(p,f,x,z,s,rise,private):
    # The public room remains clear of stairs. On a deep site the protected
    # stair starts behind dispatch, so entry AND shutter can use the frontage.
    split=round(max(-8.88,min(-6.643,z*.296)),5)
    hall=1.649 if x>3.26 else 1.479
    sep=s*(-x+hall+.16)
    left,right=sorted((sep,s*x))
    a,b=sorted((sep-s*.16,-s*x))
    toe=split-1.543
    end=round(toe-max(6.331,rise/.665),5)
    finish=round(end-2.269,5)
    gate=(left+right)*.5
    require(finish-z>=5.2 and right-left>3.521,"repair aisle or store too short")
    p["plant"].update(type="twin shed" if x>6.48 else "bench loft" if x<3.47 else "day bay",
                      loft=round(.3-finish,5),split=split,finish=finish)
    f.room("intake","workshop",[-x,split,x,-.3])
    f.room("hall","stair_hall",[a,finish,b,split-.16],not private)
    f.room("work","repair",[left,finish,right,split-.16])
    f.wall("screen","front",0,split,x*2,.16)
    f.wall("string","east" if s>0 else "west",sep,(split-.16+finish)/2,split-.16-finish,.16)
    f.wall("reserve","front",0,finish,x*2,.16)
    f.cut("hall_door","screen","hall",(a+b)/2,0,1.151,2.303,
          "door" if private else "passage","sealed" if private else "open","intake")
    f.cut("rewind","screen","work",gate,0,1.596,2.434,"passage","open","intake")
    f.cut("trays","reserve","parts",gate,0,1.468,2.52,"passage","open","work")
    if finish-z>13:
        divider=round(finish+.476*(z-finish),5)
        f.room("parts","stockroom",[-x,divider,x,finish-.16])
        f.room("shipping","packing_room",[-x,z,x,divider-.16])
        f.wall("freight","front",0,divider,x*2,.16)
        f.cut("freight_gate","freight","shipping",-s*.86,0,1.527,2.375,"passage","open","parts")
        rear="shipping"
    else:
        f.room("parts","stockroom",[-x,z,x,finish-.16])
        rear="parts"
    if "rear" not in p["party"]:
        light(f,"rear",rear,-x,x,True)
    d=p["depth"]
    p["depth"]=p["plant"]["loft"]
    upper=Storey(p,"loft",3.486)
    p["depth"]=d
    upper.room("contracts","office",[-x,split,x,-.30],not private)
    upper.room("gallery","landing",[a,finish,b,end],not private)
    upper.room("testing","test_bench",[left,finish,right,split-.16],not private)
    upper.wall("accounts","front",0,split,x*2,.16)
    upper.wall("string","east" if s>0 else "west",sep,(split-.16+finish)/2,split-.16-finish,.16)
    upper.cut("gallery_gate","string","gallery",end-1.143,0,1.338,2.42,
              "door" if private else "passage","sealed" if private else "open","testing")
    upper.cut("contracts_gate","accounts","testing",gate,0,1.272,2.346,"door",
              "sealed" if private else "operable","contracts")
    light(upper,"front","contracts",-x,x)
    light(upper,"rear","testing",left,right)
    light(upper,"rear","gallery",a,b)
    if private:
        p["stairs"].append(dict(id="private",state="sealed",floors=["street","loft"],
                                rect=[a,end,b,toe]))
    else:
        p["stairs"].append(dict(id="stair",state="open",floors=["street","loft"],a="hall",b="gallery",
                                rect=[a,end,b,toe],steps=ceil(rise/.184),travel="-z"))
        for i in range(3):
            p["lamps"].append([(a+b)/2,2.57+i*rise*.356,toe-.618-(toe-end)*.354*i])


def bench(r,key,x,z,yaw,mode=0):
    item=r.add(key,"valley_props/shopbench",x,z,yaw,solid=("wood",2.45,.90,.82))
    if mode==0:
        put(item,"valley_props/bench_grinder",-.845,.8995,.215)
        put(item,"valley_props/tool_box",.436,.9006,-.107,-8)
        put(item,"valley_props/old_fuse_cartridge",.052,.909,.147,12)
    elif mode==1:
        put(item,"valley_props/air_hose_reel",-.751,.8987,-.051,4)
        put(item,"valley_props/tangled_wire_scraps",-.089,.9026,.081)
        put(item,"valley_props/wash_bottle",.983,.9,-.201)
        put(item,"valley_props/open_paint_tin",.682,.9,-.003)
    else:
        for i in range(3):
            put(item,"merchants/supply_carton",-.951+i*.394,.90,-.154,2*i)
        put(item,"homestead/loose_pages",.231,.90,.11,-7)
        put(item,"valley_props/torn_shipping_envelope",.739,.902,.022,13)


def rack(r,key,x,z,yaw):
    item=r.add(key,"valley_props/shelf_metal",x,z,yaw,solid=("metal",1.964,2,.627))
    put(item,"valley_props/tool_box",-.437,1.9441,.008,3)
    put(item,"merchants/supply_carton",.546,1.9435,.003,-8)
    put(item,"merchants/supply_carton",.172,1.9435,-.038,3)


def intake(r,s):
    l,b,e,f=r.rect
    # A wall counter on narrow premises. Wider shops offer a freestanding
    # counter transverse to the principal circulation route.
    z=(b+f)*.5
    broad=e-l>7.51
    u=edge(r,s,2.344 if broad else .582)
    desk=r.add("dispatch","joinery/service_desk",u,z,0 if broad else -s*90,
               kind="desk",solid=("wood",2.45,1.035,.92))
    desk.update(terminal=[-.218,1.366,.012],operator=parts._point(desk,-.218,1.278))
    plant=r.plan["plant"]
    vehicle,customer,piece,action=plant["call"]
    order=str(plant["order"])
    r.post("service",edge(r,s,.004),z,-s*90,y=1.966,label=r.plan["title"].upper(),
           cards=[[vehicle,"ONSITE","12 NOON"],[piece,"SHIP","FRIDAY"],
                  [customer,"ORDER",order],[action,"TOOLS","LOG"]])
    r.add("dial","lunch_room/wall_clock",edge(r,s,.017),z-1.147,-s*90,y=1.831)
    r.add("bench","valley_props/bench",edge(r,-s,.417),z,90*s,
          solid=("wood",1.80,.87,.568,-.018))
    r.add("picture","homestead/landscape",edge(r,-s,.018),z,90*s,y=1.644)
    if broad:
        u=edge(r,-s,2.736)
        r.add("freight","valley_props/generator",u,z,-7,
              y=-.0015,solid=("metal",2.337,1.679,1.264))
        r.add("jack","valley_props/floor_jack",u,z+1.701,-8,solid=("metal",.37,.852,1.168,.237))
    if e-l>=13.15:
        # A broad receiving bay also has a return-ticket station, set beyond
        # the clear aisle to the rewinding room.
        x=edge(r,s,2.313)
        bench(r,"returns",x,b+.49,0,2)
        r.post("claims",x,b+.004,y=1.792,label="WILL CALL",
               cards=[["SHIP","HOLD","13"],[vehicle,customer,order],
                      ["INSPECT","RUSH","NOON"],["CREDIT","FILE","28"]])
        r.add("return_bin","valley_props/steel_locker",x+1.756*s,b+.427,0,
              solid=("metal",.9,1.95,.582,.041))
        r.add("cable","valley_props/cable_spool_unwound",x-2.049*s,b+.704,5,
              solid=("wood",.568,.442,.568))
        rack(r,"old_cores",edge(r,-s,4.881),b+.446,0)


def repair(r,s):
    l,b,e,f=r.rect
    if "east_loft" in r.plan["plant"]:
        f-=2.591
    r.add("winding","joinery/winding_bench",edge(r,s,.715),f-4.198,-s*90,
          kind="industrial_workbench",solid=("metal",2.78,.91,1.08))
    r.add("cabinet","valley_props/tool_chest",edge(r,s,.421),f-1.748,-s*90,
          solid=("metal",1.133,1.238,.587,.0245))
    r.add("safety","valley_props/lockout_station",edge(r,s,.004),f-1.762,-s*90,y=1.681)
    r.add("electrics","valley_props/electrical_box",edge(r,s,.165),f-6.217,-s*90,y=1.247)
    r.add("spool","valley_props/cable_spool_unwound",edge(r,s,.516),f-6.188,-s*90,
          solid=("wood",.568,.442,.568))
    r.add("vise","valley_props/industrial_workbench",edge(r,s,.462),b+1.554,-s*90,
          solid=("metal",1.81,1.90,.78))
    r.post("ticket",edge(r,s,.004),f-4.354,-90*s,y=1.975,
           cards=[[r.plan["plant"]["sign"],"NEW WIRE","TEST"]])
    bench(r,"grinder",edge(r,-s,.489),f-2.667,s*90)
    bench(r,"hoses",edge(r,-s,.489),f-5.433,s*90,1)
    r.add("peg","homestead/pegboard",edge(r,-s,.009),f-5.36,s*90,y=2.178)
    r.add("stores","valley_props/steel_locker_damaged",edge(r,-s,.383),b+1.539,90*s,
          solid=("metal",.9,1.95,.582,.041))
    if 6.5<e-l<=10:
        x=edge(r,-s,2.846)
        r.add("cart","valley_props/pallet_stack",x,b+3.811,-7,solid=("wood",1.21,.7,1.012))
    if e-l>10:
        for i in range(3):
            x=edge(r,-s,3.629)
            rack(r,"motors_"+str(i),x,f-2.87*i-2.124,s*90)
        for i in range(2):
            bench(r,"testbed_"+str(i),edge(r,s,3.709),f-3.96*i-3.063,-s*90,i)


def stores(r,s):
    l,b,e,f=r.rect
    main=r.id=="parts"
    if main and "east_loft" in r.plan["plant"]:
        f-=2.591
    first="spares" if main else "crates"
    rack(r,first,edge(r,-s,.441),f-1.758,90*s)
    for j in range(int((f-b-3.011)/2.09)):
        rack(r,r.id+"_rack_"+str(j),edge(r,-s,.441),f-3.895-j*2.09,90*s)
    if main:
        r.add("drum","valley_props/barrel",edge(r,s,.488),f-1.135,-6,
              solid=("metal",.594,.917,.594))
        r.add("fan","valley_props/stepladder",edge(r,s,.572),f-2.422,7,
              solid=("metal",.585,1.55,.923,-.026))
    else:
        bench(r,"manifest",edge(r,s,.497),f-2.027,-s*90,2)
        r.post("freight_call",edge(r,s,.004),f-2.107,-s*90,y=1.675,cards=[["CASES","DELIVER","STORE"]])
    for j in range(int((f-b-3.26)/1.54)):
        r.add(r.id+"_skid_"+str(j),"valley_props/crate",edge(r,s,.783),f-4.221-1.54*j,
              s*90+j%3,solid=("wood",1.213,1.195,1.042))
    if e-l>7.46:
        for k in range(int((e-l-5.34)/1.64)):
            x=edge(r,-s,2.56+k*1.569)
            r.add(r.id+"_crate_"+str(k),"valley_props/crate",x,b+.862,-5+k*3,
                  solid=("wood",1.213,1.195,1.042))
    r.post(r.id+"_tag",edge(r,-s,.004),f-.467,90*s,y=1.562,cards=[["WIRE","NO 14","LOW"]])


def office(r,s):
    l,b,e,f=r.rect
    z=(b+f)*.5
    x=edge(r,-s,.609)
    item=r.add("accounts","kit/office_desk",x,z,90*s,solid=("metal",2,.7875,.9472))
    put(item,"valley_props/portable_radio",.695,.788,-.183)
    put(item,"homestead/loose_pages",-.127,.7875,.118,-8)
    put(item,"valley_props/torn_shipping_envelope",.518,.79,.242,11)
    put(item,"valley_props/chipped_ceramic_mug",-.698,.7875,.29,-21)
    r.add("clerk","valley_props/chair",edge(r,-s,1.758),z,-90*s+5,
          solid=("wood",.534,.982,.598,-.008))
    r.post("contracts_list",edge(r,-s,.004),z,90*s,y=1.79,label="FIELD CALLS",
           cards=[["REPAIRS","LINE 3","9 AM"],["SHOP","NEW","STOCK"],
                  ["MOTORS","RUSH","WED"],["OIL","TEST","PM"]])
    r.add("chair","parlor/mid_century_lounge_chair",edge(r,s,.678),f-1.317,-66*s,
          solid=("wood",.862,1.045,.896))
    r.add("table","homestead/reading",edge(r,s,.421),f-2.832,-90*s,solid=("wood",1.098,.44,.598))
    r.add("portrait","homestead/fern",edge(r,s,.016),f-2.838,-90*s,y=1.696)
    if e-l>7 and "east_loft" not in r.plan["plant"]:
        bench(r,"records",edge(r,s,.496),b+1.594,-s*90,2)
        r.add("ledger_lock","valley_props/steel_locker",edge(r,-s,.402),b+.894,s*90,
              solid=("metal",.9,1.95,.582,.041))


def testing(r,s):
    l,b,e,f=r.rect
    if "east_loft" in r.plan["plant"]:
        # Leave the landing entirely clear. Keep the pegged tool wall on
        # the stair side, facing the daylight over the lower roof.
        bench(r,"sort_0",e-.492,f-1.826,-90,0)
        bench(r,"sort_1",l+.472,f-2.286,90,1)
        r.add("fixing","homestead/pegboard",e-.009,f-1.96,-90,y=2.147)
        r.add("parts_chest","valley_props/tool_chest",e-.436,f-3.734,-90,
              solid=("metal",1.133,1.238,.587,.0245))
        r.post("note",e-.004,f-3.79,-90,y=1.757,cards=[["FUSES","GONE","10 AM"]])
        for i in range(2):
            rack(r,"test_kits_"+str(i),l+1.754+2.159*i,b+.404,0)
        return
    for i in range(3):
        bench(r,"sort_"+str(i),edge(r,s,.461),f-1.837-3.124*i,-s*90,(r.plan["seed"]+i)%3)
    r.add("fixing","homestead/pegboard",edge(r,s,.009),f-3.961,-90*s,y=2.16)
    rack(r,"test_spares",edge(r,-s,.383),f-2.039,s*90)
    rack(r,"test_kits",edge(r,-s,.383),f-4.117,s*90)
    r.add("parts_chest","valley_props/tool_chest",edge(r,-s,.436),f-6.093,s*90,
          solid=("metal",1.133,1.238,.587,.0245))
    r.post("note",edge(r,-s,.004),f-6.163,s*90,y=1.718,cards=[["FUSES","GONE","10 AM"]])


def framing(r):
    l,b,e,f=r.rect
    scheme=r.plan["plant"]
    # Work lights on the joist centres, clear of transverse carriers. Keep
    # landing and circulation headroom clear of any roof members.
    if r.id in ("hall","gallery"):
        r.light((l+e)*.5,f-.672,warm=True)
        return
    count=ceil((f-b)/3.937)
    pitch=(f-b)/count
    nx=ceil((e-l)/4.512)
    for j in range(count):
        z=f-(j+.5)*pitch
        for i in range(nx):
            x=l+(i+.5)*(e-l)/nx
            r.light(x,z,warm=r.id=="contracts",shadow=i==j==0)
        if j==0 or r.datum:
            continue
        z=f-pitch*j
        scheme["beams"].append([l,e,z])
        if r.id=="work" and "east_loft" in scheme:
            scheme["posts"].append([(l+e)*.5,z])
        if r.id in ("parts","shipping") and e-l>7.46 and b+2.219<z<f-2.09:
            span=ceil((e-l)/6.97)
            for i in range(1,span):
                scheme["posts"].append([l+i*(e-l)/span,z])


def fit(p):
    actions=dict(intake=intake,work=repair,parts=stores,shipping=stores,contracts=office,testing=testing)
    for spec in p["rooms"]:
        if not spec["reachable"]:
            continue
        r=LevelRoom(p,spec)
        if r.id in actions:
            actions[r.id](r,p["plant"]["hand"])
        framing(r)
    f={item["id"]:item for item in p["fixtures"]}
    p["searches"]=[search(f[key]) for key in HANDLES]
    check(p)


def check(p):
    rooms={r["id"]:r for r in p["rooms"] if r["reachable"]}
    fixed={}
    standing=[]
    bounds=parts._sources()
    for f in p["fixtures"]:
        room=rooms[f["room"]]
        if f["asset"].startswith("joinery/"):
            require(f["asset"] in {"joinery/service_desk","joinery/winding_bench"} and not f["stock"],
                    "unsupported built-in")
        else:
            stock_check(f,bounds)
        if "size" in f:
            rect=parts._bounds(f)
            require(inside(rect,room["rect"]),"outside room "+f["id"])
            fixed[f["id"]]=(room["floor"],rect)
        if "terminal" in f:
            x,z=f["operator"]
            standing.append(("street","desk",[x-.387,z-.387,x+.387,z+.387]))
    for i,(x,z) in enumerate(p["plant"]["posts"]):
        fixed["beam_post_"+str(i)]=("street",[x-.211,z-.211,x+.211,z+.211])
    for a,b in combinations(fixed,2):
        require(fixed[a][0]!=fixed[b][0] or not parts._intersects(fixed[a][1],fixed[b][1]),a+" intersects "+b)
    for o in p["openings"]:
        if o["kind"] not in ("passage","door"):
            continue
        x,_,z=o["at"]
        u=o["width"]*.5+.032
        v=.61 if o["state"]=="sealed" else 1.162 if o["kind"]=="door" else .672
        if o["wall"] in ("east","west"):
            u,v=v,u
        standing.append((o["floor"],o["id"],[x-u,z-v,x+u,z+v]))
    for a in p["searches"]:
        x,z=a["stand"]
        q=[x-.395,z-.395,x+.395,z+.395]
        require(inside(q,rooms[a["room"]]["rect"]),"search outside room")
        standing.append(("street",a["id"],q))
    for a,k,q in standing:
        for key,(level,rect) in fixed.items():
            require(a!=level or not parts._intersects(q,rect),k+" blocked by "+key)
    city_wallfit.check(p)
    sight_clearance.check(p)


def views(p):
    w=p["width"]/2
    d=p["depth"]
    plant=p["plant"]
    axis=plant["axis"]
    s=plant["hand"]
    h=sum(row["height"] for row in p["floors"])
    y=1.6-(p["aprons"][0]["drop"] if p["aprons"] else plant["steps"]["drop"])
    v=dict(street=[w+.715,y,max(9.2,w*1.49),.037,h*.438,-.244,67],
           approach=[axis-.673*s,y+.134,3.601,axis,1.72,-.051,69],
           front=[-.194,y,max(8.122,w*1.683),0,h*.468,-.14,62],
           west=[-w-4.571,h+1.69,-d*.81,-w+.24,h*.556,-d*.483,71],
           east=[w+4.713,h+1.964,-d*.098,w-.341,h*.49,-d*.411,71],
           rear=[w*.887,h+1.364,-d-max(7.7,w*1.374),.123,3.02,-d+.618,65],
           roof=[w*1.643,h+d*.775,-d*.091,.124,h-2,-d*.5,71])
    u=next(o["u"] for o in p["openings"] if o["id"]=="shutter_0")
    v["shutter"]=[u+.412,y+.136,1.743,u,1.321,.006,58]
    if "east_loft" in plant:
        v["street"]=[-w-3.061,y,14.253,-3.64,2.084,-.56,72]
        v["front"]=[-w-3.19,h+.96,24.284,0,2.882,-1.13,69]
        x,z=plant["posts"][0]
        v["pier"]=[x+.898,1.619,z+1.386,x,p["floors"][0]["clear"]-.466,z+.211,54]
        v["alley"]=[w+4.053,-.676,-d-1.612,w-.117,.877,-d*.661,69]
        v["crossing"]=[-w+2.347,1.583,-1.682,w,1.395,-1.701,72]
    elif p["aprons"] and p["aprons"][0].get("steps"):
        v["approach"]=[axis-.523*s,y,6.218,axis,.645,-.051,71]
        v["landing"]=[axis,1.573,.619,axis,-.994,4.967,77]
    if p["access"]=="inaccessible":
        v["lock"]=[axis+.351,1.435,.889,axis,1.09,.017,61]
        return v
    if p["condition"]:
        x,t,z=next(o["reader"] for o in p["openings"] if "reader" in o)
        v["reader"]=[x-.27*s,t-.296,1.142,x,t,z,61]
    fixtures={row["id"]:row for row in p["fixtures"]}
    for room in p["rooms"]:
        if not room["reachable"]:
            continue
        l,b,e,f=room["rect"]
        name=room["id"]
        base=next(row["y"] for row in p["floors"] if row["id"]==room["floor"])
        x,z=(l+e)*.5,(b+f)*.5
        eye=base+1.617
        key=dict(intake="dispatch",work="winding",parts="spares",shipping="manifest",
                 testing="sort_1",contracts="accounts").get(name)
        if key:
            a,_,c=fixtures[key]["at"]
            v[name]=[x,eye,f-.971,a,base+1.14,c,73]
        elif name=="hall":
            v[name]=[x,eye,f-.485,x,3.236,b+1.42,76]
        else:
            v[name]=[x,eye,b+.394,x,2.69,f+3.91,76]
    for name,key,target in (("rotor","winding",1.178),("dispatch","dispatch",1.258)):
        item=fixtures[key]
        x,z=parts._point(item,-.359,1.661)
        v[name]=[x,1.517,z,item["at"][0],target,item["at"][2],56]
    item=fixtures["winding"]
    x,z=parts._point(item,-1.021,1.121)
    a,c=parts._point(item,-1.159,.246)
    v["order"]=[x,1.321,z,a,.942,c,47]
    if "freight" in fixtures:
        item=fixtures["freight"]
        v["receiving"]=[.01,1.608,plant["split"]+.872,item["at"][0],.963,item["at"][2],77]
    if "returns" in fixtures:
        a,_,c=fixtures["returns"]["at"]
        v["returns"]=[a-s*1.45,1.607,c+2.47,a,1.193,c,66]
    return v
