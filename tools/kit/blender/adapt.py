"""
Adapts downloaded Poly Haven models (CC0) into representative props:

    python -I tools/kit/fetch_polyhaven.py <download_dir>
    blender -b --factory-startup --disable-autoexec -P tools/kit/blender/adapt.py -- <download_dir> [--only name]

For each entry of PROPS: join, rescale to real size, close doors, decimate to the class budget,
put the origin where GEOMETRY_STANDARDS wants it (floor centre, or bottom of the back face
for wall props, front towards +z in the game), keep the source's own PBR maps, export GLB
into assets/third_party/polyhaven/<id>/ with LICENSE.txt, and record it in data/kit.json with
box collision. The downloads are only read as model data.
"""
import json
import math
import os
import sys
from datetime import date

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True

import kitlib  # noqa: E402

OUT = os.path.join(kitlib.ROOT, "assets", "third_party", "polyhaven")

def _desk_boxes():
    """Top and two drawer pedestals, so the knee space stays open."""
    return [([0, 0.76, -0.015], [1.99, 0.06, 0.914]),
            ([-0.72, 0.365, 0.06], [0.40, 0.73, 0.72]),
            ([0.72, 0.365, 0.06], [0.40, 0.73, 0.72])]


def _shelf_boxes():
    """Five shelves and four posts, so shots pass between them and things can rest on them."""
    out = [([0, top - 0.02, 0], [1.03, 0.04, 0.49]) for top in (0.13, 0.64, 1.15, 1.65, 2.13)]
    return out + [([x, 1.065, z], [0.04, 2.13, 0.04]) for x in (-0.5, 0.5) for z in (-0.23, 0.23)]


# name: source asset, budget class, triangle target, scale, anchor, surface, penetration, and
# collision boxes (centre, size, game axes) where one box around the model would be wrong
PROPS = {
    "office_desk": dict(id="metal_office_desk", cls="large", tris=7000, surface="metal", pen=18.0,
                        boxes=_desk_boxes()),
    "metal_shelving": dict(id="steel_frame_shelves_01", cls="large", tris=4400, scale=0.1, surface="metal", pen=8.0,
                           boxes=_shelf_boxes()),
    "electrical_panel": dict(id="power_box_01", cls="medium", tris=4800, anchor="wall", surface="metal", pen=20.0,
                             close=dict(part="power_box_01_door", deg=112.0)),
    "industrial_wall_lamp": dict(id="industrial_wall_lamp", cls="small", tris=1500, anchor="wall", surface="metal", pen=6.0,
                                 light=dict(colour="ffd9a8", energy=1.4, range=6.0)),
    "storage_container": dict(id="industrial_pastic_container", cls="medium", tris=4500, surface="metal", pen=6.0),
    "microscope": dict(id="industrial_microscope", cls="small", tris=1500, surface="metal", pen=6.0),
}


def world_bounds(objs):
    pts = [o.matrix_world @ v.co for o in objs for v in o.data.vertices]
    return Vector([min(p[i] for p in pts) for i in range(3)]), Vector([max(p[i] for p in pts) for i in range(3)])


def tris(objs):
    n = 0
    for o in objs:
        o.data.calc_loop_triangles()
        n += len(o.data.loop_triangles)
    return n


