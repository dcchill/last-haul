"""Prepare an explicit addition to a tested review deployment in a private project.

Run in the survey interpreter. Put each tenancy brief in a named JSON file.
--prepare validates the previous review and freezes the combined inputs.
--build imports, bakes and verifies in isolation. --install publishes the new
review scene only. No operation in this module grants production credit.
"""
import argparse
from collections import Counter
from pathlib import Path
from importlib import import_module
import shutil
import sys
import tempfile
from . import city_study as study, city_check as checks, city_wallfit, sight_clearance, district_trial, site_frame, site_program, review
from . import city_sample
from .district_trial import read, write, private
from .plan import ROOT, require

BOOK = checks.DOCS/"downtown"
REGISTER = study.DATA/"stage.json"


def prior(stage):
    size=len(stage["properties"])
    path=BOOK/f"pilot-{size}.json"
    r=read(path)
    require(r["schema"]=="puas-pilot-evidence/1" and r["lots"]==size and
            r["registry"]==checks.file_digest(ROOT/REGISTER) and r["survey"]==checks.file_digest(ROOT/study.DATA/"lots.json")
            and r["terrain"]==checks.file_digest(ROOT/study.LOT.parent/"streets.scn")
            and r["nav"]==checks.file_digest(ROOT/study.LOT/"baked/routes.res"),"different prior deployment")
    for key,stamp in r["evidence"].items():
        require(checks.file_digest(ROOT/key)==stamp,"prior evidence has changed "+key)
    for name,row in r["routes"].items():
        require(checks.file_digest(checks.DOCS/"runtime"/(name+".txt"))==row["sha256"],"changed route "+name)
    return checks.file_digest(path)


def select(plans, rows, allowed, reserve):
    require(rows and len(plans)+len(rows)<=200,"empty or oversized batch")
    names={p["id"] for p in plans}
    seeds={p["seed"] for p in plans}
    parcels={p["parcel_id"] for p in plans}
    titles={p["title"].casefold() for p in plans}
    totals=Counter(p["access"] for p in plans)
    addition=Counter()
    for r in rows:
        b=r["brief"]
        q=r["frame"]["proposal"]
        key=b["id"]
        require(key not in names and key not in study.TRIALS and b["parcel"] not in parcels
                and b["title"].casefold() not in titles and b["seed"] not in seeds,
                "repeated tenancy, parcel, title or seed "+key)
        require(r["family"] in allowed and r["family"]==q["family"],"unqualified family "+r["family"])
        require((q["proposed_access"]=="conditional")==("credential" in b),"credential mismatch "+key)
        names.add(key)
        parcels.add(b["parcel"])
        titles.add(b["title"].casefold())
        seeds.add(b["seed"])
        addition[q["proposed_access"]]+=1
    require(not (totals+addition-Counter(review.CITY)), "batch would exceed remaining quota")
    if len(plans)==20:
        require(totals==addition==review.PILOT and {r["brief"]["parcel"] for r in rows}==set(reserve)
                and all(r["frame"]["proposal"]["group"]==site_frame.GROUP for r in rows),
                "requires the complete independent group on its frozen lots")
    else:
        require(len(plans)>=40,"incomplete prior pilot")
    return {r["brief"]["id"]:r for r in rows}


def preview(record):
    """Run the authored plan checks before sending a combined group to Blender."""
    from copy import deepcopy
    row=deepcopy(record)
    module=import_module("."+site_program.FAMILIES[row["family"]],__package__)
    p=module.program(row["frame"],row["brief"])
    site_program.validate_fit(p,record["frame"],record["brief"])
    view_set=p.get("views") or module.views(deepcopy(p))
    site_program.check_views(p,view_set)
    city_wallfit.check(p)
    sight_clearance.check(p)
    checks.interaction_plan(p)
    return p


def preflight(files,survey):
    """Collect all plan errors in one round. No registration or fixture insertion."""
    rows=[]
    failures={}
    for path in files:
        try:
            row=site_program.record(read(path),survey)
            plan=preview(row)
            stations=[f["id"] for f in plan["fixtures"] if "terminal" in f or f["id"]=="till"]
            print(plan["id"],plan["parcel_id"],plan["access"],len(plan["floors"]),"floors,",
                  sum(r["reachable"] for r in plan["rooms"]),"rooms, terminals",stations,flush=True)
            rows.append((row,plan))
        except (ValueError,TypeError,KeyError,IndexError) as exc:
            failures[str(path)]=str(exc)
            print("Rejected",path,exc,flush=True)
    require(not failures,f"{len(failures)} failed site programs")
    return rows


def check_window(rows, installed, window, street=""):
    if window or street:
        pending=city_sample.pending_sites(city_sample.proposed(),installed,window,street)
        parcels=[row["brief"]["parcel"] for row in rows]
        require(len(parcels)==len(pending) and set(parcels)==pending,
                "batch differs from requested proposal window")


def prepare(files, *, window="", street=""):
    stage,existing=district_trial.programs(ROOT)
    ref=prior(stage)
    decision=read(BOOK/f"admit-{len(stage['properties'])}.json")
    require(decision["evidence"]==ref and decision["decision"]=="continue_review","open review")
    survey=site_frame.SiteFrames()
    rows,new_plans=zip(*preflight(files,survey))
    plans=checks.installed()
    check_window(rows,{p["parcel_id"] for p in plans},window,street)
    checks.validate_stations([*plans,*new_plans])
    _,district=city_sample.windows([*plans,*new_plans],city_sample.proposed())
    findings=district["findings"] if district else review.audit([*plans,*new_plans])["warnings"]
    for finding in findings:
        print("Review",finding,flush=True)
    records=select(plans,rows,decision["families"],site_frame.load_cary() if len(plans)==20 else ())
    keys=[*stage["properties"],*records]
    work=study.prepare(keys,programs=records)
    for key in stage["properties"]:
        district_trial._copy(ROOT,work,key)
    new=read(work/REGISTER)
    write(work/REGISTER,dict(new,programs=[*existing,*records]))
    write(work/"addition.json",dict(stage=stage,prior=ref,properties=keys,added=list(records)))
    write(work/"district_input.json",dict(mode="resident",properties=keys,review_only=True))
    return work


