"""Test both directions of every closed street opening on the installed stage."""
import argparse
import json
from pathlib import Path
from tempfile import TemporaryDirectory
from . import city_check, route_suite
from .city_study import invoke
from .plan import ROOT, require

REPORT=city_check.DOCS/"downtown/barriers.json"


def audit(work=ROOT):
    stage=json.loads((work/route_suite.STAGE.relative_to(ROOT)).read_text())
    models=work/route_suite.LOTS.relative_to(ROOT)
    plans=[json.loads((models/(name+".json")).read_text()) for name in stage["properties"]]
    start=next(p["id"] for p in plans if p["access"] in ("full","partial"))
    target=work/".godot"
    with TemporaryDirectory(dir=target) as folder:
        engine,env=route_suite.engine(Path(folder)/"profile")
        call=engine+["--headless","--path",str(work),"--fixed-fps","60","--audio-driver","Dummy",
                     route_suite.SCENE,"--","city-test","puas-detail","city-stream","city-barriers","city-start="+start]
        out=invoke(work,".godot/puas-barriers",call,env)
    _,banner,body=out.partition("Godot Engine")
    require(banner and not any(s.startswith(("ERROR:","SCRIPT ERROR:")) for s in body.splitlines()),
            "engine diagnostics in .godot/puas-barriers.log")
    report,=[json.loads(s.removeprefix("CITY barriers ")) for s in body.splitlines() if s.startswith("CITY barriers ")]
    require(not report["failed"] and set(report["coverage"])==set(stage["properties"]),"exterior leaks or missing site")
    report["nav"]=city_check.file_digest(models/"baked/routes.res")
    report["probe"]=city_check.file_digest(work/"scripts/world/puas/city_barriers.gd")
    for p in plans:
        row=report["coverage"][p["id"]]
        n=sum(o["a"]=="exterior" and o["state"]!="open" for o in p["openings"])
        require(n>0 and row==dict(openings=n,rays=18*n),"incomplete barrier test "+p["id"])
        row["assembly"]=city_check.file_digest(models/(p["id"]+".assembly.json"))
    print(len(plans),"properties,",sum(r["rays"] for r in report["coverage"].values()),"barrier rays")
    return report


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write",action="store_true")
    options=parser.parse_args()
    result=audit()
    if options.write:
        REPORT.write_text(json.dumps(result,indent=2)+"\n")
    else:
        require(REPORT.exists() and json.loads(REPORT.read_text())==result,"stale barrier proof")
