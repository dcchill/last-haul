"""Offline builder and isolated Godot scene importer. No project-wide editor scan."""
import argparse
import ast
from concurrent.futures import ThreadPoolExecutor
from importlib import import_module
import json
import math
import os
from pathlib import Path
import shlex
from shutil import copyfile
import subprocess
from tempfile import TemporaryDirectory
from . import city_plan, review
from .plan import require, SURVEY
from hashlib import sha256

ROOT, OUT = city_plan.ROOT, city_plan.OUT


def import_models(paths, models):
    with TemporaryDirectory(dir=ROOT/".godot") as here:
        stage = Path(here)
        (stage/"project.godot").write_text('config_version=5\n[application]\nconfig/name="Richmond import"\n')
        for path in paths:
            target = stage/path.relative_to(ROOT)
            target.parent.mkdir(parents=True, exist_ok=True)
            copyfile(models/path.name,target)
            if path.with_suffix(".glb.import").exists():
                copyfile(path.with_suffix(".glb.import"),target.with_suffix(".glb.import"))
        engine = shlex.split(os.getenv("GODOT","flatpak run org.godotengine.Godot"))
        subprocess.run([*engine,"--headless","--path",str(stage),"--import"],check=True,timeout=240)
        for path in paths:
            base = stage/".godot/imported"
            scene, = base.glob(path.name+"-*.scn")
            for src in (scene, scene.with_suffix(".md5")):
                copyfile(src,ROOT/".godot/imported"/src.name)
            sidecar = path.with_suffix(".glb.import")
            copyfile(stage/sidecar.relative_to(ROOT),sidecar)


def stage():
    return json.loads((SURVEY/"stage.json").read_text())


# Only authored addresses enter the builder. Lot proposals have no compiler rights.
RECIPES = {
    "main_1801": ("city_plan","compile_plan"),
    "main_1799": ("counter","program"),
    "main_1789": ("boarding","program"),
    "main_1787": ("workshop","compiled"),
    "main_1785": ("lunch","compiled"),
    "main_1783": ("neighborhood_hall","compiled"),
    "main_1793": ("shop_flat","compiled"),
    "main_1813": ("counting_house","compiled"),
    "n18_102": ("walkup","compiled"),
    "n19_101": ("loft_conversion","compiled"),
    "n18_arcade": ("counter_variants","arcade"),
    "n18_studio": ("counter_variants","studio"),
    "main_1791": ("catering","tea"),
    "n18_cafe": ("catering","coffee"),
    "main_1795": ("workshop_variants","watch"),
    "main_1809": ("workshop_variants","wheel"),
    "main_1821": ("outfitter","compiled"),
    "n18_116": ("flats","cleaners"),
    "main_1891": ("flats","gallery"),
    "n18_hall": ("guild","compiled"),
}


# The only external design inputs are explicit per-site program records.
# Loading a planning row cannot add a building. Blender sees the same mapping.
PROGRAMS = {}
if stage().get("programs"):
    PROGRAMS = import_module(".site_program", __package__).registrations(stage(), RECIPES)
    RECIPES.update(PROGRAMS)


PARAMETERS = {
    "n18_arcade": {"width":float,"depth":float,"count":int,"recess":float},
    "n18_studio": {"width":float,"depth":float,"split":float},
    "main_1791": {"depth":float,"side_lights":int},
    "n18_cafe": {"depth":float,"lights":int},
    "n18_hall": {"bays":int,"span":float,"rise":float},
    "n18_116": {"depth":float,"bays":int},
    "main_1891": {"depth":float,"wing":float},
    "main_1783": {"bench_rows":int,"organization":str,"rise":float,"roof_rise":float},
    "n19_101": {"rear_depth":float,"rise":float,"lease":str,"banks":int},
}


def edited(name, build, doc):
    """Named site edits are inputs. Reject extra fields, ID changes and mismatched families."""
    require(isinstance(doc,dict) and set(doc)=={"schema","id","parcel","family","edits"}
            and doc["schema"]=="puas-site-edit/1" and doc["id"]==name and
            isinstance(doc["edits"],dict) and doc["edits"], "invalid site edits "+name)
    params = {}
    for key,change in doc["edits"].items():
        kind = PARAMETERS.get(name,{}).get(key)
        require(kind and isinstance(change,dict) and set(change)=={"value","reason"}
                and isinstance(change["reason"],str) and change["reason"].strip()
                and type(change["value"]) is kind and (kind!=float or math.isfinite(change["value"])),
                "unknown or invalid site parameter "+key)
        params[key] = change["value"]
    plan = build(**params)
    require((plan["id"],plan["parcel_id"],plan["archetype"])==(name,doc["parcel"],doc["family"]),
            "site edits for a different family or parcel")
    plan["overrides"]=doc["edits"]
    return city_plan.validate(plan)


def recipe(name):
    if name not in RECIPES:
        raise ValueError("Unregistered design "+name)
    module, method = RECIPES[name]
    path = SURVEY/"overrides"/(name+".json")
    from .city_wallfit import check
    if name in PROGRAMS:
        require(not path.exists(), "edit the registered tenancy brief for " + name)
        result = import_module(".site_program", __package__).compile_site(name, module)
    else:
        build = getattr(import_module("."+module, __package__),method)
        result = edited(name,build,json.loads(path.read_text())) if path.is_file() else build()
    check(result)
    return result


