"""Rank 1.2 km districts on the 20 m reconnaissance grid. North is up."""
import sys
from pathlib import Path

import numpy as np
from scipy.ndimage import uniform_filter, maximum_filter, minimum_filter


def coarse(survey):
    # Read stripes so the 400 M full resolution samples never need copying together.
    dem = np.empty((1000, 1000), dtype=np.float32)
    for i in range(0, 1000, 10):
        dem[i:i+10] = survey[i*20:(i+10)*20].reshape(10, 20, 1000, 20).mean((1, 3))
    return dem


def candidates(dem):
    # Windows are centred on cell edges. Reject sites without 2.4 km of scenery.
    valid = np.isfinite(dem)
    h = np.nan_to_num(dem)
    grade = np.hypot(*np.gradient(h, 20))
    relief = maximum_filter(h, 60) - minimum_filter(h, 60)
    void = minimum_filter(valid, 300) == 0
    steep = uniform_filter((grade > 0.62).astype('f'), 60)
    bench = uniform_filter((grade < 0.19).astype('f'), 12)
    height = uniform_filter(h, 8)
    margin = uniform_filter((grade > 0.5).astype('f'), 60)
    mid = uniform_filter((grade > 0.5).astype('f'), 48)
    # The inner 960 m square should be easier to cross than the perimeter.
    rim = (margin - 0.64 * mid) / 0.36
    out = []
    for z, x in zip(*np.where((~void) & (relief >= 175) & (relief <= 310))):
        if min(x, z, 1000-x, 1000-z) < 150 or x % 4 or z % 4:
            continue
        top = height[z-25:z-6, x-23:x+8]
        low = height[z-5:z+19, x+10:x+23]
        high = np.max(top)
        lake = np.min(low)
        if high-lake < 105 or height[z, x] < lake+20:
            continue
        upper = bench[z-25:z-6, x-23:x+8][top > high-40]
        valley = bench[z-5:z+19, x+10:x+23][low < lake+15]
        core = bench[z-10:z+12, x-12:x+9]
        if valley.max() < 0.28 or core.mean() < 0.14:
            continue
        rank = (1.4 * (high-lake)/relief[z,x] + upper.max() + valley.max()
                + core.mean()*1.5 + rim[z,x] + min(0.16, steep[z,x])*3
                - max(0, relief[z,x]-240)*0.006 - mid[z,x]*0.75)
        out.append((float(rank), 420000+int(x)*20, 4420000-int(z)*20,
                    float(relief[z,x]), float(high), float(lake), float(steep[z,x])))
    keep = []
    for row in sorted(out, reverse=True):
        if all(np.hypot(row[1]-other[1], row[2]-other[2]) >= 1000 for other in keep):
            keep.append(row)
        if len(keep) == 12:
            break
    return keep


if __name__ == "__main__":
    cache = Path(sys.argv[1])
    dem = coarse(np.load(cache / "survey.npy", mmap_mode="r"))
    np.save(cache / "coarse.npy", dem)
    print("Score   East    North  Range    High    Low   Steep")
    for row in candidates(dem):
        print("%5.2f %7d %8d %5.1f %7.1f %7.1f %5.1f%%" % (*row[:-1], row[-1]*100))
