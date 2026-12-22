"""Original garage lettering and fleet plates. System Python, Pillow and Noto."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import numpy as np

out = Path(__file__).resolve().parents[3]/'assets/terrain/cove/motor_print.png'
img = Image.new('RGB',(2048,2048),'#273947')
d = ImageDraw.Draw(img)
bone,red,blue,gold,black = '#e8dfbf','#942f21','#243c4c','#eab455','#23292a'
fonts = '/usr/share/fonts/noto/Noto'


def line(cx,y,text,w,h,fg,style='Sans-Black'):
    font = ImageFont.truetype(fonts+style+'.ttf',148)
    x0,y0,x1,y1 = font.getbbox(text)
    mask = Image.new('L',(x1-x0,y1-y0))
    ImageDraw.Draw(mask).text((-x0,-y0),text,font=font,fill=255)
    img.paste(fg,(int(cx-w/2),y,int(cx+w/2),y+h),mask.resize((w,h),Image.Resampling.LANCZOS))


d.rectangle((0,0,2047,511),red)
for n,col in [(16,bone),(30,gold)]:
    d.rectangle((n,n,2047-n,511-n),outline=col,width=4)
for i in (0,1):
    line(1028-i*7,92-i*10,'MOTOR   SERVICE',1830,215,black if not i else bone)
line(1024,360,'BRAKES     •     TIRES     •     REPAIR',1210,68,bone,'Sans-Bold')
for k in (-1,1):
    for j in range(3):
        c = 1024+k*760
        d.rectangle((c-126+j*12,372+j*19,c+126-j*12,380+j*19),gold)
for i,tag in enumerate(('ZKB  1528','FQA  7823','KCT  3306','JEN  8451','HFT  3067')):
    x,y = (i%4)*512,512+(i//4)*384
    d.rectangle((x,y,x+511,y+383),bone)
    d.rounded_rectangle((x+15,y+20,x+497,y+366),24,outline=blue,width=8)
    line(x+256,y+45,'VIRGINIA',226,44,blue,'Serif-Bold')
    line(x+256,y+108,tag,420,167,blue)
    line(x+256,y+301,'FARM USE' if i==2 else 'COMMONWEALTH',237,32,blue)
    for k in (-1,1):
        d.ellipse((x+245+k*126,y+30,x+258+k*126,y+51),black)
    d.rectangle((x+436,y+292,x+478,y+340),red)

for i,(top,mid,low,back,fg) in enumerate([
    ('CAUTION','9,000 LB','MAXIMUM CAPACITY',gold,black),
    ('VALLEY','L I F T','SYSTEM  •  9',blue,bone),
    ('BAY','1','ENGINE SERVICE',blue,bone),
    ('BAY','2','BRAKE SERVICE',blue,bone),
    ('MOUNTAIN','10W-30','MOTOR OIL',red,bone),
    ('POWER','ATF','AUTOMATIC',blue,bone),
    ('VALLEY','PARTS','OIL FILTER',bone,red),
    ('RADIAL','TIRES','SALES  •  SERVICE',gold,black),
    ('BRAKES','SERVICE','INSPECTION',bone,blue),
    ('WARNING','HIGH VOLTAGE','DISCONNECT',red,bone),
    ('NO','SMOKING','ON PREMISES',bone,red),
],5):
    x,y = (i%4)*512,512+(i//4)*384
    d.rectangle((x,y,x+511,y+383),back)
    d.rectangle((x+12,y+15,x+500,y+369),outline=fg,width=5)
    line(x+256,y+48,top,324,46,fg)
    line(x+256,y+118,mid,min(420,len(mid)*110),141,fg,'Sans-BlackItalic')
    line(x+256,y+296,low,335,41,fg)

# Pigment wear is concentrated along the rolled sign edges.
rng = np.random.default_rng(845)
pixels = np.asarray(img).astype('float32')
Y,X = np.indices((2048,2048))
dust = rng.normal(0,2.6,Y.shape)
for scale,strength in [(128,3),(359,2.4),(18,4)]:
    layer = Image.fromarray(rng.normal(0,strength,(scale,scale)).astype('float32'))
    dust += np.asarray(layer.resize(Y.shape,Image.Resampling.BICUBIC))
wear = np.minimum.reduce((X,Y,2047-X,abs(511-Y)))
chips = (dust>7+wear*.29)&(Y<512)
pixels[chips] = (113,72,46)
pixels += dust[:,:,None]
Image.fromarray(pixels.clip(0,255).astype('uint8')).save(out)
