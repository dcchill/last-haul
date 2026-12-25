"""Street addresses and outdoor uses on the existing Cove survey, in X/Z metres."""

from collections import defaultdict
import math
import random
import zlib

import shapely as sh
from shapely.geometry import LineString, Point, Polygon, box

from .woodlands import CORE, RUINS, SRC, read, world
from .cove_redevelopment import (DISTRICT, PROPERTY_SLOTS, WORKS_COURT, WORKS_DRIVE,
                                  NORTH_COURT, NORTH_DRIVE)

# Resolve the busy properties first. Each court includes its way out.
# The long dimension of a stall runs along its local Z axis.
# fmt: off
COURTS = {
    "Shared workshop yard": (WORKS_COURT, WORKS_DRIVE, None, "yard"),
    "North public parking": (NORTH_COURT, NORTH_DRIVE, None, "asphalt"),
    "Market return": ([(-2228,124),(-2226,109),(-2191,111),(-2191,125),(-2200,130),(-2221,130)],
                      [(-2214,102),(-2214,117)], (-2221,126,5,0), "asphalt"),
    "Road 34": ([(-2187,159),(-2150,159),(-2149,177),(-2184,177)],
                [(-2158,167),(-2138,168)], (-2180,173,6,0), "asphalt"),
    "Orchard receiving": ([(-2236,166),(-2217,167),(-2218,172),(-2235,172)],
                          [(-2228,165),(-2228,169)], None, "yard"),
    "Exchange": ([(-2395,24),(-2394,16),(-2392,6),(-2406,6),(-2404,18)],
                 [(-2409,11),(-2399,12)], None, "gravel"),
    "Ferry": ([(-2464,130),(-2426,132),(-2427,145),(-2463,144)],
              [(-2438,149),(-2438,138)], (-2456,134,6,0), "asphalt"),
    "Pattern works": ([(-2478,154),(-2461,154),(-2461,185),(-2472,186),(-2478,180)],
                      [(-2467,149),(-2467,167)], None, "gravel"),
    "Turner": ([(-2459,294),(-2425,295),(-2424,306),(-2455,306)],
               [(-2433,310),(-2433,301)], (-2455,298,6,0), "asphalt"),
    "Reading room": ([(-2371,260),(-2366,260),(-2366,273),(-2372,273)],
                     [(-2369,254),(-2369,270)], None, "gravel"),
    "Hotel mews": ([(-2212,282),(-2191,282),(-2189,297),(-2213,296)],
                   [(-2206,307),(-2205,290)], (-2209,286,5,0), "asphalt"),
    "Store yard": ([(-2188,232),(-2151,229),(-2151,240),(-2186,241)],
                   [(-2177,244),(-2177,234)], None, "gravel"),
    "Hall yard": ([(-2383,152),(-2377,151),(-2377,160),(-2380,160)],
                  [(-2385,150),(-2380,156)], None, "gravel"),
    "Mill gate": ([(-2606,91),(-2597,87),(-2593,93),(-2597,103),(-2605,103)],
                  [(-2598,95),(-2604,96)], None, "yard"),
    "Warehouse gate": ([(-2131,101),(-2124,99),(-2122,109),(-2126,114),(-2131,113)],
                       [(-2137,107),(-2126,106)], None, "yard"),
    "Shops gate": ([(-2266,54),(-2260,54),(-2256,63),(-2260,68),(-2266,68)],
                   [(-2268,61),(-2261,61)], None, "yard"),
}
# Timber distribution follows one side of a public right of way. Break
# at the historic utility run and at the existing East Main tree pits.
FEEDS = [
    [(-2151,189),(-2184,189),(-2217,189),(-2241,189),(-2266,189),(-2296,189),(-2324,189)],
    [(-2173,100),(-2203,99),(-2230,95),(-2257,95),(-2281,94),(-2310,94)],
    [(-2483,111),(-2482,136),(-2482,166),(-2481,189),(-2482,215),(-2484,246),(-2486,278),(-2488,299)],
    [(-2417,-63),(-2429,-39),(-2425,-15),(-2406,6)],
    [(-2318,299),(-2282,299),(-2258,299),(-2228,299),(-2203,306),(-2181,320)],
]
# fmt: on


