"""Compare full-detail silhouettes across two Godot lod_review capture sets."""
import argparse
import csv
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw


def samples(folder):
    with (folder / "samples.csv").open() as stream:
        rows = [r for r in csv.DictReader(stream) if float(r["threshold"]) == 0]
    if [int(r["frame"]) for r in rows] != list(range(0, 61, 10)):
        raise ValueError(f"Incomplete full-detail sweep in {folder}")
    return rows


def compare(before, after, item, sheet, row):
    folders = [before / item, after / item]
    draw = ImageDraw.Draw(sheet)
    shown = False
    for old, new in zip(*map(samples, folders)):
        frame = int(old["frame"])
        images = [Image.open(p / f"{frame:02d}_full.png").convert("RGBA") for p in folders]
        if images[0].size != images[1].size:
            raise ValueError(f"Different viewports for {item}")
        a, b = (np.asarray(im)[:, :, 3] > 127 for im in images)
        union = a | b
        if not (a & b).any():
            raise ValueError(f"No overlap for {item} frame {frame}")
        ratio = (a & b).sum() / union.sum()
        box = Image.fromarray(union).getbbox()
        framed = box[0] > 0 and box[1] > 0 and box[2] < a.shape[1] and box[3] < a.shape[0]
        selected = framed and not shown
        if selected:
            shown = True
            diff = np.zeros((*a.shape, 4), dtype="uint8")
            diff[a & b] = [99, 114, 126, 255]
            diff[a & ~b] = [255, 145, 72, 255]
            diff[b & ~a] = [76, 218, 191, 255]
            draw.text((8, row * 181 + 3), f"{item}   {ratio:.2%}   {new['metres']} m", fill="white")
            for col, image in enumerate([*images, Image.fromarray(diff)]):
                tile = image.crop(box)
                tile.thumbnail((450, 155))
                sheet.paste(tile, (col * 460 + (460 - tile.width) // 2,
                                   row * 181 + 22 + (155 - tile.height) // 2), tile)
        yield [item, frame, old["metres"], new["metres"], old["primitives"],
               new["primitives"], int((a ^ b).sum()), int(union.sum()), f"{ratio:.6f}", int(framed), int(selected)]
    if not shown:
        raise ValueError(f"No fully framed comparison for {item}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("items", nargs="+")
    args = parser.parse_args()
    sheet = Image.new("RGB", (1380, 181 * len(args.items)), "#262b30")
    rows = []
    for index, item in enumerate(args.items):
        rows.extend(compare(args.before, args.after, item, sheet, index))
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with args.output.with_suffix(".csv").open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["item", "frame", "old_m", "new_m", "old_triangles",
                         "new_triangles", "changed_pixels", "union_pixels", "iou", "framed", "shown"])
        writer.writerows(rows)
    sheet.save(args.output.with_suffix(".png"))


if __name__ == "__main__":
    main()
