"""Blender side of make.py.
blender -b --factory-startup -P tools/revamp/run.py -- <asset> <workdir> <draft|bake|render> [views]"""
import importlib, json, os, sys, time
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import bpy, math
from mathutils import Matrix, Vector
import specs
from forge import asset as A, studio
from forge.registry import REG

name, work, stage = sys.argv[sys.argv.index("--") + 1:][:3]
extra = sys.argv[sys.argv.index("--") + 4:]
mod = importlib.import_module("assets." + specs.module_of(name))
spec = specs.get(name)
reg = REG.get(name, dict(views=getattr(mod, "VIEWS", {}), floor=getattr(mod, "FLOOR", True), samples=getattr(mod, "SAMPLES", 32),
                         micro=spec.get("micro", "hard"), group=spec["group"], desc=spec.get("desc", "")))
views = {"front": dict(az=-35, el=16), "back": dict(az=145, el=22), **reg["views"]}
if spec["moving"]:
    views["open"] = {**views.get("open", dict(az=-30, el=20)), "open": True}
if extra:
    views = {k: v for k, v in views.items() if k in extra[0].split(",")}


def swing(objs, on):
    """Move doors, lids and drawers to their open pose."""
    for o in objs:
        m = spec["moving"].get(o.name.split(".")[0])
        if not m:
            continue
        if "shut" not in o:
            o["shut"] = [x for r in o.matrix_world for x in r]
        shut = Matrix([o["shut"][i:i + 4] for i in (0, 4, 8, 12)])
        if on:
            ax, sl = m["axis"], m["slide"]
            shut = shut @ Matrix.Translation(Vector((sl[0], -sl[2], sl[1]))) @ Matrix.Rotation(math.radians(m["deg"]), 4, Vector((ax[0], -ax[2], ax[1])))
        o.matrix_world = shut
    bpy.context.view_layer.update()


def shots(objs, prefix):
    cam, lo, hi = studio.setup(objs, reg["floor"])
    for k, v in views.items():
        v = dict(v)
        opened = v.pop("open", False)
        swing(objs, opened)
        studio.shoot(cam, lo, hi, os.path.join(work, f"{prefix}_{k}.png"), **({**v, "fill": v.get("fill", 0.82)} if opened else v))
    swing(objs, False)
    return cam, lo, hi


A.reset()
t = time.time()
if stage in ("draft", "bake"):
    if name in REG:
        a = A.Asset(name, specs.blender_bounds(name), reg["size"], reg["radius"], reg["ao"], spec["moving"], spec["ground"], spec["wall"], reg["density"], reg["limit"])
        a.xf = Matrix.Translation(Vector(reg["nudge"]))
        reg["fn"](a, **reg["args"])
    else:
        a = mod.build(work)
    a.finish()
    s = a.stats()
    s.update(micro=reg["micro"], group=reg["group"], desc=reg["desc"], replaces=spec["replaces"], moving=sorted(spec["moving"]))
    json.dump(s, open(os.path.join(work, "stats.json"), "w"), indent=1)
    print("STATS", json.dumps({k: v for k, v in s.items() if k not in ("nodes", "desc", "envelope", "group", "replaces")}))
    if stage == "draft":
        objs = list(a.nodes.values())
        for n, p in a.pivots.items():
            if n in a.nodes:
                a.nodes[n].data.transform(Matrix.Translation(-Vector(p)))
                a.nodes[n].location = p
        bpy.context.view_layer.update()
        shots(objs, "draft")
    else:
        a.bake(work, reg["samples"])
        a.export(os.path.join(work, name + ".glb"))
else:
    maps = {k: os.path.join(work, f"{name}_{k}.png") for k in ("albedo", "orm", "normal", "emission")}
    maps = {k: p for k, p in maps.items() if os.path.exists(p)}
    objs = studio.textured(os.path.join(work, name + ".glb"), maps)
    shots(objs, "final")
print("DONE %s %s %.1fs" % (name, stage, time.time() - t))
