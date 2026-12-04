#!/usr/bin/env python3
"""roomtool: validate, upgrade, naturalize, create and draw game rooms.

Coordinates are room-local metres: x = east, z = south (Godot X/Z), origin at the
north-west floor corner. Yaw is in degrees, Godot rotation.y convention.
"""
import argparse, copy, json, math, random, sys
from collections import deque

import elevation as el
from archetypes import A, COMMON, DEBRIS

CELL = 0.1
AGENT = 0.35          # player capsule radius
DOOR_DEPTH = 1.2      # clear zone inside every door
SOLID_H = 0.35        # lower than this can be walked over
HALF_H = 0.8          # crouch cover from here
FULL_H = 1.5          # blocks standing sight from here
ENTRY_WALK = 5.0      # cover must be this close (walking) to each door
SPOT_RANGE = 3.0      # "near cover" distance
REFUGE_MIN = 0.85
SIGHT_MAX = 12.0
SIM_MAX = 0.80
# prop placed on top of a generated platform
P_TOP = dict(prop="crate", kind="cover_half", size=[0.9, 0.9, 0.9])
# errors that are expected to persist while a room is still being filled
SHORTAGES = ("LOW_COVER", "NO_FULL_COVER", "ENTRY_EXPOSED", "SPAWN_VISIBLE", "NO_ELEVATION")


# ---------------------------------------------------------------- geometry
def corners(o, pad=0.0):
    x, z = o["pos"]
    w, d = o["size"][0] / 2 + pad, o["size"][1] / 2 + pad
    t = math.radians(o.get("rot", 0))
    c, s = math.cos(t), math.sin(t)
    return [(x + a * c + b * s, z - a * s + b * c) for a, b in ((-w, -d), (w, -d), (w, d), (-w, d))]


def dist_to(o, px, pz):
    x, z = o["pos"]
    t = math.radians(o.get("rot", 0))
    c, s = math.cos(t), math.sin(t)
    dx, dz = px - x, pz - z
    a, b = dx * c - dz * s, dx * s + dz * c
    return math.hypot(max(abs(a) - o["size"][0] / 2, 0), max(abs(b) - o["size"][1] / 2, 0))


def overlap(p, q, tol=0.03):
    """Separating axis test on two convex quads."""
    for poly in (p, q):
        for i in range(4):
            (x1, z1), (x2, z2) = poly[i], poly[(i + 1) % 4]
            nx, nz = z2 - z1, x1 - x2
            n = math.hypot(nx, nz) or 1
            a = [(x * nx + z * nz) / n for x, z in p]
            b = [(x * nx + z * nz) / n for x, z in q]
            if max(a) <= min(b) + tol or max(b) <= min(a) + tol:
                return False
    return True


def solid(o):
    return o.get("kind") not in ("spawn_enemy", "light", "ignore") and o["size"][2] >= SOLID_H


def is_cover(o):
    return solid(o) and o.get("kind") != "loot" and o["size"][2] >= HALF_H and max(o["size"][:2]) >= 0.5


def wall_of(room, door):
    w, d = room["size"]
    x, z = door["pos"]
    return min((("N", z), ("S", d - z), ("W", x), ("E", w - x)), key=lambda t: abs(t[1]))[0]


def inward(room, door):
    return {"N": (0, 1), "S": (0, -1), "W": (1, 0), "E": (-1, 0)}[wall_of(room, door)]


def door_zone(room, door):
    nx, nz = inward(room, door)
    x, z = door["pos"]
    hw = door.get("width", 1.2) / 2
    tx, tz = -nz, nx
    return [(x + tx * hw, z + tz * hw), (x - tx * hw, z - tz * hw),
            (x - tx * hw + nx * DOOR_DEPTH, z - tz * hw + nz * DOOR_DEPTH),
            (x + tx * hw + nx * DOOR_DEPTH, z + tz * hw + nz * DOOR_DEPTH)]


def door_point(room, door, step=0.55):
    nx, nz = inward(room, door)
    return (door["pos"][0] + nx * step, door["pos"][1] + nz * step)


def inside(room, o, tol=0.03):
    w, d = room["size"]
    return all(-tol <= x <= w + tol and -tol <= z <= d + tol for x, z in corners(o))


