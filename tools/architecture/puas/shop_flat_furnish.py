"""Pharmacy, dispensing counter, stock room and the proprietor's flat.

Support origins are relative to the building. Goods are relative to one
piece of furniture and never count as separate inventory.
"""
from itertools import combinations
from math import isfinite
from .city_furnish import inside, parts, put, stock_check
from .lunch_furnish import LevelRoom


def sales(r):
    for i,(z,dept) in enumerate(((-3.41,0),(-5.822,2))):
        f = r.add(f"bottles_{i}","main_street/dispensary",1.878,z,-90,
                  solid=("wood",2.4,1.65,.926,.015))
        parts._pharmacy_bay(f,dept,r.rng)
        r.add(f"label_{i}",f"merchants/department{dept}",2.351,z,-90,y=2.039)
    r.add("waiting","valley_props/bench",-.404,-5.311,90,solid=("wood",1.80,.87,.57,-.018))
    r.add("picture","homestead/landscape",-.757,-5.398,90,y=1.697)
    r.add("hours","merchants/hours",-.716,-2.834,90,y=1.568)
    r.add("basket","market/basket",1.96,-1.574,-21)
    r.add("reminder","valley_props/papers_caught_against_obstacles",-.405,-6.882,21,y=.002)
    r.light(.169,-2.407,warm=True)
    r.light(.534,-4.719,yaw=90,shadow=True)
    r.light(.287,-6.958,warm=True)


def dispense(r):
    f = r.add("till","main_street/script_counter",-.105,-11.884,kind="checkout",
              solid=("wood",1.152,1.045,4.644))
    f.update(terminal=[-.19,1.41,1.32],operator=[-1.245,-10.564])
    put(f,"main_street/point_of_sale",0,.060,0)
    put(f,"merchants/fill_shelf",-.113,1.045,-1.752,90)
    put(f,"merchants/counter_pickup",.369,1.045,-.348,79)
    put(f,"merchants/drop_tray",-.168,1.045,-.191,90)
    put(f,"main_street/coffee",-.226,1.045,2.057,23)
    for j in range(3):
        put(f,"merchants/paper_bag",-.234+j*.223,1.045,-.776-j*.124,44+11*j)
    rx = r.add("prescriptions","merchants/pill_drawers",-2.084,-12.528,90,
               solid=("wood",2.644,2.094,.51,.011))
    r.plan["searches"].append(parts._search(rx))
    for i in range(3):
        y = 1.189+i*.301
        for j in range(2+(i==1)):
            put(rx,"merchants/supply_carton",-1.082+j*.32,y,.048,2*i)
        for j in range(7):
            if (j+i)%4:
                sku = ("sundry3","paper_bag","sundry8")[i]
                put(rx,"merchants/"+sku,-.068+j*.196,y,r.rng.uniform(.035,.134),r.rng.uniform(-6,6))
    work = r.add("weigh","merchants/work_station",-2.338,-9.764,90,
                 solid=("wood",2.672,.896,.406,.219))
    put(work,"merchants/drop_tray",.613,.896,.227)
    put(work,"merchants/supply_carton",1.023,.896,.221)
    put(work,"valley_props/wash_bottle",.16,.896,.153)
    put(work,"valley_props/discarded_disposable_glove",-.281,.898,.231,-17)
    put(work,"valley_props/torn_shipping_envelope",-.899,.898,.209,7)
    r.add("clock","lunch_room/wall_clock",-2.392,-9.751,90,y=1.954)
    r.add("staff","merchants/staff_plate",.174,r.rect[1]+.002,y=1.51)
    r.add("ferns","homestead/fern",2.389,-10.658,-90,y=1.747)
    r.add("sorrel","homestead/sorrel",2.389,-11.102,-90,y=1.747)
    r.add("mobility","valley_props/wheelchair",1.928,-13.47,-90,
          solid=("metal",.598,1.017,.816,-.013))
    for z in (-10.086,-13.417):
        r.light(-1.005,z,yaw=90,shadow=z==-10.086)
        r.light(1.293,z,warm=True)
    r.light(.201,-14.994,warm=True)


