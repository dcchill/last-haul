"""Walk every installed entrance and retain one consistent set of transcripts.

Run the gameplay work independently of the GPU timings. Use --write after
the stage and all navigation and contact resources have been regenerated.
"""
import argparse
import json
import re
from pathlib import Path
import shutil
import sys
import tempfile

from . import city_check, city_qualification as check, city_study, site_routes
from .plan import ROOT, require


def suite(label,folder,*options):
    # Each child has its own 360 s watchdog. Let the full suite scale with
    # the number of sequential batches, including the three shared routes.
    batches=1
    if label=="sites":
        jobs=int(options[options.index("--jobs")+1])
        batches=(len(city_check.installed())+3+jobs-1)//jobs
    text=city_study.invoke(ROOT,str((folder/label).relative_to(ROOT)),[
        sys.executable,"-m","tools.architecture.puas.route_suite",*options],
        timeout=600+360*(batches-1))
    lines=text.splitlines()
    require(lines[-1].startswith("CITY SUITE PASS "),"missing completion "+label)
    output=Path(lines[0]).resolve()
    require(output.parent==ROOT/".godot" and output.name.startswith("city-routes-"),"unsafe transcript path")
    print(label,lines[-1],flush=True)
    return output


def validate_return(key,body,sites):
    lines=body.splitlines()
    ready,=check.records(lines,"READY")
    result,=check.records(lines,"WALK PASS")
    marker,=[line for line in lines if line.startswith("CITY cycle "+key+" ")]
    require(ready["id"]==result["id"]==key and ready["polygons"]==result["nav_polygons"]>0
            and ready["buildings"]==len(sites) and result["checks"]>0 and result["door_transitions"]>=2
            and result["storage_views"]==2*len(sites[key]["searches"])+1 and result["metres"]>0
            and re.search(r"resident=[1-9][0-9]*/0/[1-9][0-9]* ",marker)
            and any(" reopened="+s["id"]+" " in marker for s in sites[key]["searches"])
            and marker.endswith("locked=false closed=true")
            and not any(line.startswith(("ERROR:","SCRIPT ERROR:","WARNING:")) for line in lines),
            "unverified unload, readmission or storage return "+key)


def run(jobs,write=False):
    work=Path(tempfile.mkdtemp(dir=ROOT/".godot",prefix="puas-playtest-"))
    print(work,flush=True)
    before=site_routes.inputs(ROOT)
    require(jobs>0,"expected positive concurrency")
    plans=city_check.installed()
    sites={p["id"]:p for p in plans}
    require(set(sites)==set(json.loads((ROOT/city_study.DATA/"stage.json").read_text())["properties"]),
            "changed test register")
    main=suite("sites",work,"--jobs",str(jobs),"--mission","--traverse")
    stream=suite("return",work,"--jobs",str(min(2,jobs)),"--cycle")
    restart=suite("reload",work,"--reentry")
    paths={k+".txt":main/(k+".txt") for k in [*sites,"main_east","main_west","coil_mission"]}
    for key,name in (("main_1801","deane"),("main_1787","franklin")):
        src=stream/(key+".txt")
        validate_return(key,src.read_text(),sites)
        paths["profiling/"+name+"_repeat.txt"]=src
    replay=restart/"coil_reentry.txt"
    require("CITY reentry second teardown clean" in replay.read_text(),"teardown not verified")
    paths["profiling/coil_reentry.txt"]=replay
    for tier in ("off","low","detail"):
        result=suite(tier,work,"--conditions","--tier","puas-"+tier)
        paths["weather/"+tier+".txt"]=result/"main_conditions.txt"
    dest=work/"runtime"
    for rel,source in paths.items():
        (dest/rel).parent.mkdir(parents=True,exist_ok=True)
        shutil.copyfile(source,dest/rel)
    original=check.RUN
    try:
        check.RUN=dest
        evidence=check.gameplay(plans)
    finally:
        check.RUN=original
    require(before==site_routes.inputs(ROOT),"deployment changed between checks")
    report=dest/"deployment.json"
    report.write_text(json.dumps(dict(inputs=before,**evidence,
        logs={key:city_check.file_digest(dest/key) for key in paths}),indent=2)+"\n")
    if write:
        for rel in [*paths,report.name]:
            (original/rel).parent.mkdir(parents=True,exist_ok=True)
            shutil.copyfile(dest/rel,original/rel)
        require(check.gameplay(plans)==evidence,"published gameplay measurements changed")
    print(len(plans),"sites",evidence["checks"],"checks",evidence["walked_m"],"m",evidence["refused"],
          "rejected starts",flush=True)


if __name__=="__main__":
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--jobs",default=2,type=int)
    cli.add_argument("--write",action="store_true")
    opts=cli.parse_args()
    run(opts.jobs,opts.write)
