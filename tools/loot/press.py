"""Editable original label masters. Type is from the existing UI type library."""
from functools import lru_cache
from PIL import Image, ImageDraw, ImageFont
from form import OUT, np, Path, sin, cos, tau

CREAM='#eee4cb'
INK='#202c30'
RED='#ae3a28'
SEA='#22646a'
GOLD='#e4ae49'
KRAFT='#cdb18a'
BLUE='#2e5066'

def save(key,img):
    file=OUT/(key+'.png')
    img.save(file)
    settings=Path(str(file)+'.import')
    if not settings.exists():
        settings.write_text('[remap]\nimporter="texture"\ntype="CompressedTexture2D"\n[params]\ncompress/mode=2\ncompress/normal_map=2\nmipmaps/generate=true\ndetect_3d/compress_to=0\n')

def grain():
    rng=np.random.default_rng(855)
    y,x=np.mgrid[:512,:512]*tau/512
    weft=np.sin(x*72)*np.cos(y*72)
    textile=128+64*weft+25*np.cos(144*y)+14*np.sin(144*x)
    pores=rng.normal(128,42,x.shape)
    stain=128+sum(8*np.cos(x*a+y*b+rng.random()*tau) for a,b in rng.integers(-13,14,(21,2)))
    save('grain',Image.fromarray(np.stack([pores,textile,stain],axis=-1).clip(0,255).astype('uint8')))

@lru_cache(None)
def face(size,mono):
    file='ibmplexmono/IBMPlexMono-Medium.ttf' if mono else 'chakrapetch/ChakraPetch-Bold.ttf'
    return ImageFont.truetype('assets/ui/type/'+file,max(2,size))

class Plate:
    def __init__(self,key,bg=CREAM,w=512,h=256):
        self.key=key
        self.image=Image.new('RGB',(w,h),bg)
        self.d=ImageDraw.Draw(self.image)
        self.w,self.h=w,h

    def text(self,x,y,w,h,s,color=INK,mono=False):
        font=face(100,mono)
        box=font.getbbox(s)
        size=int(99*min(w/max(1,font.getlength(s)),h/(box[3]-box[1])))
        self.d.text((x+w*.5,y+h*.5),s,font=face(size,mono),anchor='mm',fill=color)

    def band(self,y,h,c):
        self.d.rectangle((0,y,self.w,y+h),c)

    def write(self):
        # Dry ink along edges where the printed stock flexes.
        rng=np.random.default_rng(sum(map(ord,self.key)))
        for _ in range(self.w//2):
            x,y=rng.integers([self.w,self.h])
            if rng.random()<.5:
                x=rng.choice([2,self.w-3])+rng.integers(-2,3)
            else:
                y=rng.choice([2,self.h-3])+rng.integers(-2,3)
            self.d.line((x,y,x+rng.integers(1,8),y+1),fill=KRAFT)
        save(self.key,self.image)

def ridge(p,x,y,w,h,c):
    for i in range(3):
        p.d.polygon([(x+w*(i*.22),y+h),(x+w*(i*.22+.22),y+h*(.33 if i!=1 else 0)),
                     (x+w*(i*.22+.48),y+h)],c)

def tag(key,top,title,sub='',accent=SEA,bg=CREAM,ink=INK):
    p=Plate(key,bg)
    p.band(0,57,accent)
    p.text(17,10,475,32,top,CREAM,True)
    p.text(20,67,472,105 if sub else 159,title,ink)
    if sub:
        p.band(189,4,accent)
        p.text(22,204,468,29,sub,ink,True)
    p.write()

def can(key):
    p=Plate(key,RED,1536,470)
    p.band(0,20,GOLD)
    p.band(449,21,GOLD)
    p.band(25,198,CREAM)
    for x in (0,768):
        for i in range(3):
            p.d.polygon([(x,225)]+[(x+j,round(175+i*20+17*sin(j*.014+i*4)+12*cos(j*.05))) for j in range(0,769,4)]+[(x+768,225)],['#ddae67','#b76e38','#80432d'][i])
        for j in [56,99,115,611,644,680,698]:
            y=120+int(36*cos(j*.66))
            p.d.line((x+j,220,x+j,y),INK,4)
            for i in range(5):
                p.d.polygon([(x+j,y+i*12),(x+j-11-i*4,y+30+i*13),(x+j+11+i*4,y+30+i*13)],INK)
        p.text(x+163,45,442,90,'LOWLAND',INK)
        p.text(x+100,240,568,113,'STEW',CREAM)
        p.text(x+80,375,608,40,'SLOW COOKED   /   ORIGINAL',CREAM,True)
    # Wrap cut at the back. Center one complete landscape at the front.
    p.image=Image.fromarray(np.roll(np.asarray(p.image),384,axis=1))
    p.write()

def ammo(key,d):
    accent=RED if key.endswith('_ap') else SEA if key.endswith('_sp') else {
        'ammo_9mm':BLUE,'ammo_45':'#85472a','ammo_12buck':'#782e26','ammo_12slug':'#394f38',
        'ammo_9x39':'#314b45','ammo_338':'#594331','ammo_408':'#69342c','ammo_58x42':'#404f67',
        'ammo_762x39':'#77553a','ammo_762':INK}.get(key,'#545537')
    p=Plate(key,KRAFT)
    p.band(0,56,accent)
    p.text(12,10,480,31,'NORTHLINE    /    FIELD STOCK',CREAM,True)
    p.text(22,73,465,94,d['short'])
    p.text(12,182,482,34,d['name'].upper(),accent,True)
    for i in range(0,520,20):
        p.d.polygon([(i,255),(i+12,235),(i+22,235),(i+10,255)],accent)
    p.write()

def credential(key,head,title,band,accent):
    p=Plate(key,'#dbd9c8',640,400)
    p.band(0,90,INK)
    p.text(37,18,260,52,'EIDOLON',CREAM)
    p.text(335,24,271,38,head,CREAM,True)
    for i in range(28):
        p.d.line([(x,156+i*5+24*sin(i*.18+x*.016)) for x in range(640)],'#b6c1b8',2)
    p.d.rounded_rectangle((47,149,139,227),11,'#ac853b',INK,2)
    for y in [171,202]:
        p.d.line((47,y,139,y),INK,3)
    p.d.rounded_rectangle((75,151,111,225),9,GOLD,INK,2)
    p.text(165,141,438,88,title,INK)
    p.band(295,105,accent)
    p.text(5,310,625,58,band,CREAM,True)
    p.write()
