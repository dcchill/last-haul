"""A large former store with a small operating lease and independent freight core.

Photographs 35 and Leaf Storage 03 show the recessed bays. The party plan
and width of the deep floor determine the surviving public rooms. All upper
floors and the surplus floorplate stay behind the tenants' stair.
"""
from copy import deepcopy
import re
from .city_plan import Storey, validate, require
from .loft_variants_furnish import LevelRoom, reception, rack, drafting, lamps, check, casework, warehouse_socket, put

TRADES={
    "patterns":("PATTERNS",["BLOCK", "GRADE", "CUT", "PROOF"],
        "A workwear pattern cutter kept the last bench on the loading floor. The flats upstairs lease the freight lift."),
    "charts":("PLATES",["TIDES", "LEVEE", "DOCK", "GAUGE"],
        "A former flour warehouse became a chart printer and apartments. The last dry plates remain in a workroom safe."),
    "swatches":("SAMPLES",["PLAIN","TWILL","DUCK","SATIN"],
        "The swatch room supplied independent stores while the upper floors became rentals. Unsold sample books stayed behind.")
}


def axes(a,b,pitch):
    count=max(1,round((b-a)/pitch))
    return [round(a+(b-a)*(i+.5)/count,5) for i in range(count)]


def layout(frame,b):
    prop=frame["proposal"]
    require(frame["parcel_id"]==b["parcel"] and prop["family"]=="loft_conversion"
            and prop["proposed_access"]=="partial" and 3<=prop["proposed_storeys"]<=5 and
            set(b)<={"id","title","trade","seed","parcel","fit","history","rise","lease","pitch"}
            and b["trade"] in TRADES and re.fullmatch("[A-Za-z '&.-]{3,24}",b["title"]),
            "unsupported industrial lease")
    e=frame["entry"]
    width,d=frame["width"],frame["depth"]
    rise,lease,pitch=b.get("rise",3.778),b.get("lease",14.21),b.get("pitch",3.945)
    require(e and e["kind"]=="slab" and not e["landing_m"] and e["standard_slope"] and
            1.0<=width/2-abs(e["offset_m"])<=3.1 and width/2>12 and width<56 and
            3.498<=rise<=4.019 and 13.94<=lease<=15.554 and 3.66<=pitch<=4.336 and
            22<=d<=55 and frame["total_depth_m"]==d and frame["radius"]==0,
            "unsupported lease width, grade or entrance")
    h=prop["proposed_storeys"]
    side=1 if e["offset_m"]<0 else -1
    party={s["wall"]:s["owner"] for s in frame["party_walls"]
           if s["ground"] and min(s["ground"]["end_gaps_m"])<1.45}
    grade=frame["grade"]
    p={k:deepcopy(frame[k]) for k in ("site","origin","yaw","parcel_id","survey_sha256","width","depth","radius")}
    p.update(schema="puas/2",id=b["id"],title=b["title"],seed=b["seed"],trade=b["trade"],review_only=True,
             fixture=False,condition="",usage="commercial",access="partial",archetype="loft_conversion/1",
             history=b.get("history",TRADES[b["trade"]][2]),party=party,construction="Brick leaf store on granite with iron posts and timber bents",
             roof="Coped fire walls and a wired lantern over the closed service stair",loot_table="tool_cabinet",
             rooms=[],volumes=[],floors=[],openings=[],walls=[],fixtures=[],searches=[],objectives=[],overrides={},
             casework=[],lamps=[[e["offset_m"],2.886,.622]],
             aprons=[dict(portal="entry",length=e["length_m"],drop=e["drop_m"],span=e["span_m"])],
             spawn=[e["offset_m"],-e["drop_m"],e["length_m"]+.29],
             former=dict(face="brick" if b["trade"]!="charts" else "wash",hand=side,
                         entry=e["offset_m"],pattern="atlas",
                         plate=TRADES[b["trade"]][0],rear=-lease,foot=grade["floor_clearance_m"][1]+.317,
                         dock=grade["floor_clearance_m"][1]+.42,corners=grade["corners_y_m"]))
    w=width/2-.3
    # Solve from the entrance end, then reflect only the wall coordinates.
    m=-w+8.83
    n=m+9.41
    z=-7.589
    q=p["former"]
    def interval(a,b):
        return sorted((a*side,b*side))
    ftr=interval(-w,n-.08)
    q["tenant"]=ftr
    q["lines"]=lines=[-w,m,n,*[n+(w-n)*i/max(1,round((w-n)/pitch)) for i in range(1,max(1,round((w-n)/pitch)))],w]
    q["level_names"]=levels=["street","loft","lease","attic","upper"][:h]
    l,r=interval(n+.436,n+3.944)
    p["stairs"]=[dict(id="freight_core",floors=levels,state="sealed",rect=[l,-11.317,r,-4.681])]
    for i,key in enumerate(levels):
        f=Storey(p,key,rise if i else 4.687)
        core=key+"_core"
        back=key+"_tenants"
        def room(name,use,a,b,z0,z1,occupied=False):
            u,v=interval(a,b)
            f.room(name,use,[u,z0,v,z1],occupied)
        def cut(name,wall,lower,higher,at,state="sealed",span=1.274):
            a,c=(higher,lower) if side>0 else (lower,higher)
            f.cut(name,wall,c,at,0,span,2.312,"door" if state!="open" else "passage",state,a)
        room(core,"private_hall",n+.08,w,-lease,-.3)
        room(back,"private_flat",-w,w,.3-d,-lease-.211)
        f.wall("break","front",0,-lease,2*w,.211)
        f.wall("lift","east",side*n+.08,-(lease+.3)/2,lease-.3,.16)
        f.cut(key+"_tenant","break",back,side*(n+2.629),0,1.171,2.332,"door","sealed",core)
        if not i:
            room("showroom","management",-w,m-.08,z,-.3,True)
            room("archive","stockroom",-w,m-.08,-lease,z-.16,True)
            room("studio","studio",m+.08,n-.08,-lease,-.3,True)
            f.wall("div","east",side*m+.08,-(lease+.3)/2,lease-.3,.16)
            f.wall("files","front",side*(m-.08-w)/2,z,m-.08+w,.16)
            f.cut("records","files","archive",side*(-w+2.306),0,1.237,2.275,"door","operable","showroom")
            cut("works","div","showroom","studio",-3.697,"open",1.973)
            cut("service_lift","lift","studio",core,-11.966)
            f.cut("entry","front","showroom",e["offset_m"],0,1.191,2.573,"passage","open")
        else:
            room(key+"_flat","private_flat",-w,n-.08,-lease,-.30)
            cut(key+"_seam","lift",key+"_flat",core,-2.569)
        for j,(a,c) in enumerate(zip(lines,lines[1:])):
            dest=core if j>=2 else (key+"_flat" if i else ("showroom" if not j else "studio"))
            if j==len(lines)-2 and not i:
                f.cut("freight","front",dest,side*(a+c)/2,0,min(2.781,c-a-.873),3.141,"door","sealed")
                continue
            for k,x in enumerate(axes(a,c,pitch)):
                if not i and not j and k==0:
                    continue
                f.cut(f"{key}_face_{j}_{k}","front",dest,side*x,1.032 if not i else .831,
                      1.723 if i else 1.86,2.179 if not i else 1.851)
        # The cross wall separates the lit workshop from the closed rear flats.
        for j,face in enumerate(("west","east") if side>0 else ("east","west")):
            if face in party:
                continue
            for k,t in enumerate(axes(1.101,lease-.41,pitch)):
                dest=core if j else (key+"_flat" if i else ("showroom" if -t>z else "archive"))
                if abs(t+z)<1.219 or (not i and not j and -t<z):
                    continue
                f.cut(f"{key}_{face}_{k}",face,dest,-t,1.213,1.517,1.736)
            for k,t in enumerate(axes(lease+.66,d-.786,pitch)):
                f.cut(f"{key}_{face}_rear{k}",face,back,-t,1.125,1.539,1.727)
        if "rear" not in party:
            for j,x in enumerate(axes(-w+.533,w-.533,pitch)):
                f.cut(key+"_yard"+str(j),"rear",back,x,1.242,1.593,1.651)
    return validate(p)


