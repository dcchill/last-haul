"""Run in Blender background on the supplied .blend, from the project root."""
import json
import sys
from pathlib import Path
import bpy
from mathutils import Matrix, Vector

print(bpy.app.version)
folder = Path(bpy.data.filepath).parents[1] / "textures"
out = Path.cwd() / "assets/events"
out.mkdir(exist_ok=True)
pieces = [o for o in bpy.context.scene.objects if o.type == "MESH"]
assert len(pieces) == 19 and bpy.data.objects["LOD0"] in pieces
bpy.ops.object.select_all(action='DESELECT')
points = [o.matrix_world @ v.co for o in pieces for v in o.data.vertices]
lo, hi = [Vector(f(c) for c in zip(*points)) for f in (min, max)]
scale = 15.0 / (hi.y - lo.y)
origin = (hi + lo) / 2
origin.z = bpy.data.objects["EngineL01"].matrix_world.translation.z
# Preserve the authored panel lines and leading-edge wear. The original image
# references are absolute to the artist's desktop and the seat map is absent.
def finish(name, color, rough, metal, texture=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    tree = m.node_tree
    p = tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*color,1)
    p.inputs["Roughness"].default_value = rough
    p.inputs["Metallic"].default_value = metal
    if texture:
        tex = tree.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(folder / texture))
        tree.links.new(tex.outputs[0],p.inputs["Base Color"])
    return m

skin = finish("Weathered airframe", (.3,.32,.33), .57,.28,"F-16C_FightingFalcon_P01.png")
n = skin.node_tree
normal = n.nodes.new("ShaderNodeTexImage")
normal.image = bpy.data.images.load(str(folder / "F-16C_FightingFalcon_N.png"))
normal.image.colorspace_settings.name = "Non-Color"
bump = n.nodes.new("ShaderNodeNormalMap")
bump.inputs["Strength"].default_value = .44
n.links.new(normal.outputs[0],bump.inputs["Color"])
n.links.new(bump.outputs[0],n.nodes.get("Principled BSDF").inputs["Normal"])
paint = finish("Redline fin", (.32,.017,.009),.52,.15)
glass = finish("Smoked glass",(.046,.082,.096),.15,.42)
seat = finish("Charcoal",(.04,.043,.042),.87,0)
pilot = finish("Flight suit",(.2,.2,.2),.81,0,"Pilot_usa.png")
for o in pieces:
    transform = Matrix.Scale(scale,4) @ Matrix.Translation(-origin) @ o.matrix_world
    o.parent = None
    o.matrix_world = Matrix.Identity(4)
    o.data.transform(transform)
    o.data.materials.clear()
    o.data.materials.append({"Pilot":pilot,"Eject_Seat":seat}.get(o.name,
                            glass if o.name.startswith("Glass") else skin))
    if o.name in ("RudderL01","LOD0"):
        o.data.materials.append(paint)
        for f in o.data.polygons:
            if f.center.z > 2.5 or o.name == "RudderL01":
                f.material_index = 1
    o.hide_set(False)
    o.select_set(True)
bpy.context.view_layer.objects.active = bpy.data.objects["LOD0"]
bpy.ops.object.join()
obj = bpy.context.object
obj.name = "RedlineFlight"
# The source duplicates a few reverse triangles. The skin is two-sided.
import bmesh
bm = bmesh.new()
bm.from_mesh(obj.data)
seen = set()
for face in list(bm.faces):
    key = frozenset(tuple(round(c, 4) for c in v.co) for v in face.verts)
    if key in seen:
        bm.faces.remove(face)
    seen.add(key)
bm.to_mesh(obj.data)
bm.free()
obj.data.validate()
obj.data.update()
if "--review" in sys.argv:
    import bx_audit, bx_review
    print(str(bx_audit.deliverable([obj]))[:1700])
    print(bx_review.review([obj],str(Path.cwd()/".tmp/falcon"),res=320))
bpy.ops.export_scene.gltf(filepath=str(out/"redline.glb"),use_selection=True,
                          export_animations=False,export_tangents=True,export_yup=True)
print(json.dumps({"metres":list(obj.dimensions),"triangles":len(obj.data.loop_triangles)}))
