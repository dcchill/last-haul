"""
Hand-authored low-poly infected models (Runner, Brute, Stalker), built headless in Blender.

  blender -b --factory-startup -P tools/build_infected_models.py -- [--kinds runner,brute,stalker]
          [--out assets/infected] [--preview <dir>]

Each body is a set of hand-placed primitives (ellipsoids and tapered capsules) that are fused
into one watertight surface (voxel remesh), lightly roughened and decimated into flat facets.
Thin parts (fingers, claws, teeth, ears, spikes, belt, torn cloth) are built directly as
low-poly pieces so decimation can't break them. Colours are painted per face from the primitive
each face lies on, with noise-driven moss and exposed tissue. Skin weights come from the same
primitives (each primitive belongs to a bone, capsules blend into their neighbours at joints),
so a hand resting near a thigh never picks up thigh weights.

Rest pose is arms hanging at the sides (the game's rest), facing -Y, feet on z=0. Bones use
the Mixamo-style names that scripts/art/infected_skin.gd expects.
"""
import argparse
import math
import os
import sys
from collections import defaultdict

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector, noise

# --------------------------------------------------------------------------- palette (sRGB)
PAL = {
    "skin": (0.62, 0.49, 0.44),
    "skin_pale": (0.72, 0.65, 0.56),
    "skin_dark": (0.52, 0.38, 0.35),
    "skin_brute": (0.54, 0.39, 0.38),
    "skin_stalker": (0.58, 0.47, 0.41),
    "flesh": (0.48, 0.19, 0.18),
    "sinew": (0.42, 0.17, 0.16),
    "moss": (0.40, 0.45, 0.19),
    "moss_dark": (0.29, 0.34, 0.14),
    "moss_light": (0.52, 0.54, 0.26),
    "cloth_dark": (0.19, 0.19, 0.18),
    "cloth_olive": (0.31, 0.33, 0.20),
    "cloth_wrap": (0.30, 0.27, 0.22),
    "belt": (0.34, 0.21, 0.13),
    "metal": (0.55, 0.55, 0.52),
    "bone": (0.74, 0.68, 0.55),
    "keratin": (0.62, 0.52, 0.38),
    "mouth": (0.22, 0.04, 0.05),
    "eye": (0.98, 0.82, 0.30),
    "socket": (0.16, 0.08, 0.07),
    "egg": (0.76, 0.72, 0.63),
    "ear_in": (0.62, 0.32, 0.28),
}
SKIN_TAGS = {"skin", "skin_pale", "skin_dark", "skin_brute", "skin_stalker"}


def V(*a):
    return Vector(a)


def smooth01(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3 - 2 * x)


def log(*a):
    print("[infected]", *a, flush=True)


