"""JCC plate bags, inserts and H harnesses. Dimensions in mm, +Z to the chest.

The shared lower datum is 195 mm above the survivor's hip joints. Curve each
layer of the plate bag together before sewing the two sides to the harness.
"""
from contextlib import contextmanager
from math import pi

import numpy as np
import form
from form import at, cushion, cyl, hard_box, surface, sweep, unit, uv_grid
import jcc_common as jc
from jcc_sewing import Patterns

patterns = None


def strap(mat, path, width, thickness=3, axis=(1, 0, 0)):
    first = len(form.surfaces)
    jc.strap(mat, path, width, thickness, axis)
    if width >= 18 and mat != 'j_pad':
        patterns.strap(form.surfaces[first][0],width)


def gusset(mat, pos, size, radius, edge, *, steps, soft, taper=0):
    first = len(form.surfaces)
    cushion(mat,pos,size,radius,edge,steps=steps,soft=soft,taper=taper)
    patterns.pouch(form.surfaces[first][0],steps)


def keeper(mat, pos, size):
    """Sewn return on a slide or snap strap. Leave its folded sides clean."""
    first = len(form.surfaces)
    hard_box(mat,pos,size)
    basis,origin = form.frame
    for vertices,_ in form.surfaces[first:]:
        local = (vertices[:,:3]-origin) @ basis-pos
        if np.allclose(local[:,2],size[2]/2):
            patterns.keeper(vertices,local[:,:2])
            return
    raise ValueError('No front face on keeper')


@contextmanager
def curve(crown, slope=0):
    """Bend stock in the local XY plane. Transform the normals by inverse transpose."""
    basis, origin = form.frame
    start_index = len(form.surfaces)

    def patch(name, y, z, width, columns):
        # Measure the stitched edge across the curved face. Offset each
        # column along the slope so the thread directions stay perpendicular.
        x = np.linspace(-width/2, width/2, columns)
        rise = crown*x*x/(1+slope*slope)
        edge = np.column_stack((x,slope*rise,-rise))
        arc = np.r_[0, np.cumsum(np.linalg.norm(np.diff(edge,axis=0),axis=1))]
        u0,v0,u1,v1 = jc.rect(name)
        height = arc[-1]*(v1-v0)/(u1-u0)/np.hypot(1,slope)
        uv = uv_grid(columns,2,jc.rect(name))
        uv[:,:,0] = u0+(u1-u0)*arc/arc[-1]
        surface('patch', [np.column_stack((x,y+dy+slope*rise,np.full(columns,z)))
                          for dy in (-height/2,height/2)], uv)

    yield patch
    for v, _ in form.surfaces[start_index:]:
        p = (v[:, :3]-origin) @ basis
        n = v[:, 3:6] @ basis
        p[:, 2] += slope*p[:, 1] - crown*p[:, 0]**2
        n[:, 0] += 2*crown*p[:, 0]*n[:, 2]
        n[:, 1] -= slope*n[:, 2]
        v[:, :3] = p @ basis.T + origin
        v[:, 3:6] = unit(n) @ basis.T


def panel(mat, rows, depth, seam=None, soft=0):
    """Tailored half widths by height, bound rim, front at zero. Also used for inserts."""
    y, w = np.array(rows).T[:, :, None]
    narrow = w.max() < 105
    u = np.array([-1, -.82, -.51, 0, .51, .82, 1] if narrow else
                 [-1, -.955, -.82, -.61, -.32, 0, .32, .61, .82, .955, 1])
    x = w*u
    hem = np.minimum(np.minimum(y-y.min(), y.max()-y), w-abs(x))
    edge = min(4, depth*.23)
    pinch = edge*np.maximum(1-hem/(1.6*edge), 0)**2
    pressure = np.sin(x*.13+y*.07) + .6*np.cos(x*.15-y*.17)
    fold = soft*pressure*(.24+.76*np.exp(-abs(hem-9)/24))
    front = np.stack(np.broadcast_arrays(x, y, -pinch+fold), axis=-1)
    rear = np.stack(np.broadcast_arrays(x, y, pinch-depth+fold*.4), axis=-1)
    surface(mat, front)
    surface('j_pad' if seam else mat, rear, back=True)
    if seam and patterns is not None:
        patterns.panel([v for v,_ in form.surfaces[-2:]],front[:,:,:2],3.6 if narrow else 5.)

    def boundary(q):
        return np.concatenate((q[0], q[1:, -1], q[-1, -2::-1], q[-2::-1, 0]))

    a, b = boundary(front), boundary(rear)
    surface(seam or mat, [b, a], wrap=True)
    if seam:
        sweep(seam, a, 1.55 if narrow else 2.25, 6, loop=True, axis=(0, 0, 1))
        if depth>15:
            sweep('j_trim', b, 1.6, 5, loop=True, axis=(0, 0, 1))


