"""Paired iron fronts on a corner. Photographs 03, 05, Columbian Block 01–02.

A compact fruit store needs just a back room and secure stair. Deeper lots
support a second round of work behind the store, with its own stock door.
Lease stairs have an independent enclosure opening on the public return.
"""
from copy import deepcopy
from itertools import combinations
import re
from .city_plan import Storey, validate, require
from .city_furnish import Room, parts, groceries, socket, stock_check, put, inside


USES={
    "orchard":("FRUIT",["PEAR","PLUM","APPLE","BERRY"],
               "Fruit used to arrive before the shops opened. The last trays were returned to the yard after the scales failed."),
    "meal":("STAPLES",["CORN","OATS","RICE","MEAL"],
            "When the meal boat stopped running the shop traded its remaining flour for radio batteries."),
    "dairy":("DAIRY",["EGGS","MILK","BUTTER","CURDS"],
             "The creamery agent took the last empties to the dairy stairs. New orders were still hanging by the register.")
}


def centers(a,b,pitch):
    n=max(1,round((b-a)/pitch))
    for j in range(n):
        yield round(a+(b-a)*(j+.5)/n,5),(b-a)/n


def layout(frame,brief):
    e=frame["entry"]
    q=frame["proposal"]
    width,d=frame["width"],frame["depth"]
    require(q["family"]=="corner_store" and q["proposed_access"]=="partial" and
            3<=q["proposed_storeys"]<=4 and brief["parcel"]==frame["parcel_id"] and
            brief["trade"] in USES and re.fullmatch("[A-Za-z '.&-]{3,22}",brief["title"]) and
            set(brief)<={"id","title","seed","parcel","trade","fit","rise","history","pitch"},
            "invalid grocer lease")
    require(e and e["kind"]=="slab" and not e["landing_m"] and e["standard_slope"] and
            10.92<=width<=13.1 and (11.723<=d<=15.3 or 21.2<=d<=27.08) and
            d==frame["total_depth_m"] and not frame["radius"] and
            1.0<=width/2-abs(e["offset_m"])<=2.395,
            "unsupported trade width, service yard or ramp")
    s=1 if isinstance(frame["returns"]["right"],dict) else -1
    face="east" if s>0 else "west"
    side=frame["returns"]["right" if s>0 else "left"]
    require(isinstance(side,dict) and side["gap_m"]>2,
            "no street for the lease return")
    party={o["wall"]:o["owner"] for o in frame["party_walls"] if o["ground"] and
           min(o["ground"]["end_gaps_m"])<1.65}
    require(face not in party,"blind return")
    rise,pitch=brief.get("rise",3.693),brief.get("pitch",2.846)
    require(3.57<=rise<=3.904 and 2.58<=pitch<=3.143,"unsupported fascia")
    deep=d>17
    w=width/2-.30
    cross=-min(11.91,d-11.39) if deep else -min(9.4,d-4.276)
    end=cross-5.941 if deep else -d+.30
    u=w-3.377
    def block(l,r,z0,z1):
        x,y=sorted((s*l,s*r))
        return [x,z0,y,z1]
    levels=["street","rooms","print","loft"][:q["proposed_storeys"]]
    p={k:deepcopy(frame[k]) for k in ("site","origin","yaw","parcel_id","survey_sha256","width","depth","radius")}
    p.update(id=brief["id"],seed=brief["seed"],schema="puas/2",title=brief["title"],trade=brief["trade"],
             review_only=True,fixture=False,usage="commercial",archetype="corner_store/1",access="partial",
             condition="",party=party,roof="Continuous timber cornice with stone coping and stair lantern",
             construction="Fluted iron on a masonry sill with paired public returns and an enclosed stair",
             history=brief.get("history",USES[brief["trade"]][2]),loot_table="food_supply",
             rooms=[],volumes=[],floors=[],openings=[],walls=[],fixtures=[],searches=[],objectives=[],
             overrides={},lamps=[[e["offset_m"],2.964,.617]],aprons=[dict(portal="entry",span=e["span_m"],
             length=e["length_m"],drop=e["drop_m"])],spawn=[e["offset_m"],-e["drop_m"],e["length_m"]+.306],
             cross=cross,end=end,hand=s,return_wall=face,deep=deep,foot=frame["grade"]["floor_clearance_m"][1]+.274,
             grade=frame["grade"]["corners_y_m"],stairs=[dict(id="private",floors=levels,state="sealed",
             rect=block(u+.277,w-.21,end+.187,cross-.371))])
    for i,key in enumerate(levels):
        f=Storey(p,key,rise if i else 4.569)
        a="sales" if not i else key+"_parlor"
        b="stock" if not i else key+"_flat"
        c=key+"_stair"
        f.room(a,"market" if not i else "private_flat",block(-w,w,cross,-.3),not i)
        f.room(b,"stockroom" if not i else "private_flat",block(-w,u-.092,end,cross-.19),not i)
        f.room(c,"private_lobby",block(u+.092,w,end,cross-.19),False)
        f.wall("demise","front",0,cross,2*w,.19)
        f.wall("stairs","east",s*u+.092,(end+cross-.19)/2,cross-end-.19,.184)
        f.cut(key+"_landing","demise",c,s*(w-1.57),0,1.133,2.239,"door","sealed",a)
        f.cut(key+"_office","demise",b,s*.28,0,1.258,2.391,"door","operable" if not i else "sealed",a)
        if deep:
            k=key+"_packing"
            f.room(k,"kitchen" if not i else "office",block(-w,w,.3-d,end-.19),not i)
            f.wall("yard","front",0,end,2*w,.19)
            f.cut(key+"_boxes","yard",k,-s*2.813,0,1.58,2.476,"passage" if not i else "door","open" if not i else "sealed",b)
            if i:
                for j,(z,_) in enumerate(centers(.65-d,end-.626,pitch)):
                    f.cut(key+"_end_"+str(j),face,k,z,.993,1.292,rise-1.81)
            else:
                # The fitted cupboard at 2.088 m needs a solid wall up to the sill.
                f.cut("packing",face,k,end-2.514,2.265,1.333,1.147)
        if i:
            arch="_arch_" if key=="print" else "_sash_"
            for j,(x,_) in enumerate(centers(-w+.109,w-.109,pitch)):
                f.cut(key+arch+str(j),"front",a,x,.923,1.283,rise-1.623)
            for j,(z,_) in enumerate(centers(cross+.326,-.616,pitch)):
                f.cut(key+"_return"+arch+str(j),face,a,z,.923,1.294,rise-1.623)
            f.cut(key+"_light",face,c,(end+cross)/2,1.286,1.266,rise-2.105)
        else:
            f.cut("entry","front",a,e["offset_m"],0,1.214,2.559,"passage","open")
            f.cut("lease",face,c,cross-1.644,0,1.319,2.538,"door","sealed")
            p["lamps"].append([s*(w+.677),2.73,cross-1.644])
            # A steep corner can force the public door to the opposite jamb.
            # Keep the apartment stair and the transverse display on the return.
            jamb=1 if e["offset_m"]>0 else -1
            for j,(x,t) in enumerate(centers(-w+.123,abs(e["offset_m"])-1.177,3.18)):
                f.cut("window_"+str(j),"front",a,jamb*x,.52,t-.406,3.10,"shopfront")
            for j,(z,t) in enumerate(centers(cross+.261,-.619,3.075)):
                f.cut("side_"+str(j),face,a,z,.52,t-.419,3.10,"shopfront")
    return validate(p)


