"""Street stock, work surfaces and a fully fitted proprietor's floor."""
from itertools import combinations
from .city_furnish import parts, put, inside, stock_check, socket
from .lunch_sites import Grid
from .lunch_sites_furnish import FittedRoom, gridlights
from .plan import require
from . import city_wallfit, sight_clearance


def desk(r,key,x,z,a=0):
    f=r.add(key,"kit/office_desk",x,z,a,solid=("metal",2,.7875,.9472))
    put(f,"valley_props/portable_radio",.659,.788,-.221,16)
    put(f,"homestead/loose_pages",-.129,.7875,.114,-12)
    put(f,"main_street/coffee",-.682,.788,.272,-17)
    put(f,"valley_props/torn_shipping_envelope",.568,.79,.172,-9)
    r.add(key+"_chair","lunch_room/cafe_chair",*parts._point(f,-.443,.834),a+169,
          solid=("metal",.442,.837,.495,-.038))
    return f


def cartons(r,key,x,z,yaw):
    f=r.add(key,"valley_props/shelf_metal",x,z,yaw,solid=("metal",1.964,2,.627))
    put(f,"market/case_pack",.363,1.9435,.02,7)
    put(f,"market/case_pack",-.386,1.9435,-.016,-5)


def sales(r,g,chemist):
    width=g.s["shop"]
    face=90*g.S
    # Keep the stair approach clear for both the clerk and residents.
    if chemist:
        for i,z in enumerate((-3.516,-6.075)):
            f=r.add("bay_"+str(i),"main_street/dispensary",g.x(.531),z,face,
                    solid=("wood",2.4,1.65,.926,.015))
            parts._pharmacy_bay(f,i*2,r.rng)
            r.add("label_"+str(i),"merchants/department"+str(i*2),g.x(.042),z,face,y=2.034)
        r.add("basket","market/basket",g.x(.612),-1.629,-21)
        if width<=5.754:r.add("hours","merchants/hours",g.x(width-.044),-2.912,-face,y=1.571)
    else:
        for i,z in enumerate((-3.587,-6.398)):
            f=r.add("paper_"+str(i),"merchants/work_station",g.x(.047),z,face,
                    solid=("wood",2.672,.896,.406,.219))
            put(f,"merchants/supply_carton",-.954,.896,.192)
            put(f,"valley_props/torn_shipping_envelope",.937,.898,.222,4)
    r.add("bench","valley_props/bench",g.x(width-.365),-5.788,-face,solid=("wood",1.8,.87,.57,-.018))
    r.add("art","lunch_room/hills",g.x(width-.007),-6.253,-face,y=1.682)
    if width>5.754:
        r.add("guest","parlor/mid_century_lounge_chair",g.x(width-1.368),-6.347,27,
              solid=("wood",.862,1.045,.896))
        r.add("inbox","main_street/cupboard",g.x(width-.321),-3.504,-face,solid=("wood",2.645,2.094,.51,.011))
    r.light(g.x(width*.5),-1.494,warm=True)
    gridlights(r)


