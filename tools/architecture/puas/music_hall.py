"""North 19th Music Society. An offset entrance, high rehearsal floor, enclosed viewing gallery."""
from itertools import combinations

from .city_plan import Storey, surveyed, validate, require
from .lunch_furnish import LevelRoom, inside, parts, put
from .neighborhood_hall_furnish import socket


def program(rows=3, rise=4.41):
    require(type(rows) is int and rows in (2,3) and 4.23<=rise<=4.478, "unqualified music hall section")
    p=surveyed("n19_hall","way/207693028",0,17.54415,18.26428,13.701,-.041385,.25)
    require(p["origin"]==[403.913978,13.701,240.846056] and p["survey_sha256"]==
            "d4270a2159ec4d741bed6ff7ffec833844899a109cde73ac4f437363634536df","check the music hall frame")
    p.update(title="North 19th Music Society",seed=19271,archetype="neighborhood_hall/1",
        access="partial",usage="civic",loot_table="office_desk",
        history="The society's repair fund moved into claims work. Instruments left overnight went into the closed room above the loading steps.",
        construction="Flood-height brick foundation, lapped boards and raised rehearsal ceiling on four iron posts.",
        roof="Long gable over the rehearsal hall and a separate lean-to above the committee gallery",
        hall=dict(duty="REHEARSALS",rows=rows),party={"east":"way/207693027","rear":"way/207693035"},
        spawn=[7.75207,-.457,3.26],aprons=[dict(portal="porch",span=1.84,length=3.,drop=.457)],
        lamps=[[7.722,2.809,.785],[6.933,2.331,-6.797],[6.933,rise+.911,-11.415],
               [7.443,rise+2.461,-14.071],[-9.354,2.546,-16.38],[-2.21,3.818,-13.262],[-4.253,3.818,-13.262]],
        stairs=[dict(id="flight",floors=["street","upper"],state="open",a="stair",b="landing",
                     rect=[6.58,-12.71,8.472,-5.966],steps=23,travel="-z")])
    s=Storey(p,"street",rise)
    s.room("foyer","reception",[-5.,-4.20,8.472,-.3])
    s.room("cloak","coat_room",[-8.472,-4.20,-5.16,-.3])
    s.room("assembly","meeting_room",[-8.472,-14.71,6.42,-4.36])
    s.room("stair","stair_hall",[6.58,-14.71,8.472,-4.36])
    s.room("instruments","private_store",[-8.472,-17.964,8.472,-14.87],False)
    s.wall("cloak","east",-5.,-2.25,3.9,.16)
    s.wall("screen","front",0,-4.20,16.944,.16)
    s.wall("string","west",6.42,-9.535,10.35,.16)
    s.wall("stage","front",0,-14.71,16.944,.16)
    s.cut("porch","front","foyer",7.75207,0,1.171,2.462,"passage","open")
    s.cut("ticket","cloak","cloak",-1.981,0,1.472,2.337,"passage","open","foyer")
    s.cut("seating","screen","assembly",-3.246,0,2.261,2.736,"passage","open","foyer")
    s.cut("stair_door","screen","stair",7.526,0,1.487,2.465,"passage","open","foyer")
    s.cut("store","stage","instruments",-6.932,0,1.421,2.46,"door","sealed","assembly")
    s.cut("cases","west","instruments",-16.38,0,1.656,2.533,"door","sealed")
    for i,x in enumerate((-6.756,-3.691,-.602,2.51,5.508)):
        s.cut("lights_"+str(i),"front","cloak" if x<-5 else "foyer",x,1.023,1.23,2.361)
    s.cut("cloak_light","west","cloak",-2.141,1.121,1.268,2.328)
    for i,z in enumerate((-5.651,-8.931,-12.261)):
        s.cut("rehearsal_"+str(i),"west","assembly",z,1.237,1.467,2.381)

    u=Storey(p,"upper",3.964)
    u.room("landing","landing",[6.58,-17.964,8.472,-12.71])
    u.room("committee","committee_room",[1.88,-17.964,6.42,-4.36])
    u.room("library","reading_room",[-8.472,-4.20,8.472,-.30])
    u.room("clerestory","double_height_void",[-8.472,-14.71,1.72,-4.36],False)
    u.room("loft","private_store",[-8.472,-17.964,1.72,-14.87],False)
    u.wall("cross","front",0,-4.20,16.944,.16)
    u.wall("string","west",6.42,-11.162,13.604,.16)
    u.wall("gallery","west",1.72,-11.162,13.604,.16)
    u.wall("loft","front",-3.376,-14.71,10.192,.16)
    u.cut("access","string","landing",-13.914,0,1.563,2.453,"passage","open","committee")
    u.cut("papers","cross","committee",4.176,0,1.542,2.397,"passage","open","library")
    u.cut("attic","gallery","committee",-16.412,0,1.082,2.195,"door","sealed","loft")
    for i,x in enumerate((-6.756,-3.691,-.602,2.51,5.508)):
        u.cut("fan_"+str(i),"front","library",x,.914,1.23,2.071)
    u.cut("books","west","library",-2.141,1.147,1.268,1.99)
    for i,z in enumerate((-5.651,-8.931,-12.261)):
        u.cut("lantern_"+str(i),"west","clerestory",z,.884,1.467,2.061)
        u.cut("audition_"+str(i),"gallery","committee",z,1.161,1.511,1.937,"window","glazed","clerestory")
    return validate(p)


