"""Paired flats around an open-well stair, with the caretaker below the furnished lease."""
from .city_plan import Storey, surveyed, validate, require
from .lunch_furnish import LevelRoom
from .city_furnish import parts, inside, put, stock_check
from itertools import combinations


def circulation(p, height):
    # Landing, toe, top, turn, return, toe, top, landing in climbing order.
    return dict(id="return",a="vestibule",b="landing",floors=["street","one"],steps=20,
        travel="return",state="open",rect=[-2.02,-10.9,2.02,-5.2],
        ascent=[[s*1.064,h,z] for s,h,z in
                ((-1,0,-4.154),(-1,0,-5.2),(-1,height/2,-8.30),(-1,height/2,-9.68),
                 (1,height/2,-9.68),(1,height/2,-8.30),(1,height,-5.2),(1,height,-4.154))])


def floors(p, count=4, height=3.52):
    w=round(p["width"]/2-.3,4)
    d=round(p["depth"]-.3,4)
    require(9.92<=w<=11.8 and 15.55<=d<17.5 and 3<=count<=5 and 3.34<=height<=3.69,
            "invalid walk-up section")
    p["stairs"]=[circulation(p,height),
        dict(id="tenants",floors=["one","two"],state="sealed",rect=[-1.99,-15.61,1.99,-11.1])]
    p["lamps"]=[[-1.73,2.949,-6.72],[0,height/2+2.125,-10.632],
                [1.727,height+1.234,-6.86],[0,2.303,.664]]
    # Stair and front plinth remain fixed. Add length in the quiet back rooms.
    xlist=[round(2.18+(i+.54)*(w-2.18)/3,5) for i in range(3)]
    for i,name in enumerate(("street","one","two","three","four")[:count]):
        f=Storey(p,name,height if not i else 3.231)
        hall=("vestibule","landing")[i] if i<2 else name+"_hall"
        left=name+"_north"
        right=name+"_south"
        back=name+"_back"
        f.room(hall,"stair_hall" if i==0 else "landing",[-2.02,-10.9 if i==0 else -5.2,2.02,-.30],i<2)
        f.room(left,"flat",[-w,-d,-2.18,-.3],False)
        f.room(back,"private_stair",[-2.02,-d,2.02,-11.06],False)
        f.wall("north","east",-2.02,-p["depth"]/2,d-.3,.16)
        f.wall("south","west",2.02,-p["depth"]/2,d-.3,.16)
        f.wall("back","front",0,-10.9,4.04,.16)
        f.cut(name+"_lease","north",left,-2.086,0,1.061,2.16,"door","sealed",hall)
        f.cut(name+"_rear_light","rear",back,0,1.18,1.203,1.429)
        if i==0:
            f.cut("shop","front",hall,0,0,1.918,2.473,"passage","open")
        else:
            f.cut(name+"_daylight","front",hall,0,.803,1.438,1.862)
        if i>=2:
            f.room(right,"flat",[2.18,-d,w,-.3],False)
            f.cut(name+"_private","south",right,-2.86,0,1.088,2.207,"door","sealed",hall)
        if i==0:
            f.room("office","management",[2.18,-6.72,w,-.30])
            f.room("repair","maintenance",[2.18,-11.21,w,-6.88])
            f.room("plant","boiler_room",[2.18,-d,w,-11.37],False)
            f.wall("bench","front",(w+2.18)/2,-6.72,w-2.18,.16)
            f.wall("plant","front",(w+2.18)/2,-11.21,w-2.18,.16)
            f.cut("office_entry","south","office",-2.476,0,1.584,2.298,"passage","open",hall)
            f.cut("repair_entry","bench","repair",4.302,0,1.516,2.296,"passage","open","office")
            f.cut("store","plant","plant",4.302,0,1.143,2.22,"door","sealed","repair")
            f.cut("plant_entry","rear","plant",xlist[1],0,1.366,2.289,"door","sealed")
        if i==1:
            f.room("living","living_room",[2.18,-5.91,w,-.30])
            f.room("kitchen","kitchen",[2.18,-10.97,w,-6.07])
            f.room("bath","bathroom",[2.18,-d,5.363,-11.13])
            f.room("bedroom","bedroom",[5.523,-d,w,-11.13])
            f.wall("meal","front",(w+2.18)/2,-5.91,w-2.18,.16)
            f.wall("quiet","front",(w+2.18)/2,-10.97,w-2.18,.16)
            f.wall("wet","east",5.523,(-11.13-d)/2,d-11.13,.16)
            f.cut("apartment","south","living",-3.328,0,1.318,2.192,"door","operable",hall)
            f.cut("kitchen_entry","meal","kitchen",7.42,0,1.763,2.324,"passage","open","living")
            f.cut("bath_entry","quiet","bath",4.305,0,1.229,2.184,"door","operable","kitchen")
            f.cut("bed_entry","quiet","bedroom",7.41,0,1.542,2.211,"passage","open","kitchen")
        for wall in ("front","rear"):
            for side in (-1,1):
                for j,axis in enumerate(xlist):
                    if not i and wall=="rear" and side>0 and j==1:
                        continue
                    room=left
                    if side>0:
                        if not i:
                            room="office" if wall=="front" else "plant"
                        elif i==1:
                            room="living" if wall=="front" else ("bath" if not j else "bedroom")
                        else:
                            room=right
                    y=1.51 if room=="bath" else (.835 if wall=="front" else .938)
                    f.cut(f"{name}_{wall}_{'l' if side<0 else 'r'}{j}",wall,room,side*axis,y,
                          1.316 if wall=="front" else 1.182,1.078 if room=="bath" else 1.839)
    return p


