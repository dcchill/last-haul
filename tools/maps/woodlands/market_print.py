"""Fictional dry goods, condition labels and folded price cards. Requires Pillow, NumPy."""
from pathlib import Path
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
rng = random.Random(477)
cream = '#f0e5ca'
ink = '#26232c'
atlas = Image.new('RGB', (2048,2048), cream)
bold = ROOT/'assets/ui/type/chakrapetch/ChakraPetch-Bold.ttf'
mono = ROOT/'assets/ui/type/ibmplexmono/IBMPlexMono-Medium.ttf'
products = [
    # Printed food cartons, rotated per facing
    ('CIDER', 'FALL BLEND','962923','c68b28'), ('RYE','CRISP BREAD','ac512a','4c2f25'),
    ('OATS','OLD FASHIONED','254053','b38b32'), ('FARINA','ORIGINAL','9a3620','6c7c35'),
    ('SALT','SEA SALT','2a6891','324051'), ('CAKE','COCOA MIX','723c36','a97332'),
    ('FLAKES','RAISIN BRAN','854557','e2a22b'), ('LIME','SODA MIX','307256','6f962c'),
    # Wrapped canned goods
    ('BEANS','SMOKY','b03f22','6e2924'), ('SWEET','CORN','e29523','4a702d'),
    ('PEAS','SPRING','548438','275633'), ('PORK','MILD','73432f','992e25'),
    ('TOMATO','SOUP','ae3126','782626'), ('STEW','VEGETABLE','884827','a78526'),
    ('PEARS','IN SYRUP','87912f','346d56'), ('PLUM','PRESERVES','844053','2f3854'),
    # Crimped pillow packs
    ('CHIPS','VINEGAR','378681','194963'), ('BITES','HOT & SPICY','bc4c27','6b2926'),
    ('POPS','SALTED','d59c26','855127'), ('STICKS','HICKORY','67402e','8a2420'),
    ('TRAIL','BERRY MIX','414f88','73354c'), ('ROAST','DARK','42342e','8f693d'),
    ('SEED','FINCH MIX','557335','2e4c39'), ('FEED','PELLETS','824528','623929')
]


def label(x,y,words,size,width,color=ink,font=bold):
    face = ImageFont.truetype(str(font),size)
    while face.getlength(words)>width:
        size -= 1
        face = ImageFont.truetype(str(font),size)
    d.text((x,y),words,font=face,fill=color,anchor='mm')


def bars(x,y):
    for _ in range(42):
        w=rng.randrange(1,4)
        d.rectangle((x,y,x+w,y+26),ink)
        x+=w+rng.randrange(2,5)


