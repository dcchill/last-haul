"""Stage the supplied game handguard from read_fbx.py's NPZ using the AK PBR recipe."""
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt

import supplied
from exterior import Artwork, scene_nodes, write_glb

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'asset_pipeline'))
import atlas
import geometry
import jobs
from core import check, write
from materials import CONTRACT, validate


# Original pixel bounds and packed top-lefts. No scaling or tangent rotation.
ISLANDS = [
    (752,1227,577,380,12,12), (938,1761,359,287,620,12),
    (1302,1852,361,196,620,326), (954,255,554,153,12,420),
    (250,183,699,102,12,604), (711,0,120,102,12,740),
    (0,1317,121,120,172,740), (1868,1657,128,116,336,740),
]


def build(src, out):
    meshes = supplied.read_meshes(src)
    art = Artwork()
    for key in ('gp', 'g', 'p', 's'):
        family = 'resin' if key in ('gp', 'g') else 'steel'
        art.layers[key].append((family, meshes[key], key, 1))
    mask = Image.new('L', (1024,1024))
    draw = ImageDraw.Draw(mask)

    def surface(parts, family):
        pos, normal, uv, extra, tint, faces = supplied.surface(parts, family)
        if family == 'resin':
            source = uv * 2048
            assigned = np.zeros(len(uv), dtype=bool)
            for x,y,w,h,u,v in ISLANDS:
                hit = ((source >= [x,y]) & (source <= [x+w,y+h])).all(1)
                check(not assigned[hit].any(), 'Ambiguous furniture UV')
                assigned |= hit
                uv[hit] = (source[hit] + [u-x,v-y])/1024
            check(assigned.all(), 'Recheck furniture UVs against supplied FBX')
            for tri in uv[faces]:
                draw.polygon((tri*1024).ravel().tolist(),fill=255)
        return pos,normal,uv,extra,tint,faces

    asset = jobs.assets()['ak47_finish']
    asset['controls'].update(density=.98, scratch_mm=.52)
    _,geo = geometry.inspect(asset)
    job = dict(asset=asset, geometry=geo, validation={})
    # Fresh bake over the matching production atlas. Only export the resin islands.
    (out/'input').mkdir(parents=True,exist_ok=True)
    for name in geo['atlas'].values():
        (out/'input'/name).write_bytes((supplied.BASE/'ak47'/name).read_bytes())
    grain,job['pattern'] = jobs.material_maker()
    atlas.generate(out,job,grain)
    atlas.verify(out,job)
    palette = {'resin':('Scratched russet Bakelite','resin',(.84,.80,.76),1.),
               'steel':('Blued steel','steel',(1.,1.,1.),1.)}
    groups = {'LowerHandguard':['gp','s'], 'UpperHandguard':['g','p']}
    doc = scene_nodes(supplied.BASE/'attachments/ak47/wooden_handguard.glb')
    check({node['name'] for node in doc['nodes']}==set(groups), 'Unexpected node layout')
    # Use the existing host metal textures, retaining the stock attachment interface.
    write_glb(out/'wooden_handguard.glb', doc, art, groups, [0,0,165.6],
              palette, 'ak_resin', surface, trim_texture='../../ak47/ak47')
    packed = out/'packed'
    packed.mkdir(exist_ok=True)
    # UV 1.0 rasterizes onto the first gutter pixel. Only seed dilation with stored texels.
    covered = np.zeros((1024,1024),dtype=bool)
    for _,_,w,h,u,v in ISLANDS:
        covered[v:v+h,u:u+w] = True
    iy,ix = distance_transform_edt(~(covered & (np.asarray(mask)>0)), return_distances=False, return_indices=True)
    for key in CONTRACT:
        with Image.open(out/'maps'/(key+'.png')) as image:
            target = Image.new(image.mode, mask.size)
            for x,y,w,h,u,v in ISLANDS:
                target.paste(image.crop((x,y,x+w,y+h)), (u,v))
            data = np.asarray(target)[iy,ix]
            Image.fromarray(data).save(packed/(key+'.png'))
    job['packed'] = validate(packed,1024,tile=False)
    write(out/'bake.json',job)


if __name__=='__main__':
    source, stage = map(Path, sys.argv[1:])
    with np.load(source) as src:
        build(src,stage)
