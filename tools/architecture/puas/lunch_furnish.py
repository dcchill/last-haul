"""Juniper Lunch. Counter service below and a relief desk in the private hall."""
from itertools import combinations
from math import hypot, isfinite

from .city_furnish import Room, inside, parts, put, socket, stock_check

USES = dict(dining="diner", hall="stair_hall", kitchen="kitchen", stock="stockroom",
            gallery="landing", banquet="private_dining", office="office", wc="washroom")
BUILT = {"joinery/trestle", "joinery/basin", "joinery/wc", "joinery/partition"}
# Measured work surfaces. The two-top has a rolled circular lip.
TABLES = {"lunch_room/diner_booth": (.757,.637,.358),
          "lunch_room/two_top": (.757,.384,.384),
          "joinery/trestle": (.756,.469,1.709)}


class LevelRoom(Room):
    def __init__(self, plan, spec):
        super().__init__(plan,spec)
        self.datum = next(f["y"] for f in plan["floors"] if f["id"]==spec["floor"])

    def add(self, key, asset, x, z, yaw=0, *, y=0, **opts):
        return super().add(key,asset,x,z,yaw,y=round(self.datum+y,6),**opts)

    def light(self, x, z, *, warm=False, yaw=0, shadow=False):
        asset = "main_street/pendant" if warm else "lunch_room/housing"
        key = self.id+"_lamp_"+str(len(self.plan["fixtures"]))
        base = min(self.ceiling-.51,2.363) if warm else self.ceiling-.317
        f = self.add(key,asset,x,z,yaw,y=base)
        f.update(ceiling=round(self.datum+self.ceiling,4),shadow=shadow)


def dining(r):
    # The cashier looks toward the booths. The service aisle on the west
    # carries orders clear of the stair from the vestibule.
    till = r.add("till","main_street/lunch_counter",-1.284,-4.698,kind="checkout",
                 solid=("wood",1.153,1.045,4.643))
    till["terminal"] = [-.19,1.41,1.32]
    put(till,"main_street/point_of_sale",0,.060,0)
    put(till,"lunch_room/pass",0,1.045,-.733)
    put(till,"lunch_room/napkins",.355,1.045,-.16)
    put(till,"lunch_room/cruet",.355,1.045,-.597)
    put(till,"main_street/break_room",-.154,1.045,-2.014)
    put(till,"main_street/coffee",.263,1.045,-1.392,27)
    put(till,"merchants/paper_bag",-.08,1.045,2.09,-19)
    for i in range(3):
        r.add(f"stool_{i}","lunch_room/stool",-.182,-4.448-i*.918,
              solid=("metal",.374,.793,.374))
    r.add("menu","lunch_room/menu_board",-3.077,-4.673,90,y=1.794)
    r.add("hour","lunch_room/wall_clock",-3.077,-6.301,90,y=2.113)
    r.add("mat","main_street/entry_mat",.85,-.981)
    for i,z in enumerate((-3.26,-5.603)):
        booth = r.add(f"booth_{i}","lunch_room/diner_booth",4.093,z,
                      solid=("wood",1.296,1.112,2.12))
        put(booth,"lunch_room/cruet",.477,.757,-.12,4*i)
        put(booth,"lunch_room/napkins",.451,.757,.18)
        put(booth,"lunch_room/"+("clean_setting" if i else "last_check"),0,.757,0)
        r.add(f"mural_{i}","lunch_room/"+("home" if i else "away"),4.818,z,-90,y=1.983)
        top = r.add(f"cafe_{i}","lunch_room/two_top",2.18,z,
                    solid=("metal",.757,.757,.757))
        put(top,"lunch_room/napkins",.235,.757,.013)
        put(top,"lunch_room/"+("closed_menu" if i else "cruet"),-.08,.757,-.02,12*i)
        for s in (-1,1):
            r.add(f"chair_{i}_{s}","lunch_room/cafe_chair",2.15+i*.057,z+s*.694,
                  (180 if s==1 else 0)+s*(2+i*3),solid=("metal",.442,.831,.483,-.038))
        r.light(4.063,z,warm=True,shadow=not i)
        r.light(.881,z,shadow=bool(i))
    r.add("hills","lunch_room/hills",-1.653,-8.177,y=1.968)
    for z in (-3.157,-5.064,-6.694):
        r.light(-1.284,z,warm=True,shadow=z==-5.064)
    r.light(2.963,-7.386)
    r.light(.671,-1.202)


