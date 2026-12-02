"""
Paints the Collector's textures into tools/scavs/textures_collector (Pillow and numpy). The Blender
builders embed them in the GLBs, so run this first and then rebuild the models.

  python tools/scavs/collector_textures.py

All painted here from noise and polygons; nothing is sampled from the reference photos.
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "textures_collector")


def noise(w, h, cell, seed):
    """Tiling value noise in 0..1 with blobs about `cell` pixels across (filtered in frequency space)."""
    rng = np.random.default_rng(seed)
    f = np.fft.fft2(rng.standard_normal((h, w)))
    fy, fx = np.meshgrid(np.fft.fftfreq(h), np.fft.fftfreq(w), indexing="ij")
    f *= np.exp(-(fx * fx + fy * fy) * (cell * 2.2) ** 2)
    n = np.real(np.fft.ifft2(f))
    n = (n - n.mean()) / (n.std() + 1e-9)
    return np.clip(n * 0.22 + 0.5, 0, 1)


def fbm(w, h, cell, seed):
    return np.clip(noise(w, h, cell, seed) * 0.62 + noise(w, h, cell / 2.7, seed + 1) * 0.26
                   + noise(w, h, max(1.0, cell / 8), seed + 2) * 0.12, 0, 1)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blend(img, colour, mask):
    return img + (np.array(colour, float) - img) * mask[..., None]


def camo(w, h, base, layers, seed):
    """layers: [(colour, blob size, threshold, softness, strength)]."""
    img = np.ones((h, w, 3)) * np.array(base, float)
    for i, (colour, cell, level, soft, strength) in enumerate(layers):
        img = blend(img, colour, smooth(level - soft, level + soft, fbm(w, h, cell, seed + i * 11)) * strength)
    return img


def grain(img, amount, seed, cell=1.0):
    h, w = img.shape[:2]
    n = noise(w, h, cell, seed) - 0.5
    return img * (1.0 + n[..., None] * amount)


def scratches(size, count, length, seed, width=1):
    rng = np.random.default_rng(seed)
    w, h = size
    m = Image.new("L", size, 0)
    d = ImageDraw.Draw(m)
    for _ in range(count):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        a, ln = rng.uniform(0, np.pi), rng.uniform(length * 0.3, length)
        d.line([(x, y), (x + np.cos(a) * ln, y + np.sin(a) * ln)], fill=int(rng.uniform(60, 190)), width=width)
    return np.asarray(m, float) / 255.0


def save(name, img):
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB").save(os.path.join(OUT, name + ".png"))


def mask_paint():
    """Moss-green foliage camouflage on a pebbled shell, scuffed through to primer in places."""
    s = 512
    img = camo(s, s, (98, 105, 73), [
        ((125, 126, 98), 52, 0.60, 0.13, 0.80),     # pale sage
        ((94, 80, 63), 44, 0.64, 0.11, 0.90),       # earth brown
        ((66, 80, 52), 34, 0.63, 0.10, 0.85),       # deep leaf
        ((74, 100, 74), 18, 0.72, 0.06, 0.60),      # verdigris flecks
        ((140, 132, 108), 22, 0.72, 0.08, 0.55),    # dry tan
        ((45, 47, 34), 64, 0.62, 0.20, 0.45),       # handling grime
    ], 40)
    img = grain(img, 0.20, 3, 1.2)
    img = grain(img, 0.12, 5, 4.0)
    img = blend(img, (178, 176, 150), scratches((s, s), 90, 26, 7) * smooth(0.45, 0.7, fbm(s, s, 40, 71)))
    img = blend(img, (38, 36, 28), scratches((s, s), 140, 14, 9) * 0.8)
    pits = smooth(0.84, 0.90, noise(s, s, 2.4, 13)) * smooth(0.55, 0.72, fbm(s, s, 34, 17))
    save("mask", blend(img, (40, 38, 30), pits))


def canvas_base(w, h, seed):
    img = camo(w, h, (76, 84, 56), [
        ((52, 61, 41), 30, 0.57, 0.08, 0.90),
        ((97, 98, 66), 34, 0.62, 0.07, 0.80),
        ((82, 68, 48), 24, 0.67, 0.06, 0.75),
        ((34, 36, 27), 48, 0.62, 0.18, 0.55),
    ], seed)
    y, x = np.mgrid[0:h, 0:w]
    weave = (np.sin(x * np.pi / 2) * np.sin(y * np.pi / 2))
    img = img * (1.0 + weave[..., None] * 0.07)
    rip = ((x % 16 == 0) | (y % 16 == 0)).astype(float)                    # ripstop grid
    img = blend(img, (26, 29, 20), rip * 0.28)
    img = grain(img, 0.24, seed + 5, 1.0)
    dust = smooth(0.62, 0.80, fbm(w, h, 20, seed + 31))
    img = blend(img, (112, 102, 76), dust * 0.38)
    return blend(img, (140, 134, 108), scratches((w, h), w * h // 3600, 12, seed + 9) * 0.55)


def canvas():
    save("canvas", canvas_base(256, 256, 120))


def webbing():
    """One run of MOLLE webbing: u along it (tiles every 150 mm), v across it."""
    w, h = 256, 64
    img = np.ones((h, w, 3)) * np.array((116, 108, 85), float)
    y, x = np.mgrid[0:h, 0:w]
    img *= (1.0 + (np.sin(x * np.pi / 2.0) * 0.07 + np.sin(y * np.pi / 3.0) * 0.12))[..., None]
    img = blend(img, (48, 47, 36), smooth(0.45, 0.78, fbm(w, h, 18, 201)) * 0.70)
    img = grain(img, 0.20, 207, 1.0)
    edge = np.minimum(y, h - 1 - y)
    img = blend(img, (30, 27, 20), (1 - smooth(1, 6, edge)) * 0.85)
    dash = ((np.abs(edge - 10) <= 1) & ((x // 7) % 2 == 0)).astype(float)
    img = blend(img, (162, 152, 122), dash * 0.60)
    for sx in (30, 94, 158, 222):                                          # bar tacks between the loops
        bar = (np.abs(x - sx) <= 4).astype(float)
        img = blend(img, (33, 30, 22), bar * 0.80)
        img = blend(img, (146, 136, 108), bar * ((y // 3) % 2 == 0) * 0.45)
    save("webbing", img)


def teeth():
    """Bare metal wrapped in criss-crossed scratches, for the mask's slats."""
    w, h = 64, 256
    img = np.ones((h, w, 3)) * np.array((146, 146, 134), float)
    img = blend(img, (92, 90, 80), smooth(0.45, 0.70, fbm(w, h, 20, 301)))
    rng = np.random.default_rng(303)
    for fill, colour, count, wide in ((1.0, (52, 50, 43), 90, 2), (1.0, (204, 204, 190), 70, 1)):
        m = Image.new("L", (w, h), 0)
        d = ImageDraw.Draw(m)
        for _ in range(count):
            y0 = rng.uniform(-20, h)
            d.line([(-4, y0), (w + 4, y0 + rng.uniform(-34, 34))], fill=int(rng.uniform(110, 240)), width=wide)
        img = blend(img, colour, np.asarray(m, float) / 255.0 * fill)
    img = grain(img, 0.28, 307, 1.0)
    save("teeth", blend(img, (70, 62, 45), smooth(0.62, 0.8, fbm(w, h, 12, 309)) * 0.7))


