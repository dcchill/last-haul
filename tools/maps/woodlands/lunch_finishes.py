"""Cove Diner original shop graphics and measured finishes. Run with Pillow/NumPy.
The two faces of the booth share a cut sheet, with each seam aligned to its welt.
Leave the sRGB color apart from the linear OpenGL relief and packed AO/R channels.
"""
from pathlib import Path
from math import sin, cos, pi
from PIL import Image, ImageDraw, ImageFont
import numpy as np

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT/'assets/terrain/cove/lunch'
OUT.mkdir(exist_ok=True)
rng = np.random.default_rng(31197)


def noise(n, knots, sy=None):
    grid = rng.standard_normal((sy or knots, knots), dtype=np.float32)
    return np.asarray(Image.fromarray(grid).resize((n,n), Image.Resampling.BICUBIC))


def plates(name, color, height, rough, cavity):
    def emit(channels, suffix):
        img = Image.fromarray(np.clip(channels,0,255).astype('uint8'))
        img.save(OUT/(name+suffix+'.jpg'),quality=95,subsampling=0)
    emit(color,'')
    dy, dx = np.gradient(height)
    norm = np.stack((-dx,dy,np.ones_like(height)),axis=2)
    norm /= np.linalg.norm(norm,axis=2)[:,:,None]
    emit(127.5+127.5*norm,'_nor_gl')
    emit(np.stack((cavity,rough,np.zeros_like(height)),axis=2),'_arm')


def leather():
    # A one-piece cover with an almond band over eight channels. Face-up seat
    # occupies the lower half of the sheet. Coordinates are metres on the cut.
    n=1536
    v,u = np.indices((n,n),dtype='f')/n
    x = (u-.5)*1.3
    y = ((.5-v)% .5)*1.34
    back = v<.5
    blotch = noise(n,9)*.7 + noise(n,28)*.47 + noise(n,95)*.31
    grain = noise(n,770)*.7 + noise(n,1536)*.46
    # Skin corrugations and compression at channel ends, grain pressed smoother
    # where customers slide in. The right edge backs onto the window.
    d = np.minimum(np.abs((x+.071)% .142-.071),.071)
    channel = np.clip((.453-y)*100,0,1)*back*(abs(x)<.57)
    crease = np.exp(-np.square(d/.004))*channel
    stitch = np.exp(-np.square((d-.004)/.0012))*(np.sin(y*1030)>0)*channel
    edge = np.minimum(.645-abs(x),np.minimum(y,.645-y))
    stress = np.exp(-np.abs(edge-.031)*14)
    folds = np.sin(331*x+31*y+noise(n,48)*2.2)*stress*(.6+.32*blotch)
    scrim = np.clip((noise(n,238,320)+blotch*.7+grain*.5-1.4)*1.48,0,1)
    fading = np.exp(-((abs(x)-.31)/.208)**2 - ((y-.215)/.248)**2)
    wear = np.clip(stress*(.64-x*.56)+fading*np.where(back,.49,.91),0,1)
    scuffs = scrim*wear**2
    band = (y>.459)&back
    base = np.where(band[:,:,None],np.array([199,170,128],'f'),np.array([134,51,43],'f'))
    shade = 6*blotch+5*grain-36*crease+23*stitch+9*folds+10*wear-27*np.exp(-abs(edge)*76)
    color = base+shade[:,:,None]+scuffs[:,:,None]*np.array([49,69,48],'f')
    relief = grain*.17+folds*.33+scuffs*.26-crease*1.7+stitch*.39
    rough = 174+11*blotch+13*grain+21*scuffs-34*wear+22*crease
    plates('oxblood',color,relief,rough,251-41*crease-10*stress)


def tile():
    # One-foot marbled composition tiles, laid in alternating grain directions.
    n=1536
    v,u=np.indices((n,n),dtype='f')/128
    i,j = u.astype(int),v.astype(int)
    index = i+12*j
    tint = rng.normal(0,5,144)[index].astype('f')
    dark = ((i+j)%2==0)
    base = np.where(dark[:,:,None],np.array([102,110,101],'f'),np.array([190,182,163],'f'))
    grain = np.where(rng.integers(2,size=144)[index],noise(n,98,573),noise(n,627,93))
    marble = noise(n,56)+grain*.57+noise(n,239)*.47
    flakes = np.sign(marble)*np.clip((abs(marble)-1.18)*1.2,0,1)
    chips = noise(n,n)
    d = np.minimum(abs((v+.5)%1-.5),abs((u+.5)%1-.5))
    seam = np.exp(-(d/.01)**2)
    grime = np.exp(-d*18)*np.clip(1+noise(n,39),0,2.4)
    # Worn wax receives short arcs of shoe rubber from turns at the counter.
    marks = Image.new('L',(n,n))
    pen = ImageDraw.Draw(marks)
    for x,y in rng.integers(0,n,(225,2)):
        a=int(rng.integers(360))
        pen.arc((x-21,y-27,x+21,y+27),a,a+int(rng.integers(12,126)),int(rng.integers(16,135)),width=int(rng.integers(1,5)))
    marks = np.asarray(marks,dtype='f')*np.clip(.37+chips*.29,0,1)
    cloud = noise(n,12)
    color = base+(4*cloud+6*chips+12*flakes+tint+5*marble-grime*11-53*seam-marks)[:,:,None]
    plates('marble_tile',color,.04*chips-.53*seam+.02*flakes,
           165+11*cloud+6*chips+tint*1.3+grime*18-16*flakes,255-52*seam-5*grime)


