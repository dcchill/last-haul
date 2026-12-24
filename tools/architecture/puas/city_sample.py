"""Audit a connected review sample against the frozen survey and deployed evidence.

This records the actual deployed designs. The proposal supplies constraints only.
It never admits a review structure to the city register.
"""
import argparse
import re
import csv
from collections import Counter, defaultdict
import json
from . import city_check, city_evidence, review
from .city_check import DOCS, OUT, SURVEY, file_digest
from .plan import require

RECORD=DOCS/"downtown"/"sample.json"


def proposed():
    with (DOCS/"proposal.csv").open(encoding="utf-8") as f:
        rows=list(csv.DictReader(f))
    entries={q["site"]:q for q in rows}
    require(len(entries)==len(rows),"duplicate proposed site")
    return entries


def pending_sites(proposals, installed, window, street=""):
    """Return the still-uninstalled surveyed sites for an explicitly named batch."""
    pending = {key for key,row in proposals.items() if row["group"]==window
               and (not street or row["street"]==street)} - set(installed)
    require(pending,"empty, unknown or already installed review window")
    return pending


def reservation(proposals, sites):
    """Count proposed lots separately from any credit or generated design."""
    keys = set(sites)
    require(len(keys)==len(sites) and keys<=proposals.keys(),"duplicate or unknown review parcel")
    quota = Counter(review.CITY)
    all_classes = Counter(q["proposed_access"] for q in proposals.values())
    require(all_classes==quota,"proposal access census changed")
    reserved = Counter(proposals[key]["proposed_access"] for key in keys)
    return {key:quota[key]-reserved[key] for key in quota}


def _verify_plan(p, key, q):
    family = p["archetype"]
    if "/" not in q["family"]:
        family = family.split("/")[0]
    require((p["access"],family,p["site"]["frontage"]["street"])==
            (q["proposed_access"],q["family"],q["street"]),"wrong program on "+key)
    require(p.get("review_only") is True and p.get("fixture") is False and
            p["site"]["id"]==key and p["site"].get("fixture") is False,
            "not a surveyed review building")


def windows(plans, proposals):
    """Keep each pilot intact. Later street reviews also see all earlier residents."""
    first,second=json.loads((SURVEY/"program.json").read_text())["study_windows"]
    hosts={p["parcel_id"]:p for p in plans}
    remaining=reservation(proposals,[p["parcel_id"] for p in plans])
    by_group=defaultdict(list)
    neighbors={}
    walks=defaultdict(list)
    for key,p in hosts.items():
        q=proposals[key]
        _verify_plan(p,key,q)
        group=q["group"]
        bucket=group if group in (first,second) else (group,q["street"])
        by_group[bucket].append(p)
    for key,q in proposals.items():
        if key in hosts:
            neighbors[key]={"neighbors":q["shared_edge"].split()}
            walks[q["group"],q["street"]].append(hosts[key]["id"])
    result=[]
    require(first in by_group,"first pilot missing")
    for name,prior in ((first,[]),(second,by_group[first])):
        if name in by_group:
            audit,streets=sample(by_group[name],name,prior)
            result.append((name,by_group[name],audit,streets))
    later=[k for k in by_group if isinstance(k,tuple)]
    if not later:
        return result,{}
    require(second in by_group,"district requires both complete pilots")
    audit=review.audit(plans,lots=neighbors,sightlines=walks.values())
    require(audit["remaining_city"]==review.CITY and
            all(remaining[k]+v==review.CITY[k] for k,v in audit["counts"].items()),
            "review changed the production budget")
    # Keep the district findings intact for the qualification gate.
    # The short lists by street point reviewers to nearby cases.
    detail=dict(installed=audit["counts"],unbuilt_proposals=remaining,
                findings=audit["warnings"],proposal=file_digest(DOCS/"proposal.csv"))
    for group,street in later:
        bucket=(group,street)
        subset=by_group[bucket]
        names=set(walks[bucket])
        counts=Counter(p["access"] for p in subset)
        findings=[line for line in audit["warnings"] if names.intersection(re.findall(r"[a-z0-9_]+",line))]
        item=dict(audit,counts={k:counts[k] for k in review.CITY},warnings=findings)
        result.append((group+" / "+street,subset,item,{street:walks[bucket]}))
    return result,detail


