"""Prepare editable-host preview copies in the low-poly game coordinate frame."""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector

from build import ROOT, TOOLS
from designs import ak_transform, AK_SOURCE

VEKTOR_SOURCE = "tools/weapons/vektor_m45/vektor_m45.blend"


def vektor_transform():
    scale = .69 / (1119 - 102.5) * 1000
    pivot = Vector(((734-608)/1000, 0, (263-358)/1000))
    return Matrix.Rotation(-math.pi/2,4,"Z") @ Matrix.Scale(scale,4) @ Matrix.Translation(-pivot)


def open_objects(relative_path, transform):
    with bpy.data.libraries.load(str(ROOT / relative_path)) as (source, loaded):
        loaded.objects = list(source.objects)
    for obj in loaded.objects:
        if obj.type == "MESH":
            bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.update()
    for obj in bpy.context.scene.objects:
        obj.matrix_world = transform @ obj.matrix_world


def model_700():
    bpy.ops.import_scene.gltf(filepath=str(ROOT / "assets/weapons/rem700/rem700.glb"))
    # The cmodel source points along +X and has its local pivot at barrel height.
    transform = Matrix.Translation(Vector((0,.0573,.0725))) @ Matrix.Rotation(math.pi/2,4,"Z")
    bpy.context.view_layer.update()
    for obj in list(bpy.context.scene.objects):
        if obj.type != "MESH":
            continue
        world = obj.matrix_world.copy()
        obj.parent = None
        obj.matrix_world = transform @ world
    body = bpy.data.objects["Body"]
    furniture = body.copy()
    furniture.data = body.data.copy()
    furniture.name = "Original hunting furniture"
    bpy.context.collection.objects.link(furniture)
    palette = next(image for image in bpy.data.images if "palette" in image.name.lower())
    width, height = palette.size
    pixels = tuple(palette.pixels)
    upper = bmesh.new()
    upper.from_mesh(body.data)
    # The fused production mesh is split only in this static display copy.
    def stock_face(face, uv_layer):
        x, _width, z = face.calc_center_median()
        if -.065 < x < .078 and z < -.018:
            uv = face.loops[0][uv_layer].uv
            u = max(0, min(width - 1, int(uv.x * width)))
            v = max(0, min(height - 1, int(uv.y * height)))
            start = 4 * (v * width + u)
            r, g, b = pixels[start:start+3]
            if g <= max(r, b) * 1.14:
                return False
        return x < -.075 or (x < .385 and z < (-.017 if x < .145 else -.009))
    uv_layer = upper.loops.layers.uv.active
    bmesh.ops.delete(upper, geom=[face for face in upper.faces if stock_face(face, uv_layer)], context="FACES")
    upper.to_mesh(body.data)
    upper.free()
    old_stock = bmesh.new()
    old_stock.from_mesh(furniture.data)
    uv_layer = old_stock.loops.layers.uv.active
    bmesh.ops.delete(old_stock, geom=[face for face in old_stock.faces if not stock_face(face, uv_layer)],
                     context="FACES")
    old_stock.to_mesh(furniture.data)
    old_stock.free()


def build(batch):
    if batch == "A":
        open_objects(AK_SOURCE, ak_transform())
        slug = "ak47"
    elif batch == "F":
        open_objects(VEKTOR_SOURCE, vektor_transform())
        for material in bpy.data.materials:
            if material.node_tree is None:
                continue
            shader = material.node_tree.nodes.get("Principled BSDF")
            if shader is None:
                continue
            color = shader.inputs["Base Color"]
            if color.is_linked:
                material.node_tree.links.remove(color.links[0])
                color.default_value = material.diffuse_color
        slug = "vektor_m45"
    elif batch == "I":
        model_700()
        slug = "rem700"
    else:
        raise ValueError(batch)
    destination = TOOLS / "hosts"
    destination.mkdir(exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(destination / (slug + ".glb")),
                              export_format="GLB", export_animations=False)
