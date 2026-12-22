"""Hand-painted fascias and stock for two family businesses. Pillow and NumPy."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import numpy as np

root = Path(__file__).resolve().parents[3]
dst = root/'assets/terrain/cove'
rng = np.random.default_rng(1327)
cream = '#f8e7c2'
atlas = Image.new('RGB',(2048,2048),'#b09a77')
draw = ImageDraw.Draw(atlas)
mono = str(root/'assets/ui/type/ibmplexmono/IBMPlexMono-Medium.ttf')
serif = 'LiberationSerif-Bold.ttf'
italic = 'LiberationSerif-BoldItalic.ttf'
sans = 'LiberationSans-Bold.ttf'


def label(x,y,text,font,size,ink=cream,max_width=1530):
    while True:
        face = ImageFont.truetype(font,size)
        if draw.textlength(text,font=face)<=max_width:
            break
        size -= 1
    draw.text((x,y),text,font=face,fill=ink,anchor='mm')


# Keep the raid's names at the main sign. Flank with the services on offer.
for i,(name,tone,edge,left,right,font) in enumerate([
        ('Cove Diner','862c22','eaba73','PIE  •  COFFEE','ALL  DAY',italic),
        ('P H A R M A C Y','164d46','d5a756','PRESCRIPTIONS','SUNDRIES',serif),
        ('P O S T   O F F I C E','344455','b5844f','UNITED  STATES','MILL  CREEK',serif),
        ('HARDWARE','713a27','e5c485','TOOLS   /   KEYS','PAINT   /   FEED',sans),
        ('Mountain Hotel','44302a','c69b4f','EST.   1912','ROOMS',italic),
        ('S H E R I F F','2a3d36','cc9a4d','COUNTY','OFFICE',serif),
        ('B A R B E R','284553','c95943','SHAVE','CUT',sans),
        ('VALLEY   BANK','323331','d1b688','SAVINGS','LOANS',serif)]):
    y = 192*i
    draw.rectangle((0,y,2047,y+191),fill='#'+tone)
    for j in [8,17]:
        draw.rounded_rectangle((j,y+j,2047-j,y+191-j),12,outline='#'+edge,width=4 if j==8 else 2)
    for x,text in [(229,left),(1819,right)]:
        label(x,y+96,text,mono,38,cream,338)
        for y0 in (y+50,y+142):
            draw.line((x-117,y0,x+117,y0),fill='#'+edge,width=3)
    for x in (454,1594):
        draw.polygon([(x,y+51),(x+11,y+96),(x,y+141),(x-11,y+96)],fill='#'+edge)
    label(1026,y+99,name,font,147,'#281f19',1060)
    label(1024,y+95,name,font,147,cream,1060)

for i,(word,sub) in enumerate([
        ('GAUZE','DRESSINGS'),('TAPE','FIRST AID'),('COTTON','ABSORBENT'),('WRAP','ELASTIC'),
        ('BATH','MILD SOAP'),('FLOSS','WAXED'),('CLEAR','LENS WIPES'),('TRAVEL','KIT'),
        ('MALT','VINEGAR'),('TOMATO','KETCHUP'),('YELLOW','MUSTARD'),('COVE','TABLE SALT'),
        ('SOUP','OF THE DAY'),('COFFEE','FRESH POT'),('CHECK','No.  1234'),('PICK UP','AT COUNTER')]):
    x,y = i%8*256,1536+i//8*256
    bg = ('#f4f2df','#fbf7ec','#e9e6d6')[i%3]
    ink = '#'+['316c79','1c507a','9d5036','288679','754970','557991','2b8059','985632'][i%8]
    draw.rectangle((x,y,x+255,y+255),fill=bg)
    draw.rectangle((x+2,y+23,x+253,y+51),fill=ink)
    label(x+128,y+37,'MILL CREEK   •   CO.',mono,17)
    label(x+128,y+91,word,sans,48,ink,224)
    label(x+128,y+128,sub,mono,23,ink,221)
    draw.ellipse((x+36,y+159,x+88,y+211),fill=ink)
    if i<8:
        for a,b in [(5,17),(17,5)]:
            draw.rectangle((x+62-a,y+185-b,x+62+a,y+185+b),fill=bg)
    else:
        label(x+62,y+184,'C',italic,43)
    for y0 in range(163,202,8):
        draw.line((x+101,y+y0,x+int(rng.integers(169,227)),y+y0),fill=ink,width=2)
    label(x+128,y+231,'LOT   %05d   /   MC'%(27323+i*119),mono,16,ink)
# Local chips at the perimeter of enamel panels, faint vertical staining.
surface = np.asarray(atlas).astype(np.float32)
x = np.arange(2048)[None,:]
y = np.arange(2048)[:,None]
field = rng.normal(0,1,(2048,2048))+np.sin(x*.029+y*.035)*.28+rng.normal(0,.43,(1,2048))
chips = (field>2.91-np.exp(-(y%192)/11.)) & (y<1536)
surface[chips] = (140,112,84)
surface *= 1+(.035*field-.17*np.exp(-(y%192)/18.))[:,:,None]
Image.fromarray(np.clip(surface,0,255).astype('uint8')).save(dst/'main_street_print.png')
