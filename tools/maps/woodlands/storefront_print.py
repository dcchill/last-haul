"""Enamel cartouche and founding stone for the Main Street store."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

out = Path(__file__).resolve().parents[3]/'assets/terrain/cove/market'
rng = np.random.default_rng(265)
for name, width, height, tone in [('sign',1536,448,'#773422'),('date',768,144,'#af9e83'),('address',1088,100,'#21433a')]:
    art = Image.new('RGB',(width,height),tone)
    d = ImageDraw.Draw(art)
    def label(x,y,s,size,color,style):
        face=ImageFont.truetype('LiberationSerif-'+style+'.ttf',size)
        d.text((x,y),s,fill=color,font=face,anchor='mm')
    if name=='sign':
        bone='#ebdda8'
        for i in (15,31):
            d.rounded_rectangle((i,i,1535-i,447-i),43,outline='#d9ac68',width=7 if i==15 else 3)
        for i in [-1,1]:
            x=768+i*573
            d.line((x-99,100,x+99,100),fill=bone,width=4)
            d.line((x-99,349,x+99,349),fill=bone,width=4)
            for j in range(3):
                d.arc((x-90+28*j,136,x+90-28*j,336),195,345,fill=bone,width=7)
                d.line((x-83+j*29,246+j*21,x+83-j*29,246+j*21),fill=bone,width=6)
        label(768,94,'E S T .    1 9 1 2',63,bone,'Regular')
        label(771,218,'Mill Creek',182,'#371917','BoldItalic')
        label(768,212,'Mill Creek',182,bone,'BoldItalic')
        label(768,351,'G R O C E R Y    &    F E E D',63,bone,'Bold')
    elif name=='address':
        label(544,46,'218   •   M A I N   S T R E E T',68,'#e5d6ae','Bold')
    else:
        label(384,72,'1 9 1 2',114,'#5d5142','Bold')
    pigment=np.array(art,dtype=float)
    y,x=np.mgrid[:height,:width]
    chips=rng.random(x.shape)<(.004+.06*np.exp(-np.minimum(y,height-y)/10))
    pigment[chips]=[119,98,81]
    pigment+=rng.normal(0,7,(height,width,1))
    Image.fromarray(np.uint8(np.clip(pigment,0,255))).save(out/(name+'.png'))
