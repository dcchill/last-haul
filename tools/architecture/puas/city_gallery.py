"""Capture all views of the installed downtown stage with a private Godot profile.

Render to a new folder first. Reject incomplete or mixed deployments before
publishing any frame. --resume accepts the name of one prior scratch directory.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from math import isclose
from pathlib import Path
import shutil
import tempfile
from threading import Condition
from time import monotonic
from . import city_evidence as ledger, city_sample, route_suite
from .city_check import OUT, ROOT, installed, file_digest
from .city_study import invoke
from .plan import require


JOINT=".godot/joint_views.json"


def snapshot(plans, joint=False):
    files=[route_suite.STAGE,route_suite.ROUTES,OUT.parent/"streets.scn"]
    if joint:
        files.append(ROOT/JOINT)
    files+=[OUT/(p["id"]+s) for s in (".json",".assembly.json",".glb") for p in plans]
    files.extend(path for path in (ROOT/"scripts/world/puas").glob("*.gd*")
                 if path.stem.split(".")[0] not in {"accounts_poses","apartments_poses","market_hall_poses","boarding_house_poses","corner_store_poses","loft_variants_poses",
                     "city_lod","city_finish_test","city_walk","city_route","city_meter","city_cycle","city_reentry",
                     "city_lod","city_profile","city_barriers","city_climate_test","city_rain","city_conditions"})
    files+=list((OUT/"baked/supports").glob("*.scn"))
    files.extend(OUT/"baked/contacts"/(p["id"]+".res") for p in plans if p["access"]!="inaccessible")
    return {str(k.relative_to(ROOT)):file_digest(k) for k in sorted(files)}


def same_pose(actual,expected):
    # GDScript writes 4.249 for the Python expression 4.2490000000000006.
    # Accept only round-trip noise, never a camera shift at survey precision.
    return (isinstance(actual,list) and isinstance(expected,list)
            and len(actual)==len(expected)==7
            and all(type(a) in (float,int) and type(b) in (float,int)
                    and isclose(a,b,abs_tol=1e-12,rel_tol=0)
                    for a,b in zip(actual,expected)))


def joint_check(work,keys,digest):
    record=json.loads((work/"joint_views.json").read_text())
    require(file_digest(work/"joint_views.json")==digest and record["schema"]=="puas-joint-views/2"
            and set(record["authored"])==set(keys),"wrong joint camera schedule")
    for key in keys:
        original=record["authored"][key]
        poses=original | record["changes"].get(key,{})
        for mode in ledger.MODES:
            frame=json.loads((work/key/mode/"frames.json").read_text())
            used={k:r["pose"] for k,r in frame["views"].items()}
            authored=frame.get("authored",{})
            require(frame.get("joint_sha256")==digest and authored.keys()==original.keys()
                    and all(same_pose(p,original[k]) for k,p in authored.items())
                    and all(same_pose(p,poses.get(k)) for k,p in used.items())
                    and (used.keys()==poses.keys() if mode=="day" else used.keys()<=original.keys()),
                    f"incorrect or stale joint cameras at {key} {mode}")


def capture(work, keys, mode, label, joint="", contact=False):
    dest="res://"+str(work.relative_to(ROOT))
    engine, env=route_suite.engine(work/"profile"/label)
    args=["city-capture",dest,"puas-detail","city-stream","city-profile","album="+",".join(keys),mode]
    register=json.loads(route_suite.STAGE.read_text())["properties"]
    if "main_1801" not in register:
        start=next(k for k in register if "spawn" in json.loads((OUT/(k+".json")).read_text()))
        args.append("city-start="+start)
    if contact:
        args.append("city-contact")
    if joint:
        args.append("city-joint="+joint)
    report=invoke(ROOT,str(work.relative_to(ROOT)/label),engine+[
        "--path",str(ROOT),"--disable-vsync","--audio-driver","Dummy","--borderless",
        "--position","-5000,-5000","--resolution","1920x1080",route_suite.SCENE,"--",*args],env)
    _,banner,body=report.partition("Godot Engine")
    require(banner and not any(s.startswith(("ERROR:","SCRIPT ERROR:")) for s in body.splitlines()),
            "Godot diagnostics in "+label)
    require("CITY stream " in body,"no active furniture in "+label)
    for key in keys:
        folder=work/key/mode
        require((folder/"frames.json").is_file(),"incomplete gallery "+key+" "+mode)
        (folder/"capture.ok").write_text(label+"\n")


class Startup:
    """Give each inserted player sole window focus until inspection releases it."""
    def __init__(self):
        self.lock=Condition()
        self.last=None

    def reserve(self,log):
        with self.lock:
            deadline=monotonic()+180
            while self.last is not None:
                if self.last.is_file() and "CITY READY " in self.last.read_text():
                    break
                require(monotonic()<deadline,"capture startup stalled at "+str(self.last))
                self.lock.wait(.5)
            self.last=log
            log.unlink(missing_ok=True)

    def release(self,log):
        with self.lock:
            if self.last==log:
                self.last=None
                self.lock.notify_all()


def main(options):
    base=ROOT/"temp/puas"
    base.mkdir(exist_ok=True,parents=True)
    plans=installed()
    ledger.lots(plans)
    stamp=snapshot(plans,options.joint)
    if options.contact:
        stamp["city-contact"]=True
    if options.resume:
        work=(base/options.resume).resolve()
        require(work.parent==base and work.name.startswith("gallery-") and
                json.loads((work/"inputs.json").read_text())==stamp,"stale gallery inputs")
    else:
        work=Path(tempfile.mkdtemp(dir=base,prefix="gallery-"))
        (work/"inputs.json").write_text(json.dumps(stamp,indent=2)+"\n")
        (work/"before").symlink_to(ledger.FOLDER/"before")
        if options.joint:
            shutil.copyfile(ROOT/JOINT,work/"joint_views.json")
    print(work,flush=True)
    # Photograph credentialed buildings first. Retain enough time to visit
    # both registers and actuate all four doors before moving to distant lots.
    keys=[p["id"] for p in sorted(plans,key=lambda p:(not p["condition"],p["id"]))]
    startup=Startup()
    def render(job):
        mode, start = job
        group=keys[start:start+options.batch]
        pending=[k for k in group if not all((work/k/mode/f).is_file()
                 for f in ("frames.json","capture.ok"))]
        if pending:
            label=f"{mode}-{start}"
            print("Capturing",label,pending,flush=True)
            log=work/(label+".log")
            startup.reserve(log)
            try:
                capture(work,pending,mode,label,stamp.get(JOINT,""),options.contact)
            finally:
                startup.release(log)
    jobs=[(mode,start) for mode in ledger.MODES for start in range(0,len(keys),options.batch)]
    with ThreadPoolExecutor(options.jobs) as pool:
        list(pool.map(render,jobs))
    if options.joint:
        joint_check(work,keys,stamp[JOINT])
    live=ledger.FOLDER
    ledger.FOLDER=work
    try:
        ledger.page(plans)
    finally:
        ledger.FOLDER=live
    require({k:v for k,v in stamp.items() if k!="city-contact"}==snapshot(plans,options.joint),"deployments changed during gallery capture")
    if options.write:
        for name in keys:
            for mode in ledger.MODES:
                for file in (work/name/mode).iterdir():
                    if file.name=="capture.ok":
                        continue
                    target=live/name/mode/file.name
                    target.parent.mkdir(exist_ok=True, parents=True)
                    shutil.copyfile(file,target)
        ledger.verify(True)
        city_sample.verify(True)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write",action="store_true")
    parser.add_argument("--jobs",type=int,choices=range(1,4),default=1,help="Independent Godot processes")
    parser.add_argument("--batch",type=int,choices=range(1,201),metavar="1..200",default=10)
    parser.add_argument("--resume")
    parser.add_argument("--contact",action="store_true",help="Wait for streamed fittings and 7 or more setup frames per view")
    parser.add_argument("--joint",action="store_true",help="Use the installed schedule from joint_trial --active")
    main(parser.parse_args())
