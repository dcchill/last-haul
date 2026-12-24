"""Mass studies for the unoccupied sites in the owner's 1254 px plan.

Coordinates below are tracing pins, never replacements for existing assets.
Reserve the real sites, apron landings, waterways and roads before fitting
any of these solids. Keep their keys separate from the building register.
"""

import math

import shapely as sh
from shapely import affinity
from shapely.geometry import LineString, Point, box

# x, z, frontage, depth and storeys for the remaining business blocks.
# The wider roofs are set back from the approach road for parking/loading.
# fmt: off
BUSINESS = [
    (-2316,315,13,8,2),(-2346,338,9,12,2),(-2359,323,10,12,2),
    (-2370,8,15,15,2),(-2347,8,11,18,3),(-2387,12,8,10,2),
    (-2425,72,14,31,3),(-2446,85,20,12,2),
    (-2313,77,12,8,2),(-2299,35,10,14,2),
    (-2282,40,9,14,2),(-2249,86,14,9,2),
    (-2152,89,18,17,2),(-2175,84,10,20,1),(-2185,91,8,10,1),
    (-2169,142,23,27,2),(-2213,139,11,15,2),
    (-2204,183,11,11,1),(-2252,159,12,8,1),(-2250,133,11,15,2),
    (-2280,180,9,13,3),(-2279,117,8,16,2),(-2280,157,8,16,2),
    (-2366,182,8,13,2),(-2375,183,8,12,2),(-2393,186,9,8,1),
    (-2419,181,11,14,2),(-2430,182,10,11,2),(-2421,137,8,12,2),
    (-2347,213,10,19,2),(-2358,213,10,18,3),(-2371,239,23,10,2),
    (-2349,241,16,12,2),(-2290,213,8,19,2),
    (-2320,237,14,8,3),(-2320,246,14,7,2),(-2253,224,17,8,2),
    (-2254,238,20,10,2),(-2232,216,10,10,1),
    (-2168,222,20,22,2),(-2203,222,8,12,1),(-2206,269,10,17,1),
    (-2256,286,21,15,3),(-2231,276,9,12,2),
    (-2387,268,23,10,2),(-2394,285,9,20,2),(-2376,287,9,16,1),
    (-2349,322,14,10,2),(-2316,344,14,9,3),(-2294,351,20,9,2),
    (-2253,343,18,13,2),(-2350,348,13,10,2),
]
# Small detached lots in the drawing, by side of town. Pruning is by
# count after tracing, in addition to reusing the occupied parcels above.
HOUSES = {
    'north':[(596,32),(594,132),(560,158),(578,189),(530,99),(509,118),(471,132),(452,139),
             (506,68),(450,86),(417,100),(397,133),(446,188),(405,248),(439,290),(441,323),
             (524,216),(654,294),(739,294),(659,205),(688,227),(733,225),(657,146),(713,137),
             (664,96),(714,91),(765,98),(809,118),(800,165),(831,204),(838,255),(781,284)],
    'west': [(336,180),(367,187),(330,234),(301,256),(246,253),(213,287),(251,314),(181,350),
             (224,382),(144,386),(94,385),(123,429),(43,488),(86,513),(140,519),(129,561),
             (239,457),(271,470),(286,507),(280,543),(282,567),(286,612),(218,618),(190,611),
             (168,582),(182,522),(195,492),(274,426),(348,432),(326,394),(375,378),(335,484),
             (366,476),(332,505),(333,536),(334,577),(361,626),(445,584),(490,473),(492,517)],
    'southwest':[(88,617),(112,652),(93,682),(110,749),(146,669),(145,700),(154,730),
                 (174,754),(202,766),(165,796),(187,809),(232,838),(207,870),(252,850),(271,827),
                 (272,797),(278,769),(280,735),(283,703),(251,683),(188,663),(346,679),(383,684),
                 (413,677),(327,790),(351,796),(346,865),(210,927),(165,937),(255,1001),(279,943),
                 (299,971),(327,998),(359,1001),(328,1049),(361,1061),(395,1055),(431,1054),
                 (474,1063),(492,1106),(503,1045),(578,1058),(373,916),(395,935),(435,939),
                 (432,958),(429,978),(433,1008),(487,943),(483,988),(541,1011),(550,888),(591,997)],
    'east':[(913,228),(976,259),(959,308),(1000,311),(855,310),(782,365),(873,386),(864,415),
            (905,443),(817,413),(739,423),(712,437),(739,502),(799,537),(1068,603),(1063,639),
            (1064,760),(892,688),(948,673),(859,804),(723,804),(720,847),(684,844),(641,1028),
            (664,1106),(721,1055),(708,1093),(763,1088),(765,1059),(766,1021),(809,1016),
            (822,1053),(854,1025),(896,1014),(942,1031),(898,969),(933,973),(892,912),(778,886),
            (794,890),(734,948),(755,965)],
}
# fmt: on


