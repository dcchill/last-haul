"""Dining rooms with a long public stair or a self-contained upper lease."""
from itertools import combinations
from .city_plan import Storey, surveyed, validate, require
from .lunch_furnish import LevelRoom, put, check_top, parts, inside


def base(key, way, edge, width, depth, y, shift, title, story, seed, x, drop, full):
    p = surveyed(key,"way/"+str(way),edge,width,depth,y,shift,.115)
    p.update(title=title,history=story,seed=seed,archetype="lunch_room/1",usage="commercial",
        access="full" if full else "partial",loot_table="food_supply",spawn=[x,-drop,3.22],
        aprons=[dict(portal="shop",span=2.10,length=1.86,drop=drop)])
    return p


def tea(depth=17.16, side_lights=3):
    require(16.94<=depth<=20.6 and side_lights in [2,3], "infeasible tea room")
    p=base("main_1791",207703627,1,8.1,depth,7.72,0,"Fennel Tea Rooms",
        "A tea importer opened its public tasting room to customers after the freight office moved. A supper club booked the upper library every Tuesday.",
        179148,-.55,.335,True)
    p.update(roof="Raked copper seams, deep corbel table and a leaded sunburst",
        construction="Double iron stanchions with a bronze transom and a stair to the east of the tasting room",
        party={"west":"way/207703632","east":"way/207703631"},
        lamps=[[2.49,2.49,-4.88],[2.49,3.88,-7.12],[2.49,5.27,-9.36],[-.55,2.736,.47]],
        stairs=[dict(id="stair",floors=["street","club"],a="lobby",b="return",state="open",
                     rect=[2.17,-10.54,3.75,-4.38],steps=22,travel="-z")])
    back=round(.30-depth,4)
    s=Storey(p,"street",3.85)
    s.room("tea","diner",[-3.75,-10.57,2.01,-.30])
    s.room("lobby","stair_hall",[2.17,-10.57,3.75,-.30])
    s.room("bake","kitchen",[-3.75,back,.95,-10.73])
    s.room("stores","stockroom",[1.11,back,3.75,-10.73])
    s.wall("string","east",2.17,-5.435,10.27,.16)
    s.wall("service","front",0,-10.57,7.5,.16)
    s.wall("riser","east",1.11,(back-10.73)/2,-10.73-back,.16)
    s.cut("shop","front","tea",-.55,0,1.51,2.49,"passage","open")
    s.cut("west_plate","front","tea",-2.604,.55,1.79,2.26,"shopfront")
    s.cut("east_plate","front","tea",1.181,.55,1.253,2.26,"shopfront")
    s.cut("lamp","front","lobby",2.97,.82,1.12,2.08)
    s.cut("walk","string","tea",-3.13,0,1.73,2.63,"passage","open","lobby")
    s.cut("server","service","bake",-.32,0,1.55,2.44,"passage","open","tea")
    s.cut("pass","service","bake",-2.444,1.19,1.95,1.19,"window","glazed","tea")
    s.cut("reserve","riser","bake",-12.24,0,1.38,2.29,"passage","open","stores")
    s.cut("dry","rear","stores",2.41,1.39,1.32,1.35)
    s.cut("kitchen","rear","bake",-2.707,1.36,1.121,1.40)
    s=Storey(p,"club",3.69)
    s.room("return","landing",[2.17,-12.59,3.75,-10.54])
    s.room("club","private_dining",[-3.75,-12.59,2.01,-6.56])
    s.room("library","reading_room",[-3.75,-6.4,2.01,-.3])
    s.room("count","office",[-3.75,back,-.50,-12.75])
    s.room("wash","washroom",[-.34,back,3.75,-12.75])
    s.wall("string","east",2.17,-6.445,12.29,.16)
    s.wall("book","front",-.87,-6.40,5.76,.16)
    s.wall("back","front",0,-12.59,7.5,.16)
    s.wall("basin","east",-.34,(back-12.75)/2,-12.75-back,.16)
    s.cut("turn","string","club",-11.58,0,1.51,2.56,"passage","open","return")
    s.cut("reading","book","club",.57,0,1.77,2.47,"passage","open","library")
    s.cut("office","back","count",-1.58,0,1.16,2.25,"door","operable","club")
    s.cut("lavatory","back","wash",.787,0,1.13,2.25,"passage","open","club")
    for i in range(side_lights):
        s.cut("club_light_"+str(i),"front","library",-2.805+3.91*i/(side_lights-1),.76,1.21,2.14)
    s.cut("cash","rear","count",-2.32,.97,1.27,1.91)
    s.cut("frosted","rear","wash",1.27,1.58,1.48,1.26)
    return fit(p)


