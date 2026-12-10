"""Editable attachment sources and exterior-only GLB exports.

Run at the project root with Blender:
    blender -b -P tools/weapons/attachments/build.py -- A clay
    blender -b -P tools/weapons/attachments/build.py -- A export

Blender preview and authoring axes: X right, Y forward, Z up.
glTF/Godot axes: X right, Y up, -Z forward. Placement is showroom metadata.
"""
import json
import math
from pathlib import Path
from random import Random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
sys.dont_write_bytecode = True
TOOLS = ROOT / "tools/weapons/attachments"
LIBRARY = ROOT / "assets/weapons/attachments"
MANIFEST = LIBRARY / "manifest.json"

PALETTE = {
    "Polymer": ((.040, .044, .043), .05, .70),
    "Anodized": ((.048, .057, .064), .69, .48),
    "Steel": ((.17, .181, .182), .75, .43),
    "Rubber": ((.019, .021, .021), .0, .86),
    "Olive": ((.113, .126, .068), .23, .58),
    "Tan": ((.28, .204, .113), .17, .62),
    "Worn": ((.097, .084, .065), .46, .58),
    "Composite": ((.069, .082, .085), .19, .62),
    "Optical coating": ((.034, .135, .12), .53, .19),
    "Eidolon indicator": ((.041, .28, .28), .23, .40),
    "Weathered hardwood": ((.22, .094, .041), .0, .62),
}
BUDGET = {
    "mount": 250, "guard": 600, "stock": 500, "grip": 250,
    "foregrip": 250, "muzzle": 250, "compact_optic": 500,
    "scope": 800, "experimental_optic": 1000, "electronics": 500,
    "chassis": 900, "rail_cover": 150,
}
FINISH_VARIANTS = {
    "black": "Polymer",
    "tan": "Tan",
    "olive": "Olive",
    "worn": "Worn",
}


def material(key):
    name = "Attachment | " + key
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    color, metallic, roughness = PALETTE[key]
    result = bpy.data.materials.new(name)
    result.diffuse_color = (*color, 1)
    shader = result.node_tree.nodes.get("Principled BSDF")
    for socket, value in (
        ("Base Color", (*color, 1)), ("Metallic", metallic), ("Roughness", roughness)
    ):
        shader.inputs[socket].default_value = value
    if key not in {"Optical coating", "Eidolon indicator"}:
        rng = Random(key)
        wood = key == "Weathered hardwood"
        size = 256 if wood else 128
        texture = bpy.data.images.new(f"{key} {size}", size, size, alpha=False)
        texture.colorspace_settings.name = "sRGB"
        pixels = []
        for y in range(size):
            for x in range(size):
                u, v = x * math.tau / size, y * math.tau / size
                finish = 1 + .05 * math.sin(3*u + math.cos(2*v)) * math.cos(v)
                finish += .028 * math.sin(8*u - 5*v) + rng.uniform(-.015, .015)
                if wood:
                    grain = 19*v + .9*math.sin(u) + .4*math.sin(3*u + 7*v)
                    finish += .12*math.cos(grain) + .07*math.cos(grain*2)
                rgb = [1.055 * (channel * finish) ** (1/2.4) - .055 for channel in color]
                pixels.extend((*rgb, 1.0))
        texture.pixels.foreach_set(pixels)
        texture.pack()
        node = result.node_tree.nodes.new("ShaderNodeTexImage")
        node.image = texture
        node.interpolation = "Closest"
        result.node_tree.links.new(node.outputs["Color"], shader.inputs["Base Color"])
    return result


