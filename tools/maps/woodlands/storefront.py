"""Editable General Store source. Run in Blender 5.3 with this file as __file__.
Build in the lot's metre frame (+Y up, +Z street). Export only our temporary scene.
"""
from collections import defaultdict
from functools import lru_cache
from math import pi, sin, cos, atan2, hypot
from pathlib import Path
import json
import random

import bpy
import bmesh
from mathutils import Matrix, Vector

OUT = Path(__file__).resolve().parents[3] / 'assets/terrain/cove/market'
rng = random.Random(265)
X, Y, Z = (Vector(a) for a in ((1,0,0),(0,1,0),(0,0,1)))
batches = defaultdict(lambda: ([], [], [], []))
solids = []
group = 'Shell'


def frame(x=0, z=0, turn=0):
    global origin, axes
    origin = Vector((x, 0, z))
    axes = Matrix.Rotation(turn, 3, Y)


@lru_cache(None)
def profile(size, bevel, sides):
    bm = bmesh.new()
    if sides:
        bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=size[0],
                              radius2=size[1], depth=size[2])
    else:
        bmesh.ops.create_cube(bm, size=1.)
        bmesh.ops.scale(bm, vec=size, verts=list(bm.verts))
    if bevel:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bevel, min(size)*.38),
                        segments=2 if bevel >= .003 else 1, profile=.5)
    bm.normal_update()
    bm.verts.index_update()
    result = ([v.co.copy() for v in bm.verts], [([v.index for v in f.verts], f.normal.copy()) for f in bm.faces])
    bm.free()
    return result


def solid(tag, p, size, rot=Matrix.Identity(3)):
    a = axes @ rot
    solids.append([tag, list(origin + axes @ Vector(p)), list(size), [list(c) for c in a.col]])


def part(key, p, size, bevel=.004, rot=Matrix.Identity(3), sides=0, tint=1):
    vs, fs = profile(size, bevel, sides)
    verts, faces, uv, shades = batches[(group, key)]
    start = len(verts)
    pts = [Vector(p) + rot @ v for v in vs]
    verts.extend(origin + axes @ v for v in pts)
    # Sweep grain along the long dimension of frames. Mortar and boards remain
    # registered across separate lintels, reveals and infill on the same wall.
    for indices, normal in fs:
        faces.append([start+i for i in indices])
        normal = rot @ normal
        face = max(range(3), key=lambda k:abs(normal[k]))
        u,v = ((2,1),(0,2),(0,1))[face]
        if (key in ('fir','cream','pine') and size[v]>size[u]) or (key=='pole' and v==1):
            u,v = v,u
        uv.extend((pts[i][u], pts[i][v]) for i in indices)
    shades.extend([tint]*len(vs))


def box(k,x,y,z,a,b,c,bevel=.005,tilt=0,roll=0,tint=1):
    part(k,(x,y,z),(a,b,c),bevel,Matrix.Rotation(tilt,3,X) @ Matrix.Rotation(roll,3,Z),tint=tint)


def pipe(k,a,b,r,end=None,n=16):
    a,b = Vector(a),Vector(b)
    part(k,(a+b)*.5,(r,end or r,(a-b).length),.001,Z.rotation_difference(b-a).to_matrix(),n)


def rail(k,a,b,w,d):
    a,b = Vector(a),Vector(b)
    part(k,(a+b)*.5,(w,d,(a-b).length),.004,Z.rotation_difference(b-a).to_matrix())


def art(k,x,y,z,w,h):
    verts, faces, uv, shades = batches[(group,k)]
    faces.append(list(range(len(verts),len(verts)+4)))
    for u,v in ((0,0),(1,0),(1,1),(0,1)):
        verts.append(origin+axes@Vector((x+(u-.5)*w,y+(v-.5)*h,z)))
        uv.append((u,v))
        shades.append(1)


