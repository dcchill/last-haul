"""
The chest rigs, leather vest and packs of the eight scavs as wearable items (Pickup/Decoration, lowpoly-props-godot).

  blender -b --factory-startup -P tools/props/blender/scav_gear.py -- [--out assets/props] [--preview <dir>]

The shapes are the Vest and Backpack parts authored by the look builders in tools/scavs/build_scavs.py. Each item
gets two GLBs. Colour is vertex colour over painted textures. No collider: loose items use ItemModels.bounds.

  <id>_worn.glb  fitted to a 1.8 m body, origin at the Chest bone (CHEST above the ground). Z up, front is -Y
                 (Godot +Z after export). The wearer scales it to its own Chest bone height.
  <id>.glb       lying as loot, origin under its middle: rigs and the vest slumped on their backs, packs standing
                 without the shoulder straps.
"""
import importlib.util
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
_spec = importlib.util.spec_from_file_location("build_scavs", os.path.join(ROOT, "tools", "scavs", "build_scavs.py"))
bs = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(bs)
V = bs.V

HEIGHT = 1.8
## Chest bone of the 1.8 m body, metres above the ground (ScavGear.AUTHORED_CHEST).
CHEST = bs.warp_z(0.68) * HEIGHT
## A loose rig has nobody inside it, so it settles to this share of its worn depth.
SLUMP = 0.55

## id: (look that wore it, group, triangle budget)
GEAR = {
    "rig_outlaw": ("outlaw", "Vest", 2500),
    "rig_trader": ("trader", "Vest", 2500),
    "rig_hunter": ("hunter", "Vest", 2500),
    "rig_militia": ("militia", "Vest", 2500),
    "rig_survivalist": ("survivalist", "Vest", 2500),
    "rig_scavenger": ("scavenger", "Vest", 2500),
    "armor_leather": ("bandit", "Vest", 2500),
    "bag_trader": ("trader", "Backpack", 3500),
    "bag_militia": ("militia", "Backpack", 3500),
    "bag_survivalist": ("survivalist", "Backpack", 3500),
    "bag_scavenger": ("scavenger", "Backpack", 3500),
}

_pack_straps = bs.pack_straps


def author(item, loose):
    """The look's builder run at 1.8 m, keeping only this item's parts."""
    look, group, _budget = GEAR[item]

    bs.pack_straps = (lambda m, draw: None) if loose else _pack_straps
    title, fn, _height = bs.KINDS[look]
    m = bs.Model(title, HEIGHT, 1)
    fn(m)
    m.parts = [p for p in m.parts if p[0] == group]
    bs.pack_straps = _pack_straps
    if not m.parts:
        raise RuntimeError("%s: the %s look has no %s" % (item, look, group))
    return m


def mesh_of(m, name):
    """One mesh in metres, feet at 0, painted and textured as the body is. Returns it with each vertex's bones."""
    me, weights = bs.assemble(m, name, m.parts, bs.make_materials(), lambda co, w: bs.warp(co) * HEIGHT)
    return me, [set(w) for w in weights]


def arrange_loose(item, me, bones):
    if GEAR[item][1] == "Vest":
        me.transform(Matrix.Rotation(math.radians(-90), 4, "X"))     # onto its back, front up
        me.transform(Matrix.Diagonal((1.0, 1.0, SLUMP, 1.0)))
    else:
        # the trader's holdall rides on the hip; set down, it sits beside the pack on the same ground
        hip = {i for i, b in enumerate(bones) if b == {"Hips"}}
        if hip:
            lift = (min(v.co.z for v in me.vertices if v.index not in hip)
                    - min(me.vertices[i].co.z for i in hip))
            for i in hip:
                me.vertices[i].co.z += lift
    pts = [v.co.copy() for v in me.vertices]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    me.transform(Matrix.Translation((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z)))
    me.update()


def assemble(item, loose):
    m = author(item, loose)
    me, bones = mesh_of(m, item)
    if loose:
        arrange_loose(item, me, bones)
    else:
        me.transform(Matrix.Translation((0, 0, -CHEST)))
    ob = bpy.data.objects.new("Loose" if loose else "Worn", me)
    bpy.context.collection.objects.link(ob)
    return ob


def check(item, ob):
    budget = GEAR[item][2]
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    open_edges = sum(1 for e in bm.edges if len(e.link_faces) != 2)
    bm.free()
    pts = [v.co for v in ob.data.vertices]
    size = [max(p[i] for p in pts) - min(p[i] for p in pts) for i in range(3)]
    print("[gear] %s %s: %d tris (budget %d), %.3f x %.3f x %.3f m, %d open edges" %
          (item, ob.name, tris, budget, size[0], size[1], size[2], open_edges))
    if tris > budget or open_edges:
        raise RuntimeError("%s failed its checks" % item)


def render(folder, item):
    os.makedirs(folder, exist_ok=True)
    p = lambda tag: os.path.join(folder, "%s_%s.png" % (item, tag))
    # on the stripped body that wore it
    look = GEAR[item][0]
    bs.build(look, 1)
    k = bs.KINDS[look][2] / HEIGHT
    ob = assemble(item, False)
    ob.scale = (k, k, k)
    ob.location = V(0, 0, CHEST * k)
    sc, cam = bs.setup_render(400, 400)
    mid = V(0, 0, 1.15)
    bs.shoot(sc, cam, V(-1.7, -2.4, 1.6), mid, p("worn_front"), ortho=1.1)
    bs.shoot(sc, cam, V(1.7, 2.4, 1.6), mid, p("worn_back"), ortho=1.1)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    assemble(item, True)
    sc, cam = bs.setup_render(400, 400)
    bs.shoot(sc, cam, V(-1.2, -1.7, 1.3), V(0, 0, 0.15), p("loose"), ortho=0.85)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

    def opt(name, default=""):
        return argv[argv.index(name) + 1] if name in argv else default
    out = opt("--out", os.path.join(ROOT, "assets", "props"))
    os.makedirs(out, exist_ok=True)
    for item in GEAR:
        for loose in (True, False):
            bpy.ops.wm.read_factory_settings(use_empty=True)
            ob = assemble(item, loose)
            check(item, ob)
            bpy.ops.object.select_all(action="SELECT")
            path = os.path.join(out, item + ("" if loose else "_worn") + ".glb")
            bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB",
                                      export_vertex_color="ACTIVE", export_animations=False, export_yup=True)
        if opt("--preview"):
            bpy.ops.wm.read_factory_settings(use_empty=True)
            render(opt("--preview"), item)
    print("[gear] chest bone %.4f m" % CHEST)


if __name__ == "__main__":
    main()