# --------------------------------------------------------------------------- builder
class Builder:
    def __init__(self, name, height):
        self.name = name
        self.height = height
        self.prims = []      # body primitives (fused)
        self.negs = []       # carved cavities (mouth, sockets)
        self.parts = []      # (bmesh, tag, bone) low-poly accessories
        self.paints = []     # colour-only volumes (moss, wounds): no effect on shape
        self.joints = {}
        self.moss = 0.35     # noise threshold for moss overlay on skin (lower = more moss)
        self.flesh = 0.5     # noise threshold for exposed-tissue streaks on skin
        self.rough = 0.006   # surface roughening amplitude (m)
        self.voxel = 0.007
        self.faces = 3000
        self.smooth = 6

    # ---- body primitives
    def ell(self, c, r, tag, bone, rot=(0, 0, 0), bias=0.0, mirror=False):
        for s in ([1, -1] if mirror else [1]):
            cc = V(c[0] * s, c[1], c[2])
            rr = Euler((math.radians(rot[0]), math.radians(rot[1] * s), math.radians(rot[2] * s))).to_matrix()
            b = bone.replace("*", "Left" if s > 0 else "Right") if isinstance(bone, str) else bone
            self.prims.append({"k": "ell", "c": cc, "r": V(*r), "rot": rr, "inv": rr.inverted(),
                               "tag": tag, "bone": b, "bias": bias})

    def cap(self, a, b, r1, r2, tag, bone, parent=None, child=None, bias=0.0, mirror=False):
        for s in ([1, -1] if mirror else [1]):
            side = "Left" if s > 0 else "Right"
            f = (lambda n: n.replace("*", side) if n else n)
            self.prims.append({"k": "cap", "a": V(a[0] * s, a[1], a[2]), "b": V(b[0] * s, b[1], b[2]),
                               "r1": r1, "r2": r2, "tag": tag, "bone": f(bone), "parent": f(parent),
                               "child": f(child), "bias": bias})

    def neg(self, c, r, tag, rot=(0, 0, 0), mirror=False):
        for s in ([1, -1] if mirror else [1]):
            rr = Euler((math.radians(rot[0]), math.radians(rot[1] * s), math.radians(rot[2] * s))).to_matrix()
            self.negs.append({"k": "ell", "c": V(c[0] * s, c[1], c[2]), "r": V(*r), "rot": rr,
                              "inv": rr.inverted(), "tag": tag, "bias": 0.0})

    def paint(self, c, r, tag, rot=(0, 0, 0), mirror=False):
        for s in ([1, -1] if mirror else [1]):
            rr = Euler((math.radians(rot[0]), math.radians(rot[1] * s), math.radians(rot[2] * s))).to_matrix()
            self.paints.append({"k": "ell", "c": V(c[0] * s, c[1], c[2]), "r": V(*r), "rot": rr,
                                "inv": rr.inverted(), "tag": tag, "bias": 0.0})

    # ---- accessories
    def _add_part(self, bm, tag, bone, mirror):
        if mirror:
            bm2 = bm.copy()
            bmesh.ops.scale(bm2, vec=V(-1, 1, 1), verts=bm2.verts)
            bmesh.ops.reverse_faces(bm2, faces=bm2.faces)
            self.parts.append((bm2, tag, bone.replace("*", "Right")))
        self.parts.append((bm, tag, bone.replace("*", "Left")))

    def cone(self, a, b, r1, r2, tag, bone, sides=6, mirror=False):
        """Tapered prism from a to b (r2=0 gives a point)."""
        a, b = V(*a), V(*b)
        bm = bmesh.new()
        d = b - a
        m = Matrix.Translation((a + b) / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=sides, radius1=r1,
                              radius2=max(r2, 0.0), depth=d.length, matrix=m)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        self._add_part(bm, tag, bone, mirror)

    def chain(self, pts, radii, tag, bone, sides=5, mirror=False, tip_tag=None, tip_len=0.0):
        """Finger/claw: tapered segments through pts, optional pointed tip."""
        for i in range(len(pts) - 1):
            self.cone(pts[i], pts[i + 1], radii[i], radii[i + 1], tag, bone, sides, mirror)
        if tip_tag:
            a, b = V(*pts[-2]), V(*pts[-1])
            d = (b - a).normalized()
            self.cone(pts[-1], tuple(b + d * tip_len), radii[-1] * 1.05, 0.0, tip_tag, bone, sides, mirror)

    def ball(self, c, r, tag, bone, mirror=False, subdiv=1):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0,
                                   matrix=Matrix.Translation(V(*c)) @ Matrix.Diagonal((*r, 1.0)))
        self._add_part(bm, tag, bone, mirror)

    def slab(self, outline, normal_off, tag, bone, mirror=False):
        """Flat polygon (list of 3D points) given thickness along normal_off (Vector)."""
        bm = bmesh.new()
        vs = [bm.verts.new(V(*p)) for p in outline]
        f = bm.faces.new(vs)
        r = bmesh.ops.extrude_face_region(bm, geom=[f])
        top = [e for e in r["geom"] if isinstance(e, bmesh.types.BMVert)]
        bmesh.ops.translate(bm, vec=V(*normal_off), verts=top)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        self._add_part(bm, tag, bone, mirror)

    def ring(self, z, rx, ry, h, thick, tag, bone, y0=0.0, segs=14):
        """Band (belt) around the body at height z."""
        bm = bmesh.new()
        rows = []
        for (zz, k) in ((z - h / 2, 1.0), (z + h / 2, 1.0)):
            rows.append([bm.verts.new(V(math.cos(2 * math.pi * i / segs) * rx * k,
                                        y0 + math.sin(2 * math.pi * i / segs) * ry * k, zz)) for i in range(segs)])
        for i in range(segs):
            j = (i + 1) % segs
            bm.faces.new((rows[0][i], rows[0][j], rows[1][j], rows[1][i]))
        r = bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=thick)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        self.parts.append((bm, tag, bone))

    def strips(self, z, rx, ry, n, length, width, tag, bone, seed=0, y0=0.0, x0=0.0, arc=(0, 360), mirror=False):
        """Torn cloth strips hanging from a hem ring."""
        for i in range(n):
            ang = math.radians(arc[0] + (arc[1] - arc[0]) * (i + 0.5) / n)
            ln = length * (0.55 + 0.45 * abs(noise.noise(V(i * 1.7 + seed, seed * 0.3, 0.5))) * 2)
            c = V(x0 + math.cos(ang) * rx, y0 + math.sin(ang) * ry, z)
            out = V(math.cos(ang), math.sin(ang), 0)
            tang = V(-math.sin(ang), math.cos(ang), 0) * width / 2
            tip = c + out * 0.012 + V(0, 0, -ln)
            pts = [c - tang, c + tang, tip + tang * 0.35, tip - tang * 0.6]
            self.slab([tuple(p) for p in pts], tuple(out * 0.006), tag, bone, mirror)

    # ---- sdf
    @staticmethod
    def sdf(p, pr):
        if pr["k"] == "ell":
            q = pr["inv"] @ (p - pr["c"])
            k = V(q.x / pr["r"].x, q.y / pr["r"].y, q.z / pr["r"].z).length
            return (k - 1.0) * min(pr["r"]), 0.0
        ab = pr["b"] - pr["a"]
        t = max(0.0, min(1.0, (p - pr["a"]).dot(ab) / max(ab.length_squared, 1e-9)))
        return (p - (pr["a"] + ab * t)).length - (pr["r1"] + (pr["r2"] - pr["r1"]) * t), t

    @staticmethod
    def bone_weights(pr, t):
        if pr["k"] == "ell":
            return {pr["bone"]: 1.0}
        w = defaultdict(float)
        s0 = 0.5 * (1 - smooth01(t / 0.22)) if pr.get("parent") else 0.0
        s1 = 0.5 * smooth01((t - 0.78) / 0.22) if pr.get("child") else 0.0
        w[pr["bone"]] += 1 - s0 - s1
        if s0:
            w[pr["parent"]] += s0
        if s1:
            w[pr["child"]] += s1
        return w


# --------------------------------------------------------------------------- mesh building
def bm_ellipsoid(bm, pr, u=20, v=12):
    m = Matrix.Translation(pr["c"]) @ pr["rot"].to_4x4() @ Matrix.Diagonal((*pr["r"], 1.0))
    bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=1.0, matrix=m)


def bm_capsule(bm, pr):
    a, b = pr["a"], pr["b"]
    d = b - a
    if d.length > 1e-4:
        m = Matrix.Translation((a + b) / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=16, radius1=pr["r1"],
                              radius2=pr["r2"], depth=d.length, matrix=m)
    for c, r in ((a, pr["r1"]), (b, pr["r2"])):
        bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=10, radius=r, matrix=Matrix.Translation(c))


