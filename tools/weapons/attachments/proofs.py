"""Compose the unmodified Godot fidelity and Woodlands captures into review sheets."""
import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[3]
OUTPUT = ROOT / "Documentation/AssetProduction/Equipment/Attachments/proofs"
VIEWS = (
    ("Loose part", "", "_quarter"),
    ("Surface detail", "", "_detail"),
    ("Mounted", "-mounted", "__on_quarter"),
    ("FIELD OS", "-mounted", "__on_field"),
)
RAID = (
    ("Field office approach", "approach"), ("Survivor profile", "profile"),
    ("Sight picture", "ads"), ("Reload", "reload"),
)
GROUND, TEXT, MUTED, ACCENT = "#152024", "#f3f4ed", "#bac6c7", "#a9d6c9"
MARGIN, GUTTER = 24, 16


def font(size, bold=False):
    for family in (("segoeuib.ttf", "DejaVuSans-Bold.ttf", "Arial Bold.ttf") if bold
                   else ("segoeui.ttf", "DejaVuSans.ttf", "Arial.ttf")):
        try:
            return ImageFont.truetype(family, size)
        except OSError:
            continue
    return ImageFont.load_default(size)


TITLE, LABEL, SMALL = font(32, True), font(22, True), font(19)


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def tile(path, source, target):
    with Image.open(path) as frame:
        if frame.size != source or not frame.getbbox():
            raise ValueError(f"Missing or mismatched view in {path}")
        # The FIELD OS viewport is transparent. Match the studio backdrop.
        image = Image.new("RGB", source, (97, 105, 114))
        image.paste(frame, mask=frame.getchannel("A") if "A" in frame.getbands() else None)
        return image.resize(target, Image.Resampling.LANCZOS)


def sheet(width, height, title, metadata):
    canvas = Image.new("RGB", (width, height), GROUND)
    pen = ImageDraw.Draw(canvas)
    pen.text((MARGIN, 38), title, TEXT, TITLE, anchor="lm")
    pen.text((width - MARGIN, 38), metadata, MUTED, SMALL, anchor="rm")
    pen.line((MARGIN, 74, width - MARGIN, 74), fill="#405257", width=2)
    return canvas, pen


def comparison(stage, output, key, name, records):
    host = records["before-mounted"][key + "__host"]
    if host != records["after-mounted"][key + "__host"]:
        raise ValueError(f"Different host for {key}")
    w, h = 780, 416
    canvas, pen = sheet(2 * (MARGIN + w) + GUTTER, 80 + 4 * (h + 52) + MARGIN,
                        name, f"{key}   /   {host}")
    for i, (label, folder, suffix) in enumerate(VIEWS):
        y = 80 + i * (h + 52)
        for col, state in enumerate(("before", "after")):
            x = MARGIN + col * (w + GUTTER)
            path = stage / (state + folder) / f"{key}{suffix}.webp"
            canvas.paste(tile(path, (960, 512), (w, h)), (x, y + 52))
            pen.text((x, y + 26), state.capitalize(), ACCENT if col else TEXT, LABEL, anchor="lm")
            subtitle = label
            if i == 0:
                subtitle += f"    /    {records[state][key]['body']:,} triangles"
            pen.text((x + w, y + 26), subtitle, MUTED, SMALL, anchor="rm")
    canvas.save(output / f"{key}.webp", quality=94, method=5)


def gameplay(stage, output):
    w, h = 960, 540
    canvas, pen = sheet(2 * (MARGIN + w) + GUTTER, 80 + 2 * (h + 52) + MARGIN,
                        "M249 Field", "Woodlands    /    Godot raid review")
    for i, (label, key) in enumerate(RAID):
        x, y = MARGIN + (i % 2) * (w + GUTTER), 80 + (i // 2) * (h + 52)
        path = stage / "raid/lmg_m249_field" / f"{key}.jpg"
        canvas.paste(tile(path, (1920, 1080), (w, h)), (x, y + 52))
        pen.text((x, y + 26), label, TEXT, LABEL, anchor="lm")
    canvas.save(output / "gameplay.webp", quality=94, method=5)


def generate(stage, output):
    catalog = read(ROOT / "data/armory.json")["items"]
    records = {d: read(stage / d / "triangles.json")
               for d in ("before", "after", "before-mounted", "after-mounted")}
    output.mkdir(parents=True, exist_ok=True)
    for key in sorted(records["after"]):
        comparison(stage, output, key, catalog[key]["name"], records)
    gameplay(stage, output)
    print(f"{len(records['after'])} comparisons and one gameplay sheet in {output}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stage", type=Path)
    parser.add_argument("--output", type=Path, default=OUTPUT)
    args = parser.parse_args()
    generate(args.stage, args.output)
