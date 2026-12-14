"""
Builds the architecture kit and the original representative props:

    blender -b --factory-startup -P tools/kit/blender/build.py -- [--only name,name] [--check]

WARNING: it clears the open scene. Output: assets/kit/<set>/<name>.glb, assets/realism_props/
<name>.glb and their entries in data/kit.json (collision boxes, bounds, triangles, materials).
Every asset is checked (class budget and material slots, floating parts, degenerate and
coplanar faces, designed size); one that fails is not written, and the run exits with code 1.
--check runs the checks without writing. Adapted third-party props are built by adapt.py.
"""
import time
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True

import arch  # noqa: E402
import kitlib  # noqa: E402
import props  # noqa: E402
import props_debris  # noqa: E402,F401
import props_everyday_scatter  # noqa: E402,F401
import props_packaging_scatter  # noqa: E402,F401
import props_utility_scatter  # noqa: E402,F401
import props_wild_scatter  # noqa: E402,F401
import props_garden  # noqa: E402,F401  (these five register into props.MODULES)
import props_home  # noqa: E402,F401
import props_lab  # noqa: E402,F401
import props_shop  # noqa: E402,F401
import props_water  # noqa: E402,F401

SETS = ("inst", "med", "ind", "res")


def jobs():
    for name, (fn, cls, anchor) in arch.MODULES.items():
        group = name.split("_")[1]
        assert group in SETS, name
        yield name, fn, cls, anchor, None, "arch", os.path.join(kitlib.ROOT, "assets", "kit", group, name + ".glb")
    for name, (fn, cls, anchor, bounds) in props.MODULES.items():
        yield name, fn, cls, anchor, bounds, "prop", os.path.join(kitlib.ROOT, "assets", "realism_props", name + ".glb")


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = argv[argv.index("--only") + 1].split(",") if "--only" in argv else None
    index = kitlib.load_index()
    failed = 0
    built = 0
    timings = []
    for name, fn, cls, anchor, bounds, group, path in jobs():
        if only and name not in only:
            continue
        started = time.perf_counter()
        bpy.ops.wm.read_factory_settings(use_empty=True)
        a = kitlib.Asset(name, cls, group, anchor)
        a.shade = 0.35 if group == "prop" else 0.0
        fn(a)
        issues = a.check(bounds or a.bounds())
        if issues and a.detail:
            # Keep the compact construction for dense scatter and close-fitting
            # assemblies when rounding would exceed the slot/triangle budget or
            # introduce a seam. Both forms must pass the same validation.
            a = kitlib.Asset(name, cls, group, anchor)
            a.detail = False
            a.shade = 0.35
            fn(a)
            issues = a.check(bounds or a.bounds())
            print("COMPACT", name)
        if issues:
            failed += 1
            lo, hi = a.bounds()
            print("CHECK %s FAIL  bounds %s .. %s" % (name, tuple(round(c, 3) for c in lo), tuple(round(c, 3) for c in hi)))
            for i in issues[:6]:
                print("CHECK    - " + i)
            continue
        built += 1
        if "--check" not in argv:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            a.write(path)
            entry = a.record(path)
            if a.detail and a.boxes:
                # Some scatter builders derive collision from visual bounds.
                # Use the original stock dimensions for physics in every build.
                stock = kitlib.Asset(name, cls, group, anchor)
                stock.detail = False
                fn(stock)
                entry["boxes"] = stock.record(path)["boxes"]
            moving = {p.name: p.open for p in a.parts if p.open}
            if moving:
                entry["moving"] = moving
            index[name] = entry
        seconds = time.perf_counter() - started
        timings.append((name, group, cls, seconds))
    if "--check" not in argv:
        kitlib.save_index(index)
    if timings and "--time" in argv:
        # build seconds per asset, for Documentation/AssetProduction/PHASE3_TIMING.md
        for name, group, cls, seconds in timings:
            print("TIME %s,%s,%s,%.2f" % (name, group, cls, seconds))
    print("RESULT %d ok, %d failed" % (built, failed))
    sys.exit(1 if failed else 0)


main()