def insert(flexible):
    with curve(.00105 if flexible else .0019) as patch:
        if flexible:
            rows = [(0,124), (3,131), (9,135), (55,135), (100,133),
                    (110,131), (146,94), (150,86), (151,81)]
            panel('j_web', rows, 13, 'j_canvas', soft=1)
            # Diagonal seams cross the flexible facing and return before the binding.
            for x in np.arange(-220,117,12):
                a, b = max(9,-125-x), min(142,125-x,(222-x)*.5)
                if b<=a:
                    continue
                u = np.linspace(a,b,8)
                sweep('j_canvas',np.stack([x+u,u,1+u*0],axis=1),.8,5)
        else:
            rows = [(0,120), (1,124), (4,126), (10,127), (80,127),
                    (132,125), (169,121), (174,119), (236,66), (239,61), (240,56)]
            panel('j_poly', rows, 23)
            # Seal sits over the fabric facing without projecting from the crown.
            patch('wings',115.5,.7,136,11)
            with at(angles=(0,180,0)):
                x = np.linspace(-39,39,9)
                surface('patch',[[[u,y,24.65] for u in x] for y in (70,104)],
                        uv_grid(9,2,jc.rect('serial')))


def slide(width):
    """Stamped ladder lock with a knurled central bar and two open slots."""
    r = width/2
    for s in (-1,1):
        hard_box('j_metal', (s*(r+2),0,0), (4,27,6))
        hard_box('j_metal', (0,s*12,0), (width+3,4,6))
    hard_box('j_poly', (0,0,2), (width+1,8,7))
    hard_box('j_shell', (0,-3,6), (width-6,2,1.7))


def coupler(width):
    """Moulded female housing with spring tabs, plug and two sewn returns."""
    hard_box('j_poly', (0,3,0), (width,25,10))
    hard_box('j_metal', (0,-12,0), (width,5,9))
    for s in [-1,1]:
        hard_box('j_shell', (s*(width*.5-1),-4,2), (5,14,9), angles=(0,0,-6*s))
        hard_box('j_poly', (0,s*21,-1), (width,4,8))
        for end in [-1,1]:
            hard_box('j_poly',(end*(width*.5-2),s*17,0),(4,10,8))
    hard_box('j_metal', (0,6,5), (width*.76,12,2.5))
    for i in [-1,0,1]:
        hard_box('j_poly', (0,6+i*3,6.4), (width*.47,1.2,1),bevel=0)


