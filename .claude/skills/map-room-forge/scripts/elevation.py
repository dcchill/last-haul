"""Raised platforms and stairs for larger rooms.

room["platforms"] = [{"id": "p1", "rect": [x, z, width, depth], "height": 1.0,
                      "stairs": [{"edge": "S", "offset": 2.0, "width": 1.2}]}]
rect is axis aligned in room coordinates. A stair leaves the platform from `edge`
(N/S/W/E), centred `offset` metres along that edge from its west or north end.
Platforms are solid: there is no walking underneath.
"""

LARGE_AREA = 80.0      # m²
LARGE_SIDE = 7.0       # shortest side, m
MIN_H, MAX_H = 0.5, 1.5
RUN = 1.54             # default stair length per metre of rise (about 33 degrees)
MIN_RUN = 1.19         # shortest allowed (about 40 degrees)
MIN_STAIR_W = 0.9
STEP = 0.09            # largest height change between neighbouring grid cells
TWO_ROUTES_AREA = 12.0
LANDING = 0.8          # clear floor needed at the foot of a stair
DOMINATES = 0.8


def is_large(room):
    w, d = room["size"]
    return w * d >= LARGE_AREA and min(w, d) >= LARGE_SIDE


def wanted(room, flag):
    """A room's own "elevation" value wins; otherwise the flag applies to large rooms."""
    v = room.get("elevation")
    return (flag and is_large(room)) if v is None else bool(v)


def box(x, z, w, d, h):
    return dict(pos=[x + w / 2, z + d / 2], size=[w, d, h], rot=0)


def plat_box(p):
    return box(*p["rect"], p["height"])


def run_of(p, s):
    return s.get("run") or p["height"] * RUN


def stair_box(p, s):
    x, z, w, d = p["rect"]
    off, sw, run, e = s["offset"], s.get("width", 1.2), run_of(p, s), s["edge"]
    if e == "N":
        return box(x + off - sw / 2, z - run, sw, run, p["height"])
    if e == "S":
        return box(x + off - sw / 2, z + d, sw, run, p["height"])
    if e == "W":
        return box(x - run, z + off - sw / 2, run, sw, p["height"])
    return box(x + w, z + off - sw / 2, run, sw, p["height"])


def landing_box(p, s):
    b = stair_box(p, s)
    (cx, cz), (w, d, h) = b["pos"], b["size"]
    x, z, e = cx - w / 2, cz - d / 2, s["edge"]
    if e == "N":
        return box(x, z - LANDING, w, LANDING, h)
    if e == "S":
        return box(x, z + d, w, LANDING, h)
    if e == "W":
        return box(x - LANDING, z, LANDING, d, h)
    return box(x + w, z, LANDING, d, h)


def features(room):
    """Every platform and stair as (platform, stair or None, box)."""
    for p in room.get("platforms", []):
        yield p, None, plat_box(p)
        for s in p.get("stairs", []):
            yield p, s, stair_box(p, s)


def contains(b, x, z, tol=0.0):
    (cx, cz), (w, d) = b["pos"], b["size"][:2]
    return abs(x - cx) <= w / 2 + tol and abs(z - cz) <= d / 2 + tol


def stair_height(p, s, x, z):
    b = stair_box(p, s)
    (cx, cz), (w, d) = b["pos"], b["size"][:2]
    e = s["edge"]
    if e in "NS":
        t = (z - (cz - d / 2)) / d
    else:
        t = (x - (cx - w / 2)) / w
    if e in "SE":
        t = 1 - t
    return p["height"] * min(1.0, max(0.0, t))


def level_of(room, o, corners, overlap):
    """Return (floor height under o, True if o hangs over an edge or sits on stairs)."""
    spawn = o.get("kind") == "spawn_enemy"
    cs = corners(o)
    for p, s, b in features(room):
        if s is None:
            whole = (contains(b, *o["pos"]) if spawn
                     else all(contains(b, x, z, 0.03) for x, z in cs))
            if whole:
                return p["height"], False
    for p, s, b in features(room):
        if spawn:
            if contains(b, *o["pos"]):
                return 0.0, True
        elif overlap(cs, corners(b)):
            return 0.0, True
    return 0.0, False


def check(room, add, corners, overlap, door_zones):
    """Static geometry errors. door_zones is a list of (door id, polygon)."""
    plats = room.get("platforms", [])
    if room.get("elevation") is True:
        if not is_large(room):
            add("E", "ELEVATION_TOO_SMALL",
                f"elevation needs at least {LARGE_AREA:g} m² and a {LARGE_SIDE:g} m short side")
        elif not plats:
            add("E", "NO_ELEVATION", "elevation was requested but the room has no platform")
    ids = [p["id"] for p in plats]
    if len(ids) != len(set(ids)):
        add("E", "DUP_ID", "platform ids must be unique")
    width, depth = room["size"]

    def in_room(b):
        return all(-0.03 <= x <= width + 0.03 and -0.03 <= z <= depth + 0.03 for x, z in corners(b))

    for p in plats:
        pid, h = p["id"], p["height"]
        if not MIN_H <= h <= MAX_H:
            add("E", "BAD_PLATFORM", f"{pid} height {h:g} m is outside {MIN_H} to {MAX_H} m", pid + "h")
        if not in_room(plat_box(p)):
            add("E", "BAD_PLATFORM", f"{pid} leaves the room", pid + "r")
        if not p.get("stairs"):
            add("E", "BAD_PLATFORM", f"{pid} has no stairs", pid + "s")
        for n, s in enumerate(p.get("stairs", [])):
            key = f"{pid}/{n}"
            edge_len = p["rect"][2] if s["edge"] in "NS" else p["rect"][3]
            half = s.get("width", 1.2) / 2
            if half * 2 < MIN_STAIR_W:
                add("E", "BAD_PLATFORM", f"stair {key} is narrower than {MIN_STAIR_W} m", key + "w")
            if s["offset"] - half < -0.03 or s["offset"] + half > edge_len + 0.03:
                add("E", "BAD_PLATFORM", f"stair {key} does not fit on its edge", key + "o")
            if run_of(p, s) < h * MIN_RUN - 0.01:
                add("E", "BAD_PLATFORM", f"stair {key} is too steep", key + "a")
            if not in_room(stair_box(p, s)):
                add("E", "BAD_PLATFORM", f"stair {key} leaves the room", key + "r")
    parts = list(features(room))
    for i, (p, s, b) in enumerate(parts):
        for q, t, c in parts[i + 1:]:
            if overlap(corners(b), corners(c)):
                add("E", "BAD_PLATFORM", f"parts of {p['id']} and {q['id']} intersect", f"{p['id']}x{q['id']}{i}")
        for door_id, zone in door_zones:
            if overlap(zone, corners(b)):
                add("E", "DOOR_BLOCKED", f"{p['id']} or its stairs block {door_id}", door_id + "|" + p["id"])
    if plats:
        for o in room.get("objects", []):
            if o.get("kind") not in ("light", "ignore") and level_of(room, o, corners, overlap)[1]:
                add("E", "PROP_STRADDLES", f"{o['id']} hangs over a platform edge or sits on stairs", o["id"])