def reserve(r):
    left,back,right,front = r.rect
    cabinet = r.add("supplies","valley_props/medical_cabinet",right-.322,front-1.658,-90,
                    solid=("metal",.9,1.95,.582,.041))
    r.plan["searches"].append(parts._search(cabinet))
    r.add("chiller","valley_props/fridge",right-.422,front-2.648,-90,
          solid=("metal",.752,1.8,.78,.034))
    rack = r.add("overstock","valley_props/shelf_metal",left+.399,front-1.178,90,
                 solid=("metal",1.964,2,.628))
    put(rack,"market/case_pack",.419,1.9435,.031)
    put(rack,"merchants/supply_carton",-.439,1.9435,.084,-4)
    r.add("cart","valley_props/medical_cart",-.964,front-.512,167,
          solid=("metal",.909,1.071,.549,.013))
    r.add("returns","valley_props/pharma_case",-.737,back+.409,14,y=.001,
          solid=("metal",.678,.398,.51,.02))
    sink = r.add("staff_sink","valley_props/kitchen_counter",left+.401,back+1.563,90,
                 solid=("wood",2.43,.903,.696,.022))
    put(sink,"valley_props/wash_bottle",.126,.903,-.117,-6)
    put(sink,"valley_props/coffee_maker",-.968,.903,-.055,7)
    put(sink,"main_street/coffee",-.646,.903,.151,17)
    put(sink,"valley_props/discarded_disposable_glove",-.245,.905,.078,-26)
    r.light(.252,front-1.552)
    r.light(-.368,back+1.613,yaw=90,shadow=True)


def living(r):
    rug = r.add("rug","homestead/braid",.653,-3.855)
    rug["span"] = [1.912,2.679]
    r.add("valley","lunch_room/hills",-.756,-4.294,90,y=1.567)
    r.add("settee","valley_props/sofa",1.837,-3.676,-90,y=.002,
          solid=("wood",2.014,.931,.946,-.013))
    r.add("reading","homestead/reading",.412,-3.838,-90,
          solid=("wood",1.1,.44,.6))
    r.add("magazine","homestead/loose_pages",.403,-3.87,-64,y=.44)
    r.add("floor_lamp","homestead/standard",2.018,-2.287,37,solid=("metal",.368,1.494,.368))
    r.add("landscape","homestead/landscape",2.389,-3.625,-90,y=1.641)
    r.add("easy_chair","parlor/mid_century_lounge_chair",.323,-1.454,144,
          solid=("wood",.828,.982,.828))
    r.add("tallboy","valley_props/dresser",2.044,-7.743,-90,
          solid=("wood",1.2,1.727,.578,.018))
    r.add("clock_home","lunch_room/wall_clock",2.388,-7.751,-90,y=2.146)
    r.add("pegs","homestead/pegboard",.989,-9.814,y=1.813)
    r.add("drop","valley_props/papers_caught_against_obstacles",1.693,-8.708,-17,y=.002)
    r.light(.791,-3.807,warm=True,shadow=True)
    r.light(.539,-7.523,warm=True)


def kitchen(r):
    r.add("fridge","valley_props/fridge",1.962,-10.42,-90,solid=("metal",.752,1.8,.78,.034))
    sink = r.add("dish_sink","valley_props/kitchen_counter",1.996,-12.043,-90,
                 solid=("wood",2.43,.903,.696,.022))
    put(sink,"valley_props/coffee_maker",-.968,.903,-.055,6)
    put(sink,"valley_props/wash_bottle",.117,.903,-.094,18)
    put(sink,"lunch_room/dish_drain",-.361,.903,.105)
    stove = r.add("range","valley_props/stove",1.988,-13.711,-90,y=-.0185,
                  solid=("metal",.761,.9445,.649))
    stove["center"][1]+=.0185
    stove["flue"] = r.ceiling+.0185
    put(stove,"lunch_room/cook_pot",-.162,.963,.112)
    r.add("meal","homestead/breakfast",-.094,-12.163,y=.001,
          solid=("wood",1.619,.991,1.666))
    r.add("breakfast","homestead/place",-.514,-11.966,6,y=.767)
    r.add("cup","main_street/coffee",-.267,-12.149,-74,y=.765)
    r.add("mail","homestead/loose_pages",.223,-12.276,148,y=.765)
    r.add("plates","homestead/plate_shelf",-.122,-14.176,y=1.683)
    r.add("view","homestead/landscape",.181,-9.985,180,y=1.664)
    r.light(-.114,-12.061,warm=True)
    r.light(1.275,-12.122,yaw=90,shadow=True)


