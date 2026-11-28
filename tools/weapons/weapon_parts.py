"""
Blender stage 4 of the weapon pipeline: faceted cmodel mesh -> game weapon parts.

  blender -b --factory-startup -P tools/weapons/weapon_parts.py -- --input <faceted.glb> --model rifle
          --length 1.12 --out assets/weapons/rifle [--preview <dir>] [--flip]

1. Orient: principal axis of the surface -> +X, the remaining axis nearest world up -> +Z. The muzzle is the
   end with the smaller vertical extent (barrel vs. stock/grip); --flip overrides.
2. Scale so the overall length matches the real firearm.
3. "Measure frame": x from the rearmost point (m), z from the lowest point, y centred. Everything in
   tools/weapons/parts.json is written in this frame, read off the preview (<dir>/<model>_side.png has a
   1 cm / 5 cm / 10 cm grid; parts boxes are drawn in blue, markers in green).
4. Cut the magazine and action out by face-centre boxes into separate objects (holes capped), set their
   origins (magazine: top centre, the pivot the reload animation tilts around), move the model origin to
   parts.json "origin" and export <model>.glb plus <model>.json (markers, sight kind) for WeaponModels.

Without an entry in parts.json only the preview is written, which is how a new weapon is started.
"""
import argparse
import json
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))


def log(*a):
    print("[weapon]", *a, flush=True)


def args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input", required=True)
    p.add_argument("--model", required=True)
    p.add_argument("--length", type=float, required=True)
    p.add_argument("--out", required=True)
    p.add_argument("--preview")
    p.add_argument("--flip", action="store_true")
    p.add_argument("--parts", default=os.path.join(HERE, "parts.json"),
                   help="layout file (the HD pipeline uses parts_hd.json)")
    p.add_argument("--smooth", action="store_true",
                   help="keep smooth shading (HD meshes); the default flattens every face for the faceted look")
    return p.parse_args(argv)


