"""
The architecture kit (Documentation/ModularSystems/ARCHITECTURE_KIT.md, priority 1).

Conventions: runs start at the origin on the wall centreline at floor level and go along +x,
the finished face towards +z. Door and window modules sit centred on their opening. Floor and
ceiling tiles hang from their minimum corner; a ceiling's origin is at ceiling height.
Corners meet runs 0.6 m from the corner point. Trim and wall fixtures are face-mounted: back
at z = 0, front towards +z, so they fit walls of any thickness.

Every builder is registered in MODULES as name -> (function, class, anchor).
"""
import math

from mathutils import Vector

W = "pbr_drywall_white"
SKIRT = "pbr_metal_painted_grey"      # as the frames, so mixed bays match and cost no extra slot
TILE = "pbr_tile_white"
PAINT = "pbr_metal_painted_grey"
PANEL = "pbr_metal_painted_beige"
HAZARD = "pbr_metal_painted_yellow"
PIPE = "pbr_metal_painted_green"
STAIN = "pbr_stainless_brushed"
STEEL = "pbr_steel_dark"
GALV = "pbr_steel_galvanised"
CONC = "pbr_concrete_grey"
CONC_D = "pbr_concrete_dark"
GLASS = "pbr_glass_clear"
GLASS_CRACKED = "pbr_glass_clear@damaged"
BOARD = "pbr_metal_painted_olive@weathered"
VINYL = "pbr_plastic_beige"
PLASTIC = "pbr_plastic_grey"
FLOOR_TILE = "pbr_tile_grey"
RUBBER = "pbr_rubber_black"

T = 0.12            # interior wall thickness, as the shell builders
H = T / 2
HEIGHTS = {"h334": 3.34, "h424": 4.24}
DOOR_H = 2.12
FRAME = 0.05        # door and window frame section
SILL, HEAD, WIN_W = 0.95, 2.35, 1.2
LEG = 0.6           # corner and junction legs
SK_H, SK_T = 0.1, 0.014

MODULES = {}


def module(name, cls="architecture", anchor="floor", **kw):
    def deco(fn):
        MODULES[name] = (lambda a: fn(a, **kw), cls, anchor)
        return fn
    return deco


def per_height(name, fn, **kw):
    for suffix, height in HEIGHTS.items():
        MODULES["%s_%s" % (name, suffix)] = (lambda a, h=height: fn(a, h, **kw), "architecture", "floor")


# ------------------------------------------------------------------ wall pieces

def skirting(a, path, mat=SKIRT, front=True, back=True):
    if front:
        a.ribbon(path, H, H + SK_T, 0.0, SK_H, mat, None, mat, bottom=False)
    if back:
        a.ribbon(path, -H - SK_T, -H, 0.0, SK_H, None, mat, mat, bottom=False)


def body(a, path, height, front=W, back=W, y0=0.0, cols=True, half=H):
    a.ribbon(path, -half, half, y0, height, front, back, back, bottom=y0 > 0)
    if cols:
        a.ribbon_cols(path, -half, half, y0, height)
    a.surface, a.pen = "concrete", 14.0


def run(width):
    return [(0.0, 0.0), (width, 0.0)]


def wall_plain(a, height, width):
    body(a, run(width), height)
    skirting(a, run(width))


def wall_wainscot(a, height, width):
    path = run(width)
    body(a, path, height)
    a.ribbon(path, H, H + 0.008, SK_H, 1.5, TILE, None, PAINT, bottom=False)
    a.ribbon(path, H, H + 0.022, 1.5, 1.55, PAINT, None, PAINT)
    skirting(a, path)


def wall_tiled(a, height, width):
    path = run(width)
    body(a, path, height)
    a.ribbon(path, H, H + 0.008, SK_H, 2.4, TILE, None, TILE, bottom=False)
    skirting(a, path)


def wall_panelled(a, height, width):
    path = run(width)
    body(a, path, height)
    top = height - 0.35
    count = max(1, round(width / 0.6))
    each = width / count
    for i in range(count):
        a.body.box(PANEL, (each * (i + 0.5), (SK_H + top) / 2, H + 0.007), (each - 0.008, top - SK_H - 0.008, 0.014), 0.004, skip="-z")
    skirting(a, path)


def wall_cladding(a, height, width):
    """Exterior wall, 0.3 thick: board-marked concrete bays over a darker plinth."""
    path = run(width)
    body(a, path, height, CONC, CONC, half=0.15)
    a.surface, a.pen = "concrete", 4.0
    a.ribbon(path, 0.15, 0.185, 0.0, 0.45, CONC_D, None, CONC_D, bottom=False)
    count = max(1, round(width / 1.2))
    each = width / count
    rows = [(0.47, 1.9), (1.92, height - 0.06)]
    for i in range(count):
        for lo, hi in rows:
            a.body.box(CONC, (each * (i + 0.5), (lo + hi) / 2, 0.162), (each - 0.024, hi - lo, 0.024), 0.006, skip="-z")


