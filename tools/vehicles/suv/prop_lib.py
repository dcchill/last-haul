"""Shared helpers for house-style low-poly props (Blender 4.x+).

Axes: Z up, the prop's FRONT faces -Y, its LEFT is +X (same as the humans skill).
glTF export turns -Y into Godot +Z, so turn the instance 180 degrees on Y in Godot.
Typical use:
    import prop_lib as P
    P.reset()
    paint = P.mat("Paint", (0.35, 0.08, 0.05))          # sRGB 0-1
    root = P.empty("Crate_Root")
    P.box("Body", (1, 1, 1), (0, 0, .5), paint, root, chamfer=.03)
    P.collider("Crate", (1, 1, 1), (0, 0, .5), root)
    P.finish("Crate", tris=(200, 800), out_dir=".")
"""
import math, os
import bpy, bmesh
from mathutils import Vector, Matrix

COLLIDER = "colonly"   # substring shared by -colonly and -convcolonly


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def _lin(c):
    return tuple(v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in c)


def mat(name, srgb, emissive=0.0):
    """Solid color multiplied by the 'Col' vertex colors, so shading survives glTF export."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    col = (*_lin(srgb), 1.0)
    attr = nt.nodes.new("ShaderNodeVertexColor"); attr.layer_name = "Col"
    mix = nt.nodes.new("ShaderNodeMix"); mix.data_type = "RGBA"; mix.blend_type = "MULTIPLY"
    mix.inputs[0].default_value = 1.0
    rgba = [s for s in mix.inputs if s.type == "RGBA"]
    nt.links.new(attr.outputs["Color"], rgba[0])
    rgba[1].default_value = col
    nt.links.new(next(s for s in mix.outputs if s.type == "RGBA"), bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = .9
    if emissive:
        bsdf.inputs["Emission Color"].default_value = col
        bsdf.inputs["Emission Strength"].default_value = emissive
    m.diffuse_color = col
    return m


def _link(obj, parent, loc):
    bpy.context.scene.collection.objects.link(obj)
    obj.location = Vector(loc)
    if parent:
        bpy.context.view_layer.update()
        obj.parent = parent
        obj.matrix_parent_inverse = Matrix()
        obj.location = Vector(loc) - parent.matrix_world.translation
    bpy.context.view_layer.update()
    return obj


def empty(name, loc=(0, 0, 0), parent=None):
    """loc is in world space."""
    return _link(bpy.data.objects.new(name, None), parent, loc)


def mesh(name, bm, center, material, parent=None, origin=None):
    """Turn a bmesh (built around 0,0,0) into an object centered at `center` (world),
    with its origin at `origin` (world; defaults to center). Use origin for hinges."""
    center = Vector(center)
    origin = Vector(origin) if origin is not None else center
    bmesh.ops.translate(bm, verts=bm.verts, vec=center - origin)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    if material:
        me.materials.append(material)
    return _link(bpy.data.objects.new(name, me), parent, origin)


def box(name, size, center, material, parent=None, chamfer=0.0, origin=None):
    """A chamfered box costs 44 tris, a plain one 12."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, verts=bm.verts, vec=size)
    if chamfer:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=chamfer, segments=1,
                        affect="EDGES", profile=.5)
    return mesh(name, bm, center, material, parent, origin)


