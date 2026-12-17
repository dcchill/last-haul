"""Original print plates and FIELD OS plan. Run with python -B from project root."""
import json
import math
from pathlib import Path
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT = Path("assets/terrain/cove/school")
OUT.mkdir(exist_ok=True)
RNG = random.Random(7981)
NAVY, PAPER, OCHRE, RED = "#202d39", "#e0d3b3", "#bf9d66", "#94382d"
GREEN = "#2b5048"
TYPE = Path("assets/ui/type")


def save(img, name):
    path = OUT / (name + ".png")
    img.save(path)
    sidecar = Path(str(path)+".import")
    if not sidecar.exists():
        sidecar.write_text('[remap]\nimporter="texture"\ntype="CompressedTexture2D"\n[params]\n'
                           'compress/mode=2\ncompress/normal_map=2\nmipmaps/generate=true\ndetect_3d/compress_to=0\n')


def words(d, center, text, px, tint, max_width=470, mono=False):
    font = TYPE / ("ibmplexmono/IBMPlexMono-Medium.ttf" if mono else "chakrapetch/ChakraPetch-Bold.ttf")
    while px > 5:
        f = ImageFont.truetype(str(font), px)
        if f.getlength(text) <= max_width:
            break
        px -= 1
    d.text(center, text, anchor="mm", font=f, fill=tint)


def flag(d, x, y, w, h):
    for i in range(13):
        d.rectangle((x, y+int(i*h/13), x+w, y+int((i+1)*h/13)), RED if i % 2 == 0 else PAPER)
    width, height = int(w*.4), int(h*7/13)
    d.rectangle((x, y, x+width, y+height), NAVY)
    for j in range(9):
        for i in range(6-j % 2):
            u, v = x+width*(i+.5+(j % 2)*.5)/6, y+height*(j+1)/10
            d.polygon([(u+math.sin(a*math.pi/5)*width*r/6, v-math.cos(a*math.pi/5)*height*r/7)
                       for a, r in enumerate([.43, .2]*5)], PAPER)


