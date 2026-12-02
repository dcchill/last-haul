"""
Paints the texture set the scavs share into tools/scavs/textures_scav (Pillow and numpy). The Blender
builders embed them in the GLBs, so run this first and then rebuild the models.

  python tools/scavs/scav_textures.py

Cloth, webbing, leather and camouflage are near-neutral and light (average about 215) so each look's vertex colour
supplies the hue. The decal atlas is painted in its own colours. All painted here from noise and polygons.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from collector_textures import blend, fbm, grain, noise, scratches, smooth  # noqa: E402

OUT = os.path.join(HERE, "textures_scav")


def level(img, mean):
    """Shifts an image to the average brightness a tintable texture needs."""
    return img * (mean / img.mean())


def save(name, img):
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB").save(os.path.join(OUT, name + ".png"))
    print("[textures] %s mean %.0f" % (name, np.clip(img, 0, 255).mean()))


def stretched(w, h, cell, squeeze, seed):
    """Tiling noise drawn out sideways, for creases."""
    n = noise(w // squeeze, h, cell, seed)
    return np.asarray(Image.fromarray((n * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255.0


def cloth():
    """Worn twill: weave, soft creases, grime in patches and a few pale rubbed threads."""
    s = 256
    img = np.ones((s, s, 3)) * 222.0
    y, x = np.mgrid[0:s, 0:s]
    twill = np.sin((x + y) * np.pi / 2.0)
    img *= (1.0 + twill * 0.045 + np.sin(y * np.pi / 2.0) * 0.025)[..., None]
    crease = stretched(s, s, 9, 4, 501)
    img *= (1.0 + smooth(0.60, 0.82, crease) * 0.06
            - smooth(0.62, 0.86, 1.0 - crease) * 0.08)[..., None]
    img = blend(img, (150, 138, 118), smooth(0.58, 0.80, fbm(s, s, 30, 511)) * 0.38)    # grime
    img = blend(img, (176, 168, 152), smooth(0.66, 0.78, fbm(s, s, 11, 521)) * 0.45)    # spotting
    img = grain(img, 0.17, 531, 1.0)
    img = blend(img, (250, 246, 232), scratches((s, s), 70, 9, 541) * 0.35)
    save("cloth", level(img, 216))


def webbing():
    """One run of webbing: u along it (tiles every 150 mm), v across it."""
    w, h = 256, 64
    img = np.ones((h, w, 3)) * 224.0
    y, x = np.mgrid[0:h, 0:w]
    img *= (1.0 + np.sin(x * np.pi / 2.0) * 0.06 + np.sin(y * np.pi / 3.0) * 0.11)[..., None]
    img = blend(img, (140, 128, 108), smooth(0.48, 0.78, fbm(w, h, 18, 601)) * 0.60)
    img = grain(img, 0.18, 607, 1.0)
    edge = np.minimum(y, h - 1 - y)
    img = blend(img, (92, 86, 74), (1 - smooth(1, 6, edge)) * 0.85)
    dash = ((np.abs(edge - 10) <= 1) & ((x // 7) % 2 == 0)).astype(float)
    img = blend(img, (255, 250, 232), dash * 0.55)
    for sx in (30, 94, 158, 222):                                          # bar tacks between the loops
        bar = (np.abs(x - sx) <= 4).astype(float)
        img = blend(img, (96, 88, 72), bar * 0.75)
        img = blend(img, (240, 232, 210), bar * ((y // 3) % 2 == 0) * 0.45)
    save("webbing", level(img, 206))


def leather():
    """Boot and glove leather: pebble grain, creases and scuffs worn through pale."""
    s = 256
    img = np.ones((s, s, 3)) * 212.0
    img *= (1.0 + (noise(s, s, 2.6, 701) - 0.5) * 0.30)[..., None]
    img = blend(img, (128, 116, 100), smooth(0.52, 0.76, fbm(s, s, 38, 711)) * 0.65)
    img = blend(img, (110, 100, 86), scratches((s, s), 130, 16, 721) * 0.75)
    img = blend(img, (255, 246, 226), scratches((s, s), 80, 12, 731) * 0.60 * smooth(0.40, 0.70, fbm(s, s, 30, 733)))
    img = blend(img, (250, 236, 208), smooth(0.67, 0.80, fbm(s, s, 16, 741)) * 0.50)
    img = grain(img, 0.14, 751, 1.0)
    save("leather", level(img, 210))


def camo():
    """Foliage camouflage in light tones leaning green and brown, to be tinted: dark, mid and pale blotches
    over the same twill as the cloth."""
    s = 256
    img = np.ones((s, s, 3)) * np.array((206, 204, 184), float)
    for i, (colour, cell, cut, soft) in enumerate((((158, 166, 136), 30, 0.55, 0.035), ((176, 152, 124), 24, 0.62, 0.035),
                                                   ((110, 104, 90), 20, 0.66, 0.030), ((246, 236, 210), 16, 0.68, 0.030),
                                                   ((132, 138, 112), 8, 0.72, 0.025))):
        img = blend(img, colour, smooth(cut - soft, cut + soft, fbm(s, s, cell, 901 + i * 13)))
    y, x = np.mgrid[0:s, 0:s]
    img *= (1.0 + np.sin((x + y) * np.pi / 2.0) * 0.045)[..., None]
    img = blend(img, (130, 116, 92), smooth(0.60, 0.82, fbm(s, s, 34, 971)) * 0.35)
    img = grain(img, 0.18, 977, 1.0)
    save("camo", level(img, 192))


# ---- decal atlas, 256 px square. Regions in pixels (x0, y0, x1, y1), shared with scav_kit.DECALS.
def patch_unit(d, x0, y0, s):
    """A made-up militia unit patch: a red shield with a bone-white fang over two bars, stitched edge."""
    p = lambda pts: [(x0 + x * s, y0 + y * s) for x, y in pts]
    d.rectangle([x0, y0, x0 + s - 1, y0 + s - 1], fill=(44, 38, 30))
    d.polygon(p([(0.08, 0.07), (0.92, 0.07), (0.92, 0.60), (0.50, 0.94), (0.08, 0.60)]), fill=(148, 48, 36))
    d.line(p([(0.14, 0.13), (0.86, 0.13), (0.86, 0.57), (0.50, 0.86), (0.14, 0.57), (0.14, 0.13)]),
           fill=(196, 176, 134), width=3)
    d.polygon(p([(0.34, 0.22), (0.66, 0.22), (0.57, 0.38), (0.50, 0.64), (0.43, 0.38)]), fill=(224, 214, 184))
    for y in (0.44, 0.54):
        d.line(p([(0.23, y - 0.04), (0.39, y + 0.03)]), fill=(224, 214, 184), width=6)
        d.line(p([(0.77, y - 0.04), (0.61, y + 0.03)]), fill=(224, 214, 184), width=6)


def patch_flag(d, x0, y0, s):
    """The other shoulder: a faded olive tab with three tan stripes."""
    d.rectangle([x0, y0, x0 + s - 1, y0 + s - 1], fill=(50, 48, 34))
    d.rectangle([x0 + 8, y0 + 8, x0 + s - 9, y0 + s - 9], fill=(92, 88, 60))
    for k in (0.30, 0.50, 0.70):
        d.line([(x0 + 18, y0 + s * k + 8), (x0 + s / 2, y0 + s * k - 8), (x0 + s - 18, y0 + s * k + 8)],
               fill=(176, 158, 110), width=6)


def badge(d, x0, y0, s):
    """Cap badge: a dull brass ring and star on dark cloth."""
    d.rectangle([x0, y0, x0 + s - 1, y0 + s - 1], fill=(48, 43, 30))
    c = s / 2
    d.ellipse([x0 + 5, y0 + 5, x0 + s - 6, y0 + s - 6], outline=(190, 156, 82), width=6)
    star = []
    for i in range(10):
        a = np.pi * i / 5 - np.pi / 2
        r = s * (0.30 if i % 2 == 0 else 0.13)
        star.append((x0 + c + np.cos(a) * r, y0 + c + np.sin(a) * r))
    d.polygon(star, fill=(214, 182, 104))


def laces(d, x0, y0, w, h):
    """A laced boot front: pale leather (tinted by the boot), dark criss-cross laces and eyelets."""
    d.rectangle([x0, y0, x0 + w - 1, y0 + h - 1], fill=(204, 196, 182))
    d.rectangle([x0 + w * 0.34, y0, x0 + w * 0.66, y0 + h - 1], fill=(146, 138, 124))
    rows = 6
    for i in range(rows):
        a = y0 + 6 + i * (h - 20) / rows
        b = a + (h - 20) / rows
        for p, q in (((x0 + 10, a), (x0 + w - 10, b)), ((x0 + w - 10, a), (x0 + 10, b))):
            d.line([p, q], fill=(66, 58, 46), width=5)
        for x in (x0 + 10, x0 + w - 10):
            d.ellipse([x - 5, a - 5, x + 5, a + 5], fill=(232, 220, 190), outline=(60, 52, 40), width=2)
    d.line([(x0 + 12, y0 + h - 14), (x0 + w - 12, y0 + h - 14)], fill=(66, 58, 46), width=5)


def decal():
    s = 256
    im = Image.new("RGB", (s, s), (120, 110, 90))
    d = ImageDraw.Draw(im)
    patch_unit(d, 0, 0, 128)
    patch_flag(d, 0, 128, 128)
    badge(d, 128, 0, 64)
    laces(d, 192, 0, 64, 160)
    img = np.asarray(im, float)
    img = grain(img, 0.22, 801, 1.0)
    img = blend(img, (128, 114, 90), smooth(0.58, 0.80, fbm(s, s, 22, 811)) * 0.45)
    save("decal", img)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    open(os.path.join(OUT, ".gdignore"), "w").close()
    for fn in (cloth, webbing, leather, decal, camo):
        fn()
    print("[textures] wrote", OUT)
