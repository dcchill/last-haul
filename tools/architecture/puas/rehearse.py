"""Rebuild one lot away from the worktree's imported mesh and save files.

Needs an already imported project, Python 3.10+, symlinks, Blender and Godot.
The editor scans only the staged GLB. Shared asset directories are attached
after import for read-only runtime use. No shared defaults or map registrations.
"""
import argparse
from hashlib import sha256
import json
import os
from pathlib import Path
import shlex
import shutil
import subprocess
from tempfile import TemporaryDirectory, mkdtemp
import time

from . import check, plan, review
from .plan import ROOT, require

CACHE = ROOT/".godot"
SCENE = "res://" + check.SCENE


def sibling_links(stage, relative, skip):
    parent = stage/relative
    parent.mkdir(exist_ok=True, parents=True)
    for src in (ROOT/relative).iterdir():
        if src.name not in skip and not (parent/src.name).exists():
            (parent/src.name).symlink_to(src, target_is_directory=src.is_dir())


def snapshot():
    files = [plan.SOURCE, *plan.OUT.glob("*"), check.PEDS, check.PEDS.with_suffix(".res.json")]
    return {f.name:sha256(f.read_bytes()).hexdigest() for f in files if f.is_file()}


def rehearse(stage, proof, variant, capture):
    before = snapshot()
    study = json.loads(plan.SOURCE.read_text())
    if variant:
        study["overrides"].update({
            "upper_bays":{"value":4, "reason":"Study paired sash and narrower upper piers."},
            "office_axis":{"value":1.83, "reason":"Keep the staff route farther from the last shelf."},
        })
    expected = plan.compile_plan(study)
    times = {}
    godot = shlex.split(os.environ.get("GODOT", "flatpak run org.godotengine.Godot")) + ["--path",str(stage)]

    def run(name, argv, must=""):
        start = time.perf_counter()
        log = proof/(name+".txt")
        with log.open("w") as out:
            result = subprocess.run(argv, cwd=stage, stdout=out, stderr=subprocess.STDOUT, timeout=240)
        times[name] = round(time.perf_counter() - start, 3)
        text = log.read_text(errors="replace")
        require(not result.returncode and must in text and "SCRIPT ERROR" not in text, f"{name} failed, see {log}")

    sources = plan.inputs()
    for name in sources:
        path = stage/name
        path.parent.mkdir(exist_ok=True,parents=True)
        shutil.copyfile(ROOT/name, path)
    if variant:
        (stage/plan.SOURCE.relative_to(ROOT)).write_text(json.dumps(study,indent=2)+"\n")
    out = stage/"assets/puas"
    out.mkdir(parents=True)
    for family in ("terrain","third_party"):
        (stage/"assets"/family).symlink_to(ROOT/"assets"/family, target_is_directory=True)
    run("blender",["blender","--background","--factory-startup","--threads","1","--python-exit-code","1",
                   "--python","tools/architecture/puas/build.py"], plan.digest(expected))
    for family in ("terrain","third_party"):
        (stage/"assets"/family).unlink()
    receipt = json.loads((out/"assembly.json").read_text())
    check.geometry((out/"wharf.glb").read_bytes(), receipt)
    require(receipt["plan_sha256"] == plan.digest(expected), "compiler disagreed with supplied recipe")
    if variant:
        require(before["wharf.glb"] != receipt["geometry_sha256"], "variant geometry unchanged")
    else:
        for name in ("wharf.glb","wharf.json","assembly.json"):
            require(sha256((out/name).read_bytes()).hexdigest() == before[name], "not reproducible: "+name)

    # Keep the importer away from every live asset and plugin.
    shutil.copyfile(plan.OUT/"wharf.glb.import",out/"wharf.glb.import")
    (stage/"project.godot").write_text('config_version=5\n[application]\nconfig/name="Wharf import"\n')
    run("import",godot + ["--headless","--import"])
    require(any((stage/".godot/imported").glob("wharf.glb-*.scn")), "no staged Godot scene")
    shutil.copyfile(ROOT/"project.godot",stage/"project.godot")
    for name in ("extension_list.cfg","global_script_class_cache.cfg","uid_cache.bin"):
        shutil.copyfile(CACHE/name,stage/".godot"/name)
    for name in ("scripts","scenes","audio","native","shaders","rendering","icon.svg","icon.svg.import"):
        (stage/name).symlink_to(ROOT/name,target_is_directory=(ROOT/name).is_dir())
    for folder,skip in (("assets",{"puas"}),("data",{"puas"}),("addons",{"peds"}),
                        ("addons/peds",{"examples"}),(".godot/imported",set())):
        sibling_links(stage,folder,skip)
    (stage/"addons/peds/examples").mkdir()
    run("bake",godot + ["--headless",SCENE,"--","puas-bake"], "PUAS BAKE true")
    run("walk",godot + ["--headless","--fixed-fps","60",SCENE,"--","puas-test","puas-detail"],"PUAS WALK PASS")
    if capture:
        run("capture",godot + ["--disable-vsync","--resolution","1920x1080","--audio-driver","Dummy",
                                SCENE,"--","puas-capture",str(proof),"puas-detail","front","sales","office",
                                "receiving","threshold","rear","east","west","roof"],"Wharf roof")
        require((proof/"frames.json").is_file(), "missing frames")
    require(before == snapshot(), "live parcel changed during rehearsal")
    result = dict(overrides=study["overrides"], timings_seconds=times, geometry=receipt["geometry_sha256"],
                  manifest=receipt["manifest_sha256"], live_outputs_unchanged=True, variant=variant,
                  comparison=review.audit([expected]), openings=len(expected["openings"]))
    (proof/"result.json").write_text(json.dumps(result, indent=2)+"\n")
    print(times, "Live parcel unchanged.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--variant",action="store_true",help="study a four-bay front and revised office door")
    parser.add_argument("--capture",action="store_true",help="also capture in Vulkan")
    args = parser.parse_args()
    proof = Path(mkdtemp(prefix="wharf-proof-",dir=CACHE))
    print(proof,flush=True)
    with TemporaryDirectory(prefix="wharf-scratch-",dir=CACHE) as stage:
        rehearse(Path(stage),proof,args.variant,args.capture)


if __name__ == "__main__":
    main()
