"""Atlas shading for the collection. Contact wear is evaluated before packing."""

import numpy as np
from collection_art import BASE, DARK, GRAIN, INK, MATTE, PAINT, POLISH
from PIL import Image, ImageDraw, ImageFont
from surfaces import GRAIN as PLANK
from surfaces import SIZE, sample

# sRGB. Avoid a single shared dark value disappearing against the Woodlands trees.
PALETTES = {
    "service": "51555d 292c32 86888a 36363a 71432b 252729 65696b b2a67c 222326",
    "quarry": "525451 333637 949382 373638 593621 29272a 5c5951 c3a655 232325",
    "lodge": "414b55 232730 909696 413d34 74462e 383231 575653 ccb482 231f1f",
    "settlement": "535a60 26272b 929594 4c443f 825332 352e2b 695648 c4b391 242527",
    "farm": "505756 25292a 9d998c 42372e 774123 33281f 63675f bca96d 242323",
    "harbor": "484f54 262c30 84888a 3b4548 855741 293033 5c696a d8ab52 242729",
    "pine": "464e4c 242a29 929288 626e61 826047 313932 778174 ccc4a0 252928",
}

# Local fictional maker's stamps on left-facing surfaces only. Model-space artwork, no photo texels.
LABELS = {
    "settlement": [(254, 72, 227, 25, "P9    /    SETTLEMENT"), (496, 73, 35, 23, "09")],
    "harbor": [(493, 67, 102, 15, "K-45   /   HARBOR"), (610, 68, 18, 13, "07")],
    "pine": [(390, 108, 112, 22, "VEKTOR   M45"), (396, 136, 58, 10, "SERIES   M")],
    "farm": [(493, 45, 50, 10, "MASON   12")],
}


def stamp(colors, rough, metal, height, mask, x, y, z, key, medium):
    for l, t, w, h, label in LABELS.get(key, []):
        m = (x < 0) & (y >= l) & (y < l + w) & (z >= t) & (z < t + h)
        if not m.any():
            continue
        # The bundled bitmap face in Pillow keeps this reproducible without a system font.
        font = ImageFont.load_default(size=68)
        art = Image.new("L", (1300, 112))
        ImageDraw.Draw(art).text((5, 5), label, fill=255, font=font, stroke_width=1)
        glyph = np.asarray(art.crop(art.getbbox()), dtype=np.float32) / 255
        xx = ((y[m] - l) * glyph.shape[1] / w).astype(int).clip(0, glyph.shape[1] - 1)
        yy = ((z[m] - t) * glyph.shape[0] / h).astype(int).clip(0, glyph.shape[0] - 1)
        opacity = glyph[yy, xx] * np.clip(0.72 + 0.12 * medium[m], 0.30, 0.93)
        colors[m] += opacity[:, None] * (mask - colors[m])
        metal[m] *= 1 - opacity
        rough[m] += (0.59 - rough[m]) * opacity
        height[m] += 0.07 * opacity


def painter(key, board):
    def paint(values, ids, valid):
        palette = np.array([list(bytes.fromhex(s)) for s in PALETTES[key].split()], dtype=np.float32)
        rng = np.random.default_rng(172 + list(PALETTES).index(key))
        noise = rng.standard_normal((512, 512), dtype=np.float32)
        x, y, z, bend, cavity = values[valid].T
        code = ids[valid]
        px = board.origin / board.unit - y
        py = board.center - z / board.scale
        s = board.unit * 1250
        u = (-y + 0.23 * x) * s
        v = (-z + 0.42 * x) * s
        cloud = sample(noise, u / 93, v / 45)
        mid = sample(noise, u / 16, v / 9)
        fine = sample(noise, u / 0.89, v / 0.75)
        run = sample(noise, u / 11, (v + 0.04 * u) * 1.84)
        # Break up highlights on raised paint. Keep sheltered surfaces and flat faces quieter.
        edge = bend * np.clip(0.31 + 0.35 * mid + 0.24 * cloud + 0.15 * fine, 0, 1)
        edge *= 1 - 0.62 * np.clip(cavity, 0, 1)
        scratch = np.clip(run - 1.2, 0, 1) * np.clip(0.43 + cloud, 0, 1)
        colors = palette[code]
        rough = np.array([0.425, 0.56, 0.34, 0.505, 0.43, 0.63, 0.51, 0.59, 0.715])[code]
        metal = np.array([0.77, 0.58, 0.86, 0.0, 0.0, 0.0, 0.06, 0.0, 0.0])[code]
        rough += 0.019 * mid + 0.015 * cloud + 0.027 * fine + 0.075 * cavity - 0.135 * edge
        height = 0.023 * fine + 0.012 * run
        hard = (code == BASE) | (code == DARK) | (code == POLISH) | (code == PAINT)
        colors += (1.9 * cloud + 1.5 * mid + 1.9 * fine + edge * 17 - 6 * cavity)[:, None]
        colors[hard] += (scratch * 21 + edge * 27)[hard, None]
        metal[code == PAINT] += 0.35 * edge[code == PAINT]
        rough[hard] -= 0.105 * scratch[hard]
        grain = code == GRAIN
        if grain.any():
            wood = np.asarray(Image.open(PLANK).convert("L"), dtype=np.float32)[498:609, 357:963]
            wood = (wood - wood.mean()) / wood.std()
            # The crop is not tileable. Reflect at its boundaries to remove the jump at u=0.
            wood = np.block([[wood, wood[:, ::-1]], [wood[::-1, :], wood[::-1, ::-1]]])
            k, l = u[grain] + 328, v[grain] + 27
            bend = sample(noise, k / 128, l / 50)
            wave = (0.115 if key == "quarry" else -0.175) * k + 5 * bend
            fibers = sample(wood, k * 0.84, l * 0.94 + wave)
            pores = sample(wood, k * 1.26, l * 2.1 + wave * 1.6)
            colors[grain] += (14 * fibers + 5 * pores + 5 * cloud[grain] + 11 * edge[grain])[:, None] * [
                1,
                0.74,
                0.49,
            ]
            rough[grain] += 0.034 * fibers - 0.04
            height[grain] += 0.063 * fibers + 0.052 * pores
        stipple = code == MATTE
        knurl = np.cos(3.1 * (u[stipple] + v[stipple])) * np.cos(3.1 * (u[stipple] - v[stipple]))
        height[stipple] += 0.14 * knurl + 0.05 * fine[stipple]
        colors[stipple] += (5 * knurl + 2 * fine[stipple])[:, None]
        stamp(colors, rough, metal, height, palette[INK], x, px, py, key, mid)
        rgba = np.zeros((SIZE, SIZE, 7), dtype=np.float32)
        rgba[valid] = np.column_stack(
            (
                colors.clip(0, 255),
                255 * (1 - 0.27 * cavity),
                255 * rough.clip(0.21, 0.85),
                255 * metal,
                height,
            )
        )
        return rgba

    return paint
