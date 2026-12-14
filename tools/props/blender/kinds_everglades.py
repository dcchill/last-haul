"""Blackwater marine equipment. Metres, Y up, bow along +Z."""
import math

from mathutils import Vector


def _hoop(b, mat, center, radius, wire, steps=40, sides=6):
    """Continuous bent stock in the XY plane, including the inside wall."""
    def ring(i):
        a = math.tau * i / steps
        radial = Vector((math.cos(a), math.sin(a), 0))
        return [Vector(center) + radial * (radius + wire * math.cos(t)) +
                Vector((0, 0, wire * math.sin(t))) for t in
                (math.tau * j / sides for j in range(sides))]
    faces = []
    first = prev = ring(0)
    for i in range(1, steps + 1):
        nxt = ring(i) if i < steps else first
        for j in range(sides):
            faces.append(([prev[j-1], nxt[j-1], nxt[j], prev[j]], mat, 0.04))
        prev = nxt
    b.round_faces.append((len(b.faces), len(faces)))
    b._emit(faces)


def _mould(b, mat, profile, sides=28, power=1):
    """Closed superellipse loft. Each section gives height, X/Z radii and offset."""
    def shape(v):
        return math.copysign(abs(v) ** power, v)
    faces = []
    prev = None
    for y, w, d, z in profile:
        ring = [(w * shape(math.cos(a)), y, z + d * shape(math.sin(a)))
                for a in (math.tau * j / sides for j in range(sides))]
        if prev is None:
            faces.append((ring, mat, 0))
        else:
            for j in range(sides):
                faces.append(([prev[j-1], ring[j-1], ring[j], prev[j]], mat, 0))
        prev = ring
    faces.append((prev[::-1], mat, 0))
    b.round_faces.append((len(b.faces) + 1, len(faces) - 2))
    b._emit(faces)


def _hull(b, fan=False):
    """Folded skin, raised inner sole, flared chines, rolled gunwale and rubbing strake."""
    trim = "metal_olive" if fan else "wood_dark"
    length = 2.42 if fan else 2.07

    def section(t):
        bow = max(0, (t - .42) / .58)
        w = (1.17 - .29 * bow**3 if fan else .77 - .73 * bow**2) - .035 * (1-t)**3
        bottom = .31 * bow**3 if fan else .06 + .18 * bow**3
        rim = .55 + (.05 if fan else .13) * bow**2
        return w, bottom, rim, (2*t-1)*length

    def cross(t, sign):
        w, y, h, z = section(t)
        return [(sign*w*u, v, z) for u, v in (
            (0,y), (.77,y), (.86,y+.048), (.97,h-.135), (1,h),
            (.96,h), (.92,h-.135), (.82,y+.084), (.75,y+.055), (0,y+.055))]

    for s in (-1, 1):
        strips = [cross(i/24, s) for i in range(25)]
        for start, end in zip(strips, strips[1:]):
            for j in range(9):
                hint = (0,-1,0) if j == 0 else ((0,1,0) if j in (4,8) else (s if j < 4 else -s,0,0))
                b.quad(trim if j in (3,4) else "metal_galv",
                       [start[j], start[j+1], end[j+1], end[j]], hint)
        for j, radius in ((4,.026),(3,.012)):
            b.path("metal_galv", [p[j] for p in strips], radius, 8)
        for t in (.08,.19,.3,.41,.52,.63,.74,.82):
            p = cross(t,s)
            b.path("metal_galv", p[5:10], .019)
            x,y,z = p[4]
            for dz in (-.025,.025):
                b.tube("metal_galv",(x-s*.018,y-.065,z+dz),(x+s*.005,y-.065,z+dz),.009,sides=8)
    for t, s in ((0,-1),(1,1)):
        w,y,h,z = section(t)
        for offset in (0,.03):
            b.quad("metal_galv", [(u*w*k,v,z-s*offset) for u,k,v in
                   ((-1,.79,y),(1,.79,y),(1,1,h),(-1,1,h))], (0,0,s if not offset else -s))
        b.box(trim,(0,h,z-s*.015),(2*w,.046,.056),.008)


