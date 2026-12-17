"""JCC head protection and optical equipment. The front is +Z.

Helmet coordinates are relative to the buzzcut head joint at (0,1618,22) mm.
The underside of the chin rest is at -54 mm on each fitted variant.
"""
import numpy as np

from form import (at, bead, cap, cushion, cyl, hard_box, ring, stock,
                  surface, sweep, turn, uv_grid, pi, sin, cos)
import jcc_common as jc


SHELL = stock('h7_composite', '635e50', .64)
SEAL = stock('h7_gasket', '181a1d', .73)
OIL = stock('h7_manganese', '24262a', .39, .42)
HARD = stock('h7_steel', '62605a', .34, .73)
BRONZE = stock('h7_bronze', '8a7650', .41, .57)
POLY = 'j_poly'
WEB = 'j_web'
RIM = 'j_trim'
LINER = 'j_pad'
VELCRO = 'j_canvas'
GLASS = 'j_lens'


def bolt(x, y, z, r=3, mat=HARD):
    """Broad washer, turned captive head and inset hex socket."""
    cyl(SEAL, (x,y,z), r*1.34, 1.4, 12, (90,0,0), edge=0)
    cyl(mat, (x,y,z+.95), r, 1.55, 12, (90,0,0))
    cyl(SEAL, (x,y,z+1.78), r*.5, .25, 6, (90,0,0), edge=0)


def rim_line(a):
    # Keep a broad flat seat under the forward rail, then curl the rim
    # down almost vertically behind the ear. All three share this trim.
    return np.interp(np.abs(a),
        [0,.42,.85,1.08,1.18,1.29,1.85,1.93,1.97,1.99,2.03,2.08,2.11,2.14,2.19,2.27,2.6,pi],
        [109,108,104,103,106,111,111,109,105,100,76,50,44,40,38,37,42,45])


def shell_point(a, y, depth=0):
    crown = np.maximum(0,(y-124)/90)
    k = np.sqrt(1-crown*crown)
    s, c = np.sin(a), np.cos(a)
    # Lower flange flares out at the rear, with a slight lip at the brow.
    flare = (1-np.clip((y-51)/76,0,1))*4
    x = s*(102*k+depth+flare)
    z = c*(118*k+depth+flare) + np.maximum(0,c)**6*4*k
    return np.stack(np.broadcast_arrays(x,y,z),axis=-1)


def dome(mark):
    # Extra sections resolve the steep curve behind each ear. A short
    # folded return protects the cut edge of the composite and grips the
    # lining. The mould line follows the rim all the way round.
    a = np.r_[np.linspace(0,1.84,21),np.linspace(1.88,2.20,14),np.linspace(2.25,pi,11)]
    a = np.r_[-a[:0:-1],a]
    foot = rim_line(a)
    edge = [shell_point(a,foot+y,d) for y,d in
            ((2,-9),(0,-8),(0,-1.2),(.9,.2),(2,.55),(9,.55),(10,.35),(10.8,0))]
    surface(SHELL,edge,wrap=True,wear=[-.6,-.2,.25,.49,.18,.02,.11,-.12])
    q = [edge[-1],shell_point(a,124)]
    q.extend(shell_point(a,124+90*sin(t)) for t in np.linspace(.10,1.558,14))
    surface(SHELL,q,wrap=True,wear=[-.13]+[0]*(len(q)-4)+[.16,.22,.3])
    cap(SHELL,q[-1],True)
    inner = [edge[0]]+[r*[.913,1,.925] for r in q[1::2]]
    for i,r in enumerate(inner[1:]):
        r[:,1] -= 9*i/(len(inner)-2)
    surface(SEAL,inner,wrap=True,back=True)
    cap(SEAL,inner[-1],False)
    hook_fields(mark)
    liner()
    nape()


