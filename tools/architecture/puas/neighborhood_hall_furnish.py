"""Programs and measured storage for the association hall."""
from itertools import combinations

from .city_furnish import inside, parts, put, stock_check
from .lunch_furnish import LevelRoom

PULLS = {
    "dispatch": ("ward_register", "service", -.59, .755, .43, .44, .152),
    "coats": ("coat_rail", "personal", .453, .251, .32, .41, .184),
    "ledgers": ("ward_archive", "records", .407, .964, .306, .443, .221),
}


def socket(f):
    asset,role,x,y,z,w,h = PULLS[f["id"]]
    if f["asset"] != "joinery/"+asset:
        raise ValueError("unknown hall storage")
    u,v = parts._point(f,x,z)
    return dict(id=f["id"], fixture=f["id"], room=f["room"], kind=f["kind"], yaw=f["yaw"],
                at=[u,round(f["at"][1]+y,5),v], stand=parts._point(f,x,z+.91), size=[w,h,.1],role=role)


def register(r):
    desk = r.add("dispatch","joinery/ward_register",-2.995,-3.171,kind="desk",
                 solid=("wood",1.92,.934,.78))
    desk.update(terminal=[.246,1.257,.105], operator=[-2.749,-1.873])
    r.add("notices","joinery/ward_board",-3.024,-3.656,y=1.978)
    r.add("rug","main_street/entry_mat",-.316,-2.006)
    r.add("route","homestead/landscape",1.997,-3.657,y=1.88)
    r.light(-2.958,-2.452,warm=True,shadow=True)
    r.light(1.818,-1.895,warm=True)


def cloak(r):
    r.add("coats","joinery/coat_rail",5.896,-1.745,-90,kind="dresser",solid=("wood",2.195,1.869,.625))
    r.light(4.813,-1.932)


def assembly(r):
    for i in range(r.plan["hall"]["rows"]):
        for side in (-1,1):
            r.add(f"row_{i}_{side}","joinery/ward_seat",-.54+1.849*side,-5.145-1.149*i,180,
                  solid=("wood",1.958,.963,.601))
    r.add("rostrum","joinery/lectern",-.472,-10.211,kind="lectern",solid=("wood",.877,1.265,.592))
    r.add("banner","joinery/ward_board",-.472,-11.397,y=2.184)
    r.add("hearing","valley_props/chair",-2.779,-10.756,14,solid=("wood",.534,.982,.598,-.008))
    r.add("seat","valley_props/chair",1.694,-10.712,-17,solid=("wood",.534,.982,.598,-.008))
    r.add("heater","homestead/standard",-4.061,-10.916)
    r.add("time","lunch_room/wall_clock",-4.422,-7.213,90,y=2.244)
    r.add("hatch","joinery/hatch",3.054,-7.014,-90)
    for x in (-2.51,1.427):
        for z in (-5.041,-7.362,-9.713):
            r.light(x,z,warm=True,shadow=z==-9.713)


def committee(r):
    r.add("council","joinery/ward_table",-.898,-5.688,solid=("wood",1.59,.782,4.124))
    for side in (-1,1):
        for i in range(4):
            x = -.898+side*(1.214+i*.019)
            z = -4.171-.99*i
            r.add(f"member_{i}_{side}","valley_props/chair",x,z,-90*side+.97*i,
                  solid=("wood",.534,.982,.598,-.008))
    r.add("president","valley_props/chair",-.889,-8.196,5,solid=("wood",.534,.982,.598,-.008))
    r.add("minutes","joinery/ward_board",-.724,-11.397,y=1.939)
    r.add("portrait","homestead/landscape",-4.425,-4.86,90,y=1.963)
    r.add("seal","homestead/sorrel",-4.425,-7.267,90,y=1.964)
    r.add("console","homestead/reading",-.905,-1.068,solid=("wood",1.098,.44,.598))
    for z in (-2.415,-5.016,-7.382,-9.911):
        r.light(-.901,z,warm=True,shadow=z==-5.016)