def art(i):
    serif = 'LiberationSerif-BoldItalic.ttf'
    if i<24:
        name,flavor,a,b = products[i]
        a,b = '#'+a,'#'+b
        d.rectangle((0,0,255,255),a)
        d.rectangle((0,0,255,8),b)
        d.rectangle((0,239,255,255),b)
        if i%3==0:
            d.polygon([(0,22),(255,8),(255,106),(0,130)],cream)
        elif i%3==1:
            d.rounded_rectangle((21,20,234,112),17,cream,ink,2)
        d.ellipse((100,117,164,181),'#f2c370')
        for j,col in enumerate([cream,b]):
            d.polygon([(x, rng.randint(125,159)+j*20) for x in range(0,290,35)]+[(255,227),(0,235)],col)
        for x in [16,28,203,218,231]:
            h = rng.randint(122,166)
            for k in range(3):
                width=6+k*3
                y=h+10*k
                d.polygon([(x-width,y+18),(x,y),(x+width,y+18)],ink)
        tx = cream if i%3==2 else ink
        label(128,37,('RIVER BEND','HART & SON','BLUE HILL')[i%3],19,158,tx,mono)
        label(128,77,name,57,199,tx)
        label(128,188,flavor,24,186,cream)
        label(128,216,('NET WT  12 OZ','NET WT  14 OZ','NET WT  5 OZ')[i//8],14,177,cream,mono)
        # Brand-specific printing plates. Pantry cans have a central produce
        # vignette. Rolled grain stock uses the mill's original cream sleeve.
        if i in (2,4,5,16,20,22):
            d.rectangle((0,15,255,239),cream)
            d.ellipse((27,57,228,217),a,ink,3)
            d.arc((33,63,222,211),0,360,cream,3)
            label(128,39,'M I L L   C R E E K',20,199,b)
            label(128,117,name,61,168,cream,serif)
            label(128,158,flavor,20,146,cream)
            label(128,226,'HOUSE BLEND   •   12 OZ',15,219,ink,mono)
        elif 8<=i<16:
            d.rectangle((0,7,255,247),a)
            d.rectangle((0,62,255,168),cream)
            d.rectangle((0,168,255,223),b)
            label(128,31,'HART & SON',26,191,cream,serif)
            label(128,99,name,50,229)
            for j in range(39):
                x,y=rng.randrange(32,224),rng.randrange(141,182)
                color = ('#784525','#efb92e','#639333','#8d6a39','#ca3528','#79482f','#9fa941','#7d3f61')[i-8]
                d.ellipse((x-14,y-9,x+11,y+9),color,ink,1)
                d.line((x-9,y-3,x-4,y-5),cream,2)
            label(128,208,flavor,26,212,cream)
            label(128,235,'NET WT   14 OZ',16,191,cream,mono)
        elif i in (17,18,19):
            d.rectangle((0,12,255,243),a)
            for j in range(0,288,36):
                d.polygon([(j,0),(j+20,0),(124,130)],b)
                d.polygon([(j,255),(j+20,255),(134,127)],b)
            d.polygon([(0,85),(255,51),(255,155),(0,181)],ink)
            label(128,52,'Big Ridge',33,216,cream,serif)
            label(128,117,name,73,246,cream)
            label(128,192,flavor,25,242)
            label(128,230,'NET WT   5 OZ',16,191,cream,mono)
    elif i<32:
        d.rectangle((10,9,245,247),cream,ink,3)
        label(127,35,'NUTRITION FACTS',24,210)
        d.rectangle((20,53,236,61),ink)
        for j,key in enumerate(['PER SERVING','CARBOHYDRATE','PROTEIN','FIBER','SODIUM','TOTAL FAT']):
            label(107,76+j*18,key,15,137,ink,mono)
            label(210,76+j*18,str(rng.randint(1,54)),15,30)
            d.line((20,85+j*18,235,85+j*18),ink)
        bars(24,192)
        label(127,231,'LOT  '+str(rng.randint(10000000,99999999)),14,177,ink,mono)
    elif i<48:
        col='#f7c145' if i>39 else cream
        d.rectangle((0,0,255,255),col)
        d.rectangle((0,0,255,48),'#af3227' if i>39 else '#273f4d')
        label(128,24,'WEEKLY SPECIAL' if i>39 else 'MILL CREEK',23,232,cream)
        label(128,118,'$'+str(i%7+1)+'.'+('99','49','29')[i%3],103,233)
        bars(23,182)
        label(128,228,'EA   '+str(41086+i),19,235,ink,mono)
    elif i==48:
        label(128,27,'MILL CREEK',24,228)
        label(128,59,'DELIVERY   84928',16,228,ink,mono)
        for j,sku in enumerate(['OATS','SUGAR','SALT','BISCUITS','FILTERS','GRITS','TOWELS']):
            label(76,87+j*16,sku,13,108,ink,mono)
            label(200,87+j*16,str(rng.randint(3,18)),13,41,ink,mono)
        bars(22,213)
    elif i==49:
        d.rectangle((0,0,255,255),'#78462e')
        label(128,66,'BLUE HILL',39,234,cream)
        label(128,139,'PRODUCE',45,226,cream)
        label(128,202,'KEEP COOL',24,212,cream,mono)
    elif i==50:
        d.rectangle((0,0,255,255),'#c5bdac')
        for j in range(8):
            for k in range(8):
                d.ellipse((13+j*32,13+k*32,20+j*32,20+k*32),'#736e62')
                d.ellipse((14+j*32,13+k*32,20+j*32,19+k*32),'#383732')
    elif i==51:
        for j in range(8):
            d.rectangle((9,j*32+5,23,j*32+26),'#393735')
    elif i==52:
        d.rectangle((0,0,255,255),'#f6bc47')
        label(128,41,'NO FEED',59,240)
        label(128,94,'IN STOCK',56,243)
        d.rectangle((10,132,246,164),ink)
        label(128,149,'NO NEW ORDERS',19,218,cream,mono)
        label(128,196,'CHECK BACK',24,223)
        label(128,227,'NEXT WEEK',18,197,ink,mono)
    elif i==53:
        d.rectangle((0,0,255,255),'#913825')
        label(128,38,'FALL FAIR',52,228,cream,serif)
        for y in (72,138):
            for x in range(33,227,48):
                d.polygon([(x-17,y),(x+17,y),(x,y+47)],cream)
        label(128,211,'Sat. 10–4',35,214,cream)
        label(128,237,'COMMUNITY HALL',19,185,cream,mono)
    elif i==54:
        label(128,21,'MILL CREEK',30,207)
        label(128,51,'STAFF HOURS',20,219,ink,mono)
        for j in range(7):
            d.line((12,70+j*24,244,70+j*24),ink,1)
            for k in range(6):
                d.line((12+k*46,70,12+k*46,238),ink,1)
                if rng.randrange(4)<2:
                    d.rectangle((14+k*46,72+j*24,54+k*46,90+j*24),'#a0b7a9')
                label(35+k*46,83+j*24,rng.choice(['PM','AM','-','-']),12,41,ink,mono)
    elif i==55:
        d.rectangle((0,0,255,255),'#314a49')
        label(128,38,'FIREWOOD',47,243,cream)
        label(128,92,'FOR SALE',34,216,cream)
        label(128,143,'SPLIT OAK',26,189,cream,serif)
        label(128,181,'ASK INSIDE',23,191,cream,mono)
        for j in range(8):
            d.rectangle((5+j*31,202,32+j*31,255),cream)
            d.line((17+j*31,206,17+j*31,246),ink,6)
    elif i in (56,57,58,59):
        a = ['#962615','#e1b931','#466950','#63462a'][i-56]
        d.rectangle((0,0,255,255),a)
        d.ellipse((15,29,240,218),cream,ink,3)
        label(128,87,'Blue Hill',41,170,ink,serif)
        label(128,139,['SODA','COLA','LIME','ROOT'][i-56],55,203,ink)
        label(128,184,'12 FL OZ',17,109)
    elif i==60:
        d.rectangle((0,0,255,255),'#d4bf87')
        d.rectangle((0,0,255,45),ink)
        label(128,23,'BLUE HILL',32,230,cream)
        label(128,85,'DRY GOODS',43,220)
        label(128,137,'KEEP UPRIGHT',26,214,ink,mono)
        bars(16,163)
        label(128,221,'LOT 2506',22,216)
    elif i==61:
        d.rectangle((0,0,255,255),'#e9ba6e')
        label(128,46,'LIMIT',56,239)
        label(128,125,'2',94,235)
        label(128,193,'PER FAMILY',33,234)
        label(128,234,'THANK YOU',20,199,ink,mono)
    elif i==62:
        label(128,29,'MILL CREEK',36,242)
        label(128,75,'Cash only',55,227,'#8d2e25',serif)
        d.line((22,113,232,113),'#8d2e25',5)
        label(128,144,'CARD SYSTEM',25,219,ink,mono)
        label(128,173,'OFFLINE',29,218,ink,mono)
        label(128,219,'No checks',23,181)
    elif i==63:
        d.rectangle((0,0,255,255),'#8d3426')
        label(128,44,'DELIVERY',39,239,cream)
        label(128,117,'ON HOLD',58,243,cream)
        label(128,189,'CONTACT',20,219,cream,mono)
        label(128,222,'DISPATCH',28,219,cream)
    # Abrasion where a box changes hands, chafing at sleeve folds, shelf dust.
    for j in range(320):
        x,y = rng.randrange(256),rng.randrange(256)
        if min(x,y,255-x,255-y)<9:
            d.line((x,y,x+rng.randrange(1,6),y),cream if j%4 else '#92816b')


for i in range(64):
    sheet = Image.new('RGB',(256,256),cream)
    d=ImageDraw.Draw(sheet)
    art(i)
    sheet = sheet.resize((248,248),Image.Resampling.LANCZOS)
    atlas.paste(Image.fromarray(np.pad(np.array(sheet),((4,4),(4,4),(0,0)),mode='edge')),(i%8*256,i//8*256))
grain = np.random.default_rng(477).normal(0,4,(2048,2048,1))
Image.fromarray((np.asarray(atlas)+grain).clip(0,255).astype('uint8')).save(ROOT/'assets/terrain/cove/market_print.png')
