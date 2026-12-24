"""Alternative walk-up room programs. Share floor heights and kitchen service points."""
from .city_furnish import put


def study(r,g,x):
    from .porter_rooms import furnished
    if furnished(r,g,x):
        return
    # A night porter balances rent slips at a second desk. The chair faces the
    # books along the office partition. The wall clock is visible from the door.
    side=x.S
    desk=r.add("rent_books","kit/office_desk",x.x(.547),-3.826,90*side,solid=("metal",2,.7875,.9472))
    put(desk,"valley_props/portable_radio",.578,.788,-.16,14)
    put(desk,"homestead/loose_pages",-.122,.7875,.168,-12)
    put(desk,"main_street/coffee",.693,.7875,.25,16)
    r.add("clerk","lunch_room/cafe_chair",x.x(1.479),-3.746,-81*side,solid=("metal",.442,.837,.495,-.038))
    r.add("lamp","homestead/standard",x.x(.457),-5.261,19,solid=("metal",.425,1.495,.425))
    r.add("visitor","parlor/mid_century_lounge_chair",x.x(2.809),-4.049,-68*side,solid=("wood",.862,1.045,.896))
    r.add("clock_flat","lunch_room/wall_clock",x.x(2.078),r.rect[1]+.012,y=1.941)
    for i,v in enumerate(("fern","sorrel")):
        r.add("etching_"+str(i),"homestead/"+v,x.x(.009),-3.632-.477*i,90*side,y=1.762)
    r.light(x.x(1.246),-3.966,warm=True,shadow=True)


def spare(r,g,x):
    # A spare cot and chair were moved into this sitting room while upstairs
    # rooms were uninhabitable. The empty wardrobe stands along the same wall.
    side=x.S
    r.add("cot","valley_props/bed_single",x.x(1.174),-4.724,90*side,solid=("wood",1.044,.686,2.06))
    r.add("spread","homestead/single",x.x(1.174),-4.724,90*side)
    r.add("head","homestead/fern",x.x(.012),-4.633,90*side,y=1.68)
    r.add("clothing","valley_props/wardrobe",x.x(.462),-3.232,90*side,solid=("wood",1.22,2.004,.71,.028))
    r.add("reading","homestead/reading",x.x(2.01),-3.544,0,solid=("wood",1.1,.44,.6))
    r.add("novel","homestead/loose_pages",x.x(1.917),-3.563,14,y=.441)
    r.add("easy","parlor/mid_century_lounge_chair",x.x(2.225),-2.584,-164*side,
          solid=("wood",.862,1.045,.896))
    r.add("mat_living","main_street/entry_mat",x.x(2.801),-4.644,90*side)
    r.light(x.x(1.921),-3.767,warm=True,shadow=True)


def family(r,g,x):
    # Preserve the aisle to the adjoining bedroom and keep enough clear
    # floor in front of the sofa to pull out the family dining chairs.
    r.add("sofa","valley_props/sofa",x.x(1.894),-5.111,0,y=.002,solid=("wood",2.014,.931,.946,-.013))
    r.add("lamp","homestead/standard",x.x(.448),-5.128,23,solid=("metal",.425,1.495,.425))
    r.add("table","homestead/dining",x.x(1.698),-3.223,90*x.S,y=.001,solid=("wood",1.619,.991,1.666))
    for sign in (-1,1):
        r.add("bowl_"+("a" if sign<0 else "b"),"homestead/place",x.x(1.663),-3.222+sign*.405,91*sign,y=.767)
    r.add("recipe","homestead/loose_pages",x.x(1.849),-3.192,16,y=.765)
    r.add("keepsakes","homestead/plate_shelf",x.x(.012),-3.147,90*x.S,y=1.833)
    r.add("print","homestead/landscape",x.x(1.849),r.rect[1]+.011,y=1.65)
    r.light(x.x(1.697),-3.236,warm=True,shadow=True)


def living(r,g,x):
    {"rooms":spare,"porters":study,"tenement":family}[g.s["trade"]](r,g,x)
    r.light(x.x(x.width-1.476),-1.841,warm=True)


def meal_setting(r,g):
    # Use the breakfast nook for food preparation in the flat that seats
    # the whole household in the sitting room. Keep the pantry search clear.
    if g.s["trade"]!="tenement":return
    old=next(f for f in r.plan["fixtures"] if f["id"]=="meal")
    x,_,z=old["at"]
    r.plan["fixtures"][:]=[f for f in r.plan["fixtures"] if f["room"]!="kitchen"
                           or f["id"] not in {"meal","place","cup","mail"}]
    block=r.add("baker","valley_props/shopbench",x,z,90*g.S,solid=("wood",2.45,.9,.82))
    put(block,"homestead/pots",-.779,.9,-.088,8)
    put(block,"homestead/stockpot",.074,.9,.075,-14)
    put(block,"homestead/loose_pages",.889,.9,.106,24)
