"""Ashby Outfitters. Through shop, boat storage and an upstairs tackle shop."""
from .city_plan import Storey, surveyed, validate
from .plan import require


def program():
    p = surveyed("main_1821","way/207696505",0,9.20,12.52,9.61,0,.20)
    require(p["survey_sha256"]=="26bf8138322c8a4187d67f50766038bf7621fca882799ac7463caafa619d3a49",
            "Ashby site changed, recheck party wall and thresholds")
    p.update(title="Ashby Outfitters",archetype="counter_shop/1",access="full",seed=182124,
        history="Canoe outfitter near the river. Bent shafts and cracked blades went to the loft. "
                "The clerk kept rental deposits and uncollected work upstairs.",
        construction="Salvaged heart pine deck, glazed oak shop, common brick bearing walls",
        party={"east":"way/207696518"},roof="Low seamed tin, paired pots and rear scuppers",
        spawn=[1.28,-.379,2.891],
        stairs=[dict(id="street_stair",floors=["street","loft"],state="open",a="hall",b="landing",
                     rect=[-4.30,-8.06,-2.82,-2.08],steps=21,travel="-z")],
        aprons=[dict(portal="shop",span=2.05,length=1.98,drop=.459),
                dict(portal="delivery",span=1.826,length=2.92,drop=.715)],
        lamps=[[-3.939,2.436,-2.674],[-3.939,3.791,-4.848],[-3.939,5.14,-7.022],
               [1.28,2.752,.518],[-5.041,2.7,-10.242]])
    f = Storey(p,"street",3.75)
    f.room("hall","stair_hall",[-4.30,-8.06,-2.82,-.30])
    f.room("sales","retail",[-2.66,-8.06,4.30,-.30])
    f.room("receiving","stockroom",[-4.30,-12.22,4.30,-8.22])
    f.wall("string","east",-2.66,-4.18,7.76,.16)
    f.wall("counter","front",0,-8.06,8.60,.16)
    f.cut("shop","front","sales",1.28,0,1.64,2.411,"passage","open")
    for key,x,w in (("hall_light",-3.575,1.14),("tackle",-1.122,2.755),("paddles",3.248,1.836)):
        f.cut(key,"front","hall" if key=="hall_light" else "sales",x,.558,w,2.368,"shopfront")
    f.cut("vestibule","string","hall",-1.17,0,1.413,2.444,"passage","open","sales")
    f.cut("freight","counter","receiving",3.11,0,1.48,2.368,"passage","open","sales")
    f.cut("delivery","west","receiving",-10.242,0,1.256,2.304,"door","operable")
    for i,x in enumerate((-3.317,-1.549,.729,2.765)):
        f.cut(f"yard_{i}","rear","receiving",x,1.394,1.228,1.421)
    g = Storey(p,"loft",3.52)
    g.room("landing","landing",[-4.30,-12.22,-2.82,-.30])
    g.room("repair","workshop",[-2.66,-12.22,.74,-.30])
    g.room("office","office",[.90,-12.22,4.30,-7.73])
    g.room("wash","washroom",[.90,-7.57,4.30,-4.326])
    g.room("stock","stockroom",[.90,-4.166,4.30,-.30])
    for run,x,face in (("string",-2.66,"east"),("spine",.74,"west")):
        g.wall(run,face,x,-6.26,11.92,.16)
    for i,z in enumerate((-4.166,-7.57)):
        g.wall("cross"+str(i),"front",2.60,z,3.40,.16)
    g.cut("bench","string","landing",-8.993,0,1.352,2.343,"passage","open","repair")
    g.cut("staff","spine","office",-8.948,0,1.14,2.274,"door","operable","repair")
    for dest,z in (("stock",-2.136),("wash",-5.804)):
        g.cut(dest+"_entry","spine",dest,z,0,1.213,2.303,"passage","open","repair")
    for face in ("front","rear"):
        for i,x in enumerate((-3.552,-1.599,.001,1.737,3.374)):
            dest = ("landing","repair","repair","stock" if face=="front" else "office")[min(i,3)]
            g.cut(f"loft_{face}_{i}",face,dest,x,.859,1.116,1.864)
    for i,z in enumerate((-1.559,-4.591,-7.724,-10.647)):
        g.cut(f"loft_west_{i}","west","landing",z,.922,1.177,1.854)
    return validate(p)


def compiled():
    from .outfitter_furnish import fit
    p = program()
    fit(p)
    return validate(p)
