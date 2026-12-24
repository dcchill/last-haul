"""Ground-floor fittings for the residential court study."""
from itertools import combinations
from math import ceil
from . import city_wallfit,sight_clearance
from .city_furnish import inside,parts,put,socket,stock_check
from .lunch_sites_furnish import FittedRoom,gridlights
from .plan import require


def builtin(r,key,x,z,yaw,width,height,depth):
    f=dict(id=key,room=r.id,at=[x,0.,z],yaw=yaw,size=[width,height,depth],center=[0,height/2,0])
    r.plan["builtins"].append(f)
    return f


def rack(r,key,x,z,yaw):
    f=r.add(key,"valley_props/shelf_metal",x,z,yaw,solid=("metal",1.964,2,.627))
    put(f,"merchants/supply_carton",.546,1.9435,.003,-8)
    put(f,"market/case_pack",-.281,1.9435,.012,11)


def sitting(r,key,x,z,yaw):
    r.add(key,"valley_props/bench",x,z,yaw,solid=("wood",1.8,.87,.57,-.018))


def lobby(r):
    p=r.plan
    l,b,u,a=r.rect
    x=p["service"]["entry"]
    r.add("mat","main_street/entry_mat",x,-1.202)
    builtin(r,"boxes",u-.252,-4.133,-90,3.721,1.939,.432)
    narrow=p["service"]["layout"]=="narrow"
    wait=-4.194 if narrow else -2.646
    sitting(r,"wait",l+.349,wait,90)
    notices=[["HALL","SWEEP","6 AM"],["MAIL","TRUCK","10 AM"],["GAS","METER","4 PM"],["RENT","DUE","MON"]]
    if narrow:notices=[["EAST","STAIR","A"],["WEST","STAIR","B"],["HOT","WATER","7 AM"],["LINEN","ROOM","10 PM"]]
    r.post("shifts",l+.012,wait,90,y=1.832,label=p["title"].upper(),cards=notices)
    r.add("clock","lunch_room/wall_clock",l+.028,-6.314 if narrow else -5.445,90,y=2.044)
    if not narrow and p["service"]["trade"]=="parcel":
        r.add("umbrella","homestead/pegboard",l+.011,-5.445,90,y=1.638)
    for i,z in enumerate((-1.937,-4.291,-6.661)):
        r.light(l+2.841,z,warm=True,shadow=i==1)


def office(r):
    l,b,u,a=r.rect
    service=r.plan["service"]
    desk=r.add("ledger","kit/office_desk",l+.547,-3.707,90,solid=("metal",2,.7875,.9472))
    if service["trade"]=="parcel":
        put(desk,"valley_props/portable_radio",.719,.788,-.256,12)
        put(desk,"valley_props/torn_shipping_envelope",.597,.79,.163,12)
        put(desk,"valley_props/chipped_ceramic_mug",-.636,.788,.237,-19)
    elif service["layout"]=="narrow":
        put(desk,"homestead/loose_pages",.658,.788,.099,-6)
        put(desk,"main_street/coffee",-.596,.788,.256,28)
    else:
        put(desk,"valley_props/portable_radio",.687,.788,-.214,-11)
        put(desk,"main_street/coffee",.707,.788,.242,16)
        put(desk,"valley_props/torn_shipping_envelope",-.545,.789,.181,-16)
    desk.update(terminal=[.039,1.142,-.25],operator=parts._point(desk,.039,1.361))
    r.add("seat","lunch_room/cafe_chair",l+1.428,-2.891,-84,solid=("wood",.442,.837,.495,-.038))
    if service["trade"]=="parcel":
        r.add("highboy","valley_props/dresser",u-.363,-5.801,-90,solid=("wood",1.2,1.727,.578,.018))
        r.add("picture","homestead/landscape",u-.009,-2.072,-90,y=1.682)
        sitting(r,"cane",u-.372,-2.092,-90)
        r.post("arrears",l+.012,-5.947,90,y=1.62,cards=[["FINAL","NOTICE","2C"]])
    elif service["layout"]=="narrow":
        r.add("cashbox","valley_props/steel_locker",l+.392,-6.368,90,solid=("metal",.9,1.95,.58,.041))
        sitting(r,"cane",u-.372,-5.136,-90)
        r.post("rota",u-.012,-5.152,-90,y=1.649,label="CARETAKER",
               cards=[["LINEN","VAN","8 AM"],["SOUTH","MAIN","9 AM"],["WEST","RISER","3 PM"],["CALL","BED","5 PM"]])
        r.add("street_art","lunch_room/hills",u-.012,-2.147,-90,y=1.819)
    else:
        r.add("lamp","homestead/standard",u-.572,-1.074,-21,solid=("metal",.425,1.495,.425))
        r.add("lounge","parlor/mid_century_lounge_chair",u-.814,-2.036,-72,
              solid=("wood",.862,1.045,.896))
        r.add("artwork","lunch_room/away",u-.008,-2.035,-90,y=1.891)
        r.add("linen","valley_props/steel_locker",u-.387,-5.243,-90,solid=("metal",.9,1.95,.58,.041))
        r.post("fine",l+.012,-2.013,90,y=1.608,cards=[["RENT","DUE","2A"]])
    r.light(l+1.472,-3.633,warm=True,shadow=True)
    r.light(u-1.69,-5.852,warm=True)


