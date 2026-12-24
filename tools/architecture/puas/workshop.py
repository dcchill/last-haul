"""Franklin Coil, a repair bay with a separate winding bench and upstairs accounts."""
from .city_plan import Storey, surveyed, validate


def program():
    p = surveyed("main_1787","way/207703625",4,10.26,29.4,7.26,.065,.08)
    p.update(title="Franklin Coil", seed=178797, archetype="workshop/1",access="conditional",
        condition="main_1787_service",
        history="An armature repairer supplying the luncheonette. The last service call left a generator on the bench.",
        roof="Stepped brick gable, high office roof and long low repair bay",
        construction="Heavy timber joists on notched saddles, brick fire walls, iron carriage lintel",
        party={"west":"way/207703630","east":"way/207703632"},
        spawn=[-3.36,-.335,3.05], usage="industrial",
        stairs=[dict(id="stair", floors=["street","loft"], state="open", a="hall", b="gallery",
                     rect=[3.22,-9.31,4.83,-2.78], steps=24, travel="-z")],
        aprons=[dict(portal="shop",span=1.83,length=.82,drop=.192)])
    street = Storey(p,"street",4.18)
    street.room("intake","workshop",[-4.83,-11.61,3.06,-.30])
    street.room("hall","stair_hall",[3.22,-11.61,4.83,-.30])
    street.room("work","repair",[-4.83,-21.38,4.83,-11.77])
    street.room("parts","stockroom",[-4.83,-29.10,4.83,-21.54])
    street.wall("bench","front",0,-11.61,9.66,.16)
    street.wall("string","east",3.22,-5.955,11.31,.16)
    street.wall("reserve","front",0,-21.38,9.66,.16)
    street.cut("shop","front","intake",-3.36,0,1.35,2.32,"door","conditional")
    p["openings"][-1].update(reader=[-2.22,1.39,.121],condition=p["condition"])
    street.cut("overhead","front","intake",.555,0,4.33,3.365,"door","sealed")
    street.cut("light","front","hall",4.057,1.24,1.02,1.969)
    street.cut("stair_gate","string","intake",-1.41,0,1.694,2.46,"passage","open","hall")
    street.cut("plant","bench","work",-3.36,0,1.81,2.6,"passage","open","intake")
    street.cut("stores","reserve","parts",1.24,0,1.9,2.6,"passage","open","work")
    for i,x in enumerate((-3.28,0,3.28)):
        street.cut(f"high_{i}","rear","parts",x,2.05,1.86,1.307)
    p["depth"] = 11.91
    upper = Storey(p,"loft",3.46)
    p["depth"] = 29.4
    upper.room("gallery","landing",[3.22,-11.61,4.83,-9.31])
    upper.room("contracts","office",[-4.83,-11.61,3.06,-.3])
    upper.wall("string","east",3.22,-5.955,11.31,.16)
    upper.cut("account","string","contracts",-10.32,0,1.53,2.46,"passage","open","gallery")
    for i,x in enumerate((-3.601,-.955,1.672)):
        upper.cut(f"contracts_{i}","front","contracts",x,.92,1.55,1.954)
    for i,x in enumerate((-2.85,1.109)):
        upper.cut(f"yard_{i}","rear","contracts",x,1.17,1.903,1.44)
    upper.cut("landing_light","rear","gallery",4.022,1.27,.93,1.34)
    return validate(p)


def compiled():
    from .workshop_furnish import fit
    p = program()
    fit(p)
    return validate(p)
