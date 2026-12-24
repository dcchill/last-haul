"""Clockwork and wheel shop fixture schedules. Measured handle and standing positions."""
from itertools import combinations
from .city_furnish import inside, parts, put, stock_check
from .lunch_furnish import LevelRoom

HANDLES={
    "balances":("joinery/watch_bench","issue",-.732,.782,.472,.402,.126),
    "cases":("joinery/cases","records",.392,1.135,.256,.604,.254),
    "spares":("valley_props/shelf_metal","stock",.456,.97,.314,.473,.339),
    "cabinet":("valley_props/tool_chest","issue",0,.85057,.318,.63,.128),
    "axles":("joinery/press_stand","service",.661,.675,.431,.371,.139),
}
JOINS={"joinery/"+n for n in ("watch_bench","cases","wheel","press_stand","toolboard","service_desk")}
ROUTES={
    "watch":[[-2.025,-13.939,-.837,-.3],[-1.569,-14.944,.01,-13.651],
             [-1.293,-20.954,-.139,-14.741]],
    "wheel":[[3.261,-8.115,4.412,-.3],[-3.883,-2.457,3.938,-1.316],
             [-3.899,-11.08,-2.686,-1.913],[-3.349,-6.647,3.99,-5.428]],
}


def desk(r,x,z):
    f=r.add("register","joinery/service_desk",x,z,kind="desk",solid=("wood",2.45,1.035,.92))
    f.update(terminal=[-.218,1.366,.012],operator=parts._point(f,-.218,1.032))


def rack(r,x,z,angle):
    f=r.add("spares","valley_props/shelf_metal",x,z,angle,solid=("metal",1.964,2,.627))
    put(f,"valley_props/tool_box",-.437,1.9441,.008,3)
    put(f,"merchants/supply_carton",.546,1.9435,.003,-8)
    put(f,"merchants/supply_carton",.172,1.9435,-.038,3)


def display(r):
    desk(r,.695,-4.682)
    r.add("cases","joinery/cases",2.155,-2.324,-90,kind="cupboard",solid=("wood",1.648,2.374,.513))
    r.add("clerk","valley_props/chair",.05,-5.774,9,solid=("wood",.534,.982,.598,-.008))
    r.add("catches","lunch_room/wall_clock",-2.439,-3.607,90,y=2.047)
    r.add("orders","joinery/toolboard",2.411,-5.903,-90,y=1.796)
    r.add("safe","homestead/landscape",-2.442,-1.825,90,y=1.683)
    r.add("visitor","parlor/mid_century_lounge_chair",-.063,-1.019,192,solid=("wood",.862,1.045,.896))
    r.add("book","homestead/reading",1.181,-.791,180,solid=("wood",1.098,.44,.598))
    r.light(.311,-2.359,warm=True,shadow=True)
    r.light(.071,-5.688,warm=True)


def repair(r):
    r.add("balances","joinery/watch_bench",1.887,-10.57,-90,kind="industrial_workbench",
          solid=("wood",2.352,1.013,.931))
    rack(r,2.064,-8.162,-90)
    f=r.add("parcel","kit/office_desk",1.89,-13.119,-90,solid=("metal",2,.7875,.9472))
    put(f,"homestead/loose_pages",-.127,.7875,.118,-8)
    put(f,"valley_props/torn_shipping_envelope",.518,.79,.242,11)
    put(f,"valley_props/chipped_ceramic_mug",-.698,.7875,.29,-21)
    r.add("rates","joinery/toolboard",2.411,-12.998,-90,y=1.708)
    r.add("chair","valley_props/chair",.978,-13.307,81,solid=("wood",.534,.982,.598,-.008))
    r.add("wire","valley_props/electrical_box",-2.291,-14.088,90,y=1.233)
    r.add("dial","lunch_room/wall_clock",-2.439,-10.562,90,y=1.863)
    r.add("slips","valley_props/papers_caught_against_obstacles",.577,-8.13,-26,y=.0014)
    for z in (-8.196,-10.716,-13.816):
        r.light(.248,z,shadow=z==-10.716,warm=z==-10.716)


def timing(r):
    f=r.add("calibration","valley_props/shopbench",-.979,-21.462,solid=("wood",2.45,.90,.82))
    put(f,"valley_props/tool_box",.436,.9006,-.107,-8)
    put(f,"valley_props/chipped_ceramic_mug",-.786,.9,.19,29)
    put(f,"valley_props/old_fuse_cartridge",.052,.909,.147,12)
    r.add("standards","joinery/cases",-2.147,-18.342,90,solid=("wood",1.648,2.374,.513))
    r.add("record","joinery/toolboard",.436,-19.646,-90,y=1.813)
    r.add("jacket","valley_props/steel_locker",-2.094,-16.43,90,solid=("metal",.9,1.95,.582,.041))
    r.light(-.845,-16.642)
    r.light(-.879,-19.664,warm=True,shadow=True)


def counter(r):
    desk(r,1.693,-3.975)
    r.add("returns","joinery/wheel",4.907,-3.196,-90,solid=("metal",1.307,1.162,.78))
    r.add("menu","joinery/toolboard",1.653,-4.697,y=2.237)
    r.add("dispatch_clock","lunch_room/wall_clock",5.379,-1.559,-90,y=2.268)
    r.light(1.913,-2.435,warm=True,shadow=True)
    r.light(4.289,-1.725)


