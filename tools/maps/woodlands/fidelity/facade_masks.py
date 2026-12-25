"""Build four elevation weathering masks from the surveyed PUAS opening program.

The channels are vertical runoff, damp ground, coating loss and mineral salts.
All stains start at actual roof/wall boundaries or windows, rather than appearing
as repeated decals. Fine aggregate and substrate are the separate PBR scans.
"""
from hashlib import sha256
from pathlib import Path
import json
import math

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / 'assets/puas/woodlands/weather'
WIDTH, HEIGHT = 384, 256
SIDES = ('front', 'rear', 'east', 'west')


def noise(rng, width, height):
    values = rng.integers(0, 256, (height, width), dtype=np.uint8)
    im = Image.fromarray(values).resize((WIDTH, HEIGHT), Image.Resampling.BICUBIC)
    return np.asarray(im, dtype=np.float32) / 255.0


def build(plan):
    rng = np.random.default_rng(int(sha256(plan['id'].encode()).hexdigest()[:16], 16))
    rects = [row['rect'] for row in plan['volumes']]
    x0, z0 = min(v[0] for v in rects), min(v[1] for v in rects)
    x1, z1 = max(v[2] for v in rects), max(v[3] for v in rects)
    top = max(f['y'] + f['height'] for f in plan['floors']) + .65
    atlas = np.zeros((HEIGHT * 2, WIDTH * 2, 4), dtype=np.uint8)
    for index, side in enumerate(SIDES):
        lo, hi = (x0,x1) if index < 2 else (z0,z1)
        # Stored as a real elevation, left-right in physical metres, top at the first row.
        u, y = np.meshgrid(np.linspace(lo, hi, WIDTH), np.linspace(top, -.8, HEIGHT))
        coarse = noise(rng, max(4, int((hi-lo)*.55)), max(3, int(top*.65)))
        grain = noise(rng, max(8, int((hi-lo)*3)), max(6, int(top*3)))
        flakes = noise(rng, max(12, int((hi-lo)*8)), max(8, int(top*8)))
        runoff = np.zeros_like(u)
        salt = np.zeros_like(u)
        loss = np.zeros_like(u)
        for portal in plan['openings']:
            if portal['wall'] != side or 'exterior' not in (portal['a'],portal['b']):
                continue
            if portal['kind'] not in ('window','shopfront'):
                continue
            axis = portal['at'][0 if index < 2 else 2]
            sill = portal['at'][1]
            length = rng.uniform(.45, 2.8)
            if portal['kind'] == 'shopfront':
                length *= .54
            for edge in (-1, 1):
                if rng.random() < .2:
                    continue
                # Retained sill drip. The narrow path spreads beneath the wet corner.
                center = axis + edge * portal['width'] * .42
                dy = sill-y
                shape = np.exp(-((u-center+(coarse-.5)*.13)/(rng.uniform(.08,.18)+np.maximum(dy,0)*.03))**2)
                drip = shape*np.clip(dy/.12,0,1)*np.exp(-np.maximum(dy,0)/length)
                drip *= (dy >= 0)*(dy < length*3)*(grain*.45+.55)
                runoff = np.maximum(runoff, drip*rng.uniform(.42,1.0))
                halo = np.exp(-((u-center)/(length*.14+.1))**2) * np.exp(-((dy-.22)/.42)**2)
                salt = np.maximum(salt, halo * drip * rng.uniform(.4,.94))
                loss = np.maximum(loss, halo * rng.uniform(.4,.9))
        # Parapet and long wind-driven rain tracks follow actual wall height.
        columns = noise(rng, max(4, int((hi-lo)*.75)), 2)
        from_top = np.exp(-np.maximum(top-y,0)/(1.1+coarse*3.2))
        runoff = np.maximum(runoff, np.clip((columns-.55)*2.1,0,1)*from_top*(grain*.38+.62))
        # Raised basement splash and irregular capillary boundary below the first storey.
        depth = .2 + coarse*.9 + grain*.19
        damp = np.clip((depth-y)/(.37+coarse*.31),0,1) * (grain*.55+.45)
        salt = np.maximum(salt, np.exp(-((y-depth*.78)/.18)**2)*grain*.52*damp)
        # Remnant islands of damaged paint: contiguous areas with small fractured edges.
        loss = np.clip((coarse*.48+grain*.25+flakes*.12+runoff*.26+damp*.22+loss*.28-.53)*5.8,0,1)
        salt = np.clip(salt+(runoff*.23+damp*.32)*np.clip((flakes-.48)*2,0,1),0,1)
        # Color channels are linear masks, with the photographed surface detail separate.
        tile = np.stack((np.clip(runoff,0,1),damp,loss,salt),axis=-1)
        atlas[index//2*HEIGHT:(index//2+1)*HEIGHT,index%2*WIDTH:(index%2+1)*WIDTH] = np.rint(tile*255).astype(np.uint8)
    Image.fromarray(atlas,'RGBA').save(OUT/(plan['id']+'.png'))
    return {'bounds':[x0,z0,x1,z1], 'height':top, 'sha256':sha256((OUT/(plan['id']+'.png')).read_bytes()).hexdigest(), 'source_openings':sum('exterior' in (o['a'],o['b']) and o['kind'] in ('window','shopfront') for o in plan['openings'])}


if __name__=='__main__':
    OUT.mkdir(parents=True,exist_ok=True)
    data=json.loads((ROOT/'data/puas/woodlands/district.json').read_text())
    report={}
    for key in data['properties']:
        stem=ROOT/'assets/puas/downtown'/('east' if key.startswith('east_') else '')/(key+'.json')
        plan=json.loads(stem.read_text())
        report[key]=build(plan)
        report[key]["source_sha256"] = sha256(stem.read_bytes()).hexdigest()
    (OUT/'register.json').write_text(json.dumps(report,indent=2)+'\n')
    print(f'{len(report)} elevation atlases, {sum(v["source_openings"] for v in report.values())} exterior glazing openings')
