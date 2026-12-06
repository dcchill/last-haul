"""Step 2 of the authored rematerial (validation test V4): unwraps each sample asset onto one
atlas and paints albedo, ORM and normal maps for it. The geometry from step 1
(export_remat.gd) is only read; the engine puts the new UVs on the original arrays.

    blender -b --factory-startup -P tools/realism/blender/remat.py -- <work_dir> [kind ...]

Writes assets/rematerial/<kind>/{albedo,normal,orm}.jpg and uv.bin. Everything painted is
generated here from seeded noise and the source model's own colours and textures.
Rules (art bible): albedo is colour only, occlusion goes in ORM red, normals are OpenGL.
"""
import json
import math
import os
import struct
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
SIZE = {"prop": 1024, "weapon": 2048, "human": 1024, "infected": 1024}
# Occlusion reach in metres.
REACH = {"prop": 0.22, "weapon": 0.05, "human": 0.14, "infected": 0.16}
EPS = 0.0012          # step for height gradients, metres
SHARP = math.radians(38)

# ------------------------------------------------------------------ noise

def _hash(ix, iy, iz, seed):
    h = (ix.astype(np.uint32) * np.uint32(73856093)) ^ (iy.astype(np.uint32) * np.uint32(19349663)) \
        ^ (iz.astype(np.uint32) * np.uint32(83492791)) ^ np.uint32((seed * 2654435761) & 0xFFFFFFFF)
    h = (h ^ (h >> np.uint32(13))) * np.uint32(1274126177)
    h ^= h >> np.uint32(16)
    return h.astype(np.float32) / np.float32(4294967295.0)


def noise(P, freq, seed=0):
    """Value noise in 0..1; `freq` is lattice cells per metre, per axis or for all."""
    q = P * np.asarray(freq, np.float32)
    i = np.floor(q)
    f = q - i
    f = f * f * (3.0 - 2.0 * f)
    i = i.astype(np.int64)
    out = 0.0
    for dx in (0, 1):
        wx = f[:, 0] if dx else 1.0 - f[:, 0]
        for dy in (0, 1):
            wy = f[:, 1] if dy else 1.0 - f[:, 1]
            for dz in (0, 1):
                wz = f[:, 2] if dz else 1.0 - f[:, 2]
                out = out + wx * wy * wz * _hash(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz, seed)
    return out


def fbm(P, freq, seed=0, octaves=3):
    total = 0.0
    amp = 1.0
    norm = 0.0
    freq = np.asarray(freq, np.float32)
    for o in range(octaves):
        total = total + amp * noise(P, freq * 2 ** o, seed + 31 * o)
        norm += amp
        amp *= 0.55
    return total / norm


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def ridge(x, sharp):
    return np.clip(1.0 - np.abs(x - 0.5) * sharp, 0.0, 1.0)


def mix(a, b, k):
    # Colours are (3,) or (N, 3); scalar fields are (N,) and N is never 3.
    if any(np.ndim(v) == 2 or np.shape(v) == (3,) for v in (a, b)):
        k = np.asarray(k)[:, None]
    return a + (np.asarray(b) - a) * k


