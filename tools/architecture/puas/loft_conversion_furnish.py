"""Shop, raw stock, goods handling and second-floor design lease, in finished floor coordinates."""
from itertools import combinations

from .city_furnish import parts, stock_check, inside, put
from .lunch_furnish import LevelRoom


def shipper(r):
    desk = r.add("depot","joinery/warehouse_desk",-3.49,-5.982,kind="desk",solid=("wood",3.274,1.014,.949))
    desk.update(terminal=[-.543,1.328,.09],operator=[-4.033,-4.628])
    r.add("queue","valley_props/bench",-8.626,-4.131,90,solid=("wood",1.8,.87,.568,-.018))
    r.add("approach","main_street/entry_mat",-5.576,-1.527)
    r.add("schedule","lunch_room/wall_clock",-2.588,-6.893,y=2.118)
    r.add("bundles","valley_props/papers_caught_against_obstacles",-2.883,-4.315,17,y=.003)
    r.add("lockup","valley_props/steel_locker",-.561,-5.83,-90,solid=("metal",.9,1.95,.582,.041))
    r.add("radio","valley_props/portable_radio",-2.363,-6.072,-12,y=1.014)
    for x in (-6.656,-2.566):
        for z in (-1.528,-4.997):
            r.light(x,z,warm=True,shadow=x==-2.566 and z<-2)


def workroom(r):
    r.add("press","joinery/press",2.611,-7.678,90,solid=("metal",3.182,1.917,2.228))
    r.add("colors","joinery/drum",1.193,-4.194,solid=("metal",1.726,1.119,1.249))
    r.add("tint","joinery/pattern_table",8.697,-6.957,-90,solid=("wood",3.459,.975,1.799))
    r.add("drive","valley_props/electrical_box",.094,-7.83,90,y=1.282)
    r.add("safety","valley_props/lockout_station",.017,-8.803,90,y=1.25)
    r.add("tools","valley_props/tool_chest",1.244,-13.876,solid=("metal",1.133,1.238,.587,.0245))
    r.add("copper","valley_props/industrial_workbench",2.851,-13.834,solid=("metal",1.81,1.9,.78))
    sink=r.add("ink","valley_props/kitchen_counter",10.486,-11.793,-90,solid=("wood",2.43,.903,.696,.022))
    put(sink,"valley_props/wash_bottle",.124,.903,-.093)
    put(sink,"valley_props/open_paint_tin",.791,.903,.125)
    r.add("dry","valley_props/paper_towel_dispenser",10.881,-10.202,-90,y=1.18)
    r.add("carrier","valley_props/pallet_stack",8.528,-2.133,9,solid=("wood",1.21,.7,1.012))
    r.add("return","valley_props/crate",9.871,-2.601,-4,solid=("wood",1.213,1.195,1.042))
    r.add("binders","joinery/racking",8.303,-13.716,solid=("metal",2.866,2.087,.953))
    r.add("heater","valley_props/steel_locker_damaged",10.531,-4.19,-90,solid=("metal",.9,1.95,.582,.041))
    for x in (2.624,7.953):
        for z in (-1.978,-5.652,-8.53,-12.399):
            r.light(x,z,shadow=x<5 and z==-8.53)


def stores(r):
    for i in range(2):
        r.add("stock_"+str(i),"joinery/racking",-8.451,-9.281-3.141*i,90,
              solid=("metal",2.866,2.087,.953))
    r.add("returns","valley_props/stepladder",-6.623,-13.375,-35,solid=("metal",.585,1.55,.923,-.026))
    r.add("staging","valley_props/crate",-1.443,-8.364,2,solid=("wood",1.213,1.195,1.042))
    r.add("plates","joinery/racking",-1.863,-13.704,solid=("metal",2.866,2.087,.953))
    r.add("cans","joinery/drum",-1.557,-10.963,solid=("metal",1.726,1.119,1.249))
    for z in (-8.517,-12.16):
        for x in (-6.621,-2.714):
            r.light(x,z)


