"""Supplied attachment models: split, orient, reduce, texture and export them for the game.

The sources are third-party optics and two kitbash grip sheets delivered under
`temp/new attachments` (override with LH_ATTACH_SRC). Each entry in ITEMS becomes one GLB
and JSON under assets/weapons/attachments/<folder>/. Kitbash sheets hold many grips in
one file: each grip is its own entry, picked out of the sheet by object name.

Run from the repo root with the system Python (PIL and numpy). It prepares the textures,
then runs Blender on this same file for the geometry:

    python tools/weapons/attachments/supplied.py export [id ...]
    python tools/weapons/attachments/supplied.py review [id ...]

`export` writes the GLB and JSON. `review` renders textured and untextured views to
.tmp/supplied_attachments/review/. Set BLENDER to the Blender executable if it isn't the
default install. Afterwards run `godot --headless --path . --import` and bake the icons.

Authoring axes in Blender: X right, Y forward, Z up. The GLB is written Y-up with -Z
forward, like the rest of the attachment library. Optics sit with their lowest point on
the rail (z = 0) and their optical axis on x = 0. Kitbash grips keep the sheet's rail
plane (z = 0 is the underside of the rail).
"""
import json
import os
import re
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
SRC = Path(os.environ.get("LH_ATTACH_SRC", ROOT / "temp/new attachments"))
STAGE = ROOT / ".tmp/supplied_attachments"
LIBRARY = ROOT / "assets/weapons/attachments"
BLENDER = os.environ.get("BLENDER", "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe")

AFG = "kitbash-afg/source/B_Kitbash AFG.fbx"
VFG = "kitbash-foregrip-picatinny/source/Kitbash Foregrip Picatinny.fbx"
VZOR = "zenitco-vzor-magnifier/source/uvzor_exp.zip!uvzor_exp.fbx"

# Texture sets. Paths are relative to the item's source folder ("zip:" reads the extracted zip).
# Kinds: pbr (color, normal, metal, rough, ao, opacity), specgloss (diffuse, spec, gloss, normal).
TEX = {
    "mag3x": ("3xmagnifier/textures", {"kind": "specgloss", "diffuse": "model2_magnifier3x_Diffuse.png",
        "spec": "model2_magnifier3x_Specular.png", "gloss": "model2_magnifier3x_Glossiness.png",
        "normal": "model2_magnifier3x_Normal.png"}),
    "mro": ("trijicon-mro-reflex-sight/textures", {"kind": "specgloss", "diffuse": "model_Mro_optic_Diffuse.png",
        "spec": "model_Mro_optic_Specular.png", "gloss": "model_Mro_optic_Glossiness.png",
        "normal": "model_Mro_optic_Normal.png"}),
    "acog": ("acog-scope/textures", {"kind": "pbr", "color": "ACOG_Scope_ACOG_Scope_BaseColor.png",
        "metal": "ACOG_Scope_ACOG_Scope_Metallic.png", "rough": "ACOG_Scope_ACOG_Scope_Roughness.png",
        "normal": "ACOG_Scope_ACOG_Scope_Normal.png", "opacity": "ACOG_Scope_ACOG_Scope_Opacity.png"}),
    "elcan": ("elcan-specter-tr/textures", {"kind": "pbr", "color": "M_Scope_Base_color.tga.png",
        "metal": "M_Scope_Metallic.tga.png", "rough": "M_Scope_Roughness.tga.png",
        "normal": "M_Scope_Normal_OpenGL.tga.png", "ao": "M_Scope_Ambient_occlusion.tga.png"}),
    "holo": ("holo-sight/textures", {"kind": "pbr", "color": "Material_Base_Color.png-Material_Opacity.png_1.png",
        "metal": "Material_Metallic.png-Material_Roughness.png_2@channels=B.png",
        "rough": "Material_Metallic.png-Material_Roughness.png_2@channels=G.png",
        "normal": "Material_Normal.png_0.png", "opacity": "@alpha"}),
    "holo1": ("holo-sight(1)/textures", {"kind": "pbr", "color": "p3dm_ru_Holosight_1P_Diff.png",
        "metal_value": 0.55, "rough_value": 0.55}),
    "sniper": ("sniper-scope/textures", {"kind": "pbr", "color": "scope5_Material.001_BaseColor.10011.png",
        "metal": "scope5_Material.001_Metallic.1001.png", "rough": "scope5_Material.001_Roughness.1001.png",
        "normal": "scope5_Material.001_Normal.1001.png"}),
    "vzor3": ("zip:zenitco-vzor-magnifier/textures", {"kind": "pbr", "color": "vzor3_BaseColor.png", "metal": "vzor3_Metallic.png",
        "rough": "vzor3_Roughness.png", "ao": "vzor3_AO.png", "normal": "vzor3_Normal_DirectX.png", "dx": True}),
    "pv30": ("zip:zenitco-vzor-magnifier/textures", {"kind": "pbr", "color": "pv30_BaseColor.png", "metal": "pv30_Metallic.png",
        "rough": "pv30_Roughness.png", "ao": "pv30_AO.png", "normal": "pv30_Normal_DirectX.png", "dx": True}),
    "uvzor": ("zip:zenitco-vzor-magnifier/textures", {"kind": "pbr", "color": "uvzor_BaseColor.png", "metal": "uvzor_Metallic.png",
        "rough": "uvzor_Roughness.png", "ao": "uvzor_AO.png", "normal": "uvzor_Normal_DirectX.png", "dx": True}),
}


