"""Original River Bend counter and automotive printing, in the existing UV slots.

Run with Pillow and the DejaVu and Liberation typefaces installed. Only artwork
for the Badlands-specific materials is generated. No unpacking of source GLBs.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import random

DEST = Path(__file__).resolve().parents[3] / 'assets/terrain/bend'
PAPER, INK, RED, OCHRE = '#f4e5c0', '#233437', '#a23c2c', '#efac40'
ROMAN = 'LiberationSerif-BoldItalic.ttf'
SANS = 'DejaVuSans-Bold.ttf'


def text(d, x, y, label, size, ink=INK, face=SANS):
    d.text((x, y), label, ink, ImageFont.truetype(face, size), anchor='mm')


def cafe():
    page = Image.new('RGB', (1024, 1024), PAPER)
    d = ImageDraw.Draw(page)
    d.rectangle((0, 384, 255, 767), RED)
    for s in [9, 12]:
        d.rounded_rectangle((s, 384+s, 255-s, 767-s), 21, outline=PAPER)
    text(d, 128, 431, 'R I V E R   B E N D', 15, PAPER)
    text(d, 128, 483, 'Coffee & Pie', 37, PAPER, ROMAN)
    # Enamel cup, steam and a sun over the mesa on the counter folders.
    d.ellipse((69, 520, 187, 638), OCHRE)
    d.polygon([(40, 610), (88, 571), (103, 572), (142, 603), (221, 588), (221, 650), (40, 650)], INK)
    d.ellipse((145, 588, 181, 617), outline=PAPER, width=6)
    d.rounded_rectangle((91, 578, 161, 636), 16, PAPER)
    d.ellipse((92, 577, 160, 595), INK, PAPER, 3)
    d.ellipse((61, 633, 192, 640), PAPER)
    for x in (116, 131):
        d.arc((x, 547, x+9, 574), 92, 276, PAPER, 3)
    text(d, 128, 680, 'Apple or Pecan', 23, PAPER, ROMAN)
    text(d, 128, 717, 'BY THE SLICE', 14, PAPER)
    text(d, 384, 415, 'GUEST CHECK    308', 18, RED)
    for i in range(10):
        d.line((272, 443+i*26, 495, 443+i*26), '#6b9993')
    d.line((424, 443, 424, 677), '#6b9993')
    for i, (item, price) in enumerate([('2  Coffee', '2.50'), ('1  Apple', '2.25'), ('1  Pecan', '2.50')]):
        text(d, 338, 456+26*i, item, 17, INK, ROMAN)
        text(d, 460, 456+26*i, price, 17, INK, ROMAN)
    text(d, 345, 665, 'TOTAL', 14)
    text(d, 460, 665, '7.25', 17, INK, ROMAN)
    text(d, 384, 720, 'Thank you', 25, RED, ROMAN)
    for i, (a, b, color) in enumerate([('Tomato', 'KETCHUP', RED), ('Yellow', 'MUSTARD', INK),
                                        ('Cane', 'SUGAR', RED), ('Dairy', 'CREAM', INK)]):
        x = i*128+576
        d.rounded_rectangle((x-60, 390, x+60, 570), 15, outline=color, width=3)
        text(d, x, 424, 'B E N D', 12, color)
        text(d, x, 471, a, 26, color, ROMAN)
        text(d, x, 499, b, 16, color)
        d.line((x-43, 523, x+43, 523), color)
        text(d, x, 546, 'TABLE SERVICE', 11, color)
    page.save(DEST/'coffee_print.png')


def parts():
    page = Image.new('RGB', (1024, 1024), PAPER)
    d = ImageDraw.Draw(page)
    rng = random.Random(614)
    # Cartons, double-seamed tins, then flex packs. Keep the same part
    # reference on the front panel, spine, reverse and shelf ticket.
    labels = ('FUSES RELAY BOOTS SEALS PLUGS GASKET VALVES BULBS '
              'GREASE WAX PASTE PUTTY RESIN SEALER POLISH GLUE '
              'WIPES RAGS PATCH GLOVES CLIPS TIES WRAPS PADS').split()
    for i, name in enumerate(labels):
        x, y = 64+i%8*128, 64+i//8*128
        base = [INK, RED, '#295b75', '#754627'][(i+i//8)%4]
        d.rectangle((x-64, y-64, x+63, y+63), base)
        d.rectangle((x-64, y-26, x+63, y+13), PAPER)
        d.line((x-64, y-31, x+63, y-31), OCHRE, 3)
        text(d, x, y-45, 'Mesa Auto', 17, PAPER, ROMAN)
        text(d, x, y-6, name, 20, base)
        for s in range(4):
            a = x-58+s*11
            d.polygon([(a, y+42), (a+12, y+23), (a+19, y+23), (a+7, y+42)], OCHRE)
        text(d, x+27, y+34, f'MA-{i%8+21}', 13, PAPER)
        text(d, x, y+51, 'SERVICE PARTS', 9, PAPER)
    for i in range(8):
        x = 64+i*128
        text(d, x, 405, 'MESA  AUTO', 13, RED)
        text(d, x, 423, f'MA-{i+21}   /   LOT 664', 10)
        for row in range(9):
            d.line((x-52, 434+row*4, x+rng.randint(22, 50), 434+row*4), INK)
        for n in range(38):
            d.line((x-39+2*n, 477, x-39+2*n, 494), INK, rng.randint(1, 2))
        text(d, x, 501, f'070 45{i}90', 8)
        for j in range(2):
            y = 576+j*128
            d.rectangle((x-64, y-64, x+63, y-28), RED if j else INK)
            text(d, x, y-43, 'CLOSEOUT' if j else 'RIVER BEND', 15, PAPER)
            text(d, x, y+5, f'${i+3}.49', 29 if i<7 else 26)
            d.line((x-57, y+29, x+57, y+29), RED)
            text(d, x, y+42, f'EA     {i+21}  /  140', 12)
    page.save(DEST/'service_print.png')


if __name__ == '__main__':
    cafe()
    parts()