def corner(a, height, turn, wainscot=False):
    """turn +1: inside corner (finished face on the concave side); -1: outside corner."""
    path = [(-LEG, 0.0), (0.0, 0.0), (0.0, LEG * turn)]
    body(a, path, height)
    if wainscot:
        a.ribbon(path, H, H + 0.008, SK_H, 1.5, TILE, None, PAINT, bottom=False)
        a.ribbon(path, H, H + 0.022, 1.5, 1.55, PAINT, None, PAINT)
        skirting(a, path)
    else:
        skirting(a, path)


def junction(a, height):
    """A through run from -0.6 to 0.6 with a stem leaving towards -z."""
    body(a, [(-LEG, 0.0), (LEG, 0.0)], height)
    stem = [(0.0, -H), (0.0, -LEG)]
    body(a, stem, height)
    skirting(a, [(-LEG, 0.0), (LEG, 0.0)], back=False)
    edge = H + SK_T
    skirting(a, [(-LEG, 0.0), (-edge, 0.0)], front=False)
    skirting(a, [(edge, 0.0), (LEG, 0.0)], front=False)
    skirting(a, stem)


def end_cap(a, height):
    path = run(0.3)
    body(a, path, height)
    skirting(a, path)
    a.solid(PAINT, (0.309, height / 2, 0), (0.018, height, T + 0.036), 0.004, col=True)


def doorway(a, height, clear, span, double):
    half, hole = span / 2, clear / 2 + FRAME
    for s in (-1, 1):
        pier = [(-half, 0.0), (-hole, 0.0)] if s < 0 else [(hole, 0.0), (half, 0.0)]
        body(a, pier, height, cols=False)
        skirting(a, pier)
        a.col((s * (half + clear / 2) / 2, height / 2, 0), (half - clear / 2, height, T))
        a.body.box(PAINT, (s * (clear + FRAME) / 2, (DOOR_H + FRAME) / 2, 0), (FRAME, DOOR_H + FRAME, T + 0.034), 0.006, skip="-y")
    body(a, [(-hole, 0.0), (hole, 0.0)], height, y0=DOOR_H + FRAME, cols=False)
    a.col((0, (DOOR_H + height) / 2, 0), (clear, height - DOOR_H, T))
    a.solid(PAINT, (0, DOOR_H + FRAME / 2, 0), (clear, FRAME, T + 0.034), 0.006)
    a.body.box(PAINT, (0, 0.003, 0), (clear, 0.006, T + 0.034), 0.002, skip="-y")
    a.info["opening"] = dict(width=clear, height=DOOR_H, double=double)


def window(a, height, state):
    half, hole = 1.2, WIN_W / 2
    for pier in ([(-half, 0.0), (-hole, 0.0)], [(hole, 0.0), (half, 0.0)]):
        body(a, pier, height, cols=False)
    for s in (-1, 1):
        a.col((s * (half + hole) / 2, height / 2, 0), (half - hole, height, T))
    body(a, [(-hole, 0.0), (hole, 0.0)], SILL, cols=False)
    body(a, [(-hole, 0.0), (hole, 0.0)], height, y0=HEAD, cols=False)
    a.col((0, SILL / 2, 0), (WIN_W, SILL, T))
    a.col((0, (HEAD + height) / 2, 0), (WIN_W, height - HEAD, T))
    skirting(a, [(-half, 0.0), (half, 0.0)])
    # frame lining the hole, sill proud of both faces, centre mullion
    mid = (SILL + HEAD) / 2
    for x in (-hole + FRAME / 2, hole - FRAME / 2):
        a.solid(PAINT, (x, mid, 0), (FRAME, HEAD - SILL, T + 0.024), 0.005)
    for y in (SILL + FRAME / 2, HEAD - FRAME / 2):
        a.solid(PAINT, (0, y, 0), (WIN_W - 2 * FRAME, FRAME, T + 0.024), 0.005)
    a.solid(PAINT, (0, SILL - 0.012, 0), (WIN_W + 0.08, 0.028, T + 0.08), 0.006)
    a.solid(PAINT, (0, mid, 0), (0.04, HEAD - SILL - 2 * FRAME, 0.07), 0.004)
    inner_lo, inner_hi = SILL + FRAME, HEAD - FRAME
    panes = [(-hole + FRAME, -0.02), (0.02, hole - FRAME)]
    if state in ("intact", "cracked"):
        for i, (x0, x1) in enumerate(panes):
            mat = GLASS_CRACKED if state == "cracked" else GLASS
            a.body.quad(mat, [(x0, inner_lo, 0), (x1, inner_lo, 0), (x1, inner_hi, 0), (x0, inner_hi, 0)], (0, 0, 1))
        a.col((0, mid, 0), (WIN_W - 2 * FRAME, HEAD - SILL - 2 * FRAME, 0.02))
    elif state == "broken":
        # shards still held by the frame
        for x0, x1 in panes:
            w, h = x1 - x0, inner_hi - inner_lo
            for tri in ([(0, 0), (0.55, 0), (0, 0.34)], [(1, 0), (1, 0.52), (0.72, 0.04)], [(0, 1), (0.2, 0.74), (0.46, 1)],
                        [(1, 1), (0.66, 1), (1, 0.8)]):
                a.body.quad(GLASS, [(x0 + u * w, inner_lo + v * h, 0) for u, v in tri], (0, 0, 1))
    if state == "boarded":
        for y, tilt in ((1.18, 3.0), (1.62, -4.0), (2.08, 2.0)):
            a.solid(BOARD, (0.0, y, H + 0.034), (WIN_W + 0.16, 0.26, 0.012), 0.003, rot=(0, 0, tilt))
        for x in (-0.64, 0.64):
            a.solid(BOARD, (x, 1.62, H + 0.014), (0.06, 1.3, 0.03), 0.003)
        a.col((0, mid, H + 0.03), (WIN_W + 0.1, HEAD - SILL, 0.04))
    a.info["window"] = dict(width=WIN_W, sill=SILL, head=HEAD, state=state)
    a.surface, a.pen = "concrete", 14.0