def skiff(m):
    b = m.body
    _hull(b)
    for s in (-1,1):
        b.box("rust",(s*.32,.035,-.53),(.055,.07,3.05),.012)
    for z,w in ((-1.48,1.30),(-.18,1.36),(.87,.99)):
        for dz in (-.083,.083):
            b.box("wood",(0,.378,z+dz),(w,.043,.155),.007)
            for s in (-1,1):
                x = s*(w/2-.085)
                b.box("metal_galv",(x,.235,z+dz),(.05,.25,.155),.008)
                b.tube("rust",(x,.397,z+dz),(x,.406,z+dz),.013,sides=10)
    with b.at((0,.427,.08),(0,15,0)):
        b.tube("wood", (0,0,-1.25),(0,0,.76),.021,.028,14)
        b.tube("wood_dark",(0,0,-1.26),(0,0,-1.14),.039,sides=14,ch=.01)
        with b.at(rot=(90,0,0)):
            _mould(b,"wood",[(.69,.025,.018,0),(.86,.079,.016,0),(1.15,.091,.01,0),
                              (1.21,.07,.008,0),(1.23,.035,.006,0)],14)
    _hoop(b,"rust",(0,.603,1.98),.056,.012,20)


def outboard_motor(m):
    b = m.body
    for s in (-1,1):
        x = s*.19
        b.box("wood",(x,.035,0),(.1,.07,.64),.011)
        b.box("wood",(x,.41,.065),(.065,.74,.07),.006)
        b.path("steel_dark",[(x,.06,-.24),(x,.44,.065),(x,.065,.275)],.013,10)
        for y in (.14,.72):
            b.tube("steel_dark",(x,y,.02),(x,y,.144),.016,sides=6)
    for y in (.14,.72):
        b.box("wood",(0,y,.115),(.5,.11,.048),.006)
    for x in (-.086,.086):
        b.path("steel_dark",[(x,.59,-.1),(x,.8,.01),(x,.8,.17),(x,.7,.17)],.024,12)
        b.tube("metal_black",(x,.726,.135),(x,.726,.236),.011,sides=12)
        b.tube("polymer",(x-.04,.726,.23),(x+.04,.726,.23),.012,sides=10)
    _mould(b,"metal_black",[(.063,.006,.03,-.15),(.23,.021,.098,-.13),(.41,.031,.08,-.11),
                            (.65,.051,.088,-.085),(.81,.097,.145,-.092),(.91,.17,.21,-.1)],24,.73)
    _mould(b,"metal_blue",[(.915,.17,.21,-.1),(.94,.183,.222,-.1),(1.08,.18,.214,-.105),
                           (1.15,.164,.194,-.09),(1.19,.125,.15,-.072),(1.206,.07,.09,-.06)],36,.56)
    for y in (.915,.963):
        _mould(b,"polymer",[(y-.012,.185,.224,-.1),(y+.008,.185,.224,-.1)],36,.56)
    for s in (-1,1):
        for i in range(6):
            b.box("metal_black",(s*.179,1.045,-.194+i*.024),(.012,.07,.012),.003,(18,0,0))
    b.path("metal_black",[(.09,.84,0),(.14,.875,.17),(.15,.91,.32)],.022,12)
    for i in range(9):
        z = .2+i*.014
        b.tube("polymer",(.15,.88+(z-.2)*.23,z),(.15,.883+(z-.2)*.23,z+.011),.029,sides=14)
    b.tube("metal_black",(0,.24,-.256),(0,.24,.025),.057,.024,24,ch=.014)
    b.tube("steel_dark",(0,.24,-.318),(0,.24,-.24),.037,sides=18,ch=.008)
    for a in (0,120,240):
        with b.at((0,.24,-.272),(0,0,a)):
            with b.at(rot=(0,24,0)):
                _mould(b,"steel_dark",[(.02,.024,.012,0),(.07,.046,.008,0),(.119,.036,.006,0),
                                       (.139,.015,.004,0)],16)
    _mould(b,"metal_black",[(.39,.09,.136,-.13),(.405,.092,.14,-.13)],20)


