"""Prepare the cove canopy cutouts and bark. Called by cove_canopy.py in Blender.

Each photographed leaf or spray sits on a petiole, on a secondary shoot
following a bent stem. Reorient the OpenGL normal with the leaf midrib.
Only the derived atlases and verified bark maps are deployed.
"""
from hashlib import md5, sha256
from io import BytesIO
from math import cos, sin, radians
from pathlib import Path
from random import Random
import shutil
import subprocess
import zipfile

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

DEST = Path(__file__).resolve().parents[3] / "assets/terrain/cove/canopy"
# ambientCG and Poly Haven CC0 releases, 2026-12-22. Check bytes before baking.
LEAVES = {
    "005": "ac5ceba2e80cae4b829e02dbc61eac0fdf1b538e804b3f73bf9493375ee72d86",
    "010": "b72dbfeac10c42cbe17d34b4d744c19acdc818c064159ee9258e7e77648f3792",
}
BARK = {
    "jolcham_oak_bark_01": ("a74acddb27c17674d94498c1be7f0495", "3a61a7a22aeee8482e915eab7810b64d", "0edea92614a13c42a37f7a9b9f798b82"),
    "trident_maple_bark": ("d532bcf4e1f15d0c5e8c1f6acfdc4502", "a41b363fbcb2ff6c5c39037d833e8385", "4e4e5f266d59ac802c2554526bdbd4ea"),
}


def fetch(path, url, digest):
    if not path.exists():
        subprocess.run(["curl", "-fSsL", "-A", "LastHaul/1.0 local production",
                        "--retry", "2", url, "-o", str(path)], check=True)
    check = sha256 if len(digest) == 64 else md5
    if check(path.read_bytes()).hexdigest() != digest:
        raise ValueError(f"Unexpected scan revision for {path}")
    return path


def read_set(cache, key):
    if key == "fir":
        base = DEST.parent / "store_verge"
        rgba = Image.open(base / "fir_tree_01_twig_color.png")
        return (rgba.convert("RGB"), Image.open(base / "fir_tree_01_twig_normal.jpg"),
                Image.open(base / "fir_tree_01_twig_arm.jpg"), rgba.getchannel("A"))
    name = f"LeafSet{key}_1K-JPG"
    path = fetch(cache / (key + ".zip"), "https://ambientcg.com/get?file=" + name + ".zip", LEAVES[key])
    with zipfile.ZipFile(path) as zf:
        def read(channel):
            return Image.open(BytesIO(zf.read(name + "_" + channel + ".jpg")))
        mask = read("Opacity").convert("L").point(lambda a: 255 if a >= 128 else 0)
        rough = read("Roughness").convert("L")
        arm = Image.merge("RGB", (Image.new("L", mask.size, 255), rough, Image.new("L", mask.size)))
        return read("Color"), read("NormalGL"), arm, mask


def specimen(bank, box, pivot, gain, exclude=()):
    # Pivot on the base of the petiole. Keep the source aspect ratio.
    maps = [m.crop(box) for m in bank]
    for x0, y0, x1, y1 in exclude:
        ImageDraw.Draw(maps[-1]).rectangle((x0 - box[0], y0 - box[1], x1 - box[0], y1 - box[1]), 0)
    ox, oy = pivot[0] - box[0], pivot[1] - box[1]
    pigment = np.asarray(maps[0]) * gain
    maps[0] = Image.fromarray(np.clip(pigment, 0, 255).astype(np.uint8))
    for img in maps[:3]:
        img.putalpha(maps[-1])
    return maps[:3], ox, oy


