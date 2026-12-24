"""Rebuild an occupied review block after changing its shared fittings.

Use --prepare before editing the sources inside the private project. Run
--build, inspect and walk the affected block, then transfer the reviewed
source edits to the working tree. --install checks the complete dependency
set before copying any generated files. Repeat all district gates afterward.
"""
import argparse
import sys

from . import city_batch as batch, district_trial, city_study as study
from .district_trial import read, write, private
from .plan import ROOT, require


def verify_fit(old, new):
    """Allow fitting changes and raising a fixed window sill below its existing head."""
    permitted={"fixtures","joinery","notices","searches","views","lamps"}
    def retained(plan):
        return {k:v for k,v in plan.items() if k not in permitted and k!="openings"}
    before, after = old.get("openings", []), new.get("openings", [])
    require(len(before)==len(after), "changed aperture count "+old["id"])
    for a,b in zip(before,after):
        if a==b:
            continue
        require(a["kind"]=="window" and a["state"]=="glazed" and a["a"]=="exterior"
                and a["at"][1]<b["at"][1] and b["height"]>0
                and abs(a["at"][1]+a["height"]-b["at"][1]-b["height"])<1e-6
                and dict(a,at=[a["at"][0],b["at"][1],a["at"][2]],height=b["height"])==b,
                "only a higher fixed sill is supported "+old["id"])
    def handles(plan):
        return [{k:v for k,v in item.items() if k not in ("at","stand","yaw")}
                for item in plan["searches"]]
    require(retained(old)==retained(new),"changed architecture, identity or access "+old["id"])
    require(handles(old)==handles(new),"changed saved search references "+old["id"])


def changes(work):
    stage, keys=district_trial.programs(ROOT)
    require(stage==read(work/batch.REGISTER),"different installed review register")
    for key in keys:
        rel=study.DATA/"programs"/(key+".json")
        require(read(work/rel)==read(ROOT/rel),"changed lease "+key)
    result=[]
    for key in stage["properties"]:
        rel=study.LOT/(key+".json")
        old,new=read(ROOT/rel),read(work/rel)
        verify_fit(old,new)
        if old!=new:
            result.append(key)
    return result


def build(work,jobs):
    print(study.invoke(work,"compile",[sys.executable,"-m","tools.architecture.puas.city_compile",
          "--changed","--jobs",str(jobs)]).splitlines()[-1],flush=True)
    changed=changes(work)
    district_trial.build(work)
    write(work/"refit.json",dict(affected=changed,files=batch.fingerprints(work)))
    print("Changed fittings",changed)


def install(work):
    changed=changes(work)
    files=batch.fingerprints(work)
    require(read(work/"refit.json")==dict(affected=changed,files=files),"stale refit")
    print(study.invoke(work,"refit-verify",[sys.executable,"-m","tools.architecture.puas.city_check"]))
    require(batch.fingerprints(work)==files,"refit changed during validation")
    batch.install_verified(work,files)


if __name__=="__main__":
    cli=argparse.ArgumentParser(description=__doc__)
    modes=cli.add_mutually_exclusive_group(required=True)
    modes.add_argument("--prepare",action="store_true")
    modes.add_argument("--build",type=private)
    modes.add_argument("--install",type=private)
    cli.add_argument("--jobs",type=int,default=2)
    args=cli.parse_args()
    if args.prepare:
        district_trial.prepare([],len(read(ROOT/batch.REGISTER)["properties"]))
    elif args.build:
        build(args.build,args.jobs)
    else:
        install(args.install)