def sales(r):
    p=r.plan
    s=p["hand"]
    w=r.rect[2]
    cross=p["cross"]
    length=-cross
    heading,names,_=USES[p["trade"]]
    # A queue against the blind wall leaves the full corner turn available.
    x=-s*(w-2.218)
    z=cross*.5
    till=r.add("till","market/till",x,z,0 if s>0 else 180,kind="checkout",solid=("wood",1.051,.985,4.368))
    till["operator"]=parts._point(till,-1.294,1.32)
    put(till,"valley_props/chipped_ceramic_mug",-.29,.985,.812,-11)
    for i in (1,3):
        put(till,"market/sku_09",.31,1.0215,-.218+i*.107,75)
    r.post("tickets",-s*(w-.008),z,s*90,y=1.831,label="DAILY   /   "+heading,
           cards=[["LOT "+str(i+1),name,"DUE" if i else "OUT"] for i,name in enumerate(names)])
    r.add("clock","lunch_room/wall_clock",-s*(w-.013),z-1.523,s*90,y=2.138)
    count=4 if length>9.86 else 3
    for j in range(count):
        for face in (-1,1):
            idx=2*j+int(face>0)
            f=r.add("run_"+str(idx),"market/low_bay",s*1.131+face*.005,-2.188-1.163*j,face*90,
                    solid=("metal",1.158,1.615,.536,.268))
            groceries(f,(idx+list(USES).index(p["trade"])*4)%16,r.rng)
    if length>9.86:
        for i in range(3):
            f=r.add("dry_"+str(i),"market/wall_bay",s*(2.239+1.161*i),cross+.091,
                    solid=("metal",1.158,1.975,.536,.268))
            groceries(f,16+i,r.rng)
    # In short stores this open counter sits under the side glass.
    bench=r.add("collect","valley_props/shopbench",s*(w-.565),cross+2.056,-90*s,
                solid=("wood",2.45,.9,.82))
    put(bench,"merchants/paper_bag",-.848,.90,-.076,3)
    if p["trade"]=="orchard":
        put(bench,"market/orchard",-.114,.9,-.061)
        put(bench,"market/basket",.729,.9,.041,-11)
    elif p["trade"]=="meal":
        # Keep the middle of the collection bench free for the pan.
        put(bench,"homestead/loose_pages",.922,.9,.101,-8)
        if p["deep"]:
            r.add("seed","valley_props/seed_packet_display",s*(w-.641),cross+4.046,12,
                  solid=("metal",.482,1.655,.482))
            r.add("to_collect","market/orchard",s*(w-.622),cross+5.073,-11,
                  solid=("wood",.674,.316,.484))
    else:
        for i in range(6):
            put(bench,"market/sku_12",-.373+.25*i,.9,-.098+.116*(i%2),4)
    if p["trade"]=="dairy" and p["deep"]:
        # Low empties beside the side counter. The shallow step back from
        # the glass keeps the passage to the packing door free.
        for i in range(2):
            r.add(f"returns_{i}","market/orchard",s*(w-.521),cross+4.438,4*s,y=.316*i,
                  solid=("wood",.674,.632,.484) if not i else None)
        r.add("spills","valley_props/papers_caught_against_obstacles",
              s*(w-1.15),cross+4.064,s*14,y=.002)
    for a in (-w+1.756,.0,w-1.498):
        for b in (-2.371,cross+2.023) if length<9.86 else (-2.368,-5.481,cross+1.979):
            r.light(a,b,warm=a*s<0,shadow=a==0)