def coffee(depth=12.92, lights=4):
    require(12.68<=depth<=13.04 and lights in (4,5),"infeasible coffee house")
    p=base("n18_cafe",207710033,3,10.98,depth,8.82,0,"Broadleaf Coffee",
       "Roasting shed converted into a neighborhood café. A private sorting office above the old side entry is still bolted.",
       181081,1.42,.302,False)
    p.update(roof="Glazed parapet on paired consoles, blind rear with siphonic drains",
       construction="Shallow cast-iron frame with a deep western end bay and a separate tenant stair",
       party={"east":"way/207710041","rear":"way/207710040"},
       lamps=[[1.42,2.83,.51],[-4.38,2.62,.33]],
       stairs=[dict(id="private",floors=["street","loft"],state="sealed",rect=[-5.19,-8.71,-3.47,-2.24])])
    back=round(.3-depth,4)
    s=Storey(p,"street",4.21)
    s.room("bar","diner",[-3.31,-8.71,5.19,-.3])
    s.room("stair","private_hall",[-5.19,-8.71,-3.47,-.3],False)
    s.room("kitchen","kitchen",[-5.19,back,.09,-8.87])
    s.room("wash","washroom",[.25,back,5.19,-8.87])
    s.wall("string","east",-3.31,-4.505,8.41,.16)
    s.wall("service","front",0,-8.71,10.38,.16)
    s.wall("pipe","east",.25,(back-8.87)/2,-8.87-back,.16)
    s.cut("shop","front","bar",1.42,0,1.64,2.55,"passage","open")
    s.cut("loft","front","stair",-4.33,0,1.22,2.44,"door","sealed")
    s.cut("left","front","bar",-1.393,.52,3.36,2.56,"shopfront")
    s.cut("right","front","bar",3.75,.52,2.374,2.56,"shopfront")
    s.cut("sun","west","stair",-2.271,.91,1.7,1.954)
    s.cut("sun2","west","kitchen",-10.192,1.271,1.84,1.49)
    s.cut("galley","service","kitchen",-1.16,0,1.53,2.44,"passage","open","bar")
    s.cut("wc","service","wash",2.14,0,1.21,2.39,"door","operable","bar")
    s=Storey(p,"loft",3.52)
    s.room("sorting","private_office",[-3.31,back,5.19,-.3],False)
    s.room("landing","private_hall",[-5.19,back,-3.47,-.3],False)
    s.wall("string","east",-3.31,(-.3+back)/2,-.3-back,.16)
    s.cut("attic","string","landing",-9.86,0,1.12,2.25,"door","sealed","sorting")
    s.cut("stair_window","front","landing",-4.33,.99,1.14,1.82)
    for i in range(lights):
        s.cut("sash_"+str(i),"front","sorting",-2.362+i*6.428/(lights-1),.84,1.101,2.03)
    for i,z in enumerate([-1.61,-4.169,-7.42,-10.5]):
        s.cut("alley_"+str(i),"west","landing",z,.84,1.12,2.03)
    return fit(p)


def counter(r,x,z,angle):
    tea=r.id=="tea"
    surface="main_street/script_counter" if tea else "joinery/roast_bar"
    till=r.add("till",surface,x,z,angle,kind="checkout",solid=("wood",1.153,1.045,4.643))
    till["terminal"]=[-.19,1.41,1.32]
    till["operator"]=parts._point(till,-1.115,1.32)
    put(till,"main_street/point_of_sale",0,.060,0)
    if tea:
        put(till,"main_street/break_room",-.154,1.045,-.894)
        put(till,"homestead/pots",.11,1.045,-1.83,19)
        put(till,"lunch_room/napkins",.416,1.045,-.652)
        put(till,"main_street/coffee",.263,1.045,-1.392,27)
    else:
        put(till,"merchants/paper_bag",-.08,1.045,2.09,-19)
        put(till,"lunch_room/napkins",.314,1.045,-.955)
        for j in range(3):
            put(till,"valley_props/chipped_ceramic_mug",.21-.194*j,1.045,-1.943+.034*j,12*j)
    for i in range(1 if tea else 0,3 if tea else 4):
        a,b=parts._point(till,1.03,1.45-.928*i)
        r.add(f"seat_{i}","lunch_room/stool",a,b,solid=("metal",.374,.793,.374))
    for dz in (-1.69,0,1.69):
        r.light(*parts._point(till,0,dz),warm=True,shadow=dz==0)


