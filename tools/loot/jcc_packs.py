"""JCC BP series. Dimensions in mm, shoulder side -Z and opening toward +Y."""
import numpy as np
from form import (at, cap, cushion, cyl, hard_box, pi, sin, cos, stock, surface,
                  sweep, tau, turn)
from jcc_common import mark, pals, strap

CANVAS, TAPE, WELT, BUFF = 'j_canvas', 'j_web', 'j_trim', 'j_tan'
RUBBER, METAL, PAD = 'j_poly', 'j_metal', 'j_pad'
GROUND = stock('bp_reinforcement','464339',.81,0,1)
ROLL = stock('bp_roll','45464a',.86,0,1)
DIMENSIONS = [(270,365,158),(295,445,180),(320,532,200),(348,468,224)]


def sack(mat, w, h, d, r, crease=3, taper=.03):
    """Bias-cut sides and drawn-in corners. Front and rear panels meet a rolled gusset."""
    a = np.linspace(0,tau,45)
    u,v = np.sin(a),np.cos(a)
    def square(x):
        return np.sign(x)*np.abs(x)**.48
    u,v = square(u),square(v)
    rings = []
    for y, inset in [(0,.89),(.08,.59),(.26,.29),(.55,.075),(1,0)]:
        rings.append((r*y,inset*r))
    for y in np.linspace(r,h-r*1.42,12)[1:-1]:
        rings.append((y,0))
    for y, inset in [(1,0),(.6,.07),(.32,.24),(.11,.54),(0,1)]:
        rings.append((h-r*1.42*y,inset*r*1.25))
    points = []
    for y, inset in rings:
        f = y/h
        wave = (.45*np.cos(10*a+31*f)+.28*np.sin(19*a-67*f)+.25*np.cos(a*7+41*f))
        stress = np.sin(3*a+np.sin(a*6)+y*.052)
        edge = crease*(wave-.82*np.exp(-stress**2*15))*min(1,3*f+.18,4*(1-f)+.18)
        k = 1-taper*(2*f-1)+.014*sin(6*pi*f)
        x = u*(w*.5*k-inset+edge)
        z = v*(d*.5-inset+edge+crease*np.sin(f*3))
        points.append(np.column_stack([x,y+crease*.48*np.sin(7*a+f*3),z]))
    surface(mat,points,wrap=True)
    for i in (0,-1):
        cap(mat,points[i],i<0)


def outline(x, low, high, z, radius, lower=True):
    """Zipper runs round both upper corners in a single curve."""
    r = radius
    pts = [(-x,low,z),(-x,high-r,z)]
    pts += [(-x+r-r*cos(t),high-r+r*sin(t),z) for t in np.linspace(.26,pi/2,6)]
    pts += [(x-r+r*sin(t),high-r+r*cos(t),z) for t in np.linspace(0,pi/2,7)]
    pts += [(x,low,z)]
    if lower:
        pts += [(x-r+r*cos(t),low-r*sin(t),z) for t in np.linspace(.31,pi/2,5)]
        pts += [(-x+r-r*sin(t),low-r*cos(t),z) for t in np.linspace(0,pi/2,6)]
    return np.array(pts)


def slider(pos, angle):
    with at(pos,(0,0,angle)):
        cushion(METAL,(0,0,0),(11,20,8),3,2,steps=2)
        hard_box('iron',(0,1,5),(6,10,4))
        sweep(PAD,[(-4,-1,6),(-5,-15,11),(-3,-44,12),(2,-46,13),
                   (4,-17,11),(3,-3,6)],1.65,6)
        cushion(TAPE,(0,-38,13),(11,19,6),2,steps=2)


def clip(pos, angles=(0,0,0)):
    with at(pos,angles):
        # Acetal buckle with the adjustment bar and spring tabs set into the sides.
        cushion(RUBBER,(0,1,0),(36,31,11),4,2,steps=2)
        hard_box('ink',(0,-3,5.3),(34,2,2))
        for s in (-1,1):
            hard_box(METAL,(s*17,1,2),(5,16,7))
            hard_box(RUBBER,(s*14,-20,0),(4,15,6))
        hard_box(METAL,(0,-26,0),(32,5,7))
        hard_box(GROUND,(0,6,5.5),(20,9,2))


