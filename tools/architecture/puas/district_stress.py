"""Compare the installed review stage under the project's drifter scheduler.

A new temporary project sees the current assets and scripts, with a private
profile catalogue for this experiment. Nothing is written into the source
deployment or any campaign folder. Use --views separately from --meter.
"""
import argparse
import hashlib
import json
from pathlib import Path
import secrets
import shutil
import subprocess
import tempfile

from tools.architecture.puas import route_suite
from tools.architecture.puas.city_study import DATA, LOT, TOOLS
from tools.architecture.puas.plan import ROOT, require

HERE = Path(__file__).resolve().parent


def fingerprint(source):
    paths = [DATA/"stage.json", LOT/"baked/routes.res", "data/drifters.json", "scripts/ai/drifters/director.gd",
             "scripts/ai/drifters/habitat.gd", "scripts/world/puas/city_nav.gd", "scripts/world/puas/city_runtime.gd"]
    report = {str(p): hashlib.sha256((source/p).read_bytes()).hexdigest() for p in paths}
    for path in ((HERE/"district_stress.gd"),ROOT/TOOLS/"scarcity_budget.gd"):
        report[path.name] = hashlib.sha256(path.read_bytes()).hexdigest()
    return report


def shadow(source, work, stage, skyline):
    for name in ("project.godot",".godot/uid_cache.bin",".godot/global_script_class_cache.cfg",".godot/extension_list.cfg"):
        (work/name).parent.mkdir(parents=True,exist_ok=True)
        shutil.copyfile(source/name,work/name)
    for name in ("scripts","assets","scenes","rendering","shaders","audio","native","addons","icon.svg",
                 "icon.svg.import",".godot/imported"):
        (work/name).symlink_to(source/name)
    if skyline:
        cache = ".godot/puas-skyline"
        require((source/cache).is_dir(),"build the source skyline cache first")
        (work/cache).symlink_to(source/cache)
    (work/TOOLS).mkdir(parents=True)
    for name in ("district_stress.gd","district_stress.tscn","scarcity_budget.gd"):
        shutil.copyfile((ROOT/TOOLS if name=="scarcity_budget.gd" else HERE)/name,work/TOOLS/name)
    (work/"data").mkdir()
    for path in (source/"data").iterdir():
        if path.name!="drifters.json":
            (work/"data"/path.name).symlink_to(path)
    data = json.loads((source/"data/drifters.json").read_text())
    require("puas_downtown" not in data["profiles"],"runtime now has a native district profile")
    meta = dict(data["profiles"]["perimeter"],authored_only=True,radius=3.5,centers=stage["properties"])
    data["profiles"]["puas_downtown"] = meta
    (work/"data/drifters.json").write_text(json.dumps(data))
    return meta


def command(work,options,mode):
    args = ["--path",str(work),"--audio-driver","Dummy"]
    flags = ["city-stream","city-profile","pressure="+mode,options.time]
    if options.trace:
        flags.append("pressure-trace")
    if options.skyline:
        flags.append("city-lod")
    if options.near:
        flags.append("city-near-shadows")
    if options.views or options.meter:
        args += ["--disable-vsync","--borderless","--position","-5000,-5000","--resolution","1920x1080"]
        flags += ["city-test","city-meter","low" if options.low else "high"]
        if options.views:
            flags.append("pressure-views")
    else:
        args += ["--headless","--fixed-fps","60","--quit-after","6200"]
    flags.append("puas-low" if options.low else "puas-detail")
    return args + ["res://tools/architecture/puas/district_stress.tscn","--",*flags]


def one(work,mode,folder,options):
    log = folder/(mode+".txt")
    with tempfile.TemporaryDirectory(dir=work) as scratch:
        root = Path(scratch)
        marker = root/"godot/app_userdata/Last Haul/last_haul_profile.json"
        marker.parent.mkdir(parents=True)
        secret = secrets.token_hex()
        marker.write_text(secret)
        stamp = marker.stat()
        cmd,env = route_suite.engine(root)
        print(mode,flush=True)
        with log.open("w") as out:
            result = subprocess.run(cmd+command(work,options,mode),cwd=work,env=env,
                                    stdout=out,stderr=subprocess.STDOUT,timeout=360)
        require(marker.read_text()==secret and marker.stat().st_mtime_ns==stamp.st_mtime_ns and
                marker.stat().st_ino==stamp.st_ino and not any(x!=marker and x.name.startswith(("puas_",marker.name))
                for x in marker.parent.iterdir()),"profile or stale writer")
    pre,banner,text = log.read_text().partition("Godot Engine")
    diagnostics = [s for s in pre.splitlines() if not any(t in s for t in route_suite.OPTIONAL_EXTENSIONS)]
    require(not result.returncode and banner and not any(s.startswith(("WARNING:","ERROR:","SCRIPT ERROR:"))
            for s in diagnostics+text.splitlines()),"check engine log "+str(log))
    def row(prefix):
        report, = [json.loads(line[len(prefix):]) for line in text.splitlines() if line.startswith(prefix)]
        return report
    report = row("PRESSURE receipt ")
    require(not report["violations"] and report["metres"]>60 and report["checks"]>0,"unacceptable route")
    if mode!="none":
        stats = report["director"]
        require(stats["conserved"] and stats["initial"]==stats["requested"] and stats["tick"]>0 and
                report["peak_proxies"]>0,"inactive or lost population")
    if options.views:
        for i in (1,3,5):
            (work/f"view{i}.jpg").rename(folder/f"{mode}_{i}.jpg")
    if options.meter:
        timing = row("CITY measured ")
        require(timing["size"] in ("(1920.0, 1080.0)","(1920, 1080)") and timing["timing"]["all"]["frames"]>0,"invalid viewport")
        report["timing"] = timing
    print(report["metres"],report.get("director",{}).get("mean_us"),report.get("director",{}).get("p95_us"),flush=True)
    return report


def test(options):
    source = options.study.resolve() if options.study else ROOT
    require(source==ROOT or (source.parent==ROOT/".godot" and source.name.startswith(("puas-navcheck-","puas-study-"))),
            "expected an installed deployment or a private project")
    stage = json.loads((source/DATA/"stage.json").read_text())
    require(stage["review_only"] is True and "main_1801" in stage["properties"],"unapproved deployment")
    require(len(options.profiles)==len(set(options.profiles)),"specify each population level once")
    before = fingerprint(source)
    folder = Path(tempfile.mkdtemp(dir=ROOT/".godot",prefix="puas-load-"))
    print(folder,flush=True)
    with tempfile.TemporaryDirectory(dir=ROOT/".godot",prefix="puas-pressure-") as private:
        work = Path(private)
        habitat = shadow(source,work,stage,options.skyline)
        results = [one(work,mode,folder,options) for mode in options.profiles]
    require(before==fingerprint(source),"revised district during trial")
    require(all(r["supply"]==results[0]["supply"] for r in results),"population changed admission")
    (folder/"summary.json").write_text(json.dumps(dict(inputs=before,profile=habitat,runs=results),indent=2)+"\n")
    print("PRESSURE PASS",len(results),flush=True)


if __name__=="__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--study",type=Path)
    parser.add_argument("--profiles",nargs="+",default=["none","medium","high"],choices=["none","medium","high"])
    parser.add_argument("--time",default="day",choices=["day","dusk","night","fog"])
    for name in ("low","near","skyline","trace"):
        parser.add_argument("--"+name,action="store_true")
    graphics = parser.add_mutually_exclusive_group()
    graphics.add_argument("--meter",action="store_true")
    graphics.add_argument("--views",action="store_true")
    test(parser.parse_args())
