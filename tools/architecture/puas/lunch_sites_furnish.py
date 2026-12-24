"""Fitted lunch trade goods. Local axes are normalized to the service wall."""
from itertools import combinations
from math import ceil
from .catering import booth, rack, trestle
from .city_wallfit import check as wall_check
from .lunch_furnish import LevelRoom, put, check_top, parts, inside, socket
from .lunch_sites import Grid, MENU
from .plan import require
from .sight_clearance import check as clear_signs


class FittedRoom(LevelRoom):
    """Keep lamp identities local when another room gains seats."""
    lamps=0

    def light(self,*args,**kwargs):
        super().light(*args,**kwargs)
        self.plan["fixtures"][-1]["id"]=self.id+"_lamp_"+str(self.lamps)
        self.lamps+=1


def two_top(r,tag,x,z):
    tab=r.add(tag,"lunch_room/two_top",x,z,solid=("metal",.757,.757,.757))
    put(tab,"lunch_room/cruet",.223,.757,.011)
    put(tab,"main_street/coffee",-.112,.757,-.075,r.rng.randrange(-30,28))
    for s in (-1,1):
        r.add(tag+("_a" if s<0 else "_b"),"lunch_room/cafe_chair",x,z+s*.716,
            (180 if s>0 else 0)+r.rng.randint(-7,7),solid=("metal",.442,.831,.483,-.038))
    r.light(x,z,warm=True)


def dining(r,g):
    spec=g.s
    A,end,trade=spec["counter_width"],spec["service"],spec["trade"]
    yaw=0 if g.S==1 else 180
    v=max(end+2.712,-min(5.93,.526*-end+.489))
    surface={"coffee":"joinery/roast_bar","tea":"main_street/script_counter"}.get(trade,"main_street/lunch_counter")
    f=r.add("till",surface,g.x(1.616),v,yaw,kind="checkout",solid=("wood",1.153,1.045,4.643))
    f["terminal"]=[-.19,1.41,1.32]
    f["operator"]=parts._point(f,-1.115,1.32)
    put(f,"main_street/point_of_sale",0,.060,0)
    if trade=="coffee":
        put(f,"merchants/paper_bag",-.08,1.045,2.09,-19)
        put(f,"lunch_room/napkins",.314,1.045,-.955)
        for j in range(3):
            put(f,"valley_props/chipped_ceramic_mug",.21-.194*j,1.045,-1.943+.034*j,12*j)
    else:
        put(f,"main_street/break_room",-.154,1.045,-1.987)
        put(f,"lunch_room/napkins",.355,1.045,-.161)
        put(f,"lunch_room/cruet",.355,1.045,-.598)
        put(f,"main_street/coffee",.263,1.045,-1.392,27)
        if trade=="grill":
            put(f,"lunch_room/pass",0,1.045,-.733)
        else:
            put(f,"homestead/pots",-.112,1.045,-.769,8)
        if trade=="bakery":
            put(f,"merchants/paper_bag",-.03,1.045,1.981,12)
    for i in range(1 if trade=="tea" else 0,4):
        x,z=parts._point(f,1.026,1.418-i*.943)
        r.add(f"stool_{i}","lunch_room/stool",x,z,solid=("metal",.374,.793,.374))
    for dz in (-1.73,0,1.73):
        r.light(g.x(1.616),v+dz,warm=True,shadow=dz==0)
    r.plan["bills"]=[dict(id="prices",at=[g.x(.011),1.972,v],size=[1.883,1.251],room=r.id,
        yaw=90*g.S,title=r.plan["title"].upper(),offers=[list(row) for row in MENU[trade][3]],
        type={"tea":"tea","grill":"slats","bakery":"tea","coffee":"chalk"}[trade])]
    r.add("clock","lunch_room/wall_clock",g.x(.012),v+1.689,g.S*90,y=2.097)
    r.add("mat","main_street/entry_mat",spec["entry"],-1.061)
    if A>=5.71:
        # 1.415 m service aisle behind a 2.12 m booth, first centre at 3.313 m.
        runs=max(1,1+int((-end-5.788)/2.327))
        for i in range(runs):
            z=-3.313-i*2.327
            booth(r,i,g.x(A-.712),z)
            if i<2:r.add(f"painting_{i}","lunch_room/"+("home" if i else "away"),
                         g.x(A-.006),z,-90*g.S,y=1.973)
            # Respect the corridor to the lavatory on the last seating bay.
            if A>=8.45:two_top(r,f"round_{i}",g.x(A-3.262),z)
            if A>=11.535:two_top(r,f"window_{i}",g.x(A-5.824),z)
    else:
        r.add("ridge","lunch_room/away" if trade=="tea" else "lunch_room/hills",g.x(A-.007),v,-90*g.S,y=1.787)
    if end<-11.52:
        two_top(r,"rear_table",g.x(1.11),end+2.012)
    for j in range(max(2,int(-end/3.28))):
        r.light(g.x(min(3.567,A-.736)),-1.312+j*(end+2.494)/(max(2,int(-end/3.28))-1),yaw=90)
    if A>6.73:
        r.light(g.x(A-2.03),-1.416)
        r.light(g.x(A-1.76),end+1.104)


