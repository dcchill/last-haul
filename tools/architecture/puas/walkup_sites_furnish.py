"""Caretaker accommodation and a tenant maintenance bench at street level."""
from itertools import combinations
from .city_furnish import inside, parts, put, socket, stock_check
from .lunch_sites import Grid
from .lunch_sites_furnish import FittedRoom, gridlights
from .shop_flat_sites_furnish import kitchen, bath
from .caretaker_rooms import living, meal_setting
from . import city_wallfit, sight_clearance
from .plan import require


class Local:
    def __init__(self,g,r):
        self.S=g.S
        self.width=r.rect[2]-r.rect[0]
        self.start=r.rect[0] if self.S>0 else r.rect[2]

    def x(self,t):
        return self.start+self.S*t


def management(g,rows):
    trade=g.s["trade"]
    r=rows["lobby"]
    r.add("boxes","joinery/mail",g.x(.193),-3.416,90*g.S,y=1.313)
    r.add("notices","joinery/leases",g.x(g.s.get("hall",2.25)-.012),-4.039,-90*g.S,y=1.587)
    r.add("mat","main_street/entry_mat",g.s["entry"],-1.203)
    r.light(g.x(1.123),-2.264,warm=True,shadow=True)
    r.light(g.x(1.123),-4.484,warm=True)
    r=rows["office"]
    u=Local(g,r)
    f=r.add("manager","joinery/concierge",u.x(u.width-1.411),-3.634,
            solid=("wood",2.384,1.02,.965))
    f.update(terminal=[.356,1.33,-.031],operator=parts._point(f,.356,1.316))
    r.add("chair","valley_props/chair",u.x(u.width-1.434),-4.867,19,solid=("wood",.534,.982,.598,-.008))
    r.add("clock","lunch_room/wall_clock",u.x(.027),-3.697,90*g.S,y=1.985)
    r.add("wait","valley_props/bench",u.x(.373),-3.759,90*g.S,solid=("wood",1.8,.87,.57,-.018))
    r.add("keys","homestead/pegboard",u.x(u.width-.009),-4.957,-90*g.S,y=2.146)
    duties={"rooms":["LINEN","DRY","8 AM"],"tenement":["ASH","PICKUP","6 AM"],"porters":["BELLS","TEST","7 AM"]}
    r.post("duties",u.x(u.width-1.728),r.rect[1]+.009,y=1.761,label=r.plan["title"].upper(),
        cards=[duties[trade],["RENT","DUE","1 PM"],["TRANSIT","BUS","6 PM"],["FIRE","WALK","9 PM"]])
    r.light(u.x(1.434),-2.012,warm=True)
    r.light(u.x(u.width-1.701),-3.97,warm=True,shadow=True)
    r=rows["repair"]
    x=Local(g,r)
    _,b,_,a=r.rect
    desk=r.add("service","valley_props/shopbench",x.x(x.width-.529),a-1.743,-90*g.S,
               solid=("wood",2.45,.9,.82))
    if trade=="porters":
        put(desk,"valley_props/bench_grinder",-.845,.8995,.215)
        put(desk,"valley_props/tool_box",.436,.9006,-.107,-8)
        put(desk,"valley_props/old_fuse_cartridge",.052,.909,.147,12)
    else:
        put(desk,"valley_props/air_hose_reel",-.751,.8987,-.051,4)
        put(desk,"valley_props/tangled_wire_scraps",-.089,.9026,.081)
        put(desk,"valley_props/wash_bottle",.983,.9,-.201,8)
        put(desk,"valley_props/open_paint_tin",.682,.9,-.003)
    r.add("disconnect","valley_props/electrical_box",x.x(x.width-.161),a-1.974,-90*g.S,y=1.634)
    r.add("safe","valley_props/lockout_station",x.x(x.width-.008),a-1.018,-90*g.S,y=1.651)
    if not g.s["deep"]:
        r.add("spares","valley_props/industrial_workbench",x.x(1.912),b+.457,
              solid=("metal",1.81,1.90,.78))
    else:
        r.add("locker","valley_props/steel_locker_damaged",x.x(x.width-.379),b+1.569,
              -90*g.S,solid=("metal",.9,1.95,.582,.041))
    rack=r.add("cartons","valley_props/shelf_metal",x.x(.396),b+1.736,90*g.S,solid=("metal",1.964,2,.627))
    put(rack,"merchants/supply_carton",.546,1.9435,.003,-8)
    put(rack,"market/case_pack",-.281,1.9435,.012,11)
    r.add("jack","valley_props/tool_chest",x.x(x.width-1.199),b+.378,
          solid=("metal",1.133,1.238,.587,.0245))
    ticket={"rooms":"HOT WATER","tenement":"PIPE TEST","porters":"CALL BELL"}[trade]
    r.post("ticket",x.x(x.width-1.133),b+.007,y=1.653,cards=[["SERVICE",ticket,"FLAT   3A"]])
    gridlights(r)


