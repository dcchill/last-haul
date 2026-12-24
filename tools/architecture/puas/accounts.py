"""Counting houses on two very different sections. A narrow open claims agency
uses a continuous side aisle. A shuttered former savings exchange has a public
cross hall and a separate stair wing. A single schedule controls all apertures.
"""
from .city_plan import Storey, surveyed, validate
from .counting_house import check_desks
from .city_furnish import put
from .lunch_furnish import LevelRoom
from .plan import require


def premises(name,site,edge,width,depth,level,shift,expected,title,seed,party,embedment):
    p=surveyed(name,site,edge,width,depth,level,shift,.25)
    require(p["survey_sha256"]==expected,"recheck agency survey "+site)
    p.update(archetype="counting_house/1",title=title,seed=seed,party=party,
             foundation=embedment,aprons=[],usage="commercial",lamps=[],
             roof="Internal lift monitor, capped firewalls and two flues",stairs=[])
    return p


def tenancy(p,level,rise,axes,shaft,core):
    f=Storey(p,level,rise)
    w,d=p["width"]/2-.3,p["depth"]-.3
    isolated=level+"_landing"
    f.room(level,"plan_room" if level=="survey" else "office",[-w,shaft,w,-.30],False)
    f.room(isolated,"private_stair",[-w,-d,w,shaft-.17],False)
    f.wall("stair","front",0,shaft,w*2,.17)
    f.cut(level+"_private","stair",isolated,core,0,1.147,2.19,"door","sealed",level)
    pitch=axes[1]-axes[0]
    for i,x in enumerate(axes):
        f.cut(level+"_street_"+str(i),"front",level,x,.799,min(1.63,pitch*.605),
              rise-1.473 if level=="survey" else rise-1.615)
        if i%2==0:
            f.cut(level+"_yard_"+str(i),"rear",isolated,x,1.146,1.151,rise-1.92)
    if "west" not in p["party"]:
        for j in range(2):
            f.cut(level+"_side_"+str(j),"west",level,-2.891-j*3.186,.918,1.301,1.854)
    return f