def bath(r):
    r.add("bowl","joinery/wc",.192,-16.882,solid=("concrete",.461,.827,.795))
    r.add("basins","joinery/basin",2.1,-15.211,-90,solid=("concrete",1.633,.901,.593))
    r.add("hand_soap","valley_props/wash_bottle",2.186,-15.208,-90,y=.902)
    r.add("shower","joinery/shower",1.743,-16.689,solid=("concrete",1.181,2.109,1.098))
    r.light(.677,-15.743)


def bedroom(r):
    rear = r.rect[1]
    r.add("bed","valley_props/bed_double",-1.254,rear+1.212,
          solid=("wood",1.644,.685,2.06))
    r.add("quilt","homestead/double",-1.254,rear+1.212)
    r.add("nightstand","valley_props/nightstand",.012,rear+.506,solid=("wood",.5,.564,.55,.018))
    r.add("teacup","main_street/coffee",-.067,rear+.573,y=.564)
    r.add("wardrobe","valley_props/wardrobe",.317,-17.821,180,solid=("wood",1.22,2.004,.71,.028))
    desk = r.add("accounts","kit/office_desk",1.837,rear+2.016,-90,solid=("metal",2,.7875,.9472))
    r.plan["searches"].append(parts._search(desk))
    put(desk,"valley_props/portable_radio",.653,.788,-.22,-23)
    put(desk,"valley_props/torn_shipping_envelope",.614,.79,.165,-9)
    put(desk,"main_street/coffee",-.682,.788,.272,-21)
    put(desk,"homestead/loose_pages",-.072,.7875,.126,9)
    r.add("chair","lunch_room/cafe_chair",.756,rear+1.699,77,solid=("wood",.445,.837,.495,-.038))
    r.add("print","homestead/fern",-2.388,rear+1.724,90,y=1.497)
    r.light(-.458,rear+2.642,warm=True,shadow=True)


PROGRAMS = dict(sales=sales,dispense=dispense,reserve=reserve,living=living,kitchen=kitchen,
                bath=bath,bedroom=bedroom,landing=lambda r:r.light(-1.667,-8.979,warm=True),
                passage=lambda r:r.light(-1.635,-15.754,warm=True))


