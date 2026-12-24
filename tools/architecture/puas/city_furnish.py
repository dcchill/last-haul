"""Editor-time room programs for fitted downtown interiors.

Stock coordinates are relative to each support. Survey coordinates, asset
bounds and finished-floor heights remain independent. Only explicit room
programs can dispatch here. Never infer an interior from the site shortlist.
"""
from itertools import combinations
from math import isfinite
from random import Random

if __package__:
    from . import furnish as parts
else:
    import furnish as parts


# Local X,Y,Z of the physical target, then trigger width and height.
# Stockroom cartons sit behind the rolled steel edge of shelf 2.
SEARCH = {
    "pantry": ("valley_props/kitchen_counter", "provisions", -.744, .48015, .362, .363, .47),
    "cartons": ("valley_props/shelf_metal", "stock", .456, .97, .314, .473, .339),
    "ledger": ("kit/office_desk", "records", .72, .613, .449, .39, .293),
}


def socket(f):
    asset, role, x, y, z, w, h = SEARCH[f["id"]]
    if f["asset"] != asset or f["kind"] != asset.split("/")[1]:
        raise ValueError(f"wrong compartment on {f['id']}")
    u, v = parts._point(f, x, z)
    return dict(id=f["id"], fixture=f["id"], kind=f["kind"], room=f["room"], role=role,
                at=[u, y+f["at"][1], v], yaw=f["yaw"], size=[w, h, .10],
                stand=parts._point(f, x, z+.90))


class Room:
    def __init__(self, plan, spec):
        self.plan = plan
        self.id = spec["id"]
        self.rect = spec["rect"]
        self.rng = Random(f"{plan['seed']}:{self.id}")
        self.floor = next(l for l in plan["floors"] if l["id"] == spec["floor"])
        self.ceiling = self.floor["clear"]

    def add(self, key, asset, x, z, yaw=0, **opts):
        f = parts._place(self.id, key, asset, x, z, yaw, **opts)
        self.plan["fixtures"].append(f)
        if key in SEARCH:
            self.plan["searches"].append(socket(f))
        return f

    def post(self, key, x, z, yaw=0, *, y, cards, label=""):
        """Hang a work ticket or a four-card cork board on this room's wall."""
        notices=self.plan.setdefault("notices",[])
        if (any(n["id"]==key for n in notices) or len(cards)!=(4 if label else 1)
            or any(len(c)!=3 or not all(isinstance(t,str) and t.strip() for t in c) for c in cards)
            or yaw not in (-90,0,90,180)):
            raise ValueError("invalid work ticket "+key)
        datum=self.floor["y"]
        l,b,r,f=self.rect
        w,h=(.737,.47) if label else (.123,.19)
        span,side=(w,0) if yaw%180==0 else (0,w)
        if not (l<=x-span<=x+span<=r and b<=z-side<=z+side<=f and h<=y<=self.ceiling-h):
            raise ValueError("work ticket outside room "+key)
        offset = {90:x-l, -90:r-x, 0:z-b, 180:f-z}[yaw]
        if offset>.02:
            raise ValueError("detached work ticket "+key)
        for o in self.plan["openings"]:
            if self.id not in (o["a"],o["b"]):
                continue
            u,v,t=o["at"]
            dx,dz=(abs(x-u),abs(z-t)) if yaw%180==0 else (abs(z-t),abs(x-u))
            if (dz<.22 and dx<o["width"]*.5+w+.083
                    and datum+y+h>v-.075 and datum+y-h<v+o["height"]+.075):
                raise ValueError("paperwork intersects opening "+o["id"])
        notices.append(dict(id=key,room=self.id,at=[x,round(datum+y,6),z],yaw=yaw,
                            cards=[list(card) for card in cards],label=label))

    def light(self, x, z, *, warm=False, yaw=0, shadow=False):
        asset = "main_street/pendant" if warm else "lunch_room/housing"
        key = f"{self.id}_{'pendant' if warm else 'strip'}_{len(self.plan['fixtures'])}"
        f = self.add(key, asset, x, z, yaw, y=2.53 if warm else self.ceiling-.683)
        f.update(ceiling=self.ceiling, shadow=shadow)


put = parts._item


