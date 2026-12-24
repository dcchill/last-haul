"""Combine the installed pilot and explicitly named site studies in a private project.

Use the GIS interpreter on a workspace with imported assets. Nothing here
publishes a stage, assigns a building quota or changes the source studies.
"""
import argparse
from collections import Counter
import json
from math import ceil
from pathlib import Path
import shutil
import subprocess
import sys
import time

from . import approaches, city_barriers, city_credentials, city_study as study, site_program, site_routes
from .city_check import file_digest
from .credential_trial import change
from .plan import ROOT, require


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def write(path, data):
    path.write_text(json.dumps(data, indent=2, allow_nan=False)+"\n", encoding="utf-8")


def private(source):
    work = Path(source).resolve()
    require(work.parent == ROOT/".godot" and work.name.startswith("puas-study-"),
            "expected the .godot directory printed by the private site tool")
    return work


def programs(source):
    register = read(source/study.DATA/"stage.json")
    additions = register.get("programs", [])
    keys = register["properties"]
    require(register["review_only"] is True and register["stage"]=="exemplar"
            and keys and all(site_program.valid_id(site) for site in keys)
            and len(keys)==len(set(keys)) and len(additions)==len(set(additions))
            and set(additions)<=set(keys), "invalid trial register")
    return register, additions


def catalogue(sources, count):
    base, current = programs(ROOT)
    hosts = dict.fromkeys(base["properties"],ROOT)
    additions = {}
    for folder in sources:
        source = private(folder)
        _, keys = programs(source)
        require(keys, "study has no explicit programs")
        for key in keys:
            require(key not in hosts and key not in study.TRIALS and key not in study.city_compile.RECIPES,
                    "duplicate or reserved program "+key)
            record = read(source/study.DATA/"programs"/(key+".json"))
            require(record["brief"]["id"] == key, "mismatched program "+key)
            additions[key] = record
            hosts[key] = source
    require(count==len(hosts), "requested count differs from the explicit register")
    plans = [read(folder/study.LOT/(key+".json")) for key,folder in hosts.items()]
    require([p["id"] for p in plans]==list(hosts)
            and all(p["review_only"] and not p["fixture"] for p in plans)
            and len({p["parcel_id"] for p in plans})==count, "duplicate parcel or invalid deployment")
    city_credentials.validate_stations(plans)
    return hosts, additions, current, Counter(p["access"] for p in plans)


def _copy(source, work, key):
    relative = [study.LOT/(key+s) for s in (".json",".assembly.json",".glb",".glb.import")]
    imported = source/".godot/imported"
    relative += [p.relative_to(source) for p in imported.glob(key+".glb-*")]
    require(any(p.suffix==".scn" for p in relative),"missing import "+key)
    for name in relative:
        dest = work/name
        require(dest.resolve().is_relative_to(work) and not dest.is_symlink(),"unowned destination")
        shutil.copyfile(source/name, dest)


def prepare(sources, count, stream="resident"):
    hosts, additions, existing, access = catalogue(sources, count)
    work = study.prepare(list(hosts),programs=additions)
    register = work/study.DATA/"stage.json"
    write(register, dict(read(register),programs=[*existing,*additions]))
    for key, source in hosts.items():
        _copy(source,work,key)
    require(stream in ("resident","interior","skyline"), "unknown detail mode")
    write(work/"district_input.json",dict(review_only=True,properties=list(hosts),access=access,mode=stream))
    print("Private register",len(hosts),access,stream,flush=True)
    if stream!="resident":
        launcher = work/study.TOOLS/"route_suite.py"
        flags = ['city-stream'] + (['city-lod'] if stream=="skyline" else [])
        marker = '    args = ["city-test", "city-start=" + insertion, tier]'
        change(launcher,marker,marker+" + "+repr(flags))
    return work


def build(work):
    keys = read(work/"district_input.json")["properties"]
    validate = """from tools.architecture.puas import city_check as checks, city_compile, site_frame, site_program
from tools.architecture.puas.plan import require
survey = site_frame.SiteFrames()
for key in city_compile.PROGRAMS:
    row = site_program.read(key)
    require(site_program.record(site_program.original(row), survey)==row, "replay the measured fit for "+key)
for plan in checks.installed():
    require(city_compile.current(plan),"stale imported model or inputs for "+plan["id"])
print("Site frames and imports checked")
"""
    print(study.invoke(work,"inputs",[sys.executable,"-c",validate]).strip(),flush=True)
    study.invoke(work,"placement",[sys.executable,"-m","tools.architecture.puas.lots","--write"])
    placements = read(work/study.DATA/"lots.json")
    require(not placements["unresolved"] and {r["id"] for r in placements["placements"]}==set(keys),
            "incomplete placement audit")
    print("Checked",len(placements["adjacent"]),"neighbour pairs",flush=True)
    then = time.monotonic()
    start = next(k for k in keys if "spawn" in read(work/study.LOT/(k+".json")))
    study.run_engine(work,start,"bake")
    print("Bake seconds",round(time.monotonic()-then,2),flush=True)
    print(study.invoke(work,"verify",[sys.executable,"-m","tools.architecture.puas.city_check"]).strip(),flush=True)
    if read(work/"district_input.json")["mode"]=="skyline":
        command = """from tools.architecture.puas import route_suite, city_compile
from pathlib import Path
route_suite.build_skyline(Path.cwd(), city_compile.stage()['properties'])"""
        print(study.invoke(work,"skyline_build",[sys.executable,"-c",command]).strip(),flush=True)