def buoy(m):
    b = m.body
    red = "plastic_red"
    _mould(b,red,[(y,r,r,0) for y,r in [(0,.084),(.013,.122),(.045,.164),(.099,.201),
           (.174,.219),(.24,.222),(.325,.22),(.39,.202),(.454,.171),(.515,.11),
           (.55,.071),(.58,.067)]],24)
    _mould(b,"plastic_white",[(y,r,r,0) for y,r in [(.18,.221),(.244,.224),(.32,.222),(.355,.216)]],24)
    for y,r in ((.166,.221),(.363,.215),(.539,.095)):
        b.tube(red,(0,y,0),(0,y+.018,0),r,sides=24,ch=.004)
    b.tube("steel_dark",(0,.57,0),(0,.606,0),.062,.042,20,ch=.006)
    _hoop(b,"rust",(0,.663,0),.064,.015,24,8)


def crab_trap(m):
    b = m.body
    for y in (.014,.404):
        for s in (-1,1):
            b.tube("rust",(-.31,y,s*.31),(.31,y,s*.31),.013)
            b.tube("rust",(s*.31,y,-.31),(s*.31,y,.31),.013)
        for i in range(-5,6):
            u = i*.052
            b.tube("steel_dark",(u,y,-.31),(u,y,.31),.0035,sides=5,caps="")
            b.tube("steel_dark",(-.31,y+.004,u),(.31,y+.004,u),.0035,sides=5,caps="")
    for s in (-1,1):
        for i in range(-6,7):
            x = i*.0516
            rim = abs(i) == 6
            b.tube("rust" if rim else "steel_dark",(s*.31,.014,x),(s*.31,.404,x),
                   .012 if rim else .0035,sides=8 if rim else 5)
            if abs(i) < 3:
                for y in (.118,.30):
                    b.path("steel_dark",[(x,.014 if y < .2 else .404,s*.31),(x,y,s*.31),
                           (x*.62,.21+(y-.21)*.54,s*.14)],.004,5)
            else:
                b.tube("steel_dark",(x,.014,s*.31),(x,.404,s*.31),.004,sides=5)
        for i in range(1,7):
            y = .014+i*.055
            b.tube("steel_dark",(s*.31,y,-.31),(s*.31,y,.31),.004,sides=5)
            for u in (-1,1):
                b.path("steel_dark",[(u*.31,y,s*.31),(u*.155,y,s*.31),
                       (u*.096,.21+(y-.21)*.54,s*.14)],.004,5)
        _hoop(b,"rust",(0,.21,s*.14),.099,.007,24)
        b.path("canvas",[(s*.31,.401,-.22),(s*.23,.426,-.08),(0,.439,.08)],.011,8)
        for j in range(3):
            with b.at((s*.31,.404,-.216+j*.015)):
                _hoop(b,"canvas",(0,0,0),.021,.007,12)
    _hoop(b,"canvas",(0,.425,.08),.027,.009,16)
    b.tube("plastic_yellow",(-.13,.085,0),(.09,.085,.07),.07,sides=20,ch=.021)


