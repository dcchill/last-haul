"""
The Collector, the Terminal's scav boss, built headless in Blender on the scav kit (build_scavs.py).

  blender -b --factory-startup -P tools/scavs/build_collector.py -- [--out assets/scavs]
          [--preview <dir>] [--blend <dir>] [--seed 1]

Boss rules (lowpoly-humans-godot): one skeleton scaled evenly to 1.95 m, width added through the mesh
only, one signature feature readable at 30 m (the green skull mask, with the big olive pack behind it),
dark clothing, and an "Accent" material used only on the mask, the skull patch and the pack's emblem.
Exports Body, Headgear, Vest and Backpack as skinned meshes sharing one armature, with Head_Point and
Hand_R_Point, exactly like the other scavs, so ScavModel and its weapon IK drive him unchanged.

collectors_pack() is also used by tools/props/blender/collectors_pack.py for the loose item.
"""
import importlib.util
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("build_scavs", os.path.join(HERE, "build_scavs.py"))
bs = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(bs)
V, rgb, darker, mixed, camo = bs.V, bs.rgb, bs.darker, bs.mixed, bs.camo

bs.MATERIALS = ["Skin", "Cloth", "Gear", "Boots", "Accent"]
# The balaclava's lower-face cloth is hidden under the skull mask: keep two rows of it, sunk inside the head,
# so the neck still closes and no triangles go on what cannot be seen.
bs.MASK = [[(x * 0.7, y * 0.7, z) for x, y, z in row] for row in (bs.MASK[0], bs.MASK[1])]
HEIGHT = 1.95
BULK = 0.018
TRI_BUDGET = (2500, 4000)

MASK_GREEN = [rgb("6a7d48"), rgb("788b55"), rgb("586a3a"), rgb("70824d")]
BONE = rgb("b7b79a")
DARK = rgb("141311")


def head_row(z):
    """Front half of the head at height z: [(x, y)] from the centre line out to the ear line."""
    rows = bs.HEAD
    for (za, ra), (zb, rb) in zip(rows, rows[1:]):
        if za <= z <= zb:
            t = (z - za) / (zb - za)
            return [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for a, b in zip(ra[:5], rb[:5])]
    return [(p[0], p[1]) for p in (rows[0][1] if z < rows[0][0] else rows[-1][1])[:5]]


def face_y(z, x):
    """Y of the face surface at height z and sideways offset x."""
    pts = head_row(z)
    x = abs(x)
    for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
        if xa <= x <= xb and xb > xa:
            return ya + (yb - ya) * (x - xa) / (xb - xa)
    return pts[-1][1]


def mask_band(m, zs, out, col, thick=0.006):
    """A band of face plate: each row is a closed thin ring (outer arc there, inner arc back), so the
    solid is valid however short the arc is."""
    loops = []
    for z in zs:
        pts = head_row(z)
        outer, inner = [], []
        for x, y in pts:
            n = V(x, y - 0.004, 0)
            n = n.normalized() if n.length > 1e-4 else V(0, -1, 0)
            outer.append(V(x, y, z) + n * out)
            inner.append(V(x, y, z) + n * (out - thick))
        arc = lambda a, side: [V(side * p.x, p.y, p.z) for p in a]
        ring = arc(outer, -1)[::-1][:-1] + arc(outer, 1) + arc(inner, 1)[::-1][:-1] + arc(inner, -1)[1:]
        loops.append(ring)
    m.loops("Headgear", "Accent", loops, "Head", col)


