"""Original print blocks for the Cove houses. Run with system Python.
The table linens, drapes and rugs use the existing woven fabric normal and ORM.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parents[3] / 'assets'
out = root / 'terrain/cove/homestead'
out.mkdir(exist_ok=True)
rng = np.random.default_rng(5355)
size = 1024
fabric = np.asarray(Image.open(root / 'materials/fabric/fabric_albedo.jpg').convert('L'), dtype=float)
grain = np.tile(fabric / fabric.mean(), (2,2))
y,x = np.mgrid[0:size,0:size]


def print_block(name, art, nap=.7):
    # Sun washes out the warp. Variations along a single yarn run the full
    # length of the piece. Wear softens ink before reaching the bare ground.
    fibres = (grain-1)*nap + rng.normal(0,.019,(1,size)) + rng.normal(0,.018,(size,1))
    ink = np.asarray(art, dtype=float)*(1+fibres[:,:,None])
    Image.fromarray(ink.clip(0,255).astype('uint8')).save(out / (name+'.jpg'), quality=94)


for name,colour,interval in [('check',(119,42,28),64),('spruce',(39,73,64),128)]:
    dye = np.array([221,207,167],float)
    warp = (x%interval<interval*.49)*.35 + (y%interval<interval*.49)*.35
    crossing = (x%interval<6)*.15 + (y%interval<6)*.15
    level = (warp+crossing)[:,:,None]
    if name=='spruce':
        level = .38+.62*level
    print_block(name, dye+(colour-dye)*level)

# A faded woven coverlet. Two sizes of stepped stars, boxed border,
# indigo ground and an unevenly bleached central path.
def star(u,v):
    return (abs(u)+abs(v)<.71) | (np.maximum(abs(u),abs(v))+.33*np.minimum(abs(u),abs(v))<.544)


clay = (149,65,41)
tan = (207,163,106)
blue = (52,73,71)
dark = (68,53,42)
ivory = (210,191,149)
art = np.full((size,size,3),clay)
edge = np.minimum.reduce((x,y,1023-x,1023-y))
for period,ink in [(128,blue),(64,tan),(32,blue)]:
    u,v = ((p%period)/period*2-1 for p in (x,y))
    art[star(u,v)] = ink
    art[(abs(u)+abs(v)<.22)] = ivory
for band,tone in [(110,blue),(102,ivory),(98,dark),(89,tan),(84,blue),(38,clay),(31,ivory),(19,blue),(16,tan),(8,dark)]:
    art[edge<band]=tone
for a,b in [(x,y),(y,x)]:
    u=(a%64)/32-1
    v=(np.minimum(b,1023-b)-61)/29
    art[(edge>38)&star(u,v)] = ivory
    art[(edge>38)&(abs(u)+abs(v)<.49)] = clay
wash = .28*np.exp(-(((x-370)/300)**2+((y-500)/420)**2))
print_block('coverlet',art+(np.array(ivory)-art)*wash[:,:,None])

# Half-drop dogwood wallpaper with ink registration drift in the three blocks.
paper = Image.new('RGB',(size,size),'#d8c8a8')
pen = ImageDraw.Draw(paper)
for i in range(-1,5):
    for j in range(-1,5):
        a,b = 256*i,256*j+128*(i%2)
        pen.arc((a-69,b-122,a+74,b+119),270,90,'#998954',width=3)
        pen.arc((a-74,b-119,a+69,b+122),90,270,'#998954',width=3)
        for s in (-1,1):
            for n in range(3):
                p,q = a+s*32,b+9+24*n
                pen.polygon([(p,q),(p+s*12,q-11),(p+s*32,q-19),(p+s*20,q-4)],'#768265')
                pen.polygon([(p,q),(p-s*16,q-5),(p-s*22,q-14),(p-s*10,q-12)],'#9a9b71')
            for h in (0,1):
                p,q = a+(17*s if h==1 else 0),b+(15*s if h==0 else 0)-31
                pen.ellipse((p-14,q-13,p+14,q+13),'#be785f')
                pen.arc((p-9,q-9,p+9,q+9),0,205,'#875941',width=2)
        pen.ellipse((a-9,b-39,a+9,b-21),'#d9a753')
print_block('dogwood',paper,.14)

# Three layers of broken ridges, laurel, birches and a low orange sun.
# The lower half of this sheet carries a second ink print of pressed ferns.
art = Image.new('RGB',(size,size),'#e1d0a9')
pen = ImageDraw.Draw(art)
pen.ellipse((632,71,754,193),'#c16b41')
for i,tone in enumerate(['#b4afa1','#909787','#707b6c','#495e50','#293f39']):
    points = []
    for a in range(0,1032,6):
        h = 165 + 48*i + np.sin(a*.006+i*3)*47 + np.sin(a*.019+i)*11
        points.append((a,h+rng.normal(0,3)))
    pen.polygon(points+[(size,512),(0,512)],tone)
    for a,h in points[::2]:
        for k in range(4):
            p,q = a+rng.normal(0,5),h+rng.normal(0,3*i)
            pen.ellipse((p-6,q-7,p+6,q+7),tone)
pen.polygon([(0,456),(376,325),(604,381),(1024,337),(1024,512),(0,512)],'#b27b44')
for _ in range(1500):
    a = rng.integers(0,size)
    b = rng.integers(387,508)
    if b>462-.31*a:
        pen.line((a,b,a+8,b-4),['#a06338','#c5924a','#896c36'][a%3],1)
for a,b,h in [(126,492,443),(208,474,345),(269,444,315),(912,483,352),(799,462,294)]:
    pen.line((a,b,a-12,b-h),'#333831',9)
    for k in range(56):
        y0=b-h*.24-h*.74*k/55
        r = (1.33-k/55)*rng.uniform(.11,.22)*h
        for s in (-1,1):
            p = a-11+s*r
            pen.line((a-8,y0,p,y0+23),'#313d33',5)
            for _ in range(9):
                u,v=p+rng.normal(0,17),y0+rng.normal(21,11)
                pen.ellipse((u-9,v-5,u+9,v+5),['#183632','#243c32','#3e4a35'][k%3])
for index in range(4):
    c=128+256*index
    for n in range(3):
        pen.line((c,982,c-32+32*n,580+n*43),'#926943',3)
        for j in range(13):
            for s in (-1,1):
                b=925-j*(25-n*3)
                a=c+(n-1)*(j+2)*2
                r=s*int((76-n*14)*(1-.55*j/13))
                p=[(a,b),(a+r*.91,b-34),(a+r,b-56),(a+r*.18,b-17)]
                pen.polygon(p,['#48583c','#738067','#947148','#956347'][index])
                pen.line((a,b,a+r*.93,b-44),'#cac092',1)
print_block('ridge',art,.19)
