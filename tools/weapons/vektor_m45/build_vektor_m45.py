"""Build the Vektor M45 exterior and optional review renders.

blender -b --factory-startup -P tools/weapons/vektor_m45/build_vektor_m45.py -- --game
"""

import json
from math import cos, sin, tau
from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector


OUT = Path(__file__).resolve().parent
GAME = OUT.parents[2] / "assets" / "weapons" / "vektor_m45"
sys.path.insert(0, str(OUT.parent / "ump45"))
sys.dont_write_bytecode = True
from build_ump45 import Part, box_uv

P, I, D, M, W, R, G, C = range(8)


def finish(name, color, roughness, metal=0.0, grain=0.0):
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*color, 1)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    bsdf = nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metal
    if grain:
        noise = nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 720 if grain > .13 else 450
        noise.inputs["Detail"].default_value = 1.5
        uv = nodes.new("ShaderNodeTexCoord")
        links.new(uv.outputs["Object"], noise.inputs["Vector"])
        bump = nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = grain
        bump.inputs["Distance"].default_value = .00042
        links.new(noise.outputs["Fac"], bump.inputs["Height"])
        links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
        patina = nodes.new("ShaderNodeTexNoise")
        patina.inputs["Scale"].default_value = 39
        patina.inputs["Detail"].default_value = 2
        links.new(uv.outputs["Object"], patina.inputs["Vector"])
        tone = nodes.new("ShaderNodeValToRGB")
        dark, light = tone.color_ramp.elements
        dark.position, light.position = .22, .81
        dark.color = (*(c * .86 for c in color), 1)
        light.color = (*(c * 1.14 for c in color), 1)
        links.new(patina.outputs["Fac"], tone.inputs["Fac"])
        links.new(tone.outputs["Color"], bsdf.inputs["Base Color"])
    return material


def profile(points):
    return [((x - 608) / 1000, (263 - z) / 1000) for x, z in points]


def object_from_part(part):
    mesh = bpy.data.meshes.new(part.name)
    mesh.from_pydata([(x, y, z) for y, x, z in part.verts], [],
                     [face[::-1] for face in part.faces])
    obj = bpy.data.objects.new(part.name, mesh)
    bpy.context.collection.objects.link(obj)
    for material in MATERIALS:
        mesh.materials.append(material)
    for face, material in zip(mesh.polygons, part.mats):
        face.material_index = material
    return obj


def plate(name, points, left, right, material=P, bevel=2):
    part = Part(name)
    part.plate(profile(points), left / 1000, right / 1000, material, bevel / 1000)
    return object_from_part(part)


def block(name, x, z, left, right, material, bevel=1):
    return plate(name, [(x[0], z[0]), (x[1], z[0]), (x[1], z[1]), (x[0], z[1])],
                 left, right, material, bevel)


def subtract(obj, points, left, right, material=D):
    cutter = plate("Profile cutter", points, left, right, material, 0)
    bpy.context.view_layer.objects.active = obj
    modifier = obj.modifiers.new("Recess", "BOOLEAN")
    modifier.object = cutter
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.data.objects.remove(cutter, do_unlink=True)


def cyl(name, a, b, radius, material, sides=10, bevel=.8):
    def point(p):
        return (p[1] / 1000, (p[0] - 608) / 1000, (263 - p[2]) / 1000)

    part = Part(name)
    part.cyl(point(a), point(b), radius / 1000, radius / 1000, material, sides, bevel / 1000)
    return object_from_part(part)


def frame(name, outer, inner, left, right, material, bevel):
    part = Part(name)
    part.loop(profile(outer), profile(inner), left / 1000, right / 1000, material, bevel / 1000)
    return object_from_part(part)