def orders(r,g,chemist):
    end=g.s["split"]
    w=g.s["counter"]
    z=(end-8.461)*.5+.221
    yaw=0 if g.S==1 else 180
    till=r.add("till","main_street/script_counter",g.x(2.329),z,yaw,kind="checkout",solid=("wood",1.152,1.045,4.644))
    till.update(terminal=[-.19,1.41,1.32],operator=parts._point(till,-1.133,1.32))
    put(till,"main_street/point_of_sale",0,.06,0)
    put(till,"main_street/coffee",-.226,1.045,2.057,23)
    if chemist:
        put(till,"merchants/fill_shelf",-.113,1.045,-1.752,90)
        put(till,"merchants/counter_pickup",.369,1.045,-.348,79)
        put(till,"merchants/drop_tray",-.168,1.045,-.191,90)
        for j in range(3):
            put(till,"merchants/paper_bag",-.234+j*.223,1.045,-.776-j*.124,44+11*j)
        rx=r.add("prescriptions","merchants/pill_drawers",g.x(.318),z,90*g.S,
                 solid=("wood",2.644,2.094,.51,.011))
        r.plan["searches"].append(parts._search(rx))
        for i in range(3):
            y=1.189+i*.301
            for j in range(2+(i==1)):put(rx,"merchants/supply_carton",-1.082+j*.32,y,.048,2*i)
            for j in range(7):
                if (j+i)%4:
                    put(rx,"merchants/"+("sundry3","paper_bag","sundry8")[i],-.068+j*.196,y,
                        r.rng.uniform(.035,.134),r.rng.uniform(-6,6))
    else:
        put(till,"homestead/loose_pages",.119,1.045,-.314,-14)
        put(till,"valley_props/torn_shipping_envelope",-.194,1.047,-1.017,-8)
        put(till,"merchants/drop_tray",.25,1.045,-1.622,2)
        cartons(r,"invoices",g.x(.4),z,90*g.S)
    r.add("time","lunch_room/wall_clock",g.x(.011),-9.537,90*g.S,y=2.074)
    r.post("orders",g.x(w-.007),z,-90*g.S,y=1.578,label=r.plan["title"].upper(),
           cards=[["MAY","OPEN","8 AM"],["LEE","STOCK","9 AM"],["JON","BILLS","2 PM"],["SUE","LOCK","5 PM"]])
    for offset in (-1.494,1.494):
        r.light(g.x(2.349),z+offset,warm=True,shadow=offset<0)
    gridlights(r)


def reserve(r,g,chemist):
    l,b,u,a=r.rect
    if chemist:
        f=r.add("supplies","valley_props/medical_cabinet",g.x(.345),a-1.244,90*g.S,
                solid=("metal",.9,1.95,.582,.041))
        r.plan["searches"].append(parts._search(f))
        r.add("chiller","valley_props/fridge",g.x(.456),a-2.347,90*g.S,solid=("metal",.752,1.8,.78,.034))
        cartons(r,"overstock",g.x(1.321),b+.398,0)
        r.add("cart","valley_props/medical_cart",g.x(g.width-.461),a-2.44,-90*g.S,
              solid=("metal",.909,1.071,.549,.013))
    else:
        cartons(r,"cartons",g.x(.397),a-1.352,90*g.S)
        if a-b>4.586:cartons(r,"stockpaper",g.x(.397),a-3.527,90*g.S)
        f=r.add("dispatch","valley_props/shopbench",g.x(g.width-.529),a-min(2.735,a-b-1.32),-90*g.S,
              solid=("wood",2.45,.9,.82))
        put(f,"homestead/loose_pages",-.211,.9,.066,6)
        put(f,"merchants/supply_carton",.728,.9,.006)
        put(f,"valley_props/portable_radio",-.893,.9005,.084,-11)
    r.post("inventory",g.x(g.width-.012),a-1.856,-90*g.S,y=1.514,cards=[["DEPOT","STOCK","LOT 16"]])
    gridlights(r)