# ---------------------------------------------------------------- walk grid
class Grid:
    def __init__(s, room):
        s.w, s.d = room["size"]
        s.nx, s.nz = max(1, int(s.w / CELL)), max(1, int(s.d / CELL))
        s.free = [[AGENT <= (i + .5) * CELL <= s.w - AGENT and AGENT <= (j + .5) * CELL <= s.d - AGENT
                   for j in range(s.nz)] for i in range(s.nx)]
        for dr in room.get("doors", []):          # doorways are openings in the wall margin
            across = max(dr.get("width", 1.2) - 2 * AGENT, .2)
            size = [across, .6, 1] if wall_of(room, dr) in "NS" else [.6, across, 1]
            for i, j in s.cells_near(dict(pos=list(door_point(room, dr, 0.3)), size=size), 0):
                s.free[i][j] = True
        s.h = [[0.0] * s.nz for _ in range(s.nx)]  # floor height under each cell
        for p, st, b in el.features(room):
            for i, j in s.cells_near(b, 0):
                x, z = (i + .5) * CELL, (j + .5) * CELL
                s.h[i][j] = p["height"] if st is None else el.stair_height(p, st, x, z)
        for p in room.get("platforms", []):         # keep the player out of platform sides
            b = el.plat_box(p)
            for i, j in s.cells_near(b, AGENT):
                if s.h[i][j] == 0.0 and not el.contains(b, (i + .5) * CELL, (j + .5) * CELL):
                    s.free[i][j] = False
        for o in room.get("objects", []):
            if solid(o):
                base = el.level_of(room, o, corners, overlap)[0]
                for i, j in s.cells_near(o, AGENT):
                    if s.h[i][j] <= base + o["size"][2]:
                        s.free[i][j] = False

    def at_level(s, cells, base):
        return [(i, j) for i, j in cells if abs(s.h[i][j] - base) < 0.15]

    def cells_near(s, o, r):
        cs = corners(o)
        i0 = max(0, int((min(c[0] for c in cs) - r) / CELL))
        i1 = min(s.nx - 1, int((max(c[0] for c in cs) + r) / CELL))
        j0 = max(0, int((min(c[1] for c in cs) - r) / CELL))
        j1 = min(s.nz - 1, int((max(c[1] for c in cs) + r) / CELL))
        for i in range(i0, i1 + 1):
            for j in range(j0, j1 + 1):
                if dist_to(o, (i + .5) * CELL, (j + .5) * CELL) <= r:
                    yield i, j

    def nearest(s, x, z, r=0.5):
        best, k = None, int(r / CELL) + 1
        ci, cj = int(x / CELL), int(z / CELL)
        for i in range(max(0, ci - k), min(s.nx, ci + k + 1)):
            for j in range(max(0, cj - k), min(s.nz, cj + k + 1)):
                if s.free[i][j]:
                    h = math.hypot((i + .5) * CELL - x, (j + .5) * CELL - z)
                    if h <= r and (best is None or h < best[0]):
                        best = (h, i, j)
        return (best[1], best[2]) if best else None

    def flood(s, starts, limit=1e9):
        dist = {c: 0.0 for c in starts}
        q = deque(dist)
        while q:
            i, j = q.popleft()
            v = dist[(i, j)] + CELL
            if v > limit:
                continue
            for a, b in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
                if (0 <= a < s.nx and 0 <= b < s.nz and s.free[a][b] and (a, b) not in dist
                        and abs(s.h[a][b] - s.h[i][j]) <= el.STEP):
                    dist[(a, b)] = v
                    q.append((a, b))
        return dist


def sight_blockers(room):
    """(box, top height) of everything tall enough to interrupt a standing sightline."""
    out = []
    for o in room.get("objects", []):
        if solid(o):
            top = el.level_of(room, o, corners, overlap)[0] + o["size"][2]
            if top >= FULL_H:
                out.append((o, top))
    out += [(el.plat_box(p), p["height"]) for p in room.get("platforms", []) if p["height"] >= FULL_H]
    return out


def sees(blockers, a, b, ya=0.0, yb=0.0):
    """Line from standing height above floor ya at a to the same above floor yb at b."""
    n = max(1, int(math.dist(a, b) / 0.12))
    for k in range(1, n):
        x = a[0] + (b[0] - a[0]) * k / n
        z = a[1] + (b[1] - a[1]) * k / n
        ray = FULL_H + ya + (yb - ya) * k / n
        if any(top >= ray - 1e-6 and dist_to(o, x, z) <= 0.0 for o, top in blockers):
            return False
    return True


# ---------------------------------------------------------------- validation
def min_cover(room):
    a = A.get(room.get("archetype"), {})
    area = room["size"][0] * room["size"][1]
    return max(1 if area < 12 else 2, round(area / 14 * a.get("cover_mult", 1.0)))