def strap_pad(sign, rig, heavy):
    """Padded shoulder from front adjustment loop to the rear load spreader."""
    s = sign
    w = 48 if rig else 74 if heavy else 62
    x = 125 if rig else 112
    y = 449 if rig else 457
    pad = [(s*x,343,116), (s*(x+4),375,103), (s*(x+9),409,83),
           (s*(x+12),y-13,55), (s*(x+11),y-3,26), (s*(x+7),y,-21),
           (s*(x+5),y-5,-66), (s*(x+2),y-14,-99),
           (s*x,y-31,-123), (s*x,y-68,-143), (s*x,342,-148)]
    if not rig:
        pad[0] = (s*107,323,136)
    strap('j_pad',pad,w+5,17 if rig else 22)
    out = [(px,py+dy,pz+dz) for (px,py,pz),(dy,dz) in zip(pad,[
           (0,10),(4,10),(7,9),(9,5),(10,2),(10,0),(10,-2),
           (9,-4),(8,-8),(2,-10),(0,-10)])]
    strap('j_canvas',out,w,7)
    for side in [-1,1]:
        sweep('j_tan',[(px+side*(w*.5-1),py,pz) for px,py,pz in out],1.9,5)
    if rig:
        tape = [(s*117,108,141),(s*117,137,148),(s*115,187,149),(s*115,244,145),
                (s*118,304,138),(s*x,358,124)]
        strap('j_canvas',tape,31,5)
        strap('j_web',[(s*115,195,151),(s*115,204,155),(s*116,255,148),
                 (s*118,294,143),(s*118,306,137)],25,4)
        with at((s*116,245,152),(-8,0,-s*3)):
            coupler(34)
        with at((s*124,349,128),(-17,0,-s*6)):
            slide(37)
        with at((s*129,386,111),(-26,0,-s*5)):
            keeper('j_web',(0,0,0),(46,39,7))
            keeper('j_trim',(0,-6,3),(50,12,6))
        strap('j_trim',[(s*x,348,-149),(s*124,234,-138),
                           (s*137,128,-125),(s*158,78,-97)],32,5)
        with at((s*129,193,-136),(0,180,s*7)):
            slide(32)
    else:
        strap('j_web',[(s*76,262,154),(s*77,281,162),(s*87,304,156),
                 (s*101,333,146),(s*117,378,117),(s*120,404,97)],43,7)
        with at((s*103,337,148),(-28,0,-s*21)):
            slide(45)
        with at((s*118,382,120),(-33,0,-s*10)):
            hard_box('j_trim',(0,0,-4),(w+2,32,7))
            keeper('j_canvas',(0,1,0),(w,24,6))
            if heavy:
                coupler(45)
        # Webbing keeper and sewn-down return below the slide.
        with at((s*84,292,163),(-12,0,-s*17)):
            hard_box('j_trim',(0,0,0),(48,12,6))
            keeper('j_canvas',(0,0,3),(46,8,4))


def side_band(s, rig, light):
    # Wrap around the ribs, joining both load-bearing panels.
    path = [(118,144),(150,117),(167,91),(180,57),(182,16),
            (181,-26),(170,-70),(156,-101),(129,-124),(105,-131)]
    if rig:
        path[0] = (130,137)
        path.extend([(50,-135),(0,-135)])
    y = 77 if rig else 86
    def wrap(mat,h,offset,width,thickness):
        strap(mat,[(s*x*(1+offset/180),y+h,z*(1+offset/132)) for x,z in path],
                 width,thickness,axis=(0,1,0))
    if rig:
        wrap('j_trim',0,0,46,5)
        wrap('j_web',0,4,33,3)
        with at((s*187,y,0),(0,90*s,0)), at(angles=(0,0,90)):
            slide(36)
        return
    wrap('j_web',0,0,112 if light else 139,13)
    for sign in [-1,1]:
        wrap('j_canvas',sign*(51 if light else 64),5,11,6)
    for j in (-1,0,1):
        wrap('j_trim' if j==0 else 'j_canvas',j*35,8,23,5)
    with at((s*192,y,-6),(0,90*s,0)):
        for x in (-34,34):
            keeper('j_web',(x,0,0),(19,111,7))
        if light:
            with at((0,0,4),(0,0,90)):
                coupler(40)


def mag():
    """Ribbed magazine base and folded, elastic-retained open pouch."""
    cushion('j_metal',(0,108,22),(64,132,27),4,2,steps=2)
    cushion('j_poly',(0,171,22),(67,9,30),4,2,steps=2)
    for s in (-1,1):
        for x in (-24,-14,14,24):
            hard_box('j_poly',(x,143,22+s*14),(4,47,3))
        hard_box('j_metal',(s*24,176,22),(8,2,18))
    gusset('j_canvas',(0,67,22),(73,130,50),11,7,soft=2,steps=2,taper=.018)
    cushion('j_trim',(0,130,22),(75,9,53),10,2,steps=2)
    for s in (-1,1):
        sweep('j_web',[(s*33,5,34),(s*34,16,44),(s*34,59,43),
               (s*35,113,42),(s*34,131,41)],2,5)
    for j in range(3):
        jc.pals((0,23+j*39,46),65,('j_trim','j_web','j_canvas')[j])
    cyl('j_metal',(0,61,51),4.6,3,12,(90,0,0))
    cyl('j_poly',(0,61,52.6),2,1,10,(90,0,0),edge=0)
    # A short loop over one corner, leaving the ridges exposed for purchase.
    sweep('j_trim',[(-19,129,3),(-22,170,6),(-23,177,12),(-23,178,30),
           (-22,176,38),(-20,130,49)],1.9,6)


