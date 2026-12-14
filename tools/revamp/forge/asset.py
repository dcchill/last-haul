"""One asset: parts, surfaces and decals, then unwrap, bake, export and measure."""
import contextlib, hashlib, json, math, os, random, struct, subprocess
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
from . import geo
from .graph import S
from .surface import Ctx
from .presets import FINISHES, PANES

LABELS = os.path.join(os.environ["LOCALAPPDATA"], "LastHaulRevamp", "labels")
DRAW = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "labels.py")


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    gpu()


def gpu():
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "OPTIX"
    prefs.get_devices()
    for d in prefs.devices:
        d.use = d.type == "OPTIX"
    sc.cycles.device = "GPU"


class Asset:
    """bounds are the recorded envelope in Blender axes: ((x0, y0, z0), (x1, y1, z1))."""

    def __init__(self, name, bounds, size=0, radius=0.0015, ao=0.12, moving=None, ground=True, wall=False, density=380, limit=2048):
        # size 0 picks the smallest map that reaches `density` pixels per metre.
        self.moving, self.ground, self.wall, self.density, self.limit = moving or {}, ground, wall, density, limit
        self.name, self.bounds, self.size, self.radius, self.ao = name, bounds, size, radius, ao
        self.surfaces, self.decals, self.parts, self.clear = {}, [], [], {}
        self.pivots, self.markers, self.nodes = {}, {}, {}
        self.rng = random.Random(name)
        self.emits = False
        self.xf = Matrix.Identity(4)
        self.keep = ("void",)  # materials or nodes never culled

    # ---------------------------------------------------------------- definitions
    def mat(self, key, build, radius=None):
        self.surfaces[key] = (build, radius or self.radius)
        return key

    def glass(self, key, color=(0.6, 0.66, 0.62), alpha=0.28, rough=0.08, metal=0.0):
        """An extra untextured, blended material."""
        self.clear[key] = dict(color=color, alpha=alpha, rough=rough, metal=metal)
        return key

    @contextlib.contextmanager
    def frame(self, at=(0, 0, 0), rot=(0, 0, 0)):
        """Build a sub-assembly in its own axes: parts, decals and pivots inside are moved along."""
        old = self.xf
        m = rot.to_4x4() if isinstance(rot, Matrix) else geo.Euler([math.radians(x) for x in rot]).to_matrix().to_4x4()
        self.xf = old @ Matrix.Translation(Vector(at)) @ m
        try:
            yield self
        finally:
            self.xf = old

    def pivot(self, node, at):
        self.pivots[node] = tuple(self.xf @ Vector(at))

    def art(self, kind, **args):
        """Draw a graphic with Pillow (labels.py) once and return (path, width/height)."""
        key = json.dumps([kind, args], sort_keys=True)
        path = os.path.join(LABELS, hashlib.sha1(key.encode() + open(DRAW, "rb").read()).hexdigest()[:16] + ".png")
        if not os.path.exists(path):
            os.makedirs(LABELS, exist_ok=True)
            r = subprocess.run(["py", DRAW, path], input=key, capture_output=True, text=True, encoding="utf8")
            if not os.path.exists(path):
                raise RuntimeError("label failed: " + r.stderr[-800:])
        w, h = struct.unpack(">II", open(path, "rb").read(24)[16:24])
        return path, w / h

    def text(self, s, at, h, color="ddd8c8", font="cond", normal=(0, -1, 0), up=(0, 0, 1), mats=(), wear=0.3, track=0.5, depth=0.02, rough=0.6, alpha=0.95, wrap=0.0):
        """Stencilled or screen-printed lettering; h is the cap line height in metres."""
        path, k = self.art("text", s=s, color=color, font=font, track=track)
        self.decal(path, at, (h * k, h), normal, up, mats, wear, depth, rough, alpha, wrap)

    def warn(self, head, lines, at, w=0.11, normal=(0, -1, 0), up=(0, 0, 1), symbol="bolt", word="WARNING", tone="yellow", **kw):
        path, k = self.art("warn", head=head, lines=lines, symbol=symbol, word=word, tone=tone)
        self.label(path, at, (w, w / k), normal, up, **kw)

    def tag(self, title, rows, at, w=0.09, normal=(0, -1, 0), up=(0, 0, 1), **kw):
        """A stamped data plate."""
        path, k = self.art("tag", title=title, rows=rows)
        self.label(path, at, (w, w / k), normal, up, **{"thick": 0.0012, "rough": 0.38, **kw})

    def sheet(self, w, h, ops, at, size=None, normal=(0, -1, 0), up=(0, 0, 1), bg=None, part=True, **kw):
        """Any flat graphic from labels.py drawing calls, in millimetres. part=False prints it on
        whatever lies there instead of adding a sticker."""
        path, k = self.art("sheet", w=w, h=h, ops=ops, bg=bg)
        size = size or (w / 1000, h / 1000)
        (self.label if part else self.decal)(path, at, size, normal, up, **kw)

    def decal(self, image, at, size, normal=(0, -1, 0), up=(0, 0, 1), mats=(), wear=0.42, depth=0.02, rough=0.6, alpha=1.0, wrap=0.0):
        """Print an image on every surface facing `normal` within `depth` of `at`. `wrap` is the
        radius of a drum or bottle whose axis runs along `up`, so lettering follows the curve."""
        n = Vector(normal).normalized()
        v = (Vector(up) - n * Vector(up).dot(n)).normalized()
        turn = self.xf.to_3x3()
        at, n, v = self.xf @ Vector(at), turn @ n, turn @ v
        self.decals.append(dict(image=image, at=at, size=size, n=n, v=v, u=v.cross(n), mats=mats, wear=wear, depth=depth, rough=rough, alpha=alpha, wrap=wrap))

    def label(self, image, at, size, normal=(0, -1, 0), up=(0, 0, 1), thick=0.0006, r=0.002, texel=3.0, rough=0.55, bend=None, **kw):
        """A sticker or plate as its own thin part, with enough texture for small print."""
        key = "print"
        if key not in self.surfaces:
            from .surface import paper
            self.mat(key, paper("8f8c82", 0.6, 0.25), 0.0003)
        ob = geo.plate(geo.rrect(size[0], size[1], r), thick)
        self.add(ob, key, Vector(at) + Vector(normal).normalized() * thick * 0.5, geo.aim(normal, up), texel=texel, **kw)
        self.decal(image, at, size, normal, up, (key,), 0.0, 0.004, rough)

    # ---------------------------------------------------------------- parts
    def add(self, ob, mat, at=(0, 0, 0), rot=(0, 0, 0), node="Body", grain="x", texel=1.0, scale=1.0, pid=None):
        """Finish a part: record its grain frame, move it into place and tag it."""
        if mat not in self.surfaces and mat not in self.clear:
            if mat in FINISHES:
                self.mat(mat, FINISHES[mat]())
            else:
                self.glass(mat, **PANES[mat])
        me = ob.data
        co = np.empty(len(me.vertices) * 3, np.float32)
        me.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3)
        order = {"x": (0, 1, 2), "y": (1, 2, 0), "z": (2, 0, 1)}[grain]
        a = me.attributes.new("pco", "FLOAT_VECTOR", "POINT")
        a.data.foreach_set("vector", co[:, order].ravel())
        fn = np.empty(len(me.polygons) * 3, np.float32)
        me.polygons.foreach_get("normal", fn)
        f = me.attributes.new("fn", "FLOAT_VECTOR", "FACE")
        f.data.foreach_set("vector", fn.reshape(-1, 3)[:, order].ravel())
        b = me.attributes.new("pid", "FLOAT", "POINT")
        b.data.foreach_set("value", np.full(len(co), self.rng.random() if pid is None else pid, np.float32))
        geo.place(ob, at, rot, scale)
        me.transform(self.xf)
        me.materials.clear()
        ob["mat"], ob["node"], ob["texel"] = mat, node, texel
        self.parts.append(ob)
        return ob

    def box(self, mat, size, at, rot=(0, 0, 0), r=0.004, seg=2, taper=None, **kw):
        return self.add(geo.rounded_box(size, r, seg, taper), mat, at, rot, **kw)

    def slab(self, mat, x0, x1, y0, y1, z0, z1, r=0.002, seg=1, **kw):
        """A box given by its faces."""
        return self.add(geo.rounded_box((x1 - x0, y1 - y0, z1 - z0), r, seg), mat, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), **kw)

    def rod(self, mat, p, q, r, n=12, bevel=0.001, r2=None, **kw):
        """A straight round bar between two points."""
        p, q = Vector(p), Vector(q)
        return self.cyl(mat, r, (q - p).length, (p + q) / 2, q - p, n, bevel, r2, **kw)

    def bar(self, mat, p, q, w, h, r=0.001, seg=1, up=(0, 0, 1), **kw):
        """A straight rectangular bar between two points; h lies along `up`."""
        p, q = Vector(p), Vector(q)
        d = (q - p).normalized()
        u = Vector(up)
        if abs(d.dot(u)) > 0.98:
            u = Vector((0, 1, 0))
        u = (u - d * u.dot(d)).normalized()
        m = Matrix((d, u.cross(d), u)).transposed()
        return self.add(geo.rounded_box(((q - p).length, w, h), r, seg), mat, (p + q) / 2, m, **kw)

    def cyl(self, mat, r, h, at, axis=(0, 0, 1), n=24, bevel=0.002, r2=None, **kw):
        r2 = r if r2 is None else r2
        b = min(bevel, h * 0.4, r * 0.5, r2 * 0.9)
        prof = [(0, -h / 2), (r - b, -h / 2), (r, -h / 2 + b), (r2, h / 2 - b), (r2 - b, h / 2), (0, h / 2)]
        kw.setdefault("grain", "z")
        return self.add(geo.lathe(prof, n, (False, False)), mat, at, geo.aim(axis), **kw)

    def lathe(self, mat, profile, at, axis=(0, 0, 1), n=32, angle=32.0, **kw):
        kw.setdefault("grain", "z")
        return self.add(geo.lathe(profile, n, (False, False), angle), mat, at, geo.aim(axis), **kw)

    def tube(self, mat, path, r, n=12, bend=0.0, closed=False, seg=6, **kw):
        if bend:
            path = geo.fillet(path, bend, seg, closed)
        return self.add(geo.tube(path, r, n, closed), mat, **kw)

    def plate(self, mat, outline, depth, at, normal=(0, -1, 0), up=(0, 0, 1), holes=(), r=0.0, seg=1, **kw):
        """A flat pressing. The outline's x runs to the viewer's right when facing it."""
        return self.add(geo.plate(outline, depth, holes, r, seg), mat, at, geo.aim(normal, up), **kw)

    def bolt(self, mat, at, normal=(0, -1, 0), r=0.006, kind="hex", washer=True, turn=None, **kw):
        turn = self.rng.uniform(0, 360) if turn is None else turn
        q = geo.aim(normal) @ Matrix.Rotation(math.radians(turn), 3, "Z")
        h = r * 0.75
        kw.setdefault("texel", 0.8)
        if kind == "hex":
            ob = geo.smooth(geo.grid_skin([[(x, y, z) for x, y in geo.circle(rr, 6)] for rr, z in ((r, 0), (r, h * 0.82), (r * 0.86, h))], True, (False, True)), 20)
        elif kind == "pan":
            ob = geo.lathe([(r, 0), (r * 0.94, h * 0.35), (r * 0.62, h * 0.62), (0, h * 0.70)], 12, (False, False), 60)
            geo.cut(ob, geo.place(geo.rounded_box((r * 1.3, r * 0.24, h), 0), (0, 0, h * 0.85)))
            while ob.data.uv_layers:
                ob.data.uv_layers.remove(ob.data.uv_layers[0])
        else:  # socket head
            ob = geo.lathe([(r, 0), (r, h * 1.1), (r * 0.9, h * 1.25), (r * 0.52, h * 1.25), (r * 0.50, h * 0.5), (0, h * 0.5)], 14, (False, False), 40)
        self.add(ob, mat, at, q, **kw)
        if washer:
            self.add(geo.lathe([(r * 1.65, -r * 0.1), (r * 1.65, r * 0.10), (r * 1.5, r * 0.18), (0, r * 0.18)], 14, (False, False)), mat, at, q, **kw)

    # ---------------------------------------------------------------- finish
    def _materials(self):
        made = {}
        for key, (build, radius) in self.surfaces.items():
            m = bpy.data.materials.new(key)
            m.use_nodes = True
            nt = m.node_tree
            nt.nodes.clear()
            c = Ctx(m, self, radius)
            c.name = key
            r = build(c)
            g = c.g
            bump = g.node("ShaderNodeBump", {}, Height=r["height"], Distance=r["depth"], Strength=1.0, Normal=c.bevel(radius))
            bsdf = g.node("ShaderNodeBsdfPrincipled", {}, Base_Color=r["color"], Roughness=r["rough"], Metallic=r["metal"], Normal=S(g, bump.outputs[0]))
            if "emit" in r:
                g.put(bsdf.inputs["Emission Color"], r["emit"])
                bsdf.inputs["Emission Strength"].default_value = r["power"]
                self.emits = True
            out = g.node("ShaderNodeOutputMaterial")
            nt.links.new(bsdf.outputs[0], out.inputs[0])
            emit = g.node("ShaderNodeEmission")
            orm = g.node("ShaderNodeCombineXYZ")
            for i, v in enumerate((c.ao(self.ao), r["rough"], r["metal"])):
                g.put(orm.inputs[i], v)
            hold = {}
            for name, v in (("albedo", r["color"]), ("glow", r.get("emit", (0, 0, 0, 1)))):
                n = g.node("ShaderNodeMix", {"data_type": "RGBA"})
                n.inputs[0].default_value = 0.0
                g.put(n.inputs[6], v)
                hold[name] = n.name
            m["rig"] = {"out": out.name, "emit": emit.name, "bsdf": bsdf.name, "orm": orm.name, **hold}
            made[key] = m
        for key, s in self.clear.items():
            m = bpy.data.materials.new(key)
            m.use_nodes = True
            b = m.node_tree.nodes["Principled BSDF"]
            b.inputs["Base Color"].default_value = (*s["color"], 1)
            b.inputs["Roughness"].default_value = s["rough"]
            b.inputs["Metallic"].default_value = s["metal"]
            b.inputs["Alpha"].default_value = s["alpha"]
            made[key] = m
        return made

    def _unwrap(self, ob, tile):
        """Give a part UVs at true scale (1 unit = 1 m x texel), offset to its own tile."""
        me = ob.data
        if not me.uv_layers:
            me.uv_layers.new(name="UVMap")
            bpy.ops.object.select_all(action="DESELECT")
            ob.select_set(True)
            bpy.context.view_layer.objects.active = ob
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0.0, area_weight=0.6, scale_to_bounds=False)
            bpy.ops.object.mode_set(mode="OBJECT")
        uv = _uv(me)
        uv *= math.sqrt(sum(p.area for p in me.polygons) / max(_uv_area(me, uv), 1e-12)) * ob["texel"]
        uv += (tile * 40.0, 0)
        me.uv_layers[0].data.foreach_set("uv", uv.ravel())

    def _pose(self, node):
        """Where a moving part sits when open, as a matrix on closed positions."""
        m = self.moving.get(node)
        if not m or node not in self.pivots:
            return None
        ax, sl = m["axis"], m["slide"]
        pv = Matrix.Translation(Vector(self.pivots[node]))
        turn = Matrix.Rotation(math.radians(m["deg"]), 4, Vector((ax[0], -ax[2], ax[1])))
        return pv @ Matrix.Translation(Vector((sl[0], -sl[2], sl[1]))) @ turn @ pv.inverted()

    def cull(self, rays=40, keep=()):
        """Delete faces no viewer can reach, closed or open: buried ends, the inside of boxes, backs
        against other parts, the floor and the wall. Frees triangles and, above all, texture space."""
        from mathutils.bvhtree import BVHTree
        poses = [{}]
        opened = {o["node"]: self._pose(o["node"]) for o in self.parts}
        opened = {k: v for k, v in opened.items() if v is not None}
        if opened:
            poses.append(opened)
        trees = []
        for pose in poses:
            verts, faces = [], []
            for ob in self.parts:
                if ob["mat"] in self.clear:
                    continue
                base = len(verts)
                m = pose.get(ob["node"])
                verts += [m @ v.co if m else v.co.copy() for v in ob.data.vertices]
                faces += [[base + i for i in p.vertices] for p in ob.data.polygons]
            lo, hi = Vector(self.bounds[0]), Vector(self.bounds[1])
            if self.ground:
                base, z = len(verts), min(lo.z, 0.0) - 5e-4
                verts += [Vector((x, y, z)) for x, y in ((-50, -50), (50, -50), (50, 50), (-50, 50))]
                faces.append([base, base + 1, base + 2, base + 3])
            if self.wall:
                base, y = len(verts), hi.y + 5e-4
                verts += [Vector((x, y, z)) for x, z in ((-50, -50), (50, -50), (50, 50), (-50, 50))]
                faces.append([base, base + 1, base + 2, base + 3])
            trees.append((pose, BVHTree.FromPolygons(verts, faces, epsilon=0.0)))
        golden = math.pi * (3 - math.sqrt(5))
        dirs = []
        for i in range(rays):
            z = 1 - (i + 0.5) / rays
            r = math.sqrt(1 - z * z)
            dirs.append(Vector((r * math.cos(golden * i), r * math.sin(golden * i), z)))
        gone = total = 0
        for ob in self.parts:
            me = ob.data
            total += len(me.polygons)
            if ob["mat"] in self.clear or ob["mat"] in keep or ob["node"] in keep:
                continue
            dead = []
            for p in me.polygons:
                if p.normal.length < 0.5:
                    continue
                # Clear of a bent quad's own surface and of its neighbours.
                lift = 2e-4 + min(0.004, 0.02 * math.sqrt(p.area))
                spots = [p.center] + [p.center.lerp(me.vertices[v].co, 0.82) for v in p.vertices]
                if len(p.vertices) < 24 and max((me.vertices[v].co - p.center).length for v in p.vertices) > 0.06:
                    spots += [p.center.lerp(me.vertices[v].co, k) for k in (0.25, 0.55, 0.96) for v in p.vertices]
                seen = False
                for pose, tree in trees:
                    m = pose.get(ob["node"])
                    n = (m.to_3x3() @ p.normal if m else p.normal).normalized()
                    q = n.to_track_quat("Z", "Y")
                    for s in spots[:40]:
                        for off in ((2e-4, lift) if lift > 4e-4 else (2e-4,)):
                            o = (m @ s if m else s) + n * off
                            if any(tree.ray_cast(o, q @ d, 45.0)[0] is None for d in dirs):
                                seen = True
                                break
                        if seen:
                            break
                    if seen:
                        break
                if not seen:
                    dead.append(p.index)
            if dead:
                gone += len(dead)
                bm = bmesh.new()
                bm.from_mesh(me)
                bm.faces.ensure_lookup_table()
                bmesh.ops.delete(bm, geom=[bm.faces[i] for i in dead], context="FACES")
                bm.to_mesh(me)
                bm.free()
        empty = [o for o in self.parts if not o.data.polygons]
        self.parts = [o for o in self.parts if o.data.polygons]
        for o in empty:
            bpy.data.objects.remove(o)
        print(f"NOTE culled {gone} of {total} faces")

    def finish(self, cull=True):
        """Unwrap, bind materials and merge parts into one object per node."""
        if cull:
            self.cull(keep=self.keep)
        missing = set(self.moving) - {o["node"] for o in self.parts}
        if missing:
            print("NOTE missing moving parts", sorted(missing))
        mats = self._materials()
        groups = {}
        for i, ob in enumerate(self.parts):
            self._unwrap(ob, i)
            ob.data.materials.append(mats[ob["mat"]])
            ob.data.uv_layers[0].name = "UVMap"
            groups.setdefault(ob["node"], []).append(ob)
        for name, obs in groups.items():
            bpy.ops.object.select_all(action="DESELECT")
            for o in obs:
                o.select_set(True)
            bpy.context.view_layer.objects.active = obs[0]
            if len(obs) > 1:
                bpy.ops.object.join()
            o = bpy.context.view_layer.objects.active
            o.name = name
            m = o.modifiers.new("WN", "WEIGHTED_NORMAL")
            m.keep_sharp, m.weight, m.mode = True, 60, "FACE_AREA"
            bpy.ops.object.modifier_apply(modifier="WN")
            self.nodes[name] = o
        self.parts = []
        solid = list(self.nodes.values())
        if not self.size:
            area = sum(_uv_area(o.data, _uv(o.data)) for o in solid)
            self.size = next((s for s in (256, 512, 1024, 2048) if s * math.sqrt(0.68 / area) >= self.density), self.limit)
            self.size = min(self.size, self.limit)
        bpy.ops.object.select_all(action="DESELECT")
        for o in solid:
            o.select_set(True)
        bpy.context.view_layer.objects.active = solid[0]
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.select_all(action="SELECT")
        bpy.ops.uv.pack_islands(rotate=True, rotate_method="ANY", scale=True, merge_overlap=False, margin_method="FRACTION",
                                margin=2.5 / self.size, shape_method="CONCAVE" if sum(len(o.data.polygons) for o in solid) < 60000 else "AABB")
        bpy.ops.object.mode_set(mode="OBJECT")
        area = sum(p.area for o in solid for p in o.data.polygons)
        texel = self.size * math.sqrt(sum(_uv_area(o.data, _uv(o.data)) for o in solid) / max(area, 1e-9))
        for m in mats.values():
            n = m.node_tree.nodes.get("TEXEL")
            if n:
                n.outputs[0].default_value = texel
        return self

    def _second_uv(self, me):
        """UV2: box projection in metres, two units per metre, for the tiling detail layer.
        Wood and brushed parts follow their own grain through pco."""
        lay = me.uv_layers.new(name="Detail")
        src = np.empty(len(me.vertices) * 3, np.float32)
        me.attributes["pco"].data.foreach_get("vector", src)
        src = src.reshape(-1, 3)
        vi = np.empty(len(me.loops), np.int32)
        me.loops.foreach_get("vertex_index", vi)
        out = np.empty((len(me.loops), 2), np.float32)
        for p in me.polygons:
            idx = vi[p.loop_start:p.loop_start + p.loop_total]
            q = src[idx]
            # Face normal in the part's own frame.
            n = np.zeros(3)
            for i in range(len(q)):
                n += np.cross(q[i], q[(i + 1) % len(q)])
            k = int(np.argmax(np.abs(n)))
            ax = {0: (1, 2), 1: (0, 2), 2: (0, 1)}[k]
            out[p.loop_start:p.loop_start + p.loop_total] = q[:, ax] * 2.0
        lay.data.foreach_set("uv", out.ravel())
        me.uv_layers.active_index = 0

    def stats(self):
        tris, area, uv_area = 0, 0.0, 0.0
        lo, hi, nodes = np.full(3, 9e9), np.full(3, -9e9), {}
        for n, o in self.nodes.items():
            me = o.data
            me.calc_loop_triangles()
            t = len(me.loop_triangles)
            tris += t
            c = np.empty(len(me.vertices) * 3, np.float32)
            me.vertices.foreach_get("co", c)
            c = c.reshape(-1, 3)
            a, b = c.min(0), c.max(0)
            nodes[n] = {"tris": t, "min": [round(float(x), 4) for x in a], "max": [round(float(x), 4) for x in b]}
            lo, hi = np.minimum(lo, a), np.maximum(hi, b)
            uv_area += _uv_area(me, _uv(me))
            area += sum(p.area for p in me.polygons)
        b0, b1 = np.array(self.bounds[0]), np.array(self.bounds[1])
        size = b1 - b0
        used = {s.material.name for o in self.nodes.values() for s in o.material_slots if s.material}
        return {"name": self.name, "tris": tris, "min": [round(float(x), 4) for x in lo], "max": [round(float(x), 4) for x in hi],
                "envelope": [list(map(float, b0)), list(map(float, b1))],
                "dev_pct": [round(float(x), 2) for x in 100 * ((hi - lo) - size) / size],
                "spill_mm": [round(float(x), 1) for x in 1000 * np.maximum(b0 - lo, hi - b1)],
                "nodes": nodes, "materials": 1 + len(used & set(self.clear)), "uv_fill": round(uv_area, 3),
                "texture": self.size, "texels_per_m": round(self.size * math.sqrt(uv_area / max(area, 1e-9)))}

    def bake(self, folder, samples=24):
        """Albedo, OpenGL normal, packed ORM and optional emission as PNG."""
        sc = bpy.context.scene
        sc.cycles.samples = samples
        sc.cycles.use_denoising = False
        sc.render.bake.margin = max(6, self.size // 128)
        sc.render.bake.use_clear = False
        sc.render.bake.use_selected_to_active = False
        sc.view_settings.view_transform = "Standard"
        objs = list(self.nodes.values())
        files = {}
        for ps in ["albedo", "orm", "normal"] + (["emission"] if self.emits else []):
            img = bpy.data.images.new(f"{self.name}_{ps}", self.size, self.size, alpha=False, float_buffer=False)
            img.colorspace_settings.name = "sRGB" if ps in ("albedo", "emission") else "Non-Color"
            if ps == "normal":
                img.generated_color = (0.5, 0.5, 1, 1)
            held = []
            for m in {m.name: m for o in objs for m in o.data.materials}.values():
                nt = m.node_tree
                t = nt.nodes.new("ShaderNodeTexImage")
                # Glass keeps no maps; it bakes into a scrap image.
                t.image = img if "rig" in m else (bpy.data.images.get("scrap") or bpy.data.images.new("scrap", 8, 8))
                nt.nodes.active = t
                held.append((nt, t))
                if "rig" in m:
                    rig = m["rig"]
                    out = nt.nodes[rig["out"]]
                    if ps == "normal":
                        nt.links.new(nt.nodes[rig["bsdf"]].outputs[0], out.inputs[0])
                    else:
                        src = nt.nodes[rig[{"albedo": "albedo", "orm": "orm", "emission": "glow"}[ps]]]
                        em = nt.nodes[rig["emit"]]
                        nt.links.new(src.outputs[0 if ps == "orm" else 2], em.inputs[0])
                        nt.links.new(em.outputs[0], out.inputs[0])
            bpy.ops.object.select_all(action="DESELECT")
            for o in objs:
                o.select_set(True)
            bpy.context.view_layer.objects.active = objs[0]
            bpy.ops.object.bake(type="NORMAL" if ps == "normal" else "EMIT", normal_space="TANGENT")
            path = os.path.join(folder, f"{self.name}_{ps}.png")
            img.filepath_raw = path
            img.file_format = "PNG"
            img.save()
            files[ps] = path
            for nt, t in held:
                nt.nodes.remove(t)
        for m in bpy.data.materials:
            if "rig" in m:
                nt, rig = m.node_tree, m["rig"]
                nt.links.new(nt.nodes[rig["bsdf"]].outputs[0], nt.nodes[rig["out"]].inputs[0])
        return files

    def export(self, path):
        """GLB with one opaque material named after the asset plus any glass. make.py links the
        maps, which stay separate files with their own import settings."""
        main = bpy.data.materials.new(self.name)
        main.use_nodes = True
        roots = []
        for n, o in self.nodes.items():
            me = o.data
            keep = [m for m in me.materials if m.name in self.clear]
            remap = np.array([1 + keep.index(m) if m in keep else 0 for m in me.materials], np.int32)
            idx = np.empty(len(me.polygons), np.int32)
            me.polygons.foreach_get("material_index", idx)
            idx = remap[idx]
            me.materials.clear()
            for m in (main, *keep):
                me.materials.append(m)
            me.polygons.foreach_set("material_index", idx)
            self._second_uv(me)
            for a in ("pco", "pid", "fn"):
                if a in me.attributes:
                    me.attributes.remove(me.attributes[a])
            if n in self.pivots:
                pv = Vector(self.pivots[n])
                me.transform(Matrix.Translation(-pv))
                o.location = pv
            roots.append(o)
        for n, p in self.markers.items():
            e = geo.link(bpy.data.objects.new(n, None))
            e.location = p
            roots.append(e)
        bpy.ops.object.select_all(action="DESELECT")
        for o in roots:
            o.select_set(True)
        bpy.context.view_layer.update()
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_apply=False,
                                  export_image_format="NONE", export_tangents=True, export_normals=True, export_texcoords=True,
                                  export_animations=False, export_cameras=False, export_lights=False, export_attributes=False)


def _uv(me):
    uv = np.empty(len(me.loops) * 2, np.float32)
    me.uv_layers[0].data.foreach_get("uv", uv)
    return uv.reshape(-1, 2)


def _uv_area(me, uv):
    total = 0.0
    for p in me.polygons:
        q = uv[p.loop_start:p.loop_start + p.loop_total]
        total += abs(float(np.dot(q[:, 0], np.roll(q[:, 1], -1)) - np.dot(q[:, 1], np.roll(q[:, 0], -1)))) / 2
    return total
