"""Moss. Transverse grocery aisles and a staffed weighing counter by the back passage."""
from itertools import combinations
from .city_furnish import Room, groceries, inside, parts, put, socket, stock_check
from .plan import require

USES={"sales":"market","blend":"kitchen","receiving":"stockroom","office":"office"}


def sales(r):
    # Face the goods toward the entrance and cross aisle. The shop's original
    # window platforms remain free along the left for the entire display run.
    add=r.add
    for j,z in enumerate((-3.86,-7.237)):
        for i,x in enumerate((-2.161,-1.001,.159,1.319)):
            for k,yaw in enumerate((0,180)):
                bay=add(f"run_{j}_{i}_{k}","market/low_bay",x,z+.003*(1-2*k),yaw,
                        solid=("metal",1.158,1.615,.536,.268))
                groceries(bay,j*8+i*2+k,r.rng)
    for i,x in enumerate((-2.30,-3.46)):
        bay=add("end_"+str(i),"market/wall_bay",x,-11.454,
                solid=("metal",1.158,1.975,.536,.268))
        groceries(bay,16+i,r.rng)
    till=add("till","market/till",3.592,-4.563,180,kind="checkout",solid=("wood",1.051,.985,4.368))
    till["operator"]=parts._point(till,-1.294,1.32)
    put(till,"valley_props/chipped_ceramic_mug",-.29,.985,.826,22)
    for i in (0,1,3,5):
        put(till,"market/sku_09",.31,1.0215,-.218+i*.107,75)
    for i in range(3):
        put(till,"market/sku_18",.276,1.1985,-.183+i*.178,90)
    add("bag","market/basket",2.736,-2.936,-31)
    add("spill","valley_props/papers_caught_against_obstacles",3.27,-2.179,-18,y=.0018)
    add("tin","valley_props/crushed_food_tin",-2.994,-4.64,-16,y=.00675)
    add("seeds","valley_props/seed_packet_display",1.842,-1.281,34,
        solid=("metal",.482,1.655,.482))
    add("clock","lunch_room/wall_clock",5.66,-6.69,-90,y=2.13)
    r.post("counter",5.662,-4.92,-90,y=1.778,label="MOSS   /   PICKUP",
           cards=[["7 AM","GREEN","3 LB"],["9 AM","MINT","2 LB"],["9 AM","BLACK","6 LB"],["2 PM","TEA","8 LB"]])
    f=add("orders","valley_props/shopbench",3.777,-10.986,solid=("wood",2.45,.90,.82))
    put(f,"merchants/paper_bag",.162,.9,-.09,12)
    put(f,"merchants/paper_bag",.511,.9,-.05,-11)
    put(f,"lunch_room/counter_stock",.966,.9,.101,3)
    put(f,"valley_props/tackle_box",-.82,.9,-.111)
    add("case","market/orchard",5.206,-9.864,-19,solid=("wood",.674,.316,.484))
    r.post("order_note",4.62,-11.516,y=1.563,cards=[["MOSS","HOLD","ORDER 8"]])
    for z in (-2.1,-5.69,-9.62):
        for x in (-3.891,.156):
            r.light(x,z,shadow=x>0 and z!=-2.1)
    for z in (-2.76,-5.875,-9.676):
        r.light(3.587,z,warm=True,shadow=z==-5.875)


