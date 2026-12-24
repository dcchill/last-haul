"""North 18th. Relief office and meeting floor in a porters' association building."""
from itertools import combinations
from .city_plan import Storey, surveyed, validate, require
from .lunch_furnish import LevelRoom, put, parts, inside
from .neighborhood_hall_furnish import socket


def compiled(bays=3, span=17.6, rise=4.535):
    require(bays in (2,3) and 17.28<=span<=18.92 and 4.25<=rise<=4.655,"infeasible assembly room")
    p=surveyed("n18_hall","way/207696494",1,span,12.54,9.873,0,.128)
    party={"east":"way/207696496","rear":"way/207696500"}
    p.update(title="Porters’ Exchange",seed=18165,archetype="neighborhood_hall/1",
        access="conditional",condition="n18_hall_entry",usage="civic",loot_table="office_desk",
        history="Porters met here for shift assignments. The relief register moved downstairs when the mutual society lost the use of its reading rooms.",
        construction="Stone base and brick hall below a timber lodge. A cast-iron gallery spans the public entrance.",
        roof="Return cornice, balanced twin end gables and west cupola",
        hall=dict(duty="SHIFT ROSTER",rows=bays),party=party,spawn=[0,-1.112,4.638],
        aprons=[dict(portal="porch",span=2.256,landing=1.542,length=3.681,drop=1.109,steps=7)],
        lamps=[[0,2.926,.79],[3.893,2.781,.433],[-3.893,2.781,.433]])
    l=round(.30-span/2,3)
    r=-l
    p["stairs"]=[dict(id="tenant",floors=["street","upper"],state="sealed",
                       rect=[l,-10.17,l+1.782,-2.04])]
    s=Storey(p,"street",rise)
    s.room("vestibule","reception",[-3.81,-4.51,3.81,-.3])
    s.room("chamber","meeting_room",[-3.81,-12.24,3.81,-4.67])
    s.room("shift","coat_room",[l+1.94,-4.51,-3.97,-.3])
    s.room("dispatch","records_office",[l+1.94,-12.24,-3.97,-4.67])
    s.room("tenants","private_hall",[l,-12.24,l+1.78,-.3],False)
    s.room("council","committee_room",[3.97,-12.24,r,-.3])
    s.wall("string","east",l+1.94,-6.27,11.94,.16)
    s.wall("records","east",-3.81,-6.27,11.94,.16)
    s.wall("east_wing","west",3.81,-6.27,11.94,.16)
    s.wall("rostrum","front",(l+1.94+3.81)/2,-4.51,3.81-l-1.94,.16)
    s.cut("porch","front","vestibule",0,0,1.38,2.5,"door","conditional")
    s.p["openings"][-1].update(condition=p["condition"],reader=[1.042,1.341,.154])
    s.cut("registry","records","shift",-2.292,0,1.491,2.53,"passage","open","vestibule")
    s.cut("office","records","dispatch",-6.17,0,1.23,2.36,"door","operable","chamber")
    s.cut("public","rostrum","chamber",0,0,2.28,2.954,"passage","open","vestibule")
    s.cut("meeting","east_wing","council",-2.518,0,1.61,2.51,"passage","open","vestibule")
    s.cut("private","string","tenants",-1.409,0,1.114,2.276,"door","sealed","shift")
    for j,(x,dest) in enumerate([(l+.91,"tenants"),(-5.226,"shift"),(-2.459,"vestibule"),
                                (2.459,"vestibule"),(5.124,"council"),(r-.97,"council")]):
        s.cut("porter_"+str(j),"front",dest,x,.919,1.181,2.572)
    s.cut("stair_day","west","tenants",-2.347,.927,1.243,2.553)
    s.cut("stair_high","west","tenants",-6.213,2.809,1.112,1.132)
    top=Storey(p,"upper",3.944)
    top.room("upper_hall","private_hall",[l,-12.24,l+1.78,-10.17],False)
    top.room("lodge","private_meeting",[l+1.94,-12.24,3.81,-.3],False)
    top.room("former","private_office",[3.97,-12.24,r,-.3],False)
    top.wall("string","east",l+1.94,-6.27,11.94,.16)
    top.wall("side","west",3.81,-6.27,11.94,.16)
    top.cut("upper_landing","string","upper_hall",-11.23,0,1.128,2.287,"door","sealed","lodge")
    top.cut("supper","side","former",-8.613,0,1.124,2.29,"door","sealed","lodge")
    for j,x in enumerate([-5.191,-2.627,0,2.627,5.191,r-.97]):
        top.cut("lodge_"+str(j),"front","former" if x>3.81 else "lodge",x,.842,1.226,2.171)
    top.cut("high_landing","west","upper_hall",-11.196,1.002,1.122,2.012)
    validate(p)
    fit(p)
    return validate(p)