def export_materials():
    destination = LIBRARY / "shared_materials"
    destination.mkdir(exist_ok=True)
    for key in PALETTE:
        mat = material(key)
        mat.use_fake_user = True
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(TOOLS / "source/shared_materials.blend"))
    for slug, key in FINISH_VARIANTS.items():
        mat = material(key)
        image = mat.node_tree.nodes.get("Image Texture").image
        image.filepath_raw = str(destination / (slug + ".png"))
        image.file_format = "PNG"
        image.save()
        _, metallic, roughness = PALETTE[key]
        resource_path = "res://" + (destination / (slug + ".png")).relative_to(ROOT).as_posix()
        (destination / (slug + ".tres")).write_text(
            '[gd_resource type="StandardMaterial3D" load_steps=2 format=3]\n\n'
            f'[ext_resource type="Texture2D" path="{resource_path}" id="1"]\n\n'
            '[resource]\n'
            f'resource_name = "Attachment {slug.capitalize()} finish"\n'
            'albedo_texture = ExtResource("1")\n'
            f'metallic = {metallic}\nroughness = {roughness}\n'
            'texture_filter = 2\n',
            encoding="utf-8",
        )


def mesh(name, vertices, faces, finish):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices, [], faces)
    assert not data.validate(), name
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    assert all(edge.is_manifold for edge in bm.edges), name
    assert all(face.calc_area() > 1e-10 for face in bm.faces), name
    bm.to_mesh(data)
    bm.free()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(material(finish))
    return obj


def loft(name, sections, finish):
    # Each section defines forward location, lateral center and half-width,
    # bottom/top silhouettes and corner cut. Faces continue along the length.
    vertices = []
    for y, x, width, low, high, cut in sections:
        cut = min(cut, width * .48, (high - low) * .24)
        vertices.extend((x + u, y, v) for u, v in (
            (-width + cut, low), (width - cut, low), (width, low + cut),
            (width, high - cut), (width - cut, high), (-width + cut, high),
            (-width, high - cut), (-width, low + cut),
        ))
    end = len(vertices) - 8
    faces = [tuple(range(8)), tuple(range(end + 7, end - 1, -1))]
    faces.extend((i+j, i+(j+1)%8, i+8+(j+1)%8, i+8+j)
                 for i in range(0, end, 8) for j in range(8))
    return mesh(name, vertices, faces, finish)


def block(name, center, size, finish):
    x, y, z = center
    w, d, h = (s / 2 for s in size)
    return mesh(name, [(x+u*w,y+v*d,z+t*h) for t in (-1,1)
                       for u,v in ((-1,-1),(1,-1),(1,1),(-1,1))],
                [(0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],
                finish)


def panel(name, outline, width, finish, x=0):
    sides = len(outline)
    vertices = [(side, y, z) for side in (x-width/2, x+width/2) for y, z in outline]
    faces = [tuple(range(sides)), tuple(range(sides*2-1, sides-1, -1))]
    faces.extend((i, (i+1)%sides, (i+1)%sides+sides, i+sides) for i in range(sides))
    return mesh(name, vertices, faces, finish)


def tube(name, rings, sides, finish, x=0):
    vertices = [(x+rx*math.cos(i*math.tau/sides), y, z+rz*math.sin(i*math.tau/sides))
                for y,z,rx,rz in rings for i in range(sides)]
    end = len(vertices)-sides
    faces = [tuple(range(sides)), tuple(range(end+sides-1,end-1,-1))]
    faces.extend((i+j, i+(j+1)%sides, i+sides+(j+1)%sides, i+sides+j)
                 for i in range(0,end,sides) for j in range(sides))
    return mesh(name,vertices,faces,finish)


def rail(start, end, z, count, width, x=0, underside=False):
    direction = -1 if underside else 1
    block("Rail spine", (x,(end+start)/2,z-direction*.0015), (width*.74,end-start,.005), "Anodized")
    pitch = (end-start)/count
    for index in range(count):
        block("Rail crown", (x,start+(index+.5)*pitch,z+direction*.0025),
              (width,pitch*.65,.005), "Anodized")


def source_objects(path, names):
    with bpy.data.libraries.load(str(ROOT / path)) as (source, loaded):
        assert set(names) <= set(source.objects), names
        loaded.objects = list(names)
    return loaded.objects


def glb_objects(path, names):
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(ROOT / path))
    imported = set(bpy.context.scene.objects) - before
    selected = {obj for obj in imported if obj.name in names}
    assert len(selected) == len(names), (path, names)
    bpy.context.view_layer.update()
    for obj in selected:
        transform = obj.matrix_world.copy()
        obj.parent = None
        obj.matrix_world = transform
    for obj in imported - selected:
        bpy.data.objects.remove(obj, do_unlink=True)


