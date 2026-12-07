"""Shared tables and helpers of the architectural catalog: socket kinds, surface finishes,
kits, generator registry and the small builders the family modules use.

Everything here is data that ends up in data/arch/catalog.json. The engine reads it: a new
socket kind or finish is a row here (or in a drop-in file under data/arch/authored/), not a
code change.
"""

# ---------------------------------------------------------------- sockets


def kind(pair, layer, match="point", **kw):
    row = {"pair": pair, "layer": layer, "match": match}
    row.update(kw)
    return row


# Rows of a pair carry the same match, tolerance and check so that either socket may be the
# host argument of ArchRules.coincident.
SOCKET_KINDS = {
    "wall_end": kind(["wall_end"], "structural", "point", tol=0.012, check="wall_end",
                     doc="end of a wall run; meets another wall_end of equal thickness and height (a post or column accepts lower walls)"),
    "support_top": kind(["support_seat"], "structural", "point", tol=0.06, check="bearing", doc="top of a column or pier"),
    "support_seat": kind(["support_top"], "structural", "point", tol=0.06, check="bearing", doc="underside of a beam end"),
    "wall_base": kind(["floor_edge"], "architectural", "line", level="equal", doc="centreline of a wall's foot; meets a floor_edge at the same level"),
    "floor_edge": kind(["wall_base", "floor_edge"], "architectural", "line", level="equal", doc="edge of a slab, stair end or landing; meets a wall_base or another floor_edge at the same level"),
    "wall_top": kind(["ceiling_edge", "ceiling_hang"], "architectural", "line", level="equal", doc="centreline of a wall's head; meets a ceiling_edge"),
    "ceiling_edge": kind(["wall_top", "ceiling_edge", "ceiling_hang"], "architectural", "line", level="equal", doc="edge of a ceiling slab at the wall head"),
    "ceiling_hang": kind(["wall_top", "ceiling_edge", "ceiling_hang"], "architectural", "line", doc="edge of a suspended or stepped ceiling that hangs below the wall head: no level check"),
    "face_base": kind(["trim_base"], "decorative", "mount", tol=0.06, check="trim", role="host", doc="floor line on a wall face"),
    "trim_base": kind(["face_base"], "decorative", "mount", tol=0.06, check="trim", role="guest", doc="back of a skirting"),
    "face_top": kind(["trim_top", "hang_top"], "decorative", "mount", tol=0.06, check="trim", role="host", doc="ceiling line on a wall face"),
    "trim_top": kind(["face_top"], "decorative", "mount", tol=0.06, check="trim", role="guest", doc="back of a cornice, top edge at the ceiling line"),
    "hang_top": kind(["face_top"], "decorative", "mount", tol=0.06, check="trim", role="guest", doc="a duct, tray or unit hung from the ceiling line against a wall"),
    "face_mid": kind(["trim_mid"], "decorative", "face", tol=0.06, check="trim", role="host",
                     doc="a wall face, anywhere along it and at any height (snap option `up` sets the height of the piece's base)"),
    "trim_mid": kind(["face_mid"], "decorative", "face", tol=0.06, check="trim", role="guest", doc="back-bottom centre of a panel, sill, unit or run mounted on a wall face"),
    "rail_seat": kind(["rail_base"], "decorative", "mount", tol=0.06, check="trim", role="host", doc="an edge of a slab, landing or stair on which a railing stands (normal points where the railing goes)"),
    "rail_base": kind(["rail_seat"], "decorative", "mount", tol=0.06, check="trim", role="guest", doc="foot of a railing"),
    "rail_end": kind(["rail_end"], "decorative", "point", tol=0.02, doc="end of a railing run: runs chain end to end"),
}

# ---------------------------------------------------------------- finishes
# A finish is a material row (family, colour, variant: all optional) plus seeded overlays.
# Overlays are flat patches 3 mm proud of the surface; `count` is per 6 m2 of wall or 12 m2
# of floor. Geometry never changes with a finish.

