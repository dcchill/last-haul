"""Fictional Gulf Coast registration print for the regional fleet UVs."""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont

def build():
    sheet=Image.new('RGB',(2048,512),'#d9d7bb')
    pen=ImageDraw.Draw(sheet)
    def face(size):
        return ImageFont.truetype('/usr/share/fonts/noto/NotoSans-Black.ttf',size)
    for i,serial in enumerate(('HGA 578','MVD 300','CWY 427','LSA 310','NDG 336','SPK 262','GPV 514')):
        x=i*256
        pen.rounded_rectangle((x+4,4,x+251,123),radius=12,outline='#224842',width=3)
        pen.text((x+128,17),'GULF COAST',font=face(16),anchor='mm',fill='#396246')
        pen.ellipse((x+104,34,x+152,88),fill='#c99b59')
        pen.polygon([(x+5,76),(x+111,84),(x+165,74),(x+249,80),(x+249,95),(x+5,95)],fill='#97b8ac')
        pen.text((x+128,62),serial,font=face(46),anchor='mm',fill='#123f37')
        pen.text((x+128,106),'BLACKWATER',font=face(14),anchor='mm',fill='#286559')
        for bolt in [41,215]:
            pen.ellipse((x+bolt-4,14,x+bolt+4,22),fill='#594335')
        pen.rectangle((x+214,98,x+241,114),fill='#d39641')
    sheet.save(Path(__file__).resolve().parents[3]/'assets/terrain/blackwater/registration.png')

if __name__=='__main__':
    build()
