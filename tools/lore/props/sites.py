"""Individual arrangements. Return the enamel sign, ticket, interaction focus
and manifest parts for each site. Site names follow data/lore/evidence.json.
"""
from math import cos, pi
import numpy as np
from form import at, hard_box as box, cushion, cyl, turn, label, ring, sweep, surface, cap, unit
from fittings import sheet, receiver, plate, wheels, bench, pin
from printwork import uv


def easel(w=780, y=800, paint='spruce'):
    """A carryable folding information board standing on cross feet."""
    for x in (-w/2+38, w/2-38):
        box(paint, (x, (y+561)/2+24, -30), (37, y+561, 30))
        box(paint, (x, 19, 0), (54, 26, 565))
        for z in (-260, 260):
            cushion('rubber', (x, 8, z), (63, 16, 54), 5)
        sweep('cast', [(x, 28, -235), (x, 287, -42)], 10)
    box('cork', (0, y+206, -7.5), (w-14, 412, 15))
    for s in (-1, 1):
        box(paint, (s*(w/2-9), y+206, -4), (18, 436, 25))
        box(paint, (0, y+206+s*212, -4), (w-36, 12, 25))
        box(paint, (s*(w/2-38), y-79, 71), (24, 26, 190))
        sweep('cast', [(s*(w/2-38), y-247, -25), (s*(w/2-38), y-80, 134)], 8)
    box('wood', (0, y-55, 75), (w, 22, 217))
    box('putty', (0, y+506, -4), (w-22, 151, 20))
    plate((0, y+506, 6), w-26)


def intake():
    easel(y=945)
    sheet(0, (-153, 1143, 0), (0, 0, 1), 'pin', 1.25)
    sheet(1, (148, 1160, 0), (0, 0, -4), 'pin', 1.17)
    receiver((-251, 901, 56), 10, 'portable')
    # Ticket pads and a matching pair of children's mittens suspended by yarn.
    box('wax', (-98, 908, 86), (118, 14, 54), angles=(0, 7, 0))
    label((-98, 915.3, 86), 105, 25, uv(4), (-90, 7, 0))
    sweep('marigold', [(43, 823, 190), (44, 901, 190), (47, 905, 170),
                       (74, 905, 127), (128, 905, 85), (185, 905, 130),
                       (198, 905, 177), (200, 899, 191), (200, 781, 191)], 3.5)
    for x, y, s in [(43, 827, 1), (200, 787, -1)]:
        with at((x, y, 191), (0, 0, s*9)):
            cushion('marigold', (0, -73, 0), (78, 135, 43), 18, 16, soft=4, taper=-.045)
            cushion('marigold', (-s*39, -70, 0), (32, 68, 34), 15, 14,
                    (0, 0, -s*30), soft=3)
            cushion('canvas', (0, -13, 0), (76, 29, 48), 21, 6, soft=2)
            for j in range(-3, 4):
                cyl('marigold', (j*8, -13, 23), 2, 25, 6)
    return ('JCC', 'FAMILY SERVICES', 'SAFEGUARD   /   KEEP YOUR TICKET'), 'FAMILY COPY', (0, 1120, 0), [
        'Family services easel', 'Matching string mittens', 'Split ticket pad', 'Portable receiver']


def dray():
    wheels(409, 182)
    box('gunmetal', (0, 143, 0), (1070, 30, 538))
    for j in range(5):
        box('wood', (0, 169, (j-2)*107), (1058, 22, 105))
    for s in (-1, 1):
        box('iron', (-503, 249, s*211), (46, 174, 40))
    sweep('cast', [(-503, 286, 211), (-530, 960, 211), (-530, 982, 203),
                   (-530, 994, 185), (-530, 994, -185), (-530, 982, -203),
                   (-530, 960, -211), (-503, 286, -211)], 15, 14)
    cyl('rubber', (-530, 994, 0), 18, 286, 16, (90, 0, 0))


def filter_crate(x, y, z):
    with at((x, y, z)):
        box('kraft', (0, 122, 0), (439, 244, 424), 2.4)
        box('canvas', (0, 240, 0), (448, 17, 433))
        box('wax', (0, 250, 0), (448, 12, 433))
        for s in (-1, 1):
            box('wood', (s*192, 114, 214), (39, 228, 15))
            for h in (18, 208):
                pin(s*192, h, 222, 4, 'iron')
            for side in (-1, 1):
                box('green', (s*134, 113, side*213), (16, 226, 3))
            box('green', (s*134, 256, 0), (16, 2, 435))
            box('green', (s*134, 241, 217), (16, 31, 2))
        label((0, 121, 212.2), 224, 56, uv(4))
        box('red', (13, 125, 213), (13, 217, 1), 0, (0, 0, -32))


