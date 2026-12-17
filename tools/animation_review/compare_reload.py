"""Compare the supplied 60 Hz recording with a full reload.tscn pass."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess

import cv2
import imageio_ffmpeg
import numpy as np

parser = argparse.ArgumentParser()
parser.add_argument("video",type=Path)
parser.add_argument("job",type=Path)
args = parser.parse_args()
root = args.job
trace = json.loads((root/"trace.json").read_text())
fps = round((len(trace)-2)/5.2)
assert fps in (30,60)
source = cv2.VideoCapture(str(args.video))
assert abs(source.get(cv2.CAP_PROP_FPS)-60)<.01
report = dict(source_sha256=hashlib.sha256(args.video.read_bytes()).hexdigest())
index = 0
for name,start,duration,seed,x,y in [("tac",9.25,2.75,9.92,345,110),("empty",13.83,2.17,14.52,333,89)]:
    source.set(cv2.CAP_PROP_POS_FRAMES,round(start*60))
    frames = [cv2.resize(source.read()[1],(640,360)) for _ in range(round(duration*60)+1)]
    center = frames[round((seed-start)*60)]
    template = cv2.cvtColor(center,cv2.COLOR_BGR2GRAY)[y-14:y+14,x-14:x+14]
    rows = [row for row in trace if row["empty"]==(name=="empty")]
    assert len(rows)==round(fps*(2.3 if name=="tac" else 2.9))+1
    metrics = []
    for row in rows:
        f = row["f"]
        frame_id = round(f*(len(frames)-1))
        ref = frames[frame_id].copy()
        im = cv2.imread(str(root/(name+"%04d.png"%row["i"])))
        view = cv2.resize(im,(640,360))
        roi = cv2.cvtColor(ref,cv2.COLOR_BGR2GRAY)[40:220,245:420]
        match = cv2.matchTemplate(roi,template,cv2.TM_CCOEFF_NORMED)
        _,quality,_,(a,b) = cv2.minMaxLoc(match)
        measured = np.array([a+259,b+54])
        projected = np.array(row["anchors"][7])*[640,360]
        reliable = quality>=.8 and (.15<=f<=.85 if name=="tac" else .10<=f<=.70)
        metrics.append(dict(frame=row["i"],source_frame=round(start*60)+frame_id,
                            confidence=quality,xy=measured.tolist(),projection=projected.tolist(),
                            error_px=float(np.linalg.norm(measured-projected)) if reliable else None))
        for pane,label in [(ref,"REFERENCE"),(view,"LAST HAUL")]:
            cv2.putText(pane,label+"   /   "+name.upper(),(14,26),0,.55,(20,26,30),2)
        cv2.imwrite(str(root/f"pair{index:04}.png"),np.hstack([ref,view]))
        cv2.imwrite(str(root/f"game{index:04}.png"),im)
        index += 1
    errors = [m["error_px"] for m in metrics if m["error_px"] is not None]
    print(name,len(errors),"sight samples, median and max px",np.median(errors),max(errors))
    report[name] = metrics

(root/"comparison.json").write_text(json.dumps(report,indent=2))
for pattern,title in [("pair","comparison"),("game","reload")]:
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),"-loglevel","error","-y","-framerate",str(fps),
                    "-i",str(root/(pattern+"%04d.png")),"-c:v","libx264","-crf","16",
                    "-threads","4","-pix_fmt","yuv420p",str(root/(title+".mp4"))],check=True)
    video = cv2.VideoCapture(str(root/(title+".mp4")))
    assert sum(video.read()[0] for _ in range(index))==index