def blend(r):
    add=r.add
    sink=add("pantry","valley_props/kitchen_counter",-1.955,-14.562,90,
             solid=("wood",2.43,.903,.696,.022))
    put(sink,"valley_props/coffee_maker",-.968,.903,-.055,6)
    put(sink,"valley_props/wash_bottle",.099,.903,-.119,-9)
    put(sink,"lunch_room/dish_drain",-.333,.903,.073)
    add("towels","valley_props/paper_towel_dispenser",-2.356,-16.17,90,y=1.372)
    r.post("batch",-2.356,-12.74,90,y=1.57,cards=[["MOSS","BATCH 14","BLACK"]])
    bench=add("batch_table","valley_props/shopbench",2.149,-14.826,90,
              solid=("wood",2.45,.9,.82))
    put(bench,"homestead/pots",-.745,.90,.049)
    put(bench,"lunch_room/napkins",-.22,.90,.119,-9)
    put(bench,"merchants/paper_bag",.813,.90,-.184,13)
    put(bench,"merchants/paper_bag",.811,.90,.119,-21)
    add("milk","valley_props/fridge",5.231,-16.784,-90,solid=("metal",.752,1.8,.78,.034))
    oven=add("range","valley_props/stove",5.274,-15.758,-90,y=-.0185,
             solid=("metal",.761,.9445,.649))
    oven["center"][1]+=.0185
    put(oven,"lunch_room/cook_pot",.163,.963,.072)
    f=add("weigh","valley_props/shopbench",5.193,-13.412,-90,solid=("wood",2.45,.9,.82))
    put(f,"lunch_room/counter_stock",-.639,.9,-.028)
    put(f,"merchants/paper_bag",.777,.9,-.033,15)
    put(f,"valley_props/chipped_ceramic_mug",.245,.9,.127,-9)
    add("rack","main_street/kitchen_rack",5.512,-13.756,-90,y=1.95)
    add("gloves","merchants/staff_plate",2.201,-11.724,180,y=1.71)
    for x in (-.127,3.773):
        for z in (-13.22,-16.491):
            r.light(x,z,shadow=x<0 and z<-15)
    r.light(2.17,-14.83,warm=True)


def receiving(r):
    add=r.add
    for i,x in enumerate((-3.96,-1.631)):
        f=add(("cartons","returns")[i],"valley_props/shelf_metal",x,-23.214,
              solid=("metal",1.964,2,.627))
        put(f,"market/case_pack",.415,1.9435,-.015,4)
        put(f,"market/case_pack",-.351,1.9435,.018,-3)
    counter=add("receipt","valley_props/shopbench",-3.71,-18.556,180,
                solid=("wood",2.45,.9,.82))
    put(counter,"market/case_pack",.708,.9,-.035,-8)
    put(counter,"homestead/loose_pages",-.259,.90,.072,7)
    put(counter,"valley_props/torn_shipping_envelope",-.788,.902,.101,-9)
    r.post("shipping",-4.28,-18.084,180,y=1.529,cards=[["MOSS","BACK DOOR","6 AM"]])
    add("step","valley_props/stepladder",.349,-22.532,-24,
        solid=("metal",.585,1.55,.923,-.026))
    add("lost","valley_props/broken_produce_crate",-.317,-21.633,37)
    add("tub","market/orchard",.406,-20.617,9,solid=("wood",.674,.316,.484))
    add("fruit","market/orchard",.409,-20.617,12,y=.316)
    for x in (-4.02,-1.32):
        r.light(x,-20.881,yaw=90,shadow=x<-2)


def office(r):
    add=r.add
    desk=add("ledger","kit/office_desk",5.118,-21.472,-90,solid=("metal",2,.7875,.9472))
    put(desk,"valley_props/portable_radio",.719,.788,-.249,19)
    put(desk,"homestead/loose_pages",-.12,.7875,.091,-11)
    put(desk,"valley_props/chipped_ceramic_mug",-.635,.7875,.303,13)
    add("chair","parlor/mid_century_lounge_chair",4.04,-21.916,105,
        solid=("wood",.862,1.045,.896))
    for i,z in enumerate((-19.562,-20.594,-21.626)):
        add("coat_"+str(i),"valley_props/steel_locker"+("_damaged" if i==1 else ""),
            1.464,z,90,solid=("metal",.90,1.95,.58,.041))
    add("guest","lunch_room/cafe_chair",2.288,-23.116,27,solid=("wood",.442,.837,.495,-.038))
    add("scene","homestead/landscape",2.95,-23.664,y=1.662)
    r.post("contracts",5.662,-21.47,-90,y=1.812,label="TEA ORDERS",
           cards=[["DAY","FINAL","AM"],["SALE","GREEN","10 LB"],["HOLD","MINT","1 LB"],["HOLD","BLACK","4 LB"]])
    r.light(3.49,-19.46)
    r.light(3.685,-22.448,warm=True,shadow=True)