def kitchen(r):
    sink = r.add("pantry","valley_props/kitchen_counter",2.701,-13.386,
                 solid=("wood",2.43,.903,.696,.022))
    put(sink,"valley_props/coffee_maker",-.968,.903,-.055,6)
    put(sink,"valley_props/wash_bottle",.117,.903,-.094,18)
    put(sink,"lunch_room/dish_drain",-.361,.903,.105)
    r.add("kitchen_paper","valley_props/paper_towel_dispenser",4.338,-13.757,y=1.205)
    counter = r.add("service","valley_props/shopbench",3.284,-8.808,180,
                    solid=("wood",2.45,.9,.82))
    put(counter,"lunch_room/counter_stock",-.603,.90,.114)
    put(counter,"homestead/pots",.741,.90,.03)
    put(counter,"valley_props/chipped_ceramic_mug",.181,.90,-.157,24)
    table = r.add("butcher","valley_props/shopbench",-.019,-13.281,solid=("wood",2.45,.9,.82))
    put(table,"homestead/pots",-.779,.9,-.088,8)
    put(table,"homestead/stockpot",.074,.9,.075,-14)
    put(table,"merchants/paper_bag",.656,.9,.122,-28)
    put(table,"merchants/paper_bag",.927,.9,-.014,13)
    r.add("skillets","main_street/kitchen_rack",.023,-13.577,y=1.627)
    r.add("icebox","valley_props/fridge",4.404,-10.187,-90,solid=("metal",.752,1.8,.78,.034))
    stove = r.add("range","valley_props/stove",4.42,-11.246,-90,y=-.0185,
                  solid=("metal",.761,.9445,.649))
    stove["center"][1]+=.0185
    stove["flue"] = r.ceiling+.0185
    put(stove,"lunch_room/cook_pot",-.162,.963,.112)
    r.add("locker","valley_props/steel_locker",-1.472,-11.811,90,solid=("metal",.9,1.95,.58,.041))
    r.post("orders",-1.784,-9.049,90,y=1.32,cards=[["JUNIPER", "LINEN  ORDER", "APR  17"]])
    for x,z in ((.178,-9.607),(.277,-12.122),(3.249,-9.866),(3.261,-12.32)):
        r.light(x,z,shadow=z==-12.32)


def stock(r):
    for key,x,z,a in (("cartons",-4.427,-10.415,90),("reserve",-3.354,-13.373,0)):
        f = r.add(key,"valley_props/shelf_metal",x,z,a,solid=("metal",1.964,2,.627))
        put(f,"market/case_pack",-.428,1.9435,.02,8)
        if key=="reserve":
            put(f,"market/case_pack",.388,1.9435,-.022,-4)
    r.add("cart","valley_props/stepladder",-2.537,-12.246,36,solid=("metal",.576,1.55,.913,-.026))
    r.add("orchard","market/orchard",-4.089,-8.793,-8,solid=("wood",.674,.316,.484))
    r.post("bills",-3.008,-8.345,180,y=1.423,cards=[["JUNIPER", "DRY  GOODS", "731 B"]])
    r.light(-3.36,-10.195,yaw=90,shadow=True)
    r.light(-3.67,-12.322)


def banquet(r):
    # Late banquet service. One cloth cleared. The back counter holds
    # residents' papers, the check-in radio and the last of the cups.
    for i,x in enumerate((-1.134,2.612)):
        table = r.add(f"line_{i}","joinery/trestle",x,-3.553,
                      solid=("wood",.94,.756,3.42))
        for j in range(4):
            z = 1.228-.817*j
            for s in (-1,1):
                if (i,j,s)!=(1,3,-1):
                    r.add(f"seat_{i}_{j}_{s}","lunch_room/cafe_chair",
                          x+s*(.742+.095*r.rng.random()),z-3.553+r.rng.uniform(-.044,.044),
                          -90*s+r.rng.randint(-6,6),solid=("metal",.438,.837,.472,-.039))
                if i==0 and (j,s) not in ((1,1),(3,-1)):
                    put(table,"homestead/place",s*.268,.7587,z+.011,90*s)
            if (i,j)==(1,1):
                put(table,"homestead/loose_pages",.182,.756,z,-12)
                put(table,"valley_props/chipped_ceramic_mug",-.167,.756,z+.06,15)
            if j in (0,2):
                put(table,"lunch_room/napkins",0,.756,z-.216,90)
        if i:
            put(table,"lunch_room/closed_menu",.062,.756,-1.034,-12)
            put(table,"homestead/pots",-.062,.756,1.452)
        r.light(x,-2.327,warm=True,shadow=True)
        r.light(x,-4.687,warm=True)
    r.add("still","homestead/landscape",-3.076,-4.885,90,y=1.736)
    r.add("print","homestead/fern",4.815,-3.684,-90,y=1.68)
    r.add("sideboard","main_street/cupboard",4.493,-7.844,-90,solid=("wood",2.645,2.094,.51,.011))
    relief = r.add("relief","valley_props/shopbench",2.73,-7.185,180,
                   solid=("wood",2.45,.9,.82))
    put(relief,"valley_props/portable_radio",.858,.9005,-.106,-12)
    put(relief,"valley_props/torn_shipping_envelope",.505,.902,.197,6)
    put(relief,"homestead/loose_pages",-.034,.9,.172,8)
    put(relief,"main_street/break_room",-.774,.90,-.054,5)
    r.post("bulletin",3.452,-10.174,y=1.729,label="MEAL   RELIEF",
           cards=[["MON", "SOUP", "11 AM"], ["TUE", "BEANS", "12 PM"], ["THU", "RICE", "11 AM"], ["FRI", "SOUP", "12 PM"]])
    r.add("visit","lunch_room/cafe_chair",2.944,-8.196,-12,solid=("wood",.442,.837,.49,-.039))
    r.add("wait","valley_props/bench",-2.715,-6.695,90,solid=("wood",1.8,.87,.568,-.019))
    r.post("calendar",-3.077,-6.793,90,y=1.606,cards=[["JUNIPER", "HALL  HIRE", "JUNE  1"]])
    for x,z in ((.686,-1.03),(.657,-4.774),(-1.367,-7.301),(2.606,-7.321),(.243,-9.216)):
        r.light(x,z,shadow=z in (-7.321,-9.216))