def fit(p):
    rooms = {r["id"]:LevelRoom(p,r) for r in p["rooms"] if r["reachable"]}
    r=rooms["vestibule"]
    r.light(.064,-2.432,shadow=True)
    r.add("boxes","joinery/mail", -1.858,-4.014,90,y=1.322)
    r.add("notices","joinery/leases",1.992,-4.272,-90,y=1.636)
    r=rooms["landing"]
    r.light(-.231,-2.369,shadow=True)
    r.add("sorrel","homestead/sorrel",-1.992,-3.91,90,y=1.697)
    r.add("pegboard","homestead/pegboard",1.988,-1.339,-90,y=1.94)
    r=rooms["office"]
    w=r.rect[2]
    f=r.add("manager","joinery/concierge",6.568,-3.533,90,kind="desk",solid=("wood",2.36,1.02,.934))
    f.update(terminal=[.356,1.299,-.11],operator=[7.85,-3.889])
    r.add("notes","joinery/leases",6.37,-6.697,y=1.664)
    r.add("lockers","valley_props/steel_locker",w-.371,-5.374,-90,solid=("metal",.90,1.95,.582,.041))
    r.add("keys","valley_props/bench",w-.38,-2.861,-90,solid=("wood",1.8,.87,.568,-.018))
    r.add("clock","lunch_room/wall_clock",w-.038,-2.911,-90,y=1.94)
    r.add("clerk","valley_props/chair",5.475,-3.478,60,solid=("wood",.534,.982,.598,-.008))
    r.add("fees","valley_props/papers_caught_against_obstacles",5.826,-4.398,12,y=.002)
    for x,z in ((4.151,-1.938),(7.169,-3.243),(4.519,-5.274),(8.486,-5.373)):
        r.light(x,z,shadow=x==4.151,warm=x==7.169)
    r=rooms["repair"]
    bench=r.add("service","valley_props/shopbench",w-.52,-8.966,-90,solid=("wood",2.45,.9,.82))
    put(bench,"valley_props/bench_grinder",-.845,.8995,.215)
    put(bench,"valley_props/tool_box",.436,.9006,-.107,-8)
    r.add("disconnect","valley_props/electrical_box",w-.166,-8.646,-90,y=1.667)
    r.add("ladder","valley_props/stepladder",6.207,-7.571,11,solid=("metal",.585,1.55,.923,-.026))
    rack=r.add("cartons","valley_props/shelf_metal",2.628,-9.06,90,solid=("metal",1.964,2,.627))
    put(rack,"merchants/supply_carton",.546,1.9435,.003,-8)
    r.add("jack","valley_props/tool_chest",7.59,-10.753,solid=("metal",1.133,1.238,.587,.0245))
    r.post("map",7.579,-11.208,y=1.867,cards=[["ORCHARD", "PIPE  REPAIR", "FLAT  4"]])
    for x in (3.917,6.363,w-1.202):
        r.light(x,-9.043,shadow=x>8)
    r=rooms["living"]
    r.add("sofa","valley_props/sofa",w-.556,-3.186,-90,y=.002,solid=("wood",2.014,.931,.946,-.013))
    r.add("low","homestead/reading",w-1.954,-3.206,-90,solid=("wood",1.1,.44,.6))
    r.add("magazine","homestead/loose_pages",w-1.941,-3.296,-64,y=.44)
    r.add("lamp","homestead/standard",w-.487,-1.669,37,solid=("metal",.368,1.494,.368))
    r.add("landscape","homestead/landscape",w-.042,-3.146,-90,y=1.739)
    r.add("chair","parlor/mid_century_lounge_chair",w-2.36,-1.389,139,solid=("wood",.828,.982,.828))
    r.add("tallboy","valley_props/dresser",4.98,-5.552,solid=("wood",1.2,1.727,.578,.018))
    r.add("rug","homestead/braid",6.926,-2.985,y=.001)["span"]=[3.526,2.72]
    r.add("fern","homestead/fern",2.222,-1.408,90,y=1.672)
    r.light(w-1.974,-3.048,warm=True,shadow=True)
    r.light(4.858,-2.631,warm=True)
    r=rooms["kitchen"]
    sink=r.add("pantry","valley_props/kitchen_counter",w-.421,-8.732,-90,solid=("wood",2.43,.903,.696,.022))
    put(sink,"valley_props/coffee_maker",-.968,.903,-.055,6)
    put(sink,"valley_props/wash_bottle",.117,.903,-.094,18)
    put(sink,"lunch_room/dish_drain",-.361,.903,.105)
    r.add("cold","valley_props/fridge",w-.472,-6.764,-90,solid=("metal",.752,1.8,.78,.034))
    stove=r.add("oven","valley_props/stove",w-.421,-10.42,-90,y=-.0185,solid=("metal",.761,.9445,.649))
    stove["center"][1]+=.0185
    stove["flue"]=r.ceiling+.0185
    put(stove,"lunch_room/cook_pot",-.162,.963,.112)
    r.add("meal","homestead/dining",4.069,-7.682,9,y=.001,solid=("wood",1.619,.991,1.666))
    r.add("plates","homestead/plate_shelf",2.211,-8.033,90,y=1.744)
    for i,(x,z) in enumerate(((3.715,-7.517),(4.375,-7.86))):
        r.add("place_"+str(i),"homestead/place",x,z,9+180*i,y=.767)
    r.add("meal_clock","lunch_room/wall_clock",3.121,-6.094,180,y=1.967)
    r.light(4.069,-7.682,warm=True)
    r.light(w-1.411,-8.412,yaw=90,shadow=True)
    r.light(6.149,-9.576)
    r=rooms["bedroom"]
    rear=r.rect[1]
    r.add("bed","valley_props/bed_double",w-1.257,-13.364,-90,solid=("wood",1.644,.685,2.06))
    r.add("quilt","homestead/double",w-1.257,-13.364,-90)
    r.add("nightstand","valley_props/nightstand",w-.561,-14.644,-90,solid=("wood",.5,.564,.55,.018))
    r.add("teacup","main_street/coffee",w-.556,-14.653,y=.564)
    r.add("cupboard","valley_props/wardrobe",5.953,-12.811,90,solid=("wood",1.22,2.004,.71,.028))
    r.add("picture","homestead/landscape",w-.033,-13.401,-90,y=1.771)
    r.light(w-2.461,-13.645,warm=True,shadow=True)
    r.light(6.683,-14.557,warm=True)
    r=rooms["bath"]
    r.add("wc","joinery/wc",3.03,rear+.43,solid=("concrete",.461,.827,.795))
    r.add("vanity","joinery/basin",2.493,-12.551,90,solid=("concrete",1.633,.901,.593))
    r.add("shower","joinery/shower",4.678,rear+.637,solid=("concrete",1.181,2.109,1.098))
    r.light(3.911,-13.496)
    return p


