"""Furniture at the Cask tenancies and the map press. Keep all stands in local FF."""
from itertools import combinations
from .city_furnish import parts, put, inside, socket, stock_check
from .lunch_furnish import LevelRoom
from .loft_conversion_furnish import socket as warehouse_socket
from .workshop_furnish import casework
from .plan import require


def reception(r,x,z):
    desk=r.add("depot","joinery/warehouse_desk",x,z,kind="desk",solid=("wood",3.274,1.014,.949))
    desk.update(terminal=[-.543,1.328,.09],operator=parts._point(desk,-.543,1.376))
    r.add("radio","valley_props/portable_radio",x+1.281,z-.25,9,y=1.014)


def drafting(r,key,x,z,yaw):
    f=r.add(key,"joinery/pattern_table",x,z,yaw,solid=("wood",3.459,.975,1.799))
    for s in (-1,1):
        r.add(key+("_l" if s<0 else "_r"),"lunch_room/stool",*parts._point(f,s*.66,1.314+s*.077),
              solid=("metal",.374,.793,.374))


def seats(r,key,x,z,yaw):
    couch=r.add(key,"valley_props/sofa",x,z,yaw,y=.002,solid=("wood",2.014,.931,.946,-.013))
    r.add(key+"_table","homestead/reading",*parts._point(couch,0,1.368),yaw,
          solid=("wood",1.1,.44,.6))
    r.add(key+"_news","homestead/loose_pages",*parts._point(couch,-.153,1.34),yaw+13,y=.44)
    r.add(key+"_tea","main_street/coffee",*parts._point(couch,.34,1.489),yaw+38,y=.44)
    r.add(key+"_lamp","homestead/standard",*parts._point(couch,1.34,.134),
          solid=("metal",.368,1.494,.368))
    r.add(key+"_chair","parlor/mid_century_lounge_chair",*parts._point(couch,1.239,2.23),yaw+209,
          solid=("wood",.862,1.045,.896))


def rack(r,key,x,z,yaw=0):
    r.add(key,"joinery/racking",x,z,yaw,kind="rack_pallet",solid=("metal",2.866,2.087,.953))


