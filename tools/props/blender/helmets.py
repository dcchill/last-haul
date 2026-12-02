"""
The two helmets (Pickup/Decoration, lowpoly-props-godot): worn on a head and lying as loot.

  blender -b --factory-startup -P tools/props/blender/helmets.py -- [--out assets/props] [--preview <dir>]

Authored in metres round the head of the 1.78 m scav (tools/scavs/build_scavs.py): Z up, front is -Y (Godot +Z
after export, as for every prop), x = y = 0 on the head's axis. Each GLB's origin is the lowest point of its shell,
so a loose helmet rests on its rim; the chin strap hangs below the origin and is hidden on loose ones.
"Worn origin" printed by the build is the height of that origin above the Head bone. Real size, since they are worn.
Colour is painted into vertex colours; parts are Shell, Fittings and Strap. No collider: loose items use
ItemModels.bounds.
"""
import importlib.util
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
_spec = importlib.util.spec_from_file_location("build_scavs", os.path.join(ROOT, "tools", "scavs", "build_scavs.py"))
bs = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(bs)
V = bs.V
rgb = bs.rgb

SIDES = 12
## Head bone of the 1.78 m scav the helmets are authored on, metres above the ground.
HEAD_BONE = 0.87 * 1.78


def rim_height(a, front, side, back):
    """Height of the rim at angle a round the head (0 = front, pi = back)."""
    c = math.cos(a)
    return side + (front - side) * c * c if c > 0 else side + (back - side) * c * c


def ring(rx, ryf, ryb, z, grow=0.0):
    """A loop round the head. z is a height or a function of the angle."""
    out = []
    for i in range(SIDES):
        a = 2 * math.pi * i / SIDES
        s, c = math.sin(a), math.cos(a)
        sq = lambda v: math.copysign(abs(v) ** 0.82, v) if abs(v) > 1e-6 else 0.0
        out.append(V(sq(s) * (rx + grow), -sq(c) * ((ryf if c > 0 else ryb) + grow), z(a) if callable(z) else z))
    return out


def dome(m, rings, inner, apex, inner_apex, colour):
    """One closed shell: up the inside to nothing, round the rim, over the outside to the apex."""
    loops = list(reversed(inner)) + rings
    verts = [p for loop in loops for p in loop] + [V(*inner_apex), V(*apex)]
    n, rows = SIDES, len(loops)
    faces = [(r * n + i, r * n + (i + 1) % n, (r + 1) * n + (i + 1) % n, (r + 1) * n + i)
             for r in range(rows - 1) for i in range(n)]
    faces += [(rows * n, (i + 1) % n, i) for i in range(n)]
    faces += [((rows - 1) * n + i, (rows - 1) * n + (i + 1) % n, rows * n + 1) for i in range(n)]
    m.add("Shell", "Gear", verts, faces, "Head", colour)


def painted(m, base, edge, rim, scratch):
    """Paint with a dark liner, a bare-metal or worn rim and a few chipped facets."""
    def col(c, n):
        if n.x * c.x + n.y * c.y + n.z * (c.z - 0.13) < -0.002:
            return bs.darker(base, 0.34)                   # liner
        if c.z < rim(math.atan2(c.x, -c.y)) + 0.008:
            return edge
        return scratch if m.rng.random() < 0.07 else base
    return col


def steel():
    m = bs.Model("Steel Helmet", 1.0, 3)
    rim = lambda a: rim_height(a, 0.166, 0.138, 0.124)
    col = painted(m, rgb("4a5035"), rgb("6a6a58"), rim, rgb("6d6347"))
    rings = [ring(0.100, 0.114, 0.114, rim, 0.017),                           # flared lip
             ring(0.101, 0.116, 0.116, lambda a: rim(a) + 0.014, 0.002),
             ring(0.103, 0.117, 0.117, 0.205),
             ring(0.089, 0.100, 0.102, 0.246),
             ring(0.055, 0.062, 0.066, 0.270)]
    inner = [ring(0.098, 0.111, 0.111, lambda a: rim(a) + 0.002),
             ring(0.096, 0.109, 0.110, 0.200),
             ring(0.075, 0.087, 0.090, 0.238)]
    dome(m, rings, inner, (0, 0.002, 0.278), (0, 0.002, 0.250), col)
    web = rgb("5c5238")
    path = [V(0.099, -0.004, 0.146), V(0.090, -0.016, 0.092), V(0.068, -0.040, 0.030), V(0.028, -0.080, -0.010),
            V(-0.028, -0.080, -0.010), V(-0.068, -0.040, 0.030), V(-0.090, -0.016, 0.092), V(-0.099, -0.004, 0.146)]
    m.sweep("Strap", "Cloth", path, 0.016, 0.005, "Head", web, side=V(0, 1, 0.5))
    m.box("Strap", "Gear", V(0.083, -0.027, 0.068), (0.012, 0.022, 0.026), "Head", rgb("7a735c"), rot=(28, 24, 0))
    for sd in (1, -1):                                       # strap loops riveted to the shell
        m.box("Fittings", "Gear", V(sd * 0.104, -0.004, 0.153), (0.010, 0.024, 0.016), "Head", rgb("33362a"))
    return m