def stockroom(r):
    s=r.plan["hand"]
    l,b,u,f=r.rect
    w=max(abs(l),abs(u))
    for i in range(2 if r.plan["deep"] else 1):
        shelf=r.add("cartons" if not i else "reserve","valley_props/shelf_metal",-s*(w-.412),f-1.366-2.281*i,
                    90*s,solid=("metal",1.964,2,.627))
        for k in (-1,1):
            if k==1 and i and r.plan["trade"]=="dairy":
                put(shelf,"valley_props/tackle_box",.42,1.9435,.03,5)
            else:
                put(shelf,"market/case_pack",k*.472,1.9435,-.014,k*4)
    desk=r.add("ledger","kit/office_desk",-s*2.216,f-.597,180,solid=("metal",2,.7875,.9472))
    put(desk,"homestead/loose_pages",.427,.788,-.154,23)
    put(desk,"valley_props/torn_shipping_envelope",-.444,.789,.11,-17)
    if r.plan["trade"]=="meal":
        r.post("load",-s*2.101,f-.006,180,y=1.734,label="BULK   WEIGHTS",
               cards=[["MEAL","32 LB","DUE"],["RYE","16 LB","OUT"],["CORN","50 LB","LATE"],["RICE","20 LB","HOLD"]])
        put(desk,"valley_props/chipped_ceramic_mug",-.802,.788,-.255,13)
    else:
        r.post("load",-s*2.101,f-.006,180,y=1.734,cards=[["GOODS","DAY   II","11 AM"]])
    if not r.plan["deep"]:
        bench=r.add("packs","valley_props/shopbench",-s*2.471,b+.499,solid=("wood",2.45,.9,.82))
        put(bench,"market/case_pack",.68,.9,.061,7)
        put(bench,"merchants/paper_bag",-.641,.9,-.122,3)
    else:
        r.add("bin","valley_props/pallet_stack",-.352*s,b+1.124,solid=("wood",1.21,.7,1.012))
    for x in (-s*3.551,s*.413):
        r.light(x,(b+f)/2,shadow=x*s<0)


