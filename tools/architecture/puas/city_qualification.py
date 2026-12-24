"""Cross-check one installed pilot's survey, visual and gameplay evidence.

Never changes admission. The assessment of the actual photographs and route
observations belongs in Qualification.md. Keep the first receipt for comparison
before replacing the installed register with the next group.
"""
import argparse
import json
from pathlib import Path
from . import city_check as city, city_sample, city_perf, city_barriers, site_routes
from .plan import ROOT, require

DOC=city.DOCS/"downtown"
RUN=city.DOCS/"runtime"


def records(lines,kind):
    prefix="CITY "+kind+" "
    return [json.loads(s[len(prefix):]) for s in lines if s.startswith(prefix)]


def route(name,body,plans,extra=False):
    if not extra:
        site_routes.transcript(name,body,plans[name],len(plans))
        if plans[name]["access"]=="inaccessible":
            return None
    lines=body.splitlines()
    require(not any(l.startswith(("ERROR:","SCRIPT ERROR:","WARNING:")) for l in lines),"route diagnostics "+name)
    info,=records(lines,"READY")
    result,=records(lines,"WALK PASS")
    require(info.get("rooms")==sum(r["reachable"] for p in plans.values() for r in p["rooms"])
            and info["storage"]==sum(len(p["searches"]) for p in plans.values())
            and info["buildings"]==len(plans) and info["regions"]>0
            and info["polygons"]==result["nav_polygons"]>0
            and result["checks"]>0 and result["metres"]>0,"wrong route deployment "+name)
    if extra:
        require(info["id"]=="main_1801","wrong circuit entry")
        if name=="coil_mission":
            require(result["id"]=="main_1787" and "CITY departure nearest=" in body
                    and "result=done" in body and "Recovered Plans copied   2/2" in body
                    and "CITY pursuit contact=" in body,"unfinished extraction")
        else:
            require(name in ("main_east","main_west") and
                    "CITY traverse "+name[5:]+" tiles=" in body, "missing traverse")
    else:
        for s in plans[name]["searches"]:
            require(sum(l.startswith(f"PUAS storage {name}/{s['id']} stacks=")
                        and l.endswith(" first and third person") for l in lines)==1,
                    "missing storage record "+name+"/"+s["id"])
        if plans[name]["condition"]:
            before=f"CITY {name} pass=false locked=true open=false"
            after=f"CITY {name} pass=true locked=false open=false"
            require(before in lines and after in lines and lines.index(before)<lines.index(after),
                    "missing access transition "+name)
    return {k:result[k] for k in ("checks","metres","storage_views","door_transitions","nav_polygons")}


def gameplay(plans):
    by_id={p["id"]:p for p in plans}
    extra=("main_west","main_east","coil_mission")
    proof={}
    for name in [*by_id,*extra]:
        path=RUN/(name+".txt")
        row=route(name,path.read_text(),by_id,name in extra)
        proof[name]=dict(sha256=city.file_digest(path),walk=row)
    walks=[r["walk"] for r in proof.values() if r["walk"]]
    require(len({r["nav_polygons"] for r in walks})==1,"different navigation in the route records")
    for tier in ("off","low","detail"):
        path=RUN/"weather"/(tier+".txt")
        lines=path.read_text().splitlines()
        result,=records(lines,"WALK PASS")
        require(result["voices"]==4 and result["checks"]>0 and
                any("CITY hearing open" in l and "response=heard footstep" in l for l in lines)
                and any("CITY hearing reclosed" in l and "response=idle" in l for l in lines),
                "missing audio transition "+tier)
    body=(RUN/"profiling/coil_reentry.txt").read_text()
    require("CITY reentry profile loaded" in body and "ticket renewed, replay refused" in body
            and all("CITY reentry "+which+" teardown clean" in body for which in ("first","second"))
            and "CITY reentry extractions=2 admissions=2" in body
            and len(records(body.splitlines(),"WALK PASS"))==2,"missing second admission")
    return dict(routes=proof,walked_m=round(sum(w["metres"] for w in walks),2),
                checks=sum(w["checks"] for w in walks),refused=len(proof)-len(walks))


def barriers(plans,nav):
    report=json.loads(city_barriers.REPORT.read_text())
    require(report["probe"]==city.file_digest(city.CODE/"city_barriers.gd") and report["nav"]==nav
            and not report["failed"] and set(report["coverage"])=={p["id"] for p in plans},
            "barriers refer to another deployment")
    total=0
    for p in plans:
        key=p["id"]
        count=sum(o["a"]=="exterior" and o["state"]!="open" for o in p["openings"])
        row=report["coverage"][key]
        require(count and row["rays"]==18*count and row["openings"]==count
                and row["assembly"]==city.file_digest(city.OUT/(key+".assembly.json")),
                "unproven assembly "+key)
        total+=row["rays"]
    return total


def receipt(series):
    plans=city.installed()
    sample=city_sample.verify()
    require(not sample.get("district",{}).get("findings") and not any(g["findings"] for g in sample["groups"]),
            "outstanding signature findings")
    manifest=[city_sample.RECORD,city_barriers.REPORT,DOC/"index.html",DOC/"retention.json",
              RUN/"profiling/coil_reentry.txt",*(RUN/"weather"/(k+".txt") for k in ("off","low","detail"))]
    restored=json.loads((DOC/"retention.json").read_text())
    require(restored["changed"]==["n18_arcade"] and restored["untouched"]==["n18_studio"]
            and not restored["repeat"] and restored["replay_files"]==restored["restored_files"]==6
            and all(v==city.file_digest(city.OUT/(k+ext)) for k,r in restored["original"].items()
                    for ext,v in r.items()),"missing edit and restore trial")
    require(series and Path(series).name==series and series not in (".",".."),"invalid timing folder")
    for key in sorted(city_perf.STOPS):
        path=DOC/"performance"/str(len(plans))/series/(key+".json")
        run=json.loads(path.read_text())
        require(run["test"]==key,"mislabeled timing")
        city_perf.validate(run)
        manifest.append(path)
    return dict(schema="puas-pilot-evidence/1",production_credit=0,registry=sample["registry"],
                survey=sample["survey"],nav=sample["nav"],terrain=sample["terrain"],
                lots=len(plans),barrier_rays=barriers(plans,sample["nav"]),
                evidence={str(p.relative_to(ROOT)):city.file_digest(p) for p in manifest},
                **gameplay(plans))


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--series",default="contact")
    parser.add_argument("--write",action="store_true")
    args=parser.parse_args()
    r=receipt(args.series)
    path=DOC/("pilot-"+str(r["lots"])+".json")
    if args.write:
        path.write_text(json.dumps(r,indent=2)+"\n")
    require(json.loads(path.read_text())==r,"changed evidence")
    print(r["lots"],"properties,",r["checks"],"checks,",r["walked_m"],"m,",r["refused"],"refused starts")