def mill():
    dray()
    for level in range(3):
        for s in (-1, 1):
            filter_crate(s*228+12+(-1)**level*7, 180+257*level, 9*level-5*s)
    plate((0, 143, 269), 186, 4)
    top = 951
    sheet(0, (-283, top, 19), (-90, 6, 0))
    sheet(1, (-20, top, 11), (-90, -4, 0), 'book')
    receiver((339, top, -24), -9, 'portable')
    # Direction board on the handcart, outside the six sealed cases.
    for x in (-379, 416):
        box('oak', (x, 645, -244), (30, 930, 29))
    plate((18, 1049, -229.5), 828)
    return ('Lifeline', 'WATER FILTERS', 'L-82   /   AWAIT PICKUP'), 'L-82    FILTERS', (0, 962, 0), [
        'Platform handcart', 'Booked filter case', 'Mill clipboard', 'Mileage book', 'Portable receiver']


def relay():
    bench()
    receiver((327, 770, -36), -9)
    # Orders share a portable clamping frame, kept clear of the controls.
    for x in (-439, 35):
        box('iron', (x, 764, -216), (68, 86, 30))
        cyl('steel', (x, 968, -216), 13, 375, 14)
    box('green', (-202, 973, -196), (557, 355, 17))
    for i, (x, a) in enumerate([(-331, 1), (-72, -3)]):
        sheet(i, (x, 973, -187.5), (0, 0, a))
    box('green', (-202, 1205, -196), (557, 112, 17))
    plate((-202, 1205, -187.5), 542)
    # Receiver lead cut during mothballing, wrapped beside the forms.
    for i in range(5):
        ring('rubber', (-287, 775+i*9, 64), 91-i*3, 5, ratio=.84, n=24)
    sweep('rubber', [(-287, 811, 130), (-223, 798, 120), (-111, 777, 149),
                     (7, 775, 91), (90, 775, 89), (174, 802, 43), (208, 817, 33)], 5)
    plate((0, 708, 217), 205, 4)
    return ('JCC', 'REGIONAL RELAY', 'BULLETINS   /   REVISED'), 'ON AIR', (-120, 991, -100), [
        'Folding desk', 'Dual order rack', 'Loose receiver lead', 'Desk receiver']


def jar(x, y, z, cap=True, ribbon=True):
    with at((x, y, z)):
        turn('glass', [(0, 35), (3, 41), (7, 43), (18, 42), (119, 42),
                       (128, 40), (134, 33), (139, 32), (150, 32),
                       (152, 35), (155, 35), (155, 29), (146, 29), (130, 29),
                       (116, 35), (12, 35)], 20)
        for j in range(3):
            ring('mint', (0, 141+j*4, 0), 33, 1.6, n=20)
        if cap:
            cyl('brass', (0, 149, 0), 36, 16, 24)
        if not ribbon:
            return
        ring('blue', (0, 135, 0), 34, 4, n=24)
        for s in (-1, 1):
            sweep('blue', [(0, 135, 34), (s*18, 133, 43), (s*34, 144, 50),
                           (s*16, 146, 51), (0, 136, 44), (s*9, 104, 48),
                           (s*17, 73, 53)], 2.8, 7, 2.1, [0, 0, 1])


def farm():
    bench(style='wood')
    plate((0, 688, 238), 352, local=True)
    for i, (x, z) in enumerate([(-442, -175), (-328, -179), (-223, -176),
                                 (-408, -51), (-284, -50), (-450, 73), (-384, 187)]):
        jar(x, 770, z, i % 3 != 0)
    sheet(0, (-17, 770, 60), (-90, 12, 0), 'book')
    sheet(1, (255, 770, 81), (-90, -8, 0), 'loose')
    receiver((352, 770, -168), -6)
    # Spare lid and hand-lettered ticket under the kitchen book.
    cyl('brass', (440, 777, 28), 36, 14)
    box('wax', (-189, 772, 179), (110, 4, 52), angles=(0, 4, 0))
    label((-189, 774.15, 179), 106, 24, uv(4), (-90, 4, 0))
    return ('Local', 'WIDE LIDS', 'PLEASE BRING THEM BACK'), 'JUNE', (0, 799, 32), [
        'Oak kitchen table', 'Open blue ribbon jar', 'Lidded blue ribbon jar', 'Kitchen book', 'Desk receiver']


