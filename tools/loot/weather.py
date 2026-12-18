"""Original wear textures for inventory props. Use existing studio arrays for sewing masks.
All distances are in millimetres. No mesh, palette, silhouette or item data is changed.
"""
from pathlib import Path
import json
import sys
import zlib

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter, maximum_filter, minimum_filter

DEST = Path('assets/loot/wear')
STAGE = Path('.tmp/loot_export')
AUDIT = Path('.tmp/loot_audit/inventory.json')
PITCH = .625  # 1024 pixels across 640 mm, matching the projection in loot.gdshader


def save(key, channels):
    DEST.mkdir(exist_ok=True, parents=True)
    file = DEST / (key+'.png')
    Image.fromarray((np.clip(channels,0,1)*255+.5).astype('uint8')).save(file)
    config = file.with_suffix('.png.import')
    if not config.exists():
        config.write_text('[remap]\nimporter="texture"\ntype="CompressedTexture2D"\n[params]\n'
                          'compress/mode=2\ncompress/high_quality=true\ncompress/normal_map=2\n'
                          'process/fix_alpha_border=false\nmipmaps/generate=true\ndetect_3d/compress_to=0\n')


def clouds(rng, n, sigma):
    field = gaussian_filter(rng.standard_normal((n,n),dtype=np.float32),sigma,mode='wrap')
    return (field-field.mean())/max(field.std(),1e-6)


def weather():
    """Repeatable broad tide marks, scuffed paint, splash fans and fine scoring."""
    n = 1024
    rng = np.random.default_rng(92194)
    broad = sum(clouds(rng,n,size)*amp for size,amp in [(54,.66),(18,.43),(7,.36),(2,.29),(.55,.21)])
    silt = clouds(rng,n,(28,5))*.27 + broad + clouds(rng,n,1.1)*.21
    # The broken drying line becomes a soft band after mip filtering.
    rings = np.exp(-((silt-.91)*8)**2)
    dust = np.clip((silt-.55)*.68,0,.87)+rings*.21
    pits = clouds(rng,n,6)*.45 + clouds(rng,n,1.6)*.67 + clouds(rng,n,.32)*.58
    scuffs = np.clip((pits+clouds(rng,n,29)*.66-1.16)*.87,0,1)
    cuts = Image.new('L',(n,n))
    drops = Image.new('L',(n,n))
    pen = ImageDraw.Draw(cuts)
    spray = ImageDraw.Draw(drops)
    for _ in range(210):
        start = rng.uniform(0,n,2)
        direction = rng.uniform(-np.pi,np.pi)
        u = np.array([np.cos(direction),np.sin(direction)])
        v = np.array([-u[1],u[0]])
        for _ in range(rng.integers(1,8)):
            a = start + u*rng.normal(0,13) + v*rng.normal(0,5)
            b = a+u*rng.uniform(6,82)+v*rng.normal(0,2.4)
            c = (a+b)*.5 + v*rng.normal(0,.8)
            value = int(rng.uniform(79,254))
            width = int(rng.choice([1,1,1,2]))
            for shift in [(0,0),(-n,0),(n,0),(0,n),(0,-n)]:
                pen.line([tuple(q+shift) for q in [a,c,b]],value,width)
        for _ in range(55):
            x,y = (start + u*rng.normal(0,20)+v*rng.normal(0,7))%n
            rad = min(6,.4+rng.exponential(.85))
            spray.ellipse((x-rad,y-rad,x+rad,y+rad),int(rng.uniform(65,255)))
    powder = np.asarray(drops)/255.
    dust = np.maximum(dust,powder)
    scars = np.asarray(cuts)/255. * np.clip(.65+pits*.32,.09,1)
    save('patina',np.stack([.5+broad*.212,dust,scuffs,scars],axis=-1))
    # Weft and warp lock together. Puckers, fine nap and twill have distinct frequencies.
    y,x = np.indices((n,n),dtype=np.float32)*(np.pi*2/n)
    warp = x*112+.35*clouds(rng,n,13)
    fill = y*102+.33*clouds(rng,n,18)
    twill = np.cos(2*warp)*.21+np.cos(2*fill)*.19+np.cos(warp+fill)*.35
    canvas = np.cos(warp)*np.cos(fill)+.24*np.cos(2*warp)+.28*np.cos(2*fill)
    creases = clouds(rng,n,(7,37))*.62 + clouds(rng,n,(3,22))*.22
    pores = clouds(rng,n,.55)
    save('fibre',np.stack([.5+.30*twill+.095*pores, .5+.26*canvas+.083*pores,
                           .5+creases*.24+pores*.07, .5+.18*clouds(rng,n,1.65)+.1*pores],axis=-1))