def covered(w,h,d,mat='j_canvas'):
    """Fold-over pouch with rounded lid corners and a stitched return strap."""
    gusset('j_web',(0,h*.5,d*.5-2),(w,h,d),12,8,steps=2,soft=3,taper=.025)
    a = w*.45
    with at((0,h*.37,d+2)),curve(.003):
        panel(mat,[(0,a-11),(2,a-5),(7,a-1),(12,a),
              (h*.4,a+1),(h*.54,a),(h*.61,a-2)],7,'j_web',.75)
    strap(mat,[(0,h*.86,-1),(0,h,1),(0,h+3,11),(0,h+4,d-10),
              (0,h,d-3),(0,h-10,d-1)],w*.78,6)
    strap('j_trim',[(0,h*.24,d-2),(0,h*.34,d+4),(0,h*.52,d+5),(0,h*.81,d+4),
             (0,h*.87,d+1)],22,5)
    keeper('j_web',(0,h*.37,d+8),(27,15,6))
    cyl('j_metal',(0,h*.48,d+8),5,4,14,(90,0,0))
    cyl('j_poly',(0,h*.48,d+10),3.4,1,10,(90,0,0),edge=0)
    for s in [-1,1]:
        sweep('j_trim',[(s*a*.7,3,d-12),(s*a*.86,9,d-10),
              (s*a*.93,h*.44,d-10),(s*a*.98,h*.84,d-10)],1.7,5)


def shoulder_guard(s, badge='shield'):
    """Curved ballistic shoulder wing on a short, covered suspension tab."""
    link = [(s*141,452,-18),(s*163,449,-19),(s*198,435,-21),
            (s*226,420,-22),(s*248,390,-22)]
    strap('j_trim',link,92,17,(0,0,1))
    strap('j_web',[(x,y+8,z) for x,y,z in link],65,8,(0,0,1))
    with at((s*280,347,-20),(0,s*85,0)),at(angles=(-29,0,0)),curve(.004) as patch:
        with at((0,-83,0)):
            panel('j_web',[(0,48),(4,63),(16,75),(65,82),(122,79),
                  (155,64),(163,57),(166,44)],31,'j_trim',1.2)
        with at((0,-71,9)):
            panel('j_canvas',[(0,44),(4,51),(10,57),(62,65),(115,62),
                  (137,53),(142,48)],12,'j_web',.8)
        for y in (-38,46):
            jc.pals((0,y,8),103,'j_web',23)
        patch(badge,4,11,56,7)


def collar():
    a = np.linspace(-pi,pi,41)
    c = np.cos(a)
    y = 440-56*np.maximum(c,0)**2
    def loop(r,dy):
        return np.stack((r*np.sin(a),y+dy,c*(r+12)-15),axis=1)
    p = [loop(r,dy) for r,dy in [(87,-9),(98,-8),(101,0),(100,28),
                                 (96,33),(82,34),(79,28),(81,-5),(87,-9)]]
    surface('j_web',p,wrap=True)
    sweep('j_tan',p[4],2.5,6,axis=(0,1,0),loop=True)
    # Front yoke keeps the throat guard above the plate bag.
    with at((0,318,145)),curve(.0028,-.405):
        panel('j_canvas',[(0,87),(46,91),(71,98),(82,94),(86,85)],21,'j_web')
        jc.pals((0,59,0),134,'j_trim',21)
    with at((0,333,-148),(0,180,0)),curve(.002,-.11):
        panel('j_web',[(0,89),(63,97),(99,91),(113,81),(117,77)],25,'j_trim')


