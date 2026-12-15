"""Bake the supplied FBX's game exterior. See Documentation/AssetProduction/Equipment/README.md."""
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

from exterior import Artwork, scene_nodes, unit, write_glb

BASE = Path(__file__).resolve().parents[3] / 'assets/weapons'
SIZE = 2048


def split_at(mesh, x):
    # Cut triangles interpolating the source's corner attributes at a game slot boundary.
    bounds = mesh[:, :, 0]
    pieces = []
    crossing = (bounds.min(1) < x) & (bounds.max(1) > x)
    for sign in (-1, 1):
        part = list(mesh[((bounds - x)*sign >= 0).all(1)])
        for triangle in mesh[crossing]:
            poly = []
            for a, b in zip(triangle, np.roll(triangle, -1, axis=0)):
                if (a[0]-x)*sign >= 0:
                    poly.append(a)
                if (a[0]-x)*(b[0]-x) < 0:
                    poly.append(a + (b-a)*((x-a[0])/(b[0]-a[0])))
            part.extend([poly[0], poly[i-1], poly[i]] for i in range(2, len(poly)))
        pieces.append(np.array(part))
    return pieces


def read_meshes(src):
    meshes = {}
    for key, mesh in src.items():
        xyz = mesh[:, :, :3]
        # The FBX repeats some discs, with different vertex ordering.
        _, vertex = np.unique(xyz.round(6).reshape(-1, 3), axis=0, return_inverse=True)
        _, first = np.unique(np.sort(vertex.reshape(-1, 3), axis=1), axis=0, return_index=True)
        a, b, c = xyz.transpose(1, 0, 2)
        area = np.linalg.norm(np.cross(b-a, c-a), axis=1)
        meshes[key] = mesh[first[area[first] > 1e-10]]
    meshes['Hoshuu'], meshes['tip'] = split_at(meshes['Hoshuu'], .923)
    meshes['heel'], meshes['fa157'] = split_at(meshes['fa157'], -.9635)
    return meshes


def contact(key, pos):
    x, y, z = pos.T
    if key in ('g', 'gp', 'pl'):
        return np.clip(.14 + 22*abs(y), .1, 1.)
    if key == 'fa157':
        return .16 + .8*np.exp(-((z-.47)/.04)**2) + .42*(x < -.936)
    if key in ('sur', 'magzin', 'face'):
        return np.clip(.17 + 9*abs(y) + .23*(z < .12), 0, 1)
    return np.full(len(x), .34)


def fit_profile(pos, normals):
    # Bring the distant silhouette into the existing player camera crop.
    # Keep the lower outline, rig markers and all animation transforms fixed.
    upper = (pos[:, 0] > 450) & (pos[:, 1] > 20) & (np.abs(pos[:, 2]) < 2.1)
    pos[upper, 1] = 20 + (pos[upper, 1] - 20) * 1.30
    normals[upper, 1] /= 1.30
    normals[upper] = unit(normals[upper])


def repair_corners(pos, normals, uv, faces):
    # A few unwrapped strips in the FBX sample the atlas corner. Project
    # both horizontal and vertical strips onto a quiet blue-grey swatch.
    missing = (uv == (0., 1.)).all(axis=1)
    x, y, z = pos[missing].T
    uv[missing, 0] = (880 + (x % 160) * .25) / SIZE
    uv[missing, 1] = (1064 + (y + z) * .85) / SIZE
    # Recover a missing split normal from its own incident triangles.
    for i in np.flatnonzero(np.linalg.norm(normals, axis=1) < .5):
        a, b, c = pos[faces[(faces == i).any(axis=1)]].transpose(1, 0, 2)
        normals[i] = unit(np.cross(b-a, c-a).sum(axis=0))


