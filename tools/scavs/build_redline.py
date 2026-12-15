"""Build the three supplied Redline outfits with Blender 5.3, without running source scripts.
blender -b --factory-startup --disable-autoexec -P tools/scavs/build_redline.py -- <source directory>
"""
from collections import defaultdict
from pathlib import Path
from math import hypot
import sys

import bpy
import bmesh
from mathutils import Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import build_scavs as bs

SOURCES = {"field": "", "recon": "Game_Ready_Quad_", "heavy": "15k_Quads_"}
HEIGHT = 1.80
# The source A poses are much narrower than the procedural scavs.
JOINTS = {
    "UpperArm": (.104, .012, .798), "LowerArm": (.163, .022, .671),
    "Hand": (.211, -.027, .556), "UpperLeg": (.061, -.009, .508),
    "LowerLeg": (.091, -.011, .270), "Foot": (.108, .009, .056),
}


def ramp(v, a, b):
    t = min(1., max(0., (v-a)/(b-a)))
    return t*t*(3-2*t)


def arm_limit(z):
    return max(.089, min(.158, .096 + (.75-z)*.39))


def weights(p):
    x, y, z = p
    side = bs.sfx(x)
    x = abs(x)
    if z < .54 and x < .166:
        chain = [("Foot"+side, .045, .116), ("LowerLeg"+side, .22, .315),
                 ("UpperLeg"+side, .432, .534), ("Hips", 1., 2.)]
    elif .42 < z < .862 and x > arm_limit(z)-.013:
        arm = ramp(x-arm_limit(z), -.011, .014) * (1-ramp(z, .78, .86))
        hand = 1-ramp(z, .534, .582)
        upper = ramp(z, .623, .714)
        return {"Chest": 1-arm, "UpperArm"+side: arm*upper,
                "LowerArm"+side: arm*(1-hand-upper), "Hand"+side: arm*hand}
    else:
        chain = [("Hips", .54, .603), ("Spine", .603, .663),
                 ("Chest", .824, .854), ("Neck", .854, .887), ("Head", 1., 2.)]
    prev = None
    for name, start, end in chain:
        if z < start:
            return {name: 1.} if prev is None else {prev: 1-t, name: t}
        prev, t = name, ramp(z, start, end)
    return {"Head": 1.}


def slot(look, point):
    x, y, z = point
    x = abs(x)
    if x > .171 and .44 < z < (.546 if look == "field" else .557):
        return "cloth_redline_gloves"
    if look == "field":
        if z > .941 + .07*y or (z > .914 and y < -.097):
            return "cloth_redline_cap"
        if .62 < z < .842 and y > .074 and x < .08:
            return "bag_redline"
        if .593 < z < .838 and x < min(.127, arm_limit(z)-.011) and (z < .809 or x > .044):
            if z < .725 and y < -.079:
                return "rig_redline_field"
            return "armor_redline_field"
    elif look == "recon":
        if .857 < z < .909 and y < -.022 and x < .055:
            return "cloth_redline_wrap"
        if .595 < z < .803 and x < min(.111, arm_limit(z)-.009) and (y < -.029 or y > .042 or z < .686):
            return "rig_redline_recon"
    else:
        if z > .866 and x < .074:
            return "helmet_redline"
        if .527 < z < .626 and x < .145:
            return "rig_redline_heavy"
        if .626 <= z < .835 and x < min(.103, arm_limit(z)-.009):
            return "armor_redline_heavy"
    return "Body"


def lining(name, p):
    """Pull the uniform in under the kit, preserving the original seams at every cut."""
    x, y, z = p
    if name.endswith("gloves"):
        return Vector((x*.98, -.045+(y+.045)*.84, .555+(z-.555)*.92))
    if name.endswith("cap"):
        return Vector((x*.94, max(-.08, y), .94+(z-.94)*.89))
    if name.endswith("wrap"):
        return Vector((x*.93, y*.75, z))
    r = max(1., hypot(x/.087, y/.062))
    return Vector((x/r*.964, y/r*.964, z))