def gridlights(r):
    l,b,u,a=r.rect
    cols,rows=max(1,ceil((u-l)/4.73)),max(1,ceil((a-b)/4.63))
    for i in range(cols):
        for j in range(rows):
            r.light(l+(i+.5)*(u-l)/cols,b+(j+.5)*(a-b)/rows,shadow=i==j==0)


def prep(r,key,x,z,yaw=0):
    f=r.add(key,"valley_props/shopbench",x,z,yaw,solid=("wood",2.45,.9,.82))
    put(f,"homestead/pots",-.779,.9,-.088,8)
    put(f,"homestead/stockpot",.074,.9,.075,-14)
    put(f,"merchants/paper_bag",.927,.9,-.014,13)


def kitchen(r,g,stored):
    l,b,u,a=r.rect
    S,U=g.S,g.s["galley"]
    # Retain a transverse transfer in front of the refrigerator for cartons.
    if g.s["deep"]:
        x=g.x(U-1.359)
    else:
        x=u-1.354
    f=r.add("pantry","valley_props/kitchen_counter",x,b+.39,solid=("wood",2.43,.903,.696,.022))
    put(f,"valley_props/coffee_maker",-.968,.903,-.055,6)
    put(f,"valley_props/wash_bottle",.117,.903,-.094,18)
    put(f,"lunch_room/dish_drain",-.361,.903,.105)
    s=1 if x>(l+u)/2 else -1
    q=l if s==1 else u
    r.add("chill","valley_props/fridge",q+.478*s,b+.516,solid=("metal",.752,1.8,.78,.034))
    stove=r.add("range","valley_props/stove",q+.438*s,b+1.47,s*90,y=-.0185,
            solid=("metal",.761,.9445,.649))
    stove["center"][1]+=.0185
    stove["flue"]=r.ceiling+.0185
    put(stove,"lunch_room/cook_pot",-.162,.963,.112)
    r.add("towel","valley_props/paper_towel_dispenser",q+s*.007,b+2.341,90*s,y=1.521)
    if stored:
        prep(r,"butcher",g.x(1.363),a-.494,180)
    elif g.s["axis"]<=3.06:
        rack(r,g.x(1.124),a-.38,180)
    else:
        rack(r,g.x(U-.401),a-1.262,-90*S)
        prep(r,"passbench",g.x(1.363),a-.494,180)
    if not g.s["deep"] and U>5.16:
        r.add("pan_lock","valley_props/steel_locker",q+s*1.568,b+.333,
              solid=("metal",.9,1.95,.58,.041))
        if U>5.54:
            r.add("spice","homestead/plate_shelf",q+s*2.682,b+.007,y=1.863)
    if a-b>=6.15 and U>5.04:
        r.post("orders",q+s*.006,b+3.029,s*90,y=1.522,cards=[[MENU[g.s["trade"]][0],"STAFF   MEAL","11  AM"]])
    if g.s["deep"] and U>=6.2 and g.s["trade"]=="grill":
        prep(r,"line",q+s*1.415,(a+b)*.5,s*90)
        r.add("cups","homestead/plate_shelf",q+.013*s,a-2.081,s*90,y=1.867)
    if U>=9.577:
        prep(r,"island",g.x(U*.6),a-2.452)
        r.add("ice","valley_props/steel_locker",g.x(U-.381),b+2.819,-90*S,solid=("metal",.9,1.95,.58,.041))
    gridlights(r)