def validate_inputs(work):
    record=read(work/"addition.json")
    stage,keys=district_trial.programs(work)
    base=record["stage"]
    require(base==read(ROOT/REGISTER) and prior(base)==record["prior"] and
            stage["properties"]==record["properties"]==base["properties"]+record["added"]
            and keys==base.get("programs",[])+record["added"],"changed batch or prior register")
    return record


def build(work,jobs):
    validate_inputs(work)
    print(study.invoke(work,"compile",[sys.executable,"-m","tools.architecture.puas.city_compile",
                 "--changed","--jobs",str(jobs)]).splitlines()[-1],flush=True)
    district_trial.build(work)
    cmd="from tools.architecture.puas import city_check as c, city_sample as s; p=c.installed(); "
    cmd+='sections,d=s.windows(p,s.proposed()); print([(k,a["counts"],a["warnings"]) for k,_,a,_ in sections],d)'
    print(study.invoke(work,"audit",[sys.executable,"-c",cmd]),flush=True)
    write(work/"built.json",fingerprints(work))


def outputs(work):
    reg=read(work/REGISTER)
    yield study.DATA/"lots.json"
    for k in reg["programs"]:
        yield study.DATA/"programs"/(k+".json")
    for k in reg["properties"]:
        for suffix in (".json",".glb",".glb.import",".assembly.json"):
            yield study.LOT/(k+suffix)
        for suffix in (".res",".res.json"):
            yield Path("addons/peds/examples")/("puas_city_"+k+suffix)
        for path in sorted((work/".godot/imported").glob(k+".glb-*")):
            yield path.relative_to(work)
    for path in sorted((work/study.LOT/"baked").rglob("*")):
        if path.is_file() and path.suffix in (".scn",".res"):
            yield path.relative_to(work)
    yield REGISTER


def fingerprints(work):
    out={}
    for rel in outputs(work):
        require((work/rel).resolve().is_relative_to(work),"non-local staged output")
        out[str(rel)]=checks.file_digest(work/rel)
    return out


def publish(work):
    record=validate_inputs(work)
    files=fingerprints(work)
    require(files==read(work/"built.json"),"changed models, terrain or stage after verification")
    for k in record["stage"]["properties"]:
        old=read(ROOT/study.LOT/(k+".json"))
        new=read(work/study.LOT/(k+".json"))
        require(old==new,"prior tenancy or authored edits changed "+k)
    install_verified(work,files)


def install_verified(work,files):
    """Commit a verified review tree with rollback on any failed check."""
    for k in read(work/REGISTER)["properties"]:
        for name,stamp in read(work/study.LOT/(k+".assembly.json"))["inputs"].items():
            if not Path(name).is_relative_to(study.DATA/"programs"):
                require(checks.file_digest(ROOT/name)==stamp,"changed source "+name)
    for path in (work/"scripts/world/puas").glob("*.gd*"):
        require(checks.file_digest(ROOT/path.relative_to(work))==checks.file_digest(path),"changed script "+path.name)
    backup=Path(tempfile.mkdtemp(prefix="puas-previous-",dir=ROOT/".godot"))
    print("Backup",backup,flush=True)
    changed=[]
    try:
        for name,stamp in files.items():
            target=ROOT/name
            require(target.resolve().is_relative_to(ROOT) and not target.is_symlink(),"unsafe output")
            if target.exists():
                if checks.file_digest(target)==stamp:
                    continue
                (backup/name).parent.mkdir(exist_ok=True,parents=True)
                shutil.copyfile(target,backup/name)
            target.parent.mkdir(exist_ok=True,parents=True)
            changed.append(name)
            shutil.copyfile(work/name,target)
            require(checks.file_digest(target)==stamp,"incomplete copy "+name)
        print(study.invoke(ROOT,".godot/new-review",[sys.executable,"-m","tools.architecture.puas.city_check"]))
    except BaseException:
        for name in reversed(changed):
            if (backup/name).exists():
                shutil.copyfile(backup/name,ROOT/name)
            else:
                (ROOT/name).unlink(missing_ok=True)
        raise
    write(backup/"changed.json",changed)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    mode=parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--check",type=Path,nargs="+",help="Inspect individual site programs without staging")
    mode.add_argument("--prepare",type=Path,nargs="+")
    mode.add_argument("--build",type=private)
    mode.add_argument("--install",type=private)
    parser.add_argument("--jobs",type=int,default=4)
    parser.add_argument("--window",default="",help="Require all remaining lots in this proposal group")
    parser.add_argument("--street",default="",help="Restrict --window to a named street")
    args=parser.parse_args()
    if (args.street and not args.window) or (args.window and not (args.check or args.prepare)):
        parser.error("--street requires --window with --check or --prepare")
    if args.check:
        rows=preflight(args.check,site_frame.SiteFrames())
        if args.window:
            check_window([r for r,_ in rows],{p["parcel_id"] for p in checks.installed()},
                         args.window,args.street)
    elif args.prepare:
        prepare(args.prepare,window=args.window,street=args.street)
    elif args.build:
        build(args.build,args.jobs)
    else:
        publish(args.install)