def validate(room, deep=True):
    """Return (issues, stats). Issues are (level, code, message, key)."""
    out, stats = [], {}

    def add(level, code, msg, key=""):
        out.append((level, code, msg, key))

    objs, doors = room.get("objects", []), room.get("doors", [])
    arche = room.get("archetype")
    if len(room.get("purpose", "").strip()) < 15:
        add("E", "NO_PURPOSE", "needs a one-sentence purpose (what the player does or risks here)")
    if arche not in A:
        add("E", "NO_ARCHETYPE", f"archetype {arche!r} is not one of {sorted(A)}")
    if not doors:
        add("E", "NO_DOORS", "no doors defined; add Door markers")
    ids = [o["id"] for o in objs]
    if len(ids) != len(set(ids)):
        add("E", "DUP_ID", "object ids must be unique")
    sol = [o for o in objs if solid(o)]
    for o in objs:
        k, h = o.get("kind"), o["size"][2]
        if solid(o) and not inside(room, o):
            add("E", "OUT_OF_BOUNDS", f"{o['id']} pokes through a wall", o["id"])
        if k == "cover_full" and h < FULL_H:
            add("E", "BAD_HEIGHT", f"{o['id']} is full cover but only {h:.2f} m tall", o["id"])
        if k == "cover_half" and h < HALF_H:
            add("E", "BAD_HEIGHT", f"{o['id']} is half cover but only {h:.2f} m tall", o["id"])
    for n, p in enumerate(sol):
        for q in sol[n + 1:]:
            if not (p.get("allow_overlap") or q.get("allow_overlap")) and overlap(corners(p), corners(q)):
                add("E", "OVERLAP", f"{p['id']} intersects {q['id']}", p["id"] + "|" + q["id"])
    for dr in doors:
        for o in sol:
            if overlap(door_zone(room, dr), corners(o)):
                add("E", "DOOR_BLOCKED", f"{o['id']} sits in the clear zone of {dr['id']}", dr["id"] + "|" + o["id"])
    el.check(room, add, corners, overlap, [(dr["id"], door_zone(room, dr)) for dr in doors])
    if not doors:
        return out, stats

    g = Grid(room)
    starts = {dr["id"]: g.nearest(*door_point(room, dr), r=0.6) for dr in doors}
    for k, v in starts.items():
        if v is None:
            add("E", "DOOR_SEALED", f"cannot step in through {k}", k)
    good = [v for v in starts.values() if v]
    reach = g.flood(good[:1]) if good else {}
    for k, v in starts.items():
        if v and v not in reach:
            add("E", "DOORS_SPLIT", f"{k} has no walkable path to the other doors", k)
    walk = g.flood(good) if good else {}
    def level(o):
        return el.level_of(room, o, corners, overlap)[0]

    plats = room.get("platforms", [])
    for p in plats:
        top = g.at_level(g.cells_near(el.plat_box(p), 0), p["height"])
        if not any(c in walk for c in top):
            add("E", "LEVEL_UNREACHABLE", f"no walkable route up to {p['id']}", p["id"])
    for o in objs:
        if o.get("kind") == "loot" and not any(c in walk for c in g.at_level(g.cells_near(o, AGENT + 0.6), level(o))):
            add("E", "LOOT_UNREACHABLE", f"player cannot reach {o['id']}", o["id"])
        if o.get("kind") == "spawn_enemy" and g.nearest(*o["pos"], r=0.2) not in walk:
            add("E", "SPAWN_STUCK", f"{o['id']} is inside geometry or cut off", o["id"])

    covers = [o for o in objs if is_cover(o)]
    spots = {}
    for o in covers:
        cells = [c for c in g.at_level(g.cells_near(o, AGENT + 0.25), level(o)) if c in walk]
        if cells:
            spots[o["id"]] = cells
    usable = [o for o in covers if o["id"] in spots]
    need = min_cover(room)
    area = room["size"][0] * room["size"][1]
    stats.update(area=round(area, 1), cover=len(usable), cover_needed=need)
    if len(usable) < need:
        add("E", "LOW_COVER", f"{len(usable)} usable cover pieces, needs {need}")
    if area >= 30 and arche != "corridor":
        if not any(o["size"][2] >= FULL_H for o in usable):
            add("E", "NO_FULL_COVER", "no standing-height cover")
        if not any(o["size"][2] < FULL_H for o in usable):
            add("W", "NO_HALF_COVER", "no crouch cover to peek over")
    all_spots = [c for v in spots.values() for c in v]
    for p in plats:                                  # a high enough ledge is cover from below
        if p["height"] >= HALF_H:
            all_spots += [c for c in g.at_level(g.cells_near(el.plat_box(p), AGENT + 0.25), 0.0) if c in walk]
    for dr in doors:
        s = starts[dr["id"]]
        if s and not set(g.flood([s], ENTRY_WALK)) & set(all_spots):
            add("E", "ENTRY_EXPOSED", f"no cover within {ENTRY_WALK} m walk of {dr['id']}", dr["id"])
    blockers = sight_blockers(room)
    for o in objs:
        if o.get("kind") != "spawn_enemy":
            continue
        for dr in doors:
            p = door_point(room, dr)
            key = o["id"] + "|" + dr["id"]
            if math.dist(p, o["pos"]) < 2.5:
                add("E", "SPAWN_ON_DOOR", f"{o['id']} spawns on top of {dr['id']}", key)
            elif sees(blockers, p, o["pos"], 0.0, level(o)):
                add("W" if o.get("sentry") else "E", "SPAWN_VISIBLE",
                    f"{o['id']} is visible the moment {dr['id']} opens", key)
    if not deep:
        return out, stats

    if walk:
        near = g.flood(all_spots, SPOT_RANGE) if all_spots else {}
        frac = len(set(near) & set(walk)) / len(walk)
        stats["refuge"] = round(frac, 2)
        if frac < REFUGE_MIN:
            add("W", "DEAD_ZONE", f"only {frac:.0%} of floor is within {SPOT_RANGE} m of cover")
        sample = [(((i + .5) * CELL, (j + .5) * CELL), g.h[i][j]) for i, j in walk if i % 5 == 2 and j % 5 == 2]
        worst_len = worst_vis = 0.0
        for dr in doors:
            p = door_point(room, dr)
            vis = [q for q, y in sample if sees(blockers, p, q, 0.0, y)]
            if vis:
                worst_len = max(worst_len, max(math.dist(p, q) for q in vis))
                worst_vis = max(worst_vis, len(vis) / len(sample))
        stats.update(longest_sightline=round(worst_len, 1), door_visibility=round(worst_vis, 2))
        if worst_len > SIGHT_MAX:
            add("W", "LONG_SIGHTLINE", f"{worst_len:.1f} m clear line from a door (max {SIGHT_MAX})")
        if area >= 30 and worst_vis > 0.85:
            add("W", "DOOR_SEES_ALL", f"one doorway sees {worst_vis:.0%} of the room")
        if plats:
            stats["platforms"] = len(plats)
        floor = [q for q, y in sample if y == 0.0]
        for p in plats:
            x, z, w, d = p["rect"]
            if w * d >= el.TWO_ROUTES_AREA and len(p.get("stairs", [])) < 2:
                add("W", "ONE_ROUTE", f"{p['id']} has a single way up and is easy to camp")
            if not any(el.contains(el.plat_box(p), *o["pos"]) for o in usable):
                add("W", "BARE_HIGH_GROUND", f"{p['id']} has no cover on top")
            posts = [(x + w * a, z + d * b) for a, b in ((.5, .5), (.2, .2), (.8, .2), (.2, .8), (.8, .8))]
            posts = [q for q in posts if g.nearest(*q, r=0.15) in walk]
            if floor and posts:
                seen = max(sum(sees(blockers, q, f, p["height"], 0.0) for f in floor) / len(floor) for q in posts)
                if seen > el.DOMINATES:
                    add("W", "HIGH_GROUND_DOMINATES", f"{p['id']} overlooks {seen:.0%} of the floor")
    if arche in A:
        names = {p["prop"] for p in A[arche]["props"] if p["role"] in ("signature", "landmark", "loot")}
        if sum(1 for o in objs if o.get("prop") in names or o.get("signature")) < 2:
            add("W", "WEAK_PURPOSE", f"fewer than 2 props that say '{arche}' (or set \"signature\": true on yours)")
    if not any(o.get("kind") == "landmark" for o in objs):
        add("W", "NO_LANDMARK", "nothing memorable to call out")
    props = [o for o in sol if o.get("kind") != "loot"]
    if len(props) >= 4:
        square = sum(min(o.get("rot", 0) % 90, 90 - o.get("rot", 0) % 90) < 0.5 for o in props)
        if square / len(props) > 0.85:
            add("W", "TOO_SQUARE", "almost every prop is at a perfect right angle")
        width = room["size"][0]
        mirrored = sum(any(q is not p and q["size"] == p["size"]
                           and abs(q["pos"][0] - (width - p["pos"][0])) < .25
                           and abs(q["pos"][1] - p["pos"][1]) < .25 for q in props) for p in props)
        if mirrored / len(props) > 0.7:
            add("W", "MIRRORED", "layout is a mirror image of itself")
    return out, stats


