"""Build the River Bend foliage atlas from the approved LeafSet005 source.

Run from project root with python tools/maps/badlands/bend_flora.py /outside/cache
and import in Godot using the committed settings. The sibling Woodlands tool
owns the source URL, validation digest, channel unpacking and edge dilation.
"""
from math import cos, sin, pi
from pathlib import Path
from random import Random
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'woodlands'))
from canopy_scans import border, read_set, specimen

OUT = Path(__file__).resolve().parents[3] / 'assets/terrain/river_bend'
PAPER = [(124, 131, 88), (128, 128, 255), (255, 191, 0)]
# Colour gains for new willow shoots, glaucous sage, saltbush and rabbitbrush.
GAIN = [[1., 1.03, .82], [1.39, 1.21, 1.58], [1.53, 1.27, 1.56], [1.26, 1.04, .95]]


def grow(p, a, length):
    return p[0] - length*sin(a), p[1] - length*cos(a)


class Shoot:
    def __init__(self, plant, variant, sources):
        self.layers = [Image.new('RGBA', (512, 512), (*c, 0)) for c in PAPER]
        self.pens = [ImageDraw.Draw(t) for t in self.layers]
        self.rand = Random(5181 + plant * 407 + variant)
        self.sources = sources
        self.plant = plant
        self.u = self.rand.uniform

    def stem(self, a, b, width, green=False):
        colour = (132, 131, 84) if green else (107, 80, 57)
        for pen, rgb in zip(self.pens, [colour, (123, 141, 252), (218, 204, 0)]):
            pen.line([a, b], fill=(*rgb, 255), width=width)

    def blade(self, p, a, length):
        src, ox, oy = self.rand.choice(self.sources)
        width = round(length * [0.194, 0.267, 0.584, 0.139][self.plant]*self.u(.55, 1.19))
        h, w = int(length), max(width, 2)
        # Rotate both the petiole and tangent-space relief with the blade.
        dx = w * (.5 - ox/src[0].width)
        dy = h * (.5 - oy/src[0].height)
        x, y = p[0] + cos(a)*dx + sin(a)*dy, p[1] - sin(a)*dx + cos(a)*dy
        tint, turn = self.u(.73, 1.22), self.u(-.53, .53)
        for channel, (layer, source) in enumerate(zip(self.layers, src)):
            raw = np.asarray(source.resize((w,h), Image.Resampling.BILINEAR)).astype(np.float32)
            rgb = raw[:,:,:3]
            if channel == 0:
                rgb *= tint
            if channel == 1:
                v = rgb - 128
                u = v[:,:,0].copy() + turn*128
                t = v[:,:,1].copy()
                v[:,:,0] = u*cos(a) - t*sin(a)
                v[:,:,1] = u*sin(a) + t*cos(a)
                rgb[:] = 128 + v*(127/np.maximum(np.linalg.norm(v,axis=2,keepdims=True),.01))
            img = Image.fromarray(raw.clip(0,255).astype('uint8')).rotate(a*180/pi,expand=True,
                                                                       resample=Image.Resampling.BILINEAR)
            layer.alpha_composite(img, (round(x-img.width*.5),round(y-img.height*.5)))

    def bud(self, p):
        for i in range(17):
            a,b = grow(p, i*2.4, self.u(1,11))
            pigment = self.rand.choice([(198,149,49),(185,137,46),(218,177,64),(238,203,95)])
            for pen,rgb in zip(self.pens,[pigment,(171,157,230),(239,191,0)]):
                pen.ellipse((a-2,b-4,a+2,b+2),fill=(*rgb,255))

    def build(self):
        # The woody base supports thin erect shoots on sage, a spreading
        # saltbush branch or bowed secondary leaders carrying long willow leaves.
        k = self.plant
        canes = [1,5,2,4][k]
        for stem in range(canes):
            reach = self.u(370,410) if stem == 0 else self.u(271,389)
            root = (256,509)
            slope = .067 if stem == 0 else (-1)**stem * (.24+.25*(stem//3))
            for j in range(12):
                tilt = slope + self.u(-.16,.16)
                start = grow(root,tilt,reach/12)
                self.stem(root,start,max(2,6-j//3),j>7)
                root = start
                if j < 2:
                    continue
                side = (-1)**(j+stem)
                angle = side*self.u(.56,1.16) + tilt*.56
                out = [174,62,111,78][k]*self.u(.77,1.09)*(1.-max(j-6,0)*.095)
                n = [8,4,5,5][k]
                tip = root
                for z in range(n):
                    # Hold the branch in the atlas gutter even for a leaning cane.
                    if tip[0]<70 or tip[0]>442 or tip[1]<68:
                        break
                    end = grow(tip, angle, out/n)
                    self.stem(tip,end,3 if z==0 else 2,True)
                    tip = end
                    if z or k!=0:
                        self.blade(tip, angle+(-1)**z*self.u(.47,1.31),
                                   self.u(.72,1.12)*[76,33,43,49][k])
                    angle *= .88
                self.blade(tip,angle,self.u(.82,1.2)*[63,33,37,38][k])
                if k==3 and j>7 and self.rand.random()<.66:
                    self.bud(tip)
                if k!=0:
                    self.blade(root, tilt-side*.51, self.u(21,48))
        return self.layers


def surface(index):
    # Unwrapped pear pads, folded yucca and sedge blades and bare rush stems.
    y,x = np.mgrid[:512,:512]/512.
    rng = np.random.default_rng(904+index)
    def grain(w,h):
        base = Image.fromarray(rng.normal(size=(h,w)).astype('float32'))
        return np.asarray(base.resize((512,512),Image.Resampling.BICUBIC))
    noise = grain(512,512)
    if index==0:
        # Slight dimple around the staggered raised thorn beds.
        rows=10*y
        dx=(7*x+.5*np.floor(rows))%1-.5
        dy=rows%1-.5
        dist=np.hypot(dx,dy)
        hollow=np.exp(-dist**2/.038)
        tuft=np.exp(-dist**2/.005)
        tip=np.exp(-dist**2/.00088)
        relief=tuft*.65-hollow*.16+noise*.009+.09*grain(12,25)
        tone=.86+noise*.028+.06*grain(42,63)-.39*hollow+.81*tuft+.25*tip
        colour=tone[:,:,None]*[151,164,108]+tuft[:,:,None]*[102,49,37]
        rough=.60+.32*hollow+.064*noise
    else:
        # Ridged waxy cuticle, sun-bleached margins and isolated dry splits.
        fibres=grain(107,4)
        edge=np.clip((abs(x-.5)-.415)*15,0,1)
        spine=np.exp(-(x-.5)**2/.00051)
        relief=fibres*.032+edge*.071+spine*.11+noise*.011
        tone=.91+.052*fibres+.039*grain(24,7)+.029*noise
        colour=tone[:,:,None]*[141,158,101]+edge[:,:,None]*[67,36,22]+spine[:,:,None]*[18,23,7]
        rough=.58+.05*fibres+.14*edge
    dy,dx=np.gradient(relief)
    normal=np.dstack((-dx*4,dy*4,np.ones_like(x)))
    normal=128+127*normal/np.linalg.norm(normal,axis=2,keepdims=True)
    arm=np.dstack((np.minimum(1,.91+relief*.36),rough,np.zeros_like(x)))*255
    return [Image.fromarray(a.clip(0,255).astype('uint8')).convert("RGBA") for a in (colour,normal,arm)]


def bake(cache):
    cache.mkdir(parents=True,exist_ok=True)
    OUT.mkdir(parents=True,exist_ok=True)
    source=read_set(cache,'005')
    maps=[Image.new("RGBA",(2048,2048)) for _ in PAPER]
    for row,gain in enumerate(GAIN):
        bank=[specimen(source,(443,32,702,414),(586,409),gain),
              specimen(source,(755,16,1023,434),(896,428),gain)]
        for column in range(4):
            sprig = Shoot(row,column,bank).build() if column < 3 else surface(row)
            for dest,part in zip(maps,sprig):
                dest.paste(part,(column*512,row*512))
    for tag,atlas in zip(['albedo.png','normal.jpg','orm.jpg'],maps):
        tex = border(atlas, 4)
        if not tag.endswith('.png'):
            tex=tex.convert('RGB')
        tex.save(OUT/('bend_foliage_'+tag), quality=94,subsampling=0)


if __name__=='__main__':
    bake(Path(sys.argv[1]))