def obj_from_bm(bm, name):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def bake_modifiers(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    old = ob.data
    ob.modifiers.clear()
    ob.data = me
    bpy.data.meshes.remove(old)


def build_body(B):
    bm = bmesh.new()
    for pr in B.prims:
        (bm_ellipsoid if pr["k"] == "ell" else bm_capsule)(bm, pr)
    body = obj_from_bm(bm, B.name)
    m = body.modifiers.new("Remesh", "REMESH")
    m.mode = "VOXEL"
    m.voxel_size = B.voxel
    m.adaptivity = 0.0
    bake_modifiers(body)
    if B.negs:
        nb = bmesh.new()
        for pr in B.negs:
            bm_ellipsoid(nb, pr, 16, 10)
        cutter = obj_from_bm(nb, "cut")
        bo = body.modifiers.new("Carve", "BOOLEAN")
        bo.operation = "DIFFERENCE"
        bo.object = cutter
        try:
            bo.solver = "MANIFOLD"
        except Exception:
            bo.solver = "EXACT"
        bake_modifiers(body)
        bpy.data.objects.remove(cutter)
    sm = body.modifiers.new("Smooth", "SMOOTH")
    sm.factor = 0.6
    sm.iterations = B.smooth
    tex = bpy.data.textures.new("rough", "CLOUDS")
    tex.noise_scale = 0.045
    dp = body.modifiers.new("Rough", "DISPLACE")
    dp.texture = tex
    dp.strength = B.rough
    dp.mid_level = 0.5
    dp.texture_coords = "GLOBAL"
    n0 = len(body.data.polygons)
    dc = body.modifiers.new("Decimate", "DECIMATE")
    dc.decimate_type = "COLLAPSE"
    dc.ratio = min(1.0, B.faces * 2 / max(n0 * 2, 1))  # faces = target body tris / 2
    dc.use_symmetry = True
    dc.symmetry_axis = "X"
    bake_modifiers(body)
    log(f"{B.name}: body {n0} -> {len(body.data.polygons)} faces")
    return body


# --------------------------------------------------------------------------- colour
def face_color(B, p, tag, n):
    base = V(*PAL[tag])
    if tag in SKIN_TAGS:
        m = noise.noise(p * 5.5 + V(3.1, 7.7, 1.3))
        m2 = noise.noise(p * 13.0 + V(9.2, 1.1, 4.4))
        if m + 0.35 * m2 > B.moss:
            base = V(*PAL["moss_light" if m2 > 0.35 else "moss" if m2 > -0.2 else "moss_dark"])
        else:
            f = noise.noise(V(p.x * 6.0, p.y * 6.0, p.z * 22.0) + V(1.7, 5.3, 2.2))
            if f > B.flesh:
                base = V(*PAL["flesh"])
            elif f > B.flesh - 0.12:
                base = base.lerp(V(*PAL["flesh"]), 0.45)
    elif tag in ("moss",):
        m2 = noise.noise(p * 11.0 + V(2.0, 3.0, 4.0))
        base = V(*PAL["moss_light" if m2 > 0.3 else "moss" if m2 > -0.25 else "moss_dark"])
    elif tag in ("cloth_dark", "cloth_olive", "cloth_wrap"):
        g = noise.noise(p * 8.0 + V(5.5, 2.5, 0.5))
        if g > 0.55:
            base = base.lerp(V(*PAL["moss"]), 0.6)
        elif g < -0.45:
            base = base * 0.75
    # per-facet jitter keeps the faceted, hand-painted read
    j = 1.0 + 0.07 * noise.noise(p * 40.0 + V(0.3, 0.6, 0.9))
    j *= 0.9 + 0.1 * max(0.0, n.z)  # slightly darker undersides
    return tuple(max(0.0, min(1.0, c * j)) for c in base)


def paint(ob, colors_per_face):
    me = ob.data
    attr = me.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
    for poly in me.polygons:
        c = colors_per_face[poly.index]
        for li in poly.loop_indices:
            attr.data[li].color_srgb = (*c, 1.0)
    me.color_attributes.active_color = attr


def classify(B, p):
    for pr in B.negs:
        d, _ = Builder.sdf(p, pr)
        if d < 0.006:
            return pr["tag"]
    for pr in B.paints:
        q = pr["inv"] @ (p - pr["c"])
        k = V(q.x / pr["r"].x, q.y / pr["r"].y, q.z / pr["r"].z).length
        if k + 0.25 * noise.noise(p * 30.0 + V(4.0, 1.0, 2.0)) < 1.0:
            return pr["tag"]
    best, bd = None, 9.0
    for pr in B.prims:
        d, _ = Builder.sdf(p, pr)
        d = abs(d) + pr["bias"]
        if d < bd:
            best, bd = pr, d
    return best["tag"]


# --------------------------------------------------------------------------- rig
BONES = [
    ("Hips", "hips", "spine", None),
    ("Spine", "spine", "spine1", "Hips"),
    ("Spine1", "spine1", "spine2", "Spine"),
    ("Spine2", "spine2", "neck", "Spine1"),
    ("Neck", "neck", "head", "Spine2"),
    ("Head", "head", "headtop", "Neck"),
    ("*Shoulder", "clav", "arm", "Spine2"),
    ("*Arm", "arm", "forearm", "*Shoulder"),
    ("*ForeArm", "forearm", "hand", "*Arm"),
    ("*Hand", "hand", "handend", "*ForeArm"),
    ("*UpLeg", "upleg", "leg", "Hips"),
    ("*Leg", "leg", "foot", "*UpLeg"),
    ("*Foot", "foot", "toe", "*Leg"),
    ("*ToeBase", "toe", "toeend", "*Foot"),
]


def build_armature(B):
    ad = bpy.data.armatures.new(B.name + "_rig")
    rig = bpy.data.objects.new("Armature", ad)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, h, t, par in BONES:
        for s, side in (([1, "Left"], [-1, "Right"]) if "*" in name else ([1, ""],)):
            def jp(k):
                p = V(*B.joints[k])
                return V(p.x * s, p.y, p.z) if "*" in name else p
            b = ad.edit_bones.new(name.replace("*", side))
            b.head, b.tail = jp(h), jp(t)
            b.roll = 0.0
            if par:
                b.parent = ad.edit_bones[par.replace("*", side)]
                b.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def skin(B, body, parts_ob, rig):
    groups = {}

    def g(ob, n):
        k = (ob.name, n)
        if k not in groups:
            groups[k] = ob.vertex_groups.get(n) or ob.vertex_groups.new(name=n)
        return groups[k]

    for v in body.data.vertices:
        p = v.co
        sd = [(Builder.sdf(p, pr), pr) for pr in B.prims]
        m = min(s[0][0] for s in sd)
        acc = defaultdict(float)
        for (d, t), pr in sd:
            if d - m > 0.045:
                continue
            w = math.exp(-(d - m) / 0.011)
            for bn, bw in Builder.bone_weights(pr, t).items():
                acc[bn] += w * bw
        top = sorted(acc.items(), key=lambda kv: -kv[1])[:4]
        tot = sum(w for _, w in top)
        for bn, w in top:
            if w / tot > 0.01:
                g(body, bn).add([v.index], w / tot, "REPLACE")
    for ob in [body, parts_ob] if parts_ob else [body]:
        ob.parent = rig
        mod = ob.modifiers.new("Armature", "ARMATURE")
        mod.object = rig


def build_parts(B):
    if not B.parts:
        return None
    me_parts = []
    bm_all = bmesh.new()
    vg_of_vert = []
    tags = []
    for bm, tag, bone in B.parts:
        off = len(bm_all.verts)
        me = bpy.data.meshes.new("tmp")
        bm.to_mesh(me)
        bm.free()
        bm_all.from_mesh(me)
        bpy.data.meshes.remove(me)
        bm_all.verts.ensure_lookup_table()
        n = len(bm_all.verts) - off
        vg_of_vert += [bone] * n
        tags.append((off, off + n, tag))
    ob = obj_from_bm(bm_all, B.name + "_parts")
    for i, v in enumerate(ob.data.vertices):
        vg = ob.vertex_groups.get(vg_of_vert[i]) or ob.vertex_groups.new(name=vg_of_vert[i])
        vg.add([i], 1.0, "REPLACE")
    cols = []
    for poly in ob.data.polygons:
        vi = poly.vertices[0]
        tag = next(t for a, b, t in tags if a <= vi < b)
        c = poly.center
        cols.append(face_color(B, c, tag, poly.normal) if tag in SKIN_TAGS | {"moss"} else
                    tuple(min(1.0, x * (1.0 + 0.06 * noise.noise(c * 37.0))) for x in PAL[tag]))
    paint(ob, cols)
    return ob


def finish(B, outdir):
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    body = build_body(B)
    cols = [face_color(B, poly.center, classify(B, poly.center), poly.normal) for poly in body.data.polygons]
    paint(body, cols)
    parts = build_parts(B)
    rig = build_armature(B)
    skin(B, body, parts, rig)
    # one mesh, one vertex-coloured material, flat facets
    if parts:
        bpy.ops.object.select_all(action="DESELECT")
        parts.select_set(True)
        body.select_set(True)
        bpy.context.view_layer.objects.active = body
        parts.modifiers.clear()
        bpy.ops.object.join()
    for p in body.data.polygons:
        p.use_smooth = False
    mat = bpy.data.materials.new(B.name + "_mat")
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    ca = nt.nodes.new("ShaderNodeVertexColor")
    ca.layer_name = "Color"
    nt.links.new(ca.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.85
    body.data.materials.clear()
    body.data.materials.append(mat)
    body.name = B.name
    ntri = sum(len(p.vertices) - 2 for p in body.data.polygons)
    unweighted = sum(1 for v in body.data.vertices if not any(gw.weight > 0 for gw in v.groups))
    log(f"{B.name}: {len(body.data.polygons)} faces / {ntri} tris, {len(body.data.vertices)} verts, "
        f"unweighted verts: {unweighted}")
    os.makedirs(outdir, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = body
    path = os.path.join(outdir, f"{B.name}.glb")
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB",
                              export_vertex_color="ACTIVE", export_animations=False, export_skins=True)
    log("wrote", path)
    return body, rig


# --------------------------------------------------------------------------- previews
def preview(B, body, outdir):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "VERTEX"
    sc.display.shading.show_cavity = False
    sc.render.film_transparent = False
    sc.world = sc.world or bpy.data.worlds.new("w")
    sc.render.resolution_x, sc.render.resolution_y = 560, 760
    cam_d = bpy.data.cameras.new("cam")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = B.height * 1.12
    cam = bpy.data.objects.new("cam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    for i, yaw in enumerate([0, 90, 35, 180]):
        a = math.radians(yaw)
        pos = V(math.sin(a) * 6, -math.cos(a) * 6, B.height * 0.5)
        cam.location = pos
        cam.rotation_euler = (V(0, 0, B.height * 0.5) - pos).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(outdir, f"{B.name}_{i}.png")
        bpy.ops.render.render(write_still=True)


# =========================================================================== RUNNER
def runner():
    B = Builder("runner", 1.8)
    B.moss, B.flesh, B.faces, B.voxel = 0.55, 0.5, 1700, 0.006
    J = B.joints = {
        "hips": (0, 0.0, 0.97), "spine": (0, 0.0, 1.07), "spine1": (0, 0.0, 1.2), "spine2": (0, 0.01, 1.33),
        "neck": (0, -0.01, 1.49), "head": (0, -0.04, 1.58), "headtop": (0, -0.03, 1.8),
        "clav": (0.03, 0.0, 1.45), "arm": (0.178, 0.01, 1.44), "forearm": (0.218, 0.0, 1.16),
        "hand": (0.248, -0.035, 0.9), "handend": (0.258, -0.06, 0.8),
        "upleg": (0.092, 0.0, 0.94), "leg": (0.1, -0.015, 0.52), "foot": (0.105, 0.02, 0.085),
        "toe": (0.105, -0.085, 0.025), "toeend": (0.105, -0.16, 0.02),
    }
    sk = "skin"
    # torso: lean, ribcage tapering into a narrow waist
    B.ell((0, 0.01, 0.98), (0.148, 0.1, 0.11), "cloth_dark", "Hips")
    B.ell((0, 0.0, 1.12), (0.12, 0.08, 0.13), sk, "Spine")
    for z in (1.06, 1.115, 1.17):
        B.ell((0.03, -0.062, z), (0.028, 0.02, 0.024), sk, "Spine", mirror=True)
    B.ell((0, 0.012, 1.3), (0.158, 0.1, 0.14), sk, "Spine1")
    B.ell((0.07, -0.06, 1.345), (0.072, 0.04, 0.052), sk, "Spine2", mirror=True)
    B.ell((0, 0.03, 1.42), (0.13, 0.065, 0.06), sk, "Spine2")
    B.paint((0.07, -0.08, 1.37), (0.08, 0.06, 0.07), "moss", mirror=False)
    B.paint((-0.05, -0.09, 1.26), (0.05, 0.05, 0.08), "flesh")
    B.paint((0.09, 0.09, 1.3), (0.07, 0.05, 0.1), "flesh")
    B.paint((-0.06, 0.1, 1.38), (0.07, 0.05, 0.06), "moss")
    # neck: sinew strands over skin
    B.cap((0, 0.0, 1.42), (0, -0.025, 1.56), 0.05, 0.043, sk, "Neck", parent="Spine2", child="Head")
    B.cap((0.024, -0.035, 1.44), (0.012, -0.055, 1.56), 0.013, 0.01, "sinew", "Neck", mirror=True, bias=-0.003)
    # head: bald skull, gaunt cheeks, gaping jaw, pointed ears
    B.ell((0, -0.015, 1.7), (0.083, 0.098, 0.098), "skin_pale", "Head")
    B.ell((0, -0.07, 1.6), (0.062, 0.055, 0.075), "skin_pale", "Head")
    B.ell((0, -0.095, 1.675), (0.07, 0.03, 0.022), "skin_pale", "Head")  # brow
    B.ell((0.045, -0.075, 1.625), (0.022, 0.025, 0.02), "skin_pale", "Head", mirror=True)  # cheekbones
    B.paint((0.02, -0.06, 1.78), (0.05, 0.06, 0.04), "flesh")  # scalp wound
    B.paint((0, -0.06, 1.62), (0.03, 0.08, 0.035), "flesh")
    B.neg((0, -0.115, 1.585), (0.032, 0.05, 0.048), "mouth")
    B.neg((0.031, -0.098, 1.655), (0.018, 0.02, 0.014), "socket", mirror=True)
    B.ball((0.03, -0.085, 1.653), (0.008, 0.008, 0.007), "eye", "Head", mirror=True)
    for i in range(4):  # teeth
        x = -0.021 + i * 0.014
        B.cone((x, -0.112, 1.622), (x * 0.9, -0.118, 1.603), 0.0055, 0.0, "bone", "Head", 4)
        B.cone((x, -0.112, 1.548), (x * 0.9, -0.116, 1.567), 0.0055, 0.0, "bone", "Head", 4)
    B.slab([(0.075, -0.02, 1.68), (0.078, 0.01, 1.66), (0.112, 0.03, 1.73)], (-0.008, 0, 0), "skin_pale",
           "Head", mirror=True)
    # arms: wiry, moss over the deltoids, wounds on the forearms
    B.ell((0.175, 0.0, 1.415), (0.06, 0.06, 0.07), sk, "*Arm", mirror=True)
    B.paint((0.19, 0.0, 1.45), (0.075, 0.08, 0.065), "moss", mirror=True)
    B.cap(J["arm"], J["forearm"], 0.047, 0.037, sk, "*Arm", parent="Spine2", child="*ForeArm", mirror=True)
    B.ell((0.2, -0.028, 1.3), (0.034, 0.034, 0.07), sk, "*Arm", mirror=True)
    B.cap(J["forearm"], J["hand"], 0.041, 0.029, sk, "*ForeArm", parent="*Arm", child="*Hand", mirror=True)
    B.paint((0.235, -0.03, 1.05), (0.04, 0.04, 0.06), "flesh", mirror=True)
    B.paint((0.22, 0.02, 1.12), (0.05, 0.04, 0.05), "moss", mirror=True)
    B.ell((0.255, -0.045, 0.86), (0.022, 0.042, 0.05), sk, "*Hand", mirror=True)
    # fingers: long, bony, hooked forward, dark claws
    for i, (dy, ln) in enumerate(((-0.077, 0.08), (-0.056, 0.09), (-0.035, 0.085), (-0.016, 0.072))):
        x = 0.262
        p0 = (x, dy, 0.82)
        p1 = (x + 0.004, dy - 0.014, 0.82 - ln * 0.55)
        p2 = (x + 0.006, dy - 0.034, 0.82 - ln)
        B.chain([p0, p1, p2], [0.013, 0.011, 0.0085], sk, "*Hand", 5, mirror=True, tip_tag="keratin", tip_len=0.02)
    B.chain([(0.247, -0.07, 0.88), (0.24, -0.1, 0.84), (0.238, -0.117, 0.8)], [0.013, 0.011, 0.009], sk,
            "*Hand", 5, mirror=True, tip_tag="keratin", tip_len=0.016)
    # legs: shorts to just above the knee, bony knees, bare feet, moss on the shins
    B.cap(J["upleg"], (0.1, -0.008, 0.64), 0.088, 0.072, "cloth_dark", "*UpLeg", parent="Hips", mirror=True)
    B.cap(J["upleg"], J["leg"], 0.075, 0.05, sk, "*UpLeg", parent="Hips", child="*Leg", mirror=True)
    B.ell((0.1, -0.048, 0.52), (0.042, 0.035, 0.048), sk, "*Leg", mirror=True)
    B.cap(J["leg"], J["foot"], 0.05, 0.033, sk, "*Leg", parent="*UpLeg", child="*Foot", mirror=True)
    B.ell((0.1, 0.028, 0.37), (0.043, 0.043, 0.1), sk, "*Leg", mirror=True)
    B.paint((0.1, -0.03, 0.42), (0.06, 0.06, 0.07), "moss", mirror=True)
    B.paint((0.1, -0.04, 0.52), (0.05, 0.04, 0.04), "flesh", mirror=True)
    B.ell((0.105, -0.045, 0.04), (0.043, 0.1, 0.035), sk, "*Foot", mirror=True)
    for i in range(4):
        x = 0.085 + i * 0.013
        B.cone((x, -0.12, 0.025), (x, -0.165, 0.016), 0.009, 0.006, sk, "*ToeBase", 4, mirror=True)
    # belt and torn hem
    B.ring(1.035, 0.15, 0.106, 0.04, 0.012, "belt", "Hips", y0=0.008)
    B.cone((0, -0.116, 1.035), (0, -0.126, 1.035), 0.026, 0.026, "metal", "Hips", 4)
    B.strips(0.665, 0.08, 0.07, 7, 0.09, 0.035, "cloth_dark", "*UpLeg", seed=1, x0=0.1, mirror=True)
    return B


# =========================================================================== BRUTE
def brute():
    B = Builder("brute", 2.4)
    B.moss, B.flesh, B.faces, B.voxel, B.rough = 0.42, 0.5, 2300, 0.009, 0.012
    J = B.joints = {
        "hips": (0, 0.0, 1.05), "spine": (0, 0.0, 1.2), "spine1": (0, 0.01, 1.42), "spine2": (0, 0.02, 1.64),
        "neck": (0, -0.03, 1.92), "head": (0, -0.08, 2.0), "headtop": (0, -0.08, 2.34),
        "clav": (0.08, 0.02, 1.84), "arm": (0.4, 0.04, 1.8), "forearm": (0.5, 0.0, 1.3),
        "hand": (0.555, -0.05, 0.86), "handend": (0.57, -0.09, 0.62),
        "upleg": (0.19, 0.0, 1.0), "leg": (0.22, -0.03, 0.55), "foot": (0.235, 0.02, 0.12),
        "toe": (0.235, -0.13, 0.04), "toeend": (0.235, -0.25, 0.03),
    }
    sk = "skin_brute"
    B.ell((0, 0.02, 1.05), (0.31, 0.22, 0.19), "cloth_olive", "Hips")
    B.ell((0, -0.02, 1.3), (0.29, 0.22, 0.2), sk, "Spine")
    for z in (1.22, 1.32, 1.42):
        B.ell((0.07, -0.2, z), (0.065, 0.04, 0.05), sk, "Spine", mirror=True)
    B.ell((0, 0.02, 1.6), (0.4, 0.28, 0.26), sk, "Spine1")
    B.ell((0.16, -0.17, 1.66), (0.17, 0.1, 0.13), sk, "Spine2", mirror=True)
    B.ell((0.24, 0.1, 1.58), (0.13, 0.15, 0.2), sk, "Spine1", mirror=True)  # lats
    B.ell((0, 0.1, 1.86), (0.3, 0.2, 0.15), "moss", "Spine2")              # trapezius hump
    B.ell((0.18, -0.05, 1.86), (0.16, 0.16, 0.12), "moss", "Spine2", mirror=True)
    B.ell((0.12, -0.2, 1.74), (0.08, 0.05, 0.06), "moss", "Spine2", mirror=True, bias=-0.004)
    # exposed spinal ridge on the back: the weak point
    for i in range(6):
        B.ell((0, 0.26 - i * 0.004, 1.38 + i * 0.09), (0.06, 0.04, 0.05), "flesh", "Spine1" if i < 3 else "Spine2",
              bias=-0.006)
        B.cone((0, 0.27, 1.4 + i * 0.09), (0, 0.33, 1.42 + i * 0.09), 0.025, 0.0, "bone",
               "Spine1" if i < 3 else "Spine2", 4)
    # head sunk between the shoulders
    B.cap((0, 0.0, 1.85), (0, -0.06, 2.0), 0.15, 0.12, sk, "Neck", parent="Spine2", child="Head")
    B.ell((0, -0.08, 2.15), (0.115, 0.125, 0.15), "skin_pale", "Head")
    B.ell((0, -0.17, 2.16), (0.11, 0.045, 0.04), "skin_pale", "Head")  # heavy brow
    B.ell((0, -0.155, 2.04), (0.095, 0.07, 0.065), "skin_pale", "Head")  # jaw
    B.ell((0, -0.03, 2.25), (0.06, 0.1, 0.06), "flesh", "Head", bias=-0.003)  # cranial ridge
    B.neg((0, -0.215, 2.03), (0.045, 0.03, 0.022), "mouth")
    B.neg((0.042, -0.19, 2.11), (0.022, 0.02, 0.016), "socket", mirror=True)
    B.ball((0.04, -0.178, 2.108), (0.01, 0.01, 0.008), "eye", "Head", mirror=True)
    for i in range(5):
        x = -0.03 + i * 0.015
        B.cone((x, -0.212, 2.047), (x, -0.22, 2.03), 0.006, 0.0, "bone", "Head", 4)
    B.cone((0.07, -0.15, 2.19), (0.12, -0.07, 2.27), 0.022, 0.0, "bone", "Head", 4, mirror=True)  # brow horns
    B.paint((0.05, -0.12, 2.22), (0.05, 0.06, 0.05), "moss")
    B.paint((-0.1, -0.2, 1.6), (0.12, 0.08, 0.12), "moss")
    B.paint((0.12, -0.24, 1.45), (0.1, 0.06, 0.08), "flesh")
    # arms: armoured shoulders with spikes, huge forearms, giant hands
    B.ell((0.42, 0.03, 1.82), (0.2, 0.2, 0.18), "moss", "*Arm", mirror=True)
    for (dx, dy, dz, ox, oz) in ((0.0, 0.0, 0.15, 0.04, 0.14), (0.12, -0.05, 0.1, 0.12, 0.08), (0.12, 0.1, 0.08, 0.1, 0.1),
                                 (-0.05, 0.12, 0.13, 0.0, 0.14)):
        b = V(0.42 + dx, 0.03 + dy, 1.82 + dz)
        B.cone(tuple(b - V(ox, 0, oz) * 0.4), tuple(b + V(ox, 0, oz)), 0.04, 0.0, "bone", "*Arm", 5, mirror=True)
    B.cap(J["arm"], J["forearm"], 0.16, 0.13, sk, "*Arm", parent="Spine2", child="*ForeArm", mirror=True)
    B.ell((0.44, -0.08, 1.55), (0.1, 0.09, 0.14), sk, "*Arm", mirror=True)
    B.cap(J["forearm"], J["hand"], 0.15, 0.12, sk, "*ForeArm", parent="*Arm", child="*Hand", mirror=True)
    B.ell((0.54, 0.02, 1.15), (0.13, 0.12, 0.17), "moss", "*ForeArm", mirror=True, bias=-0.002)
    for i in range(3):
        b = V(0.62, 0.04, 1.25 - i * 0.12)
        B.cone(tuple(b - V(0.06, 0, 0)), tuple(b + V(0.07, 0.02, 0.03)), 0.028, 0.0, "bone", "*ForeArm", 4, mirror=True)
    B.cap((0.535, -0.025, 0.98), (0.548, -0.04, 0.9), 0.13, 0.125, "cloth_wrap", "*ForeArm", mirror=True, bias=-0.003)
    B.ell((0.56, -0.06, 0.78), (0.07, 0.11, 0.12), sk, "*Hand", mirror=True)
    for i, (dy, ln) in enumerate(((-0.14, 0.14), (-0.09, 0.16), (-0.04, 0.155), (0.01, 0.13))):
        p0 = (0.565, dy, 0.7)
        B.chain([p0, (0.57, dy - 0.03, 0.7 - ln * 0.55), (0.565, dy - 0.07, 0.7 - ln)], [0.036, 0.03, 0.025], sk,
                "*Hand", 6, mirror=True, tip_tag="keratin", tip_len=0.03)
    B.chain([(0.53, -0.14, 0.8), (0.52, -0.2, 0.73), (0.52, -0.23, 0.66)], [0.038, 0.032, 0.026], sk, "*Hand", 6,
            mirror=True, tip_tag="keratin", tip_len=0.025)
    # legs: torn olive trousers to the shin, armoured knees, broad bare feet
    B.cap(J["upleg"], J["leg"], 0.2, 0.15, "cloth_olive", "*UpLeg", parent="Hips", child="*Leg", mirror=True)
    B.cap(J["leg"], (0.23, 0.0, 0.3), 0.15, 0.13, "cloth_olive", "*Leg", parent="*UpLeg", mirror=True)
    B.cap(J["leg"], J["foot"], 0.13, 0.1, sk, "*Leg", parent="*UpLeg", child="*Foot", mirror=True)
    B.ell((0.22, -0.13, 0.56), (0.11, 0.07, 0.1), "moss", "*Leg", mirror=True, bias=-0.004)
    B.ell((0.235, -0.07, 0.06), (0.1, 0.18, 0.065), sk, "*Foot", mirror=True)
    for i in range(5):
        x = 0.18 + i * 0.028
        B.cone((x, -0.2, 0.045), (x, -0.27, 0.03), 0.02, 0.014, sk, "*ToeBase", 5, mirror=True)
    B.ring(1.17, 0.31, 0.225, 0.07, 0.018, "belt", "Hips", y0=-0.01)
    B.cone((0, -0.235, 1.17), (0, -0.25, 1.17), 0.045, 0.045, "metal", "Hips", 4)
    B.strips(0.3, 0.14, 0.13, 8, 0.14, 0.07, "cloth_olive", "*Leg", seed=4, x0=0.23, mirror=True)
    return B


# =========================================================================== STALKER
def stalker():
    B = Builder("stalker", 1.8)
    B.moss, B.flesh, B.faces, B.voxel, B.rough = 0.38, 0.4, 1900, 0.005, 0.004
    J = B.joints = {
        "hips": (0, 0.0, 0.86), "spine": (0, 0.0, 0.96), "spine1": (0, 0.0, 1.1), "spine2": (0, 0.01, 1.25),
        "neck": (0, -0.01, 1.4), "head": (0, -0.05, 1.5), "headtop": (0, -0.06, 1.74),
        "clav": (0.03, 0.0, 1.38), "arm": (0.145, 0.01, 1.37), "forearm": (0.19, 0.0, 1.03),
        "hand": (0.225, -0.03, 0.68), "handend": (0.235, -0.05, 0.6),
        "upleg": (0.08, 0.0, 0.83), "leg": (0.09, -0.012, 0.45), "foot": (0.095, 0.025, 0.07),
        "toe": (0.095, -0.08, 0.02), "toeend": (0.095, -0.17, 0.012),
    }
    sk = "skin_stalker"
    B.ell((0, 0.01, 0.86), (0.12, 0.09, 0.1), "cloth_olive", "Hips")
    B.cap((0, 0.0, 0.92), (0, 0.0, 1.14), 0.07, 0.085, sk, "Spine", parent="Hips", child="Spine1")
    B.paint((0, -0.06, 1.03), (0.03, 0.04, 0.1), "flesh")
    B.paint((0.05, 0.05, 1.0), (0.04, 0.04, 0.12), "sinew", mirror=True)
    for z in (0.97, 1.03, 1.09):  # segmented abdominal plates
        B.ell((0.026, -0.058, z), (0.026, 0.02, 0.024), "moss", "Spine", mirror=True, bias=-0.004)
    B.ell((0, 0.012, 1.24), (0.112, 0.07, 0.14), sk, "Spine1")
    B.ell((0.075, 0.01, 1.35), (0.085, 0.045, 0.035), sk, "Spine2", mirror=True)  # shoulder girdle
    B.paint((0, 0.0, 1.31), (0.16, 0.13, 0.06), "cloth_wrap")  # torn vest band
    B.paint((0.07, 0.02, 1.33), (0.07, 0.1, 0.05), "moss", mirror=True)
    B.ell((0, 0.035, 1.34), (0.11, 0.05, 0.05), sk, "Spine2")
    B.ell((0.06, 0.04, 1.36), (0.05, 0.04, 0.03), "moss", "Spine2", mirror=True, bias=-0.003)
    for i in range(4):  # ribs showing below the wrap
        z = 1.12 + i * 0.025
        B.cap((0.015, -0.066, z), (0.09, -0.03, z + 0.01), 0.0065, 0.0055, "sinew", "Spine1", mirror=True, bias=-0.004)
    # long sinewy neck; smooth eyeless egg head; huge bat ears
    B.cap((0, 0.0, 1.36), (0, -0.04, 1.52), 0.032, 0.028, sk, "Neck", parent="Spine2", child="Head")
    B.paint((0.014, -0.03, 1.45), (0.009, 0.02, 0.07), "sinew", mirror=True)
    B.cap((0, -0.03, 1.665), (0, -0.115, 1.555), 0.078, 0.036, "egg", "Head")  # egg: cranium tapering to chin
    B.ell((0, -0.07, 1.54), (0.04, 0.05, 0.035), "sinew", "Head", bias=0.004)
    for side in (1,):
        B.slab([(0.058, -0.04, 1.66), (0.06, 0.0, 1.62), (0.12, 0.03, 1.64), (0.2, 0.05, 1.72),
                (0.14, 0.0, 1.71), (0.065, -0.05, 1.7)], (0, 0.01, 0), "ear_in", "Head", mirror=True)
        B.slab([(0.058, -0.03, 1.665), (0.06, 0.012, 1.62), (0.125, 0.044, 1.645), (0.208, 0.062, 1.728),
                (0.142, 0.012, 1.716), (0.065, -0.04, 1.705)], (0, 0.008, 0), "skin_stalker", "Head", mirror=True)
    # arms: very long and thin, bony elbows, long hooked claws
    B.ell((0.14, 0.0, 1.35), (0.04, 0.04, 0.05), sk, "*Arm", mirror=True)
    B.cap(J["arm"], J["forearm"], 0.03, 0.024, sk, "*Arm", parent="Spine2", child="*ForeArm", mirror=True)
    B.ell((0.19, 0.02, 1.03), (0.024, 0.026, 0.03), "bone", "*ForeArm", mirror=True, bias=-0.002)
    B.cap(J["forearm"], J["hand"], 0.026, 0.017, sk, "*ForeArm", parent="*Arm", child="*Hand", mirror=True)
    B.ell((0.2, 0.0, 0.9), (0.02, 0.025, 0.05), "flesh", "*ForeArm", mirror=True, bias=-0.003)
    B.ell((0.23, -0.04, 0.645), (0.016, 0.03, 0.04), sk, "*Hand", mirror=True)
    for i, (dy, ln) in enumerate(((-0.07, 0.17), (-0.052, 0.19), (-0.034, 0.18), (-0.018, 0.15))):
        p0 = (0.234, dy, 0.615)
        B.chain([p0, (0.24, dy - 0.012, 0.615 - ln * 0.4), (0.243, dy - 0.03, 0.615 - ln * 0.78),
                 (0.24, dy - 0.055, 0.615 - ln)], [0.0085, 0.007, 0.0058, 0.0045], "bone", "*Hand", 5,
                mirror=True, tip_tag="keratin", tip_len=0.03)
    B.chain([(0.222, -0.065, 0.66), (0.21, -0.1, 0.61), (0.205, -0.125, 0.56)], [0.008, 0.0065, 0.005], "bone",
            "*Hand", 5, mirror=True, tip_tag="keratin", tip_len=0.022)
    # legs: thin, knobbly knees, long-toed feet; olive shorts to the knee
    B.cap(J["upleg"], (0.088, -0.006, 0.57), 0.075, 0.064, "cloth_olive", "*UpLeg", parent="Hips", mirror=True)
    B.cap(J["upleg"], J["leg"], 0.058, 0.038, sk, "*UpLeg", parent="Hips", child="*Leg", mirror=True)
    B.ell((0.09, -0.032, 0.46), (0.027, 0.026, 0.033), "bone", "*Leg", mirror=True)
    B.cap(J["leg"], J["foot"], 0.036, 0.024, sk, "*Leg", parent="*UpLeg", child="*Foot", mirror=True)
    B.paint((0.092, 0.0, 0.3), (0.045, 0.045, 0.08), "moss", mirror=True)
    B.ell((0.095, -0.035, 0.035), (0.03, 0.085, 0.028), sk, "*Foot", mirror=True)
    for i in range(4):
        x = 0.075 + i * 0.013
        B.chain([(x, -0.1, 0.02), (x, -0.15, 0.012), (x, -0.18, 0.006)], [0.007, 0.0055, 0.004], sk, "*ToeBase", 4,
                mirror=True, tip_tag="keratin", tip_len=0.012)
    B.ring(0.93, 0.12, 0.092, 0.035, 0.01, "belt", "Hips", y0=0.008)
    B.cone((0, -0.087, 0.93), (0, -0.097, 0.93), 0.022, 0.022, "metal", "Hips", 4)
    B.strips(0.6, 0.07, 0.062, 7, 0.12, 0.03, "cloth_olive", "*UpLeg", seed=2, x0=0.088, mirror=True)
    B.strips(1.27, 0.108, 0.07, 9, 0.07, 0.03, "cloth_wrap", "Spine1", seed=5)
    return B


KINDS = {"runner": runner, "brute": brute, "stalker": stalker}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ap.add_argument("--kinds", default="runner,brute,stalker")
    ap.add_argument("--out", default=os.path.join(root, "assets", "infected"))
    ap.add_argument("--preview", default="")
    a = ap.parse_args(argv)
    for k in a.kinds.split(","):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        B = KINDS[k]()
        body, rig = finish(B, os.path.join(a.out, k))
        if a.preview:
            preview(B, body, a.preview)


if __name__ == "__main__":
    main()