def fishing_net_rack(m):
    b = m.body
    for x in (-1.14,1.14):
        b.box("wood_dark",(x,.045,0),(.118,.09,.7),.009)
        b.box("wood",(x,.985,0),(.1,1.83,.09),.007)
        for s in (-1,1):
            b.box("wood_dark",(x,.295,s*.155),(.072,.556,.059),.005,(-s*31,0,0))
        for i in range(5):
            with b.at((x,1.74+i*.023,.024),(90,0,0)):
                _hoop(b,"canvas",(0,0,0),.09,.012,14)
    b.box("wood_dark",(0,1.792,.061),(2.4,.096,.065),.009)

    # Knots share the same sagging surface. Shorter gathered corner on the right.
    def knot(i,j):
        u,v = i/32,j/18
        gather = .31*u**5+.084*math.sin(11*u)
        return (2.13*(u-.5)*(1-.09*v),1.75-.15*math.sin(math.pi*u)-v*(1.28-gather),
                .064+v*(.097*math.sin(14*u)+.063*math.sin(6*v+8*u)))
    for j in range(19):
        for i in range(j%2,33,2):
            for step in (-1,1):
                if j<18 and 0<=i+step<=32:
                    b.tube("canvas",knot(i,j),knot(i+step,j+1),.004,sides=4,caps="")
        if j in (0,18):
            b.path("canvas",[knot(i,j) for i in range(0,33,2)],.012)
    for i in range(0,33,4):
        x,y,z = knot(i,0)
        b.path("canvas",[(x,y,z),(x,1.85,.108),(x,1.85,.019),(x,1.74,.035)],.009)
        x,y,z = knot(i,18)
        b.tube("plastic_red",(x-.053,y,z),(x+.053,y,z),.04,sides=12,ch=.015)


def airboat(m):
    b = m.body
    _hull(b,True)
    dark = "steel_dark"
    for i in range(-5,6):
        b.box("wood_dark",(i*.154,.323,.37),(.149,.044,3.52),.005)
    for s in (-1,1):
        for z in (-.84,-.24,.52,1.37):
            b.box("metal_olive",(s*.71,.19,z),(.078,.26,.078),.007)
        for z in (-.79,-.19):
            b.tube(dark,(s*.44,.34,z),(s*.296,1.26,z),.027,sides=12)
        b.path(dark,[(s*.44,.34,-.79),(s*.3,1.25,-.19),(s*.32,1.49,-.27),
                     (s*.32,1.49,-.76),(s*.3,1.24,-.79)],.019,10)
        b.tube("polymer",(s*.32,1.49,-.32),(s*.32,1.49,-.67),.034,sides=14,ch=.007)
        b.path(dark,[(s*.76,.34,-1.34),(s*.42,.97,-1.44),(s*.76,.34,-2.22)],.033,10)
        b.box("metal_olive",(s*.39,1.04,-1.44),(.275,.46,.47),.055,(0,0,-s*23))
        for j in range(4):
            z = -1.62+j*.118
            b.path("steel",[(s*.46,1.12,z),(s*.62,1.08,z),(s*.66,.89,z)],.032,10)
        b.tube(dark,(s*.66,.89,-1.71),(s*.66,.89,-1.16),.068,sides=16,ch=.01)
        b.path("steel",[(s*.66,.89,-1.16),(s*.71,1.04,-1.12),(s*.71,1.57,-1.16)],.048,12)
        b.tube(dark,(s*.71,1.56,-1.16),(s*.71,1.58,-1.16),.039,sides=16)
        b.path("steel",[(s*.94,.34,.24),(s*.94,.79,.39),(s*.94,.83,1.32),
                        (s*.94,.34,1.55)],.024,12)
    b.box("metal_olive",(0,1.265,-.48),(.669,.067,.65),.02)
    _mould(b,"polymer",[(1.29,.29,.26,-.46),(1.32,.31,.28,-.46),
                         (1.402,.308,.28,-.46),(1.43,.27,.24,-.46)],24,.43)
    with b.at((0,1.38,-.72),(-10,0,0)):
        _mould(b,"polymer",[(0,.28,.065,0),(.21,.31,.074,0),(.49,.28,.062,0),
                             (.54,.211,.05,0)],24,.5)
    b.box(dark,(0,1.041,-1.45),(.64,.705,.54),.061)
    b.tube("metal_galv",(0,1.36,-1.43),(0,1.51,-1.43),.225,sides=24,ch=.022)
    b.tube("steel",(0,1.36,-1.53),(0,1.36,-2.24),.108,sides=24,ch=.021)
    for angle in (32,152,272):
        with b.at((0,1.36,-2),(0,0,angle)):
            with b.at(rot=(0,21,0)):
                _mould(b,"wood",[(.07,.057,.036,0),(.22,.065,.033,0),(.53,.112,.02,0),
                                 (.81,.087,.016,0),(.906,.051,.012,0)],18)
    for z in (-2.185,-1.815):
        _hoop(b,dark,(0,1.36,z),.968,.022,64,8)
        for j in range(1,6):
            _hoop(b,"steel",(0,1.36,z),j*.158,.006,40,5)
    for j in range(32):
        with b.at((0,1.36,-2),(0,0,j*11.25)):
            b.path(dark,[(0,.092,-.185),(0,.968,-.185),(0,.968,.185),(0,.092,.185)],
                   .012 if j%4==0 else .006,5)
    for y in (.7,2.02):
        b.tube(dark,(-.71,y,-2.196),(.71,y,-2.196),.021,sides=10)
    for x in (-.346,.346):
        with b.at((x,1.36,-2.315)):
            _mould(b,"metal_olive",[(-.74,.02,.071,0),(-.632,.028,.131,0),
                                    (.62,.028,.131,0),(.74,.02,.071,0)],16)
            for y in (-.66,.66):
                b.tube("steel",(0,y,-.045),(0,y,.139),.032,sides=10)