def groceries(f, index, rng):
    # Bottles at eye level. The last tins face away from the front door.
    # An entire run of staples and several shelves of bottled goods have gone.
    groups = ((0, 1, 2, 3), (1, 0, 2, 1), (2, 1, 3, 0), (0, 2, 3, 1),
              (1, 2, 0, 2), (1, 0, 1, 0), (2, 0, 2, 3), (3, 3, 1, 3))
    tiers = 5 if f["asset"] == "market/wall_bay" else 4
    for row in range(tiers):
        group = groups[index//2][row] if tiers == 4 else (0, 1, 0, 2, 2)[row]
        count, stride = ((6, .091), (10, .115), (6, .105), (12, .096))[group]
        front, y = .467 if row else .525, .165+row*.36
        for side in range(2):
            sku = 8*group + (index+side+row*3) % (4 if group == 3 else 8)
            put(f, f"market/ticket_{sku%16:02}", -.446+.525*side, y-.004, front+.013)
            if (index, row) in ((2, 1), (10, 2), (14, 1)) or rng.random() < .09:
                continue
            depth = rng.randint(1, 3)
            for col in range(count//2):
                if rng.random() < .14:
                    continue
                x = -.516+(side*count//2+col+.5)*1.032/count
                gap = rng.uniform(.07, .108)
                for j in range(rng.randint(1, depth)):
                    yaw = rng.uniform(-46, 50) if group in (1, 3) else rng.uniform(-4, 4)
                    put(f, f"market/sku_{sku:02}", x, y, front-gap-j*stride, yaw)


def market(room):
    add = room.add
    # Through aisle and the till queue are separate. The right-hand return
    # stays clear for the clerk to reach the alley-side door.
    till = add("till", "market/till", 4.39, -4.94, 180, kind="checkout",
               solid=("wood", 1.051, .985, 4.368))
    put(till, "valley_props/chipped_ceramic_mug", -.29, .985, .826, 22)
    for i in (0, 1, 3, 4, 5):
        put(till, "market/sku_09", .31, 1.0215, -.218+i*.107, 75)
    for i in (0, 1, 2):
        put(till, "market/sku_18", .276, 1.1985, -.183+i*.178, 90)
    add("bag", "market/basket", 3.522, -2.912, -13)
    add("dropped_slips", "valley_props/papers_caught_against_obstacles", 4.26, -2.427, -7, y=.002)
    index = 0
    for bank, x in enumerate((-.6, 1.9)):
        for bay in range(4):
            for sign in (-1, 1):
                f = add(f"aisle_{bank}_{bay}_{sign}", "market/low_bay",
                        x+.003*sign, -3.15-bay*1.16, 90*sign,
                        solid=("metal", 1.158, 1.615, .536, .268))
                groceries(f, index, room.rng)
                index += 1
    for bay in range(2):
        f = add(f"back_{bay}", "market/wall_bay", .47+bay*1.16, -9.732,
                solid=("metal", 1.158, 1.975, .536, .268))
        groceries(f, index+bay, room.rng)
    add("staff", "merchants/staff_plate", -4.15, -9.798, y=1.555)
    room.post("bulletin",5.259, -9.795, y=1.618,label="DEANE   /   PICKUP",
           cards=[["101", "MILK", "THU  3"], ["102", "BREAD", "THU  3"], ["103", "PEARS", "FRI  4"], ["105", "ICE", "SAT  5"]])
    add("loose_tin", "valley_props/crushed_food_tin", .324, -6.118, -20, y=.00675)
    for i in range(2):
        add(f"produce_{i}", "market/orchard", 4.85+.755*i, -9.413, -3+i*5,
            solid=("wood", .674, .316, .484))
    deli(room)
    for x in (-2.138, .65, 3.14):
        for z in (-4.45, -7.774):
            room.light(x, z, yaw=90, shadow=x == .65)
    room.light(4.39, -6.203, warm=True, shadow=True)
    room.light(4.39, -4.025, warm=True)
    room.light(-5.55, -5.08, yaw=90)


def deli(room):
    add = room.add
    f = add("deli", "main_street/lunch_counter", -4.06, -4.95,
            solid=("wood", 1.154, 1.045, 4.644))
    put(f, "lunch_room/pass", -.018, 1.045, -.427)
    put(f, "lunch_room/counter_stock", .331, 1.045, -1.131)
    put(f, "main_street/break_room", -.133, 1.045, -1.914, 90)
    put(f, "lunch_room/napkins", .41, 1.045, .263, -5)
    put(f, "lunch_room/cruet", .302, 1.045, -.478, 12)
    put(f, "main_street/coffee", .315, 1.045, 1.179, 91)
    put(f, "lunch_room/napkins", .385, 1.045, 1.814, 4)
    put(f, "merchants/paper_bag", -.201, 1.045, .865, 19)
    put(f, "merchants/paper_bag", -.146, 1.045, 1.14, -6)
    for i in range(5):
        add(f"stool_{i}", "lunch_room/stool", -2.99, -3.194-i*.877,
            solid=("metal", .374, .793, .374))
    service = add("coffee_service", "valley_props/shopbench", -6.438, -4.86, 90,
                  solid=("wood", 2.45, .90, .82))
    put(service, "main_street/break_room", -.69, .9, -.126)
    put(service, "homestead/pots", .147, .9, .127, -8)
    put(service, "lunch_room/napkins", .741, .9, .158, -8)
    put(service, "valley_props/chipped_ceramic_mug", .988, .9, .038, 13)
    room.plan["bills"]=[dict(id="daily",room=room.id,at=[-6.891,2.134,-4.81],yaw=90,
        type="slats",size=[2.064,1.007],title="DEANE    DELI",
        offers=[["VIRGINIA   HAM","4.95"],["CHICKEN   SALAD","5.25"],["BEAN   SOUP","2.75"]])]
    add("clock", "lunch_room/wall_clock", -6.899, -3.116, 90, y=2.006)
    add("icebox", "valley_props/fridge", -6.476, -6.574, 90,
        solid=("metal", .752, 1.8, .78, .034))
    add("seeds", "valley_props/seed_packet_display", -6.44, -2.988, 37,
        solid=("metal", .482, 1.655, .482))
    for i, z in enumerate((-2.955, -4.936, -6.957)):
        room.light(-4.06, z, warm=True, shadow=i == 1)


# The box and conduit are visible in the Blender shell. Keep their plan
# positions here so the room test can check both against imported dimensions.
PREP_FEED = (-3.187,-14.613,1)


def prep_clearance(plan):
    fittings={f["id"]:f for f in plan["fixtures"]}
    bounds=parts._sources()
    _,z,_=PREP_FEED
    # Paired vertical conduits run behind a 312 mm enclosure.
    left,right=z+.092-.156,z+.092+.156
    if not -15.18<=left<right<=-9.96:
        raise ValueError("prep conduit leaves wall")
    for key in ("pantry","towels"):
        f=fittings[key]
        lo,hi=bounds[f["asset"]]
        a,b=f["at"][2]-hi[0],f["at"][2]-lo[0]
        if not (a>=right+.03 or b<=left-.03):
            raise ValueError("prep conduit overlaps "+key)


def prep(room):
    add = room.add
    sink = add("pantry", "valley_props/kitchen_counter", -2.895, -12.58, 90,
               solid=("wood", 2.43, .903, .696, .022))
    put(sink, "valley_props/coffee_maker", -.968, .903, -.055, 11)
    put(sink, "valley_props/wash_bottle", .091, .903, -.116, -13)
    put(sink, "lunch_room/dish_drain", -.333, .903, .073)
    add("towels", "valley_props/paper_towel_dispenser", -3.256, -10.73, 90, y=1.386)
    bench = add("chopping", "valley_props/shopbench", -1.063, -14.722,
                solid=("wood", 2.45, .90, .82))
    put(bench, "homestead/pots", -.725, .90, .069)
    put(bench, "merchants/paper_bag", .184, .90, -.189, -17)
    put(bench, "merchants/paper_bag", .469, .90, -.146, 9)
    put(bench, "lunch_room/counter_stock", .955, .90, .114, 4)
    add("cold_store", "valley_props/fridge", .683, -13.905, -90,
        solid=("metal", .752, 1.80, .78, .034))
    oven = add("range", "valley_props/stove", .726, -12.953, -90, y=-.0185,
               solid=("metal", .761, .9445, .649))
    oven["center"][1] += .0185
    put(oven, "lunch_room/cook_pot", .184, .963, .113)
    add("rack", "main_street/kitchen_rack", .935, -11.175, -90, y=1.847)
    room.light(-1.151, -11.627, shadow=True)
    room.light(-1.151, -13.895)


def receiving(room):
    add = room.add
    for key, z in (("cartons", -11.45), ("dry_goods", -13.728)):
        rack = add(key, "valley_props/shelf_metal", 1.664, z, 90,
                   solid=("metal", 1.964, 2, .627))
        put(rack, "market/case_pack", .485, 1.9435, -.017, 5)
        put(rack, "market/case_pack", -.25, 1.9435, .017, -3)
    counter = add("dispatch", "valley_props/shopbench", 4.157, -14.724,
                  solid=("wood", 2.45, .9, .82))
    put(counter, "valley_props/tackle_box", -.87, .90, -.125, -4)
    put(counter, "market/case_pack", .828, .90, -.031, 8)
    put(counter, "valley_props/torn_shipping_envelope", .198, .902, .127, -14)
    put(counter, "homestead/loose_pages", -.271, .90, .046, 14)
    add("loose_case", "valley_props/broken_produce_crate", 6.064, -14.525, 13)
    room.post("delivery_slip",6.898, -13.728, -90, y=1.485,cards=[["DEANE", "WEIGH  SLIP", "124 LB"]])
    add("staff_delivery", "merchants/staff_plate", 6.898, -10.678, -90, y=1.537)
    add("step", "valley_props/stepladder", 5.571, -10.647, -66,
        solid=("metal", .585, 1.55, .923, -.026))
    for i in range(2):
        add(f"returns_{i}", "market/orchard", 4.489, -10.444, -4, y=i*.316,
            solid=("wood", .674, .632, .484) if not i else None)
    room.light(3.58, -11.399)
    room.light(4.26, -13.868, shadow=True)


def office(room):
    add = room.add
    desk = add("ledger", "kit/office_desk", -6.34, -13.28, 90,
               solid=("metal", 2, .7875, .9472))
    put(desk, "valley_props/portable_radio", .708, .788, -.258, 13)
    put(desk, "valley_props/torn_shipping_envelope", .577, .79, .154, 15)
    put(desk, "homestead/loose_pages", -.094, .7875, .108, -12)
    put(desk, "valley_props/chipped_ceramic_mug", -.603, .7875, .295, -18)
    add("chair", "parlor/mid_century_lounge_chair", -5.346, -12.976, -92,
        solid=("wood", .862, 1.045, .896))
    add("footlocker", "valley_props/steel_locker", -3.739, -11.625, -90,
        solid=("metal", .90, 1.95, .58, .041))
    add("staff_locker", "valley_props/steel_locker_damaged", -3.739, -12.62, -90,
        solid=("metal", .90, 1.95, .58, .041))
    room.post("schedule",-6.896, -13.195, 90, y=1.922,label="COLD  ROOM   /   CHECKS",
           cards=[["A", "TEMP", "6 AM"], ["B", "TEMP", "10 AM"], ["C", "TEMP", "2 PM"], ["D", "TEMP", "6 PM"]])
    add("driver", "lunch_room/cafe_chair", -3.963, -14.605, -33,
        solid=("wood", .442, .837, .495, -.038))
    add("portrait", "homestead/sorrel", -3.423, -14.104, -90, y=1.756)
    room.post("punchcard",-6.894, -11.86, 90, y=1.348,cards=[["DEANE", "LATE  SHIFT", "MON  6"]])
    room.light(-5.249, -11.414)
    room.light(-5.02, -14.162, warm=True, shadow=True)


ROOMS = {"market": market, "kitchen": prep, "stockroom": receiving, "office": office}
PROGRAMS = {
    "corner_store/1": {"sales": "market", "office": "office", "prep": "kitchen", "receiving": "stockroom"}
}

# Distinct bearing surfaces. The register's wire tray sits above the main
# worktop, while the preparation bench has a raised rear edge.
SUPPORTS = {
    "main_street/lunch_counter": {1.045: (-.5685, -2.315, .5685, 2.315)},
    "valley_props/shopbench": {.90: (-1.224, -.356, 1.224, .396)},
    "valley_props/stove": {.963: (-.358, -.296, .358, .279)},
    "market/till": {.985: (-.507, .595, -.14, 1.05),
                    1.0215: (.116, -.324, .428, .42), 1.1985: (.116, -.324, .428, .42)},
}


def inside(a, b):
    return b[0] <= a[0] < a[2] <= b[2] and b[1] <= a[1] < a[3] <= b[3]


def stock_check(f, bounds):
    asset = f["asset"]
    if asset == "market/wall_bay":
        # Same stamped steel shoe, with an extra tier. Test its items
        # against the equivalent upper shelf, apart from the lower tiers.
        if asset not in bounds:
            raise ValueError("missing wall bay")
        low, upper = [], []
        for name, x, y, z, yaw in f["stock"]:
            if y > 1.5:
                upper.append([name, x, y-.36, z, yaw])
            else:
                low.append([name, x, y, z, yaw])
        for stock in (low, upper):
            parts._check_stock(dict(f, asset="market/low_bay", stock=stock), bounds)
        return
    if asset not in SUPPORTS:
        parts._check_stock(f, bounds)
        return
    if asset not in bounds or not f["stock"]:
        raise ValueError(f"missing support or stock on {f['id']}")
    occupied = {top: [] for top in SUPPORTS[asset]}
    for name, x, y, z, yaw in f["stock"]:
        if name not in bounds or not all(map(isfinite, (x, y, z, yaw))):
            raise ValueError(f"unknown item {name}")
        lo, hi = bounds[name]
        base = lo[1]+y
        top = min(occupied, key=lambda t: abs(base-t))
        if abs(base-top) > .0015:
            raise ValueError(f"unsupported {name} at {f['id']}")
        pose = dict(at=[x, y, z], yaw=yaw)
        if name == "market/sku_09":
            pose["yaw"] = 0
        u, v = zip(*(parts._point(pose, a[0], b[2]) for a in (lo, hi) for b in (lo, hi)))
        rect = min(u), min(v), max(u), max(v)
        if not inside(rect, SUPPORTS[asset][top]):
            raise ValueError(f"{name} overhang at {f['id']}")
        if any(parts._intersects(rect, other) for other in occupied[top]):
            raise ValueError(f"{name} overlaps goods at {f['id']}")
        occupied[top].append(rect)


def check(plan):
    prep_clearance(plan)
    sources = parts._sources()
    rooms = {r["id"]: r for r in plan["rooms"] if r["reachable"]}
    if {k: r["use"] for k, r in rooms.items()} != PROGRAMS.get(plan["archetype"]):
        raise ValueError("unqualified room program")
    fixtures = {f["id"]: f for f in plan["fixtures"]}
    if len(fixtures) != len(plan["fixtures"]) or {f["room"] for f in fixtures.values()} != rooms.keys():
        raise ValueError("duplicated fitting or missing reachable room")
    expected = [socket(f) for f in fixtures.values() if f["id"] in SEARCH]
    if len(expected) != 3 or plan["searches"] != expected or plan["loot_table"] != "food_supply":
        raise ValueError("market search does not match measured compartment")
    solids = {}
    for f in fixtures.values():
        stock_check(f, sources)
        x, y, z = f["at"]
        rect = rooms[f["room"]]["rect"]
        if not (rect[0] <= x <= rect[2] and rect[1] <= z <= rect[3] and -.02 <= y < 4.05):
            raise ValueError(f"{f['id']} outside room")
        if "ceiling" in f:
            if any(abs(beam-z) < (.84 if f["yaw"] == 90 else .333)
                   for beam in (-3.32, -6.55, -9.8, -12.70)):
                raise ValueError(f"{f['id']} crosses a beam")
        if "size" in f:
            bounds = solids[f["id"]] = parts._bounds(f)
            if not inside(bounds, rect):
                raise ValueError(f"{f['id']} extends through room edges")
    for a, b in combinations(solids, 2):
        if parts._intersects(solids[a], solids[b]):
            raise ValueError(f"{a} blocks {b}")
    clear = {"front walk": [-6.9, -2.48, 6.31, -.91],
             "corner display": [4.70, -2.5, 6.9, -.30],
             "side platform": [6.31, -9.2, 6.9, -.3],
             "main aisle": [-.05, -8.75, 1.35, -2.46],
             "back walk": [-6.2, -8.88, 5.97, -7.34],
             "till": [4.92, -7.16, 6.30, -2.5]}
    for q in expected:
        x, z = q["stand"]
        box = x-.38, z-.38, x+.38, z+.38
        if not inside(box, rooms[q["room"]]["rect"]):
            raise ValueError("search stance outside room")
        clear[q["id"]] = box
    for door in plan["openings"]:
        if door["kind"] not in ("door", "passage") or door["state"] == "sealed" or door["b"] not in rooms:
            continue
        x, _, z = door["at"]
        half = door["width"]*.5+.1
        travel = max(1.5, door["width"]+.1) if door["state"] == "operable" else .9
        w, d = (travel, half) if door["wall"] in ("east", "west") else (half, travel)
        clear["door_"+door["id"]] = [x-w, z-d, x+w, z+d]
    for key, bounds in clear.items():
        for source, solid in solids.items():
            if parts._intersects(bounds, solid):
                raise ValueError(f"{source} obstructs {key}")


def fit(plan):
    program = PROGRAMS.get(plan["archetype"])
    reachable = {r["id"]: r["use"] for r in plan["rooms"] if r["reachable"]}
    if reachable != program:
        raise ValueError(f"unqualified room program for {plan['archetype']}")
    trial = dict(plan, notices=[], fixtures=[], searches=[], loot_table="food_supply")
    for spec in plan["rooms"]:
        if spec["reachable"]:
            ROOMS[spec["use"]](Room(trial, spec))
    check(trial)
    plan.update(bills=trial["bills"],notices=trial["notices"],fixtures=trial["fixtures"], searches=trial["searches"], loot_table=trial["loot_table"])
