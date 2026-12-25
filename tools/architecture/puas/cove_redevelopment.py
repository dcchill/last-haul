"""Surveyed Woodlands district expansion along the regional corridors.

All coordinates are in the existing Woodlands X/Z frame. The original
placements remain the source for the intact property and study identities.
"""
import math

from shapely import affinity
from shapely.geometry import LineString, Point, Polygon, box
from shapely import union_all

# Authoring envelope for the local street deck. The playable world is unchanged.
DISTRICT = (-2670, -420, -1720, 655)
REGIONAL_PATHS = {"Historic approach": 34, "North highway": 41, "Outer county road": 40,
                  "South highway": 4}
# Shared service yards remain clear of the study structures. The openings
# and approaches of the original workshop shells remain in their local frame.
WORKS_COURT = [(-2063,60),(-2019,59),(-2018,77),(-2064,78)]
WORKS_DRIVE = [(-2040,15),(-2040,70)]
NORTH_COURT = [(-2248,-177),(-2232,-181),(-2229,-155),(-2248,-150)]
NORTH_DRIVE = [(-2241,-186),(-2239,-165)]


# Districts use the known Road 34, Road 41 and Road 4/40 anchors.
def road_pin(road, x, z):
    return tuple(road.interpolate(road.project(Point(x, z))).coords[0])


def streets(original, regional):
    result = dict(original)
    # Unnecessary perimeter returns give way to open floodplain and woodlots.
    for name in ("West", "Grove", "Bottom", "Creek"):
        del result[name]
    main = regional[34][1]
    outer = regional[40][1]
    south = regional[4][1]
    # Keep the developed East Main street wall. Its southern approach
    # turns gently toward the existing crossing before the bank.
    result["East Main"] = (original["East Main"][0],[
        *original["East Main"][1][:9],(-2331,379),(-2323,390),
        (-2310,399),(-2299,409),(-2293,419),road_pin(regional[17][1],-2289.68,428.14)])
    result["Heights"] = (5.1, [(-2433,-18),(-2434,-48),(-2441,-65),(-2456,-84),
                                 (-2474,-114),(-2495,-145)])
    result["Ridge"] = (5.1, [(-2605,151),(-2601,109),(-2596,92),(-2588,83)])
    result["Court"] = (5.9, original["Court"][1][:-1])
    # The north residential finger uses the ridge bench and joins East Main.
    result["Ridge Lane"] = (5.6, [(-2341,-94),(-2372,-108),(-2408,-121),
                                   (-2445,-135),(-2471,-142),(-2495,-145),
                                   (-2504,-160),(-2507,-181)])
    result["County Road"] = (6.4, [road_pin(main,-2131,-101),(-2080,-103),
                                    (-2025,-93),(-1960,-80),(-1918,-80),
                                    (-1880,-86),(-1840,-105),(-1822,-123),
                                    (-1817,-147),(-1816,-174),(-1811,-221),
                                    (-1812,-250),(-1817,-278),(-1825,-310),
                                    road_pin(outer,-1830,-350)])
    result["County Close"] = (5.2, [(-2025,-93),(-2026,-120),(-2038,-154),
                                     (-2062,-177),(-2078,-184)])
    # Freight arrives from either Road 34 or the county road without
    # driving through the residential closes or Historic Main.
    result["Works Road"] = (7.0, [road_pin(main,-2134,24),(-2070,18),(-2005,12),
                                    (-1965,8),(-1945,-2),(-1936,-22),
                                    (-1934,-50),(-1940,-80)])
    result["Works Yard"] = (6.2, [(-1965,8),(-1959,39),(-1941,69),
                                    (-1920,89),(-1905,115),(-1901,134)])
    # Road 4 lies south of both historic creek approaches; retain the bank.
    result["Field Lane"] = (5.0, [road_pin(south,-2309,550),(-2271,549),
                                    (-2240,548),(-2205,551),(-2170,560),
                                    (-2139,571),(-2110,589)])
    # All tie-ins share actual sampled centerlines.
    result["School bend"] = (original["School bend"][0],
                             [*original["School bend"][1][:-1], road_pin(main,-2134,24)])
    return result


def paths(street_plan, regional):
    result = {name: (w, LineString(line)) for name, (w,line) in street_plan.items()}
    for name, road_id in REGIONAL_PATHS.items():
        width, line = regional[road_id]
        # Only the section adjacent to the surveyed development belongs
        # in the lot address book. Keep road 34's historic length intact.
        if name == "Outer county road":
            line = line.intersection(box(*DISTRICT).buffer(-12))
        result[name] = (width * 2, line)
    return result


# Distance along the named centerline, side of the increasing chainage,
# and frontage setback beyond the carriageway edge. Buildings retain
# their complete geometry, local room and portal identities.
PROPERTY_SLOTS = {
    "east_cary_hicks": ("North highway", 55, 1, 8.0),
    "east_cary_linden": ("North highway", 80, 1, 8.0),
    "east_cary_ash": ("North highway", 104, 1, 8.5),
    "east_cary_cates": ("North highway", 116, 1, 8.5),
    "east_s13_pantry": ("North highway", 155, 1, 10.0),
    "east_main_davis": ("County Road", 100, 1, 9.0),
    "east_s13_finch": ("County Road", 181, -1, 10.0),
    "east_main_turn": ("County Close", 54, -1, 8.0),
    "east_main_freshet": ("Works Yard", 63, 1, 10.0),
    "east_cary_overland": ("Works Road", 78, 1, 10.0),
    "east_s13_exchange": ("Works Road", 104, 1, 10.0),
}


