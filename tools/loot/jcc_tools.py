"""JCC issue equipment. Millimetres, facing +Z. Uses the JCC insignia sheet."""
from form import *
import jcc_common as jc

stock('j_recess', '16191c', .68)
stock('j_boot', '353536', .75)
stock('j_repair', '776647', .63)
stock('j_pull', 'ac4132', .79, surface=1)
stock('j_chem_y', 'fff389', .05)
stock('j_chem_r', 'ff5867', .05)


def _octagon(w, h, cut, z):
    x, y = w/2, h/2
    return np.array([(-x+cut,-y,z), (x-cut,-y,z), (x,-y+cut,z), (x,y-cut,z),
                     (x-cut,y,z), (-x+cut,y,z), (-x,y-cut,z), (-x,-y+cut,z),
                     (-x+cut,-y,z)])


def _join(mat, a, b, wear=(0, 0)):
    # A separate normal on each machined flat, even on long shallow bevels.
    for i in range(len(a)-1):
        surface(mat, [a[i:i+2], b[i:i+2]], wear=wear)


def _plate(mat, w, h, cut, z0, z1, edge):
    outer = _octagon(w, h, cut, z0)
    for z in [z0, z1]:
        face = _octagon(w-2*edge, h-2*edge, cut-edge*.58, z)
        rim = outer.copy()
        rim[:,2] = z+edge if z==z0 else z-edge
        if z==z0:
            _join(mat, face, rim, (0,.35))
            bottom = rim
        else:
            _join(mat, bottom, rim)
            _join(mat, rim, face, (.52,.1))
        cap(mat, face, z==z1)


def _screen(mark, width, height, z):
    # Return the front face into the gasket. The glass is below the retaining lip.
    rim = _octagon(width+12, height+12, 5, z-.4)
    for mat, extra, cut, dz in [('j_metal',10,4,1.1), ('j_boot',8,3,2.8),
                                ('j_boot',4,2,2.8), ('j_recess',2,1,.5)]:
        inner = _octagon(width+extra, height+extra, cut, z+dz)
        _join(mat, rim, inner, (0,.28))
        rim = inner
    hard_box('j_recess', (0,0,z+.21), (width+3,height+3,.62))
    jc.mark(mark, (0,0,z+.68), width, height, mat='film')


def _screw(x, y, z, r=2):
    with at((x,y,z),(90,0,0)):
        turn('j_recess', [(-.4,r*1.34),(.26,r*1.34),(.39,r*1.2)], 12)
        turn('cast', [(.27,r),(.65,r),(.95,r*.78)], 12)
        cyl('j_recess', (0,.94,0), r*.47, .15, 6, edge=0)


def _boot(side, end):
    # Paired profiles turn the impact sleeve around the clipped corner.
    # One sand replacement on the radio-operator's side.
    mat = 'j_repair' if side<0 and end>0 else 'j_boot'
    a = [(90,68), (91,69), (113,69), (116,68), (130,54), (131,51), (131,34), (130,33)]
    b = [(90,57), (91,56), (106,56), (109,55), (117,47), (118,44), (118,34), (119,33)]
    def band(xy, z, scale):
        points = np.array(xy, dtype=float)
        points = (points-[111,52])*scale+[111,52]
        return np.column_stack((points*[side,end],np.full(len(xy),z)))
    prev = None
    for z, s in [(-16,.91),(-14,1),(14,1),(16.7,.91)]:
        outer, inner = band(a,z,s), band(b,z,s)
        loop = np.vstack([outer,inner[::-1],outer[0]])
        if side*end>0:
            loop = loop[::-1]
        if prev is not None:
            _join(mat,prev,loop,(0,.38 if s<1 else 0))
        if s<1:
            for j in range(len(a)-1):
                surface(mat,[outer[j:j+2],inner[j:j+2]],back=side*end*z>0)
        prev = loop
    for x,y in [(98,62),(124,40)]:
        _screw(side*x,end*y,16.7)
    for k in [-1,0,1]:
        hard_box('rubber',(side*(118+k*3),end*(56-k*3),16.78),
                 (1.5,8,.64),angles=(0,0,-side*end*45))


