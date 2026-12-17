"""Three-point FAST shroud and folding mount. Dimensions in mm on the H-7 shell."""
import numpy as np

import jcc_common  # Registers JCC hardware and textile stock.
from form import at, cap, cyl, hard_box, stock, surface, sweep, turn, unit

CAST = stock('j_shroud_cast', '574e3f', .54, .18)
RECEIVER = stock('j_shroud_bronze', '796858', .39, .65)
EDGE = stock('j_shroud_edge', '978570', .32, .76)
PARK = stock('j_shroud_oxide', '242529', .44, .51)
CORD = stock('j_shroud_shockcord', '857051', .82, 0, 1)


def _seat(x, y):
    """Depth of the helmet in the receiver's plane, including the supraorbital flare."""
    c, s = np.cos(np.radians(23)), np.sin(np.radians(23))
    z = -1.2 - .0066*(y-7)**2 - .0072*x*x
    for _ in range(4):
        h = 146 + c*y + s*z
        flare = np.clip((127-h)/76, 0, 1)*4
        k = np.sqrt(1 - (np.maximum(0, h-124)/90)**2)
        az = np.sqrt(1 - (x/(102*k+flare))**2)
        z += .62*(az*(118*k+flare) + 4*az**6 - 120 + s*y - c*z)
    return z


def _facing(x, y):
    # Bosses bed flat against the three fixing points. A short draft joins
    # the wings to the flat shoulder underneath the replaceable insert.
    t = np.maximum((np.abs(x)-18)/10, (y-20)/11).clip(0, 1)
    return 5.7*(1-t) + (_seat(x, y)+4.2)*t


def _frame(mat, half, seat=False):
    """Loft the casting around a through opening. Contours start at the lower centre."""
    q = np.array(half, dtype=float)
    full = np.vstack([q, q[-2::-1]*[-1,1,-1,1]])
    outer, inner = full[:,:2], full[:,2:]
    d = unit(inner-outer)
    e = 1.0 if seat else .41

    def row(points, front, lift=0):
        x, y = points.T
        if seat:
            depth = _facing(x, y) if front else _seat(x, y)-1
        else:
            depth = np.full(len(points), 8.2 if front else 4.9)
        return np.column_stack([x,y,depth+lift])

    rear = row(outer, False)
    rim = row(outer, True, -e)
    top = row(outer+d*e, True)
    throat = row(inner-d*e, True)
    lip = row(inner, True, -e)
    wall = row(inner, False)
    # Split the faces at the cuts. The chamfers retain a narrow polished edge.
    surface(mat, [rear, rim], wrap=True)
    surface(mat, [rim, top], wrap=True, wear=[.25,.59])
    face = [top]
    if seat:
        face += [row((1-t)*outer+t*inner, True) for t in (.28,.50,.75)]
    surface(mat, face+[throat], wrap=True)
    surface(mat, [throat, lip], wrap=True, wear=[.74,.26])
    surface(mat, [lip, wall], wrap=True)
    surface(mat, [wall, rear], wrap=True)


def _lug(mat, profile):
    """An asymmetric casting built from chamfered XZ cross sections."""
    rings = []
    for y,left,right,z0,z1 in profile:
        e = min(.55,(right-left)*.2,(z1-z0)*.23)
        ring = [(left+e,z1),(right-e,z1),(right,z1-e),(right,z0+e),
                (right-e,z0),(left+e,z0),(left,z0+e),(left,z1-e)]
        rings.append([(x,y,z) for x,z in ring+[ring[0]]])
    q = np.array(rings)
    for i in range(8):
        surface(mat, q[:,i:i+2])
    cap(mat, q[0], False)
    cap(mat, q[-1], True)


def _receiver():
    # Broad bottom buttress, two swept fixing ears and the narrower top boss.
    _frame(CAST, [
        (0,-33,     0,-25), (13,-33,    7,-25), (18,-32,    11,-25),
        (20,-29,   12,-24), (21,-22,   13,-21), (23,-19,  13.5,-18),
        (29,-17,   14,-15), (36,-15,   14,-13), (40,-13,  14,-11),
        (42,-10,   14,-9),  (42,-7,    14,-7),  (40,-3,   14,-5),
        (34,5,     14,-2),  (31,9,     14,2),   (27,11,   14,6),
        (22,12,    14,9),   (19,17,    14,13),  (17,22,   13,16),
        (10,31,    12,18),  (7,37,     10,19),  (4,40,     7,19),
        (0,41,      0,19)], True)
    # The removable bronze frame has a flared lower seat, two smaller screws
    # either side of the opening and a hooked stop below the upper release slot.
    _frame(RECEIVER, [
        (0,-31,     0,-26), (10,-31,    6,-26), (16,-31,    8,-25),
        (18,-29,    9,-24), (18,-21,    9,-21), (17,-18,   10,-19),
        (17,-15,   12,-16), (17,2,     12,4),   (16,9,     11,6),
        (15,13,    10,7),   (10,13,     7,7),   (7,13,      6,6.5),
        (4,14,      4,4),   (2,14,      2,3),   (0,14,      0,3)])
    _lug(RECEIVER, [(-31,-16,16,7,10),(-30,-17,17,7,12),
                    (-27,-16,16,7,12),(-26,-14,14,7,10)])
    _lug(RECEIVER, [(17,-15,15,5,9),(18,-16,16,5,11.5),
                    (22,-13,13,5,10.5),(23,-12,12,5,8)])
    for s in (-1,1):
        # Open slot between the upper hook and the sprung latch.
        with at((s*13,0,0)):
            _lug(RECEIVER, [(10,-2,2,5,8.2),(17,-2,2,5,8.2),
                            (20,-1,1,5,8)])
        # Triangular cheek reinforcements stand proud of the casting.
        x = 19*s
        _lug(CAST, [(-18,x-1,x+1,1,7),(-15,x-2,x+2,1,9),
                    (0,x-2,x+2,1,8),(7,x-1,x+1,2,6)])
        cyl(PARK,(s*13,-22,8.3),2.4,.7,12,(90,0,0))
        cyl('j_metal',(s*13,-22,8.7),1.4,.28,6,(90,0,0),edge=0)
        hard_box('j_pad',(s*13,-22,8.9),(2.3,.57,.3),angles=(0,0,s*35))