def visitor():
    # Inclined interpretive sign. The deck bears on two centred steel standards.
    for x in (-266, 266):
        cushion('cast', (x, 13, 0), (192, 26, 556), 31, 5)
        cyl('spruce', (x, 473, 0), 51, 894, 24)
        cyl('iron', (x, 45, 0), 62, 38, 20)
        cyl('cast', (x, 914, 0), 54, 43, 20)
        for z in (-206, 206):
            cyl('steel', (x, 28, z), 12, 6, 12)
    # Notice board is a sloped aluminium tray. Its low side has a retaining lip.
    with at((0, 970, 0), (-66, 0, 0)):
        box('spruce', (0, 0, -20), (981, 624, 40), 2)
        box('putty', (0, 0, 3), (950, 603, 6))
        plate((0, 181, 6), 855)
        box('spruce', (0, -278, 18), (954, 22, 30))
        sheet(0, (-287, -94, 6), (0, 0, 0), 'pin', 1.18)
        sheet(1, (0, -83, 6), (0, 0, -2), 'tape', 1.12)
        for j in range(4):
            box('kraft', (251+j*2, -199, 12+j*11), (205, 131, 11))
        label((259, -199, 51.0), 190, 70, uv(4))
    # Handset rests against a separate flat cradle at the right side.
    # Fixed below the sign in a gap between the right pad and the side rail.
    box('iron', (424, 927, 125), (101, 34, 77))
    receiver((424, 944, 125), -8, 'portable')
    return ('Eidolon', 'EDEN   /   WETLANDS', 'VISITOR CENTER    +    COUNT CARDS'), 'EGRETS', (0, 1000, 95), [
        'Wetlands lectern', 'Bird count cards', 'Portable receiver']


def headquarters():
    # Open file drawer projects from the face of the cabinet.
    for x in (-392, 392):
        for z in (-206, 111):
            box('rubber', (x, 19, z), (50, 38, 53))
        box('putty', (x*1.093, 420, -48), (23, 770, 420))
    box('putty', (0, 420, -253), (880, 768, 17))
    box('graphite', (0, 75, -53), (854, 89, 404))
    box('putty', (0, 807, -48), (884, 31, 428))
    for j in range(3):
        y = 224+222*j
        z = 282 if j == 2 else 160
        box('iron', (0, y, z-16), (831, 218, 19))
        box('ivory', (0, y, z), (815, 203, 23))
        if j == 2:
            for x in (-396, 396):
                box('steel', (x, y, 119), (12, 183, 279))
            for i in range(7):
                h = 141+i % 3*9
                box('kraft' if i % 2 else 'wax', (0, 690, 153+i*17), (766, h, 12))
                box('kraft', (-305+95*i, 692+h/2, 153+i*17), (98, 24, 10))
        sweep('steel', [(-106, y+5, z+8), (-106, y+5, z+37), (-98, y+5, z+44),
                        (98, y+5, z+44), (106, y+5, z+37), (106, y+5, z+8)], 8, 12)
        plate((-274, y+17, z+11.5), 171, 4)
    plate((0, 287, 171.5), 305)
    sheet(0, (-296, 822.5, -42), (-90, -4, 0), 'book')
    # Blank interoffice envelope with overlapping flap, folded back for indexing.
    with at((-24, 822.5, -54), (0, 3, 0)):
        box('kraft', (0, 5, 0), (243, 10, 345))
        box('wax', (0, 12, -130), (232, 4, 79))
        sheet(1, (0, 14, 18), (-90, 0, 0), 'loose')
    receiver((285, 822.5, -108), -8)
    return ('Eidolon', 'RECORDS HOLD', 'FINANCE   /   LIAISON MAIL'), 'INVENTORY', (0, 833, 49), [
        'Open lateral file', 'Tabbed hanging folders', 'Custody envelope', 'Desk receiver']


def nursery_pot(x, z, rotation):
    with at((x, 732, z), (0, rotation, 0)):
        turn('charcoal', [(0, 45), (8, 47), (115, 63), (118, 68), (134, 68),
                          (135, 62), (106, 59)], 20)
        cyl('oak', (0, 112, 0), 59, 14, 22)
        for i in range(6):
            a = 60*i
            with at((0, 112, 0), (0, a, 0)):
                # Shallow folded leaves, sunken mid-rib and alternating dead tips.
                t = np.linspace(0, 1, 11)[:, None]
                w = np.sin(t*pi)**.7*16+.6
                x = w*[-1, 0, 1]
                y = 40*t+np.sin(t*2.6)*(110+i*11)-w*[0, .4, 0]
                z = (96+i*5)*t*t+0*x
                leaves = np.stack((x, y, z), axis=2)
                family = ('olive', 'green', 'moss', 'olive', 'wax', 'green')[i]
                surface(family, leaves)
                surface(family, leaves-[0, .22, 0], back=True)
        with at((31, 216, 41), (0, -rotation, -7)):
            cyl('cast', (0, -49, 0), 3, 124, 8)
            box('steel', (0, 8, 3), (55, 29, 3))
            label((0, 8, 4.75), 53, 19, uv(4))


def conservatory():
    bench(1160, 591, 732, 'cart')
    for x, z, a in [(-432, -118, 32), (-202, -108, -12), (-362, 123, 15)]:
        nursery_pot(x, z, a)
    receiver((512, 732, -170), -12, 'portable')
    sheet(0, (6, 732, 21), (-90, 3, 0))
    sheet(1, (301, 732, 14), (-90, -7, 0), 'book')
    # Signs clipped to the bottom shelf lip. Old nursery boxes remain below.
    for x in (-223, 223):
        box('green', (x, 216, 0), (424, 120, 407))
        for s in (-1, 1):
            box('olive', (x+s*192, 262, 207), (18, 198, 15))
    box('green', (0, 231, 260), (719, 153, 19))
    plate((0, 232, 269.5), 701)
    return ('Eidolon', 'NURSERY   /   04', 'TAG RETURN    +    SCHOOL LOANS'), '04', (101, 824, 0), [
        'Nursery trolley', 'Wilted tagged nursery palm', 'School return bin', 'Portable receiver']


