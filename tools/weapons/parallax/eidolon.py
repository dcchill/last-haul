"""Apply the M-77 art direction to a Woodlands export. Python, Pillow, NumPy."""
import json
from pathlib import Path
import struct
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from silhouette import shell, sculpt, rear

LIB = json.loads((Path(__file__).resolve().parents[1] / 'finishes.json').read_text())
# Local projection, in texture pixels. Keep unused gutters around every island.
LAYOUT = {
    'Receiver': (888, 490, 3400), 'StockLower': (-120, 670, 3400),
    'ScopeBody': (940, 1430, 8000), 'Suppressor': (2680, 1910, 3920),
}


def atlas(directory):
    paint = Image.new('RGB', (2048, 2048), '#b7b7ab')
    ink, bone, gold = '#292f31', '#dddcd1', '#d39a47'
    pen = ImageDraw.Draw(paint)

    def caption(x, y, text, size, color=ink):
        font = ImageFont.truetype('consolab.ttf', size)
        pen.text((x, y), text, fill=color, font=font, anchor='lm')

    def badge(x, y, size):
        for i in range(3):
            px = x+i*size
            pen.polygon([(px,y),(px+size-3,y),(px+size*2-3,y-size*2),(px+size,y-size*2)],fill=ink)

    # Left side is read from front to back. The opposite face uses plain stock.
    pen.rectangle((0, 0, 2047, 29), fill='#535853')
    pen.rectangle((155, 40, 182, 206), fill=gold)
    pen.rectangle((188, 40, 194, 206), fill=ink)
    pen.rectangle((0, 290, 2047, 760), fill='#717570')
    pen.rectangle((0, 1200, 2047, 1360), fill='#444c4c')
    # Scope wrap. Keep the rear edge dark against the sky.
    pen.rectangle((1725,780,2047,1350),fill=ink)
    pen.rectangle((0,780,305,1350),fill='#3c4241')
    pen.rectangle((240,780,252,1350),fill='#858780')
    pen.rectangle((316,780,333,1350),fill=ink)
    pen.polygon([(380,1200),(462,1120),(564,1120),(489,1200)],fill=ink)
    for i in range(4):
        x = 1310+44*i
        pen.polygon([(x,984),(x+22,984),(x+80,1104),(x+58,1104)],fill='#565b58')
    for x, width in [(1640,38),(1692,9)]:
        pen.rectangle((x,780,x+width,1350),fill=gold)
    pen.rectangle((0,1361,2047,2047),fill='#3b4141')
    for left,right,color in [(0,212,'#282e30'),(175,181,'#94948e'),
                             (267,273,'#242729'),(1227,1320,'#202628'),
                             (1262,1272,gold),(1640,1750,'#202628')]:
        pen.rectangle((left,1365,right,2047),fill=color)
    reverse = paint.copy()
    badge(890, 156, 14)
    caption(961, 142, 'EIDOLON', 39)
    caption(1149, 142, '/  M-77', 34)
    pen.rounded_rectangle((247,486,508,573), 6, fill=ink)
    caption(262,507,'FIELD GROUP   07',23,bone)
    caption(262,535,'PX  /  004128',21,gold)
    for i in range(60):
        pen.rectangle((262+4*i,551,262+4*i+i%3,562),fill=bone)
    badge(660, 1083, 36)
    caption(830,1049,'EIDOLON',90)
    caption(830,1125,'PARALLAX   /   IR',42)
    caption(985,1550,'E   /   07',27,bone)
    for offset, side in [(0, paint), (1024, reverse)]:
        paint.paste(side.resize((2048,1024), Image.Resampling.LANCZOS), (0,offset))
    # Satin ink, pebbled composite, and handled edges. Work at the final
    # texel scale so a second resize cannot flatten the normal texture.
    a = np.array(paint)
    y, x = np.ogrid[:2048, :2048]
    row = y % 1024
    rng = np.random.default_rng(7707)
    tooth = rng.standard_normal((2048,2048),dtype=np.float32)
    def field(width, height):
        noise = Image.fromarray(rng.standard_normal((height,width),dtype=np.float32))
        return np.asarray(noise.resize(paint.size, Image.Resampling.BICUBIC))
    patch = field(83, 54)
    brushed = field(50, 1800)
    metal = row >= 681
    # A broad rub on the case lip, a smaller one beside the serial plate.
    rub = np.exp(-((x-1680)/96)**2-((row-510)/68)**2)
    rub += np.exp(-((x-376)/195)**2-((row-290)/25)**2)
    rub = np.clip(rub*(.76 + .18*patch + .13*tooth),0,1).astype('f')
    tooth = np.where(metal, brushed*.6+tooth*.25, tooth) * (1-.7*rub)
    relief = np.asarray(paint.convert('L').filter(ImageFilter.GaussianBlur(1.2)),dtype='f')
    dy,dx = np.gradient(relief*.003 + tooth*.054)
    n = np.stack((-dx,dy,np.ones_like(dx)),axis=-1)
    n /= np.linalg.norm(n,axis=-1,keepdims=True)
    Image.fromarray(np.rint((n+1)*127.5).astype('uint8')).save(directory/'eidolon_normal.png')
    variation = tooth*1.9 + patch*1.1 - rub*6
    Image.fromarray(np.clip(a+variation[:,:,None],0,255).astype('uint8')).save(directory/'eidolon_albedo.png')
    orm = np.full(a.shape, 255, np.uint8)
    gloss = np.where(a[:,:,0] < 85, 183, 226) + tooth*6 + patch*5 - rub*44
    orm[:,:,1] = np.clip(gloss,0,255).astype('uint8')
    orm[:,:,2] = np.where(a[:,:,0] > 140, 0, 255)
    Image.fromarray(orm).save(directory / 'eidolon_orm.png')