def stores(r,g):
    l,b,u,a=r.rect
    if g.s["deep"]:
        rack(r,l+1.242,b+.411,0)
        f=r.add("spare","valley_props/shelf_metal",u-1.214,b+.396,solid=("metal",1.964,2,.627))
        put(f,"market/case_pack",.322,1.9435,.011)
        if u-l>8.23:prep(r,"stockcheck",l+4.023,b+.486)
        if a-b>4.29:
            r.add("barrow","valley_props/stepladder",u-.703,b+2.504,-12,
                  solid=("metal",.576,1.55,.913,-.026))
    else:
        rack(r,g.x(g.width-.405),b+1.229,-90*g.S)
        r.add("fruit","market/orchard",g.x(g.width-1.767),b+2.337,-9,solid=("wood",.674,.316,.484))
        if u-l>2.82:
            r.add("locker","valley_props/steel_locker",g.x(g.width-.36),a-1.013,-90*g.S,
                  solid=("metal",.9,1.95,.58,.041))
    r.post("manifest",(l+u)/2,b+.007,y=1.493,cards=[[MENU[g.s["trade"]][0],"DELIVERY","NO.  12"]])
    gridlights(r)


def wash(r,g):
    l,b,u,a=r.rect
    r.add("bowl","joinery/wc",l+.842,b+.429,solid=("concrete",.461,.827,.795))
    r.add("basin","joinery/basin",u-.309,b+1.01,-90,solid=("concrete",1.633,.901,.593))
    r.add("towel_box","valley_props/paper_towel_dispenser",l+.005,b+1.782,90,y=1.206)
    r.add("soap","valley_props/wash_bottle",u-.194,b+1.144,-90,y=.902)
    r.post("close",l+1.705,b+.008,y=1.614,cards=[[MENU[g.s["trade"]][0],"WASHROOM","4  PM"]])
    if g.s["trade"]=="tea" and a-b>4.8:
        r.add("wraps","homestead/pegboard",u-.008,b+3.436,-90,y=1.808)
        r.add("bin","valley_props/torn_refuse_sack",u-.39,b+2.585,19,y=.009)
    elif a-b>5:
        r.add("spare_towels","valley_props/steel_locker",l+.356,b+3.131,90,solid=("metal",.9,1.95,.58,.041))
    gridlights(r)