def errors(room):
    return {(c, k) for level, c, _, k in validate(room, deep=False)[0] if level == "E"}


# ---------------------------------------------------------------- uniqueness
def fingerprint(room, n=5):
    grid = [[0.0] * n for _ in range(n)]
    for o in room.get("objects", []):
        if is_cover(o):
            i = min(n - 1, max(0, int(o["pos"][0] / room["size"][0] * n)))
            j = min(n - 1, max(0, int(o["pos"][1] / room["size"][1] * n)))
            grid[i][j] += 2 if o["size"][2] >= FULL_H else 1
    return grid


def similarity(a, b):
    """0..1. Compares cover layout (under mirroring), prop mix and room shape."""
    def flat(g):
        return [v for row in g for v in row]

    fa, fb = fingerprint(a), fingerprint(b)
    x, best = flat(fa), 0.0
    for g in (fb, fb[::-1], [r[::-1] for r in fb], [r[::-1] for r in fb[::-1]]):
        y = flat(g)
        n = math.hypot(*x) * math.hypot(*y)
        if n:
            best = max(best, sum(i * j for i, j in zip(x, y)) / n)
    pa = {o.get("prop") for o in a.get("objects", [])}
    pb = {o.get("prop") for o in b.get("objects", [])}
    props = len(pa & pb) / len(pa | pb) if pa | pb else 0
    ra, rb = sorted(a["size"]), sorted(b["size"])
    shape = min(ra[0] / rb[0], rb[0] / ra[0]) * min(ra[1] / rb[1], rb[1] / ra[1])
    return 0.5 * best + 0.3 * props + 0.2 * shape


# ---------------------------------------------------------------- placement
def new_id(room, base):
    used = {o["id"] for o in room["objects"]}
    n = 1
    while f"gen_{base}_{n}" in used:
        n += 1
    return f"gen_{base}_{n}"


def candidate(room, spec, rng):
    width, depth = room["size"]
    w, d, _ = spec["size"]
    place = spec["place"]
    if place in ("wall", "corner"):
        side = rng.choice("NSWE")
        rot = {"N": 0, "S": 180, "W": 90, "E": 270}[side]
        length = width if side in "NS" else depth
        if length < w + .2:
            return None
        if place == "corner":
            t = rng.choice([w / 2 + .08, length - w / 2 - .08])
        else:
            t = rng.uniform(w / 2 + .05, length - w / 2 - .05)
        off = d / 2 + .05
        pos = {"N": (t, off), "S": (t, depth - off), "W": (off, t), "E": (width - off, t)}[side]
    elif place == "center":
        pos, rot = (width / 2 + rng.uniform(-.4, .4), depth / 2 + rng.uniform(-.4, .4)), rng.uniform(0, 360)
    else:
        pos = (rng.uniform(.6, max(.61, width - .6)), rng.uniform(.6, max(.61, depth - .6)))
        rot = rng.choice([0, 90, 180, 270]) + rng.uniform(-18, 18)
    return dict(id=new_id(room, spec["prop"]), prop=spec["prop"], kind=spec["kind"], size=list(spec["size"]),
                pos=[round(pos[0], 2), round(pos[1], 2)], rot=round(rot, 1), place=place, added=True)


