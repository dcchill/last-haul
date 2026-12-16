"""Offline test or extraction. Every run gets a fresh directory."""
import argparse
import ctypes
import json
import math
import os
from pathlib import Path
import subprocess
import sys
import time

from local_mcp import BLENDER, HERE, LOCAL

root = HERE.parents[1]
os.chdir(root)
skill = Path.home()/".codex/skills/last-haul-animation-pipeline/scripts"
py = sys.executable
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--video",type=Path)
parser.add_argument("--rights")
parser.add_argument("--side",choices=["Left","Right"],default="Left")
parser.add_argument("--planar",action="store_true",help="24 fps calibrated lateral raise only")
args = parser.parse_args()
if args.video and not args.rights:
    parser.error("Document source rights with --rights")
out = LOCAL/time.strftime("%Y%m%d-%H%M%S")
out.mkdir()
print(out,flush=True)
os.environ.update(OMP_NUM_THREADS="2",OPENBLAS_NUM_THREADS="1",MKL_NUM_THREADS="1",
                  MPLCONFIGDIR=str(LOCAL/"mpl"),PATH=str(LOCAL)+os.pathsep+os.environ["PATH"],
                  APPDATA=str(out/"profile"))
(out/"profile").mkdir()
manifest = dict(source=str(args.video.resolve()) if args.video else "Original lateral arm raise on Buzzcut",
                rights=args.rights if args.video else "Local review only. See assets/survivor/LICENSE.txt",
                side=args.side,stages={})

def run(stage,*cmd):
    print(stage,flush=True)
    start = time.monotonic()
    log = out/(stage+".log")
    with log.open("wb") as f:
        with subprocess.Popen(cmd,stdout=f,stderr=subprocess.STDOUT) as result:
            try:
                result.wait(timeout=1800)
            except BaseException:
                result.kill()
                raise
            # PROCESS_MEMORY_COUNTERS starts with two DWORDs then PeakWorkingSetSize.
            counters = (ctypes.c_size_t*9)()
            ok = ctypes.windll.psapi.GetProcessMemoryInfo(ctypes.c_void_p(int(result._handle)),
                                                         counters,ctypes.sizeof(counters))
            peak = round(counters[1]/1048576,1) if ok else None
    manifest["stages"][stage] = dict(seconds=round(time.monotonic()-start,3),exit=result.returncode,peak_mib=peak)
    (out/"run.json").write_text(json.dumps(manifest,indent=2))
    if result.returncode:
        raise RuntimeError(log.read_text(errors="replace")[-1500:])

def sheet(name,path):
    run(name+"-sheet",py,skill/"reference_sheet.py",path,"--out",out/(name+"-sheet"),"--samples","8","--width","240")

def bake(name,count):
    run(name+"-bake",BLENDER,"-b","--factory-startup","-t","4","--python-exit-code","1",
        "-P",HERE/"bake.py","--",out,name,args.side)
    run(name+"-rig",BLENDER,"-b","--factory-startup",out/(name+".blend"),"-t","4","--python-exit-code","1",
        "-P",skill/"inspect_rig.py","--","--out",out/(name+"-rig.json"))
    for view in (["front"] if name=="reference" else ["front","side","approach","near"]):
        label = name+"-"+view
        folder = out/label
        folder.mkdir()
        run(label,root/"Godot_v4.7.2-stable_win64_console.exe","--path",HERE,"--audio-driver","Dummy",
            "--position","-4000,-4000","--log-file",out/(label+"-engine.log"),"-s","review.gd",
            "--",out/name,view,str(count),args.side)
        if len(json.loads((folder/"track.json").read_text())) != count:
            raise ValueError(label)
        video = out/((name if view=="front" else label)+".mp4")
        run(label+"-encode",LOCAL/"ffmpeg.exe","-v","error","-threads","2","-framerate","24","-i",
            folder/"%04d.png","-threads","3","-pix_fmt","yuv420p",video)
        if name=="candidate":
            sheet(video.stem,video)

if not args.video:
    bake("reference",37)
source = args.video.resolve() if args.video else out/"reference.mp4"
sheet("reference",source)
run("extract",py,HERE/"extract.py",source,out,LOCAL)
if args.video and not args.planar:
    sys.exit(0)
run("solve",py,HERE/"solve.py",out,args.side)
count = len(json.loads((out/"solved.json").read_text()))
bake("candidate",count)
run("mcp",py,HERE/"local_mcp.py","--probe",out)
if not args.video:
    a,b = [json.loads((out/(k+"-front/track.json")).read_text()) for k in ("reference","candidate")]
    errors = [math.dist(x,y) for x,y in zip(a,b,strict=True)]
    peak = max(range(count),key=lambda i:b[i][1])
    report = dict(max_m=max(errors),mean_m=sum(errors)/count,peak_frame=peak,
                  step_m=max(math.dist(x,y) for x,y in zip(b,b[1:])),
                  return_m=math.dist(b[0],b[-1]),rise_m=b[peak][1]-b[0][1])
    print(report)
    (out/"comparison.json").write_text(json.dumps(report,indent=2))
    if not (max(errors)<.05 and abs(peak-16)<=2 and report["step_m"]<.08
            and report["return_m"]<.02 and report["rise_m"]>.40):
        raise ValueError("Outside the synthetic fixture tolerances")