def plate_bag(front, level, bare):
    light = level==2
    w = (134 if light else 147) + (7 if level==4 else 0)
    h = (330 if light else 353) if front else 353
    profile = [(0,w-17),(3,w-9),(10,w-2),(20,w),(79,w+1),(148,w),
               (184,w-6),(h-86,w-11),(h-74,w-14),(h-13,92),(h-4,82),(h,71)]
    with at((0,0,186 if front else -144),(0,0 if front else 180,0)), \
            curve(.00116 if front else .00083,-.091 if front else .065) as patch:
        panel('j_canvas' if front else 'j_web',profile,39 if not light else 31,'j_web',1.25)
        with at((0,13,6)):
            panel('j_web' if front else 'j_canvas',[(0,w-42),(4,w-30),(14,w-24),
                  (127,w-23),(h-106,w-28),(h-92,w-30),
                  (h-47,79),(h-41,71)],9,'j_canvas',.8)
        if front:
            for j in range(3):
                jc.pals((0,h-48-36*j,6),168 if j==0 else 195,
                        ['j_web','j_trim','j_web'][j],24)
            if level==3:
                hard_box('j_trim',(0,h-65,13),(113,68,8))
                patch('wings',h-65,18,104,11)
            if not light and not bare:
                for s in [-1,1]:
                    strap('j_web',[(s*98,153,8),(s*98,203,12),
                             (s*100,258,11),(s*95,277,8)],25,5)
                    with at((s*98,225,16)):
                        coupler(29)
            if bare:
                for j in range(4):
                    jc.pals((0,35+36*j,6),219,'j_trim' if j%2==0 else 'j_canvas',24)
        else:
            for j in range(7 if not bare else 3):
                jc.pals((0,36+39*j,6),216 if j<6 else 194,
                        'j_web' if j%2 else 'j_trim',22)
            strap('j_canvas',[(-90,289,1),(-66,294,12),(-58,298,26),(-43,300,30),
                     (43,300,30),(58,298,26),(66,294,12),(90,289,1)],25,6,(0,1,0))
            hard_box('j_trim',(0,326,3),(80,23,6))
            jc.mark('serial',(0,326,6.5),76,20)
        for s in (-1,1):
            hard_box('j_trim',(s*78,h-29,4),(42,44,7),angles=(0,0,-s*24))
            if not front:
                strap('j_canvas',[(s*74,301,2),(s*98,326,11),
                         (s*111,348,3)],43,6)


def carrier(level,bare):
    for front in (True,False):
        plate_bag(front,level,bare)
    if not bare:
        for i in [-1,0,1]:
            with at((i*78,6,192-7*abs(i)),(-5.5,i*9.3,-i*1.3)):
                mag()
    for s in [-1,1]:
        strap_pad(s,False,level==4)
        side_band(s,False,level==2)
        if level>=3 and not bare:
            with at((s*151,11,116),(0,s*47,0)):
                covered(68,137,48)
            if level==4:
                with at((s*186,5,37),(0,s*81,0)):
                    covered(76,154,49,'j_web')
        if level==4:
            shoulder_guard(s)
    if level==4:
        collar()


def side_utility():
    """Double opening for a bulky support pouch, retained by two compression tabs."""
    gusset('j_web',(0,84,27),(87,163,65),15,11,steps=2,soft=2.5)
    gusset('j_canvas',(0,83,47),(84,160,52),19,12,steps=3,soft=2)
    path = [(-42,29),(-42,143),(-38,156),(-25,164),(21,164),
            (33,159),(41,147),(42,105),(42,24)]
    for z in [23,41]:
        sweep('j_trim',[(x,y,z) for x,y in path],3.6,7)
        sweep('j_tan',[(x,y,z+3) for x,y in path],1.5,5)
        hard_box('j_metal',(27,162,z),(12,7,9),angles=(0,0,-22))
        sweep('j_trim',[(31,163,z),(39,159,z+1),(46,141,z+2),(47,123,z+3)],1.9,6)
    for y in [37,107]:
        strap('j_trim',[(-41,y,0),(-44,y,51),(-41,y,65),(-32,y,71),
                 (-19,y,75),(18,y,75),(35,y,70),(43,y,62),(44,y,45),(41,y,0)],
                 22,5,(0,1,0))
        with at((0,y,79),(0,0,90)):
            slide(23)