def adapt(name, spec, download):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    asset = spec["id"]
    folder = os.path.join(download, asset)
    bpy.ops.import_scene.gltf(filepath=os.path.join(folder, asset + ".gltf"))
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    for o in meshes:
        world = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = world
    for o in list(bpy.data.objects):
        if o.type != "MESH":
            bpy.data.objects.remove(o)
    changes = []
    close = spec.get("close")
    if close:
        door = bpy.data.objects[close["part"]]
        hinge = door.matrix_world.translation.copy()
        door.matrix_world = Matrix.Translation(hinge) @ Matrix.Rotation(math.radians(close["deg"]), 4, "Z") \
            @ Matrix.Translation(-hinge) @ door.matrix_world
        bpy.context.view_layer.update()
        changes.append("door swung shut")
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
        changes.append("%d parts joined" % len(meshes))
    ob = bpy.context.view_layer.objects.active
    ob.name = ob.data.name = "".join(w.title() for w in name.split("_"))
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    scale = spec.get("scale", 1.0)
    if scale != 1.0:
        ob.data.transform(Matrix.Scale(scale, 4))
        changes.append("scaled by %g" % scale)
    source = tris([ob])
    if source > spec["tris"]:
        mod = ob.modifiers.new("Decimate", "DECIMATE")
        mod.ratio = spec["tris"] / source
        mod.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=mod.name)
        changes.append("decimated %d to %d triangles" % (source, tris([ob])))
    lo, hi = world_bounds([ob])
    # Blender front is -y. Floor props centre on the footprint; wall props put their back at y = 0.
    back = hi.y if spec.get("anchor") == "wall" else (lo.y + hi.y) / 2
    ob.data.transform(Matrix.Translation((-(lo.x + hi.x) / 2, -back, -lo.z)))
    changes.append("origin moved")
    lo, hi = world_bounds([ob])
    out = os.path.join(OUT, asset)
    os.makedirs(out, exist_ok=True)
    path = os.path.join(out, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_tangents=True,
                              export_normals=True, export_texcoords=True, export_animations=False,
                              export_image_format="AUTO")
    r = lambda v: [round(float(c), 4) for c in v]
    gmin, gmax = [lo.x, lo.z, -hi.y], [hi.x, hi.z, -lo.y]
    size = [gmax[i] - gmin[i] for i in range(3)]
    centre = [(gmax[i] + gmin[i]) / 2 for i in range(3)]
    entry = dict(group="prop", cls=spec["cls"], anchor=spec.get("anchor", "floor"),
                 path="res://" + os.path.relpath(path, kitlib.ROOT).replace("\\", "/"),
                 min=r(gmin), max=r(gmax), tris=tris([ob]),
                 materials=[s.material.name for s in ob.material_slots],
                 boxes=[[r(c), r(s)] for c, s in spec.get("boxes", [(centre, size)])], surface=spec["surface"], pen=spec["pen"],
                 own_maps=True, source="polyhaven:" + asset)
    if "light" in spec:
        l = spec["light"]
        entry["lights"] = [dict(pos=r([0, size[1] * 0.45, size[2] + 0.05]), type="omni", **l)]
    info = json.load(open(os.path.join(folder, "info.json"), encoding="utf8"))
    authors = ", ".join(info["authors"])
    with open(os.path.join(out, "LICENSE.txt"), "w", encoding="utf8", newline="\n") as f:
        f.write("%s\nSource: https://polyhaven.com/a/%s\nAuthors: %s\n"
                "License: CC0 1.0 (https://polyhaven.com/license)\nBuilt %s by tools/kit/blender/adapt.py: %s.\n"
                % (info["name"], asset, authors, date.today().isoformat(), "; ".join(changes)))
    slots = kitlib.CLASSES[spec["cls"]][2]
    hi_t = kitlib.ceiling(name, spec["cls"])
    ok = entry["tris"] <= hi_t and len(entry["materials"]) <= slots
    print("ADAPT %-22s %s tris=%d size=%s %s" % (name, "ok" if ok else "OVER BUDGET", entry["tris"], r(size), "; ".join(changes)))
    return entry, ok, "%s - %s by %s, CC0 1.0" % (asset, info["name"], authors)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    download = os.path.abspath(argv[0])
    only = argv[argv.index("--only") + 1].split(",") if "--only" in argv else None
    index = kitlib.load_index()
    ok = True
    credits = []
    for name, spec in PROPS.items():
        if only and name not in only:
            continue
        entry, fine, credit = adapt(name, spec, download)
        ok &= fine
        index[name] = entry
        credits.append((spec["id"], credit))
    kitlib.save_index(index)
    path = os.path.join(kitlib.ROOT, "assets", "third_party", "CREDITS.md")
    lines = {}
    if os.path.exists(path):
        for line in open(path, encoding="utf8"):
            if line.startswith("- "):
                lines[line.split()[1]] = line.rstrip("\n")
    for asset, credit in credits:
        lines[asset] = "- %s (https://polyhaven.com/a/%s)" % (credit, asset)
    with open(path, "w", encoding="utf8", newline="\n") as f:
        f.write("# Third-party assets\n\nAdapted models; each folder has a LICENSE.txt with the changes made.\n\n"
                + "\n".join(lines[k] for k in sorted(lines)) + "\n")
    print("RESULT", "ok" if ok else "FAILED")
    sys.exit(0 if ok else 1)


main()