def optic(src, kind, fwd, up, mats, budget=9000, size=1024, **extra):
    return dict(src=src, kind=kind, fwd=fwd, up=up, mats=mats, budget=budget, size=size, **extra)


def grip(sheet, names, kind):
    # The angled sheet faces the opposite way to the vertical sheet.
    # Rotate before baking and measuring GripL so the hand follows the mesh.
    fwd = "-X" if kind == "afg" else "+X"
    return dict(src=sheet, kind=kind, fwd=fwd, up="+Z", keep=names, budget=2400, size=512, bake=True)


# id -> how to make it. `mats` maps source material names to a texture set, "glass", or
# "split:<set>" (one material whose opacity map marks its glass). `length` rescales the model
# to that forward length in metres; sources already in metres omit it.
ITEMS = {
    "optics/mro_dot": optic("trijicon-mro-reflex-sight/source/optic.fbx", "dot", "-X", "+Z",
        {"Mro_optic": "mro", "glass1": "glass"}),
    "optics/holo_exps": optic("holo-sight(1)/source/holo.blend", "dot", "-X", "+Z",
        {"Material__11": "holo1", "Material__10": "glass", "wire_153228153": "holo1"}, length=0.125),
    "optics/holo_compact": optic("holo-sight/source/fkgkk.glb", "dot", "-Y", "+Z",
        {"Material": "split:holo"}, length=0.105, mirror=True),
    # The opacity map isolates the objective glass only. The eyepiece marker
    # and aperture are measured at the opening of the rear housing.
    "optics/acog_4x": optic("acog-scope/source/ACOG Scope.zip!ACOG Scope.obj", "scope", "-X", "+Z",
        {"ACOG": "split:acog"}, budget=14000, size=2048, eyepiece=(-0.0700, 0.0398, 0.0120)),
    "optics/elcan_3x": optic("elcan-specter-tr/source/Scope.fbx", "scope", "+X", "+Z",
        {"M_Scope": "elcan", "M_ScopeGlass": "glass"}, budget=14000, size=2048, drop_thin=True),
    "optics/sniper_6x": optic("sniper-scope/source/scope joined.zip!scope joined.obj", "scope", "+Y", "+Z",
        {"Material.001": "sniper", "Material": "glass", "Material.002": "glass"}, budget=16000, size=2048,
        length=0.34, drop_thin=True),
    "optics/vzor_collimator": optic(VZOR, "dot", "-Y", "+Z",
        {"vzor3": "vzor3", "pv30": "pv30", "vzor3glass": "glass"}, keep=["vzor3glass_low"]),
    "optics/magnifier_3x": optic("3xmagnifier/source/magnifierfbx.fbx", "magnifier", "+X", "+Z",
        {"magnifier3x": "mag3x", "glass1": "glass"}),
    "optics/magnifier_compact": optic(VZOR, "magnifier", "-Y", "+Z",
        {"uvzor": "uvzor", "uvGlass": "glass"}, keep=["uvzor", "uvGlass"]),

    "rail/afg_squared": grip(AFG, ["AFG Picatinny Squared"], "afg"),
    "rail/afg_futuristic": grip(AFG, ["AFG Picatinny Futuristic"], "afg"),
    "rail/afg_gwh": grip(AFG, ["AFG Picatinny GWH"], "afg"),
    "rail/afg_hera": grip(AFG, ["AFG Picatinny Hera"], "afg"),
    "rail/afg_jrc3": grip(AFG, ["AFG Picatinny JRC 3"], "afg"),
    "rail/afg_keymod": grip(AFG, ["AFG KeyMode VS25"], "afg"),
    "rail/afg_hexcut": grip(AFG, ["AFG Picatinny Hex Cut"], "afg"),
    "rail/vfg_minimal": grip(VFG, ["Foregrip Picatinny Minimal"], "vfg"),
    "rail/vfg_basic": grip(VFG, ["Foregrip Picatinny Basic"], "vfg"),
    "rail/vfg_freeman": grip(VFG, ["Foregrip Picatinny Freeman1337"], "vfg"),
    "rail/vfg_heretic": grip(VFG, ["Foregrip Picatinny Heretic"], "vfg"),
    "rail/vfg_argus": grip(VFG, ["Foregrip Picatinny ARGUS RVG-S"], "vfg"),
    "rail/vfg_ridged": grip(VFG, ["Foregrip Picatinny Ridged"], "vfg"),
    "rail/vfg_rvg": grip(VFG, ["Foregrip Picatinny RVG"], "vfg"),
    "rail/vfg_bcm": grip(VFG, ["Foregrip Picatinny BCM"], "vfg"),
}