def plate(cell):
    tile = Image.new("RGBA", (512, 512))
    d = ImageDraw.Draw(tile)
    if cell == 0:
        flag(d, 0, 0, 511, 511)
    elif cell == 1:
        for factor, tint in [(1, NAVY), (.965, OCHRE), (.925, NAVY)]:
            points = [(64, 6), (448, 6), (504, 55), (493, 275), (474, 325),
                      (442, 366), (399, 404), (256, 506), (113, 404), (70, 366),
                      (38, 325), (19, 275), (8, 55)]
            d.polygon([(256+(x-256)*factor, 256+(y-256)*factor) for x, y in points], tint)
        flag(d, 97, 48, 318, 145)
        words(d, (256, 264), "JCC", 170, PAPER)
        for s in (-1, 1):
            for j in range(7):
                x, y = 256+s*(17+j*20), 421-j*8-j*j*.86
                d.line((x, y, x+s*23, y-14), OCHRE, 3)
                d.polygon([(x, y), (x-s*6, y-15), (x-s*3, y-29), (x+s*7, y-12)], OCHRE)
    elif cell == 2:
        d.rectangle((0, 0, 511, 511), PAPER)
        d.rectangle((23, 109, 167, 403), GREEN)
        d.rectangle((41, 225, 149, 289), PAPER)
        d.rectangle((79, 153, 111, 362), PAPER)
        for i, line in enumerate(["CIVILIAN", "ASSISTANCE"]):
            words(d, (336, 169+166*i), line, 79, NAVY, 293)
    elif cell == 3:
        d.rectangle((0, 0, 511, 511), "#2b4646")
        words(d, (256, 74), "FIELD  OS     /     EAST", 39, PAPER)
        for i, line in enumerate(["COMMS        02", "DESK         01", "POWER      MAIN",
                                  "DAILY      FILE", "LINK      LOCAL"]):
            words(d, (250, 165+i*59), line, 38, "#9bc5a2", 425, True)
    elif cell in (4, 5):
        d.rectangle((0, 0, 511, 511), PAPER)
        d.rectangle((20, 18, 490, 76), NAVY if cell == 4 else RED)
        words(d, (255, 45), ["EAST  /  DUTY LOG", "AUTUMN   2032"][cell-4], 38, PAPER)
        for j in range(10):
            d.line((20, 104+38*j, 490, 104+38*j), "#8b846d", 2)
        for x in [21, 148, 320, 489]:
            d.line((x, 104, x, 446), "#8b846d", 2)
        for i, line in enumerate((["06   KEENE   DESK", "08   HALE    STORES", "10   FOX     CLINIC",
                                   "12   CHEN    DOOR", "16   PARK    RADIO"] if cell == 4 else
                                  ["SEP    16    MUSIC", "OCT    05    BOOKS", "NOV    12    FAIR"])):
            words(d, (249, 122+i*38), line, 29, NAVY, 420, True)
    elif cell == 6:
        d.rectangle((0, 0, 511, 511), "#2a423c")
        words(d, (256, 71), "Today in Room 105", 38, PAPER)
        d.line((35, 118, 455, 119), PAPER, 3)
        for i, line in enumerate(["1.  Return library books", "2.  Water the fern", "3.  Fold the map"]):
            words(d, (252, 168+i*55), line, 29, "#bfbfa3", 437, True)
        d.line([(21, 449), (135, 370), (205, 409), (318, 343), (484, 451)], "#b5b398", 3)
    elif cell == 7:
        d.rectangle((0, 0, 511, 511), "#674334")
        for m in (13, 21, 47, 59, 75, 81):
            d.rectangle((m, m, 511-m, 511-m), outline=OCHRE if m % 3 else NAVY, width=5)
        for i in range(5):
            for j in range(5):
                x, y = 116+i*70, 116+j*70
                for r, c in [(36, NAVY), (27, OCHRE), (22, "#764733"), (9, PAPER)]:
                    d.polygon([(x-r, y), (x, y-r), (x+r, y), (x, y+r)], c)
    elif cell in (8, 9):
        # Water tracks beneath flashing and damp splash at the toe of a wall.
        y, x = np.mgrid[:512, :512]
        span = np.interp(np.arange(512), np.arange(0, 512, 16), [RNG.uniform(14, 85) for i in range(32)])
        alpha = np.exp(-y/span)*178+np.exp(-y/(.4*span))*66
        if cell == 8:
            for i in range(35):
                alpha += RNG.uniform(32, 100)*np.exp(-abs(x-RNG.randrange(512))/RNG.uniform(1, 9)-y/RNG.uniform(40, 204))
        alpha *= np.minimum(1, (511-y)/120)
        tile = Image.new("RGBA", (512, 512), "#362a1c" if cell == 8 else "#393921")
        tile.putalpha(Image.fromarray(np.clip(alpha if cell == 8 else alpha[::-1], 0, 230).astype('uint8')))
    elif cell == 10:
        for i in range(121):
            x, y = RNG.gauss(256, 94), RNG.gauss(260, 87)
            s = RNG.uniform(3, 16)
            d.polygon([(x-s, y), (x, y-s*.6), (x+s, y+4), (x, y+9)],
                      RNG.choice(["#6b502b", "#483320", "#97743e", "#85612e"]))
            d.line((x-s, y, x+s, y+4), "#55462a", 1)
    elif cell == 11:
        d.rectangle((0, 0, 511, 511), "#d0bd92")
        for i in range(39):
            d.line([(x, int(i*16+32*math.sin(x/56+i*.09)+27*math.sin(x/94+i*.13)))
                    for x in range(0, 519, 6)], "#90865d", 2)
        d.line([(0, 436), (36, 398), (145, 374), (180, 279), (234, 234), (314, 172), (512, 137)], "#536d71", 9)
        d.line([(0, 236), (150, 204), (270, 245), (330, 338), (435, 312), (511, 256)], "#a36345", 6)
        d.ellipse((325, 279, 423, 361), outline=RED, width=6)
        words(d, (121, 52), "COVE   /   EAST", 28, NAVY)
    elif cell == 12:
        d.rectangle((0, 0, 511, 511), "#375249")
        for j, line in enumerate(["WOODLANDS", "ELEMENTARY", "WELCOME", "101   LIBRARY", "102   CAFETERIA",
                                  "103   NURSE", "104   GYM", "108   PRINCIPAL"]):
            words(d, (256, 42+56*j), line, 43 if j<2 else 32, OCHRE if j==2 else PAPER)
    elif cell == 13:
        for i in range(10):
            y = RNG.randrange(10, 502)
            x = RNG.randrange(5, 500)
            pts = [(x, y)]
            for _ in range(29):
                x += RNG.randrange(-5, 18)
                y += RNG.randrange(-8, 13)
                pts.append((x, y))
            d.line(pts, "#1f1a14", RNG.randrange(1, 4))
    elif cell == 14:
        d.rectangle((0, 0, 511, 511), "#b49a62")
        words(d, (256, 124), "JCC   /   EAST", 68, NAVY)
        words(d, (256, 240), "FIELD STOCK", 61, NAVY)
        for x in range(55, 459, 7):
            d.rectangle((x, 304, x+RNG.randint(1, 6), 413), NAVY)
        words(d, (255, 457), "E 3   /   0 1 9", 28, NAVY, mono=True)
    else:
        for i in range(6):
            x, y = RNG.randint(10, 501), RNG.randint(0, 60)
            for j in range(29):
                x += RNG.randint(-14, 12)
                y += RNG.randint(6, 21)
                d.ellipse((x-11, y-11, x+9, y+11), RNG.choice(["#35432a", "#566039", "#474b2e"]))
    return tile


