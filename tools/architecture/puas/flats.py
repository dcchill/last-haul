"""Closed shop flats. Service stair and apartment height depend on the old shop."""
from .city_plan import Storey, surveyed, validate
from .plan import require


def cleaners(depth=20.32, bays=4):
    require(19.41<=depth<=20.42 and type(bays) is int and bays in (4,5),
            "laundry party wall or upper pier spacing")
    p = surveyed("n18_116","way/207710041",5,9.12,depth,8.89,0,.20)
    require(p["survey_sha256"]=="58ebd8e21ac832d4dde6fbba976996a12d712d8436315c4ccafba910625c207b",
            "North 18th survey changed, recheck both party walls and alley")
    p.update(title="Laurel Cleaners",archetype="shop_flat/1",seed=116473,pattern="cleaners",
        access="inaccessible",aprons=[],loot_table="",bays=bays,
        history="Two flats above a steam laundry. A pressing room went in behind the family stair. "
                "Boxed returns wait in the front window.",
        party={"west":"way/207710033","east":"way/207710034"},
        construction="Pressed brick and limestone, riveted bay windows on a cast sill",
        roof="Parapet stairs over paired flue pots. The steam duct exits over the back wall.",
        stairs=[dict(id="house",floors=["street","flat","garret"],state="sealed",
                     rect=[-4.26,-10.25,-2.694,-.30])],
        lamps=[[-3.477,2.666,.304],[1.099,2.739,.359],[-1.133,2.501,-.357],
               [3.116,2.298,-.358],[1.625,2.783,-depth-.411]])
    rear,split=-depth+.3,-depth*.593
    ground=Storey(p,"street",4.282)
    ground.room("vestibule","private_stair",[-4.26,split,-2.694,-.30],False)
    ground.room("counter","laundry_counter",[-2.526,split,4.26,-.30],False)
    ground.room("steam","pressing_room",[-4.26,rear,4.26,split-.18],False)
    ground.wall("stair","east",-2.526,(split-.3)/2,-split-.3,.168)
    ground.wall("steam","front",0,split,8.52,.18)
    ground.cut("private","front","vestibule",-3.477,0,1.122,2.46,"door","sealed")
    ground.cut("shop","front","counter",1.099,0,1.433,2.46,"door","sealed")
    ground.cut("machine","front","counter",-1.106,.432,2.538,2.735,"shopfront")
    ground.cut("forms","front","counter",3.113,.661,2.021,2.506,"shopfront")
    ground.cut("through","steam","steam",-.281,0,1.46,2.473,"door","sealed","counter")
    ground.cut("delivery","rear","steam",1.625,0,1.627,2.515,"door","sealed")
    for i,u in enumerate((-3.296,-1.326,3.47)):
        ground.cut(f"drying_{i}","rear","steam",u,1.479,1.162,1.446)
    for level,name,height in ((0,"flat",3.322),(1,"garret",3.182)):
        g=Storey(p,name,height)
        living=name+"_living"
        kitchen=name+"_kitchen"
        bedroom=name+"_bedroom"
        home=-8.415+level*1.416
        g.room(living,"parlor",[-4.26,home,4.26,-.30],False)
        g.room(kitchen,"kitchen",[-4.26,rear,-.287,home-.18],False)
        g.room(bedroom,"bedroom",[-.107,rear,4.26,home-.18],False)
        g.wall("cross","front",0,home,8.52,.18)
        g.wall("private","east",-.107,(rear+home-.18)/2,home-.18-rear,.18)
        for room,x in ((kitchen,-1.87),(bedroom,2.35)):
            g.cut(room+"_link","cross",room,x,0,1.169,2.157,"door","sealed",living)
        for i in range(bays):
            u=8.52*((i+.5)/bays-.5)
            g.cut(f"{living}_{i}","front",living,u,.706,1.238,1.875)
        g.cut(name+"_porch","rear",kitchen,-1.348,0,1.104,2.366,"door","sealed")
        for i,u in enumerate((-3.173,.941,3.146)):
            g.cut(f"{name}_rear_{i}","rear",kitchen if i==0 else bedroom,u,.837,1.135,1.785)
    return validate(p)