def furnish(p):
    rooms={r["id"]:LevelRoom(p,r) for r in p["rooms"] if r["reachable"]}
    r=rooms["foyer"]
    desk=r.add("dispatch","joinery/ward_register",3.242,-3.737,kind="desk",solid=("wood",1.92,.934,.78))
    desk.update(terminal=[.246,1.257,.105],operator=[3.488,-2.439])
    r.add("notices","joinery/ward_board",3.263,-4.196,y=2.116)
    r.add("waiting","joinery/ward_seat",-.536,-3.784,solid=("wood",1.958,.963,.601))
    r.add("scene","homestead/landscape",-.523,-4.194,y=1.96)
    r.add("arrival","main_street/entry_mat",7.414,-1.153)
    r.post("fund",5.628,-4.196,y=1.576,label="REPAIR FUND",
           cards=[["CASES","RETURN","AFTER FIVE"],["CLAIMS","BOWS","APRIL"],["REEDS","BOX 3","PAID"],["HALL","LATE","FRIDAY"]])
    for x in (-3.197,.096,3.238,7.28):
        r.light(x,-2.147,warm=True,shadow=x==3.238)
    r=rooms["cloak"]
    r.add("coats","joinery/coat_rail",-6.812,-3.817,kind="dresser",solid=("wood",2.195,1.869,.625))
    r.light(-6.919,-2.316,warm=True)
    r=rooms["assembly"]
    # A clear central aisle bisects a fan of bench pairs. The posts sit outside the fan.
    for i in range(p["hall"]["rows"]):
        for s in (-1,1):
            for j,(offset,swing) in enumerate(((1.801,5.1),(3.937,14.7))):
                r.add(f"row_{i}_{s}_{j}","joinery/ward_seat",-3.246+offset*s,
                      -6.303-1.422*i-.411*j,180+swing*s,solid=("wood",1.958,.963,.601))
    for j,(x,z,angle) in enumerate(((-5.416,-12.681,19),(-3.514,-13.414,6),(-1.226,-13.147,-23))):
        seat=r.add(f"player_{j}","lunch_room/cafe_chair",x,z,angle,solid=("wood",.442,.837,.495,-.038))
        u,v=parts._point(seat,.031,.905)
        r.add(f"stand_{j}","joinery/lectern",u,v,180+angle,solid=("metal",.58,1.273,.529))
    r.add("conductor","joinery/lectern",-3.221,-11.011,0,solid=("wood",.792,1.295,.581))
    for j,z in enumerate((-5.621,-8.843,-12.159)):
        r.add(f"reserve_{j}","joinery/ward_seat",5.981,z,-90,solid=("wood",1.958,.963,.601))
    r.post("call",6.416,-8.822,-90,y=1.865,label="CALL TIMES",
           cards=[["REEDS","HALL","SIX"],["STRINGS","HALL","SEVEN"],["KEYS","OFFICE","MAE"],["SETS","LET OUT","NINE"]])
    r.add("time","lunch_room/wall_clock",4.019,-14.705,y=2.343)
    for x in (-5.744,-.717,3.938):
        for z in (-6.425,-9.817,-13.112):
            r.ceiling=p["floors"][1]["y"]+p["floors"][1]["clear"] if x<0 else p["floors"][0]["clear"]
            r.light(x,z,warm=True,shadow=z==-13.112)
    r=rooms["landing"]
    r.add("landing_map","homestead/landscape",7.506,-17.949,y=1.983)
    r.add("pause","valley_props/chair",7.512,-17.186,18,solid=("wood",.534,.982,.598,-.008))
    r.light(7.513,-15.787,warm=True)
    r=rooms["committee"]
    r.add("council","joinery/ward_table",4.631,-8.766,solid=("wood",1.59,.782,4.124))
    for s in (-1,1):
        for j in range(4):
            r.add(f"delegate_{s}_{j}","valley_props/chair",4.63+s*1.233,-7.247-.995*j,
                  -90*s+r.rng.uniform(-6,6),solid=("wood",.534,.982,.598,-.008))
    r.add("minutes","joinery/ward_board",4.206,-17.952,y=1.751)
    r.add("map","homestead/sorrel",6.415,-10.041,-90,y=1.934)
    for z in (-5.716,-8.122,-10.573,-13.666,-16.346):
        r.light(4.136,z,warm=True,shadow=z==-8.122)
    r=rooms["library"]
    r.add("ledgers","joinery/ward_archive",-6.781,-3.839,kind="dresser",solid=("wood",2.19,2.13,.592))
    office=r.add("desk","kit/office_desk",-3.232,-3.63,solid=("metal",2,.7875,.9472))
    put(office,"valley_props/portable_radio",.694,.788,-.207,11)
    put(office,"homestead/loose_pages",.116,.7875,.114,26)
    put(office,"valley_props/chipped_ceramic_mug",-.637,.7875,.143,-15)
    r.add("archives","joinery/ward_board",-3.23,-4.194,y=1.921)
    r.add("clerk","valley_props/chair",-4.814,-3.667,25,solid=("wood",.534,.982,.598,-.008))
    r.add("space","joinery/ward_seat",.886,-3.781,solid=("wood",1.958,.963,.601))
    r.add("print","homestead/landscape",.865,-4.195,y=1.918)
    for i,z in enumerate((-.999,-3.528)):
        r.add(f"read_{i}","parlor/mid_century_lounge_chair",7.394,z,-137+i*83,solid=("wood",.862,1.045,.896))
    r.add("folio","homestead/reading",7.977,-2.283,-90,solid=("wood",1.098,.44,.598))
    r.add("orchard","homestead/landscape",8.456,-2.24,-90,y=1.881)
    for x in (-6.824,-3.233,.419,3.899,7.015):
        r.light(x,-2.335,warm=True,shadow=x==-3.233)
    p["searches"]=[socket(f) for f in p["fixtures"] if f["id"] in ("dispatch","coats","ledgers")]
    sources=parts._sources()
    solids=[]
    for f in p["fixtures"]:
        room=rooms[f["room"]]
        if "size" in f:
            body=parts._bounds(f)
            require(inside(body,room.rect),"outside "+f["id"])
            solids.append((f["id"],room.datum,body))
        if not f["asset"].startswith("joinery/"):
            parts._check_stock(f,sources)
    for (a,y,box),(b,v,other) in combinations(solids,2):
        require(y!=v or not parts._intersects(box,other),f"{a} strikes {b}")


