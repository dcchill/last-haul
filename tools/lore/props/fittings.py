"""Common stock for floor-mounted evidence assemblies, in millimetres.
The carried-item studio supplies sweeping, turning, UVs and substrate data.
Everything here is static dressing, with no inventory keys or loot state.
"""
import form
import numpy as np
from form import (at, hard_box as box, cushion, cyl, turn, label, ring, sweep,
                  stock, surface, uv_grid)
from printwork import uv

stock('oak', '784e37', .65, 0, 3)
stock('wax', 'bb975d', .71, 0, 2)
stock('spruce', '345052', .56)
stock('green', '415645', .47)
stock('cold', 'adbbbd', .62)
stock('cork', '925f3d', .91, 0, 3)
stock('canvas', '8c774f', .82, 0, 1)
stock('marigold', 'd69a26', .84, 0, 1)
stock('pumpkin', 'd96524', .81, 0, 1)
speakers = []


def pin(x, y, z, radius=5, mat='steel'):
    cyl(mat, (x, y, z), radius, 5, 12, (90, 0, 0))
    box('iron', (x, y, z+2.55), (1.2, radius*1.4, .18), 0, (0, 0, x+y))


def plate(pos, width, index=2, angles=(0, 0, 0), local=False):
    """The pivot is the rear face, fastened to the supporting stock."""
    h = width*.213
    with at(pos, angles):
        box('putty', (0, 0, 2), (width, h, 4), .38)
        face = uv(index)
        if local:
            # Hand-painted stock has a tear-off left margin. Mount just the
            # request, without the stock prefix used on a take-home copy.
            face = (221/1024, face[1], face[2], face[3])
        label((0, 0, 4.25), width-2, h-2, face)
        for s in (-1, 1):
            pin(s*(width*.5-7), 0, 4, min(3.4, width*.009))


def sheet(slot, pos, angles=(-90, 0, 0), mount='clip', size=1):
    """Mount a folded sheet by its back centre to a worktop or vertical face."""
    with at(pos, angles, size):
        if mount in ('clip', 'book'):
            book = mount == 'book'
            box('oak' if not book else 'green', (0, 0, 3), (230, 310, 6))
            box('paper', (0, -4, 10), (216, 282, 8))
            if book:
                box('green', (0, 0, 15), (225, 300, 2))
                cyl('green', (-110, 0, 9), 9, 300, 12)
                box('paper', (0, -2, 17), (217, 287, 2))
            z = 18 if book else 14
        else:
            z = 0
        # The bottom of loose stock lifts where it has been thumbed.
        x, y = np.meshgrid(np.linspace(-105, 105, 8), np.linspace(-139, 139, 9))
        curl = 4.5*np.maximum(-y/139, 0)**4*(.6+x/210)
        points = np.stack((x, y, z+.55+curl+.65*np.sin(x/54)**2), axis=2)
        surface('print', points, uv_grid(8, 9, uv(slot)))
        surface('paper', points-[0, 0, .2], back=True)
        if mount == 'clip':
            box('iron', (0, 135, 13), (95, 29, 10))
            cyl('tin', (0, 140, 19), 5, 84, 12, (0, 0, 90))
            sweep('steel', [(-38, 137, 20), (-38, 120, 19), (-35, 116, 18),
                            (35, 116, 18), (38, 120, 19), (38, 137, 20)], 2.5, 8)
            for s in (-1, 1):
                pin(45*s, 139, 16, 3)
        elif mount == 'pin':
            for s in (-1, 1):
                cyl('rust' if not slot else 'brass', (s*88, 126, 4), 6, 7, 12, (90, 0, 0))
        elif mount == 'tape':
            for s in (-1, 1):
                box('wax', (s*95, 131, 1.5), (64, 23, 1), 0, (0, 0, -s*36))


