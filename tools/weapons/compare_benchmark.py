"""Pair each candidate with the supplied Parallax in matching views for art review."""
import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


REFERENCE = "rifle_parallax"
STUDIO = ("left", "right", "top", "front", "rear", "quarter", "first_person",
          "clay", "textured", "wireframe")
RAID = ("day", "approach", "entered", "night", "torch", "walking",
        "ads", "reload", "third", "profile", "inventory", "pickup")


def read_view(root, item, name, suffix):
    path = root / item / (name + suffix)
    with Image.open(path) as image:
        image.load()
        return image.convert("RGB")


def compare(studio, raid, output, item):
    if item == REFERENCE or Path(item).name != item or item in ("", ".", ".."):
        raise ValueError(f"Invalid candidate {item!r}")
    destination = output / item
    destination.mkdir(parents=True, exist_ok=True)
    font = ImageFont.load_default(size=19)
    for root, names, suffix in [(studio, STUDIO, ".png"), (raid, RAID, ".jpg")]:
        for name in names:
            pair = [read_view(root, key, name, suffix) for key in (REFERENCE, item)]
            w, h = pair[0].size
            if pair[1].size != (w, h):
                raise ValueError(f"Different render sizes for {item} in {name}")
            # Keep native resolution. Identical crops reveal differences in projected scale.
            sheet = Image.new("RGB", (2*w, h+40), "#24292d")
            draw = ImageDraw.Draw(sheet)
            for x, key, image in zip((0, w), (REFERENCE, item), pair):
                draw.text((x+12, 8), f"{key}   /   {name}", font=font, fill="#e4e7e8")
                sheet.paste(image, (x, 40))
            sheet.save(destination / f"{name}.jpg", quality=96, subsampling=0)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for field in ("studio", "raid", "output"):
        parser.add_argument(field, type=Path)
    parser.add_argument("items", nargs="+")
    args = parser.parse_args()
    for candidate in args.items:
        compare(args.studio, args.raid, args.output, candidate)
