"""Long return stores. Original studies 01, 03, 05 and Columbian Block 01–02.

The blind side carries the cold store. A separate business entrance around
the corner goes to the two upper leases. Close the service lane electrically
and keep the flood supply counter open even when the lifts are shut.
"""
from itertools import combinations
from .city_plan import Storey, surveyed, validate
from .city_furnish import Room, parts, put, groceries, stock_check, inside, socket
from .plan import require

PARCEL = "way/225586222"
SURVEY = "e9940904fa9aa9a47af7d7ee5bb8d17d83dce381ec268a30dcab8bfabe8ead1d"


def site(frame=None):
    plan=surveyed("main_packet",PARCEL,2,12.76135,26.77332,8.077,.056595,.25)
    require(plan["survey_sha256"]==SURVEY,"recheck Main and 15th")
    if frame is not None:
        require(not frame["issues"] and all(frame[k]==plan[k] for k in
            ("parcel_id","origin","yaw","width","depth","survey_sha256")) and
            frame["returns"]["right"]["street"]=="South 15th Street" and
            frame["returns"]["rear"]["street"]=="Lombardy Alley" and
            frame["entry"]["offset_m"]==4.38601 and
            frame["grade"]["floor_clearance_m"][0]>=.08 and
            frame["entry"]["drop_m"]==.616,"unverified railway corner")
    return plan


def upper(p,key,height,axes,bays):
    floor=Storey(p,key,height)
    w,d=p["width"]/2-.3,p["depth"]-.30
    cross=p["cross"]
    floor.room(key+"_front","office",[-w,cross,w,-.3],False)
    floor.room(key+"_landing","private_lobby",[-w,cross-6.18,w,cross-.18],False)
    floor.room(key+"_rear","archive",[-w,-d,w,cross-6.36],False)
    for tag,z,src,dst in (("work",cross,"front","landing"),("boxes",cross-6.18,"landing","rear")):
        floor.wall(tag,"front",0,z,2*w,.18)
        floor.cut(key+"_"+tag,tag,key+"_"+dst,1.3,0,1.25,2.41,"door","sealed",key+"_"+src)
    for i,x in enumerate(axes):
        floor.cut(key+("_arch_" if key=="print" else "_street_")+str(i),"front",key+"_front",x,.84,1.323,height-1.62)
        if i%2==0:
            floor.cut(key+"_alley_"+str(i),"rear",key+"_rear",x,1.01,1.22,height-1.87)
    for i,z in enumerate(bays):
        dest="front" if z>cross else ("rear" if z<cross-6.18 else "landing")
        floor.cut(key+"_bay_"+str(i),"east",key+"_"+dest,z,1.09 if dest=="landing" else .84,
                  1.333,height-1.94 if dest=="landing" else height-1.62)