def compiled(**settings):
    p=program(**settings)
    furnish(p)
    return validate(p)


VIEWS={
    "front":[.7,1.025,19.51,0,4.143,-1.33,55],
    "street":[-18.381,.17,12.441,-2.788,3.737,-4.263,62],
    "approach":[2.745,1.088,6.175,7.661,1.516,.075,65],
    "porch":[7.791,1.198,3.751,7.754,1.391,-.325,68],
    "foyer":[7.714,1.651,-1.452,1.323,1.318,-3.514,68],
    "dispatch":[3.636,1.602,-2.315,3.237,1.141,-3.718,64],
    "cloak":[-5.705,1.63,-1.118,-6.897,1.161,-3.798,61],
    "assembly":[-3.197,1.638,-4.724,-3.171,1.537,-12.804,72],
    "stand":[-4.274,1.515,-13.704,-3.361,1.051,-12.719,66],
    "stage":[-3.171,1.613,-9.945,-3.48,1.873,-13.393,64],
    "program":[-3.524,1.576,-10.147,-3.186,1.111,-11.073,61],
    "audition":[2.418,6.015,-8.792,-2.362,1.781,-10.224,72],
    "overlook":[2.224,6.175,-11.937,-3.245,1.793,-13.594,60],
    "aisle":[3.026,1.633,-6.095,-2.145,2.394,-10.776,74],
    "return_view":[-6.783,1.618,-13.616,-2.673,1.663,-7.172,68],
    "stair":[7.53,1.633,-4.703,7.475,3.815,-9.535,71],
    "landing":[7.512,6.053,-15.544,7.437,4.693,-11.288,62],
    "committee":[3.539,6.037,-13.482,4.552,5.421,-7.349,69],
    "table":[4.113,6.039,-11.877,4.602,5.221,-10.118,65],
    "library":[5.167,6.06,-2.067,-3.592,5.737,-3.118,66],
    "ledgers":[-5.978,6.041,-2.074,-6.724,5.355,-3.766,66],
    "folio":[5.176,5.994,-2.091,7.641,5.275,-2.246,58],
    "west":[-22.292,-.027,-8.901,-8.752,3.373,-8.412,66],
    "dock":[-14.641,-.046,-13.081,-9.161,.748,-16.141,66],
    "casework":[-10.291,1.635,-15.806,-8.714,1.234,-16.234,67],
    "east":[13.472,1.475,5.779,6.731,3.612,-3.084,65],
    "rear":[-14.662,-.329,-22.842,-6.664,3.311,-14.254,63],
    "roof":[-17.284,18.375,12.181,-1.739,8.782,-7.142,63]
}