def projection(obj):
    # Face-oriented UVs keep the dominant longitudinal axis consistent.
    if obj.data.uv_layers:
        return
    uv = obj.data.uv_layers.new(name="Surface")
    for poly in obj.data.polygons:
        axis = max(range(3), key=lambda i: abs(poly.normal[i]))
        u, v = ((1, 2), (0, 2), (1, 0))[axis]
        for index in poly.loop_indices:
            co = obj.data.vertices[obj.data.loops[index].vertex_index].co
            uv.data[index].uv = (co[u]*6 + .5, co[v]*6 + .5)


def stats(objects):
    triangles = 0
    textures = {}
    materials = set()
    for obj in objects:
        data = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
        data.calc_loop_triangles()
        triangles += len(data.loop_triangles)
        for mat in data.materials:
            materials.add(mat.name)
            if mat.node_tree:
                for node in mat.node_tree.nodes:
                    if node.type == "TEX_IMAGE" and node.image:
                        textures[node.image.name] = list(node.image.size)
    return triangles, sorted(materials), textures


def camera(name, direction, target, size):
    data = bpy.data.cameras.new(name)
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = Vector(target) + Vector(direction)
    obj.rotation_euler = (-Vector(direction)).to_track_quat("-Z", "Y").to_euler()
    data.type = "ORTHO"
    data.ortho_scale = size
    return obj


def bounds(objects):
    points = [obj.matrix_world @ Vector(corner) for obj in objects for corner in obj.bound_box]
    lo = Vector(tuple(map(min, zip(*points))))
    hi = Vector(tuple(map(max, zip(*points))))
    return (lo+hi)/2, max(hi-lo)


def organize_source():
    collections = list(bpy.context.scene.collection.children)
    if not collections:
        return
    first = collections[0]
    layer = bpy.context.view_layer.layer_collection
    for collection in collections:
        collection.hide_viewport = False
        layer.children[collection.name].hide_viewport = collection != first
    bpy.context.view_layer.update()
    center, span = bounds(list(first.objects))
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                space = area.spaces.active
                space.clip_start = .001
                space.region_3d.view_location = center
                space.region_3d.view_distance = span * 2.1
                space.region_3d.view_rotation = Vector((-2,-3,-2)).to_track_quat("-Z","Y")


def preview(collections, path, clay):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.resolution_x = 360
    scene.render.resolution_y = 360
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.film_transparent = False
    scene.world = bpy.data.worlds.new("Inspection background")
    scene.world.color = (.17,.17,.17)
    shade = scene.display.shading
    shade.light = "STUDIO"
    shade.studiolight_rotate_z = .55
    shade.show_shadows = True
    shade.show_cavity = True
    shade.cavity_type = "BOTH"
    shade.show_specular_highlight = True
    shade.background_type = "WORLD"
    shade.color_type = "SINGLE" if clay else "TEXTURE"
    shade.single_color = (.49,.49,.49)
    view = camera("Inspection camera", (2,-3,2), (0,0,0), 1)
    scene.camera = view
    angles = {"hero": (2, 3, 2), "left": (-3,0,0), "right": (3,0,0),
              "front": (0,3,0), "rear": (0,-3,0), "top": (0,.001,3)}
    for collection in collections:
        collection.hide_render = True
    for collection in collections:
        collection.hide_render = False
        bpy.context.view_layer.update()
        center, span = bounds(list(collection.objects))
        folder = path / collection.name
        folder.mkdir(parents=True, exist_ok=True)
        for name, direction in angles.items():
            if clay and name not in ("hero", "right"):
                continue
            view.location = center + Vector(direction).normalized()
            view.rotation_euler = (-Vector(direction)).to_track_quat("-Z", "Y").to_euler()
            view.data.ortho_scale = span * 1.32
            scene.render.filepath = str(folder / (name + ".png"))
            bpy.ops.render.render(write_still=True)
        collection.hide_render = True


