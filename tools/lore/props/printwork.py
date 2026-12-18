"""Print the physical record faces directly from the evidence registry.

A shared UV layout leaves eight pixels around each piece for mip bleed.
The lower strip contains the site sign, a receiver scale and a small stock
ticket. Handled paper gets a browning edge, printer streaks and fold marks.
"""
from io import BytesIO
from textwrap import wrap
from PIL import Image, ImageDraw
import numpy as np
from press import face

INK = '#222d2f'
PAPER = '#ede2c7'
RUST = '#963824'
INDIGO = '#244258'
TEAL = '#1f5959'
PALETTE = dict(JCC=INDIGO, Federal='#4a543c', Redline='#882f23', Local='#483e36',
               Eidolon=TEAL, Lifeline='#85441d', International=INDIGO)
PANELS = [(8, 8, 504, 664), (520, 8, 1016, 664), (8, 680, 1016, 894),
          (8, 910, 504, 1016), (520, 910, 1016, 1016)]


def uv(slot):
    return tuple(c/1024 for c in PANELS[slot])


def line(d, x, y, width, px, text, color=INK, mono=False):
    # y is the top of the visible type, regardless of the font's ascenders.
    while face(px, mono).getlength(text) > width:
        px -= 1
    d.text((x, y), text, fill=color, font=face(px, mono), anchor='lt')


def emblem(d, owner, color, site):
    if owner == 'JCC' and site.startswith(('school_', 'bl_')):
        # Reduced single-ink Federal Shield on office stationery and issue cards.
        d.line([(15, 10), (64, 10), (64, 39), (59, 49), (40, 64),
                (20, 49), (15, 39), (15, 10)], color, 3)
        for y in range(16, 31, 4):
            d.line((22, y, 57, y), color, 2)
        d.rectangle((22, 15, 37, 24), color)
        for y in (17, 21):
            for x in range(24, 37, 4):
                d.point((x, y), INDIGO)
        line(d, 23, 34, 34, 19, 'JCC', color)
    elif owner == 'Eidolon':
        # Intersecting contour lines of a leaf.
        for i in range(3):
            d.arc((0+i*5, 13, 57+i*5, 75), 267, 354, color, 5)
            d.arc((14+i*5, -4, 70+i*5, 58), 90, 181, color, 5)
    elif owner in ('JCC', 'Federal'):
        # Three overlapping roofs.
        for i in range(3):
            x = 14+i*12
            d.line((x, 53, x, 33, x+14, 21, x+28, 33, x+28, 53), color, 4)
    elif owner == 'Lifeline':
        for i in range(3):
            d.line((15, 23+i*13, 53-i*9, 23+i*13, 67-i*9, 12+i*13), color, 6)
    elif owner == 'Redline':
        d.polygon([(15, 36), (32, 15), (68, 15), (48, 36), (33, 36), (48, 57),
                   (35, 57), (21, 28)], color)
    else:
        # Two blue pen strokes across the corner of a torn sheet.
        d.line((15, 34, 33, 24, 63, 25, 31, 36, 58, 39, 34, 51), color, 4)


def paper(row, rng):
    owner = row['owner']
    hue = PALETTE[owner]
    local = owner == 'Local'
    img = Image.new('RGB', (496, 656), '#e3d1a3' if local else PAPER)
    d = ImageDraw.Draw(img)
    if local:
        for y in range(226, 637, 27):
            d.line((12, y, 486, y), '#98a092', 1)
        d.line((28, 0, 28, 656), '#b27b66', 1)
    else:
        d.rectangle((0, 0, 496, 72), hue)
    emblem(d, owner, hue if local else PAPER, row['site'])
    mast = row['source'] if local else owner.upper()
    line(d, 84, 23, 237, 32, mast, hue if local else PAPER)
    line(d, 332, 29, 143, 21, row['date'], hue if local else PAPER, True)
    line(d, 36, 100, 432, 58, row['label'].upper(), hue)
    if not local:
        d.line((32, 170, 465, 170), hue, 3)
    px = 21
    while True:
        lines = wrap(row['body'], int(422 / face(px, True).getlength('M')))
        if len(lines) * (px+6) < 394:
            break
        px -= 1
    for i, sentence in enumerate(lines):
        line(d, 38 + (int(rng.integers(0, 8)) if local else 0), 198 + (px+6)*i,
             434, px, sentence, INDIGO if local else INK, True)
    if local:
        d.line((305, 619, 395, 612, 455, 615), INDIGO, 3)
    else:
        d.line((32, 590, 465, 590), hue, 2)
        line(d, 33, 604, 433, 20, row['source'], hue, True)
    # The dark mark is pulp discolouration and hand grease, never a drop shadow.
    a = np.array(img, dtype=float)
    y, x = np.mgrid[:656, :496]
    margin = np.minimum.reduce([x, y, 495-x, 655-y])
    tide = np.exp(-margin/21.0) * (.64+.19*np.sin(y/23)+.16*np.cos(x/14))
    fold = abs(y - 340 + x*.037) < 1.7
    a -= tide[:, :, None] * [19, 25, 38] + fold[:, :, None]*12
    # Leave high-frequency grain to the project's shared surface shader.
    a += np.interp(np.arange(656), np.arange(0, 656, 4), rng.normal(0, 1.5, 164))[:, None, None]
    return Image.fromarray(a.clip(0, 255).astype('uint8'))


