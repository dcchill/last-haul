"""Rig the supplied textured Buzzcut mesh in Blender 5.3. See assets/survivor/README.md.
Coordinates below are millimetres in the normalized source A pose, before centering.
"""

from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.geometry import intersect_point_line

ROOT = Path(__file__).resolve().parents[2]
SOURCE = "Meshy_AI_Soldier_Buzzcut_Character_20261214_texture.blend"
EDITABLE = ROOT / "Documentation/development/Player art/Buzzcut_Rigged.blend"
GAME = ROOT / "assets/survivor/buzzcut.glb"

# Knuckle, intermediate joint, distal joint and fingertip. Mirrored across the sagittal plane.
DIGITS = {
    "Thumb": [(448, 7, 980), (433, -12, 949), (428, -26, 924), (425, -35, 902)],
    "Index": [(479, -12, 929), (486, -23, 889), (486, -29, 862), (482, -30, 839)],
    "Middle": [(486, 12, 925), (494, 7, 880), (494, 5, 847), (489, 5, 823)],
    "Ring": [(490, 37, 928), (498, 43, 887), (496, 47, 860), (493, 48, 836)],
    "Pinky": [(491, 60, 931), (499, 69, 901), (498, 75, 885), (496, 79, 865)],
}
SIDES = [(1, "Left"), (-1, "Right")]


def meters(point):
    return (Vector(point) - Vector((0, 32, 0))) * 0.001


def ramp(value, lo, hi):
    t = max(0, min(1, (value - lo) / (hi - lo)))
    return t * t * (3 - 2 * t)


def between(first, second, t):
    return {first: 1 - t, second: t}


def armature():
    data = bpy.data.armatures.new("Survivor")
    rig = bpy.data.objects.new("Armature", data)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")

    def chain(prefix, parent, names, points, sign=1, curl=None):
        for i, name in enumerate(names):
            bone = data.edit_bones.new(prefix + name)
            if parent:
                bone.parent = data.edit_bones[parent]
            a, b = points[i : i + 2]
            bone.head = meters((sign * a[0], a[1], a[2]))
            bone.tail = meters((sign * b[0], b[1], b[2]))
            if bone.parent and (bone.head - bone.parent.tail).length < 0.00001:
                bone.use_connect = True
            if curl:
                bone.align_roll(Vector(curl))
            parent = bone.name

    chain(
        "",
        None,
        ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"],
        [
            (0, 32, 949),
            (0, 32, 1090),
            (0, 32, 1220),
            (0, 32, 1380),
            (0, 32, 1535),
            (0, 10, 1618),
            (0, 10, 1780),
        ],
    )
    for sign, side in SIDES:
        chain(
            side,
            "Hips",
            ["UpLeg", "Leg", "Foot", "ToeBase"],
            [
                (105, 32, 908),
                (141, 31, 510),
                (185, 64, 110),
                (211, -76, 58),
                (213, -155, 55),
            ],
            sign,
        )
        chain(
            side,
            "Spine2",
            ["Shoulder", "Arm", "ForeArm", "Hand"],
            [
                (63, 46, 1460),
                (199, 52, 1452),
                (328, 70, 1220),
                (451, 34, 1000),
                (486, 19, 928),
            ],
            sign,
        )
        for digit, points in DIGITS.items():
            # Positive local X flexes into the palm. The thumb opposes the four fingers.
            inward = (-sign, 0, 0) if digit != "Thumb" else (-0.38 * sign, 1, 0)
            chain(
                side + "Hand" + digit,
                side + "Hand",
                ["1", "2", "3"],
                points,
                sign,
                inward,
            )
    bpy.ops.object.mode_set(mode="OBJECT")
    rig.show_in_front = True
    data.display_type = "STICK"
    return rig


def finger_weights(side, p):
    candidates = []
    for digit, points in DIGITS.items():
        for i in range(3):
            a, b = map(Vector, points[i : i + 2])
            _, t = intersect_point_line(p, a, b)
            q = a.lerp(b, max(0, min(1, t)))
            candidates.append(((p - q).length, digit, i, t))
    _, digit, i, t = min(candidates)
    bones = [side + "Hand"] + [side + "Hand" + digit + str(k) for k in (1, 2, 3)]
    # Blend only along the chosen finger, never across the gap to another digit.
    if t < 0.5 or i == 2:
        return between(bones[i], bones[i + 1], ramp(t, -0.24, 0.31))
    return between(bones[i + 1], bones[i + 2], ramp(t, 0.78, 1.19))


def weights(point):
    side = "Left" if point.x > 0 else "Right"
    x, y, z = abs(point.x), point.y, point.z
    if z < 954:
        if x > 380:
            return finger_weights(side, Vector((x, y, z)))
        if z < 110 and y < -55:
            return between(side + "ToeBase", side + "Foot", ramp(y, -102, -55))
        if z < 185:
            return between(side + "Foot", side + "Leg", ramp(z, 74, 179))
        if z < 700:
            return between(side + "Leg", side + "UpLeg", ramp(z, 442, 578))
        # Raise the transition down the inseam to keep the crotch on the pelvis.
        return between(
            side + "UpLeg",
            "Hips",
            max(ramp(z, 804, 954), ramp(z, 767, 856) * (1 - ramp(x, 6, 85))),
        )
    if x > max(186, 235 - (z - 1200) * 0.32) and z < 1530:
        if z < 978:
            return finger_weights(side, Vector((x, y, z)))
        if z < 1110:
            return between(
                side + "Hand", side + "ForeArm", ramp(z - 0.42 * (x - 451), 969, 1030)
            )
        elbow = z - 0.53 * (x - 328)
        return between(side + "ForeArm", side + "Arm", ramp(elbow, 1142, 1298))
    if z < 1155:
        return between("Hips", "Spine", ramp(z, 954, 1087))
    if z < 1265:
        return between("Spine", "Spine1", ramp(z, 1155, 1265))
    if z < 1410:
        return between("Spine1", "Spine2", ramp(z, 1250, 1390))
    if z < 1560:
        return between("Spine2", "Neck", ramp(z, 1505, 1560) * (1 - ramp(x, 55, 103)))
    return between("Neck", "Head", ramp(z, 1560, 1624))


