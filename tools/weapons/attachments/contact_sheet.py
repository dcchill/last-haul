"""Compose the Blender and Godot review captures without changing source images."""
import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
TOOLS = ROOT / "tools/weapons/attachments"
MANIFEST = ROOT / "assets/weapons/attachments/manifest.json"


def sheet(paths, labels, output, columns, tile):
    height = tile + 30
    board = Image.new("RGB", (columns * tile, ((len(paths)+columns-1)//columns) * height), "#27292d")
    ink = ImageDraw.Draw(board)
    try:
        font = ImageFont.truetype("DejaVuSans.ttf", 12)
    except OSError:
        try:
            font = ImageFont.truetype("segoeui.ttf", 12)
        except OSError:
            font = ImageFont.load_default()
            labels = [label.replace("×", "x").replace("–", "-") for label in labels]
    for index, (path, label) in enumerate(zip(paths, labels, strict=True)):
        image = Image.open(path).convert("RGB")
        image.thumbnail((tile-4, tile-4))
        x = (index % columns) * tile
        y = (index // columns) * height
        board.paste(image, (x+(tile-image.width)//2, y+(tile-image.height)//2))
        ink.text((x+8,y+tile+7), label, font=font, fill="#e5e5df")
    output.parent.mkdir(parents=True, exist_ok=True)
    board.save(output)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("batch")
    parser.add_argument("stage", choices=("clay", "render", "host"))
    params = parser.parse_args()
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    rows = [row for row in manifest if row["batch"] == params.batch]
    assert rows, params.batch
    slugs = [row["id"].split("/")[1] for row in rows]
    names = [row["name"] for row in rows]
    if params.stage == "clay":
        folder = ROOT / ".tmp/attachment_clay" / params.batch
        for angle in ("hero", "right"):
            sheet([folder / slug / (angle + ".png") for slug in slugs], names,
                  folder / (angle + ".jpg"), 4, 240)
        return
    folder = TOOLS / "previews" / params.batch
    if params.stage == "host":
        angles = ("third", "first", "third_m16", "first_m16") if params.batch == "E" else ("third", "first")
        for angle in angles:
            sheet([folder / slug / (angle + ".png") for slug in slugs], names,
                  folder / (angle + ".jpg"), 4, 240)
        return
    renders = ROOT / ".tmp/attachment_render" / params.batch
    angles = ["hero", "left", "right", "front", "rear", "top"]
    sheet([renders / slug / "hero.png" for slug in slugs], names, folder / "index.jpg", 4, 240)
    for row, slug in zip(rows, slugs, strict=True):
        path = folder / slug / "views.jpg"
        sheet([renders / slug / (angle + ".png") for angle in angles], angles, path, 3, 270)
        row["preview"] = path.relative_to(ROOT).as_posix()
    MANIFEST.write_text(json.dumps(manifest, ensure_ascii=False, indent=2)+"\n", encoding="utf-8")


if __name__ == "__main__":
    main()