POLYMER = (0.052, 0.055, 0.054)


# ---------------------------------------------------------------- system Python: textures

def game_pivot(meta):
    """Translate mesh bounds to the game's art socket with a small overlap.

    ScopeLens is local to the mesh. Other markers are relative to the socket.
    """
    offset = -0.0012 if meta.get("optic") else round(0.001 - meta["bounds"][1][1], 4)
    delta = offset - meta["origin"][1]
    meta["origin"][1] = offset
    for name, point in meta["markers"].items():
        if name != "ScopeLens":
            point[1] = round(point[1] + delta, 4)


def source_path(spec):
    """A source file, extracting it from its zip into the stage first when needed."""
    if "!" not in spec:
        return SRC / spec
    archive, member = spec.split("!")
    folder = STAGE / "src" / Path(archive).parent.parent.name
    target = folder / member
    if not target.exists():
        with zipfile.ZipFile(SRC / archive) as z:
            for name in z.namelist():
                # Only plain relative names: never write outside the stage.
                if name.startswith(("/", "\\")) or ".." in Path(name).parts:
                    continue
                z.extract(name, folder)
    return target


def prepare_textures(ids):
    from PIL import Image
    import numpy as np

    def load(folder, name, size, mode):
        image = Image.open(folder / name)
        if image.mode in ("I;16", "I"):
            image = Image.fromarray((np.asarray(image, dtype=np.float32) / 65535.0 * 255).clip(0, 255).astype(np.uint8))
        image = image.convert(mode).resize((size, size), Image.LANCZOS)
        return np.asarray(image, dtype=np.float32) / 255.0

    def save(array, path, mode):
        Image.fromarray((array.clip(0, 1) * 255 + 0.5).astype(np.uint8), mode).save(path)

    needed = {}
    for item_id in ids:
        cfg = ITEMS[item_id]
        for role in cfg.get("mats", {}).values():
            key = role.split(":")[-1]
            if key in TEX:
                needed[key] = max(needed.get(key, 0), cfg["size"])
    if any(ITEMS[i]["src"] == VZOR for i in ids):
        source_path(VZOR)
    out = STAGE / "tex"
    out.mkdir(parents=True, exist_ok=True)
    for key, size in needed.items():
        where, spec = TEX[key]
        folder = STAGE / "src" / where[4:] if where.startswith("zip:") else SRC / where
        if all((out / f"{key}_{k}.png").exists() for k in ("color", "normal", "orm")):
            continue
        print("textures", key, size, flush=True)
        ones = np.ones((size, size), np.float32)
        if spec["kind"] == "specgloss":
            diffuse = load(folder, spec["diffuse"], size, "RGB")
            specular = load(folder, spec["spec"], size, "RGB")
            rough = 1.0 - load(folder, spec["gloss"], size, "L")
            # Dielectric specular is about 0.22 in sRGB; bare metal is well above half.
            peak = specular.max(axis=2)
            metal = np.clip((peak - 0.25) / 0.3, 0, 1)
            metal = metal * metal * (3 - 2 * metal)
            color = diffuse * (1 - metal[..., None]) + specular * metal[..., None]
            alpha = ones
            ao = ones
        else:
            rgba = load(folder, spec["color"], size, "RGBA")
            color = rgba[..., :3]
            alpha = rgba[..., 3] if spec.get("opacity") == "@alpha" else (
                load(folder, spec["opacity"], size, "L") if spec.get("opacity") else ones)
            metal = load(folder, spec["metal"], size, "L") if spec.get("metal") else ones * spec.get("metal_value", 0.0)
            rough = load(folder, spec["rough"], size, "L") if spec.get("rough") else ones * spec.get("rough_value", 0.6)
            ao = load(folder, spec["ao"], size, "L") if spec.get("ao") else ones
        if spec.get("normal"):
            normal = load(folder, spec["normal"], size, "RGB")
            if spec.get("dx"):
                normal[..., 1] = 1.0 - normal[..., 1]
        else:
            normal = np.zeros((size, size, 3), np.float32) + (0.5, 0.5, 1.0)
        save(np.dstack([color, alpha]), out / f"{key}_color.png", "RGBA")
        save(normal, out / f"{key}_normal.png", "RGB")
        save(np.dstack([ao, rough, metal]), out / f"{key}_orm.png", "RGB")