def wash(r):
    l,b,u,a=r.rect
    small=r.plan["service"]["layout"]=="narrow"
    for j in range(3 if small else 4):
        builtin(r,"wash_"+str(j),l+.617,-2.192-j*1.067,90,.939,1.277,.966)
    r.post("cycle",l+.012,-3.763,90,y=1.959,label="TENANT  WASH",
        cards=[["COIN","SLOT","1"],["COLD","RINSE","2"],["NO","BLEACH","3"],["CLEAR","LINT","4"]])
    bench=r.add("fold","valley_props/shopbench",u-.516,-3.719,-90,solid=("wood",2.45,.9,.82))
    put(bench,"valley_props/wash_bottle",.824,.9,-.221,12)
    r.add("cloth","valley_props/paper_towel_dispenser",u-.011,-3.816,-90,y=1.517)
    if small:
        r.add("linen_chest","valley_props/dresser",l+.374,-6.184,90,solid=("wood",1.2,1.727,.578,.018))
        sitting(r,"rinse",u-.359,-6.312,-90)
    else:
        sitting(r,"rinse",l+3.166,-.779,180)
        r.add("coat","homestead/pegboard",u-.011,-6.214,-90,y=1.961)
    gridlights(r)


def parcels(r):
    l,b,u,a=r.rect
    rack(r,"left_stock",l+.382,-3.226,90)
    rack(r,"right_stock",u-.382,-5.255,-90)
    f=r.add("sorting","valley_props/shopbench",u-.531,-2.399,-90,solid=("wood",2.45,.9,.82))
    put(f,"merchants/supply_carton",-.875,.9,-.091,8)
    put(f,"valley_props/torn_shipping_envelope",.281,.902,.093,-9)
    r.post("mailbag",u-.008,-2.117,-90,y=1.646,cards=[["VAN","MAIN ST","5 PM"]])
    gridlights(r)


def repair(r):
    l,b,u,a=r.rect
    r.add("bench","valley_props/industrial_workbench",l+.503,-4.024,90,
          solid=("metal",1.81,1.90,.78))
    r.add("tools","valley_props/tool_chest",u-.389,-2.204,-90,
          solid=("metal",1.133,1.238,.587,.0245))
    r.add("cable","valley_props/cable_spool_unwound",l+1.072,-1.482,13,solid=("wood",.568,.442,.568))
    r.add("breaker","valley_props/electrical_box",u-.161,-3.761,-90,y=1.597)
    r.add("caution","valley_props/lockout_station",u-.009,-4.494,-90,y=1.389)
    r.add("locker","valley_props/steel_locker_damaged",u-.391,-5.832,-90,solid=("metal",.9,1.95,.582,.041))
    gridlights(r)


def maintenance(r):
    l,b,u,a=r.rect
    rack(r,"cartons",l+.382,a-2.897,90)
    f=r.add("work","valley_props/shopbench",u-.536,a-2.852,-90,solid=("wood",2.45,.9,.82))
    put(f,"valley_props/tool_box",.436,.9006,-.107,-8)
    put(f,"valley_props/bench_grinder",-.845,.8995,.215)
    x=l+1.233
    r.add("step","valley_props/stepladder",x,b+1.171,19,solid=("metal",.585,1.55,.923,-.026))
    if a-b>=7.4:
        r.add("cabinet","valley_props/steel_locker",l+.379,b+2.167,90,solid=("metal",.90,1.95,.58,.041))
        r.add("stand","valley_props/crate",u-.833,b+1.198,6,solid=("wood",1.213,1.195,1.042))
    gridlights(r)


