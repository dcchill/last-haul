"""Millrace Market. Paired sales and work benches follow the hall's cart spine.

Study 30 informs the fold-out shades and individually leased stands. Study 55
informs the long central view and exposed side aisles. No additional source
of loot on the vendor tables. The allocation stays with the three rooms.
"""
from itertools import combinations
from math import isfinite
from .city_furnish import inside, parts, put, socket, stock_check
from .lunch_furnish import LevelRoom

USES = dict(market="market", stock="stockroom", cart="warehouse", wash="kitchen",
            dispatch="office", cold="stockroom")
HEIGHT = dict(market=8.30, stock=4.04, cart=4.04, wash=4.04, dispatch=3.86, cold=3.86)
# Each tenant needs a different serving or packaging rig. Smaller halls end the
# run before the pottery and flour traders. The reserve pair use a fifth bay.
VENDORS = (
    ("fruit", "coffee"), ("bread", "canning"), ("seed", "cider"),
    ("pots", "grain"), ("spice", "brooms"),
)
BUILT = {
    "joinery/vendor": (.948, .970), "joinery/prep_table": (.891, .796),
    "joinery/dray": (1.076, .834), "joinery/rinse": (1.012, .817),
    "joinery/cold_case": (1.984, 1.132)
}


def line(plan, hall):
    bays, axis = plan["market"]["bays"], plan["market"]["aisle"]
    left, back, right, front = hall["rect"]
    if (type(bays) is not int or not 3 <= bays <= len(VENDORS) or not isfinite(axis)
            or min(axis-left,right-axis)<12.81):
        raise ValueError("invalid market aisle or bay count")
    pitch=(front-back-5.00)/bays
    width=round(min(2.82,pitch-1.30),4)
    if width<2.00 or pitch>5.75:
        raise ValueError("insufficient trading or cross aisle space")
    return axis, width, [round(front-3.-pitch*(i+.5),5) for i in range(bays)]


def table(r,key,x,z,yaw,width=2.25):
    return r.add(key,"joinery/prep_table",x,z,yaw,solid=("wood",width,.891,.796))


def dray(r,key,x,z,yaw=0,load=""):
    wagon=r.add(key,"joinery/dray",x,z,yaw,solid=("metal",1.56,1.076,.834))
    if load=="lugs":
        for x in (-.326,.406):
            put(wagon,"market/orchard",x,.284,.01)
    elif load=="coffee":
        for x in (-.351,.336):
            put(wagon,"market/case_pack",x,.284,-.128)
        put(wagon,"merchants/paper_bag",.442,.284,.224,-9)
    elif load:
        raise ValueError("unknown cart load")


def display(f,rng,sku1,sku2):
    # Two loose groups. Keep the front end clear of each vendor's equipment.
    for ix in range(4):
        for iz in range(3 if 8<=sku1<=15 else 2):
            if rng.random()<.19 and iz:
                continue
            put(f,f"market/sku_{sku1 if ix<2 else sku2:02}",
                -.034+.199*ix,.948,.246-.191*iz,rng.uniform(-7,7))


def stand_poses(plan, hall):
    """Named occupancy, worktop and canopy rails are pinned to the same stand."""
    if plan["market"].get("layout")=="exchange":
        l,b,e,f=hall["rect"]
        count=plan["market"]["bays"]
        if (type(count) is not int or count not in (1,2) or plan["market"]["aisle"]!=0
                or not (17.69<=e-l<=23.5 and 10.65<=f-b<=16.30)):
            raise ValueError("unreviewed exchange program")
        pitches=plan["market"].get("tenants",(("bread","coffee"),) if count==1 else VENDORS[:count])
        if (len(pitches)!=count or any(len(row)!=2 for row in pitches)
                or len(set(sum((list(row) for row in pitches),[])))!=count*2
                or not all(t in sum(VENDORS,()) for row in pitches for t in row)):
            raise ValueError("unknown, repeated or missing vendor")
        if count==1:
            for s in (-1,1):
                yield pitches[0][int(s>0)],s*3.857,f-3.889,0,3.306
        else:
            pitch=(f-b-4.6)/2
            width=round(min(3.032,pitch-1.255),4)
            if width<2.035:
                raise ValueError("cross aisles too narrow")
            for i in range(count):
                for s in (-1,1):
                    yield pitches[i][int(s>0)],s*2.48,round(f-2.667-pitch*(i+.5),5),-s*90,width
        return
    axis,width,stations=line(plan,hall)
    for i,z in enumerate(stations):
        for s in (-1,1):
            yield VENDORS[i][int(s>0)],axis+s*2.48,z,-s*90,width


