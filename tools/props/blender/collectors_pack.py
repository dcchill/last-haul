"""
The Collector's Pack as a loose item (Pickup/Decoration, lowpoly-props-godot), for the ground and inventory.

  blender -b --factory-startup -P tools/props/blender/collectors_pack.py -- [--out assets/props] [--preview <dir>]

The geometry is collectors_pack() from tools/scavs/build_collector.py, the same pack the boss wears, minus the
shoulder straps, so the two can never drift apart. Real size, standing, origin at the bottom centre, the
skull flap facing -Y (Godot +Z after export is the front, as for every prop). Solid colours painted into
vertex colours, five matte materials, one mesh, no moving parts. Budget: 600 tris (a unique item).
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
_spec = importlib.util.spec_from_file_location("build_collector", os.path.join(ROOT, "tools", "scavs", "build_collector.py"))
bc = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(bc)
bs = bc.bs
V = bs.V
TRI_BUDGET = 600


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m = bs.Model("Collector's Pack", bc.HEIGHT, 1)
    y0, cy = bc.collectors_pack(m, {}, bc.BULK, straps=False)
    parts = [p for p in m.parts if p[0] == "Backpack"]
    lo = min(v.z for p in parts for v in p[2])
    # wearer's space (fractions of H, pack behind at +Y) -> metres, upright, flap towards -Y
    place = Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Scale(bc.HEIGHT, 4) @ Matrix.Translation(V(0, -cy, -lo))
    verts, faces, fmat, fcol = [], [], [], []
    for _, mat, pv, pf, _pw, colour in parts:
        bm = bmesh.new()
        bv = [bm.verts.new(v) for v in pv]
        for f in pf:
            bm.faces.new([bv[i] for i in f])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.normal_update()
        bm.verts.index_update()
        off = len(verts)
        verts += [place @ v.co for v in bm.verts]
        for f in bm.faces:
            faces.append([off + v.index for v in f.verts])
            fmat.append(bs.MATERIALS.index(mat))
            fcol.append(bs.shade(m, colour, f.calc_center_median(), f.normal.copy()))
        bm.free()
    mesh = bpy.data.meshes.new("CollectorsPack")
    mesh.from_pydata(verts, [], faces)
    for mat in bs.make_materials():
        mesh.materials.append(mat)
    attr = mesh.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
    uv = mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        poly.use_smooth = False
        poly.material_index = fmat[poly.index]
        n = poly.normal
        axis = max(range(3), key=lambda i: abs(n[i]))
        for li in poly.loop_indices:
            attr.data[li].color_srgb = (*fcol[poly.index], 1.0)
            co = mesh.vertices[mesh.loops[li].vertex_index].co
            uv.data[li].uv = (co.y, co.z) if axis == 0 else (co.x, co.z) if axis == 1 else (co.x, co.y)
    mesh.color_attributes.active_color = attr
    root = bpy.data.objects.new("CollectorsPack_Root", None)
    bpy.context.collection.objects.link(root)
    ob = bpy.data.objects.new("CollectorsPack", mesh)
    bpy.context.collection.objects.link(ob)
    ob.parent = root
    return root, ob


def check(ob):
    me = ob.data
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    bm = bmesh.new()
    bm.from_mesh(me)
    open_edges = sum(1 for e in bm.edges if len(e.link_faces) != 2)
    bm.free()
    size = Vector(ob.dimensions)
    low = min((ob.matrix_world @ v.co).z for v in me.vertices)
    print("[pack] %d tris (budget %d), size %.2f x %.2f x %.2f m, base z %.3f, %d open edges" %
          (tris, TRI_BUDGET, size.x, size.y, size.z, low, open_edges))
    if tris > TRI_BUDGET or open_edges or abs(low) > 1e-4:
        raise RuntimeError("pack failed its checks")


def render(folder):
    os.makedirs(folder, exist_ok=True)
    sc, cam = bs.setup_render(512, 512)
    ref = bpy.data.meshes.new("ref")
    rb = bmesh.new()
    bmesh.ops.create_cube(rb, size=1.0)
    for v in rb.verts:
        v.co = V(v.co.x * 0.08 - 0.9, v.co.y * 0.08, v.co.z * 1.8 + 0.9)
    rb.to_mesh(ref)
    rb.free()
    a = ref.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
    for d in a.data:
        d.color_srgb = (0.75, 0.55, 0.2, 1)
    refo = bpy.data.objects.new("ref", ref)
    mid = V(0, 0, 0.3)
    p = lambda tag: os.path.join(folder, "collectors_pack_%s.png" % tag)
    sc.collection.objects.link(refo)
    bs.shoot(sc, cam, V(6, 0, 0.9), V(0, 0, 0.9), p("side"), ortho=2.4)      # +X looks at the side, reference box at -X
    bpy.data.objects.remove(refo)
    bs.shoot(sc, cam, V(0, -6, 0.3), mid, p("front"), ortho=0.9)
    bs.shoot(sc, cam, V(0, 6, 0.3), mid, p("back"), ortho=0.9)
    bs.shoot(sc, cam, V(0, -0.001, 6), V(0, 0, 0), p("top"), ortho=0.9)
    bs.shoot(sc, cam, V(-2.6, -3.0, 1.7), mid, p("eye"), lens=60)
    bs.shoot(sc, cam, V(-1.0, -1.1, 0.75), mid, p("three_quarter"), lens=50)
    sc.display.shading.light = "FLAT"
    sc.display.shading.color_type = "SINGLE"
    sc.display.shading.single_color = (0, 0, 0)
    bs.shoot(sc, cam, V(-1.0, -1.6, 0.4), mid, p("silhouette"), ortho=1.0)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

    def opt(name, default=""):
        return argv[argv.index(name) + 1] if name in argv else default
    out = opt("--out", os.path.join(ROOT, "assets", "props"))
    root, ob = build()
    check(ob)
    bpy.ops.object.select_all(action="SELECT")
    path = os.path.join(out, "collectors_pack.glb")
    os.makedirs(out, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB", export_vertex_color="ACTIVE",
                              export_animations=False, export_yup=True)
    print("[pack] wrote", path)
    if opt("--preview"):
        render(opt("--preview"))


if __name__ == "__main__":
    main()
