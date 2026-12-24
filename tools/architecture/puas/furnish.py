"""Wick & Vale's measured fittings. Positions in the shop's frontage frame.

A fixture is a support, with a measured local collision envelope, its own
noncollectible stock and optionally ONE search. The same parent transform
moves its goods and the handle. Stock is packed here, never rolled in a raid.
"""
from itertools import combinations
from math import cos, isfinite, radians, sin
from pathlib import Path
import json
import struct
from random import Random


def _place(room, key, asset, x, z, yaw=0, *, y=0, kind=None, solid=None):
    row = dict(room=room, id=key, kind=kind or asset.split("/")[-1],
               asset=asset, at=[x, y, z], yaw=yaw, stock=[])
    if solid:
        material, w, h, d, *back = solid
        row.update(surface=material, size=[w, h, d], center=[0, h/2, back[0] if back else 0])
    return row


def _item(support, asset, x, y, z, yaw=0):
    support["stock"].append([asset, round(x, 5), round(y, 5), round(z, 5), round(yaw, 2)])


def _point(row, x, z):
    a = radians(row["yaw"])
    return [round(row["at"][0]+x*cos(a)+z*sin(a), 5),
            round(row["at"][2]-x*sin(a)+z*cos(a), 5)]


# Authorized compartments measured at the actual drawer or pull, not the
# centre of a collision box. These are stable through whole-fixture moves.
HANDLES = {
    "merchants/pill_drawers": ("health", -.212, 1.071, .256, .74, .246, .713),
    "valley_props/medical_cabinet": ("stock", .09, .929, .332, .497, .396, .9),
    "kit/office_desk": ("records", .72, .613, .449, .39, .293, .9),
}


def _search(fixture):
    role, x, y, z, width, height, approach = HANDLES[fixture["asset"]]
    u, v = _point(fixture, x, z)
    return dict(id=fixture["id"], fixture=fixture["id"], kind=fixture["kind"],
                room=fixture["room"], yaw=fixture["yaw"], role=role,
                at=[u, fixture["at"][1]+y, v], size=[width, height, .10],
                stand=_point(fixture, x, z+approach))


# Each group is a department with two half bays. The 20 mm uprights
# interrupt all four shelves. Packages must stop short of the brass lip.
DEPARTMENTS = (
    ((1, 9), (0, 2), (2, 1), (0, 9)),       # first aid
    ((5, 11), (12, 4), (7, 13), (13, 11)),  # daily care
    ((8, 6), (10, 15), (3, 14), (14, 6)),   # remedies
)
WIDTH = (.132, .117, .144, .107, .098, .086, .076, .106,
         .084, .135, .076, .117, .113, .100, .076, .076)


def _pharmacy_bay(rack, department, rng):
    for row, pair in enumerate(DEPARTMENTS[department]):
        for side, product in zip((-.59, .59), pair):
            pitch = WIDTH[product]+.018
            count = int(1.08/pitch)
            # The dressings have been stripped. A few deeper runs of less
            # popular goods remain, with occasional gaps at the front.
            depth = rng.randint(1, 3)
            if department == row == 0 and side > 0:
                continue
            for i in range(count):
                n = rng.randint(1, depth)
                if rng.random() < .17:
                    continue
                x = side+(i-(count-1)/2)*pitch
                lip = .435-row*.09-rng.uniform(.095, .139)
                for j in range(n):
                    _item(rack, f"merchants/sundry{product}", x, .371+row*.302,
                          lip-j*.117, rng.uniform(-4, 4))