def vest(pos, yaw):
    """Folded float foam beneath cloth, opening at the throat, tapes crossing both panels."""
    with at(pos, (0, yaw, 0)):
        sweep('steel', [(-158, -120, 0), (-105, -91, 0), (0, -49, 0),
                        (105, -91, 0), (158, -120, 0)], 6)
        sweep('steel', [(0, -51, 0), (0, -24, 0), (0, -19, 16),
                        (0, -7, 23), (0, 12, 19), (0, 21, 7), (0, 20, -8),
                        (0, 14, -19), (0, -1, -21)], 4)
        cushion('pumpkin', (0, -334, -29), (349, 369, 58), 25, 16, soft=6)
        for s in (-1, 1):
            x = s*93
            cushion('pumpkin', (x, -303, 35), (161, 455, 77), 32, 18, soft=7, taper=-.08)
            cushion('pumpkin', (s*94, -111, -16), (135, 88, 104), 32, 21, soft=6)
            cushion('linen', (s*103, -152, 75), (89, 32, 5), 2, 1)
        for y in (-349, -439):
            cushion('web', (0, y, 6), (369, 35, 152), 43, 3)
            box('rubber', (0, y, 85), (63, 41, 13))
            box('grey', (0, y, 92), (44, 26, 5))


def marina():
    for x in (-503, 503):
        box('oak', (x, 26, 0), (74, 52, 536))
        box('wood', (x, 675, -73), (59, 1270, 61))
    cyl('cast', (0, 1218, -73), 17, 1090, 18, (0, 0, 90))
    vest((-262, 1218, -73), 3)
    vest((198, 1218, -73), -8)
    # Return counter below the vests. The empty span is space for a third hanger.
    box('wood', (0, 617, 65), (979, 40, 370))
    box('oak', (0, 567, 226), (978, 114, 30))
    plate((0, 561, 241), 465, local=True)
    for x in (-475, 475):
        box('oak', (x, 578, 46), (41, 40, 393))
    sheet(0, (-173, 637, 63), (-90, 5, 0))
    sheet(1, (114, 637, 66), (-90, -5, 0), 'loose')
    receiver((353, 637, 135), -16, 'portable')
    for i in range(4):
        ring('canvas', (-374, 644+i*14, 98), 72-i*3, 7, n=24)
    return ('Local', 'LIFE VESTS', 'LOAN DESK   /   RETURN HERE'), 'VESTS', (0, 823, 114), [
        'Return rail and counter', 'Hanging life vest', 'Mooring line coil', 'Portable receiver']

def cable():
    # Cableway work locker. A bundle of sheets still bound in two webbing straps.
    for x in (-454, 454):
        for z in (-203, 203):
            box('iron', (x, 497, z), (37, 994, 37))
            box('rubber', (x, 18, z), (52, 36, 52))
    for y in (144, 978):
        box('cold', (0, y, 0), (974, 44, 512))
    for j in range(4):
        cushion('linen' if j != 2 else 'denim', (-104, 211+j*89, 0),
                (518-j*4, 91, 378), 44, 29, soft=9, taper=(-1)**j*.027)
    for x in (-243, 41):
        cushion('web', (x, 346, 0), (35, 362, 397), 14, 8)
        box('iron', (x, 351, 200), (44, 47, 12))
    box('spruce', (0, 755, 198), (916, 308, 39))
    plate((0, 807, 217.5), 654)
    for i in range(8):
        x = (i-3.5)*100
        box('wax' if i % 2 else 'paper', (x, 671, 227), (83, 124, 19))
        label((x, 659, 236.7), 79, 21, uv(4))
        pin(x, 716, 237, 7)
    sheet(0, (-295, 1000, 12), (-90, 7, 0))
    sheet(1, (-19, 1000, 18), (-90, -4, 0), 'book')
    receiver((268, 1000, -69), -8)
    # Snow collects along one exposed edge, breaking up around the rivets.
    for x in [-437, -406, -362, -301, -271, -216, -148]:
        cushion('cold', (x, 1002, -240), (65+20*cos(x), 11, 35), 17, 4, soft=3)
    return ('Eidolon', 'G04   WINTER LOAD', 'KEEP BOTH HALVES OF EACH STUB'), 'LINEN', (0, 962, 159), [
        'Cableway stub counter', 'Strapped winter bedding', 'Unissued stub block', 'Desk receiver']


