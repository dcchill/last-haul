"""Reconcile the deployed regional grids with clear-camera origins. Requires NumPy."""
import argparse
import csv
import gzip
import io
import json
import math
from collections import Counter
from pathlib import Path
from struct import Struct

import numpy as np


ROOT = Path(__file__).resolve().parents[2]
TERRAIN = ROOT / "data/terrain"
ENV = ROOT / "Documentation/Environment"
OUT = ENV / "Photoreal"
# Order from wash_flora.gd. Kind 4 is talus, not vegetation.
WASH_KINDS = ("pear", "yucca", "saltbush", "ricegrass", "talus", "sedge")
CHANNELS = ("road", "ice", "yard")
LENGTH = Struct("<I")
XZ = Struct("<12xf28xf")  # Translation of a Godot MultiMesh transform, floats 3 and 11.


def read_csv(path):
    with (ENV / path).open(encoding="utf8", newline="") as src:
        return list(csv.DictReader(src))


def batches():
    """Like washes.delivered(), retaining each serialized batch boundary."""
    data = memoryview(gzip.decompress((TERRAIN / "river_bend_washes.gz").read_bytes()))
    offset = 0

    def block():
        nonlocal offset
        size, = LENGTH.unpack_from(data, offset)
        offset += LENGTH.size
        start = offset
        offset += size
        if not size or offset > len(data):
            raise ValueError(f"Invalid wash block at {start}")
        return data[start:offset]

    json.loads(bytes(block()))
    for _ in range(9):  # Path atlas and two four-block ledge meshes.
        block()
    while offset < len(data):
        tag = data[offset]
        offset += 1
        if tag == 0 and offset == len(data):
            return
        if not 1 <= tag <= len(WASH_KINDS):
            raise ValueError(f"Unexpected wash tag {tag} at {offset - 1}")
        yield WASH_KINDS[tag - 1], XZ.iter_unpack(block())
    raise ValueError("Missing wash terminator")


def badlands():
    grid = {}
    for src in read_csv("Badlands/coverage.csv"):
        x, z, size = (int(src[f]) for f in ("west_m", "north_m", "edge_m"))
        if size != 256 or (x, z) in grid:
            raise ValueError(f"Badlands grid mismatch at {x}, {z}")
        grid[x, z] = dict(
            map="badlands", sector=f"B{x:+d}_{z:+d}", west_m=x, north_m=z, east_m=x+size, south_m=z+size,
            low_m=src["low_m"], high_m=src["high_m"], mean_grade_pct=src["mean_grade_pct"],
            classification=src["survey_class"], policy=src["inspection"], samples=src["samples_in_cordon"],
            plots=src["plots"], sites=src["sites"], roads=src["nearby_roads"], changes=src["new_routes"],
            channel_samples=src["d8_channel_samples"], bank_samples=src["bank_samples"],
            dune_samples=src["dune_samples"], survey_groundcover=src["new_groundcover"],
            wash_groups=0, wash_plant_groups=0, wash_transforms=0, wash_plants=0, wash_in_flight_strip=0,
            **dict.fromkeys(WASH_KINDS, 0))
    totals = Counter()
    for kind, positions in batches():
        touched = set()
        for x, z in positions:
            key = tuple(math.floor((v + 2600) / 256) * 256 - 2600 for v in (x, z))
            row = grid[key]
            row[kind] += 1
            row["wash_transforms"] += 1
            row["wash_plants"] += kind != "talus"
            # Test actual origins against the wash generator's bare runway rectangle.
            row["wash_in_flight_strip"] += -1508 < x < -1020 and -564 < z < 1396
            touched.add(key)
        # One 126 m batch can straddle several 256 m survey sectors.
        for key in touched:
            grid[key]["wash_groups"] += 1
            grid[key]["wash_plant_groups"] += kind != "talus"
        totals[kind] += 1
    if not totals:
        raise ValueError("Empty wash delivery")
    return list(grid.values()), totals