def sample(plans, window, previous=()):
    """Require the complete preselected group and test street and opposing views together."""
    proposals=proposed()
    obligations={k:v for k,v in proposals.items() if v["group"]==window}
    hosts={p["parcel_id"]:p for p in plans}
    require(len(plans)==len(hosts) and set(obligations)==set(hosts),"review window mismatch or duplicate site")
    walks=defaultdict(list)
    neighbors={}
    for key,q in obligations.items():
        p=hosts[key]
        _verify_plan(p,key,q)
        neighbors[key]={"neighbors":q["shared_edge"].split()}
        walks[q["street"]].append(p["id"])
    result=review.audit(plans,"second_pilot" if previous else "pilot",previous=previous,
                        lots=neighbors,sightlines=walks.values())
    require(result["remaining_city"]==review.CITY,"review debited production quota")
    return result,dict(walks)


def install_report():
    plans=city_check.installed()
    city_evidence.lots(plans)
    city_check.validate_stations(plans)
    proposals=proposed()
    sections,district=windows(plans,proposals)
    groups=[]
    for name,subset,audit,walks in sections:
        rows=[]
        for p in subset:
            key=p["id"]
            path=OUT/(key+".json")
            require(json.loads(path.read_text())==p,"model and source differ "+key)
            signature=audit["signatures"][key]
            evidence=city_evidence.plates(p,plans)
            q=proposals[p["parcel_id"]]
            rows.append(dict(id=key,parcel=p["parcel_id"],family=p["archetype"],design=p["title"],
              access=p["access"],condition=p["condition"],storeys=len(p["floors"]),
              proposed_storeys=int(q["proposed_storeys"]),rooms=audit["scope"][key],
              room_cameras=evidence["rooms"],search=[s["id"] for s in p["searches"]],
              model_sha256=file_digest(path.with_suffix(".glb")),plan_sha256=file_digest(path),
              signatures={k:signature[k] for k in ("building","structure","occupation")},
              views={mode:len(items) for mode,items in evidence["modes"].items()},
              frames={mode:file_digest(city_evidence.FOLDER/key/mode/"frames.json") for mode in evidence["modes"]}))
        families=Counter(p["family"] for p in rows)
        variants={k:len({r["signatures"]["structure"] for r in rows if r["family"]==k}) for k in families}
        groups.append(dict(window=name,installed=audit["counts"],walks=walks,
            structural_variants=variants,findings=audit["warnings"],review=rows))
    require(sum(len(g["review"]) for g in groups)==len(plans),"unexpected site outside review samples")
    result=dict(schema="puas-richmond-review/1",production_credit=0,
        registry=file_digest(SURVEY/"stage.json"),terrain=file_digest(OUT.parent/"streets.scn"),
        nav=file_digest(OUT/"baked/routes.res"),survey=file_digest(SURVEY/"lots.json"),groups=groups)
    if district:
        result["district"]=district
    return result


def verify(write=False):
    report=install_report()
    if write:
        RECORD.write_text(json.dumps(report,indent=2,ensure_ascii=False)+"\n",encoding="utf-8")
    require(RECORD.exists() and json.loads(RECORD.read_text())==report,"stale evidence register")
    for g in report["groups"]:
        print(g["window"],g["installed"],sum(sum(r["views"].values()) for r in g["review"]),
              "captured stations across conditions,",len(g["findings"]),"open signature findings")
        for finding in g["findings"]:
            print("Review",finding)
    if "district" in report:
        d=report["district"]
        print("Cumulative review",d["installed"],"unbuilt proposals",d["unbuilt_proposals"])
    return report


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write",action="store_true")
    verify(parser.parse_args().write)
