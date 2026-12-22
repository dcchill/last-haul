"""Non-drivable Woodlands roadside fleet. Blender background, +Z forward.
The body, lip and wheel wells share arch samples. The stock pickup and van
have a longitudinal X axis in the existing deployment.
"""
import sys
from pathlib import Path
sys.dont_write_bytecode = True
sys.path.insert(0,str(Path(__file__).parent/'fidelity'))
from forms import X,Y,Z,V,pi,tau,cos,sin,rx,ry,rz,group,groups,part,box,beam,bridge,lathe,ring,rod,bend,sweep,save,SIDES

STEEL = 'fleet_steel'
TRIM = 'fleet_trim'
TYRE = 'fleet_tire'
GLASS = 'fleet_glass'


def wheel(p,s,r,w,farm=False):
    # Retained hub nuts, bead, a dished metal centre and shouldered tread.
    p = V(p)
    axis = X*s
    def turn(m,profile,n=28):
        lathe(m,p,axis,[(i*w,j*r) for i,j in profile],n)
    turn(TYRE,[(-.47,.46),(-.5,.73),(-.41,.928),(-.31,.992),(.32,1),(.43,.929),(.51,.79),(.472,.589),(.432,.473)],36)
    for rr in [.635,.821]:
        ring(TRIM,p+axis*w*.481,axis,r*rr,.006)
    turn('corroded' if farm else STEEL,[(.405,.524),(.495,.546),(.527,.513),(.523,.479),
         (.436,.461),(.438,.344),(.528,.259),(.54,.116)])
    turn('fleet_frame',[(.49,.19),(.562,.154),(.618,.15),(.653,.11)],16)
    for i in range(8):
        a = i*pi/4
        offset = Y*cos(a)+Z*sin(a)
        start = p+offset*(.243*r)+axis*(w*.51)
        rod('bolt',start,start+axis*.026,.013,6)
        start = p+offset*(.398*r)+axis*(w*.429)
        rod(TRIM,start,start+axis*.009,r*.058,10)
    if farm:
        for n in range(25):
            for t in SIDES:
                rotation = rx(n*tau/25+t*.067)
                box(TYRE,p+rotation@V((w*.24*t,r*.986,0)),(w*.615,.052,.081),.009,rotation@ry(t*.61))
    else:
        for t in SIDES:
            ring(TRIM,p+axis*(t*w*.196),axis,r*.99,.006)


def shell(width,height,floor,stations):
    # Sheet steel side, crease at waist height, crowned deck and return.
    loops = []
    for z,lower,inset,dip in stations:
        w,h = width-inset,height-dip
        side = [(w-.064,lower),(w-.012,lower+.022),(w,lower+.061),
                (w,h-.074),(w-.022,h-.031),(w-.058,h-.01),(w*.57,h+.008)]
        profile = side+[(0,h+.015)]+[(-x,y) for x,y in side[::-1]]
        loops.append([V((x,y,z)) for x,y in profile])
    return loops


def arches(paint,w,h,lo,hi,wheels,r):
    y0 = r*.81
    stations = [(lo,y0,.119,.107),(lo+.034,y0,.062,.073),(lo+.15,y0,.005,.011)]
    for mid in wheels:
        R = r+.063
        for s in SIDES:
            arch = []
            for j in range(19):
                a = pi*j/18
                arch.append(V((s*(w+.001),r+sin(a)*R,mid-cos(a)*R)))
            sweep(TRIM,arch,.022,7)
            sweep(paint,[v+Y*.016 for v in arch],.016,6)
        stations.append((mid-R-.026,y0,0.,0.))
        stations.extend((v.z,v.y,0.,0.) for v in arch)
        stations.append((mid+R+.026,y0,0.,0.))
    stations.extend([(hi-.18,y0,.012,.007),(hi-.053,y0,.057,.048),(hi,y0,.106,.109)])
    bridge(paint,shell(w,h,y0,stations))
    box('fleet_frame',(0,r*.97,(hi+lo)/2),(w*1.48,r*.64,hi-lo-.26),.054)
    for s in SIDES:
        for mid in wheels:
            wheel((s*(w-.091),r,mid),s,r,r*.622)


def glass(points):
    # The perimeter gasket is proud of the glass and under the welded pillars.
    part(GLASS,points,[(0,1,2,3)])
    sweep(TRIM,[V(v) for v in points],.019,7,True)