FINISHES = {
    "concrete": {
        "clean": {"variant": "clean"},
        "painted": {"family": "drywall", "colour": "cream", "variant": "aged"},
        "aggregate": {"colour": "light", "variant": "weathered"},
        "water_damaged": {"colour": "dark", "variant": "dirty", "overlays": [
            {"kind": "stain", "count": 3, "mat": "pbr_concrete_dark@dirty"}, {"kind": "streak", "count": 3, "mat": "pbr_concrete_dark@weathered"}]},
        "cracked": {"variant": "aged", "overlays": [{"kind": "crack", "count": 3, "mat": "pbr_steel_dark"}]},
        "repaired": {"variant": "aged", "overlays": [{"kind": "patch", "count": 2, "mat": "pbr_concrete_light"}]},
        "contaminated": {"variant": "contaminated", "overlays": [
            {"kind": "stain", "count": 3, "mat": "pbr_concrete_dark@contaminated"}, {"kind": "streak", "count": 2, "mat": "pbr_concrete_dark@contaminated"}]},
    },
    "metal": {
        "clean": {"variant": "clean"},
        "aged": {"variant": "aged"},
        "rusted": {"variant": "rusted", "overlays": [{"kind": "stain", "count": 2, "mat": "pbr_steel_dark@rusted"}, {"kind": "streak", "count": 2, "mat": "pbr_steel_dark@rusted"}]},
        "painted": {"family": "metal_painted", "colour": "grey", "variant": "aged"},
        "contaminated": {"variant": "contaminated", "overlays": [{"kind": "stain", "count": 3, "mat": "pbr_steel_dark@contaminated"}]},
    },
    "drywall": {
        "clean": {"variant": "clean"},
        "aged": {"variant": "aged"},
        "stained": {"variant": "dirty", "overlays": [{"kind": "stain", "count": 3, "mat": "pbr_drywall_grey@dirty"}, {"kind": "streak", "count": 2, "mat": "pbr_drywall_grey@dirty"}]},
        "damaged": {"variant": "damaged", "overlays": [{"kind": "crack", "count": 2, "mat": "pbr_drywall_grey@damaged"}, {"kind": "patch", "count": 1, "mat": "pbr_drywall_cream"}]},
        "contaminated": {"variant": "contaminated", "overlays": [{"kind": "stain", "count": 3, "mat": "pbr_drywall_green@contaminated"}]},
    },
    "floor": {
        "clean": {"variant": "clean"},
        "worn": {"variant": "aged"},
        "stained": {"variant": "dirty", "overlays": [{"kind": "stain", "count": 3, "mat": "pbr_concrete_dark@dirty"}]},
        "cracked": {"variant": "aged", "overlays": [{"kind": "crack", "count": 4, "mat": "pbr_steel_dark"}]},
        "contaminated": {"variant": "contaminated", "overlays": [{"kind": "stain", "count": 4, "mat": "pbr_concrete_dark@contaminated"}]},
    },
}

# ---------------------------------------------------------------- kits

KITS = {
    "shared": {"name": "Shared structural kit", "description": "The foundation of every style: columns, beams, standard floors and ceilings, structural walls, junctions, stairs and railings."},
    "medtac": {"name": "MedTac research kit", "description": "Clean industrial laboratory architecture: reinforced lab walls, glass observation, containment doors, suspended ceilings, raised floors, clinical detailing."},
    "corporate": {"name": "Corporate kit", "description": "Offices and reception: partitions, conference glazing, decorative columns, wall panelling, suspended ceilings, glass walls."},
    "industrial": {"name": "Industrial kit", "description": "Factories and maintenance: metal wall systems, reinforced structure, loading doors, exposed ceilings, catwalk stairs and service runs."},
}

GENERATORS = {
    "wall": "", "corner": "", "junction": "", "floor": "", "ceiling": "", "beam": "", "trim": "", "kit": "",
    "tee": "res://scripts/arch/gen/arch_gen_tee.gd",
    "column": "res://scripts/arch/gen/arch_gen_column.gd",
    "boxes": "res://scripts/arch/gen/arch_gen_boxes.gd",
    "extrude": "res://scripts/arch/gen/arch_gen_extrude.gd",
    "stair": "res://scripts/arch/gen/arch_gen_stair.gd",
    "railing": "res://scripts/arch/gen/arch_gen_railing.gd",
}

# ---------------------------------------------------------------- builders


def sock(sid, kind_, pos, normal, width=0.0, height=0.0, tags=None):
    s = {"id": sid, "kind": kind_, "pos": pos, "normal": normal, "width": width, "height": height}
    if tags:
        s["tags"] = tags
    return s


def kit_wall_sockets(x0, x1, thick, height, accept_lower=False):
    """Sockets of a handcrafted wall-like module whose wall runs from x0 to x1 on z = 0."""
    mid = (x0 + x1) / 2
    return [sock("start", "wall_end", [x0, 0, 0], [-1, 0, 0], thick, height),
            sock("end", "wall_end", [x1, 0, 0], [1, 0, 0], thick, height),
            sock("base_a", "wall_base", [mid, 0, 0], [0, 0, 1], x1 - x0),
            sock("base_b", "wall_base", [mid, 0, 0], [0, 0, -1], x1 - x0),
            sock("top_a", "wall_top", [mid, height, 0], [0, 0, 1], x1 - x0),
            sock("top_b", "wall_top", [mid, height, 0], [0, 0, -1], x1 - x0)]


def wall_params(length, height, thick=0.15, openings=None, **extra):
    p = {"length": length, "height": height, "height_end": 0.0, "thickness": thick, "joint_spacing": 0.0,
         "openings": openings or [], "thickness_end": 0.0, "style": "plain", "pitch": 0.0, "damage": 0.0, "variation_seed": 0, "top_profile": []}
    p.update(extra)
    return p


WALL_RANGES = {"length": [0.3, 12.0], "height": [2.4, 6.0], "height_end": [0.0, 6.0], "thickness": [0.1, 0.5], "thickness_end": [0.0, 0.5],
               "joint_spacing": [0.0, 3.0], "pitch": [0.0, 4.0], "damage": [0.0, 1.0]}


def opening(kind_="door", **kw):
    o = {"kind": kind_, "x": "c"}
    o.update(kw)
    return o