def club(r,g):
    A=g.s["counter_width"]
    _,b,_,a=r.rect
    if g.s["trade"]=="tea" and A>=4.417 and a-b>6.45:
        # Smaller pairs of chairs leave a through aisle on the stair side.
        for i in range(max(1,1+int((A-4.417)/2.467))):
            for j in range(2):
                two_top(r,f"high_tea_{i}_{j}",g.x(1.646+i*2.467),a-1.595-j*2.716)
        r.add("needlework","homestead/fern",g.x(A-.012),a-2.373,-g.S*90,y=1.758)
        r.add("herbs","homestead/sorrel",g.x(A-.012),a-3.077,-g.S*90,y=1.758)
        if g.opposite not in g.s["open_sides"]:
            r.post("dues",g.x(.011),b+1.375,g.S*90,y=1.592,label="TEA   SOCIETY",
                cards=[["MRS H","HOST","1 PM"],["JUNE","DRINKS","2 PM"],
                       ["ELLA","CAKES","3 PM"],["HELEN","DRAW","4 PM"]])
        if A>=7.57 and a-b>10.88:
            # Union lunches take the long table. Leave the central passage
            # beside it for service, with the stair and lavatory clear.
            trestle(r,"reception",g.x(1.953),b+3.337,True)
            r.add("porcelain","main_street/cupboard",g.x(A-.338),b+4.35,-90*g.S,
                  solid=("wood",2.645,2.094,.51,.011))
            if g.opposite not in g.s["open_sides"]:
                r.add("river","homestead/landscape",g.x(.012),b+4.519,90*g.S,y=1.834)
                r.add("cups","homestead/plate_shelf",g.x(.012),a-3.29,90*g.S,y=1.929)
            r.post("seatings",g.x(A-.009),b+6.895,-90*g.S,y=1.69,label="SATURDAY   HIRE",
                  cards=[["I","UNION","NOON"],["II","CARDS","2 PM"],["III","TOAST","3 PM"],["IV","CLOSE","5 PM"]])
        r.light(g.x(A-.86),b+1.217,warm=True)
        if A<7.57 or a-b<=10.88:
            r.light(g.x(1.185),b+1.178)
        return
    cols=max(1,int((A-.563)/3.402))
    rows=2 if a-b>10.5 else 1
    for i in range(cols):
        x=g.x(1.591+(A-3.483)*i/max(1,cols-1))
        for j in range(rows):
            trestle(r,f"supper_{i}_{j}",x,a-2.496-j*4.546,(i+j)%2==0)
    r.light(g.x(A-.858),b+1.145,warm=True)
    r.light(g.x(1.212),b+.986)
    if g.opposite not in g.s["open_sides"]:
        r.add("lithograph","homestead/landscape",g.x(.009),a-2.802,g.S*90,y=1.741)
    r.add("club_print","homestead/sorrel",g.x(A-.008),a-2.368,-g.S*90,y=1.755)
    if A<6.24 and g.opposite not in g.s["open_sides"]:
        r.post("dinners",g.x(.008),b+1.563,g.S*90,y=1.724,label="SUPPER   ROTA",
            cards=[["MAY","LINEN","5 PM"],["WILL","BREAD","5 PM"],["BEA","POTS","6 PM"],["JON","WASH","8 PM"]])
        r.add("waiting","valley_props/bench",g.x(.369),b+1.493,90*g.S,
              solid=("wood",1.8,.87,.568,-.019))
    if A>6.27:
        r.post("bookings",g.x(A-.008),b+3.472,-g.S*90,y=1.753,label="SUPPER   CLUB",
            cards=[["MON","HIRE","7 PM"],["WED","SUPPER","6 PM"],["SAT","SOCIAL","4 PM"],["SUN","READING","3 PM"]])
    if a-b>8.376 and A>6.27:
        r.add("board","main_street/cupboard",g.x(1.466),b+.328,solid=("wood",2.645,2.094,.51,.011))


def lounge(r,g):
    A=g.s["counter_width"]
    if g.s["trade"]=="tea" and A>=4.417:
        r.add("settee","valley_props/sofa",g.x(.587),-2.884,90*g.S,
              y=.002,solid=("wood",2.014,.931,.946,-.013))
        r.add("tray","homestead/reading",g.x(1.736),-2.808,90*g.S,solid=("wood",1.1,.44,.6))
        r.add("notes","homestead/loose_pages",g.x(1.728),-3.032,97,y=.441)
        r.add("cup","valley_props/chipped_ceramic_mug",g.x(1.683),-2.537,31,y=.441)
        r.add("lamp","homestead/standard",g.x(.641),-1.103,16,solid=("metal",.425,1.495,.425))
        r.add("rug","homestead/braid",g.x(1.745),-2.816,90,y=.005)["span"]=[2.301,1.553]
        r.add("coats","homestead/pegboard",g.x(A-.011),-3.487,-90*g.S,y=1.752)
        r.light(g.x(1.686),-2.472,warm=True,shadow=True)
        r.light(g.x(A-1.306),-4.657,warm=True)
        return
    for i in range(max(1,int((A-.848)/2.44))):
        x=g.x(1.308+i*2.429)
        r.add(f"chair_{i}","parlor/mid_century_lounge_chair",x,-1.418,172+i*8,solid=("wood",.862,1.045,.896))
        tab=r.add(f"books_{i}","lunch_room/two_top",x,-2.574,solid=("metal",.757,.757,.757))
        put(tab,"valley_props/chipped_ceramic_mug",-.082,.757,-.02,i*5)
        put(tab,"lunch_room/napkins",.235,.757,.02)
        r.light(x,-2.574,warm=True)
    r.add("album","lunch_room/home",g.x(A-.006),-2.476,-90*g.S,y=1.869)
    r.light(g.x(A-1.235),-4.576,warm=True)


