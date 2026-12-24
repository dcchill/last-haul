"""The Juniper Lunch. Express stair and upstairs meeting room behind a pressed-metal front."""
from .city_plan import Storey, surveyed, validate


def program():
    p = surveyed("main_1785","way/207703630",4,10.24,14.06,7.14,0,.074)
    p.update(title="Juniper Lunch", seed=1785831, archetype="lunch_room/1",access="full",
        history="A luncheonette with upstairs banquet service. Neighbors moved a relief desk into the hall.",
        roof="Tin parapet with central tablet, raised extractor and party stacks",
        construction="Painted red brick, pressed tin, wood joists on a steel header, closed string timber stair",
        party={"west":"way/207703642","east":"way/207703625","rear":"way/207703652"},
        spawn=[.85,-.451,3.08], usage="commercial",
        stairs=[dict(id="stair", floors=["street","salon"], state="open", a="hall", b="gallery",
                     rect=[-4.82,-8.11,-3.24,-2.03], steps=22, travel="-z")],
        aprons=[dict(portal="shop",span=2.11,length=2.015,drop=.433)])
    street = Storey(p,"street",3.85)
    street.room("dining","diner",[-3.08,-8.18,4.82,-.3])
    street.room("hall","stair_hall",[-4.82,-8.18,-3.24,-.3])
    street.room("kitchen","kitchen",[-1.79,-13.76,4.82,-8.34])
    street.room("stock","stockroom",[-4.82,-13.76,-1.95,-8.34])
    street.wall("backshop","front",0,-8.18,9.64,.16)
    street.wall("string","east",-3.08,-4.24,7.88,.16)
    street.wall("stock","east",-1.79,-11.05,5.42,.16)
    street.cut("shop","front","dining",.85,0,1.68,2.33,"passage","open")
    street.cut("diner_left","front","dining",-1.571,.67,2.58,2.304,"shopfront")
    street.cut("diner_right","front","dining",3.281,.67,2.58,2.304,"shopfront")
    street.cut("hall_light","front","hall",-4.015,1.18,.947,1.62)
    street.cut("vestibule","string","hall",-1.23,0,1.54,2.46,"passage","open","dining")
    street.cut("swing","backshop","kitchen",.85,0,1.45,2.33,"passage","open","dining")
    street.cut("pass","backshop","kitchen",3.145,1.12,2.15,1.31,"window","glazed","dining")
    street.cut("dry","stock","stock",-10.19,0,1.41,2.27,"passage","open","kitchen")
    upper = Storey(p,"salon",3.40)
    upper.room("gallery","landing",[-4.82,-10.18,-3.24,-8.11])
    upper.room("banquet","private_dining",[-3.08,-10.18,4.82,-.3])
    upper.room("office","office",[-4.82,-13.76,.16,-10.34])
    upper.room("wc","washroom",[.32,-13.76,4.82,-10.34])
    upper.wall("string","east",-3.08,-5.24,9.88,.16)
    upper.wall("staff","front",0,-10.18,9.64,.16)
    upper.wall("basin","east",.32,-12.05,3.42,.16)
    upper.cut("landing","string","gallery",-9.12,0,1.44,2.43,"passage","open","banquet")
    upper.cut("office_entry","staff","office",-1.3,0,1.14,2.24,"door","operable","banquet")
    upper.cut("wash","staff","wc",1.42,0,1.14,2.24,"passage","open","banquet")
    for i,x in enumerate((-1.907,-.088,1.767,3.586)):
        upper.cut(f"meeting_{i}","front","banquet",x,.85,1.128,1.94)
    return validate(p)


def compiled():
    from .lunch_furnish import fit
    p = program()
    fit(p)
    return validate(p)
