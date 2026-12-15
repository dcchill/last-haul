"""Shared tileable breakup for the inspection meshes. Run with desktop Python."""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

folder = Path("assets/weapons/attachments/shared_materials")
rng = np.random.default_rng(301)
N = 1024
def noise(s):
    a = gaussian_filter(rng.standard_normal((N,N)), s, mode="wrap")
    return a/a.std()

def save(name, data):
    Image.fromarray(np.clip(data,0,255).astype("uint8")).save(folder/("casting_"+name+".png"))

fine = noise(.68)
patch = noise(36)*.6+noise(8)*.38+noise(2)*.2
scuff = np.maximum(noise((.55,9))-2.15,0)
base = 217+patch*11+fine*7+scuff*34
save("color",np.stack([base,base,base-2],-1))
save("orm",np.stack([247+patch*6,209+fine*11-patch*13-scuff*36,235+patch*7],-1))
y,x = np.gradient(fine+scuff*1.6)
save("normal",np.stack([127-x*15,128+y*15,254-(x*x+y*y)],-1))
y,x = np.mgrid[:N,:N]*np.pi*2/N
grain = np.sin(41*y+3*np.cos(x*2+y)+2*np.sin(4*x)+noise(35)*2)
fiber = noise((1.4,34))*.08+grain*.035+patch*.069+fine*.023
Image.fromarray(np.clip((1+fiber[...,None])*[159,78,45],0,255).astype('uint8')).save(folder/"walnut.png")
