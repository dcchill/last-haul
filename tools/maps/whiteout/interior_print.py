"""Generate the Whiteout paper atlas from the floor register and local DEM.

Run with Python, Pillow and NumPy on the Windows art workstation. The 4x4
grid and gutters for mip filtering match paper.gd.
"""
import gzip
import json
from pathlib import Path
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
DATA = ROOT / "data/terrain"
OUT = ROOT / "assets/terrain/whiteout"
plan = json.loads((DATA / "whiteout.json").read_text(encoding="utf8"))
height = np.frombuffer(gzip.decompress((DATA / "whiteout_height.gz").read_bytes()),
                       dtype="<i2", count=601 * 601).reshape(601, 601) / 100
sheet = Image.new("RGB", (2048, 2048), "#d2c7ae")
ink, rust, teal, blue = "#283537", "#913d2e", "#225653", "#364f68"
rng = random.Random(197)
mono = "consolab.ttf"


def text(x, y, line, size, color=ink, font="arialbd.ttf", anchor="lt"):
    d.text((x, y), line, fill=color, font=ImageFont.truetype(font, size), anchor=anchor)


def save(i):
    sheet.paste(tile, (i % 4 * 512, i // 4 * 512))


# Actual 2 m elevations, 10 m contours and the local district road traces.
for i, (key, name) in enumerate([("A01", "RIDGE"), ("D01", "THERMAL"),
                                 ("B01", "ARRAY"), ("F01", "RESIDENCE")]):
    site = plan["sites"][key]
    left = min(max((site["x"] + 600) // 2 - 128, 0), 345)
    top = min(max((site["z"] + 600) // 2 - 128, 0), 345)
    h = height[top:top+256, left:left+256]
    dz, dx = np.gradient(h)
    grade = np.clip((h - h.mean()) / 140, -.48, .56)
    stock = np.array([209, 204, 175]) + grade[..., None] * [70, 38, 22]
    stock += np.clip(-dx * 18 - dz * 11, -50, 25)[..., None]
    stock[h < plan["lake_level"] + .5] = [116, 159, 166]
    tile = Image.fromarray(stock.clip(0, 255).astype("uint8")).resize((512, 512))
    d = ImageDraw.Draw(tile)
    for y, x in zip(*np.where((np.abs(dx) + np.abs(dz)) > .01)):
        if x == 255 or y == 255:
            continue
        z = h[y:y+2, x:x+2]
        for level in range(int(z.min() // 10 + 1) * 10, int(z.max()) + 1, 10):
            cuts = []
            for a, b in [((0,0),(1,0)), ((1,0),(1,1)), ((1,1),(0,1)), ((0,1),(0,0))]:
                u, v = z[a[1], a[0]], z[b[1], b[0]]
                if min(u, v) < level <= max(u, v):
                    t = (level - u) / (v - u)
                    cuts.append((2*(x+a[0]+t*(b[0]-a[0])), 2*(y+a[1]+t*(b[1]-a[1]))))
            if len(cuts) >= 2:
                d.line(cuts, "#92866d" if level % 50 else "#74654d")
    for j in range(6, 512, 64):
        d.line((j, 0, j, 512), "#a9a991")
        d.line((0, j, 512, j), "#a9a991")
    def pos(x, z):
        return x + 600 - 2*left, z + 600 - 2*top
    for road in plan["roads"].values():
        path = [pos(x, z) for x, z, *_ in road]
        d.line(path, ink, 6)
        d.line(path, "#f5e8cb", 3)
    for tag, b in plan["sites"].items():
        x, y = pos(b["x"], b["z"])
        w, l = b["width"]/2, b["depth"]/2
        if b["front"] in "WE":
            w, l = l, w
        d.rectangle((x-w, y-l, x+w, y+l), fill=rust if tag == key else teal)
        text(x+w+4, y-10, tag, 16, ink, mono)
        if tag == key:
            d.ellipse((x-42, y-39, x+44, y+39), outline=rust, width=4)
    d.rectangle((12, 12, 288, 65), fill=ink)
    text(23, 20, f"BOREALIS   /   {name}", 22, "#fff3d7")
    text(24, 46, "SITE  SURVEY     10 m    N ↑", 14, "#efdcc1", mono)
    save(i)

for i, heading in enumerate(["DUTY ROSTER", "TRANSFER RECORD", "EQUIPMENT LOG", "FIELD NOTES",
                             "STAFF HOUSING", "SERVICE REQUEST", "SHIFT REPORT", "INTAKE REGISTER"]):
    tile = Image.new("RGB", (512, 512), ["#e6deca", "#c8d9d0", "#efdcb9", "#dbdbcb"][i % 4])
    d = ImageDraw.Draw(tile)
    rule = [teal, rust, blue, ink][i % 4]
    d.rectangle((14, 14, 498, 74), rule)
    text(24, 24, "BOREALIS", 39, "#f7eddc")
    text(363, 30, f"BRL / {i+1:02}", 24, "#f7eddc", mono)
    text(20, 89, heading, 30, rule)
    text(23, 131, "REF     DEPT      STATUS          SIGN OFF", 18, ink, mono)
    for j in range(10):
        y = 154 + 30*j
        d.line((18, y, 496, y), "#9d9686", 2)
        if j < (7+i) % 5 + 4:
            row = f"{rng.randint(10,99):02}      {rng.choice(list(plan['sites'])):4}      {rng.choice(['PENDING','---','SIGNED','REVIEW','ON HOLD'])}"
            text(24, y+7, row, 20, ink, mono)
            if rng.random() < .55:
                d.line([(355+q*5, y+17+rng.randint(-11, 7)) for q in range(19)], blue, 2)
    text(23, 468, "INTERNAL    /    KEEP ON FILE", 16, rule, mono)
    if i % 3 == 1:
        d.rectangle((304, 399, 471, 452), outline=rust, width=4)
        text(325, 409, "HOLD", 34, rust)
    save(4+i)

for cell, strings in enumerate([["DRY RATIONS","COFFEE","KITCHEN","FRESH LINEN","COLD STORE","MAINTENANCE","MEDICAL","ARCHIVE"],
                                ["RETURN","INTAKE","REPORTS","INSPECTION","CUSTODY","PERSONNEL","SERVICE","DISPATCH"]]):
    tile = Image.new("RGB", (512, 512), "#ded6c0")
    d = ImageDraw.Draw(tile)
    for i, line in enumerate(strings):
        x, y = 256*(i % 2), 128*(i // 2)
        d.rectangle((x+5, y+5, x+250, y+122), outline=ink, width=3)
        text(x+14, y+13, "BOREALIS   /   %02d" % (i+12*cell), 16, teal, mono)
        text(x+14, y+38, line, 26, ink)
        for col in range(17, 235, 5):
            d.line((x+col, y+77, x+col, y+109), ink, rng.randint(1, 4))
    save(12+cell)

for page in range(2):
    tile = Image.new("RGB", (512, 512), "#e7dfc9")
    d = ImageDraw.Draw(tile)
    for i in range(64):
        x, y = 64*(i % 8), 64*(i // 8)
        text(x+32, y+29, "%02d" % (page*64+i+1), 37 if page*64+i < 99 else 29, ink, mono, "mm")
        text(x+32, y+51, "PERSONNEL", 9, teal, mono, "mm")
    save(14+page)

sheet.save(OUT / "borealis_print.png")