def fit(p):
    rooms={v["id"]:LevelRoom(p,v) for v in p["rooms"] if v["reachable"]}
    r=rooms["vestibule"]
    desk=r.add("dispatch","joinery/ward_register",2.442,-4.054,kind="desk",solid=("wood",1.92,.934,.78))
    desk.update(terminal=[.246,1.257,.105],operator=[2.688,-2.756])
    r.add("notices","joinery/ward_board",2.447,-4.501,y=2.081)
    r.add("arrival","homestead/landscape",-2.441,-4.50,y=2.119)
    r.add("bench","joinery/ward_seat",-2.429,-4.088,solid=("wood",1.958,.963,.601))
    r.add("rug","main_street/entry_mat",0,-2.012)
    for x in (-2.463,0,2.463):
        r.light(x,-2.225,warm=True,shadow=x>2)
    r=rooms["shift"]
    r.add("coats","joinery/coat_rail",-5.234,-4.159,kind="dresser",solid=("wood",2.195,1.869,.625))
    r.light(-5.19,-2.527,shadow=True)
    r=rooms["dispatch"]
    r.add("ledgers","joinery/ward_archive",-5.242,-11.883,kind="dresser",solid=("wood",2.19,2.13,.592))
    work=r.add("radio","kit/office_desk",-5.979,-8.321,90,solid=("metal",2,.7875,.9472))
    put(work,"valley_props/portable_radio",.694,.788,-.207,11)
    put(work,"homestead/loose_pages",.116,.7875,.114,26)
    put(work,"valley_props/chipped_ceramic_mug",-.637,.7875,.143,-15)
    r.add("clerk","valley_props/chair",-6.038,-9.939,14,solid=("wood",.534,.982,.598,-.008))
    r.add("archives","joinery/ward_board",-5.246,-4.686,180,y=1.987)
    r.add("file","valley_props/steel_locker",-6.016,-5.313,90,solid=("metal",.9,1.95,.58,.041))
    for i in [-6.047,-8.267,-10.689]:
        r.light(-5.331,i,shadow=i==-8.267)
    r=rooms["chamber"]
    # Seats face each other across the roll-call aisle, between the two end stations.
    for side in (-1,1):
        for row in range(p["hall"]["rows"]):
            r.add(f"aisle_{side}_{row}","joinery/ward_seat",side*(1.224+row*.997),-8.219,-90*side,
                  solid=("wood",1.958,.963,.601))
        r.add(f"delegate_{side}","valley_props/chair",side*1.716,-11.422,-19*side,solid=("wood",.534,.982,.598,-.008))
        for z in (-5.863,-8.171,-10.769):
            r.light(side*1.879,z,warm=True,shadow=z==-10.769)
    r.add("roll","joinery/lectern",0,-10.618,kind="lectern",solid=("wood",.877,1.265,.592))
    r.add("bell","lunch_room/wall_clock",0,-12.221,y=2.361)
    r=rooms["council"]
    u=(3.97+r.rect[2])/2
    r.add("minutes","joinery/ward_board",u,-12.223,y=2.24)
    r.add("council","joinery/ward_table",u,-7.716,solid=("wood",1.59,.782,4.124))
    for i in range(4):
        for side in (-1,1):
            r.add(f"seat_{i}_{side}","valley_props/chair",u+side*1.261,-6.202-i*.986,
                  -90*side+r.rng.uniform(-6,6),solid=("wood",.534,.982,.598,-.008))
    for j,z in enumerate([-1.42,-3.858]):
        r.add(f"guest_{j}","parlor/mid_century_lounge_chair",r.rect[2]-.93,z,-129+j*62,solid=("wood",.862,1.045,.896))
    r.add("folio","homestead/reading",r.rect[2]-.411,-2.594,-90,solid=("wood",1.098,.44,.598))
    r.add("scenery","homestead/sorrel",r.rect[2]-.017,-7.183,-90,y=1.973)
    for z in (-2.456,-5.178,-7.673,-10.209):
        r.light(u,z,warm=True,shadow=z==-7.673)
    p["searches"]=[socket(f) for f in p["fixtures"] if f["id"] in ["ledgers","coats","dispatch"]]
    solids=[(f["id"],parts._bounds(f)) for f in p["fixtures"] if "size" in f]
    bounds=parts._sources()
    for f in p["fixtures"]:
        require("size" not in f or inside(parts._bounds(f),rooms[f["room"]].rect),"bounds "+f["id"])
        if not f["asset"].startswith("joinery/"):
            parts._check_stock(f,bounds)
    for (a,r),(b,s) in combinations(solids,2):
        require(not parts._intersects(r,s),a+" intersects "+b)