def sash(x,y,width,height,loft):
    mid=y+height*.5
    box('glass',x,mid,-.155,width,height,.008,.001)
    if loft:
        # Linen shades behind the glass, part drawn at different heights.
        length = rng.uniform(.45,1.55)
        box('blind',x,y+height-length*.5,-.255,width-.02,length,.009)
        pipe('fir',(x-width*.5,y+height-length,-.25),(x+width*.5,y+height-length,-.25),.011)
    for s in (-1,1):
        for m,d,f,t in [('fir',-.153,.088,.098),('cream',-.099,.045,.048),('pine',-.075,.017,.022)]:
            inset = .034 if m=='fir' else .06 if m=='cream' else .086
            box(m,x+s*(width/2-inset),mid,d,f,height,t)
            box(m,x,mid+s*(height/2-inset),d,width-.075,f,t)
    box('cream',x,mid,-.113,width-.1,.063,.075)
    for i in range(1,round(width/.42)):
        box('cream',x-width/2+i*width/round(width/.42),mid,-.127,.028,height-.14,.047,.002)
    box('stone',x,y-.057,.012,width+.22,.114,.383,.012)
    box('stone',x,y-.118,.083,width+.105,.038,.165)
    box('stone',x,y+height+.077,-.023,width+.238,.154,.329,.009)
    if loft:
        # Radiating soldier course and keystone over the stone lintel.
        for i in range(-7,8):
            box('soldier',x+.095*i,y+height+.267-.0013*i*i,.017,.09,.205,.093,.004,roll=-i*.023,tint=rng.uniform(.67,1))
        box('stone',x,y+height+.204,.065,.148,.384,.092,.009)


def elevation(angle,width,front=False,north=False,rear=False):
    frame(5*sin(angle),5*cos(angle),angle)
    # Continuous backing stops at the heads and sills. No wall behind glazing.
    def masonry(x0,x1,y0,y1):
        if x1-x0<.01: return
        box('brick',(x0+x1)/2,(y0+y1)/2,-.12,x1-x0,y1-y0,.24,.002)
        if y0<3.1 and not front:
            box('wash',(x0+x1)/2,(y0+y1)/2,-.247,x1-x0,y1-y0,.014,.001)
    if front:
        for s in (-1,1):
            masonry(4.25*s-.37,4.25*s+.37,0,2.81)
            # Full corner piers overlap the returns.
            masonry(4.81*s-.19,4.81*s+.19,0,2.81)
            solid('concrete',(s*4.44,1.4,-.12),(1.12,2.8,.25))
            for y,h,t in [(.28,.56,.11),(.58,.068,.18),(2.6,.18,.135),(2.74,.09,.21)]:
                box('stone',s*4.441,y,.006,1.134,h,t,.009)
        masonry(-5,5,2.81,4.04)
        solid('concrete',(0,4.8,-.12),(10,4,.24))
    else:
        # South lights line up with the old work area. North lights clear stock.
        cuts = [] if rear else ([-2.82,0,2.82] if north else [-1.15,1.66])
        sill = 2.17 if north else 1.564
        win = 1.93 if north else 2.11
        edge = -width/2
        for cx in cuts:
            a,b = cx-win*.5,cx+win*.5
            masonry(edge,a,0,3.15)
            masonry(a,b,0,sill)
            masonry(a,b,2.82,3.15)
            sash(cx,sill,win,2.82-sill,False)
            edge=b
        masonry(edge,width*.5,0,3.15)
        masonry(-width*.5,width*.5,3.15,4.04)
        solid('concrete',(0,3.38,-.12),(width,6.76,.24))
        box('stone',0,.16,.01,width,.35,.115,.008)
        box('fir',0,.084,-.272,width,.168,.04)
        box('cream',0,.176,-.28,width,.029,.046)
    edge=-width/2
    for cx in ([-3.32,-1.94,0,1.94,3.32] if front else [-2.81,0,2.81]):
        a,b = cx-.59,cx+.59
        masonry(edge,a,4.04,5.82)
        sash(cx,4.04,1.18,1.78,True)
        edge=b
    masonry(edge,width/2,4.04,5.82)
    masonry(-width/2,width/2,5.82,6.94)
    box('stone',0,6.95,0,width+.09,.114,.42,.012)
    if front:
        for y,h,t,l in [(3.57,.086,.36,10.13),(3.66,.078,.25,10),(6.4,.091,.224,10.04),
                        (6.51,.127,.28,10.11),(6.79,.08,.324,10.22),(6.887,.12,.439,10.34),
                        (7.034,.06,.53,10.42)]:
            box('cream' if y>6.3 else 'stone',0,y,t*.29,l,h,t,.007)
        for i in range(-16,17):
            box('fir',i*.305,6.64,.089,.132,.22,.233)
            box('cream',i*.305,6.67,.116,.153,.132,.235)
        for x in [-4.71,4.71]:
            box('brick',x,5.27,.069,.49,3.14,.14)
            box('stone',x,7.12,.04,.641,.17,.562,.013)
            box('stone',x,7.24,.04,.542,.097,.455,.011)
        # Small stepped parapet over the original central bay.
        box('brick',0,7.19,-.064,2.28,.54,.32)
        box('stone',0,7.46,-.04,2.49,.11,.477,.012)
        box('stone',0,7.259,.111,1.51,.31,.12)
        art('date',0,7.259,.174,1.468,.276)