def lease_fittings(p):
    m=p["former"]
    side=m["hand"]
    mark,labels,_=TRADES[p["trade"]]
    rooms={a["id"]:LevelRoom(p,a) for a in p["rooms"] if a["reachable"]}
    r=rooms["showroom"]
    l,b,u,_=r.rect
    mid=(l+u)*.5
    x=mid+side*1.123
    reception(r,x,b+.644)
    r.add("waiting","valley_props/bench",x,-.828,180,solid=("wood",1.80,.87,.568,-.018))
    r.add("office_clock","lunch_room/wall_clock",x-2.157*side,b+.012,y=2.183)
    r.post("queue",x,b+.013,y=1.977,label=mark+"   /   ORDERS",
            cards=[[str(i+1),label,"HOLD" if i==2 else "OUT"] for i,label in enumerate(labels)])
    r.add("crate","valley_props/crate",x+side*2.253,-1.803,9,solid=("wood",1.213,1.195,1.042))
    # The cloth showroom keeps a locker against the wall and a service
    # stool by the ledger. Preserve the direct path to the files.
    r.add("operator_chair","valley_props/chair",x+1.706*side,b+2.349,136*side,
          solid=("wood",.534,.982,.598,-.008))
    r.add("waiting_mat","main_street/entry_mat",m["entry"]+.243*side,-1.355)
    r.add("bundle","valley_props/papers_caught_against_obstacles",x-.042,b+2.264,14,y=.002)
    r.add("samples","valley_props/steel_locker",mid+3.908*side,b+1.146,-90*side,
          solid=("metal",.90,1.95,.58,.041))
    r.add("order_book","homestead/loose_pages",x+.473,b+.674,14,y=1.015)
    lamps(r,[l+2.2,u-2.177],[-2.227,-5.413],True)
    r=rooms["archive"]
    l,b,u,f=r.rect
    rack(r,"drawers",mid+1.673*side,b+.644)
    rack(r,"reserve",mid-1.91*side,b+.644)
    rack(r,"stock",mid+1.398*side,f-.606,180)
    casework(r,"proofs",mid+4.021*side,(b+f)/2,-90*side,labels)
    r.add("return_crate","valley_props/pallet_stack",mid-3.538*side,b+2.671,
          solid=("wood",1.21,.7,1.012))
    lamps(r,[l+2.067,u-2.191],[b+1.843,f-1.588])
    r=rooms["studio"]
    l,b,u,_=r.rect
    mid=(l+u)*.5
    drafting(r,"west_sheet",mid-.024,-2.501,0)
    if p["trade"]=="patterns":
        drafting(r,"east_sheet",mid+1.561*side,-6.962,180)
        rack(r,"paper_stock",mid-1.743*side,-7.911)
    else:
        rack(r,"paper_stock",mid+2.18*side,-6.463)
        rack(r,"print_stock",mid-1.501*side,-6.463)
    r.add("press","joinery/press",mid-.441*side,-10.383,0,solid=("metal",3.182,1.917,2.228))
    r.add("ink","joinery/drum",mid+2.708*side,-9.667,solid=("metal",1.726,1.119,1.249))
    r.add("tools","valley_props/tool_chest",mid+1.196*side,b+.431,solid=("metal",1.133,1.238,.587,.0245))
    r.add("equipment","valley_props/industrial_workbench",mid-1.718*side,b+.486,solid=("metal",1.81,1.90,.78))
    r.add("lockout","valley_props/lockout_station",mid+1.215*side,b+.012,y=1.736)
    sink=r.add("rinse","valley_props/kitchen_counter",mid-4.201*side,-10.278,90*side,
               solid=("wood",2.43,.903,.696,.022))
    put(sink,"valley_props/wash_bottle",.09,.903,-.109)
    put(sink,"valley_props/open_paint_tin",.916,.903,.079)
    r.post("issue",mid+4.611*side,-4.616,-90*side,y=1.758,cards=[[mark,"LEASE  01","ON CALL"]])
    lamps(r,[l+2.216,u-2.193],[-1.663,-5.296,-8.689,b+1.518])
    fs={f["id"]:f for f in p["fixtures"]}
    p["searches"]=[warehouse_socket(fs[k]) for k in ("depot","tools","drawers")]
    check(p)


