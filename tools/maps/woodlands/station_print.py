"""Station 07 print, markings and surface wear. Run with Python, Pillow and NumPy."""
from pathlib import Path
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

out = Path(__file__).resolve().parents[3] / "assets/terrain/cove"
r = random.Random(7)
rng = np.random.default_rng(7)
atlas = Image.new("RGBA", (2048, 2048))
ink, red, teal = "#293230", "#973927", "#2d6262"


def cell(i, color):
    global d, tile
    tile = Image.new("RGBA", (512, 512), color)
    d = ImageDraw.Draw(tile)


def save(i):
    atlas.paste(tile, (512*(i % 4), 512*(i//4)))


def text(x, y, label, size, color=ink, font="arialbd"):
    d.text((x, y), label, fill=color, font=ImageFont.truetype(font+".ttf", size))


for i, title in enumerate(["TRANSFER   /   CHAIN OF CUSTODY", "SHIFT RECORD", "VEHICLE INSPECTION", "FIELD NOTES"]):
    cell(i, ["#ece5cf", "#c4dbd7", "#e5dbb8", "#ebdfad"][i])
    c = [red, teal, ink, teal][i]
    d.rectangle((16, 16, 496, 76), c)
    text(24, 18, "HELIX    /   07", 42, "white")
    text(361, 28, "WDL-0"+str(7+i), 26, "white", "consolab")
    text(22, 86, title, 26, c)
    for j in range(11):
        y = 130+j*30
        d.line((18, y, 493, y), c, 2)
        if i != 3:
            for x in (24, 128, 350, 433, 493):
                d.line((x, y, x, y+30), c, 1)
            text(30, y+2, f"{6+j//4:02}:{15*(j%4):02}", 20, c, "consola")
            text(137, y+3, r.choice(["SOUTH GATE", "COURIER", "COLD STORE", "INTAKE", "ROAD 31"]), 18, c, "consola")
            if j < 8:
                text(361, y, str(r.randint(110, 840)), 20, ink, "segoesc")
                d.line([(445, y+14), (454, y+23), (479, y-3)], teal, 4)
    if i == 3:
        for j, line in enumerate(["Check seal before pickup", "Call dispatch", "    - north barrier", "    - log truck plates", "", "Return keys to gate"]):
            text(35, 135+j*45, line, 31, "#34455a", "segoesc")
    else:
        text(33, 464, "STATION 07    /    WOODLANDS", 19, c)
        text(349, 447, "Pending", 30, red, "segoesc")
    save(i)

# Local survey sketch on a contour grid.
cell(4, "#d8d3b9")
y, x = np.mgrid[:512, :512]
h = np.sin(x/79+y/121)+np.cos(y/66)+0.14*np.cos(x/19+y/34)+0.08*np.sin(y/9)
pixels = np.array(tile)
pixels[h > .3, :3] = (163, 181, 137)
pixels[h % .19 < .025, :3] = (128, 123, 88)
tile = Image.fromarray(pixels)
d = ImageDraw.Draw(tile)
for j in range(0, 512, 48):
    d.line((0, j, 512, j), "#a3a38c")
    d.line((j, 0, j, 512), "#a3a38c")
d.line([(340+42*np.sin(j/50)+8*np.sin(j/17), j) for j in range(512)], "#618e9b", 9)
points = [(0, 468), (90, 364), (224, 289), (247, 205), (224, 170), (268, 0)]
d.line(points, ink, 10)
d.line(points, "#f7eacc", 6)
d.ellipse((190, 255, 258, 323), outline=red, width=6)
text(75, 278, "STA 07", 28, red)
text(267, 117, "31", 24)
d.rectangle((12, 12, 205, 68), "#ece4c9")
text(20, 22, "NORTH RIDGE", 24)
text(25, 470, "HELIX   /   FIELD SURVEY", 19)
save(4)

cell(5, "#252c2c")
text(22, 19, "HF    /    BASE  07", 45, "#dddfc6")
d.rectangle((16, 97, 496, 264), "#101716")
text(33, 100, "14.235", 117, "#eab460", "consolab")
for j in range(46):
    d.line((30+j*10, 213, 30+j*10, 235+16*(j%5 == 0)), "#eab460", 3)
text(20, 286, "GAIN     VOL      SQL      TUNE", 30, "#dddfc6")
text(25, 457, "POWER    RX    TX     /     VHF", 26, "#dddfc6")
save(5)
for i, label in enumerate(["07", "08", "09", "FIELD  OFFICE    /    07", "HELIX    +    DISPATCH", "CAUTION     240 V"], 6):
    cell(i, "#f2dfa2" if i == 11 else "#e3decb")
    c = red if i in (10, 11) else teal
    d.rectangle((11, 11, 501, 501), outline=c, width=13)
    if i < 9:
        text(69, 18, label, 330, c, "consolab")
        text(55, 382, "PERSONNEL", 62, c)
    else:
        # Stretch lettering vertically for a long, narrow metal sign.
        text(40, 33, label, 39, c)
        tile = tile.crop((0, 0, 512, 106)).resize((512, 512))
        ImageDraw.Draw(tile).rectangle((12, 452, 500, 500), c)
    save(i)

cell(12, None)
for j in range(600):
    a = r.random()*6.28
    radius = r.gauss(194, 6)
    u, v = 256+np.sin(a)*radius, 256+np.cos(a)*radius
    d.ellipse((u, v, u+9, v+9), (78, 39, 11, r.randrange(35, 148)))
save(12)
cell(13, None)
for j in range(350):
    u = r.uniform(12, 500)
    d.line((u, 8, u+r.uniform(-5, 5), 10+455*r.random()**4), (73, 47, 21, r.randrange(25, 150)), r.randrange(2, 11))
tile = tile.filter(ImageFilter.GaussianBlur(3))
d = ImageDraw.Draw(tile)
for i in range(510):
    u, v = r.randrange(8, 498), int(12+420*r.random()**4)
    d.ellipse((u, v, u+r.randrange(1, 8), v+r.randrange(2, 11)), (87, 46, 24, r.randrange(32, 150)))
save(13)
cell(14, None)
for j in range(10):
    for u in (113, 266):
        v = 48+j*42
        d.polygon([(u, v), (u+111, v+12), (u+115, v+37), (u, v+26)], (56, 40, 26, 92))
tile = tile.filter(ImageFilter.GaussianBlur(5))
save(14)
cell(15, "#f1c562")
text(36, 82, "Gate keys", 79, ink, "segoesc")
text(68, 224, "Radio", 75, ink, "segoesc")
text(71, 324, "Logbook", 77, ink, "segoesc")
save(15)
a = np.array(atlas)
a[:, :, :3] = np.clip(a[:, :, :3].astype(float)+rng.normal(0, 5, (2048, 2048, 1)), 0, 255)
a[a[:, :, 3] == 0] = 0
Image.fromarray(a).save(out/"station_print.png")

