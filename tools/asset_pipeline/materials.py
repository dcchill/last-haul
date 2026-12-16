"""Periodic surface synthesis. Images use top-left origin and linear data except sRGB base."""
import csv
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter, zoom
from core import CFG, HERE, STAGE, VERSION, check, digest, read, schema, sha, write

CONTRACT = {'basecolor':'sRGB', 'normal':'linear tangent +Y', 'roughness':'linear',
            'metallic':'linear', 'ao':'linear', 'orm':'linear AO roughness metallic',
            'wear':'linear chip contact grime', 'height':'linear offline'}
RUNTIME = ('basecolor','normal','orm')


def catalog():
    with (HERE/'recipes/library.csv').open() as file:
        rows = list(csv.DictReader(file))
    for row in rows:
        for k in ('roughness','metallic','tile_m','relief'):
            row[k] = float(row[k])
        schema('material', row)
    result = {r['id']:r for r in rows}
    check(len(result)==len(rows), 'E_DUPLICATE recipe')
    return result


def parameters(values):
    defaults = {k:v[0] for k,v in CFG['controls'].items()}
    for k,x in values.items():
        check(k in defaults and type(x) in (int,float) and
              CFG['controls'][k][1] <= x <= CFG['controls'][k][2], 'E_CONTROL '+k)
    return defaults | values


def saturate(x):
    return np.clip(x,0,1)


def mix(a,b,t):
    return a+(b-a)*t


def normal(height):
    dx = np.roll(height,1,1)-np.roll(height,-1,1)
    dy = np.roll(height,-1,0)-np.roll(height,1,0)
    v = np.stack([dx,dy,np.ones_like(dx)],2)
    return .5+.5*v/np.linalg.norm(v,axis=2,keepdims=True)


def scores(n, rng, p, metres=None):
    """Grouped hairlines and occasional deeper streaks at 2x resolution.

    Tile marks use metres and wrap. Atlas marks scale in UV space from the
    reviewed 2K reference because authored islands have variable density.
    """
    scale = n/2048
    tile = metres is not None
    count = min(850,350*metres) if tile else 9200
    canvas = Image.new('L',(2*n,2*n))
    pen = ImageDraw.Draw(canvas)
    for mark in range(round(count*p['density'])):
        x,y = rng.uniform(0,2*n,2)
        deep = mark%41==20
        length = np.clip(rng.lognormal(3.15,.83),3,190)
        if deep:
            length = rng.uniform(42,152)
        length *= scale if not tile else .001*n/metres
        length = min(length,.64*n)
        angle = math.radians(p['degrees'])+rng.normal(0,.32) if rng.random()<.58 else rng.uniform(0,math.pi)
        dx,dy = math.cos(angle),math.sin(angle)
        for j in range(1 if rng.random()<.89 else int(rng.integers(3,8))):
            s = rng.uniform(-.28,.28)*length
            w = rng.normal(0,5)*scale if j else 0
            a,b = x+s*dx-w*dy,y+s*dy+w*dx
            l = length*rng.uniform(.5,1.15)
            bend = rng.normal(0,.64)*scale
            ink = int(rng.uniform(90,250))
            width = int(rng.choice([1,2,3],p=[.77,.21,.02]))
            width *= p['scratch_mm']*(.002*n/metres if tile else scale/.38)
            ink = round(ink*min(1,width))
            # Duplicate only strokes that could intersect the opposite border.
            reach = l+width+abs(bend)+2
            def offsets(t):
                yield 0
                if tile and t<reach:
                    yield 2*n
                if tile and t+reach>=2*n:
                    yield -2*n
            for i in offsets(a):
                for k in offsets(b):
                    start = (a+i,b+k)
                    middle = (a+i+dx*l*.54,b+k+dy*l*.54+bend)
                    end = (a+i+dx*l,b+k+dy*l)
                    pen.line([start,middle,end],ink,width=max(1,round(width)))
                    if deep:
                        pen.line([start,middle],ink,width=max(1,round(2*width)))
    return np.asarray(canvas.resize((n,n),Image.Resampling.LANCZOS),dtype='f')/255