def load(path, smooth=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    # cmodel's game-ready GLBs carry a convex collision hull ("-colonly" / "-convcolonly" Godot suffix)
    # and socket empties; only the visible mesh is kept (the game builds its own collision).
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH" and "colonly" not in o.name]
    bpy.context.view_layer.update()
    sockets = {o.name.split(".")[0]: Vector(o.matrix_world.translation) for o in bpy.context.scene.objects
               if o.type == "EMPTY" and o.name.split(".")[0] in ("Grip", "Muzzle", "SupportHand")}
    for o in list(bpy.context.scene.objects):
        if o not in meshes:
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.name = "Body"
    # glTF arrives with every flat-shaded triangle's vertices split. Weld them so the mesh is one
    # connected surface again: cut openings can be capped and normals recalculated per island
    # (on split triangles recalc_face_normals flips them at random).
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bm.to_mesh(obj.data)
    bm.free()
    for p in obj.data.polygons:
        p.use_smooth = smooth
    return obj, sockets


def face_samples(obj):
    me = obj.data
    pts = np.array([p.center[:] for p in me.polygons])
    w = np.array([p.area for p in me.polygons])
    return pts, w


def orient(obj, length, flip, pitch=0.0, sockets=None, use_frame=False):
    """Returns the overall dimensions; `sockets` (name -> Vector) are moved along with the mesh.
    use_frame: the mesh is already a cmodel game-ready weapon (forward -Y, up +Z), so its own frame is
    trusted instead of the principal-axis fit (which tilts the bore toward the grip and magazine)."""
    sockets = sockets if sockets is not None else {}
    def apply(M):
        obj.data.transform(M)
        for k in sockets:
            sockets[k] = M @ sockets[k]
    if use_frame:
        apply(Matrix(((0, -1, 0, 0), (1, 0, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1))))
        if flip:
            apply(Matrix.Rotation(math.pi, 4, "Z"))
        log(f"orient: cmodel weapon frame{' (flipped)' if flip else ''}")
    else:
        pts, w = face_samples(obj)
        mean = (pts * w[:, None]).sum(0) / w.sum()
        d = pts - mean
        cov = (d * w[:, None]).T @ d / w.sum()
        vals, vecs = np.linalg.eigh(cov)
        order = np.argsort(vals)[::-1]
        long_ax = Vector(vecs[:, order[0]])
        rest = [Vector(vecs[:, order[1]]), Vector(vecs[:, order[2]])]
        up = max(rest, key=lambda v: abs(v.z))
        if up.z < 0:
            up = -up
        long_ax = (long_ax - up * long_ax.dot(up)).normalized()
        side = up.cross(long_ax)
        R = Matrix((long_ax, side, up))  # rows: world -> (x fwd, y left, z up)
        apply(R.to_4x4() @ Matrix.Translation(-Vector(mean)))
        vs = np.array([v.co[:] for v in obj.data.vertices])
        xmin, xmax = vs[:, 0].min(), vs[:, 0].max()
        L = xmax - xmin
        def zext(sel):
            z = vs[sel, 2]
            return (z.max() - z.min()) if len(z) else 0.0
        rear = zext(vs[:, 0] < xmin + 0.12 * L)
        front = zext(vs[:, 0] > xmax - 0.12 * L)
        need_flip = front > rear
        if flip:
            need_flip = not need_flip
        if need_flip:
            apply(Matrix.Rotation(math.pi, 4, "Z"))
        log(f"orient: ends z-extent rear {rear:.3f} front {front:.3f} -> {'flipped' if need_flip else 'kept'}")
    if pitch:
        # Manual fix when the principal axis isn't the bore (a pistol's grip pulls it diagonal).
        # Negative raises the muzzle.
        apply(Matrix.Rotation(math.radians(pitch), 4, "Y"))
    vs = np.array([v.co[:] for v in obj.data.vertices])
    s = length / (vs[:, 0].max() - vs[:, 0].min())
    apply(Matrix.Scale(s, 4))
    vs *= s
    # measure frame: rear at x=0, bottom at z=0, width centred
    apply(Matrix.Translation(Vector((-vs[:, 0].min(), -(vs[:, 1].min() + vs[:, 1].max()) / 2,
                                                  -vs[:, 2].min()))))
    obj.data.update()
    vs = np.array([v.co[:] for v in obj.data.vertices])
    dims = vs.max(0) - vs.min(0)
    log(f"scaled x{s:.3f}: length {dims[0]:.3f} width {dims[1]:.3f} height {dims[2]:.3f} m, "
        f"{len(obj.data.polygons)} tris")
    for k, v in sockets.items():
        log(f"socket {k}: x {v.x:.3f} z {v.z:.3f} (y {v.y:+.3f})")
    return dims


# --------------------------------------------------------------------------- parts

def in_box(c, box):
    x0, x1, z0, z1 = box[:4]
    w = box[4] if len(box) > 4 else 1.0
    return x0 <= c.x <= x1 and z0 <= c.z <= z1 and abs(c.y) <= w / 2


def split(obj, box, name):
    """Moves faces whose centre lies in box into a new object; caps the openings on both."""
    bpy.ops.object.select_all(action="DESELECT")
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.faces.index_update()
    take = [f for f in bm.faces if in_box(f.calc_center_median(), box)]
    if not take:
        bm.free()
        raise SystemExit(f"{name}: no faces in box {box}")
    part_me = bpy.data.meshes.new(name)
    keep_idx = {f.index for f in take}
    bm2 = bm.copy()
    bm2.faces.index_update()
    bmesh.ops.delete(bm2, geom=[f for f in bm2.faces if f.index not in keep_idx], context="FACES")
    bmesh.ops.delete(bm, geom=take, context="FACES")
    for b in (bm, bm2):
        cap(b)
    bm.to_mesh(obj.data)
    bm2.to_mesh(part_me)
    bm.free()
    bm2.free()
    po = bpy.data.objects.new(name, part_me)
    bpy.context.scene.collection.objects.link(po)
    for m in obj.data.materials:
        po.data.materials.append(m)
    log(f"{name}: {len(part_me.polygons)} faces cut out")
    return po


def cap(bm):
    """Fills boundary loops left by a cut and gives the caps the UV (palette swatch) of a neighbour."""
    bm.faces.ensure_lookup_table()
    uv = bm.loops.layers.uv.active
    boundary = [e for e in bm.edges if e.is_boundary]
    if not boundary:
        return
    res = bmesh.ops.holes_fill(bm, edges=boundary, sides=0)
    new_faces = res.get("faces", [])
    tri = bmesh.ops.triangulate(bm, faces=new_faces)
    new_faces = tri.get("faces", new_faces)
    for f in new_faces:
        src = None
        for e in f.edges:
            for lf in e.link_faces:
                if lf is not f and lf not in new_faces:
                    src = lf
                    break
            if src:
                break
        if uv and src:
            u = src.loops[0][uv].uv.copy()
            for lp in f.loops:
                lp[uv].uv = u
        if src:
            f.material_index = src.material_index
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)