def booth(r,i,x,z):
    table=r.add(f"booth_{i}","lunch_room/diner_booth",x,z,solid=("wood",1.296,1.112,2.12))
    put(table,"lunch_room/cruet",.477,.757,-.12,4*i)
    put(table,"lunch_room/napkins",.451,.757,.18)
    put(table,"homestead/place",-.081,.7597,-.082,0)
    r.light(x,z,warm=True,shadow=not i)


def trestle(r,tag,x,z,service):
    board=r.add(tag,"joinery/trestle",x,z,solid=("wood",.94,.756,3.42))
    for j in range(4):
        v=1.228-.817*j
        for side in (-1,1):
            if j!=2 or side==-1:
                r.add(f"{tag}_{side}_{j}","lunch_room/cafe_chair",x+side*.817,z+v,
                       -90*side+r.rng.randint(-6,6),solid=("metal",.438,.837,.472,-.039))
            if service and j!=2:
                put(board,"homestead/place",side*.268,.7587,v+.011,90*side)
        if j==2:
            put(board,"homestead/loose_pages",.182,.756,v,-12)
            put(board,"valley_props/chipped_ceramic_mug",-.167,.756,v+.06,15)
        elif not service:
            put(board,"valley_props/chipped_ceramic_mug",-.16,.756,v,r.rng.randint(-18,15))
    for v in (-.97,.97):
        r.light(x,z+v,warm=True,shadow=v>0)


def kitchen(r):
    left,back,right,front=r.rect
    mid=(back+front)/2
    sink=r.add("pantry","valley_props/kitchen_counter",right-1.35,back+.393,
               solid=("wood",2.43,.903,.696,.022))
    put(sink,"valley_props/coffee_maker",-.968,.903,-.055,6)
    put(sink,"valley_props/wash_bottle",.117,.903,-.094,18)
    put(sink,"lunch_room/dish_drain",-.361,.903,.105)
    r.add("towel_roll","valley_props/paper_towel_dispenser",right-.008,back+1.17,-90,y=1.236)
    r.add("chill","valley_props/fridge",left+.474,back+.536,solid=("metal",.752,1.8,.78,.034))
    stove=r.add("range","valley_props/stove",left+.42,back+1.50,90,y=-.0185,solid=("metal",.761,.9445,.649))
    stove["center"][1]+=.0185
    stove["flue"]=r.ceiling+.0185
    put(stove,"lunch_room/cook_pot",-.162,.963,.112)
    if r.id=="bake":
        u=left+1.365
        table=r.add("prep","valley_props/shopbench",u,front-.487,180,solid=("wood",2.45,.9,.82))
        put(table,"homestead/pots",-.779,.9,-.088,8)
        put(table,"homestead/stockpot",.074,.9,.075,-14)
        put(table,"merchants/paper_bag",.927,.9,-.014,13)
        r.post("orders",left+.01,mid+.38,90,y=1.214,cards=[["FENNEL", "CAKE  COUNT", "MAY  9"]])
        r.add("peg","main_street/kitchen_rack",left+.344,mid+.31,90,y=1.898)
        r.light(left+1.41,front-1.205)
    else:
        rack(r,left+1.20,front-.353,180)
        # Keep enough space behind the player for the projecting stove.
        cartons=next(s for s in r.plan["searches"] if s["id"]=="cartons")
        cartons["stand"][1]=max(cartons["stand"][1],parts._bounds(stove)[3]+.40)
        r.post("notes",right-3.165,back+.01,y=1.576,cards=[["BROADLEAF", "ROAST  LOG", "LOT  42"]])
    r.light(right-1.241,mid+.25,shadow=True)
    r.light(left+1.658,back+1.312)


def rack(r,x,z,a):
    f=r.add("cartons","valley_props/shelf_metal",x,z,a,solid=("metal",1.964,2,.627))
    put(f,"market/case_pack",-.428,1.9435,.02,8)
    put(f,"market/case_pack",.388,1.9435,-.022,-4)


