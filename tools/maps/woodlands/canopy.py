"""Legacy canopy resources for Blackwater and alpine dependencies, plus the
frost mask and paperwork. This does not build the live Woodlands plant stream.
Use store_verge.py and woodlot.py for that map. Run from root with a cache directory."""
import hashlib
import math
import random
import sys
from pathlib import Path

import numpy as np
import requests
from PIL import Image, ImageDraw, ImageEnhance, ImageFont

cache = Path(sys.argv[1])
cache.mkdir(exist_ok=True, parents=True)
out = Path('assets/terrain/cove')
out.mkdir(exist_ok=True)
random.seed(1831)
rng = np.random.default_rng(1831)
rand = random.uniform


def scan(name, channel):
    path = cache / f'{name}_{channel}.jpg'
    if not path.exists():
        info = requests.get('https://api.polyhaven.com/files/' + name,
                            headers={'User-Agent': 'LastHaul/1.0 local production'}, timeout=30).json()
        f = info[channel]['1k']['jpg']
        data = requests.get(f['url'], timeout=60).content
        assert hashlib.md5(data).hexdigest() == f['md5']
        path.write_bytes(data)
    return Image.open(path).convert('RGB')


for asset, key in [('forest_leaves_03', 'duff'), ('leafy_grass', 'sward'),
                   ('forest_ground_04', 'earth'), ('pine_bark', 'pine')]:
    for channel, suffix in [('Diffuse', ''), ('nor_gl', '_n')]:
        scan(asset, channel).save(out / (key + suffix + '.jpg'), quality=94, subsampling=0)
    if key != 'pine':
        scan(asset, 'arm').resize((512, 512)).save(out / (key + '_orm.jpg'), quality=90)


def cut(name, bounds, diff='Diffuse', alpha='Alpha'):
    img = scan(name, diff).convert('RGBA')
    img.putalpha(scan(name, alpha).convert('L').point(lambda x: 255 if x > 110 else 0))
    return img.crop(bounds)


def sprig(card, part, base, length, angle, gain):
    # Stem starts at the bottom centre of the scan. Rotate around that pivot.
    w = round(length * part.width / part.height)
    sub = ImageEnhance.Brightness(part.resize((max(1, w), round(length)))).enhance(gain)
    sub = sub.rotate(angle, expand=True, resample=Image.Resampling.BILINEAR)
    a = math.radians(angle)
    card.alpha_composite(sub, (round(base[0] - math.sin(a)*length/2 - sub.width/2),
                                round(base[1] - math.cos(a)*length/2 - sub.height/2)))


twig = cut('fir_tree_01', (302, 433, 650, 792), 'twig_diff', 'twig_alpha')
bough = Image.new('RGBA', (768, 1024))
draw = ImageDraw.Draw(bough)
draw.line((384, 1008, 391, 560, 375, 146), (82, 62, 44), 9)
for i in range(29):
    t = i / 29
    ang = rand(30, 76) * (-1 if i % 2 else 1)
    sprig(bough, twig, (384+rand(-9, 9), 929-718*t), (1-.51*t)*rand(226, 355), ang, rand(.72,1.35))
sprig(bough, twig, (380, 296), 290, -4, 1.28)
bough.save(out/'bough.png')
fern = cut('fern_02', (265, 14, 490, 900))
fern.save(out/'fern.png')
for kind in range(2):
    tree = Image.new('RGBA', (384, 1024))
    d = ImageDraw.Draw(tree)
    d.polygon([(176, 1020), (207, 1020), (194, 54)], (68, 51, 41))
    for i in range(94):
        t = i / 94
        h = (820 if kind == 0 else 590)*(1-t)+82
        span = (1-t*.84)**.62 * rand(78, 177)
        sprig(tree, bough, (192, h), span, (-1)**i * rand(60, 120), rand(.68, 1.25))
    sprig(tree, bough, (192, 115), 108, 0, 1.1)
    tree.save(out / f'crown{kind}.png')