def glazed(a, height):
    path = [(-1.2, 0.0), (1.2, 0.0)]
    body(a, path, SILL)
    body(a, path, height, y0=HEAD + 0.05)
    skirting(a, path)
    for x in (-1.2 + 0.025, 0.0, 1.2 - 0.025):
        a.solid(PAINT, (x, (SILL + HEAD + 0.05) / 2, 0), (0.05, HEAD + 0.05 - SILL, 0.08), 0.005)
    for x0, x1 in ((-1.15, -0.025), (0.025, 1.15)):
        a.solid(PAINT, ((x0 + x1) / 2, SILL + 0.015, 0), (x1 - x0, 0.03, 0.08), 0.004)
        a.solid(PAINT, ((x0 + x1) / 2, HEAD + 0.035, 0), (x1 - x0, 0.03, 0.08), 0.004)
        a.body.quad(GLASS, [(x0, SILL + 0.03, 0), (x1, SILL + 0.03, 0), (x1, HEAD + 0.02, 0), (x0, HEAD + 0.02, 0)], (0, 0, 1))
    a.col((0, (SILL + HEAD) / 2, 0), (2.4, HEAD - SILL + 0.05, 0.02))


for _w, _tag in ((1.2, "120"), (2.4, "240"), (1.0, "fill")):
    per_height("kit_inst_wall_plain_" + _tag, wall_plain, width=_w)
for _w, _tag in ((1.2, "120"), (2.4, "240")):
    per_height("kit_med_wall_wainscot_" + _tag, wall_wainscot, width=_w)
    per_height("kit_med_wall_tiled_" + _tag, wall_tiled, width=_w)
    per_height("kit_inst_wall_panelled_" + _tag, wall_panelled, width=_w)
    per_height("kit_ind_wall_cladding_" + _tag, wall_cladding, width=_w)
per_height("kit_inst_corner_inside_060", corner, turn=1)
per_height("kit_inst_corner_outside_060", corner, turn=-1)
per_height("kit_med_corner_inside_060", corner, turn=1, wainscot=True)
per_height("kit_med_corner_outside_060", corner, turn=-1, wainscot=True)
per_height("kit_inst_junction_tee_120", junction)
per_height("kit_inst_wall_end_030", end_cap)
per_height("kit_inst_doorway_single_240", doorway, clear=1.55, span=2.4, double=False)
per_height("kit_inst_doorway_double_360", doorway, clear=2.4, span=3.6, double=True)
for _state in ("intact", "cracked", "broken", "boarded"):
    per_height("kit_inst_window_%s_240" % _state, window, state=_state)
per_height("kit_inst_partition_glazed_240", glazed)


# ------------------------------------------------------------------ door leaves
# Origin on the hinge at floor level, spanning +x, as the game's Door node.