def program(frame=None,*,cross=-12.41,facade=5,upper_rise=3.82):
    p=site(frame)
    require(-12.91<=cross<=-12.22 and facade in (4,5,6) and 3.694<=upper_rise<=4.027,
            "unreviewed freight counter section")
    w,d=p["width"]/2-.3,p["depth"]-.30
    pitched=p["width"]-.474
    axes=[round(pitched*((i+.5)/facade-.5),5) for i in range(facade)]
    bays=[-1.865,-4.542,-7.22,-9.907,cross-1.652,cross-4.712,cross-7.872,-22.512,-25.17]
    p.update(archetype="corner_store/3",seed=150117,access="partial",usage="commercial",
        loot_table="food_supply",title="Packet Provisions",party={"west":"way/225586223"},
        cross=cross,axes=axes,bays=bays,spawn=[4.38601,-.616,2.241],
        construction="Brick lofts on a cast-iron frame over a long provision store. Ribbed metal oriel on Fifteenth",
        history="The rail lunch supplier issued flood meal tins under a hand-stamped coupon system. "
                "The lease office bolted the stair when the afternoon shift stopped reporting.",
        roof="Low fall to the alley with raised patinated copper corner and ventilated flues",
        lamps=[[4.386,2.943,.435],[w+.723,2.591,cross-2.125],[1.551,2.723,-d-.69]],
        stairs=[dict(id="lease",state="sealed",floors=["street","office","print"],
                     rect=[3.025,cross-6.002,w-.114,cross-.266])],
        aprons=[dict(portal="entry",span=1.84,length=2.,drop=.616)])
    f=Storey(p,"street",4.49)
    f.room("sales","market",[-w,cross,w,-.3])
    f.room("kitchen","kitchen",[-w,cross-6.18,2.726,cross-.18])
    f.room("stair","private_lobby",[2.906,cross-6.18,w,cross-.18],False)
    f.room("dispatch","stockroom",[-1.014,-d,w,cross-6.36])
    f.room("books","office",[-w,-d,-1.194,cross-6.36])
    f.wall("service","front",0,cross,2*w,.18)
    f.wall("back","front",0,cross-6.18,2*w,.18)
    f.wall("demise","west",2.726,cross-3.18,6,.18)
    f.wall("records","east",-1.014,(cross-6.36-d)*.5,d+cross-6.36,.18)
    f.cut("entry","front","sales",4.38601,0,1.366,2.581,"passage","open")
    f.cut("trays","service","kitchen",1.342,0,1.72,2.624,"passage","open","sales")
    f.cut("receipts","back","books",-3.681,0,1.201,2.337,"door","operable","kitchen")
    f.cut("crate","back","dispatch",.614,0,1.96,2.626,"passage","open","kitchen")
    f.cut("leases","east","stair",cross-2.125,0,1.383,2.599,"door","sealed")
    f.cut("freight","rear","dispatch",1.551,0,2.204,2.697,"door","sealed")
    for i,x in enumerate((-4.381,-1.442,1.499)):
        f.cut("window_"+str(i),"front","sales",x,.52,2.497,3.1,"shopfront")
    for i,z in enumerate((-2.779,-6.31,-9.84)):
        f.cut("return_"+str(i),"east","sales",z,.52,2.687,3.1,"shopfront")
    f.cut("stairlight","east","stair",bays[5],1.691,1.337,1.83)
    for i,z in enumerate(bays[-3:]):
        f.cut("packing_"+str(i),"east","dispatch",z,2.337,1.372,1.344)
    for i,x in enumerate((-4.707,-2.473)):
        f.cut("light_"+str(i),"rear","books",x,1.107,1.249,2.197)
    upper(p,"office",upper_rise,axes,bays)
    upper(p,"print",3.632,axes,bays)
    return validate(p)


def market(r):
    # Staggered ends of each island create two sight lines from the register.
    for i,(x,z) in enumerate(((-2.002,-3.294),(.997,-4.555))):
        for j in range(4):
            for s in (-1,1):
                k=8*i+2*j+int(s>0)
                f=r.add("aisle_"+str(k),"market/low_bay",x+.003*s,z-1.16*j,90*s,
                    solid=("metal",1.158,1.615,.536,.268))
                groceries(f,k,r.rng)
    for i in range(2):
        f=r.add("dry_"+str(i),"market/wall_bay",-4.658+i*1.16,r.rect[1]+.068,
                solid=("metal",1.158,1.975,.536,.268))
        groceries(f,i+16,r.rng)
    # The clerk faces the long blind wall, opposite the shop entrance.
    till=r.add("till","market/till",-4.108,-5.983,kind="checkout",solid=("wood",1.051,.985,4.368))
    till["operator"]=parts._point(till,-1.294,1.32)
    put(till,"valley_props/chipped_ceramic_mug",-.29,.985,.816,-11)
    for i in (1,3,4):
        put(till,"market/sku_09",.31,1.0215,-.218+i*.107,75)
    r.post("coupons",r.rect[0]+.014,-5.214,90,y=1.719,label="PACKET   /   RATIONS",
           cards=[["AM","CORN","12"],["AM","HAM","8"],["PM","TIN","24"],["PM","SALT","6"]])
    r.add("clock","lunch_room/wall_clock",r.rect[0]+.019,-7.181,90,y=2.078)
    r.add("bag","market/basket",-3.956,-3.296,9)
    r.add("lost","valley_props/papers_caught_against_obstacles",-3.687,-8.812,22,y=.002)
    r.add("tin","valley_props/crushed_food_tin",.341,-5.659,16,y=.00675)
    bench=r.add("collect","valley_props/shopbench",4.011,r.rect[1]+.51,
          solid=("wood",2.45,.9,.82))
    put(bench,"merchants/paper_bag",-.619,.90,-.132,4)
    put(bench,"merchants/paper_bag",-.203,.90,-.07,-11)
    put(bench,"lunch_room/counter_stock",.781,.9,.114)
    r.post("collect_note",3.883,r.rect[1]+.008,y=1.576,cards=[["MAY","SHIFT","4 PM"]])
    for j in range(3):
        x=-.431-j*.784
        r.add("produce_"+str(j),"market/orchard",x,-10.449,-4+2*j,
              solid=("wood",.674,.316,.484))
    for x in (-3.811,-.524,3.602):
        for z in (-2.663,-6.882,-10.774):
            r.light(x,z,warm=x<-2,shadow=z==-6.882)