def build():
    upper = plate("Molded receiver and handguard", [
        (190, 112), (207, 99), (252, 103), (270, 107), (473, 122), (705, 125),
        (717, 101), (752, 103), (785, 130), (818, 155), (826, 215), (805, 246),
        (755, 249), (513, 246), (472, 258), (416, 238), (220, 232), (190, 210),
    ], -40, 40, P, 5)
    subtract(upper, [(293, 119), (419, 123), (433, 123), (435, 142), (424, 147),
                     (296, 139)], -48, -31)
    for start, end in ((251, 327), (354, 426)):
        subtract(upper, [(start, 162), (end - 4, 166), (end, 172), (end - 5, 179),
                         (start + 3, 174), (start - 2, 169)], -46, -26)
    subtract(upper, [(450, 191), (488, 191), (494, 195), (492, 204), (454, 204),
                     (448, 199)], -46, -34)
    subtract(upper, [(533, 134), (659, 138), (674, 145), (668, 161), (545, 159),
                     (532, 153)], 32, 49)
    lower = plate("Lower receiver molding", [
        (471, 220), (528, 224), (751, 230), (771, 226), (811, 230), (811, 249),
        (773, 261), (750, 284), (686, 293), (581, 288), (558, 309), (517, 305), (479, 276),
    ], -34, 34, P, 4)
    panel = plate("Angled receiver panel molding", [(505, 175), (760, 181), (779, 192),
                  (775, 236), (759, 246), (521, 238), (505, 231)], -44, -35, P, 2.5)
    subtract(panel, [(598, 185), (701, 187), (675, 217), (599, 219), (595, 214)],
             -49, -40.8, I)
    subtract(panel, [(712, 189), (752, 190), (756, 194), (756, 223), (687, 221),
                     (684, 216)], -49, -40.8, I)
    right_panel = plate("Reverse receiver molding", [(510, 178), (760, 183), (777, 197),
                        (771, 238), (527, 237), (510, 229)], 35, 43, P, 2.5)
    subtract(right_panel, [(561, 193), (730, 197), (716, 219), (560, 216),
                           (551, 210)], 40.5, 49, I)

    plate("Front collar", [(188, 129), (203, 107), (221, 116), (222, 219), (214, 265),
                           (198, 273), (189, 257), (184, 216)], -43, 43, I, 3)
    plate("Front sight ramp", [(193, 123), (203, 102), (214, 92), (241, 92),
                              (252, 100), (259, 108), (273, 112)], -24, 24, P, 2.2)
    hood = Part("Front sight hood")
    hood_loops = [
        [(radius * cos(tau * i / 16) / 1000, (263 - 76 + radius * sin(tau * i / 16)) / 1000)
         for i in range(16)]
        for radius in (21, 16)
    ]
    hood.hood(*hood_loops, (211 - 608) / 1000, (241 - 608) / 1000, M)
    object_from_part(hood)
    front_post = Part("Tapered front sight post")
    front_post.front([(-.006, .165), (.006, .165), (.004, .185), (-.004, .185)],
                    (220 - 608) / 1000, (233 - 608) / 1000, M)
    object_from_part(front_post)
    rear = Part("Rear sight with open notch")
    rear_section = [(-25, 103), (25, 103), (25, 83), (22, 78), (17, 77),
                    (14, 80), (14, 86), (-14, 86), (-14, 80), (-17, 77),
                    (-22, 78), (-25, 83)]
    rear.front([(width / 1000, (263 - z) / 1000) for width, z in rear_section],
               (720 - 608) / 1000, (749 - 608) / 1000, M)
    object_from_part(rear)
    plate("Top rail spine", [(472, 121), (482, 112), (502, 110), (711, 122), (714, 137),
                            (481, 126)], -20, 20, M, 1.7)
    for n in range(13):
        x = 493 + 16 * n
        z = 110 + (x - 493) * .055
        plate("Top rail segment", [(x, z + 5), (x + 1.5, z), (x + 7.5, z - 1),
                                   (x + 9, z + 5)], -24, 24, M, 0)
    for side in (-1, 1):
        left, right = sorted((side * 33, side * 51))
        plate("Handguard rail spine", [(222, 169), (409, 175), (426, 182), (425, 217),
                                       (416, 225), (223, 218)], left, right, M, 2)
        rib_left, rib_right = sorted((side * 49, side * 57))
        for n in range(8):
            x = 249 + 19 * n
            z = 175 + (x - 249) * .033
            plate("Handguard rail segment", [(x, z + 3), (x + 3, z), (x + 12, z),
                                             (x + 12, z + 36), (x + 9, z + 39),
                                             (x, z + 37)], rib_left, rib_right, M, 0)
        for x, z in ((235, 192), (411, 201)):
            cyl("Rail rivet", (x, side * 50, z), (x, side * 52.5, z), 5, W, 8, 0)
    block("Lower rail spine", (215, 411), (227, 240), -20, 20, D, 2)
    for n in range(11):
        x = 220 + 17 * n
        block("Lower rail segment", (x, x + 11), (236, 245), -24, 24, M, 0)
    plate("Left side handle detail", [(288, 132), (300, 120), (323, 121), (335, 126),
                                    (330, 143), (293, 151)], -57, -33, M, 2.3)

    well = plate("Flared magazine surround", [(477, 223), (561, 232), (576, 245), (566, 306),
                  (559, 319), (455, 305), (465, 248)], -38, 38, P, 4)
    subtract(well, [(503, 237), (550, 240), (557, 248), (548, 303), (489, 296),
                    (482, 289)], -43, -35.2, I)
    plate("Straight box magazine", [(467, 301), (552, 311), (559, 321), (505, 628),
                                    (493, 639), (411, 625), (408, 617)], -24, 24, C, 4)
    plate("Magazine witness strip", [(518, 324), (530, 325), (531, 334), (501, 504),
                                     (497, 509), (491, 507), (490, 500)], -25.5, -22, D, 0)
    for z in range(346, 497, 25):
        x = 524 - (z - 327) * .172
        block("Witness strip tick", (x - 3, x + 3), (z, z + 1.5), -26.2, -24, W, 0)
    plate("Magazine base shoe", [(412, 605), (425, 612), (505, 623), (505, 635),
                                 (498, 642), (414, 629), (405, 623)], -29, 29, D, 2.5)

    plate("Pistol grip", [(667, 288), (718, 282), (746, 284), (747, 301), (757, 320),
                          (796, 404), (799, 416), (751, 450), (722, 454), (715, 448),
                          (719, 431), (692, 357)], -27, 27, R, 5)
    for side in (-1, 1):
        left, right = sorted((side * 26, side * 28.4))
        plate("Textured grip cheek", [(698, 317), (713, 307), (738, 312), (751, 333),
                                     (784, 410), (784, 416), (746, 438), (731, 433),
                                     (714, 381)], left, right, G, 1.2)
    frame("Angular guard", [(561, 284), (602, 281), (650, 281), (681, 285), (695, 331),
                           (663, 351), (601, 350), (586, 344)],
          [(586, 294), (607, 290), (645, 290), (674, 296), (684, 326),
           (659, 341), (603, 340), (594, 333)], -16, 16, M, 1.8)
    plate("Solid trigger silhouette", [(643, 286), (660, 285), (665, 303), (662, 319),
                                     (653, 334), (643, 340), (640, 336), (648, 316),
                                     (650, 301)], -7, 7, D, 1.1)
    plate("Left selector marking", [(691, 242), (710, 240), (725, 255), (724, 268),
                                   (709, 277), (693, 270), (685, 259)], -35, -32, I, 0)
    plate("Left selector detail", [(693, 238), (706, 239), (716, 249), (729, 256),
                                  (732, 265), (722, 271), (699, 263), (690, 256),
                                  (688, 246)], -44, -34, M, 2)
    plate("Left release detail", [(572, 200), (585, 198), (591, 204), (589, 223),
                                 (585, 228), (583, 263), (575, 264), (574, 232),
                                 (568, 225), (567, 205)], -49, -36, M, 1.2)
    for z in (204, 208, 212, 216):
        block("Release grip ridge", (571, 586), (z, z + 1.4), -50, -48, W, 0)
    for x, z in ((235, 98), (479, 239), (610, 258), (665, 269), (793, 240)):
        cyl("Small molding pin", (x, -36, z), (x, -43, z), 3.6, I, 7, 0)

    plate("Stock hinge", [(801, 159), (837, 174), (855, 190), (854, 240),
                         (835, 257), (811, 248)], -34, 34, I, 3.5)
    stock = plate("One-piece skeletal stock", [(832, 171), (868, 183), (931, 188),
                  (1074, 191), (1106, 191), (1114, 206), (1115, 347), (1103, 360),
                  (1052, 359), (1001, 337), (841, 255), (832, 240)],
                  -28, 28, P, 4)
    subtract(stock, [(895, 212), (927, 214), (938, 224), (939, 251), (932, 267),
                     (921, 268), (900, 255), (891, 241), (890, 224)], -36, 36, I)
    subtract(stock, [(963, 216), (1061, 217), (1078, 223), (1080, 301), (1074, 315),
                     (1052, 328), (991, 303), (970, 289), (963, 265), (957, 232)],
             -36, 36, I)
    plate("Rubber shoulder pad", [(1097, 194), (1108, 192), (1117, 201), (1117, 347),
                                  (1107, 358), (1096, 356), (1093, 339), (1095, 217)],
          -31, 31, R, 2.3)
    for z in range(213, 342, 16):
        block("Shoulder pad tread", (1114, 1119), (z, z + 6), -24, 24, G, 0)
    for x, z in ((879, 203), (1067, 336)):
        cyl("Stock molding pin", (x, -30, z), (x, 30, z), 5, I, 8, 0)

    cyl("Muzzle shroud seat", (169, 0, 185), (202, 0, 185), 15, M, 10, 0)
    cyl("Muzzle collar", (145, 0, 185), (175, 0, 185), 20, M, 10)
    cyl("Short gunmetal muzzle", (104, 0, 185), (162, 0, 185), 21, M, 12, 2)
    cyl("Closed black muzzle face", (102.5, 0, 185), (105, 0, 185), 13, D, 10, 0)
    plate("Muzzle side relief", [(123, 170), (149, 170), (155, 175),
                                (151, 180), (123, 178), (118, 175)], -20.8, -17, D, 0)