def check(p):
    by_room = {r["id"]:r for r in p["rooms"] if r["reachable"]}
    levels = {f["id"]:f for f in p["floors"]}
    if by_room.keys()!=PROGRAMS.keys()|{"hall"}:
        raise ValueError("unexpected accessible room")
    stock = parts._sources()
    fixtures = {f["id"]:f for f in p["fixtures"]}
    if len(fixtures)!=len(p["fixtures"]):
        raise ValueError("duplicate fixture")
    searches = [parts._search(f) for f in p["fixtures"] if f["asset"] in parts.HANDLES]
    if len(searches)!=3 or p["searches"]!=searches or p["loot_table"]!="pharmacy_shelf":
        raise ValueError("invalid pharmacy handles")
    solids = {}
    for key,f in fixtures.items():
        if f["asset"] not in ("joinery/wc","joinery/basin","joinery/shower"):
            stock_check(f,stock)
        elif f["stock"] or f["room"]!="bath":
            raise ValueError("misplaced washroom fitting")
        room = by_room[f["room"]]
        base = levels[room["floor"]]
        x,y,z = f["at"]
        l,b,u,v = room["rect"]
        if not (l<=x<=u and b<=z<=v and base["y"]-.02<=y<base["y"]+base["clear"] and isfinite(f["yaw"])):
            raise ValueError("detached fitting "+key)
        if "ceiling" in f and abs(f["ceiling"]-base["y"]-base["clear"])>.001:
            raise ValueError("detached lighting rod")
        if f["asset"]=="valley_props/stove" and abs(f["flue"]+y-base["y"]-base["clear"])>.001:
            raise ValueError("disconnected stove extraction")
        if f["asset"]=="valley_props/kitchen_counter" and not any(
                item[:4]==["valley_props/coffee_maker",-.968,.903,-.055] for item in f["stock"]):
            raise ValueError("counter outlet without appliance")
        if key=="till" and (f.get("terminal")!=[-.19,1.41,1.32] or
                            ["main_street/point_of_sale",0,.06,0,0] not in f["stock"]):
            raise ValueError("missing register")
        if "size" in f:
            rect = parts._bounds(f)
            if not inside(rect,room["rect"]):
                raise ValueError("room overhang "+key)
            solids[key]=(room["floor"],rect)
    for a,b in combinations(solids,2):
        floor,left = solids[a]
        other,right = solids[b]
        if floor==other and parts._intersects(left,right):
            raise ValueError(a+" collides with "+b)
    keep = [("clerk","street",[-1.602,-13.956,-.751,-8.492]),
            ("customer","street",[.64,-16.696,1.477,-8.561]),
            ("shop aisle","street",[-.027,-7.995,.853,-2.27]),
            ("stair approach","street",[-2.247,-1.781,.578,-.642]),
            ("upper passage","flat",[-2.157,-18.424,-1.122,-8.112])]
    for o in p["openings"]:
        if o["kind"] in ("door","passage") and o["state"]!="sealed":
            x,_,z = o["at"]
            w = o["width"]/2+.041
            reach = o["width"]+.089 if o["state"]=="operable" else .735
            sx,sz = (reach,w) if o["wall"] in ("east","west") else (w,reach)
            keep.append((o["id"],o["floor"],[x-sx,z-sz,x+sx,z+sz]))
    for name,floor,area in keep:
        for key,(level,rect) in solids.items():
            if level==floor and parts._intersects(rect,area):
                raise ValueError(key+" blocks "+name)
    for row in searches+[dict(id="till",room="dispense",stand=fixtures["till"]["operator"])]:
        x,z = row["stand"]
        room = by_room[row["room"]]
        area = [x-.378,z-.378,x+.378,z+.378]
        if not inside(area,room["rect"]) or any(floor==room["floor"] and parts._intersects(area,bounds)
                                                for floor,bounds in solids.values()):
            raise ValueError("unusable position "+row["id"])
    for key in ("breakfast","cup","mail"):
        f,table = fixtures[key],fixtures["meal"]
        x,y,z = table["at"]
        lo,hi = stock[f["asset"]]
        if abs(f["at"][1]+lo[1]-y-.764)>.0015 or not all(
                x-.78 < u < x+.78 and z-.401 < v < z+.401
                for a in (lo,hi) for b in (lo,hi) for u,v in [parts._point(f,a[0],b[2])]):
            raise ValueError("breakfast setting off the table")
    for key,base in (("quilt","bed"),("magazine","reading"),("teacup","nightstand")):
        prop,support = fixtures[key],fixtures[base]
        x,y,z = prop["at"]
        if key=="quilt":
            if prop["at"]!=support["at"] or prop["yaw"]!=support["yaw"]:
                raise ValueError("quilt placement")
        elif abs(y-support["at"][1]-support["size"][1])>.001 or not inside(
                [x-.12,z-.12,x+.12,z+.12],parts._bounds(support)):
            raise ValueError("lost support "+key)


def fit(p):
    if p["archetype"]!="shop_flat/1" or p["fixtures"] or p["searches"]:
        raise ValueError("wrong family or already fitted")
    p["loot_table"]="pharmacy_shelf"
    for room in p["rooms"]:
        if room["id"] in PROGRAMS:
            PROGRAMS[room["id"]](LevelRoom(p,room))
    check(p)
