"""Publish evidence for one isolated family study. Never copy it into the deployment."""
import argparse
import json
from pathlib import Path
import shutil
import sys
from .city_check import file_digest, DOCS
from .city_study import TRIALS, ROOT, LOT, DATA, TOOLS, invoke, run_engine, corner_dispatch
from .plan import require
from . import city_barriers

STUDIES=DOCS/"studies"


def product(work, name, render=False):
    require(name in TRIALS and work.parent==ROOT/".godot" and work.name.startswith("puas-study-"),
            "use the private project created by city_study")
    keys=json.loads((work/DATA/"stage.json").read_text())["properties"]
    require(keys[0]==name,"wrong study parcel")
    files=work/LOT
    receipt=json.loads((files/(name+".assembly.json")).read_text())
    model=files/(name+".glb")
    require(file_digest(model)==receipt["geometry_sha256"],"stale geometry")
    for path,value in receipt["inputs"].items():
        require(file_digest(work/path)==value,"stale study source "+path)
        if path==str(TOOLS/"city_compile.py"):
            compiler=(ROOT/path).read_text().replace("RECIPES = {\n",f"RECIPES = {{\n    {name!r}: {TRIALS[name]!r},\n")
            require(compiler==(work/path).read_text(),"trial compiler differs from registered extension")
        elif name in ("main_corner","main_packet") and path==str(TOOLS/"city_build.py"):
            require(corner_dispatch((ROOT/path).read_text(),name)==(work/path).read_text(),"wrong corner dispatcher")
        else:
            require(file_digest(ROOT/path)==value,"updated source "+path)
    placement=json.loads((work/DATA/"lots.json").read_text())
    require(not placement["unresolved"],"review lot conflicts")
    entry,=[r for r in placement["placements"] if r["id"]==name]
    walk,=[json.loads(s.removeprefix("CITY WALK PASS ")) for s in (work/"walk.log").read_text().splitlines()
           if s.startswith("CITY WALK PASS ")]
    require(walk["checks"] and walk["metres"]>0,"missing walk")
    if render:
        for mode in ("day","night","fog"):
            run_engine(work,name,mode)
    barrier=city_barriers.audit(work)
    # Recheck every pose against the private road, register, mesh, nav and survey.
    source="""from tools.architecture.puas import city_check as c, city_evidence as e
import json
e.FOLDER=c.ROOT/'temp/review'
plans=c.installed()
e.lots(plans)
print(json.dumps(e.plates(plans[0],plans,study=True)))"""
    views=json.loads(invoke(work,"photos",[sys.executable,"-c",source]))
    plan=json.loads((files/(name+".json")).read_text())
    evidence=dict(schema="puas-family-study/1",review_only=True,production_credit=0,
                  boundary=placement["boundary"],assembly=receipt["geometry_sha256"],plan=receipt["manifest_sha256"],
                  origin=plan["origin"],access=plan["access"],history=plan["history"],seed=plan["seed"],
                  lot=entry,companions=keys[1:],walk=walk,barriers=barrier,views=views)
    dest=STUDIES/name
    if render:
        dest.mkdir(parents=True,exist_ok=True)
        shutil.copytree(work/"temp/review"/name,dest,dirs_exist_ok=True)
        (dest/"study.json").write_text(json.dumps(evidence,indent=2,ensure_ascii=False)+"\n")
    require(json.loads((dest/"study.json").read_text())==evidence,"stale review")
    for mode,keys in views["modes"].items():
        for key in [*(k+".jpg" for k in keys),"frames.json"]:
            require(file_digest(dest/mode/key)==file_digest(work/"temp/review"/name/mode/key),
                    "published view changed "+key)
    print(name,entry["faces"],"triangles",sum(len(k) for k in views["modes"].values()),"captures",flush=True)


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("name",choices=sorted(TRIALS))
    p.add_argument("project",type=Path,help="Study path printed by city_study")
    p.add_argument("--render",action="store_true",help="Render and publish all three lighting modes")
    a=p.parse_args()
    product(a.project.resolve(),a.name,a.render)