def support_bag():
    for x in [-42,25]:
        cushion('j_poly',(x,123,24),(61,82,34),4,3,steps=2)
        cushion('j_metal',(x,163,24),(64,8,36),3,2,steps=2)
    gusset('j_web',(0,69,41),(162,136,90),21,13,soft=2,steps=3)
    gusset('j_trim',(0,70,70),(159,132,67),15,9,soft=1,steps=3)
    gusset('j_canvas',(0,69,89),(150,123,41),17,9,soft=1,steps=3)
    for sign in [-1,1]:
        sweep('j_web',[(0,10,104),(sign*47,10,104),(sign*62,15,104),
              (sign*70,28,104),(sign*70,109,104),(sign*63,121,104),
              (sign*47,127,104),(0,127,104)],3,7)
    keeper('j_web',(0,69,108),(71,75,8))
    hard_box('j_edge',(0,69,112),(46,14,2))
    hard_box('j_edge',(0,69,112.5),(14,46,2))
    strap('j_trim',[(38,127,63),(46,136,74),(53,129,94),
              (59,103,113),(62,76,116)],13,4)


def rig(level, mounted, pockets=None):
    h = [139,155,175][level-1]
    w = [172,180,183][level-1]
    with at((0,8,173)),curve(.00175,-.05):
        panel('j_canvas',[(0,w-16),(4,w-5),(12,w),(h*.5,w+1),(h-9,w),
              (h-2,w-4),(h,w-10)],19,'j_web',1.15)
        for j in range(3):
            jc.pals((0,24+43*j,0),2*w-18,'j_trim' if j%2 else 'j_web',26)
        if level==1 and not pockets:
            hard_box('j_trim',(125,88,5),(17,105,6))
            with at((125,87,10)):
                slide(21)
    if not mounted:
        strap('j_trim',[(-126,343,-148),(-83,341,-159),
                 (0,340,-167),(83,341,-159),(126,343,-148)],44,6,(0,1,0))
        hard_box('j_web',(0,340,-166),(78,48,8))
        jc.mark('serial',(0,340,-171),69,22,angles=(0,180,0))
    for s in [-1,1]:
        if mounted:
            # Remove the H-harness. The short tabs return through the upper
            # PALS row of the carrier and clip onto the loaded panel.
            x = s*93
            strap('j_web',[(x,h-31,151),(x,h-6,157),(x,188,154),
                     (x,223,147),(x,232,142),(x,230,130)],25,5)
            with at((x,202,154),(-10,13*s,0)):
                coupler(29)
        else:
            strap_pad(s,True,False)
        side_band(s,True,False)
        if pockets:
            continue
        if level==2:
            with at((s*145,10,141),(0,s*33,0)):
                covered(66,162,53)
        if level==3 and s<0:
            with at((-170,7,90),(0,-61,0)):
                side_utility()
        elif level>=2 or s<0:
            with at((s*175,15,89),(0,s*68,0)):
                covered(70,157 if level>1 else 120,54,'j_web')
    if pockets:
        pockets()
    elif level==1:
        for x in (-124,-38):
            with at((x,5,174-.00175*x*x),(-3,x*.19,0)):
                covered(74,145,48)
    elif level==2:
        for i in [-1,0,1]:
            with at((i*74,5,174-abs(i)*10),(-3,i*14,-i*2)):
                cushion('j_metal',(0,146,15),(58,64,25),4,3,steps=2)
                cushion('j_poly',(0,178,15),(60,8,26),3,2,steps=2)
                with at((0,0,24)):
                    covered(73,145,58)
    else:
        with at((-87,3,161),(-3,-17,0)):
            covered(91,183,76)
        with at((55,1,170),(-3,10,0)):
            support_bag()


def build(key,bare=False):
    global patterns
    patterns = Patterns() if key.startswith(('armor_jcc_', 'rig_jcc_')) else None
    if key.startswith('armor_jcc_'):
        carrier(int(key[-1]),bare)
    elif key.startswith('rig_jcc_'):
        rig(int(key[-1]),bare)
    else:
        insert(key=='jcc_s2')
    if patterns is not None:
        patterns.pack(key+('_bare' if bare else ''))
        patterns = None