def main():
    batch, mode = sys.argv[sys.argv.index("--")+1:]
    assert mode in ("clay", "export", "render", "host", "materials", "organize")
    sys.path.insert(0, str(TOOLS))
    import designs
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if mode == "materials":
        export_materials()
        return
    if mode == "organize":
        assert batch == "all"
        manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
        sources = {}
        for row in manifest:
            assert row["source"], row["id"]
            row["source_collection"] = row["id"].split("/")[1]
            sources.setdefault(row["source"], set()).add(row["source_collection"])
        for source, expected in sources.items():
            path = ROOT / source
            bpy.ops.wm.open_mainfile(filepath=str(path))
            actual = {item.name for item in bpy.context.scene.collection.children if item.objects}
            assert expected == actual, (source, expected, actual)
            organize_source()
            bpy.context.preferences.filepaths.save_version = 0
            bpy.ops.wm.save_as_mainfile(filepath=str(path))
        MANIFEST.write_text(json.dumps(manifest, ensure_ascii=False, indent=2)+"\n", encoding="utf-8")
        print(f"Verified {len(manifest)} editable collections across {len(sources)} source files.")
        return
    if mode == "host":
        import hosts
        hosts.build(batch)
        return
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    rows = [row for row in manifest if row["batch"] == batch]
    assert rows, batch
    collections = []
    for row in rows:
        folder, slug = row["id"].split("/")
        scene = bpy.context.scene
        before = set(scene.objects)
        category, pivot, reuse = designs.build(row["id"])
        objects = sorted(set(scene.objects)-before, key=lambda obj: obj.name)
        assert objects, row["id"]
        collection = bpy.data.collections.new(slug)
        scene.collection.children.link(collection)
        collections.append(collection)
        for obj in objects:
            original_links = list(obj.users_collection)
            collection.objects.link(obj)
            for original in original_links:
                original.objects.unlink(obj)
            obj.location -= Vector(pivot)
            projection(obj)
        bpy.context.view_layer.update()
        tris, mats, textures = stats(objects)
        assert 0 < tris <= BUDGET[category], (slug, tris, BUDGET[category])
        print(f"{row['id']} | {tris} triangles", flush=True)
        if mode != "export":
            continue
        model = LIBRARY / folder / (slug + ".glb")
        model.parent.mkdir(parents=True, exist_ok=True)
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objects:
            obj.select_set(True)
        bpy.ops.export_scene.gltf(filepath=str(model), export_format="GLB",
            use_selection=True, export_animations=False, export_extras=False)
        row.update(category=category, model=model.relative_to(ROOT).as_posix(), triangles=tris,
                   materials=mats, textures=textures, godot_visual_origin=[pivot[0],pivot[2],-pivot[1]],
                   production="reused" if reuse else "exported",
                   validation={"mesh": "passed"}, issues=[])
        if reuse:
            row["reuse"] = reuse

    if mode == "export":
        source = TOOLS / "source" / (rows[0]["id"].split("/")[0] + ".blend")
        source.parent.mkdir(parents=True, exist_ok=True)
        for row in rows:
            row["source"] = source.relative_to(ROOT).as_posix()
            row["source_collection"] = row["id"].split("/")[1]
        organize_source()
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=str(source))
        MANIFEST.write_text(json.dumps(manifest, ensure_ascii=False, indent=2)+"\n",encoding="utf-8")
    else:
        folder = "attachment_clay" if mode == "clay" else "attachment_render"
        preview(collections, ROOT / ".tmp" / folder / batch, mode == "clay")


if __name__ == "__main__":
    sys.modules["build"] = sys.modules[__name__]
    main()

