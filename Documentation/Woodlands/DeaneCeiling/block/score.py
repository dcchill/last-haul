"""Report matched image changes and render counters. Run in the evidence directory."""
import csv
from pathlib import Path
import numpy as np
from PIL import Image

for key in ("entry","tray","road","pane","neutral","ceiling","bay"):
    paths = [Path(f"{key}{side}.png") for side in (0,1)]
    images = [np.asarray(Image.open(path).convert("RGB"),dtype=np.int16) for path in paths]
    assert images[0].shape == images[1].shape
    d = np.abs(images[1]-images[0]).mean(axis=-1)
    print(key, images[0].shape, "mean |RGB|, % >8",round(d.mean(),3),round(100*(d>8).mean(),3))
    for path in [Path(key+ext) for ext in (".csv","4k.csv")]:
        if not path.exists():
            continue
        print(path)
        with path.open() as f:
            rows = list(csv.DictReader(f))
        for side in ("0","1"):
            samples = [r for r in rows if r["b"]==side]
            assert len({r["block"] for r in samples})==3
            def column(name):
                return np.array([float(r[name]) for r in samples])
            print(side,len(samples),"total ms p50/95/99/max",np.round(np.percentile(column("total_us")/1000,[50,95,99,100]),3),
                  "GPU CPU VRAM draws prim cells",*[round(float(np.median(column(k))),3) for k in ("gpu_ms","cpu_ms","vram","calls","primitives","cells")])

# Normalized regions on tile rows above the aisle and near the right window.
for key in ("ceiling","bay"):
    for suffix in ("0","off","1"):
        im = np.asarray(Image.open(key+suffix+".png").convert("RGB"))
        h,w = im.shape[:2]
        print(key,suffix,"display luma",*[round(float(np.mean(im[int(h*.09):int(h*.17),int(w*x):int(w*(x+.075))] @ [.2126,.7152,.0722])),1) for x in (.18,.48,.72)])

with open("../A.csv") as f:
    baseline = list(csv.reader(f))
for side in ("portal","reflection","transfer"):
    with open(side+".csv") as f:
        trace = list(csv.reader(f))
    assert len(trace)==len(baseline)==167
    assert all(a[:10]==b[:10] for a,b in zip(trace,baseline)), side
    print(side,"matched walk",len(trace)-1)
