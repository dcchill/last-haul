from PIL import Image, ImageDraw, ImageFont
import numpy as np
import random
random.seed(7)
im=Image.new('RGB',(2048,2048),'#494e3c')
d=ImageDraw.Draw(im)
def label(x,y,t,h,c):
    d.text((x,y),t,font=ImageFont.truetype('consolab.ttf',h),anchor='mm',fill=c)
for y in [30,670,800,1220,1510,1880]:
    for i in range(1400):
        x=random.randrange(2048)
        q=int(random.gauss(y,23))
        d.line((x,q,x+random.randrange(13),q+random.randrange(-3,3)),fill=random.choice(['#44463e','#919078']),width=random.randrange(1,4))
d.rectangle((287,860,852,1060),fill='#343731')
label(570,960,'H L X   07',91,'#d1cdb6')
d.rectangle((877,860,907,1060),fill='#d99448')
label(1410,1035,'NORTH RIDGE    /    216',54,'#dad7c6')
d.rectangle((1450,1470,1740,1625),fill='#d4c8a5')
label(1595,1550,'S-07',98,'#292b28')
a=np.array(im,dtype=float)
rng=np.random.default_rng(17)
n=rng.normal(0,6,a.shape[:2])
a+=n[:,:,None]
Image.fromarray(a.clip(0,255).astype('uint8')).save('field.png')
orm=np.zeros_like(a)
orm[:,:,0]=255
orm[:,:,1]=155+n*1.6
Image.fromarray(orm.clip(0,255).astype('uint8')).save('grain.png')
normal=np.stack((128+np.diff(n,axis=1,append=0)*.6,128+np.diff(n,axis=0,append=0)*.6,np.full_like(n,255)),axis=-1)
Image.fromarray(normal.clip(0,255).astype('uint8')).save('grain_n.png')