def rng(key):
    return random.Random(zlib.crc32(key.encode()))


def coords(point):
    return [round(c, 3) for c in point.coords[0]]


def local(x, z, yaw, x1, z1, x2, z2):
    return Polygon(
        [world(x, z, yaw, u, v) for u, v in box(x1, z1, x2, z2).exterior.coords]
    )


def address(key, pin, paths, obstacles):
    """Pick a clear street-facing wall. Keep the deployed footprint and roof axis."""
    x, z, w, d, angle, _, home, street = pin
    options = []
    for turn in [0, 180] if home else [0, 180, 90, -90]:
        yaw = angle + turn
        width, depth = (w, d) if turn % 180 == 0 else (d, w)
        door = Point(world(x, z, yaw, 0, depth / 2))
        for name, (rw, line) in paths.items():
            if line.distance(door) > 40:
                continue
            at = line.interpolate(line.project(door))
            reach = at.distance(door)
            dx, dz = world(0, 0, yaw, 0, 1)
            facing = ((at.x - door.x) * dx + (at.y - door.y) * dz) / reach
            if facing < 0.55:
                continue
            lane = LineString([door, at])
            if any(
                other != key and shape.distance(lane) < 0.81
                for other, shape in obstacles
            ):
                continue
            gap = reach - rw / 2
            preferred = street in ("Ridge Lane","Heights","County Close","County Road","Field Lane","Works Road","Works Yard")
            score = gap + 8 * (1 - facing) + (0 if name == street else (45 if preferred else 2))
            options.append((score, name, yaw, width, depth, lane, gap))
    assert options, ("no approach", key, pin)
    return min(options, key=lambda item: item[0])[1:]