def wash(r):
    left,back,right,front=r.rect
    z=(back+front)/2
    for i in (0,1):
        r.add(f"wc_{i}","joinery/wc",right-.429,z+(.5-i)*1.728,-90,solid=("concrete",.461,.827,.795))
    r.add("stalls","joinery/partition",right-.988,z,-90,solid=("metal",.044,1.935,1.941))
    r.add("lavatory","joinery/basin",left+.309,back+.99,90,solid=("concrete",1.633,.901,.593))
    r.add("towel","valley_props/paper_towel_dispenser",left+.01,z+.56,90,y=1.264)
    r.add("soap","valley_props/wash_bottle",left+.194,back+1.13,90,y=.902)
    if r.floor["id"]=="street":
        r.add("basket","valley_props/torn_refuse_sack",left+1.55,back+.461,11,y=.009)
        r.post("cleaning",left+2.13,back+.007,y=1.566,cards=[["BROADLEAF","CLOSING   LOG","5 PM"]])
    r.light(left+1.57,z,yaw=90,shadow=True)
    for dz in (-.83,.83):
        r.light(right-.961,z+dz)


def fit(p):
    validate(p)
    rooms={v["id"]:LevelRoom(p,v) for v in p["rooms"] if v["reachable"]}
    if "tea" in rooms:
        r=rooms["tea"]
        counter(r,-2.024,-5.425,0)
        r.add("time","lunch_room/wall_clock",-3.731,-7.68,90,y=2.098)
        p["bills"]=[dict(id="tasting",room=r.id,at=[-3.74,1.99,-5.337],yaw=90,type="tea",
            size=[1.781,1.26],title="Fennel   Tea   Rooms",
            offers=[["Garden   Mint","2.50"],["Assam   Pot","4.75"],["Currant   Scones","3.25"],["Tea   for   Two","12.00"]])]
        for i,z in enumerate([-5.812,-8.147]):
            booth(r,i,1.264,z)
            r.add(f"canvas_{i}","lunch_room/"+("home" if i else "away"),2.002,z,-90,y=1.992)
        for z in (-1.42,-4.53,-9.815):
            r.light(-.20,z)
        r=rooms["lobby"]
        r.post("inquiry",3.744,-2.08,-90,y=1.322,cards=[["FENNEL", "DAY  GUESTS", "CLUB  1"]])
        r.light(2.94,-1.43,warm=True)
        rooms["return"].light(2.922,-11.652,warm=True)
        kitchen(rooms["bake"])
        r=rooms["stores"]
        rack(r,3.402,r.rect[1]+1.25,-90)
        r.add("bins","market/orchard",1.65,r.rect[1]+.603,-8,solid=("wood",.674,.316,.484))
        r.add("reserve","valley_props/steel_locker",3.309,-11.703,-90,solid=("metal",.9,1.95,.58,.041))
        r.post("manifest",2.497,-10.74,180,y=1.358,cards=[["FENNEL", "LOOSE  TEA", "12 LB"]])
        r.light(2.324,-12.678,shadow=True)
        r.light(2.213,r.rect[1]+1.236)
        r=rooms["club"]
        trestle(r,"supper",-1.829,-8.733,True)
        r.add("landscape","lunch_room/hills",-3.738,-8.852,90,y=1.858)
        r.add("portrait","homestead/sorrel",2.002,-9.116,-90,y=1.787)
        r.light(.589,-8.138)
        r.light(.894,-11.524)
        r=rooms["library"]
        for i,x in enumerate([-2.53,-.177]):
            chair=r.add(f"library_{i}","parlor/mid_century_lounge_chair",x,-1.83,162+i*34,solid=("wood",.862,1.045,.896))
            f=r.add(f"reading_{i}","lunch_room/two_top",x,-2.944,solid=("metal",.757,.757,.757))
            put(f,"valley_props/chipped_ceramic_mug",-.08,.757,-.02,12*i)
            put(f,"lunch_room/napkins",.235,.757,.02)
            r.light(x,-2.91,warm=True,shadow=not i)
        r.add("club_clock","lunch_room/wall_clock",-3.741,-3.712,90,y=2.073)
        r.add("library_print","homestead/landscape",-3.74,-1.498,90,y=1.839)
        r.add("carpet","homestead/braid",-1.201,-2.636,y=.006)["span"]=[4.23,3.687]
        r.light(-1.936,-5.21,warm=True,shadow=True)
        r.add("painting","lunch_room/home",2.006,-3.19,-90,y=1.81)
        r.light(.228,-5.096)
        r=rooms["count"]
        y=r.rect[1]
        desk=r.add("ledger","kit/office_desk",-2.21,y+.562,solid=("metal",2,.7875,.9472))
        put(desk,"homestead/loose_pages",-.078,.788,.177,-16)
        put(desk,"valley_props/portable_radio",.624,.788,-.271,14)
        put(desk,"main_street/coffee",-.691,.788,.236,25)
        r.add("swivel","parlor/mid_century_lounge_chair",-2.66,y+1.718,177,solid=("wood",.862,1.045,.896))
        r.post("papers",-3.741,y+1.318,90,y=1.79,label="FENNEL   /   BOOKINGS",
               cards=[["THU", "BRIDGE", "1 PM"], ["FRI", "BOOKS", "2 PM"], ["SAT", "CLUB", "10 AM"], ["SUN", "POETRY", "2 PM"]])
        r.add("locker","valley_props/steel_locker_damaged",-3.36,-13.538,90,solid=("metal",.9,1.95,.58,.041))
        r.light(-1.59,-14.07,shadow=True)
        r.light(-2.57,y+1.09,warm=True)
    else:
        r=rooms["bar"]
        counter(r,-1.827,-4.89,0)
        trestle(r,"community",2.372,-3.769,False)
        r.add("shop_clock","lunch_room/wall_clock",-3.297,-7.27,90,y=2.17)
        p["bills"]=[dict(id="roast",room=r.id,at=[-3.308,1.99,-4.847],yaw=90,type="chalk",
            size=[1.947,1.19],title="BROADLEAF",
            offers=[["HOUSE   ROAST","2.25"],["COLD   BREW","3.50"],["LATTE","3.95"],["WHOLE   BEAN","8.50"]])]
        r.add("chart","lunch_room/hills",3.936,-8.705,y=1.864)
        for i,z in enumerate([-2.58,-5.92]):
            f=r.add(f"cafe_{i}","lunch_room/two_top",4.535,z,solid=("metal",.757,.757,.757))
            put(f,"lunch_room/cruet",.173,.757,.01)
            put(f,"main_street/coffee",-.093,.757,-.06,12*i)
            for side in (1,-1):
                r.add(f"cafe_{i}_{side}","lunch_room/cafe_chair",4.542,z+.707*side,
                    (180 if side==1 else 0)+2*i,solid=("metal",.442,.831,.483,-.038))
            r.light(4.467,z,warm=True)
        for x,z in ((.196,-1.27),(.2,-5.902),(2.418,-7.477)):
            r.light(x,z)
        kitchen(rooms["kitchen"])
    wash(rooms["wash"])
    bounds=parts._sources()
    solids=[]
    for f in p["fixtures"]:
        if f["id"]=="till":
            # Both tops share the counter support and register datums.
            require(f["asset"] in ("joinery/roast_bar","main_street/script_counter"),"unbound counter")
            check_top(dict(f,asset="main_street/lunch_counter"),bounds)
            if f["asset"]=="joinery/roast_bar":
                for key,x,y,z,a in f["stock"]:
                    lo,hi=bounds[key]
                    u,v=zip(*(parts._point(dict(yaw=a,at=[x,y,z]),i[0],j[2]) for i in (lo,hi) for j in (lo,hi)))
                    require(not parts._intersects([min(u),min(v),max(u),max(v)],[-.454,-1.435,.187,-.242]),
                            "occupied espresso tray")
        elif f["asset"]=="homestead/braid":
            require(f.get("span")==[4.23,3.687] and f["asset"] in bounds,"invalid reading rug")
        else:
            check_top(f,bounds)
        if "size" in f:
            rect=parts._bounds(f)
            require(inside(rect,rooms[f["room"]].rect),"out of bounds "+f["id"])
            solids.append((rooms[f["room"]].datum,rect,f["id"]))
    for (a,r,i),(b,s,j) in combinations(solids,2):
        require(a!=b or not parts._intersects(r,s),f"{i} intersects {j}")
    for socket in p["searches"]:
        u,v=socket["stand"]
        for level,r,i in solids:
            require(level!=rooms[socket["room"]].datum or not parts._intersects(r,[u-.34,v-.34,u+.34,v+.34]),
                    i+" blocks "+socket["id"])
    return validate(p)