def aim(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()


def studio():
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 18
    scene.cycles.use_denoising = True
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "AgX"
    scene.world = bpy.data.worlds.new("Neutral fill")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.5, .54, .59, 1)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = .32
    for name, pos, power, size, color in (
        ("Large key", (-.45, -.85, .95), 47, 1.05, (1, .94, .84)),
        ("Cool fill", (.45, .65, .7), 31, .75, (.75, .86, 1)),
        ("Front bounce", (.05, -.8, -.2), 12, .65, (.88, .94, 1)),
        ("Back rim", (-.65, .28, .32), 22, .50, (.97, .99, 1)),
    ):
        data = bpy.data.lights.new(name, "AREA")
        data.energy, data.size, data.color = power, size, color
        light = bpy.data.objects.new(name, data)
        bpy.context.collection.objects.link(light)
        light.location = pos
        aim(light, (0, 0, -.08))

    camera = bpy.data.objects.new("Review camera", bpy.data.cameras.new("Review camera"))
    bpy.context.collection.objects.link(camera)
    scene.camera = camera
    return scene, camera


VIEWS = {
    "left": ((0, -2, -.092), (0, 0, -.092), 1.15, (1440, 900)),
    "three-quarter": ((-.98, -1.85, .50), (0, 0, -.087), 1.10, (1440, 900)),
    "right": ((0, 2, -.092), (0, 0, -.092), 1.15, (1440, 900)),
    "rear": ((1.8, -.75, .42), (.01, 0, -.09), .82, (1024, 820)),
    "front": ((-1.8, .52, .34), (-.04, 0, -.10), .78, (1024, 820)),
    "top": ((0, -.16, 2), (0, 0, -.10), 1.15, (1440, 600)),
    "first-person": ((.265, -.165, .145), (-.73, -.047, .088), 0, (1440, 900)),
    "ads": ((.28, 0, .187), (-.38, 0, .187), 0, (1280, 960)),
}


