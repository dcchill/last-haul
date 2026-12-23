"""Typeset the River Bend plate sheet. Each occupied slot has its own serial."""
from pathlib import Path
from random import Random

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT/'assets/terrain/bend/registrations.png'
TYPE = '/usr/share/fonts/noto/NotoSans-Black.ttf'
SLOTS = 96


def sheet():
    rng = Random(803)
    image = Image.new('RGB', (2048, 1536), '#e1d4b4')
    draw = ImageDraw.Draw(image)
    faces = {s: ImageFont.truetype(TYPE, s) for s in (14, 16, 45)}
    letters = 'ACDEFGHJKMNPQRSTUVXYZ'
    for i in range(SLOTS):
        x, y = i % 8 * 256, i // 8 * 128
        ink = '#243a44'
        draw.rounded_rectangle((x+4, y+4, x+251, y+123), 10, outline=ink, width=3)
        # The two rear steps of the mesa fall away to the right.
        roof = [(6,84),(29,79),(43,62),(64,61),(70,48),(92,45),(110,68),
                (139,73),(150,65),(172,64),(188,77),(217,80),(249,87)]
        draw.polygon([(x+a,y+b) for a,b in roof+[(249,95),(6,95)]], '#d6a67f')
        draw.text((x+128,y+18),'RIVER BEND',font=faces[16],anchor='mm',fill='#91442b')
        serial = ''.join(rng.choices(letters,k=3))+f' {rng.randrange(9)+1}{100+i}'
        draw.text((x+128,y+62),serial,font=faces[45],anchor='mm',fill=ink)
        draw.text((x+128,y+105),'CANYON COUNTRY',font=faces[14],anchor='mm',fill=ink)
        for side in (39,217):
            draw.ellipse((x+side-4,y+14,x+side+4,y+21),'#574335')
        draw.rectangle((x+217,y+99,x+240,y+115),'#943421' if i%3 else '#486761')
    rgb = np.asarray(image).astype(float)
    dust = np.random.default_rng(905).normal(0,6,(*rgb.shape[:2],1))
    Image.fromarray(np.clip(rgb+dust,0,255).astype('uint8')).save(OUT)


if __name__ == '__main__':
    sheet()