# The emblem, in its own box: x -1..1 across, y 0..1 down. One half; mirrored.
CRANIUM = [(0.0, 0.000), (0.34, 0.012), (0.64, 0.048), (0.86, 0.102), (0.97, 0.172), (0.96, 0.250),
           (0.84, 0.318), (0.70, 0.352), (0.60, 0.420), (0.0, 0.425)]
EYE = [(0.13, 0.262), (0.27, 0.196), (0.54, 0.158), (0.72, 0.180), (0.70, 0.250), (0.52, 0.302), (0.27, 0.312)]
NOSE = [(0.0, 0.292), (0.11, 0.372), (0.045, 0.392), (0.0, 0.372)]
# Dripping teeth: (centre x, half width at the top, where it ends, sideways drift at the end)
DRIPS = [(-0.60, 0.100, 0.690, -0.03), (-0.34, 0.095, 0.885, 0.01), (-0.075, 0.125, 1.000, 0.0),
         (0.20, 0.105, 0.935, -0.02), (0.455, 0.085, 0.760, 0.02), (0.655, 0.055, 0.600, 0.03)]


def emblem_mask(w, h, box):
    """Anti-aliased coverage of the skull inside box = (cx, top, half width, height), in pixels."""
    k = 4
    cx, top, hw, hh = box
    m = Image.new("L", (w * k, h * k), 0)
    d = ImageDraw.Draw(m)

    def pts(seq, sx=1):
        return [((cx + sx * x * hw) * k, (top + y * hh) * k) for x, y in seq]
    d.polygon(pts(CRANIUM) + pts(CRANIUM, -1)[::-1], fill=255)
    for x, half, end, drift in DRIPS:
        d.polygon(pts([(x - half, 0.37), (x + half, 0.37), (x + half * 0.80, 0.37 + (end - 0.37) * 0.45),
                       (x + drift + half * 0.22, end - 0.035), (x + drift, end),
                       (x + drift - half * 0.24, end - 0.06), (x - half * 0.72, 0.37 + (end - 0.37) * 0.5)]), fill=255)
    for sx in (1, -1):
        d.polygon(pts(EYE, sx), fill=0)
    d.polygon(pts(NOSE) + pts(NOSE, -1)[::-1], fill=0)
    d.line(pts([(0.02, 0.0), (-0.015, 0.09), (0.02, 0.17), (0.0, 0.235)]), fill=0, width=int(k * hw * 0.035))
    for sx in (1, -1):                                                     # cheek notches
        d.polygon(pts([(0.74, 0.345), (0.40, 0.372), (0.70, 0.318)], sx), fill=0)
    return np.asarray(m.resize((w, h), Image.LANCZOS), float) / 255.0


