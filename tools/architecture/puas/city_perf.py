"""Measure a rendered downtown deployment, one GPU process at a time.

Keep original reports when comparing different builds. Use --write to publish
validated results. The gameplay benchmark runs at wall speed without frame
skipping, image saves, or a fixed timestep. Run on an otherwise idle GPU.
"""
import argparse
import json
import re
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
from . import city_check, route_suite
from .plan import ROOT, require

POSES = ["main","corner","row_west","threshold","floor","receiving","roof","survey","block"]
STOPS = {
    "base":["puas-detail"],
    "screen":["puas-detail","city-occlusion"],
    "stream":["puas-detail","city-stream"],
    "combined":["puas-detail","city-occlusion","city-stream"],
    "plain":["puas-detail","city-stream","city-plain-floors"],
    "near":["puas-detail","city-stream","city-near-shadows"],
    "near_night":["puas-detail","night","city-stream","city-near-shadows"],
    "street":["puas-detail","city-stream","city-street","city-no-probes"],
    "near_walk":["puas-detail","city-stream","city-street","city-near-shadows","city-no-probes"],
    "low":["puas-low","low","city-stream"],
    "fog":["puas-detail","fog","city-stream"],
    "night":["puas-detail","night","city-stream"],
    "mission":["puas-detail","city-stream","city-mission"],
    "walk":["puas-detail","city-stream","city-street"],
    "stairs":["puas-detail","city-stream","city-start=main_1785"]
}
LIVE={"walk","mission","stairs","near_walk","street"}


def metadata(shot):
    require(shot["vsync"]==0 and shot["fps_limit"]==0,"test speed was capped")
    for label,path in [("nav",route_suite.ROUTES),("registry",route_suite.STAGE)]:
        require(shot[label]==city_check.file_digest(path),"different deployment "+label)
    require(shot["size"] in ("(1920.0, 1080.0)","(1920, 1080)") and shot["renderer"]=="forward_plus"
            and shot["device"] and shot["build_type"] and shot["engine"],"unexpected render mode")


def validate(report):
    shot=report["shot"]
    metadata(shot)
    test=report["test"]
    require(set(STOPS[test])<=set(shot["args"]),"wrong settings for "+test)
    if test in LIVE:
        require(report["walk"]["metres"]>75 and shot["timing"]["all"]["frames"]>=1000
                and report["walk"]["door_transitions"]>=2 and report["walk"]["storage_views"]>=2,
                "incomplete movement sample")
        if test=="mission":
            require(shot["frames_with_infected"]>500 and {"main_1787","main_1785"}<=shot["timing"].keys(),
                    "no active mission recorded")
            require(report["pursuit"]["ticks"]>0 and report["pursuit"]["metres"]>0,
                    "missing pursuit at extraction")
        data=shot["timing"]["all"]
        require(data["p99_ms"]>0 and data["gpu_ms"]>0,"missing GPU measurement")
    else:
        require(set(shot["views"])==set(POSES) and shot["buildings"]==len(city_check.installed())
                and shot["parcel"]=="main_1801" and shot["npcs"]==0,"bad static frame set")
        require(all(r["frames"]==600 and r["gpu_ms"]>0 and r["p99_ms"]>0 and r["calls"]>0
                    for r in shot["views"].values()),"incomplete sampling")
    if "city-stream" in shot["args"]:
        require(report["stream"] and report["stream"][-1]["resident"]>0,"stream probe did not run")


def run(test,write=False,series=None):
    live=test in LIVE
    scratch=ROOT/"temp"/"puas"
    scratch.mkdir(parents=True,exist_ok=True)
    args=["city-profile",*STOPS[test]]
    with TemporaryDirectory(dir=scratch) as folder:
        data=Path(folder)
        godot,env=route_suite.engine(data/"profile")
        if live:
            mode=["city-test","city-meter"]
        else:
            mode=["city-capture","res://"+str(data.relative_to(ROOT)),"plate=main_1801","bench",*POSES]
        cmd=godot+["--path",str(ROOT),"--disable-vsync","--borderless","--position","-5000,-5000",
                  "--resolution","1920x1080","--audio-driver","Dummy",route_suite.SCENE,"--",*mode,*args]
        proc=subprocess.run(cmd,env=env,cwd=ROOT,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,
                            text=True,timeout=700)
        _,banner,body=proc.stdout.partition("Godot Engine")
        (scratch/("bench-"+test+".log")).write_text(proc.stdout)
        require(banner and not proc.returncode and not any(s.startswith(("ERROR:","SCRIPT ERROR:"))
            for s in body.splitlines()),"failed engine run, see temp/puas/bench-"+test+".log")

        def records(tag):
            prefix="CITY "+tag+" "
            return [json.loads(s.removeprefix(prefix)) for s in body.splitlines() if s.startswith(prefix)]
        ready,=records("READY")
        counts,=records("counts")
        report=dict(test=test,ready=ready,counts_at_insertion=counts,stream=records("stream"))
        if live:
            report["shot"],=records("measured")
            report["walk"],=records("WALK PASS")
            if test=="mission":
                contact,ticks=re.findall(r"CITY pursuit contact=([0-9.]+) m signal_ticks=(\d+)",body)[0]
                report["pursuit"]=dict(metres=float(contact),ticks=int(ticks))
                require("CITY departure nearest=" in body and "result=done" in body,"missing departure")
        else:
            report["shot"]=json.loads((data/"frames.json").read_text())
        validate(report)
        output=city_check.DOCS/"downtown"/"performance"/str(ready["buildings"]) if write else scratch
        if series:
            require(write and re.fullmatch("[a-z0-9][a-z0-9_-]{0,40}",series),"unsafe series or missing --write")
            output=output/series
        output.mkdir(parents=True,exist_ok=True)
        dest=output/(test+".json")
        dest.write_text(json.dumps(report,indent=2)+"\n")
        print(test,dest.relative_to(ROOT),flush=True)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write",action="store_true")
    parser.add_argument("--series",help="Keep measurements of a revised deployment in a new folder")
    parser.add_argument("tests",choices=STOPS.keys(),nargs="+")
    options=parser.parse_args()
    for name in options.tests:
        run(name,options.write,options.series)
