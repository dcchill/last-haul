"""Local furniture groups for the street plans. +Z faces the porch.
All solid pieces go through Drawing.place so navigation sees the same shape.
"""
from math import radians, sin, cos

from rooms import envelope


def relative(pose, dx, dz, turn=0):
    x, z, yaw = pose
    c, s = cos(radians(yaw)), sin(radians(yaw))
    return round(x+c*dx+s*dz, 4), round(z-s*dx+c*dz, 4), yaw+turn


def desk(place, pose, seat=0):
    place("office_desk", *pose)
    place("dining_chair", *relative(pose, -.19, .81+abs(seat)*.007, 180+seat))


def bed(place, pose, wide=False, side=1):
    key = "bed_double" if wide else "bed_single"
    place(key, *pose)
    width = envelope(key)[0][0]
    place("nightstand", *relative(pose, side*(width/2+.31), -.78))


def domestic_plan(use,seed):
    # Galley on the water side or the street circuit. A deeper rear
    # service band gives the compact cottages a turning space at the bath.
    hand = -1 if (seed//3+seed+int(use=="adobe"))%5 in (0,1,3) else 1
    divider = {"ranch":-.77,"adobe":-.43,"bungalow":-.18}[use]
    return hand,divider


def home(d, a, b, cut, use, seed):
    place = d.place
    wide = use != "bungalow"
    hand, divider = domestic_plan(use,seed)
    if use=="bungalow" or seed%5==0:
        # Turning the bed also changes the bedside lamp and walking side.
        bed(place,(-a+1.34,-b+1.39,90),wide,-1)
    else:
        x = -a + (1.99 if seed%3 else 1.43)
        bed(place, (x, -b+1.29, 0), wide, -1 if seed%3 else 1)
    place("dresser" if seed%4 else "wardrobe", -a+1.06, divider-.45, 180)
    if seed%3:
        place("laundry_basket", -a+2.13, divider-.42, 177)
    # Plumbing chase backs onto bedroom. The vanity mirror has solid
    # partition behind it and both daylight openings remain clear.
    place("bathtub", cut+.599, -b+1.119)
    place("toilet", a-.85, -b+.536)
    place("bathroom_sink", a-1.84, divider-.381, 180)
    place("washer", a-.59, divider-.44, 180)
    place("laundry_basket", a-1.221, divider-.466, 180)
    # Low laundry drying and folding area below the high wet-room glass.
    place("drying_stand" if seed%2 else "ironing_board", a-2.71, -b+.6)
    place("vacuum_cleaner" if seed%3 else "laundry_basket", a-1.631, -b+.613)
    if seed%3==0:
        place("suitcase", -a+2.31, divider-.50, 158)
    # The public side can reverse independently of the private plumbing.
    def place(kind,x,z,yaw=0):
        d.place(kind,hand*x,z,hand*yaw)
    place("kitchen_counter", a-1.424, divider+.48)
    place("fridge", a-3.058, divider+.48)
    place("stove", a-.551, divider+1.296, -90)
    place("dining_table", a-2.03-.17*(seed%3), b-2.05, 90 if seed%4==0 else 0)
    seat = "sofa_red" if seed%5 in (0, 3) else "sofa"
    if seed%3 == 1:
        pose = (-a+2.36, divider+1.019, 0)
        place("bookshelf", -a+.78, divider+.327)
        place("armchair", -a+.91, divider+3.55, 123)
    else:
        pose = (-a+.73, 2.09+.22*(seed%4), 90)
        place("bookshelf", -a+1.52, divider+.399)
        if seed%2:
            place("tv_stand", -1.37, pose[1], -90)
        place("armchair", -a+2.91, max(.73,divider+1.), -39)
    place(seat, *pose)
    place("coffee_table", *relative(pose, 0, 1.22))
    place("nightstand", *relative(pose, -1.33, -.125 if pose[2] else .12))


def dressing_corner(place, use, cut, b):
    # Append beyond the foot of the bed after the existing fixture list.
    # Storage and its opened model keep their deployed instance indices.
    if use=="bungalow":
        place("desk",cut-.91,-b+.54)
        place("dining_chair",cut-.97,-b+1.27,171)
    elif use=="ranch":
        place("armchair",cut-.83,-b+.88,-28)
    else:
        place("bench",cut-1.12,-b+.56)


MEDICAL = {"dental", "clinic", "ward", "lab"}
BEDS = {"motel", "dorm", "cells"}


def suite(d, a, b, use, s, t, n, seed):
    # Measure outwards from the solid central party wall. The opposite
    # elevation has a low window, so cabinets stay on its solid returns.
    place = d.place
    turn = 0 if t > 0 else 180
    variant = (seed+n)%4
    edge = a-.81
    # A staffed public return faces the entrance. Keep the two rear
    # suites off the through lane for secure files and patient privacy.
    if n==1 and use in ("records","admin","pay","clinic","dental","police"):
        name = "Intake" if use in MEDICAL else "Public counter"
        place("reception_desk", -6.13, b*.52, 90)
        place("dining_chair", -7.53, b*.52, 86)
        place("filing_cabinet", -8.61, .63)
        place("copier" if use not in MEDICAL else "medical_cabinet",-9.46,.62)
        place("bench", -3.42, b-.58, 180)
        place("bench", -3.42, .58)
        place("water_cooler", -a+.62, b-.79, 180)
    elif n==3 and use in ("clinic","dental","records"):
        name = "Waiting" if use in MEDICAL else "Reading room"
        for z in [.66,b-.65]:
            for x in [3.54,6.03]:
                place("bench",x,z,0 if z<1 else 180)
        if use in MEDICAL:
            place("wheelchair",7.34,2.16,-63)
            place("water_cooler",a-.7,1.17,-90)
            place("bookshelf",8.54,.49)
            place("coffee_table",5.53,3.2,90)
        else:
            place("conference_table",7.35,b*.51)
            place("bookshelf",9.61,.43)
            place("bookshelf",8.46,.43)
    elif use in MEDICAL:
        if use == "lab" or (use in ("clinic","dental") and n == 0):
            name = "Specimen processing" if use == "lab" else "Patient records"
            if use == "lab":
                place("lab_bench", s*6.43, t*.66, turn)
                place("lab_fume_hood", s*9.18, t*.76, turn)
                place("pharma_fridge", s*4.46, t*.58, turn)
            else:
                desk(place, (s*6.12, t*2.85, 90*s), 11)
                place("bench", s*3.41, t*(b-.61), 180-turn)
                place("filing_cabinet", s*8.72, t*.52, turn)
        else:
            name = "Observation" if use=="ward" else "Examination"
            for x in ([5.66, 8.68] if use=="ward" else [7.31]):
                place("hospital_bed", s*x, t*1.22, turn)
                place("medical_cart", s*(x-.993), t*1.63, turn)
                place("privacy_screen", s*(x+1.03), t*1.43, 90)
            if use!="ward":
                place("exam_lamp", s*5.39, t*1.87)
                place("desk", s*3.81, t*.52, turn)
                place("dining_chair", s*3.92, t*1.24, 180-turn)
        place("medical_cabinet", s*edge, t*(b-.49), 180-turn)
        place("scrub_sink", s*(a-.546), t*1.23, -90*s)
        place("bench" if use!="lab" else "medical_cart", s*6.32, t*(b-.91), 180-turn)
        place("biohazard_bin", s*(a-.688), t*2.46, -90*s)
        if use!="lab" and name!="Patient records":
            place("wheelchair" if variant%2 else "laundry_basket", s*3.57,t*(b-1.07), 180-turn)
    elif use in BEDS:
        name = {"dorm":"Watch bunks", "motel":"Guest room", "cells":"Holding"}[use]
        wide = use=="motel"
        positions = [7.65] if wide else ([5.12, 7.91] if variant%2 else [5.38, 8.47])
        for x in positions:
            bed(place, (s*x,t*1.22,turn), wide, s*t)
            if use=="dorm":
                if variant in (1,2):
                    place("trunk", s*x, t*2.61, turn, size=(.958,.655))
                else:
                    place("duffel_bag", s*x, t*2.735, turn)
        if wide:
            place("armchair", s*(a-1.16), t*(b-1.404), -s*(133 if t>0 else 47))
            place("dresser", s*4.72, t*.412, turn)
            place("suitcase",s*(3.33+.19*variant),t*1.56,turn-17)
            place("wardrobe",s*2.54,t*(b-.562),180-turn)
        else:
            for x in ([2.52,3.31] if use=="cells" else [2.8,3.58]):
                place("military_locker", s*x, t*(b-.57), 180-turn)
            place("bench", s*(a-1.41), t*(b-.621), 180-turn)
        if use!="cells":
            place("desk", s*6.78, t*(b-.571), 180-turn)
            place("dining_chair", s*6.67, t*(b-1.34), turn+variant*5)
        else:
            place("toilet", s*3.68, t*.48, turn)
            place("bathroom_sink", s*4.66, t*(b-.492), 180-turn)
    elif use=="rec":
        name = "Day room"
        place("sofa", s*6.34, t*.64, turn)
        place("coffee_table", s*6.34, t*1.88, turn)
        place("armchair", s*8.26, t*2.12, -90*s)
        place("dining_table", s*4.09, t*(b-1.74))
        place("fridge", s*2.32, t*(b-.61), 180-turn)
        place("bookshelf", s*edge, t*.36, turn)
    elif use=="training" or (use in ("admin","police","pay") and n==2):
        name = "Briefing"
        place("conference_table", s*6.63, t*3.26, turn)
        place("bookshelf", s*4.29, t*.354, turn)
        place("radio_cabinet", s*8.76, t*.53, turn)
        place("water_cooler", s*5.56, t*.49, turn)
    else:
        radio = use in ("comms","signals")
        name = "Radio watch" if radio else "File room" if use=="records" else "Duty office"
        # Operator faces the entrance from the short end of the return.
        pose = (s*(6.07+.29*variant), t*3.15, s*90)
        desk(place, pose, [0,8,-19,4][variant])
        place("dining_chair", *relative(pose, .34,-1.01, -9))
        for j in range(3 if use=="records" or radio else 2):
            place("server_rack" if radio else "filing_cabinet", s*(4.27+j*.95), t*.659, turn)
        place("radio_cabinet" if radio else "copier", s*8.36, t*.71, turn)
        place("bookshelf" if n%2 else "locker", s*edge, t*(b-.59), 180-turn)
        place("bench" if n%2 else "water_cooler", s*3.12, t*(b-.62), 180-turn)
        if use=="records":
            for j in range(3):
                place("filing_cabinet",s*(a-.558),t*(.64+.55*j),-90*s)
        elif radio:
            place("battery_bank",s*8.86,t*(b-.92),180-turn)
        place("trash_can", *relative(pose, .79, .89))
    return name


def shop(place, a, b, use, seed):
    # The rear room has its own delivery door and an accessible work surface.
    food = use in ("cafe", "market")
    if use=="cafe":
        place("shelf_metal",2.63,-2.,180)
        place("boxes",-1.63,-2.53)
    else:
        place("shelf_metal", a-1.63, -2., 180)
        place("boxes", a-1.19, -3.19)
    place("fridge" if food else "filing_cabinet", -a+.71, -b+.682)
    if use=="cafe":
        place("kitchen_counter", -a+2.68, -b+.54)
    else:
        place("kitchen_counter" if food else "workbench", -a+2.43, -2.01, 180)
    place("stove" if food else "tool_chest", -a+.83, -3.151 if food else -2.39, 90)
    place("pallet" if use in ("parts","market","tire") else "camp_table", 2.43, -b+.92)
    # Till faces the street. Keep a staff lane between till and partition.
    if use=="office":
        desk(place, (3.61,.14,180), 9)
        place("filing_cabinet", 5.44,-.99)
        place("copier", 2.11,-.82)
    else:
        place("checkout", 3.66,.19)
        place("dining_chair", 3.71,-.72, -9)
        place("medical_cabinet" if use=="pharmacy" else "bookshelf", 5.49,-1.13)
    if use=="laundry":
        for j in range(5):
            place("washer",-a+.51,-.45+j*.81,90)
        place("laundry_basket",-a+1.91,3.82)
        place("camp_table",-3.23,1.46,90)
        place("bench",3.4,3.31,180)
        place("drying_stand", -3.02,3.79)
        place("mop_bucket", -4.22,-.841, 14)
    elif use=="cafe":
        for x in [-3.21,3.62]:
            place("dining_table",x,2.97,90 if seed%2 else 0)
        # Three seats at the short-order pass. A bus aisle between them
        # and the window tables connects the till to the pantry door.
        for j in (-1,0,1):
            place("dining_chair",-a+2.43+j*.72,-.62,180+j*(seed%4)*3)
        place("bench", -a+.57,3.72,90)
        place("bench", a-.57,3.42,-90)
        place("trash_can",-a+.63,1.93)
        place("water_cooler",-a+.61,-.88)
    elif use in ("office","post","barber"):
        if use=="barber":
            for x in [-4.72,-2.61]:
                place("dresser", x,-1.08)
                place("armchair", x,.628, 172 if x<-3 else 202)
        else:
            desk(place, (-3.63,.34,90), -14)
            place("bookshelf",-3.41,-1.13)
            place("filing_cabinet",-4.46,-.973)
        place("bench", -a+.541, 2.64, 90)
        place("water_cooler",-a+.48, .69)
        place("bench",3.57,2.96,180)
    else:
        place("pharma_fridge" if use=="pharmacy" else "shelf_metal",-a+1.46,-.956)
        place("store_shelf",-a+1.82,1.76,90)
        place("display_case",-2.37,1.69,90)
        place({"tire":"tire_stack", "parts":"tool_chest", "outfitter":"military_locker",
               "market":"shopping_cart"}.get(use,"bench"),3.57,2.54,180)


def assembly(place, a, b, use, seed):
    for side in (-1,1):
        for row in range(4):
            z = -4.56+row*2.54
            if use=="mess":
                for x in (2.42,5.68):
                    place("dining_table", side*x, z)
            elif use=="chapel":
                for x in (2.62,4.62,6.62):
                    place("bench", side*x, z, 180)
            else:
                for x in (3.03,5.89):
                    place("cot", side*x, z, 180)
                    place("nightstand", side*(x+1.02), z+.68, 180)
        if use=="mess":
            place("kitchen_counter", side*(a-1.69), -b+.602)
            place("stove", side*(a-3.39), -b+.61)
            place("fridge", side*2.41, -b+.613)
            place("checkout", side*3.21, b-1.66, 180)
        else:
            place("camp_table", side*3.85,-b+1.22)
            place("bench" if use=="chapel" else "privacy_screen", side*5.46, b-2.38, 180)
            place("water_cooler", side*1.86,b-.61,180)
            if use=="chapel":
                place("pantry_cabinet",side*a*.55,b-.64,180)
            else:
                place("food_box",side*3.22,b-1.06)


def bay(place, a, b, kind, use, seed):
    stock = kind=="depot" or use in ("stores","shed","cargo","airlift")
    repair = ("industrial_workbench","tool_chest","workbench","welding_station")
    stations = {
        "plant": ("switchgear_cab","water_pump","compressor_unit","industrial_workbench"),
        "rescue": ("oxygen_rack","medical_cabinet","scrub_sink","steel_locker"),
        "avionics": ("server_rack","industrial_workbench","radio_cabinet","steel_locker"),
        "toolroom": ("drill_press","hydraulic_press","industrial_workbench","tool_chest"),
    }.get(use, ("rack_pallet","shelf_metal","workbench","rack_pallet") if stock else repair)
    # Establish a bench and service run on either side, cleared of the
    # collision rails. The large through lane doubles as the tow path.
    for side in (-1,1):
        count = 8 if kind=="hangar" else 5 if kind=="depot" else 3
        for j in range(count):
            at = -b+2.29+(2*b-4.58)*j/(count-1)
            key = stations[(j+seed+(side>0))%4]
            depth = envelope(key)[0][1]
            place(key, side*(a-.55-depth if key=="rack_pallet" else a-.46-depth/2), at,-90*side)
        place("pallet_stack" if stock else "metal_crate",side*(a-3.45),-b+1.56)
        place("barrel",side*(a-4.77),-b+1.15)
        if kind in ("hangar","depot"):
            for j in range(3):
                place("rack_pallet" if stock else "metal_shelving", side*(a-4.33), b-2.28-j*3.36, -90*side)
            place("tool_chest", side*(a-4.33), b-12.67, -90*side)
    if use=="rescue":
        place("ambulance",-3.68,-.64)
        place("gurney",4,2.3)
        place("medical_cart", 5.31,1.83,-28)
        place("privacy_screen",4.22,-.74)
    elif kind=="hangar":
        place("military_truck",-a*.55,-4,90)
        place("generator",a*.54,-6)
        for j in range(4):
            place("ammo_pallet",a*.49,1+j*1.83)
            place("crate_mil",-a*.53,3.24+j*1.28)
        place("forklift",a*.29,4.34,28)
        place("tool_trolley",-a*.36,-7)
        # Wheel and engine work share the aircraft-side edge of the stores.
        for j in range(3):
            place("pallet_stack" if stock else "oxygen_rack",a*.462+j*1.58,-b+1.96)
        place("work_light_tripod",a*.54-2.43,-5.74,49)
        place("industrial_workbench",-a*.53,-b+1.26)
        place("tool_chest",-a*.53+1.56,-b+1.246)
        if not stock:
            place("engine_hoist", -a*.39,-1.01,123)
            place("work_light_tripod", -a*.32,-2.71,132)
    elif stock:
        place("forklift",-3.94,-.88,90)
        for j in range(2 if kind=="shed" else 4):
            place("crate_mil" if seed%2 else "pallet_stack",4.,-2.44+j*1.84,90)
    elif use in ("plant","toolroom","avionics"):
        place("control_console" if use!="toolroom" else "industrial_lathe", -4.05,-.62,90)
        place("battery_bank" if use!="toolroom" else "drill_press",4.,1.73,-90)
        place("tool_trolley",3.64,-.78)
    else:
        place("vehicle_chassis",-3.94,-.88,90)
        place("tire_stack", -3.47,2.18)
        place("floor_jack", -4.8,2.22)
        place("tool_trolley",-2.41,-2.88,-16)
        place("engine_hoist" if seed%2 else "welding_station",3.96,2.18)
        place("industrial_workbench",4.,-1.56,-90)
        place("tool_chest",4.,-.034,-90)
        place("jack_stands",2.99,-2.41)


def reveals(plan):
    """Yield glazed openings and the vertical clearance needed at each jamb.
    Repair 18 records the seven aircraft footprints before the furniture.
    """
    from rooms import KIT, PROPS
    import shapely as shp
    rows = plan["furniture"]
    solids = [(shp.Polygon(poly).bounds, envelope(row[0])[0][2], row[0])
              for row,poly in zip(rows,plan["footprints"][-len(rows):],strict=True)
              if row[0] in KIT or row[0] in PROPS]
    for wall in plan["walls"]:
        axis, at, _, _, thickness = wall[:5]
        for gap in wall[-1]:
            centre, width, sill, head, _ = gap
            if not sill:
                continue
            conflicts = []
            for (x,z,u,v), height, key in solids:
                if axis=="z":
                    x,z,u,v = z,x,v,u
                if (max(z-at,at-v) < thickness/2+.32 and height > sill-.01
                        and x < centre+width/2+.04 and u > centre-width/2-.04):
                    conflicts.append((x-.09,u+.09,height,key))
            yield wall, gap, conflicts


def daylight(plan):
    """Adapt rough openings in the bespoke drawings at deployment.
    Keep the head and the largest clear pane. Shorten an end bay before
    raising the entire sill over a tall filing bank. No changes to doors.
    """
    for wall, gap, conflicts in reveals(plan):
        if not conflicts:
            continue
        mid, width, sill, head, _ = gap
        left, right = mid-width/2, mid+width/2
        # The west watch radios occupy a full jamb. The pier towards
        # the next bay has another 660 mm of usable wall.
        limit = right
        if wall[:2]==["x",-9] and mid==-14.75:
            limit += .66
        options = []
        for y in {sill, *(round(h+.105,3) for _,_,h,_ in conflicts)}:
            if head-y < .38:
                continue
            start = left
            for lo,hi,h,_ in sorted(conflicts)+[(limit,limit,head,"")]:
                if h <= y-.01:
                    continue
                end = min(lo,limit)
                if end-start >= .76:
                    options.append(((end-start)*(head-y),start,end,y))
                start = max(start,hi)
        if not options:
            raise ValueError((plan["name"],gap,conflicts))
        _, a,b,y = max(options)
        # Replace the sill and lintel and extend the two adjacent piers.
        parts = [r for r in plan["parts"] if r[:2]==wall[:2]]
        def matches(x,z):
            return abs(x-z)<.0001
        for r in parts:
            if matches(r[2],left) and matches(r[3],right):
                r[2:4] = a,b
                if matches(r[6],sill):
                    r[6] = y
            elif matches(r[3],left):
                r[3] = a
            elif matches(r[2],right):
                r[2] = b
        gap[:3] = (a+b)/2,b-a,y


# Local pose of the load-bearing surface, with its clear half extents.
# Do not derive the top from the tallest point of the back or headboard.
TOPS = {"nightstand": (.565,.25,.23), "coffee_table": (.426,.55,.3),
        "washer": (.86,.30,.30), "camp_table": (.70,.60,.35),
        "dining_table": (.765,.80,.45), "kitchen_counter": (.909,1.22,.31),
        "desk": (.764,.70,.35)}


def belongings(d, seed):
    # Each row records a specific parent and relative pose. The Godot
    # renderer composes this with the final furniture transform.
    items = []
    for i, (key, x, z, yaw) in enumerate(d.furniture):
        def rest(name, dx, dz, turn):
            items.append((i,name,dx,TOPS[key][0],dz,turn))
        n = seed+i
        if key == "washer" and (i%5==2 or sum(r[0]=="washer" for r in d.furniture)==1):
            rest("empty_detergent_bottle",-.124,-.11,-21)
        if key == "coffee_table":
            rest("chipped_ceramic_mug",.36,.094,-33)
            if seed%3:
                rest("portable_radio" if n%3 else "photo_frame",-.16,-.117,-8)
        if key == "camp_table":
            rest("portable_radio",.341,-.093,12)
        if key == "kitchen_counter" and not d.rooms[0][0].startswith("Living"):
            rest("coffee_maker",.971,-.093,-4)
    return items


def mounts(d, kind, use, a, b):
    # Centre on the finished face, yaw toward the viewer. Coordinates
    # are also used by the wall support checks in audit_interiors.py.
    if kind=="house":
        divider = d.walls[4][1]
        items = [("mirror",a-1.84,1.557,divider-.08,180),
                 ("towel",a-2.702,1.52,divider-.08,180),
                 ("print",d.walls[5][1]-.08,1.63,-b+1.66,-90)]
        if use=="ranch":
            items.insert(0,("notices",-.143,1.53,divider+.08,0))
        elif use=="adobe":
            items.insert(0,("print",0,1.66,divider+.08,0))
        return items
    if kind=="hall":
        out = [("notices",-2.54,1.437,b+.16,0)]
        for room in d.rooms[1:]:
            label, _, lo, low, hi, high, _ = room
            side = 1 if lo>0 else -1
            front = high>0
            art = "print" if use in ("rec","motel") else "roster"
            if label.startswith("Briefing"):
                art = "brief"
            x = 6.64 if art=="brief" else 8.28 if use=="dorm" else 5.48
            if use in ("records","signals","comms","police","admin","pay"):
                x = 6.58 if art=="brief" else 7.41
            if use in MEDICAL:
                x = 2.87
            if use=="cells":
                x = 6.51
            out.append((art,side*x,1.82,.08 if front else -.08,0 if front else 180))
        return out
    if kind=="trade":
        return [("notices",-1.48,1.62,-1.43,0)]
    if kind=="assembly":
        return [("notices",-1.623,1.53,b+.16,0)]
    return []


def history(place, kind, use, a, b, seed, event):
    # Separate departures, work left mid-shift and restocking. Choose the
    # state independently of the facade and of the four desk rotations.
    if kind=="house":
        hand,_ = domestic_plan(use,seed)
        install = place
        place = lambda kind,x,z,yaw: install(kind,hand*x,z,hand*yaw)
        if event in (0,2):
            place("child_backpack" if event==0 else "suitcase",-a+1.58,b-.87,159)
        elif event==1:
            place("food_box", a-.69,b-1.18, -14)
        elif event==3:
            place("pet_carrier",a-.71,b-1.26,-94)
        else:
            place("folded_camp_chair", -a+1.52,b-.78,183)
    elif kind in ("depot","shed","hangar"):
        if event in (0,3):
            place("boxes" if event==0 else "crate_mil",a-3.58,-b+2.84,8)
        elif event==1:
            place("tool_box",-a+3.52,-b+2.46,17)
        elif event==2:
            place("portable_generator",a-3.71,-b+2.84,180)
        else:
            place("tool_trolley",-a+3.82,-b+2.96,9)
    elif kind=="trade":
        if use in ("cafe","market"):
            place("food_box" if event%2 else "food_cooler", -1.36 if use=="cafe" else a-1.18,-b+.71,event*7)
        elif use=="laundry":
            place("laundry_basket",a-1.17,-b+.77,event*11)
        else:
            place(["crate","tool_box","boxes","bent_wire_basket","tackle_box"][event],a-1.22,-b+.78,8)
    elif kind=="hall" and use not in ("training","cells"):
        # Place by the door inside the room, away from the through hall.
        side = 1 if seed%2 else -1
        if use in BEDS or use=="rec":
            key = ["suitcase","bedroll","folded_camp_chair","duffel_bag","laundry_basket"][event]
        elif use in MEDICAL:
            key = "medical_case" if event%2 else "laundry_basket"
        else:
            key = "boxes" if event%2 else "tool_box"
        public = use in ("records","pay","police","admin","clinic","dental")
        place(key, side*2.04, (-1 if public else 1)*(1.17+event*.11), side*90)


def floor_offsets(rows):
    from rooms import PROPS
    return {key:round(-PROPS[key]["min"][1],4) for key,*_ in rows
            if key in PROPS and key!="privacy_curtain" and abs(PROPS[key]["min"][1])>.011}