frame()
box('stone',0,-.61,0,10,1,10,.014)
box('floor',0,-.055,0,10,.11,10,.002)
solid('wood',(0,-.065,0),(10,.13,10))
solid('concrete',(0,-.63,0),(10,1,10))
for yaw,span in [(0,10),(pi/2,9.52),(-pi/2,9.52),(pi,10)]:
    elevation(yaw,span,front=yaw==0,north=yaw==pi/2,rear=yaw==pi)
frame()
box('ceiling',0,3.238,0,9.52,.206,9.52)
box('tar',0,6.566,0,9.53,.126,9.53,tilt=-.019)
for s in [-1,1]:
    box('zinc',s*4.747,6.67,0,.074,.282,9.54)
    box('brick',s*3.94,6.844,-3.62,.633,1.06,.753)
    box('stone',s*3.94,7.395,-3.62,.74,.119,.86)
    for z in [-3.8,-3.46]:
        pipe('soldier',(s*3.94,7.44,z),(s*3.94,7.7,z),.146,.124,32)
        pipe('tar',(s*3.94,7.702,z),(s*3.94,7.706,z),.097,n=32)
# Ceiling panels, joists, picture rail and conduit.
for i in range(-7,8):
    for axis in [0,pi/2]:
        frame(0,0,axis)
        box('cream',i*.6096,3.121,0,.033,.028,9.51)
frame()
for z in [-4.28,-1.84,.6,3.04]:
    box('fir',0,3.02,z,9.55,.195,.147,.008)
    box('pine',0,2.925,z,9.54,.048,.198,.004)
for s in [-1,1]:
    box('fir',s*4.694,3.008,0,.116,.249,9.55)
    box('cream',s*4.675,2.883,0,.168,.06,9.55)
for z in [-3.05,-.615,1.82]:
    for x in [-2.3,.12,2.67]:
        box('enamel',x,3.059,z,.972,.073,.214,.009)
        box('zinc',x,3.102,z,1.01,.023,.256)
    pipe('zinc',(-4.761,3.075,z),(4.761,3.075,z),.013)
# Back of the locked staff door, inner frame and panic bar.
for x in [2.81,4.21]:
    box('fir',x,1.177,-4.704,.092,2.354,.087)
box('fir',3.51,2.343,-4.7,1.51,.102,.084)
box('pine',3.51,1.15,-4.717,1.302,2.3,.06)
box('zinc',3.51,.16,-4.68,1.28,.288,.018)
box('iron',3.51,1.616,-4.673,.502,.541,.04)
for x in (3.02,3.99):
    box('zinc',x,1.01,-4.639,.079,.192,.122)