def bind(obj, rig, points):
    mesh = obj.data
    neighbors = [set() for _ in points]
    for edge in mesh.edges:
        a, b = edge.vertices
        neighbors[a].add(b)
        neighbors[b].add(a)
    values = []
    for p in points:
        x, z = abs(p.x), p.z
        w = weights(p)
        if z > 1280 and x > 118:
            # Share the deltoid with the chest and blend the sleeve into the armpit.
            side = "Left" if p.x > 0 else "Right"
            arm = ramp(x - 0.24 * (1430 - z), 136, 244) * (1 - ramp(z, 1480, 1540))
            w = between("Spine2", side + "Arm", arm)
        values.append(w)
    for iteration in range(3):
        updated = []
        for i, w in enumerate(values):
            p = points[i]
            if not neighbors[i] or (abs(p.x) > 385 and p.z < 955 and iteration > 0):
                updated.append(w)
                continue
            result = {key: 0.46 * share for key, share in w.items()}
            for n in neighbors[i]:
                for key, share in values[n].items():
                    result[key] = result.get(key, 0) + 0.54 * share / len(neighbors[i])
            updated.append(result)
        values = updated

    groups = {b.name: obj.vertex_groups.new(name=b.name) for b in rig.data.bones}
    usage = {key: 0 for key in groups}
    for index, w in enumerate(values):
        ranked = sorted(((v, k) for k, v in w.items() if v > 0.001), reverse=True)[:4]
        total = sum(v for v, k in ranked)
        assert total > 0
        for v, key in ranked:
            groups[key].add([index], v / total, "REPLACE")
            usage[key] += 1
    for name, count in usage.items():
        if "Hand" in name:
            assert count >= 3, (name, count)
    print("Hand vertex counts", {k: v for k, v in usage.items() if "Hand" in k})
    obj.parent = rig
    modifier = obj.modifiers.new("Survivor skin", "ARMATURE")
    modifier.object = rig


def refine_hands(mesh):
    # Add loops around the small knuckles only. Keep UV seams and the wrist boundary.
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.normal_update()

    def on_hand(v):
        return abs(v.co.x) > 0.39 and v.co.z < 1.004

    edges = [e for e in bm.edges if all(on_hand(v) for v in e.verts)]
    bmesh.ops.subdivide_edges(bm, edges=edges, cuts=1, use_grid_fill=True)
    hand = [v for v in bm.verts if on_hand(v)]
    for _ in range(4):
        bmesh.ops.smooth_vert(
            bm,
            verts=hand,
            factor=0.52,
            use_axis_x=True,
            use_axis_y=True,
            use_axis_z=True,
        )
    # A partially subdivided face at the wrist may have more than four corners.
    # Blender needs triangles or quads to generate glTF normal-map tangents.
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    for face in bm.faces:
        face.smooth = True
    bm.to_mesh(mesh)
    bm.free()
    # The supplied custom split normals are relative to the old face fans.
    # Recalculate after subdivision, including at the UV seams.
    if mesh.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    mesh.update()


def build():
    assert Path(bpy.data.filepath).name == SOURCE, "Run on the original textured file"
    obj = bpy.data.objects["model"]
    mesh = obj.data
    assert len(mesh.vertices) == 13343 and len(mesh.uv_layers) == 1
    assert len(bpy.data.images) == 4 and all(im.packed_file for im in bpy.data.images)
    coords = [obj.matrix_world @ v.co for v in mesh.vertices]
    floor = min(p.z for p in coords)
    factor = 1800 / (max(p.z for p in coords) - floor)
    points = [(p - Vector((0, 0, floor))) * factor for p in coords]
    obj.matrix_world = Matrix.Identity(4)
    for v, p in zip(mesh.vertices, points):
        v.co = meters(p)
    refine_hands(mesh)
    points = [v.co * 1000 + Vector((0, 32, 0)) for v in mesh.vertices]
    mesh.name = obj.name = "Body"
    mat = mesh.materials[0]
    mat.name = "Buzzcut"
    # Preserve the original image data. The glTF exporter packs roughness and metalness.
    for image in bpy.data.images:
        image.name = image.name.replace("texture_0.png", "albedo.png").replace(
            "texture_0_", ""
        )
    rig = armature()
    bind(obj, rig, points)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(EDITABLE), compress=True)
    bpy.ops.export_scene.gltf(
        filepath=str(GAME),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_skins=True,
        export_animations=False,
        export_morph=False,
        export_tangents=True,
        export_materials="EXPORT",
        export_image_format="AUTO",
    )
    print("Rigged", len(mesh.loop_triangles), "triangles", len(rig.data.bones), "bones")


build()