def archive(r):
    r.add("ledgers","joinery/ward_archive",5.889,-9.533,-90,kind="dresser",solid=("wood",2.19,2.13,.592))
    desk = r.add("seals","kit/office_desk",5.684,-6.788,-90,solid=("metal",2,.7875,.9472))
    put(desk,"valley_props/portable_radio",.694,.788,-.207,11)
    put(desk,"homestead/loose_pages",.116,.7875,.114,26)
    put(desk,"valley_props/chipped_ceramic_mug",-.637,.7875,.143,-15)
    r.add("archives","joinery/ward_board",4.239,-11.397,y=1.886)
    r.light(4.559,-7.234)
    r.light(4.336,-9.631,shadow=True)


def reading(r):
    for i,z in enumerate((-1.258,-4.088)):
        r.add(f"guest_{i}","parlor/mid_century_lounge_chair",5.577,z,-118+53*i,
              solid=("wood",.862,1.045,.896))
    r.add("folio","homestead/reading",5.808,-2.677,-90,solid=("wood",1.098,.44,.598))
    r.add("ferns","homestead/fern",6.235,-2.681,-90,y=1.713)
    r.light(4.738,-2.227,warm=True,shadow=True)


LAYOUT = dict(foyer=register, cloak=cloak, assembly=assembly, committee=committee, archive=archive, reading=reading)


def validate(p):
    fixtures = {f["id"]:f for f in p["fixtures"]}
    levels = {f["id"]:f for f in p["floors"]}
    rooms = {r["id"]:r for r in p["rooms"] if r["reachable"]}
    if len(fixtures)!=len(p["fixtures"]) or set(rooms)!=set(LAYOUT)|{"hall","gallery"}:
        raise ValueError("unqualified hall program")
    if p["searches"] != [socket(fixtures[k]) for k in PULLS]:
        raise ValueError("detached hall storage")
    keep = [("street","entry",[-1.396,-3.95,.749,-1.371]),
            ("street","center",[-1.274,-9.59,.281,-3.93]),
            ("street","foyer",[-4.65,-2.154,-.933,-.538]),
            ("upper","landing",[-4.71,-10.936,4.98,-8.911]),
            ("upper","reader",[-2.757,-3.404,3.512,-1.732])]
    for s in p["searches"]:
        x,z = s["stand"]
        dest = rooms[s["room"]]
        area = [x-.393,z-.393,x+.393,z+.393]
        if not inside(area,dest["rect"]):
            raise ValueError("misplaced search stance")
        keep.append((dest["floor"], s["id"],area))
    solids = {}
    sources = parts._sources()
    for key,f in fixtures.items():
        room = rooms[f["room"]]
        level = levels[room["floor"]]
        x,y,z = f["at"]
        if not inside([x-.001,z-.001,x+.001,z+.001], room["rect"]) or not 0 <= y-level["y"] < level["clear"]:
            raise ValueError(f"{key} outside room")
        if not f["asset"].startswith("joinery/"):
            stock_check(f,sources)
        if "size" in f:
            area = parts._bounds(f)
            if not inside(area,room["rect"]):
                raise ValueError(f"{key} crosses partition")
            solids[key] = (room["floor"],area)
    for a,b in combinations(solids,2):
        if solids[a][0] == solids[b][0] and parts._intersects(solids[a][1],solids[b][1]):
            raise ValueError(f"{a} and {b} overlap")
    for level,route,rect in keep:
        for key,(floor,area) in solids.items():
            if floor==level and parts._intersects(rect,area):
                raise ValueError(f"{key} blocks {route}")


def fit(p):
    trial = dict(p,fixtures=[],searches=[])
    for spec in p["rooms"]:
        if spec["id"] in LAYOUT:
            LAYOUT[spec["id"]](LevelRoom(trial,spec))
    trial["searches"] = [socket(f) for f in trial["fixtures"] if f["id"] in PULLS]
    validate(trial)
    p.update(fixtures=trial["fixtures"],searches=trial["searches"])