pipe('zinc',(3.02,1.01,-4.568),(3.99,1.01,-4.568),.029)

# Canted display, continuous glazed clerestory and deep panelled stall risers.
def display(span, flat):
    length = span-.034
    solid('wood',(0,.254,-.042),(span,.508,.149))
    solid('glass',(0,1.56,0),(span,2.10,.03))
    box('pine',0,.241,-.048,span,.482,.132)
    for i in range(3 if flat else 2):
        step = length/(3 if flat else 2)
        x = -length*.5+(i+.5)*step
        box('fir',x,.258,.018,step-.046,.351,.034)
        box('pine',x,.258,.043,step-.088,.304,.024)
        box('pine',x,.258,.059,step-.152,.238,.019)
        for s in [-1,1]:
            box('gold',x+s*(step*.5-.068),.258,.057,.008,.267,.008,.002)
            box('gold',x,.258+s*.13,.057,step-.13,.008,.008,.002)
    box('iron',0,.04,.035,span,.079,.107)
    box('cream',0,.484,0,span,.075,.243,.007,tilt=.075)
    box('zinc',0,.531,0,span,.024,.249,.003,tilt=.075)
    for h in [.575,2.127,2.591]:
        box('pine',0,h,0,span,.085,.117)
        box('cream',0,h,.06,span,.043,.024)
        for side in [-1,1]:
            box('fir',0,h+side*.04,0,span,.022,.062)
    for i in range(1,round(span/.42)):
        box('cream',i*span/round(span/.42)-span/2,2.35,0,.031,.411,.062)
    if flat:
        box('pine',0,1.34,0,.052,1.57,.088)
        box('gold',0,1.34,.047,.016,1.57,.01)
    for s in [-1,1]:
        box('pine',s*(span/2-.031),1.31,0,.062,2.62,.143)
    box('glass',0,1.582,0,length,2.03,.009,.002)
    # Two narrow enamel pinstripes screen the back of the sill.
    for h in [.726,.762]:
        box('gold',0,h,.009,length,.009,.005,.001)


group='Entrance'
for s in [-1,1]:
    frame(s*2.834,5)
    display(2.1,True)
    frame(s*1.29,4.255,-s*atan2(1.49,.98))
    display(hypot(1.49,.98),False)
    frame()
    # Fluted corner stanchion and recessed door stops.
    for x,z in [(s*1.78,5),(s*.777,3.51)]:
        box('pine',x,1.325,z,.129,2.65,.148)
        for shift in [-.043,0,.043]:
            pipe('fir',(x+shift,.18,z+.067),(x+shift,2.51,z+.067),.014)
        for h in [.11,2.536]:
            box('cream',x,h,z,.17,.154,.192)
            box('gold',x,h+.076,z,.181,.017,.2)
    for h in [.323,1.231,2.179]:
        box('gold',s*.699,h,3.575,.044,.113,.029)
        pipe('gold',(s*.68,h-.071,3.601),(s*.68,h+.071,3.601),.013)
    box('fir',s*.717,1.282,3.519,.058,2.47,.188)
box('pine',0,2.507,3.51,1.55,.249,.186)
box('fir',0,2.524,3.596,1.28,.135,.037)
art('address',0,2.524,3.618,1.238,.113)
box('cream',0,2.386,3.558,1.45,.053,.137)
box('zinc',0,.011,3.562,1.42,.021,.26,.005)
for z in [3.501,3.54,3.579,3.618]:
    box('iron',0,.022,z,1.39,.005,.009,.001)
# Ribbed mat, boxed vestibule ceiling, and fascia behind canopy.
box('tar',0,.009,2.758,1.3,.018,.956,.009)
for i in range(55):
    box('rubber',0,.019,2.321+.016*i,1.234,.006,.009,.002)