def scratches(n, rng, p, metres):
    canvas = Image.new('L',(n,n))
    draw = ImageDraw.Draw(canvas)
    for _ in range(int(p['density']*min(850,350*metres))):
        x,y = rng.uniform(0,n,2)
        angle = math.radians(p['degrees'] + rng.normal(0,23))
        length = min(.32, rng.lognormal(-4.4,.72)/metres)*n
        w = p['scratch_mm']*.001*rng.uniform(.4,1.8)*n/metres
        ink = int(255*min(1,w)*rng.uniform(.4,1))
        for i in (-n,0,n):
            for j in (-n,0,n):
                draw.line((x+i,y+j,x+i+length*math.cos(angle),y+j+length*math.sin(angle)),
                          ink,max(1,round(w)))
    return gaussian_filter(np.asarray(canvas,dtype='f')/255,.5,mode='wrap')


def generate(recipe, path, n=512, seed=71, environment='woodlands', faction='neutral',
             history='service', controls=None, grain=None, geometry=None):
    check(n in (64,128,256,512,1024,2048), 'E_RESOLUTION')
    p = parameters(controls or {})
    rng = np.random.default_rng(seed)
    def noise(w,h=None):
        h = h or w
        return zoom(rng.standard_normal((h,w),dtype='f'),(n/h,n/w),order=3,
                    mode='grid-wrap',grid_mode=True)
    r, f = recipe['id'],recipe['family']
    metres = recipe['tile_m']*p['scale']
    y,x = np.mgrid[:n,:n].astype('f')/n
    macro = noise(5)*.63 + noise(13)*.36
    mottling = noise(39)*.53+noise(83)*.27
    if grain:
        with Image.open(grain) as im:
            data = np.asarray(im.convert('L').resize((n,n)),dtype='f')
        check(data.std()>1,'E_MM blank grain')
        mottling += .28*(data-data.mean())/data.std()
    grain_px = rng.standard_normal((n,n),dtype='f')
    streaks = noise(64,5)
    dust,wet,oxide,frost = CFG['exposure'][environment]
    age = min(1,CFG['history'][history]*CFG['maintenance'][faction])
    edge = cavity = 0.
    contact = saturate(.33+.22*macro+.17*mottling)
    if geometry is not None:
        edge,cavity,contact = geometry
    if f in ('paint','aluminum','steel','brush','plastic','rubber'):
        # Keep the rest of the surface stable when tuning scratch density.
        marks = scores(n,np.random.default_rng([seed,1]),p,metres)
        rubbed = marks*saturate(.32+.68*contact+.31*edge-.83*cavity+.19*mottling)
    else:
        rubbed = scratches(n,rng,p,metres)
    tooth = .19*grain_px+.11*mottling
    fade = macro*.051+mottling*.039+grain_px*.014
    if f in ('plastic','rubber','paint','aluminum'):
        # Maintained shells show small sheen changes well before the dye fades.
        fade *= .19+.63*age
    if f in ('steel','brush','aluminum'):
        lines = noise(4,n)
        tooth += lines*(.29 if f=='brush' else .12)
        fade += lines*.025
    elif f in ('stone','concrete','cast','zinc','hide','plaster'):
        aggregate = noise(min(n, 105 if r=='gravel' else 208))
        pits = saturate((-aggregate-.98)*.85)
        tooth += aggregate*.21-pits*.43
        fade += aggregate*.053-pits*.08
        if f=='concrete':
            fade += streaks*.043 + saturate(macro-.66)*.12
            if r=='weathered':
                cracks = saturate(1-abs(macro+mottling*.16)*32)*saturate(streaks+.25)
                tooth -= cracks*.7
                fade -= cracks*.23
    elif f in ('weave','grip','rib'):
        count = min(n//5,round(metres*330))
        u,v = np.sin(2*np.pi*count*x),np.sin(2*np.pi*count*y)
        weave = u*v if f=='grip' else u*.4+v*.25+u*v*.4
        if f=='rib':
            weave = np.cos(2*np.pi*(12 if r=='corrugated' else 38)*x)
        if r=='ripstop':
            weave += (((x*12+.5)%1<.05)|((y*12+.5)%1<.05))*.67
        if r=='nylon':
            weave += v*.45
        tooth += weave*.68
        fade += weave*.07
    elif f=='wood':
        rings = np.sin(2*np.pi*26*y+macro*2.8+noise(4,22))
        fibre = noise(6,min(n,240))
        tooth += rings*.24+fibre*.23
        fade += rings*.098+fibre*.057
    elif f in ('tile','brick'):
        row = y*(12 if f=='brick' else 4)+.5
        u = x*4+.25+(np.floor(row)*.5 if f=='brick' else 0)
        joint = saturate(1-np.minimum(abs(u-np.rint(u)),abs(row-np.rint(row)))*31)
        tooth -= joint*1.6
        fade += joint*(.41 if f=='brick' else -.31)
    elif f=='rubber' and r=='rubber' and age>.75:
        tooth -= saturate(1-abs(streaks)*19)*saturate(macro)*.58
    elif f=='glass':
        fade *= .15
        tooth *= .48
    dirt = saturate((dust*(.2+.22*macro+.23*mottling)+cavity*.61)*age*p['grime'])
    damp = wet*saturate(.26+.26*streaks+.19*macro+cavity)
    polish = saturate(contact*.85+rubbed*.73)
    broken_edge = edge*saturate(.74+.23*mottling+.16*grain_px-.66*cavity)
    potential = saturate((.48*contact+broken_edge*p['edge']*.78+rubbed*1.28
                          +.18*mottling+.059*grain_px)*(.62+.49*contact))
    loss = saturate((potential*age/p['thickness']-.51*p['coverage'])*6)
    rough = recipe['roughness']+p['roughness_offset']+p['variance']*(mottling+tooth+macro*(.14 if f=='plastic' else .4))
    rough += dirt*.22-damp*.18-age*(.11*polish+.2*rubbed)
    metal = np.full_like(x,recipe['metallic'])
    rgb = np.array(list(bytes.fromhex(recipe['srgb'])),dtype='f')/255
    base = rgb*(p['tint']+fade+age*.085*contact-damp*.14)[...,None]
    if f in ('paint','aluminum'):
        if f=='paint':
            primer = saturate((potential*age/p['thickness']-.43*p['coverage'])*6)
            base = mix(base,np.array([.43,.38,.31],dtype='f'),primer[...,None])
            rough = mix(rough,.69,primer)
        aluminum = f=='aluminum' or r=='panel_paint'
        base = mix(base,.75 if aluminum else .59,loss[...,None])
        rough = mix(rough,.38,loss)
        metal = mix(metal,1,loss)
        tooth -= loss*.38
    elif f in ('plastic','weave','paper','rubber'):
        base += age*((.16 if f=='plastic' else .072)*rubbed+.033*polish)[...,None]
    if f in ('steel','cast','paint') and r!='panel_paint':
        rust = saturate((mottling+macro*.42-.63)*oxide*age*p['corrosion']*2.6)
        if f=='paint':
            rust *= loss
        base = mix(base,np.array([.46,.24,.12],dtype='f'),rust[...,None])
        rough = mix(rough,.87,rust)
        metal *= 1-rust
        tooth -= rust*.31
    settled = saturate(dirt+frost*saturate(macro-.45))
    base = mix(base,np.array([.39,.33,.25],dtype='f')+frost,settled[...,None]*.56)
    metal *= 1-settled
    height = (tooth-age*rubbed*.42)*recipe['relief']*p['normal']
    maps = dict(basecolor=base,normal=normal(height),roughness=np.clip(rough,.06,.98),
                metallic=metal,ao=np.ones_like(x),height=.5+height,
                wear=np.stack((potential,polish,dirt),2))
    maps['orm'] = np.stack([maps[k] for k in ('ao','roughness','metallic')],2)
    return save_maps(path,n,maps)


def save_maps(path,n,maps,*,tile=True):
    path.mkdir(parents=True, exist_ok=True)
    for k,a in maps.items():
        check(np.isfinite(a).all(),'E_DATA '+k)
        Image.fromarray(np.rint(saturate(a)*255).astype('uint8')).save(path/(k+'.png'),compress_level=2)
    return validate(path,n,tile=tile)


def validate(path,n,*,tile=True):
    stats = {}
    arrays = {}
    for name in CONTRACT:
        file = path/(name+'.png')
        with Image.open(file) as im:
            channels = 3 if name in (*RUNTIME,'wear') else 1
            check(im.format=='PNG' and im.size==(n,n) and im.mode==('RGB' if channels==3 else 'L'),
                  'E_FORMAT '+name)
            check(name=='basecolor' or not {'icc_profile','srgb','gamma'}.intersection(im.info),
                  'E_COLORSPACE '+name)
            a = arrays[name] = np.asarray(im)
            stats[name] = {'sha256':sha(file),'min':int(a.min()),'max':int(a.max()),
                           'std':round(float(a.std()),3)}
    for i,k in enumerate(('ao','roughness','metallic')):
        check(np.array_equal(arrays['orm'][:,:,i],arrays[k]),'E_PACK '+k)
    v = arrays['normal'].astype('f')/127.5-1
    check(v[:,:,2].min()>0 and np.max(abs(np.linalg.norm(v,axis=2)-1))<.014,'E_NORMAL')
    for k in (('basecolor','roughness') if tile else ()):
        a = arrays[k].astype('f')
        for axis in (0,1):
            seam = abs(np.take(a,0,axis)-np.take(a,-1,axis)).mean()
            check(seam < 6+4*abs(np.diff(a,axis=axis)).mean(),'E_BORDER '+k)
    return stats


def swatch(folder):
    # Fixed hemispherical swatch with a grazing reflection. Review aid, not a renderer.
    def sample(name):
        with Image.open(folder/(name+'.png')) as im:
            return np.asarray(im.resize((156,156)),dtype='f')/255
    y,x = np.mgrid[-78:78,-78:78]/74
    z = np.sqrt(saturate(1-x*x-y*y))
    v = np.stack((x,-y,z),2)+(sample('normal')*2-1)*[.65,.65,0]
    v /= np.maximum(.001,np.linalg.norm(v,axis=2,keepdims=True))
    color = sample('basecolor')**2.2
    rough,metal = sample('roughness'),sample('metallic')
    diffuse = saturate(v@[-.53,.66,.53])
    lobe = saturate(v@[-.33,.37,.868])**(2/(rough**3+.006))
    spec = mix(.04,color,metal[...,None])
    light = (.21+.87*diffuse)[...,None]*color*(1-.72*metal[...,None])
    light += spec*(.13+lobe*2.4)[...,None]
    light[z==0] = .015
    return Image.fromarray((saturate(light)**(1/2.2)*255).astype('uint8'))


def library(changed, n, grain):
    index = {}
    entries = catalog()
    out = STAGE/'library'
    sheet = Image.new('RGB',(6*172,((len(entries)+5)//6)*192),'#212125')
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default(14)
    built = 0
    for i,(key,row) in enumerate(entries.items()):
        token = digest([sha(HERE/'materials.py'),CFG,row,n,sha(grain) if grain else None,np.__version__])
        folder = out/key/token
        record = folder/'material.json'
        if changed and record.exists() and all((folder/(k+'.png')).exists() and
                sha(folder/(k+'.png'))==v['sha256'] for k,v in read(record)['maps'].items()):
            entry = read(record)
        else:
            metrics = generate(row,folder,n,grain=grain)
            entry = dict(recipe=row,hash=token,version=VERSION,maps=metrics,size=n,
                         backend='Material Maker + numpy' if grain else 'numpy',
                         status='numeric checks passed, visual review pending')
            write(record,entry)
            built += 1
        index[key] = entry
        pos = (i%6*172+8,i//6*192+5)
        swatch(folder).save(folder/'swatch.png')
        with Image.open(folder/'swatch.png') as im:
            sheet.paste(im,pos)
        draw.text((pos[0],pos[1]+158),key,font=font,fill='#ecdcc2')
    sheet.save(out/'swatches.jpg',quality=94)
    write(out/'index.json',dict(materials=index,contract=CONTRACT,controls=CFG['controls'],
          source='tools/asset_pipeline/recipes/library.csv + materials.py',seed=71,
          license='Original Last Haul project work',attribution='No third-party media'))
    print(f'{built} built, {len(entries)-built} reused in {out}')