def make_rig(look):
    root = bpy.data.objects.new("Redline_"+look, None)
    bpy.context.collection.objects.link(root)
    rig = bs.build_rig(bs.Model("Redline", HEIGHT, 1), root)
    bpy.ops.object.mode_set(mode="EDIT")
    bones = rig.data.edit_bones
    for sign in (1, -1):
        suffix = bs.sfx(sign)
        for name, (x, y, z) in JOINTS.items():
            bone = bones[name+suffix]
            bone.head = Vector((sign*x, y, z))*HEIGHT
            if name not in ("UpperLeg",):
                bone.parent.tail = bone.head
        bones["Hand"+suffix].tail = Vector((sign*.224, -.054, .485))*HEIGHT
        bones["Foot"+suffix].tail = Vector((sign*.112, -.065, .021))*HEIGHT
    bpy.ops.object.mode_set(mode="OBJECT")
    bs.marker(rig, "Head_Point", "Head", Vector((0, -.046, .944))*HEIGHT)
    bs.marker(rig, "Hand_R_Point", "Hand.R", Vector((-.217, -.044, .532))*HEIGHT)
    return rig


def uncovered_head(source, rig):
    """The heavy source has no head inside its helmet. Fit the hooded
    recon head into the high neck seal using just its reduced color map."""
    with bpy.data.libraries.load(str(source)) as (_, data):
        data.objects = ["model"]
    donor = data.objects[0]
    src = donor.data
    mat = src.materials[0]
    atlas = next(n.image for n in mat.node_tree.nodes if n.type == "TEX_IMAGE" and n.image.colorspace_settings.name == "sRGB")
    atlas.name = "hood.png"
    atlas.filepath_raw = "//hood.png"
    atlas.scale(1024, 1024)
    atlas.pack()
    # Reading a library object outside a scene requires its local transform.
    from mathutils import Matrix
    matrix = Matrix.LocRotScale(donor.location, donor.rotation_euler, donor.scale)
    verts = [matrix @ v.co + Vector((0, 0, .5)) for v in src.vertices]
    faces = [f for f in src.polygons if all(verts[i].z > .847 and abs(verts[i].x) < .072 for i in f.vertices)]
    ids = sorted({i for f in faces for i in f.vertices})
    mapping = {i: j for j, i in enumerate(ids)}
    coords = [Vector((verts[i].x*.94, verts[i].y-.011, verts[i].z-.004))*HEIGHT for i in ids]
    mesh = bpy.data.meshes.new("Liner")
    mesh.from_pydata(coords, [], [[mapping[i] for i in f.vertices] for f in faces], shade_flat=False)
    uv = mesh.uv_layers.new()
    for f, dst in zip(faces, mesh.polygons):
        for l, j in zip(f.loop_indices, dst.loop_indices):
            uv.data[j].uv = src.uv_layers.active.data[l].uv
    skin = bpy.data.materials.new("Hood")
    skin.use_nodes = True
    nt = skin.node_tree
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = atlas
    nt.links.new(tex.outputs["Color"], nt.nodes["Principled BSDF"].inputs["Base Color"])
    nt.nodes["Principled BSDF"].inputs["Roughness"].default_value = .79
    mesh.materials.append(skin)
    head = bpy.data.objects.new("Under_helmet_redline", mesh)
    bpy.context.collection.objects.link(head)
    head.parent = rig
    head.modifiers.new("Skin", "ARMATURE").object = rig
    head.vertex_groups.new(name="Head").add(list(range(len(ids))), 1., "REPLACE")


