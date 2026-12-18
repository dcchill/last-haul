"""Ellis courier parcels, field books and removable electronics in millimetres."""
from form import at, cushion, cyl, hard_box as box, label, ring, sweep, turn
import press


PACKETS = {
    'bl_west_orders': ('JCC-W', 'MOVEMENT ORDERS', 'ELLIS AFB', 'fir', press.BLUE),
    'bl_ellis_records': ('MERCY SPRINGS', 'ELLIS INCIDENT', 'DISPATCH  /  2035', 'kraft', press.RED),
    'bl_haven_triage': ('CAMP HAVEN', 'TRIAGE', 'WARD  /  03', 'linen', press.RED),
    'bl_quarry_plans': ('BLACKROCK', 'SURVEY', 'BENCH 06', 'skin', press.INK),
    'bl_blueprint': ('ARRAY 04', 'EXPERIMENTAL', 'TIMING  /  REV C', 'denim', press.BLUE)
}


def packet(key):
    heading, title, stamp, backing, ink = PACKETS[key]
    blueprint = key == 'bl_blueprint'
    book = key in ('bl_quarry_plans', 'bl_ellis_records')
    p = press.Plate(key, press.BLUE if blueprint else press.CREAM, 480, 640)
    if blueprint:
        ink = press.CREAM
        for i in range(24, 472, 16):
            p.d.line((i, 211, i, 568), '#456987')
        for j in range(216, 576, 16):
            p.d.line((20, j, 455, j), '#456987')
        for i in range(4):
            x = 110 + i*99
            p.d.ellipse((x-29, 259, x+29, 317), outline=ink, width=3)
            p.d.line((x, 289, x, 398-i*14, 240, 398-i*14, 240, 440), ink, 3)
        p.d.rectangle((97, 441, 383, 536), outline=ink, width=4)
        p.text(117, 461, 246, 56, '09-41', ink, True)
    else:
        p.band(0, 96, ink)
        if key == 'bl_quarry_plans':
            for j in range(7):
                p.d.polygon([(24+17*j, 290+12*j), (144+9*j, 193+18*j),
                             (441-12*j, 251+17*j), (395-18*j, 508-19*j),
                             (254, 533-19*j), (96+14*j, 464-12*j)], outline='#897d69', width=3)
            p.d.line([(272, 363), (369, 252), (372, 202), (449, 203)], press.RED, 6)
            p.text(200, 322, 80, 52, '06', ink, True)
        elif key == 'bl_haven_triage':
            p.d.rectangle((206, 245, 279, 483), ink)
            p.d.rectangle((124, 328, 361, 400), ink)
        elif key == 'bl_ellis_records':
            for i in range(8):
                y = 241+i*40
                p.d.line((24, y, 456, y), '#897d69', 2)
                p.text(32, y-29, 63, 23, '%02d' % (i+1), press.INK, True)
                p.d.rectangle((110, y-24, 149+i*11%54, y-11), press.INK)
                p.d.rectangle((223, y-24, 362-i*17%64, y-11), press.INK)
                p.d.rectangle((404, y-28, 426, y-6), outline=ink, width=2)
                if i not in (2, 7):
                    p.d.line([(405, y-19), (414, y-12), (434, y-33)], press.BLUE, 4)
        else:
            for i, line in enumerate(('01    HAVEN     MEDICAL', '02    RANGE     CARGO')):
                y = 252+i*83
                p.text(39, y, 402, 35, line, ink, True)
                p.d.line((36, y+54, 445, y+54), '#897d69', 2)
            p.d.ellipse((309, 407, 430, 528), outline=press.RED, width=4)
            p.text(320, 448, 99, 34, 'WEST', press.RED)
        p.d.rectangle((59, 553, 423, 625), outline=ink, width=4)
    margin = 79 if blueprint else 22
    p.text(margin, 18, 458-margin, 60, heading, press.CREAM)
    p.text(margin, 116, 458-margin, 63, title, ink)
    p.text(70, 572, 340, 37, stamp, ink, True)
    p.write()
    thickness = 12 if book else 4
    cushion(backing, (0, 1.6, 0), (221, 3.2, 292), 4, .55)
    for j in range(4):
        cushion('paper', (0, 3.2+(j+.5)*thickness/4, 0), (207, thickness/4, 278),
                1.5, .15, (0, (3-j)*.49, 0))
    y = 3.2+thickness
    label((0, y+.14, 0), 203, 272, angles=(-90, 0, 0))
    if blueprint:
        cyl('denim', (-91, 14, 0), 14, 284, 36, (90, 0, 0))
        for z in (-101, 101):
            ring('paper', (-91, 14, z), 14, 1, (90, 0, 0))
    elif book:
        cushion(backing, (-108, y*.5, 0), (19, y+2, 292), 9, 6)
        for z in (-110, -92, 92, 110):
            box('brass', (-108, y+1.1, z), (9, .4, 3))
    elif key == 'bl_haven_triage':
        # Numbered wrist tags on a thin split ring above the register.
        for j, angle in enumerate((-20, -7, 9)):
            with at((-99, y+j*2+1, -99), (0, angle, 0)):
                cushion('kraft' if j == 1 else 'paper', (0, 0, 40), (34, 1.8, 98), 4, .3)
                cyl('brass', (0, 1, 0), 4, .3, 16)
                box('red', (0, .99, 74), (32, .3, 7), 0)
        ring('steel', (-105, y, -99), 10, 1.1, (90, 0, 0))
    else:
        for z in (-91, 91):
            cyl('brass', (-98, y+.5, z), 5, .9, 20)
            ring('iron', (-103, y*.5, z), 9, 1.3, (90, 0, 0))


