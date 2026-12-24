"""Build explicit new site programs in a private project with the survey interpreter.

python -m tools.architecture.puas.site_trial brief.json [brief2.json ...]
python -m tools.architecture.puas.site_trial --walk .godot/puas-study-...
python -m tools.architecture.puas.site_trial --render .godot/puas-study-...
Use --walk to repeat movements for a prior build and --render to refresh all matched views. Use --publish only
after inspection. The register, compiled models and user profile stay private.
"""
import argparse
import json
from pathlib import Path
import shutil
import sys
from . import city_barriers, city_study as study, site_program, site_frame, site_routes
from .city_check import file_digest, DOCS
from .plan import require, ROOT


def companions_for(keys, placements):
    """Retain surveyed neighbors that share a revised lease line with an issuer."""
    by_name = {r["id"]:r for r in placements}
    by_lot = {r["parcel"]:r["id"] for r in placements}
    pending = list(dict.fromkeys(keys))
    for key in pending:
        for row in by_name.get(key,{}).get("neighbors",[]):
            if row["revised"] and row["original_projection"]:
                neighbor = by_lot[row["osm_id"]]
                if neighbor not in pending:
                    pending.append(neighbor)
    return pending


def commission(briefs, survey):
    require(briefs, "empty trial")
    rows = {}
    companions = []
    parcels = set()
    for brief in briefs:
        doc = site_program.record(brief, survey)
        key, frame = brief["id"], doc["frame"]
        require(key not in rows and key not in study.city_compile.RECIPES
                and key not in study.TRIALS and brief["parcel"] not in parcels,
                "duplicate trial or existing tenancy " + key)
        require(frame["proposal"]["group"] not in ("Main at 18th","Cary at 13th"),
                "use independent sites outside both pilot groups")
        rows[key] = doc
        parcels.add(brief["parcel"])
        access = frame["proposal"]["proposed_access"]
        if access=="conditional":
            companions.append(brief["credential"]["source"])
        else:
            require("credential" not in brief, "credential on uncontrolled program")
    if all(r["frame"]["proposal"]["proposed_access"]=="inaccessible" for r in rows.values()):
        companions.append("main_1791")
    placements = json.loads((ROOT/study.DATA/"lots.json").read_text())["placements"]
    keys = companions_for([*rows,*companions],placements)
    require(set(keys)-set(rows)<=study.city_compile.RECIPES.keys(), "unknown companion")
    return keys,rows


def private(work):
    require(work.parent==ROOT/".godot" and work.name.startswith("puas-study-"),
            "expected the project path printed by site_trial")
    stage = json.loads((work/study.DATA/"stage.json").read_text())
    require(stage["review_only"] is True and stage["stage"]=="exemplar"
            and stage.get("programs") and set(stage["programs"])<=set(stage["properties"]),
            "not a registered survey trial")
    return stage


def build(briefs, jobs=2):
    keys,rows = commission(briefs,site_frame.SiteFrames())
    work = study.prepare(keys, programs=rows)
    print(study.invoke(work,"compile",[sys.executable,"-m","tools.architecture.puas.city_compile",
                                       "--changed","--jobs",str(jobs)]).splitlines()[-1],flush=True)
    print(study.invoke(work,"placement",[sys.executable,"-m","tools.architecture.puas.lots","--write"]),flush=True)
    study.run_engine(work,keys[0],"bake")
    print(study.invoke(work,"verify",[sys.executable,"-m","tools.architecture.puas.city_check"]),flush=True)
    site_routes.run(work,jobs)
    city_barriers.audit(work)
    return work


def verify(work):
    stage = private(work)
    rows = {}
    survey = site_frame.SiteFrames()
    for key in stage["programs"]:
        require(site_program.valid_id(key), "invalid trial identifier")
        path = work/study.DATA/"programs"/(key+".json")
        row = json.loads(path.read_text())
        require(row==site_program.record(site_program.original(row),survey),"survey frame moved " + key)
        rows[key]=row
    require(commission([r["brief"] for r in rows.values()],survey)[0]==stage["properties"],
            "mismatched trial register")
    for key in stage["properties"]:
        receipt=json.loads((work/study.LOT/(key+".assembly.json")).read_text())
        for label, stamp in receipt["inputs"].items():
            require(stamp==file_digest(work/label), "stale trial " + label)
            if not Path(label).is_relative_to(study.DATA/"programs"):
                require(stamp==file_digest(ROOT/label),"regenerate trial from current source " + label)
    for folder in ("scripts/world/puas",):
        for name in ("plates.gd","city.gd","city_runtime.gd","city_finish.gd","city_furnish.gd"):
            require(file_digest(ROOT/folder/name)==file_digest(work/folder/name),"outdated "+name)
    print(study.invoke(work,"verify",[sys.executable,"-m","tools.architecture.puas.city_check"]),flush=True)
    return rows


def inspect(work, render=False, publish=False):
    rows = verify(work)
    evidence = site_routes.verify(work)
    if render:
        for key in rows:
            for mode in ("day","night","fog"):
                study.run_engine(work,key,mode)
                shutil.copyfile(work/(mode+".log"),work/(key+"-"+mode+".log"))
    source = """from tools.architecture.puas import city_check as c,city_evidence as e,city_compile
import json
e.FOLDER=c.ROOT/'temp/review'
plans=c.installed()
e.lots(plans)
print(json.dumps({p["id"]:e.plates(p,plans,study=True) for p in plans if p["id"] in city_compile.stage()["programs"]}))"""
    shots=json.loads(study.invoke(work,"photos",[sys.executable,"-c",source]))
    barriers=city_barriers.audit(work)
    require(evidence==site_routes.verify(work),"trial changed during review")
    routes=(work/"routes.log").read_text().splitlines()
    logs=Path(routes[0])
    require(logs.is_relative_to(work/".godot"), "non-local route evidence")
    for key,row in rows.items():
        count=sum(len(v) for v in shots[key]["modes"].values())
        print(key,count,"verified cameras",flush=True)
        if publish:
            dest=DOCS/"studies"/key
            dest.mkdir(exist_ok=True,parents=True)
            shutil.copytree(work/"temp/review"/key,dest,dirs_exist_ok=True)
            for key_id,stamp in evidence["logs"].items():
                log = logs/(key_id+".txt")
                shutil.copyfile(log,dest/log.name)
                require(file_digest(dest/log.name)==stamp,"route log changed during publication")

            report=dict(schema="puas-program-study/1",review_only=True,production_credit=0,
                        brief=row["brief"],frame_sha256=row["frame_sha256"],
                        views=shots[key],routes=routes[1:],measurements=evidence,barriers=barriers)
            (dest/"study.json").write_text(json.dumps(report,indent=2,ensure_ascii=False)+"\n")


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("brief",type=Path,nargs="*")
    parser.add_argument("--jobs",type=int,default=2)
    phase=parser.add_mutually_exclusive_group()
    phase.add_argument("--walk",type=Path)
    phase.add_argument("--render",type=Path)
    phase.add_argument("--publish",type=Path)
    args=parser.parse_args()
    existing=args.walk or args.render or args.publish
    if bool(existing)==bool(args.brief):
        parser.error("provide briefs for a new project or one existing private trial for review")
    if args.walk:
        verify(args.walk.resolve())
        site_routes.run(args.walk.resolve(),args.jobs)
    elif existing:
        inspect(existing.resolve(),bool(args.render),bool(args.publish))
    else:
        build([json.loads(p.read_text()) for p in args.brief],args.jobs)