def detached(name, source, original_size):
    """Trim away adjoining garments. Turn the cut edges inward and line the
    exposed side of each shell for the world pickup and rotating inspection."""
    mesh = source.copy()
    mesh.name = "Item_" + name
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.delete(bm, geom=list(bm.verts)[original_size:], context="VERTS")
    lining_mat = bpy.data.materials.new("Lining_" + name)
    lining_mat.use_nodes = True
    shader = lining_mat.node_tree.nodes["Principled BSDF"]
    visor = name == "helmet_redline"
    shader.inputs["Base Color"].default_value = (.065, .025, .007, 1) if visor else (.019, .017, .014, 1)
    shader.inputs["Roughness"].default_value = .18 if visor else .8
    mesh.materials.append(lining_mat)
    cuts = {
        "armor_redline_field": (.634, .827, .089),
        "armor_redline_heavy": (.641, .82, .086),
        "rig_redline_recon": (.60, .79, .085),
        "rig_redline_heavy": (.548, .608, .128),
        "cloth_redline_gloves": (.45, .542, .26),
        "cloth_redline_wrap": (.863, .902, .05),
        "helmet_redline": (.881, 1., .064),
    }
    if name in cuts:
        lo, hi, width = cuts[name]
        for axis, offset, sign in [(2, lo, -1), (2, hi, 1), (0, width, 1), (0, -width, -1)]:
            normal = Vector()
            normal[axis] = sign
            bmesh.ops.bisect_plane(bm, geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
                                   plane_co=normal*offset*sign*HEIGHT, plane_no=normal, clear_outer=True)
    if visor:
        for face in bm.faces:
            x, y, z = face.calc_center_median() / HEIGHT
            if .897 < z < .948 and y < -.054 and abs(x) < .05:
                face.material_index = 1
    # Discard small fragments at the edges of adjoining garments.
    islands = []
    unseen = set(bm.verts)
    while unseen:
        stack = [unseen.pop()]
        group = []
        while stack:
            v = stack.pop()
            group.append(v)
            for edge in v.link_edges:
                w = edge.other_vert(v)
                if w in unseen:
                    unseen.remove(w)
                    stack.append(w)
        islands.append(group)
    for group in islands:
        if len(group) < 32:
            bmesh.ops.delete(bm, geom=group, context="VERTS")
    for step in range(4):
        rim = [v for v in bm.verts if v.is_boundary]
        smooth = [(v, sum((e.other_vert(v).co for e in v.link_edges if e.is_boundary), Vector())*.5)
                  for v in rim if sum(e.is_boundary for e in v.link_edges) == 2]
        for v, co in smooth:
            v.co = v.co.lerp(co, .5)
    if name.endswith("gloves"):
        for v in bm.verts:
            v.co.x += -.327 if v.co.x > 0 else .327
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(mesh.name, mesh)
    bpy.context.collection.objects.link(obj)
    layer = obj.modifiers.new("Bound hem", "SOLIDIFY")
    layer.thickness = .003 if name.startswith("cloth") else .008
    layer.material_offset = 1
    layer.material_offset_rim = 1
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=layer.name)


