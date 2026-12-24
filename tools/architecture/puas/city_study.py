"""Regenerate one Richmond design without touching the installed register or caches.

Run with the GIS interpreter on an imported workspace. No editor scan. The
private Godot project is kept under .godot for inspection on success or failure.
Use --retention to exercise a real input change, dependency fanout and rollback.
"""
import argparse
from hashlib import sha256
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from . import city_check, city_compile, route_suite
from .plan import ROOT, require

TRIALS = {"slip_records": ("accounts","slip"), "e20_trust": ("accounts","trust"),
          "main_packet": ("provisions","compiled"),
          "main_corner": ("corner_store","compiled"),
          "n19_hall": ("music_hall","compiled"),
          "franklin_row": ("row_house","compiled"),
          "east_veranda": ("apartments","veranda"), "grace_court": ("apartments","court"),
          "franklin_cask": ("loft_variants","cask"), "cary_colter": ("loft_variants","colter"),
          "main_market": ("market_hall", "compiled"),
          "rail_hotel": ("lodgings","rail"), "n19_residence": ("lodgings","terrace")}
LOT = Path("assets/puas/downtown")
DATA = Path("data/puas/richmond")
TOOLS = Path("tools/architecture/puas")
TARGET = "n18_arcade"
NEIGHBOR = "n18_studio"


def corner_dispatch(source,name="main_corner"):
    original='or version!="1" or'
    require(source.count(original)==1,"Unexpected corner dispatcher")
    version={"main_corner":"2","main_packet":"3"}[name]
    return source.replace(original,f'or version!=("{version}" if name=="{name}" else "1") or')


