"""Tiling micro-detail for close views, used as the material's detail layer on UV2 (one tile
covers 0.5 m). Writes assets/revamp/shared/micro_<kind>_{albedo,normal}.webp.

  py tools/revamp/micro.py"""
from pathlib import Path
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "revamp" / "shared"
N = 1024
rng = np.random.default_rng(7)
FX, FY = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N)


def band(lo, hi, stretch=(1, 1), power=0.0):
    """Tileable noise between two frequencies (cycles per tile), zero mean, unit deviation."""
    f = np.hypot(FX * stretch[0], FY * stretch[1])
    m = np.exp(-(np.log(np.maximum(f, 1e-3) / np.sqrt(lo * hi)) / np.log(hi / lo) * 1.6) ** 2) * np.maximum(f, 1) ** -power
    a = np.fft.ifft2(np.fft.fft2(rng.normal(size=(N, N))) * m).real
    return (a - a.mean()) / a.std()


def scratches(count, length, width=0.8, curve=0.15):
    """Wrapped hairlines."""
    im = np.zeros((N, N), np.float32)
    for _ in range(count):
        x, y = rng.uniform(0, N, 2)
        a = rng.uniform(0, 2 * np.pi)
        v = rng.uniform(0.25, 1.0)
        n = int(rng.uniform(0.3, 1.0) * length)
        da = rng.normal(0, curve) / length
        for i in range(n):
            x += np.cos(a); y += np.sin(a); a += da
            fade = np.sin(np.pi * i / n)
            xi, yi = int(x) % N, int(y) % N
            im[yi, xi] = max(im[yi, xi], v * fade)
    k = np.exp(-0.5 * (np.minimum(np.arange(N), N - np.arange(N)) / width) ** 2)
    return np.fft.ifft2(np.fft.fft2(im) * np.fft.fft(k)[None, :] * np.fft.fft(k)[:, None]).real


def save(name, albedo, height, strength):
    OUT.mkdir(parents=True, exist_ok=True)
    a = np.clip(albedo, 0, 1)
    Image.fromarray((np.stack([a] * 3, -1) * 255).astype(np.uint8)).save(OUT / f"micro_{name}_albedo.webp", quality=90, method=6)
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.stack([-dx, dy, np.ones_like(dx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(OUT / f"micro_{name}_normal.webp", quality=95, method=6)


# Hard: fine speckle, dust and hairlines, for paint, metal, plastic and glassfibre.
sc = scratches(240, 220) + 0.5 * scratches(500, 60)
speck = band(120, 420)
cloud = band(6, 40, power=0.6)
save("hard", 0.93 + speck * 0.018 + cloud * 0.028 - np.clip(band(60, 200) - 1.9, 0, 1) * 0.20 + sc * 0.05, speck * 0.35 + cloud * 0.25 - sc * 2.2, 0.16)
# Grit: mineral grain for concrete, stone and plaster.
grain = band(60, 480, power=0.3)
pit = np.clip(band(30, 120) - 1.6, 0, 1)
save("grit", 0.90 + grain * 0.045 + cloud * 0.03 - pit * 0.28, grain * 0.8 - pit * 2.2, 0.32)
# Cloth: plain weave, about 1.9 mm a thread pair.
t = np.linspace(0, 2 * np.pi * 132, N, endpoint=False)
u, v = np.meshgrid(t, t)
w = band(10, 60) * 0.35
su, sv = np.sin(u + w), np.sin(v + w)
over = np.where(su * sv > 0, np.abs(su), np.abs(sv))
save("cloth", 0.86 + over * 0.10 + band(40, 300, (1, 6)) * 0.025 + cloud * 0.03, over * 1.1 + band(150, 450) * 0.25, 0.42)
# Wood: long fibre along u.
fibre = band(40, 420, (0.06, 1.0), 0.25)
pores = np.clip(band(80, 380, (0.10, 1.0)) - 1.5, 0, 1)
save("wood", 0.92 + fibre * 0.035 - pores * 0.30, fibre * 0.4 - pores * 1.5, 0.22)
# Skin: pores and fine creases.
save("skin", 0.95 + band(80, 300) * 0.02 - np.clip(band(110, 320) - 1.4, 0, 1) * 0.10, band(90, 320) * 0.7 - np.clip(band(110, 320) - 1.2, 0, 1) * 1.3, 0.24)
print("micro detail written to", OUT)