def ballistic():
    m = bs.Model("Ballistic Helmet", 1.0, 5)

    def rim(a):
        c, s = math.cos(a), abs(math.sin(a))
        base = rim_height(a, 0.168, 0.150, 0.098)
        return base + (0.016 if s > 0.8 and c > -0.55 else 0.0)  # cut high over the ears
    paint = rgb("6e6247")
    col = painted(m, paint, rgb("2b2a26"), rim, rgb("857a5c"))
    rings = [ring(0.102, 0.115, 0.116, rim, 0.004),
             ring(0.103, 0.117, 0.118, lambda a: rim(a) + 0.012, 0.005),
             ring(0.106, 0.119, 0.122, 0.208),
             ring(0.092, 0.103, 0.108, 0.250),
             ring(0.056, 0.064, 0.070, 0.272)]
    inner = [ring(0.097, 0.110, 0.111, lambda a: rim(a) + 0.001),
             ring(0.096, 0.109, 0.110, 0.200),
             ring(0.075, 0.087, 0.090, 0.238)]
    dome(m, rings, inner, (0, 0.003, 0.280), (0, 0.003, 0.250), col)
    black, rail = rgb("1d1d1f"), rgb("2c2b28")
    # night-vision shroud on the brow
    m.box("Fittings", "Gear", V(0, -0.124, 0.208), (0.050, 0.016, 0.044), "Head", black, rot=(-17, 0, 0), taper=0.7)
    m.box("Fittings", "Gear", V(0, -0.135, 0.213), (0.024, 0.010, 0.022), "Head", rgb("45443e"), rot=(-17, 0, 0))
    for sd in (1, -1):                                       # accessory rails
        m.box("Fittings", "Gear", V(sd * 0.112, 0.004, 0.188), (0.012, 0.120, 0.022), "Head", rail, rot=(-4, 0, 0))
        for y in (-0.030, 0.036):
            m.box("Fittings", "Gear", V(sd * 0.119, y, 0.188), (0.004, 0.030, 0.010), "Head", black, rot=(-4, 0, 0))
    m.box("Fittings", "Cloth", V(0, 0.126, 0.160), (0.088, 0.020, 0.052), "Head", rgb("4b4632"), rot=(3, 0, 0), taper=0.82)  # counterweight pouch
    web = rgb("37352b")
    path = [V(0.096, -0.040, 0.172), V(0.088, -0.030, 0.092), V(0.068, -0.042, 0.030), V(0.028, -0.080, -0.010),
            V(-0.028, -0.080, -0.010), V(-0.068, -0.042, 0.030), V(-0.088, -0.030, 0.092), V(-0.096, -0.040, 0.172)]
    m.sweep("Strap", "Cloth", path, 0.014, 0.005, "Head", web, side=V(0, 1, 0.5))
    for sd in (1, -1):                                       # rear leg of the yoke, meeting below the ear
        m.sweep("Strap", "Cloth", [V(sd * 0.090, 0.062, 0.130), V(sd * 0.087, -0.029, 0.090)], 0.012, 0.004, "Head",
                web, side=V(0, 0, 1))
    m.box("Strap", "Gear", V(0, -0.083, -0.011), (0.052, 0.014, 0.022), "Head", black, taper=0.8)
    return m


HELMETS = {"helmet_steel": (steel, "SteelHelmet_Root", 300), "helmet_ballistic": (ballistic, "BallisticHelmet_Root", 400)}


def assemble(m, root_name, lift):
    """Objects for the model's parts. Vertices are shifted down by `lift` so that height becomes the origin."""
    mats = bs.make_materials()
    root = bpy.data.objects.new(root_name, None)
    bpy.context.collection.objects.link(root)
    obs = []
    for group in ("Shell", "Fittings", "Strap"):
        verts, faces, fmat, fcol = [], [], [], []
        for g, mat, pv, pf, _w, colour in m.parts:
            if g != group:
                continue
            bm = bmesh.new()
            bv = [bm.verts.new(v) for v in pv]
            for f in pf:
                bm.faces.new([bv[i] for i in f])
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bm.normal_update()
            bm.verts.index_update()
            off = len(verts)
            verts += [v.co - V(0, 0, lift) for v in bm.verts]
            for f in bm.faces:
                faces.append([off + v.index for v in f.verts])
                fmat.append(bs.MATERIALS.index(mat))
                base = colour(f.calc_center_median(), f.normal.copy()) if callable(colour) else colour
                k = (0.90 + 0.20 * (f.normal.z * 0.5 + 0.5)) * (1.0 + m.rng.uniform(-0.07, 0.07))
                fcol.append(tuple(max(0.0, min(1.0, x * k)) for x in base))
            bm.free()
        me = bpy.data.meshes.new(group)
        me.from_pydata(verts, [], faces)
        for mat in mats:
            me.materials.append(mat)
        attr = me.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
        uv = me.uv_layers.new(name="UVMap")
        for poly in me.polygons:
            poly.use_smooth = False
            poly.material_index = fmat[poly.index]
            n = poly.normal
            axis = max(range(3), key=lambda i: abs(n[i]))
            for li in poly.loop_indices:
                attr.data[li].color_srgb = (*fcol[poly.index], 1.0)
                co = me.vertices[me.loops[li].vertex_index].co
                uv.data[li].uv = (co.y, co.z) if axis == 0 else (co.x, co.z) if axis == 1 else (co.x, co.y)
        me.color_attributes.active_color = attr
        ob = bpy.data.objects.new(group, me)
        bpy.context.collection.objects.link(ob)
        ob.parent = root
        obs.append(ob)
    return root, obs