def breathing(room, o):
    """Free-standing props should leave room to walk all the way round."""
    if o.get("place") != "free":
        return True
    cs = corners(o, 0.7)
    if any(x < 0 or z < 0 or x > room["size"][0] or z > room["size"][1] for x, z in cs):
        return False
    return not any(solid(q) and overlap(cs, corners(q)) for q in room["objects"])


def try_place(room, spec, rng, score=None, tries=60):
    """Add one prop without creating a new non-shortage error. Return it, or None."""
    before, found = errors(room), []
    for t in range(tries):
        o = candidate(room, spec, rng)
        if not o or not inside(room, o):
            continue
        if solid(o) and any(solid(q) and overlap(corners(o, .04), corners(q)) for q in room["objects"]):
            continue
        if solid(o) and any(overlap(door_zone(room, dr), corners(o)) for dr in room["doors"]):
            continue
        if solid(o) and any(overlap(corners(el.landing_box(p, s)), corners(o))
                            for p, s, _ in el.features(room) if s is not None
                            and el.level_of(room, o, corners, overlap)[0] == 0.0):
            continue
        if solid(o) and t < tries * 2 // 3 and not breathing(room, o):
            continue
        room["objects"].append(o)
        new = errors(room) - before
        room["objects"].pop()
        if any(code not in SHORTAGES for code, _ in new):
            continue
        found.append(o)
        if score is None or len(found) >= 12:
            break
    if not found:
        return None
    best = max(found, key=score) if score else found[0]
    room["objects"].append(best)
    return best


def far_from_doors(room):
    return lambda o: min(math.dist(o["pos"], d["pos"]) for d in room["doors"])