def checked(p):
    stairs=p["stairs"][0]
    require(stairs==circulation(p,p["floors"][0]["height"]),"incomplete turn or disconnected stair")
    rooms={r["id"]:r for r in p["rooms"] if r["reachable"]}
    bodies={}
    sources=parts._sources()
    for f in p["fixtures"]:
        k=f["id"]
        rect=rooms[f["room"]]["rect"]
        if "size" in f:
            b=parts._bounds(f)
            require(inside(b,rect),"support leaves room "+k)
            bodies[k]=(rooms[f["room"]]["floor"],b)
        if f["asset"].startswith("joinery/"):
            require(f["asset"].split("/")[1] in {"shower","wc","basin","mail","leases","concierge"},
                    "unrecognized residential fitting")
        else:
            stock_check(f,sources)
    for u,v in combinations(bodies,2):
        require(bodies[u][0]!=bodies[v][0] or not parts._intersects(bodies[u][1],bodies[v][1]),
                f"{u} touches {v}")
    for s in p["searches"]:
        x,z=s["stand"]
        pose=[x-.381,z-.381,x+.381,z+.381]
        require(inside(pose,rooms[s["room"]]["rect"]) and not any(
                parts._intersects(pose,b) for floor,b in bodies.values() if floor==rooms[s["room"]]["floor"]),
                "blocked search "+s["id"])
    return validate(p)


def compiled():
    p=surveyed("n18_102","way/207696496",4,21.36,16.1,10.515,.03,.20)
    p.update(title="Orchard Court",seed=181022,archetype="walkup/1",access="partial",usage="residential",
        history="Lodgings for the rail depot. The caretaker kept the office open while tenants waited for a bus.",
        roof="Sloped membrane behind an iron crown, paired flue groups, glass lantern over stair",
        construction="Lime render on solid brick, raised brownstone base, boarded newels around a return stair",
        spawn=[0,-1.60,6.87],party={"west":"way/207696494","rear":"way/207696500"},
        aprons=[dict(portal="shop",span=2.924,landing=1.072,length=6.478,drop=1.702,steps=10)],
        loot_table="office_desk")
    return checked(fit(floors(p)))