def packing(r):
    s=r.plan["hand"]
    l,b,u,f=r.rect
    sink=r.add("pantry","valley_props/kitchen_counter",s*(u-.492),b+1.521,-90*s,
               solid=("wood",2.43,.903,.696,.022))
    put(sink,"lunch_room/dish_drain",-.391,.903,.104)
    put(sink,"valley_props/wash_bottle",.324,.903,-.082,17)
    put(sink,"valley_props/coffee_maker",-.968,.903,-.055,6)
    for j in range(min(3,int((f-b)/2.06))):
        a=r.add("bins_"+str(j),"valley_props/shelf_metal",-s*(u-.467),b+1.241+2.19*j,90*s,
                solid=("metal",1.964,2,.627))
        put(a,"market/case_pack",.386,1.9435,.047,4)
    desk=r.add("crates","valley_props/shopbench",.585*s,(b+f)/2,90*s,solid=("wood",2.45,.9,.82))
    put(desk,"merchants/paper_bag",-.842,.90,-.08,-5)
    put(desk,"market/orchard",-.197,.9,.063)
    put(desk,"lunch_room/napkins",.776,.9,.059)
    r.add("fridge","valley_props/fridge",s*2.154,b+.478,solid=("metal",.752,1.8,.78,.034))
    if r.plan["trade"]=="meal":
        station=r.add("allotments","valley_props/shopbench",-s*2.315,b+.492,0,
                      solid=("wood",2.45,.90,.82))
        put(station,"valley_props/torn_shipping_envelope",.957,.901,-.001,-6)
        r.post("relief",-s*2.315,b+.006,0,y=1.993,label="KITCHEN   ALLOTMENT",
               cards=[["01","WHEAT","MON"],["02","OATS","TUE"],["03","RYE","THU"],["04","CORN","FRI"]])
        r.add("trucks","valley_props/pallet_stack",-s*(u-1.46),b+.81,90,
              solid=("wood",1.21,.7,1.012))
    if r.plan["trade"]=="dairy":
        # Bottle sorting, cold storage and an end-of-day collection docket.
        r.add("milk","valley_props/fridge",s*1.304,b+.478,solid=("metal",.752,1.8,.78,.034))
        sort=r.add("counting","valley_props/shopbench",-s*2.315,b+.492,0,
                   solid=("wood",2.45,.90,.82))
        put(sort,"market/orchard",.675,.90,.017)
        put(sort,"homestead/loose_pages",-.09,.90,.04,-7)
        for j in range(3):
            for i in range(2):
                put(sort,"market/sku_10",-1.023+.167*j,.90,-.098+.19*i,7*j)
        r.post("exchange",-s*2.453,b+.006,0,y=1.616,label="BOTTLE    RETURNS",
            cards=[["R01","PINT","42"],["R02","QUART","19"],["R03","CHIPPED","6"],["R04","MISSING","4"]])
    r.add("clock_packing","lunch_room/wall_clock",-.936,b+.009,y=2.106)
    r.add("scraps","valley_props/papers_caught_against_obstacles",1.698*s,(b+f)/2,8,y=.002)
    for x in (-s*2.729,s*2.914):
        for z in (b+1.543,f-1.716):
            r.light(x,z,shadow=x>0 and z<b+2)


