"""Franklin Coil room fittings in the workshop's building frame."""
from itertools import combinations

from .city_furnish import inside, parts, put, stock_check
from .lunch_furnish import LevelRoom

# Center on the rolled drawer pull or on the tagged shelf, facing fixture +Z.
HANDLES = {
    "cabinet": ("valley_props/tool_chest", "issue", 0, .85057, .318, .63, .128),
    "winding": ("joinery/winding_bench", "service", -.805, .716, .558, .553, .134),
    "spares": ("valley_props/shelf_metal", "stock", .456, .97, .314, .473, .339),
}
USES = dict(intake="workshop", hall="stair_hall", work="repair", parts="stockroom",
            gallery="landing", contracts="office")


def search(f):
    asset, role, x, y, z, w, h = HANDLES[f["id"]]
    if f["asset"] != asset or f["at"][1] != 0:
        raise ValueError("misplaced workshop search")
    u, v = parts._point(f, x, z)
    return dict(id=f["id"], fixture=f["id"], kind=f["kind"], room=f["room"], role=role,
                yaw=f["yaw"], at=[u, y, v], size=[w, h, .1], stand=parts._point(f, x, z+.92))


def intake(r):
    # Dispatch faces the public side of the shutter. A full-size set on the floor
    # needs a jack and stands. The rotor on the winding bench can be handled by hand.
    add = r.add
    desk = add("dispatch", "joinery/service_desk", -.627, -4.26, kind="desk",
               solid=("wood", 2.45, 1.035, .92))
    desk["terminal"] = [-.218, 1.366, .012]
    add("ticket_board", "joinery/work_orders", 3.055, -4.302, -90, y=1.751)
    add("files", "valley_props/steel_locker", 2.756, -5.834, -90, solid=("metal", .9, 1.95, .582, .041))
    add("cabinet", "valley_props/tool_chest", 2.684, -7.15, -90, solid=("metal", 1.133, 1.238, .587, .0245))
    add("return", "valley_props/generator", -.278, -8.498, -4, y=-.0015, solid=("metal", 2.337, 1.679, 1.264))
    add("jack", "valley_props/floor_jack", -.937, -7.318, -17,
        solid=("metal", .37, .852, 1.168, .237))
    add("stands", "valley_props/jack_stands", 2.614, -8.535, -81, solid=("metal", .65, .42, .23))
    add("oil", "valley_props/oil_drain_pan", .794, -7.22, -9)
    add("service", "valley_props/industrial_workbench", 1.46, -11.171, solid=("metal", 1.81, 1.90, .78))
    add("lockout", "valley_props/lockout_station", -.34, -11.607, y=1.235)
    add("spill", "valley_props/barrel", -.811, -11.215, 7, solid=("metal", .594, .917, .594))
    add("spool", "valley_props/cable_spool_unwound", -1.66, -11.025, 151,
        solid=("wood", .568, .442, .568))
    add("slips", "valley_props/papers_caught_against_obstacles", -1.658, -4.93, -17, y=.0014)
    for x, z in ((-.929, -2.73), (-.81, -6.209), (1.31, -9.188), (-3.148, -9.47)):
        r.light(x, z, shadow=x == -.929)


def repair(r):
    add = r.add
    add("winding", "joinery/winding_bench", -2.462, -18.82, kind="industrial_workbench",
        solid=("metal", 2.78, .91, 1.08))
    add("disconnect", "valley_props/electrical_box", -4.665, -18.511, 90, y=1.234)
    add("disconnect_tag", "valley_props/lockout_station", -4.826, -17.809, 90, y=1.368)
    add("safety", "valley_props/steel_locker_damaged", -4.523, -15.323, 90,
        solid=("metal", .9, 1.95, .582, .041))
    for i, z in enumerate((-13.891, -17.231)):
        bench = add(f"support_{i}", "valley_props/shopbench", 4.384, z, -90, solid=("wood", 2.45, .90, .82))
        if not i:
            put(bench, "valley_props/bench_grinder", -.845, .8995, .215)
            put(bench, "valley_props/tool_box", .436, .9006, -.107, -8)
            put(bench, "valley_props/old_fuse_cartridge", .052, .909, .147, 12)
        else:
            put(bench, "valley_props/air_hose_reel", -.751, .8987, -.051, 4)
            put(bench, "valley_props/tangled_wire_scraps", -.089, .9026, .081)
            put(bench, "valley_props/wash_bottle", .983, .9, -.201, 8)
            put(bench, "valley_props/open_paint_tin", .682, .9, -.003)
    add("trays", "valley_props/tool_chest", 3.415, -20.924, -3, solid=("metal", 1.133, 1.238, .587, .0245))
    add("flex", "valley_props/coiled_extension_cord", 3.903, -19.648, 37, y=.0026)
    add("tested", "valley_props/bench", -1.081, -12.143, 180, solid=("wood", 1.80, .87, .568, -.018))
    r.post("tag", -1.32, -11.774, 180, y=1.442, cards=[["FRANKLIN", "REWIND", "JOB  38"]])
    for x in (-2.21, 2.42):
        for z in (-13.366, -16.634, -20.038):
            r.light(x, z, shadow=x < 0 and z == -16.634)
    r.light(-2.483, -18.089, warm=True, shadow=True)


