"""Riverbend Pattern Works, an adapted freight house and separately leased upper bays."""
from .city_plan import Storey, surveyed, validate, world
from .plan import require

BAYS = [-9.275, -5.565, -1.855, 1.855, 5.565, 9.275]


def ground(p, height):
    f = Storey(p, "street", height)
    d = p["depth"]
    f.room("hall", "stair_hall", [-10.9,-14.3,-9.16,-.30])
    f.room("shipper", "reception", [-9,-6.9,-.16,-.30])
    f.room("workroom", "workshop", [0,-14.3,10.9,-.3])
    f.room("stores", "stockroom", [-9,-14.3,-.16,-7.06])
    f.room("loading", "warehouse", [-10.9,-d+.3,10.9,-14.52])
    f.wall("string","east",-9,-7.3,14,.16)
    f.wall("transfer","east",0,-7.3,14,.16)
    f.wall("cage","front",-4.58,-6.9,8.84,.16)
    f.wall("dock","front",0,-14.3,21.8,.22)
    f.cut("tenant","front","shipper",-5.565,0,1.52,2.44,"door","conditional")
    p["openings"][-1].update(reader=[-4.42,1.421,.143],condition=p["condition"])
    f.cut("pickup","front","workroom",5.565,0,2.924,3.29,"door","sealed")
    f.cut("stair_entry","string","hall",-1.735,0,1.811,2.532,"passage","open","shipper")
    f.cut("ticket","transfer","shipper",-2.482,0,1.77,2.52,"passage","open","workroom")
    f.cut("cage_entry","cage","stores",-7.094,0,1.423,2.394,"door","operable","shipper")
    f.cut("bundle","dock","loading",-4.731,0,2.112,2.888,"passage","open","stores")
    f.cut("dispatch","dock","loading",5.246,0,2.388,2.987,"passage","open","workroom")
    f.cut("freight","rear","loading",.0,0,4.903,3.53,"door","sealed")
    f.cut("receiving","rear","loading",-7.144,0,1.27,2.347,"door","sealed")
    f.cut("stair_window","front","hall",-10.027,1.237,1.203,2.12)
    for i in (2,3,5):
        f.cut(f"show_{i}","front","shipper" if i==2 else "workroom",BAYS[i],.838,2.312,2.402)
    for i,z in enumerate((-1.294,-5.16,-8.048,-11.978,-16.788,-20.722,-24.289)):
        f.cut(f"lane_{i}","west","hall" if i<4 else "loading",z,1.864 if i<4 else 1.549,
              1.473 if i<4 else 2.017,1.777)
    for i,x in enumerate((-4.003,4.23,8.45)):
        f.cut(f"dock_{i}","rear","loading",x,1.738,1.931,1.676)


def studio(p,height):
    f=Storey(p,"loft",height)
    f.room("landing","landing",[-10.9,-14.3,-9.16,-11.3])
    f.room("draft","studio",[-9,-14.3,.91,-.30])
    f.room("office","office",[1.07,-6.92,10.9,-.3])
    f.room("break","break_room",[1.07,-14.30,10.9,-7.08])
    f.wall("string","east",-9,-7.3,14,.16)
    f.wall("leases","east",1.07,-7.3,14,.16)
    f.wall("lunch","front",5.985,-6.92,9.83,.16)
    f.cut("up","string","landing",-12.791,0,1.798,2.427,"passage","open","draft")
    f.cut("clerks","leases","draft",-2.784,0,1.459,2.338,"door","operable","office")
    f.cut("staff","leases","draft",-11.893,0,1.655,2.345,"passage","open","break")
    f.cut("tea","lunch","break",7.662,0,1.671,2.345,"passage","open","office")
    f.cut("lift_gate","rear","break",9.315,0,1.202,2.308,"door","sealed")
    for i,x in enumerate((-5.565,-1.855,2.495,5.565,9.275),1):
        f.cut(f"lease_{i}","front","draft" if i<3 else "office",x,.794,1.918,2.118)
    for i,x in enumerate((-6.44,-2.736,2.854,6.215)):
        f.cut(f"north_{i}","rear","draft" if i<2 else "break",x,1.481,1.908,1.573)
    f.cut("landing_light","west","landing",-12.84,1.053,1.39,1.93)