def living(r,g):
    width=g.s["shop"]
    z=-3.657
    face=g.S*90
    couch=r.add("settee","valley_props/sofa",g.x(.557),z,face,y=.002,solid=("wood",2.014,.931,.946,-.013))
    r.add("reading","homestead/reading",*parts._point(couch,0,1.367),face,solid=("wood",1.1,.44,.6))
    r.add("magazine","homestead/loose_pages",*parts._point(couch,0,1.367),face-26,y=.44)
    r.add("rug","homestead/braid",g.x(1.561),z,y=.006)["span"]=[1.912,2.679]
    r.add("landscape","homestead/landscape",g.x(.007),z,face,y=1.628)
    r.add("lamp","homestead/standard",g.x(.507),z+1.487,34,solid=("metal",.368,1.494,.368))
    r.add("dresser","valley_props/dresser",g.x(.352),-6.845,face,solid=("wood",1.2,1.727,.578,.018))
    r.add("clock","lunch_room/wall_clock",g.x(.009),-6.815,face,y=2.167)
    r.add("hooks","homestead/pegboard",g.x(1.588),-10.281,y=1.956)
    if width>4.018:
        r.add("easy","parlor/mid_century_lounge_chair",g.x(width-1.138),-2.363,
              -121*g.S,solid=("wood",.862,1.045,.896))
        r.add("portrait","homestead/fern",g.x(width-.008),-4.665,-face,y=1.571)
        r.add("runner","valley_props/bench",g.x(width-.375),-5.863,-face,solid=("wood",1.8,.87,.57,-.018))
    r.light(g.x(1.688),z,warm=True,shadow=True)
    r.light(g.x(width*.5),-7.39,warm=True)


def kitchen(r,g):
    a=r.rect[3]
    face=90*g.S
    r.add("fridge","valley_props/fridge",g.x(.454),a-.497,face,solid=("metal",.752,1.8,.78,.034))
    sink=r.add("dish_sink","valley_props/kitchen_counter",g.x(.389),a-2.168,face,
                 solid=("wood",2.43,.903,.696,.022))
    put(sink,"valley_props/coffee_maker",-.968,.903,-.055,6)
    put(sink,"valley_props/wash_bottle",.117,.903,-.094,18)
    put(sink,"lunch_room/dish_drain",-.361,.903,.105)
    stove=r.add("range","valley_props/stove",g.x(.412),a-3.859,face,y=-.0185,
              solid=("metal",.761,.9445,.649))
    stove["center"][1]+=.0185
    stove["flue"]=r.ceiling+.0185
    put(stove,"lunch_room/cook_pot",-.162,.963,.112)
    x=g.x(min(2.537,g.width*.482))
    r.add("meal","homestead/breakfast",x,a-2.102,y=.001,solid=("wood",1.619,.991,1.666))
    r.add("place","homestead/place",x-.416,a-1.905,6,y=.767)
    r.add("cup","main_street/coffee",x-.173,a-2.088,-74,y=.765)
    r.add("mail","homestead/loose_pages",x+.317,a-2.215,148,y=.765)
    r.add("plate","homestead/plate_shelf",x,r.rect[1]+.007,y=1.677)
    r.light(x,a-2.102,warm=True)
    r.light(g.x(1.102),a-2.12,yaw=90,shadow=True)


def bath(r,g):
    l,b,u,a=r.rect
    toilet,wall,shower,angle=(l+.842,u-.305,u-.657,0) if g.S<0 else (u-.842,l+.305,l+.621,90)
    r.add("bowl","joinery/wc",toilet,b+.427,solid=("concrete",.461,.827,.795))
    sx,sz,turn=(wall,a-.921,90*g.S) if a-b>3.04 else (wall+.741*g.S,a-.305,180)
    basins=r.add("basins","joinery/basin",sx,sz,turn,solid=("concrete",1.633,.901,.593))
    r.add("soap","valley_props/wash_bottle",*parts._point(basins,0,-.09),turn,y=.902)
    r.add("shower","joinery/shower",shower,b+(.621 if not angle else .657),angle,solid=("concrete",1.181,2.109,1.098))
    r.light((l+u)*.5,(b+a)*.5)


def bedroom(r,g):
    l,b,u,a=r.rect
    x=g.x(1.201)
    r.add("bed","valley_props/bed_double",x,b+1.181,solid=("wood",1.644,.685,2.06))
    r.add("quilt","homestead/double",x,b+1.181)
    r.add("nightstand","valley_props/nightstand",g.x(2.406),b+.509,solid=("wood",.5,.564,.55,.018))
    r.add("tea","main_street/coffee",g.x(2.386),b+.578,y=.564)
    if a-b>3.313:r.add("wardrobe","valley_props/wardrobe",x,a-.475,180,solid=("wood",1.22,2.004,.71,.028))
    r.add("fern","homestead/fern",g.x(.008),b+1.541,90*g.S,y=1.576)
    gridlights(r)


