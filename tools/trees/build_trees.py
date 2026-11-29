"""
Builds the low-poly conifers for Godot 4: seeded meshes, checks, review renders, .blend and .glb.

  blender -b --factory-startup -P build_trees.py -- [--only spruce_a,fir_a] [--no-render] [--out DIR]

WARNING: it clears the open scene. The .blend and renders/ go next to this script; the .glb files
go to assets/trees (or DIR). Metres, Z up, origin at the base of the trunk. The same seed always
gives the same tree; add a row to TREES for a new one.

Foliage is real geometry, no alpha cards. A frond is a twig with a row of swept needle blades on
each side, folded down along the twig. Blades are single-sided here; the game draws both sides
(shaders/foliage.gdshader).
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
TRI_BUDGET = (200, 1200)

# Linear base colours, used for the review renders. The game maps the names to Mats keys.
COLORS = {
    "bark_conifer": (0.075, 0.034, 0.021),
    "needles_spruce": (0.090, 0.115, 0.018),
    "needles_fir": (0.080, 0.185, 0.030),
    "needles_orange": (0.480, 0.110, 0.022),
    "needles_amber": (0.300, 0.105, 0.016),
}

# style: spruce = dense drooping skirts, fir = open tiers with broad sprays, dead = bare snag
TREES = {
    # name: style, seed, height, crown radius, first branch (fraction), trunk radius, needles
    "spruce_a": ("spruce", 1, 10.2, 2.15, 0.23, 0.24, "needles_spruce"),
    "spruce_b": ("spruce", 2, 9.0, 2.00, 0.22, 0.23, "needles_spruce"),
    "spruce_c": ("spruce", 3, 11.4, 2.10, 0.27, 0.26, "needles_spruce"),
    "spruce_orange": ("spruce", 4, 8.8, 1.90, 0.24, 0.22, "needles_orange"),
    "fir_a": ("fir", 11, 9.4, 2.10, 0.30, 0.22, "needles_fir"),
    "fir_b": ("fir", 12, 8.4, 1.95, 0.29, 0.20, "needles_fir"),
    "fir_amber": ("fir", 13, 9.0, 2.05, 0.31, 0.21, "needles_amber"),
    "dead_a": ("dead", 21, 7.4, 1.75, 0.22, 0.21, ""),
}


def lerp(a, b, t):
    return a + (b - a) * t


class Tree:
    def __init__(self, name, lod=False):
        self.name, self.lod, self.frond_i = name, lod, 0
        self.style, self.seed, self.height, self.radius, self.base, self.trunk_r, self.needles = TREES[name]
        self.rng = random.Random(self.seed * 7919)
        self.verts, self.faces, self.mats, self.cols = [], [], [], []
        self.parts = {}
        self.part = "Trunk"
        # slow lean of the trunk
        self.bend_a = self.rng.uniform(0, math.tau)
        self.bend = self.height * self.rng.uniform(0.008, 0.018)
        self.bend_p = self.rng.uniform(0, math.tau)

    def u(self, a, b):
        return self.rng.uniform(a, b)

    def axis(self, z):
        t = z / self.height
        k = self.bend * math.sin(t * 4.2 + self.bend_p) * min(1.0, t * 4)
        return Vector((math.cos(self.bend_a) * k, math.sin(self.bend_a) * k, z))

    def face(self, pts, shades, mat):
        i = len(self.verts)
        self.verts += [Vector(p) for p in pts]
        self.faces.append(tuple(range(i, i + len(pts))))
        self.mats.append(mat)
        self.cols.append(shades)
        self.parts[self.part] = self.parts.get(self.part, 0) + len(pts) - 2

    def out_face(self, pts, shades, mat, hint):
        n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
        if n.dot(hint) < 0:
            pts, shades = pts[::-1], shades[::-1]
        self.face(pts, shades, mat)

    # -------------------------------------------------------------- wood

    def trunk(self):
        self.part = "Trunk"
        sides = 6
        zs = [-0.15, 0.22, 1.3, 0.32 * self.height, 0.62 * self.height, self.height * 0.985]
        rs = [1.5, 1.10, 0.92, 0.72, 0.36, 0.07]
        if self.style == "dead":
            zs[-1], rs[-1] = self.height, 0.10
        twist = self.u(0, 1)
        rings = []
        for z, r in zip(zs, rs):
            c = self.axis(max(z, 0))
            c.z = z
            ring = []
            for k in range(sides):
                a = math.tau * k / sides + twist + z * 0.04
                rr = self.trunk_r * r * self.u(0.93, 1.07)
                ring.append(c + Vector((math.cos(a) * rr, math.sin(a) * rr, 0)))
            rings.append(ring)
        shade = [0.50, 0.72, 0.95, 0.80, 0.70, 0.85]
        for i in range(len(rings) - 1):
            for k in range(sides):
                k2 = (k + 1) % sides
                q = [rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]]
                mid = sum(q, Vector()) / 4
                v = self.u(0.88, 1.08)
                s = [shade[i] * v, shade[i] * v, shade[i + 1] * v, shade[i + 1] * v]
                self.out_face(q, s, "bark_conifer", mid - self.axis(max(mid.z, 0)))
        top = sum(rings[-1], Vector()) / sides + Vector((0, 0, self.trunk_r * 0.3))
        for k in range(sides):
            q = [rings[-1][k], rings[-1][(k + 1) % sides], top]
            self.out_face(q, [0.9] * 3, "bark_conifer", Vector((0, 0, 1)) + q[0] - rings[-1][(k + 3) % sides])

    def cone(self, a, b, r, shade=(0.6, 0.9), sides=3):
        d = (b - a).normalized()
        side = d.cross(Vector((0, 0, 1)))
        side = side.normalized() if side.length > 1e-3 else Vector((1, 0, 0))
        up = side.cross(d)
        ring = [a + (side * math.cos(math.tau * k / sides + 0.5) + up * math.sin(math.tau * k / sides + 0.5)) * r
                for k in range(sides)]
        for k in range(sides):
            q = [ring[k], ring[(k + 1) % sides], b]
            self.out_face(q, [shade[0], shade[0], shade[1]], "bark_conifer", (q[0] + q[1]) / 2 - a)

    # -------------------------------------------------------------- foliage

    def frond(self, root, az, length, slope, curve, width, teeth, light, broad=False, wood=0.0, start=0.12):
        """One needle spray. slope/curve shape the twig (rise per metre out); light is its base shade.
        Each spray draws from its own generator, so the LOD keeps the full tree's branch layout."""
        keep_rng, self.rng = self.rng, random.Random(self.seed * 1000 + self.frond_i)
        self.frond_i += 1
        if not (self.lod and not broad and self.frond_i % 2 and length > 0.6):
            self._frond(root, az, length, slope, curve, width * (1.3 if self.lod else 1.0),
                        max(2, teeth // 2) if self.lod else teeth, light, broad and not self.lod,
                        0.0 if self.lod else wood, start)
        self.rng = keep_rng

    def _frond(self, root, az, length, slope, curve, width, teeth, light, broad, wood, start):
        out = Vector((math.cos(az), math.sin(az), 0))
        side = Vector((-out.y, out.x, 0))
        sway = self.u(-0.14, 0.14) * length
        roll = self.u(-0.25, 0.25)

        def at(t):
            return (root + out * (length * t) + side * (sway * t * t)
                    + Vector((0, 0, slope * length * t + curve * length * t * t)))

        def width_at(t):
            return width * min(1.0, 0.42 + 2.1 * t) * (1.0 - 0.78 * max(0.0, t - 0.30) / 0.70)

        tint = light * self.u(0.90, 1.10)
        if wood > 0:
            self.part = "Branches"
            self.cone(root - out * 0.03, at(0.62) + Vector((0, 0, -0.012)), wood)
        self.part = "Fronds"
        step = (1.0 - start) / teeth
        for s in (-1, 1):
            for i in range(teeth):
                t0 = start + i * step
                # Blades overlap along the twig, so the spray is solid inside and toothed outside.
                t1 = min(1.0, t0 + step * (1.45 if not broad else 1.30))
                a, b = at(t0), at(t1)
                w = width_at(t0 + step * 0.5) * self.u(0.82, 1.14)
                fwd = (b - a).normalized()
                sag = (self.u(0.62, 0.98) if not broad else self.u(0.34, 0.72)) + s * roll
                reach = side * s * w + out * w * self.u(0.50, 0.80)
                tip = a.lerp(b, 0.5) + reach + Vector((0, 0, -sag * w + min(fwd.z, 0.3) * w * 0.5))
                inner = tint * (0.50 + 0.25 * t0)
                outer = tint * (1.00 + 0.22 * t0)
                hint = Vector((0, 0, 1)) + out * 0.25 + side * s * 0.25
                if broad:
                    # a leafy lobe: kinked quad, split along its rib
                    m0 = a.lerp(tip, 0.62) - out * w * 0.14
                    m1 = b.lerp(tip, 0.50) + out * w * 0.22 + Vector((0, 0, 0.05 * w))
                    self.out_face([a, m0, tip], [inner, outer * 0.9, outer], self.needles, hint)
                    self.out_face([a, tip, m1], [inner, outer, outer * 0.88], self.needles, hint)
                else:
                    self.out_face([a, tip, b], [inner, outer, inner * 1.15], self.needles, hint)
        # end blade
        a = at(1.0 - step * 0.9)
        tip = at(1.0) + (at(1.0) - a).normalized() * width * 0.12
        w = width_at(0.9) * 0.55
        s0 = tint * 0.85
        self.out_face([a - side * w * 0.6, tip, a + side * w * 0.6], [s0, tint * 1.28, s0], self.needles,
                      Vector((0, 0, 1)) + out * 0.3)

    def spruce(self):
        h0, h1 = self.base * self.height, self.height * 0.955
        n = 74
        az = self.u(0, math.tau)
        for i in range(n):
            t = (i / (n - 1)) ** 0.92
            z = lerp(h0, h1, t) + self.u(-0.14, 0.14) * (1 - t)
            az += 2.39996 + self.u(-0.28, 0.28)
            # Irregular skirts: the radius pulses so the outline steps in and out.
            pulse = 1.0 + 0.13 * math.sin(t * 31.0 + self.seed)
            taper = (1.0 - t) ** 0.78 * (0.80 + 0.20 * min(1.0, t / 0.14))
            length = (self.radius * taper * pulse + 0.20) * self.u(0.84, 1.14)
            if i < 4:
                length *= 0.86
            droop = lerp(-0.30, 0.28, t ** 1.6)
            curve = lerp(-0.20, -0.14, t) + self.u(-0.07, 0.07)
            if self.rng.random() < 0.25:      # a few tips flick back up
                curve, droop = curve + 0.24, droop - 0.16
            teeth = 7 if length > 1.45 else (5 if length > 0.8 else 4)
            self.frond(self.axis(z), az, length, droop, curve, lerp(0.86, 0.36, t), teeth,
                       lerp(0.74, 1.15, t), wood=lerp(0.050, 0.0, t) if t < 0.45 else 0.0)
        self.leader(0.34)

    def fir(self):
        h0, h1 = self.base * self.height, self.height * 0.945
        tiers = 12
        az = self.u(0, math.tau)
        for k in range(tiers):
            t = k / (tiers - 1)
            z = lerp(h0, h1, t ** 0.94)
            count = 5 if t < 0.2 else (4 if t < 0.8 else 3)
            az += self.u(0.5, 1.0)
            lop = self.u(0, math.tau)         # each tier is longer on one side
            for j in range(count):
                a = az + math.tau * j / count + self.u(-0.24, 0.24)
                taper = (1.0 - t) ** 0.72 * (0.74 if k == 0 else 1.0)
                length = (self.radius * taper + 0.34) * self.u(0.74, 1.02) * (1 + 0.11 * math.cos(a - lop))
                slope = lerp(0.02, 0.42, t) + self.u(-0.07, 0.07)
                teeth = 4 if length > 1.0 else 3
                self.frond(self.axis(z + self.u(-0.22, 0.22) * (1 - t * 0.6)), a, length, slope,
                           -0.30 + self.u(-0.09, 0.07), lerp(0.92, 0.40, t), teeth, lerp(0.80, 1.14, t),
                           broad=True, wood=lerp(0.048, 0.014, t), start=lerp(0.22, 0.10, t))
        self.part = "Branches"
        for _ in range(0 if self.lod else 4):                    # dead stubs under the crown
            z = self.u(0.13, 0.27) * self.height
            a = self.u(0, math.tau)
            p = self.axis(z)
            self.cone(p, p + Vector((math.cos(a), math.sin(a), self.u(-0.25, 0.1))) * self.u(0.4, 0.75), 0.028)
        self.leader(0.30)

    def leader(self, size):
        """Short upright blades closing the top."""
        self.part = "Fronds"
        base = self.axis(self.height * 0.93)
        top = self.axis(self.height) + Vector((0, 0, size * 0.45))
        a0 = self.u(0, math.tau)
        for k in range(5):
            a = a0 + math.tau * k / 5
            o = Vector((math.cos(a), math.sin(a), 0))
            s = Vector((-o.y, o.x, 0))
            p = base + Vector((0, 0, 0.04 * k))
            self.out_face([p - s * 0.07, p + s * 0.07, top + o * 0.02], [0.9, 0.9, 1.35], self.needles, o)
            self.out_face([p - s * 0.10, p + s * 0.10, p + o * size * 0.95 + Vector((0, 0, size * 0.30))],
                          [0.85, 0.85, 1.3], self.needles, o + Vector((0, 0, 1)))

    def dead(self):
        self.part = "Branches"
        az = self.u(0, math.tau)
        n = 24
        for i in range(n):
            t = i / (n - 1)
            z = lerp(self.base, 0.95, t) * self.height
            az += 2.39996 + self.u(-0.4, 0.4)
            length = (self.radius * (1 - t) ** 0.6 + 0.22) * self.u(0.45, 1.15)
            o = Vector((math.cos(az), math.sin(az), 0))
            p = self.axis(z)
            elbow = p + o * length * 0.6 + Vector((0, 0, length * self.u(-0.22, 0.06)))
            self.cone(p, elbow, lerp(0.085, 0.030, t), sides=4)
            tip = elbow + (o + Vector((-o.y, o.x, 0)) * self.u(-0.5, 0.5)) * length * 0.45
            self.cone(p.lerp(elbow, 0.7), tip + Vector((0, 0, length * self.u(-0.25, 0.1))), lerp(0.048, 0.018, t))
            if length > 0.8:
                q = p.lerp(elbow, 0.5)
                s = Vector((-o.y, o.x, 0)) * self.rng.choice((-1, 1))
                self.cone(q, q + (o * 0.5 + s) * 0.4 + Vector((0, 0, self.u(-0.2, 0.1))), 0.022)

    # -------------------------------------------------------------- output

    def model(self):
        self.trunk()
        getattr(self, self.style)()

    def mesh_object(self, name, root):
        me = bpy.data.meshes.new(name)
        me.from_pydata(self.verts, [], self.faces)
        names = list(dict.fromkeys(self.mats))
        for n in names:
            me.materials.append(material(n))
        col = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        uv = me.uv_layers.new(name="UVMap")
        for p, mat, shades in zip(me.polygons, self.mats, self.cols):
            p.material_index = names.index(mat)
            p.use_smooth = False
            n = p.normal
            ax = max(range(3), key=lambda i: abs(n[i]))
            for li, s in zip(p.loop_indices, shades):
                s = min(max(s, 0.0), 1.5) / 1.5      # stored 0..1; the game multiplies back by 1.5
                col.data[li].color = (s, s, s, 1)
                c = me.vertices[me.loops[li].vertex_index].co
                uv.data[li].uv = [c[i] * 0.5 for i in range(3) if i != ax]
        me.validate()
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        ob.parent = root
        return ob

    def build(self):
        self.model()
        root = bpy.data.objects.new("".join(w.title() for w in self.name.split("_")) + "_Root", None)
        bpy.context.collection.objects.link(root)
        ob = self.mesh_object(self.name, root)
        lod = Tree(self.name, lod=True)
        lod.model()
        lo = lod.mesh_object(self.name + "_lod", root)
        lo.hide_render = True
        print("CHECK %-14s lod %d tris" % (self.name, sum(lod.parts.values())))
        # trunk collider, up to where the trunk gets thin
        w, h = self.trunk_r * 1.75, self.height * 0.45
        cm = bpy.data.meshes.new(self.name + "-colonly")
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation((0, 0, h / 2)) @ Matrix.Diagonal((w, w, h, 1)))
        bm.to_mesh(cm)
        co = bpy.data.objects.new(self.name + "-colonly", cm)
        bpy.context.collection.objects.link(co)
        co.parent = root
        co.hide_render = True
        return root, ob, co, lo

    def check(self, ob):
        tris = sum(self.parts.values())
        zs = [v.z for v in self.verts]
        r = max(math.hypot(v.x, v.y) for v in self.verts)
        low = min((v.z for f, m in zip(self.faces, self.mats) if m != "bark_conifer"
                   for v in (self.verts[i] for i in f)), default=0)
        degenerate = sum(1 for p in ob.data.polygons if p.area < 1e-6)
        ok = TRI_BUDGET[0] <= tris <= TRI_BUDGET[1] and not degenerate
        print("CHECK %-14s %4d tris %s  h %.2f  r %.2f  foliage from %.2f  degenerate %d  %s" % (
            self.name, tris, self.parts, max(zs), r, low, degenerate, "ok" if ok else "FAIL"))
        return ok