def leaf(a, style, width=1.53):
    h, t = DOOR_H - 0.015, 0.045
    body_mat = {"solid": PANEL, "glazed": PANEL, "security": "pbr_metal_painted_grey@aged", "airlock": STAIN}[style]
    if style in ("solid", "security"):
        a.solid(body_mat, (width / 2 + 0.005, h / 2 + 0.008, 0), (width, h, t), 0.006)
    else:
        lo, hi, side = (1.15, 1.85, 0.42) if style == "glazed" else (0.35, 1.9, 0.14)
        a.solid(body_mat, (width / 2 + 0.005, lo / 2 + 0.008, 0), (width, lo, t), 0.006)
        a.solid(body_mat, (width / 2 + 0.005, (hi + h) / 2 + 0.008, 0), (width, h - hi, t), 0.006)
        for x in (side / 2, width - side / 2):
            a.solid(body_mat, (x + 0.005, (lo + hi) / 2 + 0.008, 0), (side, hi - lo, t), 0.006)
        a.body.quad(GLASS, [(side, lo, 0), (width - side + 0.01, lo, 0), (width - side + 0.01, hi + 0.016, 0), (side, hi + 0.016, 0)], (0, 0, 1))
    if style == "airlock":
        for x in (0.0225, width - 0.0125):
            a.solid(RUBBER, (x, h / 2 + 0.008, 0), (0.03, h - 0.02, t + 0.012), 0.004)
    else:
        for s in (-1, 1):
            a.solid(STAIN, (width / 2 + 0.005, 0.17, s * (t / 2 + 0.001)), (width - 0.08, 0.26, 0.003))
    for s in (-1, 1):
        z = s * (t / 2 + 0.035)
        a.body.tube(STAIN, (width - 0.2, 1.0, z), (width - 0.06, 1.0, z), 0.011, sides=8)
        a.body.tube(STAIN, (width - 0.07, 1.0, s * t / 2), (width - 0.07, 1.0, z), 0.014, sides=8)
        if style == "security":
            a.solid(STAIN, (width - 0.13, 1.24, s * (t / 2 + 0.012)), (0.09, 0.14, 0.026), 0.004)
    a.col((width / 2, h / 2, 0), (width, h, t))
    a.surface, a.pen = "metal", 28.0
    a.info["projection"] = "uv"        # a leaf moves, so its texture must move with it


for _style in ("solid", "glazed", "security", "airlock"):
    module("kit_inst_doorleaf_%s_155" % _style, style=_style)(leaf)


# ------------------------------------------------------------------ floors (origin: minimum corner, top at y = 0)

def slab(a, mat, size):
    a.solid(mat, (size / 2, -0.03, size / 2), (size, 0.06, size), col=True)
    a.surface, a.pen = "concrete", 4.0


for _name, _mat in (("tile", FLOOR_TILE), ("vinyl", VINYL), ("concrete", CONC_D)):
    for _s, _tag in ((2.4, "240"), (1.2, "120")):
        module("kit_inst_floor_%s_%s" % (_name, _tag), mat=_mat, size=_s)(slab)


module("kit_inst_floor_tile_060", mat=FLOOR_TILE, size=0.6)(slab)


@module("kit_ind_floor_grating_120")
def grating(a):
    a.solid(CONC_D, (0.6, -0.055, 0.6), (1.2, 0.01, 1.2))
    for x in (0.02, 1.18):
        a.solid(STEEL, (x, -0.025, 0.6), (0.04, 0.05, 1.2), 0.004)
    for z in (0.02, 0.6, 1.18):
        a.solid(STEEL, (0.6, -0.03, z), (1.12, 0.04, 0.04), 0.004)
    for i in range(18):
        a.solid(GALV, (0.07 + i * 0.0624, -0.0125, 0.6), (0.012, 0.025, 1.14))
    a.col((0.6, -0.03, 0.6), (1.2, 0.06, 1.2))


@module("kit_inst_floor_raised_120")
def raised(a):
    a.solid(STEEL, (0.6, -0.05, 0.6), (1.2, 0.02, 1.2))
    for i in range(2):
        for j in range(2):
            a.solid(PLASTIC, (0.3 + i * 0.6, -0.02, 0.3 + j * 0.6), (0.594, 0.04, 0.594), 0.004)
    a.col((0.6, -0.03, 0.6), (1.2, 0.06, 1.2))


@module("kit_med_floor_drain_060")
def drain(a):
    a.solid(STEEL, (0.3, -0.045, 0.3), (0.6, 0.03, 0.6))
    for x, z, sx, sz in ((0.09, 0.3, 0.18, 0.6), (0.51, 0.3, 0.18, 0.6), (0.3, 0.09, 0.24, 0.18), (0.3, 0.51, 0.24, 0.18)):
        a.solid(FLOOR_TILE, (x, -0.015, z), (sx, 0.03, sz))
    for i in range(6):
        a.solid(STAIN, (0.3, -0.008, 0.2 + i * 0.04), (0.24, 0.012, 0.014), 0.002)
    a.solid(STAIN, (0.19, -0.02, 0.3), (0.02, 0.022, 0.24))
    a.solid(STAIN, (0.41, -0.02, 0.3), (0.02, 0.022, 0.24))
    a.col((0.3, -0.03, 0.3), (0.6, 0.06, 0.6))


@module("kit_inst_threshold_155", anchor="floor")
def threshold(a):
    a.body.extrude(STAIN, [(-0.07, 0.0), (0.07, 0.0), (0.045, 0.008), (-0.045, 0.008)], 1.55, axis="x")


# ------------------------------------------------------------------ ceilings (origin: minimum corner at ceiling height)