def program(frame,brief):
    p=layout(frame,brief)
    jobs={"sales":sales,"stock":stockroom,"street_packing":packing}
    rooms={r["id"]:r for r in p["rooms"] if r["reachable"]}
    for key,r in rooms.items():
        jobs[key](Room(p,r))
    solids={}
    sources=parts._sources()
    for f in p["fixtures"]:
        stock_check(f,sources)
        if "size" in f:
            bounds=solids[f["id"]]=parts._bounds(f)
            require(inside(bounds,rooms[f["room"]]["rect"]),"outside wall "+f["id"])
    for a,b in combinations(solids,2):
        require(not parts._intersects(solids[a],solids[b]),a+" intersects "+b)
    require([socket(f) for f in p["fixtures"] if f["id"] in ("cartons","pantry","ledger")]==p["searches"],"lost compartment")
    till=next(f for f in p["fixtures"] if f["id"]=="till")
    for q in [*p["searches"],dict(id="till",stand=till["operator"])]:
        x,z=q["stand"]
        require(not any(parts._intersects([x-.36,z-.36,x+.36,z+.36],v) for v in solids.values()),
                "blocked search "+q["id"])
    return validate(p)


def views(p):
    w,d=p["width"]/2,p["depth"]
    s=p["hand"]
    f=p["cross"]
    x=p["spawn"][0]
    y=1.615+p["spawn"][1]
    h=sum(a["height"] for a in p["floors"])
    till=next(a for a in p["fixtures"] if a["id"]=="till")
    dx,dz=till["operator"]
    tx,tz=parts._point(till,-.19,1.32)
    poses={
        "front":[-.537,y,12.251,0,4.781,-.353,67],
        "street":[s*(w+8.652),y,9.872,s*2.131,4.653,-2.466,73],
        "approach":[s*(w+1.735),y,3.292,x,2.053,-1.172,69],
        "threshold":[x,y+.158,2.389,x-(.389 if x>0 else -.389),1.516,-1.574,68],
        "west":[-w-max(12.276,d*.727),1.458,-d*.713,-w,4.702,-d*.463,72],
        "east":[w+max(12.276,d*.727),1.423,-d*.316,w,4.581,-d*.474,72],
        "rear":[-.761,1.12,-d-12.907,0,4.533,-d,68],
        "roof":[s*(w+4.673),h+11.491,9.054,.22,h-1.929,-d*.429,66],
        "private":[s*(w+2.182),1.376,f-.387,w*s,1.273,f-1.767,62],
        "oriel":[s*(w+3.562),1.648,-3.762,s*w,6.504,-.492,66],
        "sales":[x-(.217 if x>0 else -.217),1.625,-1.376,s*.342,1.524,f+.086,78],
        "checkout":[dx,1.683,dz,tx,1.178,tz,71],
        "staples":[s*2.856,1.507,-2.76,s*1.184,1.067,-3.632,65],
        "barrow":[s*(w-2.313),1.587,f+2.743,s*(w-.678),1.041,f+1.756,64],
        "stock":[.273*s,1.613,f-1.816,-s*3.24,1.096,f-2.231,77],
        "ledger":[-s*1.042,1.547,f-2.451,-s*2.291,.943,f-.812,66],
        "cartons":[-s*(w-2.376),1.512,f-2.27,-s*(w-.658),1.124,f-1.551,69]
    }
    if p["deep"]:
        poses["street_packing"]=[-2.691*s,1.617,p["end"]-1.16,1.15*s,1.128,1.331-d,74]
        poses["pantry"]=[s*(w-2.872),1.56,1.352-d,s*(w-.767),1.09,1.942-d,67]
        if p["trade"]=="meal":
            poses["allotments"]=[-s*1.337,1.543,3.002-d,-s*2.473,1.383,1.007-d,63]
            poses["weigh"]=[s*(w-1.862),1.392,f+2.468,s*(w-.871),1.186,f+2.052,52]
    return poses
