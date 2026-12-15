"""Adapt the supplied untextured Meshy helmet. Run with the original GLB, then pack.gd."""
import hashlib
import json
from pathlib import Path
import struct
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

import form

# The part numbers refer to connected islands in this specific mesh, in vertex order.
SOURCE = '434d206334ffd1122131f9b47a83160ce25f968e009361f9873f1552e50cc5b6'


def cover():
    """A top-down cutting pattern for the crown, in mm. A bound seam overlaps the side panels."""
    rng = np.random.default_rng(707)
    y, x = (np.indices((1024, 1024)) - 512) * .5

    def field(size):
        return map_coordinates(rng.standard_normal((64, 64)), [y / size, x / (size * 1.45)],
                               mode='wrap')

    shapes = field(39) + .48 * field(16) + .12 * field(6)
    secondary = field(31) + .45 * field(10)
    # Dark olive shell remains visible below the cut edge of the cover.
    seam = np.abs(x) + .0011 * y ** 2 - 87
    rim = np.hypot(x, y * .92) - 162
    ink = np.where(shapes > .17, 1, 0)
    ink[secondary > .79] = 2
    ink[(shapes < -.84) & (secondary < .18)] = 3
    ink[rim > 0] = 4
    colors = ['55714c', '92795f', 'd9c599', '30362f', '373d2e']
    rgb = np.array([list(bytes.fromhex(k)) for k in colors], dtype=float)[ink]
    rgb *= (1 + .05 * field(12) + .065 * np.sin(x * 5) * np.cos(y * 4))[:, :, None]
    for edge, along in [(seam, y), (rim, np.arctan2(x, y) * 162)]:
        rgb[(abs(edge) < 1.6) & (rim < 2)] *= .36
        rgb[(abs(edge + 2.5) < .5) & (along % 4 < 2.8) & (rim < 0)] += 46
    Image.fromarray(rgb.clip(0, 255).astype('uint8')).save(form.OUT / 'helmet_haha.png')


def hardware():
    # Slotted cheek plates sit proud of the fabric. The long edge follows the dome.
    for side in (-1, 1):
        with form.at((side * 110, 47, -37), (0, side * 90, 0)):
            u = np.linspace(-1, 1, 21)
            rows = []
            for v in (-1, -.88, .88, 1):
                rows.append(np.column_stack((u * 62, v * 17 + 6 - 12 * u**2,
                                             8 - 11 * u**2 - (2 if abs(v) == 1 else 0))))
            # Return the edges into the shell so the plate has thickness from above and behind.
            face = np.array(rows)
            form.surface('frame', face)
            for edge in (face[0], face[:, -1], face[-1, ::-1], face[::-1, 0]):
                form.surface('frame', [edge - [0, 0, 14], edge])
            for i in range(-3, 4):
                u = i * .19
                form.hard_box('rubber', (u * 62, 6 - 12 * u**2, 8 - 11 * u**2),
                              (3, 12, 1.1), bevel=.1, angles=(0, 20 * u, 0))
            for u in (-.8, .8):
                with form.at((u * 62, 6 - 12 * u**2, 8 - 11 * u**2), (90, 20 * u, 0)):
                    form.turn('iron', [(-5, 4), (1, 4), (2, 3.4)], 12)


def optics():
    # Wrap the smoked lens into the top and lower lips, leaving clearance for the nose.
    u = np.linspace(-1, 1, 49)
    x = 102 * np.sin(1.36 * u)
    rows = []
    for t in np.linspace(0, 1, 7):
        bottom = -44 + 9 * np.exp(-(x / 15) ** 2)
        y = bottom * (1 - t) + (28 - 14 * u ** 2) * t
        z = 125 + 19 * t + 3 * np.sin(np.pi * t) - (75 - 20 * t) * u ** 2
        rows.append(np.column_stack((x - 1, y, z)))
    form.surface('smoke', rows)
    form.surface('smoke', np.array(rows) - [0, 0, 1.5], back=True)
    # Close the sensor bay behind the lenses.
    form.cushion('bezel', (-1, 52, 144), (112, 10, 36), 4, angles=(90, 0, 0))
    # Recessed glass and turned retaining rings on the three central and two side cameras.
    for x, y, z, angle, scale in [(-34, 53, 161, -5, 1), (-1, 54, 162, 0, 1),
                                 (30, 52, 161, 5, 1), (-84, 50, 149, -30, .75),
                                 (82, 49, 149, 30, .75)]:
        with form.at((x, y, z), (90, angle, 0), scale):
            form.turn('bezel', [(-6, 10), (-2, 12), (2, 12), (3, 11), (3, 8), (1, 7)], 24, False)
            form.turn('sensor', [(0, 7.5), (1.6, 7.5), (2.2, 4), (2.3, .1)], 24)


