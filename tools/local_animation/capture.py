"""Private file protocol for the isolated review project and lossless reference cache."""
import hashlib
import json
from pathlib import Path
import re
import subprocess
import time

import cv2
import imageio_ffmpeg
import numpy as np

FF = imageio_ffmpeg.get_ffmpeg_exe()
HERE = Path(__file__).resolve().parent


def save(path, obj):
    tmp = path.with_suffix(".part")
    tmp.write_text(json.dumps(obj, allow_nan=False, indent=2))
    tmp.replace(path)


def ff(*args):
    return subprocess.run([FF, "-y", "-threads", "3", *map(str, args)],
                          stderr=subprocess.PIPE, check=True, text=True).stderr


class Studio:
    def __init__(self, job, cfg, godot):
        self.job = job
        self.cfg = cfg
        job.mkdir(parents=True, exist_ok=True)
        cfg["asset_hashes"] = {}
        for k in ["model", "library"]:
            cfg[k] = Path(cfg[k]).resolve().as_posix()
            cfg["asset_hashes"][k] = hashlib.sha256(Path(cfg[k]).read_bytes()).hexdigest()
        config = job/"config.json"
        if config.exists() and json.loads(config.read_text()) != cfg:
            raise ValueError("Changed configuration. Use a fresh job.")
        save(config, cfg)
        for name in ["reply.json", "request.json"]:
            (job/name).unlink(missing_ok=True)
        self.proc = subprocess.Popen([godot, "--path", HERE, "--audio-driver", "Dummy",
                                     "--resolution", "640x640", "--script", "match.gd",
                                     "--", job.as_posix()], stdout=(job/"worker.log").open("w"),
                                     stderr=subprocess.STDOUT)
        self.info = self.receive()
        print(self.info["gpu"], self.info["count"], flush=True)

    def receive(self):
        path = self.job/"reply.json"
        start = time.monotonic()
        while not path.exists():
            if self.proc.poll() is not None or time.monotonic()-start > 30:
                self.proc.kill()
                raise RuntimeError((self.job/"worker.log").read_text()[-1500:])
            time.sleep(.005)
        result = json.loads(path.read_text())
        path.unlink()
        return result

    def call(self, mode, **kwargs):
        save(self.job/"request.json", dict(mode=mode, **kwargs))
        if mode != "exit":
            return self.receive()
        self.proc.wait(timeout=10)

    def reference(self):
        c, job = self.cfg, self.job
        video = job/"take.mkv"
        if not video.exists() or not (job/"timestamps.json").exists():
            for i in range(c["frames"]):
                data = self.call("reference", t=i/c["fps"], file=f"source{i:04}", size=c["high"])
                # Separate optical marker panels avoid contaminating the beauty pass.
                im = cv2.imread(str(job/f"source{i:04}.png"))
                panels = [im]
                for view in range(2):
                    channels = [np.zeros(im.shape[:2],np.uint8) for _ in range(3)]
                    for j,p in enumerate(data["points"]):
                        xy = np.array(p[view*2:view*2+2])*c["high"]
                        # One channel per group. Avoid losing adjacent finger dots.
                        cv2.circle(channels[j%3],tuple(np.rint(xy*16).astype(int)),32,
                                   color(j),-1,cv2.LINE_8,4)
                    panels.append(cv2.merge(channels))
                if not cv2.imwrite(str(job/f"capture{i:04}.png"),np.hstack(panels)):
                    raise IOError(i)
            ff("-framerate", c["fps"], "-i", job/"capture%04d.png", "-c:v", "ffv1",
               "-pix_fmt","bgr0",video)
        return video


def color(j):
    return 20+24*(j//3)


def decode(path):
    frame = cv2.imread(str(path))
    front,side = np.hsplit(frame,2)
    points,confidence = np.zeros((26,4)),np.zeros((26,4))
    for k,panel in enumerate((front,side)):
        channels = cv2.split(panel)
        for j in range(26):
            pixels = cv2.findNonZero(cv2.inRange(channels[j%3],color(j),color(j)))
            if pixels is not None and len(pixels)>=5:
                points[j,2*k:2*k+2] = pixels.reshape(-1,2).mean(0)/len(panel)
                confidence[j,2*k:2*k+2] = 1
    return points,confidence


def observations(job,video,size,count):
    from concurrent.futures import ThreadPoolExecutor
    path = job/"observations.json"
    if not path.exists():
        ff("-i",video,"-vf",f"crop={2*size}:{size}:{size}:0","-fps_mode","passthrough",
           "-start_number",0,job/"dots%04d.png")
        with ThreadPoolExecutor(max_workers=3) as workers:
            data = list(workers.map(decode,[job/f"dots{i:04}.png" for i in range(count)]))
        save(path,np.array(data).tolist())
    d = np.array(json.loads(path.read_text()))
    return d[:,0],d[:,1]


def extract(job, video, crop=None):
    digest = hashlib.sha256(video.read_bytes()).hexdigest()
    path = job/"timestamps.json"
    if path.exists():
        record = json.loads(path.read_text())
        if [digest, crop] != record["source"]:
            raise ValueError("Source changed")
    else:
        filters = ("crop="+crop+"," if crop else "")+"showinfo"
        log = ff("-copyts", "-i", video, "-vf", filters, "-fps_mode", "passthrough",
                 "-start_number", 0, job/"ref%04d.png")
        base = re.search(r"config in time_base: (\d+)/(\d+)", log)
        pts = [int(v) for v in re.findall(r"n:\s*\d+\s+pts:\s*(-?\d+)", log)]
        record = dict(source=[digest, crop], pts=pts, base=list(map(int, base.groups())))
        save(path, record)
    a, b = record["base"]
    t = np.array(record["pts"], dtype=np.int64)
    if len(t)<2 or np.any(np.diff(t)<=0):
        raise ValueError("Missing or unordered timestamps")
    return (t-t[0])*a/b