def office(r):
    desk = r.add("ledger","kit/office_desk",-3.03,-13.2,solid=("metal",2,.7875,.9472))
    put(desk,"homestead/loose_pages",-.078,.788,.177,-16)
    put(desk,"valley_props/portable_radio",.624,.788,-.271,14)
    put(desk,"main_street/coffee",-.691,.788,.236,25)
    put(desk,"valley_props/torn_shipping_envelope",.526,.79,.189,-6)
    r.add("swivel","parlor/mid_century_lounge_chair",-3.387,-12.149,177,
          solid=("wood",.862,1.045,.896))
    r.add("filing","valley_props/steel_locker_damaged",-.166,-13.073,-90,
          solid=("metal",.9,1.95,.58,.041))
    r.add("coats","homestead/pegboard",-4.815,-11.146,90,y=1.95)
    r.add("picture","homestead/sorrel",-4.817,-13.046,90,y=1.715)
    r.post("duty",-3.03,-13.757,y=1.694,label="JUNIPER   /   VOLUNTEERS",
           cards=[["LEE", "PREP", "8 AM"], ["COLE", "HALL", "10 AM"], ["BELL", "BREAD", "9 AM"], ["JUNE", "WASH", "1 PM"]])
    r.add("visitor","lunch_room/cafe_chair",-3.055,-10.852,159,solid=("wood",.442,.837,.49,-.039))
    r.light(-2.208,-11.431,shadow=True)
    r.light(-3.821,-12.768,warm=True)


def washroom(r):
    for i,z in enumerate((-11.17,-12.898)):
        r.add(f"wc_{i}","joinery/wc",4.394,z,-90,solid=("concrete",.461,.827,.795))
    r.add("stalls","joinery/partition",3.835,-12.034,-90,solid=("metal",.044,1.935,1.941))
    r.add("lavatory","joinery/basin",.622,-12.529,90,solid=("concrete",1.633,.901,.593))
    r.add("towel","valley_props/paper_towel_dispenser",.326,-11.303,90,y=1.264)
    r.add("soap","valley_props/wash_bottle",.492,-12.507,90,y=.902)
    r.post("cleaning",1.865,-13.756,y=1.513,cards=[["JUNIPER","HALL   CHECK","2 PM"]])
    r.light(1.473,-12.379,yaw=90,shadow=True)
    r.light(3.698,-11.298)
    r.light(3.697,-12.739)


RECIPES = dict(dining=dining, kitchen=kitchen, stock=stock, banquet=banquet, office=office, wc=washroom)


def check_top(f, bounds):
    if f["asset"]=="main_street/lunch_counter":
        if f.get("terminal") != [-.19,1.41,1.32] or ["main_street/point_of_sale",0,.06,0,0] not in f["stock"]:
            raise ValueError("till screen mismatch")
        # The register in main_street shares its .985 datum with the market.
        parts._check_stock(dict(f,asset="main_street/script_counter"),bounds)
        return
    if f["asset"] not in TABLES:
        if f["asset"] in BUILT:
            if f["stock"]:
                raise ValueError("unexpected washroom stock")
        else:
            stock_check(f,bounds)
        return
    height,half,depth = TABLES[f["asset"]]
    occupied = []
    for asset,x,y,z,a in f["stock"]:
        lo,hi = bounds[asset]
        if not all(map(isfinite,(x,y,z,a))) or abs(y+lo[1]-height)>.0015:
            raise ValueError(f"unsupported {asset} on {f['id']}")
        corners = [parts._point(dict(yaw=a,at=[x,y,z]),p[0],q[2]) for p in (lo,hi) for q in (lo,hi)]
        u,v = zip(*corners)
        ext = min(u),min(v),max(u),max(v)
        if not inside(ext,[-half,-depth,half,depth]) or (
                f["asset"]=="lunch_room/two_top" and max(hypot(*c) for c in corners)>half):
            raise ValueError(f"table overhang {asset} on {f['id']}")
        if any(parts._intersects(ext,other) for other in occupied):
            raise ValueError(f"clashing {asset} on {f['id']}")
        occupied.append(ext)