def set_view(scene, camera, view):
    pos, target, scale, size = VIEWS[view]
    scene.render.resolution_x, scene.render.resolution_y = size
    camera.location = pos
    aim(camera, target)
    camera.data.type = "ORTHO" if scale else "PERSP"
    camera.data.ortho_scale = scale
    camera.data.lens = 55 if view == "ads" else 30
    camera.data.shift_y = -.15 if view == "ads" else 0


def bake_atlas(objects):
    scene = bpy.context.scene
    scene.cycles.samples = 4
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project()
    bpy.ops.uv.pack_islands(margin_method="FRACTION", margin=.008)
    bpy.ops.mesh.quads_convert_to_tris(quad_method="BEAUTY", ngon_method="BEAUTY")
    bpy.ops.object.mode_set(mode="OBJECT")

    used = {material for obj in objects for material in obj.data.materials}
    images = {}
    for channel, bake_type in (("Albedo", "EMIT"), ("ORM", "EMIT"), ("Normal", "NORMAL")):
        image = bpy.data.images.new("M45 " + channel, 512, 512, alpha=False)
        if channel != "Albedo":
            image.colorspace_settings.name = "Non-Color"
        targets = []
        for material in used:
            tree = material.node_tree
            bsdf = tree.nodes.get("Principled BSDF")
            output = tree.nodes.get("Material Output")
            target = tree.nodes.new("ShaderNodeTexImage")
            target.image = image
            tree.nodes.active = target
            targets.append((tree, target, bsdf, output))
            if channel == "Albedo":
                color = bsdf.inputs["Base Color"]
                if color.is_linked:
                    source = color.links[0].from_socket
                    tree.links.new(source, output.inputs["Surface"])
                else:
                    rgb = tree.nodes.new("ShaderNodeRGB")
                    rgb.outputs[0].default_value = color.default_value
                    tree.links.new(rgb.outputs[0], output.inputs["Surface"])
            elif channel == "ORM":
                rgb = tree.nodes.new("ShaderNodeRGB")
                rgb.outputs[0].default_value = (1, bsdf.inputs["Roughness"].default_value,
                                                bsdf.inputs["Metallic"].default_value, 1)
                tree.links.new(rgb.outputs[0], output.inputs["Surface"])
        bpy.ops.object.bake(type=bake_type, margin=3, use_clear=True, use_selected_to_active=False)
        for tree, target, bsdf, output in targets:
            tree.nodes.remove(target)
            tree.links.new(bsdf.outputs[0], output.inputs["Surface"])
        image.pack()
        images[channel] = image

    material = finish("Vektor M45 PBR", (1, 1, 1), .5)
    tree = material.node_tree
    bsdf = tree.nodes.get("Principled BSDF")
    textures = {}
    for name, image in images.items():
        node = tree.nodes.new("ShaderNodeTexImage")
        node.image = image
        textures[name] = node.outputs["Color"]
    tree.links.new(textures["Albedo"], bsdf.inputs["Base Color"])
    orm = tree.nodes.new("ShaderNodeSeparateColor")
    tree.links.new(textures["ORM"], orm.inputs["Color"])
    tree.links.new(orm.outputs["Green"], bsdf.inputs["Roughness"])
    tree.links.new(orm.outputs["Blue"], bsdf.inputs["Metallic"])
    normal = tree.nodes.new("ShaderNodeNormalMap")
    tree.links.new(textures["Normal"], normal.inputs["Color"])
    tree.links.new(normal.outputs["Normal"], bsdf.inputs["Normal"])
    for obj in objects:
        obj.data.materials.clear()
        obj.data.materials.append(material)