def trust(*,bays=9,rise=4.944):
    p=premises("e20_trust","way/207771786",2,27.20413,13.12616,13.981,-.030145,
        "d6aca929e97dc82efde214ba5d2fc884f556bb2a943412cb7f2d2e10a6ad0e54",
        "East Ward Savings",202011,{"east":"way/207771788"},1.24)
    w,d=p["width"]/2-.3,p["depth"]-.3
    require(bays in (9,11) and 4.729<=rise<=5.119,"unreviewed exchange grid")
    pitch=round((p["width"]-.968)/bays,5)
    axes=[round(i*pitch,5) for i in range(-(bays//2),bays//2+1)]
    core=axes[-2]
    shaft=-7.44
    p.update(axes=axes,pitch=pitch,access="inaccessible",loot_table="",lamps=[[-1.27,2.605,.31],[1.27,2.605,.31]],
        history="The savings exchange once settled wages for hired crews. Cash was removed and the "
                "tellers drew the gates before the east evacuation.",
        construction="Long ashlar street elevation, iron sash transoms, paired Corinthian entry and raised bank plinth",
        stairs=[dict(id="trust",state="sealed",floors=["street","survey","books"],
                     rect=[core-1.735,-d+.174,core+1.734,shaft-.282])])
    f=Storey(p,"street",rise)
    divide=round(core-pitch*.633,5)
    f.room("bank","banking_hall",[-w,shaft,divide,-.3],False)
    f.room("stairs","private_stair",[divide+.17,-d,w,-.3],False)
    f.room("safe","records",[-w,-d,divide,shaft-.17],False)
    f.wall("stair","west",divide,-p["depth"]/2,d-.3,.17)
    f.wall("safe","front",(divide-w)/2,shaft,w+divide,.17)
    f.cut("cash","front","bank",0,0,1.824,2.614,"door","sealed")
    f.cut("manager","front","stairs",core,0,1.465,2.314,"door","sealed")
    f.cut("private","stair","stairs",-4.582,0,1.322,2.39,"door","sealed","bank")
    f.cut("clearing","safe","safe",-3.411,0,1.457,2.368,"door","sealed","bank")
    f.cut("deposit","rear","safe",0,0,1.889,2.469,"door","sealed")
    for i,x in enumerate(axes):
        room="stairs" if x>divide else "bank"
        if x not in (0,core):
            f.cut("bank_"+str(i),"front",room,x,.719,pitch-.943,3.063)
        if x:
            f.cut("barred_"+str(i),"rear","stairs" if x>divide else "safe",x,1.526,1.332,1.932)
    for i,z in enumerate((-2.211,-5.369,-10.479)):
        f.cut("lane_"+str(i),"west","bank" if i!=2 else "safe",z,1.203,1.431,2.073)
    tenancy(p,"survey",3.819,axes,shaft,core)
    tenancy(p,"books",3.416,axes,shaft,core)
    p["street_grilles"]=[o["id"] for o in p["openings"] if o["run"]=="street_front" and o["kind"]=="door"]
    require(p["street_grilles"]==["cash","manager"],"unregistered street shutter")
    return validate(p)


def slip(*,lobby=8.861,division=15.214):
    p=premises("slip_records","way/225274633",2,6.97916,27.9229,18.893,.10507,
        "45baa9b7c600611a150e37422f695c8340e38490a1a15ce05b51f9f5878bc55e",
        "Basin Adjusters",121128,{"west":"way/225274634","east":"way/225274632"},3.84)
    require(8.543<=lobby<=9.484 and 14.92<=division<=16.18 and division-lobby>5.496,
            "agency lease or receiving depth")
    w,d=p["width"]/2-.3,p["depth"]-.3
    shaft=-22.12
    axis=2.46958
    p.update(axes=[-2.146,0.,2.146],pitch=2.146,access="partial",loot_table="office_desk",
        history="Two adjusters moved to Cary after a burst main soaked the agency books. The last "
                "open case concerns missing tea chests. The surveyors upstairs retained their private stair.",
        construction="Deep pier-and-lintel office with paired fanlights and a side entry, internal fire stair and high basement",
        lamps=[[1.33,2.876,.276]],spawn=[axis,-.08,1.976],
        aprons=[dict(portal="shop",span=1.84,length=1.75,drop=.08)],
        stairs=[dict(id="staff",state="sealed",floors=["street","survey","books"],
                     rect=[-.399,-d+.144,2.927,shaft-.37])])
    f=Storey(p,"street",4.313)
    f.room("lobby","banking_hall",[-w,-lobby,w,-.3])
    f.room("surveyors","office",[-w,-division,w,-lobby-.17])
    f.room("files","records",[-w,shaft,w,-division-.17])
    f.room("stairs","private_stair",[-w,-d,w,shaft-.17],False)
    for key,z in (("public",-lobby),("safes",-division),("smoke",shaft)):
        f.wall(key,"front",0,z,w*2,.17)
    f.cut("shop","front","lobby",axis,0,1.297,2.312,"door","operable")
    f.cut("admit","public","surveyors",1.965,0,1.63,2.343,"passage","open","lobby")
    f.cut("filing","safes","files",-.116,0,1.374,2.277,"door","operable","surveyors")
    f.cut("private","smoke","stairs",-1.202,0,1.184,2.287,"door","sealed","files")
    for i,x in enumerate((-2.093,.124)):
        f.cut(f"desk_arch_{i}","front","lobby",x,.724,1.612,2.748)
        f.cut(f"stair_light_{i}","rear","stairs",x,1.134,1.296,1.713)
    tenancy(p,"survey",3.663,p["axes"],shaft,1.217)
    tenancy(p,"books",3.515,p["axes"],shaft,1.217)
    return check_desks(interior(p,lobby,division,shaft))


def interior(p,lobby,division,shaft):
    hall,office,files=[LevelRoom(p,spec) for spec in p["rooms"] if spec["reachable"]]
    left,_,right,_=hall.rect
    screen=hall.add("claims_window","joinery/cashiers",-.489,-4.146,kind="desk",
                    solid=("wood",3.957,2.141,.916))
    screen.update(terminal=[.113,1.36,.151],operator=[-.362,-2.518])
    hall.add("arrival","valley_props/bench",left+.401,-1.946,90,solid=("wood",1.8,.87,.568,-.018))
    hall.add("clock","lunch_room/wall_clock",right-.034,-3.48,-90,y=2.422)
    hall.add("licenses","homestead/landscape",left+.081,-1.967,90,y=1.782)
    hall.post("orders",-.73,-lobby+.012,y=1.749,label="BASIN OFFICE",
              cards=[["TEA","CART 04","WET"],["FIRE","WEST BAY","HOLD"],["PIER 5","TALLY","OPEN"],["GATE","NIGHT","KEYS"]])
    for i,x in enumerate((-1.297,.34)):
        hall.add("scribe_"+str(i),"valley_props/chair",x,-5.29,173-9*i,solid=("wood",.534,.982,.598,-.008))
        hall.add("claims_"+str(i),"valley_props/steel_locker",left+.372,-6.642-i*1.058,90,
                 solid=("metal",.9,1.95,.582,.041))
    for x,z in ((-1.02,-2.16),(1.87,-3.94),(-1.13,-6.848),(1.448,-7.27)):
        hall.light(x,z,warm=True,shadow=x<0)
    mid=-(lobby+division)/2
    desk=office.add("ledger","kit/office_desk",left+.632,mid,90,solid=("metal",2,.7875,.9472))
    put(desk,"homestead/loose_pages",-.213,.7875,.124,-11)
    put(desk,"valley_props/chipped_ceramic_mug",-.55,.7875,.259,-19)
    put(desk,"valley_props/portable_radio",.661,.788,-.246,9)
    office.add("daybook","valley_props/bench",right-.43,mid+.146,-90,solid=("wood",1.8,.87,.568,-.018))
    office.add("visitor","valley_props/chair",-.376,mid+.477,68,solid=("wood",.534,.982,.598,-.008))
    office.add("portrait","homestead/sorrel",right-.065,mid,-90,y=1.866)
    for i in range(2):
        office.add("cabinet_"+str(i),"valley_props/steel_locker",left+.67+1.014*i,-lobby-.58,180,
                   solid=("metal",.9,1.95,.582,.041))
    office.light(1.443,mid+.433,shadow=True)
    office.light(-1.398,mid-.678,warm=True)
    for i,x in enumerate((left+.416,right-.416)):
        for j in range(2):
            z=-division-1.767-2.308*j
            rack=files.add("cartons" if not i+j else f"wire_{i}_{j}","valley_props/shelf_metal",x,z,90-180*i,
                           solid=("metal",1.964,2,.627))
            for k in range(1+(i+j)%2):
                put(rack,"merchants/supply_carton",.512-.817*k,1.9435,.017,3-6*k)
        files.light(x*.39,-division-1.671-2.58*i,shadow=bool(i))
    for i in range(2):
        files.add("file_"+str(i),"valley_props/steel_locker",.661+1.063*i,shaft+.398,
                  solid=("metal",.9,1.95,.582,.041))
    files.add("invoice","valley_props/papers_caught_against_obstacles",1.442,shaft+1.382,14,y=.003)
    return p