def sock(x, y, material, side):
    # The flattening tube turns continuously around the heel. Short, finer
    # sections at the end close over the toe and carry a contrast yarn.
    with at((x, y, 0), (0, 0, 5*side)):
        profile = [(0, 12, 40), (0, 3, 43), (0, -21, 42), (-2, -38, 38),
                   (0, -53, 39), (0, -83, 33), (0, -103, 32)]
        profile += [(46*(1-cos(a)), -112-46*np.sin(a), 34+3*np.sin(2*a))
                    for a in np.linspace(0, pi/2, 10)]
        profile += [(62, -156, 34), (84, -153, 34), (98, -151, 34),
                    (113, -149, 31), (125, -148, 24), (131, -147, 13),
                    (134, -147, 4)]
        p = np.array(profile, dtype=float)
        width = p[:, 2:3, None].copy()
        p[:, 0] *= side
        p[:, 2] = 0
        u = unit(np.cross(np.gradient(p, axis=0), [0, 0, 1]))
        angle = np.linspace(0, 2*pi, 17)[None, :, None]
        rows = p[:, None, :] + width * (u[:, None, :] * np.sin(angle)
               + np.array([0, 0, .34]) * np.cos(angle))
        surface(material, rows[:-4], wrap=True)
        surface('wool', rows[-5:], wrap=True)
        cap(material, rows[0], False)
        cap('wool', rows[-1], True)
        for i in (0, 15):
            cushion('linen', (0, -4-i, 0), (88, 11, 30), 9, 3)
        box('wood', (0, 3, 19), (14, 57, 13))
        cyl('cast', (0, 2, 26), 6, 3, 10, (90, 0, 0))


def housing():
    bench(969, 477, 740, 'wood')
    for x in (-410, 410):
        box('oak', (x, 1031, -194), (35, 582, 33))
    cyl('cast', (0, 1297, -194), 7, 882, 14, (0, 0, 90))
    with at((0, 1297, -194)):
        for x, mat, side in [(-364, 'denim', 1), (-154, 'rescue', 1),
                             (155, 'wool', -1), (364, 'petrol', -1)]:
            sock(x, 0, mat, side)
    plate((0, 662, 196.5), 357, local=True)
    sheet(0, (-277, 740, 23), (-90, 3, 0), 'book')
    sheet(1, (28, 740, 20), (-90, 5, 0), 'loose')
    receiver((294, 740, -26), -18, 'portable')
    for j in range(3):
        cushion('linen' if j else 'wool', (274, 765+j*41, 147), (214, 46, 132),
                16, 13, soft=4, angles=(0, -5+j*4, 0))
    return ('Local', 'PAIR UP', 'RETURN THE SPARES'), 'PAIRS', (0, 969, 0), [
        'Dormitory drying rail', 'Pinned wool sock', 'Folded winter layers', 'Portable receiver']


def carrier():
    # Two-part injection moulded instrument carrier. Recessed latch seats,
    # bonded corners, fold-down grip, locking seal and intact identification.
    cushion('graphite', (0, 115, 0), (449, 230, 317), 27, 10, taper=.015)
    cushion('ink', (0, 232, 0), (466, 13, 334), 32, 4)
    cushion('charcoal', (0, 279, 0), (462, 84, 332), 30, 11, taper=-.01)
    for s in (-1, 1):
        x = s*163
        for z in (-112, 112):
            cushion('ink', (s*213, 121, z), (36, 218, 54), 13, 10)
        box('rubber', (x, 222, 165), (58, 108, 27))
        box('cast', (x, 216, 183), (39, 76, 15))
        cyl('steel', (x, 252, 190), 8, 51, 16, (0, 0, 90))
        pin(x, 198, 192)
        cyl('cast', (x, 238, -164), 14, 88, 14, (0, 0, 90))
        box('graphite', (x, 322, 0), (36, 14, 278))
    sweep('gunmetal', [(-96, 211, 160), (-96, 211, 205), (-86, 211, 216),
                       (86, 211, 216), (96, 211, 205), (96, 211, 160)], 10, 12)
    cyl('rubber', (0, 211, 216), 15, 139, 20, (0, 0, 90))
    plate((0, 100, 159), 340)
    label((0, 321.2, 0), 241, 79, uv(4), (-90, 0, 0))
    sweep('red', [(156, 195, 193), (139, 154, 197), (157, 141, 196), (173, 182, 193)], 3)
    box('red', (149, 138, 197), (49, 39, 5), angles=(0, 0, -8))
    label((149, 138, 200), 41, 19, uv(4), (0, 0, -8))
    # Recessed instrument window and temperature strip.
    box('ink', (0, 323, -86), (145, 9, 64))
    box('glass', (0, 329, -86), (120, 5, 47))
    for i in range(10):
        box('cold', (-49+i*11, 332, -88), (3, 1, 16 if i % 3 else 26), 0)


