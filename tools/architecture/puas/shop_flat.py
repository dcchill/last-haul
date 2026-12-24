"""Rowan Remedies. Narrow East Main shop with a street stair and a family flat."""
from dataclasses import dataclass
from .city_plan import Storey, surveyed, validate
from .plan import require


@dataclass(frozen=True)
class Layout:
    # The two party walls and the stair pitch fix the storefront section.
    # Let the back rooms and utility court share the remaining lot depth.
    depth: float = 21.90
    seed: int = 179328
    counter_end: float = 15.82


def program(layout=Layout()):
    d, c = layout.depth, layout.counter_end
    require(21.65 <= d <= 23.24 and 15.54 <= c <= 15.9 and d-c>=5.9,
            "insufficient clearance for the bed, clerk or rear delivery")
    p = surveyed("main_1793","way/207703631",3,5.40,d,7.96,.04,.10)
    require(p["survey_sha256"]=="f892ac91a07acf87510f5d5aaccab91aaa9dbb417dc31f90be4567c4658c8d9f",
            "Rowan survey changed, recheck court, thresholds and party line")
    p.update(title="Rowan Remedies",seed=layout.seed,archetype="shop_flat/1",access="partial",
        history="A chemist took the ground shop and left the old apartment stair in use. "
                "The former finishing loft has a separate locked entrance from the service court.",
        construction="Common brick party walls, iron and figured glass front, pine floors",
        roof="Shallow fall to a pair of rear leaders, standing seams and paired flue pots",
        party={"west":"way/207703627","east":"way/207703629"},spawn=[.111,-.32,2.716],
        stairs=[dict(id="street_stair",floors=["street","flat"],state="open",a="hall",b="landing",
                     rect=[-2.40,-8.06,-.92,-2.08],steps=21,travel="-z"),
                dict(id="service",floors=["flat","attic"],state="sealed",rect=[-2.10,-d-1.11,-.18,-d-.03])],
        aprons=[dict(portal="shop",span=1.72,length=1.88,drop=.378),
                dict(portal="delivery",span=1.70,length=2.19,drop=.598)],
        lamps=[[-2.04,2.436,-2.674],[-2.04,3.791,-4.848],[-2.04,5.14,-7.022],
               [.111,2.701,.39],[1.23,2.682,-d-.457],[1.95,4.861,-2.328]])
    f = Storey(p,"street",3.75)
    f.room("hall","stair_hall",[-2.40,-8.06,-.92,-.30])
    f.room("sales","retail",[-.76,-8.06,2.40,-.30])
    f.room("dispense","pharmacy",[-2.40,-c,2.40,-8.22])
    f.room("reserve","stockroom",[-2.40,-d+.30,2.40,-c-.16])
    f.wall("string","east",-.76,-4.18,7.76,.16)
    f.wall("counter","front",0,-8.06,4.80,.16)
    f.wall("back","front",0,-c,4.80,.16)
    f.cut("shop","front","sales",.111,0,1.37,2.334,"passage","open")
    f.cut("hall_light","front","hall",-1.661,.63,1.162,2.321,"shopfront")
    f.cut("display","front","sales",1.681,.63,1.144,2.321,"shopfront")
    f.cut("vestibule","string","hall",-1.169,0,1.40,2.444,"passage","open","sales")
    f.cut("consult","counter","dispense",.29,0,1.72,2.459,"passage","open","sales")
    f.cut("stock","back","reserve",1.258,0,1.35,2.271,"passage","open","dispense")
    f.cut("delivery","rear","reserve",1.23,0,1.26,2.267,"door","operable")
    f.cut("rear_light","rear","reserve",-.723,1.30,1.337,1.504)

    flat = Storey(p,"flat",3.35)
    flat.room("landing","landing",[-2.40,-9.82,-.92,-.30])
    flat.room("living","parlor",[-.76,-9.82,2.40,-.30])
    flat.room("kitchen","kitchen",[-2.40,-14.18,2.40,-9.98])
    flat.room("passage","passage",[-2.40,-17.31,-.81,-14.34])
    flat.room("bath","washroom",[-.65,-17.31,2.40,-14.34])
    flat.room("bedroom","bedroom",[-2.40,-d+.30,2.40,-17.47])
    flat.wall("string","east",-.76,-5.06,9.52,.16)
    for name,z in (("meal",-9.82),("wash",-14.18),("bed",-17.31)):
        flat.wall(name,"front",0,z,4.80,.16)
    flat.wall("bath","west",-.81,-15.825,2.97,.16)
    flat.cut("parlor","string","landing",-8.941,0,1.352,2.343,"passage","open","living")
    flat.cut("kitchen_entry","meal","kitchen",-1.66,0,1.308,2.31,"passage","open","landing")
    flat.cut("passage_entry","wash","passage",-1.594,0,1.32,2.264,"passage","open","kitchen")
    flat.cut("bath_entry","bath","bath",-15.444,0,1.112,2.205,"door","operable","passage")
    flat.cut("bed_entry","bed","bedroom",-1.594,0,1.32,2.264,"passage","open","passage")
    top = Storey(p,"attic",3.21)
    top.room("loft","private_loft",[-2.40,-d+.30,2.40,-.30],False)
    for level in (flat,top):
        sealed = level is top
        for i,x in enumerate((-1.66,0,1.66)):
            target = "loft" if sealed else ("landing" if i==0 else "living")
            level.cut(f"{level.key}_front_{i}","front",target,x,.743,1.086,1.935)
        for i,x in enumerate((-1.16,1.16)):
            if i==0 and sealed:
                top.cut("loft_door","rear","loft",x,0,1.068,2.197,"door","sealed")
            else:
                level.cut(f"{level.key}_rear_{i}","rear","loft" if sealed else "bedroom",
                          x,.924,1.088,1.739)
    return validate(p)


def compiled(layout=Layout()):
    from .shop_flat_furnish import fit
    p = program(layout)
    fit(p)
    return validate(p)