box('ceiling',0,2.711,4.261,9.46,.181,1.59)
box('enamel',0,2.586,4.622,1.043,.071,.232,.009)
box('pine',0,2.776,5.079,8.63,.291,.239)
box('pine',0,3.29,5.047,9.26,.499,.155)
for y in [3.11,3.483]:
    box('cream',0,y,5.119,9.284,.046,.084)
# Sprung entry closer, latch and hinge blocks bridge the open leaf.
for height in [.323,1.231,2.179]:
    rail('iron',(-.695,height,3.588),(-.751,height,3.359),.036,.036)
pipe('zinc',(-.493,2.346,3.521),(-.764,2.309,3.166),.012)
pipe('zinc',(-.764,2.309,3.166),(-1.04,2.31,3.213),.012)
rail('iron',(-.959,2.288,3.244),(-1.121,2.288,3.174),.049,.073)
# Propped entry has no lock or interactable in the survey.
frame(-.751,3.387,2.735)
for y,h in [(.211,.422),(2.274,.128),(1.011,.093)]:
    box('pine',.531,y,0,1.062,h,.061)
for x in [.05,1.012]:
    box('pine',x,1.165,0,.102,2.33,.061)
box('glass',.531,1.295,0,.893,1.878,.008)
for x in [.108,.954]:
    box('fir',x,1.316,-.022,.026,1.787,.028)
for y in [.436,.953,1.067,2.193]:
    box('fir',.531,y,-.022,.84,.024,.028)
box('zinc',.531,.123,-.035,1.02,.207,.011)
box('gold',.974,1.03,-.038,.074,.331,.019,.005)
pipe('gold',(.969,.913,-.094),(.969,1.155,-.094),.019)
for h in [.913,1.155]:
    pipe('gold',(.969,h,-.032),(.969,h,-.094),.024)
box('zinc',.531,.123,.035,1.02,.207,.011)
pipe('gold',(.955,.908,.092),(.955,1.227,.092),.021)
for h in [.914,1.223]:
    pipe('gold',(.955,h,.02),(.955,h,.092),.024)
solid('wood',(.53,1.155,0),(1.061,2.31,.064))
frame()
# Standing-seam sheet, wood decking, exposed rafter tails and a built-up edge.
group='Porch'
for i in range(12):
    z=5.084+i*.174
    box('cream',0,3.064-.184*(z-5),z,9.94,.072,.174,.003,tilt=.182)
box('pine',0,2.92,6.05,10.012,.067,2.158,.005,tilt=.182)
for i in range(-10,11):
    box('zinc',i*.493,2.975,6.05,.026,.065,2.159,.004,tilt=.182)
    box('pine',i*.493,2.769,6.05,.083,.148,2.11,.004,tilt=.182)
    for z in [5.18,6.925]:
        pipe('zinc',(i*.493,3.108-.184*(z-5),z),(i*.493,3.148-.184*(z-5),z),.018,n=6)