def cab(paint,w,h,roof,back,front,slope,tail,split):
    top = w*.845
    outline = [(back,w,h+.016),(back+tail,top,roof-.092),
               (back+tail+.079,top-.02,roof-.04),(front-slope-.103,top-.027,roof-.041),
               (front-slope,top,roof-.087),(front,w,h+.016)]
    # Glass panels form actual openings between the pillars.
    a,b = back+tail,front-slope
    box(paint,(0,roof-.048,(a+b)*.5),(top*2+.018,.111,b-a+.114),.048)
    for side,f,g in [(1,front,b),(-1,back,a)]:
        corners = [(side*w,h,f),(-side*w,h,f),(-side*top,roof-.063,g),(side*top,roof-.063,g)]
        glass([corners[i] for i in (1,0,3,2)])
        for t in SIDES:
            beam(paint,(t*w,h-.018,f),(t*top,roof-.04,g),.077,.079,.017)
        if side>0:
            for x in (-.37,.37):
                bend(TRIM,[(x+.174,h+.028,f+.011),(x+.072,h+.093,f-.026),(x-.337,h+.111,f-.046)],.012)
    # Fixed glazing strips are split by B-pillars and rounded belt moldings.
    for s in SIDES:
        runs = [(back,a),(front,b)]
        if split:
            runs.insert(1,((back+front)*.5,(a+b)*.5))
        for j,((l,tl),(u,tu)) in enumerate(zip(runs,runs[1:])):
            points = [(s*w,h,l),(s*w,h,u),(s*top,roof-.061,tu),(s*top,roof-.061,tl)]
            glass(points[::-1] if s==1 else points)
            if j:
                beam(paint,(s*w,h,l),(s*top,roof-.047,tl),.087,.094,.011)
            z = l+.178
            box(TRIM,(s*(w+.012),h-.122,z),(.041,.064,.217),.012)
            box(STEEL,(s*(w+.026),h-.112,z),(.036,.026,.169),.006)
            rod(TRIM,(s*(w+.006),h-.012,l),(s*(w+.006),h-.538,l),.008,6)
        box('fleet_chrome',(s*(w+.005),h-.034,(front+back)/2),(.022,.019,front-back),.005)
        rod(TRIM,(s*w,h+.02,front-.22),(s*(w+.149),h+.11,front-.238),.022)
        box(paint,(s*(w+.147),h+.146,front-.222),(.194,.134,.134),.041)
        box('mirror',(s*(w+.148),h+.148,front-.283),(.157,.101,.019),.008)


def grille(w,h,z):
    box(TRIM,(0,h-.274,z),(w*1.724,.32,.067),.019)
    for i in range(7):
        box(STEEL,(0,h-.39+i*.041,z+.037),(w*.866,.013,.023),.003)
    for s in SIDES:
        p = V((s*w*.659,h-.229,z+.024))
        box(STEEL,p,(w*.417,.167,.045),.015)
        box('ivory',p+Z*.019,(w*.399,.144,.042),.011)
        for i in range(7):
            box('zinc',p+Z*.042+X*(i-3)*.033,(.003,.131,.003),0)
        box('fleet_amber',p-Y*.123,(w*.385,.055,.048),.009)
    box('fleet_frame',(0,h-.243,z+.061),(.126,.081,.014),.005)
    box('fleet_chrome',(0,h-.243,z+.072),(.094,.017,.012),.003)


def body(kind,paint,w,h,r,L,axles):
    group(kind)
    arches(paint,w,h,-L,L,axles,r)
    grille(w,h,L)
    for s in SIDES:
        box(STEEL,(0,r+.041,s*(L+.012)),(w*2,.167,.193),.046)
        box(TRIM,(0,r+.048,s*(L+.102)),(w*1.96,.086,.037),.012)
        box('ivory',(0,r+.026,s*(L+.124)),(.314,.151,.014))
        for j in range(6):
            box('navy',((j-2.5)*.041,r+.026,s*(L+.134)),(.024,.063,.008))
        box('fleet_tail',(s*(w-.24),h-.281,-L-.011),(.22,.244,.051),.019)
        box('fleet_amber',(s*(w-.24),h-.215,-L-.044),(.199,.071,.02))
        beam(TRIM,(s*w,r*1.36,axles[0]+r+.091),(s*w,r*1.36,axles[1]-r-.091),.026,.058,.004)
    if kind.startswith('car_'):
        cab(paint,w,h,1.395,-1.43,1.066,.699,.545,True)
    elif kind=='pickup_truck':
        cab(paint,w,h,1.935,-.559,1.28,.517,.081,False)
        for s in SIDES:
            box(paint,(s*(w-.071),h+.05,-1.649),(.149,.146,2.162),.023)
            box(TRIM,(s*(w-.071),h+.121,-1.649),(.132,.027,2.16),.009)
        box(TRIM,(0,h+.022,-1.676),(2*w-.279,.038,2.158),.014)
        for i in range(-7,8):
            box('fleet_frame',(i*.095,h+.044,-1.668),(.034,.015,2.029))
        box(paint,(0,h+.053,-L+.059),(w*1.89,.146,.122),.021)
        box('fleet_frame',(0,h-.17,-L-.026),(.381,.091,.063),.012)
    elif kind=='delivery_van':
        cab(paint,w,h,2.251,.078,1.991,.619,.042,False)
        box(paint,(0,(2.312+h)/2,-1.24),(w*1.98,2.351-h,2.785),.12)
        for s in SIDES:
            box(paint,(s*w,1.688,-1.24),(.028,.762,2.306),.011)
            for y in (1.236,1.285,2.168):
                box(STEEL,(s*w,y,-1.254),(.038,.022,2.459))
            box('fleet_glass',(s*.427,1.775,-L-.033),(.733,.616,.034),.013)
            box('rubber',(s*.417,1.775,-L-.012),(.783,.661,.036),.015)
            for y in (.792,1.763):
                box(STEEL,(s*.854,y,-L-.029),(.116,.051,.066))
        box(TRIM,(0,1.383,-L-.027),(.018,1.65,.012))
    else:
        cab(paint,w,h,2.478,1.22,3.453,.512,.039,False)
        box('enamel',(0,2.078,-1.344),(2.401,2.628,4.891),.058)
        for s in SIDES:
            for i in range(15):
                z = i*.334-3.692
                box('zinc',(s*1.2,2.08,z),(.033,2.533,.021))
            for y in (.782,3.348):
                box('zinc',(s*1.206,y,-1.345),(.059,.132,4.878))
            box('iron',(s*1.133,2.063,-3.791),(.142,2.592,.121))
            rod('zinc',(s*.366,.816,-3.888),(s*.366,3.292,-3.888),.03)
        for i in range(12):
            box('zinc',(0,.915+i*.207,-3.795),(2.146,.028,.031))
    if kind in ['pickup_truck','delivery_van']:
        for mat,verts,polys,uv in groups[kind]:
            for i,p in enumerate(verts):
                verts[i] = ry(pi/2)@p


