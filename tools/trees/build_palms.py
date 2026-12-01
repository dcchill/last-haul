"""
Builds the low-poly palms for Godot 4, in the format scripts/art/tree_models.gd loads: the tree,
a "<name>_lod" mesh and a trunk collision box in each assets/trees/<name>.glb.

  blender -b --factory-startup -P build_palms.py -- [--no-render] [--out DIR] [--renders DIR]

Kept apart from build_trees.py so building palms never regenerates the conifers.
Metres, Z up, origin at the base of the trunk. The same seed always gives the same palm.
Foliage is real geometry, drawn from both sides by shaders/foliage.gdshader.
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
TRI_BUDGET = (150, 1200)
COLORS = {"bark_palm": (0.105, 0.075, 0.045), "needles_palm": (0.075, 0.125, 0.022),
          "needles_palm_dry": (0.18, 0.12, 0.032)}

# name: style, seed, trunk height, trunk radius, frond length, lean (metres at the top), fronds
PALMS = {
    "palm_a": ("feather", 5, 7.6, 0.19, 3.5, 1.5, 13),
    "palm_b": ("fan", 17, 5.6, 0.24, 1.9, 0.35, 19),
    "palm_c": ("feather", 29, 9.6, 0.17, 3.1, 0.8, 12),
    "palm_dead": ("dead", 41, 6.4, 0.18, 2.4, 0.7, 4),
}


class Palm:
    def __init__(self, name, lod=False):
        self.name, self.lod = name, lod
        self.style, self.seed, self.height, self.trunk_r, self.frond_len, self.lean, self.count = PALMS[name]
        self.rng = random.Random(self.seed * 7919)
        self.lean_a = self.rng.uniform(0, math.tau)
        self.verts, self.faces, self.mats, self.cols = [], [], [], []

    def u(self, a, b):
        return self.rng.uniform(a, b)

    def axis(self, z):
        t = max(z, 0.0) / self.height
        k = self.lean * t * t
        return Vector((math.cos(self.lean_a) * k, math.sin(self.lean_a) * k, z))

    def face(self, pts, shades, mat, hint=None):
        pts = [Vector(p) for p in pts]
        if hint is not None and (pts[1] - pts[0]).cross(pts[2] - pts[0]).dot(hint) < 0:
            pts, shades = pts[::-1], shades[::-1]
        i = len(self.verts)
        self.verts += pts
        self.faces.append(tuple(range(i, i + len(pts))))
        self.mats.append(mat)
        self.cols.append(shades)

    def trunk(self):
        """Stacked leaf-scar rings: each segment flares at its top."""
        sides = 5 if self.lod else 7
        segs = (9 if self.style == "dead" else 4) if self.lod else int(self.height / 0.55)
        top = self.height * (0.82 if self.style == "dead" else 1.0)
        for i in range(segs):
            z0, z1 = top * i / segs - (0.15 if i == 0 else 0.0), top * (i + 1) / segs
            base = self.trunk_r * (1.45 if i == 0 else 1.0 - 0.22 * i / segs)
            lip = 1.0 if self.lod else 1.16
            lower = [self.axis(z0) + Vector((math.cos(math.tau * k / sides), math.sin(math.tau * k / sides), 0)) * base for k in range(sides)]
            upper = [self.axis(z1) + Vector((math.cos(math.tau * k / sides), math.sin(math.tau * k / sides), 0)) * self.trunk_r * (1.0 - 0.22 * (i + 1) / segs) * lip for k in range(sides)]
            v = self.u(0.82, 1.08)
            for k in range(sides):
                j = (k + 1) % sides
                q = [lower[k], lower[j], upper[j], upper[k]]
                mid = sum(q, Vector()) / 4
                self.face(q, [v * 0.72, v * 0.72, v, v], "bark_palm", mid - self.axis(mid.z))
        cap = [self.axis(top) + Vector((math.cos(math.tau * k / sides), math.sin(math.tau * k / sides), 0)) * self.trunk_r * 0.9 for k in range(sides)]
        for k in range(sides):
            self.face([cap[k], cap[(k + 1) % sides], self.axis(top) + Vector((0, 0, 0.12))], [0.9] * 3, "bark_palm", Vector((0, 0, 1)))
        return self.axis(top)

    def feather(self, root, az, length, rise, droop, mat, light, pairs):
        """A pinnate frond: a drooping rib with swept leaflets on both sides."""
        out = Vector((math.cos(az), math.sin(az), 0))
        side = Vector((-out.y, out.x, 0))
        sway = self.u(-0.12, 0.12) * length

        def at(t):
            return root + out * (length * t) + side * (sway * t * t) + Vector((0, 0, length * (rise * t - droop * t * t)))
        n = max(4, pairs // 2) if self.lod else pairs
        for i in range(n):
            t = 0.08 + 0.9 * i / n
            a, b = at(t), at(min(1.0, t + 0.9 / n * (1.25 if not self.lod else 1.5)))
            w = length * 0.2 * math.sin(math.pi * min(0.92, 0.18 + t * 0.82)) * self.u(0.8, 1.15)
            for s in (-1, 1):
                tip = a.lerp(b, 0.9) + side * s * w + out * w * 0.35 + Vector((0, 0, -w * self.u(0.35, 0.75)))
                self.face([a, tip, b], [light * 0.62, light * self.u(1.0, 1.25), light * 0.72], mat, Vector((0, 0, 1)) + side * s * 0.4)
        a, tip = at(0.93), at(1.08)
        self.face([a - side * 0.06, tip, a + side * 0.06], [light * 0.8, light * 1.2, light * 0.8], mat, Vector((0, 0, 1)))
        # the rib
        for i in range(3):
            p, q = at(i / 3), at((i + 1) / 3)
            r = 0.035 * (1 - i / 4)
            self.face([p - side * r, p + side * r, q + side * r * 0.6, q - side * r * 0.6], [light * 0.8] * 4, mat, Vector((0, 0, 1)))

    def fan(self, root, az, elev, length, mat, light):
        """A cabbage palm leaf: a stalk and a half circle of folded blades."""
        out = Vector((math.cos(az) * math.cos(elev), math.sin(az) * math.cos(elev), math.sin(elev)))
        side = Vector((-math.sin(az), math.cos(az), 0))
        up = side.cross(out).normalized()
        if up.z < 0:
            up = -up
        hub = root + out * length * 0.42
        self.face([root - side * 0.03, root + side * 0.03, hub + side * 0.018, hub - side * 0.018], [light * 0.7] * 4, mat, up)
        n = 6 if self.lod else 13
        for k in range(n):
            f = (k / (n - 1) - 0.5) * 2.0
            d = (out * math.cos(f * 1.35) + side * math.sin(f * 1.35)).normalized()
            reach = length * 0.62 * (1.0 - 0.28 * abs(f)) * self.u(0.85, 1.15)
            wide = side.copy() - d * side.dot(d)
            wide.normalize()
            w = reach * (0.2 if self.lod else 0.105)
            mid = hub + d * reach * 0.55 + up * 0.05 * (1 if k % 2 else -1)
            tip = hub + d * reach + Vector((0, 0, -reach * self.u(0.16, 0.45)))
            shade = [light * 0.65, light * 0.95, light * self.u(1.05, 1.28), light * 0.95]
            self.face([hub, mid - wide * w, tip, mid + wide * w], shade, mat, up)

    def model(self):
        top = self.trunk()
        az = self.u(0, math.tau)
        if self.style == "dead":
            for i in range(self.count):
                az += 2.39996
                self.feather(top, az, self.frond_len * self.u(0.6, 1.0), 0.1, self.u(0.95, 1.3), "needles_palm_dry", 0.72, 14)
            return
        # crown shaft
        for k in range(6):
            a = math.tau * k / 6
            b = math.tau * (k + 1) / 6
            r = self.trunk_r * 1.25
            lo = [top + Vector((math.cos(a) * r, math.sin(a) * r, -0.35)), top + Vector((math.cos(b) * r, math.sin(b) * r, -0.35))]
            self.face([lo[0], lo[1], top + Vector((0, 0, 0.75))], [0.55, 0.55, 0.95], "needles_palm", (lo[0] + lo[1]) / 2 - top)
        for i in range(self.count):
            az += 2.39996 + self.u(-0.25, 0.25)
            t = i / (self.count - 1)
            root = top + Vector((0, 0, 0.12 + 0.35 * t))
            if self.style == "feather":
                self.feather(root, az, self.frond_len * self.u(0.82, 1.1), 0.12 + 0.95 * t, 0.62 + 0.3 * (1 - t) + self.u(-0.1, 0.12),
                             "needles_palm", 0.74 + 0.35 * t, 11)
            else:
                self.fan(root, az, -0.45 + 1.7 * t + self.u(-0.2, 0.2), self.frond_len * self.u(0.82, 1.12), "needles_palm", 0.7 + 0.38 * t)
        # the dead skirt hanging under the crown
        for i in range(2 if self.lod else 4):
            az += 1.7
            if self.style == "feather":
                self.feather(top - Vector((0, 0, 0.15)), az, self.frond_len * self.u(0.55, 0.75), -0.45, 0.85, "needles_palm_dry", 0.7, 7)
            else:
                self.fan(top - Vector((0, 0, 0.2)), az, -1.15, self.frond_len * 0.85, "needles_palm_dry", 0.66)

    def mesh_object(self, name, root):
        me = bpy.data.meshes.new(name)
        me.from_pydata(self.verts, [], self.faces)
        names = list(dict.fromkeys(self.mats))
        for n in names:
            me.materials.append(material(n))
        col = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        for p, mat, shades in zip(me.polygons, self.mats, self.cols):
            p.material_index = names.index(mat)
            p.use_smooth = False
            for li, s in zip(p.loop_indices, shades):
                s = min(max(s, 0.0), 1.5) / 1.5      # stored 0..1; the game multiplies back by 1.5
                col.data[li].color = (s, s, s, 1)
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
        lod = Palm(self.name, lod=True)
        lod.model()
        lo = lod.mesh_object(self.name + "_lod", root)
        lo.hide_render = True
        w, h = self.trunk_r * 1.9, max(3.15, self.height * 0.45)
        cm = bpy.data.meshes.new(self.name + "-colonly")
        bm = bmesh.new()
        c = self.axis(h * 0.5)
        bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation((c.x * 0.6, c.y * 0.6, h / 2)) @ Matrix.Diagonal((w, w, h, 1)))
        bm.to_mesh(cm)
        co = bpy.data.objects.new(self.name + "-colonly", cm)
        bpy.context.collection.objects.link(co)
        co.parent = root
        co.hide_render = True
        tris = sum(len(f) - 2 for f in self.faces)
        low = sum(len(f) - 2 for f in lod.faces)
        ok = TRI_BUDGET[0] <= tris <= TRI_BUDGET[1]
        print("CHECK %-10s %4d tris, lod %4d  h %.2f  %s" % (self.name, tris, low, max(v.z for v in self.verts), "ok" if ok else "FAIL"))
        return root, ob, co, lo, ok


def material(name):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.use_backface_culling = False
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*COLORS[name], 1)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.95
    return m


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = argv[argv.index("--out") + 1] if "--out" in argv else os.path.abspath(os.path.join(HERE, "..", "..", "assets", "trees"))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    ok, made = True, []
    for name in PALMS:
        root, ob, co, lo, good = Palm(name).build()
        ok &= good
        bpy.ops.object.select_all(action="DESELECT")
        for o in (root, ob, co, lo):
            o.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), export_format="GLB", use_selection=True,
                                  export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                                  export_active_vertex_color_when_no_material=True, export_animations=False)
        made.append((root, ob))
        for o in (ob,):
            o.hide_render = True
    if "--no-render" not in argv and "--renders" in argv:
        sc = bpy.context.scene
        engines = [e.identifier for e in sc.render.bl_rna.properties["engine"].enum_items]
        sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in engines else "BLENDER_EEVEE"
        w = bpy.data.worlds.new("W")
        w.use_nodes = True
        w.node_tree.nodes["Background"].inputs[0].default_value = (0.5, 0.52, 0.52, 1)
        sc.world = w
        sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
        sun.data.energy = 3.0
        sun.rotation_euler = (math.radians(45), 0, math.radians(-30))
        sc.collection.objects.link(sun)
        cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
        sc.collection.objects.link(cam)
        sc.camera = cam
        for i, (root, ob) in enumerate(made):
            root.location = (i * 8.0 - 12.0, 0, 0)
            ob.hide_render = False
        cam.location = (0, -34, 7)
        cam.rotation_euler = Vector((0, 34, -2.0)).to_track_quat("-Z", "Y").to_euler()
        cam.data.angle = math.radians(52)
        sc.render.resolution_x, sc.render.resolution_y = 1600, 700
        sc.render.filepath = os.path.join(argv[argv.index("--renders") + 1], "palms.png")
        bpy.ops.render.render(write_still=True)
    print("RESULT", "ok" if ok else "FAILED")
    sys.exit(0 if ok else 1)


main()