def apartment(g,rows):
    r=rows["living"]
    x=Local(g,r)
    living(r,g,x)
    meal=rows["kitchen"]
    kitchen(meal,Local(g,meal))
    # The under-sink cabinet is searched from the caretaker's side.
    # Shift the entire breakfast setting together to leave that lane free.
    for f in meal.plan["fixtures"]:
        if f["room"]!="kitchen":continue
        if f["id"] in {"meal","place","cup","mail","plate","kitchen_lamp_0"}:
            f["at"][0]+=.509*g.S
        if f["id"]=="dish_sink":
            f["id"]="pantry"
            meal.plan["searches"].append(socket(f))
    meal_setting(meal,g)
    bath(rows["bath"],g)
    if "passage" in rows:
        hall=rows["passage"]
        m=Local(g,hall)
        hall.add("hall_print","homestead/sorrel",m.x(m.width-.01),-12.472,-90*g.S,y=1.642)
        gridlights(hall)
    r=rows["bedroom"]
    x=Local(g,r)
    z=(r.rect[1]+r.rect[3])*.5
    face=90*x.S
    r.add("bed","valley_props/bed_double",x.x(1.152),z,face,solid=("wood",1.644,.685,2.06))
    r.add("quilt","homestead/double",x.x(1.152),z,face)
    r.add("nightstand","valley_props/nightstand",x.x(.532),z-1.181,face,solid=("wood",.5,.564,.55,.018))
    r.add("tea","main_street/coffee",x.x(.616),z-1.209,y=.565)
    r.add("study","homestead/fern" if g.s["deep"] else "homestead/sorrel",x.x(.014),z,face,y=1.734)
    r.add("foot_rug","homestead/braid",x.x(2.79),z,y=.005)["span"]=[1.69,2.842]
    if g.s["deep"]:
        r.add("clothes","homestead/pegboard",x.x(1.595),r.rect[1]+.008,y=1.931)
    else:
        r.add("lamp_bed","homestead/standard",x.x(.587),z-1.793,19,solid=("metal",.368,1.494,.368))
    r.add("dresser","valley_props/dresser",x.x(x.width-.354),z-1.033,-face,
          solid=("wood",1.2,1.727,.578,.018))
    if g.s["trade"]=="rooms" and g.s["deep"]:
        r.add("linen","valley_props/wardrobe",x.x(1.454),r.rect[3]-.486,180,
              solid=("wood",1.22,2.004,.71,.028))
    r.light(x.x(1.954),z,warm=True)
    r.light(x.x(x.width-1.803),z+.511,warm=True,shadow=True)


def fit(p):
    rows={r["id"]:FittedRoom(p,r) for r in p["rooms"] if r["reachable"]}
    g=Grid(p)
    management(g,rows)
    apartment(g,rows)
    check(p,rows)