def build(look, source):
    bpy.ops.wm.open_mainfile(filepath=str(source), use_scripts=False)
    obj = bpy.context.scene.objects["model"]
    src = obj.data
    mat = src.materials[0]
    mat.name = "Redline_"+look
    mat.use_backface_culling = False
    # Source geometry is one metre high, centred on the origin, looking down -Y.
    verts = [obj.matrix_world @ v.co + Vector((0, 0, .5)) for v in src.vertices]
    groups = defaultdict(list)
    seams = defaultdict(set)
    for face in src.polygons:
        center = sum((verts[i] for i in face.vertices), Vector()) / len(face.vertices)
        name = slot(look, center)
        groups[name].append(face)
        for i in face.vertices:
            seams[i].add(name)
    # Relax the hidden layer across UV islands. Keep edges adjoining
    # the fixed body in place, and bind the kit edges down to the liner.
    neighbors = defaultdict(set)
    for edge in src.edges:
        a, b = edge.vertices
        neighbors[a].add(b)
        neighbors[b].add(a)
    inside = {i: min(names) for i, names in seams.items() if "Body" not in names}
    beneath = list(verts)
    for i, label in inside.items():
        beneath[i] = lining(label, verts[i])
    for step in range(24):
        prev = list(beneath)
        for i, label in inside.items():
            if step > 0 and label.endswith("gloves"):
                continue
            mean = sum((prev[j] for j in neighbors[i]), Vector()) / len(neighbors[i])
            beneath[i] = prev[i].lerp(mean, .48)
    rig = make_rig(look)
    if look == "heavy":
        uncovered_head(source.with_name(source.name.replace("15k_Quads", "Game_Ready_Quad")), rig)
    uv = src.uv_layers.active.data
    # Bind the narrow sidewalls with the same dark fabric as the inside
    # of the glove, without adding a second material pass to every item.
    glove = min(groups["cloth_redline_gloves"], key=lambda f: abs(verts[f.vertices[0]].z-.512))
    binding = sum((uv[i].uv for i in glove.loop_indices), Vector((0, 0))) / len(glove.vertices)
    for name, faces in groups.items():
        ids = sorted({i for f in faces for i in f.vertices})
        index = {v: i for i, v in enumerate(ids)}
        indices = [[index[i] for i in f.vertices] for f in faces]
        for under in ([False] if name == "Body" else [False, True]):
            if under and name == "helmet_redline":
                continue
            label = ("Under_" if under else "") + name
            mesh = bpy.data.meshes.new(label)
            coords = [(beneath if under else verts)[i] for i in ids]
            polys = list(indices)
            mapped = list(ids)
            if not under and name != "Body":
                outer = {}
                for face in faces:
                    for a, b in face.edge_keys:
                        if len(seams[a] & seams[b]) < 2 or (a not in inside and b not in inside):
                            continue
                        for v in (a, b):
                            if v not in outer:
                                outer[v] = len(coords)
                                coords.append(beneath[v])
                                mapped.append(v)
                        polys.append([index[a], index[b], outer[b], outer[a]])
            mesh.from_pydata([v*HEIGHT for v in coords], [], polys, shade_flat=False)
            if under:
                cloth = bpy.data.materials.new(label)
                cloth.diffuse_color = (.028, .03, .033, 1)
                if name.endswith("gloves"):
                    cloth.diffuse_color = (.24, .123, .08, 1)
                elif name.endswith("cap"):
                    cloth.diffuse_color = (.024, .017, .012, 1)
                elif look == "recon":
                    cloth.diffuse_color = (.068, .073, .058, 1)
                cloth.use_nodes = True
                shader = cloth.node_tree.nodes.get("Principled BSDF")
                shader.inputs["Base Color"].default_value = cloth.diffuse_color
                shader.inputs["Roughness"].default_value = .86
                if not name.endswith("gloves"):
                    layer = mesh.uv_layers.new()
                    for loop in mesh.loops:
                        x, y, z = mesh.vertices[loop.vertex_index].co
                        layer.data[loop.index].uv = ((x+.52*y)*2.3, z*2.3)
                    tex = cloth.node_tree.nodes.new("ShaderNodeTexImage")
                    pattern = "camo" if look == "recon" and name.startswith("rig") else "cloth"
                    tex.image = bpy.data.images.load(str(HERE/"textures_scav"/(pattern+".png")), check_existing=True)
                    mix = cloth.node_tree.nodes.new("ShaderNodeMix")
                    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
                    mix.inputs["Factor"].default_value = 1.
                    mix.inputs[7].default_value = cloth.diffuse_color
                    cloth.node_tree.links.new(tex.outputs["Color"], mix.inputs[6])
                    cloth.node_tree.links.new(mix.outputs[2], shader.inputs["Base Color"])
                cloth.use_backface_culling = False
                mesh.materials.append(cloth)
            else:
                mesh.materials.append(mat)
                layer = mesh.uv_layers.new()
                for dst, face in zip(mesh.polygons, faces):
                    for a, b in zip(dst.loop_indices, face.loop_indices):
                        layer.data[a].uv = uv[b].uv
                if name != "Body" and (look == "field" or not name.endswith("gloves")):
                    # The loose mesh gets its own edge treatment.
                    detached(name, mesh, len(ids))
                for f in list(mesh.polygons)[len(faces):]:
                    for loop in f.loop_indices:
                        layer.data[loop].uv = binding
            part = bpy.data.objects.new(label, mesh)
            bpy.context.collection.objects.link(part)
            part.parent = rig
            part.modifiers.new("Skin", "ARMATURE").object = rig
            for j, i in enumerate(mapped):
                for bone, weight in weights(verts[i]).items():
                    if weight > 0:
                        group = part.vertex_groups.get(bone) or part.vertex_groups.new(name=bone)
                        group.add([j], weight, "REPLACE")
    bpy.data.objects.remove(obj, do_unlink=True)
    path = HERE.parents[1] / "assets" / "scavs" / ("redline_"+look+".glb")
    bs.export(look, str(path))


if __name__ == "__main__":
    base = Path(sys.argv[sys.argv.index("--")+1]).resolve()
    for look, prefix in SOURCES.items():
        build(look, base / f"Meshy_AI_Tactical_Soldier_{prefix}20261215_texture.blend")
