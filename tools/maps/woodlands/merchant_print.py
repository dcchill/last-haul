"""Original job printing for the Mill Creek drugstore and shops.
Run with Python, Pillow, numpy, Liberation fonts, and the project's Plex Mono.
"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parents[3]
dst = root / 'assets/terrain/cove/merchant_print.png'
sheet = Image.new('RGB',(2048,2048),'#dddbc4')
mono = str(root/'assets/ui/type/ibmplexmono/IBMPlexMono-Medium.ttf')
serif,italic,sans = 'LiberationSerif-Bold.ttf','LiberationSerif-BoldItalic.ttf','LiberationSans-Bold.ttf'
rng = np.random.default_rng(215901)
ink,cream,gold = '#263736','#f5edcf','#dfb362'
green,blue,red = '#143e3b','#244b6a','#963c30'


def label(x,y,line,size,colour=cream,width=239,font=sans):
    while size>6:
        family = ImageFont.truetype(font,size)
        if draw.textlength(line,font=family)<=width:
            break
        size -= 1
    draw.text((x,y),line,anchor='mm',fill=colour,font=family)


def emblem(x,y,r,paint):
    for a,b in [(r,r*.32),(r*.32,r)]:
        draw.rectangle((x-a,y-b,x+a,y+b),paint)


# 256 x 256 panels, packed as 8 columns. Repeated type stays with its producer.
for item,(line,sub,fill,colour,series) in enumerate([
    ('GAUZE','STERILE  PADS',cream,blue,0),
    ('FLEX','SPORT TAPE','#d9ac42',ink,1),
    ('GENTLE','COTTON  PADS',cream,'#626486',2),
    ('LENS','WET WIPES',blue,cream,2),
    ('BALM','SKIN  CARE','#d6dfcf',green,3),
    ('CARE','CLEANSER','#e9e2c4','#664153',3),
    ('MINT','TOOTH POWDER',green,cream,2),
    ('RUB','MUSCLE  BALM',red,cream,1),
    ('RINSE','MOUTHWASH','#599396',cream,2),
    ('WRAPS','ELASTIC  TAPE',cream,red,0),
    ('SHIELD','SUN LOTION','#f2bc4b','#8c3119',3),
    ('SOAP','HAND  WASH','#ebeadb',green,3),
    ('ALOE','HAND CREAM','#adc080',green,1),
    ('POWDER','BATH TALC','#eee9ce',blue,1),
    ('VITA','VITAMIN  C',cream,'#a25327',0),
    ('DENTAL','WAXED FLOSS',cream,blue,2),
]):
    panel = Image.new('RGB',(256,256),fill)
    draw = ImageDraw.Draw(panel)
    if series==0:
        draw.rectangle((0,0,256,43),colour)
        emblem(32,23,14,fill)
        label(149,24,'COVE SUPPLY',20,fill,185,mono)
        draw.rectangle((0,121,256,166),colour)
        label(128,83,line,56,colour)
        label(128,143,sub,25,fill)
    elif series==1:
        draw.polygon([(0,0),(256,0),(256,112),(0,158)],colour)
        label(113,37,'MILL  CREEK',20,fill,220,mono)
        label(123,87,line,63,fill,213,italic)
        label(134,163,sub,25,colour)
    elif series==2:
        for x in (9,15):
            draw.rounded_rectangle((x,x,255-x,255-x),22,outline=colour,width=3)
        label(128,58,'WELLS',22,colour,218,serif)
        label(128,105,line,45,colour,207)
        label(128,151,sub,20,colour,207,mono)
    else:
        draw.rectangle((0,8,256,14),colour)
        for x in (95,122,149):
            draw.ellipse((x,35,x+12,68),colour)
        label(128,109,line,59,colour,221,italic)
        label(128,157,sub,21,colour,220)
    for j in range(4):
        draw.line((31,191+7*j,int(rng.integers(119,218)),191+7*j),colour,width=2)
    label(128,226,'LOT %d  •  TN'%(48413+item*517),12,colour,186,mono)
    sheet.paste(panel,(item%8*256,item//8*256))

for i in range(8):
    panel = Image.new('RGB',(256,256),'#eae7d9')
    draw = ImageDraw.Draw(panel)
    label(128,28,'COVE SUPPLY    /    MC',21,ink,219,mono)
    for j in range(9):
        draw.line((18,55+10*j,int(rng.integers(144,241)),55+10*j),ink,width=3)
    for j in range(64):
        if rng.random()<.51:
            draw.rectangle((33+j*3,162,35+j*3,212),ink)
    label(128,228,'%04d  %05d'%(7081+i*13,29381+i),15,ink,200,mono)
    sheet.paste(panel,(i*256,512))

def panel(x,y,w,h,bg):
    global draw,card,origin
    card = Image.new('RGB',(w,h),bg)
    draw = ImageDraw.Draw(card)
    origin = x,y


def print_card():
    sheet.paste(card,origin)


for i,(word,small,c) in enumerate([('First Aid','BANDAGES   •   DRESSINGS',red),
    ('Daily Care','DENTAL   •   SKIN   •   BATH',blue),('Sundries','TRAVEL   •   OUTDOORS',green),
    ('Pick up','PRESCRIPTIONS',green)]):
    panel(i*512,768,512,192,c)
    draw.rounded_rectangle((8,8,503,183),13,outline=gold,width=4)
    label(256,77,word,99,cream,461,italic)
    label(256,152,small,25,cream,435,mono)
    print_card()

for i,(title,small,bg) in enumerate([('NEW HOURS','DRUGSTORE',green),('PIE','BY THE SLICE',red),
                                    ('REGULAR','CUT & SHAVE',blue),('KEYS','CUT HERE',ink)]):
    panel(i*384,960,384,512,bg)
    draw.rounded_rectangle((11,11,372,500),31,outline=gold,width=6)
    label(192,62,small,38,gold,333,mono)
    label(192,148,title,126,cream,326,serif)
    if not i:
        emblem(192,241,42,gold)
        for n,line in enumerate(['MONDAY – FRIDAY','8 AM    TO    6 PM','SATURDAY   9 – 2','SUNDAY    CLOSED']):
            label(192,312+n*44,line,24,cream,320,mono)
    elif i==1:
        draw.polygon([(79,267),(303,335),(66,385)],gold)
        draw.arc((53,243,326,403),5,161,cream,width=13)
        label(192,445,'COVE DINER',38,cream,309,italic)
    elif i==2:
        for y,word in enumerate(['WALK   INS','WELCOME','TUE  –  SAT']):
            label(192,243+y*83,word,46,cream,309,mono)
    else:
        draw.ellipse((132,214,254,336),outline=gold,width=30)
        draw.rectangle((177,321,206,457),gold)
        for y in [394,430]:
            draw.rectangle((185,y,244,y+19),gold)
    print_card()

panel(1536,960,512,512,cream)
draw.ellipse((43,43,469,469),fill=green,outline=gold,width=16)
label(256,246,'Rx',231,cream,337,italic)
label(256,381,'MILL  CREEK',29,gold,237,mono)
print_card()

for i,(word,bg) in enumerate([('MILL  CREEK',blue),('EST.   1912','#342821'),
                              ('PRESCRIPTIONS',green),('SODA   •   PIE',red)]):
    panel(i*512,1472,512,160,bg)
    label(256,80,word,58,cream,474,serif)
    print_card()

for j,words in enumerate([('DELIVERIES','KEEP  CLEAR'),('STAFF ONLY','NO  ENTRY'),
                          ('LETTERS','COLLECTION  4 PM'),('SERVICE','NIGHT  BELL')]):
    panel(j*512,1632,512,240,cream)
    draw.rectangle((11,11,500,228),outline=ink,width=7)
    draw.rectangle((18,18,493,138),fill=red if j==1 else blue if j==2 else ink)
    label(256,81,words[0],79,cream,448)
    label(256,181,words[1],48,ink,448,mono)
    print_card()

panel(0,1872,2048,176,'#817557')
for i in range(4):
    x = i*512
    draw.rectangle((x,0,x+511,175),['#7e6447','#706a55','#805d4a','#a58260'][i])
    for j in range(130):
        y = rng.uniform(0,176)
        draw.line((x,y,x+512,y+rng.uniform(-7,7)),rng.choice(['#735231','#8d784d']),1)
print_card()

# The sunward notices fade unevenly below the pressed top lip.
a = np.asarray(sheet).astype('float32')
y = np.arange(2048)[:,None]
marks = rng.normal(0,.038,(2048,2048))+rng.normal(0,.018,(1,2048))
marks -= .12*np.exp(-np.mod(y-960,512)/29.)*(y>=960)
a *= 1+marks[:,:,None]
Image.fromarray(np.clip(a,0,255).astype('uint8')).save(dst)