def kitchen(r):
    l,b,u,a=r.rect
    sink=r.add("pantry","valley_props/kitchen_counter",l+.391,a-2.931,90,
               solid=("wood",2.43,.903,.696,.022))
    put(sink,"lunch_room/dish_drain",-.318,.903,.116)
    put(sink,"valley_props/wash_bottle",.349,.903,-.121,21)
    put(sink,"valley_props/coffee_maker",-.968,.903,-.055,6)
    r.add("towels","valley_props/paper_towel_dispenser",l+.01,a-4.676,90,y=1.433)
    stove=r.add("range","valley_props/stove",-3.632,a-.419,180,y=-.0185,solid=("metal",.761,.9445,.649))
    stove["center"][1]+=.0185
    put(stove,"lunch_room/cook_pot",.163,.963,.072)
    r.add("ice","valley_props/fridge",-4.585,a-.476,180,solid=("metal",.752,1.8,.78,.034))
    table=r.add("tray_table","valley_props/shopbench",-1.709,a-2.911,90,solid=("wood",2.45,.90,.82))
    put(table,"main_street/break_room",-.657,.9,-.121)
    put(table,"homestead/pots",.135,.9,.118,-8)
    put(table,"lunch_room/napkins",.747,.9,.146,-11)
    r.post("lunch",u-.004,a-3.,-90,y=1.591,label="RAIL   /   LUNCH",
           cards=[["NO 4","SOUP","12"],["NO 6","BREAD","6"],["NO 7","HAM","14"],["NO 9","BEANS","9"]])
    for x in (-4.138,-.763):
        for z in (a-1.511,a-4.503):
            r.light(x,z,shadow=x>-2 and z<a-3)


def dispatch(r):
    l,b,u,a=r.rect
    for i in range(3):
        f=r.add(("cartons","store","returns")[i],"valley_props/shelf_metal",u-.396,b+1.312+2.168*i,-90,
              solid=("metal",1.964,2,.627))
        for k in (-1,1):
            put(f,"market/case_pack",k*.466,1.9435,-.011,k*6)
    bench=r.add("shipping","valley_props/shopbench",3.62,a-.483,180,solid=("wood",2.45,.9,.82))
    put(bench,"market/case_pack",.69,.9,-.016)
    put(bench,"merchants/paper_bag",-.828,.9,-.109,5)
    put(bench,"homestead/loose_pages",-.188,.9,-.019,-5)
    r.post("pickup",3.531,a-.007,180,y=1.645,cards=[["ALLEY","VAN 4","9 AM"]])
    r.add("steps","valley_props/stepladder",l+.913,b+3.467,12,solid=("metal",.585,1.55,.923,-.026))
    for x in (1.061,4.21):
        for z in (b+1.882,a-1.942):
            r.light(x,z,yaw=90,shadow=x>3 and z<b+3)