def floor_use():
    # In the actual floor frame, R holds grime that a mop can't reach, G
    # tracks traffic polish and B holds damp shoe marks coming off the mat.
    n = 1024
    z,x = np.indices((n,n),dtype='f')/n-.5
    x *= 11
    z *= 10
    wall = np.minimum(5.22-abs(x),4.765-abs(z))
    dust = np.exp(-np.maximum(0,wall)*9)
    def edge(px,pz,w,d):
        distance = np.maximum(abs(px-x)-w/2,abs(pz-z)-d/2)
        return np.exp(-np.maximum(0,distance)*9)
    dust += edge(-2.23,-.76,1.,4.45)+edge(-4.76,.456,.65,2.43)
    for pz in [-2.6,0.,2.6]:
        for s in [-1,1]:
            dust += edge(3.5,pz+s*.78,1.18,.48)
    for px,pz,r in [(-1.164,a,.17) for a in [-2.474,-1.601,-.728,.145,1.018]]+[
            (1.322,-1.683,.244),(1.322,1.683,.244)]:
        distance = np.hypot(x-px,z-pz)-r
        dust += np.exp(-np.maximum(0,distance)*21)
    sand = noise(n,32)*.26+noise(n,111)*.19+noise(n,n)*.25
    dust = np.clip(dust*(.82+sand*.58),0,1)
    wax = np.exp(-((x-.16)/.69)**2)+.7*np.exp(-((x+3.43)/.44)**2)
    wax *= np.exp(-((z-.35)/4.8)**4)*(.84+sand*.54)
    soil = np.exp(-((x+.17)/.57)**2-((z-3.84)/1.29)**2)*(.58+sand)
    for i in range(7):
        s = (-1)**i
        dx,dz = x-.13*s+.16,z-3.27+.427*i
        tread = np.exp(-((dx-.17*s*dz)/.054)**4-(dz/.123)**4)
        groove = np.maximum(0,np.sin((dz+abs(dx)*.35)*246))
        soil += (1-i/9)*tread*(.41+.5*groove+sand)
    img = np.stack((dust,wax,soil),axis=2).clip(0,1)
    Image.fromarray((img*255).astype('uint8')).save(OUT/'service_lane.png')


def formica():
    # Linen-pattern pressure laminate with small mica chips and short utensil cuts.
    n=1024
    fiber = noise(n,512,13)+noise(n,16,389)
    chip = noise(n,512)
    paper = noise(n,n)*.56+fiber*.26+noise(n,21)*.39
    wear = Image.new('L',(n,n))
    pen = ImageDraw.Draw(wear)
    for x,y in rng.integers(0,n,(470,2)):
        a,b = rng.integers(-35,35,2)
        pen.line((x,y,x+a,y+b),int(rng.integers(40,180)))
    cut = np.asarray(wear,dtype='f')*.22
    tone = 8*paper+5*fiber-47*np.clip(-chip-1.66,0,1)-cut
    color=np.array([189,180,153],'f')+tone[:,:,None]
    plates('linen_top',color,.044*paper-.004*cut,143+13*paper-6*chip+1.3*cut,255-.8*cut)