def atlas():
    page = Image.new("RGBA", (2048, 2048))
    for i in range(16):
        page.paste(plate(i), (i % 4*512, i//4*512))
    a = np.array(page)
    seed = np.random.default_rng(215)
    grain = seed.normal(0, 6, (2048, 2048))
    y, x = np.mgrid[:2048, :2048] % 512
    rim = np.minimum.reduce([x, y, 511-x, 511-y])
    grain -= 32*np.exp(-rim/18)
    a[:, :, :3] = np.clip(a[:, :, :3]+grain[:, :, None], 0, 255)
    save(Image.fromarray(a), "print")


def plan():
    # Read the actual room/door coordinates. Bounds match the FIELD OS chart transform.
    lines = Path("scripts/world/terrain/school/layout.gd").read_text().splitlines()
    rooms = [json.loads(line.strip().rstrip(",")) for line in lines if line.startswith("\t[")]
    plan = Image.new("RGB", (1856, 960), "#202e2c")
    d = ImageDraw.Draw(plan)

    def point(x, z):
        return (round((30+x)*32), round((18+z)*32))

    d.rectangle((point(-28, -1.35), point(26, 1.35)), PAPER)
    for a, b, edge, doors, label, access in rooms:
        z = math.copysign(1.35, edge)
        fill = dict(public="#d9cfad", staff="#90a194", service="#b49a6e")[access]
        d.rectangle((point(a, min(z, edge)), point(b, max(z, edge))), fill, "#172424", 6)
        for x in doors:
            half = 2.32 if edge == 10 else (1.02 if edge == -16.5 else .8)
            d.rectangle((point(x-half, z-.22), point(x+half, z+.22)), PAPER)
        x = (a+b)*.5
        mid = (z+edge)*.5
        words(d, point(x, mid), label.split("   ", 1)[-1], 30, NAVY, (b-a)*29)
        if edge != 10:
            words(d, point(x, mid-1), label[:3], 22, NAVY)
    d.rectangle((point(-1.1, 9.8), point(1.1, 10.1)), PAPER)
    words(d, point(-15, -15.4), "WOODLANDS   /   ELEMENTARY", 50, PAPER, 958)
    words(d, point(-15, -13.9), "EASTERN COMMAND     •     GROUND FLOOR     /     N ↑", 24, OCHRE, 925)
    words(d, point(0, 11), "MAIN ENTRY", 24, PAPER)
    save(plan, "plan")


if __name__ == "__main__":
    atlas()
    plan()
