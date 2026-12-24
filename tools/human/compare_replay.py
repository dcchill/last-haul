#!/usr/bin/env python3
"""Summarize two private weapon replay directories without reading player saves."""
import argparse
import csv
import json
import math
import statistics
from pathlib import Path


def percentile(values, quantile):
    if not values:
        return None
    return sorted(values)[min(len(values) - 1, math.ceil(len(values) * quantile) - 1)]


def stats(values):
    return {"median": statistics.median(values), "p95": percentile(values, .95),
            "p99": percentile(values, .99), "max": max(values)} if values else {}


def read(folder):
    with (folder / "trace.csv").open() as stream:
        rows = list(csv.DictReader(stream))
    with (folder / "events.csv").open() as stream:
        events = list(csv.DictReader(stream))
    if not rows or any(None in row.values() for row in rows):
        raise ValueError(f"Incomplete trace in {folder}")
    return rows, events, json.loads((folder / "manifest.json").read_text())


def numeric(rows, key):
    return [float(row[key]) for row in rows if key in row]


def vector(row, prefix):
    return [float(row[prefix + axis]) for axis in "xyz"]


def summarize(rows, events):
    poses = [vector(row, "pos_") + vector(row, "rot_") + vector(row, "scale_") for row in rows]
    movement = {}
    for name, start, end in [("movement", 1, 4.9), ("sprint", 3.2, 4),
                             ("aim", 5, 6.3), ("firing", 6.3, 8.7), ("handling", 8.7, 15)]:
        section = [row for row in rows if start <= float(row["time"]) < end]
        motion_mm = [math.dist(vector(a, "pos_"), vector(b, "pos_")) * 1000
                     for a, b in zip(section, section[1:])]
        movement[name] = stats(motion_mm)
    frame = numeric(rows, "draw_ms")
    result = {
        "frames": len(rows), "duration_s": float(rows[-1]["time"]),
        "shot_events": len(events), "rounds": int(rows[-1]["rounds"]),
        "reserve": int(rows[-1]["reserve"]), "finite_poses": all(math.isfinite(x) for pose in poses for x in pose),
        "max_model_scale_error": max(abs(scale - 1.0) for row in rows for scale in vector(row, "scale_")),
        "model_motion_mm_per_sample": movement,
        "frame_ms": stats(frame), "one_percent_low_fps": 1000 / statistics.mean(sorted(frame)[-max(1, math.ceil(len(frame) / 100)):]),
        "render_cpu_ms": stats(numeric(rows, "cpu_ms")), "render_gpu_ms": stats(numeric(rows, "gpu_ms")),
        "physics_ms": stats(numeric(rows, "physics_ms")),
        "weapon_pose_us": stats(numeric(rows, "weapon_pose_us")), "body_pose_us": stats(numeric(rows, "body_pose_us")),
        "wrist_l_mm": stats([v for v in numeric(rows, "wrist_l_mm") if v >= 0]),
        "wrist_r_mm": stats([v for v in numeric(rows, "wrist_r_mm") if v >= 0]),
        "ram_bytes": stats(numeric(rows, "ram")), "vram_bytes": stats(numeric(rows, "vram")),
        "tablet_frames": sum(row.get("tablet") == "true" for row in rows),
    }
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("candidate", type=Path)
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    old, old_events, old_manifest = read(args.baseline)
    new, new_events, new_manifest = read(args.candidate)
    result = {"baseline": summarize(old, old_events), "candidate": summarize(new, new_events),
              "events_identical": old_events == new_events,
              "event_ammo_identical": [(e["shot"], e["rounds"]) for e in old_events] ==
                                      [(e["shot"], e["rounds"]) for e in new_events],
              "same_settings": old_manifest["settings"] == new_manifest["settings"],
              "same_weapon": old_manifest["item"]["id"] == new_manifest["item"]["id"]}
    text = json.dumps(result, indent=2, allow_nan=False)
    if args.output:
        args.output.write_text(text + "\n")
    else:
        print(text)


if __name__ == "__main__":
    main()