def raster(key):
    """Orthographic depth from both sides. Preserve the exact source folds and tapers."""
    data = (STAGE/(key+'.bin')).read_bytes()
    count, length = np.frombuffer(data,'<u4',2).astype(int)
    vertices = np.frombuffer(data,'<f4',count*3,8).reshape(-1,3)*1000.
    triangles = np.frombuffer(data,'<i4',length,len(data)-4*length).reshape(-1,3)
    n = 512 if max(abs(vertices[:,0]).max()*2,vertices[:,1].max()+20)<320 else 1024
    vertices[:,0] = vertices[:,0]/PITCH+n/2-.5
    vertices[:,1] = (vertices[:,1]+10)/PITCH-.5
    points = vertices[triangles]
    lo = np.ceil(points[:,:,:2].min(1)).astype(int).clip(0,n-1)
    hi = np.floor(points[:,:,:2].max(1)).astype(int).clip(0,n-1)
    sizes = hi-lo+1
    area = sizes.prod(1)
    a,b,c = points.transpose(1,2,0)
    u,v = b-a,c-a
    det = u[0]*v[1]-u[1]*v[0]
    area[np.abs(det)<1e-6] = 0
    ends = np.cumsum(area)
    starts = ends-area
    front = np.full(n*n,-500,dtype=np.float32)
    back = front.copy()
    for j in range(0,ends[-1],400000):
        seq = np.arange(j,min(j+400000,ends[-1]))
        tri = ends.searchsorted(seq,side='right')
        dy,dx = np.divmod(seq-starts[tri],sizes[tri,0])
        x = lo[tri,0]+dx
        y = lo[tri,1]+dy
        dx,dy = x-a[0,tri],y-a[1,tri]
        s = (dx*v[1,tri]-dy*v[0,tri])/det[tri]
        t = (dy*u[0,tri]-dx*u[1,tri])/det[tri]
        keep = (s>=-1e-5)&(t>=-1e-5)&(s+t<=1.00001)
        px = (y*n+x)[keep]
        z = (a[2,tri]+u[2,tri]*s+v[2,tri]*t)[keep]
        np.maximum.at(front,px,z)
        np.maximum.at(back,px,-z)
    return front.reshape(n,n),back.reshape(n,n)