def harness():
    """Worn harness in chest coordinates. Same anchor spacing on all four packs."""
    for s in (-1,1):
        path = [(s*x,y,z) for x,y,z in [(65,168,160),(83,263,112),(104,304,74),
                (115,319,26),(119,316,-28),(120,293,-83),(118,242,-119),
                (119,175,-138),(127,109,-140),(144,68,-122)]]
        strap(GROUND,path,55,14)
        strap(TAPE,[(x,y+6,z-6) for x,y,z in path[2:]],28,6)
        with at((s*128,108,-151),(0,180,0)):
            clip((0,0,0))
        strap(TAPE,[(s*137,83,-143),(s*157,42,-108),(s*167,11,-34),
                    (s*154,-16,64),(s*118,-24,106),(s*62,-25,149)],27,4,(0,1,0))


def frame(w,h,d,large):
    x = w/2
    z = d/2
    # Air channels between the back pads, reinforced yoke and a sewn carry handle.
    for s in [-1,1]:
        for level in (.24,.68):
            cushion(PAD,(s*x*.45,h*level,-z),(x*.66,h*.37,37),16,14,
                    angles=(0,0,s*(level-.4)*12),soft=2,steps=3,taper=.056)
        strap(TAPE,[(s*76,h-42,-z),(s*81,h-80,-z-19),
              (s*87,h*.56,-z-25),(s*82,h*.27,-z-25),(s*84,h*.09,-z+2)],32,6)
        with at((s*84,h*.32,-z-28),(0,180,0)):
            clip((0,0,0))
        if large:
            sweep(METAL,[(s*x*.72,28,-z+38),(s*x*.85,50,-z+6),(s*x*.85,h-70,-z+5),
                         (s*x*.74,h-24,-z+23),(s*x*.56,h-24,-z+54)],6,10)
            for y in (h*.18,h*.53,h*.79):
                cushion(TAPE,(s*x*.85,y,-z+11),(33,32,39),11,4,steps=2)
    strap(WELT,[(-59,h-13,-15),(-50,h+12,-18),(-37,h+21,-19),(0,h+23,-21),
                (37,h+21,-19),(50,h+12,-18),(59,h-13,-15)],27,6,(0,0,1))
    sweep(PAD,[(-39,h+20,-19),(0,h+23,-21),(39,h+20,-19)],6,10,2.45,(0,0,1))


def sides(w,h,d,level):
    x,z = w*.5,d*.5
    for s in [-1,1]:
        pocket_h = h*(.29 if level<3 else .42)
        with at((s*(x-9),18,-6),(0,s*90,0)):
            sack(TAPE,z*1.5,pocket_h,68,18,3.6,-.06)
            cushion(WELT,(0,pocket_h-25,0),(z*1.51,26,72),28,4,soft=1,steps=2)
            strap(CANVAS,[(0,8,25),(0,34,37),(0,pocket_h-12,36)],26,4)
            if level>2:
                pals((0,51,36),z*1.21,GROUND)
        for i,y in enumerate((h*.215,h*.735)):
            ext = x+(32 if not i else 5)
            path = [(s*(x-55),y,-z+3),(s*(x-12),y,-z*.85),(s*ext,y,-z*.46),
                    (s*ext,y-2,z*.46),(s*(x-8),y+1,z*.83),
                    (s*(x-35),y+7,z),(s*(x-55),y+10,z+3)]
            strap(TAPE,path,23,5,(0,1,0))
            with at((s*(ext+5),y,z*.19),(0,s*90,0)):
                clip((0,0,0),(0,0,90))
        with at((s*(x+1),h*.49,1),(0,s*90,0)):
            for j in range(2):
                pals((0,14+j*41,0),z*1.31,WELT,21)


def pouch(w,h,z,level):
    """Floating gusset allowance is sewn into the shell along the dark perimeter welt."""
    d = [43,47,51,68][level-1]
    r = min(d*.4,27)
    x = w*.5
    with at((0,0,z+(d*.5)-10)):
        sack(CANVAS,w,h,d,r,1.8,.008)
        q = outline(x-10,32,h-9,d*.39,25)
        sweep(WELT,q,4.8,7,loop=True,axis=(0,0,1))
        sweep(BUFF,q+[0,0,3],1.8,6,loop=True,axis=(0,0,1))
        slider((x-11,h*.68,d*.45),-5)
        slider((-x+11,h*.34,d*.45),8)
        front = d*.5+1
        if level==1:
            cushion(TAPE,(0,h*.57,front),(145,119,7),3,2,steps=2)
            hard_box(WELT,(0,h*.58,front+3),(94,96,6))
            mark('shield',(0,h*.58,front+6.5),89,89)
            for i in (0,1):
                pals((0,38+i*34,front),w-38)
        else:
            count = {2:6,3:8,4:3}[level]
            for i,y in enumerate(np.linspace(42,h-43,count)):
                pals((0,y,front),w-39,TAPE if i%3 else GROUND,26)
            if level in (2,4):
                y = h-(57 if level==2 else 107)
                hard_box(WELT,(0,y,front+7),(98,62,6))
                mark('wings',(0,y,front+10.6),92,57.5)
            if level==4:
                for s in [-1,1]:
                    strap(BUFF,[(s*(x-31),19,front),(s*(x-30),50,front+7),
                                (s*(x-30),h-26,front+6),(s*(x-31),h-15,front-2)],15,4)
    return z+d-10