def soft_trim(points, rubber):
    """Replace the faceted screen surround with a rounded graphic profile."""
    low, high = points.min(axis=0), points.max(axis=0)
    center = (low + high) / 2
    radius = (high[0] - low[0]) / 2
    width = high[2] - low[2]
    inner = .746 if rubber else .82
    bevel = min(.21, radius*.042/width)
    profile = [(inner,0,-1,0),(inner,1-bevel,-1,0),(inner+.013,1-bevel*.3,-.7,.7),
               (inner+.04,1,0,1),(.95,1,0,1),(.986,1-bevel*.25,.7,.7),
               (1,1-bevel,1,0),(1,bevel,1,0),(.986,.25*bevel,.7,-.7),
               (.95,0,0,-1),(inner,0,0,-1)]
    vertices, normals, coords, wear, faces = [], [], [], [], []
    steps = 56
    for row,(r,z,n,d) in enumerate(profile):
        for j in range(steps):
            angle = j * 2*np.pi/steps
            u,v = np.cos(angle),np.sin(angle)
            vertices.append([center[0]+radius*r*u,center[1]+radius*r*v,low[2]+width*z])
            normals.append([u*n,v*n,d] / np.hypot(n,d))
            coords.append([.5+.49*u*r,.5+.49*v*r])
            wear.append([.32 if row in (5,6) else .03, .5 if row == 0 else 0])
            if row:
                a = (row-1)*steps+j
                b = (row-1)*steps+(j+1)%steps
                faces.extend([a,b+steps,b,a,a+steps,b+steps])
    return dict(POSITION=vertices,NORMAL=normals,TEXCOORD_0=coords,TEXCOORD_1=wear,indices=faces)


def clean_panels(pos, faces, name):
    """Identify separate decorative islands even where UV seams split vertices."""
    points, inverse = np.unique(pos, axis=0, return_inverse=True)
    connected = inverse.reshape(-1)[faces]
    groups = np.arange(len(points))
    while True:
        before = groups.copy()
        for corner in connected.T:
            np.minimum.at(groups,corner,groups[connected].min(axis=1))
        if np.array_equal(before,groups):
            break
    keep = np.ones(len(faces),bool)
    for group in np.unique(groups):
        island = points[groups == group]
        if len(island) > 100:
            continue
        side, _, end = island.mean(axis=0)
        # The reverse-side stamp intersects the blue window and dark graphics.
        # The little ribs under each raised insert were almost entirely buried.
        if ((side > 0 and name in ('Receiver','ScopeBody')) or
                (name == 'StockLower' and end > .25) or
                (name in ('StockLower','ScopeBody') and len(island) == 42)):
            keep[groups[connected[:,0]] == group] = False
    return faces[keep]