def shipping_container(m):
    """20 ft freight container, doors at +z with one standing ajar."""
    b = m.body
    w, h, d = 2.44, 2.6, 6.06
    b.box("metal_red", (0, 0.2, 0), (w - 0.08, 0.1, d - 0.08), 0.015)
    b.box("metal_red", (0, h - 0.04, 0), (w - 0.1, 0.06, d - 0.1), 0.012)
    for sx in (-1, 1):
        for sz in (-1, 1):
            b.box("rust", (sx * (w / 2 - 0.07), h / 2, sz * (d / 2 - 0.07)), (0.14, h, 0.14), 0.02)
        for y in (0.12, h - 0.07):
            b.box("rust", (sx * (w / 2 - 0.05), y, 0), (0.09, 0.14, d - 0.2), 0.012)
        # corrugated side
        b.box("metal_red", (sx * (w / 2 - 0.06), h / 2, 0), (0.03, h - 0.22, d - 0.24))
        for i in range(14):
            z = -d / 2 + 0.34 + i * (d - 0.68) / 13
            b.box("metal_red", (sx * (w / 2 - 0.032), h / 2, z), (0.03, h - 0.28, 0.2), 0.012)
    for y in (0.12, h - 0.07):
        for sz in (-1, 1):
            b.box("rust", (0, y, sz * (d / 2 - 0.05)), (w - 0.2, 0.14, 0.09), 0.012)
    b.box("metal_red", (0, h / 2, -d / 2 + 0.05), (w - 0.24, h - 0.22, 0.04))
    for i in range(6):
        b.box("metal_red", (-0.9 + i * 0.36, h / 2, -d / 2 + 0.025), (0.2, h - 0.3, 0.03), 0.012)
    for sx in (-1, 1):
        door = (sx * 0.56, h / 2, d / 2 - 0.05)
        b.box("metal_red", door, (1.08, h - 0.24, 0.05), 0.012)
        for x in (sx * 0.28, sx * 0.84):
            b.tube("steel_dark", (x, 0.24, d / 2 - 0.012), (x, h - 0.2, d / 2 - 0.012), 0.014, sides=5)
            b.box("steel_dark", (x - sx * 0.07, 1.08, d / 2 - 0.014), (0.18, 0.035, 0.028), 0.006)
    b.box("warning_yellow", (-0.52, 1.9, d / 2 - 0.022), (0.42, 0.2, 0.008))


KINDS = {"skiff": skiff, "outboard_motor": outboard_motor, "crab_trap": crab_trap, "fishing_net_rack": fishing_net_rack,
         "buoy": buoy, "shipping_container": shipping_container, "airboat": airboat}