def receiver(pos, yaw=0, style='desktop'):
    """Recessed playback scale, fluted speaker grille and rubber-guarded controls."""
    with at(pos, (0, yaw, 0)):
        rotation, offset = form.frame
        centre = [0, 38, 33] if style == 'portable' else [72, 82, 83]
        speakers.append(offset + rotation @ centre)
        if style == 'portable':
            cushion('rubber', (0, 77, 0), (87, 154, 56), 9, 4)
            cushion('graphite', (0, 79, 4), (83, 148, 55), 7, 4)
            box('glass', (0, 112, 32), (73, 32, 4))
            label((0, 111, 34.2), 68, 18, uv(3), mat='film')
            for i in range(7):
                box('ink', (0, 19+i*6, 32), (60-abs(i-3)*3, 3, 3))
            for i in (-1, 0, 1):
                cyl('signal' if i == 0 else 'ink', (i*22, 76, 32), 8, 6, 16, (90, 0, 0))
            for x in (-27, 18):
                cyl('ink', (x, 158, 0), 10, 13)
                if x < 0:
                    with at((x, 163, 0)):
                        turn('rubber', [(0, 7), (16, 6), (24, 3.5), (109, 2.1)], 16)
                else:
                    cyl('iron', (x, 169, 0), 8, 12, 14)
            return
        salvaged = style == 'repaired'
        body = 'spruce' if salvaged else 'graphite'
        for s in (-1, 1):
            box('rubber', (s*90, 6, 0), (29, 12, 106))
        cushion(body, (0, 82, 0), (263, 140, 150), 9, 6)
        box('ink', (0, 82, 75), (249, 131, 6))
        box('charcoal', (-47, 82, 79), (138, 118, 6))
        box('glass', (-48, 106, 82), (120, 47, 6))
        label((-48, 106, 85.3), 114, 35, uv(3), mat='film')
        for i in range(12):
            box('graphite', (72, 32+i*9, 81), (77-abs(i-6)*1.2, 4, 9))
        for i in range(3):
            x = -89+i*41
            cyl('steel', (x, 53, 83), 16, 6, 22, (90, 0, 0))
            cyl('rubber', (x, 53, 96), 13, 22, 20, (90, 0, 0))
            box('putty', (x+3*i-3, 60, 107), (2, 8, 1), 0, (0, 0, 19-i*19))
        for s in (-1, 1):
            for y in (26, 136):
                pin(118*s, y, 79, 3)
            sweep('iron', [(s*117, 39, 76), (s*117, 39, 104), (s*117, 44, 110),
                           (s*117, 119, 110), (s*117, 124, 104), (s*117, 124, 76)], 5, 10)
        if salvaged:
            # A mismatched bent corner patch and a replaced cord.
            box('cast', (98, 152, 0), (42, 3, 148))
            box('cast', (132, 131, 0), (3, 39, 148))
            box('cast', (125, 147, 0), (18, 3, 148), angles=(0, 0, -37))
            sweep('rust', [(-127, 40, 0), (-145, 37, 4), (-164, 8, 14),
                           (-175, 4, 46), (-164, 4, 96), (-139, 4, 121),
                           (-116, 4, 117), (-101, 4, 109)], 4)
        else:
            sweep('ink', [(-80, 151, 0), (-80, 179, 0), (-78, 186, 0), (-71, 189, 0),
                          (71, 189, 0), (78, 186, 0), (80, 179, 0), (80, 151, 0)], 8, 10, 1.35)


def wheels(x, z):
    """Pair of plates straddling each hub. Chassis meets the tops at 128 mm."""
    for sx in (-x, x):
        for sz in (-z, z):
            with at((sx, 0, sz)):
                cyl('rubber', (0, 49, 0), 49, 35, 24, (90, 0, 0))
                cyl('cast', (0, 49, 0), 33, 37, 20, (90, 0, 0))
                for s in (-1, 1):
                    box('iron', (0, 78, 21*s), (42, 75, 6))
                cyl('steel', (0, 49, 0), 8, 58, 12, (90, 0, 0))
                cyl('cast', (0, 120, 0), 33, 16, 16)


def bench(width=1070, depth=560, top=770, style='fold'):
    """Three frames: crossed folding tube, braced household oak, rolling trolley."""
    x, z = width/2-52, depth/2-56
    wood = style == 'wood'
    mat = 'oak' if wood else 'spruce'
    y = top-32
    if style == 'cart':
        wheels(x, z)
        box('iron', (0, 142, 0), (width, 28, depth))
        for side in (-1, 1):
            sweep('steel', [(side*x, 151, z), (side*x, y-30, z),
                            (side*x, y-8, z-8), (side*x, y-3, z-24),
                            (side*x, y-3, -z+24), (side*x, y-8, -z+8),
                            (side*x, y-30, -z), (side*x, 151, -z)], 15, 12)
        box('cast', (0, top-16, 0), (width, 32, depth))
    elif wood:
        for side in (-1, 1):
            for sx in (-x, x):
                box('oak', (sx, y/2, z*side), (52, y, 52), 3)
            box('oak', (0, y-46, side*z), (2*x-52, 92, 28))
            box('oak', (side*x, 205, 0), (25, 52, 2*z-52))
        box('oak', (0, 181, 0), (2*x, 46, 30))
        for i in range(4):
            box('wood', (0, top-16, (i-1.5)*depth/4), (width, 32, depth/4-1.5), 2)
    else:
        cushion('putty', (0, top-16, 0), (width, 32, depth), 17, 5)
        for s in (-1, 1):
            for t in (-1, 1):
                u = s*(x-15*t)
                sweep(mat, [(u, 13, t*z), (u, 32, t*z),
                            (u, y-26, -t*z), (u, y, -t*z)], 13, 12)
                cyl('rubber', (u, 18, t*z), 17, 36, 14)
                box('iron', (u, y-14, t*z), (36, 28, 32))
            cyl('steel', (s*x, y/2, 0), 10, 77, 14, (0, 0, 90))
            cyl('green', (0, 105, s*(z*.79)), 11, 2*(x-s*15), 10, (0, 0, 90))
        box(mat, (0, y-30, z-18), (width-80, 60, 22))
