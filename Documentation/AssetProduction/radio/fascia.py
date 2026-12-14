"""Original station receiver graphics, in mm from panel centre, y up."""
from PIL import Image, ImageDraw, ImageFont
import random
import numpy as np

rng = random.Random(7)
S = 6
ivory = '#e4dfc9'
gold = '#f5a343'
ink = '#202323'
def pos(x,y):
    return ((x+180)*S,(83-y)*S)
def label(x,y,s,h,color=ivory):
    d.text(pos(x,y),s,font=ImageFont.truetype("consolab.ttf",round(h*S)),fill=color,anchor='mm')
def line(x,y,X,Y,c=ivory,w=.5):
    d.line([pos(x,y),pos(X,Y)],fill=c,width=round(w*S))
def rect(x,y,X,Y,c):
    d.rectangle([pos(x,Y),pos(X,y)],fill=c)
def finish(name):
    a=np.array(im).astype(float)
    n=np.random.default_rng(7).normal(0,4,(*a.shape[:2],1))
    Image.fromarray(np.clip(a+n,0,255).astype('uint8')).resize((2048,944),Image.Resampling.LANCZOS).save(name+'.png')

im=Image.new('RGB',(360*S,166*S),'#464f4e')
d=ImageDraw.Draw(im)
for _ in range(900):
    x=rng.uniform(-180,180)
    y=rng.choice([-1,1])*(83-rng.expovariate(.42))
    line(x,y,x+rng.random()*2,y+.3,rng.choice(['#252c2b','#939385']),.3)
for x in [-128,-77,-26,35]:
    for i in range(190):
        import math
        a=rng.random()*6.28
        r=(24 if x==35 else 16)+rng.gauss(0,2.2)
        X,Y=x+math.sin(a)*r,-33+math.cos(a)*r
        line(X,Y,X+math.cos(a)*rng.random()*2,Y-math.sin(a),rng.choice(['#39403f','#606663']),.25)
    for i in range(25 if x==35 else 11):
        a=math.radians(-135+i*(11.25 if x==35 else 27))
        r=26 if x==35 else 18
        t=r+(4 if i%5==0 else 2)
        line(x+math.sin(a)*r,-33+math.cos(a)*r,x+math.sin(a)*t,-33+math.cos(a)*t,w=.8)
for x,s in zip([-128,-77,-26,35],['AF GAIN','SQUELCH','MODE','TUNING']):
    label(x,-67 if x!=35 else -75,s,7)
label(-119,66,'HELIX',15)
line(-90,60,-90,72,gold,1)
label(-36,66,'HF   /   BASE  07',9)
label(42,66,'RX - 14',7)
rect(85,-71,149,-53,'#c4b897')
label(117,-62,'STA 07-216',9,ink)
line(75,-72,75,72,'#89918b')
label(117,66,'FIELD  SERIES',7)
rect(-148,10,60,52,'#1d231e')
label(-82,31,'14.235',32,'#ffc36a')
label(-10,27,'MHz',10,gold)
label(31,42,'USB    RX',7,gold)
for i in range(13):
    rect(11+i*3,21,13+i*3,23+i*.85,gold if i<9 else '#69502e')
for i in range(56):
    line(-140+i*2.4,14,-140+i*2.4,18 if i%5==0 else 16,gold,.65)
finish('fascia')
im=Image.new('RGB',(360*S,166*S),'#7c8266')
d=ImageDraw.Draw(im)
for _ in range(1000):
    x=rng.uniform(-180,180)
    y=rng.choice([-1,1])*(80-rng.expovariate(.25))
    line(x,y,x+rng.random()*4,y+.25,rng.choice(['#454840','#afaf94']),.35)
finish('enamel')