def surface(parts, family):
    verts, indices, masks = [], [], []
    count = 0
    for tri, key, _ in parts:
        v, idx = np.unique(tri.reshape(-1, 8), axis=0, return_inverse=True)
        indices.append(idx.reshape(-1, 3)+count)
        count += len(v)
        masks.append(contact(key, v[:, :3]))
        verts.append(v)
    v = np.vstack(verts)
    # Match the project's existing visual landmarks. FBX world space to side frame.
    tx = [-.97522, -.44, .13043, .46536, .923, .98634]
    sx = [-346, -99.8, 165.6, 324, 505, 534]
    x = np.interp(v[:, 0], tx, sx)
    pos = np.column_stack((x, (v[:, 2]-.45546)*450, -v[:, 1]*450))
    normals = unit(v[:, [3, 5, 4]]*[1, 1, -1])
    fit_profile(pos, normals)
    uv = v[:, 6:8]*[1, -1]+[0, 1]
    c = np.concatenate(masks)
    faces = np.vstack(indices)
    repair_corners(pos, normals, uv, faces)
    return pos, normals, uv, np.column_stack((c*.35, (1-c)*.24)), np.ones_like(pos), faces


def wear_fields(meshes):
    edge, rub = [Image.new('L', (SIZE, SIZE)) for _ in range(2)]
    outline, touch = ImageDraw.Draw(edge), ImageDraw.Draw(rub)
    for key, tri in meshes.items():
        xyz = tri[:, :, :3]
        a, b, c = xyz.transpose(1, 0, 2)
        n = unit(np.cross(b-a, c-a))
        # Compare adjoining faces in position space, including across UV seams.
        _, ids = np.unique(xyz.reshape(-1, 3).round(6), axis=0, return_inverse=True)
        ids = ids.reshape(-1, 3)
        uv = (tri[:, :, 6:]*[1, -1]+[0, 1])*SIZE
        intensity = contact(key, xyz.mean(1))
        edges = {}
        for i, face in enumerate(ids):
            touch.polygon(list(map(tuple, uv[i])), int(255*intensity[i]))
            for j in range(3):
                line = tuple(sorted((face[j-1], face[j])))
                if line in edges:
                    k, l = edges[line]
                    bend = 1 - n[k] @ n[i]
                    if bend > .065 and n[i] @ (xyz[k].mean(0)-xyz[i].mean(0)) < 0:
                        value = int(min(255, 320*bend**.5)*(.42+.58*intensity[i]))
                        for f, t in [(k, l), (i, j)]:
                            outline.line([tuple(uv[f,t-1]), tuple(uv[f,t])], value, width=2)
                else:
                    edges[line] = i, j
    return (nd.gaussian_filter(np.asarray(edge, np.float32)/255, .95),
            nd.gaussian_filter(np.asarray(rub, np.float32)/255, 3))


def bake(meshes, folder, output):
    def sample(suffix):
        with Image.open(next(folder.glob('*_'+suffix+'.png'))) as img:
            return np.asarray(img.resize((SIZE, SIZE), Image.Resampling.LANCZOS), np.float32)/255
    def save(channel, pixels):
        raw = np.rint(np.clip(pixels, 0, 1)*255).astype('uint8')
        Image.fromarray(raw).save(output/('ak47_'+channel+'.png'))
    def sat(x):
        return np.clip(x, 0, 1)
    rng = np.random.default_rng(4707)
    def field(size):
        values = rng.standard_normal((size, size), dtype=np.float32)
        return np.asarray(Image.fromarray(values).resize((SIZE, SIZE), Image.Resampling.BICUBIC))
    edge, hand = wear_fields(meshes)
    color, rough, metal = map(sample, ['BaseColor', 'Roughness', 'Metallic'])
    normal = sample('Normal')*2-1
    normal[:, :, 1] *= -1  # source tangent normal is DirectX
    wood = sat((color[:, :, 0]-color[:, :, 2]-.025)*16)*(1-metal)
    patches, grain, fleck = field(39), field(222), field(1024)
    broken = sat(.65+.24*patches+.27*grain+.23*fleck)
    polish = sat(edge*1.28 + hand*.17)*broken
    # Worn varnish on handled timber. Recover the FBX's grain under its dark stain.
    warm = color*[1.64, 1.56, 1.29]+[.055, .041, .026]
    blue = color*[1.09, 1.13, 1.18]+[.03, .031, .03]
    base = blue+(warm-blue)*wood[:, :, None]
    pale = np.array([.65, .67, .67])+wood[:, :, None]*[.10, -.18, -.41]
    scuff = sat((patches*.33+grain*.3+fleck*.23+.16*hand-.55)*2)*hand
    base += (pale-base)*(polish*.66+scuff*.16)[:, :, None]
    base *= (1+.029*patches+.016*grain)[:, :, None]
    cavity = sat((.98-normal[:, :, 2])*2)
    rough = .28+.53*rough-.17*polish-.1*hand+.035*grain+.1*cavity
    metal = sat(metal*.78 + .2*polish*(1-wood))
    save('albedo', base)
    save('orm', np.stack((1-.24*cavity, rough, metal), axis=2))
    save('normal', unit(normal)*.5+.5)