def prepare(keys, *, programs=None):
    programs = programs or {}
    require(keys and set(keys) <= city_compile.RECIPES.keys() | TRIALS.keys() | programs.keys(),
            "Unregistered study")
    require(len(set(keys))==len(keys) and programs.keys() <= set(keys)
            and not programs.keys() & (city_compile.RECIPES.keys() | TRIALS.keys()), "repeated study")
    work = Path(tempfile.mkdtemp(dir=ROOT/".godot", prefix="puas-study-"))
    print("Study", work, flush=True)
    # Every write target, including imports for changed GLBs, belongs to this project.
    for relative in ("scripts", "data/puas", "addons/peds", TOOLS):
        shutil.copytree(ROOT/relative, work/relative,
                        ignore=shutil.ignore_patterns("__pycache__", "puas_city_*.res*"))
    for relative in ("project.godot", ".godot/uid_cache.bin", ".godot/global_script_class_cache.cfg",
                     ".godot/extension_list.cfg", "assets/puas/streets.scn"):
        (work/relative).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT/relative, work/relative)
    for rel in ("icon.svg", "icon.svg.import", "scenes", "rendering", "shaders", "audio", "native",
                "tools/maps", "tools/geo", "tools/kit", "tools/textures", "Documentation", "temp/puas/streets.bin",
                "temp/puas/streets_fittings.json"):
        (work/rel).parent.mkdir(parents=True, exist_ok=True)
        (work/rel).symlink_to(ROOT/rel)
    for rel in ("assets", "data", "addons", ".godot/imported"):
        (work/rel).mkdir(parents=True, exist_ok=True)
        for path in (ROOT/rel).iterdir():
            dest = work/rel/path.name
            if dest.exists() or path.name.startswith(tuple(k+".glb-" for k in keys)):
                continue
            dest.symlink_to(path)
    (work/LOT).mkdir()
    for item in (ROOT/"assets/puas").iterdir():
        if item.is_file() and item.name != "streets.scn":
            shutil.copyfile(item,work/"assets/puas"/item.name)
    for src in (ROOT/LOT).glob("*.png*"):
        shutil.copyfile(src, work/LOT/src.name)
    # Register named studies in the copied compiler only, including its Blender subprocess.
    trials = {k: TRIALS[k] for k in keys if k in TRIALS}
    if trials:
        path = work/TOOLS/"city_compile.py"
        needle = "RECIPES = {\n"
        source = path.read_text()
        require(source.count(needle) == 1, "Unexpected study compiler")
        source = source.replace(needle, needle + "".join(f"    {k!r}: {v!r},\n" for k,v in trials.items()))
        path.write_text(source)
    if keys[0] in ("main_corner","main_packet"):
        path=work/TOOLS/"city_build.py"
        path.write_text(corner_dispatch(path.read_text(),keys[0]))
        path=work/"scripts/world/puas/city_furnish.gd"
        needle='if family != "corner_store/1":'
        require(path.read_text().count(needle)==1,"Unexpected corner fixture dispatcher")
        path.write_text(path.read_text().replace(needle,'if family not in ["corner_store/1", "corner_store/2", "corner_store/3"]:'))
    # Unregistered properties can have different lenses from their parent family.
    if keys[0]=="main_packet":
        from .provisions import VIEWS
        poses=work/"scripts/world/puas/corner_store_poses.gd"
        poses.write_text("extends RefCounted\nconst VIEWS := "+json.dumps(VIEWS,indent=2)+"\n")
    if keys[0]=="n19_hall":
        from .music_hall import VIEWS
        poses=work/"scripts/world/puas/neighborhood_hall_poses.gd"
        poses.write_text("extends RefCounted\nconst VIEWS := "+json.dumps(VIEWS,indent=2)+"\n")
    if keys[0]=="franklin_row":
        from .row_house import VIEWS
        poses=work/"scripts/world/puas/row_house_poses.gd"
        poses.write_text("extends RefCounted\nconst VIEWS := "+json.dumps(VIEWS,indent=2)+"\n")
        path=work/"scripts/world/puas/city_furnish.gd"
        source=path.read_text()
        for field,values in (("GROUPS",["Porcelain","Shower","Laundry","Tailoring"]),
                ("STATIONARY",["joinery/"+k for k in ("wc","basin","shower","medicine","treadle","bolts","washstand")])):
            needle="const "+field+" := {\n"
            require(source.count(needle)==1,"Unexpected stationary fitting registry")
            source=source.replace(needle,needle+'\t\t"row_house/1": '+json.dumps(values)+',\n')
        path.write_text(source)
    if keys[0] in {"slip_records","e20_trust"}:
        poses=work/"scripts/world/puas/counting_house_poses.gd"
        poses.write_text('extends RefCounted\nconst VIEWS := preload("accounts_poses.gd").BY_ID["'+keys[0]+'"]\n')
    if keys[0] in {"franklin_cask","cary_colter"}:
        poses=work/"scripts/world/puas/loft_conversion_poses.gd"
        poses.write_text('extends RefCounted\nconst VIEWS := preload("loft_variants_poses.gd").BY_ID["'+keys[0]+'"]\n')
    stage = dict(stage="exemplar", review_only=True, properties=keys)
    if programs:
        from .site_program import valid_id
        stage["programs"] = list(programs)
        folder = work/DATA/"programs"
        folder.mkdir(exist_ok=True)
        for key,record in programs.items():
            require(valid_id(key) and key == record["brief"]["id"],"invalid study key")
            (folder/(key+".json")).write_text(json.dumps(record, indent=2, allow_nan=False)+"\n")
    (work/DATA/"stage.json").write_text(json.dumps(stage, indent=2)+"\n")
    return work


def invoke(work, label, args, env=None, *, timeout=600):
    log = work/(label+".log")
    env = dict(env or os.environ)
    env.pop("PYTHONPATH", None)
    with log.open("w") as out:
        result = subprocess.run(args, cwd=work, stdout=out, stderr=subprocess.STDOUT,
                                env=env, timeout=timeout)
    text = log.read_text()
    if result.returncode:
        print(text[-1800:])
        raise RuntimeError(f"Study failed, see {log}")
    return text


def build(work, name):
    result = invoke(work, name, [sys.executable, "-m", "tools.architecture.puas.city_compile", "--changed"])
    change, = [s for s in result.splitlines() if s.startswith("Rebuild ")]
    print(name, change, flush=True)
    return change


def fingerprints(work, keys):
    return {name: {suffix: city_check.file_digest(work/LOT/(name+suffix))
                   for suffix in (".json", ".assembly.json", ".glb")} for name in keys}


