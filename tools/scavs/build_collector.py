"""
The Collector, the Terminal's scav boss, built headless in Blender on the scav kit (build_scavs.py).

  blender -b --factory-startup -P tools/scavs/build_collector.py -- [--out assets/scavs]
          [--preview <dir>] [--blend <dir>] [--seed 1]

Boss rules (lowpoly-humans-godot): one skeleton scaled evenly to 1.95 m, width added through the mesh
only, one signature feature readable at 30 m (the green skull mask, with the big olive pack behind it),
dark clothing, and an "Accent" material used only on the mask, the skull patch and the pack's emblem.
The mask and pack are in collector_gear.py and their textures in textures_collector/ (collector_textures.py).
Exports Body, Headgear, Vest and Backpack as skinned meshes sharing one armature, with Head_Point and
Hand_R_Point, exactly like the other scavs, so ScavModel and its weapon IK drive him unchanged.

tools/props/blender/collectors_pack.py builds the loose item from the same pack geometry.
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

_gspec = importlib.util.spec_from_file_location("collector_gear", os.path.join(HERE, "collector_gear.py"))
gear = importlib.util.module_from_spec(_gspec)
_gspec.loader.exec_module(gear)

TEXTURE_DIR = os.path.join(HERE, "textures_collector")
bs.MATERIALS = ["Skin", "Cloth", "Gear", "Boots", "Accent", "Tex_Mask", "Tex_Teeth", "Tex_Canvas", "Tex_Webbing",
                "Tex_Flap"]
bs.TEXTURES = {"Tex_%s" % n.title(): os.path.join(TEXTURE_DIR, n + ".png")
               for n in ("mask", "teeth", "canvas", "webbing", "flap")}
bs.TILES = {"Tex_Canvas": (0.34, 0.34), "Tex_Webbing": (0.15, 0.05)}
# His vest and pack are part of him, unlike an ordinary scav's, which are loot.
bs.GEAR_GROUPS = []
# The balaclava's lower-face cloth is hidden under the skull mask: keep two rows of it, sunk inside the head,
# so the neck still closes and no triangles go on what cannot be seen. The face is drawn in a little too, so the
# brow cannot push through the mask.
bs.MASK = [[(x * 0.7, y * 0.7, z) for x, y, z in row] for row in (bs.MASK[0], bs.MASK[1])]
bs.HEAD = [(z, [(x * 0.95, y * 0.88 if y < 0 else y) for x, y in row]) for z, row in bs.HEAD]
HEIGHT = 1.95
BULK = 0.018
# A unique boss with two hand-built signature pieces: well over the usual 4000.
TRI_BUDGET = (6000, 19000)
## Where the base of the pack's bag sits on his back, as a fraction of his height, after the leg warp.
PACK_BASE = 0.590

DARK = rgb("141311")


def unwarp_z(z):
    """The inverse of bs.warp_z, so the rigid pack is not squashed by the longer-legs warp."""
    for (a, wa), (b, wb) in zip(bs.WARP, bs.WARP[1:]):
        if z <= wb:
            return a + (z - wa) * (b - a) / (wb - wa)
    return z


def headset(m):
    """Ear cups clamped over the rear edge of the mask."""
    cup = rgb("1d1d1f")
    for sd in (1, -1):
        m.box("Headgear", "Gear", V(sd * 0.0535, 0.020, 0.929), (0.017, 0.031, 0.043), "Head", cup, chamfer=0.007)
        m.box("Headgear", "Gear", V(sd * 0.0630, 0.020, 0.929), (0.005, 0.022, 0.031), "Head", rgb("2c2d2c"),
              chamfer=0.002)
        m.prism("Headgear", "Gear", V(sd * 0.065, 0.020, 0.929), V(sd * 0.068, 0.020, 0.929), 0.0058, 0.0052, "Head",
                rgb("4a4c46"), sides=8)


def skull_patch(m, sd, bulk):
    """The same skull as on the pack, as a cloth patch on his shoulder."""
    a, e = bs.mirrored(bs.SHOULDER, sd), bs.mirrored(bs.ELBOW, sd)
    d = (e - a).normalized()
    out = V(sd, 0, 0) - d * (d.x * sd)
    out.normalize()
    bone = "UpperArm" + bs.sfx(sd)
    c = a.lerp(e, 0.42) + out * (0.0350 + bulk * 0.5)
    up = -d
    along = out.cross(up).normalized()             # to the right of someone looking at the patch
    corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    verts = [c + along * (x * 0.017) + up * (z * 0.025) + out * lift for lift in (0.0042, -0.004)
             for x, z in corners]
    faces = [(0, 1, 2, 3), (7, 6, 5, 4)] + [(i, 4 + i, 4 + (i + 1) % 4, (i + 1) % 4) for i in range(4)]
    uv = [(0.5 + x * 0.245, 0.43 + z * 0.375) for x, z in corners] * 2
    gear.add(m, "Body", "Tex_Flap", verts, faces, bone, (0.9, 0.9, 0.9), uv=uv)


def radio(m, sd, bulk):
    """Handheld on the plate-carrier shoulder, antenna up past the ear."""
    x = sd * 0.060
    y = bs.front_y(0.775, bulk, 0.020)
    m.box("Vest", "Gear", V(x, y - 0.006, 0.752), (0.034, 0.026, 0.074), "Chest", rgb("23252a"), chamfer=0.005)
    m.box("Vest", "Gear", V(x, y - 0.0205, 0.765), (0.022, 0.003, 0.026), "Chest", rgb("3d4a3a"))
    m.prism("Vest", "Gear", V(x + sd * 0.010, y - 0.006, 0.788), V(x + sd * 0.012, y + 0.014, 0.905), 0.004, 0.0025,
            "Chest", rgb("151515"), sides=4)


def collectors_pack(m, bulk=BULK):
    """The pack on his back, with padded shoulder straps over the plate carrier."""
    y0 = bs.back_y(0.72, bulk, 0.012) + 0.0075

    def place(v):
        return Vector((v[0] / HEIGHT, y0 + v[1] / HEIGHT, unwarp_z(PACK_BASE + v[2] / HEIGHT)))
    gear.collectors_pack(m, place)
    bs.shoulder_straps(m, "Backpack", bulk, rgb("33382a"), 0.0135, x=0.068, width=0.023, low=0.645)
    for sd in (1, -1):
        front = lambda z, g: Vector((sd * 0.068, bs.front_y(z, bulk, g), z))
        m.sweep("Backpack", "Gear", [front(0.795, 0.019), front(0.720, 0.019), front(0.648, 0.019)], 0.012, 0.004,
                "Chest", rgb("6a6048"))
        gear.buckle(m, "Backpack", front(0.690, 0.023), Vector((0, 0, -1)), Vector((0, -1, 0)), 0.026, 0.018, bone="Chest")
        # the tail of each strap runs back under the arm to the foot of the pack
        m.sweep("Backpack", "Gear", [front(0.650, 0.016), Vector((sd * 0.112, -0.022, 0.628)),
                                     Vector((sd * 0.105, 0.052, 0.618)), Vector((sd * 0.072, y0 + 0.006, 0.622))], 0.013, 0.004,
                "Chest", rgb("57503c"), side=Vector((0, 0, 1)))


def collector(m):
    jacket, pants = rgb("38342d"), rgb("463e31")
    s = {"skin": rgb("2b241f"), "balaclava": rgb("161513"), "scarf": rgb("2a2824"), "jacket": jacket,
         "pants": pants, "boots": rgb("2a2019"), "belt": rgb("1c1a18"), "gloves": rgb("1d1c1b"), "bulk": BULK,
         "leg_bulk": 0.006, "kneepads": (1, -1), "pad": rgb("3a3a36"), "collar": True, "hem": 0.525}
    bs.body(m, s)
    gear.skull_mask(m)
    headset(m)
    bs.chest_rig(m, s, rgb("34312a"), rgb("4a4232"), mags=4, top=0.765, bottom=0.598, admin=True)
    radio(m, 1, BULK)
    bs.belt_pouches(m, s, rgb("42392a"), [-38, -142, 8, 172])
    skull_patch(m, 1, BULK)
    # a tattered tail of cloth over the seat, as on the sheet
    m.box("Body", "Cloth", V(0, bs.back_y(0.50, BULK, 0.008), 0.470), (0.150, 0.010, 0.085), "Hips", darker(jacket, 0.8), taper=0.8)
    collectors_pack(m)


bs.KINDS["collector"] = ("The Collector", collector, HEIGHT)


def preview(m, rig, folder):
    """The scav check renders, in EEVEE so the painted textures show; only the silhouette uses Workbench."""
    workbench = bs.setup_render
    made = {}

    def lit(width, height):
        sc, cam = workbench(width, height)
        light(sc)
        made["sc"], made["cam"] = sc, cam
        return sc, cam
    bs.setup_render = lit
    bs.preview("collector", m, rig, folder)
    bs.setup_render = workbench
    sc, cam = made["sc"], made["cam"]
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "FLAT"
    sc.display.shading.color_type = "SINGLE"
    sc.display.shading.single_color = (0, 0, 0)
    for pb in rig.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
    bs.shoot(sc, cam, Vector((-1.6, -5.8, 1.0)), Vector((0, 0, 1.0)), os.path.join(folder, "collector_silhouette.png"),
             ortho=2.3)
    sc.render.engine = "BLENDER_EEVEE_NEXT"
    head = Vector((0, 0, 0.935 * HEIGHT))
    for tag, pos in (("mask_front", (0, -1.6, 0)), ("mask_34", (-1.0, -1.2, 0.15)), ("mask_side", (-1.6, 0, 0)),
                     ("mask_back", (0.0, 1.6, 0.3))):
        bpy.data.objects["Backpack"].hide_render = tag == "mask_back"
        bs.shoot(sc, cam, head + Vector(pos), head, os.path.join(folder, "collector_%s.png" % tag), ortho=0.40)


def light(sc):
    sc.render.engine = "BLENDER_EEVEE_NEXT"
    sc.world.use_nodes = False
    sc.world.color = (0.20, 0.20, 0.21)
    for energy, angle in ((3.2, (52, 0, -32)), (1.6, (60, 0, 145))):
        sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        sun.data.energy = energy
        sun.rotation_euler = tuple(math.radians(a) for a in angle)
        sc.collection.objects.link(sun)
    for mat in bpy.data.materials:
        mat.use_backface_culling = True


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
        preview(m, rig, opt("--preview"))


if __name__ == "__main__":
    main()
