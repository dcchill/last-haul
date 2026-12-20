"""Export the smaller GeoWorld sheet as one offline, zoomable document."""
import base64
import io
from math import cos, sin, radians
from pathlib import Path

import numpy as np
from PIL import Image
import shapely as shp

from build import X0,Z0,X1,Z1,STEP,classify_map
from survey import GEO, SKY, PLAY, GRID, REPORT
from layout import plan_layers, SITES, SPAWNS, STOPS, EXITS, local, rect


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
    folder = GEO/"generated_maps/badlands_basin"
    folder.mkdir(exist_ok=True,parents=True)
    (folder/".gdignore").touch()
    y = np.load(GRID)['elevation']
    dz,dx = np.gradient(y,STEP)
    rough = np.random.default_rng(74).normal(0,.027,y.shape)
    light = np.clip(.87+dx*1.04+dz*1.15+rough,.31,1.25)
    rgb = np.clip(light[:,:,None]*np.array([212,176,131]),0,255).astype("u1")
    buf = io.BytesIO()
    Image.fromarray(rgb).save(buf,format="JPEG",quality=95)
    layers,_,_ = plan_layers(classify_map())
    layers['buildings'] += [rect(*local(5,u,v),139,7) for u in (-92,92) for v in range(-165,-20,16)]
    terrain = base64.b64encode(buf.getvalue()).decode()
    outer,play = path([SKY]),path([PLAY])
    lines = []
    for name,colour,width in [("wash","#948364",1),("water","#256588",2),("track","#915839",4),
                              ("road","#fff3d5",3),("concrete","#8c8a82",1),("buildings","#343b39",1)]:
        lines.append(f'<path id="{name}" d="{path(layers[name])}" fill="{colour}" stroke="{colour}" stroke-width="{width}"/>')
    # Original survey bands can be compared with the graded strip on the
    # plan. The overlay uses the same half-cell raster registration.
    bands = np.array([[69,141,140],[173,172,115],[176,107,60],[105,60,73],[64,43,73]],dtype="u1")
    height = io.BytesIO()
    Image.fromarray(bands[np.digitize(y,[1115,1140,1200,1400])]).save(height,format="PNG")
    relief = base64.b64encode(height.getvalue()).decode()
    labels = []
    for i,(name,x,z,_) in enumerate(SITES):
        w = len(name)*32+112
        labels.append(f'<g transform="translate({x},{z})"><path d="M0 -145V-221" stroke="#fff3c2" stroke-width="6"/><rect x="{-w/2}" y="-294" rx="12" width="{w}" height="73" fill="#18201ef2"/><text text-anchor="middle" font-size="49" font-weight="650" y="-245" fill="#fff4dd"><tspan fill="#f7b95a">{i+1:02} </tspan>{name.upper()}</text></g>')
    # Match LEFT.rotated(UP, yaw) in the zone.
    for (x,z,yaw),idx in zip(SPAWNS,[0,6,9,1],strict=True):
        sx,sz = x-10*cos(radians(yaw)),z+10*sin(radians(yaw))
        labels.append(f'<g><title>{SITES[idx][0]} insertion and return</title><path d="M{x} {z-36}l34 65h-68Z" fill="#68ffa9" stroke="#17332b" stroke-width="9"/><circle cx="{sx:.1f}" cy="{sz:.1f}" r="5" fill="black"/></g>')
    labels += [f'<circle cx="{x}" cy="{z}" r="15" fill="#ffce85" stroke="#563a2a" stroke-width="8"><title>{name}</title></circle>' for name,x,z in STOPS]
    labels += [f'<g transform="translate({x},{z})"><title>{name}</title><path d="M0 -34L34 0L0 34L-34 0Z" fill="#ed9076" stroke="#3d2622" stroke-width="7"/><text y="{-56 if key == "north_freight" else 78}" font-size="46" font-weight="600" text-anchor="middle" fill="white" stroke="#121d21" stroke-width="12" paint-order="stroke">{name}</text></g>' for key,name,x,z,_ in EXITS]
    lines += [f'<path d="M{v} -6000v12000 M-6000 {v}h12000" stroke="#0a243b" stroke-opacity=".32" stroke-width="1.6"/><text x="{v+6}" y="2180" font-size="42" fill="#192322">{v}</text><text x="-2300" y="{v}" font-size="42" fill="#192322">{v}</text>' for v in range(-2000,2001,500)]
    html = Path(__file__).with_name("atlas.html").read_text(encoding="utf8")
    for key,txt in dict(PLAY=f"{PLAY.area/1e6:.2f}",SKY=f"{(SKY.area-PLAY.area)/1e6:.2f}",LABELS="".join(labels),HILL=terrain,BANDS=relief,OUTER=outer,INNER=play,FEATURES="".join(lines),
                        RASTER=f'x="{X0-4}" y="{Z0-4}" width="{X1-X0+8}" height="{Z1-Z0+8}"').items():
        html = html.replace("@"+key+"@",txt)
    (folder/"index.html").write_text(html,encoding="utf8")
    (REPORT/"plan.html").write_text(html,encoding="utf8")
    print(folder/"index.html",len(html))


if __name__=="__main__":
    main()