def office(r,g,archive):
    l,b,u,a=r.rect
    # Leave the far service door unoccupied for the records annex.
    if archive and u-l<4.76:
        x=g.x(g.width-(u-l)+.562)
        z,angle=b+1.696,g.S*90
        px,pz=g.x(g.width-(u-l)+.006),z
    else:
        x=g.x(g.width-(u-l)+1.339) if archive else (l+u)/2
        z,angle=b+.562,0
        px,pz=x,b+.005
    f=r.add("ledger","kit/office_desk",x,z,angle,solid=("metal",2,.7875,.9472))
    put(f,"homestead/loose_pages",-.078,.788,.177,-16)
    put(f,"valley_props/portable_radio",.624,.788,-.271,14)
    put(f,"main_street/coffee",-.691,.788,.236,25)
    if g.s["trade"]=="tea":
        r.post("schedule",px,pz,angle,y=1.602,label="FIRST   SEATING",
            cards=[["EDNA","BUNS","9 AM"],["SID","TEA","9 AM"],["IRIS","TILL","1 PM"],["BESS","POST","2 PM"]])
    else:
        r.post("schedule",px,pz,angle,y=1.602,label="CLOSING   SHIFT",
            cards=[["LEE","WASH","3 PM"],["BELL","BREAD","3 PM"],["ANNE","TILL","5 PM"],["FRANK","CLOSE","8 PM"]])
    if not archive:
        r.add("writing_chair","lunch_room/cafe_chair",x-.373,b+1.521,168,
              solid=("metal",.442,.837,.495,-.038))
        r.add("peg","homestead/pegboard",l+.004,b+2.617,90,y=2.118)
    if a-b>4.61:
        r.add("visitor","lunch_room/cafe_chair",g.x(g.width-(u-l)+.718),a-1.219,157,
            solid=("metal",.442,.837,.49,-.039))
    if u-l>4.573:
        r.add("cabinet","valley_props/steel_locker_damaged",g.x(g.width-.347),a-2.438,
              -90*g.S,solid=("metal",.9,1.95,.58,.041))
    gridlights(r)