def furnish(room, rng):
    """Add what the room lacks. Never moves or deletes existing objects."""
    spec = A[room["archetype"]]
    props, have = spec["props"], room["objects"]
    if not any(o.get("kind") == "landmark" for o in have):
        for p in [p for p in props if p["role"] == "landmark"]:
            try_place(room, p, rng, far_from_doors(room))
    sig = [p for p in props if p["role"] == "signature"]
    for p in sig:
        if not any(o.get("prop") == p["prop"] and o.get("place", p["place"]) == p["place"] for o in have):
            try_place(room, p, rng)
    pool = sig + [p for p in props if p["role"] == "cover"] + COMMON
    pool = [p for p in pool if p["size"][2] >= HALF_H]
    for _ in range(40):
        issues, _stats = validate(room, deep=False)
        codes = {c for _, c, _, _ in issues}
        if not codes & {"LOW_COVER", "NO_FULL_COVER", "ENTRY_EXPOSED"}:
            break
        full = [p for p in pool if p["size"][2] >= FULL_H]
        choice = rng.choice(full if "NO_FULL_COVER" in codes and full else pool)
        exposed = [k for _, c, _, k in issues if c == "ENTRY_EXPOSED"]
        score = None
        if exposed:
            dr = next(d for d in room["doors"] if d["id"] == exposed[0])
            target = door_point(room, dr, 2.5)
            score = lambda o, t=target: -math.dist(o["pos"], t)
        try_place(room, choice, rng, score)
    area = room["size"][0] * room["size"][1]
    loot = [p for p in props if p["role"] == "loot"]
    if loot:
        want = min(spec["loot"], max(1, int(area // 20)))
        for _ in range(want - sum(o.get("kind") == "loot" for o in room["objects"])):
            try_place(room, loot[0], rng, far_from_doors(room))
    for _ in range(12):                                  # fill dead zones and cut sightlines
        issues, _stats = validate(room)
        codes = {c for _, c, _, _ in issues}
        if not codes & {"DEAD_ZONE", "DOOR_SEES_ALL", "LONG_SIGHTLINE", "NO_HALF_COVER"}:
            break
        if sum(is_cover(o) for o in room["objects"]) >= min_cover(room) + 3:
            break
        if "NO_HALF_COVER" in codes:
            choices = [p for p in pool if p["size"][2] < FULL_H]
        elif codes & {"DOOR_SEES_ALL", "LONG_SIGHTLINE"}:
            choices = [p for p in pool if p["size"][2] >= FULL_H]
        else:
            choices = pool
        try_place(room, rng.choice(choices or pool), rng, tries=30)


def add_spawns(room, rng, count):
    have = sum(o.get("kind") == "spawn_enemy" for o in room["objects"])
    for _ in range(count - have):
        for _try in range(250):
            o = dict(id=new_id(room, "spawn"), kind="spawn_enemy", prop="spawn", size=[.7, .7, 1.8],
                     rot=round(rng.uniform(0, 360)), added=True,
                     pos=[round(rng.uniform(.5, room["size"][0] - .5), 2), round(rng.uniform(.5, room["size"][1] - .5), 2)])
            before = errors(room)
            room["objects"].append(o)
            if errors(room) - before:
                room["objects"].pop()
            else:
                break


def platform_options(room, rng):
    """A corner platform with a stair on its long open edge and another on its short one."""
    width, depth = room["size"]
    wall = rng.choice("NSWE")
    length = width if wall in "NS" else depth
    along = round(rng.uniform(3.5, min(6.0, length * 0.6)), 1)
    out = round(rng.uniform(2.4, 3.0), 1)
    far = rng.random() < 0.5
    start = round(length - along, 2) if far else 0.0
    mid = round(along * rng.uniform(0.4, 0.6), 2)
    if wall in "NS":
        rect = [start, 0.0 if wall == "N" else round(depth - out, 2), along, out]
        front, side = ("S" if wall == "N" else "N"), ("W" if far else "E")
    else:
        rect = [0.0 if wall == "W" else round(width - out, 2), start, out, along]
        front, side = ("E" if wall == "W" else "W"), ("N" if far else "S")
    return dict(id="platform_gen_1", rect=rect, height=1.0, added=True,
                stairs=[dict(edge=front, offset=mid, width=1.2),
                        dict(edge=side, offset=round(out / 2, 2), width=1.2)])


def add_platform(room, rng, log):
    """Add one raised platform where it disturbs nothing that already exists."""
    if room.get("platforms"):
        return
    before, found = errors(room), []
    for _ in range(300):
        p = platform_options(room, rng)
        trial = dict(room, platforms=[p])
        parts = [b for _, _, b in el.features(trial)]
        feet = [el.landing_box(p, s) for s in p["stairs"]]
        if any(overlap(corners(b), corners(o)) for b in parts + feet for o in room["objects"]):
            continue
        if any(overlap(corners(b), door_zone(room, d)) for b in parts + feet for d in room["doors"]):
            continue
        if any(code not in SHORTAGES for code, _ in errors(trial) - before):
            continue
        found.append(p)
        if len(found) >= 10:
            break
    if not found:
        log.append(f"{room['id']}: no free space for a platform; move props or add one by hand")
        return

    def clearance(p):
        c = el.plat_box(p)["pos"]
        return min(math.dist(c, d["pos"]) for d in room["doors"])

    room["platforms"] = [max(found, key=clearance)]
    cover_platform(room, room["platforms"][0], rng)


def cover_platform(room, p, rng):
    """Put one crouch-height prop on top so the high ground can be contested."""
    spec = P_TOP
    x, z, w, d = p["rect"]
    before = errors(room)
    for _ in range(80):
        o = dict(id=new_id(room, spec["prop"]), prop=spec["prop"], kind=spec["kind"], size=list(spec["size"]),
                 pos=[round(rng.uniform(x + .6, x + w - .6), 2), round(rng.uniform(z + .6, z + d - .6), 2)],
                 rot=round(rng.uniform(-15, 15), 1), place="platform", added=True)
        if el.level_of(room, o, corners, overlap) != (p["height"], False):
            continue
        if any(solid(q) and overlap(corners(o, .04), corners(q)) for q in room["objects"]):
            continue
        room["objects"].append(o)
        if not any(code not in SHORTAGES for code, _ in errors(room) - before):
            return
        room["objects"].pop()


def guess_archetype(room):
    name = room.get("name", room.get("id", "")).lower()
    hits = [(len(k), key) for key, a in A.items() for k in a["keywords"] if k in name]
    if hits:
        return max(hits)[1]
    return "corridor" if min(room["size"]) < 3 else None


def clear_doors(room, log):
    """Slide unlocked props out of doorways, walls and each other."""
    for o in room["objects"]:
        if o.get("locked") or not solid(o):
            continue

        def bad():
            return (not inside(room, o)
                    or el.level_of(room, o, corners, overlap)[1]
                    or any(overlap(door_zone(room, d), corners(o)) for d in room["doors"])
                    or (not o.get("allow_overlap") and any(
                        q is not o and solid(q) and not q.get("allow_overlap") and overlap(corners(o), corners(q))
                        for q in room["objects"])))

        if not bad():
            continue
        home = list(o["pos"])
        for step in range(1, 40):
            r, hit = step * 0.1, False
            for a in range(0, 360, 20):
                o["pos"] = [round(home[0] + r * math.cos(math.radians(a)), 2),
                            round(home[1] + r * math.sin(math.radians(a)), 2)]
                if not bad():
                    hit = True
                    break
            if hit:
                o["moved"] = True
                log.append(f"moved {o['id']} {r:.1f} m to fix a blocked door, wall clip or overlap")
                break
        else:
            o["pos"] = home
            log.append(f"could not repair {o['id']}; fix by hand")


def score_room(r, others=()):
    issues, stats = validate(r)
    s = -sum(100 if level == "E" else 5 for level, *_ in issues) + stats.get("refuge", 0)
    if others:
        s -= 20 * max(similarity(r, o) for o in others)
    return s


def upgrade(room, seed, log, spawns=True, others=(), tries=4, elevate=False):
    """Give an existing room a purpose and cover, keeping what is already there."""
    best = None
    for k in range(tries):
        r = copy.deepcopy(room)
        rng = random.Random(f"{seed}:{r['id']}:{k}")
        notes = []
        if r.get("archetype") not in A:
            guess = guess_archetype(r)
            if not guess:
                log.append(f"{r['id']}: cannot tell what this room is; set \"archetype\"")
                return room
            r["archetype"], r["archetype_guessed"] = guess, True
        if len(r.get("purpose", "")) < 15:
            r["purpose"], r["purpose_auto"] = A[r["archetype"]]["purpose"], True
        if not r.get("doors"):
            log.append(f"{r['id']}: no doors, skipped")
            return room
        clear_doors(r, notes)
        if el.wanted(r, elevate):
            r["elevation"] = True
            if el.is_large(r):
                add_platform(r, rng, notes)
        furnish(r, rng)
        if spawns:
            add_spawns(r, rng, A[r["archetype"]]["enemies"])
        sc = score_room(r, others)
        if best is None or sc > best[0]:
            best = (sc, r, notes)
        if not any(level == "E" for level, *_ in validate(r)[0]) and not others:
            break
    log.extend(m if m.startswith(room["id"]) else f"{room['id']}: {m}" for m in best[2])
    return best[1]


def naturalize(room, seed, log, force=False):
    """Break up the editor-placed look without introducing any new validation error."""
    if room.get("naturalized") and not force:
        log.append(f"{room['id']}: already naturalized (use --force to repeat)")
        return room
    rng = random.Random(f"{seed}:{room['id']}:nat")
    width, depth = room["size"]
    for o in room["objects"]:
        if o.get("locked") or o.get("kind") in ("loot", "landmark", "spawn_enemy", "light", "ignore"):
            continue
        edge = min(o["pos"][0], o["pos"][1], width - o["pos"][0], depth - o["pos"][1])
        walled = o.get("place") == "wall" or edge < min(o["size"][:2]) / 2 + .2
        yaw, slide = (3, .08) if walled else (12, .18)
        before = errors(room)
        old_pos, old_rot = list(o["pos"]), o.get("rot", 0)
        for _ in range(15):
            o["rot"] = round(old_rot + rng.choice([-1, 1]) * rng.uniform(yaw / 3, yaw), 1)
            o["pos"] = [round(old_pos[0] + rng.uniform(-slide, slide), 2),
                        round(old_pos[1] + rng.uniform(-slide, slide), 2)]
            if (not solid(o) or inside(room, o)) and not errors(room) - before:
                o["moved"] = True
                break
        else:
            o["pos"], o["rot"] = old_pos, old_rot
    area = width * depth
    have = sum(bool(o.get("litter")) for o in room["objects"])
    for _ in range(max(0, min(8, max(2, int(area / 12))) - have)):
        spec = rng.choice(DEBRIS)
        o = try_place(room, spec, rng, tries=30)
        if o:
            o["litter"] = True
            if spec["place"] != "wall":
                old = o["rot"]
                o["rot"] = round(rng.uniform(0, 360), 1)
                if not inside(room, o) or el.level_of(room, o, corners, overlap)[1]:
                    o["rot"] = old
    room["naturalized"] = True
    return room


def create(rid, arche, size, doors, seed, existing=(), tries=8, elevate=False):
    base = dict(id=rid, name=rid, archetype=arche, purpose=A[arche]["purpose"], size=size, doors=doors, objects=[])
    if elevate:
        base["elevation"] = True
    best = None
    for k in range(tries):
        r = copy.deepcopy(base)
        rng = random.Random(f"{seed}:{rid}:{k}")
        if elevate and el.is_large(r):
            add_platform(r, rng, [])
        furnish(r, rng)
        add_spawns(r, rng, A[arche]["enemies"])
        sc = score_room(r, existing)
        if best is None or sc > best[0]:
            best = (sc, r)
    return best[1]


# ---------------------------------------------------------------- drawing
def draw(rooms, path, titles=None):
    from PIL import Image, ImageDraw
    scale, m, tiles = 48, 20, []
    colours = dict(cover_full=(95, 130, 175), cover_half=(150, 185, 215), landmark=(180, 125, 190),
                   loot=(225, 180, 50), dressing=(190, 182, 168))
    for n, r in enumerate(rooms):
        w, d = r["size"]
        im = Image.new("RGB", (max(int(w * scale) + 2 * m, 360), int(d * scale) + 2 * m + 30), (245, 243, 238))
        g = ImageDraw.Draw(im)

        def at(p):
            return (m + p[0] * scale, m + 30 + p[1] * scale)

        title = titles[n] if titles else r["id"]
        g.text((m, 8), f"{title}  [{r.get('archetype') or 'no archetype'}]  {w:g}x{d:g} m", fill=(0, 0, 0))
        g.rectangle([at((0, 0)), at((w, d))], outline=(30, 30, 30), width=4)
        for dr in r.get("doors", []):
            z = door_zone(r, dr)
            g.polygon([at(p) for p in z], outline=(60, 150, 80))
            g.line([at(z[0]), at(z[1])], fill=(60, 190, 90), width=7)
        for p, s, b in el.features(r):
            g.polygon([at(q) for q in corners(b)], fill=(222, 205, 170) if s is None else (236, 226, 204),
                      outline=(120, 95, 60), width=2)
            label = f"+{p['height']:g} m" if s is None else "stairs"
            g.text(at((b["pos"][0] - .35, b["pos"][1] + (.2 if s is None else -.1))), label, fill=(90, 65, 30))
        for o in sorted(r.get("objects", []), key=lambda o: o["size"][2]):
            if o.get("kind") == "spawn_enemy":
                x, y = at(o["pos"])
                g.ellipse([x - 9, y - 9, x + 9, y + 9], fill=(200, 60, 50))
                continue
            if o.get("kind") in ("light", "ignore"):
                continue
            new = o.get("added") and solid(o)
            g.polygon([at(p) for p in corners(o)], fill=colours.get(o.get("kind"), (160, 160, 160)),
                      outline=(220, 90, 0) if new else (60, 60, 60), width=2 if new else 1)
            if solid(o):
                g.text(at((o["pos"][0] - .35, o["pos"][1] - .1)), (o.get("prop") or o["id"])[:13], fill=(0, 0, 0))
        tiles.append(im)
    cols = 2 if len(tiles) > 1 else 1
    cw = max(t.width for t in tiles)
    rows = [tiles[i:i + cols] for i in range(0, len(tiles), cols)]
    sheet = Image.new("RGB", (cw * cols, sum(max(t.height for t in r) for r in rows)), (255, 255, 255))
    y = 0
    for row in rows:
        for i, t in enumerate(row):
            sheet.paste(t, (i * cw, y))
        y += max(t.height for t in row)
    sheet.save(path)


# ---------------------------------------------------------------- cli
def load(path):
    with open(path) as f:
        data = json.load(f)
    for r in data["rooms"]:
        r.setdefault("objects", [])
        r.setdefault("doors", [])
    return data


def save(data, path):
    with open(path, "w") as f:
        json.dump(data, f, indent=1)


def report(data, strict=False):
    ne = nw = 0
    rooms = data["rooms"]
    for r in rooms:
        issues, stats = validate(r)
        e = [i for i in issues if i[0] == "E"]
        ne += len(e)
        nw += len(issues) - len(e)
        print(f"\n{r['id']}: {'FAIL' if e else 'PASS'}  " + "  ".join(f"{k}={v}" for k, v in stats.items()))
        for level, code, msg, _ in issues:
            print(f"  {level} {code}: {msg}")
    for i, a in enumerate(rooms):
        for b in rooms[i + 1:]:
            s = similarity(a, b)
            if a.get("archetype") == b.get("archetype") and s > SIM_MAX:
                nw += 1
                print(f"\nW TOO_SIMILAR: {a['id']} and {b['id']} ({s:.2f})")
    print(f"\n{len(rooms)} rooms, {ne} errors, {nw} warnings")
    return 1 if ne or (strict and nw) else 0


def parse_door(i, text):
    v = [float(x) for x in text.split(",")]
    return dict(id=f"door_{i + 1}", pos=v[:2], width=v[2] if len(v) > 2 else 1.2)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    v = sub.add_parser("validate")
    v.add_argument("file")
    v.add_argument("--strict", action="store_true")
    for name in ("upgrade", "naturalize"):
        p = sub.add_parser(name)
        p.add_argument("file")
        p.add_argument("-o", "--out", required=True)
        p.add_argument("--seed", type=int, default=1)
        p.add_argument("--room", action="append")
        if name == "upgrade":
            p.add_argument("--no-spawns", action="store_true")
            p.add_argument("--elevation", action="store_true", help="add a raised platform to large rooms")
        else:
            p.add_argument("--force", action="store_true")
    c = sub.add_parser("create")
    c.add_argument("file")
    c.add_argument("-o", "--out", required=True)
    c.add_argument("--id", required=True)
    c.add_argument("--archetype", required=True, choices=sorted(A))
    c.add_argument("--size", required=True, help="WxD in metres, e.g. 8x6")
    c.add_argument("--door", action="append", required=True, help="x,z[,width] on a wall")
    c.add_argument("--seed", type=int, default=1)
    c.add_argument("--elevation", action="store_true", help="include a raised platform (large rooms only)")
    d = sub.add_parser("draw")
    d.add_argument("file")
    d.add_argument("-o", "--out", required=True)
    d.add_argument("--before")
    a = ap.parse_args()

    if a.cmd == "create":
        try:
            data = load(a.file)
        except FileNotFoundError:
            data = {"rooms": []}
        if any(r["id"] == a.id for r in data["rooms"]):
            sys.exit(f"room id {a.id} already exists")
        doors = [parse_door(i, s) for i, s in enumerate(a.door)]
        size = [float(x) for x in a.size.lower().split("x")]
        if a.elevation and not el.is_large(dict(size=size)):
            sys.exit(f"--elevation needs at least {el.LARGE_AREA:g} m² and a {el.LARGE_SIDE:g} m short side")
        r = create(a.id, a.archetype, size, doors, a.seed, data["rooms"], elevate=a.elevation)
        data["rooms"].append(r)
        save(data, a.out)
        sys.exit(report({"rooms": [r]}))
    data = load(a.file)
    if a.cmd == "validate":
        sys.exit(report(data, a.strict))
    if a.cmd == "draw":
        rooms, titles = data["rooms"], None
        if a.before:
            old = {r["id"]: r for r in load(a.before)["rooms"]}
            rooms = [x for r in data["rooms"] for x in (old.get(r["id"], r), r)]
            titles = [f"{r['id']} {t}" for r in data["rooms"] for t in ("BEFORE", "AFTER")]
        draw(rooms, a.out, titles)
        return
    log = []
    for i, r in enumerate(data["rooms"]):
        if a.room and r["id"] not in a.room:
            continue
        if a.cmd == "upgrade":
            peers = [q for q in data["rooms"][:i] if q.get("archetype") and q.get("archetype") == (r.get("archetype") or guess_archetype(r))]
            data["rooms"][i] = upgrade(r, a.seed, log, not a.no_spawns, peers, elevate=a.elevation)
        else:
            data["rooms"][i] = naturalize(r, a.seed, log, a.force)
    save(data, a.out)
    print("\n".join(log))
    sys.exit(report(data))


if __name__ == "__main__":
    main()