def atlas(rows, sign, ticket, out):
    owner, title, detail = sign
    rng = np.random.default_rng(sum(map(ord, rows[0]['site'])))
    page = Image.new('RGB', (1024, 1024), '#aa997e')
    for i, row in enumerate(rows):
        page.paste(paper(row, rng), PANELS[i])
    hue = PALETTE[owner]
    local = owner == 'Local'
    bg = '#dfc490' if local else PAPER
    banner = Image.new('RGB', (1008, 214), bg)
    d = ImageDraw.Draw(banner)
    if not local:
        d.rectangle((0, 0, 204, 214), hue)
        emblem(d, owner, PAPER, rows[0]['site'])
        line(d, 16, 98, 171, 77, owner.upper(), PAPER)
    else:
        for r in range(4):
            y = 134+r*8
            d.line((32, y, 104, 112+r*7, 198, y+1), INK, 4)
        line(d, 20, 39, 170, 67, 'KEEP', INK)
    line(d, 231, 21, 740, 98, title, hue)
    line(d, 233, 151, 733, 38, detail, INK, True)
    if owner == 'Lifeline':
        for x in range(947, 1040, 33):
            d.polygon([(x, 212), (x+21, 212), (x+64, 159), (x+43, 159)], RUST)
    for _ in range(450):
        x, y = int(rng.integers(1008)), int(rng.integers(214))
        if min(x, 1007-x, y, 213-y) < rng.integers(90):
            d.line((x, y, x+int(rng.integers(2, 15)), y+1), '#b8a786', 2)
    page.paste(banner, PANELS[2])
    d = ImageDraw.Draw(page)
    d.rectangle(PANELS[3], '#252b28')
    line(d, 26, 925, 439, 38, 'PLAYBACK   /   MEMORY', '#d8b278', True)
    for x in range(40):
        d.line((27+11*x, 997, 27+11*x, 975 if x % 5 == 0 else 986), '#d8b278', 3)
    d.line((190, 975, 190, 1005), '#cb563f', 5)
    d.rectangle(PANELS[4], bg)
    d.rectangle((520, 910, 536, 1016), hue)
    line(d, 551, 928, 446, 66, ticket, hue)
    if ticket == 'EGRETS':
        # Wading-bird silhouette printed on the edge of each count card.
        d.ellipse((852, 961, 931, 984), TEAL)
        d.line((861, 972, 850, 958, 864, 936, 860, 928, 843, 926), TEAL, 7)
        d.ellipse((833, 919, 853, 931), TEAL)
        d.polygon([(837, 923), (804, 930), (838, 928)], RUST)
        for x in (881, 896):
            d.line((x, 978, x-6, 991, x+3, 1011), TEAL, 3)
        d.polygon([(908, 963), (961, 959), (920, 979)], TEAL)
    buffer = BytesIO()
    page.save(buffer, format='PNG')
    if not out.exists() or out.read_bytes() != buffer.getvalue():
        out.write_bytes(buffer.getvalue())
    # Same native, VRAM-compressed texture contract as the loot print studio.
    settings = out.with_suffix('.png.import')
    if not settings.exists():
        settings.write_text('[remap]\nimporter="texture"\ntype="CompressedTexture2D"\n[params]\n'
                            'compress/mode=2\ncompress/normal_map=2\nmipmaps/generate=true\n'
                            'detect_3d/compress_to=0\n')