def cylinder(name, radius, depth, center, material, parent=None, sides=8, axis="Z", origin=None):
    """Plain cylinder costs 4*sides-4 tris."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=radius,
                          radius2=radius, depth=depth)
    if axis in "XY":
        rot = Matrix.Rotation(math.pi / 2, 3, "Y" if axis == "X" else "X")
        bmesh.ops.rotate(bm, verts=bm.verts, matrix=rot)
    return mesh(name, bm, center, material, parent, origin)


def collider(name, size, center, parent=None, index=0):
    """One convex box. Call several times (index=0,1,..) for compound shapes."""
    suffix = f"{index}" if index else ""
    return box(f"{name}{suffix}-convcolonly", size, center, None, parent)


def _meshes(colliders=False):
    return [o for o in bpy.context.scene.objects
            if o.type == "MESH" and (COLLIDER in o.name) == colliders]


def _bounds(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    return (Vector([min(p[i] for p in pts) for i in range(3)]),
            Vector([max(p[i] for p in pts) for i in range(3)]))


def _tris(o):
    o.data.calc_loop_triangles()
    return len(o.data.loop_triangles)


def shade_and_uv():
    """Flat shading, fake-AO/wear vertex colors, box-projected UVs (1 UV unit = 1 m)."""
    bpy.context.view_layer.update()
    lo, hi = _bounds(_meshes())
    height = max(hi.z - lo.z, 1e-6)
    for o in _meshes():
        me = o.data
        for p in me.polygons:
            p.use_smooth = False
        col = me.color_attributes.get("Col") or me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        uv = me.uv_layers[0] if me.uv_layers else me.uv_layers.new(name="UVMap")
        for p in me.polygons:
            n = (o.matrix_world.to_3x3() @ p.normal).normalized()
            a = max(range(3), key=lambda i: abs(n[i]))
            for li in p.loop_indices:
                w = o.matrix_world @ me.vertices[me.loops[li].vertex_index].co
                v = .62 + .23 * (w.z - lo.z) / height + .15 * n.z
                v = min(max(v, .4), 1.0)
                col.data[li].color = (v, v, v, 1)
                uv.data[li].uv = [w[i] for i in range(3) if i != a]
        me.color_attributes.active_color = col


def check(tris):
    total = 0
    print("--- tris per part")
    for o in _meshes():
        total += _tris(o); print(f"  {o.name}: {_tris(o)}")
    col = sum(_tris(o) for o in _meshes(True))
    lo, hi = _bounds(_meshes())
    problems = []
    if not tris[0] <= total <= tris[1]:
        problems.append(f"visual tris {total} outside budget {tris}")
    if col >= 100:
        problems.append(f"collision tris {col}, must be under 100")
    for o in _meshes() + _meshes(True):
        if any(abs(s - 1) > 1e-5 for s in o.scale) or any(abs(r) > 1e-5 for r in o.rotation_euler):
            problems.append(f"{o.name}: unapplied rotation/scale")
    # loose parts: bounding box touches no other part
    boxes = {o.name: _bounds([o]) for o in _meshes()}
    for n, (a0, a1) in boxes.items():
        if len(boxes) > 1 and not any(
                all(a0[i] <= b1[i] + .005 and b0[i] <= a1[i] + .005 for i in range(3))
                for m, (b0, b1) in boxes.items() if m != n):
            problems.append(f"{n}: floating (touches no other part)")
    size = hi - lo
    print(f"--- total {total} tris, collision {col}")
    print(f"--- size L(Y) {size.y:.3f}  W(X) {size.x:.3f}  H(Z) {size.z:.3f} m, bottom z={lo.z:.3f}")
    for p in problems:
        print("PROBLEM:", p)
    return problems


def render(name, out_dir, res=512, tag=""):
    """side, front, top (ortho) and a 3/4 eye-height view. Cycles on CPU, works headless."""
    sc = bpy.context.scene
    bpy.context.view_layer.update()
    lo, hi = _bounds(_meshes())
    c, size = (lo + hi) / 2, hi - lo
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 24
    sc.render.resolution_x = sc.render.resolution_y = res
    sc.view_settings.view_transform = "Standard"
    world = sc.world or bpy.data.worlds.new("w"); sc.world = world; world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (.22, .22, .22, 1)
    sun = bpy.data.objects.new("_sun", bpy.data.lights.new("_sun", "SUN"))
    sun.data.energy = 3.0; sun.rotation_euler = (math.radians(45), 0, math.radians(35))
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("_cam", bpy.data.cameras.new("_cam"))
    sc.collection.objects.link(cam); sc.camera = cam
    hidden = _meshes(True)
    for o in hidden:
        o.hide_render = True
    # 1.8 m scale reference, next to the prop in the side view
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, verts=bm.verts, vec=(.5, .3, 1.8))
    ref = mesh("_ref", bm, (c.x, lo.y - .5, .9), None)
    far = max(size) * 5 + 10
    dist = max(4.0, max(size) * 2.2)
    a = math.radians(35)
    views = {
        "side": (Vector((-far, 0, 0)), True),
        "front": (Vector((0, -far, 0)), False),
        "top": (Vector((0, 0, far)), False),
        "eye": (Vector((math.sin(a) * dist, -math.cos(a) * dist, 1.7 - c.z)), False),
    }
    paths = []
    for view, (off, with_ref) in views.items():
        ref.hide_render = not with_ref
        shown = _meshes() if with_ref else [o for o in _meshes() if o != ref]
        vlo, vhi = _bounds(shown)
        target = (vlo + vhi) / 2 if view != "eye" else c
        cam.location = target + off if view != "eye" else Vector((c.x, c.y, c.z)) + off
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        if view == "eye":
            cam.data.type = "PERSP"; cam.data.lens = 50
        else:
            cam.data.type = "ORTHO"; cam.data.ortho_scale = max(vhi - vlo) * 1.15
        cam.data.clip_end = far * 3
        sc.render.filepath = os.path.abspath(os.path.join(out_dir, f"{name}_{view}{tag}.png"))
        bpy.ops.render.render(write_still=True)
        paths.append(sc.render.filepath)
    for o in (ref, cam, sun):
        bpy.data.objects.remove(o)
    for o in hidden:
        o.hide_render = False
    return paths


def export(name, out_dir):
    path = os.path.abspath(os.path.join(out_dir, f"{name}.glb"))
    kw = dict(filepath=path, export_format="GLB", export_yup=True, export_apply=True)
    props = bpy.ops.export_scene.gltf.get_rna_type().properties.keys()
    if "export_vertex_color" in props:
        kw["export_vertex_color"] = "MATERIAL"
    bpy.ops.export_scene.gltf(**kw)
    return path


def finish(name, tris, out_dir="."):
    """Shade, check, render, export. Fix every PROBLEM line and rerun."""
    os.makedirs(out_dir, exist_ok=True)
    shade_and_uv()
    problems = check(tris)
    render(name, out_dir)
    print("exported", export(name, out_dir))
    return problems