def bedroll(z):
    # Compressed under two lashings. Each exposed end has a continuous spiral return.
    with at((0,-58,z),(0,0,-90)):
        turn(ROLL,[(-215,55),(-213,64),(-207,70),(-199,72),(-162,72),(-120,69),
                   (-107,65),(-79,65),(-65,70),(0,74),(65,70),(79,65),(107,65),
                   (120,70),(169,73),(200,71),(209,68),(214,59)],40)
        for s in [-1,1]:
            path = [(r*cos(a),s*215,r*sin(a)) for a,r in
                    zip(np.linspace(0,5*tau,125),np.linspace(4,56,125))]
            sweep('black',path,3.25,6,axis=(0,1,0))
            with at((0,s*93,0)):
                turn(TAPE,[(-17,65),(-15,69),(-13,70),(13,70),(15,69),(17,65)],32,False)
    for s in [-1,1]:
        strap(CANVAS,[(s*93,58,z-19),(s*93,21,z+35),
                       (s*93,-31,z+67),(s*93,-63,z+72)],27,4)
        clip((s*93,-18,z+69),(-20,0,0))


def build(key):
    level = int(key[-1])
    w,h,d = DIMENSIONS[level-1]
    x,z = w*.5,d*.5
    sack(CANVAS,w,h,d,43,4.6,.032)
    frame(w,h,d,level>2)
    # Abrasion-resistant boot, paired coil runs and storm binding along the roof.
    cushion(GROUND,(0,45,0),(w*1.02,84,d*1.03),42,25,soft=3,steps=4,taper=-.02)
    for offset in (-z*.4,z*.36):
        line = outline(x-4,h*.27,h-1,offset,65,False)
        for delta,mat,r in [(0,PAD,5.6),(-5.8,TAPE,3),(6.3,BUFF,2.35)]:
            sweep(mat,line+[0,0,delta],r,7,axis=(0,0,1))
        for s in (-1,1):
            with at((s*(x-3),h*(.77 if s<0 else .85),offset),(0,s*90,0)):
                slider((0,0,6),s*12)
    sides(w,h,d,level)
    low = [41,39,39,66][level-1]
    ph = [228,377,411,243][level-1]
    with at((0,low,0)):
        front = pouch(w-34,ph,z,level)
    if level!=2:
        # Storm flap folds over the top edge of the external pocket.
        top = [303,0,456,361][level-1]
        with at((0,top-49,z+9)):
            sack(BUFF,w-38,105 if level!=4 else 128,62,24,2.4,.053)
            strap(WELT,[(-x+15,19,1),(-x+26,5,18),(-x+53,3,29),(0,3,33),
                        (x-53,3,29),(x-26,5,18),(x-15,19,1)],10,4,(0,1,0))
            pals((0,41,31),w-86,TAPE)
            if level==4:
                pals((0,84,31),w-90,GROUND)
                hard_box(TAPE,(0,87,37),(86,30,5))
                mark('serial',(0,87,40),72,27)
            else:
                strap(CANVAS,[(0,102,8),(0,87,32),(0,44,35)],27,6)
                clip((0,57,38))
    if level>=3:
        for s in (-1,1):
            x0 = s*(x-70)
            y = h*.61
            strap(TAPE,[(x0,17,z-8),(x0,low-8,front-7),(x0,low+12,front+10),
                        (x0,y-65,front+11),(x0,y,front+12),(x0,top-36,z+54),
                        (x0,top+30,z+49),(x0,h-43,z+37),(x0,h-6,z-8),(x0,h-5,0)],29,6)
            clip((x0,y,front+15))
            strap(CANVAS,[(x0,y-19,front+17),(x0,y-53,front+14),
                          (x0+s*9,y-94,front+27),(x0+s*12,y-(148 if s<0 else 108),front+30)],23,3)
    if level==4:
        bedroll(z*.74)