# A mix of arching blades, narrow seed heads and dead thatch.
grass = Image.new('RGBA', (768, 512))
draw = ImageDraw.Draw(grass)
for i in range(350):
    x = rand(153, 615)
    h = rand(55, 345) * (1.18 - abs(x-384)/700)
    bend = rand(-120, 120)+(x-384)*.22
    tone = rand(.56, 1.3)
    rgb = random.choice([(156,147,81),(129,132,60),(176,144,82),(107,114,57)])
    for j in range(9):
        t = j / 9
        def at(u):
            return x+bend*u*u, 506-h*u
        col = tuple(int(c*tone*(.32+t*.87)) for c in rgb)
        draw.line([at(t),at(t+1/9)],col,max(1,round(6*(1-t))))
    if i % 14 == 0:
        draw.line([at(1),at(1.12)],(184,156,100),4)
grass.save(out/'sedge.png')

# Painted field-office enamel, chipped at the edges.
board = Image.new('RGB', (1024, 320), '#ded6b8')
d = ImageDraw.Draw(board)
d.rectangle((9,9,1014,310), outline='#272d27',width=7)
d.rectangle((21,21,1003,104),fill='#8c361f')
font = 'C:/Windows/Fonts/arialbd.ttf'
for y, text, size, ink in [(60,'H E L I X    /    DISTRICT   07',55,'#eee5cd'),
                            (174,'QUARANTINE',112,'#262925'), (263,'ROAD CLOSED    •    KEEP CLEAR',43,'#34362f')]:
    d.text((512,y),text,font=ImageFont.truetype(font,size),fill=ink,anchor='mm')
for x in (34,990):
    for y in (36,284):
        d.ellipse((x-8,y-8,x+8,y+8),fill='#2d2824')
wear = np.array(scan('pine_bark','Diffuse').resize(board.size).convert('L')).astype(float)
a = np.array(board)*np.clip(.69+wear[:,:,None]/365,.65,1.16)
a[wear < 48] = [94,58,37]
Image.fromarray(a.astype('uint8')).save(out/'order.jpg', quality=96)

# Field dispatch sheet and a tileable network of frost cracks imbedded in the road.
page = Image.new('RGB',(512,704),'#dfd5ba')
pen = ImageDraw.Draw(page)
pen.rectangle((18,18,493,685),outline='#584e40',width=5)
pen.rectangle((29,30,483,120),fill='#8e3723')
pen.text((47,43),'HELIX     /     07',font=ImageFont.truetype(font,57),fill='#efe5ca')
pen.text((44,139),'SAMPLE TRANSFER    18:45',font=ImageFont.truetype(font,31),fill='#34312b')
for i in range(15):
    y = 198 + i*27
    pen.line((40,y,472,y),fill='#645339',width=2)
    for x in [58,246,344]:
        pen.line((x,y+12,x+rand(39,112),y+12),fill='#8e856d',width=6)
pen.text((42,617),'HOLD   /   SEALED',font=ImageFont.truetype(font,43),fill='#8e3723')
page.save(out/'dispatch.jpg',quality=91)
cracks = Image.new('L',(1024,1024))
pen = ImageDraw.Draw(cracks)
def split(x,y,a,n,w):
    for i in range(n):
        a += rand(-.56,.56)
        u,v = (x + math.cos(a)*6, y + math.sin(a)*6)
        for dx in (-1024,0,1024):
            for dy in (-1024,0,1024):
                pen.line((x+dx,y+dy,u+dx,v+dy),fill=int(rand(165,255)),width=w)
        x,y = u,v
        if w>1 and rand(0,1)<.083:
            split(x,y,a+rand(-1.4,1.4),int(rand(5,55)),w-1)
for i in range(14):
    split(rand(0,1024),rand(0,1024),rand(0,6.28),int(rand(30,153)),random.choice([2,3]))
cracks.save(out/'frost.png')
