"""Camera-relative, two-grip weapon motion review on the actual view hands."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import time

import cv2
import numpy as np
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation

from capture import Studio, save, ff, extract
from compare import mask


class Gun(Studio):
    def __init__(self, job, godot, item):
        job.mkdir(parents=True,exist_ok=False)
        self.job = job
        self.proc = subprocess.Popen([godot,"--path",".","--rendering-method","gl_compatibility",
            "--resolution","960x540","--position","-5000,-5000","--audio-driver","Dummy","--log-file",job/"engine.log",
            "res://tools/animation_review/gun_match.tscn","--",job.as_posix(),item],
            env={**os.environ,"APPDATA":str(job/"profile")},stdout=(job/"worker.log").open("w"),
            stderr=subprocess.STDOUT)
        self.info = self.receive()
        self.local = np.array(self.info["local"])
        self.f = .5/np.tan(np.deg2rad(self.info["fov"])/2)

    def project(self,x):
        p = Rotation.from_rotvec(x[3:]).apply(self.local)+x[:3]
        return .5+p[:,:2]*[-self.f*9/16,self.f]/p[:,2:]


def key(t,x):
    return dict(t=t,p=x[:3].tolist(),q=Rotation.from_rotvec(x[3:]).as_quat().tolist())


def run(g,args):
    start = time.monotonic()
    job = g.job
    if args.video:
        video = args.video
        source = json.loads(args.markers.read_text())
    else:
        if args.stride:
            fps = 60
            source = [g.call("stride", phase=i/fps*args.stride*2*np.pi, file=f"source{i:04}")
                      for i in range(150)]
        else:
            fps = 30
            source = [g.call("source",t=i/fps,file=f"source{i:04}") for i in range(73)]
        for s in source:
            s["confidence"] = [1]*8
        video = job/"take.mkv"
        ff("-framerate",fps,"-i",job/"source%04d.png","-c:v","ffv1",video)
    times = extract(job,video)
    if len(source)!=len(times) or len(times)<2:
        raise ValueError("Mismatched gun marker count")
    if args.video and not np.allclose([s["t"] for s in source],times,atol=.0001,rtol=0):
        raise ValueError("Marker timestamp mismatch")
    save(job/"markers.json",[{**s,"t":t} for s,t in zip(source,times)])
    targets = np.array([s["uv"] for s in source],float)
    joints = np.array([s["joints"] for s in source],float)
    if targets.shape!=(len(times),4,2) or joints.shape!=(len(times),4,3):
        raise ValueError("Need four gun markers and four arm joints per timestamp")
    if not np.isfinite(targets).all() or not np.isfinite(joints).all():
        raise ValueError("Missing observations")
    report = dict(item=args.item,rig=g.info,stride_hz=args.stride,attempts=[],passes=[],insertions=[],approved=False,
                  review=["Finger contact and mesh intersections require visual review"])
    keys = {}
    rest = np.r_[g.info["hip"],np.zeros(3)]

    def finish(reason):
        report["status"] = reason
        report["seconds"] = time.monotonic()-start
        report["keys"] = [key(times[i],keys[i]) for i in sorted(keys)]
        save(job/"gun-report.json",report)
        print(reason,len(keys),"keys",flush=True)
        return reason=="review required"

    for i,s in enumerate(source):
        certainty = np.asarray(s.get("confidence",[] if args.video else [1]*8))
        if (certainty.shape!=(8,) or not np.isfinite(certainty).all() or
                certainty.min()<.6 or certainty.max()>1 or
                np.any((targets[i]<0)|(targets[i]>1))):
            report["unresolved"] = dict(frame=i,reason="missing or unreliable tracks")
            return finish("blocked observations")

    def measure(i,tag,x=None):
        data = (g.call("play",file=tag,t=times[i]) if x is None else
                g.call("pose",file=tag,**key(times[i],x)))
        frame = cv2.imread(str(job/f"ref{i:04}.png"))
        image = cv2.imread(str(job/(tag+".png")))
        if frame.shape!=image.shape:
            raise ValueError("Need calibrated 960x540 reference")
        a,b = mask(frame),mask(image)
        iou = float((a&b).sum()/max(1,(a|b).sum()))
        uv = np.array(data["uv"])
        if x is not None and np.max(abs(g.project(x)-uv))>.0001:
            raise ValueError("Camera calibration mismatch")
        err = np.linalg.norm((targets[i]-uv)*[960,540],axis=1)
        delta = np.linalg.norm(joints[i]-data["joints"],axis=1)
        confidence = np.array(source[i].get("confidence",[1]*8))
        score = (.45*(confidence[:4]*np.maximum(0,1-err/60)).mean()
                 +.35*(confidence[4:]*np.maximum(0,1-delta/.1)).mean()+.2*iou)
        reasons = []
        if score<.9: reasons.append("similarity")
        if max(err)>6: reasons.append("gun marker")
        if max(delta)>.015: reasons.append("arm joint")
        if max(data["drift"])>.001: reasons.append("grip drift")
        if iou<.93: reasons.append("silhouette")
        overlay = cv2.addWeighted(frame,.5,image,.5,0)
        overlay[a&~b] = (0,80,255)
        overlay[b&~a] = (255,170,0)
        for p,q in zip(targets[i],uv):
            start,end = [tuple(np.rint(v*[960,540]).astype(int)) for v in (p,q)]
            cv2.circle(overlay,start,5,(0,255,255),1)
            cv2.arrowedLine(overlay,start,end,(0,0,255),2)
        if not cv2.imwrite(str(job/(tag+"-review.png")),np.hstack([frame,image,overlay])):
            raise IOError(tag)
        return dict(frame=i,file=tag,score=float(score),iou=iou,marker_px=err.tolist(),
                    joint_m=delta.tolist(),grip_m=data["drift"],fingers=data["fingers"],reasons=reasons)

    def fit(i):
        prior = max((k for k in keys if k<i),default=None)
        x = rest if prior is None else keys[prior]
        best = None
        for step,budget in enumerate([0,5,25,60]):
            if budget:
                if step==3:
                    x = rest
                fit_result = least_squares(lambda z: ((g.project(z)-targets[i])*[960,540]).ravel(),
                    x,bounds=([-.5,-.6,-1,-2,-2,-2],[.6,.4,-.15,2,2,2]),max_nfev=budget)
                x = fit_result.x
            rec = measure(i,f"fit{i:04}-{step}",x)
            rec["pose"] = key(times[i],x)
            report["attempts"].append(rec)
            if best is None or best["score"]<rec["score"]:
                best = rec
            if not rec["reasons"]:
                keys[i] = x
                return True
        report["unresolved"] = best
        return False

    speed = np.linalg.norm(np.diff(targets,axis=0)*[960,540],axis=2).max(1)/np.diff(times)
    picked = [0]
    for i,v in enumerate(speed,1):
        gap = .2 if v<40 else .1 if v<250 else .05
        if times[i]-times[picked[-1]]>=gap-.001:
            picked.append(i)
    for i in sorted(set(picked+[len(times)-1])):
        if not fit(i):
            return finish("blocked at key")
    for cycle in range(4):
        order = sorted(keys)
        for a,b in zip(order,order[1:]):
            dt = times[b]-times[a]
            rot = Rotation.from_rotvec([keys[a][3:],keys[b][3:]])
            if (rot[0].inv()*rot[1]).magnitude()>10*dt or np.linalg.norm(keys[b][:3]-keys[a][:3])>2*dt:
                report["unresolved"] = [a,b]
                return finish("temporal discontinuity")
        export = g.call("export",keys=[key(times[i],keys[i]) for i in order])
        if abs(export["duration"]-times[-1])>.0001:
            return finish("timing drift")
        frames = [measure(i,f"pass{cycle}-{i:04}") for i in range(len(times))]
        report["passes"].append(frames)
        bad = [r["frame"] for r in frames if r["reasons"]]
        print("pass",cycle,"failed",bad,flush=True)
        if not bad or cycle==3 or any(i in keys for i in bad):
            break
        report["insertions"].append(bad)
        if not all(fit(i) for i in bad):
            return finish("blocked during insertion")
    report["unresolved"] = bad
    report["cancel"] = [g.call("cancel",t=times[-1]*fraction) for fraction in (.1,.3,.5,.7,.9)]
    if any(test["unrestored"] for test in report["cancel"]):
        return finish("failed cancellation")
    lines = ["ffconcat version 1.0"]
    for i,dt in enumerate(np.r_[np.diff(times),np.diff(times)[-1]]):
        lines.extend([f"file pass{cycle}-{i:04}-review.png","option framerate 1000",f"duration {dt:.9f}"])
    (job/"list.txt").write_text("\n".join(lines)+"\n")
    ff("-f","concat","-safe","0","-i",job/"list.txt","-fps_mode","vfr",
       "-c:v","libx264","-threads",3,"-pix_fmt","yuv420p",job/"gun.mp4")
    return finish("unresolved" if bad else "review required")


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("job",type=Path)
    parser.add_argument("--item",default="rifle_m4_carbine")
    parser.add_argument("--godot",default=os.getenv("GODOT","godot"))
    parser.add_argument("--video",type=Path)
    parser.add_argument("--markers",type=Path)
    parser.add_argument("--stride",type=float,help="Controlled two-grip carry replay at this stride frequency in Hz")
    args = parser.parse_args()
    if args.item != "rifle_m4_carbine" and args.stride is None and not args.video:
        parser.error("Choose --stride for the controlled carry or provide calibrated footage")
    if args.stride is not None and (args.item=="rifle_m4_carbine" or args.video or not 0 < args.stride < 4):
        parser.error("Use a non-M4 item and a positive stride frequency under 4 Hz without external video")
    if bool(args.video)!=bool(args.markers):
        parser.error("Provide both video and calibrated marker stream")
    g = Gun(args.job.resolve(),args.godot,args.item)
    try:
        ok = run(g,args)
    finally:
        if g.proc.poll() is None:
            g.call("exit")
    raise SystemExit(0 if ok else 1)