def fit_stand(r,tenant,x,z,yaw,width):
    stand=r.add(tenant,"joinery/vendor",x,z,yaw,solid=("wood",width,.948,.97))
    stand["trade"]=tenant
    # A porcelain pendant hangs from the rail below the retractable fabric.
    lamp=r.add(tenant+"_light","main_street/pendant",x,z,yaw,y=2.309)
    lamp.update(ceiling=2.765,shadow=tenant in ("fruit","bread"))
    rear,depth=parts._point(stand,0,-2.68)
    work=table(r,tenant+"_work",rear,depth,yaw,min(width,2.376))
    if tenant=="fruit":
        put(stand,"market/orchard",.367,.948,.079)
        put(work,"market/orchard",-.486,.891,-.023,5)
        put(work,"market/basket",.498,.891,.051,-21)
    elif tenant=="coffee":
        display(stand,r.rng,21,21)
        put(work,"homestead/pots",-.458,.891,-.066)
        put(work,"lunch_room/napkins",.067,.891,.103)
        for j in range(4):
            put(work,"main_street/coffee",.351+.192*(j%2),.891,-.134+.212*(j//2),j*12)
    elif tenant=="pots":
        put(work,"homestead/pots",-.42,.891,-.096)
        put(work,"homestead/stockpot",.413,.891,.034,-19)
    elif tenant=="brooms":
        put(work,"market/basket",.325,.891,.03,8)
        put(work,"valley_props/wash_bottle",-.308,.891,.05)
    elif tenant=="bread":
        for j in range(3):
            put(stand,"merchants/paper_bag",.381+.027*j,.948,.21-.181*j,7*j)
        put(work,"market/case_pack",.391,.891,-.073,8)
        put(work,"market/basket",-.477,.891,.028,11)
    else:
        products={"grain":(2,3),"seed":(22,23),"cider":(24,25),
                  "canning":(14,15),"spice":(4,7)}
        display(stand,r.rng,*products[tenant])
        put(work,"market/case_pack",-.573,.891,.036,-5)
        if tenant=="seed":
            put(work,"market/orchard",.489,.891,-.028,-4)
        elif tenant=="cider":
            put(work,"lunch_room/cruet",.631,.891,.132)
            put(work,"market/basket",.139,.891,-.068,6)
        elif tenant=="canning":
            put(work,"homestead/stockpot",.381,.891,.007)
        else:
            for n in range(3):
                put(work,"merchants/paper_bag",.081+.229*n,.891,.104-.074*n,9*n)
    # Some counter owners leave stools at the ends of their work benches.
    if yaw and tenant in ("coffee","grain","seed"):
        r.add(tenant+"_stool","lunch_room/stool",*parts._point(work,.53,.699),
              solid=("metal",.374,.793,.374))


def market(r):
    hall=next(q for q in r.plan["rooms"] if q["id"]==r.id)
    for pose in stand_poses(r.plan,hall):
        fit_stand(r,*pose)
    axis,width,stations=line(r.plan,hall)
    for i,z in enumerate(stations):
        for s in (-1,1):
            # The outer aisles retain a second circulation loop for the café
            # and crate exchange. Match the breaks in the row of vendor fronts.
            if i==0:
                r.add(f"wait_{s}","valley_props/bench",axis+s*11.562,z,-90*s,
                      solid=("wood",1.80,.87,.568,-.019))
                if s<0:
                    cart=table(r,"bagging",axis-9.441,z,90,min(width,2.067))
                    put(cart,"market/basket",.546,.891,.038,6)
                    put(cart,"market/basket",-.032,.891,-.104,-9)
                    put(cart,"merchants/paper_bag",-.598,.891,.056,11)
            elif i==len(stations)-1:
                dray(r,f"return_{s}",axis+9.631*s,z,-90*s,"lugs" if s<0 else "")
                r.add(f"lug_{s}","valley_props/pallet_stack",axis+11.387*s,z,90,
                      solid=("wood",1.21,.70,1.012))
            else:
                for j,reach in enumerate((9.34,11.997)):
                    if j and r.plan["width"]<35:
                        r.add(f"arcade_{s}_{i}","valley_props/bench",axis+11.664*s,z,-90*s,
                              solid=("wood",1.80,.87,.568,-.019))
                        continue
                    x=axis+s*reach
                    key=f"break_{s}_{i}_{j}"
                    dining=r.add(key,"lunch_room/two_top",x,z,solid=("wood",.774,.757,.774))
                    put(dining,"lunch_room/napkins",-.130,.757,.107)
                    if (i+j)%2:
                        put(dining,"main_street/coffee",.164,.757,-.079,23)
                    for a in (-1,1):
                        if i==1 and a==1 and j and s<0:
                            continue
                        r.add(key+str(a),"lunch_room/cafe_chair",x+.693*a,z+.043*i,
                              -90*a+r.rng.randint(-7,7),solid=("metal",.442,.837,.495,-.038))


def stock(r):
    l,b,e,f=r.rect
    for j,(x,z,yaw) in enumerate(((l+.418,b+1.434,90),(l+.418,b+3.774,90),
                                 (e-.398,b+1.678,-90),(e-.398,b+4.057,-90),
                                 (l+2.678,f-.434,180))):
        if (j==4 and e-l<9) or (j==3 and f-b<5.54):
            continue
        shelf=r.add("cartons" if not j else f"reserve_{j}","valley_props/shelf_metal",
                    x,z,yaw,solid=("metal",1.964,2,.627))
        put(shelf,"market/case_pack",-.503,1.9435,.029,6)
        if j%2:
            put(shelf,"market/case_pack",.322,1.9435,-.022,-4)
    dray(r,"pick",l+3.256,b+3.308,90,"coffee")
    if e-l>8.5:
        r.add("empties","valley_props/pallet_stack",l+3.08,b+.857,
              solid=("wood",1.21,.70,1.012))
    bench=table(r,"tally",e-2.452,b+.525,0)
    put(bench,"homestead/loose_pages",-.538,.891,.022,-14)
    put(bench,"valley_props/torn_shipping_envelope",.261,.893,-.126,21)
    put(bench,"merchants/paper_bag",.802,.891,-.024)
    r.post("receipts",e-.005,f-1.143,-90,y=1.517,cards=[["PACK", "CASES", "LOT  063"]])


def cart(r):
    l,b,e,f=r.rect
    for i,z in enumerate((b+1.101,b+2.589,f-1.342)):
        dray(r,f"cart_{i}",l+1.772,z,i*3,"lugs" if not i else "")
    dray(r,"split",e-2.60,b+2.043,-90,"coffee")
    r.add("slats","valley_props/pallet_stack",e-1.114,b+.994,
          solid=("wood",1.21,.70,1.012))
    if f-b>6.6:
        r.add("lifts","valley_props/stepladder",e-.764,b+2.99,-69,
              solid=("metal",.576,1.55,.913,-.026))
    desk=r.add("bills","valley_props/shopbench",e-.547,f-1.853,-90,
               solid=("wood",2.45,.90,.82))
    put(desk,"valley_props/portable_radio",.807,.901,-.175,-17)
    put(desk,"homestead/loose_pages",-.457,.90,.062,12)
    r.post("routes",e-.007,f-1.85,-90,y=1.838,label="PORTERS    /    SCALE",
           cards=[["01","APPLES","64 LB"],["02","PEARS","17 LB"],["03","GRAIN","85 LB"],["04","SEED","8 LB"]])


def wash(r):
    l,b,e,f=r.rect
    pantry=r.add("pantry","valley_props/kitchen_counter",l+.425,b+1.798,90,
                 solid=("wood",2.43,.903,.696,.022))
    put(pantry,"valley_props/coffee_maker",-.968,.903,-.055,6)
    put(pantry,"lunch_room/dish_drain",-.384,.903,.115)
    put(pantry,"valley_props/wash_bottle",.163,.903,-.094,18)
    r.add("cooler","valley_props/fridge",l+.477,b+3.75,90,
          solid=("metal",.752,1.8,.78,.034))
    narrow=e-l<8.495
    for j in range(1 if f-b<6.36 else 2):
        r.add(f"rinse_{j}","joinery/rinse",e-.462,b+1.74+2.922*j,-90,
              solid=("metal",2.702,1.012,.817))
    r.add("towels","valley_props/paper_towel_dispenser",e-.004,b+3.204,-90,y=1.283)
    r.post("clean",e-.006,f-1.186,-90,y=1.706,cards=[["WASH","RINSE","5 PM"]])
    for j,x in enumerate(((l+3.339,) if narrow else (l+2.992,e-2.861))):
        dry=table(r,f"sorting_{j}",x,b+3.097,-90 if j else 90,2.624)
        put(dry,"market/orchard",-.687,.891,.02,6)
        put(dry,"market/basket" if j else "lunch_room/dish_drain",.347,.891,.079,0)
    if not narrow and f-b>6.46:
        dray(r,"clean_cart",max(e-2.819,l+6.682),f-1.021,0)
    r.add("clock","lunch_room/wall_clock",l+.003,f-1.819,90,y=2.002)


def dispatch(r):
    l,b,e,f=r.rect
    till=r.add("till","market/till",l+2.81,f-4.30,180,kind="checkout",solid=("wood",1.051,.985,4.368))
    till["operator"]=parts._point(till,-1.294,1.32)
    put(till,"valley_props/chipped_ceramic_mug",-.29,.985,.826,22)
    for i in (0,2,3):
        put(till,"market/sku_09",.31,1.0215,-.218+i*.107,75)
    ledger=r.add("ledger","kit/office_desk",e-.586,b+1.447,-90,solid=("metal",2,.7875,.9472))
    put(ledger,"valley_props/torn_shipping_envelope",-.193,.79,.17,24)
    put(ledger,"homestead/loose_pages",.546,.788,-.162,-12)
    put(ledger,"merchants/paper_bag",.818,.7875,.176,-23)
    r.add("admin","parlor/mid_century_lounge_chair",e-1.658,b+1.097,71,
          solid=("wood",.862,1.045,.896))
    r.add("delay","valley_props/bench",l+.457,b+2.615,90,
          solid=("wood",1.80,.87,.568,-.019))
    r.add("records","valley_props/steel_locker",e-.423,f-1.134,-90,
          solid=("metal",.90,1.95,.58,.041))
    r.add("staff","valley_props/steel_locker_damaged",e-.423,f-2.147,-90,
          solid=("metal",.90,1.95,.58,.041))
    r.add("queue","valley_props/bench",l+2.06,f-.432,180,
          solid=("wood",1.80,.87,.568,-.019))
    r.post("dispatch_board",l+2.868,b+.009,y=1.752,label="DAILY    /    LETTINGS",
           cards=[["1","ORCHARD","PAID"],["2","ROAST","DUE"],["3","BREAD","DUE"],["4","CANNING","PAID"]])
    r.add("dispatch_clock","lunch_room/wall_clock",l+4.35,b+.009,y=2.223)
    r.add("licences","homestead/pegboard",e-2.14,f-.003,180,y=1.854)


def cold(r):
    l,b,e,f=r.rect
    doors=4 if f-b>=11.70 else 3
    pitch=(f-b-.432)/doors
    for i in range(doors):
        r.add(f"cold_{i}","joinery/cold_case",e-.678,b+.216+pitch*(i+.5),-90,
              solid=("metal",2.741,1.984,1.132))
    for j in range(3 if f-b>=11.8 else 2):
        rack=r.add(f"chill_{j}","valley_props/shelf_metal",l+.442,b+1.529+2.38*j,90,
                   solid=("metal",1.964,2,.627))
        put(rack,"market/case_pack",-.152,1.9435,-.023,7)
    dray(r,"loading",l+3.09,b+5.43,90,"lugs")
    dray(r,"empty",l+2.793,b+1.623,97)
    r.add("cold_stack","valley_props/pallet_stack",l+4.779,b+1.074,
          solid=("wood",1.21,.70,1.012))
    r.post("temperatures",l+.006,f-1.228,90,y=1.845,label="STORAGE    /    LOG",
           cards=[["A","TEMP","07 AM"],["B","TEMP","09 AM"],["C","TEMP","01 PM"],["D","TEMP","03 PM"]])
    table1=table(r,"wrapping",l+3.847,f-.54,180)
    put(table1,"market/orchard",-.471,.891,-.014)
    put(table1,"homestead/loose_pages",.569,.891,.018,9)


RECIPES = dict(market=market, stock=stock, cart=cart, wash=wash, dispatch=dispatch, cold=cold)


def _goods(f,bounds):
    asset=f["asset"]
    if asset not in BUILT:
        if asset=="lunch_room/two_top":
            from .lunch_furnish import check_top
            check_top(f,bounds)
        else:
            stock_check(f,bounds)
        return
    width,h,d=f["size"]
    if (h,d)!=BUILT[asset] or f["center"]!=[0,h*.5,0]:
        raise ValueError("invalid stall support")
    if asset in ("joinery/rinse","joinery/cold_case"):
        if f["stock"]:
            raise ValueError("items cannot stand on a sink or refrigerator")
        return
    # Keep the scale, urn or packing rig clear on the left. The cart handle
    # leaves 1.32 m of free deck and attaches above the left casters.
    tray=(-width/2+.02,-d/2+.02,width/2-.02,d/2-.02)
    if asset=="joinery/vendor":
        tray=(-.152,-.39,width/2-.17,.39)
    elif asset=="joinery/dray":
        tray=(-.68,-.385,.743,.385)
        h=.284
    rects=[]
    for item,x,y,z,a in f["stock"]:
        if item not in bounds or not all(map(isfinite,(x,y,z,a))):
            raise ValueError("unresolved vendor goods")
        lo,hi=bounds[item]
        if abs(y+lo[1]-h)>.0015:
            raise ValueError("detached package "+f["id"])
        pose=dict(yaw=a,at=[x,y,z])
        u,v=zip(*(parts._point(pose,j[0],k[2]) for j in (lo,hi) for k in (lo,hi)))
        rect=min(u),min(v),max(u),max(v)
        if not inside(rect,tray) or any(parts._intersects(rect,t) for t in rects):
            raise ValueError("intruding stock "+f["id"]+" "+item)
        rects.append(rect)


def exchange(r):
    hall=next(q for q in r.plan["rooms"] if q["id"]=="market")
    l,b,e,f=hall["rect"]
    for pose in stand_poses(r.plan,hall):
        fit_stand(r,*pose)
    r.add("cold_0","joinery/cold_case",e-1.026,f-4.907,-90,solid=("metal",2.741,1.984,1.132))
    if r.plan["market"]["bays"]==1:
        # The serving counters are transverse. A clear western lane links the
        # entrance to the receiving doors past the end of the bread stand.
        dray(r,"coffee_truck",e-1.656,b+3.122,0,"coffee")
        r.add("wait","valley_props/bench",l+.962,f-5.182,90,
              solid=("wood",1.80,.87,.568,-.019))
    else:
        r.add("cold_1","joinery/cold_case",e-1.026,b+4.219,-90,
              solid=("metal",2.741,1.984,1.132))
        # A return counter replaces the long hall's café tables.
        table1=table(r,"collection",l+1.262,f-4.355,90,2.637)
        put(table1,"market/orchard",-.678,.891,.007)
        put(table1,"merchants/paper_bag",.622,.891,.089,-26)
        put(table1,"homestead/loose_pages",.044,.891,.096,17)
        dray(r,"return_cart",l+1.415,b+3.875,90,"lugs")
        if f-b>13.18:
            r.add("wait","valley_props/bench",l+1.461,(f+b)/2,90,
                  solid=("wood",1.80,.87,.568,-.019))


# Keep a clear freight centre. Smaller shops re-pack returned goods on the
# receiving side. The produce hall stages an extra dray for the orchard runs.
def receiving(r,trade):
    l,b,e,f=r.rect
    rack=r.add("cartons","valley_props/shelf_metal",l+.444,b+1.626,90,
               solid=("metal",1.964,2,.627))
    put(rack,"market/case_pack",.317,1.9435,.025,-9)
    if trade in ("cooperative","pantry"):
        bench=table(r,"packing",l+.558,f-1.837,90,2.311)
        put(bench,"market/case_pack",.754,.891,.027,-6)
        put(bench,"homestead/loose_pages",-.781,.891,.062,17)
        if trade=="cooperative":
            put(bench,"homestead/stockpot",-.031,.891,-.026,12)
        else:
            put(bench,"merchants/paper_bag",-.137,.891,.138,18)
        dray(r,"backload",e-.746,b+1.944,90,"coffee")
        r.add("lockups","valley_props/steel_locker",e-.442,f-1.025,-90,
              solid=("metal",.90,1.95,.58,.041))
    else:
        rack=r.add("reserve","valley_props/shelf_metal",l+.444,b+4.156,90,
                   solid=("metal",1.964,2,.627))
        put(rack,"market/case_pack",-.474,1.9435,.025,4)
        dray(r,"backload",e-.746,b+1.944,90,"lugs" if trade=="garden" else "coffee")
        dray(r,"approach",e-.746,f-1.951,90,"coffee" if trade=="garden" else "")
    label,cards=LOADS[trade]
    r.post("porters",e-.006,b+3.831,-90,y=1.662,label=label,cards=cards)


LOADS={
    "garden":("ORCHARD   RUNS",[["34","PIPPIN","EAST"],["17","PEARS","WEST"],["06","MINT","IN"],["15","EMPTY","PM"]]),
    "cooperative":("RETURN   CRATES",[["P2","WARE","12 PC"],["P3","BOWL","6 PC"],["F1","RACK","2 PC"],["F2","BAGS","4 PC"]]),
    "stores":("STORE   ROOM",[["A1","SALT","IN"],["B1","ROPE","IN"],["B2","SACK","OUT"],["C1","BRUSH","DUE"]]),
    "pantry":("NIGHT   RUNS",[["42","FLOUR","8 PM"],["34","SUGAR","9 PM"],["58","BREAD","9 PM"],["04","EMPTY","LATE"]]),
}
TICKETS={
    "garden":("DAILY   BIDS",[["12","SEED","5 LB"],["22","PLUM","18 LB"],["31","APPLE","28 LB"],["08","CIDER","1 GAL"]]),
    "cooperative":("POTTERY   ORDERS",[["17","BOWLS","SET"],["21","CROCK","4 PC"],["36","JUG","1 PC"],["48","PLATE","6 PC"]]),
    "stores":("BONDED   STOCK",[["07","BROOM","5 PC"],["19","SALT","25 LB"],["62","SEED","1 LB"],["70","SPICE","6 OZ"]]),
    "pantry":("RATIONS   DUE",[["A4","MEAL","12 LB"],["B7","FRUIT","5 PT"],["B8","BREAD","2 LB"],["C3","OATS","6 LB"]]),
}


def exchange_cart(r):
    if r.plan.get("trade") in LOADS:
        return receiving(r,r.plan["trade"])
    l,b,e,f=r.rect
    for i in range(2):
        rack=r.add("cartons" if not i else "reserve","valley_props/shelf_metal",
                   l+.444,b+1.626+2.53*i,90,solid=("metal",1.964,2,.627))
        put(rack,"market/case_pack",.317,1.9435,.025,-9)
    dray(r,"backload",e-.746,b+1.944,90,"lugs")
    dray(r,"approach",e-.746,f-1.951,90,"coffee")
    r.post("porters",e-.006,f-2.375,-90,y=1.673,label="CART  RETURNS",
           cards=[["01","DUE","AM"],["02","DUE","NOON"],["03","LATE","PM"],["04","YARD","IN"]])


def exchange_wash(r):
    l,b,e,f=r.rect
    pantry=r.add("pantry","valley_props/kitchen_counter",l+.425,b+1.798,90,
                 solid=("wood",2.43,.903,.696,.022))
    put(pantry,"valley_props/coffee_maker",-.968,.903,-.055,6)
    put(pantry,"valley_props/wash_bottle",.327,.903,-.102,-13)
    r.add("rinse","joinery/rinse",e-.462,b+2.017,-90,solid=("metal",2.702,1.012,.817))
    r.add("towels","valley_props/paper_towel_dispenser",e-.004,b+3.737,-90,y=1.283)
    trade=r.plan.get("trade")
    if trade in ("cooperative","stores"):
        # Return glazed ware and utensils to the hot bench after final rinse.
        left=table(r,"sorting",l+.529,f-1.867,90)
        put(left,"homestead/pots",.616,.891,.023)
        put(left,"lunch_room/dish_drain",-.561,.891,-.077,4)
        dry=table(r,"dry",e-.537,f-1.598,-90,1.856)
        put(dry,"homestead/stockpot",-.378,.891,.024,14)
        for i in range(3):
            put(dry,"main_street/coffee",.385,.891,.233-i*.219,i*21)
        r.post("clean",e-.007,f-1.421,-90,y=1.554,cards=[["RINSE","FINAL","3 PM"]])
        return
    r.add("cooler","valley_props/fridge",e-.551,f-1.663,-90,
          solid=("metal",.752,1.8,.78,.034))
    dry=table(r,"sorting",l+.529,f-1.867,90)
    put(dry,"market/basket",.597,.891,.046,-12)
    put(dry,"lunch_room/dish_drain",-.466,.891,-.069,4)
    r.post("clean",l+.007,f-1.879,90,y=1.482,cards=[["WASH","SOAP","8 AM"]])


def exchange_desk(r):
    l,b,e,f=r.rect
    till=r.add("till","market/till",l+1.477,b+2.746,180,kind="checkout",solid=("wood",1.051,.985,4.368))
    till["operator"]=parts._point(till,-1.294,1.32)
    put(till,"main_street/coffee",-.276,.985,.844,22)
    put(till,"market/sku_15",.31,1.0215,-.12,12)
    trade=r.plan.get("trade")
    if trade in ("cooperative","stores") and e>=7.274:
        ledger=r.add("ledger","kit/office_desk",e-1.155,f-.623,180,solid=("metal",2,.7875,.9472))
        put(ledger,"valley_props/torn_shipping_envelope",.643,.79,.131,-24)
        put(ledger,"main_street/coffee",.774,.788,-.221,19)
        r.add("admin","lunch_room/cafe_chair",e-.818,f-1.738,-173,
              solid=("metal",.442,.837,.495,-.038))
        r.post("due",e-1.062,f-.006,180,y=1.661,cards=[["MARK","TRADE IN","SAT"]])
    else:
        ledger=r.add("ledger","kit/office_desk",e-.586,f-1.699,-90,solid=("metal",2,.7875,.9472))
        put(ledger,"valley_props/portable_radio",.737,.788,-.127,9)
        put(ledger,"homestead/loose_pages",-.121,.788,.025,7)
        # Leave a full capsule and turn between the work stool and the
        # register on short spans. Park it beside the desk on the rear wall.
        seat=(e-.477,f-3.253,-91) if e-l<4.8 else (e-1.665,f-2.082,112)
        r.add("admin","lunch_room/cafe_chair",*seat,
              solid=("metal",.442,.837,.495,-.038))
    r.add("records","valley_props/steel_locker",e-.421,b+1.575,-90,
          solid=("metal",.90,1.95,.58,.041))
    if e-l>6.44 and trade in ("garden","pantry"):
        r.add("staff","valley_props/steel_locker",e-.421,b+2.577,-90,
              solid=("metal",.90,1.95,.58,.041))
        r.post("due",e-.005,f-1.179,-90,y=1.514,cards=[["FEES","PORTERS","5 CT"]])
    label,cards=TICKETS.get(trade,("WEIGH  SLIPS",
        [["01","GRAIN","67 LB"],["02","BREAD","18 LB"],["03","APPLES","28 LB"],["04","SALT","4 LB"]]))
    r.post("slips",l+.006,b+1.691,90,y=1.697,label=label,cards=cards)
    r.add("dispatch_clock","lunch_room/wall_clock",l+.004,f-2.631,90,y=2.113)


EXCHANGE = dict(market=exchange, cart=exchange_cart, wash=exchange_wash, dispatch=exchange_desk)


def recipes(p):
    return EXCHANGE if p["market"].get("layout")=="exchange" else RECIPES


def _clear(p,name):
    return ((6.25 if name=="market" else 3.86)
            if recipes(p) is EXCHANGE else HEIGHT[name])


def _program(p):
    accessible=[q for q in p["rooms"] if q["reachable"]]
    rooms={q["id"]:q for q in accessible}
    if (p["archetype"]!="market_hall/1" or not p["review_only"] or p["access"]!="partial"
        or len(rooms)!=len(accessible) or rooms.keys()!=recipes(p).keys()
        or any(q["floor"]!="street" or q["clear"]!=_clear(p,k)
               or q["use"]!=USES[k] for k,q in rooms.items())):
        raise ValueError("unsupported Millrace program")
    return rooms


def validate(p):
    rooms=_program(p)
    fixtures={f["id"]:f for f in p["fixtures"]}
    if len(fixtures)!=len(p["fixtures"]) or {f["room"] for f in fixtures.values()}!=rooms.keys():
        raise ValueError("missing room or duplicated market fitting")
    expected=[socket(f) for f in fixtures.values() if f["id"] in ("ledger","pantry","cartons")]
    if len(expected)!=3 or p["searches"]!=expected or p["loot_table"]!="food_supply":
        raise ValueError("unmatched market compartment")
    bounds=parts._sources()
    solids={}
    for key,f in fixtures.items():
        rect=rooms[f["room"]]["rect"]
        x,y,z=f["at"]
        if (not all(map(isfinite,[x,y,z,f["yaw"]])) or not
               (rect[0]<=x<=rect[2] and rect[1]<=z<=rect[3] and 0<=y<_clear(p,f["room"]))):
            raise ValueError("outside room "+key)
        if "ceiling" in f:
            if f["ceiling"]!= (2.765 if f["room"]=="market" else _clear(p,f["room"])):
                raise ValueError("detached light fitting")
        elif f["asset"] in BUILT and "size" not in f:
            raise ValueError("missing joinery collision")
        _goods(f,bounds)
        if "size" in f:
            ext=solids[key]=parts._bounds(f)
            if not inside(ext,rect):
                raise ValueError("outside room "+key)
    for a,b in combinations(solids,2):
        if parts._intersects(solids[a],solids[b]):
            raise ValueError(f"{a} blocks {b}")
    l,b,e,f=rooms["market"]["rect"]
    if recipes(p) is EXCHANGE:
        cl,cb,cr,cf=rooms["cart"]["rect"]
        center=(cl+cr)*.5
        walks={"front":[l,f-2.5,e,f],"rear":[l,b,e,b+1.8],
               "central":[-1.83,b,1.83,f],"unloading":[center-1.49,cb,center+1.49,cf],
               "west pier":[l,b,l+.21,f],"east pier":[e-.21,b,e,f]}
        if p["market"]["bays"]==1:
            walks["cross"]=[l+1.331,f-5.915,e-1.849,f-4.517]
        else:
            walks["porters"]=[l+2.17,b,l+4.14,f]
    else:
        axis,width,stations=line(p,rooms["market"])
        walks={"front":[l,f-3,e,f],"rear":[l,b,e,b+2],
               "cart spine":[axis-1.84,rooms["cart"]["rect"][1],axis+1.84,f]}
        for s in (-1,1):
            u=axis+s*7.
            walks[f"inner_{s}"]=[u-1.17,b,u+1.17,f]
            u=axis+s*3.598
            walks[f"clerk_{s}"]=[u-.605,b,u+.605,f]
        for i,z in enumerate(stations[1:]):
            center=(stations[i]+z)/2
            walks[f"break_{i}"]=[l,center-.61,e,center+.61]
    poses=list(stand_poses(p,rooms["market"]))
    for key,x,z,yaw,width in poses:
        stand,light=fixtures.get(key),fixtures.get(key+"_light")
        if (not stand or not light or stand["asset"]!="joinery/vendor"
            or stand.get("trade")!=key or stand["size"][0]!=width
            or stand["at"]!=[x,0,z] or stand["yaw"]!=yaw
            or light["asset"]!="main_street/pendant" or light["at"]!=[x,2.309,z]):
            raise ValueError("unmatched sales stand "+key)
    if len(poses)!=sum(q["asset"]=="joinery/vendor" for q in fixtures.values()):
        raise ValueError("extra market stand")
    till=fixtures.get("till")
    if (not till or till["asset"]!="market/till" or till.get("operator")!=parts._point(till,-1.294,1.32)):
        raise ValueError("dispatch operator position")
    for q in [*expected,dict(id="operator",room="dispatch",stand=till["operator"])]:
        x,z=q["stand"]
        square=walks[q["id"]]=[x-.38,z-.38,x+.38,z+.38]
        if not inside(square,rooms[q["room"]]["rect"]):
            raise ValueError("unreachable stand")
    for o in p["openings"]:
        if o["floor"]!="street" or o["kind"] not in ("door","passage") or o["state"]=="sealed":
            continue
        x,_,z=o["at"]
        w=o["width"]*.5+.05
        dx,dz=(.904,w) if o["wall"] in ("east","west") else (w,.904)
        walks["approach_"+o["id"]]=[x-dx,z-dz,x+dx,z+dz]
    for key,path in walks.items():
        for name,box in solids.items():
            if parts._intersects(path,box):
                raise ValueError(f"{name} obstructs {key}")


def fit(p):
    rooms=_program(p)
    trial=dict(p,fixtures=[],searches=[],notices=[],loot_table="food_supply")
    for name,recipe in recipes(p).items():
        room=LevelRoom(trial,rooms[name])
        room.ceiling=rooms[name]["clear"]
        recipe(room)
        if name!="market":
            l,b,e,f=room.rect
            count=3 if name=="cold" else 2
            for j in range(count):
                for i in range(2):
                    room.light(l+(e-l)*(.263+.474*i),b+(f-b)*(j+.5)/count,
                               yaw=90 if name=="cold" else 0,shadow=not (i or j))
    validate(trial)
    p.update({k:trial[k] for k in ("fixtures","searches","notices","loot_table")})
