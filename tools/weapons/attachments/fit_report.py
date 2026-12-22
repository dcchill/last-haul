"""Validate three-view Godot captures. Join corrected rows by identity, never row number."""
import argparse
import csv
import hashlib
from pathlib import Path

from PIL import Image

DOC = Path("Documentation/AssetProduction/Equipment/Attachments")


def index(folder, require_image=True):
    result = {}
    with (folder / "fit.csv").open(encoding="utf-8", newline="") as stream:
        for row in csv.DictReader(stream):
            key = tuple(row[k] for k in ("weapon", "part", "finish", "face", "stop", "build"))
            if key in result or (require_image and not row["evidence"]) or row["visual"] == "FAIL":
                raise ValueError(row)
            row["evidence"] = folder.name + "/" + row["evidence"]
            result[key] = row
    if not result:
        raise ValueError(folder)
    return result


def screen(path):
    with Image.open(path) as im:
        if im.size != (1280, 256):
            raise ValueError(path)
        im.draft("L", (160, 32))
        for left, right in [(0, 64), (64, 112), (112, 160)]:
            low, high = im.crop((left, 0, right, 32)).getextrema()
            if high - low < 4:
                raise ValueError(f"Check view {left} of {path}")
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("--retest", action="append", default=[], help="Changed builds, latest first if repeated")
    parser.add_argument("--extra", action="append", default=[], help="Additional contexts to merge by identity")
    parser.add_argument("--compare", type=Path, help="Fresh headless enumeration of every current build")
    parser.add_argument("--output", type=Path, default=DOC)
    args = parser.parse_args()
    rows = index(args.root / "fit")
    for folder in args.extra:
        for key, row in index(args.root / folder).items():
            rows.setdefault(key, row)
    fixes = {}
    for folder in reversed(args.retest):
        fixes.update(index(args.root / folder))
    if fixes.keys() - rows.keys():
        raise ValueError("Retest does not match the baseline")
    if args.compare:
        current = index(args.compare, require_image=False)
        if current.keys() != rows.keys():
            raise ValueError("Capture set differs from the current registry and legal rail positions")
        for key, expected in current.items():
            captured = fixes.get(key, rows[key])
            for field in ("slot", "screen", "gap_mm", "surfaces"):
                if captured[field] != expected[field]:
                    raise ValueError(f"Stale {field} for {key}")
    args.output.mkdir(parents=True, exist_ok=True)
    review = args.output / "fit-reviewed.csv"
    approvals = {}
    if review.exists():
        with review.open(encoding="utf-8", newline="") as stream:
            for r in csv.DictReader(stream):
                approvals[r["evidence"], r["sha256"]] = r["visual"]
    comparisons = []
    for key, old in rows.items():
        row = fixes.get(key, old)
        if row["screen"] not in ("clear", "integrated"):
            raise ValueError(row)
        replaced = row["evidence"] != old["evidence"]
        row["prior_gap_mm"] = old["gap_mm"] if replaced else ""
        row["before"] = old["evidence"] if replaced else ""
        image = args.root / row["evidence"]
        row["sha256"] = screen(image)
        row["visual"] = approvals.get((row["evidence"], row["sha256"]), "BLOCKED")
        if row["visual"] == "FAIL":
            raise ValueError(row)
        if old["screen"] == "check contact" and not row["finish"]:
            comparisons.extend([args.root / row["before"], image])
        rows[key] = row
    with (args.output / "fit.csv").open("w", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, next(iter(rows.values())).keys(), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows.values())
    if comparisons:
        gallery = Image.new("RGB", (1280, 256 * len(comparisons)))
        for n, path in enumerate(comparisons):
            with Image.open(path) as im:
                gallery.paste(im, (0, n * 256))
        gallery.save(args.output / "contact.webp", quality=94)
    print(len(rows), "views checked in triples,", sum(bool(r["before"]) for r in rows.values()), "retests,",
          sum(r["visual"] == "PASS" for r in rows.values()), "reviewed")


if __name__ == "__main__":
    main()