def printwork():
    # A small printing job from the same kitchen. Match the shopfront type.
    paper,red,green,ink,amber = '#f1dfba','#83382c','#244c47','#242b28','#eab460'
    mono = str(ROOT/'assets/ui/type/ibmplexmono/IBMPlexMono-Medium.ttf')
    italic = 'LiberationSerif-BoldItalic.ttf'
    bold = 'LiberationSans-Bold.ttf'
    atlas = Image.new('RGB',(2048,2048),paper)
    p=ImageDraw.Draw(atlas)
    def text(x,y,s,sz=28,c=ink,font=mono,anchor='mm'):
        p.text((x,y),s,c,font=ImageFont.truetype(font,sz),anchor=anchor)
    # Enamel menu board, 1536x768.
    p.rectangle((0,0,1535,767),ink)
    for pad in [25,31]:
        p.rectangle((pad,pad,1536-pad,768-pad),outline=paper,width=3)
    for i,(label,items) in enumerate([
        ('Breakfast',[('Two eggs & toast','4.75'),('Sausage biscuit','3.25'),('Griddle cakes','5.50'),('Coffee','1.25')]),
        ('Lunch',[('Cheeseburger','6.25'),('Hot roast beef','7.50'),('Grilled cheese','3.95'),('Pie by the slice','2.75')])]):
        x = i*728+91
        text(x+306,136,label,124,amber,italic)
        p.line((x,221,x+625,221),paper,4)
        for k,(meal,price) in enumerate(items):
            text(x,296+k*114,meal,38,paper,mono,'lm')
            text(x+624,296+k*114,price,40,paper,bold,'rm')
    p.line((768,76,768,687),paper,3)
    # Wall clock and logo.
    for i in range(1,13):
        a = 2*pi*i/12
        text(1792+sin(a)*186,256-cos(a)*186,str(i),54,ink,bold)
    text(1792,184,'Mill Creek',26,red,italic)
    text(1792,341,'ELECTRIC',15,ink)
    # Laminated menu with a house pie illustration and local contour bands.
    p.rectangle((0,768,511,1535),green)
    for pad in [23,33]:
        p.rounded_rectangle((pad,768+pad,512-pad,1536-pad),27,outline=paper,width=3)
    text(256,875,'M I L L   C R E E K',28,amber)
    text(256,978,'Cove Diner',86,paper,italic)
    text(256,1058,'•   ALL DAY   •',32,paper,mono)
    p.ellipse((87,1190,425,1306),fill=paper)
    p.ellipse((110,1194,402,1280),fill=red)
    p.polygon([(124,1181),(238,1116),(393,1199),(386,1251),(147,1246)],fill=red)
    p.polygon([(124,1181),(238,1116),(393,1199),(387,1215),(123,1191)],fill=amber)
    for n in range(9):
        p.ellipse((121+9*n,1170-8*n,149+9*n,1194-8*n),fill=paper)
    text(256,1367,'Homemade Pies',44,paper,italic)
    text(256,1436,'BY THE SLICE  2.75',27,amber)
    # Carbon guest check.
    x=512
    p.rectangle((x,768,x+511,1535),'#e2e6cb')
    text(683,858,'GUEST CHECK',41,red,bold)
    text(918,858,'1247',42,red)
    for j in range(11):
        p.line((542,910+j*48,994,910+j*48),green,2)
    p.line((881,910,881,1390),green,2)
    text(564,935,'2   Coffee',37,ink,italic,'lm')
    text(938,935,'2.50',35,ink,italic)
    text(564,987,'1   Apple',38,ink,italic,'lm')
    text(938,987,'2.75',35,ink,italic)
    text(564,1367,'TOTAL',30,green,bold,'lm')
    text(938,1367,'5.25',36,ink,italic)
    text(768,1452,'Thank you!',48,red,italic)
    # Refill bottles, condiment jars and paper sugar packets.
    for i,(title,sub,span,color) in enumerate([('Tomato','KETCHUP','VINE RIPE',red),('Yellow','MUSTARD','PREPARED',green),
                                                ('Cane','SUGAR','GRANULATED',green),('Cream','HALF & HALF','DAIRY',red)]):
        x=1024+i*256
        p.rounded_rectangle((x+9,781,x+247,1138),29,outline=color,width=6)
        p.rectangle((x+9,938,x+247,987),color)
        text(x+128,851,span,23,color,bold)
        text(x+128,902,title,53,color,italic)
        text(x+128,963,sub,25,paper,bold)
        text(x+128,1032,'MILL CREEK',26,color)
        text(x+128,1084,'TABLE SERVICE',20,color)
    # Local baseball pennant framed above the waiting bench.
    for i,(team,c) in enumerate([('BEARS',green),('CUBS',red)]):
        x=1024+i*512
        p.rectangle((x,1152,x+511,1535),c)
        p.rectangle((x+16,1168,x+496,1518),outline=amber,width=5)
        text(x+256,1230,'MILL CREEK' if not i else 'NORTH RIDGE',42,paper,bold)
        text(x+256,1344,team,107,amber,italic)
        text(x+256,1450,'DISTRICT  •  1998' if not i else 'REGIONAL  •  2006',31,paper)
    # Period wall print, drawn as individual tree silhouettes against ridges.
    p.rectangle((0,1536,2047,2047),'#d4bb8a')
    p.ellipse((710,1586,1015,1891),'#e6d1a3')
    for j,c in enumerate(['#a49b78','#81836c','#415a50','#253c35']):
        k=np.arange(2049)
        y=1700+j*89+35*np.sin(k*.011+j)+58*np.cos(k*.004+j*1.55)
        y+=rng.normal(0,4+j,size=k.shape)
        p.polygon(list(zip(k.tolist(),y.tolist()))+[(2048,2048),(0,2048)],c)
        if j>=2:
            for x in rng.integers(0,2048,280):
                h=rng.integers(10,52)*j**2//5
                p.polygon([(x-9,y[x]),(x,y[x]-h),(x+9,y[x])],c)
    n=2048
    paper_texture = noise(n,n)*6 + noise(n,57)*3 + noise(n,18)*2
    final = np.asarray(atlas,'f')+paper_texture[:,:,None]
    Image.fromarray(final.clip(0,255).astype('uint8')).save(OUT/'imprint.png')


if __name__=='__main__':
    leather()
    tile()
    formica()
    printwork()
    floor_use()

