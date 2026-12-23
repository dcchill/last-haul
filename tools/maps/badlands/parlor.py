"""Bake worn seat fabric and leather into the River Bend glTF UVs.

Run with NumPy, Pillow and a directory containing the original Poly Haven
1K glTF downloads, one folder per model. Never rebake from the game maps.
"""
import json
from pathlib import Path
import sys
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[3]/'assets/terrain/bend/parlor'


def coordinates(src, name, size):
    """Rasterize local positions in metres for these two unskinned meshes."""
    doc = json.loads((src/(name+'.gltf')).read_bytes())
    buf = (src/doc['buffers'][0]['uri']).read_bytes()

    def read(i):
        a = doc['accessors'][i]
        view = doc['bufferViews'][a['bufferView']]
        offset = view.get('byteOffset',0)+a.get('byteOffset',0)
        cols = {'VEC2':2, 'VEC3':3, 'SCALAR':1}[a['type']]
        dtype = {5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']]
        return np.frombuffer(buf,dtype,a['count']*cols,offset).reshape(-1,cols)

    points = np.zeros((size,size,3),dtype='f')
    for node in doc['nodes']:
        for part in doc['meshes'][node['mesh']]['primitives']:
            vertices = read(part['attributes']['POSITION']) + node.get('translation',[0,0,0])
            uv = read(part['attributes']['TEXCOORD_0'])*size-.5
            for tri in read(part['indices']).reshape(-1,3):
                patch = uv[tri]
                left, top = np.maximum(0,np.ceil(patch.min(0)).astype(int))
                right, bottom = np.minimum(size,np.floor(patch.max(0)).astype(int)+1)
                (x,y),(bx,by),(cx,cy) = patch
                det = (bx-x)*(cy-y)-(by-y)*(cx-x)
                if abs(det)<1e-6 or left>=right or top>=bottom:
                    continue
                v,u = np.mgrid[top:bottom,left:right]
                b = ((u-x)*(cy-y)-(v-y)*(cx-x))/det
                c = ((v-y)*(bx-x)-(u-x)*(by-y))/det
                hit = (b>=0)&(c>=0)&(b+c<=1)
                p,q,r = vertices[tri]
                points[v[hit],u[hit]] = p+b[hit,None]*(q-p)+c[hit,None]*(r-p)
    return points.transpose(2,0,1)


def finish(cache, name, leather):
    src = cache/name
    if src.resolve()==(OUT/name).resolve():
        raise ValueError('Use the unmodified source glTF folder')
    files = [Path('textures')/f'{name}_{channel}_1k.jpg' for channel in ('diff','arm')]
    color,arm = [np.array(Image.open(src/file),dtype='f') for file in files]
    n = len(color)
    x,y,z = coordinates(src,name,n)
    rng = np.random.default_rng(212 if leather else 214)

    def noise(knots):
        grid = rng.standard_normal((knots,knots),dtype='f')
        return np.asarray(Image.fromarray(grid).resize((n,n),Image.Resampling.BICUBIC))

    # A favorite seat, rubbed front welt and two shoulder patches. Leave
    # the back, legs and timber molding alone. Occlusion protects the tufts.
    front = .329 if leather else .284
    pan = .389 if leather else .333
    hollow = np.exp(-((x+.35)/.24)**2)+.63*np.exp(-((x-.36)/.21)**2)
    cushion = np.exp(-((y-pan)/.072)**2)
    lip = np.exp(-((z-front)/.046)**2) * np.clip(1.3-abs(x),0,1)
    shoulder = np.exp(-((y-.551)/.155)**2-((z+.197)/.115)**2)
    wear = cushion*(hollow+.55*lip)+.61*shoulder*hollow
    cloud = .58*noise(9)+.37*noise(43)+.23*noise(135)
    grain = noise(n)
    exposed = np.clip(arm[:,:,0]/225,0,1)
    rub = np.clip(wear*(.82+.41*cloud+.12*grain),0,1)*exposed
    if leather:
        # Bring the near-black hide into the brown range from the barber's
        # chairs. Polish contact zones, keeping the button wells dark.
        hide = np.clip((arm[:,:,1]-70)/62,0,1)
        level = hide*exposed*(.54+.085*cloud+.04*grain+.41*rub)
        color += level[:,:,None]*[85,54,35]
        arm[:,:,1] -= hide*(38*rub+6*cloud)
    else:
        cloth = np.clip((color[:,:,1]-80)/40,0,1)
        fade = cloth*(37*rub+7*cloud+4*grain-30*(1-exposed))
        color += fade[:,:,None]
        arm[:,:,1] -= cloth*(23*rub+6*cloud+4*grain)
    for file, tex in zip(files,(color,arm)):
        Image.fromarray(tex.clip(0,255).astype('uint8')).save(OUT/name/file,quality=96,subsampling=0)


if __name__=='__main__':
    for key in ('Sofa_01','sofa_02'):
        finish(Path(sys.argv[1]),key,key=='sofa_02')
