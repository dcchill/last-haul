"""Narrow-bay assurance offices. Street floor teller hall and a separate surveyor lease."""
from itertools import combinations
from .city_plan import Storey, surveyed, validate, require
from .city_furnish import parts, put, inside, stock_check
from .lunch_furnish import LevelRoom


def offices(p, bays=3, rise=4.48):
    """Fit one public hall below two leases. Keep lift/egress in a rear fire compartment."""
    half, depth = p["width"]/2,p["depth"]
    w, d = round(half-.3,5),round(depth-.3,5)
    pitch = round((p["width"]-.96)/bays,5)
    require(bays in (3,5) and 2.54<=pitch<=3.2 and 20.5<=depth<=24 and 4.34<=rise<=4.85,
            "assurance arcade or return office does not fit")
    axes = [round(i*pitch,5) for i in range(-bays//2+1,bays//2+1)]
    p["bays"] = axes
    p["pitch"] = pitch
    hall = round(-.446*depth,3)
    back = round(4.42-d,4)
    split = round(w-.16-2.92,5)
    p.update(usage="commercial",archetype="counting_house/1",
        construction="Three-part limestone arcade, gridded bronze screens, masonry vault and party walls",
        roof="Copper cresting over a parapet with a glazed lift monitor",
        stairs=[dict(id="shaft",floors=["street","lease","file"],state="sealed",
                     rect=[-w,-d,w,back-.16])],
        lamps=[[-1.033,2.204,.475],[1.033,2.204,.475]],
        loot_table="office_desk")
    f = Storey(p,"street",rise)
    f.room("lobby","banking_hall",[-w,hall,w,-.3])
    f.room("claims","office",[-w,back,split,hall-.16])
    f.room("archive","records",[split+.16,back,w,hall-.16])
    f.room("lift","private_stair",[-w,-d,w,back-.16],False)
    for name,z in (("transom",hall),("fire",back)):
        f.wall(name,"front",0,z,2*w,.16)
    f.wall("safe","east",split+.16,(hall+back-.16)/2,hall-back-.16,.16)
    f.cut("shop","front","lobby",0,0,1.42,2.4,"door","conditional")
    p["openings"][-1].update(reader=[.95,1.321,.157],condition=p["condition"])
    for i,x in enumerate(axes):
        if x:
            f.cut(f"arcade_arch_{i}","front","lobby",x,.565,pitch-.714,3.025)
    f.cut("staff","transom","claims",-w+1.219,0,1.44,2.45,"passage","open","lobby")
    f.cut("glass","transom","claims",-w+3.79,1.02,2.62,1.58,src="lobby")
    f.cut("issue","safe","claims",hall-2.27,0,1.37,2.31,"door","operable","archive")
    f.cut("private","fire","lift",-.235,0,1.13,2.31,"door","sealed","claims")
    f.cut("delivery","rear","lift",.24,0,1.35,2.36,"door","sealed")
    for i,x in enumerate((axes[0],axes[-1])):
        f.cut("exhaust_"+str(i),"rear","lift",x,1.714,1.277,1.502)
    # Windows face only Main or the service lane. Adjacent infill may occupy both side yards.
    for level, use, height in (("lease","surveyors",3.72),("file","plan_room",3.29)):
        f = Storey(p,level,height)
        private = level+"_stair"
        f.room(level,use,[-w,back,w,-.3],False)
        f.room(private,"private_stair",[-w,-d,w,back-.16],False)
        f.wall("smoke","front",0,back,2*w,.16)
        f.cut(level+"_latch","smoke",private,-.235,0,1.16,2.32,"door","sealed",level)
        for i,x in enumerate(axes):
            f.cut(f"{level}_front_{i}","front",level,x,.653,pitch*(.648 if level=="lease" else .53),
                  2.219 if level=="lease" else 1.788)
            f.cut(f"{level}_rear_{i}","rear",private,x,1.038,1.29,1.52)
    return p


def desks(p):
    r, c, a = [LevelRoom(p,spec) for spec in p["rooms"] if spec["reachable"]]
    left,hall,right,_ = r.rect
    back = c.rect[1]
    # Worn public-facing rail around a counter that can be walked around at both ends.
    counter = r.add("claims_window","joinery/cashiers",.31,hall*.551,kind="desk",
                    solid=("wood",3.957,2.141,.916))
    counter.update(terminal=[.113,1.36,.151],operator=[.42,round(hall*.551+1.582,4)])
    for i,x in enumerate((left+.488,right-.488)):
        for j,z in enumerate((-2.779,-5.104)):
            r.add(f"seats_{i}_{j}","valley_props/bench",x,z,90-i*180,
                  solid=("wood",1.8,.87,.568,-.018))
        r.light(x*.686,-3.573,shadow=i==0)
        r.light(x*.686,hall+1.843)
        r.add(f"seat_{i}","valley_props/chair",-.722+1.945*i,hall*.551-1.029,11-18*i,
              solid=("wood",.534,.982,.598,-.008))
    r.light(.345,-1.912,warm=True)
    r.light(.36,hall*.551+.588,warm=True,shadow=True)
    r.light(.186,hall+1.993)
    r.post("route_1",right-.018,-4.141,-90,y=1.923,label="CLAIMS    /    NEXT CALL",
           cards=[["04","COLD ROOM","DEANE"],["09","WATER","ARCH"],["17","CARGO","DOCK 3"],["19","WINDOW","MAIN"]])
    r.add("docket","valley_props/torn_shipping_envelope",1.3,-4.398,-17,y=.004)
    r.add("clock","lunch_room/wall_clock",right-.03,-7.784,-90,y=2.131)
    desk = c.add("ledger","kit/office_desk",left+.608,(hall+back)/2,90,
                 solid=("metal",2,.7875,.9472))
    put(desk,"valley_props/portable_radio",.708,.788,-.258,13)
    put(desk,"homestead/loose_pages",-.094,.7875,.108,-12)
    put(desk,"valley_props/torn_shipping_envelope",.577,.79,.154,15)
    put(desk,"valley_props/chipped_ceramic_mug",-.603,.7875,.295,-18)
    c.add("swivel","parlor/mid_century_lounge_chair",left+1.82,(hall+back)/2+.445,-99,
          solid=("wood",.862,1.045,.896))
    c.add("visitor","valley_props/chair",-1.567,back+1.234,-24,solid=("wood",.534,.982,.598,-.008))
    c.add("portrait","homestead/sorrel",left+.067,back+1.57,90,y=1.807)
    for i,x in enumerate((left+.619,left+1.672)):
        c.add(f"locked_{i}","valley_props/steel_locker",x,back+.372,solid=("metal",.9,1.95,.582,.041))
    c.light(left+1.697,hall-1.631)
    c.light(-.92,back+1.88)
    c.light(left+1.571,(hall+back)/2,warm=True,shadow=True)
    zmid = (hall+back)/2
    for i,z in enumerate((hall-1.795,zmid-.837)):
        rack = a.add(("intake","cartons")[i],"valley_props/shelf_metal",right-.41,z,-90,
                     solid=("metal",1.964,2,.627))
        put(rack,"merchants/supply_carton",.546,1.9435,.003,-8)
        put(rack,"merchants/supply_carton",.172,1.9435,-.038,3)
    for i,x in enumerate((right-2.018,right-1.05)):
        a.add(f"file_{i}","valley_props/steel_locker",x,back+.372,solid=("metal",.9,1.95,.582,.041))
    a.add("valise","valley_props/papers_caught_against_obstacles",right-.852,hall-2.841,12,y=.006)
    a.light(right-1.47,hall-1.791,shadow=True)
    a.light(right-1.52,back+2.34)
    return p


def check_desks(p):
    bounds = parts._sources()
    occupied = {}
    rooms = {r["id"]:r["rect"] for r in p["rooms"] if r["reachable"]}
    for f in p["fixtures"]:
        require(f["room"] in rooms and f["at"][1]<p["floors"][0]["clear"],"fitting outside claims floor")
        if f["id"]=="claims_window":
            require(f["asset"]=="joinery/cashiers" and f.get("terminal"),"missing terminal")
        else:
            stock_check(f,bounds)
        if "size" in f:
            ext = parts._bounds(f)
            require(inside(ext,rooms[f["room"]]),"support crosses room "+f["id"])
            occupied[f["id"]]=ext
    for u,v in combinations(occupied,2):
        require(not parts._intersects(occupied[u],occupied[v]),"clashing supports "+u+" and "+v)
    for row in p["searches"]:
        x,z=row["stand"]
        pose=[x-.38,z-.38,x+.38,z+.38]
        require(inside(pose,rooms[row["room"]]) and not any(parts._intersects(pose,b) for b in occupied.values()),
                "infeasible search "+row["id"])
    return validate(p)


def compiled():
    p = surveyed("main_1813","way/207696512",1,8.98,21.2,10.94,.052,.2)
    p.update(title="Tidewater Mutual", seed=181339, access="conditional",
        condition="main_1813_claims",spawn=[0,-.872,3.714],
        history="Freight underwriters. A grocer's cold-store claim is still on the adjuster's desk.",
        party={},aprons=[dict(portal="shop",span=2.31,length=3.27,drop=.926)])
    return check_desks(desks(offices(p)))