def _tablet():
    _plate('j_poly',252,128,14,-13,-2,2.3)
    _plate('j_recess',253,129,14,-4,0,1.1)
    _plate('gunmetal',252,128,14,-1,11,1.35)
    _screen('tablet',196,94,11)
    for side in [-1,1]:
        for end in [-1,1]:
            _boot(side,end)
            _screw(side*80,end*58,11,1.8)
        with at((side*115,0,11)):
            _plate('j_boot',15,55,4,-.3,1.8,.8)
            for i in range(-2,3):
                cushion('j_recess',(0,i*9,1.9),(12,7.9,2),1.3,steps=2)
                cushion('j_shell' if side==1 else 'j_poly',(0,i*9,3),(10,6.2,3),
                        1.4,steps=2)
                hard_box('gold' if side==1 and not i else 'grey',(0,i*9,4.52),(4,.9,.38))
        with at((126*side,0,0),(0,90*side,0)):
            _plate('rubber',20,70,3,-1,2,1)
            for j in range(-4,5):
                hard_box('j_boot',(0,j*6,2),(16,3,1.5))
    with at((0,58,11)):
        _plate('j_recess',44,8,2,-.4,1,.56)
        for mat,r,z in [('iron',3,1),('j_poly',2.6,1.5),('j_lens',2,2)]:
            cyl(mat,(0,0,z),r,.7,16,(90,0,0))
        for x in (-15,-10,10,15):
            cyl('j_metal',(x,0,1),1.3,.6,10,(90,0,0))
    # Contact pads in a separate rubber dock along the lower edge.
    with at((0,-58,11)):
        _plate('j_poly',75,9,2,-.4,2,1)
        for i in range(-4,5):
            hard_box('brass',(5*i,0,2),(3,4,.35))
    with at(angles=(0,180,0)):
        _plate('j_recess',189,108,9,12.6,14,.5)
        _plate('j_shell',186,105,8,13.8,15.8,.75)
        _plate('j_boot',113,54,8,15.4,18,1)
        jc.mark('serial',(0,0,18.2),75,32,mat='film')
        for side in [-1,1]:
            for y in (-40,40):
                _screw(side*78,y,15.8)
            with at((side*71,0,15.5)):
                _plate('j_poly',18,57,4,-1,3,1)
                for i in range(-4,5):
                    hard_box('j_recess',(0,i*5,3),(13,2.1,.6))
            with at((side*105,0,12)):
                _plate('rubber',18,88,4,-1,6,2)
                for i in range(-5,6):
                    hard_box('j_boot',(0,i*6,6),(12,3,1.5))