def validate(plan):
    rooms = {r["id"]:r for r in plan["rooms"] if r["reachable"]}
    if {key:r["use"] for key,r in rooms.items()} != USES or plan["archetype"]!="lunch_room/1":
        raise ValueError("unqualified lunch program")
    levels = {f["id"]:f for f in plan["floors"]}
    fixtures = {f["id"]:f for f in plan["fixtures"]}
    if len(fixtures)!=len(plan["fixtures"]) or {f["room"] for f in fixtures.values()}!=RECIPES.keys():
        raise ValueError("incomplete lunch installation")
    expected = [socket(f) for f in fixtures.values() if f["id"] in ("ledger","cartons","pantry")]
    if plan["searches"]!=expected or len(expected)!=3 or plan["loot_table"]!="food_supply":
        raise ValueError("incorrect Juniper search")
    bounds = parts._sources()
    solids = {}
    for key,f in fixtures.items():
        room = rooms[f["room"]]
        level = levels[room["floor"]]
        x,y,z = f["at"]
        v = y-level["y"]
        rect = room["rect"]
        if not (rect[0]<=x<=rect[2] and rect[1]<=z<=rect[3] and -.019<=v<level["clear"]):
            raise ValueError(f"{key} outside floor")
        if "ceiling" in f and abs(f["ceiling"]-level["y"]-level["clear"])>.00001:
            raise ValueError("detached lighting rod")
        if f["asset"]=="joinery/trestle" and key not in {"line_0","line_1"}:
            raise ValueError("invalid trestle installation")
        if f["asset"]=="valley_props/stove" and abs(f["flue"]+v-level["clear"])>.001:
            raise ValueError("disconnected stove extraction")
        if f["asset"]=="valley_props/kitchen_counter" and not any(
                stock[:4]==["valley_props/coffee_maker",-.968,.903,-.055] for stock in f["stock"]):
            raise ValueError("counter outlet without appliance")
        check_top(f,bounds)
        if "size" in f:
            ext = parts._bounds(f)
            if not inside(ext,rect):
                raise ValueError(f"oversize {key}")
            solids[key] = (room["floor"],ext)
    for a,b in combinations(solids,2):
        if solids[a][0]==solids[b][0] and parts._intersects(solids[a][1],solids[b][1]):
            raise ValueError(f"{a} intersects {b}")
    keep = [("stair apron","street",[-3.08,-2.04,4.82,-.30]),
            ("server","street",[-2.958,-7.31,-1.901,-2.064]),
            ("aisle","street",[.169,-10.91,1.538,-2.04]),
            ("stock","street",[-3.686,-10.768,1.514,-9.623]),
            ("banquet aisle","salon",[.167,-9.11,1.312,-.71]),
            ("landing","salon",[-3.169,-9.865,1.967,-8.432])]
    for o in plan["openings"]:
        if o["kind"] in ("door","passage"):
            x,_,z = o["at"]
            w = o["width"]/2+.074
            reach = 1.48 if o["state"]=="operable" else .804
            sx,sz = (reach,w) if o["wall"]=="east" else (w,reach)
            keep.append((o["id"],o["floor"],[x-sx,z-sz,x+sx,z+sz]))
    for s in plan["searches"]:
        x,z = s["stand"]
        box = [x-.372,z-.372,x+.372,z+.372]
        if not inside(box,rooms[s["room"]]["rect"]):
            raise ValueError("search outside room")
        keep.append(("stance "+s["id"],rooms[s["room"]]["floor"],box))
    for name,floor,rect in keep:
        for key,(level,solid) in solids.items():
            if level==floor and parts._intersects(solid,rect):
                raise ValueError(f"{key} blocks {name}")


def fit(plan):
    trial = dict(plan,notices=[],fixtures=[],searches=[],loot_table="food_supply")
    for room in trial["rooms"]:
        if room["id"] in RECIPES:
            RECIPES[room["id"]](LevelRoom(trial,room))
    validate(trial)
    plan.update(notices=trial["notices"],fixtures=trial["fixtures"],searches=trial["searches"],loot_table=trial["loot_table"])
