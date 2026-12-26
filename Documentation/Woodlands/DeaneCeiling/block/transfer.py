"""Run in .godot/ceiling with the original store export. RGB holds aperture weights."""
from pathlib import Path
import json, math, os
import bpy
import numpy as np
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath("market.glb"))
slots = json.loads(Path("slots.json").read_text())
scene = bpy.context.scene
for obj in list(scene.objects):
    if obj.type=="MESH" and all(any(s in slots[m.material.name].get("shader","") for s in ("glazing","city_ground","residue")) for m in obj.material_slots):
        bpy.data.objects.remove(obj,do_unlink=True)
bpy.ops.object.select_all(action="SELECT")
bpy.context.view_layer.objects.active = next(o for o in scene.objects if o.type=="MESH")
bpy.ops.object.join()
bpy.context.view_layer.update()
graph = bpy.context.evaluated_depsgraph_get()
# Blender local coordinates are x, depth into the shop, height.
w,h = 72,50
a = np.zeros((h,w,3),dtype=np.float32)
windows = [(-3.1,6.8,False),(3.74,5.8,False),(3.9,4.4,True)]
for j in range(h):
    for i in range(w):
        p=Vector(((i+.5)*.2-7.2,(j+.5)*.2,3.595))
        for k,(center,width,side) in enumerate(windows):
            for u in range(12):
                along=center+width*((u+.5)/12-.5)
                for v in range(6):
                    z=.52+2.76*(v+.5)/6
                    q=Vector((7.4,along,z) if side else (along,-.25,z))
                    ray=q-p
                    if scene.ray_cast(graph,p,ray,distance=ray.length)[0]:
                        continue
                    a[j,i,k]+=abs(ray.z*ray[int(not side)])*width*2.76/(72*math.pi*ray.length**4)
print("FORM",a.max(axis=(0,1)),a.mean(axis=(0,1)))
a.astype("<f4").tofile("../gap/transfer.bin")
