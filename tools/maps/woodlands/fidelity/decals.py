"""Author the small shared enamel / printed transfers and sawn spruce end grain."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).resolve().parents[4]/"assets/terrain/cove"
ink,ivory,red,yellow,teal = "#24302f","#e0dac1","#a93724","#e4ac45","#345755"
plates = [
    ("02    /    ROLL FEED","COVE   TIMBER   CO."),("STOP",""),("REV",""),("RUN",""),
    ("FEED   RATE","0    2    4    6    8    10"),("CAUTION","PINCH   POINT"),("LUBE","250 h    /    No. 2"),("480 V","DISCONNECT  BEFORE  SERVICE"),
    ("RETURN","FILTER   /   02"),("SUPPLY","AIR    /   01"),("LINE   A","MOUNTAIN   RELAY"),("LINE   B","MOUNTAIN   RELAY"),
    ("SERVICE","LOG   /   03"),("FIRST   AID","+    +    +"),("STERILE","LOT     0624   /    6"),("INLET","WATER"),
    ("DIESEL","NO   SMOKING"),("EQUIPMENT","COVE    /    31"),("IN   SERVICE","INSPECTION   12"),("CLEAN","LINENS"),
    ("FARM   SUPPLY","FIELD   /   20 kg"),("COVE","PRODUCE    •    LOCAL"),("BEANS","NET   WT   12  OZ"),("ORCHARD","COVE    /    8   OZ"),
    ("12 : 45","TOTAL    /    0.00"),("RECEIPT","CASH   /   THANK   YOU"),("DO NOT STACK","↑    THIS   SIDE   UP    ↑"),("WASTE","CONTAMINATED"),
    ("VHF    02","14.235"),("CAUTION","HOT   SURFACE"),("SERVICE","BAY    01"),("OUT","GOODS   /   04")]
im = Image.new("RGB",(2048,2048))
draw = ImageDraw.Draw(im)
for i,lines in enumerate(plates):
    x,y = 512*(i%4),256*(i//4)
    bg,fg = (ivory,ink)
    if i in [0,4,6,10,11,12,17,24,28,30]: bg,fg = ink,ivory
    if i in [1,7,13,16,27]: bg,fg = red,ivory
    if i in [3,9,14,15,20,22]: bg,fg = teal,ivory
    if i in [5,26,29]: bg,fg = yellow,ink
    draw.rectangle((x,y,x+511,y+255),fill=bg)
    draw.rounded_rectangle((x+18,y+17,x+493,y+238),8,outline=fg,width=4)
    for j,t in enumerate(lines):
        if not t: continue
        f = ImageFont.truetype("arialbd.ttf",110)
        font = f.font_variant(size=int(min(146 if not lines[1] else 91-j*32,110*427/f.getlength(t))))
        draw.text((x+256,y+(128 if not lines[1] else 87+92*j)),t,font=font,anchor="mm",fill=fg)
im.save(OUT/"transfers.png")
rng = np.random.default_rng(7221)
y,x = np.indices((1024,1024))/512-1
r = np.hypot(x+.084,y-.047)
a = np.arctan2(y-.047,x+.084)
s = r*(1+.024*np.cos(3*a)+.011*np.cos(7*a+r*3))+.004*np.sin(42*x)*np.cos(27*y)
phase = s*32+np.sin(s*32)*.45+np.sin(s*18)*.47
grain = np.cos(phase*2*np.pi)
v = 1-.28*np.exp(3.4*(grain-1))+.032*np.cos(51*s)-.16*np.clip((.62-s)*6,0,1)
v += .044*np.cos(483*y+18*x)+.028*np.sin(114*y+4*x)+.029*np.sin(34*a+11*s)
v += rng.normal(0,.022,v.shape)
for _ in range(13):
    cut = rng.uniform(-3.14,3.14)
    v -= .46*((np.abs(a-cut+.023*np.sin(34*r+cut))<.004)&(r>rng.uniform(.32,.97)))
Image.fromarray(np.clip(v[:,:,None]*[211,170,116],0,255).astype('uint8')).save(OUT/"endgrain.jpg",quality=95)
