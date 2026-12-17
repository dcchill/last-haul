"""Check finger chains on the exported reload or gun.py playback."""
import argparse
import json
from pathlib import Path
import subprocess

import cv2
import imageio_ffmpeg
import numpy as np
from scipy.spatial.transform import Rotation

from fit_fingers import names, DIGITS, planes, gaps, chain


def interval(row):
    if "f" not in row:
        return "support"
    f = row["f"]
    if f == 0 or f == 1:
        return "support"
    if row["empty"]:
        if .165 <= f <= .355:
            return "strip"
        if .395 <= f <= .64:
            return "insert"
    elif .19 <= f <= .62 or .70 <= f <= .79:
        return "insert"
    return None


def check(rows, calibration):
    surfaces = {k:planes(v["vertices"]) for k,v in calibration.items() if "vertices" in v}
    labels = names("L")+names("R")
    previous = {}
    results = []
    issues = []
    for i,row in enumerate(rows):
        sample = np.array([row["fingers"][label] for label in labels])
        if not np.isfinite(sample).all():
            raise ValueError(f"Invalid joint at frame {i}")
        take = ("empty" if row["empty"] else "tac") if "empty" in row else "hold"
        rot = Rotation.from_quat(sample[:,6:])
        old, time = previous.get(take,(rot,row["t"]))
        step = (old.inv()*rot).magnitude()
        previous[take] = rot,row["t"]
        result = dict(take=take,frame=row.get("i",row.get("frame")),step_degrees=float(np.rad2deg(step.max())),
                      fastest=labels[step.argmax()],contacts={})
        if result["step_degrees"] > 45 * 60 * (row["t"]-time):
            issues.append([i,"abrupt rotation",result["fastest"]])
        for side,mode in enumerate([interval(row),"right"]):
            if not mode:
                continue
            points = chain(sample[15*side:15*side+15].reshape(5,3,-1))
            if mode in ("strip","insert"):
                tr = np.array(row["held"]).reshape(4,3)
                points = (points-1000*tr[3])@tr[:3].T
            clearance = gaps(points,surfaces[mode]).min((1,2))
            result["contacts"][mode] = dict(zip(DIGITS,clearance.round(3).tolist()))
            for j,value in enumerate(clearance):
                if value < -3 or (value>6 and not (mode=="right" and j==1)):
                    issues.append([i,mode,DIGITS[j],float(value)])
        results.append(result)
    return dict(samples=results,issues=issues,units="estimated surface gap in mm, negative inside")


def video(job, rows, fps, before):
    # Use the same crop on both takes to avoid hiding differences by reframing.
    width = 1440 if before else 720
    cmd = [imageio_ffmpeg.get_ffmpeg_exe(),"-loglevel","error","-y","-f","rawvideo",
           "-pix_fmt","bgr24","-s",f"{width}x480","-r",str(fps),"-i","-",
           "-c:v","libx264","-threads","3","-pix_fmt","yuv420p","-crf","16",str(job/"fingers.mp4")]
    with subprocess.Popen(cmd,stdin=subprocess.PIPE) as encoder:
        for row in rows:
            name = ("empty" if row["empty"] else "tac")+f"{row['i']:04}.png"
            panels = []
            for path in ([before,job] if before else [job]):
                frame = cv2.imread(str(path/name))
                crop = cv2.resize(frame[220:540,170:650],(720,480))
                label = "BEFORE" if path==before else "FITTED"
                cv2.putText(crop,f"{label}    {name[:-4]}",(16,30),0,.65,(20,30,40),2)
                panels.append(crop)
            encoder.stdin.write(np.hstack(panels).tobytes())
        encoder.stdin.close()
        if encoder.wait():
            raise RuntimeError("Encoding failed")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("job",type=Path)
    parser.add_argument("calibration",type=Path)
    parser.add_argument("--before",type=Path)
    args = parser.parse_args()
    job = args.job
    gun = (job/"gun-report.json").exists()
    if gun:
        match = json.loads((job/"gun-report.json").read_text())
        if not match["passes"]:
            raise ValueError("No gun playback available. Inspect gun-report.json")
        if match["item"] != "rifle_m4_carbine":
            raise ValueError("This contact calibration requires the M4")
        rows = match["passes"][-1]
        markers = json.loads((job/"markers.json").read_text())
        for row in rows:
            row["t"] = markers[row["frame"]]["t"]
    else:
        rows = json.loads((job/"trace.json").read_text())
        for row in rows:
            row["t"] = row["f"] * (2.9 if row["empty"] else 2.3)
    report = check(rows,json.loads(args.calibration.read_text()))
    (job/"finger-report.json").write_text(json.dumps(report,indent=2,allow_nan=False))
    print(len(rows),"frames",len(report["issues"]),"flags, largest step",
          max(r["step_degrees"] for r in report["samples"]))
    if not gun:
        fps = round((len(rows)-2)/5.2)
        if fps in (30,60):
            if args.before and len(json.loads((args.before/"trace.json").read_text()))!=len(rows):
                raise ValueError("Mismatched review frame rates")
            video(job,rows,fps,args.before)
    if report["issues"]:
        print(report["issues"][:3])
        raise SystemExit(1)
