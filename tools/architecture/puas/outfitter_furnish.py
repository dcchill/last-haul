"""Ashby display and support schedule in the building's finished-floor frame."""
from itertools import combinations
from .city_furnish import inside, parts, put, socket
from .lunch_furnish import LevelRoom, check_top
from .plan import require


def sales(r):
    # The suspended stock model is lashed to the pulleys in outfitter_build.
    # Unlike the window cabinet its collision belongs to that assembly.
    r.add("sample","joinery/boat",.14,-2.951,y=2.433)
    r.add("fly_box","joinery/fly_case",3.247,-.745,180,solid=("wood",1.785,1.32,.812))
    till = r.add("till","main_street/lunch_counter",-.242,-5.142,-90,kind="checkout",
                 solid=("wood",1.153,1.045,4.643))
    till.update(terminal=[-.19,1.41,1.32],operator=[-1.562,-6.423])
    put(till,"main_street/point_of_sale",0,.060,0)
    put(till,"homestead/loose_pages",-.141,1.045,-.126,-9)
    put(till,"main_street/coffee",.263,1.045,-.414,27)
    put(till,"merchants/paper_bag",.021,1.045,-2.037,-21)
    put(till,"merchants/supply_carton",-.159,1.045,-1.566,12)
    put(till,"valley_props/torn_shipping_envelope",-.098,1.047,-.873,7)
    r.add("clock","lunch_room/wall_clock",1.452,-8.057,y=2.31)
    r.add("wait","valley_props/bench",3.941,-2.941,-90,solid=("wood",1.8,.87,.568,-.019))
    r.add("bank","homestead/landscape",4.286,-2.828,-90,y=1.727)
    r.add("papers","valley_props/papers_caught_against_obstacles",1.564,-6.663,12,y=.0014)
    for x,z in ((-.81,-1.243),(2.843,-1.433),(2.95,-5.845),(-.166,-6.907)):
        r.light(x,z,shadow=x==2.95)
    for x in (-1.642,.051,1.536):
        r.light(x,-5.142,warm=True,shadow=x==.051)


def receiving(r):
    for key,x,z,a in (("cartons",-1.778,-11.811,0),("returned",-2.435,-8.646,180)):
        f = r.add(key,"valley_props/shelf_metal",x,z,a,solid=("metal",1.964,2,.627))
        put(f,"market/case_pack",-.428,1.9435,.02,8)
        if key=="cartons":
            put(f,"merchants/supply_carton",.512,1.9435,.05,-11)
    r.add("packed","valley_props/crate",1.575,-11.589,-3,solid=("wood",1.213,1.195,1.042))
    r.add("skids","valley_props/pallet_stack",.106,-11.578,5,solid=("wood",1.21,.7,1.012))
    r.add("steps","valley_props/stepladder",3.609,-11.506,-39,solid=("metal",.576,1.55,.913,-.026))
    r.add("locker","valley_props/steel_locker",-.903,-8.545,180,solid=("metal",.9,1.95,.58,.041))
    r.add("meter","valley_props/electrical_box",4.149,-10.263,-90,y=1.321)
    for x in (-2.619,.464,3.028):
        r.light(x,-10.215,yaw=90,shadow=x==-2.619)


def landing(r):
    r.add("stair_print","homestead/fern",-4.286,-9.413,90,y=1.615)
    r.add("perch","lunch_room/cafe_chair",-3.541,-11.723,11,solid=("wood",.442,.837,.49,-.039))
    r.light(-3.532,-10.489,yaw=90)