def evidence(work, keys):
    """Keep the common movement checks and verify every scheduled credential."""
    here = Path((work/"routes.log").read_text().splitlines()[0])
    plans = {key:read(work/study.LOT/(key+".json")) for key in keys}
    city_credentials.validate_stations(list(plans.values()))
    expected = sum(len(p["searches"]) for p in plans.values())
    runs = []
    admissions = {}
    for key, plan in plans.items():
        if plan["access"]=="inaccessible":
            continue
        text = (here/(key+".txt")).read_text(encoding="utf-8")
        lines = text.splitlines()
        ready, = [json.loads(s[11:]) for s in lines if s.startswith("CITY READY ")]
        proof, = [json.loads(s[15:]) for s in lines if s.startswith("CITY WALK PASS ")]
        require(ready["storage"]==expected, "partial storage register at "+key)
        for item in ("rooms","regions","storage"):
            proof[item] = ready[item]
        runs.append(proof)
        rule = city_credentials.route(plan)
        if not rule:
            continue
        denied = f"CITY {key} pass=false locked=true open=false"
        allowed = f"CITY {key} pass=true locked=false open=false"
        source = rule["source"]+"/"+rule["fixture"]
        target = key+"/"+rule["portal"]
        request = f'CITY credential credential/{plan["condition"]} from={source} target={target} '
        # The original practice assignment reports the issued pass in
        # Operations. Other walks report each source/fixture pair directly.
        if (source,target,plan["condition"])==("main_1785/till","main_1787/shop","main_1787_service"):
            request = "CITY assignment puas_downtown/coil_plans In progress Plans copied   0/2"
        opened = "CITY door "+rule["portal"]+" open=true "
        require(text.count(request)==1 and 0 < text.find(denied) < text.find(request) < text.find(allowed)
                < text.find(opened), "incomplete physical credential route at "+key)
        admissions[key] = dict(issuer=source, target=target, condition=plan["condition"], metres=proof["metres"])
    require(runs and all(len({r[k] for r in runs})==1 for k in ("regions","nav_polygons","rooms","storage")),
            "routes used different districts")
    totals = {k:sum(r[k] for r in runs) for k in ("checks","metres","storage_views","door_transitions")}
    totals["metres"] = round(totals["metres"],2)
    totals.update({k:runs[0][k] for k in ("rooms","storage","regions","nav_polygons")})
    return dict(totals, walked=len(runs), closed_starts=len(keys)-len(runs), credentials=admissions)


def references(work):
    """Include the companion runtime assets outside the standard transcript set."""
    register, programs_ = programs(work)
    paths = [work/"district_input.json", work/study.DATA/"lots.json"]
    paths += [work/study.DATA/"programs"/(key+".json") for key in programs_]
    for key in register["properties"]:
        paths.extend((work/".godot/imported").glob(key+".glb-*.scn"))
        paths.extend(work/"addons/peds/examples"/("puas_city_"+key+suffix) for suffix in (".res",".res.json"))
    paths.extend((work/study.LOT/"baked").glob("*_plan.res"))
    if read(paths[0])["mode"]=="skyline":
        folder = work/".godot/puas-skyline"
        paths += [folder/"index.json"] + [folder/(key+".scn") for key in register["properties"]]
    return {str(p.relative_to(work)):file_digest(p) for p in paths}


def walk(work, count, jobs):
    options = read(work/"district_input.json")
    keys = programs(work)[0]["properties"]
    require(options.get("review_only") is True and keys==options["properties"] and len(keys)==count,
            "unexpected private study size or register")
    before = site_routes.inputs(work)
    assets = references(work)
    # Allow the whole register to take longer than a single site study.
    # Keep route_suite's independent per-player deadline and exit checks.
    then = time.monotonic()
    command = [sys.executable,"-m","tools.architecture.puas.route_suite","--jobs",str(jobs),*keys]
    with (work/"routes.log").open("w") as out:
        subprocess.run(command,cwd=work,stdout=out,stderr=subprocess.STDOUT,check=True,
                       timeout=max(600,180*ceil(len(keys)/jobs)))
    measured = site_routes.measure(work)
    require(before == measured["inputs"], "trial changed during walks")
    write(work/site_routes.RECEIPT,measured)
    site_routes.verify(work)
    report = evidence(work,keys)
    print("Routes measured in",round(time.monotonic()-then,2),"s",report,flush=True)
    checks = dict(clearance=approaches.audit(work), barriers=city_barriers.audit(work))
    if report["credentials"]:
        checks["signals"] = approaches.audit(work,interruptions=True)
        require(set(checks["signals"]["properties"])==set(report["credentials"]),"reader coverage mismatch")
    require(references(work)==assets and site_routes.verify(work)==measured,"study changed during diagnostics")
    write(work/"district_result.json",dict(options, report=report, tests=checks, assets=assets,
                                           receipt=file_digest(work/site_routes.RECEIPT)))
    print("PRIVATE DISTRICT PASS",count,options["mode"],flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("studies",type=Path,nargs="*")
    parser.add_argument("--count",type=int,required=True)
    parser.add_argument("--mode",choices=["resident","interior","skyline"],default="resident")
    parser.add_argument("--jobs",type=int,default=2)
    parser.add_argument("--walk",type=Path)
    parser.add_argument("--build-only",action="store_true")
    args = parser.parse_args()
    require(args.jobs>0 and args.count>0,"positive size and concurrency required")
    if args.walk:
        require(not args.studies and not args.build_only,"one existing district required")
        work = private(args.walk)
    else:
        require(args.studies,"supply explicit studies")
        work = prepare(args.studies,args.count,args.mode)
        build(work)
    if not args.build_only:
        walk(work,args.count,args.jobs)


if __name__ == "__main__":
    main()