def shoot(sources, seed, needle):
    rng = Random(seed)
    uniform = rng.uniform
    layers = [Image.new("RGBA", (512, 512), c) for c in
              [(59, 77, 33, 0), (128, 128, 255, 0), (255, 186, 0, 0)]]

    def stem(a, b, size):
        for img, color in zip(layers, [(69, 53, 35), (128, 128, 255), (233, 185, 0)]):
            ImageDraw.Draw(img).line([a, b], fill=(*color, 255), width=size)

    def grow(base, bearing, length):
        return base[0] - length * sin(bearing), base[1] - length * cos(bearing)

    def blade(base, angle, length):
        source, ox, oy = rng.choice(sources)
        scale = length / oy
        w, h = source[0].size
        width = max(2, round(scale * w * uniform(.46 if not needle else .8, 1.06)))
        height = max(2, round(scale * h))
        tilt = uniform(-.34, .34)
        tint = uniform(.70, 1.22)
        # Elliptical foreshortening, with pivot recalculated after rotation.
        cx, cy = width * (.5 - ox / w), height * (.5 - oy / h)
        x = base[0] + cx * cos(angle) + cy * sin(angle)
        y = base[1] - cx * sin(angle) + cy * cos(angle)
        for k, (out, m) in enumerate(zip(layers, source)):
            p = m.resize((width, height), Image.Resampling.BILINEAR)
            pixels = np.array(p)
            if k == 0:
                pixels[:, :, :3] = (pixels[:, :, :3] * tint).clip(0, 255)
            elif k == 1:
                v = pixels[:, :, :3].astype(float) - 128
                u = v[:, :, 0] + tilt * 128
                t = v[:, :, 1]
                v[:, :, 0] = u * cos(angle) - t * sin(angle)
                v[:, :, 1] = u * sin(angle) + t * cos(angle)
                pixels[:, :, :3] = (128 + v * (127 / np.maximum(np.linalg.norm(v, axis=2, keepdims=True), .01))).clip(0, 255)
            p = Image.fromarray(pixels).rotate(np.degrees(angle), expand=True, resample=Image.Resampling.BILINEAR)
            out.alpha_composite(p, (round(x - p.width * .5), round(y - p.height * .5)))

    joint = (256, 509)
    sweep = uniform(-.22, .22)
    for i in range(13):
        angle = sweep + uniform(-.32, .32)
        end = grow(joint, angle, uniform(26, 34))
        stem(joint, end, 5 - i // 4)
        joint = end
        if i == 0 or rng.random() < .08:
            continue
        side = (-1) ** i
        theta = side * radians(uniform(41, 79)) + sweep * .58
        spread = uniform(127, 176) * (1.0 - max(0., i - 6) * .098)
        tip = joint
        count = max(3, int(spread / (25 if needle else 22)))
        for j in range(count):
            theta += uniform(-.18, .18)
            end = grow(tip, theta, spread / count)
            stem(tip, end, 3 if j < 2 else 2)
            tip = end
            direction = theta + (-1) ** j * uniform(.44, 1.65)
            blade(tip, direction, uniform(53, 90) if needle else uniform(39, 77))
        blade(tip, theta, uniform(53, 78))
        if i > 7:
            blade(joint, angle - side * uniform(.3, 1.2), uniform(40, 69))
    blade(joint, sweep, 63)
    return layers


def border(img, radius=3):
    # Prevent dark seams at distant mip levels without inflating coverage.
    aa = img.getchannel("A")
    img.paste((0, 0, 0, 0), (0, 0, *img.size), aa.point(lambda a: 0 if a else 255))
    for _ in range(radius):
        sampled = img.filter(ImageFilter.MaxFilter(3))
        sampled.paste(img, (0, 0), img.getchannel("A").point(lambda a: 255 if a else 0))
        img = sampled
    img.putalpha(aa)
    return img


def prepare(cache):
    DEST.mkdir(parents=True, exist_ok=True)
    cache.mkdir(parents=True, exist_ok=True)
    for key, digests in BARK.items():
        for kind, channel, digest in zip(["Diffuse", "nor_gl", "arm"], ["diff", "nor_gl", "arm"], digests):
            url = f"https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/{key}/{key}_{channel}_1k.jpg"
            path = fetch(cache / f"{key}_{kind}.jpg", url, digest)
            shutil.copyfile(path, DEST / path.name)
    elm = read_set(cache, "005")
    maple = read_set(cache, "010")
    fir = read_set(cache, "fir")
    banks = {
        "serrate": [
            specimen(elm, (443, 32, 702, 414), (586, 409), [.78, .84, .67]),
            specimen(elm, (755, 16, 1023, 434), (896, 428), [.96, .94, .74]),
        ],
        "palmate": [
            specimen(maple, (34, 29, 496, 472), (214, 465), [.54, .63, .74]),
            specimen(maple, (544, 47, 955, 473), (764, 465), [.56, .66, .78]),
            specimen(maple, (53, 498, 480, 1012), (285, 1001), [.61, .70, .92]),
            specimen(maple, (580, 510, 944, 1014), (738, 997), [.68, .76, .86]),
        ],
        "needles": [
            specimen(fir, (302, 410, 666, 805), (494, 792), [1.06, 1.14, 1.03], [(640, 644, 666, 805)]),
            specimen(fir, (653, 39, 999, 388), (827, 374), [1.03, 1.15, 1.19]),
        ],
    }
    for key, sources in banks.items():
        maps = [Image.new("RGBA", (1024, 1024)) for _ in range(3)]
        for idx in range(4):
            for atlas, patch in zip(maps, shoot(sources, 1507 + idx * 911, key == "needles")):
                atlas.paste(patch, (idx % 2 * 512, idx // 2 * 512))
        for channel, atlas in zip(["Diffuse", "nor_gl", "arm"], maps):
            padded = border(atlas)
            if channel == "Diffuse":
                padded.save(DEST / (key + "_Diffuse.png"))
            else:
                padded.convert("RGB").save(DEST / (key + "_" + channel + ".jpg"), quality=92, subsampling=0)
