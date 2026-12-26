import bpy as b, json, os, csv, collections
from math import pi, sin, cos, radians
from mathutils import Matrix, Vector

b.ops.wm.read_factory_settings(use_empty=True)
b.ops.import_scene.gltf(filepath=os.path.abspath("market.glb"))
slots = json.load(open("slots.json"))
s = b.context.scene
for o in list(s.objects):
    if o.type != "MESH":
        continue
    if all(
        any(
            k in slots[m.material.name].get("shader", "")
            for k in ["glazing", "residue", "city_ground"]
        )
        for m in o.material_slots
    ):
        b.data.objects.remove(o, do_unlink=True)
b.context.view_layer.update()
dg = b.context.evaluated_depsgraph_get()
x = Matrix(((-0.008055, 0, -0.999968), (-0.999968, 0, 0.008055), (0, 1, 0)))
with open("sun.csv", "w") as f:
    w = csv.writer(f)
    w.writerow(["hour", "visible", "blocked", "first_blockers"])
    for t in range(27, 76):
        a = pi * (t / 4 - 6.5) / 12.5
        e = radians(max(2, sin(a) * 58 * 0.8))
        d = x @ Vector((cos(a) * cos(e), sin(e), sin(a) * cos(e)))
        counts = collections.Counter()
        for i in range(10):
            for j in range(60):
                p = Vector((0.2 + 0.1 * i, 2.2 + j * 0.1, 0.03))
                hit, pt, no, idx, obj, xf = s.ray_cast(dg, p, d)
                if hit:
                    m = obj.material_slots[
                        obj.data.polygons[idx].material_index
                    ].material.name
                    counts[slots[m]["name"] or m] += 1
        w.writerow(
            [t / 4, 600 - counts.total(), counts.total(), str(counts.most_common(4))]
        )