def stores(r):
    add = r.add
    for key, x, z, a in (("spares",4.404,-24.162,-90), ("switches",4.404,-26.332,-90),
                         ("leads",-4.41,-25.714,90), ("bearings",-4.41,-23.621,90)):
        rack = add(key, "valley_props/shelf_metal", x, z, a, solid=("metal",1.964,2,.627))
        if key in ("switches", "spares"):
            put(rack, "valley_props/tool_box", -.437, 1.9441, .008, 3)
        if key != "switches":
            put(rack, "merchants/supply_carton", .546, 1.9435, .003, -8)
            put(rack, "merchants/supply_carton", .172, 1.9435, -.038, 3)
    add("outgoing", "valley_props/crate", -2.919, -28.439, 4, solid=("wood",1.213,1.195,1.042))
    add("packed", "valley_props/crate", -1.557, -28.435, -2, solid=("wood",1.213,1.195,1.042))
    add("skids", "valley_props/pallet_stack", -2.347, -24.396, -4,
        solid=("wood",1.21,.7,1.012))
    add("ladder", "valley_props/stepladder", 3.832, -28.216, -47,
        solid=("metal", .585, 1.55, .923, -.026))
    add("reserve", "valley_props/barrel", 2.769, -28.682, -17, solid=("metal",.594,.917,.594))
    for x in (-2.71, 2.49):
        for z in (-22.557,-25.018,-28.19):
            r.light(x, z, shadow=x > 0 and z == -25.018)


def contracts(r):
    add = r.add
    desk = add("accounts", "kit/office_desk", -2.069, -3.423, solid=("metal",2,.7875,.9472))
    put(desk, "valley_props/portable_radio", .695, .788, -.183)
    put(desk, "homestead/loose_pages", -.127, .7875, .118, -8)
    put(desk, "valley_props/torn_shipping_envelope", .518, .79, .242, 11)
    put(desk, "valley_props/chipped_ceramic_mug", -.698, .7875, .29, -21)
    add("manager", "valley_props/chair", -2.144, -2.552, 167,
        solid=("wood",.534,.982,.598,-.008))
    add("routes", "joinery/work_orders", -4.824, -3.637, 90, y=1.789)
    casework(r,"archive",-4.556,-6.509,90,["NOTES","TESTS","ORDERS","RENT"])
    add("radio", "homestead/landscape", -4.826, -9.579, 90, y=1.637)
    add("client", "parlor/mid_century_lounge_chair", 2.393, -2.266, -122,
        solid=("wood",.862,1.045,.896))
    add("standard", "homestead/standard", 2.618, -1.073, -90)
    add("table", "homestead/reading", 2.538, -3.812, -90, solid=("wood",1.098,.44,.598))
    add("visitor", "parlor/mid_century_lounge_chair", 2.371, -5.064, -69,
        solid=("wood",.862,1.045,.896))
    add("portrait", "homestead/fern", 3.057, -3.813, -90, y=1.631)
    add("clock", "lunch_room/wall_clock", 3.057, -7.637, -90, y=1.985)
    bench = add("records", "valley_props/shopbench", -1.626, -7.81,
                solid=("wood",2.45,.9,.82))
    for i in range(3):
        put(bench, "merchants/supply_carton", -.951+i*.394, .9, -.154, 2*i)
    put(bench, "homestead/loose_pages", .231, .9, .11, -7)
    put(bench, "valley_props/torn_shipping_envelope", .739, .902, .022, 13)
    add("typist", "valley_props/chair", -1.256, -6.843, 176, solid=("wood",.534,.982,.598,-.008))
    add("slips_up", "valley_props/papers_caught_against_obstacles", -2.667, -7.186, 7, y=.0014)
    for x, z in ((-2.16,-3.279), (1.279,-3.741), (-1.676,-7.526), (.197,-10.22)):
        r.light(x, z, warm=z>-5, shadow=x==-2.16)