def loading(r):
    d=r.plan["depth"]
    for s in (-1,1):
        for i in range(r.plan["depot"]["banks"]):
            r.add(f"bin_{s}_{i}","joinery/racking",s*10.336,-17.237-3.141*i,-90*s,
                  solid=("metal",2.866,2.087,.953))
        for i in range(4):
            r.add(f"inbound_{s}_{i}","valley_props/crate",s*(6.411+i%2*1.369),-20.967-1.284*(i//2),
                  -2+s*(3-i),solid=("wood",1.213,1.195,1.042))
        r.add(f"raw_{s}","joinery/drum",s*2.15,-18.69,180,solid=("metal",1.726,1.119,1.249))
        r.add(f"pack_{s}","valley_props/pallet_stack",s*3.417,-d+1.205,4*s,solid=("wood",1.21,.7,1.012))
    r.add("standby","valley_props/generator",7.03,-d+1.331,-6,y=-.0015,solid=("metal",2.337,1.679,1.264))
    r.add("lead","valley_props/cable_spool_unwound",8.926,-d+1.664,162,solid=("wood",.568,.442,.568))
    r.add("case","valley_props/industrial_workbench",-1.107,-15.031,180,solid=("metal",1.81,1.9,.78))
    r.add("power","valley_props/electrical_box",1.16,-14.645,180,y=1.281)
    for x in (-7.116,0,7.121):
        for i in range(3):
            z=-14.6-(i+.51)*(d-14.6)/3
            r.light(x,z,shadow=x==0 and i==1)


def drafting(r):
    from .workshop_furnish import casework
    for i,x in enumerate((-6.91,-1.929)):
        for j,z in enumerate((-3.697,-8.459)):
            if i==1 and j==1 and r.plan["depot"]["lease"]=="survey":
                r.add("survey_desk","joinery/racking",-.031,-8.64,-90,solid=("metal",2.866,2.087,.953))
                continue
            r.add(f"draw_{i}_{j}","joinery/pattern_table",x,z,90 if i else -90,
                  solid=("wood",3.459,.975,1.799))
            r.add(f"draft_stool_{i}_{j}","lunch_room/stool",x+(1.334 if not i else -1.334),z+.29,
                  solid=("metal",.374,.793,.374))
    r.add("drawers","joinery/racking",-5.894,-13.671,solid=("metal",2.866,2.087,.953))
    casework(r,"boards",-1.754,-13.943,0,["PLATES","MOCKUPS","PROOFS","YARDS"])
    r.add("views","homestead/landscape",-8.991,-6.827,90,y=1.875)
    r.add("clock","lunch_room/wall_clock",.903,-6.815,-90,y=1.998)
    for x in (-6.789,-1.782):
        for z in (-1.535,-5.34,-8.609,-12.689):
            r.light(x,z,warm=z<-10,shadow=z==-8.609 and x<-4)


def office(r):
    from .workshop_furnish import casework
    casework(r,"cupboard",3.136,-6.516,0,["BILLS","RENT","LEASES","PAY"])
    desk=r.add("letters","kit/office_desk",5.419,-5.518,solid=("metal",2,.7875,.9472))
    put(desk,"valley_props/portable_radio",.701,.788,-.207,11)
    put(desk,"homestead/loose_pages",-.097,.7875,.114,26)
    put(desk,"valley_props/chipped_ceramic_mug",-.683,.7875,.175,-15)
    r.add("operator","valley_props/chair",4.953,-4.433,157,solid=("wood",.534,.982,.598,-.008))
    r.add("visitor","valley_props/chair",3.618,-4.608,124,solid=("wood",.534,.982,.598,-.008))
    r.add("waiting","valley_props/sofa",10.262,-3.418,-90,y=.002,solid=("wood",2.014,.931,.946,-.013))
    r.add("coffee","homestead/reading",8.86,-3.426,-90,solid=("wood",1.1,.44,.6))
    r.add("reports","homestead/loose_pages",8.877,-3.464,-81,y=.44)
    r.add("rural","homestead/landscape",10.891,-3.416,-90,y=1.741)
    r.add("print","homestead/fern",1.084,-5.697,90,y=1.889)
    r.add("sorrel","homestead/sorrel",10.886,-5.487,-90,y=1.757)
    r.add("standard","homestead/standard",10.274,-1.715,-90,solid=("metal",.368,1.494,.368))
    for x in (3.779,8.242):
        for z in (-2.016,-5.359):
            r.light(x,z,warm=True,shadow=z<-4 and x<5)


def break_room(r):
    for j in range(3):
        r.add("locker_"+str(j),"valley_props/steel_locker",2.279+j*.977,-13.9,
              solid=("metal",.9,1.95,.582,.041))
    sink=r.add("sink","valley_props/kitchen_counter",10.459,-10.321,-90,solid=("wood",2.43,.903,.696,.022))
    put(sink,"valley_props/coffee_maker",-.973,.903,-.108,2)
    put(sink,"valley_props/wash_bottle",.126,.903,-.067)
    put(sink,"lunch_room/dish_drain",.761,.903,.109,7)
    r.add("ice","valley_props/fridge",10.427,-8.445,-90,solid=("metal",.752,1.8,.78,.034))
    r.add("luncheon","homestead/breakfast",4.166,-9.323,13,solid=("wood",1.619,.991,1.666))
    r.add("tray","homestead/plate_shelf",4.15,-7.097,180,y=1.783)
    r.add("peg","homestead/pegboard",1.084,-9.655,90,y=1.772)
    r.add("bench","valley_props/bench",6.484,-13.802,solid=("wood",1.8,.87,.568,-.018))
    for x in (3.715,8.13):
        for z in (-9.113,-12.253):
            r.light(x,z,warm=x<5)


RECIPES=dict(shipper=shipper, workroom=workroom, stores=stores, loading=loading, draft=drafting,
             office=office, **{"break":break_room},landing=lambda r:r.light(-10.043,-12.894,warm=True))
PULLS={"depot":("joinery/warehouse_desk","records",.843,.744,.513,.613,.145),
       "tools":("valley_props/tool_chest","issue",0,.85057,.318,.63,.128),
       "drawers":("joinery/racking","stock",-.631,.463,.533,.792,.192)}


def socket(f):
    asset,role,x,y,z,w,h=PULLS[f["id"]]
    if asset!=f["asset"]:
        raise ValueError("invalid pattern storage")
    u,v=parts._point(f,x,z)
    return dict(id=f["id"],fixture=f["id"],kind=f["kind"],room=f["room"],role=role,
                yaw=f["yaw"],at=[u,round(y+f["at"][1],5),v],size=[w,h,.1],stand=parts._point(f,x,z+.97))


def check(p):
    all_items=p["fixtures"]+p["casework"]
    fs={f["id"]:f for f in all_items}
    levels={f["id"]:f for f in p["floors"]}
    rooms={r["id"]:r for r in p["rooms"] if r["reachable"]}
    if len(fs)!=len(all_items) or set(rooms)!=set(RECIPES)|{"hall"}:
        raise ValueError("unqualified works program")
    if p["loot_table"]!="tool_cabinet" or p["searches"]!=[socket(fs[k]) for k in PULLS]:
        raise ValueError("lost physical handles")
    solids={}
    sources=parts._sources()
    for key,f in fs.items():
        row=rooms[f["room"]]
        floor=row["floor"]
        level=levels[floor]
        x,y,z=f["at"]
        if not inside([x-.001,z-.001,x+.001,z+.001],row["rect"]) or not -.002<=y-level["y"]<level["clear"]:
            raise ValueError(key+" misplaced")
        if not f["asset"].startswith("joinery/"):
            stock_check(f,sources)
        if "size" in f:
            bounds=parts._bounds(f)
            if not inside(bounds,row["rect"]):
                raise ValueError(key+" crosses room wall")
            solids[key]=(floor,bounds)
    for a,b in combinations(solids,2):
        if solids[a][0]==solids[b][0] and parts._intersects(solids[a][1],solids[b][1]):
            raise ValueError(a+" touches "+b)
    keep=[("street","tenant",[-6.371,-3.,-4.654,-.3]),
          ("street","hall",[-9.01,-2.324,-4.18,-1.158]),
          ("street","freight",[-1.012,-p["depth"]+.354,.881,-16.095]),
          ("loft","landing",[-9.002,-12.996,1.212,-11.568]),
          ("loft","cross",[-4.394,-12.22,-3.458,-1.025])]
    for floor in ("street","loft"):
        for x in (-4.741,5.482):
            for z in (-3.398,-6.983,-10.628):
                if floor=="street" and x<0:
                    continue
                keep.append((floor,"post",[x-.207,z-.207,x+.207,z+.207]))
    for o in p["openings"]:
        if o["kind"] in ("door","passage") and o["state"]!="sealed" and o["floor"] in ("street","loft"):
            x,_,z=o["at"]
            a,b=o["width"]/2+.061,.832 if o["state"]=="open" else 1.36
            if o["wall"] in ("east","west"):
                a,b=b,a
            keep.append((o["floor"],o["id"],[x-a,z-b,x+a,z+b]))
    for row in [*p["searches"],dict(room="shipper",id="computer",stand=fs["depot"]["operator"])]:
        x,z=row["stand"]
        rect=[x-.396,z-.396,x+.396,z+.396]
        if not inside(rect,rooms[row["room"]]["rect"]):
            raise ValueError("unsupported search")
        keep.append((rooms[row["room"]]["floor"],row["id"],rect))
    for floor,k,area in keep:
        for key,(level,bounds) in solids.items():
            if floor==level and parts._intersects(area,bounds):
                raise ValueError(key+" blocks "+k)


def fit(p):
    if p["fixtures"] or p["searches"] or p["archetype"]!="loft_conversion/1":
        raise ValueError("wrong fitting program")
    for room in p["rooms"]:
        if room["id"] in RECIPES:
            RECIPES[room["id"]](LevelRoom(p,room))
    p["searches"]=[socket(f) for f in p["fixtures"] if f["id"] in PULLS]
    check(p)
