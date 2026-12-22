"""Rebake the packed AK response from the original Last Haul production maps.

Usage from repo root: py tools/weapons/ak47/finish_response.py OUTPUT_ROOT
Optional --source ROOT uses a staged copy of the original assets/ tree.
Writes only the three maps below. Requires numpy, scipy and Pillow.
"""
import argparse
import io
import subprocess
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

ORIGINAL = "a2c6c003b484ab659eb2d97fb03297ef3e365888"
STEEL = "assets/weapons/ak47/ak47_orm.png"
RESIN = "assets/weapons/attachments/ak47/ak_resin_"


def bake(output, source=None):
    def read(path):
        raw = (source / path).read_bytes() if source else subprocess.check_output(
            ["git", "show", ORIGINAL + ":" + path])
        return np.asarray(Image.open(io.BytesIO(raw)).convert("RGB"), dtype="f") / 255

    def write(path, pixels):
        dest = output / path
        dest.parent.mkdir(parents=True, exist_ok=True)
        Image.fromarray(np.rint(255 * pixels.clip(0, 1)).astype("uint8")).save(dest)

    # The atlas carries a pre-existing metallic mask. Spare the timber islands,
    # preserve cavity AO and keep a satin floor even on previously polished ribs.
    orm = read(STEEL)
    rough, metal = orm[:, :, 1], orm[:, :, 2]
    blued = np.clip((metal - .30) * 3, 0, 1)
    rough += blued * (.20 + rough * .58 - rough)
    write(STEEL, orm)

    # The front resin bake encodes pale incisions with high roughness. Use
    # that score mask, never wood colour alone, to retire broad repeated cuts.
    # Existing dark flecks and the narrow marks near the grip remain visible.
    data = read(RESIN + "orm.png")
    albedo = read(RESIN + "albedo.png")
    ao, rough, metal = data.transpose(2, 0, 1)
    score = np.clip((rough - .43) * 5, 0, 1) * np.clip((albedo[:, :, 1] - .23) * 6, 0, 1)
    field = gaussian_filter(albedo, (6, 6, 0))
    intact = gaussian_filter(rough, 15)
    keep = np.clip((.356 - intact) * 17, 0, .72)
    loss = score * (.91 - keep) * (1 - metal)
    albedo += loss[:, :, None] * (field - albedo)
    rough[:] = .46 + (rough - .36) * .68 - .13 * loss - .05 * keep * ao
    write(RESIN + "albedo.png", albedo)
    write(RESIN + "orm.png", data)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--source", type=Path)
    args = parser.parse_args()
    bake(args.output, args.source)