def skull_mask(m):
    """A green skull face: jaw with vertical teeth, a bridge, heavy angled brows, and open eyes."""
    col = mixed(m, MASK_GREEN)
    mask_band(m, [0.862, 0.884, 0.912, 0.932], 0.0045, col)          # nose to chin
    mask_band(m, [0.960, 0.982, 0.999], 0.0045, darker(col, 0.92))   # brow and forehead
    m.box("Headgear", "Accent", V(0, face_y(0.945, 0) - 0.0075, 0.9455), (0.024, 0.008, 0.034), "Head", darker(col, 0.9),
          chamfer=0.002)                                                    # bridge between the bands
    for sd in (1, -1):
        m.box("Headgear", "Accent", V(sd * 0.020, face_y(0.963, 0.02) - 0.0075, 0.9635), (0.034, 0.009, 0.014), "Head",
              darker(col, 0.72), rot=(0, 0, sd * 22), chamfer=0.002)       # angry brow
    # long vertical teeth down the lower face, bone slats over a dark mouth, as on the sheet
    m.box("Headgear", "Gear", V(0, face_y(0.893, 0) - 0.0060, 0.893), (0.056, 0.003, 0.044), "Head", DARK)
    for x in (-0.020, -0.012, -0.004, 0.004, 0.012, 0.020):
        h = 0.046 - abs(x) * 0.8
        m.box("Headgear", "Accent", V(x, face_y(0.893, x) - 0.0095, 0.893), (0.0062, 0.004, h), "Head", BONE,
              rot=(0, 0, -x * 120))
    # cheekbones under the sockets and temple plates outside them: the eye gap reads as two angled sockets
    for sd in (1, -1):
        m.box("Headgear", "Accent", V(sd * 0.036, face_y(0.940, 0.036) - 0.0075, 0.938), (0.026, 0.008, 0.012), "Head",
              darker(col, 0.85), rot=(0, 0, sd * -14), chamfer=0.002)
        m.box("Headgear", "Accent", V(sd * 0.050, face_y(0.950, 0.05) - 0.0065, 0.952), (0.012, 0.008, 0.030), "Head",
              darker(col, 0.95), chamfer=0.002)
    m.box("Headgear", "Gear", V(0, face_y(0.925, 0) - 0.0115, 0.9235), (0.012, 0.004, 0.026), "Head", DARK,
          taper=0.6)                                                        # nose slit


def headset(m):
    cup = rgb("1d1d1f")
    for sd in (1, -1):
        m.box("Headgear", "Gear", V(sd * 0.0555, 0.004, 0.936), (0.026, 0.042, 0.052), "Head", cup, chamfer=0.006)
        m.box("Headgear", "Gear", V(sd * 0.0580, 0.004, 0.936), (0.006, 0.030, 0.038), "Head", rgb("2b2b2d"))
    pts = [V(0.054, 0.004, 0.958), V(0.052, 0.003, 0.995), V(0.030, 0.002, 1.020), V(0.0, 0.001, 1.026),
           V(-0.030, 0.002, 1.020), V(-0.052, 0.003, 0.995), V(-0.054, 0.004, 0.958)]
    m.sweep("Headgear", "Gear", pts, 0.012, 0.007, "Head", cup, side=V(0, 1, 0))
    m.prism("Headgear", "Gear", V(-0.060, 0.0, 0.925), V(-0.046, -0.050, 0.902), 0.0035, 0.0035, "Head", cup, sides=4)
    m.box("Headgear", "Gear", V(-0.044, -0.054, 0.9015), (0.012, 0.012, 0.010), "Head", rgb("2b2b2d"), chamfer=0.002)


def skull_patch(m, sd, bulk):
    a, e = bs.mirrored(bs.SHOULDER, sd), bs.mirrored(bs.ELBOW, sd)
    d = (e - a).normalized()
    out = V(sd, 0, 0) - d * (d.x * sd)
    out.normalize()
    rot = d.rotation_difference(V(0, 0, -1)).inverted().to_matrix()
    bone = "UpperArm" + bs.sfx(sd)
    c = a.lerp(e, 0.42) + out * (0.0345 + bulk * 0.5)

    def at(ly, lz):
        return c + rot @ V(0.006, ly, lz)
    m.box("Body", "Cloth", c, (0.010, 0.034, 0.040), bone, rgb("1f211b"), rot=rot)
    m.box("Body", "Accent", at(0, -0.006), (0.004, 0.028, 0.018), bone, rgb("8b8f74"), rot=rot)
    m.box("Body", "Accent", at(0, 0.006), (0.004, 0.020, 0.008), bone, rgb("8b8f74"), rot=rot)
    for ly in (-0.007, 0.007):
        m.box("Body", "Gear", at(ly, -0.008), (0.0055, 0.008, 0.008), bone, DARK, rot=rot)
    for ly, h in ((-0.009, 0.012), (0.0, 0.009), (0.009, 0.014)):
        m.box("Body", "Accent", at(ly, 0.0135 + (0.008 - h / 2) * 0.0), (0.004, 0.004, h), bone, rgb("8b8f74"), rot=rot)


