"""Join private Godot hand passes and check evidence without approving art.

Pass the output CSV, baseline hands.csv, then one or more capture folders.
Later folders override earlier ones only for identical fixture keys. Keep
the folders together under the same private job root.
"""
import argparse
import csv
from pathlib import Path

from PIL import Image


def read_rows(path):
    with path.open(encoding="utf-8-sig", newline="") as stream:
        for row in csv.DictReader(stream):
            if row["visual"] is None:
                raise ValueError(f"Incomplete row in {path}")
            yield row


def key(row):
    return tuple(row[k] for k in ("weapon", "barrel", "handguard", "stock", "mount",
                                  "grip", "under", "optic", "stop"))


def verify(folder, row):
    expected = [row["case"] + "_" + view + ".jpg" for view in ("idle", "body", "ads")]
    if row["captures"].split() != expected:
        raise ValueError(f"Missing view in {folder} case {row['case']}")
    paths = []
    for name in expected:
        with Image.open(folder / name) as image:
            # A finite IK target alone cannot tell whether the camera
            # rendered an empty background or a truncated capture.
            image.draft("RGB", (96, 54))
            low, high = image.convert("L").getextrema()
            if high - low < 10:
                raise ValueError(f"Blank frame {folder / name}")
        paths.append(f"{folder.name}/{name}")
    return " ".join(paths)


def report(output, baseline, passes):
    before = {key(row): row for row in read_rows(baseline)}
    current = {}
    for folder in passes:
        if (folder / "stderr.log").exists() and (folder / "stderr.log").read_text().strip():
            raise ValueError(f"Check engine diagnostics in {folder}")
        for row in read_rows(folder / "hands.csv"):
            original = before[key(row)]
            row["captures"] = verify(folder, row)
            current[key(row)] = {**row, "baseline": original["automatic"],
                                 "original_warning": original["warnings"]}
    if current.keys() != before.keys():
        raise ValueError(f"Missing {len(before.keys() - current.keys())} fixture(s)")
    with output.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=next(iter(current.values())), lineterminator="\n")
        writer.writeheader()
        writer.writerows(current[k] for k in before)
    print(f"{len(current)} fixtures, {3 * len(current)} frames checked")
    for phase in ("baseline", "automatic", "visual"):
        print(phase, {s: sum(r[phase] == s for r in current.values())
                      for s in ("PASS", "FLAG", "FAIL", "BLOCKED")})


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("output", type=Path)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("passes", nargs="+", type=Path)
    opts = parser.parse_args()
    report(opts.output, opts.baseline, opts.passes)
