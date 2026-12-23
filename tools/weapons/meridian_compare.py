"""Make labeled native-resolution pairs from meridian_compare.tscn captures."""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

VIEWS = {
    "right": "Right profile",
    "left": "Left profile",
    "quarter": "Three-quarter view",
    "detail": "Receiver detail",
    "inventory": "FIELD OS inspection",
    "first": "Woodlands  /  first person",
    "third": "Woodlands  /  third person",
    "chase": "Woodlands  /  chase camera",
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("m4", "candidate", "output"):
        parser.add_argument(name, type=Path)
    parser.add_argument("--live", action="store_true", help="Candidate is a live inventory item")
    parser.add_argument("--lighting", action="store_true", help="Include road and station captures from route mode")
    args = parser.parse_args()
    args.output.mkdir(exist_ok=True, parents=True)
    names = ("M4  /  Cransh", "Vektor PC-9 Meridian  /  " + ("Equipped" if args.live else "Art preview"))
    font = ImageFont.load_default(size=23)
    views = VIEWS.copy()
    if args.lighting:
        views.update(road="Road 31  /  daylight", entered="Station 07  /  interior", night="Station 07  /  night")
    for key, title in views.items():
        sheet = Image.new("RGB", (3840, 1136), "#171b1f")
        draw = ImageDraw.Draw(sheet)
        for i, (caption, folder) in enumerate(zip(names, (args.m4, args.candidate))):
            path = folder / f"{key}.webp"
            with Image.open(path) as shot:
                if shot.size != (1920, 1080):
                    raise ValueError(f"Unexpected dimensions for {path}")
                sheet.paste(shot, (i * 1920, 56))
            draw.text((i * 1920 + 24, 16), caption, "#eff3f5", font)
            draw.text((i * 1920 + 1896, 16), title, "#d8b38b", font, anchor="ra")
        sheet.save(args.output / f"{key}.webp", quality=96, method=4)


if __name__ == "__main__":
    main()
