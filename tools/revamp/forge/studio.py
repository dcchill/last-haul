"""Cycles review renders: fixed lighting, exposure and framing for every asset."""
import math, os
import bpy
import numpy as np
from mathutils import Vector
from . import geo

SKIES = os.path.join(bpy.utils.resource_path("LOCAL"), "datafiles", "studiolights", "world")


def world(name="courtyard.exr", strength=0.9, turn=40):
    sc = bpy.context.scene
    w = bpy.data.worlds.new("studio")
    sc.world = w
    w.use_nodes = True
    nt = w.node_tree
    env = nt.nodes.new("ShaderNodeTexEnvironment")
    env.image = bpy.data.images.load(os.path.join(SKIES, name), check_existing=True)
    co = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Rotation"].default_value = (0, 0, math.radians(turn))
    nt.links.new(co.outputs["Generated"], mp.inputs[0])
    nt.links.new(mp.outputs[0], env.inputs[0])
    bg = nt.nodes["Background"]
    nt.links.new(env.outputs[0], bg.inputs[0])
    bg.inputs[1].default_value = strength
    # The camera sees plain grey; the panorama only lights and reflects.
    lp = nt.nodes.new("ShaderNodeLightPath")
    flat = nt.nodes.new("ShaderNodeBackground")
    flat.inputs[0].default_value = (0.16, 0.17, 0.18, 1)
    mx = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(lp.outputs["Is Camera Ray"], mx.inputs[0])
    nt.links.new(bg.outputs[0], mx.inputs[1])
    nt.links.new(flat.outputs[0], mx.inputs[2])
    nt.links.new(mx.outputs[0], nt.nodes["World Output"].inputs[0])


def bounds(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    return lo, hi


def setup(objs, floor=True, res=(1200, 900), samples=96):
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.cycles.denoiser = "OPTIX"
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.look = "AgX - Medium High Contrast"
    sc.view_settings.exposure = 0.35
    sc.render.image_settings.file_format = "PNG"
    world()
    lo, hi = bounds(objs)
    size = max((hi - lo).length, 0.02)
    key = bpy.data.lights.new("key", "SUN")
    key.energy, key.angle = 3.2, math.radians(3)
    key.color = (1.0, 0.93, 0.84)
    k = geo.link(bpy.data.objects.new("key", key))
    k.rotation_euler = (math.radians(48), 0, math.radians(-38))
    if floor:
        bpy.ops.mesh.primitive_plane_add(size=size * 30, location=(0, 0, lo.z - 0.0005))
        f = bpy.context.active_object
        m = bpy.data.materials.new("floor")
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (0.15, 0.15, 0.145, 1)
        b.inputs["Roughness"].default_value = 0.85
        f.data.materials.append(m)
    cam = geo.link(bpy.data.objects.new("cam", bpy.data.cameras.new("cam")))
    sc.camera = cam
    return cam, lo, hi


def shoot(cam, lo, hi, path, az=-35, el=18, fov=32, fill=1.0, at=None, dist=None):
    """Frame the box from azimuth/elevation; az 0 looks at the front (-y) face."""
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    c = Vector(at) if at else (lo + hi) / 2
    cam.data.angle = math.radians(fov)
    sc = bpy.context.scene
    aspect = sc.render.resolution_y / sc.render.resolution_x
    if dist is None:
        right = Vector((math.cos(a), math.sin(a), 0))
        up = right.cross(-d)
        need = 0.0
        t = math.tan(math.radians(fov) / 2)
        for i in range(8):
            p = Vector([(lo, hi)[(i >> k) & 1][k] for k in range(3)]) - c
            need = max(need, abs(p.dot(right)) / t + p.dot(d), abs(p.dot(up)) / (t * aspect) + p.dot(d))
        dist = need * 1.08 / fill
    cam.location = c + d * dist
    cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.clip_start = dist * 0.01
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def clay(objs):
    m = bpy.data.materials.new("clay")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.16, 0.155, 0.15, 1)
    b.inputs["Roughness"].default_value = 0.55
    bpy.context.view_layer.material_override = m
    return m


def textured(glb, maps):
    """Load an exported GLB and bind its baked maps, so the review shows the shipped asset."""
    bpy.ops.import_scene.gltf(filepath=glb)
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    name = os.path.splitext(os.path.basename(glb))[0]
    for m in {s.material for o in objs for s in o.material_slots}:
        if m is None or m.name.split(".")[0] != name:
            if m:
                m.surface_render_method = "BLENDED"
            continue
        nt = m.node_tree
        b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        def tex(key, space):
            t = nt.nodes.new("ShaderNodeTexImage")
            t.image = bpy.data.images.load(maps[key])
            t.image.colorspace_settings.name = space
            return t
        al, orm, nm = tex("albedo", "sRGB"), tex("orm", "Non-Color"), tex("normal", "Non-Color")
        sep = nt.nodes.new("ShaderNodeSeparateColor")
        nt.links.new(orm.outputs[0], sep.inputs[0])
        nt.links.new(al.outputs[0], b.inputs["Base Color"])
        nt.links.new(sep.outputs[1], b.inputs["Roughness"])
        nt.links.new(sep.outputs[2], b.inputs["Metallic"])
        n = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(nm.outputs[0], n.inputs["Color"])
        nt.links.new(n.outputs[0], b.inputs["Normal"])
        if "emission" in maps:
            em = tex("emission", "sRGB")
            nt.links.new(em.outputs[0], b.inputs["Emission Color"])
            b.inputs["Emission Strength"].default_value = 2.0
    return objs
