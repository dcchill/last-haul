"""Bounded reference fitting and Godot replay. No production writes."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import time

import cv2
import numpy as np
from scipy.spatial.transform import Rotation

from capture import Studio, save, ff, HERE, extract, observations
from compare import compare
from kinematics import Chains, sample


def run(studio, args):
    start = time.monotonic()
    job,c = studio.job,studio.cfg
    rig = Chains(studio.info,c)
    if args.video:
        video = args.video
        raw = json.loads(args.landmarks.read_text())
        m = np.array(raw["points"],float)
        confidence = np.array(raw["confidence"],float)
    else:
        video = studio.reference()
    times = extract(job,video,args.crop if args.video else f"{c['high']}:{c['high']}:0:0")
    if not args.video:
        m,confidence = observations(job,video,c["high"],len(times))
    if m.shape != (len(times),26,4) or confidence.shape!=m.shape:
        raise ValueError("Marker or timestamp count mismatch")
    if args.video and not np.allclose(times,raw["seconds"],atol=.0001,rtol=0):
        raise ValueError("Unsynchronized marker stream")
    if not np.isfinite([m,confidence]).all() or confidence.min()<0 or confidence.max()>1:
        raise ValueError("Invalid markers")
    if cv2.imread(str(job/"ref0000.png")).shape[:2] != (c["high"],c["high"]):
        raise ValueError("Use a calibrated square crop at final resolution")
    initial,motion,accel = sample(m,times)
    outside = ((m<0)|(m>1)).reshape(len(times),26,2,2).any(-1)
    confidence.reshape(len(times),26,2,2)[outside] = 0
    signature = hashlib.sha256(m.tobytes()+confidence.tobytes()).hexdigest()
    report = dict(signature=signature,device=studio.info,cpu=os.cpu_count(),initial=initial,motion=motion,
                  acceleration=accel,history=[],inserted=[],replays=[],production_approved=False,
                  refined=[])
    keys = {}
    state = job/"state.json"
    if state.exists():
        old = json.loads(state.read_text())
        if old["report"]["signature"] != signature:
            raise ValueError("Observation data changed. Start a fresh job.")
        keys = {int(i):np.array(x) for i,x in old["keys"].items()}
        report.update(old["report"])
        report["replays"] = []

    def checkpoint():
        save(state,dict(keys={i:v.tolist() for i,v in keys.items()},report=report))

    def assess(i,x,tag,play=False,neighbors=None):
        previous = max((a for a in keys if a<i), default=None)
        params = {} if play else dict(pose=rig.pose(x))
        data = studio.call("play" if play else "pose",t=times[i],file=tag,
                           size=c["high" if play else "low"],**params)
        if play:
            q = Rotation.from_quat([data["rotations"][n] for n in rig.names])
            rv = (rig.basis.inv()*q).as_rotvec().reshape(2,6,3)
            x = np.column_stack([rv[:,:3].reshape(2,9),rv[:,3:,0]]).ravel()
        metrics = compare(job,tag,i,m[i],np.array(data["points"]),confidence[i],c,
                          job/f"key{previous:04}.png" if previous is not None else None)
        geometry = data["geometry"]
        metrics["geometry"] = geometry
        if not geometry["tested"] or geometry["extreme_area"]/geometry["tested"]>.001:
            metrics["reasons"].append("mesh area")
        if geometry["inside_torso"]:
            metrics["reasons"].append("torso penetration")
        speed,acc = rig.temporal(x,i,keys if neighbors is None else neighbors,times)
        if speed>c["speed"] or acc>c["acceleration"]:
            metrics["reasons"].append("temporal")
        if np.any(rig.rotation(x).magnitude()>rig.limit+1e-5):
            metrics["reasons"].append("rotation limits")
        if np.max(abs(rig.project(x)-data["points"]))>.0001:
            metrics["reasons"].append("rig projection mismatch")
        metrics.update(speed=speed,accel=acc,x=x.tolist())
        return metrics

    def fit(i):
        if i in keys:
            return True
        x = keys.get(max((j for j in keys if j<i),default=-1),rig.zero)
        best = None
        for step,budget in enumerate([0]+c["attempts"]):
            if step:
                x = rig.solve(x,m[i],confidence[i],budget,step==1,np.array(best["contour"]))
            record = assess(i,x,f"fit{i:04}-{step}")
            report["history"].append(record)
            if best is None or record["score"]>best["score"]:
                best = record
            if not record["reasons"]:
                keys[i] = x
                (job/f"key{i:04}.png").write_bytes((job/(record["tag"]+".png")).read_bytes())
                print("key",i,step,round(record["score"],5),flush=True)
                checkpoint()
                return True
            x = np.array(best["x"])
        report["unresolved"] = [best]
        checkpoint()
        return False

    def finish(status):
        report.update(status=status,seconds=time.monotonic()-start,keys=sorted(keys))
        save(job/"report.json",report)
        print(status,report["seconds"])
        return status == "review required"

    def refine(cycle):
        # Dampen only small local extrema. Keep any visible reference reversal.
        order = sorted(keys)
        for a,i,b in zip(order,order[1:],order[2:]):
            f = (times[i]-times[a])/(times[b]-times[a])
            mid = keys[a]*(1-f)+keys[b]*f
            x = keys[i]
            small = (abs(x-mid)<.018) & ((x-keys[a])*(x-keys[b])>0)
            if not small.any():
                continue
            trial = np.where(small,(mid+x)/2,x)
            old = np.linalg.norm(rig.project(x)-m[i],axis=1)
            new = np.linalg.norm(rig.project(trial)-m[i],axis=1)
            if (new-old).max()>.0006:
                continue
            r = assess(i,trial,f"smooth{cycle}-{i:04}")
            report["history"].append(r)
            if not r["reasons"]:
                keys[i] = trial
                (job/f"key{i:04}.png").write_bytes((job/(r["tag"]+".png")).read_bytes())

    if not all(fit(i) for i in initial):
        return finish("blocked at key")
    for cycle in range(c["passes"]):
        if sorted(keys) not in report["refined"]:
            refine(cycle)
            report["refined"].append(sorted(keys))
            checkpoint()
        exported = studio.call("export",duration=times[-1],
                               keys=[dict(t=times[i],pose=rig.pose(keys[i])) for i in sorted(keys)])
        if abs(exported["length"]-times[-1])>.0001:
            raise ValueError("Timing drift")
        poses = {}
        results = []
        for i,t in enumerate(times):
            r = assess(i,None,f"pass{cycle}-{i:04}",True,poses)
            poses[i] = np.array(r["x"])
            results.append(r)
            ref = cv2.imread(str(job/f"ref{i:04}.png"))
            before = cv2.imread(str(job/"fit0000-0.png"))
            after = cv2.imread(str(job/(r["tag"]+".png")))
            panels = [ref,cv2.resize(before,ref.shape[:2]),after]
            for panel,label in zip(panels,["REFERENCE","REST","GODOT REPLAY"]):
                cv2.putText(panel,label,(14,32),cv2.FONT_HERSHEY_SIMPLEX,.7,(20,25,30),2)
            cv2.imwrite(str(job/f"comparison{i:04}.png"),np.hstack(panels))
        failed = [r for r in results if r["reasons"]]
        report["replays"].append(dict(export=exported,results=results))
        print("replay",cycle,"failed",[r["frame"] for r in failed],flush=True)
        if not failed or cycle+1==c["passes"]:
            break
        # Subdivide bad intervals. A temporal failure at an existing key can
        # originate on either side of it, so inspect both adjacent frames.
        extra = set()
        for r in failed:
            i = r["frame"]
            extra.update([i] if i not in keys else [i-1,i+1])
        extra = sorted(i for i in extra if 0<=i<len(times) and i not in keys)
        if not extra:
            break
        report["inserted"].append(extra)
        if not all(fit(i) for i in extra):
            return finish("blocked on refinement")
    report["unresolved"] = failed
    for distance in (1.25,2.4):
        studio.call("play",t=times[len(times)//2],size=c["high"],
                    file=f"view-{distance}",distance=distance)
    lines = ["ffconcat version 1.0"]
    for i,dt in enumerate(np.r_[np.diff(times),np.diff(times)[-1]]):
        lines.extend([f"file comparison{i:04}.png","option framerate 1000",f"duration {dt:.9f}"])
    (job/"list.txt").write_text("\n".join(lines)+"\n")
    ff("-f","concat","-safe","0","-i",job/"list.txt","-fps_mode","vfr","-pix_fmt","yuv420p",
       "-c:v","libx264","-threads",3,job/"comparison.mp4")
    return finish("unresolved" if failed else "review required")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("job",type=Path)
    parser.add_argument("--godot",default=os.getenv("GODOT","godot"))
    parser.add_argument("--profile",type=Path,default=HERE/"walk.json")
    parser.add_argument("--video",type=Path)
    parser.add_argument("--landmarks",type=Path)
    parser.add_argument("--crop")
    args = parser.parse_args()
    if bool(args.video)!=bool(args.landmarks) or (args.crop and not args.video):
        parser.error("External video requires synchronized landmarks")
    cfg = json.loads(args.profile.read_text())
    if args.job.exists() and any(args.job.iterdir()) and not (args.job/"config.json").exists():
        parser.error("Use an empty job folder or an existing match job")
    if cfg["passes"]<1 or not 0<=cfg["alpha"]<=1:
        parser.error("Invalid pass count or alpha")
    s = Studio(args.job.resolve(),cfg,args.godot)
    try:
        ok = run(s,args)
    finally:
        if s.proc.poll() is None:
            s.call("exit")
    raise SystemExit(0 if ok else 1)