def casework(r,key,x,z,yaw,labels):
    # Geometry and collision are both baked. Retain the actual volume for aisle checks.
    item = parts._place(r.id,key,"joinery/parts_case",x,z,yaw,y=r.datum,solid=("wood",2.645,2.094,.51,.011))
    item["labels"]=labels
    r.plan.setdefault("casework",[]).append(item)


PROGRAM = dict(intake=intake, work=repair, parts=stores, contracts=contracts)


def validate(p):
    levels = {r["id"]: r for r in p["floors"]}
    rooms = {r["id"]: r for r in p["rooms"] if r["reachable"]}
    if p["archetype"] != "workshop/1" or {k:r["use"] for k,r in rooms.items()} != USES:
        raise ValueError("unexpected workshop floor plan")
    all_items = p["fixtures"]+p["casework"]
    fixtures = {f["id"]:f for f in all_items}
    if len(fixtures)!=len(all_items) or {f["room"] for f in fixtures.values()} != set(PROGRAM):
        raise ValueError("missing or duplicated fitting")
    if p["loot_table"]!="tool_cabinet" or p["searches"] != [search(fixtures[k]) for k in HANDLES]:
        raise ValueError("invalid workshop search handles")
    if fixtures["dispatch"].get("terminal") != [-.218,1.366,.012]:
        raise ValueError("missing service terminal")
    sources = parts._sources()
    solids = {}
    keep = [("street", "entry", [-4.83,-2.55,3.06,-.30]),
            ("street", "shop aisle", [-4.005,-16.773,-2.71,-.30]),
            ("street", "repair cross aisle", [-3.74,-16.809,2.24,-15.523]),
            ("street", "parts aisle", [.533,-27.315,1.938,-15.651]),
            ("street", "parts cross aisle", [-3.87,-26.741,3.952,-25.488]),
            ("loft", "gallery", [-3.74,-11.209,3.076,-9.492])]
    for beam in (-14.5, -18.5, -23.4, -27.2):
        keep.append(("street", "post", [-.29,beam-.294,.29,beam+.294]))
    for key,f in fixtures.items():
        room = rooms[f["room"]]
        level = levels[room["floor"]]
        x,y,z = f["at"]
        if not inside([x-.001,z-.001,x+.001,z+.001], room["rect"]) or not -.002 <= y-level["y"] < level["clear"]:
            raise ValueError(f"{key} outside room")
        if "ceiling" in f:
            if abs(f["ceiling"]-level["y"]-level["clear"]) > .001:
                raise ValueError(f"detached lamp {key}")
            if room["floor"]=="street" and any(abs(z-v)<.342 for v in (-14.5,-18.5,-23.4,-27.2)):
                raise ValueError(f"{key} in beam")
        if f["asset"].startswith("joinery/"):
            if (key,f["asset"]) not in (("dispatch","joinery/service_desk"),("winding","joinery/winding_bench"),
                                         ("routes","joinery/work_orders"),("ticket_board","joinery/work_orders"),
                                         ("archive","joinery/parts_case")) or f["stock"]:
                raise ValueError("unresolved joinery")
        else:
            stock_check(f, sources)
        if "size" in f:
            rect = parts._bounds(f)
            if not inside(rect, room["rect"]):
                raise ValueError(f"{key} outside walls")
            solids[key] = (room["floor"], rect)
    for a, b in combinations(solids, 2):
        if solids[a][0] == solids[b][0] and parts._intersects(solids[a][1], solids[b][1]):
            raise ValueError(f"{a} intersects {b}")
    for s in p["searches"]:
        x,z = s["stand"]
        rect = [x-.4,z-.4,x+.4,z+.4]
        if not inside(rect, rooms[s["room"]]["rect"]):
            raise ValueError("search stance outside room")
        keep.append(("street", "stance "+s["id"], rect))
    for floor, route, rect in keep:
        for key, (where, ext) in solids.items():
            if floor == where and parts._intersects(rect, ext):
                raise ValueError(f"{key} obstructs {route}")


def fit(plan):
    trial = dict(plan, notices=[], casework=[], fixtures=[], searches=[], loot_table="tool_cabinet")
    for spec in plan["rooms"]:
        if spec["id"] in PROGRAM:
            PROGRAM[spec["id"]](LevelRoom(trial, spec))
    trial["searches"] = [search(f) for f in trial["fixtures"] if f["id"] in HANDLES]
    validate(trial)
    plan.update(notices=trial["notices"], casework=trial["casework"], fixtures=trial["fixtures"],
                searches=trial["searches"], loot_table=trial["loot_table"])