def grid_ceiling(a, state):
    if state == "full":
        # Phase 6: the whole cell is seen from below only, so one tile slab and ten continuous
        # rails (the x rails 2 mm thinner, so no two faces share a plane) read the same as 16
        # tiles and 25 rail pieces at about a quarter of the triangles; a cell holds 1,000+ per
        # building and was the largest single cost of a migrated room.
        for i in range(5):
            z = min(max(i * 0.6, 0.0125), 2.3875)
            a.solid(PAINT, (1.2, 0.015, z), (2.4, 0.03, 0.025))
            x = min(max(i * 0.6, 0.0125), 2.3875)
            a.solid(PAINT, (x, 0.015, 1.2), (0.025, 0.026, 2.4))
        a.solid(W, (1.2, 0.014, 1.2), (2.396, 0.014, 2.396))
        a.col((1.2, 0.02, 1.2), (2.4, 0.04, 2.4))
        a.surface, a.pen = "concrete", 2.0
        return
    gone = [(1, 1), (2, 1), (3, 3)]
    # continuous rails (the x rails 2 mm thinner), then the tiles that are still in
    for i in range(5):
        z = min(max(i * 0.6, 0.0125), 2.3875)
        a.solid(PAINT, (1.2, 0.015, z), (2.4, 0.03, 0.025))
        x = min(max(i * 0.6, 0.0125), 2.3875)
        a.solid(PAINT, (x, 0.015, 1.2), (0.025, 0.026, 2.4))
    for i in range(4):
        for j in range(4):
            if (i, j) in gone:
                continue
            mat = "pbr_drywall_white@dirty" if (i + j) % 3 == 0 else W
            a.solid(mat, (0.3 + i * 0.6, 0.014, 0.3 + j * 0.6), (0.581, 0.014, 0.581))
    if state == "gaps":
        # one tile hangs by an edge
        a.solid(W, (1.5, -0.2, 0.93), (0.57, 0.012, 0.57), 0.003, rot=(48, 0, 0))
    a.col((1.2, 0.02, 1.2), (2.4, 0.04, 2.4))
    a.surface, a.pen = "concrete", 2.0


module("kit_inst_ceiling_grid_240", anchor="ceiling", state="full")(grid_ceiling)
module("kit_inst_ceiling_broken_240", anchor="ceiling", state="gaps")(grid_ceiling)


@module("kit_ind_ceiling_slab_240", anchor="ceiling")
def exposed(a):
    a.solid(CONC, (1.2, 0.075, 1.2), (2.4, 0.15, 2.4), col=True)
    a.solid(CONC, (1.2, -0.17, 1.2), (2.4, 0.34, 0.3), 0.02, col=True)
    a.surface, a.pen = "concrete", 0.0


@module("kit_inst_ceiling_bulkhead_240", anchor="ceiling")
def bulkhead(a):
    a.solid(W, (1.2, -0.2, 0.3), (2.4, 0.4, 0.6), 0.008, col=True)
    a.solid(PAINT, (1.2, -0.39, 0.608), (2.4, 0.03, 0.016), 0.003)


# ------------------------------------------------------------------ columns and beams

def column_concrete(a, height):
    a.solid(CONC, (0, height / 2, 0), (0.4, height - 0.012, 0.4), 0.018)
    a.col((0, height / 2, 0), (0.4, height, 0.4))
    a.solid(CONC_D, (0, 0.08, 0), (0.46, 0.16, 0.46), 0.012)
    a.solid(CONC_D, (0, height - 0.06, 0), (0.5, 0.12, 0.5), 0.012)
    a.surface, a.pen = "concrete", 0.0


def column_steel(a, height):
    for s in (-1, 1):
        a.solid(STEEL, (0, height / 2, s * 0.115), (0.22, height, 0.02), 0.004)
    a.solid(STEEL, (0, height / 2, 0), (0.014, height, 0.21))
    for y in (0.01, height - 0.01):
        a.solid(STEEL, (0, y, 0), (0.36, 0.02, 0.36), 0.004)
    for sx in (-1, 1):
        for sz in (-1, 1):
            a.body.tube(GALV, (sx * 0.14, 0.02, sz * 0.14), (sx * 0.14, 0.05, sz * 0.14), 0.018, sides=6)
    a.solid(HAZARD, (0, 0.5, 0.127), (0.224, 0.9, 0.004))
    a.col((0, height / 2, 0), (0.26, height, 0.26))


per_height("kit_ind_column_concrete_040", column_concrete)
per_height("kit_ind_column_steel_025", column_steel)


@module("kit_ind_beam_steel_240", anchor="ceiling")
def beam(a):
    for y in (-0.008, -0.232):
        a.solid(STEEL, (1.2, y, 0), (2.4, 0.016, 0.16), 0.003)
    a.solid(STEEL, (1.2, -0.12, 0), (2.4, 0.208, 0.012))
    for x in (0.6, 1.8):
        for s in (-1, 1):
            a.solid(STEEL, (x, -0.12, s * 0.037), (0.01, 0.208, 0.062))
    a.col((1.2, -0.12, 0), (2.4, 0.24, 0.16))