def woodlands():
    return [dict(
        map="woodlands", sector=r["sector"], west_m=int(r["west"]), north_m=int(r["north"]),
        east_m=int(r["east"]), south_m=int(r["south"]), low_m=r["low_y"], high_m=r["high_y"],
        mean_grade_pct=r["mean_grade_pct"], classification=r["classification"], policy=r["scope"],
        changes=r["changes"], original_records=r["original_records"], starts=r["starts"],
        forest_mask_mean=r["mean_forest_mask"], stream_cells=r["stream_cells"], road_cells=r["road_cells"])
        for r in read_csv("Woodlands/sectors.csv")]


def whiteout():
    # See scripts/world/whiteout/terrain.gd and tools/maps/whiteout/build.py.
    n = 601
    offset = 2 * (2 * n**2 + 501**2)
    raw = gzip.decompress((TERRAIN / "whiteout_height.gz").read_bytes())
    heights = np.frombuffer(raw, "<i2", n*n).reshape(n, n) / 100
    masks = np.frombuffer(raw, "u1", offset=offset).reshape(n, n, 3)
    grade = 100 * np.hypot(*np.gradient(heights, 2))
    rows = []
    for j in range(15):
        for i in range(15):
            x, z = -600 + i*80, -600 + j*80
            # Assign shared boundaries once, including the final +600 m rim.
            s = np.s_[j*40:(j+1)*40+(j == 14), i*40:(i+1)*40+(i == 14)]
            region = heights[s]
            counts = dict(zip(CHANNELS, np.count_nonzero(masks[s], axis=(0, 1))))
            labels = [k for k, v in counts.items() if v]
            rows.append(dict(
                map="whiteout", sector=f"W{j+1:02d}_{i+1:02d}", west_m=x, north_m=z, east_m=x+80,
                south_m=z+80, low_m=f"{region.min():.2f}", high_m=f"{region.max():.2f}",
                mean_grade_pct=f"{grade[s].mean():.1f}", samples=region.size,
                classification=" + ".join(labels) or "no feature mask", policy="height and masks only",
                **{k + "_mask_samples": v for k, v in counts.items()}))
    if sum(r["samples"] for r in rows) != n*n:
        raise ValueError("Whiteout grid does not cover the inner raster")
    for k, label in enumerate(CHANNELS):
        if sum(r[label+"_mask_samples"] for r in rows) != np.count_nonzero(masks[:, :, k]):
            raise ValueError(f"Whiteout mask discrepancy for {label}")
    return rows


def attach_stations(rows):
    zone = rows[0]["map"]
    manifest = json.loads((OUT / "before" / zone / "manifest.json").read_text())
    stations = {r["sector"]: [] for r in rows}
    if len(stations) != len(rows):
        raise ValueError(f"Duplicate {zone} sector")
    for frame, info in sorted(manifest["frames"].items()):
        if not frame.endswith("_clear"):
            continue
        eye = info["eye"]
        if isinstance(eye, str):
            eye = eye.strip("()").split(",")
        x, _, z = map(float, eye)
        hits = [r for r in rows if r["west_m"] <= x < r["east_m"] and r["north_m"] <= z < r["south_m"]]
        if len(hits) != 1:
            raise ValueError(f"{zone}/{frame} eye falls in {len(hits)} sectors")
        stations[hits[0]["sector"]].append(frame)
    clear = [name.removesuffix("_clear") for names in stations.values() for name in names]
    if not clear or set(manifest["holdouts"]) - set(clear):
        raise ValueError(f"Missing clear or holdout frame in {zone}")
    for r in rows:
        names = stations[r["sector"]]
        r.update(clear_stations=len(names), room_tagged=sum(bool(manifest["frames"][k]["room"]) for k in names),
                 holdouts=sum(k.removesuffix("_clear") in manifest["holdouts"] for k in names),
                 station_ids=" | ".join(names), visual_status="unassessed")