def lin(hexcolour):
    c = np.array([int(hexcolour[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def srgb(c):
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)

# ------------------------------------------------------------------ surfaces
# Each takes the points and what is known there, and returns albedo (linear), roughness,
# metallic and relief height in metres.

def scratches(P, seed, freq=(260.0, 14.0, 260.0)):
    """Short thin lines in two directions, only in some areas."""
    tilt = np.array([[0.82, 0.57, 0.0], [-0.54, 0.78, 0.32], [0.18, -0.26, 0.95]], np.float32)
    Q = P @ tilt
    a = ridge(noise(Q, freq, seed), 18.0)
    b = ridge(noise(Q @ tilt, (freq[1], freq[0], freq[2]), seed + 1), 18.0)
    where = smooth(0.58, 0.76, noise(P, 9.0, seed + 2))
    return np.maximum(a, b) * where


def paint(P, c):
    """Painted sheet steel: chipped on edges, rust where the paint is gone, grime low."""
    base = c["base"] * (0.9 + 0.22 * fbm(P, 5.0, 1))[:, None]
    jag = fbm(P, 90.0, 2)
    worn = smooth(0.5, 0.68, fbm(P, 7.0, 17))
    chip = smooth(0.008, 0.002, c["edge"] + (jag - 0.5) * 0.045 + (1.0 - worn) * 0.02)
    chip = np.maximum(chip, smooth(0.73, 0.76, fbm(P, 26.0, 3)) * smooth(0.55, 0.7, noise(P, 4.0, 4)))
    halo = np.clip(smooth(0.024, 0.005, c["edge"] + (jag - 0.5) * 0.05) - chip, 0, 1) * smooth(0.45, 0.75, fbm(P, 14.0, 5)) * worn
    run = smooth(0.62, 0.84, fbm(P, (38.0, 2.5, 38.0), 6)) * (1.0 - np.abs(c["n"][:, 1])) * smooth(0.4, 0.7, noise(P, 3.0, 7))
    line = scratches(P, 8)
    dirt = np.clip((1.0 - c["ao"]) * 1.3 + smooth(0.34, 0.02, c["y"] + (fbm(P, 11.0, 9) - 0.5) * 0.2)
                   + smooth(0.5, 0.8, fbm(P, 7.0, 10)) * 0.45, 0, 1)
    dust = smooth(0.7, 0.95, c["n"][:, 1]) * (0.5 + 0.5 * fbm(P, 12.0, 11))
    bare = np.where((noise(P, 30.0, 12) > 0.5)[:, None], lin("8f8b84"), lin("5d493a"))
    alb = mix(base, lin("7a4a28"), np.clip(halo * 0.8 + run * 0.65, 0, 1))
    alb = mix(alb, bare, chip)
    alb = mix(alb, base * 1.3 + 0.015, line * 0.5 * (1 - chip))
    alb = mix(alb, alb * np.array([0.42, 0.36, 0.28]), dirt * 0.8)
    alb = mix(alb, lin("7d7362"), dust * 0.55)
    rough = mix(0.4 + 0.2 * fbm(P, 16.0, 13), 0.34, chip)
    rough = mix(mix(rough, 0.85, np.maximum(dirt * 0.8, np.maximum(halo, run))), 0.95, dust)
    metal = np.clip(chip * (noise(P, 30.0, 12) > 0.5) * (1 - dirt * 0.6), 0, 1)
    height = fbm(P, 330.0, 14, 1) * 0.00012 - chip * 0.00055 - line * 0.00018 + halo * fbm(P, 220.0, 15) * 0.0004 \
        + fbm(P, 9.0, 16, 2) * 0.0016
    return alb, rough, metal, height


def _steel(P, c, tone, rough0, wear_to, wear_rough):
    cloud = fbm(P, 22.0, 21)
    base = tone * (0.75 + 0.5 * cloud)[:, None]
    edge = smooth(0.0042, 0.0006, c["edge"] + (fbm(P, 150.0, 22) - 0.5) * 0.01) * smooth(0.36, 0.68, fbm(P, 17.0, 23))
    line = scratches(P, 24, (520.0, 28.0, 520.0))
    oil = smooth(0.55, 0.75, fbm(P, 13.0, 25))
    dirt = np.clip((1.0 - c["ao"]) * 1.4 + smooth(0.6, 0.85, fbm(P, 31.0, 26)) * 0.35, 0, 1)
    pits = smooth(0.76, 0.82, noise(P, 420.0, 27)) * smooth(0.5, 0.8, fbm(P, 11.0, 28))
    alb = mix(base, wear_to, np.clip(edge + line * 0.65, 0, 1))
    alb = mix(alb, lin("33261c"), dirt * 0.75)
    alb = mix(alb, lin("6b3d22"), pits * 0.7)
    rough = rough0 + (cloud - 0.5) * 0.3 - oil * 0.14 + (fbm(P, 200.0, 29) - 0.5) * 0.12
    rough = mix(mix(rough, wear_rough, np.clip(edge + line, 0, 1)), 0.8, np.maximum(dirt * 0.8, pits))
    metal = 1.0 - dirt * 0.55 - pits * 0.5
    height = fbm(P, 380.0, 30, 2) * 0.00014 - line * 0.00012 - pits * 0.0003 + fbm(P, 40.0, 31) * 0.0004
    return alb, rough, metal, height


def steel(P, c):
    return _steel(P, c, np.clip(c["base"] * 0.9, 0.06, 0.5), 0.42, lin("c4c4c0"), 0.28)


def blued(P, c):
    return _steel(P, c, lin("383b40"), 0.4, lin("a9a9a5"), 0.27)


def worn_steel(P, c):
    return _steel(P, c, lin("6d6e6c"), 0.36, lin("c9c8c2"), 0.24)


def wood(P, c):
    """Oiled hardwood with the grain along the longest side of the model."""
    long = c["long"]
    cross = [i for i in range(3) if i != long]
    wander = (fbm(P, 14.0, 41) - 0.5) * 0.02
    freq = np.full(3, 150.0, np.float32)
    freq[long] = 9.0
    r = np.hypot(P[:, cross[0]] - 0.045, P[:, cross[1]] + 0.03) + wander
    rings = 0.5 + 0.5 * np.sin(r * math.tau / 0.0065)
    fibre = fbm(P, freq, 42, 3)
    alb = mix(lin("77462a"), lin("48291a"), np.clip((rings - 0.5) * 0.45 + (fibre - 0.5) * 1.5 + 0.45, 0, 1))
    pores = smooth(0.68, 0.76, noise(P, freq * 3.0, 43))
    alb = mix(alb, lin("22120b"), pores * 0.8)
    edge = smooth(0.007, 0.001, c["edge"] + (fbm(P, 110.0, 44) - 0.5) * 0.012) * smooth(0.35, 0.65, fbm(P, 16.0, 45))
    ding = smooth(0.75, 0.8, fbm(P, 75.0, 46)) * smooth(0.45, 0.7, noise(P, 9.0, 47))
    grip = smooth(0.45, 0.75, fbm(P, 18.0, 48))
    dirt = np.clip((1.0 - c["ao"]) * 1.4, 0, 1)
    alb = mix(alb, lin("9c7552"), edge * 0.65)
    alb = mix(alb, lin("8a6444"), ding * 0.45)
    alb = mix(alb, alb * 0.45, np.maximum(dirt, grip * 0.35))
    rough = 0.4 + (fibre - 0.5) * 0.3 - grip * 0.17 + pores * 0.2
    rough = mix(mix(rough, 0.72, np.maximum(edge, ding)), 0.8, dirt)
    height = fibre * 0.00025 - pores * 0.0002 - ding * 0.0008 + rings * 0.00008
    return alb, rough, np.zeros(len(P)), height


def _cloth(P, c, rough0, thread, fold, band=0.0):
    base = c["base"] * (0.8 + 0.42 * fbm(P, 12.0, 51))[:, None]
    wave = np.sin(P[:, 0] * math.tau / thread) * np.sin(P[:, 1] * math.tau / thread) \
        + np.sin(P[:, 2] * math.tau / thread) * np.sin(P[:, 1] * math.tau / thread)
    warp = P + (noise(P, 8.0, 52)[:, None] - 0.5) * 0.07
    creases = ridge(fbm(warp, (7.0, 19.0, 7.0), 53, 2), 4.0) ** 3
    bags = fbm(warp, (7.0, 10.0, 7.0), 54, 1)
    slub = fbm(P, (220.0, 40.0, 220.0), 55, 2)
    seam = smooth(0.006, 0.002, np.abs(c["edge"] - 0.009))
    stitch = seam * (np.sin((P[:, 0] + P[:, 1] + P[:, 2]) * math.tau / 0.011) > 0.0)
    webbing = smooth(0.35, 0.8, np.sin(P[:, 1] * math.tau / 0.042)) if band else np.zeros(len(P))
    frayed = smooth(0.008, 0.001, c["edge"] + (fbm(P, 120.0, 56) - 0.5) * 0.014) * smooth(0.4, 0.7, fbm(P, 14.0, 57))
    dirt = np.clip((1.0 - c["ao"]) * 1.1 + smooth(0.55, 0.05, c["y"] + (fbm(P, 9.0, 58) - 0.5) * 0.35) * 0.75
                   + smooth(0.52, 0.72, fbm(P, 6.5, 59)) * 0.7, 0, 1)
    stain = smooth(0.6, 0.68, fbm(P, 10.0, 60))
    alb = base * (1.0 + (slub - 0.5) * 0.45 + wave * 0.025)[:, None]
    alb = mix(alb, base * 1.7 + 0.015, frayed * 0.75)
    alb = mix(alb, alb * 0.5, stitch * 0.8)
    alb = mix(alb, alb * 1.22, webbing * band)
    alb = mix(alb, alb * np.array([0.46, 0.38, 0.27]) + 0.006, dirt * 0.78)
    alb = mix(alb, alb * 0.55, stain * 0.65)
    rough = rough0 + (slub - 0.5) * 0.2 - stain * 0.16
    height = wave * 0.00008 + creases * fold * 0.5 + bags * fold + seam * 0.001 - stitch * 0.0006 \
        + slub * 0.00018 + webbing * band * 0.0012
    return alb, rough, np.zeros(len(P)), height


def cloth(P, c):
    return _cloth(P, c, 0.92, 0.012, 0.0055)


def nylon(P, c):
    return _cloth(P, c, 0.64, 0.011, 0.0022, 1.0)


def canvas(P, c):
    return _cloth(P, c, 0.82, 0.014, 0.0032)


def leather(P, c):
    base = c["base"] * (0.82 + 0.36 * fbm(P, 14.0, 61))[:, None]
    grain = fbm(P, 230.0, 62, 2)
    warp = P + (noise(P, 12.0, 63)[:, None] - 0.5) * 0.04
    creases = ridge(fbm(warp, (24.0, 60.0, 24.0), 64, 2), 6.0) ** 2 * smooth(0.4, 0.65, noise(P, 7.0, 65))
    scuff = np.clip(smooth(0.013, 0.002, c["edge"] + (fbm(P, 80.0, 66) - 0.5) * 0.024) * smooth(0.35, 0.65, fbm(P, 13.0, 67))
                    + smooth(0.67, 0.74, fbm(P, 33.0, 68)) * 0.7, 0, 1)
    dirt = np.clip((1.0 - c["ao"]) * 1.2 + smooth(0.28, 0.0, c["y"] + (fbm(P, 15.0, 69) - 0.5) * 0.2), 0, 1)
    alb = mix(base, base * 1.5 + 0.006, scuff * 0.6)
    alb = mix(alb, base * 0.55, creases * 0.8)
    alb = mix(alb, lin("2a2219"), dirt * 0.4)
    rough = mix(mix(0.42 + (grain - 0.5) * 0.3, 0.78, scuff), 0.9, dirt * 0.8)
    height = grain * 0.00075 - creases * 0.0018 + fbm(P, 22.0, 70) * 0.0022
    return alb, rough, np.zeros(len(P)), height


def rubber(P, c):
    alb, rough, metal, height = leather(P, c)
    shine = smooth(0.45, 0.75, fbm(P, 19.0, 71))
    return alb, rough + 0.04 - shine * 0.12, metal, height * 0.45


def skin(P, c):
    base = c["base"]
    red = smooth(0.48, 0.72, fbm(P, 26.0, 81))
    sallow = smooth(0.5, 0.75, fbm(P, 15.0, 82))
    freckle = smooth(0.74, 0.8, noise(P, 260.0, 83)) * smooth(0.45, 0.7, noise(P, 20.0, 84))
    pores = smooth(0.62, 0.75, noise(P, 420.0, 85))
    lines = ridge(fbm(P, (55.0, 150.0, 55.0), 86, 2), 9.0) ** 2
    dirt = np.clip((1.0 - c["ao"]) * 1.1 + smooth(0.56, 0.76, fbm(P, 18.0, 87)) * 0.75, 0, 1)
    alb = base * (0.92 + 0.18 * fbm(P, 60.0, 88))[:, None]
    alb = mix(alb, alb * np.array([1.18, 0.72, 0.68]), red * 0.7)
    alb = mix(alb, alb * np.array([0.96, 1.0, 0.78]), sallow * 0.6)
    alb = mix(alb, alb * 0.55, freckle)
    alb = mix(alb, alb * np.array([0.5, 0.42, 0.32]), dirt * 0.7)
    sweat = smooth(0.5, 0.72, fbm(P, 22.0, 89))
    rough = 0.56 - sweat * 0.2 + pores * 0.14 + dirt * 0.2
    height = -pores * 0.00035 - lines * 0.0007 + fbm(P, 70.0, 90) * 0.0016
    return alb, rough, np.zeros(len(P)), height


def teeth(P, c):
    stain = fbm(P, 130.0, 91)
    alb = mix(c["base"], lin("7a6238"), smooth(0.35, 0.75, stain))
    return alb, 0.28 + stain * 0.2, np.zeros(len(P)), stain * 0.0002


def tissue(P, c):
    """Infected flesh: mottled, veined and torn, wet where it is torn."""
    warp = P + (np.stack([noise(P, 10.0, 101), noise(P, 10.0, 102), noise(P, 10.0, 103)], 1) - 0.5) * 0.09
    veins = np.clip(ridge(fbm(warp, 13.0, 104, 2), 15.0) ** 2 + ridge(fbm(warp, 34.0, 105, 2), 17.0) ** 2 * 0.65, 0, 1) \
        * smooth(0.33, 0.6, fbm(P, 8.0, 106))
    mottle = fbm(P, 30.0, 107)
    bruise = smooth(0.52, 0.7, fbm(P, 9.0, 108))
    pale = smooth(0.58, 0.74, fbm(P, 16.0, 109))
    wound = smooth(0.685, 0.71, fbm(warp, 11.0, 110))
    rim = np.clip(smooth(0.63, 0.69, fbm(warp, 11.0, 110)) - wound, 0, 1)
    lumps = fbm(warp, 48.0, 111, 2)
    pores = smooth(0.66, 0.78, noise(P, 300.0, 112))
    dirt = np.clip((1.0 - c["ao"]) * 1.2 + smooth(0.3, 0.0, c["y"]) * 0.7, 0, 1)
    alb = c["base"] * (0.72 + 0.6 * mottle)[:, None]
    alb = mix(alb, alb * np.array([0.82, 0.74, 0.82]), bruise * 0.7)
    alb = mix(alb, alb * 1.25, pale * 0.4)
    alb = mix(alb, lin("37202e"), veins * 0.75)
    alb = mix(alb, lin("6e3b2c"), rim * 0.6)
    alb = mix(alb, lin("5e1512") * (0.6 + 0.9 * noise(P, 120.0, 113))[:, None], wound)
    alb = mix(alb, alb * np.array([0.5, 0.4, 0.3]), dirt * 0.6)
    ooze = smooth(0.52, 0.7, fbm(P, 20.0, 114))
    rough = mix(0.56 - ooze * 0.3 + pores * 0.12 + dirt * 0.2, 0.17, np.maximum(wound, rim * 0.5))
    height = lumps * 0.0055 + veins * 0.0016 - wound * 0.0045 + rim * 0.0018 - pores * 0.0004
    return alb, rough, np.zeros(len(P)), height


def rags(P, c):
    alb, rough, metal, height = _cloth(P, c, 0.9, 0.012, 0.006)
    blood = smooth(0.6, 0.66, fbm(P, 8.5, 121))
    drip = smooth(0.64, 0.74, fbm(P, (40.0, 6.0, 40.0), 122)) * smooth(0.45, 0.65, noise(P, 5.0, 123))
    k = np.clip(blood + drip, 0, 1)
    alb = mix(alb, lin("3d0f0c"), k * 0.85)
    return alb, rough - k * 0.45, metal, height


MATERIALS = {
    "prop": {"metal_olive": paint, "steel_dark": steel, "steel": steel},
    "weapon": {"Metal": blued, "MetalWorn": worn_steel, "Wood": wood},
    "human": {"Skin": skin, "Cloth": cloth, "Gear": nylon, "Boots": leather, "Tex_Canvas": canvas,
              "Tex_Webbing": nylon, "Tex_Flap": canvas, "Tex_Mask": rubber, "Tex_Teeth": teeth},
}
# The game lays a grime pass over imported models; these stand in for it.
VALUE = {"prop": 0.84, "weapon": 0.95, "human": 0.7, "infected": 0.46}


def runner_class(colour):
    """The runner's palette: greens, reds and skin tones are tissue, the rest is clothing."""
    c = srgb(colour)
    green = (c[:, 1] > c[:, 0] * 1.02) & (c[:, 1] > c[:, 2])
    flesh = (c[:, 0] > 0.2) & (c[:, 0] > c[:, 1] * 1.6)
    skin_tone = (c[:, 0] > 0.42) & (c[:, 0] > c[:, 2] * 1.15)
    return green | flesh | skin_tone

# ------------------------------------------------------------------ geometry

def sharp_edges(pos):
    """Per triangle, its three edges as segments, kept where the surface turns away sharply."""
    tris = pos.reshape(-1, 3, 3)
    n = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    keys = [[tuple(k) for k in t] for t in np.round(tris * 5000).astype(np.int64)]
    owners = {}
    for t, k in enumerate(keys):
        for e in range(3):
            owners.setdefault(frozenset((k[e], k[(e + 1) % 3])), []).append((t, (e + 2) % 3))
    seg = np.full((len(tris), 3, 2, 3), 1e6, np.float32)
    for t, k in enumerate(keys):
        for e in range(3):
            for other, apex in owners[frozenset((k[e], k[(e + 1) % 3]))]:
                if other == t:
                    continue
                # Godot winds clockwise, so the face normal here points inwards.
                turns = math.acos(float(np.clip(np.dot(n[t], n[other]), -1, 1))) > SHARP
                convex = np.dot(tris[other, apex] - tris[t, e], -n[t]) < 1e-5
                if turns and convex:
                    seg[t, e] = (tris[t, e], tris[t, (e + 1) % 3])
    return seg, n


def blend_colours(pos, colours, flesh, amount):
    """Softens a palette model's one-swatch-per-face patchwork: each corner takes on the
    average of the faces meeting there, within tissue or within clothing."""
    kind = np.repeat(flesh[::3], 3)
    keys = [tuple(k) + (bool(f),) for k, f in zip(np.round(pos * 5000).astype(np.int64), kind)]
    index = {}
    at = np.array([index.setdefault(k, len(index)) for k in keys])
    total = np.zeros((len(index), 3), np.float32)
    count = np.zeros(len(index), np.float32)
    np.add.at(total, at, colours)
    np.add.at(count, at, 1)
    return colours + (total[at] / count[at][:, None] - colours) * amount


def edge_distance(P, seg):
    best = np.full(len(P), 1e3, np.float32)
    for e in range(3):
        a = seg[:, e, 0]
        d = seg[:, e, 1] - a
        t = np.clip(np.sum((P - a) * d, 1) / np.maximum(np.sum(d * d, 1), 1e-12), 0, 1)
        best = np.minimum(best, np.linalg.norm(P - a - d * t[:, None], axis=1))
    return best


def unwrap(pos):
    """Smart-projects the triangle soup; returns one UV per corner, in the same order."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    index = {}
    verts = []
    faces = []
    for t in range(len(pos) // 3):
        face = []
        for p in pos[t * 3:t * 3 + 3]:
            key = tuple(np.round(p * 20000).astype(np.int64))
            at = index.get(key)
            if at is None or at in face:
                at = len(verts)
                index[key] = at
                verts.append(tuple(float(v) for v in p))
            face.append(at)
        faces.append(face)
    mesh = bpy.data.meshes.new("atlas")
    mesh.from_pydata(verts, [], faces)
    obj = bpy.data.objects.new("atlas", mesh)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004)
    bpy.ops.object.mode_set(mode="OBJECT")
    uv = np.array([d.uv for d in mesh.uv_layers.active.data], np.float32)
    assert len(uv) == len(pos)
    return np.clip(uv, 0.0, 1.0)


def rasterise(uv, res):
    """Covered texels: triangle index and barycentric weights."""
    px = uv.reshape(-1, 3, 2) * res - 0.5
    tri = np.full((res, res), -1, np.int64)
    bary = np.zeros((res, res, 3), np.float32)
    inside = np.full((res, res), -1e9, np.float32)
    for t, (a, b, c) in enumerate(px):
        den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(den) < 1e-9:
            continue
        lo = np.maximum(np.floor(np.minimum(np.minimum(a, b), c) - 1).astype(int), 0)
        hi = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c) + 1).astype(int), res - 1)
        if (hi < lo).any():
            continue
        x, y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
        w0 = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (y - c[1])) / den
        w1 = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (y - c[1])) / den
        w = np.stack([w0, w1, 1 - w0 - w1], -1).astype(np.float32)
        # Distance inside the nearest edge, in texels, so thin triangles still get texels.
        sides = np.array([np.linalg.norm(b - c), np.linalg.norm(c - a), np.linalg.norm(a - b)])
        depth = np.min(w * (abs(den) / np.maximum(sides, 1e-6)), -1)
        take = (depth > -0.9) & (depth > inside[y, x])
        yy, xx = y[take], x[take]
        inside[yy, xx] = depth[take]
        tri[yy, xx] = t
        bary[yy, xx] = w[take]
    ys, xs = np.nonzero(tri >= 0)
    return ys, xs, tri[ys, xs], np.clip(bary[ys, xs], -0.2, 1.2)


def dilate(img, covered, rounds):
    img = img.copy()
    covered = covered.copy()
    for _ in range(rounds):
        total = np.zeros_like(img)
        count = np.zeros(covered.shape, np.float32)
        for axis, step in ((0, 1), (0, -1), (1, 1), (1, -1)):
            c = np.roll(covered, step, axis)
            total += np.roll(img, step, axis) * c[..., None]
            count += c
        grow = (~covered) & (count > 0)
        img[grow] = total[grow] / count[grow][:, None]
        covered |= grow
    return img, covered


def occlusion(pos, uv, normals, res, reach):
    """Ray-cast ambient occlusion at a quarter of the atlas size, 1 open, 0 shut in."""
    small = res // 4
    tree = BVHTree.FromPolygons([tuple(map(float, p)) for p in pos], [(i, i + 1, i + 2) for i in range(0, len(pos), 3)])
    ys, xs, t, w = rasterise(uv, small)
    P = np.einsum("ij,ijk->ik", w, pos.reshape(-1, 3, 3)[t])
    N = np.einsum("ij,ijk->ik", w, normals.reshape(-1, 3, 3)[t])
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    rays = 28
    k = np.arange(rays) + 0.5
    r = np.sqrt(k / rays)
    phi = k * 2.399963
    local = np.stack([r * np.cos(phi), r * np.sin(phi), np.sqrt(1 - r * r)], 1)
    ao = np.ones(len(P), np.float32)
    for i in range(len(P)):
        n = N[i]
        helper = np.array([1.0, 0, 0]) if abs(n[0]) < 0.8 else np.array([0, 1.0, 0])
        tx = np.cross(helper, n)
        tx /= np.linalg.norm(tx)
        basis = np.stack([tx, np.cross(n, tx), n])
        origin = Vector((P[i] + n * 0.002).tolist())
        shut = 0.0
        for d in local @ basis:
            hit = tree.ray_cast(origin, Vector(d.tolist()), reach)
            if hit[0] is not None:
                shut += 1.0 - 0.6 * hit[3] / reach
        ao[i] = 1.0 - shut / rays
    img = np.ones((small, small, 1), np.float32)
    covered = np.zeros((small, small), bool)
    img[ys, xs, 0] = ao
    covered[ys, xs] = True
    img, _ = dilate(img, covered, 4)
    img = (img + np.roll(img, 1, 0) + np.roll(img, -1, 0) + np.roll(img, 1, 1) + np.roll(img, -1, 1)) / 5.0
    return img[..., 0]


def sample(img, x, y):
    """Bilinear lookup of a small image at pixel coordinates, clamped."""
    h, w = img.shape[:2]
    x = np.clip(x, 0, w - 1.001)
    y = np.clip(y, 0, h - 1.001)
    ix, iy = x.astype(int), y.astype(int)
    fx, fy = x - ix, y - iy
    if img.ndim == 3:
        fx, fy = fx[:, None], fy[:, None]
    return (img[iy, ix] * (1 - fx) * (1 - fy) + img[iy, ix + 1] * fx * (1 - fy)
            + img[iy + 1, ix] * (1 - fx) * fy + img[iy + 1, ix + 1] * fx * fy)


def load_linear(path):
    img = bpy.data.images.load(path)
    w, h = img.size
    px = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(px)
    c = px.reshape(h, w, 4)[..., :3]
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def save(array, path, data):
    res = array.shape[0]
    img = bpy.data.images.new(os.path.basename(path), res, res, alpha=True)
    if data:
        img.colorspace_settings.name = "Non-Color"
    rgba = np.ones((res, res, 4), np.float32)
    rgba[..., :3] = np.clip(array, 0, 1)
    img.pixels.foreach_set(rgba.ravel())
    img.file_format = "JPEG"
    img.save(filepath=path, quality=93)
    preset = path + ".import"
    if not os.path.exists(preset):
        high = "true" if path.endswith("albedo.jpg") else "false"
        normal = 1 if path.endswith("normal.jpg") else 2
        with open(preset, "wb") as f:
            f.write(("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[params]\n\n"
                     f"compress/mode=2\ncompress/high_quality={high}\ncompress/normal_map={normal}\n"
                     "mipmaps/generate=true\ndetect_3d/compress_to=0\n").encode())

# ------------------------------------------------------------------ one asset

def build(kind, work):
    with open(os.path.join(work, kind + ".json")) as f:
        data = json.load(f)
    cat = lambda key, width: np.concatenate([np.array(m[key], np.float32).reshape(-1, width) for m in data["meshes"]])
    pos, normals, colours, own = cat("positions", 3), cat("normals", 3), cat("colours", 3), cat("uvs", 2)
    names = np.array([n for m in data["meshes"] for n in m["materials"]])
    files = np.array([n for m in data["meshes"] for n in m["textures"]])
    res = SIZE[kind]
    source = colours.copy()
    if kind == "infected":
        colours = blend_colours(pos, colours, runner_class(colours), 0.8).astype(np.float32)
    uv = unwrap(pos)
    seg, _ = sharp_edges(pos)
    small_ao = occlusion(pos, uv, normals, res, REACH[kind])

    ys, xs, tri, w = rasterise(uv, res)
    at = lambda a: np.einsum("ij,ijk->ik", w, a.reshape(len(names), 3, -1)[tri])
    P = at(pos)
    N = at(normals)
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    base = at(colours) * VALUE[kind]
    own_uv = at(own)
    ao = sample(small_ao, (xs + 0.5) / 4 - 0.5, (ys + 0.5) / 4 - 0.5)

    # Tangent frame of each triangle in this atlas (v up, so green is OpenGL's).
    t3 = pos.reshape(-1, 3, 3)
    u3 = uv.reshape(-1, 3, 2)
    e1, e2 = t3[:, 1] - t3[:, 0], t3[:, 2] - t3[:, 0]
    d1, d2 = u3[:, 1] - u3[:, 0], u3[:, 2] - u3[:, 0]
    det = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    det = np.where(np.abs(det) < 1e-12, 1e-12, det)
    tan = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / det[:, None]
    bit = (e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) / det[:, None]
    T = tan[tri]
    T -= N * np.sum(T * N, 1, keepdims=True)
    T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9)
    B = np.cross(N, T)
    B *= np.where(np.sum(B * bit[tri], 1, keepdims=True) < 0, -1.0, 1.0)

    long = int(np.argmax(pos.max(0) - pos.min(0)))
    texel_names = names[tri]
    texel_files = files[tri]
    for file in np.unique(texel_files):
        if file:
            img = load_linear(os.path.join(work, file))
            m = texel_files == file
            q = own_uv[m] % 1.0
            h, wd = img.shape[:2]
            base[m] *= sample(img, q[:, 0] * wd - 0.5, (1.0 - q[:, 1]) * h - 0.5)

    if kind == "infected":
        # Classed by each face's own swatch, before any blending across a face.
        flesh = runner_class(source[0::3])[tri]
        groups = [(tissue, flesh), (rags, ~flesh)]
        grey = np.sum(base * [0.2126, 0.7152, 0.0722], 1, keepdims=True)
        green = (base[:, 1] > base[:, 0])[:, None]
        base = base + (grey - base) * np.where(green, 0.18, 0.0)
        base *= np.where(green, 1.0, [0.92, 1.0, 0.9])
    else:
        groups = [(fn, texel_names == name) for name, fn in MATERIALS[kind].items()]
    unknown = ~np.any([m for _, m in groups], 0)
    assert not unknown.any(), set(texel_names[unknown])

    albedo = np.zeros((len(P), 3), np.float32)
    rough = np.zeros(len(P), np.float32)
    metal = np.zeros(len(P), np.float32)
    normal = np.tile(np.array([0, 0, 1], np.float32), (len(P), 1))
    for fn, m in groups:
        if not m.any():
            continue
        heights = []
        for k, offset in enumerate((None, T, B)):
            q = P[m] if offset is None else P[m] + offset[m] * EPS
            ctx = {"base": base[m], "n": N[m], "ao": ao[m], "y": q[:, 1], "long": long,
                   "edge": edge_distance(q, seg[tri[m]])}
            a, r, mt, h = fn(q.astype(np.float32), ctx)
            if k == 0:
                albedo[m], rough[m], metal[m] = a, r, mt
            heights.append(h)
        slope = np.stack([-(heights[1] - heights[0]) / EPS, -(heights[2] - heights[0]) / EPS, np.ones(len(heights[0]))], 1)
        # A cliff in the height field is a stripe in the map: cap the slope.
        slope[:, :2] = np.clip(slope[:, :2], -1.6, 1.6)
        normal[m] = slope / np.linalg.norm(slope, axis=1, keepdims=True)

    covered = np.zeros((res, res), bool)
    covered[ys, xs] = True
    out = os.path.join(ROOT, "assets", "rematerial", kind)
    os.makedirs(out, exist_ok=True)
    encoded = srgb(albedo)
    # Albedo stays inside the library's 30..240 range.
    encoded = np.clip(encoded, 30 / 255.0, 240 / 255.0)
    maps = {"albedo": (encoded, False),
            "normal": (normal * 0.5 + 0.5, True),
            "orm": (np.stack([0.35 + 0.65 * ao, np.clip(rough, 0.05, 1), np.clip(metal, 0, 1)], 1), True)}
    for name, (values, is_data) in maps.items():
        img = np.zeros((res, res, 3), np.float32)
        img[ys, xs] = values
        img, grown = dilate(img, covered, 8)
        img[~grown] = values.mean(0)
        save(img, os.path.join(out, name + ".jpg"), is_data)

    with open(os.path.join(out, "uv.bin"), "wb") as f:
        f.write(struct.pack("<I", len(data["meshes"])))
        start = 0
        for m in data["meshes"]:
            count = len(m["positions"]) // 3
            label = m["name"].encode()
            f.write(struct.pack("<I", len(label)) + label + struct.pack("<I", count))
            godot = uv[start:start + count].copy()
            godot[:, 1] = 1.0 - godot[:, 1]
            f.write(godot.astype("<f4").tobytes())
            start += count
    print("REMAT %s %dpx coverage %.0f%% triangles %d albedo %d..%d" % (
        kind, res, 100.0 * len(P) / res ** 2, len(names), encoded.min() * 255, encoded.max() * 255), flush=True)


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    for kind in args[1:] or ["prop", "weapon", "human", "infected"]:
        build(kind, args[0])


main()