def project(pos, faces, name):
    """Split charts by dominant face direction. Use unprinted areas for returns."""
    x, y, scale = LAYOUT[name]
    a,b,c = pos[faces].transpose(1,0,2)
    normal = np.cross(b-a,c-a)
    axis = np.abs(normal).argmax(axis=1)
    # Separate top from underside and keep the screen surround charcoal.
    chart = np.where(axis == 0, (a[:,0]+b[:,0]+c[:,0]) >= 0, axis+1)
    chart[(axis==1) & (normal[:,1]<0)] = 4
    if name == 'ScopeBody':
        chart[(axis==2) & ((a[:,2]+b[:,2]+c[:,2])/3 > .09)] = 5
    keys, indices = np.unique(faces.astype('int64')*6 + chart[:,None],return_inverse=True)
    used, chart = divmod(keys,6)
    p = pos[used]
    u = x + p[:,2]*scale
    v = y - p[:,1]*scale
    # Keep the wrap bands continuous across the top of the shell.
    top = chart == 2
    v[top] = (y-p[:,1].max()*scale+12) + (p[top,0]-p[:,0].min())*scale*.32
    bottom = chart == 4
    v[bottom] = (y-p[:,1].min()*scale-12) - (p[bottom,0]-p[:,0].min())*scale*.19
    end = chart == 3
    u[end] = 1024 + p[end,0]*scale
    if name == 'ScopeBody':
        u[end] = 153 + p[end,0]*scale*.36
    rear = chart == 5
    u[rear] = 1884 + p[rear,0]*scale*.57
    uv = np.column_stack((u/2048,v/4096+.5*(chart!=0))).astype('<f4')
    assert uv.min() >= 0 and uv.max() <= 1
    return used, indices.reshape(-1,3), uv