def radio(m, sd, bulk):
    """Handheld on the plate-carrier shoulder, antenna up past the ear."""
    x = sd * 0.060
    y = bs.front_y(0.775, bulk, 0.020)
    m.box("Vest", "Gear", V(x, y - 0.006, 0.752), (0.034, 0.026, 0.074), "Chest", rgb("23252a"), chamfer=0.005)
    m.box("Vest", "Gear", V(x, y - 0.0205, 0.765), (0.022, 0.003, 0.026), "Chest", rgb("3d4a3a"))
    m.prism("Vest", "Gear", V(x + sd * 0.010, y - 0.006, 0.788), V(x + sd * 0.012, y + 0.014, 0.905), 0.004, 0.0025,
            "Chest", rgb("151515"), sides=4)


def collectors_pack(m, s, bulk, width=0.214, depth=0.112, bottom=0.572, top=0.858, vest_gap=0.030, straps=True):
    """The Collector's Pack: olive camo, skull emblem on the flap, MOLLE straps, canteen pouch, mat roll,
    tube frame. Authored behind the wearer (Y+); returns (y of the back panel, y of the centre line)."""
    y0 = bs.back_y(0.72, bulk, vest_gap * 0.35)
    cy, yo = y0 + depth / 2, y0 + depth
    cam = camo(m, [rgb("3b4829"), rgb("4a5a34"), rgb("2d371f"), rgb("56603c")], 36.0)
    webbing, strap = rgb("4e4a36"), rgb("57523c")
    tube = rgb("25282a")
    mid = (bottom + top) / 2
    B = lambda *a, **k: m.box("Backpack", *a, **k)
    B("Gear", V(0, cy, mid), (width, depth, top - bottom), "Chest", cam, chamfer=0.016)
    B("Gear", V(0, cy + 0.004, top - 0.020), (width * 0.97, depth * 1.02, 0.046), "Chest", darker(cam, 1.08), chamfer=0.012)  # lid
    B("Gear", V(0, yo + 0.004, top - 0.075), (width * 0.93, 0.014, 0.100), "Chest", darker(cam, 1.1), taper=0.97)         # flap
    B("Gear", V(0, yo + 0.010, bottom + 0.078), (width * 0.76, 0.024, 0.116), "Chest", darker(cam, 0.84))  # lower pocket
    # skull emblem on the flap: round cranium, deep sockets, nose, narrow jaw, and long uneven drips
    ez, ey = top - 0.066, yo + 0.012
    B("Accent", V(0, ey, ez + 0.010), (0.056, 0.004, 0.034), "Chest", BONE, taper=0.9)
    B("Accent", V(0, ey, ez - 0.012), (0.050, 0.004, 0.020), "Chest", BONE)
    B("Accent", V(0, ey, ez - 0.026), (0.032, 0.004, 0.012), "Chest", BONE)
    for x in (-0.014, 0.014):
        B("Gear", V(x, ey + 0.0025, ez + 0.004), (0.016, 0.003, 0.018), "Chest", DARK, rot=(0, 0, -x * 700))
    B("Gear", V(0, ey + 0.0025, ez - 0.012), (0.007, 0.003, 0.011), "Chest", DARK)
    for x, h in ((-0.019, 0.050), (-0.0065, 0.030), (0.0065, 0.062), (0.019, 0.040)):
        B("Accent", V(x, ey, ez - 0.032 - h / 2 + 0.002), (0.0065, 0.004, h), "Chest", BONE)
    # compression straps with buckles, and horizontal MOLLE webbing
    for x in (-0.056, 0.056):
        B("Gear", V(x, yo + 0.011, mid - 0.010), (0.020, 0.007, top - bottom - 0.020), "Chest", strap)
        B("Gear", V(x, yo + 0.016, mid + 0.020), (0.028, 0.010, 0.026), "Chest", rgb("1c1c1b"))
    for z in (bottom + 0.036, bottom + 0.060, bottom + 0.150):
        B("Gear", V(0, yo + 0.0045, z), (width * 0.94, 0.006, 0.010), "Chest", webbing)
    # canteen pouch and canteen on the wearer's right, a utility pouch on the left
    B("Gear", V(-(width / 2 + 0.020), cy + 0.006, bottom + 0.078), (0.044, depth * 0.78, 0.112), "Chest",
      darker(cam, 0.92), taper=0.9)
    m.prism("Backpack", "Gear", V(-(width / 2 + 0.020), cy + 0.012, bottom + 0.128), V(-(width / 2 + 0.020), cy + 0.012, bottom + 0.230),
            0.025, 0.025, "Chest", rgb("5f5a35"), sides=6)
    m.prism("Backpack", "Gear", V(-(width / 2 + 0.020), cy + 0.012, bottom + 0.230), V(-(width / 2 + 0.020), cy + 0.012, bottom + 0.246),
            0.012, 0.010, "Chest", rgb("22221f"), sides=6)
    B("Gear", V(width / 2 + 0.018, cy + 0.004, bottom + 0.070), (0.040, depth * 0.70, 0.100), "Chest",
      darker(cam, 0.86), taper=0.9)
    # tube frame round the sides and under the pack
    for sd in (1, -1):
        m.prism("Backpack", "Gear", V(sd * (width / 2 + 0.004), yo - 0.006, bottom - 0.010),
                V(sd * (width / 2 + 0.004), yo - 0.006, top + 0.030), 0.0075, 0.0075, "Chest", tube, sides=4)
    m.prism("Backpack", "Gear", V(-width / 2 - 0.004, yo - 0.006, bottom - 0.010), V(width / 2 + 0.004, yo - 0.006, bottom - 0.010),
            0.0075, 0.0075, "Chest", tube, sides=4)
    # sleeping mat rolled on top, with its two straps
    rz = top + 0.036
    m.prism("Backpack", "Cloth", V(-width * 0.55, cy + 0.004, rz), V(width * 0.55, cy + 0.004, rz), 0.033, 0.033, "Chest",
            rgb("2a2c28"), sides=6)
    for x in (-width * 0.30, width * 0.30):
        m.prism("Backpack", "Gear", V(x - 0.007, cy + 0.004, rz), V(x + 0.007, cy + 0.004, rz), 0.0355, 0.0355, "Chest", strap, sides=6)
    if straps:
        bs.shoulder_straps(m, "Backpack", bulk, darker(cam, 0.6), vest_gap + 0.004, x=0.068, width=0.019, low=0.64)
    return y0, cy