def run_blender(mode, ids):
    for item_id in ids:
        if ITEMS[item_id]["src"].endswith("!"):
            continue
        source_path(ITEMS[item_id]["src"])
    cmd = [BLENDER, "-b", "--factory-startup", "--python-exit-code", "1", "-P", __file__, "--", "blender", mode, *ids]
    subprocess.run(cmd, check=True)


def main():
    mode, *ids = sys.argv[1:] or ["export"]
    assert mode in ("export", "review"), mode
    ids = ids or list(ITEMS)
    unknown = [i for i in ids if i not in ITEMS]
    assert not unknown, unknown
    if mode == "export":
        prepare_textures(ids)
    run_blender(mode, ids)


# ---------------------------------------------------------------- Blender: geometry

def blender(mode, ids):
    import bpy
    import bmesh
    import numpy as np
    from math import radians
    from mathutils import Matrix, Vector

    AXES = {"+X": (1, 0, 0), "-X": (-1, 0, 0), "+Y": (0, 1, 0), "-Y": (0, -1, 0), "+Z": (0, 0, 1), "-Z": (0, 0, -1)}

    def reset():
        bpy.ops.wm.read_factory_settings(use_empty=True)

    def import_source(path):
        ext = path.suffix.lower()
        if ext == ".fbx":
            bpy.ops.import_scene.fbx(filepath=str(path))
        elif ext == ".obj":
            bpy.ops.wm.obj_import(filepath=str(path))
        elif ext in (".glb", ".gltf"):
            bpy.ops.import_scene.gltf(filepath=str(path))
        elif ext == ".blend":
            with bpy.data.libraries.load(str(path)) as (src, dst):
                dst.objects = list(src.objects)
            for obj in dst.objects:
                if obj is not None and obj.type == "MESH":
                    bpy.context.scene.collection.objects.link(obj)
        else:
            raise ValueError(path)

    def gather(cfg):
        """The item's mesh objects, unparented with their world transforms, joined into one."""
        scene = bpy.context.scene
        bpy.context.view_layer.update()
        keep = cfg.get("keep")
        chosen = []
        for obj in list(scene.objects):
            if obj.type != "MESH":
                continue
            name = re.sub(r"^STL_PART - ", "", obj.name)
            parent = re.sub(r"^STL_PART - ", "", obj.parent.name) if obj.parent else ""
            if keep is None or any(name == k or name.startswith(k) or (parent and parent == k) for k in keep):
                chosen.append(obj)
        assert chosen, (cfg["src"], keep)
        for obj in chosen:
            world = obj.matrix_world.copy()
            obj.parent = None
            obj.matrix_world = world
        for obj in list(scene.objects):
            if obj not in chosen:
                bpy.data.objects.remove(obj, do_unlink=True)
        for obj in chosen:
            if obj.data.users > 1:
                obj.data = obj.data.copy()
        bpy.ops.object.select_all(action="DESELECT")
        for obj in chosen:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = chosen[0]
        if len(chosen) > 1:
            bpy.ops.object.join()
        obj = bpy.context.view_layer.objects.active
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        return obj

    def tris(obj):
        return sum(len(p.vertices) - 2 for p in obj.data.polygons)

    def glass_material():
        mat = bpy.data.materials.get("Lens glass") or bpy.data.materials.new("Lens glass")
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (0.02, 0.06, 0.07, 1)
        bsdf.inputs["Metallic"].default_value = 0.0
        bsdf.inputs["Roughness"].default_value = 0.04
        bsdf.inputs["Alpha"].default_value = 0.35
        mat.surface_render_method = "BLENDED"
        return mat

    def occlusion_group():
        group = bpy.data.node_groups.get("glTF Material Output")
        if group is None:
            group = bpy.data.node_groups.new("glTF Material Output", "ShaderNodeTree")
            group.interface.new_socket("Occlusion", in_out="INPUT", socket_type="NodeSocketFloat")
        return group

    def image(path, colour):
        img = bpy.data.images.load(str(path), check_existing=True)
        img.colorspace_settings.name = "sRGB" if colour else "Non-Color"
        return img

    def textured_material(name, color, normal, orm):
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        nodes, links = mat.node_tree.nodes, mat.node_tree.links
        bsdf = nodes["Principled BSDF"]
        c = nodes.new("ShaderNodeTexImage"); c.image = image(color, True)
        links.new(c.outputs["Color"], bsdf.inputs["Base Color"])
        n = nodes.new("ShaderNodeTexImage"); n.image = image(normal, False)
        nm = nodes.new("ShaderNodeNormalMap")
        links.new(n.outputs["Color"], nm.inputs["Color"])
        links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
        o = nodes.new("ShaderNodeTexImage"); o.image = image(orm, False)
        sep = nodes.new("ShaderNodeSeparateColor")
        links.new(o.outputs["Color"], sep.inputs["Color"])
        links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
        links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
        out = nodes.new("ShaderNodeGroup"); out.node_tree = occlusion_group()
        links.new(sep.outputs["Red"], out.inputs["Occlusion"])
        return mat

    def tex_material(key, name):
        t = STAGE / "tex"
        return textured_material(name, t / f"{key}_color.png", t / f"{key}_normal.png", t / f"{key}_orm.png")

    def base_name(mat_name):
        return re.sub(r"\.\d{3}$", "", mat_name)

    def remap(obj, cfg):
        """Swap the source materials for game materials. Opacity-mapped glass gets its own material."""
        glass = glass_material()
        made = {}
        role_of = {}
        for i, slot in enumerate(obj.material_slots):
            name = base_name(slot.material.name) if slot.material else ""
            exact = slot.material.name if slot.material else ""
            role = cfg["mats"].get(exact) or cfg["mats"].get(name)
            assert role, (cfg["src"], name, list(cfg["mats"]))
            role_of[i] = role
        slots = []
        for i in range(len(obj.material_slots)):
            role = role_of[i]
            if role == "glass":
                slots.append(glass)
                continue
            key = role.split(":")[-1]
            if key not in made:
                # Coated bodies follow the finish convention: the name ends with the coat.
                made[key] = tex_material(key, f"Attachment | {key} Anodized")
            slots.append(made[key])
        before = [poly.material_index for poly in obj.data.polygons]
        obj.data.materials.clear()
        unique = []
        for m in slots + [glass]:
            if m not in unique:
                unique.append(m)
        for m in unique:
            obj.data.materials.append(m)
        index = {i: unique.index(m) for i, m in enumerate(slots)}
        glass_index = unique.index(glass)
        split = {i: role.split(":")[1] for i, role in role_of.items() if role.startswith("split:")}
        alpha = {}
        for key in set(split.values()):
            img = bpy.data.images.load(str(STAGE / "tex" / f"{key}_color.png"), check_existing=True)
            w, h = img.size
            px = np.empty(w * h * 4, np.float32)
            img.pixels.foreach_get(px)
            alpha[key] = (px.reshape(h, w, 4)[..., 3], w, h)
        uv = obj.data.uv_layers.active
        bottom = min(v.co.z for v in obj.data.vertices)
        middle = (min(v.co.x for v in obj.data.vertices) + max(v.co.x for v in obj.data.vertices)) / 2
        for poly, old in zip(obj.data.polygons, before):
            poly.material_index = index[old]
            if old in split and uv is not None:
                a, w, h = alpha[split[old]]
                if split[old] == "holo":
                    # This atlas masks fasteners. Isolate the two window faces by
                    # their position inside the frame instead.
                    if abs(poly.normal.y) > 0.75 and poly.center.z - bottom > 0.035 and abs(poly.center.x - middle) < 0.017:
                        poly.material_index = glass_index
                    continue
                us = [uv.data[l].uv.copy() for l in poly.loop_indices]
                us.append(sum(us, us[0] * 0) / len(us))
                # Glass only where the whole face is clear, not where an edge touches a window.
                clear = [0.8 < a[min(h - 1, int(q.y % 1.0 * h)), min(w - 1, int(q.x % 1.0 * w))] < 0.93 for q in us]
                if clear[-1] and sum(clear) * 2 > len(clear):
                    poly.material_index = glass_index
        bpy.ops.object.material_slot_remove_unused()

    def orient(obj, cfg):
        f = Vector(AXES[cfg["fwd"]])
        u = Vector(AXES[cfg["up"]])
        r = f.cross(u)
        rot = Matrix((r, f, u))
        if cfg.get("mirror"):
            # The source is a mirror image of the real sight (its markings read backwards).
            rot = rot @ Matrix.Scale(-1, 3, (1, 0, 0))
            obj.data.transform(rot.to_4x4())
            obj.data.flip_normals()
        else:
            obj.data.transform(rot.to_4x4())
        if cfg.get("length"):
            ys = [v.co.y for v in obj.data.vertices]
            s = cfg["length"] / (max(ys) - min(ys))
            obj.data.transform(Matrix.Scale(s, 4))
        obj.data.update()

    def drop_thin(obj):
        """Removes cords and wires: islands that are long but have almost no surface."""
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        seen, doomed = set(), []
        for v in bm.verts:
            if v in seen:
                continue
            stack, island = [v], []
            while stack:
                x = stack.pop()
                if x in seen:
                    continue
                seen.add(x)
                island.append(x)
                stack.extend(e.other_vert(x) for e in x.link_edges)
            faces = {f for x in island for f in x.link_faces}
            pts = np.array([x.co[:] for x in island])
            length = float((pts.max(0) - pts.min(0)).max())
            if length > 0.06 and sum(f.calc_area() for f in faces) / length < 0.03:
                doomed.extend(island)
        bmesh.ops.delete(bm, geom=doomed, context="VERTS")
        bm.to_mesh(obj.data)
        bm.free()
        print("dropped", len(doomed), "cord vertices", flush=True)

    def reduce(obj, budget):
        count = tris(obj)
        if count <= budget:
            return False
        mod = obj.modifiers.new("Reduce", "DECIMATE")
        mod.ratio = budget / count
        mod.use_collapse_triangulate = True
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=mod.name)
        return True

    def smooth(obj):
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.shade_smooth_by_angle(angle=radians(40))

    def rear_lens(obj):
        """Points of the eyepiece: the rear-most glass plane with a real share of lens area,
        so a fibre tip or a glint strip is not taken for the lens."""
        faces = []
        glass = [i for i, s in enumerate(obj.material_slots) if s.material and s.material.name.startswith("Lens glass")]
        for poly in obj.data.polygons:
            if poly.material_index in glass and abs(poly.normal.y) > 0.7:
                pts = [obj.data.vertices[v].co.copy() for v in poly.vertices]
                faces.append((min(p.y for p in pts), poly.area, pts))
        assert faces, "no glass"
        faces.sort(key=lambda f: f[0])
        plane = lambda y0: [f for f in faces if y0 <= f[0] < y0 + 0.006]
        biggest = max(sum(f[1] for f in plane(f[0])) for f in faces)
        for f in faces:
            group = plane(f[0])
            if sum(g[1] for g in group) >= 0.35 * biggest:
                return f[0], [p for g in group for p in g[2]]

    def place(obj, cfg):
        """Origin: optical axis on x = 0, centred fore and aft, lowest point on the rail."""
        co = np.array([v.co[:] for v in obj.data.vertices])
        lo, hi = co.min(0), co.max(0)
        shift = Vector((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, 0.0 if cfg.get("bake") else -lo[2]))
        if cfg["kind"] in ("dot", "scope", "magnifier"):
            rear, cluster = rear_lens(obj)
            shift.x = -(min(p.x for p in cluster) + max(p.x for p in cluster)) / 2
        obj.data.transform(Matrix.Translation(shift))
        obj.data.update()

    def markers(obj, cfg):
        co = np.array([v.co[:] for v in obj.data.vertices])
        lo, hi = co.min(0), co.max(0)
        meta = {"nodes": "*", "origin": [0.0, 0.0, 0.0], "markers": {}, "mounts": {}}
        r3 = lambda x: round(float(x), 4)
        if cfg["kind"] in ("dot", "scope", "magnifier"):
            rear, cluster = rear_lens(obj)
            zl, zh = min(p.z for p in cluster), max(p.z for p in cluster)
            axis = (zl + zh) / 2
            radius = (zh - zl) / 2 * 0.92
            rear, axis, radius = cfg.get("eyepiece", (rear, axis, radius))
            meta["markers"]["Sight"] = [r3(rear - 0.011), r3(axis), 0.0]
            meta["markers"]["ScopeLens"] = [r3(rear), r3(axis), 0.0]
            meta["optic"] = True
            if cfg["kind"] == "dot":
                meta["see_through"] = "Lens glass"
            else:
                meta["lens_radius"] = r3(radius)
            if cfg["kind"] == "magnifier":
                meta["axis"] = r3(axis)
                meta["front"] = r3(hi[1])
        else:
            # The support hand closes round the grip body, below the clamp.
            depth = lo[2]
            body = co[co[:, 2] < depth * 0.4]
            mid = (body[:, 1].min() + body[:, 1].max()) / 2 if len(body) else 0.0
            meta["markers"]["GripL"] = [r3(mid), r3(depth * (0.5 if cfg["kind"] == "vfg" else 0.6)), 0.0]
        meta["bounds"] = [[r3(lo[1]), r3(lo[2]), r3(lo[0])], [r3(hi[1]), r3(hi[2]), r3(hi[0])]]
        return meta

    def bake_grip(low, high, slug, size):
        """Normal and occlusion from the full-resolution kitbash part onto the reduced one."""
        scene = bpy.context.scene
        scene.render.engine = "CYCLES"
        scene.cycles.device = "CPU"
        scene.cycles.samples = 24
        bpy.context.view_layer.objects.active = low
        bpy.ops.object.select_all(action="DESELECT")
        low.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=radians(55), island_margin=0.01, scale_to_bounds=False)
        bpy.ops.object.mode_set(mode="OBJECT")
        mat = bpy.data.materials.new("Bake")
        mat.use_nodes = True
        low.data.materials.clear()
        low.data.materials.append(mat)
        nodes = mat.node_tree.nodes
        tex = nodes.new("ShaderNodeTexImage")
        nodes.active = tex
        out = STAGE / "bake"
        out.mkdir(parents=True, exist_ok=True)
        result = {}
        for kind in ("NORMAL", "AO"):
            img = bpy.data.images.new(f"{slug}_{kind}", size, size, float_buffer=False)
            img.colorspace_settings.name = "Non-Color"
            img.generated_color = (0.5, 0.5, 1, 1) if kind == "NORMAL" else (1, 1, 1, 1)
            tex.image = img
            bpy.ops.object.select_all(action="DESELECT")
            high.select_set(True)
            low.select_set(True)
            bpy.context.view_layer.objects.active = low
            bake = scene.render.bake
            bake.use_selected_to_active = True
            bake.cage_extrusion = 0.002
            bake.max_ray_distance = 0.006
            bake.margin = 6
            bpy.ops.object.bake(type=kind, normal_space="TANGENT", use_selected_to_active=True,
                                cage_extrusion=0.002, max_ray_distance=0.006, margin=6)
            px = np.empty(size * size * 4, np.float32)
            img.pixels.foreach_get(px)
            result[kind] = px.reshape(size, size, 4)
        normal = result["NORMAL"]
        ao = result["AO"][..., 0]
        # Polymer: a dark moulded colour, darker in the recesses, with fine stipple in the normal.
        import zlib
        rng = np.random.default_rng(zlib.crc32(slug.encode()))
        grain = rng.normal(0, 1, (size, size)).astype(np.float32)
        # Burnish exposed moulding and leave warmer dust in sheltered grooves.
        def blur(field):
            for step in (1, 2, 4):
                for axis in (0, 1):
                    field = (np.roll(field, step, axis) + 2*field + np.roll(field, -step, axis)) / 4
            return field
        patch = np.clip(0.5 + 4 * blur(grain), 0, 1)
        rub = np.clip((ao - blur(ao)) * 4, 0, 1) * patch
        dust = (1 - ao) * patch
        color = np.ones((size, size, 4), np.float32)
        for i in range(3):
            color[..., i] = POLYMER[i] * (0.68 + 0.25 * ao + 0.14 * patch + 0.45 * rub + 0.04 * grain)
            color[..., i] += (0.024, 0.016, 0.009)[i] * dust
        # Blender's raw PNG save writes the buffer values directly.
        color[..., :3] = 1.055 * color[..., :3] ** (1 / 2.4) - 0.055
        normal[..., 0] = np.clip(normal[..., 0] + 0.025 * grain, 0, 1)
        normal[..., 1] = np.clip(normal[..., 1] + 0.025 * np.roll(grain, 7, axis=0), 0, 1)
        orm = np.ones((size, size, 4), np.float32)
        orm[..., 0] = ao
        orm[..., 1] = np.clip(0.68 + 0.14 * dust - 0.24 * rub + 0.035 * grain, 0, 1)
        orm[..., 2] = 0.0
        paths = {}
        for key, data, colour in (("color", color, True), ("normal", normal, False), ("orm", orm, False)):
            img = bpy.data.images.new(f"{slug}_{key}", size, size, float_buffer=True)
            img.colorspace_settings.name = "sRGB" if colour else "Non-Color"
            img.pixels.foreach_set(data.astype(np.float32).ravel())
            path = out / f"{slug}_{key}.png"
            img.filepath_raw = str(path)
            img.file_format = "PNG"
            img.save()
            bpy.data.images.remove(img)
            paths[key] = path
        low.data.materials.clear()
        low.data.materials.append(textured_material("Attachment | Polymer", paths["color"], paths["normal"], paths["orm"]))
        bpy.data.materials.remove(mat)
        bpy.data.objects.remove(high, do_unlink=True)

    def export(item_id, cfg):
        reset()
        path = source_path(cfg["src"])
        import_source(path)
        obj = gather(cfg)
        folder, slug = item_id.split("/")
        obj.name = slug
        obj.data.name = slug
        orient(obj, cfg)
        if cfg.get("bake"):
            high = obj.copy()
            high.data = obj.data.copy()
            bpy.context.scene.collection.objects.link(high)
            reduced = reduce(obj, cfg["budget"])
            smooth(obj)
            place(obj, cfg)
            co = np.array([v.co[:] for v in high.data.vertices])
            lo, hi = co.min(0), co.max(0)
            high.data.transform(Matrix.Translation(Vector((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, 0))))
            bake_grip(obj, high, slug, cfg["size"])
        else:
            remap(obj, cfg)
            if cfg.get("drop_thin"):
                drop_thin(obj)
            if reduce(obj, cfg["budget"]):
                smooth(obj)
            place(obj, cfg)
        meta = markers(obj, cfg)
        game_pivot(meta)
        meta["real"] = "supplied model, %s (tools/weapons/attachments/supplied.py)" % cfg["src"].split("/")[0]
        target = LIBRARY / folder / (slug + ".glb")
        target.parent.mkdir(parents=True, exist_ok=True)
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.export_scene.gltf(filepath=str(target), export_format="GLB", use_selection=True,
            export_animations=False, export_extras=False, export_yup=True, export_image_format="AUTO",
            export_materials="EXPORT")
        # The glTF writer can discard degenerate triangles during export.
        with target.open("rb") as stream:
            stream.seek(12)
            length = int.from_bytes(stream.read(4), "little")
            assert stream.read(4) == b"JSON"
            gltf = json.loads(stream.read(length))
        meta["triangles"] = sum(gltf["accessors"][p["indices"]]["count"] // 3
                                for mesh in gltf["meshes"] for p in mesh["primitives"])
        (LIBRARY / folder / (slug + ".json")).write_text(json.dumps(meta, indent=1) + "\n", encoding="utf-8")
        print(f"EXPORTED {item_id} {meta['triangles']} tris markers={meta['markers']}", flush=True)

    def review(item_id):
        reset()
        folder, slug = item_id.split("/")
        bpy.ops.import_scene.gltf(filepath=str(LIBRARY / folder / (slug + ".glb")))
        objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        co = np.array([(o.matrix_world @ v.co)[:] for o in objs for v in o.data.vertices])
        lo, hi = co.min(0), co.max(0)
        center = Vector(((lo + hi) / 2).tolist())
        size = float((hi - lo).max())
        scene = bpy.context.scene
        scene.render.engine = "BLENDER_EEVEE"
        world = bpy.data.worlds.new("w")
        scene.world = world
        world.use_nodes = True
        world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.42, 0.44, 0.46, 1)
        world.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.0
        sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        sun.data.energy = 3.5
        sun.rotation_euler = (radians(50), radians(10), radians(35))
        scene.collection.objects.link(sun)
        scene.render.resolution_x = 900
        scene.render.resolution_y = 900
        scene.view_settings.view_transform = "Standard"
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = size * 1.25
        scene.collection.objects.link(cam)
        scene.camera = cam
        out = STAGE / "review"
        out.mkdir(parents=True, exist_ok=True)
        # Blender frame after the glTF import: X right, -Y... the importer restores +Y forward.
        views = {"side": (1, 0, 0), "rear": (0, -1, 0.0001), "iso": (0.8, -0.9, 0.6), "front": (-0.6, 1, 0.35)}
        for k, d in views.items():
            d = Vector(d).normalized()
            cam.location = center + d * size * 4
            up = Vector((0, 0, 1))
            right = (-d).cross(up).normalized()
            cam.rotation_euler = Matrix((right, right.cross(-d), d)).transposed().to_euler()
            scene.render.filepath = str(out / f"{slug}_{k}.png")
            bpy.ops.render.render(write_still=True)
        # Untextured silhouette check.
        clay = bpy.data.materials.new("clay")
        for o in objs:
            for i in range(len(o.material_slots)):
                o.material_slots[i].material = clay
        for k in ("side", "iso"):
            d = Vector(views[k]).normalized()
            cam.location = center + d * size * 4
            right = (-d).cross(Vector((0, 0, 1))).normalized()
            cam.rotation_euler = Matrix((right, right.cross(-d), d)).transposed().to_euler()
            scene.render.filepath = str(out / f"{slug}_{k}_clay.png")
            bpy.ops.render.render(write_still=True)

    failed = []
    for item_id in ids:
        try:
            if mode == "export":
                export(item_id, ITEMS[item_id])
            else:
                review(item_id)
        except Exception as exc:  # report every item, then fail
            import traceback
            traceback.print_exc()
            failed.append((item_id, str(exc)))
    if failed:
        raise SystemExit("FAILED " + json.dumps(failed))


if __name__ == "__main__":
    if "--" in sys.argv and sys.argv[sys.argv.index("--") + 1] == "blender":
        args = sys.argv[sys.argv.index("--") + 2:]
        blender(args[0], args[1:])
    else:
        main()