def finish(source, output):
    blob = source.read_bytes()
    length = struct.unpack_from('<I', blob, 12)[0]
    doc = json.loads(blob[20:20+length])
    data = bytearray(blob[28+length:])
    if doc.get('images') or doc['asset']['generator'] != 'Last Haul / Woodlands exterior lofts':
        raise ValueError('Expected the unpainted Woodlands export')
    doc['images'] = [{'uri': f'eidolon_{key}.png'} for key in ('albedo','orm','normal')]
    doc['textures'] = [{'source': i} for i in range(len(doc['images']))]

    def read(i, cols):
        acc = doc['accessors'][i]
        view = doc['bufferViews'][acc['bufferView']]
        dtype = {5123:'<u2',5125:'<u4',5126:'<f4'}[acc['componentType']]
        return np.frombuffer(data, dtype, acc['count']*cols, view['byteOffset']).reshape(-1,cols)

    palette = {'Housing':'composite','Metal':'anodized','Polymer':'polymer',
               'MetalWorn':'satin','Olive':'painted'}
    overrides = {'CheekPad':'rubber','PistolGrip':'stipple','ButtPad':'rubber',
                 'ScopeFrontLens':'optical','ScopeWindow':'optical'}
    materials = {}
    for node in doc['nodes']:
        if 'mesh' not in node:
            continue
        name = node['name']
        for prim in doc['meshes'][node['mesh']]['primitives']:
            original = doc['materials'][prim['material']]['name']
            key = overrides.get(name,palette[original])
            mapped = name in LAYOUT and original == ('Metal' if name == 'Suppressor' else 'Housing')
            label = ('Eidolon_' + name if mapped else 'Eidolon_' + key)
            if label not in materials:
                rgb, metal, rough = LIB[key]
                linear = [((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(rgb)]
                pbr = dict(baseColorFactor=linear+[1], metallicFactor=metal, roughnessFactor=rough)
                if mapped:
                    pbr.update(baseColorFactor=[1,1,1,1], baseColorTexture={'index':0},
                               metallicRoughnessTexture={'index':1},roughnessFactor=.62)
                materials[label] = dict(name=label,pbrMetallicRoughness=pbr)
                if mapped:
                    materials[label]['normalTexture'] = dict(index=2,scale=.68)
            prim['material'] = list(materials).index(label)
            if name in ('ScopeEyepiece','ButtPad') or (name == 'StockLower' and not mapped):
                attrs = prim['attributes']
                if name == 'StockLower':
                    trim = rear_insert
                elif name == 'ButtPad':
                    pos,normals,wear,faces = rear(read(attrs['POSITION'],3),True)
                    trim = dict(POSITION=pos,NORMAL=normals,TEXCOORD_0=pos[:,:2],
                                TEXCOORD_1=wear,indices=faces.ravel())
                else:
                    trim = soft_trim(read(attrs['POSITION'],3),original == 'Polymer')
                for semantic,index in dict(attrs,indices=prim['indices']).items():
                    acc = doc['accessors'][index]
                    view = doc['bufferViews'][acc['bufferView']]
                    values = np.array(trim[semantic],dtype='<u2' if semantic == 'indices' else '<f4')
                    view.update(byteOffset=len(data),byteLength=values.nbytes)
                    acc['count'] = len(values)
                    if semantic == 'POSITION':
                        acc.update(min=values.min(0).tolist(),max=values.max(0).tolist())
                    data = data + values.tobytes()
            if mapped:
                attrs = prim['attributes']
                pos = read(attrs['POSITION'],3)
                replacement = {}
                # Duplicate only UV seam vertices. Keep all UV2 masks intact.
                indices = doc['accessors'][prim['indices']]
                faces = read(prim['indices'],1).reshape(-1,3)
                if name in ('Suppressor','ScopeBody','StockLower'):
                    pos,normal,wear,faces = rear(pos) if name=='StockLower' else shell(pos,name)
                    if name == 'StockLower':
                        # The contrasting heel insert shares its seam with the outer shell.
                        at = 16*32*2
                        end_faces = np.vstack((faces[at:-64],faces[-32:]))
                        faces = np.vstack((faces[:at],faces[-64:-32]))
                        keep, order = np.unique(end_faces,return_inverse=True)
                        rear_insert = dict(POSITION=pos[keep],NORMAL=normal[keep],
                                           TEXCOORD_0=pos[keep,1:],TEXCOORD_1=wear[keep],
                                           indices=order.ravel())
                    replacement = {'POSITION':pos,'NORMAL':normal,'TEXCOORD_1':wear}
                else:
                    faces = clean_panels(pos, faces, name)
                used, faces, uv = project(pos, faces, name)
                assert indices['componentType'] == 5123 and faces.max() < 65536
                packed_faces = faces.astype('<u2').tobytes()
                indices['count'] = faces.size
                doc['bufferViews'][indices['bufferView']].update(byteOffset=len(data),byteLength=len(packed_faces))
                data = data + packed_faces + bytes(-len(packed_faces)%4)
                for semantic, index in attrs.items():
                    acc = doc['accessors'][index]
                    view = doc['bufferViews'][acc['bufferView']]
                    if semantic == 'TEXCOORD_0':
                        extended = uv
                    elif semantic in replacement:
                        extended = replacement[semantic][used]
                    else:
                        extended = read(index,int(acc['type'][-1]))[used]
                    if semantic == 'POSITION':
                        acc.update(min=extended.min(0).tolist(),max=extended.max(0).tolist())
                    view.update(byteOffset=len(data),byteLength=extended.nbytes)
                    acc['count'] = len(extended)
                    data = data + extended.tobytes()
            if name in ('Receiver','StockLower','ButtPad','CheekPad','BoltSlot',
                        'PistolGrip','Handguard','SuppressorCollar'):
                attrs = prim['attributes']
                pos = read(attrs['POSITION'],3)
                normal = read(attrs['NORMAL'],3)
                pos[:],normal[:] = sculpt(pos,normal,name)
                doc['accessors'][attrs['POSITION']].update(min=pos.min(0).tolist(),max=pos.max(0).tolist())
    # Compact the updated views, dropping superseded attribute data.
    packed = bytearray()
    for view in doc['bufferViews']:
        start = view['byteOffset']
        view['byteOffset'] = len(packed)
        packed.extend(data[start:start+view['byteLength']])
        packed.extend(bytes(-len(packed)%4))
    data = packed
    doc['buffers'][0]['byteLength'] = len(data)
    doc['materials'] = list(materials.values())
    doc['asset']['generator'] = 'Last Haul / Eidolon finish'
    header = json.dumps(doc,separators=(',',':')).encode()
    header += b' ' * (-len(header)%4)
    output.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(header)+len(data),len(header),b'JSON')
                       +header+struct.pack('<I4s',len(data),b'BIN')+data)


if __name__ == '__main__':
    src, dst = map(Path, sys.argv[1:])
    dst.mkdir(parents=True, exist_ok=True)
    atlas(dst)
    for part in ['receiver.glb','scope_thermal.glb']:
        finish(src/part,dst/part)