def material(name):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.use_backface_culling = False
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.95
    b.inputs["Base Color"].default_value = (*COLORS[name], 1)
    m.diffuse_color = (*COLORS[name], 1)
    return m


def export(path, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_active_vertex_color_when_no_material=True, export_animations=False)


# ------------------------------------------------------------------ review renders


def shade_materials():
    """Review only: multiply the vertex colours in. Run after export, so the .glb stays plain."""
    for m in bpy.data.materials:
        if m.name not in COLORS:
            continue
        nt = m.node_tree
        b = nt.nodes["Principled BSDF"]
        attr = nt.nodes.new("ShaderNodeVertexColor")
        attr.layer_name = "Col"
        mul = nt.nodes.new("ShaderNodeVectorMath")
        mul.operation = "MULTIPLY"
        mul.inputs[1].default_value = [c * 1.5 for c in COLORS[m.name]]
        nt.links.new(attr.outputs["Color"], mul.inputs[0])
        nt.links.new(mul.outputs[0], b.inputs["Base Color"])


def render(path, cam_pos, target, ortho=0.0, res=(512, 512), fov=55):
    sc = bpy.context.scene
    cam = sc.camera
    cam.location = cam_pos
    cam.rotation_euler = (Vector(target) - Vector(cam_pos)).to_track_quat("-Z", "Y").to_euler()
    cam.data.type = "ORTHO" if ortho else "PERSP"
    if ortho:
        cam.data.ortho_scale = ortho
    cam.data.angle = math.radians(fov)
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def studio():
    sc = bpy.context.scene
    engines = [e.identifier for e in sc.render.bl_rna.properties["engine"].enum_items]
    sc.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in engines else "BLENDER_EEVEE_NEXT"
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.57, 0.58, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    sc.world = w
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 3.0
    sun.data.color = (1.0, 0.94, 0.82)
    sun.rotation_euler = (math.radians(48), 0, math.radians(-40))
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation((0, 0, 0.9)) @ Matrix.Diagonal((0.5, 0.3, 1.8, 1)))
    me = bpy.data.meshes.new("Ref")
    bm.to_mesh(me)
    ref = bpy.data.objects.new("Ref18", me)
    sc.collection.objects.link(ref)
    return ref


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = argv[argv.index("--out") + 1] if "--out" in argv else os.path.join(HERE, "..", "..", "assets", "trees")
    out = os.path.abspath(out)
    only = argv[argv.index("--only") + 1].split(",") if "--only" in argv else list(TREES)
    os.makedirs(out, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    built, ok = [], True
    for n in only:
        tree = Tree(n)
        root, ob, co, lo = tree.build()
        ok &= tree.check(ob)
        export(os.path.join(out, n + ".glb"), [root, ob, co, lo])
        built.append((tree, root, ob, lo))
    for i, b in enumerate(built):
        b[1].location.x = i * 6.0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "trees.blend"))
    if "--no-render" not in argv:
        rd = os.path.join(HERE, "renders")
        os.makedirs(rd, exist_ok=True)
        shade_materials()
        ref = studio()
        for b in built:
            b[1].location.x = 0
        for tree, _, ob, _ in built:
            for o in built:
                o[2].hide_render = o[2] is not ob
            h, p = tree.height, os.path.join(rd, tree.name)
            ref.location = (-2.9, 0, 0)
            ref.hide_render = False
            render(p + "_front.png", (0, -30, h / 2), (0, 0, h / 2), ortho=h * 1.14)
            ref.location = (0, 2.9, 0)
            render(p + "_side.png", (30, 0, h / 2), (0, 0, h / 2), ortho=h * 1.14)
            ref.hide_render = True
            render(p + "_top.png", (0, 0, 30), (0, 0.001, 0), ortho=6.5)
            render(p + "_eye.png", (2.8, -2.8, 1.7), (0, 0, 3.6), fov=85)
        for i, b in enumerate(built):
            b[1].location.x = i * 5.2
            b[2].hide_render = False
        mid = (len(built) - 1) * 2.6
        render(os.path.join(rd, "lineup.png"), (mid, -60, 5.6), (mid, 0, 5.6), ortho=len(built) * 5.4,
               res=(1800, 560))
        for b in built:
            b[2].hide_render, b[3].hide_render = True, False
        render(os.path.join(rd, "lineup_lod.png"), (mid, -60, 5.6), (mid, 0, 5.6), ortho=len(built) * 5.4,
               res=(1800, 560))
    print("RESULT", "ok" if ok else "FAILED")
    if not ok:
        sys.exit(1)


main()