def tractor():
    group('tractor')
    for z,r,width in [(-1,.761,.389),(1.22,.439,.237)]:
        rod('iron',(-.917,r,z),(.917,r,z),.092)
        for s in SIDES:
            wheel((s*.898,r,z),s,r,width,True)
    box('iron',(0,.681,.069),(.826,.293,3.528),.057)
    box('olive',(0,1.256,.714),(.94,.878,2.028),.117)
    box('olive',(0,1.651,.76),(1.011,.175,2.046),.067)
    box('iron',(0,1.238,1.739),(.807,.698,.109),.051)
    for i in range(18):
        rod('zinc',((i-8.5)*.04,.944,1.797),((i-8.5)*.04,1.541,1.797),.009,8)
    box('corroded',(0,.623,1.85),(1.653,.145,.17),.016)
    for s in SIDES:
        for i in range(12):
            box('iron',(s*.479,1.277,.655+i*.066),(.021,.359,.029),.004,rx(-.126))
        lathe('iron',(s*.543,1.486,1.511),Z,[(-.126,.046),(-.071,.112),(.048,.114)])
        rod('ivory',(s*.543,1.486,1.561),(s*.543,1.486,1.579),.098)
        bend('iron',[(s*.302,.8,-.414),(s*.68,.715,-.419),(s*.698,.41,-.423)],.029)
        for i in range(2):
            box('zinc',(s*.69,.396+i*.236,-.181),(.339,.048,.523),.009)
        # Rolled fenders follow the rear tyres.
        curves = []
        for x in [.648,1.124]:
            curves.append([V((s*x,.746+.898*sin(a*pi/32),-1+.898*cos(a*pi/32))) for a in range(5,28)])
        for curve in curves:
            sweep('corroded',curve,.022)
        for a,b,c,d in zip(curves[0],curves[0][1:],curves[1],curves[1][1:]):
            part('olive',[a,b,d,c],[(0,1,2,3),(3,2,1,0)])
        beam('iron',(s*.46,.721,-1),(s*.67,1.63,-1),.087,.05)
    lathe('iron',(.294,1.694,.729),Y,[(0,.078),(.161,.069),(.179,.091),(.652,.091),(.673,.046),(.998,.046)])
    ring('iron',(.294,2.691,.729),Y,.046,.008)
    rod('iron',(0,.76,-.391),(0,1.626,-.633),.043)
    ring(TRIM,(0,1.636,-.635),(0,1,-.29),.234,.024)
    for j in range(3):
        rod('iron',(0,1.636,-.635),(.231*cos(j*tau/3),1.636+.065*sin(j*tau/3),-.635+.225*sin(j*tau/3)),.009)
    rod('iron',(0,.694,-1.121),(0,1.19,-1.121),.083)
    box(TRIM,(0,1.247,-1.18),(.564,.163,.556),.063)
    box(TRIM,(0,1.543,-1.41),(.54,.539,.127),.054,rx(-.161))


if __name__=='__main__':
    for kind,paint in [('car_green','fleet_olive'),('car_rust','corroded')]:
        body(kind,paint,.857,.857,.305,2.118,[-1.328,1.362])
    body('pickup_truck','fleet_red',.973,1.139,.389,2.75,[-1.704,1.749])
    body('delivery_van','fleet_white',.992,1.161,.382,2.595,[-1.626,1.741])
    body('truck_box','fleet_white',1.059,1.356,.46,3.762,[-2.458,2.641])
    tractor()
    save('fleet.glb')
