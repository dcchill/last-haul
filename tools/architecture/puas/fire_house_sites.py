"""Engine House 16, a narrow Grace Street company building under tenant control."""
from . import city_credentials, site_program
from .city_plan import Storey
from .city_furnish import put
from .freight_depot_sites import service, sign_in, stores, table
from .lunch_furnish import LevelRoom
from .plan import require
from .row_house_sites import built, check


def program(frame,brief):
    p=service(frame,brief,"civic",
        "Tin roof, exhaust head, slatted hose tower, returned coping.",
        "Masonry blade walls and iron transfer beams above the engine berth.",
        "The engine left on the early watch. Hose couplings remain on the drying rack and the night log is open.")
    require(p["parcel_id"]=="way/207718998" and p["width"]==8.47948 and p["depth"]==19.6918
            and p["party"]=={"rear":"way/207693039"} and frame["entry"]["kind"]=="slab"
            and frame["proposal"]["proposed_storeys"]==2
            and all(isinstance(v,str) for v in frame["returns"].values()),
            "unsupported apparatus bay")
    w,d=p["width"]/2-.30,p["depth"]-.30
    f=Storey(p,"street",5.24)
    f.room("watch","office",[-w,-5.74,-.791,-.30])
    f.room("engine","garage",[-.631,-5.74,w,-.30])
    f.room("hall","stair_hall",[-w,-d,-2.28,-5.90])
    f.room("apparatus","workshop",[-2.12,-14.39,w,-5.90])
    f.room("drying","stockroom",[-2.12,-d,w,-14.55])
    f.wall("office","east",-.631,-3.02,5.44,.16)
    f.wall("beam","front",0,-5.74,2*w,.16)
    f.wall("string","east",-2.12,-(d+5.9)/2,d-5.9,.16)
    f.wall("rack","front",(w-2.12)/2,-14.39,w+2.12,.16)
    x=p["spawn"][0]
    f.cut("entry","front","watch",x,0,1.236,2.431,"door","conditional")
    p["openings"][-1].update(condition=p["condition"],reader=[x-.984,1.438,.122])
    f.cut("rail","front","engine",1.628,0,4.114,3.952,"door","sealed")
    f.cut("call","office","watch",-4.133,0,1.37,2.39,"passage","open","engine")
    f.cut("watch","office","watch",-1.859,1.122,1.834,1.211,"window","glazed","engine")
    f.cut("crew_stair","beam","hall",-3.094,0,1.205,2.428,"passage","open","watch")
    f.cut("bay","beam","apparatus",1.633,0,4.147,4.284,"passage","open","engine")
    f.cut("gear","rack","drying",.911,0,1.654,2.336,"door","operable","apparatus")
    u=Storey(p,"loft",3.642)
    u.room("gallery","landing",[-w,-d,-2.28,-16.787])
    u.room("bunks","bedroom",[-2.12,-d,w,-10.263])
    u.room("mess","break_room",[-2.12,-10.103,w,-5.9])
    u.room("orders","office",[-w,-5.74,w,-.3])
    u.wall("string","east",-2.12,-(d+5.9)/2,d-5.9,.16)
    u.wall("log","front",0,-5.74,w*2,.16)
    u.wall("night","front",(w-2.12)/2,-10.103,w+2.12,.16)
    u.cut("sleep","string","gallery",-18.101,0,1.465,2.374,"passage","open","bunks")
    u.cut("early","night","bunks",.841,0,1.338,2.348,"passage","open","mess")
    u.cut("morning","log","mess",.841,0,1.364,2.373,"door","operable","orders")
    for j in range(4):
        u.cut("crew_window_"+str(j),"front","orders",(j-1.5)*1.941,.873,1.227,1.903)
    p["lamps"].extend([[1.626,3.491,.438],[.123,4.822,.372]])
    p["stairs"].append(dict(id="stair",state="open",floors=["street","loft"],a="hall",b="gallery",
                            rect=[-w,-16.787,-2.28,-7.827],steps=29,travel="-z"))
    for j in range(3):
        p["lamps"].append([-3.11,2.57+j*5.24*.356,-8.445-j*8.96*.354])
    fit(p)
    city_credentials.route(p)
    site_program.validate_fit(p,frame,brief)
    p["views"]=site_program.check_views(p,views(p))
    return p