def _socket(x, y):
    """Domed, captive washer and an actual recessed drive, normal to the shell."""
    dx = _seat(x+.5,y)-_seat(x-.5,y)
    dy = _seat(x,y+.5)-_seat(x,y-.5)
    tilt = np.degrees(np.arctan(dy))
    yaw = -np.degrees(np.arctan(dx))
    with at((x,y,_seat(x,y)+3.5),(tilt,yaw,0)):
        cyl(PARK,(0,0,.7),5.6,1.6,16,(90,0,0))
        with at((0,0,1.1),(90,0,0)):
            turn(RECEIVER,[(0,5),(1.3,5),(1.7,4.7),(2.4,3.5),
                           (2.65,1.8),(2.48,1.55)],16,False)
            turn(EDGE,[(2.4,1.63),(2.53,1.5),(2.52,1.3)],12,False)
            turn(PARK,[(1.55,1.35),(2.52,1.35)],6)


def _retention(s):
    # A shock cord leaves the top casting, runs beside the cheek, doubles
    # back under the lug and terminates in a sleeved loop and sprung clip.
    def path(points):
        return [(s*x,y,z) for x,y,z in points]

    sweep(CORD,path([(17,21,2),(19,20,5),(22,15,5),(23,7,4),
          (23,0,3),(24,-12,2),(25,-17,0),(26,-19,-2),
          (28,-19,-4),(29,-17,-5),(30,-11,-2),(30,-6,0),
          (29,-3,1),(28,-2,3),(28,-3,5),(29,-5,5),(30,-10,2)]),1.48,7)
    sweep(PARK,path([(29.8,-14,-3),(30,-10,-1),(30,-7,1),
                     (29.4,-6,1.8)]),2.85,9,1.13,(1,0,0))
    # Cast anchor loop and blackened clip, with the wire gate on the inside.
    sweep(CAST,path([(25,4,-2),(27,5,.5),(30,6,.5),(32,5,-1),
                     (33,3,-5)]),2.25,7)
    hook = path([(28,-4,2),(29,-3,5),(30,2,6),(31,6,4),(30,8,1),
                 (29,8,-2),(28,6,-3),(27,3,-2),(27,-2,1),(28,-4,2)])
    sweep(PARK,hook,1.44,7,loop=True,axis=(1,0,0))
    sweep('j_metal',path([(28,-3,3),(27,0,5),(28,3,5),(30,5,4)]),.65,6)


def _bridge():
    """Folding carriage connects the insert to the underside of the stowed shoe."""
    _lug(PARK,[(-27,-13,13,8,11),(-23,-14,14,8,14),
               (4,-14,14,7,15),(16,-13,13,8,11)])
    cyl('j_metal',(0,1,16),5.7,35,16,(0,0,90))
    for s in [-1,1]:
        x = s*11.5
        _lug('j_poly',[(-21,x-2,x+2,10,14),(-11,x-3,x+3,12,18),
                        (2,x-3,x+3,12,19),(6,x-2,x+2,12,16)])
        cyl(PARK,(s*17,1,16),4,3,12,(0,0,90))
        cyl(EDGE,(s*18.7,1,16),2.7,1,12,(0,0,90))
        cyl(PARK,(s*19.3,1,16),1.5,.4,6,(0,0,90),edge=0)
    _lug('j_metal',[(-2,-6,6,13,19),(3,-8,8,15,21),
                     (9,-9,9,17,23),(15,-9,9,14,19)])
    # Shoe centre in the receiver frame is (0,16.72,19.22). Match the
    # underside by adding the 36 degree stow angle to the 23 degree draft.
    with at((0,16.72,19.22),(59,0,0)):
        hard_box(PARK,(0,-3,0),(22,4,21))
        for s in (-1,1):
            hard_box('j_metal',(s*10.7,-.7,0),(2.8,7,18))
            hard_box(EDGE,(s*9,2,0),(3,1.5,15))


def shroud(modular):
    with at((0,146,120),(-23,0,0)):
        _receiver()
        _socket(0,34)
        for s in (-1,1):
            _socket(35*s,-8)
            _retention(s)
        if modular:
            _bridge()
