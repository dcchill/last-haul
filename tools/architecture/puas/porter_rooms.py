"""Street lodging desks and caretaker rooms on a deep, single-return plan."""
from .city_furnish import put
from .lunch_sites_furnish import FittedRoom


def furnished(room,g,x):
    # Both floor plans require the front cross aisle and the full measured
    # kitchen approach. The retaining-wall house has a single office window.
    if not (g.s["deep"] and x.S==1 and 5.18<=x.width<=5.59 and 4.44<=g.s["office"]<4.77):
        return False
    p=room.plan
    count=sum(o["id"].startswith("office_front") for o in p["openings"])
    if count not in (1,2):
        return False
    office=FittedRoom(p,next(a for a in p["rooms"] if a["id"]=="office"))
    desk=next(f for f in p["fixtures"] if f["id"]=="manager")
    u,_,z=desk["at"]
    # Flush mats leave the side passage to the equipment room unobstructed.
    office.add("queue","main_street/entry_mat",u,z+.961,y=.005)
    duty=next(n for n in p["notices"] if n["id"]=="duties")
    if count==2:
        duty["cards"]=[["BELLS","TEST","7 AM"],["FLAT","3A","9 AM"],["PARTS","HOLD","1 PM"],["LATE","SHIFT","9 PM"]]
        bells(room,x)
    else:
        duty["cards"]=[["RENT","SLIPS","6 AM"],["EARLY","COUNT","9 AM"],["LATE","COUNT","8 PM"],["BOOK","CLOSE","9 PM"]]
        office.add("receipt_box","valley_props/torn_shipping_envelope",u+.873,z+.161,-4,y=1.022)
        accounts(room,x)
    return True


def bells(r,x):
    # A bench for changing the bell coil sits below the service docket.
    # The visitor faces the caretaker from behind the long table.
    f=r.add("bell_samples","valley_props/shopbench",x.x(.499),-3.981,90,
            solid=("wood",2.45,.9,.82))
    put(f,"merchants/supply_carton",-.973,.9,.054,-6)
    put(f,"valley_props/tangled_wire_scraps",-.583,.9026,.112)
    put(f,"valley_props/tool_box",.778,.9006,-.066,9)
    r.post("winter",x.x(.009),-3.94,90,y=1.883,label="WINTER SERVICE",
           cards=[["LOBBY","CALL","1A"],["COIL","ORDER","2A"],["COIL","FIT","2B"],["TEST","AGAIN","3A"]])
    r.add("switch_seat","lunch_room/stool",x.x(1.286),-3.635,7,solid=("metal",.374,.793,.374))
    r.add("sofa","valley_props/sofa",x.x(2.627),-5.149,y=.002,solid=("wood",2.014,.931,.946,-.013))
    r.add("shade","homestead/standard",x.x(1.254),-5.223,12,solid=("metal",.425,1.495,.425))
    r.add("clock_flat","lunch_room/wall_clock",x.x(1.311),-5.711,y=2.061)
    r.add("coast","homestead/landscape",x.x(2.719),-5.711,y=1.691)
    r.add("coffee_table","homestead/reading",x.x(2.652),-3.937,solid=("wood",1.1,.44,.6))
    r.add("manual","homestead/loose_pages",x.x(2.702),-3.991,7,y=.44)
    r.add("thermos","main_street/coffee",x.x(2.318),-3.944,19,y=.44)
    r.add("floor_mat","homestead/braid",x.x(2.634),-4.199,y=.005)["span"]=[2.36,2.041]
    r.light(x.x(1.242),-3.867,warm=True,shadow=True)


def accounts(r,x):
    desk=r.add("rent_books","kit/office_desk",x.x(.547),-3.826,90,
               solid=("metal",2,.7875,.9472))
    put(desk,"valley_props/portable_radio",.578,.788,-.16,14)
    put(desk,"homestead/loose_pages",-.122,.7875,.168,-12)
    put(desk,"main_street/coffee",.693,.7875,.25,16)
    r.post("balance",x.x(.009),-3.815,90,y=1.929,label="NIGHT PORTER",
           cards=[["RENT","PAID","1A"],["RENT","DUE","3A"],["SHIFT","EARLY","6 AM"],["SHIFT","LATE","8 PM"]])
    r.add("clerk","lunch_room/cafe_chair",x.x(1.479),-3.746,-81,solid=("metal",.442,.837,.495,-.038))
    r.add("lamp","homestead/standard",x.x(.457),-5.261,19,solid=("metal",.425,1.495,.425))
    r.add("bureau","valley_props/dresser",x.x(1.739),-5.354,solid=("wood",1.2,1.727,.578,.018))
    r.add("visitor","parlor/mid_century_lounge_chair",x.x(2.913),-4.338,-43,
          solid=("wood",.862,1.045,.896))
    r.add("clock_flat","lunch_room/wall_clock",x.x(1.664),-5.709,y=2.122)
    r.add("watercolor","homestead/sorrel",x.x(2.889),-5.709,y=1.625)
    r.add("side_table","homestead/reading",x.x(2.689),-3.073,solid=("wood",1.1,.44,.6))
    r.add("late_supper","homestead/place",x.x(2.385),-3.073,-8,y=.443)
    r.add("late_slip","valley_props/torn_shipping_envelope",x.x(2.939),-3.069,6,y=.442)
    r.add("day_rug","homestead/braid",x.x(2.296),-3.644,y=.005)["span"]=[2.447,2.427]
    r.light(x.x(1.258),-3.995,warm=True,shadow=True)


def details(p,v):
    for f in p["fixtures"]:
        if f["id"]=="bell_samples":
            a,_,b=f["at"]
            v["ringer"]=[a+1.325,1.591,b+.625,a+.081,1.167,b,47]
        if f["id"]=="receipt_box":
            d=next(d for d in p["fixtures"] if d["id"]=="rent_books")
            a,_,b=d["at"]
            v["rent"]=[a+1.336,1.634,b+1.009,a+.012,1.036,b,51]