def fit(p):
    rooms={r["id"]:LevelRoom(p,r) for r in p["rooms"]}
    r=rooms["watch"]
    sign_in(r,-3.36,-2.686,90)
    r.add("clock","lunch_room/wall_clock",-3.918,-3.114,90,y=2.178)
    r.post("calls",-3.935,-1.267,90,y=1.79,label="WATCH 16",
           cards=[["HOSE","RACK","NORTH"],["CREW","FOUR","BACK"],["NIGHT","DUE","6 PM"],["LINE","TWO","DOWN"]])
    r.light(-2.372,-2.278,shadow=True)
    r.light(-2.71,-4.602)
    r=rooms["engine"]
    r.light(.211,-3.297)
    r.light(3.187,-3.297)
    r=rooms["apparatus"]
    for j in range(3):
        r.add("coat_"+str(j),"valley_props/steel_locker",-1.732,-7.038-1.012*j,90,
              solid=("metal",.9,1.95,.582,.041))
    bench=r.add("pressure","valley_props/shopbench",-1.613,-11.463,90,solid=("metal",2.45,.9,.82))
    put(bench,"valley_props/air_hose_reel",-.681,.8989,.006,7)
    put(bench,"valley_props/loose_hose_with_fittings",.453,.906,.005,6)
    r.post("gauge",-2.116,-11.281,90,y=1.823,cards=[["CHECK","FEED","VALVE"]])
    for z in (-7.819,-11.586,-13.278):
        for x in (-.649,3.071):
            r.light(x,z,shadow=z==-7.819 and x<0)
    r=rooms["drying"]
    stores(r,2.488,-18.956,0)
    built(r,"dryer",-1.514,-17.008,90,(3.364,3.18,.902),"metal")
    r.add("drip","valley_props/bench",3.483,-15.896,-90,solid=("wood",1.8,.87,.568,-.018))
    for x in (-.113,2.822):
        r.light(x,-16.381)
    r=rooms["gallery"]
    r.add("notice","merchants/staff_plate",-3.934,-18.274,90,y=1.765)
    r.light(-3.017,-18.126)
    r=rooms["bunks"]
    for j in range(3):
        r.add("cot_"+str(j),"valley_props/bed_single",2.726,-11.413-2.356*j,-90,
              solid=("wood",1.044,.696,2.058))
        r.add("locker_"+str(j),"valley_props/steel_locker",-1.762,-11.477-1.641*j,90,
              solid=("metal",.90,1.95,.582,.041))
    r.add("seats","valley_props/bench",2.33,-18.946,solid=("wood",1.8,.87,.568,-.018))
    r.add("peg","homestead/pegboard",.124,-19.343,y=1.923)
    for z in (-17.87,-13.226):
        r.light(.579,z,warm=True)
    r=rooms["mess"]
    r.add("low","valley_props/bench",-1.701,-8.014,90,solid=("wood",1.8,.87,.568,-.018))
    r.add("exhibit","homestead/landscape",-2.095,-8,90,y=1.844)
    r.add("sofa","parlor/mid_century_lounge_chair",3.098,-7.126,-107,solid=("wood",.862,1.045,.896))
    r.add("relief","parlor/mid_century_lounge_chair",3.098,-8.869,-73,solid=("wood",.862,1.045,.896))
    r.light(1.14,-8.388,warm=True)
    r=rooms["orders"]
    table(r,-3.339,-2.373,90)
    r.post("limits",-3.935,-2.636,90,y=1.787,label="NIGHT LOG",cards=[
        ["SHIFT","12 PM","STOP"],["ROLL","FILE","8 AM"],["HALL","ONE","HOLD"],["ORDER","47","READY"]])
    r.add("clerk","valley_props/chair",-2.214,-1.995,-81,solid=("wood",.534,.982,.598,-.008))
    r.add("briefing","valley_props/bench",3.492,-2.783,-90,solid=("wood",1.8,.87,.568,-.018))
    r.add("house","homestead/sorrel",3.889,-2.641,-90,y=1.787)
    for x in (-2.764,2.269):
        r.light(x,-2.744,warm=True,shadow=x<0)
    check(p)


def views(p):
    return dict(front=[-.232,1.46,11.414,0,4.385,-.135,53],
        street=[8.981,1.387,9.036,.795,3.892,-1.131,61],
        approach=[-4.317,1.503,4.183,-2.281,1.682,-.114,62],
        east=[9.178,8.216,-11.236,4.114,4.149,-9.998,84],
        west=[-12.111,7.166,-13.06,-4.12,5.137,-10.36,73],
        rear=[2.476,7.353,-30.893,.328,5.341,-18.591,64],
        roof=[-8.781,20.913,-1.188,.571,8.153,-11.301,72],
        arch=[1.98,1.411,4.491,1.555,4.156,-.125,64],
        pull=[1.211,1.282,1.736,1.653,1.156,-.102,53],
        reader=[-2.713,1.519,1.221,-3.213,1.444,.122,59],
        watch=[-2.238,1.63,-.913,-3.046,1.454,-3.068,74],
        terminal=[-1.746,1.476,-2.913,-3.281,1.099,-2.846,63],
        engine=[1.561,1.64,-4.987,1.223,1.761,-.125,69],
        apparatus=[1.303,1.596,-7.137,1.084,1.586,-13.942,75],
        hose=[-.147,1.554,-10.814,-1.617,1.094,-11.134,63],
        hood=[.355,1.617,-9.893,2.263,3.564,-12.549,69],
        drying=[1.154,1.623,-15.296,-1.226,1.394,-17.228,81],
        nozzle=[-.296,1.186,-17.687,-1.273,.737,-17.455,48],
        packs=[2.598,1.597,-17.169,2.743,1.258,-18.673,66],
        hall=[-3.111,1.626,-6.376,-3.11,4.456,-12.114,74],
        gallery=[-3.073,6.882,-18.766,-3.067,4.765,-14.831,76],
        bunks=[-.841,6.864,-18.093,2.475,6.181,-12.619,76],
        mess=[-.624,6.834,-9.663,2.896,6.231,-7.032,71],
        orders=[.46,6.832,-4.853,-2.711,6.351,-1.824,71],
        log=[-1.832,6.815,-3.171,-3.428,6.176,-3.003,63])
