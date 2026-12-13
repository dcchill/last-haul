"""Original tileable finish samples for the Woodlands review."""
from PIL import Image,ImageDraw
import numpy as np
from pathlib import Path
import os
os.chdir(Path(__file__).parent)
r=np.random.default_rng(71)
N=1536
y,x=np.mgrid[:N,:N]/N
def grain(w,h):
    return np.asarray(Image.fromarray(r.standard_normal((h,w)).astype('f')).resize((N,N),Image.Resampling.BICUBIC))
for name,color,metal,rough in [('Chestnut',[148,72,32],0,113),('Oxide',[53,58,63],209,110),('Resin',[92,44,30],0,135)]:
    fuzz=grain(N,N)
    spots=grain(12,12)+grain(60,60)*.45
    scratches=Image.new('L',(N,N))
    d=ImageDraw.Draw(scratches)
    for i in range(1400):
        a,b=r.integers(0,N,2)
        d.line((a,b,a+r.normal()*12,b+r.normal()*7),int(r.uniform(40,211)))
    nick=np.asarray(scratches)/255
    if name=='Chestnut':
        wave=y+.011*np.sin(x*8+y*12)+grain(4,8)*.005+grain(9,25)*.0018
        lines=wave*220+np.sin(wave*60)*1.2
        rings=np.sin(lines)+.35*np.sin(lines*4)-1.6*np.maximum(0,np.cos(lines*2))**9
        pores=grain(145,1300)
        t=rings*11+pores*8+grain(14,470)*6+spots*5+fuzz*3+nick*65
    elif name=='Oxide':
        t=spots*4+grain(100,750)*2+fuzz*4+nick*85
    else:
        t=spots*7+grain(55,130)*6+grain(180,500)*4+fuzz*4+nick*60
    def save(s,a):Image.fromarray(np.uint8(np.clip(a,0,255))).save(name+s+'.png')
    save('',color+t[:,:,None]*[1,.88,.7])
    save('_rough',rough+spots*12+fuzz*5-t*.42+nick*34)
    v,u=np.gradient(t*.008)
    save('_n',np.stack((128-u*127,128+v*127,255-(u*u+v*v)*60),2))
