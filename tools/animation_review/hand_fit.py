"""Link the fit audit to the two rig passes, retaining replacement frames."""
import argparse
import csv
from collections import defaultdict
from pathlib import Path


SLOTS = ("barrel", "handguard", "stock", "mount", "grip", "under", "optic")


def read(path):
    with path.open(encoding="utf-8-sig", newline="") as stream:
        yield from csv.DictReader(stream)


def match(directory, passes):
    # Each new retest supersedes identical builds only. Retain the finish,
    # slot and active stop until after choosing the current fit capture.
    fits, slots, hands = {}, {}, {}
    for path in passes:
        for row in read(path):
            slots[row["part"]] = row["slot"]
            if row["slot"] not in ("under", "handguard", "grip") and not (
                row["weapon"] == "rifle_rem700" and row["slot"] == "stock"
            ):
                continue
            key = tuple(row[k] for k in ("weapon", "slot", "build", "finish", "face", "stop"))
            fits[key] = (row, f"{path.parent.name}/{row['evidence']}")

    for name in ("hands", "other_hosts"):
        for row in read(directory / f"{name}.csv"):
            for slot in SLOTS:
                if row[slot]:
                    slots[row[slot]] = slot
            hd = name == "other_hosts" and row["weapon"] == "rifle_ak47" and not row["mount"]
            key = (row["weapon"], *(row[k] for k in SLOTS), row["stop"] or "0", hd)
            if key in hands:
                raise ValueError(f"Ambiguous hand context {key}")
            hands[key] = name, row["case"]

    groups = defaultdict(list)
    for row, image in fits.values():
        # WeaponParts.signature encodes paint with @ and rail positions
        # with #face/index. Material changes retain all pose markers.
        parts = {}
        stop = "0"
        for value in row["build"].split("|")[1:]:
            part, _, rail = value.partition("#")
            part = part.partition("@")[0].removesuffix("!")
            slot = slots.get(part)
            if slot in SLOTS:
                parts[slot] = part
            if slot == "under" and rail:
                stop = rail.rsplit("/", 1)[1]
        hd = row["build"].endswith("|HD")
        key = (row["weapon"], *(parts.get(k, "") for k in SLOTS), stop, hd)
        if key not in hands:
            raise ValueError(f"No rig check for {row['build']}")
        groups[hands[key]].append(image)

    with (directory / "fit_links.csv").open("w", newline="", encoding="utf-8") as stream:
        out = csv.writer(stream, lineterminator="\n")
        out.writerow(["ledger", "case", "fit_count", "fit_captures"])
        for (name, label), images in sorted(groups.items()):
            out.writerow([name, label, len(images), " ".join(images)])
    print(f"{len(fits)} fit records in {len(groups)} rig cases, {len(hands) - len(groups)} additional cases")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("directory", type=Path, help="Folder with hands.csv and other_hosts.csv")
    parser.add_argument("passes", nargs="+", type=Path, help="Fit CSVs, most recent last")
    args = parser.parse_args()
    match(args.directory, args.passes)