def add_insert(obj, ins):
    """A box that continues the magazine up inside the grip / well. Hidden at rest, it is what makes
    a pistol magazine read as a magazine when it drops out. Coloured like the cut piece."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.faces.ensure_lookup_table()
    uv = bm.loops.layers.uv.active
    swatch = bm.faces[0].loops[0][uv].uv.copy() if uv and bm.faces else None
    mat = bm.faces[0].material_index if bm.faces else 0
    sx, sz, sw = ins["size"]
    cx, cz = ins["center"]
    m = (Matrix.Translation(Vector((cx, 0.0, cz))) @ Matrix.Rotation(math.radians(ins.get("tilt", 0.0)), 4, "Y")
         @ Matrix.Diagonal((sx, sw, sz, 1.0)))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    faces = {f for v in res["verts"] for f in v.link_faces}
    for f in faces:
        f.material_index = mat
        if uv and swatch is not None:
            for lp in f.loops:
                lp[uv].uv = swatch
    bm.to_mesh(obj.data)
    bm.free()


def adjust_palette(obj, rules):
    """Recolours palette swatches (e.g. quantised wood that came out too orange). Each rule matches
    swatches by minimum saturation / red and scales saturation and value, optionally shifting hue."""
    import colorsys
    for mat in obj.data.materials:
        for node in (mat.node_tree.nodes if mat and mat.node_tree else []):
            if node.type != "TEX_IMAGE" or node.image is None:
                continue
            img = node.image
            W, H = img.size
            px = np.array(img.pixels[:]).reshape(H, W, 4)
            changed = 0
            for j in range(H):
                for i in range(W):
                    r, g, b_ = px[j, i, :3]
                    h, s_, v = colorsys.rgb_to_hsv(r, g, b_)
                    for rule in rules:
                        if s_ >= rule.get("min_sat", 0) and r >= rule.get("min_r", 0) / 255:
                            h = (h + rule.get("hue_shift", 0) / 360.0) % 1.0
                            px[j, i, :3] = colorsys.hsv_to_rgb(h, min(1.0, s_ * rule.get("sat", 1)),
                                                               min(1.0, v * rule.get("val", 1)))
                            changed += 1
                            break
            img.pixels[:] = px.ravel()
            img.update()
            img.pack()
            log(f"palette: adjusted {changed} px in {img.name}")


def set_origin(obj, p):
    obj.data.transform(Matrix.Translation(-Vector(p)))
    obj.location = Vector(obj.location) + Vector(p)


# --------------------------------------------------------------------------- preview

def preview(objs, cfg, outpath, dims, step_minor, step_major, sockets=None):
    scn = bpy.context.scene
    scn.render.engine = "BLENDER_WORKBENCH"
    scn.display.shading.light = "FLAT"
    scn.display.shading.color_type = "TEXTURE"
    scn.render.resolution_x = 1600
    scn.render.resolution_y = int(1600 * max(dims[2] + 0.06, dims[0] * 0.3) / (dims[0] + 0.06))
    scn.render.film_transparent = False
    scn.world = bpy.data.worlds.new("w") if scn.world is None else scn.world
    scn.world.color = (1, 1, 1)
    cam_d = bpy.data.cameras.new("cam")
    cam_d.type = "ORTHO"
    pad = 0.03
    cam_d.ortho_scale = dims[0] + 2 * pad
    cam = bpy.data.objects.new("cam", cam_d)
    scn.collection.objects.link(cam)
    scn.camera = cam
    cx, cz = dims[0] / 2, dims[2] / 2
    # look from -Y (the weapon's right side) so the muzzle (+X) is on the right of the image
    cam.location = (cx, -2.0, cz)
    cam.rotation_euler = (math.pi / 2, 0, 0)
    scn.render.filepath = outpath
    bpy.ops.render.render(write_still=True)
    # overlay grid / boxes / markers with numpy
    img = bpy.data.images.load(outpath)
    W, H = img.size
    px = np.array(img.pixels[:]).reshape(H, W, 4)
    scale = W / cam_d.ortho_scale  # px per metre
    def to_px(x, z):
        return int(round((x - (cx - cam_d.ortho_scale / 2)) * scale)), int(round((z - cz) * scale + H / 2))
    def vline(x, col, a):
        i, _ = to_px(x, 0)
        if 0 <= i < W:
            px[:, i, :3] = px[:, i, :3] * (1 - a) + np.array(col) * a
    def hline(z, col, a):
        _, j = to_px(0, z)
        if 0 <= j < H:
            px[j, :, :3] = px[j, :, :3] * (1 - a) + np.array(col) * a
    n = int(dims[0] / step_minor) + 3
    for k in range(-1, n):
        v = k * step_minor
        major = abs(v / step_major - round(v / step_major)) < 1e-6
        vline(v, (1, 0, 0) if major else (0.5, 0.5, 0.5), 0.6 if major else 0.25)
    for k in range(-1, int(dims[2] / step_minor) + 3):
        v = k * step_minor
        major = abs(v / step_major - round(v / step_major)) < 1e-6
        hline(v, (1, 0, 0) if major else (0.5, 0.5, 0.5), 0.6 if major else 0.25)
    if cfg:
        for key in ("mag", "action"):
            if "box" in cfg.get(key, {}):
                x0, x1, z0, z1 = cfg[key]["box"][:4]
                for (xa, za, xb, zb) in ((x0, z0, x1, z0), (x0, z1, x1, z1), (x0, z0, x0, z1), (x1, z0, x1, z1)):
                    (i0, j0), (i1, j1) = to_px(xa, za), to_px(xb, zb)
                    px[min(j0, j1):max(j0, j1) + 2, min(i0, i1):max(i0, i1) + 2, :3] = (0, 0.3, 1)
        for nm, p in list(cfg.get("markers", {}).items()) + [("origin", cfg.get("origin", [0, 0]))]:
            i, j = to_px(p[0], p[-1])
            if not (4 <= i < W - 4 and 4 <= j < H - 4):
                continue
            col = (1, 0, 1) if nm == "origin" else (0, 0.8, 0)
            px[max(j - 4, 0):j + 5, max(i - 4, 0):i + 5, :3] = col
    for p in (sockets or {}).values():
        i, j = to_px(p.x, p.z)
        px[max(j - 6, 0):j + 7, max(i - 1, 0):i + 2, :3] = (1, 0.5, 0)
        px[max(j - 1, 0):j + 2, max(i - 6, 0):i + 7, :3] = (1, 0.5, 0)
    img.pixels[:] = px.ravel()
    img.filepath_raw = outpath
    img.save()
    log(f"preview {outpath}: {W}x{H}, {scale:.0f} px/m, x0 at px {to_px(0, 0)[0]}, z0 at row-from-bottom {to_px(0, 0)[1]}")


# --------------------------------------------------------------------------- main

def resolve_sockets(cfg, sockets):
    """parts.json may name a cmodel socket instead of a position: "Muzzle": "socket:Muzzle" or
    ["socket:Grip", dx, dz] (offset in metres). Returns cfg with [x, z] lists."""
    if not cfg:
        return cfg
    def res(v):
        if isinstance(v, str) and v.startswith("socket:"):
            v = [v, 0.0, 0.0]
        if isinstance(v, list) and v and isinstance(v[0], str):
            p = sockets[v[0][7:]]
            return [round(p.x + v[1], 4), round(p.z + v[2], 4)]
        return v
    cfg = dict(cfg)
    cfg["markers"] = {k: res(v) for k, v in cfg.get("markers", {}).items()}
    if "origin" in cfg:
        cfg["origin"] = res(cfg["origin"])
    return cfg


def main():
    a = args()
    cfg_all = json.load(open(a.parts)) if os.path.exists(a.parts) else {}
    cfg = cfg_all.get(a.model)
    body, sockets = load(a.input, a.smooth)
    use_frame = bool(sockets) and (cfg or {}).get("frame", "cmodel") == "cmodel"
    dims = orient(body, a.length, a.flip or bool(cfg and cfg.get("flip")), float((cfg or {}).get("pitch", 0.0)),
                  sockets, use_frame)
    cfg = resolve_sockets(cfg, sockets)
    minor, major = (0.01, 0.05) if a.length < 0.4 else (0.02, 0.10)
    if a.preview:
        os.makedirs(a.preview, exist_ok=True)
        preview([body], cfg, os.path.join(a.preview, f"{a.model}_side.png"), dims, minor, major, sockets)
    if not cfg or "origin" not in cfg:
        log("no parts layout in parts.json: preview only")
        return
    if "palette_adjust" in cfg:
        adjust_palette(body, cfg["palette_adjust"])
    parts = [body]
    if "mag" in cfg:
        mag = split(body, cfg["mag"]["box"], "Mag")
        if "insert" in cfg["mag"]:
            add_insert(mag, cfg["mag"]["insert"])
        p = cfg["mag"]["pivot"]
        set_origin(mag, (p[0], 0.0, p[-1]))
        parts.append(mag)
    if "action" in cfg and "box" in cfg["action"]:
        act = split(body, cfg["action"]["box"], "Action")
        b = cfg["action"]["box"]
        set_origin(act, ((b[0] + b[1]) / 2, 0.0, (b[2] + b[3]) / 2))
        parts.append(act)
    elif "action" in cfg:
        # Charging handle that isn't a separable piece: an anchor the support hand reaches for.
        act = bpy.data.objects.new("Action", None)
        bpy.context.scene.collection.objects.link(act)
        an = cfg["action"]["anchor"]
        act.location = (an[0], 0.0, an[-1])
        parts.append(act)
    o = cfg["origin"]
    for ob in parts:
        if ob is body:
            set_origin(ob, (o[0], 0.0, o[-1]))
            ob.location = (0, 0, 0)
        else:
            ob.location = Vector(ob.location) - Vector((o[0], 0.0, o[-1]))
    for ob in parts:
        ob.select_set(True)
    os.makedirs(a.out, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(a.out, f"{a.model}.glb"), use_selection=True,
                              export_format="GLB")
    # Markers in the game's side frame (x forward, y up, z = weapon's right), metres from the origin.
    side = lambda p: [round(p[0] - o[0], 4), round(p[-1] - o[-1], 4), 0.0]
    meta = {"real": cfg.get("real", ""), "length": a.length, "sight_kind": cfg.get("sight_kind", "iron"),
            "round": cfg.get("round", ""),
            "markers": {k: side(v) for k, v in cfg["markers"].items()}}
    json.dump(meta, open(os.path.join(a.out, f"{a.model}.json"), "w"), indent=2)
    if a.preview:
        bpy.ops.object.select_all(action="DESELECT")
        # re-render with parts offset so the cut is visible
        for ob in parts:
            if ob.name.startswith("Mag"):
                ob.location.z -= 0.06
        for ob in parts:
            ob.location = Vector(ob.location) + Vector((o[0], 0.0, o[-1]))
        preview(parts, cfg, os.path.join(a.preview, f"{a.model}_parts.png"), dims, minor, major)
    log("exported", os.path.join(a.out, f"{a.model}.glb"))


if __name__ == "__main__":
    main()