def fitting(r):
    r.add("axles","joinery/press_stand",-1.221,-8.647,kind="industrial_workbench",
          solid=("metal",2.327,.9,.846))
    r.add("tools","joinery/toolboard",-1.239,-9.092,y=1.807)
    r.add("truing","joinery/wheel",-1.166,-3.932,13,solid=("metal",1.307,1.162,.78))
    r.add("cabinet","valley_props/tool_chest",-5.028,-4.442,90,solid=("metal",1.133,1.238,.587,.0245))
    r.add("jack","valley_props/floor_jack",-4.955,-6.833,-4,solid=("metal",.37,.852,1.168,.237))
    r.add("rim_tools","valley_props/industrial_workbench",-4.868,-1.683,90,solid=("metal",1.81,1.90,.78))
    r.add("spokes","valley_props/tangled_wire_scraps",-4.698,-8.336,-18,y=.0026)
    for z in (-1.789,-4.172,-6.268,-8.481):
        r.light(-2.042 if z==-8.481 else -3.05,z,shadow=z==-4.172)
    r.light(-1.18,-3.826,warm=True,shadow=True)


def machine(r):
    f=r.add("grind","valley_props/shopbench",1.981,-8.635,solid=("wood",2.45,.90,.82))
    put(f,"valley_props/bench_grinder",-.845,.8995,.215)
    put(f,"valley_props/tool_box",.436,.9006,-.107,-8)
    put(f,"valley_props/old_fuse_cartridge",.052,.909,.147,12)
    rack(r,4.993,-6.181,-90)
    r.add("lock","valley_props/lockout_station",2.37,-9.079,y=1.526)
    r.add("drain","valley_props/oil_drain_pan",4.843,-8.654,-5)
    r.light(3.455,-6.019)
    r.light(1.883,-7.446,shadow=True)


def dispatch(r):
    r.post("tickets",-1.772,-10.201,-90,y=1.596,cards=[["CANAL", "RIM SETS", "BAY  3"]])
    r.add("cask","valley_props/barrel",-4.876,-10.443,7,solid=("metal",.594,.917,.594))
    r.light(-3.214,-10.189)


PROGRAM={"watch":(display,repair,timing),"wheel":(counter,fitting,machine,dispatch)}


def search(f):
    asset,role,x,y,z,w,h=HANDLES[f["id"]]
    if f["asset"]!=asset or f["at"][1]!=0:
        raise ValueError(f["id"]+" missing search compartment")
    u,v=parts._point(f,x,z)
    return dict(id=f["id"],fixture=f["id"],room=f["room"],kind=f["kind"],role=role,
                at=[u,y,v],size=[w,h,.1],yaw=f["yaw"],stand=parts._point(f,x,z+.9))


def validate(p):
    rooms={r["id"]:r["rect"] for r in p["rooms"] if r["reachable"]}
    fixtures={f["id"]:f for f in p["fixtures"]}
    schedule=PROGRAM[p["pattern"]]
    if (len(fixtures)!=len(p["fixtures"]) or set(rooms)!={fn.__name__ for fn in schedule}
            or {f["room"] for f in fixtures.values()}!=set(rooms)):
        raise ValueError("incomplete workshop fittings")
    wanted=[search(f) for f in fixtures.values() if f["id"] in HANDLES]
    if p["loot_table"]!="tool_cabinet" or p["searches"]!=wanted or len(wanted)!=3:
        raise ValueError("incorrect search plan")
    tables=parts._sources()
    solids={}
    for key,f in fixtures.items():
        x,y,z=f["at"]
        if not inside([x-.001,z-.001,x+.001,z+.001],rooms[f["room"]]) or y<-.002 or y>p["floors"][0]["clear"]:
            raise ValueError("outside room "+key)
        if "ceiling" in f and f["ceiling"]!=p["floors"][0]["clear"]:
            raise ValueError("detached light "+key)
        if f["asset"] in JOINS:
            if f["stock"]:
                raise ValueError("unregistered support "+key)
        else:
            stock_check(f,tables)
        if "size" in f:
            rect=parts._bounds(f)
            if not inside(rect,rooms[f["room"]]):
                raise ValueError("extends past room "+key)
            solids[key]=rect
    for a,b in combinations(solids,2):
        if parts._intersects(solids[a],solids[b]):
            raise ValueError(a+" intersects "+b)
    desk=fixtures["register"]
    if desk.get("terminal")!=[-.218,1.366,.012] or desk.get("operator")!=parts._point(desk,-.218,1.032):
        raise ValueError("unresolved terminal")
    keep=list(ROUTES[p["pattern"]])
    for f in wanted+[dict(room=desk["room"],stand=desk["operator"])]:
        x,z=f["stand"]
        stance=[x-.382,z-.382,x+.382,z+.382]
        if not inside(stance,rooms[f["room"]]):
            raise ValueError("blocked stance "+f["room"])
        keep.append(stance)
    for key,rect in solids.items():
        if any(parts._intersects(rect,r) for r in keep):
            raise ValueError("blocked aisle "+key)


def fit(p):
    rooms={r["id"]:r for r in p["rooms"]}
    for fn in PROGRAM[p["pattern"]]:
        fn(LevelRoom(p,rooms[fn.__name__]))
    p["loot_table"]="tool_cabinet"
    p["searches"]=[search(f) for f in p["fixtures"] if f["id"] in HANDLES]
    validate(p)
    return p
