"""Summarize standalone Godot GI runs without pooling hardware or resolutions."""
import csv
import json
import math
import statistics as stats
import sys
from pathlib import Path


def percentile(values, quantile):
    return sorted(values)[math.ceil(len(values) * quantile) - 1] if values else None


def summarize(run):
    result = []
    for label, shot in run["frames"].items():
        variant, name = label.split("_", 1)
        scene, rep = name.rsplit("_", 1)
        data = [row for row in shot["data"] if row[0] >= 0]
        row = dict(variant=variant, scene=scene, rep=rep, frames=len(data),
                   warmup_max_ms=max(f[1] for f in shot["data"] if f[0] < 0),
                   enabled=shot["gi"], cell=shot["cell"], cascades=shot["cascades"],
                   vram=shot["vram"] or None)
        for index, counter in enumerate(("frame", "gpu", "cpu_render", "process", "calls", "primitives"), 1):
            values = [f[index] for f in data if f[index] and f[index] > 0]
            row[counter] = stats.median(values) if values else None
            if index <= 2:
                row[counter + "_p95"] = percentile(values, .95)
                row[counter + "_p99"] = percentile(values, .99)
                row[counter + "_worst"] = max(values, default=None)
                row[counter + "_valid"] = len(values)
        times = sorted((f[1] for f in data), reverse=True)
        row.update(fps=1000/stats.mean(times), low1=1000/stats.mean(times[:math.ceil(len(times)/100)]),
                   over33=sum(t > 33.3 for t in times), over50=sum(t > 50 for t in times))
        result.append(row)
    off = {(r["scene"], r["rep"]): r["gpu"] for r in result if r["variant"] == "off"}
    for row in result:
        base = off.get((row["scene"], row["rep"]))
        row["paired_gpu_delta"] = row["gpu"] - base if base and row["gpu"] else None
        yield {k: round(v, 4) if isinstance(v, float) else v for k, v in row.items()}


if __name__ == "__main__":
    for directory in map(Path, sys.argv[1:]):
        run = json.loads((directory / "run.json").read_text())
        rows = list(summarize(run))
        with (directory / "summary.csv").open("w", newline="") as output:
            writer = csv.DictWriter(output, fieldnames=rows[0], lineterminator="\n")
            writer.writeheader()
            writer.writerows(rows)
        print(directory, run["engine"], run["gpu"], run["resolution"], run["scale"])
        for scene, variant in sorted({(r["scene"], r["variant"]) for r in rows}):
            group = [r for r in rows if (r["scene"], r["variant"]) == (scene, variant)]
            print(scene, variant, len(group), *(round(stats.median(v), 3) if v else "NA"
                  for key in ("gpu", "paired_gpu_delta", "frame_p95", "frame_p99")
                  for v in [[r[key] for r in group if r[key] is not None]]))