def repair(r):
    r.add("tools","valley_props/tool_chest",-2.281,-5.27,90,solid=("metal",1.133,1.238,.587,.0245))
    r.add("clamps","valley_props/industrial_workbench",-2.177,-6.914,90,solid=("metal",1.81,1.90,.78))
    for i,(x,z,yaw) in enumerate(((-2.181,-2.793,90),(-.853,-11.718,0))):
        bench = r.add(f"bench_{i}","valley_props/shopbench",x,z,yaw,solid=("wood",2.45,.9,.82))
        if i:
            put(bench,"valley_props/bench_grinder",-.845,.8995,.215)
            put(bench,"valley_props/tool_box",.436,.9006,-.107,-8)
        else:
            put(bench,"valley_props/wash_bottle",-.942,.9,-.201,10)
            put(bench,"valley_props/open_paint_tin",-.694,.9,-.188)
            put(bench,"valley_props/chipped_ceramic_mug",.973,.9,-.18,-6)
    r.add("cable","valley_props/coiled_extension_cord",-2.234,-10.774,24,y=.0026)
    r.add("peg","homestead/pegboard",.731,-4.058,-90,y=1.784)
    for z in (-2.006,-5.144,-8.894,-11.184):
        r.light(-.956,z,shadow=z==-5.144)


def office(r):
    desk = r.add("ledger","kit/office_desk",2.562,-11.644,solid=("metal",2,.7875,.9472))
    put(desk,"homestead/loose_pages",-.078,.788,.177,-16)
    put(desk,"valley_props/portable_radio",.624,.788,-.271,14)
    put(desk,"main_street/coffee",-.691,.788,.236,25)
    put(desk,"valley_props/torn_shipping_envelope",.526,.79,.189,-6)
    r.add("manager","valley_props/chair",2.206,-10.581,171,solid=("wood",.534,.982,.598,-.008))
    r.add("filing","valley_props/steel_locker_damaged",3.953,-8.306,-90,solid=("metal",.9,1.95,.58,.041))
    r.add("guest","parlor/mid_century_lounge_chair",3.653,-9.295,-81,solid=("wood",.862,1.045,.896))
    r.add("picture","homestead/sorrel",4.283,-9.613,-90,y=1.691)
    r.light(2.463,-9.605,shadow=True)
    r.light(1.841,-11.469,warm=True)


def wash(r):
    r.add("wc","joinery/wc",1.742,-7.142,solid=("concrete",.461,.827,.795))
    r.add("basin","joinery/basin",3.998,-5.984,-90,solid=("concrete",1.633,.901,.593))
    r.add("soap","valley_props/wash_bottle",4.119,-5.989,-90,y=.902)
    r.add("towel","valley_props/paper_towel_dispenser",4.284,-4.757,-90,y=1.232)
    r.light(2.713,-5.947,yaw=90,shadow=True)


def stock(r):
    rack = r.add("backstock_0","valley_props/shelf_metal",2.409,-3.765,
                 solid=("metal",1.964,2,.627))
    put(rack,"valley_props/tool_box",-.437,1.9441,.008,3)
    put(rack,"merchants/supply_carton",.546,1.9435,.003,-8)
    # Returned reels at one end of the tying bench, the vise on the other end.
    bench=r.add("tying","valley_props/shopbench",3.799,-1.719,-90,solid=("wood",2.45,.90,.82))
    put(bench,"valley_props/chipped_ceramic_mug",-.939,.90,-.182,102)
    put(bench,"merchants/supply_carton",.871,.90,-.089,-11)
    put(bench,"valley_props/discarded_disposable_glove",.659,.902,.228,15)
    r.add("tying_stool","lunch_room/stool",2.951,-1.139,38,solid=("metal",.374,.793,.374))
    r.add("spool","valley_props/cable_spool_unwound",1.375,-.847,151,
          solid=("wood",.568,.442,.568))
    r.light(2.535,-2.13,shadow=True)


FITS = dict(sales=sales,receiving=receiving,repair=repair,office=office,stock=stock,
            wash=wash,landing=landing)


def tools(f):
    require(f["asset"]=="valley_props/tool_chest" and f["kind"]=="tool_chest","wrong tool cabinet")
    u,v = parts._point(f,0,.318)
    return dict(id=f["id"],fixture=f["id"],room=f["room"],kind=f["kind"],role="issue",
        at=[u,round(f["at"][1]+.85057,6),v],yaw=f["yaw"],size=[.63,.128,.10],stand=parts._point(f,0,1.238))