def research():
    bench(1170, 567, 800, 'cart')
    with at((-309, 800, -33), (0, 5, 0)):
        carrier()
    sheet(0, (72, 800, 44), (-90, 0, 0))
    sheet(1, (343, 800, 47), (-90, -9, 0), 'tape')
    receiver((471, 800, -173), -7, 'portable')
    for j in range(2):
        box('cold', (256, 214+j*116, 0), (364, 116, 274))
        label((256, 213+j*116, 137.2), 219, 64, uv(4))
    return ('Redline', 'TRANSFER HOLD', 'COLD ADAPTATION   /   R-16'), 'R-16', (-52, 973, 128), [
        'Cold transfer trolley', 'Sealed instrument carrier', 'Broken custody set', 'Portable receiver']


def split_glove():
    """Five softened leather channels, dropped cuff with a visibly split seam."""
    cushion('skin', (0, 18, 0), (119, 35, 102), 17, 12, soft=5)
    cushion('canvas', (0, 19, 80), (115, 36, 72), 13, 14, soft=4)
    for j in range(4):
        cushion('skin', (j*28-42, 13, -77), (28, 24, [85, 104, 99, 74][j]),
                11, 9, (0, (2-j)*4, 0), soft=2)
    cushion('skin', (64, 15, -14), (35, 29, 91), 14, 11, (0, -35, 0), soft=4)
    sweep('ink', [(-29, 35, 46), (-23, 37, 73), (-28, 36, 84), (-23, 31, 111)], 3, 6)
    for i in range(4):
        box('thread', (-24, 37, 54+i*9), (14, 1, 2), 0, (0, 18, 0))


def plant():
    # Stores crate and bearing block, heavy packing bands on the two deliveries.
    for x in (-263, 263):
        for z in (-189, 189):
            box('oak', (x, 42, z), (479, 84, 84))
        box('wood', (x, 103, 0), (496, 38, 522))
        for y in (260, 559):
            box('oak', (x, y, 0), (481, 276, 498))
            for z in (-213, 213):
                box('wood', (x, y+149, z), (498, 22, 78))
            for s in (-1, 1):
                box('wood', (x+192*s, y, 254), (63, 276, 18))
                for offset in (-109, 109):
                    pin(x+192*s, y+offset, 265, 5)
                box('iron', (x+s*108, y, 250), (18, 279, 3))
        box('wood', (x, 735, 0), (492, 35, 511))
    plate((-263, 548, 249), 210)
    plate((263, 251, 249), 210, 4)
    for x in (-371, -101):
        cyl('steel', (x, 787, -153), 74, 69)
        cyl('iron', (x, 822, -153), 49, 6)
        ring('steel', (x, 827, -153), 33, 7, n=20)
    with at((-357, 752.5, 95), (0, -19, 0)):
        split_glove()
    sheet(0, (-121, 752.5, 82), (-90, 0, 0), 'loose')
    sheet(1, (149, 752.5, 24), (-90, -6, 0))
    receiver((393, 752.5, -16), -7, 'portable')
    return ('Eidolon', 'STORES', 'TURBINE   /   BEARINGS'), 'FRAGILE', (0, 780, 46), [
        'Banded turbine shipping skid', 'Bearing block', 'Split work glove', 'Portable receiver']

def reel(pos, wire=False):
    """Retained archive reels and a repaired take-up spindle."""
    with at(pos):
        for y in (4, 39):
            cyl('cast' if wire else 'kraft', (0, y, 0), 75, 8, 22)
        cyl('web' if wire else 'oak', (0, 20, 0), 61, 31, 20)
        cyl('ink', (0, 43, 0), 18, 3, 18)
        for i in range(5):
            with at(angles=(0, 72*i, 0)):
                cyl('charcoal', (0, 43, 45), 13, 2, 14)


def operations():
    # The receiver is supported on a rack shelf at the back, with the copy log
    # within reach below it. Two small guides route a later replacement lead.
    bench(1060, 590, 759, 'fold')
    for x in (-459, 459):
        box('graphite', (x, 937, -174), (34, 356, 213))
        for y in (785, 888, 1089):
            pin(x, y, -67, 6)
    box('iron', (0, 1085, -176), (891, 31, 227))
    box('green', (0, 993, -81), (905, 179, 24))
    plate((0, 991, -69), 772)
    receiver((-212, 1100.5, -183), 0, 'repaired')
    for i in range(2):
        reel((97+166*i, 1100.5, -178), i == 0)
    sheet(0, (-198, 759, 91), (-90, 5, 0), 'book')
    sheet(1, (117, 759, 91), (-90, -7, 0))
    for j in range(3):
        box('wax', (341, 778+j*39, 88), (149, 38, 188))
        label((341, 778+j*39, 182.2), 124, 32, uv(4))
    return ('JCC', 'CONTINUITY', 'DUTY LOG   /   STATION COPIES'), 'ARCHIVE', (-78, 997, 0), [
        'Continuity copy desk', 'Repaired receiver', 'Archive reels', 'Archive sleeves']