def check(p):
    rooms={r["id"]:r for r in p["rooms"] if r["reachable"]}
    require({k:v["use"] for k,v in rooms.items()}==USES and p["loot_table"]=="food_supply",
            "Moss needs a single food supply budget in four fitting zones")
    sources=parts._sources()
    fixtures={f["id"]:f for f in p["fixtures"]}
    require(len(fixtures)==len(p["fixtures"]) and {f["room"] for f in fixtures.values()}==rooms.keys(),
            "duplicate fitting or uncovered room")
    expected=[socket(fixtures[k]) for k in ("pantry","cartons","ledger")]
    require(expected==p["searches"],"Moss socket drift")
    till=fixtures["till"]
    require(till["operator"]==parts._point(till,-1.294,1.32),"Moss teller stance")
    require(any(q[:4]==["valley_props/coffee_maker",-.968,.903,-.055]
                for q in fixtures["pantry"]["stock"]),"loose appliance lead")
    require(all(o["at"][2]+o["width"]/2+.062<=-1.55 for o in p["openings"]
                if o["kind"]=="shopfront" and o["wall"]=="west"),"sill across entry")
    bays=[f["asset"] for f in fixtures.values() if f["asset"] in ("market/low_bay","market/wall_bay")]
    require(bays==["market/low_bay"]*16+["market/wall_bay"]*2,"shelf contact atlas ordering")
    solids={}
    for f in fixtures.values():
        stock_check(f,sources)
        x,y,z=f["at"]
        room=rooms[f["room"]]["rect"]
        require(room[0]<=x<=room[2] and room[1]<=z<=room[3],"out of bounds "+f["id"])
        if "size" in f:
            bounds=solids[f["id"]]=parts._bounds(f)
            require(inside(bounds,room),"outside wall "+f["id"])
    for a,b in combinations(solids,2):
        require(not parts._intersects(solids[a],solids[b]),a+" intersects "+b)
    clear={"entry":[-5.53,-2.416,-4.15,-.31],"west":[-4.997,-10.44,-3.586,-2.416],
           "cross":[-4.81,-6.501,2.955,-4.774],"staff":[4.19,-7.302,5.548,-1.554],
           "trade":[-.60,-13.318,1.029,-8.14]}
    for q in [*expected,dict(id="clerk",room="sales",stand=till["operator"])]:
        x,z=q["stand"]
        box=x-.4,z-.4,x+.4,z+.4
        require(inside(box,rooms[q["room"]]["rect"]),"operator leaves room")
        clear[q["id"]]=box
    for o in p["openings"]:
        if o["kind"] in ("passage","door") and o["b"] in rooms:
            x,_,z=o["at"]
            a,b=.5*o["width"]+.074,1.45
            if o["wall"]=="west":
                a,b=b,a
            clear[o["id"]]=[x-a,z-b,x+a,z+b]
    for name,box in clear.items():
        for key,v in solids.items():
            require(not parts._intersects(box,v),key+" blocks "+name)


def fit(p):
    require(p["archetype"]=="corner_store/2","unreviewed program")
    trial=dict(p,fixtures=[],searches=[],notices=[])
    for room in p["rooms"]:
        if room["reachable"]:
            {"sales":sales,"blend":blend,"receiving":receiving,"office":office}[room["id"]](Room(trial,room))
    check(trial)
    p.update(fixtures=trial["fixtures"],searches=trial["searches"],notices=trial["notices"])