def check(p,rows):
    shapes=[]
    sockets=[]
    staff=[]
    sources=parts._sources()
    for f in p["fixtures"]:
        rect=rows[f["room"]].rect
        key=f["id"]
        x,y,z=f["at"]
        require(rect[0]<=x<=rect[2] and rect[1]<=z<=rect[3],"fixture centre outside room "+key)
        if not f["asset"].startswith("joinery/"):stock_check(f,sources)
        if "size" in f:
            bounds=parts._bounds(f)
            require(inside(bounds,rect),"walkup support outside "+key)
            shapes.append((key,bounds))
        if key in {"cartons","pantry"}:sockets.append(socket(f))
        if key=="manager":
            require(f["operator"]==parts._point(f,.356,1.316),"moved register position")
            staff.append(dict(id=key,room=f["room"],stand=f["operator"]))
    require(p["searches"]==sockets and len(sockets)==2 and len(staff)==1,"wrong residential search targets")
    for (name,b),(key,r) in combinations(shapes,2):
        require(not parts._intersects(b,r),name+" touches "+key)
    for s in staff+sockets:
        x,z=s["stand"]
        patch=[x-.367,z-.367,x+.367,z+.367]
        require(inside(patch,rows[s["room"]].rect) and not any(parts._intersects(b,patch) for _,b in shapes),
                "blocked operator "+s["id"])
    city_wallfit.check(p)
    sight_clearance.check(p)


def cameras(p):
    g=Grid(p)
    x=g.s["entry"]
    y=p["spawn"][1]+1.578
    w,d,h=p["width"],p["depth"],sum(f["height"] for f in p["floors"])
    v={"street":[x-g.S*3.661,y,11.624,g.x(4.38),3.641,-.33,61],
       "front":[.153,1.604,max(15.18,w*.702),0,h*.475,-.044,57],
       "roof":[w*.763,h+12.7,-d*1.413,0,h-.473,-d*.503,60],
       "rear":[g.S*w*.256,3.715,-d-max(13.514,w*.794),0,h*.437,-d,56],
       "east":[w*.5+d*.733,3.441,-d*.647,0,h*.418,-d*.516,62],
       "west":[-w*.5-d*.797,4.232,-d*.277,0,h*.493,-d*.512,64],
       "threshold":[x+.149,1.49,2.637,x,1.343,-.351,63],
       "hood":[x-g.S*.518,1.667,3.327,x,2.773,.752,51],
       "bell":[x+g.S*1.24,1.568,1.111,x+g.S*1.154,1.469,.107,54],
       "boxes":[g.x(1.656),1.494,-3.166,g.x(.161),1.309,-3.419,49]}
    if "retaining" in p:
        info=p["retaining"]
        v["boxes"]=[g.x(1.834),1.44,-3.36,g.x(.193),1.343,-3.419,58]
        v["east"]=[w*.5+4.534,h+5.87,-d*.451,w*.5-.51,h-.696,-d*.517,62]
        if info["face"]=="rear":
            base=sum(info["corners"][2:])*.5
            v["base"]=[.567,1.582-base,-d-1.709,-.143,1.571-base,-d,49]
            v["rear"]=[w*.498,1.341,-d-5.446,-.931,3.714,-d,84]
            v["west"]=[-w*.5-5.734,h+6.18,-d*.69,-w*.5+.981,h-.993,-d*.456,63]
            v["bell"][-1]=61
        else:
            v["base"]=[-w*.5-1.758,.105,-d*.764,-w*.5,-.417,-d*.718,52]
            v["west"]=[-w*.5-5.247,1.466,-2.603,-w*.5,3.512,-d*.442,75]
            v["rear"]=[-.757,h+7.251,-d-6.717,.312,h-.423,-d+.715,62]
    for room in p["rooms"]:
        if not room["reachable"]:continue
        l,b,u,a=room["rect"]
        key=room["id"]
        x=Local(g,FittedRoom(p,room))
        xx=x.x(x.width-.793)
        tx=x.x(1.529)
        if key in ("office","repair"):
            xx=x.x(.873)
            tx=x.x(x.width-1.287)
        v[key]=[xx,1.567,a-.841,tx,1.164,(a+b)*.5-.698,73]
    from .porter_rooms import details
    details(p,v)
    for f in p["fixtures"]:
        if f["id"]=="manager":
            x,z=f["operator"]
            v["terminal"]=[x+.196,1.528,z,x,1.231,f["at"][2],59]
    for s in p["searches"]:
        x,z=s["stand"]
        v[s["id"]]=[x,1.417,z,*s["at"],66]
    return v
