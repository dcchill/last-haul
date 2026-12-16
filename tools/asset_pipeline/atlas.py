"""Offline abrasion over an existing opaque GLB atlas. Original inputs stay read-only."""
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter

import geometry
from core import CFG, check
from materials import mix, parameters, saturate, save_maps, scores, validate


def raster(asset):
    n = asset['size']
    surfaces = []
    _,geo = geometry.inspect(asset,surfaces)
    layers = {k:Image.new('L',(n,n)) for k in ('metal','polymer','edges')}
    brush = ImageDraw.Draw(layers['edges'])
    for info,(tri,uv) in zip(geo['uv'],surfaces):
        draw = ImageDraw.Draw(layers[asset['substrates'][info['slot']]])
        keep = abs(np.linalg.det(uv[:,1:]-uv[:,0:1])) >= 1e-10
        for triangle in uv[keep]:
            draw.polygon((triangle*n).flatten().tolist(),fill=255)
        for bend,pair in geometry.bends(tri):
            if bend<.20:
                continue
            for face,start,end in pair:
                if keep[face]:
                    brush.line((uv[face,[start,end]]*n).flatten().tolist(),
                               fill=min(255,int(340*bend)),width=max(1,round(3*n/2048)))
    return [gaussian_filter(np.asarray(im,dtype='f')/255,.65) for im in layers.values()]


def read_rgb(path,n):
    with Image.open(path) as im:
        check(im.format=='PNG' and im.size==(n,n) and im.mode=='RGB','E_ATLAS format '+path.name)
        return np.asarray(im)


def relief(normal,height):
    dy,dx = np.gradient(height)
    v = normal*2-1
    check(np.max(abs(np.linalg.norm(v,axis=2)-1))<.08,
          'E_ATLAS invalid source normals')
    v[:,:,0] -= dx
    v[:,:,1] += dy
    v[:,:,2] = np.maximum(v[:,:,2],1/255)
    v /= np.maximum(np.linalg.norm(v,axis=2,keepdims=True),.001)
    return .5+.5*v


def verify(folder,j,path=None):
    path = path or folder/'maps'
    n = j['asset']['size']
    stats = validate(path,n,tile=False)
    original = read_rgb(folder/'input'/j['geometry']['atlas']['orm'],n)
    check(np.array_equal(read_rgb(path/'orm.png',n)[:,:,0],original[:,:,0]),'E_ATLAS authored AO changed')
    return stats


def generate(folder,j,grain):
    asset = j['asset']
    n = asset['size']
    rng = np.random.default_rng(asset['seed'])
    p = parameters(asset['controls'])
    age = min(1.,CFG['history'][asset['history']]*CFG['maintenance'][asset['faction']])
    dust,wet,_,_ = CFG['exposure'][asset['environment']]
    def noise(freq):
        a = rng.standard_normal((freq,freq),dtype='f')
        return np.asarray(Image.fromarray(a).resize((n,n),Image.Resampling.BICUBIC))
    def load(name):
        return read_rgb(folder/'input'/j['geometry']['atlas'][name],n).astype('f')/255

    color,orm,normal = load('basecolor'),load('orm'),load('normal')
    ao,rough,metal = orm.transpose(2,0,1)
    alloy,plastic,ridges = raster(asset)
    active = saturate(alloy+plastic)
    # A shared boundary can scuff, but never promote polymer to exposed metal.
    material = alloy*(plastic<.01)
    grey = color.mean(2)
    rim = saturate((grey-gaussian_filter(grey,max(.6,n/410)))*5.8+(metal-.34)*1.1)
    edge = saturate(.81*rim+.76*gaussian_filter(rim,1.8))
    fleck,micro,cloud = noise(min(n,470)),noise(n),noise(34)
    breakup = .43*noise(123)+.30*fleck+.25*micro
    if grain:
        with Image.open(grain) as im:
            pattern = np.asarray(im.convert('L').resize((n,n)),dtype='f')
        breakup += .24*(pattern-pattern.mean())/max(1.,pattern.std())
    # Protect saturated transfers from abrasion. Leave sheltered faces quiet.
    mask = active*(1-saturate((np.ptp(color,axis=2)-.082)*9))
    exposed = saturate((ao-.32)*1.55)*mask
    abrasion = saturate(.47+.26*cloud+.47*breakup+.32*edge)
    score = scores(n,rng,p)*exposed*saturate(.19+.83*abrasion+.25*breakup)*age
    chips = saturate((edge*.83+.87*ridges+.32*breakup+.07*cloud-.55)*2.9)*exposed
    chips *= saturate(.68+.23*abrasion+.35*breakup)*age*p['edge']
    if asset['id']=='ak47_finish':
        # The supplied steel is already highly metallic, even across flat panels.
        chips *= .12+.88*saturate(ridges*1.4+(grey-gaussian_filter(grey,5))*10)
    wear = (chips+score*1.08)/(p['coverage']*p['thickness'])
    loss = saturate(wear)*material
    chalk = saturate(.30*chips+score*.85)*(1-material)
    soil = saturate((.90-ao)*.73+.045*breakup-.04)*(.55+.25*abrasion)
    soil = saturate(soil*mask*age*p['grime']*(.62+dust))
    tint = color*(p['tint']+age*(.047*cloud+.068*breakup+.041*micro))[...,None]
    tint += (age*exposed*(.015+.044*abrasion)+chalk*.26)[...,None]
    tint = mix(tint,np.array([.78,.805,.83],dtype='f'),loss[...,None])
    tint = mix(tint,np.array([.36,.274,.191],dtype='f'),soil[...,None]*.45)
    tint = mix(color,tint,mask[...,None])
    response = rough+p['roughness_offset']+.49*p['variance']*breakup*age+.12*soil
    response -= (.095+.08*wet)*age*abrasion*exposed+.14*score+.09*loss
    rough = mix(rough,np.clip(response,.19,.94),mask)
    metal = mix(metal,.79,loss)
    height = (-.105*score-.048*loss-.04*chalk+.004*micro*mask*age)*p['normal']
    if asset['id']=='ak47_finish':
        from ak_finish import furniture
        changed = furniture(asset,rng,p,noise,color,normal,ao,ridges,tint,rough,metal,height,score)
        mask = np.maximum(mask,changed)
    corrected = normal[:,:,2]<.5
    check(corrected.sum()<=asset.get('negative_normal_limit',0),'E_ATLAS review negative source normals')
    detail = relief(normal,height)
    keep = (mask==0)&~corrected&(abs(np.linalg.norm(normal*2-1,axis=2)-1)<.014)
    detail[keep] = normal[keep]
    maps = dict(basecolor=tint,normal=detail,roughness=rough,metallic=metal,ao=ao,
                height=.5+height,orm=np.stack((ao,rough,metal),2),wear=np.stack((loss,score,soil),2))
    save_maps(folder/'maps',n,maps,tile=False)
    j['validation']['atlas'] = dict(negative_normals=int(corrected.sum()),
        skipped_uv=j['geometry']['skipped_uv'],exposed_metal_pixels=int((loss>.5).sum()),
        scored_pixels=int((score>.1).sum()),ao_preserved=True)
