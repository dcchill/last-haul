"""Read raw chart samples in .godot/transport, before the display transform."""
from glob import glob
from pathlib import Path
import csv
import numpy as np
import OpenEXR
from PIL import Image

values={}
with open("chart.csv","w") as f:
    w=csv.writer(f,lineterminator="\n")
    w.writerow(["capture","sample","r","g","b","display_red"])
    for path in sorted(glob("[gc]_*.exr")):
        name=Path(path).stem
        pixels=OpenEXR.File(path).channels()["RGBA"].pixels[:,:,:3].astype(float)
        values[name]=pixels
        display=np.asarray(Image.open(name+".png"))
        for row,keys in enumerate(["emit02 emit18 emit50 emit100 emit200 sky","grey metal pane base rough normal","flush recess deep"]):
            for i,key in enumerate(keys.split()):
                y=48+96*row
                x=(48+96*i)*(2 if row==2 else 1)
                region=np.s_[y-10:y+10,x-10:x+10]
                w.writerow([name,key,*pixels[region].mean((0,1)).round(5),round(display[region][:,:,0].mean(),1)])
for i in [3,4,5]:
    for scope in ["sky","detail"]:
        a,b=[values[p+"_"+scope][104:184,96*i+8:96*i+88,:] for p in ["g","c"]]
        print(i,scope,np.abs(a-b).mean((0,1)),[round(float(np.corrcoef(a[:,:,0].flatten(),q[:,:,0].flatten())[0,1]),3) for q in (b,b[::-1],b[:,::-1],b[::-1,::-1])])