def module(key):
    # A screwed cover seats against a dark gasket. The connector sits in a
    # recessed metal collar. Guard rails stand proud on the two field units.
    w, d, h, paint, name, number, ink = {
        'bl_prototype': (207, 125, 52, 'pine', 'TELEMETRY', 'ARRAY 04', press.SEA),
        'bl_eidolon_data': (92, 64, 17, 'ivory', 'SITE 09', '09-41', press.SEA),
        'bl_aircraft_recorder': (201, 112, 68, 'signal', 'RECORDER', 'TAIL 18', press.RED),
        'bl_sunfield_relay': (85, 71, 41, 'navy', 'BUS C', 'TRANSFER', press.BLUE),
    }[key]
    large = w > 100
    small = key == 'bl_eidolon_data'
    press.tag(key, 'EIDOLON' if small else 'ELLIS   /   SERVICE', name, number, ink)
    cushion(paint, (0, h*.43, 0), (w, h*.86, d), 5, 1.25, taper=.012)
    cushion('rubber', (0, h*.86+.6, 0), (w+.4, 1.2, d+.4), 4, .2)
    cushion('cast' if large else paint, (0, h*.93+.6, 0), (w+1, h*.14-1.2, d+1), 5, .88)
    label((0, h+.2, 0), w*.69, w*.34, angles=(-90, 0, 0), mat='film')
    for side in (-1, 1):
        for end in (-1, 1):
            x, z = side*(w/2-7), end*(d/2-7)
            cyl('steel', (x, h, z), 2.6, 1.2, 14)
            box('ink', (x, h+.7, z), (3, .2, .7), 0, (0, side*21, 0))
        if large:
            x = side*(w/2-18)
            for z in (-41, 41):
                box('gunmetal', (x, h+2, z), (15, 4, 15))
            sweep('iron', [(x, h+3, -41), (x, h+16, -41), (x, h+20, -38),
                           (x, h+21, -34), (x, h+21, 34), (x, h+20, 38),
                           (x, h+16, 41), (x, h+3, 41)], 4.3, 12)
    if small:
        box('ink', (0, 8, d/2), (52, 11, 6))
        for x in range(-21, 22, 3):
            box('brass', (x, 8, d/2+3), (1.7, 6, .8))
        return
    for x in (-w*.22, w*.22):
        with at((x, h*.44, d/2), (90, 0, 0)):
            turn('steel', [(-1, 12), (2, 12), (3, 10), (10, 10), (11, 9),
                           (11, 8), (10, 7), (3, 7)], 24, False)
            cyl('ink', (0, 3, 0), 7, 2)
            for j in (-3, 3):
                cyl('brass', (j, 6, 0), 1, 5, 10)
    if key == 'bl_prototype':
        for j in range(-3, 4):
            box('gunmetal', (0, h*.44+j*5, d*.5+1), (45, 2, 5), .2)


def build(key):
    if key in PACKETS:
        packet(key)
    else:
        module(key)