def gallery(r):
    l,b,u,a=r.rect
    count=ceil((u-l)/4.591)
    for j in range(count):
        r.light(l+(u-l)*(j+.5)/count,(a+b)*.5,warm=True,shadow=j==count-2)
    r.add("notice","homestead/fern",l+.013,(a+b)*.5,90,y=1.519)
    r.add("print","homestead/sorrel",u-.013,(a+b)*.5,-90,y=1.578)


FITTERS={"lobby":lobby,"office":office,"street_gallery":gallery,"laundry":wash,
         "parcels":parcels,"repair":repair,"street_right_store":maintenance}


def check(p):
    rooms={r["id"]:r["rect"] for r in p["rooms"] if r["reachable"]}
    boxes={}
    source=parts._sources()
    for f in p["fixtures"]+p["builtins"]:
        if "asset" in f:stock_check(f,source)
        if "size" not in f:continue
        bounds=parts._bounds(f)
        require(f["id"] not in boxes and inside(bounds,rooms[f["room"]]),"court fixture outside "+f["id"])
        boxes[f["id"]]=bounds
    for (a,b),(c,d) in combinations(boxes.items(),2):
        require(not parts._intersects(b,d),a+" touches "+c)
    fixture={f["id"]:f for f in p["fixtures"]}
    desk=fixture["ledger"]
    require(desk["terminal"]==[.039,1.142,-.25] and desk["operator"]==parts._point(desk,.039,1.361)
            and p["searches"]==[socket(fixture[n]) for n in ("ledger","cartons")],"court storage drift")
    for point in p["searches"]+[dict(room="office",stand=desk["operator"])]:
        x,z=point["stand"]
        pad=[x-.356,z-.356,x+.356,z+.356]
        require(inside(pad,rooms[point["room"]]) and not any(parts._intersects(pad,b) for b in boxes.values()),
                "blocked court stand")
    city_wallfit.check(p)
    sight_clearance.check(p)


def fit(p):
    p["builtins"]=[]
    rows={r["id"]:FittedRoom(p,r) for r in p["rooms"] if r["reachable"]}
    require(set(rows)<=FITTERS.keys(),"unfitted residential rooms")
    for key,fn in FITTERS.items():
        if key in rows:fn(rows[key])
    check(p)


def cameras(p):
    x=p["service"]["entry"]
    w,d,h=p["width"],p["depth"],sum(f["height"] for f in p["floors"])
    v={"street":[x-8.79,1.611,12.441,x-5.46,5.511,-.276,68],
       "front":[.091,2.311,max(w*.638,21.437),0,h*.476,-.044,56],
       "roof":[w*.584,h+19.4,-d*1.612,0,h*.817,-d*.503,62],
       "rear":[w*.146,2.301,-d-w*.562,0,h*.402,-d,61],
       "east":[w*.5+d*.887,4.324,-d*.638,0,h*.452,-d*.533,59],
       "west":[-w*.5-d*.899,4.447,-d*.667,0,h*.471,-d*.579,59],
       "threshold":[x-.324,1.469,2.697,x,1.658,-.496,65],
       "hood":[x-.957,1.578,3.916,x,2.814,.562,57],
       "court":[0,2.566,-d-1.399,-w*.178,5.94,-10.371,76]}
    if p["service"]["layout"]=="narrow":
        v["street"]=[x+8.71,1.64,12.062,x+5.407,5.172,-.171,68]
        v["court"]=[.501,2.887,-d+2.3,-1.216,5.761,-10.493,69]
    for r in p["rooms"]:
        if not r["reachable"]:continue
        l,b,u,a=r["rect"]
        n=r["id"]
        v[n]=[(l+u)*.5+.136,1.578,b+.958,(l+u)*.5,1.254,a-1.853,73]
        if n=="street_gallery":
            v[n]=[u-1.172,1.592,(a+b)*.5,l+2,1.354,(a+b)*.5,66]
        if n=="lobby":
            v["boxes"]=[u-2.993,1.531,-4.426,u-.41,1.28,-4.193,58]
        if n=="street_right_store":
            v[n]=[l+1.916,1.581,a-.722,l+1.879,1.14,b+2.142,71]
        if n=="laundry":
            v["machine"]=[l+2.277,1.473,-2.252,l+.87,.879,-2.411,61]
    for s in p["searches"]:
        x,z=s["stand"]
        v[s["id"]]=[x,1.42,z,*s["at"],66]
    f=next(i for i in p["fixtures"] if i["id"]=="ledger")
    x,z=f["operator"]
    v["terminal"]=[x+.096,1.471,z,x-1.461,1.144,z+.021,58]
    return v
