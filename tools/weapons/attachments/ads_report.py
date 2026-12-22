"""Index ADS review runs, retaining the latest capture of each exact state.

The CSV records script and frame diagnostics independently of visual sign-off.
Contact sheets are camera-centred crops. Keep the untouched full frames outside
the import tree for review at gameplay resolution.
"""
import argparse
import csv
import hashlib
from pathlib import Path

from PIL import Image, ImageDraw


STATE = "weapon variant rear optic magnifier sensor stop kind mode zoom view resolution".split()


def read(folder):
    result = {}
    with (folder / "ads.csv").open(encoding="utf-8", newline="") as src:
        for row in csv.DictReader(src):
            key = tuple(row[field] for field in STATE)
            if key in result:
                raise ValueError(f"Repeated state {key} in {folder}")
            frame = Path(row["evidence"])
            if frame.name != row["evidence"] or not (folder / frame).is_file():
                raise ValueError(f"Invalid image {frame} in {folder}")
            row["evidence"] = f"{folder.name}/{frame.name}"
            result[key] = row
    if not result:
        raise ValueError(f"No captured states in {folder}")
    return result


def crop(frame, side):
    with Image.open(frame) as src:
        x, y = src.width // 2, src.height // 2
        half = min(side // 2, y)
        return src.crop((x-half, y-half, x+half, y+half)).convert("RGB")


def changes(row):
    """Map dependent contexts to the defect and correction notes in ads.md."""
    notes = []
    if row["kind"] == "scope":
        notes.append("label")
        if row["magnifier"]:
            notes.append("dot")
            if row["magnifier"] == "part_m249_para_magnifier":
                notes.append("rim")
            elif row["weapon"] in ("lmg_m249_field", "lmg_m249_para") and row["magnifier"] == "part_magnifier_3x":
                notes.append("carrier")
        elif row["mode"] != "glass":
            notes.append("sensor")
        else:
            notes.append("glass")
    if row["kind"] == "bead":
        notes.append("bead")
    if row["optic"] in ("part_l115a3_scope", "part_m200_scope", "part_vzor4"):
        notes.append("restoration")
    if row["optic"] in ("part_prism_3x", "part_scope_nv", "part_scope_thermal_exp"):
        notes.append("exterior")
    return "+".join(notes)


def sheet(root, rows, output):
    # A compact visual index. The native frame paths stay in the matrix.
    cols, width, height = 16, 100, 116
    image = Image.new("RGB", (cols * width, ((len(rows)+cols-1)//cols)*height), "#151719")
    draw = ImageDraw.Draw(image)
    for i, row in enumerate(rows):
        x, y = i % cols * width, i // cols * height
        frame = crop(root / row["evidence"], max(160, int(float(row["radius_px"])*2.4)))
        image.paste(frame.resize((98, 98), Image.Resampling.LANCZOS), (x, y))
        draw.text((x+5, y+99), row["index"], fill="#d0d7d5" if row["screen"] == "clear" else "red")
    image.save(output, quality=91)


def evidence(root, before, rows, output):
    # Native, matching 400-pixel crops from the same build and perspective.
    samples = [
        ("lmg_m249_para", "part_m249_para_optic", "part_m249_para_magnifier", "glass", "3"),
        ("rifle_m4_carbine", "part_holo_compact", "part_magnifier_3x", "glass", "3"),
        ("rifle_m4_carbine", "part_scope_thermal_exp", "", "white_hot", "1"),
        ("rifle_m4_carbine", "part_scope_nv", "", "night", "1"),
        ("shotgun_farmhand", "", "", "glass", "1"),
        ("rifle_m4_carbine", "part_vzor4", "", "glass", "1"),
        ("rifle_l115a3", "part_l115a3_scope", "", "glass", "5"),
        ("rifle_m200", "part_m200_scope", "", "glass", "6"),
    ]
    out = Image.new("RGB", (1640, 1752), "#131719")
    draw = ImageDraw.Draw(out)
    for n, sample in enumerate(samples):
        key = next((k for k, r in rows.items() if k in before and
                    r["variant"] == "base" and r["stop"] in ("0", "fixed") and
                    tuple(r[f] for f in ("weapon", "optic", "magnifier", "mode", "zoom")) == sample), None)
        if key is None:
            raise ValueError(f"Missing matched pair {sample}")
        x, y = 10 + (n % 2)*820, 10 + (n//2)*438
        out.paste(crop(root / before[key]["evidence"], 400), (x, y))
        out.paste(crop(root / rows[key]["evidence"], 400), (x+405, y))
        draw.text((x, y+407), "BEFORE    " + before[key]["evidence"], fill="#e2dbc7")
        draw.text((x+405, y+407), "AFTER    " + rows[key]["evidence"] + "    " + rows[key]["index"], fill="#b0e2ca")
    out.save(output, lossless=True)


def motion_sheet(root, output):
    end = list(read(root / "motion").values())[-1]["evidence"].removesuffix(".jpg")
    paths = [
        "para_chase/00002_shoulder.jpg", "para_chase/00002_raising.jpg",
        "para_chase/00003.jpg", "para_chase/00003_lowering.jpg",
        "motion/00002_raising.jpg", "motion/00003.jpg",
        "motion/00003_walking.jpg", "motion/00003_crouch.jpg",
        end + ".jpg", end + "_walking.jpg",
        end + "_crouch.jpg", end + "_lowering.jpg",
    ]
    out = Image.new("RGB", (1600, 920), "#131719")
    draw = ImageDraw.Draw(out)
    for i, name in enumerate(paths):
        x, y = 4 + (i % 4)*400, 4 + (i//4)*305
        with Image.open(root / name) as frame:
            frame.thumbnail((392, 276), Image.Resampling.LANCZOS)
            out.paste(frame, (x+(392-frame.width)//2, y+(276-frame.height)//2))
        draw.text((x+6, y+279), name, fill="#b0e2ca")
    out.save(output, quality=94)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("runs", nargs="+", help="run directory names, oldest first")
    parser.add_argument("--baseline", help="matched before run for the comparison sheet")
    parser.add_argument("--sheets", action="store_true", help="all centre crops in the external capture root")
    parser.add_argument("--reviewed", type=Path, help="CSV of individual visual decisions with frame hashes")
    parser.add_argument("--motion", action="store_true", help="Para and Parallax contact sheet from the documented runs")
    args = parser.parse_args()
    args.output.mkdir(exist_ok=True, parents=True)
    rows = {}
    for run in args.runs:
        rows.update(read(args.root / run))
    before = read(args.root / args.baseline) if args.baseline else {}
    decisions = {}
    if args.reviewed:
        with args.reviewed.open(encoding="utf-8", newline="") as src:
            for decision in csv.DictReader(src):
                path = decision["evidence"]
                if path in decisions or decision["status"] not in ("PASS", "FAIL", "BLOCKED"):
                    raise ValueError(f"Invalid review for {path}")
                decisions[path] = decision
    for i, (key, row) in enumerate(rows.items(), 1):
        row["index"] = f"{i:05d}"
        row["before"] = before.get(key, {}).get("evidence", "")
        row["before_screen"] = before.get(key, {}).get("screen", "")
        row["changes"] = changes(row)
        row["status"] = "BLOCKED" if row["screen"] == "clear" else "FAIL"
        decision = decisions.pop(row["evidence"], None)
        if decision:
            digest = hashlib.sha256((args.root / row["evidence"]).read_bytes()).hexdigest()
            if decision["sha256"] != digest:
                raise ValueError(f"Stale visual decision for {row['evidence']}")
            if row["screen"] == "clear":
                row["status"] = decision["status"]
    if decisions:
        raise ValueError(f"No current frame for {list(decisions)}")
    values = list(rows.values())
    with (args.output / "ads.csv").open("w", encoding="utf-8", newline="") as dst:
        writer = csv.DictWriter(dst, fieldnames=values[0], lineterminator="\n")
        writer.writeheader()
        writer.writerows(values)
    if before:
        evidence(args.root, before, rows, args.output / "ads.webp")
    if args.motion:
        motion_sheet(args.root, args.output / "ads-motion.webp")
    if args.sheets:
        for i in range(0, len(values), 256):
            sheet(args.root, values[i:i+256], args.root / f"ads_{i+1:05d}.webp")
    flagged = sum(row["status"] == "FAIL" for row in values)
    print(f"{len(values)} frames, {flagged} flags. Visual review required.")
    if flagged:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