def panel(key,z,side):
    """Shell relief, stitched binding, seam puckers and recess dirt on the visible layers."""
    n = len(z)
    rng = np.random.default_rng(zlib.crc32(key.encode())+side)
    y,x = np.indices(z.shape,dtype=np.float32)
    x = (x+.5-n/2)*PITCH
    y = (y+.5)*PITCH-10
    occupied = z>-499
    # Locate panel boundaries from depth steps. Keep stitches on the raised side.
    leading = z-minimum_filter(z,3)>2.8
    inset = maximum_filter(z,3)-z>2.8
    dist = distance_transform_edt(~leading)*PITCH
    gap = distance_transform_edt(~inset)*PITCH
    cavity = np.exp(-gap/4.2)
    rub = np.exp(-dist/3.3)
    # A double seam around the armor insert, vertical rows over the belt.
    lines = Image.new('L',(n,n))
    draw = ImageDraw.Draw(lines)
    def line(coords):
        draw.line([(int(xx/PITCH+n*.5),int((yy+10)/PITCH)) for xx,yy in coords],255,2)
    def box(cx,cy,w,h,cross=False):
        a,b,c,d=cx-w/2,cy-h/2,cx+w/2,cy+h/2
        line([(a,b),(a,d),(c,d),(c,b),(a,b)])
        if cross:
            line([(a,b),(c,d)])
            line([(a,d),(c,b)])
    finish = np.zeros_like(z)
    if key.startswith('armor'):
        for sign in [-1,1]:
            line([(sign*119,83),(sign*119,216),(sign*90,292),(sign*90,312)])
            line([(sign*140,12),(sign*130,68)])
            box(sign*100,365,34,39,True)
            line([(sign*124,350),(sign*124,386)])
            line([(sign*76,350),(sign*76,386)])
            line([(sign*126,73),(sign*126,237),(sign*103,298)])
            if key=='armor_soft':
                line([(sign*53,96),(sign*69,213),(sign*100,271)])
                line([(sign*14,96),(sign*19,226),(sign*50,268)])
                line([(sign*3,79),(sign*110,79),(sign*110,220)])
            else:
                for j in range(5):
                    line([(sign*3,90+j*34),(sign*101,90+j*34)])
                    line([(sign*3,80+j*34),(sign*101,80+j*34)])
        # Faded loop pile and perimeter stitching along the top of the chest.
        yc = 265 if key=='armor_plate' else 279
        wide = 154 if key=='armor_plate' else 127
        box(0,yc,wide,40)
        box(0,yc,wide+9,49)
        pile = (np.abs(x)<wide*.5+3)&(np.abs(y-yc)<23)
        finish[pile] = (-.135+.085*rng.standard_normal(pile.sum())+.052*np.cos(y[pile]*2.6))
        bar = np.abs(y-56)<19
        finish[bar] -= .074+.046*np.cos(y[bar]*2)
        for xx in range(-120,121,40):
            line([(xx,37),(xx,62)])
        line([(-132,38),(132,38)])
        line([(-132,69),(132,69)])
    elif key=='rig_chest' and not side:
        for j in range(-2,3):
            box(77*j,146,54,27,True)
            for s in [-1,1]:
                line([(77*j+28*s,28),(77*j+28*s,119)])
    elif key=='cloth_gloves':
        for sign in (-1,1):
            line([(sign*35,96),(sign*52,83),(sign*96,93)])
            line([(sign*40,88),(sign*53,76),(sign*93,85)])
            for j in range(4):
                xx=sign*(20+j*24)
                line([(xx,140),(xx+sign*15,142)])
    elif key.startswith('cloth_') and key not in ('cloth_gloves','cloth_beanie','cloth_sunhat'):
        line([(-127,19),(127,19)])
        for sign in [-1,1]:
            if not side:
                line([(sign*12,41),(sign*12,322)])
                if key in ('cloth_issue_jacket','cloth_issue_shirt','cloth_parka') and (sign<0 or key!='cloth_issue_shirt'):
                    box(sign*76,256,74,19)
                    line([(sign*40,236),(sign*40,185),(sign*108,185)])
                line([(sign*141,137),(sign*184,260),(sign*206,325)])
                if key in ('cloth_fleece','cloth_rainshell','cloth_parka','cloth_issue_jacket'):
                    line([(sign*48,53),(sign*92,112)])
                    line([(sign*54,49),(sign*98,108)])
            else:
                line([(sign*109,44),(sign*97,212),(sign*112,268),(sign*132,324)])
        if side:
            line([(-122,298),(-47,282),(47,282),(122,298)])
    sew = dist-4.1
    if lines.getbbox():
        seam = distance_transform_edt(np.asarray(lines)==0)*PITCH
        sew = np.minimum(abs(sew),seam)
    # Stitches come apart into individual thread segments at close distance.
    warp = clouds(rng,n,5)
    fine = clouds(rng,n,.85)
    sew = np.abs(sew+.14*warp)
    turns = 2*np.pi*((x+.82*y)/5.6+.032*warp)
    binding = np.exp(-.5*(sew/1.63)**2)
    thread = np.exp(-.5*(sew/.59)**2)*np.clip(np.cos(turns)*1.25+.79,0,1)
    halo = np.exp(-sew/4.6)
    grain = clouds(rng,n,(4,21))
    tuck = clouds(rng,n,(11,47))+.35*grain+.21*warp
    folds = np.exp(-((tuck-.2)*2.55)**2)
    strength = .78 if key.startswith('cloth_') else .42
    fold = strength*(.19*tuck-.5*folds)*(.33+.67*np.exp(-dist/28))
    value = .5-.405*binding+.81*thread-.275*cavity+.19*rub+.41*fold+finish
    height = .5-.27*halo-.24*binding+.5*thread+.4*fold+halo*grain*.067+finish*.47
    wear = np.clip(.69*cavity+.45*rub+.13*halo+.06* fine,0,1)
    # The alpha channel holds distance from the item centre in object space.
    data = np.stack([value,height,wear,.5+z/640],axis=-1)
    data[~occupied] = [.5,.5,0,0]
    return data


def make(keys=()):
    rows = json.loads(AUDIT.read_text(encoding='utf8'))
    if not rows or any('sewn' not in row for row in rows.values()):
        raise ValueError('Refresh the item list with res://tools/loot/review.tscn -- audit')
    for key in keys or sorted(rows):
        if rows[key]['sewn']:
            cut = rows[key]['category'] in ('armor','rig')
            for part in ([key,key+'_bare'] if cut else [key]):
                if cut:
                    from jcc_sewing import bake
                    save(part,bake(part))
                else:
                    sides = [panel(part,z,i) for i,z in enumerate(raster(part))]
                    save(part,np.vstack(sides))
                print('Sewing map',part,flush=True)


if __name__=='__main__':
    if not sys.argv[1:]:
        weather()
    make(sys.argv[1:])
