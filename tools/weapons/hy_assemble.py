"""
Blender stage 3 of the HD (Hunyuan3D) weapon pipeline: Hunyuan paint output -> one PBR GLB.

  blender -b --factory-startup -P tools/weapons/hy_assemble.py -- --obj <paint>/textured.obj --out <hd.glb>
          [--high <shape.glb>] [--bake-size 2048]

Hunyuan's paint stage writes textured.obj (remeshed to ~40k faces, xatlas UVs) with textured.jpg (albedo),
textured_metallic.jpg and textured_roughness.jpg. This builds a Principled BSDF from the three maps and,
with --high, bakes a tangent-space normal map from the full-resolution shape (hundreds of thousands of faces)
onto the low mesh in Cycles, so the detail lost in the remesh comes back as shading. Both meshes are in the
same frame: Hunyuan's paint un-normalises its output back to the input mesh's coordinates.
"""
import argparse
import os
import sys

import bmesh
import bpy


def log(*a):
    print("[hd]", *a, flush=True)


def args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--obj", required=True)
    p.add_argument("--out", required=True)
    p.add_argument("--high")
    p.add_argument("--bake-size", type=int, default=2048)
    return p.parse_args(argv)


def tex(nt, path, non_color, x, y):
    n = nt.nodes.new("ShaderNodeTexImage")
    n.image = bpy.data.images.load(path)
    if non_color:
        n.image.colorspace_settings.name = "Non-Color"
    n.location = (x, y)
    return n


def material(obj, paint_dir, stem):
    mat = bpy.data.materials.new("Weapon")
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    base = os.path.join(paint_dir, stem)
    albedo = tex(nt, base + ".jpg", False, -600, 300)
    nt.links.new(albedo.outputs["Color"], bsdf.inputs["Base Color"])
    for key, sock, y in (("metallic", "Metallic", 0), ("roughness", "Roughness", -300)):
        path = f"{base}_{key}.jpg"
        if os.path.exists(path):
            n = tex(nt, path, True, -600, y)
            nt.links.new(n.outputs["Color"], bsdf.inputs[sock])
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    return mat


def bake_normal(low, high_path, mat, size, out_png):
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=high_path)
    highs = [o for o in bpy.context.scene.objects if o not in before and o.type == "MESH"]
    for o in highs:
        o.data.materials.clear()
    nt = mat.node_tree
    img = bpy.data.images.new("normal", size, size, alpha=False, float_buffer=False)
    img.colorspace_settings.name = "Non-Color"
    node = nt.nodes.new("ShaderNodeTexImage")
    node.image = img
    node.location = (-600, -600)
    nt.nodes.active = node
    scn = bpy.context.scene
    scn.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    try:
        prefs.compute_device_type = "OPTIX"
        prefs.get_devices()
        for d in prefs.devices:
            d.use = True
        scn.cycles.device = "GPU"
    except Exception as e:
        log("bake on CPU:", e)
    scn.cycles.samples = 1
    bk = scn.render.bake
    bk.use_selected_to_active = True
    # Extrusion relative to the weapon size: the remesh moves the surface by well under 1% of it.
    dims = max(low.dimensions)
    bk.cage_extrusion = dims * 0.006
    bk.max_ray_distance = dims * 0.02
    bk.margin = 8
    bpy.ops.object.select_all(action="DESELECT")
    for o in highs:
        o.select_set(True)
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    bpy.ops.object.bake(type="NORMAL", normal_space="TANGENT")
    img.filepath_raw = out_png
    img.file_format = "PNG"
    img.save()
    for o in highs:
        bpy.data.objects.remove(o, do_unlink=True)
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.location = (-250, -600)
    nt.links.new(node.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], nt.nodes["Principled BSDF"].inputs["Normal"])
    log(f"normal map baked {size}px -> {out_png}")


def main():
    a = args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.obj_import(filepath=a.obj)
    low = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
    low.name = "Body"
    # xatlas splits vertices along UV seams; weld them (UVs live on loops, so seams survive) so the smooth
    # normals the bake's tangent space is built on match weapon_parts.py, which welds the same way.
    bm = bmesh.new()
    bm.from_mesh(low.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bm.to_mesh(low.data)
    bm.free()
    bpy.context.view_layer.objects.active = low
    bpy.ops.object.shade_smooth()
    paint_dir = os.path.dirname(os.path.abspath(a.obj))
    mat = material(low, paint_dir, os.path.splitext(os.path.basename(a.obj))[0])
    if a.high:
        bake_normal(low, a.high, mat, a.bake_size, os.path.join(paint_dir, "normal.png"))
    bpy.ops.object.select_all(action="DESELECT")
    low.select_set(True)
    os.makedirs(os.path.dirname(os.path.abspath(a.out)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=a.out, use_selection=True, export_format="GLB",
                              export_image_format="AUTO")
    log(f"{len(low.data.polygons)} faces, dims {tuple(round(d, 3) for d in low.dimensions)} -> {a.out}")


if __name__ == "__main__":
    main()
