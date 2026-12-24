"""Verify route connectivity for every ordered pair of downtown insertion points.

Run on the active imported deployment or pass --study with an existing
private project. A partial ordinary path fails even when the diagnostic
search with the full mesh budget reaches the destination.
"""
import argparse
import json
from pathlib import Path
import shutil
import tempfile

from . import city_check, city_study as study, route_suite
from .plan import ROOT, require


def audit(work):
    stage = work/study.DATA/"stage.json"
    keys = json.loads(stage.read_text())["properties"]
    starts = [k for k in keys if json.loads((work/study.LOT/(k+".json")).read_text())["access"]!="inaccessible"]
    require(len(starts)>1,"need two distinct insertions")
    scene = study.TOOLS/"district_paths.tscn"
    network = work/study.LOT/"baked/routes.res"
    code = work/"scripts/world/puas/city_nav.gd"
    tracked = (network, code, stage, work/"scripts/raid/raid_routes.gd")
    hashes = {str(p.relative_to(work)):city_check.file_digest(p) for p in tracked}
    if work!=ROOT:
        for name in (scene,scene.with_suffix(".gd")):
            require((work/name).resolve().is_relative_to(work),"not an isolated study")
            shutil.copyfile(ROOT/name,work/name)
    with tempfile.TemporaryDirectory(dir=work/".godot") as folder:
        engine,env = route_suite.engine(Path(folder))
        out = study.invoke(work,".godot/puas-addresses",engine+[
            "--path",str(work),"--headless","--audio-driver","Dummy","--fixed-fps","60",
            "--quit-after","1800","res://"+scene.as_posix(),"--","city-capture","city-stream",
            "puas-detail","city-start="+starts[0]],env)
    _,header,body = out.partition("Godot Engine")
    require(header and not any(s.startswith(("ERROR:","WARNING:","SCRIPT ERROR:")) for s in body.splitlines()),
            "diagnostics in .godot/puas-addresses.log")
    marker = "CITY district routes "
    report, = [json.loads(s[len(marker):]) for s in body.splitlines() if s.startswith(marker)]
    require(not report["partial"] and not report["disconnected"] and sorted(report["origins"])==sorted(starts)
            and report["checked"]==len(starts)*(len(starts)-1),"incomplete navigation")
    require(all(city_check.file_digest(work/k)==v for k,v in hashes.items()),"route inputs changed")
    report["inputs"] = hashes
    return report


if __name__=="__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--study",type=Path)
    args = parser.parse_args()
    root = ROOT
    if args.study:
        root = args.study.resolve()
        require(root.parent==ROOT/".godot" and root.name.startswith(("puas-study-","puas-navcheck-")),
                "expected a private project")
    print(json.dumps(audit(root),indent=2))