def export_game():
    # Keep the reference silhouette, scaled to the existing compact .45 game presentation.
    scale = .69 / (1119 - 102.5)
    grip = (734, 358, 0)
    slots = {"Body": [], "Mag": [], "Action": [], "Trigger": []}
    for obj in list(bpy.context.scene.objects):
        if obj.type != "MESH":
            continue
        if obj.name.startswith(("Straight box magazine", "Magazine ", "Witness strip")):
            slots["Mag"].append(obj)
        elif obj.name == "Left side handle detail":
            slots["Action"].append(obj)
        elif obj.name == "Solid trigger silhouette":
            slots["Trigger"].append(obj)
        else:
            slots["Body"].append(obj)

    objects = []
    for name, components in slots.items():
        assert components, name
        bpy.ops.object.select_all(action="DESELECT")
        for obj in components:
            obj.select_set(True)
        obj = components[0]
        bpy.context.view_layer.objects.active = obj
        if len(components) > 1:
            bpy.ops.object.join()
        obj.name = name
        objects.append(obj)

    bake_atlas(objects)

    def side(x, z, width=0):
        return [round((645 - x) * scale, 6), round((185 - z) * scale, 6), round(width * scale, 6)]

    def position(x, z, width):
        return Vector(((x - 608) / 1000, width / 1000, (263 - z) / 1000))

    game_basis = Matrix.Rotation(-tau / 4, 4, "Z") @ Matrix.Scale(scale * 1000, 4)
    root = position(*grip)
    pivots = {"Body": grip, "Mag": (514, 310, 0), "Action": (309, 134, -40),
              "Trigger": (653, 289, 0)}
    for obj in objects:
        pivot = position(*pivots[obj.name])
        obj.data.transform(game_basis @ Matrix.Translation(-pivot))
        obj.location = game_basis @ (pivot - root)
    GAME.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(GAME / "vektor_m45.glb"), use_selection=True,
                              export_tangents=True)
    meta = {
        "real": "Vektor M45, original Last Haul prop",
        "length": .69,
        "sight_kind": "iron",
        "forward": "-z",
        "matte": False,
        "origin": side(*grip),
        "parts": {name: [name] for name in slots},
        "markers": {
            "Muzzle": side(102.5, 185),
            "Sight": side(749, 76),
            "GripR": side(*grip),
            "GripL": side(326, 236),
        },
    }
    (GAME / "vektor_m45.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    global MATERIALS
    MATERIALS = (
        finish("Grey-green polymer", (.087, .106, .079), .55, grain=.12),
        finish("Recessed grey-green polymer", (.063, .080, .060), .62, grain=.09),
        finish("Charcoal recess", (.008, .010, .012), .72),
        finish("Dark phosphate gunmetal", (.030, .035, .038), .49, .72, .08),
        finish("Worn dark gunmetal", (.118, .123, .12), .45, .45),
        finish("Charcoal rubber", (.013, .015, .014), .69, grain=.11),
        finish("Textured charcoal grip", (.019, .021, .019), .72, grain=.35),
        finish("Charcoal magazine finish", (.012, .016, .019), .52, .55, .07),
    )
    build()
    triangle_count = 0
    for obj in list(bpy.context.scene.objects):
        mesh = obj.data
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        assert all(edge.is_manifold for edge in bm.edges), obj.name
        assert bm.calc_volume(signed=True) > 0, obj.name
        bm.to_mesh(mesh)
        bm.free()
        box_uv(mesh)
        for material_idx in reversed(range(len(mesh.materials))):
            if not any(face.material_index == material_idx for face in mesh.polygons):
                mesh.materials.pop(index=material_idx)
        mesh.calc_loop_triangles()
        triangle_count += len(mesh.loop_triangles)
    print("Vektor M45 triangle count:", triangle_count, flush=True)
    assert 2000 <= triangle_count <= 4000
    scene, camera = studio()
    requested = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    clay = requested == ["--clay"]
    if clay:
        bpy.context.view_layer.material_override = finish("Clay", (.31, .31, .31), .62)
    else:
        set_view(scene, camera, "three-quarter")
        for screen in bpy.data.screens:
            for area in screen.areas:
                if area.type == "VIEW_3D":
                    area.spaces.active.region_3d.view_perspective = "CAMERA"
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "vektor_m45.blend"))
    if requested == ["--game"]:
        export_game()
        return
    for view in ("left",) if clay else requested or VIEWS:
        set_view(scene, camera, view)
        scene.render.filepath = str(OUT / ("clay.png" if clay else f"{view}.png"))
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main()
