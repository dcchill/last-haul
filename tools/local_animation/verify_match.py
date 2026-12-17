"""Evidence checks for a fresh walk.json job, after the runtime probe."""
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory

import cv2
import numpy as np

from compare import compare
from kinematics import Chains

job = Path(sys.argv[1])
cfg, report, runtime, observations = [
    json.loads((job/(p+".json")).read_text())
    for p in ("config","report","runtime","observations")]
assert report["status"] == "review required" and not report["production_approved"]
assert report["device"]["count"] == 52 and runtime["tracks"] == 6
assert runtime["max_quaternion_chord"] < .001 and runtime["max_step_rad"] < .4
assert report["inserted"] and len(report["keys"]) < cfg["frames"]
initial = report["history"][0]
replay = report["replays"][-1]
frames = replay["results"]
assert initial["reasons"] and initial["score"] < frames[0]["score"]
assert any(r["score"]>.9 and "local displacement" in r["reasons"]
           for r in report["replays"][0]["results"])
assert len(frames)==cfg["frames"] and not report["unresolved"]
assert all(not r["reasons"] and r["score"]>=.9 and r["geometry"]["tested"]>0 for r in frames)
assert replay["export"]["tree"] and replay["export"]["tracks"]==12
assert abs(replay["export"]["length"]-.75)<.0001
assert all("ERROR" not in (job/name).read_text(errors="ignore") for name in ["worker.log","runtime.log"])
video = cv2.VideoCapture(str(job/"comparison.mp4"))
pts = []
while video.read()[0]:
    pts.append(video.get(cv2.CAP_PROP_POS_MSEC))
assert np.allclose(pts,np.arange(len(frames))*1000/24,atol=.6)
# Remove a wrist observation from an otherwise matching pair.
p,conf = np.array(observations[0])
with TemporaryDirectory() as tmp:
    folder = Path(tmp)
    for name in ("ref0000","pose"):
        (folder/(name+".png")).write_bytes((job/"ref0000.png").read_bytes())
    perfect = compare(folder,"pose",0,p,p,conf,cfg)
    conf[4] = 0
    missing = compare(folder,"pose",0,p,p,conf,cfg)
    assert perfect["score"]>.999 and missing["score"]<perfect["score"]
    assert "missing or occluded markers" in missing["reasons"]
rig = Chains(report["device"],cfg)
path = np.array([rig.project(np.array(r["x"]))[[4,17],0:2] for r in frames])
assert np.all(np.ptp(path,axis=0).max(axis=1)>.01)
assert np.ptp(path[:,0]-path[:,1],axis=0).max()>.01
print("Mean",np.mean([r["score"] for r in frames]),"minimum",min(r["score"] for r in frames),
      "worst",max(r["worst"] for r in frames),"area outliers",max(r["geometry"]["extreme_area"] for r in frames))
print("First frame",initial["score"],frames[0]["score"],"worst",initial["worst"],frames[0]["worst"])
print("Missing wrist",missing["score"],"rejected. Runtime",runtime)