def field(mat, p, offset, mark=None):
    """Thin die-cut hook tape with a continuous bevel at the perimeter."""
    p = np.asarray(p)
    face = p+offset
    h,w = p.shape[:2]
    surface(mat,face,uv_grid(w,h,jc.rect(mark)) if mark else None)

    def outline(q):
        return np.vstack([q[0],q[1:,-1],q[-1,-2::-1],q[-2::-1,0]])

    edge = outline(face)
    base = outline(p)
    bevel = (edge-base)*.83+base+(edge-face[h//2,w//2])*.008
    surface(mat,[base,bevel,edge],wrap=True,wear=[-.65,-.05,.45])


def hook_fields(mark):
    # Each die line gives height, front and rear azimuth. The first field
    # wraps around the shroud, the next two follow the rail and lower return.
    fields = (
        [(117,.58,.86),(119,.55,.88),(128,.63,.94),(142,.715,.99),
         (152,.71,.922),(164,.63,.84),(166,.65,.81)],
        [(130,2.24,2.31),(136,2.16,2.39),(147,2.03,2.34),(154,1.89,2.3),
         (160,1.88,2.26),(173,1.87,2.12),(183,1.9,2.03)],
        [(49,2.52,3.08),(51,2.48,3.1),(73,2.46,3.1),(93,2.41,3.1),
         (104,2.39,3.1),(113,2.38,3.1),(119,2.42,3.1)],
        [(147,2.58,2.99),(150,2.54,3.01),(162,2.48,3.0),(176,2.37,2.96),
         (186,2.35,2.91),(188,2.37,2.87)])
    for side in (-1,1):
        def curved(rows, mat, height, print_key=None):
            angles = np.array([np.linspace(f,r,13) for _,f,r in rows])
            if side<0:
                angles = -angles[:,::-1]
            y = np.array([h for h,_,_ in rows])[:,None]
            contact = shell_point(angles,y,-.3)
            outer = shell_point(angles,y,height)
            outer[:,:,1] += height*np.maximum(0,(y-124)/90)
            field(mat,contact,outer-contact,print_key)

        for rows in fields:
            curved(rows,VELCRO,1.5)

        # Reserve straight grain through the badge. Widen the azimuth near
        # the crown to keep the insignia rectangular on the tapered dome.
        middle = 1.402
        def patch(bottom,top,width):
            result = []
            for y in np.linspace(bottom,top,8):
                half = width/(236*np.sqrt(1-((y-124)/90)**2))
                result.append((y,middle-half,middle+half))
            return result
        curved(patch(152,186,73),VELCRO,1.65)
        curved(patch(155,182 if mark=='flag' else 176,61),'patch',3.5,mark)

    # Butterfly pad at the crown. Project an inset die onto the ellipsoid
    # instead of forcing a polar seam through the middle of the pad.
    for sign in (-1,1):
        outline = [(-78,7,26),(-75,5,28),(-63,4,42),(-55,3,50),
                   (-39,3,49),(-35,3,39),(-20,3,37),(8,3,43),(22,3,50),
                   (32,3,52),(44,3,45),(54,3,31),(64,4,23),(67,6,20)]
        z = np.array([z for z,_,_ in outline])[:,None]
        x = np.array([np.linspace(l,r,9) for _,l,r in outline])
        if sign<0:
            x = -x[:,::-1]
        y = 124+90*np.sqrt(1-(x/102)**2-(z/118)**2)
        normal = np.stack(np.broadcast_arrays(x/104,(y-124)/90,z/118),axis=-1)
        p = np.stack(np.broadcast_arrays(x,y,z),axis=-1)
        field(VELCRO,(p-.55*normal)[::-1],2.8*normal[::-1])


def liner():
    # Individual foam brow and occipital pads have a rolled, compressed
    # cloth edge. The channels between pads are visible from beneath.
    a = np.linspace(-pi,pi,57)
    surface(RIM,[shell_point(a,y,d) for y,d in
                 ((114,-7),(114,-13),(117,-15),(137,-15),(139,-8))],
            wrap=True,back=True)
    for angle in np.arange(8)*pi/4:
        a = angle+np.linspace(-.33,.33,9)
        edge = np.abs((a-angle)/.33)**6
        pad = [shell_point(a,y+curve*edge,d+4*edge) for y,d,curve in
               ((111,-8,4),(110,-15,4),(113,-21,3),(119,-22,1),
                (133,-22,0),(148,-21,-3),(154,-16,-5),(154,-7,-5))]
        surface(LINER,pad,back=True,wear=[-.6,0,.16,0,0,.1,0,-.5])
        for end in (0,-1):
            side = np.array(pad)[1:-1,end]
            mount = shell_point(a[end],side[:,1],-8)
            surface(LINER,np.stack([side,mount],axis=1),back=end==0)
        # Interior suspension band fasteners sit between pads.
        if abs(sin(angle))>.6:
            with at(shell_point(angle+.39,124,-16),(0,angle*180/pi+202,0)):
                bolt(0,0,0,3.2,OIL)
    for s in (-1,1):
        cushion(LINER,(s*23,195,3),(40,18,61),14,7,angles=(0,0,-s*12),steps=3)
        for z in (-59,59):
            cushion(LINER,(s*20,179,z),(38,16,43),11,6,
                    angles=(z*.47,0,-s*12),steps=2)


BUCKLE = stock('h7_acetal','70634a',.47)
TAPE = stock('h7_strap','645c46',.81,0,1)


def nape():
    # Crescent-shaped fit band with an inset pad, flexible wing returns and
    # a scalloped dial clear of the rear rim. The outboard loops anchor the
    # lower suspension on both sides.
    a = pi+np.linspace(-.95,.95,27)
    u = np.abs(a-pi)/.95
    def arc(y,d,rise):
        return shell_point(a,y+rise*u*u,d)
    liner = [arc(y,d,rise) for y,d,rise in
             ((7,-17,37),(5,-27,34),(8,-34,29),(23,-38,24),
              (46,-33,10),(63,-26,3),(67,-12,1))]
    surface(LINER,liner,back=True)
    band = [arc(y,d,rise) for y,d,rise in
            ((7,-25,35),(8,-15,35),(11,-13,33),(40,-10,15),(61,-11,8))]
    surface(BUCKLE,band)
    for end in (0,-1):
        edge = np.array(liner)[:,end]
        mount = shell_point(a[end],np.linspace(43,68,len(edge)),-10)
        surface(LINER,np.stack([edge,mount],axis=1),back=end==0)
    for s in (-1,1):
        jc.strap(TAPE,[(s*79,83,-59),(s*72,48,-68),(s*63,27,-76),
                       (s*52,16,-85)],21,3,(1,0,-s))
        with at((s*62,23,-75),(0,s*123,0)):
            clip(19,24)
    with at((0,24,-109),(0,180,0)):
        cyl(OIL,(0,0,1),19,7,28,(90,0,0))
        with at((0,0,4),(90,0,0)):
            # One moulded adjuster with recessed valleys around the edge.
            t = np.linspace(0,2*pi,61)
            ribs = 1.25*np.cos(t*12)
            rows = []
            for y,r,f in [(0,15,0),(2,16,.9),(8,16,1),(10,14,1),(11,12,.3),(11,8,0)]:
                rows.append(np.stack([(r+ribs*f)*np.sin(t),np.full_like(t,y),
                                      (r+ribs*f)*np.cos(t)],axis=-1))
            surface(BUCKLE,rows,wrap=True,wear=[-.1,0,.1,.47,.25,0])
            cap(BUCKLE,rows[-1],True)
        cyl(WEB,(0,0,15),7.6,.6,20,(90,0,0),edge=0)
        bolt(0,0,15,4,OIL)


def clip(w,h):
    # Open ladder lock with radiused corners and a polished centre bar.
    points = []
    for k in range(4):
        for t in np.linspace(k*pi/2,(k+1)*pi/2,4):
            x,y = [(1,1),(1,-1),(-1,-1),(-1,1)][k]
            points.append((x*(w*.5-2.4)+2.4*sin(t),y*(h*.5-2.4)+2.4*cos(t),0))
    sweep(BUCKLE,points+[points[0]],2.35,6,axis=(0,0,1),loop=True)
    hard_box(BUCKLE,(0,0,.9),(w,4.5,4))


def chin_webbing():
    # Two front and two rear anchor legs meet just below the ears. The
    # lower straps pass around the nape pad and through a double adjuster.
    for s in (-1,1):
        jc.strap(TAPE,[(s*79,127,51),(s*79,105,51),(s*78,80,50),
                       (s*73,59,48),(s*72,36,46),(s*64,1,48),
                       (s*60,-13,52)],17,2.8,(0,0,1))
        jc.strap(TAPE,[(s*60,21,-80),(s*66,16,-66),(s*68,9,-46),
                       (s*68,3,-22),(s*67,-1,7),(s*64,-7,38),
                       (s*62,-12,54)],16,2.8,(0,1,0))
        with at((s*75,62,49),(0,s*90,0)):
            clip(22,19)
            hard_box(TAPE,(0,0,3),(16,8,2))
        with at((s*69,4,-20),(0,s*90,0)):
            with at(angles=(0,0,90)):
                clip(20,16)
                hard_box(TAPE,(0,0,3),(15,8,2))
        with at((s*63,-9,49),(0,s*80,0)):
            with at(angles=(0,0,-s*26)):
                # Side-release buckle with paired thumb catches on the left.
                clip(21,22)
                if s<0:
                    cushion(BUCKLE,(0,0,4),(26,20,7),3,2,steps=2)
                    hard_box(RIM,(0,1,7),(13,16,3))
                    for dy in (-1,1):
                        hard_box(RIM,(0,dy*10,4),(13,3,5))
                        hard_box(BUCKLE,(0,dy*11,5),(10,4,5))
                else:
                    hard_box(TAPE,(0,0,3),(17,12,2))
    # Split chin cup wraps the front and the underside, leaving a relief
    # opening. The bottom is kept at the common -54 mm mount datum.
    jc.strap(TAPE,[(-61,-12,51),(-51,-19,69),(-35,-23,83),(-18,-25,91),
                   (0,-25,93),(18,-25,91),(35,-23,83),(51,-19,69),
                   (61,-12,51)],16,3,(0,1,0))
    jc.strap(TAPE,[(-61,-12,51),(-50,-25,62),(-34,-35,68),(-16,-42,71),
                   (0,-44,72),(16,-42,71),(34,-35,68),(50,-25,62),
                   (61,-12,51)],15,3,(0,0,1))
    cushion(RIM,(0,-47,72),(35,14,20),7,5,steps=2)


def headset(s):
    # Circumaural cushion and sprung two-prong earcup yoke.
    with at((s*99,50,-4),(0,s*90,0)):
        for mat,d,w,h,t in [(SEAL,-9,73,91,20),(POLY,4,70,85,18),
                            (SHELL,15,64,76,12),(WEB,22,46,61,5)]:
            cushion(mat,(0,0,d),(w,t,h),w*.38,t*.36,angles=(90,0,0))
        for k in (-1,1):
            sweep(OIL,[(k*11,70,20),(k*20,45,14),(k*35,29,12),(k*34,1,12),
                       (k*29,-3,18)],2.45,7)
            bolt(k*29,-3,18,4)
        cushion(OIL,(0,71,17),(33,23,10),3,steps=2)
        hard_box(POLY,(0,73,21),(29,11,5))
        bolt(0,73,24,4)
        cyl(POLY,(0,-12,25),13,6,16,(90,0,0))
        cyl(OIL,(0,-12,29),10,3,16,(90,0,0))
        hard_box(HARD,(0,-12,31),(13,3,2))
    if s<0:
        sweep(OIL,[(-125,39,7),(-128,24,25),(-127,13,58),(-116,4,89),
                   (-94,-1,113),(-68,-2,127),(-24,0,131)],2.85,9)
        with at((-24,0,131),(0,0,-4)):
            cyl(POLY,(0,0,0),5,21,16,(0,0,90))
            bead(SEAL,(10,0,0),(16,9,10),16)


def optics(mounted=False):
    """A knurled pair of coaxial barrels with return eyecups, bridge and shoe."""
    parts = [
        (SEAL,[(-62,21),(-60,22),(-55,19),(-49,18),(-46,15)]),
        (POLY,[(-49,17),(-47,20),(-33,20),(-31,18),(-25,18)]),
        (OIL,[(-30,18),(-28,20),(-19,20),(-15,22),(17,22),(21,20),(26,20)]),
        (POLY,[(24,19),(26,22),(31,22),(32,21),(34,21),(36,23),(49,23),(50,22)]),
        (OIL,[(49,22),(55,22),(56,20),(58,20),(59,19),(59,16),(56,15),(53,15)]),
        (BRONZE,[(53,15),(56,15),(56,14),(54,14)]),
        (GLASS,[(53,14),(54,11),(54.8,5),(54.9,.5)])]
    n = 20 if mounted else 32
    for side in (-1,1):
        with at((side*31,0,0),(90,0,0)):
            for mat,rows in parts:
                turn(mat,rows,n,False)
            for r,y in ((21.9,-12),(22,12),(22,28),(21,52)):
                turn(HARD,[(y-1,r-.2),(y,r+.65),(y+1,r-.2)],n,False)
            for k in range(12 if mounted else 20):
                with at(angles=(0,k*(30 if mounted else 18),0)):
                    hard_box(POLY,(0,42,23),(3.8,11,2.1),bevel=0 if mounted else .2)
                    hard_box(OIL,(0,-40,20),(3.4,12,1.5),bevel=0)
            turn(SEAL,[(-48,14),(-50,15),(-62,18),(-62,21)],n,False)
            cyl(GLASS,(0,-48,0),15,2,n)
            if not mounted:
                turn(OIL,[(-19,20),(-17,24),(18,24),(20,21)],12)
                for k in (-1,1):
                    hard_box(POLY,(k*22,0,0),(6,22,15))
        with at((side*31,19,-5)):
            cushion(POLY,(0,2,0),(22,10,26),4,steps=2)
            cyl(OIL,(0,8,1),9,10,16)
            cyl(HARD,(0,14,1),7,3,12)
            hard_box('putty',(0,15.6,-2),(1.2,.5,5))
    cushion(POLY,(0,9,-9),(50,25,45),7,3,steps=2)
    cyl(HARD,(0,17,1),5,50,14,(0,0,90))
    cyl(OIL,(0,11,19),10,28,16,(90,0,0))
    cyl(GLASS,(0,11,33),7,1,16,(90,0,0))
    hard_box(OIL,(0,28,-11),(20,14,25))
    hard_box(HARD,(0,34,-11),(25,4,24))
    if not mounted:
        jc.mark('serial',(0,10,-31.8),23,11,(0,180,0))
        for side in (-1,1):
            jc.mark('serial',(56.3*side,0,0),18,9,(0,side*90,0))
        for x in (-12,12):
            bolt(x,16,14)


def face_window(style):
    """A double-curved smoked window, elastomer seal, projecting brow and trim."""
    goggle = style=='g2'
    heavy = style=='h9'
    rx,width,front,sag = {'g2':(97,1.21,128,57),'r4':(92,1.15,144,64),
                          'h9':(110,1.29,148,103)}[style]
    a = np.linspace(-width,width,43)
    x = rx*np.sin(a)
    u = np.abs(x)/max(x)
    if goggle:
        low = 26 + 27*np.exp(-(x/21)**2) + 12*u**6
        high = 98 - 7*u**5
    elif heavy:
        low = 15 + 36*u**2
        high = 103 - 4*u**2
    else:
        low = 12 + 48*np.exp(-(x/34)**2) + 17*u**5
        high = 132 - 24*u**4
    rows = []
    for f in np.linspace(0,1,13):
        # Eased outside corners of the lens blank.
        trim = max(0,abs(f-.5)-.34)**2/.16**2
        y = low+(high-low)*f
        z = front - sag*((1-np.cos(a))/(1-cos(width))) - 15*(f-.5)**2
        if not heavy:
            z -= (13 if goggle else 21)*f*(1-u**3)
        rows.append(np.stack([x*(1-.038*u**5*trim),y,z+u**4*trim*8],axis=-1))
    lens = np.asarray(rows)
    surface(GLASS,lens)
    surface(SEAL,lens-[0,0,2.5],back=True)
    rim = np.vstack([lens[0],lens[1:,-1],lens[-1,-2::-1],lens[-2::-1,0]])
    sweep(POLY,rim,4.1 if heavy else 6.5,10,loop=True)
    sweep(HARD if heavy else OIL,rim+[0,0,4 if heavy else 6],1.4,6,loop=True)
    if not heavy:
        # Deep moulded seal behind window with soft foam contact return.
        seat = rim*[.83,1,.92]-[0,0,24]
        seat[:,2] -= np.abs(seat[:,0]*.24)
        lip = seat+[0,0,-2]
        nest = seat*.48+rim*.52
        surface(POLY,[seat,nest,rim],wrap=True)
        sweep(LINER,lip,7,9,loop=True)
        surface(SEAL,[seat,nest,rim-[0,0,2]],wrap=True,back=True)
    else:
        # A tapered bumper bridges the visor to the forehead molding.
        bridge = lens[-1].copy()
        bridge[:,2] -= 28
        bridge[:,0] *= .91
        bridge[:,1] += 8
        surface(OIL,[lens[-1],bridge])
        surface(SEAL,[lens[-1],bridge],back=True)
    sweep(OIL,lens[-1]+[0,5,1],5,9)
    sweep(WEB,lens[-1]+[0,10,1],1.9,6)


def face_strap(y, height):
    arc = np.linspace(1,2*pi-1,37)
    # The top strap rises above the ears. The respirator's lower return
    # tapers into the nape instead of tracing a second full cranial loop.
    if y<30:
        w = 69+20*np.maximum(0,np.cos(arc))
        sy = y+8*np.cos(arc)
        sz = 79*np.cos(arc)
    else:
        w = 82
        sy = 98+(y-95)*np.clip(1.9*np.cos(arc),0,1)
        sz = 98*np.cos(arc)
    web = np.stack([w*np.sin(arc),sy,sz],axis=-1)
    jc.strap(RIM,web,height,4,(0,1,0))
    for sign in (-1,1):
        sweep(WEB,web+[0,(height*.5-2)*sign,0],1.1,5,axis=(0,1,0))
        with at((sign*(70 if y<30 else 83),y if y<30 else 96,4),(0,90*sign,0)):
            hard_box(POLY,(0,0,0),(30,height+9,9))
            hard_box(WEB,(-1,0,5),(18,height,4))
            hard_box(HARD,(2,0,8),(3,height+1,2))
        with at((sign*80,y+3,49),(0,68*sign,0)):
            cushion(POLY,(0,0,0),(40,height+9,17),6,2,steps=2)
            hard_box(OIL,(0,0,8),(22,height-3,4))
            for k in (-1,1):
                bolt(k*6,0,10,2)


def mandible():
    # Rigid jaw is sprung off the temple hinge. Each row lofts the flat
    # cheek and tapered chin facets into a raised central breathing baffle.
    half = [
        [(0,-45,123),(25,-44,121),(46,-32,104),(73,-15,74),(96,19,36),(98,35,12)],
        [(0,-39,127),(26,-38,125),(49,-29,110),(76,-12,78),(98,21,38),(100,37,12)],
        [(0,1,139),(32,2,136),(62,9,119),(87,23,91),(105,49,42),(107,51,11)],
        [(0,14,144),(32,18,138),(69,28,116),(93,36,81),(104,49,53),(109,84,11)],
        [(0,16,144),(32,19,138),(69,31,116),(96,44,82),(105,55,50),(109,94,11)]]
    q = np.concatenate([np.asarray(half)[:, :0:-1]*[-1,1,1],half],axis=1)
    inside = q*[.93,1,.94]
    for j in range(q.shape[1]-1):
        surface(POLY,q[:,j:j+2])
    surface(SEAL,inside,back=True)
    surface(OIL,[inside[0],q[0]])
    surface(OIL,[q[-1],inside[-1]])
    sweep(OIL,q[0],3,7)
    sweep(OIL,q[-1],2,6)
    for s in (-1,1):
        # Hinge clamp extends over the front of the ARC rail. The larger
        # ballistic ear insert is separate from the high-cut composite.
        with at((s*97,69,-4),(0,s*90,0)):
            cushion(LINER,(0,0,-7),(77,20,93),33,7,(90,0,0))
            cushion(SHELL,(0,0,4),(83,19,91),21,7,(90,0,0))
            cushion(WEB,(0,1,13),(61,4,64),10,1,(90,0,0))
            for k in (-1,1):
                bolt(k*22,-20,15,3.5)
        with at((s*108,103,39),(0,s*78,0)):
            cushion(OIL,(0,0,-1),(60,50,15),5,steps=2)
            cushion(POLY,(0,11,6),(51,28,8),3,steps=2)
            cyl(POLY,(0,-5,11),16,8,24,(90,0,0))
            bolt(0,-5,15,7)
        sweep(OIL,[(s*103,81,39),(s*99,49,57),(s*87,26,94),(s*75,18,113)],6,8)
        with at((s*75,18,114),(0,s*43,0)):
            cyl(POLY,(0,0,0),11,8,16,(90,0,0))
            bolt(0,0,4,4)
        with at((s*92,16,76),(0,s*64,0)):
            bolt(0,0,0,4)
        sweep('j_metal',[(s*27,-39,128),(s*31,8,141),(s*35,16,141)],2.5,6)
    with at((0,-14,137),(-16,0,0)):
        cushion(OIL,(0,0,0),(52,59,10),4,2,taper=.12,steps=2)
        for i in range(4):
            hard_box(SEAL,(0,-12+i*6,5),(27+i*2,3,1.6))
            hard_box(POLY,(0,-10+i*6,6),(30+i*2,1,2))
    cushion(SEAL,(0,-45,101),(57,18,58),18,7,taper=.12)


def respirator():
    face_window('r4')
    face_strap(80,29)
    face_strap(14,21)
    # Soft mask seat wraps from the ears to the chin. Projecting filtered
    # air intakes have turned locking collars and recessed mesh end caps.
    with at((0,0,91)):
        turn(SEAL,[(-63,35),(-57,50),(-27,69),(0,78),(29,74),(33,60)],40,
             shape=(1,.66))
    with at((0,-3,142),(91,0,0)):
        turn(POLY,[(-36,36),(-8,43),(0,47),(7,46),(12,41),(16,38)],36,
             shape=(.91,1.24))
        turn(OIL,[(10,35),(16,36),(19,35),(20,31),(18,29)],36,False)
        cyl(SEAL,(0,16,0),31,3,32)
        for j in range(-4,5):
            edge=2*np.sqrt(29**2-(j*6)**2)
            hard_box(POLY,(0,18,j*6),(edge,2,2))
            hard_box(POLY,(j*6,18.4,0),(2,2,edge))
    for s in (-1,1):
        # Cheek flap links the lower suspension to the filter flange.
        jc.strap(POLY,[(s*83,17,52),(s*81,12,77),(s*77,5,93)],31,8,(0,1,0))
        with at((s*70,-14,86),(104,s*47,0)):
            turn(POLY,[(-24,24),(-17,31),(-4,32),(2,37),(8,38),(34,38),(41,36),
                       (47,36),(50,31),(49,30),(47,30)],32)
            for y,mat in ((6,HARD),(18,RIM),(35,OIL),(42,BRONZE)):
                turn(mat,[(y-2,36),(y-1,39),(y+1,39),(y+2,36)],32,False)
            for k in range(24):
                with at(angles=(0,k*15,0)):
                    hard_box(OIL,(0,26,38),(4,13,2),bevel=.2)
            cyl(SEAL,(0,47,0),29,2,28)
            for r in (8,14,20,26):
                ring('j_metal',(0,49,0),r,1.3,n=24)
            for k in range(3):
                hard_box(POLY,(0,49,0),(58,2,2),angles=(0,k*60,0))
    # Three-point crown suspension keeps the seal over the bridge.
    for s in (-1,1):
        jc.strap(LINER,[(s*82,84,22),(s*80,112,2),(s*74,135,-4),
                        (s*62,158,-7),(s*49,171,-6),(s*30,182,-4),
                        (s*5,188,-5)],26,4,(0,0,1))
    jc.strap(LINER,[(0,133,117),(0,155,92),(0,177,62),(0,187,36),
                    (0,189,-13),(0,184,-44),(0,168,-72),(0,142,-93),
                    (0,112,-99),(0,99,-97)],29,4)
    with at((0,145,108),(-44,0,0)):
        hard_box(POLY,(0,0,0),(39,33,9))
        hard_box(WEB,(0,0,6),(27,19,5))
        hard_box(HARD,(0,0,9),(32,4,3))


def build(key):
    if key=='jcc_g2':
        face_window('g2')
        face_strap(62,35)
        return
    if key=='jcc_r4':
        respirator()
        return
    if key=='jcc_gpn14':
        optics()
        return
    modular = key=='helmet_jcc_h7e'
    heavy = key=='helmet_jcc_h9'
    from jcc_rails import rails
    from jcc_shroud import shroud
    dome('serial' if modular or heavy else 'flag')
    shroud(modular)
    for side in (-1,1):
        rails(side)
        if modular:
            headset(side)
    if heavy:
        face_window('h9')
        mandible()
    else:
        chin_webbing()
        if modular:
            with at((0,187,156),(36,0,0),scale=.86):
                with at(angles=(0,0,180)):
                    optics(mounted=True)