@module("kit_ind_bracket_030", anchor="wall")
def bracket(a):
    a.solid(STEEL, (0, 0.15, 0.006), (0.08, 0.3, 0.012), 0.003)
    a.solid(STEEL, (0, 0.29, 0.15), (0.06, 0.02, 0.3), 0.003)
    a.body.tube(STEEL, (0, 0.03, 0.012), (0, 0.28, 0.26), 0.012, sides=8)


# ------------------------------------------------------------------ trim (face-mounted, run along +x)

def rail(a, mat, y, h, d, width=2.4, ch=0.006):
    a.solid(mat, (width / 2, y + h / 2, d / 2), (width, h, d), ch)


@module("kit_inst_trim_skirting_240", anchor="wall")
def trim_skirting(a):
    rail(a, RUBBER, 0.0, 0.1, 0.014, ch=0.004)


@module("kit_inst_trim_chairrail_240", anchor="wall")
def trim_chair(a):
    rail(a, PANEL, 0.9, 0.12, 0.022)


@module("kit_med_trim_crashrail_240", anchor="wall")
def trim_crash(a):
    for x in (0.15, 1.2, 2.25):
        a.solid(STAIN, (x, 0.9, 0.027), (0.04, 0.05, 0.054), 0.004)
    rail(a, STAIN, 0.855, 0.09, 0.016, ch=0.003)
    a.body.tube(RUBBER, (0, 0.9, 0.058), (2.4, 0.9, 0.058), 0.026, sides=8)


@module("kit_inst_trim_cornice_240", anchor="wall")
def trim_cornice(a):
    """Ceiling edge: origin at ceiling height."""
    a.solid(PAINT, (1.2, -0.05, 0.006), (2.4, 0.1, 0.012), 0.003)
    a.solid(PAINT, (1.2, -0.006, 0.05), (2.4, 0.012, 0.076), 0.003)


@module("kit_med_trim_kickplate_155", anchor="wall")
def trim_kick(a):
    rail(a, STAIN, 0.0, 0.3, 0.004, 1.55, ch=0.001)


@module("kit_med_trim_cornerguard_120", anchor="wall")
def trim_guard(a):
    """Origin on the outside corner of two wall faces; the faces run -x (facing +z) and -z (facing +x)."""
    a.solid(STAIN, (-0.025, 0.6, 0.002), (0.054, 1.2, 0.004), 0.001)
    a.solid(STAIN, (0.002, 0.6, -0.025), (0.004, 1.2, 0.05), 0.001)


# ------------------------------------------------------------------ services (origin on the centreline, run along +x)

def flange(a, x, r, along=(1, 0, 0)):
    d = Vector(along) * 0.014
    p = Vector((x, 0, 0)) if not isinstance(x, Vector) else x
    a.body.tube(STEEL, p - d, p + d, r + 0.022, sides=12, ch=0.004)


@module("kit_ind_pipe_straight_240", anchor="wall")
def pipe_straight(a):
    a.body.tube(PIPE, (0, 0, 0), (2.4, 0, 0), 0.05, sides=12, caps="")
    for x in (0.014, 1.2, 2.386):
        flange(a, x, 0.05)
    a.col((1.2, 0, 0), (2.4, 0.1, 0.1))


@module("kit_ind_pipe_elbow_030", anchor="wall")
def pipe_elbow(a):
    """In along +x from the origin, out along +z at (0.3, 0, 0.3)."""
    pts = [Vector((0, 0, 0)), Vector((0.12, 0, 0))]
    for i in range(1, 7):
        t = math.radians(i * 15)
        pts.append(Vector((0.12 + 0.18 * math.sin(t), 0, 0.18 - 0.18 * math.cos(t))))
    pts.append(Vector((0.3, 0, 0.3)))
    for i in range(len(pts) - 1):
        a.body.tube(PIPE, pts[i], pts[i + 1], 0.05, sides=12, caps="")
    flange(a, 0.014, 0.05)
    flange(a, Vector((0.3, 0, 0.286)), 0.05, (0, 0, 1))


@module("kit_ind_pipe_tee_030", anchor="wall")
def pipe_tee(a):
    a.body.tube(PIPE, (0, 0, 0), (0.3, 0, 0), 0.05, sides=12, caps="")
    a.body.tube(PIPE, (0.15, 0, 0.02), (0.15, 0, 0.2), 0.05, sides=12, caps="")
    flange(a, 0.014, 0.05)
    flange(a, 0.286, 0.05)
    flange(a, Vector((0.15, 0, 0.186)), 0.05, (0, 0, 1))