def _radio():
    # Separate two-piece housing, battery pack and the spring steel belt clip.
    cushion('j_boot',(0,64,-8),(66,128,25),7,4)
    cushion('j_recess',(0,64,-1),(65,124,25),6,3)
    cushion('j_shell',(0,64,10),(64,126,23),7,4)
    with at((0,63,21.3)):
        _plate('j_poly',57,117,5,-1,2,1)
        for x in (-24,24):
            for y in (-53,53):
                _screw(x,y,2,1.65)
    with at((0,91,23.3)):
        _screen('radio',43,30,0)
    with at((0,115,23.25)):
        _plate('j_recess',33,5,1.5,-.3,.8,.35)
        for y in (-1,1):
            hard_box('j_metal',(0,y,1),(28,.78,.67))
        cyl('brass',(-21,0,.35),1.6,1.2,12,(90,0,0))
    with at((0,60,23.3)):
        for x in (-16,16):
            cushion('j_recess',(x,0,.7),(12,9,2),1,steps=1)
            hard_box('j_boot',(x,0,2),(10,7,2))
            hard_box('putty',(x,0,3),(5,1.4,.35))
        for mat,r,z in [('j_recess',8,.4),('j_metal',7,1),('j_poly',4.8,2.3)]:
            cyl(mat,(0,0,z),r,2.2,20,(90,0,0))
        cyl('j_repair',(0,0,3.6),3.8,1.2,18,(90,0,0))
    for i,s in enumerate('123456789*0#'):
        with at(((i%3-1)*15,44-10*(i//3),23.3)):
            _plate('j_recess',13.2,8.5,1.8,-.3,.85,.44)
            _plate('j_poly',11.8,7.6,1.6,.68,3.1,.78)
            jc.mark('key'+s,(0,0,3.25),4.1,5.9,mat='film')
    for side in (-1,1):
        with at((side*32,64,0),(0,90*side,0)):
            for j in range(-5,2):
                hard_box('rubber',(0,j*7,1),(26,3.6,3))
            _plate('j_boot',21,106,4,-3,1.4,1.1)
            with at((0,29,1.3)):
                _plate('j_recess',17,39,5,-.3,1.9,.8)
                if side<0:
                    _plate('j_poly',14,35,4,1.5,4.6,1)
                    for j in range(-3,4):
                        hard_box('j_repair',(0,j*4,4.6),(11,2,.9))
                else:
                    for x in (-3,3):
                        for j in range(-2,3):
                            cyl('brass',(x,j*5,2),1.45,.55,10,(90,0,0))
    with at((0,64,-20),(0,180,0)):
        _plate('j_poly',50,108,6,-1,5,1.5)
        jc.mark('serial',(0,35,5.15),41,17,mat='film')
        _plate('j_boot',22,37,4,4,7,1)
        cyl('iron',(0,14,8),4,28,12,(0,0,90))
        jc.strap('j_metal',[(0,12,9),(0,11,14),(0,8,16),(0,-31,16),
                            (0,-37,14),(0,-42,9),(0,-45,8),(0,-49,9)],19,2)
        for x in [-19,19]:
            for y in [-46,46]:
                _screw(x,y,5,1.45)
    with at((-19,126,1)):
        turn('j_metal',[(0,9),(6,9),(7,8),(10,8),(11,6)],20)
        turn('j_boot',[(9,6.8),(18,6.8),(21,5),(43,4),(63,3.2),(65,2)],20)
        for i in range(3):
            cyl('rubber',(0,12+2*i,0),7.2,1,16)
    for x,h in [(1,19),(21,38)]:
        with at((x,126,1)):
            turn('j_metal',[(0,8.5),(7,8.5),(8,6.8),(10,6.8)],18)
            turn('j_poly',[(9,7),(h-2,6.3),(h,5.5)],20)
            for j in range(12):
                a=j*tau/12
                cyl('rubber',(6.45*sin(a),(h+9)/2,6.45*cos(a)),.85,h-10,6,edge=0)
            hard_box('putty',(0,h,2),(1.4,.5,5))


def _perimeter(x, h, r, z):
    return [(x-r+cos(a)*r if i<2 else r-x+cos(a)*r,
             h-r+sin(a)*r if 0<i<3 else r+sin(a)*r,z)
            for i in range(4) for a in np.linspace((i-1)*pi/2,i*pi/2,6)]


def _bag(x, h, z, r, mat):
    # Keep most of the depth through the side gusset, round the bound corners,
    # tuck the crown, and draw the front in at the piping.
    panels = []
    for depth, tuck, weight in [(-z,10,0),(-z+3,3,.6),(-z+10,1,1),(-z*.23,2,.6),
                                (0,4,.3),(z*.27,2,.5),(z-10,0,1),(z-3,3,.9),(z,12,0)]:
        row = np.array(_perimeter(x-tuck,h-2*tuck,r-tuck,depth))
        row[:,1] += tuck
        t = np.arange(len(row))
        row[:,0] += weight*(1.2*np.sin(t*1.4+depth*.19)+1.4*np.cos(t*3.4-depth*.23))
        row[:,1] += weight*(.9*np.cos(t*1.6+depth*.3)+.8*np.sin(t-depth*.28))
        panels.append(np.vstack([row,row[0]]))
    surface(mat,panels,wrap=True,wear=[0,.5,.12,0,-.38,0,.23,.62,.04])
    cap(mat,panels[0],False)
    cap(mat,panels[-1],True)
    for i in (1,-2):
        sweep('j_trim',panels[i],2.7,7,axis=[0,0,1],loop=True)
    # Zipper and twin sliders, stopped above the wear patch on each side.
    path = _perimeter(x-2,h,r,0)
    zip_path = [(x-2,h*.25,0)]+path[6:18]+[(2-x,h*.25,0)]
    sweep('j_pad',zip_path,3.1,8,2.1,[0,0,1])
    sweep('j_web',zip_path,3.8,6,.49,[0,0,1])
    for i in (-1,1):
        sweep('j_tan',np.array(zip_path)+[0,0,i*6.5],1.55,6,axis=[0,0,1])
        # Pulled together on the side opposite the filler cap.
        y = h-r-17+11*i
        cushion('j_metal',(x+2,y,0),(6,19,12),2,steps=2)
        ring('iron',(x+5,y,0),4,1.55,(90,0,0),1.6,12)
        sweep('j_pad',[(x+7,y-3,0),(x+9,y-14,9*i),(x+9,y-40,14*i),
                       (x+6,y-42,16*i),(x+4,y-40,17*i),(x+4,y-26,15*i),
                       (x+5,y-11,i*5),(x+7,y-3,0)],1.65,6)
    jc.strap('j_trim',[(-x*.38,h-7,-17),(-x*.34,h+9,-17),(-x*.24,h+16,-17),
                       (x*.24,h+16,-17),(x*.32,h+12,-17),(x*.4,h-7,-17)],
             19,4,(0,0,1))


def _loops(x, y, z, h):
    for side in (-1,1):
        u = x*side
        jc.strap('j_web',[(u,y+h,z+5),(u,y+h,z-8),(u,y+h-9,z-14),(u,y+14,z-12),
                          (u,y+4,z-7),(u,y,z+5)],22,4)
        cyl('j_metal',(u,y+16,z-14),7,4,16,(90,0,0))
        cyl('j_shell',(u,y+16,z-16),5,2,16,(90,0,0))


def _medkit():
    _bag(107,144,45,25,'j_canvas')
    _loops(62,15,-45,113)
    for y in [35,101]:
        jc.strap('j_web',[(-95,y,-38),(-89,y,-53),(-67,y,-54),(-38,y,-53),
                          (0,y,-51),(38,y,-53),(67,y,-54),(89,y,-53),(95,y,-38)],
                 23,3,(0,1,0))
    # Strap ends disappear under the broad hook-and-loop patch.
    for side in [-1,1]:
        x = side*73
        jc.strap('j_trim',[(x,5,25),(x,9,42),(x,19,46),(x,115,46),(x,133,41),
                           (x,140,30),(x,138,14)],20,4)
        for y in [38,98]:
            jc.strap('j_web',[(x-16,y,43),(x-13,y,49),(x,y,50),(x+13,y,49),(x+16,y,43)],
                     22,3,(0,1,0))
    for y in (15,130):
        jc.strap('j_tan',[(0,y-16,36),(0,y-11,44),(0,y,47),(0,y+9,43),(0,y+15,37)],26,4)
    for side in [-1,1]:
        # Compression at the centre of the handle ends, held by two bar tacks.
        x = side*42
        jc.strap('j_web',[(x,116,-44),(x,135,-45),(x,143,-40),(x,145,-17)],17,3)
        for y in (119,124):
            hard_box('j_tan',(x,y,-45.7),(14,1,.6))
    cushion('j_trim',(0,76,46),(91,9,88),5,angles=(90,0,0),steps=3)
    cushion('j_pull',(0,76,51),(75,4,75),4,angles=(90,0,0),steps=3)
    jc.mark('cross',(0,76,53.2),70,70)


def _hydration():
    _bag(94,344,41,28,'j_canvas')
    for i in range(5):
        jc.pals((0,53+i*51,41),146,'j_web',26)
    for side in (-1,1):
        x = side*63
        cushion('j_pad',(side*33,172,-42),(51,16,267),14,4,(90,0,0))
        path = [(x*.7,308,-39),(x*.91,312,-59),(x*1.1,296,-79),
                (x*1.22,246,-98),(x*1.28,179,-108),(x*1.22,107,-108),
                (x*1.13,65,-98),(x,35,-71),(x*.8,29,-38)]
        jc.strap('j_trim',path,41,10)
        jc.strap('j_web',np.array(path)+[0,0,-5],24,4)
        with at((x*1.22,114,-112),(-5,180,0)):
            hard_box('j_poly',(0,0,0),(33,26,7))
            for s in [-1,1]:
                hard_box('j_metal',(0,7*s,4),(29,3,4))
                hard_box('j_poly',(15*s,0,4),(4,22,5))
        jc.strap('j_tan',[(x*1.09,12,29),(x*1.24,35,41),(x*1.24,307,41),
                          (x*1.1,330,31)],10,4)
    # Covered reservoir mouth and separate flexible line hanging off the left side.
    cushion('j_web',(0,303,39),(144,19,54),11,4,(90,0,0),soft=1.3)
    jc.pals((0,300,48.5),134,'j_trim',21)
    with at((-48,339,23),(0,0,12)):
        turn('j_poly',[(0,17),(6,17),(8,12),(11,12)],20)
    hose = [(-48,348,23),(-55,358,22),(-65,367,20),(-87,369,16),(-111,357,13),
            (-129,336,11),(-143,296,9),(-152,244,1),(-155,178,-5),(-149,108,-4),
            (-135,59,3),(-116,28,16),(-92,15,32),(-72,14,47),(-46,15,53)]
    sweep('j_web',hose,10.5,12)
    for i in [5,8,10]:
        x,y,z = hose[i]
        t = np.array(hose[i-1])-hose[i+1]
        with at((x,y,z), (np.degrees(np.arctan2(t[2],t[1])),0,
                          -np.degrees(np.arctan2(t[0],t[1])))):
            cyl('j_pad',(0,0,0),12.2,19,16)
    with at((-49,15,53),(0,-4,-87)):
        turn('j_poly',[(0,13),(27,13),(31,10),(51,10),(54,8)],16)
        cyl('rubber',(0,42,0),11,12,16)
    jc.strap('j_trim',[(-37,35,40),(-37,32,55),(-37,24,67),(-37,12,68),
                       (-37,4,63),(-37,0,44),(-37,1,24)],16,3)


def _pouch(width, height, depth, body, flap):
    # A side pleat on each gusset accommodates a larger magazine.
    x,z = width/2,depth/2
    cushion(body,(0,height/2,0),(width,height,depth),13,9,soft=2.5,taper=.025)
    _loops(x*.47,12,-z,height-28)
    for s in (-1,1):
        sweep('j_trim',[(s*(x-5),7,-z+6),(s*(x-3),6,z-10),(s*(x-5),14,z-3),
                        (s*(x-4),height*.55,z-3),(s*(x-9),height-6,z-7)],2.3,6)
        jc.strap('j_web',[(s*(x-6),13,-1),(s*x,22,-2),(s*(x+2),height*.77,0),
                          (s*(x-7),height-2,0)],17,3,(0,0,1))
    y = height*.5
    path = [(0,height-25,-z),(0,height-5,-z),(0,height+2,6-z),(0,height+4,0),
            (0,height+2,z-5),(0,height-9,z+4),(0,y+12,z+7),(0,y,z+6)]
    jc.strap(flap,path,width-5,5)
    for side in [-1,1]:
        sweep('j_trim',np.array(path)+[(x-3.5)*side,0,0],2,7,axis=[1,0,0])
    sweep('j_trim',[(4-x,y,z+6),(0,y,z+6),(x-4,y,z+6)],2.2,7)
    if width>80:
        for i in (1,2):
            jc.pals((0,i*24,z),width-23,'j_web',16)
    else:
        jc.strap('j_trim',[(0,12,z-4),(0,18,z+1),(0,y+15,z+2)],26,4)
    jc.strap('j_web',[(0,height-2,-z),(0,height+6,6-z),(0,height+8,0),
                      (0,height+5,z-3),(0,height-7,z+7),(0,y+8,z+11),(0,y-10,z+9)],20,3.8)
    with at((0,y+4,z+12)):
        _plate('j_poly',25,22,3,-2,3,1)
        _plate('j_shell',19,18,2,2.7,4.5,.8)
        hard_box('j_recess',(0,4,4.6),(16,2,.55))
        hard_box('iron',(0,-6,4.6),(14,2,1))


def _pouches():
    # The three pouches are issued on a two-row strap adapter.
    for y in [39,84]:
        jc.strap('j_web',[(-117,y,-24),(-109,y,-32),(-12,y,-32),(8,y,-34),
                          (29,y,-40),(111,y,-40),(117,y,-29)],24,4,(0,1,0))
    for x in (-88,-18):
        with at((x,0,0)):
            _pouch(64,121,53,'j_web','j_canvas')
    with at((72,0,0)):
        _pouch(104,146,68,'j_trim','j_pad')


def _tourniquet():
    # Several turns compacted for issue, a rigid windlass and a red keeper.
    for i in range(3):
        x = 68-i*6
        jc.strap('j_pad',[(x-12,0,11-i*3),(-x+6,0,11-i*3),(-x,0,7-i*3),
                          (-x,0,-7+i*3),(-x+5,0,-11+i*3),(x-4,0,-11+i*3),
                          (x,0,-5+i*2),(x,0,6-i*2),(x-7,0,11-i*3),(x-13,0,11-i*3)],
                 40,3,(0,1,0))
    jc.strap('j_boot',[(-51,0,10),(-42,0,13),(30,0,13),(41,0,10)],39,4,(0,1,0))
    with at((-54,0,0),(0,0,90)):
        pts = _perimeter(22,25,5,13)
        sweep('gunmetal',np.array(pts+[pts[0]])-[0,12.5,0],2.6,8,axis=[0,0,1],loop=True)
        cyl('j_poly',(0,0,14),3.3,43,16,(0,0,90))
    with at((0,0,20),(0,0,-90)):
        turn('j_poly',[(-49,4),(-47,6),(-26,6),(-22,4.7),(22,4.7),
                       (26,6),(47,6),(49,4)],20)
        for s in (-1,1):
            for i in range(6):
                cyl('j_metal',(0,s*(27+i*3.5),0),6.5,1.7,16)
    for s in (-1,1):
        jc.strap('j_poly',[(s*37,-12,11),(s*37,-8,22),(s*37,-6,27),(s*37,0,29),
                           (s*37,6,27),(s*37,8,22),(s*37,12,11)],7,3)
    jc.strap('j_trim',[(41,13,12),(51,14,17),(60,16,19),(64,15,19),
                       (65,11,19),(65,-11,19),(64,-15,19),(60,-16,19),
                       (52,-16,17),(41,-13,12)],6,2,(0,0,1))
    jc.strap('j_pull',[(6,-23,-1),(6,-19,-15),(6,17,-15),(6,25,-10),(6,29,0),
                       (6,29,21),(6,24,27),(6,0,29),(6,-25,28),(6,-31,20),(6,-31,1),
                       (6,-25,-9),(6,-17,-13)],19,4)
    cyl('j_poly',(6,1,31),3.2,1,12,(90,0,0))
    cyl('cast',(6,1,31.5),1.7,1,10,(90,0,0))


def _chemlight(red):
    # A crimp, moulded cap, and open attachment hook. Only the fill is emissive.
    cap_mat = 'putty' if red else 'j_poly'
    fill = 'j_chem_r' if red else 'j_chem_y'
    body = 'red' if red else 'gold'
    turn(body,[(0,5),(.6,7),(2,8),(12,8),(13,7.5)],24)
    turn(fill,[(9,7.7),(14,8),(17,7.5),(116,7.5),(119,8),(122,8)],24)
    turn(cap_mat,[(121,8.1),(123,8.3),(126,7),(131,7),(132,6.5)],24)
    for i in [3,6,125]:
        ring(cap_mat if i>120 else body,(0,i,0),8,.54,n=24)
    sweep(cap_mat,[(-4,129,0),(-5,139,0),(-5,146,0),(-4,149,0),(-2,151,0),
                   (2,151,0),(4,149,0),(5,146,0),(5,138,0),(3,137,0)],1.9,10,1.64,[0,0,1])
    for x in [-3,0,3]:
        hard_box(cap_mat,(x,128,6.8),(1,5,1))


def build(key):
    if key in ('jcc_chem_red','jcc_chem_yellow'):
        _chemlight(key=='jcc_chem_red')
    else:
        {'jcc_r7':_radio,'jcc_tablet':_tablet,'med_jcc_mk3':_medkit,
         'jcc_pouches':_pouches,'jcc_h2':_hydration,'med_jcc_tq1':_tourniquet}[key]()