def program(frame,brief):
    p=layout(frame,brief)
    lease_fittings(p)
    return validate(p)


def views(p):
    w,d=p["width"]/2,p["depth"]
    m=p["former"]
    h=sum(r["height"] for r in p["floors"])
    s=m["hand"]
    y=1.614+p["spawn"][1]
    a=m["entry"]
    dock=next(o["u"] for o in p["openings"] if o["id"]=="freight")
    _,z,_,_=p["stairs"][0]["rect"]
    fw=1.53*w
    rooms={r["id"]:sum(r["rect"][::2])/2 for r in p["rooms"] if r["reachable"]}
    t,r=rooms["showroom"],rooms["studio"]
    return {
        "street":[-s*(w+10.39),y,.769*w,-s*w*.451,h*.403,-.413,72],
        "front":[.772,y,max(fw,h),0,h*.413,-.44,68],
        "rear":[.662,.692,-d-max(fw,h),0,h*.428,-d,71],
        "east":[w+d*.727,1.73,-d*.198,w,h*.391,-d*.525,74],
        "west":[-w-d*.762,1.545,-d*.661,-w,h*.388,-d*.474,72],
        "roof":[-s*(w+11.29),h+22.55,14.388,0,h-1.473,-d*.446,65],
        "approach":[a+3.343*s,y,3.31,a,2.126,0,69],
        "threshold":[a,1.643,2.114,a+s*.412,1.774,-.269,72],
        "bells":[a+s*.282,1.556,1.042,a+s*.897,1.457,.011,61],
        "loading":[dock-3.515*s,1.081,4.946,dock,1.648,.543,68],
        "head":[s*(w+2.641),h-5.013,6.514,dock,h-.301,.21,68],
        "showroom":[a+s*.494,1.648,-1.663,t,1.293,-6.146,76],
        "depot":[t+s*.781,1.583,-5.559,t+1.123*s,1.248,-7.083,68],
        "archive":[t-2.432*s,1.661,-8.921,t+1.266*s,1.196,m["rear"]+.886,73],
        "drawers":[t+1.897*s,1.331,m["rear"]+2.518,t+1.673*s,.847,m["rear"]+.741,74],
        "studio":[r-3.399*s,1.604,-3.883,r+.293*s,1.236,-9.035,75],
        "print":[r-2.614*s,1.653,-10.994,r-.492*s,1.201,-10.339,72],
        "tools":[r+2.778*s,1.569,m["rear"]+2.301,r+.972*s,1.055,m["rear"]+.582,69],
        "table":[r+.294*s,1.67,-4.48,r,1.014,-2.476,66],
        "return":[r-2.86*s,1.624,-11.848,r+.021,2.073,-1.957,76],
        "private":[dock,5.877,1.608,dock+.231,6.02,-.411,60]
    }