def shell_bottom(m):
    return min(v.z for p in m.parts if p[0] == "Shell" for v in p[2])


def check(key, obs, budget):
    total, open_edges, counts = 0, 0, []
    for ob in obs:
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        total += tris
        counts.append("%s=%d" % (ob.name, tris))
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        open_edges += sum(1 for e in bm.edges if len(e.link_faces) != 2)
        bm.free()
    pts = [v.co for ob in obs if ob.name != "Strap" for v in ob.data.vertices]
    size = [max(p[i] for p in pts) - min(p[i] for p in pts) for i in range(3)]
    print("[helmets] %s: %d tris (budget %d) %s, size without strap %.3f x %.3f x %.3f m, %d open edges" %
          (key, total, budget, " ".join(counts), size[0], size[1], size[2], open_edges))
    if total > budget or open_edges:
        raise RuntimeError("%s failed its checks" % key)


def render(folder, key):
    os.makedirs(folder, exist_ok=True)
    p = lambda tag: os.path.join(folder, "%s_%s.png" % (key, tag))
    # on a bare head (the bandit wears no headgear)
    m, _root, _rig, meshes = bs.build("bandit", 1)
    if "Headgear" in meshes:
        bpy.data.objects.remove(meshes["Headgear"])
    helmet = HELMETS[key][0]()
    assemble(helmet, HELMETS[key][1], 0.0)[0].location = V(0, 0, HEAD_BONE)
    sc, cam = bs.setup_render(512, 512)
    head = V(0, 0, HEAD_BONE + 0.11)
    bs.shoot(sc, cam, head + V(0, -3, 0), head, p("worn_front"), ortho=0.45)
    bs.shoot(sc, cam, head + V(3, 0, 0), head, p("worn_side"), ortho=0.45)
    bs.shoot(sc, cam, head + V(-1.1, -1.4, 0.35), head, p("worn_three_quarter"), ortho=0.45)
    bs.shoot(sc, cam, head + V(1.2, 1.3, 0.25), head, p("worn_back"), ortho=0.45)
    bs.shoot(sc, cam, V(-2.4, -3.1, 1.7), V(0, 0, 1.1), p("eye"), lens=60)
    # loose, resting on its rim, with the 1.8 m reference
    bpy.ops.wm.read_factory_settings(use_empty=True)
    helmet = HELMETS[key][0]()
    _r, obs = assemble(helmet, HELMETS[key][1], shell_bottom(helmet))
    for ob in obs:
        if ob.name == "Strap":
            bpy.data.objects.remove(ob)
    sc, cam = bs.setup_render(512, 512)
    mid = V(0, 0, 0.07)
    bs.shoot(sc, cam, V(0, -0.001, 3), V(0, 0, 0), p("top"), ortho=0.45)
    bs.shoot(sc, cam, V(-0.8, -1.0, 0.6), mid, p("loose"), ortho=0.42)
    bs.shoot(sc, cam, V(-0.5, -0.7, -0.6), mid, p("underside"), ortho=0.42)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0.45, 0.9))
    bpy.context.object.scale = (0.08, 0.08, 1.8)
    bs.shoot(sc, cam, V(6, 0.2, 0.9), V(0, 0.2, 0.9), p("scale"), ortho=2.2)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

    def opt(name, default=""):
        return argv[argv.index(name) + 1] if name in argv else default
    out = opt("--out", os.path.join(ROOT, "assets", "props"))
    os.makedirs(out, exist_ok=True)
    for key, (fn, root_name, budget) in HELMETS.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        m = fn()
        lift = shell_bottom(m)
        _root, obs = assemble(m, root_name, lift)
        check(key, obs, budget)
        bpy.ops.object.select_all(action="SELECT")
        path = os.path.join(out, key + ".glb")
        bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB", export_vertex_color="ACTIVE",
                                  export_animations=False, export_yup=True)
        print("[helmets] wrote %s, worn origin %.4f m above the Head bone" % (path, lift))
        if opt("--preview"):
            render(opt("--preview"), key)


if __name__ == "__main__":
    main()