box('pine',0,2.648,7.08,10.02,.257,.089,.012)
box('cream',0,2.578,7.131,10.05,.075,.041)
box('fir',0,2.464,6.77,9.83,.203,.212,.009)
box('pine',0,2.395,6.77,9.864,.107,.243,.009)
for x in [-4.55,-1.71,1.71,4.55]:
    z=6.77
    # Turned posts on socketed stone shoes with collars and cast spandrels.
    for low,hi,r,t,k in [(-.055,.272,.16,.152,'stone'),(.272,.329,.167,.167,'iron'),
                        (.329,.405,.124,.123,'pine'),(.405,.475,.123,.088,'pine'),
                        (.475,2.02,.085,.073,'pine'),(2.02,2.116,.082,.128,'pine'),
                        (2.116,2.239,.128,.145,'pine'),(2.239,2.366,.15,.15,'cream')]:
        pipe(k,(x,low,z),(x,hi,z),r,t,8 if hi<.4 else 24)
    solid('metal',(x,1.17,z),(.196,2.4,.196))
    for h,r in [(.406,.129),(.493,.101),(1.99,.089),(2.119,.142),(2.221,.157)]:
        pipe('gold',(x,h,z),(x,h+.023,z),r,n=24)
    for vec in [Vector((0,0,-1)),X,-X]:
        if abs(x+vec.x*.53)>4.89:continue
        start=Vector((x,2.346,z))
        curve=[start+vec*(.596-.515*cos(i*pi/24))-Y*(.598-.515*sin(i*pi/24)) for i in range(13)]
        for a,b in zip(curve,curve[1:]):
            rail('pine',a,b,.052,.052)
        rail('iron',start+vec*.096-Y*.596,start+vec*.594-Y*.065,.025,.025)
        for i in [1,2,3]:
            off=vec*(.106+.061*i)
            rail('gold',start+off-Y*.042,start+off-Y*(.515-i*.066),.014,.014)
# Dry-goods cart parked beside the north pier. Shelves carry returnable crates.
for s in [-1,1]:
    for z in [5.336,5.91]:
        x=3.016+s*.571
        pipe('rubber',(x-.035,.062,z),(x+.035,.062,z),.084,n=28)
        pipe('zinc',(x-.038,.062,z),(x+.038,.062,z),.052,n=24)
        box('iron',x,.151,z,.091,.116,.083)
        pipe('pine',(x,.19,z),(x,.89,z),.026)
    for h in [.201,.58]:
        if s==1: box('fir',3.016,h,5.623,1.327,.052,.662)
        box('zinc',3.016,h+.011,5.623+s*.333,1.351,.078,.018)
    pipe('pine',(3.587,.888,5.623+s*.287),(2.445,.888,5.623+s*.287),.026)
    pipe('pine',(3.016+s*.571,.888,5.34),(3.016+s*.571,.888,5.91),.026)
solid('metal',(3.016,.438,5.623),(1.32,.917,.698))
# Enamel trade sign on forged straps. Original fascia stays unlettered.
frame(-2.92,6.813)
box('iron',0,2.108,0,1.667,.512,.062,.022)
art('sign',0,2.108,.034,1.637,.479)
for x in [-.576,.576]:
    box('zinc',x,2.333,0,.053,.283,.11)
# Route the front downspout to the grate. Old feeder mast and porcelain stay.
frame()
for s in [-1,1]:
    box('pine',s*4.971,2.801,6.033,.082,.213,2.081,.006,tilt=.182)
    pipe('iron',(s*4.413,2.35,5.055),(s*4.413,2.991,5.055),.015)
for h in [1.2,2.19]:
    pipe('iron',(-4.732,h,6.79),(-4.732,h,7.189),.024)
pipe('iron',(-4.733,.152,7.18),(-4.733,.058,7.49),.053)

group='Forecourt'
# Cast in short pours. Slope across the walk, returning flush at the store sill.
for i in range(8):
    x= -4.375+1.25*i
    box('paving',x,-.112,6.124,1.239,.182,2.247,.009,tilt=.016,tint=rng.uniform(.8,1))
    box('stone',x,-.152,7.345,1.243,.24,.19,.016,tint=rng.uniform(.77,1))
    box('tar',x,-.046,7.238,1.248,.015,.024)
solid('concrete',(0,-.113,6.216),(10,.18,2.43),Matrix.Rotation(.016,3,X))
# North corner follows the service turn. Close the edge with a quarter round curb.
for i in range(9):
    t=(i+.5)*pi/18
    frame(4.99+1.095*sin(t),6.25+1.095*cos(t),t)
    box('stone',0,-.142,0,.19,.22,.19,.008)
