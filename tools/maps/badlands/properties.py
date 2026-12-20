"""Occupied extensions within the graded apron. Drawing coordinates are metres.
Single source for the walls, room metadata, collisions, roof and navigation.
"""
from collections import defaultdict
from math import sin, cos, radians

import shapely as sh
from rooms import envelope


def frontage(use, family, index, a, b):
    """Front returns leave the centre of the surveyed path and steps clear."""
    if family == "house":
        hands = {"ranch": [(-1,), (1,), (-1,), ()],
                 "adobe": [(-1, 1), (-1,), (-1, 1), (1,)],
                 "bungalow": [(), (1,), (-1,), ()]}[use][(index // 3 + index % 3) % 4]
        hands = {61: (-1,), 62: (-1, 1), 63: ()}.get(index, hands)
    elif family == "trade":
        hands = [(-1, 1), (-1,), (1,)][index % 3] if use != "cafe" else (-1, 1)
    else:
        hands = ()
    bays = []
    for s in hands:
        inner = 1.81 if family == "house" else 1.56
        outer = a - (.04 if use != "bungalow" else .6)
        depth = 2.24 if family == "house" else (1.82 if use == "cafe" else 2.03)
        x = s*(inner+outer)/2
        bays.append(dict(x=x, width=outer-inner, depth=depth, side=s, z=b+depth))
    return bays


def extensions(d, bays, family, use, index, b, kitchen_side):
    for p in bays:
        x, w, z = p["x"], p["width"], p["z"]
        lo, hi = x-w/2, x+w/2
        house = family == "house"
        sill = 1.03 if house else .58 if use != "cafe" else .98
        head = 2.26 if house else 2.68
        d.wall("x", z, lo-.14, hi+.14, 1, [(x, w-.58, sill, head, "glass")], .28)
        for edge, side in [(lo,-1), (hi,1)]:
            lights = []
            if house and side == p["side"]:
                lights = [((b+z)/2, .83, 1.26, head, "glass")]
            d.wall("z", edge, b+.16, z-.14, side, lights, .28)
        if house and x*kitchen_side < 0:
            name = "Study"
            d.place("desk", x, z-.584, 180)
            d.place("dining_chair", x+.23, z-1.34, -12)
        elif house:
            name = "Breakfast alcove"
            d.place("bench", x, z-.54, 180)
        else:
            name = "Window seats" if use in ("cafe","laundry","office","post","barber") else "Shop window"
            d.place("bench" if name=="Window seats" else "display_case", x, z-.81, 180)
        d.room(name, use.title(), (lo,b,hi,z), "private" if house else "public")


# Role and usable grid, not a loot roll. Keep field supplies in the same
# district and spend no extra raid RNG when sockets are added or moved.
STORAGE = {
    "provisions": ("fridge","kitchen_counter","pantry_cabinet","food_box","food_cooler"),
    "health": ("bathroom_cabinet","bathroom_sink","medical_cabinet","med_cabinet",
               "medical_cart","pharma_fridge","lab_bench","medical_case"),
    "linen": ("laundry_basket","dresser","wardrobe","nightstand","trunk"),
    "personal": ("bookshelf","tv_stand","desk","radio_cabinet"),
    "service": ("tool_chest","tool_trolley","tool_box","industrial_workbench","workbench","shelf_metal","server_rack"),
    "stock": ("rack_pallet","store_shelf","display_case","checkout","metal_crate","crate","crate_mil"),
    "records": ("filing_cabinet","office_desk","guard_desk","reception_desk"),
    "issue": ("military_locker","locker","steel_locker"),
}
ROLE = {k: role for role, names in STORAGE.items() for k in names}


def sockets(p):
    """Choose a reachable face of an actual piece of furniture, once per task.
    Search trigger lives on the handle side. Only flat, reserved tops take drops.
    """
    rows = p["furniture"]
    shapes = [sh.Polygon(r) for r in p["footprints"][-len(rows):]]
    walls = []
    for axis, pos, a, b, t, low, high, *_ in p["parts"]:
        if low < 1.86 and high > .16:
            walls.append(sh.box(a,pos-t/2,b,pos+t/2) if axis=="x" else sh.box(pos-t/2,a,pos+t/2,b))
    spaces = [sh.box(*r[-5:-1]) for r in p["rooms"]]
    if "family" in p:
        spaces.append(sh.box(-p["w"]/2,-p["d"]/2,p["w"]/2,p["d"]/2))
    limits = sh.union_all(spaces)
    free = limits.difference(sh.union_all(shapes+walls).buffer(.335,quad_segs=3))
    if "family" in p:
        origin = sh.Point(0,p["d"]/2-.5)
        free = next(g for g in sh.get_parts(free) if g.covers(origin))
    groups = defaultdict(list)
    home = p.get("family") == "house"
    for i,(kind,x,z,yaw,*_) in enumerate(rows):
        surface = kind in ("dining_table","camp_table") and "family" in p
        if not surface and kind not in ROLE:
            continue
        # Bespoke landmarks may have locked evidence on the same piece.
        if any(abs(x-at[0])<.01 and abs(z-at[1])<.01 for name,at in p["points"].items()
               if name in p["containers"] or name=="reader"):
            continue
        room = next((r[0] for r in p["rooms"] if sh.box(*r[-5:-1]).covers(sh.Point(x,z))),None)
        if not room:
            continue
        if kind=="trunk":
            width,depth,height,dx,dz = .949,.556,.396,0.,0.
        else:
            (width,depth,height),(dx,dz) = envelope(kind)
        u,v = sin(radians(yaw)),cos(radians(yaw))
        group = "surface" if surface else ROLE[kind]
        if home and kind=="laundry_basket":
            if room!="Bathroom":
                continue
            group = "utility"
        if kind=="nightstand" and room.startswith("Living"):
            group = "personal"
        for offset in (0.,-.24,.24):
            if width<1 and offset:
                continue
            local_x = dx+width*offset
            local_z = dz+depth*.5
            cx,cz = x+v*local_x+u*local_z,z-u*local_x+v*local_z
            stance = sh.Point(cx+u*.64,cz+v*.64)
            if not free.covers(stance):
                continue
            if surface:
                # Table service occupies the far right corner of the dining
                # table and radio equipment the right end of a folding table.
                cx,cz = x-v*.30+u*.08,z+u*.30+v*.08
                y = .765 if kind=="dining_table" else .70
                size = [.30,.32,.26]
            else:
                y = min(height*.51,.91)
                size = [round(min(width*(.44 if offset else .82),.87),3),round(min(.92,height*.82),3),.136]
            entry = dict(index=i, role=group, room=room, at=[round(cx,4),round(y,4),round(cz,4)],
                         size=size, stand=[round(stance.x,4),round(stance.y,4)])
            rank = 0 if surface else STORAGE[ROLE[kind]].index(kind)
            groups[group].append((rank, i, entry))
            break
    chosen = []
    for role,candidates in groups.items():
        candidates.sort()
        count = 2 if len(groups)<3 and not home and role!="surface" else 1
        chosen.extend(row[-1] for row in candidates[:count])
    p["searches"] = chosen
    if not chosen:
        raise ValueError(("No physical search locations", p["name"]))
