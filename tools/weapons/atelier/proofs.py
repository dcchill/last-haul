"""Compact contact prints of actual renders. Preserve source frames at native resolution."""

import argparse
from math import ceil
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageOps


def sheet(files, path, cols=3, width=520, height=260, crop=None):
    files = list(files)
    page = Image.new("RGB", (cols * width, ceil(len(files) / cols) * (height + 26)), "#1d2528")
    draw = ImageDraw.Draw(page)
    font = ImageFont.load_default(size=14)
    for ix, (p, label) in enumerate(files):
        with Image.open(p) as f:
            im = f.convert("RGB")
        if crop:
            im = im.crop(crop)
        im = ImageOps.contain(im, (width - 4, height - 4), Image.Resampling.LANCZOS)
        x, y = ix % cols * width, ix // cols * (height + 26)
        page.paste(im, (x + (width - im.width) // 2, y + (height - im.height) // 2))
        draw.text((x + 8, y + height + 1), label, fill="#e6e2d6", font=font)
    path.parent.mkdir(parents=True, exist_ok=True)
    page.save(path, quality=95)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("root", type=Path)
    p.add_argument("dest", type=Path)
    p.add_argument("pattern")
    p.add_argument("views")
    p.add_argument("--columns", type=int, default=3)
    p.add_argument("--width", type=int, default=485)
    p.add_argument("--height", type=int, default=207)
    p.add_argument("--crop", type=int, nargs=4)
    args = p.parse_args()
    entries = []
    for folder in sorted(args.root.glob(args.pattern)):
        if not folder.is_dir():
            continue
        for v in args.views.split(","):
            f = folder / (v + ".jpg")
            if not f.exists():
                f = folder / (v + ".png")
            if not f.exists():
                raise FileNotFoundError(f)
            entries.append((f, folder.name + "   /   " + v))
    sheet(entries, args.dest, args.columns, args.width, args.height, args.crop)