def build(path):
    blob = Path(path).read_bytes()
    if hashlib.sha256(blob).hexdigest() != SOURCE:
        raise ValueError("Expected the original Meshy_AI_IVAS_Helmet_Goggle_Combo_20261215_generate.glb")
    start = 28 + struct.unpack_from('<I', blob, 12)[0]
    faces = np.frombuffer(blob, '<u4', 49941, start).reshape(-1, 3)
    points = np.frombuffer(blob, '<f4', offset=start + faces.nbytes).reshape(-1, 3) * 340.
    edges = coo_matrix((np.ones(faces.size), (faces.ravel(), np.roll(faces, 1, axis=1).ravel())),
                       shape=(len(points), len(points)))
    _, parts = connected_components(edges, directed=False)
    a, b, c = points[faces].transpose(1, 0, 2)
    normals = np.zeros_like(points)
    face_normals = form.unit(np.cross(b - a, c - a))
    for corner in faces.T:
        np.add.at(normals, corner, face_normals)
    normals = form.unit(normals)

    form.start()
    form.stock('housing', 'dfcbbd', .43)
    form.stock('frame', 'a49f78', .48)
    form.stock('strap', 'b1ae8e', .82, 0, 1)
    form.stock('smoke', '273036', .13, .20)
    form.stock('bezel', '303336', .32, .63)
    form.stock('sensor', '0d151b', .10, .34)
    paint = np.zeros((len(points), 14))
    paint[:, :3] = points
    paint[:, 3:6] = normals

    def finish(stock, *islands):
        mask = np.isin(parts, islands) if islands else slice(None)
        rgb, rough, metal, family = form.stocks[stock]
        paint[mask, 6:10] = [*(np.array(rgb) / 255.), family / 8.]
        paint[mask, 12:] = rough, metal
        form.media.add(stock)

    finish('rubber')
    finish('patch', 3)
    finish('housing', 6, 28, 35)
    finish('frame', 0, 7, 8, 9, 18, 25, 47, 56)
    finish('bezel', 13, 21, 33, 39, 52)
    finish('gunmetal', 29, 31, 32)
    finish('strap', 1, 2, 11, 16, 22, 26, 27, 34, 38, 44, 51, 57, 58)
    # Map the dome continuously from its apex, including the cover's cut edge.
    shell = parts == 3
    x, y, z = points[shell].T
    z = z + 24
    radius = np.hypot(x, z)
    distance = 122 * np.arctan2(radius, y - 6)
    paint[shell, 9] = 5 / 8
    paint[shell, 10:12] = .5 + np.column_stack((x, z)) * (distance / np.maximum(radius, .01) / 512)[:, None]
    # Keep the loose shell on its rim. Only the fitted model needs a chin harness.
    harness = np.isin(parts, [11, 16, 18, 24, 31, 42, 43, 44, 45, 48, 49, 51])
    def section(mask):
        ids, indices = np.unique(faces[mask[faces[:, 0]]], return_inverse=True)
        form.surfaces.append((paint[ids], indices.reshape(-1, 3)[:, ::-1]))

    section(~harness)
    cover()
    hardware()
    optics()
    jobs = {'helmet_haha': form.finish('helmet_haha')}
    form.start()
    form.media.update(['strap', 'frame', 'gunmetal', 'rubber'])
    section(harness)
    jobs['helmet_haha_strap'] = form.finish('helmet_haha_strap')
    library = form.STAGE / 'library.json'
    entries = json.loads(library.read_text()) if library.exists() else {}
    entries.update(jobs)
    library.write_text(json.dumps(entries, indent=2))
    print('Harness offset (mm)', points[harness, 1].min() - points[~harness, 1].min())
    (form.STAGE / 'jobs.json').write_text(json.dumps(jobs))
    print(jobs)


if __name__ == '__main__':
    build(sys.argv[1])