def flap():
    """The lid: canvas, a stitched hem and the Collector's skull in worn bone-white paint."""
    w, h = 384, 448
    img = canvas_base(w, h, 400)
    skull = emblem_mask(w, h, (w * 0.5, h * 0.375, w * 0.215, h * 0.560))
    wear = smooth(0.66, 0.74, fbm(w, h, 9, 411))                           # flaked away in patches
    streak = Image.fromarray((np.random.default_rng(413).random((h // 24, w // 2)) * 255).astype(np.uint8))
    streak = np.asarray(streak.resize((w, h), Image.BICUBIC), float) / 255.0
    low = np.linspace(0, 1, h)[:, None]
    wear = np.maximum(wear, smooth(0.60, 0.82, streak) * smooth(0.40, 0.85, low))
    cover = np.clip(skull * (1.0 - wear * 0.92), 0, 1)
    paint = np.ones((h, w, 3)) * np.array((188, 182, 158), float)
    paint = blend(paint, (132, 122, 96), smooth(0.45, 0.72, fbm(w, h, 22, 421)))
    paint = grain(paint, 0.22, 423, 1.0)
    shadow = np.asarray(Image.fromarray((skull * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(4)), float) / 255
    img = blend(img, (18, 20, 14), shadow * 0.45)
    img = img + (paint - img) * cover[..., None]
    # hem: a darker binding with two rows of stitching, following the rounded bottom
    y, x = np.mgrid[0:h, 0:w]
    edge = np.minimum.reduce([x, w - 1 - x, h - 1 - y,
                              (x + (h - 1 - y)) - 54, ((w - 1 - x) + (h - 1 - y)) - 54])
    img = blend(img, (30, 33, 22), (1 - smooth(9, 13, edge)) * 0.80)
    for at in (17.0, 25.0):
        dash = ((np.abs(edge - at) <= 1.2) & (((x + y) // 6) % 2 == 0)).astype(float)
        img = blend(img, (118, 112, 86), dash * 0.45)
    save("flap", img)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    open(os.path.join(OUT, ".gdignore"), "w").close()
    for fn in (mask_paint, canvas, webbing, teeth, flap):
        fn()
    print("[textures] wrote", OUT)