def _sources(*names):
    """Trace local imports, including the Blender scripts that use flat imports."""
    folder = Path(__file__).resolve().parent
    pending = [folder/(name+".py") for name in names]
    sources = set()
    while pending:
        path = pending.pop()
        if path in sources:
            continue
        sources.add(path)
        for node in ast.walk(ast.parse(path.read_text())):
            if not isinstance(node,(ast.Import,ast.ImportFrom)):
                continue
            if isinstance(node,ast.ImportFrom) and node.module not in (None,"tools.architecture.puas"):
                imports = [node.module]
            else:
                imports = [a.name for a in node.names]
            for name in imports:
                src = folder/(name.split(".")[-1]+".py")
                if src.exists() and src not in sources:
                    pending.append(src)
    return sorted(sources)


def dependencies(plan):
    source, _ = RECIPES[plan["id"]]
    builder = "curb_build" if source=="city_plan" else source+"_build"
    sources = _sources(source,builder,"city_build",*(["counter_build"] if source=="counter_variants" else []))
    sources += [ROOT/"tools/maps/woodlands/fidelity/forms.py", SURVEY/"sites.json",SURVEY/"boundary.json"]
    if plan["id"] in PROGRAMS:
        sources = sorted(set(sources).union(_sources("site_program")))
        sources.append(SURVEY/"programs"/(plan["id"]+".json"))
    if plan.get("overrides"):
        sources.append(SURVEY/"overrides"/(plan["id"]+".json"))
    if plan.get("streetscape"):
        if plan["id"] in PROGRAMS:
            sources=sorted(set(sources).union(_sources("curb_build")))
        else:
            sources.extend((SURVEY/"market_ground.json",Path(__file__).with_name("curb.py")))
    return {str(k.relative_to(ROOT)):sha256(k.read_bytes()).hexdigest() for k in sources}


def export(plan, folder):
    name = plan["id"]
    folder = Path(folder).resolve()
    manifest = folder/(name+".json")
    manifest.write_text(json.dumps(plan,indent=2,allow_nan=False)+"\n")
    subprocess.run(["blender","--background","--factory-startup","--threads","1","--python-exit-code","1",
                    "--python",str(Path(__file__).with_name("city_build.py").resolve()),"--",name,str(folder)],
                   check=True,timeout=240)
    report = manifest.with_suffix(".assembly.json")
    data = json.loads(report.read_text())
    data["inputs"] = dependencies(plan)
    report.write_text(json.dumps(data,separators=(",",":"))+"\n")


def current(p):
    """The manifest and the shared generators are both inputs to a cache hit."""
    base=OUT/p["id"]
    model=base.with_suffix(".glb")
    plan=base.with_suffix(".json")
    receipt=base.with_suffix(".assembly.json")
    if not all(path.is_file() for path in (model,plan,receipt,base.with_suffix(".glb.import"))):
        return False
    try:
        report=json.loads(receipt.read_text())
        return (report["inputs"]==dependencies(p) and json.loads(plan.read_text())==p and
                report["manifest_sha256"]==sha256(plan.read_bytes()).hexdigest() and
                report["geometry_sha256"]==sha256(model.read_bytes()).hexdigest() and
                report["solids"] and report["groups"] and
                any((ROOT/".godot/imported").glob(model.name+"-*.scn")))
    except (ValueError,KeyError,OSError):
        return False


def compile_all(names, replay=False, *, changed=False, jobs=1):
    require(type(jobs) is int and jobs>0,"expected positive worker count")
    require(not (replay and changed),"replay must rebuild every selected property")
    OUT.mkdir(exist_ok=True,parents=True)
    active = stage()
    names = list(dict.fromkeys("main_1799" if n=="counter" else n for n in names))
    # Review the neighbors too, even when only one property needs a new model.
    plans = {name:recipe(name) for name in dict.fromkeys([*active["properties"],*names])}
    review.audit(list(plans.values()),active["stage"])
    if changed:
        names=[name for name in names if not current(plans[name])]
        print("Rebuild",names,flush=True)
        if not names:
            return
    with TemporaryDirectory(dir=ROOT/".godot") as cache:
        folder = Path(cache)

        def build_one(name):
            p=plans[name]
            require(name==p["id"],"changed building ID")
            inputs=dependencies(p)
            export(p,folder)
            require(inputs==dependencies(p) and p==recipe(name),"source changed during export "+name)
            outputs=[]
            for suffix in (".json",".glb",".assembly.json"):
                path = folder/(name+suffix)
                if replay:
                    require(path.read_bytes()==(OUT/path.name).read_bytes(),"non-reproducible "+path.name)
                outputs.append(path)
            return outputs

        # Each Blender owns exactly one building. Godot imports the staged set once.
        with ThreadPoolExecutor(max_workers=jobs) as pool:
            outputs=[path for result in pool.map(build_one,names) for path in result]
        if replay:
            print("Matched",len(outputs),"installed files")
            return
        for name in names:
            report=json.loads((folder/(name+".assembly.json")).read_text())
            require(report["inputs"]==dependencies(plans[name]) and plans[name]==recipe(name),
                    "source changed during batch "+name)
        import_models([OUT/(key+".glb") for key in names],folder)
        for path in outputs:
            target=OUT/path.name
            if not target.exists() or path.read_bytes()!=target.read_bytes():
                path.replace(target)
        print("Compiled",len(names),"properties")


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("names",nargs="*")
    parser.add_argument("--replay",action="store_true",help="Rebuild in scratch and byte-compare. No import.")
    parser.add_argument("--changed",action="store_true",help="Build only missing, stale or unimported properties.")
    parser.add_argument("--jobs",type=int,default=1,help="Independent one-thread Blender processes")
    args = parser.parse_args()
    compile_all(args.names or stage()["properties"],args.replay,changed=args.changed,jobs=args.jobs)
