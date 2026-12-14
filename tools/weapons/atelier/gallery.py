"""Create an offline comparison from verified studio and game captures. No approval step."""

import argparse
import csv
import json
import sys

import evidence as ev
from capture import material_evidence
from compare_benchmark import RAID, STUDIO, compare
from compare_lods import catalog
from stage_collection import payload


def performance(root, item):
    log = (root / (item + ".log")).read_text(encoding="utf8")
    line = next(line for line in log.splitlines() if line.startswith("BENCH " + item + " "))
    tokens = line.split()[2:]
    return dict(zip(tokens[::2], map(float, tokens[1::2]), strict=True))


def readout(root, item):
    asm = ev.read(root / "metrics/assemblies.json")[item]
    with (root / "lod" / item / "comparison.csv").open() as stream:
        checks = list(csv.reader(stream))[1:]
    return {"mesh": asm, "sample": performance(root, item), "min_overlap": min(float(r[3]) for r in checks)}


def series(work):
    from collection import FAMILIES

    selection = ev.read(work / "collection/selection.json")
    assets = {}
    for family, (items, *_) in FAMILIES.items():
        source = work / selection["passes"][family] / family
        ev.verify(source, ())
        for item in items:
            folder = source / item
            ev.verify(folder, ())
            assets[item] = folder
    assets[ev.PILOT] = ev.external(selection["pilot"])
    assets[ev.BENCH] = None
    return assets


def validate(work, assets):
    ev.capture.check_benchmark()
    current = work / "current"
    original = work / "original-art"
    for key, signature in {**payload(work), **ev.read(current / "icons.json")}.items():
        if ev.capture.digest(work / "game" / key) != signature:
            raise ValueError("Staged art changed " + key)
    if "ATELIER verified " + str(len(assets)) not in (current / "preview.log").read_text(encoding="utf8"):
        raise ValueError("Complete the interactive preview check")
    for root in [original, current]:
        catalog(root / "lod", root / "distance")
    ev.capture.run(
        work / "contours.log",
        sys.executable,
        ev.HERE.parent / "compare_contours.py",
        original / "lod",
        current / "lod",
        work / "contours",
        *assets,
    )
    ev.write(current / "imported_maps.json", material_evidence(current, assets))
    hashes = {}
    for item in assets:
        log = (current / (item + ".log")).read_text(encoding="utf8")
        hashes[item] = ev.capture.check_views(current, item, log)
        if item != ev.BENCH:
            compare(current / "studio", current / "raid", current / "pairs", item)
    ev.write(current / "frames.json", hashes)


def publish(work, assets):
    items = ev.read(work / "game/data/items.json")["items"]
    results = []
    for item, source in assets.items():
        row = {
            "id": item,
            "name": items[item]["name"],
            "current": readout(work / "current", item),
            "baseline": readout(work / "original-art", item),
        }
        if source:
            if item == ev.PILOT:
                # Share only the studio details. Keep private reference images out of this gallery.
                import shutil

                folder = work / "current" / "pilot"
                folder.mkdir(exist_ok=True)
                for view in ["upper_close", "warm_close", "perspective", "first_person"]:
                    shutil.copy2(source / (view + ".png"), folder)
            else:
                folder = source
            row["detail"] = folder.relative_to(work).as_posix()
        results.append(row)
    data = {"items": results, "player": RAID, "studio": STUDIO}
    ev.write(work / "current/summary.json", data)
    template = (ev.HERE / "gallery.html").read_text(encoding="utf8")
    html = template.replace("/*DATA*/", json.dumps(data, ensure_ascii=False).replace("</", r"<\/"))
    (work / "review.html").write_text(html, encoding="utf8")
    print(work / "review.html")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work", type=ev.external)
    args = parser.parse_args()
    assets = series(args.work)
    validate(args.work, assets)
    publish(args.work, assets)