def fit(paths, occupied, core, rivers, ruins, links, roadways):
    blocked = sh.union_all(
        [
            core.buffer(1),
            rivers.buffer(10),
            *ruins,
            *occupied.values(),
            *[LineString(line).buffer(2.6) for line in links.values()],
            *[p.buffer(w / 2 + 1.4) for w, p in paths.values()],
            *[roadways[i][1].buffer(roadways[i][0] + 1.5) for i in (8, 17)],
        ]
    )
    sh.prepare(blocked)
    result = {}
    shapes = {}

    def offer(key, x, z, w, d, floors, house):
        p = Point(x, z)
        street = min(paths, key=lambda k: paths[k][1].distance(p))
        path = paths[street][1]
        s = path.project(p)
        a, b = path.interpolate(max(0, s - 0.5)), path.interpolate(min(path.length, s + 0.5))
        yaw = math.degrees(math.atan2(a.y - b.y, b.x - a.x))
        if house or street in ("East Main", "Court", "Franklin", "Church", "Pine", "Yard", "West"):
            if not house and abs(a.y - b.y) > abs(a.x - b.x):
                w, d = d, w
        else:
            yaw = round(yaw / 90) * 90
        theta = math.radians(yaw)
        dx, dz = math.sin(theta), math.cos(theta)
        side = 1 if (p.x - a.x) * dx + (p.y - a.y) * dz > 0 else -1
        moves = [0, 2, 4, -2, 6, -4, 8, -6, 10] if house else [0, 2, 4, -2, 6, -4]
        # Prefer room for an existing verandah and public walk. Retain a
        # constrained lot if its neighbours leave no deeper position.
        if house:
            moves.sort(key=lambda m: p.distance(path) + m - d / 2 - paths[street][0] / 2 < 4.1)
        for move in moves:
            u, v = round(x + move * dx * side, 2), round(z + move * dz * side, 2)
            shape = affinity.rotate(box(u - w / 2, v - d / 2, u + w / 2, v + d / 2), -yaw)
            if blocked.intersects(shape) or any(
                q.distance(shape) < (0.85 if house else 0.26) for q in shapes.values()
            ):
                continue
            shapes[key] = shape
            result[key] = [u, v, w, d, round(yaw, 4), floors, house, street]
            return True
        return False

    for x, z, w, d, n in BUSINESS:
        key = f"block_{abs(x)}_{z}"
        if not offer(key, x, z, w, d, n, False):
            print("Occupied pin", key)
    for region, pins in HOUSES.items():
        target = {"north": 23, "west": 28, "southwest": 37, "east": 23}[region]
        used = 0
        for i in [*range(0, len(pins), 2), *range(1, len(pins), 2)]:
            if used == target:
                break
            u, v = pins[i]
            # This vacant floodplain pin became available when the return
            # was removed. Keep the established Cary study instead.
            if (u,v)==(503,1045):
                continue
            x, z = -2334 + (u - 623) * 0.48, 196 + (v - 650) * 0.49
            # The corner at Receiving has no porch clearance between
            # Franklin and the lane. Face the same court from its south.
            if (u,v)==(490,473):
                x,z = -2396,136
            if (u,v)==(145,700):
                x,z = -2555,220
            # The floodplain margin is open beyond the last street. Move
            # the three sealed study homes to the north entrance, retaining
            # their keys and construction families.
            relocated = {(328,1049):(-2322,-105), (395,1055):(-2370,-108),
                         (474,1063):(-2300,-85)}
            if (u,v) in relocated:
                x,z = relocated[u,v]
            used += offer(f"house_{u}_{v}", x, z, 7 + (u % 4), 7 + v % 5, 1 + int(u % 4 == 1), True)
        print(region, len(pins), "→", used)
        assert used == target
    return result, shapes
