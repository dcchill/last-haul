"""Export the smaller GeoWorld sheet as one offline, zoomable document."""
import base64
import io
from pathlib import Path

import numpy as np
from PIL import Image
import shapely as shp

from build import X0,Z0,X1,Z1,STEP,classify_map
from survey import GEO, SKY, PLAY, SOURCE
from layout import plan_layers, SITES, SPAWNS, STOPS, rect


def path(areas):
    pieces = []
    for obj in areas:
        for poly in shp.get_parts(shp.orient_polygons(obj.simplify(.47))):
            if poly.geom_type != "Polygon":
                continue
            for ring in [poly.exterior,*poly.interiors]:
                xy = np.rint(ring.coords).astype(int)[:-1]
                pieces.append("M"+" ".join(f"{x},{z}" for x,z in xy)+"Z")
    return "".join(pieces)


def main():
    folder = GEO/"generated_maps/badlands_ellis"
    folder.mkdir(exist_ok=True,parents=True)
    (folder/".gdignore").touch()
    y = np.load(SOURCE/'ellis.npz')['elevation']
    dz,dx = np.gradient(y,STEP)
    rough = np.random.default_rng(74).normal(0,.027,y.shape)
    light = np.clip(.87+dx*1.04+dz*1.15+rough,.31,1.25)
    rgb = np.clip(light[:,:,None]*np.array([212,176,131]),0,255).astype("u1")
    buf = io.BytesIO()
    Image.fromarray(rgb).save(buf,format="JPEG",quality=95)
    layers,_,_ = plan_layers(classify_map()[0])
    layers['buildings'] += [rect(520+u,-1820+v,139,7) for u in (-92,92) for v in range(-165,-20,16)]
    terrain = base64.b64encode(buf.getvalue()).decode()
    outer,play = path([SKY]),path([PLAY])
    lines = []
    for name,colour,width in [("wash","#508898",5),("water","#2d7388",2),("track","#bc805c",3),
                              ("road","#fff3d5",3),("concrete","#8c8a82",1),("buildings","#343b39",1)]:
        lines.append(f'<path id="{name}" d="{path(layers[name])}" fill="{colour}" stroke="{colour}" stroke-width="{width}"/>')
    labels = []
    for i,(name,x,z,_) in enumerate(SITES):
        w = len(name)*43+141
        labels.append(f'<g transform="translate({x},{z})"><path d="M0 -145V-221" stroke="#fff3c2" stroke-width="6"/><rect x="{-w/2}" y="-320" rx="18" width="{w}" height="107" fill="#18201ef2"/><text text-anchor="middle" font-size="66" font-weight="650" y="-245" fill="#fff4dd"><tspan fill="#f7b95a">{i+1:02} </tspan>{name.upper()}</text></g>')
    labels += [f'<path d="M{x} {z-36}l34 65h-68Z" fill="#68ffa9" stroke="#17332b" stroke-width="9"/>' for x,z,_ in SPAWNS]
    labels += [f'<circle cx="{x}" cy="{z}" r="15" fill="#ffce85" stroke="#563a2a" stroke-width="8"><title>{name}</title></circle>' for name,x,z in STOPS]
    html = Path(__file__).with_name("atlas.html").read_text(encoding="utf8")
    for key,txt in dict(LABELS="".join(labels),HILL=terrain,OUTER=outer,INNER=play,FEATURES="".join(lines),
                        RASTER=f'x="{X0-4}" y="{Z0-4}" width="{X1-X0+8}" height="{Z1-Z0+8}"').items():
        html = html.replace("@"+key+"@",txt)
    (folder/"index.html").write_text(html,encoding="utf8")
    print(folder/"index.html",len(html))


if __name__=="__main__":
    main()