def _provisions(rack, index, rng):
    # Back-to-back 1.16 m bays. Folded shelf tops are 360 mm apart.
    # Maintain different facings for cartons, tins, bags and bottles.
    for row in range(4):
        group = (index//2+row) % 4
        count, depth = ((6, .087), (10, .112), (6, .103), (12, .095))[group]
        front = .525 if row == 0 else .467
        y = .165+row*.36
        for side in range(2):
            kind = 8*group+(index+3*side+row) % (4 if group == 3 else 8)
            _item(rack, f"market/ticket_{kind%16:02}", -.446+.525*side, y-.004, front+.013)
            if (row, index, side) in ((2, 0, 0), (1, 4, 1), (0, 3, 1)):
                continue
            for col in range(count//2):
                if rng.random() < .19:
                    continue
                x = -.516+(side*count//2+col+.5)*1.032/count
                inset = rng.uniform(.068, .115)
                for j in range(rng.randint(1, 3)):
                    angle = rng.uniform(-26, 34) if group in (1, 3) else rng.uniform(-4, 4)
                    _item(rack, f"market/sku_{kind:02}", x, y, front-inset-j*depth, angle)


def _sales(add, searches, walls, rng):
    left, back, right, front = walls
    till = add("till", "main_street/script_counter", left+2.53, front-4.1, kind="checkout",
               solid=("wood", 1.105, 1.045, 4.58))
    # Point of sale was authored for a .985 m high top. Face the clerk.
    _item(till, "main_street/point_of_sale", 0, .06, 0)
    _item(till, "merchants/fill_shelf", -.122, 1.045, -1.724, 90)
    _item(till, "merchants/drop_tray", -.178, 1.045, -.152, 90)
    _item(till, "merchants/counter_pickup", .381, 1.045, -.382, 73)
    for i in range(3):
        _item(till, "merchants/paper_bag", -.237+.230*i, 1.045, -.78-.131*i, 46+13*i)
    _item(till, "main_street/coffee", -.261, 1.045, 2.015, 29)

    rx = add("prescriptions", "merchants/pill_drawers", left+.292, front-5.42, 90,
             kind="pill_drawers", solid=("wood", 2.644, 2.094, .49))
    searches.append(_search(rx))
    for shelf in range(3):
        y = 1.189+shelf*.301
        for n in range(3-shelf):
            _item(rx, "merchants/supply_carton", -1.084+n*.319, y, .033)
        for n in range(7):
            if (shelf+n) % 5 != 3:
                key = ["paper_bag", "sundry14", "sundry8"][shelf]
                _item(rx, "merchants/"+key, -.055+n*.201, y, rng.uniform(.024, .127), rng.uniform(-6, 6))
    bench = add("compounding", "merchants/work_station", left+.029, front-2.698, 90,
                solid=("wood", 2.669, .896, .395, .213))
    _item(bench, "merchants/drop_tray", -.324, .896, .21)
    _item(bench, "merchants/supply_carton", .991, .896, .206)
    _item(bench, "valley_props/wash_bottle", .602, .896, .153)
    _item(bench, "valley_props/discarded_disposable_glove", .303, .898, .249, 12)
    _item(bench, "valley_props/torn_shipping_envelope", -.944, .898, .209, 7)
    add("clock", "lunch_room/wall_clock", left+.008, front-2.698, 90, y=1.958)
    add("waiting", "valley_props/bench", left+1.482, front-.388, 180,
        solid=("wood", 1.8, .826, .514))
    add("last_order", "valley_props/papers_caught_against_obstacles", -.384, -2.99, 31, y=.002)
    add("basket", "market/basket", 1.377, -1.829, 19)
    for n in range(3):
        z = back+1.564+2.41*n
        rack = add("retail_"+str(n), "main_street/dispensary", right-.51, z, -90,
                   solid=("wood", 2.4, 1.65, .889))
        add("department_"+str(n), f"merchants/department{n}", right-.045, z, -90, y=2.023)
        _pharmacy_bay(rack, n, rng)
    for n in range(6):
        facing = 1 if n < 3 else -1
        rack = add("groceries_"+str(n), "market/low_bay", right-2.832+facing*.003,
                   front-2.613-1.16*(n % 3), facing*90,
                   solid=("metal", 1.158, 1.615, .536, .268))
        _provisions(rack, n, rng)
    add("staff", "merchants/staff_plate", -.373, back, y=1.506)


def _receiving(add, searches, walls, rng):
    left, back, right, front = walls
    shipping = add("delivery", "valley_props/shelf_metal", left+.375, front-1.236, 90,
                   solid=("metal", 1.96, 2, .626))
    _item(shipping, "market/case_pack", .475, 1.9435, .014)
    _item(shipping, "merchants/supply_carton", -.414, 1.9435, .064, 9)
    faucet = add("staff_sink", "valley_props/kitchen_counter", left+.365, back+1.484, 90,
                 solid=("wood", 2.43, .903, .649))
    _item(faucet, "valley_props/wash_bottle", .132, .903, -.119, -25)
    _item(faucet, "valley_props/coffee_maker", -.968, .903, -.055, 11)
    _item(faucet, "main_street/coffee", -.661, .903, .169, 21)
    _item(faucet, "valley_props/discarded_disposable_glove", -.241, .905, .099, -23)
    reserve = add("reserve", "valley_props/medical_cabinet", right-.295, front-1.735, -90,
                  solid=("metal", .9, 1.95, .527))
    searches.append(_search(reserve))
    add("chiller", "valley_props/fridge", right-.406, front-2.705, -90,
        solid=("metal", .75, 1.8, .748))
    add("handoff", "valley_props/medical_cart", right-.437, back+1.41, -79,
        solid=("metal", .812, 1.01, .531))
    add("invoices", "market/waybill", right, front-3.765, -90, y=1.549)
    add("returns", "valley_props/pharma_case", right-.455, front-.701, -86, y=.001,
        solid=("metal", .676, .398, .494))


def _office(add, searches, walls, rng):
    left, back, right, front = walls
    desk = add("ledger", "kit/office_desk", right-1.76, back+.56,
               solid=("metal", 2, .7875, .9472))
    searches.append(_search(desk))
    _item(desk, "valley_props/portable_radio", .653, .788, -.22, -23)
    _item(desk, "valley_props/torn_shipping_envelope", .614, .79, .165, -9)
    _item(desk, "main_street/coffee", -.682, .788, .272, -21)
    _item(desk, "homestead/loose_pages", -.072, .7875, .126, 9)
    add("chair", "parlor/mid_century_lounge_chair", right-2.078, back+1.718, 157,
        solid=("wood", .828, .982, .828))
    add("casework", "valley_props/steel_locker", left+.325, back+1.2, 90,
        solid=("metal", .9, 1.95, .525))
    add("lunch", "valley_props/steel_locker_damaged", left+.325, back+2.147, 90,
        solid=("metal", .9, 1.95, .525))
    add("waybill", "market/waybill", right-.008, back+1.355, -90, y=1.447)
    add("files", "valley_props/papers_caught_against_obstacles", right-.425, back+1.113, -78, y=.002)
    add("guest", "lunch_room/cafe_chair", right-.525, front-.894, -129,
        solid=("wood", .433, .816, .445))
    add("print", "homestead/landscape", right-.006, front-1.577, -90, y=1.683)


def _lights(add, room):
    # Keep the trunk and lenses clear of the structural beams.
    lights = {"sales": [(-1.734, -2.87), (-1.734, -4.32), (-1.734, -5.83)],
              "office": [(2.337, -12.83)], "receiving": []}
    for i, (x, z) in enumerate(lights[room]):
        add(room+"_pendant_"+str(i), "main_street/pendant", x, z, y=2.558)
    strips = {"sales": [(x, z) for x in (-2.94, .02, 2.569) for z in (-3.47, -6.568)],
              "office": [(2.462, -10.253)], "receiving": [(-1.635, -9.731), (-1.635, -12.392)]}
    for i, (x, z) in enumerate(strips[room]):
        add(room+"_strip_"+str(i), "lunch_room/housing", x, z, y=3.155)


def _bounds(f):
    w, _, d = f["size"]
    _, _, back = f["center"]
    points = [_point(f, i*w/2, back+j*d/2) for i in (-1, 1) for j in (-1, 1)]
    return [min(x for x,z in points), min(z for x,z in points),
            max(x for x,z in points), max(z for x,z in points)]


def _intersects(a, b):
    return min(a[2], b[2]) > max(a[0], b[0]) and min(a[3], b[3]) > max(a[1], b[1])


# Read glTF component bounds from the shipped sources. No Blender or
# runtime scene import is needed for a stock-fit check.
ASSETS = Path(__file__).resolve().parents[3] / "assets"
BANKS = ("market", "main_street", "merchants", "lunch_room", "homestead", "valley_props")
LICENSED = {
    "kit/office_desk": ("third_party/polyhaven/metal_office_desk/office_desk.glb",
                        "third_party/polyhaven/metal_office_desk/LICENSE.txt", "metal_office_desk"),
    "parlor/mid_century_lounge_chair": ("terrain/bend/parlor/mid_century_lounge_chair/mid_century_lounge_chair.gltf",
                                       "terrain/bend/CREDITS.md", "mid_century_lounge_chair"),
    "tubes": ("terrain/cove/market/mounted_fluorescent_lights/mounted_fluorescent_lights.gltf",
              "terrain/cove/CREDITS.md", "mounted_fluorescent_lights"),
}


def _sources():
    bounds = {}
    for key, (path, credit, slug) in LICENSED.items():
        source = ASSETS / path
        rights = (ASSETS / credit).read_text()
        if not source.is_file() or "CC0 1.0" not in rights or "polyhaven.com/a/"+slug not in rights:
            raise ValueError(f"missing qualified source or CC0 record for {key}")
        if source.suffix == ".gltf":
            model = json.loads(source.read_text())
            for part in model["images"] + model["buffers"]:
                if not (source.parent / part["uri"]).is_file():
                    raise ValueError(f"missing glTF companion for {key}")
    for bank in BANKS:
        path = ASSETS / "terrain/cove" / (bank+".glb")
        with path.open("rb") as source:
            magic, version, total, size, kind = struct.unpack("<4sIII4s", source.read(20))
            if (magic, version, total, kind) != (b"glTF", 2, path.stat().st_size, b"JSON"):
                raise ValueError(f"bad GLB {path}")
            model = json.loads(source.read(size))
        for node in model["nodes"]:
            if "mesh" not in node:
                continue
            parts = model["meshes"][node["mesh"]]["primitives"]
            vertices = [model["accessors"][p["attributes"]["POSITION"]] for p in parts]
            bounds[bank+"/"+node["name"]] = (
                [min(v["min"][i] for v in vertices) for i in range(3)],
                [max(v["max"][i] for v in vertices) for i in range(3)])
    return bounds


# Local load-bearing rectangle (x half-width, near and far Z, top Y,
# pitch, occupied levels). Ticket strips and the POS have separate anchors.
SUPPORTS = {
    "merchants/pill_drawers": (1.276, -.193, .231, 1.189, .301, 3),
    "merchants/work_station": (1.3355, .0165, .4095, .896, 0, 1),
    "main_street/script_counter": (.5685, -2.315, 2.315, 1.045, 0, 1),
    "main_street/dispensary": (1.156, -.405, .418, .371, .302, 4),
    "market/low_bay": (.535, .054, .525, .165, .36, 4),
    "valley_props/shelf_metal": (.909, -.286, .286, 1.9435, 0, 1),
    "valley_props/kitchen_counter": (1.215, -.252, .326, .903, 0, 1),
    "kit/office_desk": (1., -.4736, .4736, .7875, 0, 1),
}


def _check_stock(fixture, bounds):
    asset = fixture["asset"]
    if asset not in bounds and asset not in ("kit/office_desk", "parlor/mid_century_lounge_chair"):
        raise ValueError(f"unknown fixture asset {asset}")
    if asset not in SUPPORTS:
        if fixture["stock"]:
            raise ValueError(f"unsupported stock on {asset}")
        return
    width, z0, z1, top, step, rows = SUPPORTS[asset]
    occupied = [[] for _ in range(rows)]
    for name, x, y, z, yaw in fixture["stock"]:
        if name not in bounds or not all(map(isfinite, (x, y, z, yaw))):
            raise ValueError(f"invalid product {name}")
        lo, hi = bounds[name]
        register = name == "main_street/point_of_sale"
        ticket = name.startswith("market/ticket_")
        # The register origin is under its feet. Tickets hang from the edge.
        base = y + (.985 if register else .004 if ticket else lo[1])
        row = round((base-top)/step) if step else 0
        if not 0 <= row < rows or abs(base-top-row*step) > .0015:
            raise ValueError(f"{name} detached from {fixture['id']}")
        if ticket:
            if asset != "market/low_bay" or abs(x) > .495 or abs(z-(.480 if row else .538)) > .001:
                raise ValueError(f"detached ticket on {asset}")
            continue
        # Rotating cylindrical bottles and cans cannot enlarge their footprint.
        if name.startswith("market/sku_") and int(name[-2:])//8 in (1, 3):
            yaw = 0
        pose = dict(at=(x, y, z), yaw=yaw)
        corners = [_point(pose, a[0], b[2]) for a in (lo, hi) for b in (lo, hi)]
        u, v = zip(*corners)
        rect = [min(u), min(v), max(u), max(v)]
        end = z1
        if asset == "main_street/dispensary":
            end -= row*.09
            if min(u) < .021 and max(u) > -.021:
                raise ValueError(f"{name} intersects bay divider")
        elif asset == "market/low_bay" and row:
            end = .467
        if min(u) < -width or max(u) > width or min(v) < z0 or max(v) > end or (step and hi[1] > step-.045):
            raise ValueError(f"{name} overhang on {asset}")
        if any(_intersects(rect, other) for other in occupied[row]):
            raise ValueError(f"{name} overlaps stock on {asset}")
        occupied[row].append(rect)
    if not any(occupied):
        raise ValueError(f"missing stock on {asset}")


def validate_furniture(plan):
    bounds = _sources()
    expected = [_search(f) for f in plan["fixtures"] if f["asset"] in HANDLES]
    if plan["searches"] != expected or len(expected) != 3 or plan["loot_table"] != "pharmacy_shelf":
        raise ValueError("searches must bind to three distinct measured pharmacy handles")
    rooms = {row["id"]: row for row in plan["rooms"]}
    solids = {}
    for f in plan["fixtures"]:
        _check_stock(f, bounds)
        room = rooms[f["room"]]
        x, z, u, v = room["rect"]
        px, py, pz = f["at"]
        if not (x <= px <= u and z <= pz <= v and 0 <= py < 3.85):
            raise ValueError(f"{f['id']} outside room")
        if not room["reachable"]:
            raise ValueError(f"{f['id']} furnished an inaccessible room")
        if "size" not in f:
            continue
        a, b, c, d = solids[f["id"]] = _bounds(f)
        if a < x or b < z or c > u or d > v:
            raise ValueError(f"{f['id']} exceeds room edges")
    for key, other in combinations(solids, 2):
        if _intersects(solids[key], solids[other]):
            raise ValueError(f"{key} collides with {other}")
    approaches = {}
    for s in plan["searches"]:
        x, z = s["stand"]
        approaches[s["id"]] = [x-.38,z-.38,x+.38,z+.38]
    for o in plan["openings"]:
        if o["kind"] in ("door", "passage") and o["state"] != "sealed" and rooms[o["b"]]["reachable"]:
            x, _, z = o["at"]
            h = o["width"]/2+.10
            reach = max(1.5, o["width"]+.1) if o["state"] == "operable" else .90
            w, d = (reach, h) if o["wall"] in ("east", "west") else (h, reach)
            approaches[o["id"]] = [x-w, z-d, x+w, z+d]
    for uid, box in approaches.items():
        for key, solid in solids.items():
            if _intersects(solid, box):
                raise ValueError(f"{uid} approach obstructed by {key}")


def furnish(plan):
    plan.update(loot_table="pharmacy_shelf", fixtures=[], searches=[])
    for room in plan["rooms"]:
        if not room["reachable"]:
            continue

        def add(*args, **kwargs):
            row = _place(room["id"], *args, **kwargs)
            plan["fixtures"].append(row)
            return row

        # Per-room streams keep unrelated edits out of the sale displays.
        recipe = {"sales": _sales, "receiving": _receiving, "office": _office}[room["id"]]
        recipe(add, plan["searches"], room["rect"], Random(f"{plan['seed']}:{room['id']}"))
        _lights(add, room["id"])
    validate_furniture(plan)