def gallery(depth=24.70, wing=13.38):
    require(23.3<=depth<=25.68 and 12.72<=wing<=14.29 and depth-wing>9.45,
            "gallery needs space for the warehouse lantern")
    p = surveyed("main_1891","way/207696513",0,11.12,depth,12.29,0,.20)
    require(p["survey_sha256"]=="67ab1622e6f114200c05d770498a11c76a02c61a75fd39a3b9aa8841878b9e9e",
            "Fenwick site changed, recheck the inset and high ground")
    p.update(title="Fenwick Furnishings",seed=189103,archetype="shop_flat/1",pattern="gallery",
        access="inaccessible",aprons=[],loot_table="",wing=wing,party={},
        history="The lamp showroom lies well back from Main. A single-storey assembly shed "
                "adjoins the former owner's flat and east stair.",
        construction="Red brick warehouse with jack arches, a later glazed storefront and a separate east porch",
        roof="Lantern over the assembly shed and a hipped tin roof on the front apartment",
        stairs=[dict(id="private",floors=["street","flat"],state="sealed",
                     rect=[3.477,-10.136,5.26,-1.228])],
        lamps=[[-.963,2.986,.648],[-3.524,2.75,-.401],[1.653,2.769,-.436],
               [4.411,2.79,.431],[.158,2.943,-depth-.418]])
    g=Storey(p,"street",4.758)
    cut=-wing+.015
    rear=-depth+.30
    g.room("showroom","lighting",[-5.26,cut,3.285,-.3],False)
    g.room("hall","private_stair",[3.477,cut,5.26,-.3],False)
    g.room("warehouse","assembly_floor",[-5.26,rear,5.26,cut-.185],False)
    g.wall("hall","east",3.477,(cut-.3)/2,-cut-.3,.192)
    g.wall("shed","front",0,cut,10.52,.185)
    g.cut("delivery","rear","warehouse",.158,0,2.291,2.758,"door","sealed")
    g.cut("loading","shed","warehouse",-.896,0,1.69,2.59,"door","sealed","showroom")
    g.cut("side","front","hall",4.411,0,1.157,2.424,"door","sealed")
    g.cut("show","front","showroom",-.963,0,1.67,2.664,"door","sealed")
    for i,x in enumerate((-3.529,1.654)):
        g.cut(f"display_{i}","front","showroom",x,.593,2.741,2.616,"shopfront")
    for side in ("west","east"):
        for i,z in enumerate((-2.491,-6.673,-10.367,-wing-2.653,-depth+2.823)):
            dest="warehouse" if i>2 else ("showroom" if side=="west" else "hall")
            g.cut(f"{side}_arch_{i}",side,dest,z,1.396 if i<3 else 1.824,1.76,2.343 if i<3 else 1.878)
    for i,x in enumerate((-3.175,3.256)):
        g.cut(f"rear_{i}","rear","warehouse",x,1.835,1.622,1.867)
    home=Storey(p,"flat",3.658)
    p["volumes"][-1]["rect"][1]=-wing
    for wall in p["walls"]:
        if wall["floor"]!="flat":
            continue
        if wall["face"]=="rear":
            wall["z"]=-wing
        elif wall["face"] in ("east","west"):
            wall.update(z=-wing/2,span=wing-.60)
    home.room("parlor","parlor",[-5.26,-6.693,5.26,-.30],False)
    home.room("bedroom","bedroom",[-5.26,-wing+.3,.412,-6.873],False)
    home.room("kitchen","kitchen",[.592,-wing+.3,5.26,-6.873],False)
    home.wall("back","front",0,-6.693,10.52,.18)
    home.wall("spine","east",.592,(-wing+.30-6.873)/2,wing-7.173,.18)
    for dest,x in (("bedroom",-1.286),("kitchen",2.784)):
        home.cut(dest+"_link","back",dest,x,0,1.115,2.159,"door","sealed","parlor")
    for i,x in enumerate((-4.089,-2.114,.011,2.112,4.109)):
        home.cut(f"upper_arch_{i}","front","parlor",x,.614,1.428,2.414)
    for side in ("east","west"):
        for i,z in enumerate((-2.074,-4.863,-8.306,-wing+2.104)):
            dest="parlor" if i<2 else ("bedroom" if side=="west" else "kitchen")
            home.cut(f"side_{side}_{i}",side,dest,z,.856,1.196,1.953)
    for i,x in enumerate((-3.709,-1.142,1.959,4.024)):
        home.cut(f"utility_{i}","rear","bedroom" if i<2 else "kitchen",x,1.119,1.157,1.679)
    return validate(p)
