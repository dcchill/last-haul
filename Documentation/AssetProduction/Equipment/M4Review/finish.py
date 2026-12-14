"""Create tileable finish maps and the original depot transfer."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
out = Path(__file__).parent
rng = np.random.default_rng(703)
N = 1024
def layer(n,m):
    a = Image.fromarray(rng.normal(size=(m,n)).astype("f"))
    return np.array(a.resize((N,N),Image.Resampling.BICUBIC))
grain = layer(N,N)
cloud = layer(8,8)*4 + layer(60,60)*2 + layer(36,640)*2
def save(name,*layers):
    Image.fromarray(np.stack(layers,axis=2).clip(0,255).astype("uint8")).save(out/(name+".png"))
v = 194+cloud+grain*4
x,y=np.gradient(grain)
save("grain",128+x*10,128+y*10,255+grain*0)
im=Image.new('RGB',(512,128),'#34393a')
d=ImageDraw.Draw(im)
for i in range(3):
    a=12+24*i
    d.polygon([(a,77),(a+14,77),(a+31,18),(a+17,18)],'#b6975c')
for pos,t,f in [((104,6),'H E L I X    /    0 7',52),((14,85),'WOODLANDS     •     STORES     0418',25)]:
    d.text(pos,t,font=ImageFont.truetype('arialbd.ttf',f),fill='#c1bfb0')
im.save(out/'depot.png')
# One sheet of tinted finish swatches. Only micrograin repeats.
palette=['515858','414649','303434','1b1f22','727777','53564d','baa16a','656c6e']
sheet=Image.new('RGB',(2048,2048))
for i,color in enumerate(palette):
    rgb=np.array(list(bytes.fromhex(color)))
    pixels=(v[:,:,None]/255*rgb).clip(0,255).astype('uint8')
    sheet.paste(Image.fromarray(pixels),(i%4*512,i//4*1024))
sheet.save(out/'coating.png')
