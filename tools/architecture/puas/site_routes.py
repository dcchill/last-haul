"""Bind the tested trial scene and every route transcript to one measured suite."""
import json
from math import isfinite
from pathlib import Path
import re
import sys

from .city_check import file_digest
from .city_study import LOT, DATA, TOOLS, invoke
from .plan import require
from .site_program import valid_id


RECEIPT="route_measurements.json"


def inputs(work):
    paths=[DATA/"stage.json",DATA/"issuers.json",LOT/"baked/routes.res",LOT.parent/"streets.scn",TOOLS/"route_suite.py"]
    stage=json.loads((work/paths[0]).read_text())
    ids=stage["properties"]
    require(ids and all(valid_id(k) for k in ids) and len(ids)==len(set(ids)),"invalid measured property set")
    for key in ids:
        paths.extend(LOT/(key+suffix) for suffix in (".json",".glb",".assembly.json"))
    for folder,pattern in (("scripts/world/puas","*.gd"),(LOT/"baked/contacts","*.res"),
                           (LOT/"baked/supports","*.scn")):
        paths.extend(s.relative_to(work) for s in sorted((work/folder).glob(pattern)))
    return {str(p):file_digest(work/p) for p in paths}


def transcript(key,body,plan,count):
    """Check each individual route independently of the aggregate banner."""
    lines=body.splitlines()
    require(lines and lines[0].startswith("Godot Engine v4."),"no engine run for "+key)
    errors=[s for s in lines if s.startswith(("ERROR:", "WARNING:", "SCRIPT ERROR:"))]
    ready=[json.loads(s[11:]) for s in lines if s.startswith("CITY READY ")]
    passed=[json.loads(s[15:]) for s in lines if s.startswith("CITY WALK PASS ")]
    if plan["access"]=="inaccessible":
        require(not ready and not passed and errors==["ERROR: Downtown review rejected. Unknown insertion "+key],
                "unverified closed trial "+key)
        return key+" sealed insertion rejected"
    require(not errors and len(ready)==len(passed)==1,"missing or duplicate route "+key)
    r,p=ready[0],passed[0]
    doors=sum(o["state"] in ("operable","conditional") for o in plan["openings"])
    require(r["id"]==p["id"]==key and r["buildings"]==count and r["polygons"]==p["nav_polygons"]>0 and
            type(p["checks"]) is int and p["checks"]>0 and 0<p["metres"] and isfinite(p["metres"]) and
            p["storage_views"]==2*len(plan["searches"]) and p["door_transitions"]>=2*doors,
            "incomplete movement or interaction evidence "+key)
    return f'{key} {p["checks"]} checks {p["metres"]} m'


def measure(work):
    log=work/"routes.log"
    lines=log.read_text().splitlines()
    require(lines and not log.is_symlink(),"missing local route suite")
    folder=Path(lines[0])
    require(folder.parent==work/".godot" and folder.resolve()==folder and
            re.fullmatch("city-routes-[a-z0-9_]+",folder.name),"non-local route evidence")
    keys=json.loads((work/DATA/"stage.json").read_text())["properties"]
    require(lines[-1]==f"CITY SUITE PASS {len(keys)} puas-detail" and
            {p.name for p in folder.glob("*.txt")}=={key+".txt" for key in keys},
            "incomplete trial transcript set")
    traces={}
    for key in keys:
        f=folder/(key+".txt")
        plan=json.loads((work/LOT/(key+".json")).read_text())
        require(not f.is_symlink() and plan["id"]==key,"invalid trial binding "+key)
        summary=transcript(key,f.read_text(),plan,len(keys))
        require(lines.count(summary)==1,"suite disagrees with route "+key)
        traces[key]=file_digest(f)
    return dict(schema="puas-route-study/1",inputs=inputs(work),suite=file_digest(log),logs=traces)


def run(work,jobs):
    before=inputs(work)
    stage=json.loads((work/DATA/"stage.json").read_text())
    print(invoke(work,"routes",[sys.executable,"-m","tools.architecture.puas.route_suite",
                                "--jobs",str(jobs), *stage["properties"]]),flush=True)
    current=measure(work)
    require(current["inputs"]==before,"trial moved during route measurement")
    (work/RECEIPT).write_text(json.dumps(current,indent=2)+"\n")


def verify(work):
    receipt=work/RECEIPT
    require(receipt.is_file() and not receipt.is_symlink(),"missing route evidence, use site_trial --walk")
    current=measure(work)
    require(json.loads(receipt.read_text())==current,"trial geometry, code or player evidence changed")
    return current
