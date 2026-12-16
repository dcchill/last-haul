"""Local dielectric finishes for the two pieces sharing the supplied wood slot."""
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, map_coordinates, maximum_filter

import geometry
from core import check
from materials import mix, saturate, scores


def furniture(asset,rng,p,noise,color,normal,ao,ridges,tint,rough,metal,height,score):
    n = asset['size']
    surfaces = []
    _,geo = geometry.inspect(asset,surfaces)
    # Audited split model: one zero-area line on the body, no collapsed wood UVs.
    # Pin primitive order so a re-export cannot silently swap the two finishes.
    check(geo['source_sha256']=='efdc09947bdf5c2227317088bcb5e0b97278e9410bd77d91043f6a1949b2523b',
          'Recheck AK furniture islands after model change')

    def island(index):
        image = Image.new('L',(n,n))
        draw = ImageDraw.Draw(image)
        for tri in surfaces[index][1]:
            draw.polygon((tri*n).flatten().tolist(),fill=255)
        return np.asarray(image,dtype='f')/255

    front,stock = island(4),island(8)
    # Pad into existing warm gutters only, excluding the separate brown grip.
    warm = saturate((color[:,:,0]-color[:,:,2]-.025)*16)*(1-island(3))
    front = gaussian_filter(np.maximum(front,maximum_filter(front,7)*warm),.65)
    stock = gaussian_filter(np.maximum(stock,maximum_filter(stock,7)*warm),.65)*(1-front)
    y,x = np.indices((n,n),dtype='f')
    cloud,flake = noise(23),noise(370)
    contact = saturate(.42+.23*cloud+.23*flake+.55*ridges)*ao
    marks = saturate(scores(n,rng,dict(p,scratch_mm=.91,degrees=-27))*(.44+1.25*contact))
    score[:] = np.maximum(score,marks*(front+.35*stock))

    # Warp long pores along the stock, with shorter broken dark fibres.
    axis = y+.08*x+6*noise(6)+1.4*noise(18)
    fibres = map_coordinates(rng.standard_normal((n,96),dtype='f'),
                             [axis,x/29],order=1,mode='reflect')
    grain = .036*fibres+.023*np.sin(axis*.51+noise(12))-.054*saturate(-fibres-.6)
    wood = color*[1.12,1.12,1.04]+grain[...,None]*[1,.77,.48]
    wood += (contact*(.036+.072*ridges)+.15*marks)[...,None]
    tint[:] = mix(tint,wood,stock[...,None])
    rough[:] = mix(rough,.53-.14*contact-.56*grain+.12*marks,stock)
    height += stock*(.53*grain-.06*marks)*p['normal']

    # Dark russet resin, compressed flecks, glossy high spots and pale cuts.
    marble = .042*noise(63)+.022*flake+.033*cloud
    shade = .15*(color.mean(2)-.28)+marble+.046*contact-.19*(1-ao)
    resin = np.array([.36,.136,.071],dtype='f')+shade[...,None]*[1,.72,.54]
    resin += (.46*marks+.075*ridges*contact)[...,None]*[1,.86,.66]
    v = normal*2-1
    v[:,:,:2] *= (1-.78*front*saturate(v[:,:,2]))[...,None]
    normal[:] = .5+.5*v/np.linalg.norm(v,axis=2,keepdims=True)
    tint[:] = mix(tint,resin,front[...,None])
    rough[:] = mix(rough,.44-.17*contact+.28*marks+.022*flake,front)
    height += front*(.009*flake-.19*marks)*p['normal']
    metal *= 1-np.maximum(front,stock)
    return np.maximum(front,stock)
