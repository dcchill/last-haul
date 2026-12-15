"""Seamless 1 m dry straw. Draw bent, jointed stems into colour and relief together."""
from pathlib import Path
from random import Random
from math import sin, cos
import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[4]/"assets/terrain/cove"
SIZE = 768
rng = Random(73152)
rgb = Image.new("RGB",(SIZE,SIZE),(112,84,39))
height = Image.new("L",(SIZE,SIZE),30)
paint, relief = ImageDraw.Draw(rgb), ImageDraw.Draw(height)
for i in range(12600):
    x, y = rng.uniform(0,SIZE), rng.uniform(0,SIZE)
    length = rng.uniform(24,152)
    a = rng.gauss(0,0.40 if i%6 else 1.3)
    dx, dy = length*cos(a), length*sin(a)
    bend = rng.uniform(-0.09,0.09)
    w = rng.choice([2,2,3,3,4,5])
    tint = rng.uniform(0.63,1.09)
    c = (int(208*tint),int(rng.uniform(157,183)*tint),int(rng.uniform(79,115)*tint))
    h = rng.randint(88,198)
    # Periodic copies reach across the seam without a mirrored or blurred edge.
    for shift_x in ([0,-SIZE] if x>SIZE-180 else [0,SIZE] if x<180 else [0]):
        for shift_y in ([0,-SIZE] if y>SIZE-180 else [0,SIZE] if y<180 else [0]):
            u,v = x+shift_x,y+shift_y
            mid = (u+dx*0.57-dy*bend,v+dy*0.57+dx*bend)
            pts = [(u,v),mid,(u+dx,v+dy)]
            paint.line(pts,c,width=w)
            relief.line(pts,h,width=w)
            relief.line(pts,h+22,width=max(1,w-2))
            if i%5==0:
                paint.line([mid,pts[-1]],tuple(max(0,k-24) for k in c))
                relief.ellipse((mid[0]-2,mid[1]-2,mid[0]+2,mid[1]+2),h+32)

def save(values,layer,normal=False):
    path = OUT/("hay_"+layer+".png")
    Image.fromarray(np.clip(values,0,255).astype("uint8")).save(path)
    config = Path(str(path)+".import")
    if not config.exists():
        # Godot assigns its own resource UID and destinations at first import.
        params = (OUT/"endgrain.jpg.import").read_text().split("[params]")[1]
        if normal:
            params = params.replace("compress/normal_map=2","compress/normal_map=1")
        config.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]'+params)

z = np.asarray(height,dtype=np.float32)/255
du,dv = [(np.roll(z,1,k)-np.roll(z,-1,k))*0.85 for k in (1,0)]
normal = np.stack((du,-dv,np.ones_like(z)),axis=-1)
normal /= np.linalg.norm(normal,axis=-1,keepdims=True)
save(np.asarray(rgb),"albedo")
save(127.5+127.5*normal,"normal",True)
save(np.stack((191+64*z,247-33*z,np.zeros_like(z)),axis=-1),"orm")