def check(p):
    fixtures = {f["id"]:f for f in p["fixtures"]}
    rooms = {r["id"]:r for r in p["rooms"] if r["reachable"]}
    levels = {s["id"]:s for s in p["floors"]}
    require(p["archetype"]=="counter_shop/1" and p["access"]=="full" and
            rooms.keys()==FITS.keys()|{"hall"} and len(fixtures)==len(p["fixtures"])
            and {f["room"] for f in fixtures.values()}==FITS.keys(),"invalid outfitter program")
    require(p["loot_table"]=="tool_cabinet" and p["searches"]==[socket(fixtures["cartons"]),
            socket(fixtures["ledger"]),tools(fixtures["tools"])],"incorrect compartment")
    require(fixtures["till"].get("operator")==[-1.562,-6.423],"inaccessible register")
    keep = [("street","shop aisle",[2.308,-10.41,3.593,-2.551]),
            ("street","entry",[.496,-3.911,2.224,-.3]),
            ("street","hall",[-3.72,-1.894,2.221,-.417]),
            ("street","register",[-2.147,-7.124,3.201,-5.883]),
            ("street","freight",[-3.196,-10.623,3.519,-9.292]),
            ("loft","stair",[-4.30,-8.061,-2.82,-.3]),
            ("loft","landing",[-3.962,-9.643,2.458,-8.345]),
            ("loft","shop",[-1.512,-10.484,-.227,-1.26])]
    for s in p["searches"]:
        x,z=s["stand"]
        room=rooms[s["room"]]
        keep.append((room["floor"],s["id"],[x-.392,z-.392,x+.392,z+.392]))
        require(inside(keep[-1][-1],room["rect"]),"stance beyond walls")
    for o in p["openings"]:
        if o["kind"] in ("door","passage"):
            x,_,z=o["at"]
            a,b=o["width"]/2+.027,1.45 if o["state"]=="operable" else .741
            if o["wall"] in ("west","east"):
                a,b=b,a
            keep.append((o["floor"],o["id"],[x-a,z-b,x+a,z+b]))
    require(fixtures["tying"]["asset"]=="valley_props/shopbench"
            and fixtures["tying"]["room"]=="stock","lost fly bench")
    solids={"parts_case":("street",[-1.6395,-8.008,1.0055,-7.498])}
    bounds = parts._sources()
    for key,f in fixtures.items():
        x,y,z = f["at"]
        room = rooms[f["room"]]
        level = levels[room["floor"]]
        require(inside([x-.001,z-.001,x+.001,z+.001],room["rect"]) and
                0<=y-level["y"]<level["clear"],"misplaced fitting "+key)
        if "ceiling" in f:
            require(abs(f["ceiling"]-level["y"]-level["clear"])<.001,"detached light")
        if f["asset"].startswith("joinery/"):
            require({"sample":"boat","fly_box":"fly_case","wc":"wc","basin":"basin"}.get(key)==
                    f["asset"].split("/")[1] and not f["stock"],"invalid joinery")
        else:
            check_top(f,bounds)
        if "size" in f:
            rect=parts._bounds(f)
            require(inside(rect,room["rect"]),"oversize "+key)
            solids[key]=room["floor"],rect
    for a,b in combinations(solids,2):
        require(solids[a][0]!=solids[b][0] or not parts._intersects(solids[a][1],solids[b][1]),
                f"{a} intersects {b}")
    for floor,name,rect in keep:
        for key,(where,ext) in solids.items():
            require(floor!=where or not parts._intersects(rect,ext),f"{key} blocks {name}")


def fit(p):
    trial = dict(p,fixtures=[],searches=[],loot_table="tool_cabinet")
    for room in trial["rooms"]:
        if room["id"] in FITS:
            FITS[room["id"]](LevelRoom(trial,room))
    trial["searches"].append(tools(next(f for f in trial["fixtures"] if f["id"]=="tools")))
    check(trial)
    p.update(fixtures=trial["fixtures"],searches=trial["searches"],loot_table=trial["loot_table"])