def exercise(work, keys, publish):
    first = fingerprints(work, keys)
    path = work/DATA/"overrides"/(TARGET+".json")
    original = path.read_bytes()
    params = json.loads(original)
    before = json.loads((work/LOT/(TARGET+".json")).read_text())
    require(params["edits"]["recess"]["value"] == 1.44, "Unrecognized original portico")
    params["edits"]["recess"] = dict(value=1.58, reason="Measure an additional 140 mm at the waiting rail.")
    path.write_text(json.dumps(params, indent=2)+"\n")
    changed = build(work, "recess")
    next_files = fingerprints(work, keys)
    after = json.loads((work/LOT/(TARGET+".json")).read_text())
    immutable = ["id", "parcel_id", "seed", "archetype", "access"]
    for kind in ["rooms", "openings", "fixtures", "searches"]:
        require([f["id"] for f in before[kind]] == [f["id"] for f in after[kind]],
                f"Edited {kind} identifiers drifted")
    require(all(before[k] == after[k] for k in immutable) and after["overrides"] == params["edits"]
            and first[TARGET][".glb"] != next_files[TARGET][".glb"] and first[NEIGHBOR] == next_files[NEIGHBOR]
            and changed == f"Rebuild ['{TARGET}']", "Wrong dependency fanout or lost edit")
    require(build(work, "repeat") == "Rebuild []", "Repeated edit did not persist")
    invoke(work, "compare", [sys.executable, "-m", "tools.architecture.puas.city_compile", "--replay"])
    path.write_bytes(original)
    require(build(work, "restore") == changed and fingerprints(work, keys) == first == fingerprints(ROOT, keys),
            "Did not recover exact installed files")
    report = dict(schema="puas-retention/1", original=first, adjusted=next_files, revised=params,
                  original_override=sha256(original).hexdigest(), same_fields=immutable, changed=[TARGET],
                  untouched=[NEIGHBOR], repeat=[], replay_files=6, restored_files=6)
    dest = city_check.DOCS/"downtown" if publish else work
    (dest/"retention.json").write_text(json.dumps(report, indent=2)+"\n")
    print("Restored exact manifests, assemblies and models", dest/"retention.json")


def run_engine(work, key, mode):
    engine, env = route_suite.engine(work/"profile")
    insertions = json.loads((work/DATA/"stage.json").read_text())["properties"]
    start = next(name for name in insertions if "spawn" in json.loads((work/LOT/(name+".json")).read_text()))
    flags = ["--headless", "--fixed-fps", "60"]
    args = ["city-bake", "city-cache"] if mode == "bake" else ["city-test", "city-stream"]
    if mode in ("day", "night", "fog"):
        flags = ["--position", "-5000,-5000", "--disable-vsync", "--resolution", "1920x1080", "--borderless"]
        args = ["city-capture", "res://temp/review", "city-profile", "city-stream", "album="+key, mode]
    text = invoke(work, mode, engine+["--path", str(work), "--audio-driver", "Dummy", *flags,
                                      route_suite.SCENE, "--", *args, "puas-detail", "city-start="+start], env)
    _, banner, body = text.partition("Godot Engine")
    require(banner and not any(s.startswith(("ERROR:", "SCRIPT ERROR:")) for s in body.splitlines()),
            f"Engine diagnostics, see {work}/{mode}.log")
    print(body.strip().splitlines()[-1], flush=True)


def study(args):
    from .city_credentials import route
    keys = [TARGET, NEIGHBOR] if args.retention else [args.key]
    if args.key:
        # Keep the actual player outside closed properties. The companion walk
        # probes every sealed portal and room after physics and navigation sync.
        if args.key in ("rail_hotel","n19_residence","e20_trust","east_veranda","grace_court"):
            keys.append("main_1791")
        elif args.key in city_compile.RECIPES:
            p = city_compile.recipe(args.key)
            if p["access"] == "inaccessible":
                keys.append("main_1791")
            if p["condition"]:
                keys.append(route(p)["source"])
    work = prepare(keys)
    build(work, "compile")
    if args.retention:
        exercise(work, keys, args.write)
        return
    print(invoke(work, "placement", [sys.executable, "-m", "tools.architecture.puas.lots", "--write"]))
    run_engine(work, args.key, "bake")
    print(invoke(work, "verify", [sys.executable, "-m", "tools.architecture.puas.city_check"]))
    run_engine(work, args.key, "walk")
    for mode in args.light:
        run_engine(work, args.key, mode)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    task = parser.add_mutually_exclusive_group(required=True)
    task.add_argument("--key", choices=sorted(set(city_compile.RECIPES) | set(TRIALS)))
    task.add_argument("--retention", action="store_true")
    parser.add_argument("--light", nargs="+", choices=["day", "night", "fog"], default=[])
    parser.add_argument("--write", action="store_true", help="Record a successful retention test")
    study(parser.parse_args())