def collector(m):
    jacket, pants = rgb("38342d"), rgb("463e31")
    s = {"skin": rgb("2b241f"), "balaclava": rgb("161513"), "scarf": rgb("2a2824"), "jacket": jacket,
         "pants": pants, "boots": rgb("2a2019"), "belt": rgb("1c1a18"), "gloves": rgb("1d1c1b"), "bulk": BULK,
         "leg_bulk": 0.006, "kneepads": (1, -1), "pad": rgb("3a3a36"), "collar": True, "hem": 0.525}
    bs.body(m, s)
    skull_mask(m)
    headset(m)
    bs.chest_rig(m, s, rgb("34312a"), rgb("4a4232"), mags=4, top=0.765, bottom=0.598, admin=True)
    radio(m, 1, BULK)
    bs.belt_pouches(m, s, rgb("42392a"), [-38, -142, 8, 172])
    skull_patch(m, 1, BULK)
    # a tattered tail of cloth over the seat, as on the sheet
    m.box("Body", "Cloth", V(0, bs.back_y(0.50, BULK, 0.008), 0.470), (0.150, 0.010, 0.085), "Hips", darker(jacket, 0.8), taper=0.8)
    collectors_pack(m, s, BULK)


bs.KINDS["collector"] = ("The Collector", collector, HEIGHT)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

    def opt(name, default=""):
        return argv[argv.index(name) + 1] if name in argv else default
    root = os.path.dirname(os.path.dirname(HERE))
    out = opt("--out", os.path.join(root, "assets", "scavs"))
    os.makedirs(out, exist_ok=True)
    m, _, rig, meshes = bs.build("collector", int(opt("--seed", "1")))
    total = sum(len(p.vertices) - 2 for o in meshes.values() for p in o.data.polygons)
    print("[collector] tris %d (budget %d-%d)" % (total, *TRI_BUDGET))
    if not TRI_BUDGET[0] <= total <= TRI_BUDGET[1]:
        raise RuntimeError("tri count out of budget")
    bs.export("collector", os.path.join(out, "collector.glb"))
    if opt("--blend"):
        os.makedirs(opt("--blend"), exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(os.path.join(opt("--blend"), "collector.blend")))
    if opt("--preview"):
        bs.preview("collector", m, rig, opt("--preview"))


if __name__ == "__main__":
    main()
