"""Dry-run joint camera placement using the GIS interpreter.

Pass the path to a private study or --active for the installed review stage.
The result is an opt-in overlay in that project's .godot folder. Neither
mode writes the register, pose libraries, manifests, frames or public gallery.
"""
import argparse
from collections import Counter
from pathlib import Path
import shutil
import tempfile

from . import city_study as study, joint_views, route_suite
from .city_check import file_digest
from .city_evidence import FOLDER
from .district_trial import private, programs, read, write
from .plan import ROOT, require


def authored(plan):
    if plan.get("views"):
        return plan["views"]
    # Pilot lenses come from the recorded player build. A changed lens needs
    # a new original capture before the wider installation can cite it.
    report = read(FOLDER/plan["id"]/"day/frames.json")
    require(report["parcel"]==plan["id"], "wrong property frame set")
    if "joint_sha256" in report:
        return report["authored"]
    return {k:r["pose"] for k,r in report["views"].items()}


def probe(work,draft,start):
    marker = work/".godot/joint_draft.json"
    require(marker.resolve().is_relative_to(work),"camera test must stay local")
    write(marker,draft)
    if work!=ROOT:
        for name in ("joint_probe.gd","joint_probe.tscn"):
            dest = work/study.TOOLS/name
            require(dest.resolve().is_relative_to(work),"not a private probe")
            shutil.copyfile(ROOT/study.TOOLS/name,dest)
    with tempfile.TemporaryDirectory(dir=work/".godot") as folder:
        engine, env = route_suite.engine(Path(folder))
        text = study.invoke(work,".godot/joint_probe",engine+[
            "--path", str(work), "--headless", "--fixed-fps","60","--quit-after","1800",
            "--audio-driver","Dummy","res://tools/architecture/puas/joint_probe.tscn","--",
            "city-capture","city-stream","puas-detail","city-start="+start],env)
    _,banner,body = text.partition("Godot Engine")
    require(banner and not any(s.startswith(("ERROR:","SCRIPT ERROR:","WARNING:")) for s in body.splitlines()),
            "diagnostics in the joint camera probe")
    import json
    result, = [json.loads(s.removeprefix("CITY joint ")) for s in body.splitlines() if s.startswith("CITY joint ")]
    require(set(result)=={k+"/"+v for k,r in draft.items() for v in r},"incomplete probe")
    return result


def inputs(work,keys):
    paths = [study.DATA/"stage.json",study.LOT/"baked/routes.res",study.LOT.parent/"streets.scn"]
    paths += [study.LOT/(k+suffix) for k in keys for suffix in (".json",".assembly.json",".glb")]
    return {str(path):file_digest(work/path) for path in paths}


def run(work):
    from .streets_audit import Surface
    output = work/".godot/joint_views.json"
    require(output.parent.resolve()==output.parent, "project import directory is not local")
    # A failed new audit must not leave an old schedule ready to publish.
    output.unlink(missing_ok=True)
    keys = programs(work)[0]["properties"]
    before = inputs(work,keys)
    require(before["assets/puas/streets.scn"]==file_digest(ROOT/"assets/puas/streets.scn"),"stale street surface")
    plans = [read(work/study.LOT/(k+".json")) for k in keys]
    surface = Surface()
    drafts, originals = {},{}
    for p in plans:
        k = p["id"]
        originals[k] = authored(p)
        _, draft = joint_views.resolve(p,plans,surface,originals[k])
        if draft:
            drafts[k] = draft
    start = next(p["id"] for p in plans if p["access"] in ("partial","full"))
    checks = probe(work,drafts,start)
    patches, actions, failures = {},{},{}
    for p in plans:
        k = p["id"]
        if k not in drafts:
            continue
        changed,status,issues = joint_views.qualify(p,originals[k],drafts[k],checks)
        if changed:
            patches[k] = changed
        actions[k] = status
        if issues:
            failures[k] = issues
    require(before==inputs(work,keys),"study changed during camera audit")
    counts = Counter(v for r in actions.values() for v in r.values())
    write(work/".godot/joint_report.json",dict(actions=actions,checks=checks,failed=failures))
    print(len(keys),"sites",sum(map(len,originals.values())),"original views",dict(counts),
          "unresolved",failures,flush=True)
    require(not failures,"unresolved joint views")
    # Supply only replacements and new day-only keys. Caller merges onto
    # its native lens library once, before selecting time and weather.
    with tempfile.NamedTemporaryFile(dir=output.parent,delete=False) as f:
        tmp = Path(f.name)
    write(tmp,dict(schema="puas-joint-views/2",inputs=before,authored=originals,changes=patches))
    tmp.replace(output)
    print(output,"city-joint="+file_digest(output),flush=True)
    return patches


if __name__=="__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    choice = parser.add_mutually_exclusive_group(required=True)
    choice.add_argument("study",nargs="?",type=Path)
    choice.add_argument("--active",action="store_true")
    args = parser.parse_args()
    run(ROOT if args.active else private(args.study))