def generate():
    desert, groups = badlands()
    maps = [desert, woodlands(), whiteout()]
    output = io.StringIO()
    summary = []
    for rows in maps:
        attach_stations(rows)
        occupied = sum(bool(r["clear_stations"]) for r in rows)
        counts = [sum(r[k] for r in rows) for k in ("clear_stations", "room_tagged", "holdouts")]
        summary.append(" | ".join(map(str, [rows[0]["map"].title(), len(rows), *counts,
                                             occupied, len(rows)-occupied])))
    records = [r for rows in maps for r in rows]
    columns = dict.fromkeys(("map", "sector", "west_m", "north_m", "east_m", "south_m", "classification",
                             "clear_stations", "room_tagged", "holdouts", "station_ids", "visual_status", "policy"))
    columns.update(dict.fromkeys(k for r in records for k in r))
    writer = csv.DictWriter(output, fieldnames=columns, lineterminator="\n")
    writer.writeheader()
    writer.writerows(records)

    planted = sum(r["wash_plants"] for r in desert)
    talus = sum(r["talus"] for r in desert)
    surveyed = sum(int(r["survey_groundcover"]) for r in desert)
    reserve = sum(r["wash_transforms"] for r in desert if r["classification"] == "flight reserve")
    inside = sum(r["wash_in_flight_strip"] for r in desert)
    table = "\n".join("| " + row + " |" for row in summary)
    notes = f"""# Regional coverage by camera origin

[Sector inventory](sectors.csv) · [Badlands](before/badlands/manifest.json) · [Woodlands](before/woodlands/manifest.json) · [Whiteout](before/whiteout/manifest.json)

| Map | Sectors | Clear stations | Room tags | Holdouts | Sectors with an eye | Without |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
{table}

Only baseline `*_clear` camera origins count. X increases east and Z south in metres. West and north bounds are inclusive. Aerial, interior and underground cameras count at the same X/Z as the terrain. Room tags reflect supplied metadata and may be incomplete. Holdouts are a subset of the clear stations. An eye can look into a different sector. This GIS inventory makes no visual approval, visibility, traversal or quality claim. A blank cell means the source did not supply that metric.

* **Badlands** preserves the [256 m cordon survey](../Badlands/coverage.csv), including flight reserves, routes and the historical {surveyed:,} groundcover records. The revised [wash stream](../../../data/terrain/river_bend_washes.gz) contains {planted:,} plant origins and {talus:,} talus origins in {sum(groups.values()):,} batches, of which {sum(groups.values())-groups['talus']:,} carry plants. Each transform counts once. Each batch counts in every sector containing at least one of its origins, so group columns cannot be summed for unique totals. The six family columns follow [wash flora](../../../scripts/world/badlands/wash_flora.gd). Counts omit the base vegetation stream, material detail and visibility culling.
  The coarse flight reserve sectors contain {reserve:,} wash origins. Across all sectors, {inside:,} lie inside the [generator's](../../../tools/maps/badlands/washes.py) open exclusion rectangle between X −1508 and −1020 and Z −564 and 1396. This check covers origin coordinates alone. Mesh footprints and flight clearance require live checks.
* **Woodlands** preserves the [survey grid](../Woodlands/sectors.csv), clipped edges, original records, classifications and route protection policies. Its forest mask and road and stream cells describe the source survey. Live placements would require a separate runtime inventory.
* **Whiteout** partitions the [deployed near field](../../../data/terrain/whiteout_height.gz) into 80 m squares. The 601 × 601 signed heights have 2 m spacing and centimetre precision. Mean grade uses finite differences on the whole surface before slicing. The last row and column include the outermost +600 m samples. Each road, ice and yard count includes every nonzero byte of its respective RGB channel, including blended fringes and overlaps. Mask presence does not determine walkability, rendered snow cover, structure occupancy or protection. Distant rings are excluded.

Run `python tools/environment/regional_coverage.py` with NumPy to refresh both files. Add `--check` to compare without writing.
"""
    return {"sectors.csv": output.getvalue(), "SECTORS.md": notes}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="check recorded results without updating")
    args = parser.parse_args()
    for name, body in generate().items():
        target = OUT / name
        if args.check:
            if target.read_text(encoding="utf8") != body:
                raise SystemExit(f"Stale survey output {target}")
        else:
            target.write_text(body, encoding="utf8", newline="\n")
        print(name, body.count("\n"), "lines")