def lamps(r,xs,zs,warm=False):
    for i,x in enumerate(xs):
        for j,z in enumerate(zs):
            r.light(x,z,warm=warm,shadow=i==0 and j==len(zs)//2)


def dispatch(r):
    l,b,u,_=r.rect
    case_axis=min(-4.434,u-3.279)
    reception(r,case_axis,b+.695)
    r.add("waiting","valley_props/bench",-6.415,-.783,180,solid=("wood",1.8,.87,.568,-.018))
    r.add("cart","valley_props/crate",u-.824,b+1.127,8,solid=("wood",1.213,1.195,1.042))
    r.add("seating","valley_props/chair",-2.646,b+2.666,141,solid=("wood",.534,.982,.598,-.008))
    r.add("time","lunch_room/wall_clock",u-.014,-5.551,-90,y=2.21)
    r.post("roster",case_axis,b+.009,y=1.98,label="CASK   /   DELIVERIES",
           cards=[["MAIL","KEYS","2 PM"],["RICE","FLAT","04"],["FENN","CRATE","08"],["LEE","SIGNED","11 AM"]])
    casework(r,"lease_box",l+.337,-4.772,90,["KEYS","OUT","MAIL","FORWARD"])
    lamps(r,[-7.76,-3.401],[-1.812,b+2.187],True)


def repair(r):
    l,b,u,a=r.rect
    r.add("tools","valley_props/tool_chest",-7.309,b+.39,solid=("metal",1.133,1.238,.587,.0245))
    r.add("joinery","valley_props/industrial_workbench",-5.784,b+.461,solid=("metal",1.81,1.9,.78))
    r.add("drill","valley_props/lockout_station",-7.312,b+.011,y=1.53)
    rack(r,"rolls",u-.647,-10.55,-90)
    r.add("locker","valley_props/steel_locker",l+.45,b+.749,90,solid=("metal",.9,1.95,.582,.041))
    bench=r.add("paint","valley_props/shopbench",-4.02,a-.512,180,solid=("wood",2.45,.9,.82))
    put(bench,"valley_props/open_paint_tin",-.743,.90,.13)
    put(bench,"valley_props/tackle_box",.403,.90,-.01,-8)
    r.post("work",-4.102,a-.01,180,y=1.517,cards=[["JOINER","REGLAZE","FLAT  06"]])
    r.add("ladder","valley_props/stepladder",-3.845,b+.969,-29,solid=("metal",.585,1.55,.923,-.026))
    lamps(r,[-7.268,-3.387],[-9.327,-11.853])


def common(r):
    l,b,u,_=r.rect
    seats(r,"hearth",u-.681,-4.662,-90)
    r.add("picture","homestead/landscape",u-.015,-4.614,-90,y=1.814)
    r.add("desk_rug","homestead/braid",u-2.202,-4.592,y=.006)["span"]=[3.436,3.72]
    r.add("supper","homestead/breakfast",1.968,-9.032,17,solid=("wood",1.619,.991,1.666))
    r.add("tea_set","main_street/break_room",1.999,-9.066,25,y=.765)
    r.add("place","homestead/place",2.067,-8.684,-19,y=.767)
    casework(r,"games",2.416,b+.332,0,["BOOKS","CARDS","CHESS","PAPERS"])
    r.add("hall_clock","lunch_room/wall_clock",2.419,b+.009,y=2.621)
    r.add("club_seat","valley_props/bench",l+.406,-6.194,90,solid=("wood",1.8,.87,.568,-.018))
    r.post("notices",l+.01,-6.15,90,y=1.753,label="RESIDENTS",
           cards=[["HOIST","REPAIR","7 AM"],["PIPES","WATER","OFF"],["HALL","VOTE","6 PM"],["CHESS","OPEN","8 PM"]])
    r.add("vest","homestead/pegboard",l+.014,-11.326,90,y=1.874)
    lamps(r,[.868,4.371],[-2.255,-6.076,-10.64],True)


def kitchen(r):
    l,b,u,f=r.rect
    sink=r.add("sink","valley_props/kitchen_counter",-5.562,f-.434,180,solid=("wood",2.43,.903,.696,.022))
    put(sink,"valley_props/wash_bottle",.132,.903,-.097)
    put(sink,"lunch_room/dish_drain",-.39,.903,.103)
    put(sink,"valley_props/coffee_maker",-.973,.903,-.108,2)
    stove=r.add("range","valley_props/stove",-7.263,f-.448,180,y=-.0185,solid=("metal",.761,.9445,.649))
    stove["center"][1]+=.0185
    stove["flue"]=r.ceiling+.0185
    put(stove,"lunch_room/cook_pot",-.162,.963,.112)
    r.add("cold","valley_props/fridge",-8.336,f-.52,180,solid=("metal",.752,1.8,.78,.034))
    r.add("breakfast","homestead/breakfast",-5.751,-10.056,-8,solid=("wood",1.619,.991,1.666))
    r.add("setting","homestead/place",-5.406,-10.18,136,y=.767)
    r.add("breakfast_paper","homestead/loose_pages",-6.057,-9.967,18,y=.765)
    r.add("plates","homestead/plate_shelf",-6.195,b+.013,y=1.781)
    r.add("towels","valley_props/paper_towel_dispenser",-3.869,f-.016,180,y=1.398)
    lamps(r,[-7.88,-3.527],[-9.137,-11.917])


def bedroom(r):
    l,b,u,_=r.rect
    r.add("bed","valley_props/bed_double",l+1.304,-3.039,90,solid=("wood",1.644,.685,2.06))
    r.add("cover","homestead/double",l+1.304,-3.039,90)
    r.add("rug","homestead/braid",-6.255,-3.258,y=.006)["span"]=[2.36,3.14]
    r.add("box","valley_props/nightstand",l+.625,-1.717,solid=("wood",.5,.564,.55,.018))
    r.add("water","main_street/coffee",l+.625,-1.694,y=.564)
    r.add("coats","valley_props/wardrobe",u-.494,-2.667,-90,solid=("wood",1.22,2.004,.71,.028))
    r.add("print","homestead/fern",l+.01,-3.185,90,y=1.882)
    r.add("tallboy","valley_props/dresser",-8.414,b+.437,solid=("wood",1.2,1.727,.578,.018))
    desk=r.add("ledger","kit/office_desk",-5.416,b+.56,solid=("metal",2,.7875,.9472))
    put(desk,"homestead/loose_pages",.144,.788,.171,-24)
    put(desk,"valley_props/torn_shipping_envelope",.668,.79,-.126,9)
    r.add("work_seat","valley_props/chair",-5.922,b+1.621,163,solid=("wood",.534,.982,.598,-.008))
    r.post("lists",-5.391,b+.009,y=1.679,cards=[["BENTON","SASH   SIZE","34   IN"]])
    lamps(r,[-7.854,-4.317],[-2.283,-5.897],True)


def parlor(r):
    l,b,u,_=r.rect
    seats(r,"sun",5.58,-3.254,-90)
    r.add("sun_rug","homestead/braid",4.164,-3.287,y=.006)["span"]=[3.184,3.511]
    r.add("scene","lunch_room/hills",u-.012,-3.221,-90,y=1.72)
    r.add("window_chair","parlor/mid_century_lounge_chair",-.564,-1.503,126,solid=("wood",.862,1.045,.896))
    r.add("clock","lunch_room/wall_clock",l+.012,-2.817,90,y=2.109)
    r.add("sideboard","valley_props/dresser",3.659,b+.371,solid=("wood",1.2,1.727,.578,.018))
    r.add("books","homestead/pegboard",2.068,b+.014,y=1.829)
    lamps(r,[.171,4.366],[-2.131,-6.515],True)


def passage(r):
    r.add("foyer_bench","valley_props/bench",.334,-12.522,solid=("wood",1.8,.87,.568,-.018))
    r.add("hats","homestead/pegboard",.44,-12.885,y=2.039)
    r.light(-.037,-10.69,warm=True)


def bath(r):
    # These fittings are baked with their supports in the model. Keep the static
    # furniture IDs out of the other tenants' runtime fixture whitelist.
    r.plan["plumbing"]=[
        parts._place(r.id,"bath_sink","joinery/basin",5.991,-10.071,-90,y=r.datum,
                     solid=("concrete",1.633,.901,.593)),
        parts._place(r.id,"toilet","joinery/wc",3.501,-12.471,y=r.datum,
                     solid=("concrete",.461,.827,.795)),
        parts._place(r.id,"wash","joinery/shower",5.432,-12.244,y=r.datum,
                     solid=("concrete",1.181,2.109,1.098))]
    r.add("soap","valley_props/wash_bottle",6.096,-10.064,-90,y=.902)
    r.add("paper","valley_props/paper_towel_dispenser",6.283,-11.182,-90,y=1.211)
    r.light(4.494,-9.946,shadow=True)
    r.light(4.673,-11.777)


def showroom(r):
    l,b,u,_=r.rect
    reception(r,14.617,b+.646)
    r.post("rate",14.623,b+.015,y=2.11,label="COLTER   /   SURVEYS",
           cards=[["RIVER","CHART","12"],["LAND","SURVEY","4"],["HILL","TRAIL","6"],["ROAD","SHEET","9"]])
    r.add("standby","valley_props/bench",7.698,-.671,180,solid=("wood",1.8,.87,.568,-.018))
    r.add("clock","lunch_room/wall_clock",u-.018,-4.473,-90,y=2.608)
    drafting(r,"atlas",10.703,-2.796,180)
    casework(r,"samples",u-.346,-4.618,-90,["SEA","BANK","LAND","TITLE"])
    r.add("guide","valley_props/chair",12.87,-4.766,139,solid=("wood",.534,.982,.598,-.008))
    r.add("painted","lunch_room/hills",l+.01,-6.136,90,y=1.598)
    lamps(r,[8.664,12.381,16.837],[-2.489,b+1.476],True)


def archive(r):
    l,b,u,f=r.rect
    rack(r,"drawers",u-.637,-11.118,-90)
    rack(r,"chart_rack",14.829,b+.642)
    rack(r,"samples_rack",11.013,b+.642)
    rack(r,"masters",14.855,f-.628,180)
    r.add("flight","valley_props/stepladder",11.537,-9.335,42,solid=("metal",.585,1.55,.923,-.026))
    r.add("pack","valley_props/crate",7.637,b+1.429,8,solid=("wood",1.213,1.195,1.042))
    casework(r,"plates",l+.342,-10.111,90,["TRAIL","LEVEE","ROAD","LAND"])
    bench=r.add("mailing","valley_props/shopbench",13.618,-11.407,16,solid=("wood",2.45,.9,.82))
    put(bench,"merchants/paper_bag",.817,.9,-.166,-21)
    put(bench,"homestead/loose_pages",-.02,.9,.056,9)
    put(bench,"valley_props/tackle_box",-.768,.9,.074,-6)
    r.post("rolls",17.013,f-.014,180,y=1.611,cards=[["COLTER","TUBE   MAIL","BOX  38"]])
    lamps(r,[8.672,12.793,16.53],[-9.123,-12.745])


def studio(r):
    l,b,u,_=r.rect
    drafting(r,"west_sheet",-2.187,-3.495,90)
    drafting(r,"east_sheet",3.163,-7.504,-90)
    r.add("press","joinery/press",-.659,-11.772,-90,solid=("metal",3.182,1.917,2.228))
    r.add("ink","joinery/drum",3.727,-13.756,solid=("metal",1.726,1.119,1.249))
    r.add("tools","valley_props/tool_chest",-2.51,b+.441,solid=("metal",1.133,1.238,.587,.0245))
    r.add("plate_work","valley_props/industrial_workbench",1.424,b+.47,solid=("metal",1.81,1.9,.78))
    r.add("lockout","valley_props/lockout_station",-2.497,b+.012,y=1.662)
    casework(r,"litho",u-.344,-10.462,-90,["SAND","ROSE","LEAF","IRON"])
    sink=r.add("rinse","valley_props/kitchen_counter",l+.412,-8.303,90,solid=("wood",2.43,.903,.696,.022))
    put(sink,"valley_props/wash_bottle",.101,.903,-.112)
    put(sink,"valley_props/open_paint_tin",.926,.903,.104)
    r.post("orders",l+.013,-5.725,90,y=1.555,cards=[["COLTER","FLOOD   MAP","REV  4"]])
    r.add("trolley","valley_props/pallet_stack",3.325,-1.537,-9,solid=("wood",1.21,.7,1.012))
    rack(r,"paper_stock",-.405,-7.152)
    lamps(r,[-2.231,2.934],[-1.875,-5.433,-9.64,-13.164])


SCHEMES={
    "barrels":dict(dispatch=dispatch,repair=repair,common=common,kitchen=kitchen,bedroom=bedroom,
                   parlor=parlor,passage=passage,bath=bath,
                   hall=lambda r:r.light(-10.518,-1.816,warm=True),
                   landing=lambda r:r.light(-10.474,-11.691,warm=True)),
    "atlas":dict(studio=studio,archive=archive,showroom=showroom)
}
PULLS={"barrels":("depot","tools","ledger"),"atlas":("depot","tools","drawers")}


def searches(p,fixtures):
    return [(socket if name=="ledger" else warehouse_socket)(fixtures[name])
            for name in PULLS[p["former"]["pattern"]]]


def check(p):
    pattern=p["former"]["pattern"]
    rooms={r["id"]:r for r in p["rooms"] if r["reachable"]}
    require(rooms.keys()==SCHEMES[pattern].keys(),"unqualified loft program")
    levels={f["id"]:f for f in p["floors"]}
    all_items=p["fixtures"]+p["casework"]+p.get("plumbing",[])
    fs={f["id"]:f for f in all_items}
    require(len(fs)==len(all_items) and set(PULLS[pattern])<=fs.keys(),"duplicate or missing fitting")
    require(searches(p,fs)==p["searches"],"lost drawer or stand")
    sources=parts._sources()
    solids={}
    for k,f in fs.items():
        r=rooms[f["room"]]
        level=levels[r["floor"]]
        x,y,z=f["at"]
        require(inside([x-.001,z-.001,x+.001,z+.001],r["rect"]) and
                -.019<=y-level["y"]<level["clear"],"misplaced "+k)
        if f["asset"]=="homestead/braid":
            require(len(f.get("span",[]))==2 and min(f["span"])>0,"incomplete rug")
        elif not f["asset"].startswith("joinery/"):
            stock_check(f,sources)
        if "size" in f:
            box=parts._bounds(f)
            require(inside(box,r["rect"]),k+" breaches "+r["id"])
            solids[k]=(r["floor"],box)
    for j,(x,z) in enumerate(p["former"].get("posts",[])):
        require(z in (-4.851,-10.409),"post misses beam")
        solids[f"post{j}"]=("street",[x-.169,z-.175,x+.169,z+.175])
    for a,b in combinations(solids,2):
        require(solids[a][0]!=solids[b][0] or not parts._intersects(solids[a][1],solids[b][1]),a+" overlaps "+b)
    keep=[]
    for o in p["openings"]:
        if o["state"] in ("operable","open"):
            x,_,z=o["at"]
            a,b=o["width"]*.5+.061,1.38 if o["state"]=="operable" else 1.095
            if o["wall"] in ("east","west"):
                a,b=b,a
            keep.append((o["floor"],o["id"],[x-a,z-b,x+a,z+b]))
    desk=fs["depot"]
    require(desk["terminal"]==[-.543,1.328,.09] and desk["operator"]==parts._point(desk,-.543,1.376),
            "detached lease terminal")
    for v in [*p["searches"],dict(id="screen",room=desk["room"],stand=desk["operator"])]:
        x,z=v["stand"]
        r=rooms[v["room"]]
        rect=[x-.376,z-.376,x+.376,z+.376]
        require(inside(rect,r["rect"]),"unsupported stand")
        keep.append((r["floor"],v["id"],rect))
    for floor,key,rect in keep:
        for item,(level,bounds) in solids.items():
            require(level!=floor or not parts._intersects(bounds,rect),item+" blocks "+key)


def fit(p):
    require(not p["fixtures"] and p["archetype"]=="loft_conversion/1","wrong family")
    rooms={r["id"]:r for r in p["rooms"] if r["reachable"]}
    for key,recipe in SCHEMES[p["former"]["pattern"]].items():
        recipe(LevelRoom(p,rooms[key]))
    p["searches"]=searches(p,{f["id"]:f for f in p["fixtures"]})
    check(p)