def validate(p,rooms):
    data=parts._sources()
    solids=[]
    keep=[]
    require(len({f["id"] for f in p["fixtures"]})==len(p["fixtures"]) and
            {f["room"] for f in p["fixtures"]}==rooms.keys(),"repeated fitting or missing room")
    require(p["loot_table"]=="food_supply" and len(p["searches"])==(3 if "office" in rooms else 2),
            "wrong lunch budget")
    for f in p["fixtures"]:
        key=f["id"]
        r=rooms[f["room"]]
        x,y,z=f["at"]
        l,b,u,a=r.rect
        require(l<=x<=u and b<=z<=a and -.019<=y-r.datum<r.ceiling,"detached fitting "+key)
        if "ceiling" in f:require(abs(f["ceiling"]-r.datum-r.ceiling)<.0002,"detached cord")
        if key=="till":
            require(f["operator"]==parts._point(f,-1.115,1.32),"detached operator")
            require(f["asset"] in {"main_street/lunch_counter","main_street/script_counter","joinery/roast_bar"},
                    "counter outside program")
        check_top(dict(f,asset="main_street/lunch_counter") if key=="till" else f,data)
        if "size" in f:
            ext=parts._bounds(f)
            require(inside(ext,r.rect),"overhang "+key)
            solids.append((r.datum,ext,key))
        if key=="till":
            x,z=f["operator"]
            keep.append((0,[x-.355,z-.355,x+.355,z+.355],"operator"))
    for (y,rect,key),(v,other,tag) in combinations(solids,2):
        require(y!=v or not parts._intersects(rect,other),f"{key} crosses {tag}")
    require(p["searches"]==[socket(f) for f in p["fixtures"] if f["id"] in {"pantry","cartons","ledger"}],
            "changed search socket")
    for s in p["searches"]:
        r=rooms[s["room"]]
        x,z=s["stand"]
        rect=[x-.344,z-.344,x+.344,z+.344]
        require(inside(rect,r.rect),"insufficient access "+s["id"])
        keep.append((r.datum,rect,s["id"]))
    for o in p["openings"]:
        if o["kind"] in ("passage","door") and o["state"]!="sealed":
            x,y,z=o["at"]
            side=o["wall"] in ("west","east")
            reach=1.346 if o["state"]=="operable" else .771
            width=o["width"]*.5+.063
            u,v=(reach,width) if side else (width,reach)
            keep.append((y,[x-u,z-v,x+u,z+v],o["id"]))
    for y,rect,tag in keep:
        for v,other,key in solids:
            require(y!=v or not parts._intersects(rect,other),key+" obstructs "+tag)
    wall_check(p)
    clear_signs(p)


def fit(p):
    g=Grid(p)
    require(not p["fixtures"] and not p["searches"] and p["access"]!="inaccessible",
            "unexpected second or sealed room installation")
    rows={r["id"]:FittedRoom(p,r) for r in p["rooms"] if r["reachable"]}
    dining(rows["dining"],g)
    kitchen(rows["kitchen"],g,"stores" in rows)
    wash(rows["wash"],g)
    if "stores" in rows:stores(rows["stores"],g)
    if "prep" in rows:
        r=rows["prep"]
        l,b,u,a=r.rect
        prep(r,"dry_goods",l+.471,(a+b)/2,90)
        prep(r,"chopping",u-.471,(a+b)/2,-90)
        gridlights(r)
    if "office" in rows:
        office(rows["office"],g,"archive" in rows)
        club(rows["banquet"],g)
        if "parlor" in rows:lounge(rows["parlor"],g)
        if "archive" in rows:
            r=rows["archive"]
            l,b,u,a=r.rect
            if u-l>=5.38 and b+2.613<a:
                for i in range(3):
                    r.add(f"filing_{i}","valley_props/steel_locker"+("_damaged" if i==1 else ""),
                          l+.694+i*.958,b+.398,solid=("metal",.90,1.95,.58,.041))
                f=r.add("sorting","valley_props/shopbench",u-1.503,b+.479,
                        solid=("wood",2.45,.9,.82))
                put(f,"homestead/loose_pages",.229,.901,-.092,22)
                put(f,"valley_props/torn_shipping_envelope",-.622,.901,.055,-19)
                put(f,"valley_props/chipped_ceramic_mug",.817,.90,.16,11)
                r.post("accounts",u-1.581,b+.012,0,y=1.635,label="CASH   OFFICE",
                       cards=[["CLUB","DUES","PAID"],["GRILL","HIRE","CASH"],
                              ["FOOD","ORDER","DUE"],["WASH","LINEN","PAID"]])
            else:
                for i in range(int((u-l)/2.16)):
                    f=r.add(f"records_{i}","valley_props/shelf_metal",l+1.231+i*2.123,b+.39,
                      solid=("metal",1.964,2,.627))
                    put(f,"market/case_pack",.293,1.9435,.02,(-1)**i*11)
            gridlights(r)
        r=rows["hall"]
        r.post("host",g.x(g.width-.012),-1.717,-90*g.S,y=1.416,cards=[["SUPPER","CLUB","UPSTAIRS"]])
        r.light(g.x(g.width-.782),-1.318,warm=True)
        rows["return"].light(g.x(g.width-.782),g.s["service"]-.947,warm=True)
    validate(p,rows)
