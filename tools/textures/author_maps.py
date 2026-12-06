"""Writes the PBR library sets that are authored here rather than downloaded: moulded
plastic, canvas fabric, living tissue and brushed stainless steel. Original work, generated
from seeded noise, so they carry no third-party licence.

    python tools/textures/author_maps.py [family ...]

Same layout as the downloaded sets (assets/materials/README conventions in
prep_textures.gd): albedo is detail normalised to mid-grey per channel, normals are OpenGL,
ORM is occlusion, roughness, metallic. Everything tiles. Run `godot --headless --import`
afterwards.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]


def noise(size, cells, seed, stretch=(1, 1)):
    """Tiling value noise in 0..1 with `cells` lattice cells per side (times stretch x, y)."""
    cx, cy = max(1, cells * stretch[0]), max(1, cells * stretch[1])
    lattice = np.random.default_rng(seed).random((cy, cx))
    y = np.arange(size) * cy / size
    x = np.arange(size) * cx / size
    iy, ix = y.astype(int), x.astype(int)
    fy, fx = y - iy, x - ix
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    a = lattice[np.ix_(iy % cy, ix % cx)]
    b = lattice[np.ix_(iy % cy, (ix + 1) % cx)]
    c = lattice[np.ix_((iy + 1) % cy, ix % cx)]
    d = lattice[np.ix_((iy + 1) % cy, (ix + 1) % cx)]
    top = a + (b - a) * fx[None, :]
    return top + (c + (d - c) * fx[None, :] - top) * fy[:, None]


def fbm(size, cells, seed, octaves=4, stretch=(1, 1)):
    total = np.zeros((size, size))
    amp = 1.0
    norm = 0.0
    for o in range(octaves):
        total += amp * noise(size, cells * 2 ** o, seed + o * 17, stretch)
        norm += amp
        amp *= 0.5
    return total / norm


def warp(field, dx, dy):
    size = field.shape[0]
    y, x = np.mgrid[0:size, 0:size]
    return field[(y + dy.astype(int)) % size, (x + dx.astype(int)) % size]


def ridges(field, sharpness):
    """Thin lines where the noise crosses its middle."""
    return np.clip(1.0 - np.abs(field - 0.5) * sharpness, 0.0, 1.0)


def cells(size, count, seed):
    """Tiling cellular distance: 0 at feature points, rising to the borders."""
    rng = np.random.default_rng(seed)
    points = rng.random((count, 2)) * size
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    best = np.full((size, size), 1e9, np.float32)
    for px, py in points:
        ddx = np.abs(x - px)
        ddy = np.abs(y - py)
        ddx = np.minimum(ddx, size - ddx)
        ddy = np.minimum(ddy, size - ddy)
        np.minimum(best, ddx * ddx + ddy * ddy, out=best)
    return np.clip(np.sqrt(best) / (size / np.sqrt(count)), 0.0, 1.0)


def scratches(size, count, seed, length=(0.03, 0.18)):
    rng = np.random.default_rng(seed)
    out = np.zeros((size, size))
    for _ in range(count):
        x, y = rng.random(2) * size
        a = rng.random() * np.pi
        n = int(rng.uniform(*length) * size)
        strength = rng.uniform(0.35, 1.0)
        t = np.arange(n)
        bend = rng.uniform(-0.0015, 0.0015)
        xs = (x + np.cos(a) * t - np.sin(a) * bend * t * t).astype(int) % size
        ys = (y + np.sin(a) * t + np.cos(a) * bend * t * t).astype(int) % size
        out[ys, xs] = np.maximum(out[ys, xs], strength * np.sin(np.pi * (t + 0.5) / n))
    return out


def normal_from(height, depth):
    """OpenGL normal map from a height field given in texels of relief."""
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 0.5 * depth
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 0.5 * depth
    n = np.dstack([-dx, dy, np.ones_like(height)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * 0.5 + 0.5


def plastic(size):
    """Moulded plastic: smooth and glossy, a faint orange-peel skin and handling scratches."""
    peel = fbm(size, 48, 11, 2)
    broad = fbm(size, 4, 12, 4)
    marks = scratches(size, 130, 13)
    height = peel * 0.55 - marks * 0.5 + broad * 1.5
    albedo = 1.0 + (broad - 0.5) * 0.07 + marks * 0.16
    rough = 0.27 + (broad - 0.5) * 0.14 + marks * 0.34 + (peel - 0.5) * 0.04
    ao = np.ones_like(rough)
    return np.dstack([albedo] * 3), normal_from(height, 1.0), ao, rough, 0


def fabric(size):
    """Canvas: a plain weave, soft creases and a stitched seam each tile (0.45 m)."""
    y, x = np.mgrid[0:size, 0:size].astype(np.float64)
    pitch = 8.0
    wob_x = (fbm(size, 24, 21, 2) - 0.5) * 3.0
    wob_y = (fbm(size, 24, 22, 2) - 0.5) * 3.0
    u, v = (x + wob_x) / pitch, (y + wob_y) / pitch
    over = ((np.floor(u) + np.floor(v)) % 2).astype(bool)
    warp_thread = np.abs(np.sin(np.pi * u)) ** 0.6 * (0.65 + 0.35 * np.abs(np.sin(np.pi * v)))
    weft_thread = np.abs(np.sin(np.pi * v)) ** 0.6 * (0.65 + 0.35 * np.abs(np.sin(np.pi * u)))
    weave = np.where(over, warp_thread, weft_thread)
    slub = fbm(size, 10, 23, 3, (6, 1)) - 0.5          # uneven yarn along the weft
    sag = fbm(size, 3, 24, 3)
    folds = fbm(size, 3, 25, 2, (1, 2))                 # soft, mostly level folds
    creases = ridges(fbm(size, 2, 27, 2, (2, 3)), 3.5) ** 3
    # a seam: a raised fold with a row of stitches either side
    d = np.abs(((y - size * 0.31 + (fbm(size, 3, 28, 2) - 0.5) * 8) + size / 2) % size - size / 2)
    seam = np.clip(1.0 - d / 9.0, 0.0, 1.0)
    stitch = (np.clip(1.0 - np.abs(d - 13.0) / 2.0, 0.0, 1.0) * ((x % 14) < 9))
    height = weave * 1.6 + folds * 22.0 + creases * 2.5 + sag * 10.0 + seam * 4.0 - stitch * 1.5 + slub * 0.8
    albedo = 1.0 + (weave - 0.6) * 0.34 + slub * 0.22 + (fbm(size, 6, 29, 4) - 0.5) * 0.22 \
        - stitch * 0.28 + (folds - 0.5) * 0.06
    rough = 0.95 - creases * 0.03
    ao = 1.0 - (1.0 - weave) * 0.3 - stitch * 0.25
    return np.dstack([albedo] * 3), normal_from(height, 1.0), ao, rough, 0


def tissue(size):
    """Living tissue: swollen lumps, branching veins, pores and bruised blotches."""
    qx = (fbm(size, 5, 31, 3) - 0.5) * 110
    qy = (fbm(size, 5, 32, 3) - 0.5) * 110
    lumps = warp(cells(size, 46, 33), qx * 0.4, qy * 0.4)
    big = ridges(warp(fbm(size, 3, 34, 3), qx, qy), 11.0) ** 2.2
    fine = ridges(warp(fbm(size, 7, 35, 3), qx * 0.6, qy * 0.6), 13.0) ** 2.5
    veins = np.clip(big + fine * 0.65, 0.0, 1.0) * np.clip(fbm(size, 4, 36, 2) * 2.2 - 0.45, 0.0, 1.0)
    pores = np.clip(1.0 - cells(size, 1400, 37) * 2.6, 0.0, 1.0)
    bruise = np.clip((fbm(size, 4, 38, 4) - 0.52) * 5.0, 0.0, 1.0)
    pale = np.clip((fbm(size, 6, 39, 4) - 0.55) * 5.0, 0.0, 1.0)
    base = 1.0 + (fbm(size, 12, 40, 4) - 0.5) * 0.24 - (lumps - 0.5) * 0.12 - pores * 0.22
    albedo = np.dstack([base] * 3)
    for mask, mul in ((veins, (0.78, 0.52, 0.88)), (bruise, (0.95, 0.62, 0.74)), (pale, (1.32, 1.24, 1.08))):
        albedo *= 1.0 + mask[:, :, None] * (np.array(mul) - 1.0)
    height = (1.0 - lumps) ** 1.5 * 13.0 + veins * 4.0 - pores * 2.0 + fbm(size, 24, 41, 2) * 1.6
    rough = 0.5 - veins * 0.1 - bruise * 0.14 + pale * 0.2 + pores * 0.15
    ao = 1.0 - lumps ** 3 * 0.35 - pores * 0.2
    return albedo, normal_from(height, 1.0), ao, rough, 0


def stainless(size):
    """Brushed stainless: long fine grain one way, which stretches highlights."""
    grain = fbm(size, 2, 51, 2, (1, 96)) * 0.6 + fbm(size, 3, 52, 2, (1, 64)) * 0.4
    broad = fbm(size, 3, 53, 4)
    marks = scratches(size, 40, 54, (0.02, 0.09))
    height = grain * 1.4 - marks * 0.5
    albedo = 1.0 + (grain - 0.5) * 0.07 + (broad - 0.5) * 0.06 + marks * 0.1
    rough = 0.25 + (grain - 0.5) * 0.11 + (broad - 0.5) * 0.12 + marks * 0.16
    return np.dstack([albedo] * 3), normal_from(height, 0.32), np.ones_like(rough), rough, 1


SETS = {
    "plastic_moulded": (plastic, 512),
    "fabric_canvas": (fabric, 512),
    "tissue": (tissue, 1024),
    "stainless_brushed": (stainless, 1024),
}


def save(array, path, normal):
    Image.fromarray((np.clip(array, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8), "RGB").save(path, quality=93)
    preset = Path(str(path) + ".import")
    if not preset.exists():
        high = "true" if str(path).endswith("_albedo.jpg") else "false"
        preset.write_bytes(("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[params]\n\n"
            f"compress/mode=2\ncompress/high_quality={high}\ncompress/normal_map={1 if normal else 2}\n"
            "mipmaps/generate=true\ndetect_3d/compress_to=0\n").encode())


def main():
    for name in sys.argv[1:] or SETS:
        make, size = SETS[name]
        albedo, normals, ao, rough, metal = make(size)
        albedo = np.clip(albedo * 0.5 / albedo.mean(axis=(0, 1)), 0.0, 1.0)
        out = ROOT / "assets" / "materials" / name
        out.mkdir(parents=True, exist_ok=True)
        save(albedo, out / f"{name}_albedo.jpg", False)
        save(normals, out / f"{name}_normal.jpg", True)
        orm = np.dstack([ao, np.clip(rough, 0.04, 1.0), np.full_like(ao, metal)])
        save(orm, out / f"{name}_orm.jpg", False)
        print(name, size, "px  roughness mean %.2f" % rough.mean())


if __name__ == "__main__":
    main()