def garage():
    bench(997, 564, 829, 'cart')
    for j in range(4):
        box('green', (0, 241+j*159, 0), (833, 155, 481))
        box('spruce', (0, 246+j*159, 240), (824, 144, 17))
        box('cast', (0, 291+j*159, 261), (747, 18, 43))
    plate((0, 691, 248.5), 417)
    sheet(0, (6, 829, 36), (-90, -8, 0))
    sheet(1, (275, 829, 26), (-90, 5, 0), 'loose')
    receiver((-297, 829, -190), 0, 'portable')
    for j in range(3):
        x = -401+j*88
        box('kraft', (x, 847, 91), (76, 36, 140))
        label((x, 865.2, 96), 70, 31, uv(4), (-90, 0, 0))
        for k in range(j+1):
            ring('rubber', (x, 836+k*13, -40), 31, 7, n=24)
    return ('Lifeline', 'RAIL SHOPS', 'HOLD EMPTY SLEEVES'), 'LOT 6', (0, 878, 35), [
        'Mobile seal cabinet', 'Pump sleeve', 'Open seal set', 'Portable receiver']


def quarters():
    bench(898, 548, 735, 'wood')
    plate((0, 656, 232), 358, local=True)
    # A donated work-shirt pocket remains on a quilt. The uneven folded edge
    # drapes over the pack of uncut squares, with the little paper still visible.
    for i in range(3):
        cushion('wool' if i == 1 else 'linen', (244, 767+i*62, 9), (357, 63, 443),
                28, 19, soft=7, taper=.015)
    for i, mat in enumerate(('denim', 'petrol', 'rescue', 'canvas', 'linen', 'olive')):
        with at((159+i % 2*166, 925, (i//2-1)*137)):
            cushion(mat, (0, 0, 0), (165, 9, 139), 13, 3, soft=3)
            sweep('thread', [(-78, 5, -62), (78, 5, -62), (78, 5, 62),
                             (-78, 5, 62), (-78, 5, -62)], 1.3, 6, loop=True)
            if i == 0:
                box('paper', (0, 6, -38), (44, 3, 39), angles=(0, -17, 0))
                cushion('petrol', (0, 10, 4), (98, 8, 86), 14, 3, soft=3)
                for s in (-1, 1):
                    sweep('linen', [(s*43, 14, -38), (s*43, 14, 24), (0, 14, 49)], 1.4, 6)
    receiver((-321, 735, -170), 11, 'portable')
    sheet(0, (-319, 735, 68), (-90, 0, 0), 'loose')
    sheet(1, (-71, 735, 68), (-90, -4, 0), 'book')
    return ('Local', 'SHIRT POCKETS', 'LEAVE A SQUARE HERE'), 'CLOTH', (0, 851, 56), [
        'Quilt bench', 'Shirt pocket quilt', 'Folded keepsake', 'Portable receiver']


def dispatch():
    easel(924, 822, 'iron')
    sheet(0, (-226, 1034, 0), (0, 0, -2), 'clip')
    sheet(1, (206, 1023, 0), (0, 0, 3), 'pin')
    box('iron', (-4, 1027, 5), (139, 379, 10))
    for i in range(6):
        box('charcoal', (-4, 877+57*i, 14), (128, 53, 8))
        if i < 3:
            label((-4, 877+57*i, 18.5), 119, 42, uv(4))
    receiver((-259, 778, 77), 0)
    reel((243, 778, 84))
    return ('Lifeline', 'FREIGHT STATION B', 'SERVICE BOARD   /   DISPATCH'), 'HOLD', (0, 999, 82), [
        'Service board', 'Mechanical hold slats', 'Archive reels', 'Desk receiver']


def freight():
    dray()
    for x in (-223, 248):
        for y in (318, 595):
            box('kraft', (x, y, 0), (437, 276, 415))
            box('wax', (x, y+115, 0), (447, 36, 425))
            for s in (-1, 1):
                box('canvas', (x+s*153, y, 210), (29, 276, 10))
            label((x, y-31, 208), 213, 72, uv(4))
    for j in range(5):
        jar(-393+j*116, 733, -133, j % 2 != 0, False)
    receiver((345, 733, -139), 0)
    plate((-223, 629, 208), 271)
    sheet(0, (-226, 733, 76), (-90, 0, 0), 'clip', .83)
    sheet(1, (249, 733, 95), (-90, 0, 0), 'loose', .77)
    return ('Lifeline', 'JAR RETURN', 'QUAY   /   CUSTOMS A'), 'LOT 6', (0, 816, 21), [
        'Platform handcart', 'Return cargo carton', 'Washed return jar', 'Desk receiver']


def right_boot():
    # Worn working boot. An open collar and curved vamp preserve the side profile.
    cushion('rubber', (0, 19, 0), (121, 38, 288), 51, 7, soft=2)
    cushion('skin', (0, 65, 0), (116, 81, 283), 50, 24, soft=6)
    with at((0, 0, -66)):
        turn('skin', [(61, 57), (115, 58), (146, 49), (209, 54),
                      (217, 54), (221, 46), (215, 40), (132, 39)], 20, shape=(1, 1.16))
        cyl('web', (0, 134, 0), 39, 8, 18)
        ring('oak', (0, 214, 0), 52, 7, ratio=1.14, n=20)
    for i in range(3):
        y = 124+i*24
        for s in (-1, 1):
            pin(s*23, y, -10, 6, 'brass')
        sweep('canvas', [(-24, y, -7), (2, y+3, 4), (24, y-12, -6)], 3, 6)


def platform():
    bench(985, 598, 718, 'wood')
    plate((0, 643, 257), 324, local=True)
    for j in range(3):
        box('rubber', (-280, 722+j*9, 0), (338, 9, 439), angles=(0, 8-j*4, 0))
    with at((-273, 745, -13), (0, -29, 0)):
        right_boot()
    sheet(0, (22, 718, 44), (-90, -2, 0))
    sheet(1, (311, 718, 72), (-90, 7, 0), 'loose')
    receiver((361, 718, -166), -14, 'portable')
    return ('Local', 'WORK BOOTS', 'HEEL REPAIRS HERE'), 'HALF SOLES', (24, 825, 58), [
        'Gate repair bench', 'Single right boot', 'Salvage sole sheets', 'Portable receiver']

def school_desk():
    easel(840, 932, 'wood')
    sheet(0, (-174, 1133, 1), (0, 0, -2), 'pin', 1.17)
    sheet(1, (135, 1139, 2), (0, 0, 4), 'pin', 1.21)
    receiver((-245, 888, 55), 4, 'portable')
    for i in range(5):
        box('kraft', (154, 891+i*6, 84), (223, 6, 128), angles=(0, 4*i, 0))
    label((154, 918.4, 84), 135, 38, uv(4), (-90, 16, 0))
    return ('JCC', 'EASTERN COMMAND', 'WOODLANDS   /   DUTY DESK'), 'DUTY SLIPS', (0, 1130, 0), [
        'School easel', 'Shift slips', 'Coach receiver']


def school_aid():
    bench(1030, 590, 850, 'wood')
    plate((0, 770, 249), 465)
    sheet(0, (-95, 850, 43), (-90, -8, 0), 'book')
    sheet(1, (192, 850, 37), (-90, 5, 0))
    receiver((-340, 850, -143), 14, 'portable')
    for j in range(4):
        box('wax', (-358, 855+j*10, 97), (142, 10, 79), angles=(0, 3*j, 0))
    label((-358, 890.4, 97), 111, 26, uv(4), (-90, 9, 0))
    return ('JCC', 'STORES', 'CIVILIAN WINDOW'), 'CLAIM CHECK', (0, 915, 41), [
        'Issue counter', 'Claim checks', 'Ledger', 'Coach receiver']


def school_clinic():
    bench(920, 544, 896, 'cart')
    plate((0, 821, 235), 366)
    for side in (-1, 1):
        for i in range(3):
            cushion('linen', (side*189, 239+63*i, 0), (339, 63, 364), 18, 15, soft=3)
    receiver((294, 896, -164), -7, 'portable')
    sheet(0, (-258, 896, 19), (-90, 5, 0))
    sheet(1, (4, 896, 32), (-90, -9, 0), 'loose')
    return ('JCC', 'NURSE   103', 'FRONT OFFICE'), 'LINEN', (-83, 941, 23), [
        'Nurse trolley', 'Folded linen', 'Intake log', 'Coach receiver']


SITES = {fn.__name__: fn for fn in (intake, mill, relay, farm, visitor, headquarters, conservatory, marina, cable, housing, research, plant, operations, garage, quarters, dispatch, freight, platform, school_desk, school_aid, school_clinic)}


def reissue(assembly, owner, title, detail, ticket):
    """Print a local set of orders onto the same service furniture and fittings."""
    def build():
        _, _, focus, parts = assembly()
        return (owner, title, detail), ticket, focus, parts
    return build


SITES.update({
    'bl_ellis': reissue(dispatch, 'JCC', 'ELLIS AFB', 'WEST   /   MOVEMENT CONTROL', 'HOLD'),
    'bl_mercy': reissue(housing, 'Local', 'LOST CLOTHING', 'MERCY   /   SCHOOL TRANSPORT', 'LOST'),
    'bl_boneyard': reissue(garage, 'JCC', 'TAIL 18', 'SALVAGE HOLD', 'SEALED'),
    'bl_sunfield': reissue(relay, 'Local', 'BUS C', 'ISOLATE BEFORE SERVICE', 'TRIP'),
    'bl_quarry': reissue(plant, 'Local', 'BLACKROCK', 'LEVEL 6    /    CRUSHER', '606'),
    'bl_site09': reissue(research, 'Eidolon', 'RECEIVING', 'SITE 09   /   CUSTODY', '09-41'),
    'bl_range': reissue(operations, 'JCC', 'RANGE CONTROL', 'TIMING ARRAY   /   04', '21:08'),
    'bl_haven': reissue(school_clinic, 'JCC', 'CAMP HAVEN', 'WARD   /   TRIAGE', 'LINEN'),
})