def books(r):
    l,b,u,a=r.rect
    desk=r.add("ledger","kit/office_desk",l+.565,a-3.164,90,solid=("metal",2,.7875,.9472))
    put(desk,"valley_props/portable_radio",.748,.788,-.164,17)
    put(desk,"homestead/loose_pages",.091,.7875,.108,-16)
    put(desk,"valley_props/chipped_ceramic_mug",-.665,.7875,.219,11)
    r.add("chair","valley_props/chair",l+1.654,a-2.531,111,solid=("wood",.534,.982,.598,-.008))
    for i in range(3):
        r.add("locker_"+str(i),"valley_props/steel_locker",u-.37,a-1.1-i*.92,-90,
              solid=("metal",.9,1.95,.58,.041))
    r.add("sofa","parlor/mid_century_lounge_chair",u-.842,b+1.922,-81,solid=("wood",.862,1.045,.896))
    r.add("scene","homestead/landscape",l+.017,b+1.61,90,y=1.781)
    for z in (a-1.717,a-4.034,b+1.404):
        r.light(-3.351,z,warm=z<b+2,shadow=z==a-4.034)


def fit(p):
    trial=dict(p,fixtures=[],searches=[],notices=[])
    sources=parts._sources()
    rooms={r["id"]:r for r in trial["rooms"] if r["reachable"]}
    for key,fn in (("sales",market),("kitchen",kitchen),("dispatch",dispatch),("books",books)):
        fn(Room(trial,rooms[key]))
    solids={}
    for f in trial["fixtures"]:
        stock_check(f,sources)
        if "size" in f:
            bounds=solids[f["id"]]=parts._bounds(f)
            require(inside(bounds,rooms[f["room"]]["rect"]),"outside wall "+f["id"])
    for a,b in combinations(solids,2):
        require(not parts._intersects(solids[a],solids[b]),a+" intersects "+b)
    expected=[socket(f) for f in trial["fixtures"] if f["id"] in ("cartons","pantry","ledger")]
    require(trial["searches"]==expected and len(expected)==3,"provision stock mismatch")
    for search in expected:
        x,z=search["stand"]
        require(not any(parts._intersects([x-.36,z-.36,x+.36,z+.36],bounds)
                for bounds in solids.values()),"blocked search "+search["id"])
    p.update(fixtures=trial["fixtures"],searches=trial["searches"],notices=trial["notices"])


def compiled(frame=None,**opts):
    p=program(frame,**opts)
    fit(p)
    return validate(p)


VIEWS = {
    "street":[13.736,.814,10.846,2.836,4.781,-3.363,65],
    "front":[.351,.769,16.53,0,5.411,-.085,53],
    "threshold":[4.098,.878,3.751,4.379,1.348,-.141,71],
    "approach":[-4.071,.707,3.811,3.442,2.036,.073,65],
    "tins":[-4.822,1.364,.786,-4.728,.601,-.581,59],
    "oriel":[13.444,6.46,2.137,6.661,8.612,-1.81,68],
    "rear":[-.083,.986,-42.178,.126,5.669,-26.53,59],
    "dock":[2.867,.959,-30.408,1.734,1.629,-26.431,66],
    "east":[24.561,2.312,-14.112,5.491,5.353,-13.116,60],
    "west":[-26,11.421,-11.075,-5.438,6.006,-13.533,59],
    "leases":[10.529,1.218,-13.454,6.321,1.572,-14.758,62],
    "roof":[18.321,24.884,7.858,0,9.912,-12.726,63],
    "sales":[4.351,1.664,-1.442,-1.843,1.377,-6.166,70],
    "pickup":[3.737,1.598,-8.149,3.021,1.251,-12.021,64],
    "coupons":[-4.279,1.551,-22.376,-5.949,1.531,-21.944,60],
    "stock":[-.716,1.554,-5.004,.944,1.074,-5.532,68],
    "till":[-5.362,1.621,-3.339,-4.123,1.166,-5.569,69],
    "counter":[-3.489,1.539,-2.201,-4.259,1.461,-5.77,68],
    "kitchen":[1.552,1.609,-13.504,-2.876,1.08,-15.781,73],
    "pantry":[-3.579,1.633,-15.107,-5.561,1.042,-15.981,70],
    "books":[-3.642,1.622,-19.538,-3.709,1.361,-24.319,74],
    "ledger":[-3.918,1.596,-23.286,-5.473,.981,-22.061,72],
    "dispatch":[.425,1.631,-19.81,3.79,1.241,-23.317,74],
    "cartons":[3.363,1.532,-24.357,5.746,1.147,-24.988,72]
}