def private(p,key,height):
    f=Storey(p,key,height)
    a,b,c=key+"_west",key+"_east",key+"_lobby"
    f.room(a,"studio",[-10.9,-10.43,-.09,-.3],False)
    f.room(b,"office",[.09,-10.43,10.9,-.3],False)
    f.room(c,"private_lobby",[-10.9,-14.3,10.9,-10.61],False)
    f.wall("demise","east",.09,-5.365,10.13,.18)
    f.wall("lobby","front",0,-10.43,21.8,.18)
    for j,x in enumerate((-5.565,5.565)):
        f.cut(f"{key}_suite_{j}","lobby",c,x,0,1.254,2.184,"door","sealed",a if j==0 else b)
    f.cut(key+"_lift","rear",c,9.315,0,1.202,2.308,"door","sealed")
    for i,x in enumerate(BAYS):
        f.cut(f"{key}_show_{i}","front",a if i<3 else b,x,.818,1.788,1.936)
        if i<5:
            f.cut(f"{key}_shaft_{i}","rear",c,x,.953,1.623,1.726)
    for i,z in enumerate((-2.178,-5.806,-9.13,-12.74)):
        f.cut(f"{key}_flank_{i}","west",a if i<3 else c,z,.912,1.61,1.883)


def program(rear_depth=14.2, rise=4.37, lease="pattern", banks=3):
    require(12.8<=rear_depth<=15.8 and 4.32<=rise<=4.52 and lease in ("pattern","survey")
            and type(banks) is int and banks in (2,3),"unqualified loft program")
    p=surveyed("n19_101","way/207696517",0,22.4,round(14.6+rear_depth,5),12.74,0,.245)
    require(p["survey_sha256"]=="f486b7e5989b65127fa3f7faf1544db6c92270dadb84b2ca6982978db5fbb61d",
            "recheck delivery court, thresholds and neighboring outlines")
    d=p["depth"]
    p.update(title="Riverbend Pattern Works",seed=191019,archetype="loft_conversion/1",
        access="conditional",condition="n19_101_lease",usage="industrial",loot_table="tool_cabinet",
        history="Parcel freight house converted for printed textile patterns. Deane Market holds the lower lease. "
                "The freight lift and upper suites are barred pending repairs.",
        construction="Segmental brick recesses, cast apron plates, paired timber bents and a steel hoist rail",
        roof="Brick lift overrun and cornice, lower sawtooth sorting shed with north lights",
        party={"east_a":"way/207696487","east_b":"way/207696495","east_c":"way/207696488",
               "east_d":"way/207696491","rear":"way/207696500"},
        spawn=[-5.565,-.652,3.474], depot=dict(lease=lease,banks=banks),
        aprons=[dict(portal="tenant",span=2.112,length=2.695,drop=.622)],
        stairs=[dict(id="stair",floors=["street","loft"],state="open",a="hall",b="landing",
                     rect=[-10.9,-11.3,-9.16,-3.3],steps=25,travel="-z"),
                dict(id="lift",floors=["loft","lease","attic"],state="sealed",rect=[8.01,-16.838,10.684,-14.6])],
        yard=dict(rect=[-11.2,-47.3,11.2,-d],ring=[world(p,x,z) for x,z in
                  [(-11.2,-d),(11.2,-d),(11.2,-47.3),(-11.2,-47.3)]]),
        lamps=[[-5.565,3.011,.744],[-10.52,2.479,-3.894],[-10.521,4.022,-6.802],
               [-10.521,5.641,-9.71],[0,3.378,-d-1.549]])
    ground(p,rise)
    p["depth"]=14.6
    studio(p,3.72)
    private(p,"lease",3.47)
    private(p,"attic",3.456)
    p["depth"]=d
    return validate(p)


def compiled(**settings):
    from .loft_conversion_furnish import fit
    p=program(**settings)
    fit(p)
    return validate(p)