def build(src, textures, dest):
    if dest.is_relative_to(BASE.parents[1]):
        raise ValueError('Stage the outputs outside the project')
    meshes = read_meshes(src)
    (dest/'ak47').mkdir(parents=True, exist_ok=True)
    (dest/'attachments/ak47').mkdir(parents=True, exist_ok=True)
    bake(meshes, textures, dest/'ak47')
    art = Artwork()
    palette = {}
    for key, mesh in meshes.items():
        label = {'fa157':'Reddish lacquered hardwood', 'gp':'Reddish lacquered hardwood',
                 'g':'Reddish lacquered hardwood', 'pl':'Mottled brown Bakelite',
                 'heel':'Recessed charcoal steel', 's':'Rubbed blued steel'}.get(key, 'Blued steel')
        # The end trim shares the timber UVs. Suppress the red stain there,
        # keeping the worn edges and grain visible under the darker finish.
        gain, roughness = {
            'Recessed charcoal steel': ((.13, .33, .52), .89),
            'Reddish lacquered hardwood': ((1., .94, .86), .90),
            'Mottled brown Bakelite': ((.68, .60, .54), .95),
        }.get(label, ((1., 1., 1.), 1.))
        palette[label] = (label, '', gain, roughness)
        art.layers[key].append((label, mesh, key, 1))
    moving = {'Magazine_Geometry':['magzin'], 'ChargingHandle_Geometry':['su'],
              'Trigger_Geometry':['gohLow_Poly']}
    slots = {'F_stock':['fa157','heel','u'], 'F_handguard':['g','gp','p','s'],
             'F_grip':['pl'], 'F_dustcover':['sur','fa'], 'F_muzzle':['tip']}
    fixed = sorted(set(meshes)-set(sum(moving.values(), [])))
    core = sorted(set(fixed)-set(sum(slots.values(), [])))
    for name, groups, offset in [
        ('ak47/ak47', dict(moving, Body_Geometry=fixed), [0,87,-64]),
        ('ak47/ak47_split', dict(moving, **slots, Body_Geometry=core), [0,87,-64]),
        ('attachments/ak47/wooden_stock', {'Buttplate':['heel'], 'Stock':['fa157','u']}, [0,0,-99.8]),
        ('attachments/ak47/wooden_handguard', {'LowerHandguard':['gp'], 'UpperHandguard':['g'],
         'Upper handguard rear trim':['p'], 'Front furniture band':['s']}, [0,0,165.6])]:
        path = Path(name+'.glb')
        prefix = '../../ak47/ak47' if name.startswith('attachments') else 'ak47'
        write_glb(dest/path, scene_nodes(BASE/path), art, groups, offset, palette, prefix, surface)


if __name__ == '__main__':
    source, folder, stage = map(Path, sys.argv[1:])
    build(np.load(source), folder, stage.resolve())