def fit(p):
    g=Grid(p)
    rows={v["id"]:FittedRoom(p,v) for v in p["rooms"] if v["reachable"]}
    chem=g.s["trade"]=="chemist"
    sales(rows["sales"],g,chem)
    orders(rows["counter"],g,chem)
    reserve(rows["reserve"],g,chem)
    if "work" in rows:
        r=rows["work"]
        l,b,u,a=r.rect
        desk(r,"writer",(l+u)*.5,b+.606)
        r.add("storage","valley_props/steel_locker",g.x(g.width-.35),a-1.051,-90*g.S,
              solid=("metal",.9,1.95,.58,.041))
        gridlights(r)
    if "shipping" in rows:
        r=rows["shipping"]
        cartons(r,"wrap",r.rect[0]+1.364,r.rect[1]+.391,0)
        gridlights(r)
    living(rows["living"],g)
    kitchen(rows["kitchen"],g)
    bath(rows["bath"],g)
    bedroom(rows["bedroom"],g)
    if "study" in rows:
        r=rows["study"]
        desk(r,"ledger",r.rect[0]+1.673,r.rect[1]+.598)
        gridlights(r)
    else:
        r=rows["bedroom"]
        if r.rect[3]-r.rect[1]<3.443 or g.width<5.32:
            desk(rows["living"],"ledger",g.x(.552),-8.892,90*g.S)
        else:
            # Leave a full approach inside the bedroom. On a short
            # return a desk 1.973 m from the rear cuts across the
            # player capsule one step past the jamb.
            offset=min(1.973,r.rect[3]-r.rect[1]-2.307)
            require(offset>=1.11,"short desk return")
            desk(r,"ledger",g.x(g.width-.563),r.rect[1]+offset,-90*g.S)
    rows["hall"].light(g.x(g.width-.745),-1.114,warm=True)
    gridlights(rows["passage"])
    check(p,rows)


def check(p,rows):
    solids=[]
    sockets=[]
    staff=[]
    data=parts._sources()
    for v in p["fixtures"]:
        key=v["id"]
        room=rows[v["room"]]
        l,b,u,a=room.rect
        x,y,z=v["at"]
        require(l<=x<=u and b<=z<=a and -.019<=y-room.datum<room.ceiling,"misplaced "+key)
        if not v["asset"].startswith("joinery/"):stock_check(v,data)
        if "size" in v:
            bounds=parts._bounds(v)
            require(inside(bounds,room.rect),"oversized "+key)
            solids.append((room.datum,bounds,key))
        if key in {"cartons","ledger"}:sockets.append(socket(v))
        if key in {"supplies","prescriptions"}:sockets.append(parts._search(v))
        if key=="till":
            require(v.get("operator")==parts._point(v,-1.133,1.32)
                    and v.get("terminal")==[-.19,1.41,1.32],"moved register screen or operator")
            staff.append(dict(id="till",room=v["room"],stand=v["operator"]))
    require(len(staff)==1,"one shop register required")
    require(p["searches"]==sockets and len(sockets) in {2,3},"wrong compartment set")
    for (y,rect,key),(level,other,name) in combinations(solids,2):
        require(y!=level or not parts._intersects(rect,other),key+" intersects "+name)
    for row in sockets+staff:
        x,z=row["stand"]
        patch=[x-.347,z-.347,x+.347,z+.347]
        r=rows[row["room"]]
        require(inside(patch,r.rect),"compartment out of reach "+row["id"])
        for level,rect,key in solids:
            require(level!=r.datum or not parts._intersects(patch,rect),key+" blocks "+row["id"])
    city_wallfit.check(p)
    sight_clearance.check(p)