def survey_sites(
    rows, plans, plots, walks, paths, grey, blocks, links, regional, rivers
):
    """Compile site surfaces once. The street tessellator owns all material seams."""
    solids = {**plots, **blocks}
    index = sh.STRtree(list(solids.values()))
    ids = list(solids)

    def neighbours(point):
        return [(ids[i], solids[ids[i]]) for i in index.query(point.buffer(45))]

    ribbons = {
        k: line.buffer(w / 2, cap_style="flat") for k, (w, line) in paths.items()
    }
    streets = sh.union_all(list(ribbons.values()))
    roads = streets.union(
        sh.union_all([regional[i][1].buffer(regional[i][0]) for i in [8, 17]])
    )
    tracks = sh.union_all([LineString(line).buffer(2.5) for line in links.values()])
    scars = [
        Point(RUINS[s["id"].capitalize()]).buffer(1.25 * s["radius"])
        for s in read(SRC / "blasts.json")
    ]
    omit = sh.union_all([CORE, rivers.buffer(8), *scars])
    fixed = sh.union_all([*solids.values(), omit])
    fittings = []
    sites = {}
    paving = defaultdict(list)
    access, bays, equipment, poles = [], [], [], []
    for r in rows:
        key = r["id"]
        x, y, z = r["destination"]
        plan = plans[key]
        for f in plan.get("streetscape", []):
            u, _, v = f["at"]
            fittings.append(
                Point(world(x, z, r["turn"], u, v)).buffer(
                    2.8 if "maple" in f["kind"] else 0.8
                )
            )
        sites[key] = dict(
            street=r["route"],
            face=r["turn"],
            use=r["use"],
            entry=r["approach"],
            depth=plan["depth"],
            width=plan["width"],
            front=[x, z],
            access=r["access"],
            floor_y=y,
            condition="city_history",
            service=[
                list(
                    map(
                        lambda n: round(n, 3),
                        world(x, z, r["turn"], o["at"][0], o["at"][2]),
                    )
                )
                for o in plan["openings"]
                if o["wall"] != "front"
                and o["kind"] in ("passage", "door")
                and "exterior" in (o["a"], o["b"])
            ],
        )
    for key, pin in grey.items():
        street, yaw, width, depth, line, gap = address(
            key, pin, paths, neighbours(Point(*pin[:2]))
        )
        pin[-1] = street
        sites[key] = dict(
            street=street,
            face=yaw,
            width=width,
            depth=depth,
            front=coords(Point(line.coords[0])),
            entry=[coords(Point(p)) for p in line.coords],
            use="house" if pin[6] else "block",
            access="study",
            storeys=pin[5],
            condition="secured",
        )
        # Existing party lines stay blank. A wall that actually faces an
        # open yard takes the high side sash from the Woodlands kit.
        if not pin[6]:
            exposed = []
            for side in [-1, 1]:
                strip = local(
                    pin[0],
                    pin[1],
                    yaw,
                    side * width / 2,
                    -depth * 0.4,
                    side * (width / 2 + 2),
                    depth * 0.4,
                )
                if all(k == key or p.disjoint(strip) for k, p in neighbours(strip)):
                    exposed.append(side)
            sites[key]["sides"] = exposed
    protected = fixed.union(sh.union_all(fittings))
    for name, (boundary, drive, stalls, finish) in COURTS.items():
        aisle = LineString(drive).buffer(2.56)
        apron = Polygon(boundary).union(aisle)
        conflict = [
            (k, round(apron.intersection(p).area, 2))
            for k, p in neighbours(apron)
            if apron.intersects(p)
        ]
        assert not conflict, (name, conflict)
        assert roads.intersects(aisle) or tracks.intersects(aisle), name
        access.append(aisle)
        paving[finish].append(apron)
        if not stalls:
            continue
        x, z, count, yaw = stalls
        for i in range(count + 1):
            u = 2.83 * i
            stripe = local(x, z, yaw, u - 0.05, -2.5, u + 0.05, 2.5)
            assert apron.contains(stripe), name
            paving["paint"].append(stripe)
            if i < count:
                bays.append((name, *world(x, z, yaw, u + 1.415, 0), yaw))
    parked = {
        "Ferry": {1: "car_green", 4: "car_rust"},
        "Road 34": {1: "car_rust", 5: "car_green"},
        "Hotel mews": {0: "car_green"},
        "Turner": {2: "car_green"},
        "Market return": {0: "car_rust", 3: "car_green"},
    }
    counts = defaultdict(int)
    for name, x, z, a in bays:
        i = counts[name]
        counts[name] += 1
        if i in parked[name]:
            equipment.append([parked[name][i], x, z, a + (180 if i % 2 else 0)])
    # The mill and warehouse are wreckage fields. Leave the debris rim
    # and the gateway open. Group handling equipment on the surviving pad.
    work = {
        "Shared workshop yard": [
            ["delivery_van",-2055,70,0],
            ["pallet_stack",-2023,69,18],
            ["cable_spool_unwound",-2021,72,12],
        ],
        "North public parking": [
            ["car_rust",-2244,-159,8],
        ],
        "Road 34": [
            ["delivery_van", -2162, 162, 0],
            ["pallet_stack", -2173, 160.4, 2],
            ["rack_pallet", -2174.8, 160.5, 1],
            ["tire_stack", -2181, 161.2, 8],
            ["torn_refuse_sack", -2173.8, 161.55, 19],
        ],
        "Orchard receiving": [
            ["broken_produce_crate", -2221, 170.6, -13],
            ["pallet_stack", -2219.6, 170.4, 5],
        ],
        "Pattern works": [
            ["pickup_truck", -2473, 161, 90],
            ["pallet_stack", -2462.4, 176, 0],
            ["barrel", -2462.5, 174.67, 12],
            ["cable_spool_unwound", -2463.0, 173.6, 80],
        ],
        "Store yard": [
            ["delivery_van", -2160, 234.8, 3],
            ["rack_pallet", -2183, 233.6, 0],
            ["broken_produce_crate", -2182, 234.1, 34],
        ],
        "Mill gate": [
            ["pallet_stack", -2603, 101, 4],
            ["splintered_boards", -2602, 99, 18],
        ],
        "Warehouse gate": [
            ["tire_stack", -2128, 111, 6],
            ["torn_refuse_sack", -2129, 111.2, -6],
        ],
        "Shops gate": [["collapsed_plastic_bin", -2260, 64, 12]],
    }
    for items in work.values():
        equipment.extend(items)
    for kind, x, z, yaw in equipment:
        bounds = {
            "delivery_van": (2.8, 1.13),
            "pickup_truck": (2.92, 1.14),
            "car_green": (1.05, 2.3),
            "car_rust": (1.05, 2.3),
        }
        w, d = bounds.get(kind, (0.73, 0.73))
        shape = local(x, z, yaw, -w, -d, w, d)
        assert shape.disjoint(roads) and shape.disjoint(protected), (kind, x, z)
    courts = sh.union_all(paving["asphalt"] + paving["gravel"] + paving["yard"])
    # Keep the old loading lanes. The three unpaved through routes keep
    # their terrain wear and regional routing rather than a second collider.
    for name in ["Receiving", "Printing", "Stock rooms", "East court", "Docks"]:
        strip = LineString(links[name]).buffer(1.86 if name != "Stock rooms" else 1.46)
        paving["yard"].append(strip)
    # Rear service from Yard and Storage. The narrow strip between
    # Stagg and its neighbour is a footway, not a van stall.
    paving["yard"].append(LineString([(-2193,214.7),(-2208,214.7)]).buffer(.94))
    paving["yard"].append(LineString([(-2234,171),(-2235,176)]).buffer(.94))
    # Connect the west side of Road 34 to the existing pedestrian approach.
    paving["concrete"].append(
        Polygon([(-2147, 195), (-2143, 195), (-2145.6, 247), (-2149, 247)])
    )
    for name in ["Pine", "Heights", "Church", "Shop lane", "Yard"]:
        w, path = paths[name]
        off = path.offset_curve(
            (1 if name in ("Pine", "Shop lane") else -1) * (w / 2 + 1.2)
        )
        paving["concrete"].append(off.buffer(0.84))
    approach = sh.union_all(
        [LineString(s["entry"]).buffer(0.85) for s in sites.values()]
    )
    # Side courts for the larger relocated businesses and apartments.
    # Retain their actual openings and any reserved frontage space.
    for key in PROPERTY_SLOTS:
        site=sites[key]
        kind=site["use"].split("/")[0]
        if kind in ("counter_shop","lunch_room") and site["width"]<10:
            continue
        x,z=site["front"]
        a=site["face"]
        w,d=site["width"]/2,site["depth"]
        road=paths[site["street"]][1]
        gap=road.distance(Point(x,z))
        for side in (1,-1):
            u=side*(w+5.8)
            start=Point(world(x,z,a,u,-min(10,d*.7)))
            toe=road.interpolate(road.project(start))
            drive=LineString([start,toe])
            pad=local(x,z,a,side*(w+2.2),-min(17,d+2),side*(w+13),-2)
            aisle=drive.buffer(2.1)
            paved=pad.union(aisle)
            if not 8<drive.length<33 or paved.intersects(protected.union(approach).union(courts)):
                continue
            if any(aisle.intersects(old) for old in access) or not roads.intersects(aisle):
                continue
            site["drive"]=[coords(start),coords(toe)]
            access.append(aisle)
            paving["asphalt" if kind not in ("workshop","loft_conversion") else "yard"].append(paved)
            courts=courts.union(paved)
            # Keep a truck or car alongside the drive in an unobstructed
            # portion of the court. The working lane stays clear.
            u2=side*(w+10.6)
            park=local(x,z,a,u2-1.3,-9.5,u2+1.3,-3.2)
            if pad.contains(park) and park.disjoint(aisle) and park.disjoint(protected):
                kind_="delivery_van" if kind in ("workshop","loft_conversion") else "car_green"
                px,pz=world(x,z,a,u2,-6.35)
                equipment.append([kind_,px,pz,a])
            break

    clear = protected.union(tracks).union(approach).union(courts)
    for key, s in sites.items():
        x, z = s["front"]
        w, d, a = s["width"] / 2, s["depth"], s["face"]
        line = LineString(s["entry"])
        gap = line.length - (paths[s["street"]][0] / 2 if key in grey else 0)
        roll = rng(key)
        home = s["use"] == "house"
        residential = home or s["use"].split("/")[0] in (
            "walkup",
            "row_house",
            "boarding_house",
        )
        if key in grey:
            if home:
                paving[
                    "concrete" if gap < 6 or roll.random() < 0.54 else "yard"
                ].append(line.buffer(0.72))
            else:
                paving["concrete"].append(local(x, z, a, -w, -1.45, w, min(4, gap + 1)))
                paving["concrete"].append(line.buffer(1.36))
        # A side drive must reach the street without touching another
        # approach, the next lot, a side road, or the river setback.
        if "drive" in s:
            continue
        if (home and roll.random() < 0.77) or (
            not home
            and (residential or s["use"] == "block")
            and courts.distance(solids[key]) > 12
            and gap > 3.8
        ):
            for side in roll.sample([-1, 1], 2):
                offset = side * (w + 2.15)
                p = Point(world(x, z, a, offset, -min(d * 0.83, 9)))
                line_ = paths[s["street"]][1]
                toe = line_.interpolate(line_.project(Point(world(x, z, a, offset, 0))))
                drive = LineString([p, toe])
                if not 8 < drive.length < 33 or drive.distance(Point(x, z)) < w + 1.62:
                    continue
                strip = drive.buffer(1.57, cap_style="flat")
                if clear.intersects(strip) or roads.distance(p) < 3.5:
                    continue
                if any(strip.intersects(q) for q in access):
                    continue
                if any(
                    k != s["street"] and strip.distance(q) < 1
                    for k, q in ribbons.items()
                ):
                    continue
                access.append(strip)
                s["drive"] = [coords(p), coords(toe)]
                paving["gravel" if home else "asphalt"].append(strip)
                break
    # Distribution cabinets and hydrants belong to the actual occupied
    # street frontages, with small foundations and access for maintenance.
    # Use the licensed, aged Poly Haven models at their measured stock size.
    clear_utilities=protected.union(approach).union(roads).union(sh.union_all(access))
    utility_sites=[("east_main_freshet","utility_box"),("east_cary_overland","utility_box"),
                   ("east_s13_pantry","utility_box"),("east_main_davis","hydrant"),
                   ("east_s13_finch","hydrant"),("east_s13_exchange","hydrant")]
    installed=[]
    for key,kind in utility_sites:
        site=sites[key]
        x,z=site["front"]
        a=site["face"]
        w=site["width"]*.5
        road=paths[site["street"]][1]
        reach=road.distance(Point(x,z))-paths[site["street"]][0]/2
        for side in (-1,1):
            for setback in (2.5,3.5,4.5):
                at=Point(world(x,z,a,side*(w+1.8),max(1.5,reach-setback)))
                pad=at.buffer(.8,quad_segs=4)
                if pad.intersects(clear_utilities) or any(pad.intersects(p) for p in installed):
                    continue
                installed.append(pad)
                paving["concrete"].append(pad)
                equipment.append([kind,*coords(at),a])
                break
            else:
                continue
            break
    assert len(installed)>=3,("regional utility installations",len(installed))
    print("Utility installations",len(installed))
    print("Drives", sum("drive" in s for s in sites.values()))
    out = dict(
        sites=sites,
        paving=paving,
        cuts=access,
        bays=bays,
        equipment=equipment,
        poles=poles,
    )
    grounds(
        out, plots, blocks, paths, rivers, protected, roads, tracks, courts, approach
    )
    return out