@module("kit_ind_pipe_valve_030", anchor="wall")
def pipe_valve(a):
    a.body.tube(PIPE, (0, 0, 0), (0.3, 0, 0), 0.05, sides=12, caps="")
    for x in (0.014, 0.286):
        flange(a, x, 0.05)
    a.body.tube(STEEL, (0.08, 0, 0), (0.22, 0, 0), 0.072, sides=12, ch=0.012)
    a.body.tube(STEEL, (0.15, 0.05, 0), (0.15, 0.17, 0), 0.016, sides=8)
    ring = [Vector((0.15 + 0.07 * math.cos(i * math.tau / 12), 0.17, 0.07 * math.sin(i * math.tau / 12))) for i in range(13)]
    for i in range(12):
        a.body.tube(HAZARD, ring[i], ring[i + 1], 0.008, sides=6, caps="")
    for i in range(0, 12, 3):
        a.body.tube(HAZARD, (0.15, 0.17, 0), ring[i], 0.006, sides=6)


@module("kit_ind_pipe_hanger_015", anchor="ceiling")
def hanger(a):
    """Origin on the pipe centreline; the rod reaches a ceiling 0.15 m above."""
    a.body.tube(GALV, (0, 0.055, 0), (0, 0.15, 0), 0.006, sides=6)
    a.solid(GALV, (0, 0.146, 0), (0.06, 0.008, 0.06))
    ring = [Vector((0, 0.058 * math.cos(i * math.tau / 12), 0.058 * math.sin(i * math.tau / 12))) for i in range(13)]
    for i in range(12):
        a.body.tube(GALV, ring[i], ring[i + 1], 0.006, sides=6, caps="")


@module("kit_ind_pipe_sleeve_000", anchor="wall")
def sleeve(a):
    """Where a run passes through a wall: collar facing +x."""
    a.body.tube(STEEL, (0, 0, 0), (0.025, 0, 0), 0.095, sides=12, ch=0.005)
    a.body.tube(PIPE, (0.02, 0, 0), (0.08, 0, 0), 0.05, sides=12, caps="b")


def duct_flange(a, x):
    for y, z, sy, sz in ((0.158, 0, 0.016, 0.432), (-0.158, 0, 0.016, 0.432), (0, 0.208, 0.3, 0.016), (0, -0.208, 0.3, 0.016)):
        a.solid(GALV, (x, y, z), (0.03, sy, sz), 0.003)


@module("kit_ind_duct_straight_240", anchor="ceiling")
def duct_straight(a):
    a.solid(GALV, (1.2, 0, 0), (2.4, 0.3, 0.4), 0.008, col=True)
    for x in (0.015, 0.8, 1.6, 2.385):
        duct_flange(a, x)


@module("kit_ind_duct_elbow_060", anchor="ceiling")
def duct_elbow(a):
    """In along +x, out along +z at (0.4, 0, 0.6)."""
    a.body.box(GALV, (0.3, 0, 0), (0.6, 0.3, 0.4), 0.008)
    a.body.box(GALV, (0.4, 0, 0.4), (0.4, 0.298, 0.4), 0.008)
    duct_flange(a, 0.015)
    with a.body.at((0.4, 0, 0.585), (0, -90, 0)):
        duct_flange(a, 0.0)
    a.col((0.3, 0, 0), (0.6, 0.3, 0.4))
    a.col((0.4, 0, 0.4), (0.4, 0.3, 0.4))


@module("kit_ind_duct_diffuser_060", anchor="ceiling")
def diffuser(a):
    """Origin at ceiling height, centred."""
    a.solid(PAINT, (0, -0.008, 0), (0.58, 0.016, 0.58), 0.004)
    for i, s in enumerate((0.44, 0.32, 0.2, 0.09)):
        y = -0.02 - i * 0.006
        for x, z, sx, sz in ((0, s / 2, s, 0.025), (0, -s / 2, s, 0.025), (s / 2, 0, 0.025, s - 0.025), (-s / 2, 0, 0.025, s - 0.025)):
            a.solid(GALV, (x, y, z), (sx, 0.012 + i * 0.012, sz), 0.002)


@module("kit_ind_duct_grille_060", anchor="wall")
def grille(a):
    a.solid(STEEL, (0, 0.15, 0.004), (0.56, 0.28, 0.008), skip="-z")
    for x in (-0.29, 0.29):
        a.solid(PAINT, (x, 0.15, 0.012), (0.025, 0.3, 0.024), 0.004)
    for y in (0.0125, 0.2875):
        a.solid(PAINT, (0, y, 0.012), (0.555, 0.025, 0.024), 0.004)
    for i in range(8):
        a.solid(PAINT, (0, 0.045 + i * 0.03, 0.014), (0.556, 0.006, 0.018), rot=(28, 0, 0))


