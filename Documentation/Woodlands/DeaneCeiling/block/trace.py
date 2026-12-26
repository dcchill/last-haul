"""Trace primary hits in the earlier store-only GLB and test cone membership."""
import ast, csv, json, math, re
from pathlib import Path
import bpy
from mathutils import Matrix, Vector

folder = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(Path("market.glb").resolve()))
slots = json.loads(Path("slots.json").read_text())
scene = bpy.context.scene
graph = bpy.context.evaluated_depsgraph_get()
x = Matrix(((-.008055,0,-.999968),(-.999968,0,.008055),(0,1,0)))
frame = json.loads((folder/"manifest.json").read_text())["frames"]["market_in_clear"]
eye = x @ (Vector(ast.literal_eval(frame["eye"]))-Vector((-2344.681,226.52,115.7528)))
rot = x @ Matrix([ast.literal_eval(v) for v in re.findall(r"\([^)]*\)",frame["basis"])]).transposed()
spots = [((-3.1,2.13,-.34),(.1,-.36,-1),6.1),((3.74,2.16,-.34),(-.4,-.35,-1),8.65),((6.84,2.14,-3.9),(-1,-.34,-.14),5.55)]
with open("receivers.csv","w") as out:
    w=csv.writer(out)
    w.writerow(["u","v","mesh","material","shader","x","y","z","in_cones"])
    for u,v in [(.47,.08),(.58,.12),(.23,.11),(.72,.18),(.32,.46),(.68,.55),(.50,.87),(.55,.32),(.07,.36)]:
        dy=math.tan(math.radians(40))
        ray=rot@Vector(((2*u-1)*dy*16/9,(1-2*v)*dy,-1))
        hit,pt,no,index,obj,_=scene.ray_cast(graph,eye,ray)
        if not hit: continue
        slot=slots[obj.material_slots[obj.data.polygons[index].material_index].material.name]
        pos=Vector((pt.x,pt.z,-pt.y))
        cones=[]
        for i,(origin,axis,radius) in enumerate(spots):
            delta=pos-Vector(origin)
            if delta.length<radius and delta.angle(Vector(axis))<math.radians(68): cones.append(i)
        w.writerow([u,v,obj.data.name,slot["name"],slot.get("shader",""),*[round(c,3) for c in pos],cones])