frame()
pipe('paving',(4.984,-.177,6.25),(4.984,-.048,6.25),.999,n=48)
solid('concrete',(5.46,-.115,6.26),(.923,.131,1.64))
# Crossfall along the parking strip matches the surveyed DEM. A physical inlet
# interrupts the gutter. Loose aggregate tails off into the drive and pole bed.
def grade(x):
    return -.138+.0071*x


for x0,x1 in [(-5,-4.98),(-4.37,2.5),(2.5,5)]:
    x=(x0+x1)/2
    box('paving',x,grade(x)-.018,7.644,x1-x0,.095,.402,.007,roll=.0071,tint=.72)
box('tar',-4.68,-.149,7.643,.627,.062,.398)
for i in range(13):
    box('iron',-4.96+.047*i,-.126,7.644,.023,.028,.39,.004)
for z in [7.464,7.644,7.824]:
    box('iron',-4.68,-.122,z,.614,.027,.027)
for i in range(440):
    x=rng.uniform(-5,6.1)
    z=rng.choice([7.488,8.714,10.29]) + rng.gauss(0,.081)
    if x<2.54 and 8.1<z<9.3 or z>10.5: continue
    r=rng.uniform(.006,.039)
    part('gravel',(x,grade(x)+(.019 if z<7.86 else .001),z),(r,r*.68,r*.56),.002,
         Matrix.Rotation(rng.uniform(0,pi),3,Y)@Matrix.Rotation(1.49,3,X),6,rng.uniform(.38,1))
# Tapered pressure-treated pole, step irons, retaining bands and weather head.
pipe('pole',(4.44,-.21,7.76),(4.44,8.278,7.76),.166,.114,32)
solid('wood',(4.44,4.03,7.76),(.277,8.35,.277))
for y in [.111,2.71,5.84,7.96]:
    pipe('iron',(4.44,y,7.76),(4.44,y+.053,7.76),.174-y*.006,n=32)
for i in range(13):
    s=1 if i%2 else -1
    pipe('zinc',(4.44,2.75+i*.36,7.76),(4.44+s*.299,2.75+i*.36,7.76),.016)
box('fir',4.44,7.91,7.76,.177,.173,2.42)
for s in (-1,1):
    rail('iron',(4.44,7.33,7.76),(4.44,7.86,7.76+.82*s),.042,.056)
pipe('zinc',(4.591,.038,7.835),(4.579,4.884,7.823),.029)
box('iron',4.62,1.591,7.831,.162,.444,.244,.019)


def export():
    scene = bpy.data.scenes.new('Cove bake')
    old=bpy.context.window.scene
    try:
        bpy.context.window.scene=scene
        for (section,name),(vertices,polygons,texels,tones) in batches.items():
            mesh=bpy.data.meshes.new(section+'__'+name)
            mesh.from_pydata([(p.x,-p.z,p.y) for p in vertices],[],polygons)
            mesh.update()
            layer=mesh.uv_layers.new()
            layer.uv.foreach_set('vector',[x for t in texels for x in t])
            col=mesh.color_attributes.new('Tone','BYTE_COLOR','POINT')
            col.data.foreach_set('color',[v for t in tones for v in (t,t,t,1.)])
            obj=bpy.data.objects.new(mesh.name,mesh)
            scene.collection.objects.link(obj)
        bpy.context.view_layer.update()
        bpy.ops.export_scene.gltf(filepath=str(OUT/'storefront.glb'),export_format='GLB',
                                  use_active_scene=True,export_materials='NONE',
                                  export_all_vertex_colors=True,export_texcoords=True,export_yup=True)
        with (OUT/'solids.json').open('w') as f:
            json.dump(solids,f,separators=(',',':'))
        print('Storefront',len(batches),len(solids),sum(len(b[1]) for b in batches.values()))
    finally:
        bpy.context.window.scene=old
        for obj in list(scene.objects):
            mesh=obj.data
            bpy.data.objects.remove(obj,do_unlink=True)
            bpy.data.meshes.remove(mesh)
        bpy.data.scenes.remove(scene)


export()