@module("kit_inst_conduit_240", anchor="wall")
def conduit(a):
    """Face-mounted: two conduits clipped to the wall."""
    for y in (0.0, 0.07):
        a.body.tube(GALV, (0, y, 0.03), (2.4, y, 0.03), 0.016, sides=8, caps="ab")
    for x in (0.2, 0.8, 1.4, 2.0):
        a.solid(STEEL, (x, 0.035, 0.008), (0.03, 0.13, 0.016), 0.002)


@module("kit_inst_cabletray_240", anchor="ceiling")
def tray(a):
    for z in (-0.15, 0.15):
        a.solid(GALV, (1.2, 0.03, z), (2.4, 0.06, 0.008))
    for i in range(12):
        a.solid(GALV, (0.1 + i * 0.2, 0.006, 0), (0.025, 0.012, 0.292))
    for z, r, mat in ((-0.08, 0.014, RUBBER), (-0.03, 0.01, RUBBER), (0.07, 0.018, RUBBER)):
        a.body.tube(mat, (0, 0.012 + r, z), (2.4, 0.012 + r, z), r, sides=12)


@module("kit_inst_junctionbox_015", anchor="wall")
def junction_box(a):
    a.solid(PAINT, (0, 0.075, 0.03), (0.15, 0.15, 0.06), 0.01)
    a.solid(STEEL, (0, 0.075, 0.063), (0.12, 0.12, 0.008), 0.002)
    for x in (-0.045, 0.045):
        for y in (0.03, 0.12):
            a.body.tube(PAINT, (x, y, 0.064), (x, y, 0.07), 0.007, sides=6, caps="b")


@module("kit_inst_switch_009", anchor="wall")
def switch(a):
    a.solid("pbr_plastic_white", (0, 0.045, 0.006), (0.09, 0.09, 0.012), 0.003)
    a.solid("pbr_plastic_grey", (0, 0.045, 0.015), (0.03, 0.05, 0.008), 0.002, rot=(7, 0, 0))


@module("kit_inst_socket_009", anchor="wall")
def socket(a):
    a.solid("pbr_plastic_white", (0, 0.045, 0.006), (0.14, 0.09, 0.012), 0.003)
    for x in (-0.032, 0.032):
        a.body.tube("pbr_plastic_black", (x, 0.045, 0.01), (x, 0.045, 0.014), 0.022, sides=8, caps="b")


# ------------------------------------------------------------------ light fixtures

@module("kit_inst_light_panel_060", anchor="ceiling")
def light_panel(a):
    """Recessed in a ceiling grid; origin at ceiling height, centred."""
    for x, z, sx, sz in ((0, 0.272, 0.574, 0.03), (0, -0.272, 0.574, 0.03), (0.272, 0, 0.03, 0.514), (-0.272, 0, 0.03, 0.514)):
        a.solid(PAINT, (x, -0.005, z), (sx, 0.014, sz), 0.003)
    a.solid("light_panel", (0, -0.001, 0), (0.514, 0.006, 0.514))
    a.lamp((0, -0.12, 0), "eef4ff", 1.4, 6.0)


@module("kit_ind_light_batten_120", anchor="ceiling")
def light_batten(a):
    a.solid(PAINT, (0, -0.035, 0), (1.22, 0.07, 0.16), 0.012)
    for z in (-0.04, 0.04):
        a.body.tube("light_panel", (-0.57, -0.085, z), (0.57, -0.085, z), 0.017, sides=8)
    for x in (-0.585, 0.585):
        a.solid(PAINT, (x, -0.087, 0), (0.035, 0.04, 0.13), 0.004)
    a.lamp((0, -0.22, 0), "e6f0ff", 1.8, 7.0)


@module("kit_ind_light_caged_025", anchor="wall")
def light_caged(a):
    a.body.tube(STEEL, (0, 0.12, 0), (0, 0.12, 0.035), 0.085, sides=12, ch=0.006)
    a.body.tube("light_warm", (0, 0.12, 0.03), (0, 0.12, 0.12), 0.045, 0.03, sides=12, caps="b")
    for i in range(4):
        t = math.radians(45 + i * 90)
        x, y = 0.068 * math.cos(t), 0.068 * math.sin(t)
        a.body.path(STEEL, [(x, 0.12 + y, 0.03), (x, 0.12 + y, 0.11), (x * 0.4, 0.12 + y * 0.4, 0.145), (0, 0.12, 0.15)], 0.0045)
    a.lamp((0, 0.12, 0.16), "ffc98a", 1.2, 5.0)


@module("kit_inst_light_emergency_030", anchor="wall")
def light_emergency(a):
    a.solid("pbr_plastic_white", (0, 0.06, 0.035), (0.3, 0.12, 0.07), 0.016)
    for x in (-0.08, 0.08):
        a.body.tube("light_amber", (x, 0.065, 0.064), (x, 0.065, 0.082), 0.03, 0.024, sides=8, caps="b")
    a.lamp((0, 0.06, 0.14), "ffb050", 0.5, 3.5)
