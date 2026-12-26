import bpy as b, json, re, math, ast, os, sys

control = "--control" in sys.argv
neutral = False
from mathutils import Matrix, Vector

b.ops.wm.read_factory_settings(use_empty=True)
b.ops.import_scene.gltf(filepath=os.path.abspath("market.glb"))
s = b.context.scene
placements = json.load(open("placements.json"))
axis = Matrix(((1,0,0),(0,0,-1),(0,1,0))).to_4x4()
for label, rows in placements.items():
    src = b.data.objects[label]
    for i,row in enumerate(rows):
        obj = src if not i else src.copy()
        if i: s.collection.objects.link(obj)
        vectors = [ast.literal_eval(r) for r in row]
        t = Matrix(vectors[:3]).transposed().to_4x4()
        t.translation = Vector(vectors[3])
        obj.matrix_world = axis @ t @ axis.transposed()
s.render.engine = "CYCLES"
s.cycles.samples = 24
s.cycles.use_denoising = True
s.cycles.max_bounces = 5
s.render.resolution_x = 1920
s.render.resolution_y = 1080
s.render.resolution_percentage = 100
s.view_settings.view_transform = "AgX"
s.view_settings.exposure = math.log2(1.27)
s.world = b.data.worlds.new("day")
s.world.use_nodes = True
s.world.node_tree.nodes["Background"].inputs[0].default_value = (0.65, 0.78, 1, 1)
s.world.node_tree.nodes["Background"].inputs[1].default_value = 3.03 if control else 0.782
x = Matrix(((-0.008055, 0, -0.999968), (-0.999968, 0, 0.008055), (0, 1, 0)))
b.ops.object.light_add(type="SUN")
sun = b.context.object
sun.data.energy = 3.03
sun.rotation_euler = (
    (x @ Vector((0.466082, 0.609293, 0.641506))).to_track_quat("Z", "Y").to_euler()
)
b.ops.object.camera_add()
cam = s.camera = b.context.object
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
    if "glazing" in v.get("shader","") and not control:
        # Single thin pane with Fresnel reflection and straight-through rays
        mix = n.new("ShaderNodeMixShader")
        fresnel = n.new("ShaderNodeFresnel")
        fresnel.inputs["IOR"].default_value = 1.5
        link(fresnel.outputs[0], mix.inputs[0])
        link(n.new("ShaderNodeBsdfTransparent").outputs[0], mix.inputs[1])
        gloss = n.new("ShaderNodeBsdfAnisotropic")
        gloss.inputs["Roughness"].default_value = .16
        link(gloss.outputs[0],mix.inputs[2])
        link(mix.outputs[0],n.get("Material Output").inputs[0])
        continue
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
            for k in ["base", "base_tex", "tile", "diffuse", "albedo_tex", "pigment"]
            if v.get(k, "").startswith("res://") and os.path.isfile("../../"+v[k][6:])
        ),
        None,
    )
    if not neutral and "tone" in v:
        p.inputs["Base Color"].default_value = tuple(i**2.2 for i in ast.literal_eval(v["tone"])[:3]) + (1,)
    if neutral or not a:
        continue
    uv = n.new("ShaderNodeTexCoord").outputs["UV"]
    scale = 1 / float(v.get("span", 1))
    if "base_scale" in v:
        scale = ast.literal_eval(v["base_scale"])[0]
    if "repeats" in v:
        scale = float(v["repeats"])
    if "diffuse" in v:
        uv = n.new("ShaderNodeNewGeometry").outputs["Position"]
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
    if "pigment" in v:
        link(color.node.outputs["Alpha"],p.inputs["Alpha"])
    p.inputs["Metallic"].default_value = float(v.get("metal",v.get("metallic_v",0)))
    tone = ast.literal_eval(
        v.get("tone", v.get("enamel", v.get("base_color", "(1,1,1)")))
    )
    mod = n.new("ShaderNodeVectorMath")
    mod.operation = "MULTIPLY"
    mod.inputs[1].default_value = tuple(i**2.2 for i in tone[:3])
    link(color, mod.inputs[0])
    link(mod.outputs[0], p.inputs["Base Color"])
    arm = v.get("arm", v.get("orm", v.get("base_arm",v.get("orm_tex"))))
    if arm and os.path.isfile(arm.replace("res://","../../")):
        split = n.new("ShaderNodeSeparateColor")
        link(tex(arm, True), split.inputs[0])
        link(split.outputs[1], p.inputs["Roughness"])
    normal = v.get("relief", v.get("base_normal",v.get("nor_gl",v.get("normal_tex"))))
    if normal and os.path.isfile(normal.replace("res://","../../")):
        bump = n.new("ShaderNodeNormalMap")
        link(tex(normal, True), bump.inputs["Color"])
        bump.inputs["Strength"].default_value = float(v.get("depth", 0.65))
        link(bump.outputs[0], p.inputs["Normal"])
for key in ("street","market_in"):
    f = json.load(open("trial/manifest.json"))["frames"][key+"_clear"]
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
    s.render.filepath = os.path.abspath(key+("" if control else "_pane")+".png")
    b.ops.render.render(write_still=True)
    s.render.image_settings.file_format = "OPEN_EXR"
    b.data.images["Render Result"].save_render(s.render.filepath.replace(".png",".exr"),scene=s)
    s.render.image_settings.file_format = "PNG"
