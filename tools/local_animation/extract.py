"""Sequential CPU Tasks passes. Preserve decoded timestamps and unassigned hands."""
import hashlib
import ctypes
import json
import sys
from pathlib import Path
import av
import mediapipe as mp
from PIL import ImageDraw

src, out, models = map(Path, sys.argv[1:])
vision = mp.tasks.vision
base = mp.tasks.BaseOptions

def points(items):
    return [[p.x,p.y,p.z,p.visibility,p.presence] for p in items]

for kind, name, digest in [
    ("pose","pose_landmarker_lite","59929e1d1ee95287735ddd833b19cf4ac46d29bc7afddbbf6753c459690d574a"),
    ("hand","hand_landmarker","fbc2a30080c3c557093b5ddfc334698132eb341044ccee322ccf8bcf3607cde1")]:
    path = models / (name + ".task")
    if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
        raise ValueError(path)
    opts = dict(base_options=base(model_asset_path=str(path),delegate=base.Delegate.CPU),
                running_mode=vision.RunningMode.VIDEO)
    if kind == "pose":
        task = vision.PoseLandmarker.create_from_options(vision.PoseLandmarkerOptions(**opts))
    else:
        task = vision.HandLandmarker.create_from_options(vision.HandLandmarkerOptions(num_hands=2,**opts))
    counts = [0]*(33 if kind=="pose" else 21)
    detections = [0,0,0]
    i = -1
    last = -1
    with task, av.open(str(src)) as video, (out/(kind+".jsonl")).open("x") as log:
        stream = video.streams.video[0]
        stream.cctx.thread_count = 2
        for i,frame in enumerate(video.decode(stream)):
            if frame.pts is None:
                raise ValueError("Missing PTS")
            if not i:
                start = frame.pts
            t = float((frame.pts-start)*frame.time_base)
            ms = round(1000*t)
            if ms <= last:
                raise ValueError("Non-increasing video timestamp")
            last = ms
            scale = min(1,960/max(frame.width,frame.height))
            rgb = frame.reformat(width=round(frame.width*scale),height=round(frame.height*scale),format="rgb24")
            result = task.detect_for_video(mp.Image(image_format=mp.ImageFormat.SRGB,data=rgb.to_ndarray()),ms)
            groups = getattr(result,kind+"_landmarks")
            detections[len(groups)] += 1
            world = getattr(result,kind+"_world_landmarks")
            record = dict(pts=frame.pts,time_base=str(frame.time_base),t=t,size=[rgb.width,rgb.height],
                          image=list(map(points,groups)),world=list(map(points,world)))
            if kind=="hand":
                record["classification"] = [[[c.category_name,c.score] for c in group] for group in result.handedness]
            print(json.dumps(record,allow_nan=False),file=log)
            for j in range(len(counts)):
                if any(kind=="hand" or min(g[j].visibility or 0,g[j].presence or 0)>=0.6 for g in groups):
                    counts[j]+=1
            if i % 6 == 0:
                im = rgb.to_image()
                draw = ImageDraw.Draw(im)
                for group in groups:
                    for p in group:
                        x,y = p.x*im.width,p.y*im.height
                        draw.ellipse((x-2,y-2,x+2,y+2),fill="cyan")
                im.save(out/f"{kind}-{i:05}.jpg",quality=90)
    if i < 0:
        raise ValueError("No decoded frames")
    counters = (ctypes.c_size_t*9)()
    ok = ctypes.windll.psapi.GetProcessMemoryInfo(ctypes.c_void_p(-1),counters,ctypes.sizeof(counters))
    report = dict(frames=i+1,coverage_frames=counts,model=name,sha256=digest,mediapipe=mp.__version__,
                  delegate="CPU",frames_by_detection_count=detections,
                  peak_mib=round(counters[1]/1048576,1) if ok else None)
    print(report)
    (out/(kind+"-report.json")).write_text(json.dumps(report,indent=2))