def frontage(path, distance, side, offset):
    at = path.interpolate(distance)
    a = path.interpolate(max(0.0, distance - 1))
    b = path.interpolate(min(path.length, distance + 1))
    dx,dz = b.x-a.x,b.y-a.y
    length = math.hypot(dx,dz)
    nx,nz = -dz/length*side,dx/length*side
    return at.x+nx*offset,at.y+nz*offset,math.degrees(math.atan2(-nx,-nz))


def property_positions(routes):
    for key,(name,distance,side,setback) in PROPERTY_SLOTS.items():
        width,lane=routes[name]
        yield key,(name,*frontage(lane,distance,side,width/2+setback))


def study_shape(pin):
    x,z,w,d,yaw = pin[:5]
    return affinity.rotate(box(x-w/2,z-d/2,x+w/2,z+d/2),-yaw)


def redistribute_studies(grey, plots, routes, core, rivers, scars, stores, links):
    """Keep every study ID and its dimensions; fit the selected properties
    to the new connected neighborhoods on surveyed dry ground."""
    paths_blocked = union_all([p.buffer(w/2+1.5) for w,p in routes.values()])
    blocked = union_all([core.buffer(1),rivers.buffer(12),*scars,*stores.values(),
                         *[p.buffer(2.5) for p in plots.values()], paths_blocked,
                         *[LineString(line).buffer(2.6) for line in links.values()],
                         Polygon(WORKS_COURT).buffer(1.2),LineString(WORKS_DRIVE).buffer(3.1),
                         Polygon(NORTH_COURT).buffer(1.2),LineString(NORTH_DRIVE).buffer(3.1)])
    retained, shapes, homes, work = {}, {}, [], []
    approaches = []
    replacement = {"Grove","West","Heights","Ridge","Bottom","Creek","Hill","School bend"}
    for key,pin in grey.items():
        x,z,w,d,yaw,floors,home,street=pin
        shape=study_shape(pin)
        move = (home and (street in replacement or z < -5 or z > 325 or x < -2535
                          or street=="Historic approach")) or (
                            not home and (x > -2220 or z < 42 or z > 330))
        if move or blocked.intersects(shape):
            (homes if home else work).append((key,pin))
            continue
        retained[key]=pin.copy()
        shapes[key]=shape

    # Deliberate unequal lot sizes, intermittent gaps and varying setback.
    # The larger work structures are placed first, then residential pins.
    def place(items, names, spacing, setback):
        slots=[]
        for name,start,end in names:
            width,path=routes[name]
            for dist in range(start,int(min(end,path.length-7)),spacing):
                for side in (1,-1):
                    slots.append((name,dist,side))
        used=set()
        for key,pin in items:
            _,_,w,d,_,floors,home,_=pin
            for i,(name,dist,side) in enumerate(slots):
                if i in used:
                    continue
                width,path=routes[name]
                jitter = (sum(map(ord,key)) % 7)-3
                offset = width/2+d/2+setback+(sum(map(ord,key))%5)
                x,z,yaw=frontage(path,dist+jitter,side,offset)
                new=[round(x,3),round(z,3),w,d,round(yaw,4),floors,home,name]
                shape=study_shape(new)
                # Reserve the full approach as well as the built footprint.
                front=Point(frontage(path,dist+jitter,side,offset-d/2)[:2])
                curb=path.interpolate(path.project(front))
                approach=LineString([front,curb]).buffer(1.2)
                direction = (curb.x-front.x,curb.y-front.y)
                a = math.radians(yaw)
                facing = (direction[0]*math.sin(a)+direction[1]*math.cos(a))/front.distance(curb)
                if facing < .92:
                    continue
                if not box(*DISTRICT).contains(shape) or blocked.intersects(shape):
                    continue
                if any(shape.intersects(lane) for lane in approaches):
                    continue
                if any(p.distance(shape)<2.5 or p.intersects(approach) for p in shapes.values()):
                    continue
                if any(p.distance(shape)<2 for p in plots.values()):
                    continue
                retained[key]=new
                shapes[key]=shape
                approaches.append(approach)
                used.add(i)
                break
            else:
                raise ValueError(("No surveyed relocation",key,names))

    # The roadside building structures with shop/showroom silhouettes
    # face the approach or works road. Rural homes use wider gaps.
    place(work,[("Works Road",25,162),("Works Yard",25,135),
                ("North highway",170,250),("County Road",16,130)],18,7)
    rural=homes[:10]
    ridge=homes[10:30]
    county=homes[30:]
    place(rural,[("Field Lane",17,212)],31,11)
    place(ridge,[("Ridge Lane",15,178),("Heights",45,170)],17,7)
    place(county,[("County Close",12,93),("County Road",18,490)],20,8)
    assert set(retained)==set(grey)
    return {key:retained[key] for key in grey},shapes
