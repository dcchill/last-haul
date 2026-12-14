"""
Builds the hard props for Godot 4: checks, .glb files, the model index and review renders.

  blender -b --factory-startup -P build_props.py -- [--only desk,crate] [--wave 1] [--no-render]

WARNING: it clears the open scene. Models go to assets/props, the index to data/prop_models.json and
the review sheets to renders/ next to this script (one row of views per prop). A kind that fails a
check is not exported, and the run exits with code 1.
"""
import importlib
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True

import propkit  # noqa: E402
import waves  # noqa: E402

OUT = os.path.join(propkit.ROOT, "assets", "props")
INDEX = os.path.join(propkit.ROOT, "data", "prop_models.json")
RENDERS = os.path.join(HERE, "renders")
RES = 512


def builders():
    out = {}
    for f in sorted(os.listdir(HERE)):
        if f.startswith("kinds_") and f.endswith(".py"):
            out.update(importlib.import_module(f[:-3]).KINDS)
    return out


def studio():
    sc = bpy.context.scene
    engines = [e.identifier for e in sc.render.bl_rna.properties["engine"].enum_items]
    sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in engines else "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = 16
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x = sc.render.resolution_y = RES
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.42, 0.43, 0.44, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    sc.world = w
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 2.6
    sun.rotation_euler = (math.radians(48), 0, math.radians(-35))
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.clip_start = 0.01
    sc.collection.objects.link(cam)
    sc.camera = cam
    me = bpy.data.meshes.new("Ref")
    me.from_pydata([(x * 0.25, y * 0.15, z) for x in (-1, 1) for y in (-1, 1) for z in (0, 1.8)], [],
                   [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
    ref = bpy.data.objects.new("Ref18", me)
    sc.collection.objects.link(ref)
    return ref


def shoot(pos, target, ortho=0.0, fov=40):
    sc = bpy.context.scene
    cam = sc.camera
    cam.location = pos
    cam.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    cam.data.type = "ORTHO" if ortho else "PERSP"
    if ortho:
        cam.data.ortho_scale = ortho
    cam.data.angle = math.radians(fov)
    path = os.path.join(RENDERS, "_view.png")
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(path, check_existing=False)
    a = np.array(img.pixels[:], dtype=np.float32).reshape(RES, RES, 4)
    bpy.data.images.remove(img)
    return a


def views(m, ref):
    """side with the 1.8 m figure, front, top, eye-height three-quarter and, if it moves, opened."""
    lo, hi = m.bounds()
    c = propkit.to_blender((lo + hi) / 2)
    size = hi - lo
    big = max(size)
    ref.hide_render = False
    ref.location = (0, c.y + size.z / 2 + 0.5, 0)
    # side: looks along -x, figure behind the prop's back
    span = max(size.z + 1.2, max(size.y, 1.8)) * 1.12
    mid = Vector((0, c.y + 0.4, max(size.y, 1.8) / 2))
    row = [shoot(mid + Vector((30, 0, 0)), mid, ortho=span)]
    ref.hide_render = True
    row.append(shoot(c + Vector((0, -30, 0)), c, ortho=max(size.x, size.y) * 1.15))
    row.append(shoot(c + Vector((0, -0.001, 30)), c, ortho=max(size.x, size.z) * 1.15))
    d = max(size.length * 1.35, 1.2)
    eye = c + Vector((0.62, -0.78, 0)) * d
    eye.z = max(1.7, c.z + big * 0.35)
    row.append(shoot(eye, c, fov=44))
    if any(p.open for p in m.parts):
        m.pose(True)
        row.append(shoot(eye, c, fov=52))
        m.pose(False)
    else:
        back = c + Vector((-0.62, 0.78, 0)) * d
        back.z = eye.z
        row.append(shoot(back, c, fov=44))
    return np.concatenate(row, axis=1)


def save(path, a):
    img = bpy.data.images.new("sheet", a.shape[1], a.shape[0])
    img.pixels[:] = a.ravel()
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    kinds = builders()
    # Unregistered experiments can diverge from the live catalog (bounds,
    # moving parts and collision). Only promote them through explicit --only.
    index = json.load(open(INDEX, encoding="utf8")) if os.path.exists(INDEX) else {}
    names = [name for name in kinds if name in index] if index else list(kinds)
    if "--wave" in argv:
        names = [n for n in names if waves.wave_of(n) == int(argv[argv.index("--wave") + 1])]
    if "--only" in argv:
        names = argv[argv.index("--only") + 1].split(",")
    baseline = json.load(open(os.path.join(HERE, "..", "baseline.json"), encoding="utf8"))
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(RENDERS, exist_ok=True)
    ok, rows = True, []
    for n in names:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        m = propkit.Model(n)
        kinds[n](m)
        issues = m.problems(baseline[n], waves.BUDGETS[waves.CLASS[n]], waves.wave_of(n) > 1)
        print("CHECK %-16s %4d tris (was %d) %s  %s" % (
            n, m.tris(), baseline[n]["tris"], {p.name: sum(len(f[0]) - 2 for f in p.faces) for p in m.parts},
            "ok" if not issues else "FAIL"))
        for i in issues:
            print("CHECK    - " + i)
        ok &= not issues
        m.build(baseline[n]["cols"])
        if not issues:
            m.export(os.path.join(OUT, n + ".glb"))
            index[n] = m.entry(waves.wave_of(n))
        if "--no-render" not in argv:
            propkit.shade_materials()
            row = views(m, studio())
            save(os.path.join(RENDERS, n + ".png"), row)
            rows.append(row[::2, ::2])
    with open(INDEX, "w", encoding="utf8", newline="\n") as f:
        json.dump(dict(sorted(index.items())), f, indent="\t")
        f.write("\n")
    for i in range(0, len(rows), 8):      # several props to a sheet, for reviewing a wave
        save(os.path.join(RENDERS, "_sheet%d.png" % (i // 8)), np.concatenate(rows[i:i + 8][::-1], axis=0))
    tmp = os.path.join(RENDERS, "_view.png")
    if os.path.exists(tmp):
        os.remove(tmp)
    print("RESULT", "ok" if ok else "FAILED")
    sys.exit(0 if ok else 1)


main()
