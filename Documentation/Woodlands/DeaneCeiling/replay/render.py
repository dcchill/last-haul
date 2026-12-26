import bpy as b, json, re, math, ast, os, sys

neutral = "--neutral" in sys.argv
from mathutils import Matrix, Vector

b.ops.wm.read_factory_settings(use_empty=True)
b.ops.import_scene.gltf(filepath=os.path.abspath("market.glb"))
s = b.context.scene
s.render.engine = "CYCLES"
s.cycles.samples = 32
s.cycles.use_denoising = True
s.cycles.max_bounces = 5
s.render.resolution_x = 960
s.render.resolution_y = 540
s.render.resolution_percentage = 100
s.view_settings.view_transform = "AgX"
s.view_settings.exposure = math.log2(1.27)
s.world = b.data.worlds.new("day")
s.world.use_nodes = True
s.world.node_tree.nodes["Background"].inputs[0].default_value = (0.65, 0.78, 1, 1)
s.world.node_tree.nodes["Background"].inputs[1].default_value = 3.03
x = Matrix(((-0.008055, 0, -0.999968), (-0.999968, 0, 0.008055), (0, 1, 0)))
b.ops.object.light_add(type="SUN")
sun = b.context.object
sun.data.energy = 3.03
sun.rotation_euler = (
    (x @ Vector((0.466082, 0.609293, 0.641506))).to_track_quat("Z", "Y").to_euler()
)
b.ops.object.camera_add()
cam = s.camera = b.context.object
f = json.load(open("trial/manifest.json"))["frames"]["market_in_clear"]
cam.location = x @ (
    Vector(ast.literal_eval(f["eye"])) - Vector((-2344.681, 226.52, 115.7528))
)
cam.rotation_euler = (
    x
    @ Matrix(
        [ast.literal_eval(k) for k in re.findall(r"\([^)]*\)", f["basis"])]
    ).transposed()
).to_euler()
cam.data.sensor_fit = "VERTICAL"
cam.data.lens = cam.data.sensor_height / (2 * math.tan(math.radians(f["fov"] / 2)))
slots = json.load(open("slots.json"))
for m in b.data.materials:
    if m.name not in slots:
        continue
    v = slots[m.name]
    n = m.node_tree.nodes
    link = m.node_tree.links.new
    p = n.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (0.18, 0.18, 0.18, 1)
    p.inputs["Roughness"].default_value = 0.7
    if any(
        word in v.get("shader", "") for word in ("glazing", "city_ground", "residue")
    ):
        link(
            n.new("ShaderNodeBsdfTransparent").outputs[0],
            n.get("Material Output").inputs[0],
        )
        continue
    a = next(
        (
            v[k]
            for k in ["base", "base_tex", "tile"]
            if v.get(k, "").startswith("res://")
        ),
        None,
    )
    if neutral or not a:
        continue
    uv = n.new("ShaderNodeTexCoord").outputs["UV"]
    scale = 1 / float(v.get("span", 1))
    if "tile" in v:
        uv = n.new("ShaderNodeTexCoord").outputs["Object"]
        scale = 1 / 3.6576
    mult = n.new("ShaderNodeVectorMath")
    mult.operation = "MULTIPLY"
    mult.inputs[1].default_value = (scale, -scale if "tile" in v else scale, scale)
    link(uv, mult.inputs[0])

    def tex(path, data=False):
        t = n.new("ShaderNodeTexImage")
        t.image = b.data.images.load(
            path.replace("res://", "../../"), check_existing=True
        )
        if data:
            t.image.colorspace_settings.name = "Non-Color"
        link(mult.outputs[0], t.inputs[0])
        return t.outputs[0]

    color = tex(a)
    tone = ast.literal_eval(
        v.get("tone", v.get("enamel", v.get("base_color", "(1,1,1)")))
    )
    mod = n.new("ShaderNodeVectorMath")
    mod.operation = "MULTIPLY"
    mod.inputs[1].default_value = tuple(i**2.2 for i in tone[:3])
    link(color, mod.inputs[0])
    link(mod.outputs[0], p.inputs["Base Color"])
    arm = v.get("arm", v.get("orm", v.get("base_arm")))
    if arm:
        split = n.new("ShaderNodeSeparateColor")
        link(tex(arm, True), split.inputs[0])
        link(split.outputs[1], p.inputs["Roughness"])
    normal = v.get("relief", v.get("base_normal"))
    if normal:
        bump = n.new("ShaderNodeNormalMap")
        link(tex(normal, True), bump.inputs["Color"])
        bump.inputs["Strength"].default_value = float(v.get("depth", 0.65))
        link(bump.outputs[0], p.inputs["Normal"])
s.render.filepath = os.path.abspath("o1.png" if neutral else "offline.png")
b.ops.render.render(write_still=True)
