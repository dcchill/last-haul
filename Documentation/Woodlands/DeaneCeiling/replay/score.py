"""Check matched poses and summarize the archived evidence. Requires Pillow and NumPy."""

import csv
import json
from pathlib import Path
import numpy as np
from PIL import Image

base = Path(__file__).resolve().parent.parent
frames = json.loads((base / "manifest.json").read_text())["frames"]
for view in ("market_in", "market_out", "market_aisles"):
    keys = [view + suffix for suffix in ("_clear", "_occluded")]
    a, b = [frames[k] for k in keys]
    for field in (
        "eye",
        "basis",
        "hour",
        "fov",
        "exposure",
        "wind",
        "wet",
        "sky_time",
        "room",
    ):
        assert a[field] == b[field], (view, field)
    left, right = [
        np.asarray(Image.open(base / (key + ".jpg")), dtype=float) for key in keys
    ]
    diff = abs(left - right).mean(axis=2)
    print(
        view,
        "mean absolute RGB difference",
        round(diff.mean(), 3),
        "fraction > 8",
        round((diff > 8).mean(), 4),
    )


def trace(name):
    with (base / name).open() as source:
        return [row[:10] for row in csv.reader(source)]


assert trace("A.csv") == trace("B.csv") and len(trace("A.csv")) == 167
for path in sorted(base.glob("samples*.csv")):
    data = np.loadtxt(path, skiprows=1, delimiter=",")
    assert len(data) == 600 and np.all(data[:, 9] == 11)
    assert np.array_equal(data[:, 1], np.repeat([0, 1, 1, 0, 0, 1], 100))
    print(
        path.name,
        "A/B total p50 p95 p99 max (ms), median GPU CPU (ms), video bytes, calls, primitives",
    )
    for flag in (0, 1):
        rows = data[data[:, 1] == flag]
        print(
            flag,
            np.percentile(rows[:, 3] / 1000, [50, 95, 99, 100], method="inverted_cdf"),
            np.median(rows[:, 4:9], axis=0).tolist(),
        )
