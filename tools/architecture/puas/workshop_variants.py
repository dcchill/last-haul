"""East Main watch repair and cycle works. Each lot has a separate circulation plan."""
from .city_plan import Storey, surveyed, validate, world
from .workshop_variants_furnish import fit


def watch():
    p = surveyed("main_1795","way/207703629",2,5.56,22.26,8.24,0,.23)
    p.update(title="Hale Watch Repair",seed=179524,archetype="workshop/1",pattern="watch",
             usage="industrial",access="partial",spawn=[-1.419,-.49,3.142],
             history="A watchmaker serviced railway clocks here. The last movement was left in the clamp.",
             construction="Fluted iron storefront, timber floors and two long brick party walls",
             roof="Tin cornice over a narrow tar roof draining to a rear garden",
             party={"west":"way/207703631","east":"way/207703626"},
             lamps=[[-1.43,2.825,.636],[1.44,1.712,-10.747]],
             stairs=[dict(id="private",floors=["street","lease","attic"],state="sealed",
                          rect=[.67,-21.96,2.48,-15.34])],
             aprons=[dict(portal="shop",span=1.79,length=2.046,drop=.536)])
    f = Storey(p,"street",4.02)
    f.room("display","showroom",[-2.48,-6.84,2.48,-.30])
    f.room("repair","workshop",[-2.48,-15.18,2.48,-7.0])
    f.room("timing","repair",[-2.48,-21.96,.51,-15.34])
    f.room("flight","stair_hall",[.67,-21.96,2.48,-15.34],False)
    f.wall("screen","front",0,-6.84,4.96,.16)
    f.wall("quiet","front",0,-15.18,4.96,.16)
    f.wall("string","east",.67,-18.65,6.62,.16)
    f.cut("shop","front","display",-1.419,0,1.309,2.39,"door","operable")
    f.cut("glass","front","display",.965,.637,2.478,2.373,"shopfront")
    f.cut("workdoor","screen","repair",-1.435,0,1.539,2.34,"passage","open","display")
    f.cut("hatch","screen","repair",.883,1.24,2.197,1.349,"window","glazed","display")
    f.cut("balance","quiet","timing",-.718,0,1.451,2.32,"passage","open","repair")
    f.cut("private","quiet","flight",1.547,0,1.078,2.31,"door","sealed","repair")
    f.cut("yard_sash","rear","timing",-.979,1.13,1.636,1.696)
    f.cut("step_sash","rear","flight",1.555,1.465,.849,1.617)
    for label,height,sill in (("lease",3.44,.744),("attic",3.20,.806)):
        f = Storey(p,label,height)
        f.room(label,"office" if label=="lease" else "storage",[-2.48,-15.18,2.48,-.30],False)
        f.room(label+"_hall","private_hall",[-2.48,-21.96,2.48,-15.34],False)
        f.wall("quiet","front",0,-15.18,4.96,.16)
        f.cut(label+"_entry","quiet",label+"_hall",-.718,0,1.19,2.26,"door","sealed",label)
        for i,x in enumerate((-1.596,0,1.596)):
            f.cut(f"{label}_arch_{i}","front",label,x,sill,1.043,height-sill-.551)
        for i,x in enumerate((-1.252,1.347)):
            f.cut(f"{label}_rear_{i}","rear",label+"_hall",x,1.009,1.299,1.725)
    return validate(fit(p))


def wheel():
    p = surveyed("main_1809","way/207696506",5,11.44,11.38,10.535,0,.23)
    p.update(title="Canal Cycle Works",seed=180953,archetype="workshop/1",pattern="wheel",
             usage="industrial",access="partial",spawn=[3.816,-.68,3.33],
             history="Courier riders came in from the alley. Wheel orders still hang over the truing jig.",
             construction="Brick piers, trussed steel wheel room, a timber lean-to on the lane",
             roof="Raised gable, ridge ventilator and folded zinc cover to the wheel racks",
             party={},lamps=[[3.81,2.711,.614],[-3.29,2.669,-11.986],[2.58,3.218,-16.154]],
             stairs=[dict(id="club",floors=["street","lease"],state="sealed",
                          rect=[-1.608,-11.08,5.42,-9.3])],
             aprons=[dict(portal="shop",span=1.936,length=2.346,drop=.728),
                     dict(portal="lane",span=1.891,length=1.88,drop=.282)])
    rect=[-.54,-19.4,5.70,-11.38]
    a,b,c,d=rect
    p["yard"]=dict(rect=rect,ring=[world(p,x,z) for x,z in ((a,b),(c,b),(c,d),(a,d))])
    f = Storey(p,"street",4.61)
    f.room("counter","showroom",[.348,-4.736,5.42,-.3])
    f.room("fitting","workshop",[-5.42,-9.14,.188,-.3])
    f.room("machine","repair",[.348,-9.14,5.42,-4.896])
    f.room("dispatch","receiving",[-5.42,-11.08,-1.768,-9.3])
    f.room("flight","private_hall",[-1.608,-11.08,5.42,-9.3],False)
    f.wall("line","east",.348,-4.72,8.84,.16)
    f.wall("cash","front",2.884,-4.736,5.072,.16)
    f.wall("rear_wall","front",0,-9.14,10.84,.16)
    f.wall("string","east",-1.608,-10.19,1.78,.16)
    f.cut("shop","front","counter",3.816,0,1.42,2.41,"door","operable")
    f.cut("rim_light","front","counter",1.731,.805,1.947,2.44)
    f.cut("works_arch_bay","front","fitting",-2.553,.928,3.759,3.197)
    f.cut("cycle_gate","line","fitting",-1.886,0,1.797,2.538,"passage","open","counter")
    f.cut("tool_gate","line","fitting",-6.041,0,1.643,2.43,"passage","open","machine")
    f.cut("open","cash","machine",3.887,0,1.598,2.454,"passage","open","counter")
    f.cut("pass","rear_wall","dispatch",-3.27,0,1.948,2.625,"passage","open","fitting")
    f.cut("club","rear_wall","flight",4.125,0,1.131,2.26,"door","sealed","machine")
    f.cut("lane","rear","dispatch",-3.27,0,1.36,2.38,"door","operable")
    for i,z in enumerate((-2.52,-6.598)):
        f.cut(f"worklight_{i}","west","fitting",z,2.42,2.156,1.245)
    f=Storey(p,"lease",3.303)
    f.room("club","private_hall",[-5.42,-8.188,5.42,-.3],False)
    f.room("landing","landing",[-5.42,-11.08,5.42,-8.348],False)
    f.wall("screen","front",0,-8.188,10.84,.16)
    f.cut("landing_gate","screen","landing",3.931,0,1.185,2.28,"door","sealed","club")
    for i,x in enumerate((-4.191,-1.398,1.398,4.191)):
        f.cut(f"club_{i}","front","club",x,.832,1.803,1.899)
        f.cut(f"landing_{i}","rear","landing",x,1.131,1.309,1.439)
    for i,z in enumerate((-2.646,-6.227)):
        f.cut(f"side_{i}","west","club",z,.99,1.461,1.803)
    return validate(fit(p))