def grounds(
    out, plots, blocks, paths, rivers, protected, roads, tracks, courts, approach
):
    sites, paving = out["sites"], out["paving"]
    # Preserve a strip for feet at each entry and an independent rear edge.
    # Allocate contested yards outward from the building in short increments.
    sites_solid = {**plots, **blocks}
    boundary = roads.union(tracks)
    plots_out = {}
    for key, s in sites.items():
        x, z = s["front"]
        w, d, a = s["width"] / 2, s["depth"], s["face"]
        lot = sites_solid[key]
        entry = LineString(s["entry"])
        lot = lot.union(entry.buffer(0.73))
        if "drive" in s:
            lot = lot.union(LineString(s["drive"]).buffer(1.57, cap_style="flat"))
        plots_out[key] = lot.difference(boundary)
    # Use the actual street and lot edges. Midway lines between nearby
    # outlines divide the unclaimed strip without a second plot register.
    rear = {}
    for key, s in sites.items():
        x, z = s["front"]
        w, d, a = s["width"] / 2, s["depth"], s["face"]
        roll = rng(key)
        home = s["use"] == "house"
        extra = roll.uniform(3.7, 7) if home else 2.9
        length = roll.uniform(6, 15) if home else 5
        setback = LineString(s["entry"]).length
        ext = local(x, z, a, -w - extra, -d - length, w + extra, setback)
        rear[key] = ext
    for step in [2, 5, 10, 24]:
        # The largest survey frontage is under 50 m. Query only local
        # candidates, including earlier allocations in this round.
        neighbours = list(plots_out)
        index = sh.STRtree(list(plots_out.values()))

        for key, p in plots_out.items():
            grow = (
                sites_solid[key]
                .buffer(step, join_style="mitre")
                .intersection(rear[key])
            )
            nearby = index.query(grow.buffer(step))
            occupied = sh.union_all([plots_out[neighbours[i]] for i in nearby])
            claim = grow.difference(occupied).difference(boundary).difference(protected)
            merged = p.union(claim).buffer(0.001).buffer(-0.001)
            largest = max(sh.get_parts(merged), key=lambda g: g.area)
            plots_out[key] = largest
    out["bounds"] = plots_out
    # Reserve the porch, service cuts, water, storm-damage rims and all
    # authored fittings before picking pole locations or planting.
    porches = sh.union_all(
        [
            local(*s["front"], s["face"], -s["width"] / 2, 0, s["width"] / 2, 2)
            for s in sites.values()
            if s["use"] == "house"
        ]
    )
    hard = sh.union_all(
        [
            *out["cuts"],
            *paving["concrete"],
            *paving["yard"],
            courts,
            approach,
            porches,
            tracks,
        ]
    )
    skip = protected.union(hard)
    sh.prepare(skip)

    def free(point, space):
        return not sh.dwithin(skip, point, space) and roads.distance(point) > space

    fixed = sh.union_all(list(sites_solid.values()))
    wires = []
    feeds=list(FEEDS)
    for name,side in (("Ridge Lane",1),("County Road",-1),("Works Road",1),
                      ("Works Yard",-1),("Field Lane",1),("North highway",1)):
        w,line=paths[name]
        verge=line.offset_curve(side*(w/2+2.4))
        if verge.geom_type=="LineString":
            feeds.append([coords(verge.interpolate(d)) for d in range(13,int(verge.length)-10,31)])
    for line in feeds:
        if len(line)<2:
            continue
        run = []
        path = LineString(line)
        for j, (x, z) in enumerate(line):
            theta = path.project(Point(x, z))
            p, q = path.interpolate(max(0, theta - 1)), path.interpolate(theta + 1)
            a = math.degrees(math.atan2(p.y - q.y, q.x - p.x))
            for shift in (0, 2, -2, 4, -4, 6, -6):
                pos = Point(world(x, z, a, shift, 0))
                if free(pos, 0.4) and (
                    not run or pos.distance(Point(run[-1][:2])) >= 15
                ):
                    break
            else:
                continue
            if run:
                wire = LineString([run[-1][:2], coords(pos)])
                if wire.length > 48 or wire.distance(fixed) < 1.12:
                    if len(run) >= 2:
                        out["poles"].append(run)
                    run = []
                else:
                    wires.append(wire)
            run.append([*coords(pos), round(a, 3), int(j % 3 == 1)])
        if len(run) >= 2:
            out["poles"].append(run)
    # Short dry split-rail runs and discontinuous planting mark real
    # private boundaries. Never span the street, a drive or a porch.
    fence = []
    for key, s in sites.items():
        if s["use"] != "house":
            continue
        roll = rng(key)
        if roll.random() > 0.6:
            continue
        x, z = s["front"]
        w, d, a = s["width"] / 2, s["depth"], s["face"]
        for side in roll.sample([-1, 1], 2):
            u = side * (w + roll.uniform(2.2, 3.55))
            end = min(LineString(s["entry"]).length - 5.3, 3.3)
            rail = LineString([world(x, z, a, u, v) for v in (-d - 2, end)])
            if not free(rail, 0.54) or any(t.distance(rail) < 1 for t in fence):
                continue
            if not plots_out[key].buffer(0.1).contains(rail):
                continue
            fence.append(rail)
            s["rail"] = [coords(Point(v)) for v in rail.coords]
            break
    out["fences"] = [s["rail"] for s in sites.values() if "rail" in s]
    # No forest-wall ring: follow the river on the occupied bank, the
    # drainage bottom behind the plots, and fingers of the wooded slope.
    no_tree = sh.union_all([skip, roads, *fence, *wires]).buffer(2.2)
    sh.prepare(no_tree)
    keep = protected.buffer(3.8)
    sh.prepare(keep)
    grove, herbs, planted = [], [], defaultdict(list)

    def plant(p, roll, wild=False):
        if no_tree.intersects(p) or keep.intersects(p):
            return
        cx, cz = math.floor(p.x / 8), math.floor(p.y / 8)
        for i in range(cx - 1, cx + 2):
            for j in range(cz - 1, cz + 2):
                if any(p.distance(q) < (5.2 if wild else 7.7) for q in planted[i, j]):
                    return
        planted[cx, cz].append(p)
        kind = roll.choice([0, 0, 1, 2, 3, 4] if wild else [2, 3, 4, 4])
        size = roll.uniform(0.76, 1.77) if wild else roll.uniform(0.74, 1.19)
        grove.append([*coords(p), kind, round(size, 2), round(roll.random() * 6.28, 3)])
        for _ in range(roll.randint(3, 8) if wild else roll.randint(1, 4)):
            at = Point(p.x + roll.uniform(-2.6, 2.6), p.y + roll.uniform(-2.6, 2.6))
            if free(at, 0.65):
                herbs.append(
                    [
                        *coords(at),
                        roll.choice([0, 2, 3, 4]),
                        round(roll.uniform(0.64, 1.18), 2),
                        roll.randrange(7),
                    ]
                )

    for key, s in sites.items():
        roll = rng(key)
        x, z = s["front"]
        w, d, a = s["width"] / 2, s["depth"], s["face"]
        home = s["use"] == "house"
        for side in [-1, 1]:
            # Side planting or a low hedge in the gaps beside the entry.
            if roll.random() < (0.78 if home else 0.42):
                for i in range(roll.randint(3, 9)):
                    point = Point(
                        world(
                            x,
                            z,
                            a,
                            side * (w + 1.32 + roll.uniform(-0.28, 0.28)),
                            2.8 - i * 1.08,
                        )
                    )
                    if free(point, 0.57):
                        herbs.append(
                            [
                                *coords(point),
                                roll.choice([0, 2, 2, 4]),
                                round(roll.uniform(0.76, 1.26), 2),
                                roll.randrange(7),
                            ]
                        )
            if home or roll.random() < 0.43:
                plant(
                    Point(
                        world(
                            x,
                            z,
                            a,
                            side * (w + roll.uniform(3, 6)),
                            roll.choice([3, -d - 3]),
                        )
                    ),
                    roll,
                )
    # Defined open-space uses, derived from the valley survey.
    meadows = [
        (
            "Riparian fringe",
            [(-2510, 425), (-2460, 410), (-2394, 435), (-2340, 440), (-2256, 424)],
            13,
        ),
        (
            "Grove drainage",
            [(-2546, 372), (-2484, 396), (-2431, 370), (-2376, 355)],
            19,
        ),
        (
            "West woodlot",
            [(-2590, 202), (-2618, 125), (-2586, 51), (-2499, -22), (-2444, -76)],
            24,
        ),
        (
            "Ridge break",
            [(-2450, -87), (-2400, -114), (-2305, -94), (-2244, -90), (-2176, -25)],
            27,
        ),
        ("School shelter", [(-2203, 70), (-2185, 49), (-2150, 37)], 15),
        ("Creek slope", [(-2102, 349), (-2076, 274), (-2098, 196), (-2075, 125)], 23),
        ("Orchard green", [(-2320, -42), (-2266, -22), (-2238, -25)], 16),
        ("Pine common", [(-2475, 236), (-2445, 217), (-2424, 234)], 13),
        ("Mill allotments", [(-2511, 85), (-2519, 166), (-2479, 181)], 14),
        ("Tenant gardens", [(-2424, 341), (-2453, 354), (-2480, 323)], 17),
        ("Market shade", [(-2211, 130), (-2198, 146), (-2164, 126)], 9),
        ("Church gardens", [(-2212, 216), (-2209, 242), (-2199, 246)], 9),
        ("Court green", [(-2279, 232), (-2299, 247), (-2285, 260)], 10),
        ("Hall verge", [(-2238, 224), (-2233, 240), (-2243, 251)], 9),
        ("Rear shade", [(-2298,118),(-2289,147),(-2306,180)], 8),
        ("Ridge hollow", [(-2528,-182),(-2542,-122),(-2519,-64),(-2470,-38)], 31),
        ("North fields", [(-2271,-245),(-2221,-257),(-2158,-253)], 18),
        ("County woodlot", [(-2090,-182),(-2050,-221),(-1978,-235),(-1933,-181)], 34),
        ("Residential separation", [(-2071,-40),(-2027,-36),(-1993,-15),(-1959,-25)], 13),
        ("Works riparian edge", [(-2004,157),(-1968,166),(-1932,149),(-1914,179)], 20),
        ("Field hedge", [(-2287,604),(-2247,610),(-2184,602),(-2138,622)], 14),
        ("Creek pasture", [(-2242,485),(-2191,489),(-2154,504),(-2100,510)], 11),
    ]
    out["greens"] = meadows
    for name, points, width in meadows:
        line = LineString(points)
        roll = rng(name)
        for _ in range(round(width * line.length / 30)):
            p = line.interpolate(roll.random() * line.length)
            p = Point(
                p.x + roll.gauss(0, width * 0.57), p.y + roll.gauss(0, width * 0.57)
            )
            if box(*DISTRICT).contains(p):
                plant(p, roll, True)
    out["trees"], out["herbs"] = grove, herbs
    print(
        "Canopy",
        len(grove),
        "understory",
        len(herbs),
        "fence",
        len(fence),
        "feeds",
        list(map(len, out["poles"])),
    )
