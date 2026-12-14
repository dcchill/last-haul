"""Repeatable Cycles views. Preserve the editable art scene separately from the light rig."""

import bpy
from evidence import compare_masks, write
from mathutils import Vector
from PIL import Image


def render(folder, detailed=False, roster=False):
    scene = bpy.context.scene
    meshes = [o for o in scene.objects if o.type == "MESH" and not o.hide_render]
    pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    lo, hi = [Vector(f(column) for column in zip(*pts)) for f in (min, max)]
    center = (lo + hi) * 0.5
    span = max(hi - lo)
    scene.render.engine = "CYCLES"
    scene.render.resolution_percentage = 100
    scene.cycles.samples = 5 if detailed else 8
    scene.cycles.max_bounces = 3
    scene.cycles.use_denoising = detailed
    if roster:
        scene.cycles.samples = 4 if detailed else 6
        scene.cycles.use_denoising = detailed
        scene.render.threads_mode = "FIXED"
        scene.render.threads = 8
    if not detailed:
        clay = bpy.data.materials.new("Profile clay")
        clay.diffuse_color = (0.31, 0.33, 0.34, 1)
        for obj in meshes:
            obj.data.materials.append(clay)
    scene.world = bpy.data.worlds.new("Studio")
    scene.world.color = (0.29, 0.32, 0.36)
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.exposure = 0
    for direction, power, size in [
        ((-1, 0, 1.4), 55, 1.2),
        ((1, 1, 0.7), 75, 0.7),
        ((0.7, -1, 0.3), 26, 0.9),
    ]:
        axis = Vector(direction)
        bpy.ops.object.light_add(type="AREA", location=center + axis * span)
        light = bpy.context.object
        light.rotation_euler = (-axis).to_track_quat("-Z", "Y").to_euler()
        light.data.energy, light.data.size = power * span**2, size * span
    bpy.ops.object.camera_add()
    cam = scene.camera = bpy.context.object
    cam.data.clip_start = 0.001
    settings = {}

    def view(name, direction, scale, size, target=(0, 0, 0), perspective=False):
        scene.render.resolution_x, scene.render.resolution_y = size
        axis = Vector(direction)
        aim = center + Vector(target) * span
        cam.location = aim + (axis if perspective else axis.normalized() * 3) * span
        cam.rotation_euler = (-axis).to_track_quat("-Z", "Y").to_euler()
        cam.data.type = "PERSP" if perspective else "ORTHO"
        cam.data.ortho_scale = scale * span
        cam.data.lens = 35
        settings[name] = {
            "direction": direction,
            "scale": scale,
            "target": target,
            "size": size,
            "perspective": perspective,
        }
        file = folder / (name + ".png")
        scene.render.filepath = str(file)
        bpy.ops.render.render(write_still=True)
        im = Image.open(file).convert("RGBA")
        alpha = im.getchannel("A")
        if not alpha.getbbox() or im.size != size:
            raise ValueError(f"Empty or missing {name}")
        if name in ("front", "rear", "left", "right", "quarter", "perspective"):
            l, t, r, b = alpha.getbbox()
            if min(l, t, size[0] - r, size[1] - b) < 1:
                raise ValueError(f"Clipped studio view {name}")
        if name in ("left", "right"):
            alpha.save(folder / (name + "-mask.png"))
        board = Image.new("RGB", size, (145, 151, 155))
        board.paste(im, mask=alpha)
        board.save(file)

    if roster:
        height = (hi.z - lo.z) / span
        for label, sign in [("left", -1), ("right", 1)]:
            view(label, (sign, 0, 0), 1.07, (1200, max(440, int(1210 * height) + 48)))
        for label, sign in [("front", 1), ("rear", -1)]:
            view(label, (0, sign, 0), max(height * 1.1, (hi.x - lo.x) * 1.9 / span), (300, 500))
        view("quarter", (-1, -0.64, 0.36), 1.10, (1080, max(560, int(height * 1010) + 175)))
        view("perspective", (1.03, -1.22, 0.55), 1, (900, 680), perspective=True)
        if detailed:
            view("upper_close", (-1, -0.45, 0.4), 0.38, (1000, 580), (0, -0.04, height * 0.24))
            view("warm_close", (1, -0.27, 0.35), 0.33, (1000, 580), (0, 0.17, height * 0.24))
            direction = (-0.24, -0.91, 0.26) if height > 0.6 else (-0.088, -0.51, 0.11)
            view("first_person", direction, 1, (1000, 580), (0, 0.09, height * 0.28), True)
        write(folder / "cameras.json", settings)
        return
    for label, sign in [("left", -1), ("right", 1)]:
        view(label, (sign, 0, 0), 1.06, (1696, 544))
    for label, sign in [("front", 1), ("rear", -1)]:
        view(label, (0, sign, 0), 0.33, (340, 680))
    view("quarter", (-1, -0.64, 0.36), 1.02, (1080, 560))
    view("perspective", (0.86, -1.05, 0.45), 1, (1080, 560), perspective=True)
    if detailed:
        view("upper_close", (-1, -0.4, 0.38), 0.34, (1100, 620), (0, -0.046, 0.102))
        view("warm_close", (1, -0.24, 0.42), 0.30, (1100, 620), (0, 0.17, 0.094))
        view("first_person", (-0.088, -0.4, 0.087), 1, (1100, 620), (0, 0.12, 0.10), True)
    write(folder / "cameras.json", settings)
    scores = compare_masks(folder / "reference-mask.png", folder / "left-mask.png", folder / "difference.png")
    write(folder / "silhouette.json", scores)
    print("Photo comparison", scores, flush=True)
