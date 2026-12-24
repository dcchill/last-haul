"""Check Eastern Downtown Godot reports, including repeated stream loads."""
import argparse
import csv
import json
import sys
from pathlib import Path

from .plan import ROOT, require


def report(path):
    facades, shops = {}, {}
    text = path.read_text().split("Godot Engine", 1)[-1]
    for line in text.splitlines():
        require(not line.startswith(("ERROR:", "SCRIPT ERROR:")), line)
        tag, _, payload = line.partition(" ")
        if tag not in ("FACADE", "VACANCY"):
            continue
        key, history, count, data = json.loads(payload)
        dest = facades if tag == "FACADE" else shops
        record = history, count, dict(data)
        require(dest.setdefault(key, record) == record, f"Changed on stream return at {key}")
    return facades, shops


def check(paths, album):
    ids = json.loads((ROOT/"data/puas/richmond/east.json").read_text())["properties"]
    folder = ROOT/"assets/puas/downtown"
    plans = {}
    for key in ids:
        path = folder/("east" if key.startswith("east_") else "")/(key+".json")
        plans[key] = json.loads(path.read_text())
    entered = {k for k, p in plans.items() if p["access"] != "inaccessible"}
    facades, shops = report(paths[0])
    require(set(facades) == set(ids) and set(shops) == entered, "Incomplete district report")
    for path in paths[1:]:
        other, rooms = report(path)
        require(other == facades and rooms == shops, f"Different placement counts in {path}")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(["id", "access", "history", "boarded_display_or_window", "plants",
                     "stock_removed", "floor_details_by_room", "day_views"])
    for key, plan in plans.items():
        history, closed, plants = facades[key]
        state, removed, traces = shops.get(key, (history, 0, {}))
        reachable = {r["id"] for r in plan["rooms"] if r["reachable"]}
        require(history == state and traces.keys() <= reachable, "Invalid room state at "+key)
        require(0 <= removed <= sum(len(f["stock"]) for f in plan["fixtures"]), key)
        frames = json.loads((album/key/"day/frames.json").read_text())
        require(frames["parcel"] == key and frames["released"] == (plan["access"] == "conditional"), key)
        require(frames["views"] and all((album/key/"day"/(v+".jpg")).is_file() for v in frames["views"]), key)
        writer.writerow([key, plan["access"], history, int(closed), sum(plants.values()), removed,
                         " ".join(f"{k}={v}" for k, v in sorted(traces.items())),
                         " ".join(sorted(frames["views"]))])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("album", type=Path)
    parser.add_argument("logs", type=Path, nargs="+")
    args = parser.parse_args()
    check(args.logs, args.album)
