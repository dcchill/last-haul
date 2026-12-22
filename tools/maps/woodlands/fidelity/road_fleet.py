"""Formed steel road vehicles. Metres, +Z radiator, Y up."""
from forms import (X,Y,Z,V,I,pi,cos,sin,tau,rx,ry,group,part,box,beam,bridge,
                   lathe,ring,rod,bend,sweep,SIDES)

TRIM = 'fleet_trim'
TIRE = 'road_tread'
GLASS = 'road_glass'
FRAME = 'fleet_frame'
RIM = 'fleet_chrome'


def label(number,p,w,h,rot=I):
    # Four rows of four decals, reserved sign strip at top. See motor_print.py.
    u,v = (number%4)*.25, .75-(number//4+1)*.1875
    corners = [(0,0),(1,0),(1,1),(0,1)]
    part('road_ink',[V(p)+rot@V(((x-.5)*w,(y-.5)*h,0)) for x,y in corners],
         [(0,1,2,3)], [[(u+.002+x*.246,v+.002+y*.1835) for x,y in corners]])


def casing(p,axis,r,w,steps=40):
    # Sidewall flex, shoulder blocks and four moulded longitudinal channels.
    end = [(.39,.555),(.466,.591),(.502,.712),(.474,.846),(.409,.958),(.374,.987)]
    ribs = [(-.343,1.)]
    for center in (-.236,-.075,.075,.236):
        ribs.extend([(center-.028,1.),(center-.019,.967),(center+.019,.967),(center+.028,1.)])
    profile = [(-x,y) for x,y in end] + ribs + [(.343,1.)]+end[::-1]
    # Travel from the inside bead to the outside bead.
    profile += [(.32,.551),(-.32,.551),(-.39,.555)]
    lathe(TIRE,p,axis,[(x*w,y*r) for x,y in profile],steps,False)
    for rr in (.609,.779):
        ring(TRIM,V(p)+axis*w*.498,axis,r*rr,.0028,steps)
    u = axis.orthogonal().normalized()
    for i in range(steps):
        a = tau*i/steps
        d = u*cos(a)+axis.cross(u)*sin(a)
        for s in SIDES:
            a0 = V(p)+axis*w*s*.28+d*r*.999
            a1 = V(p)+axis*w*s*.427+d*r*.938+axis.cross(d)*.013
            beam(TRIM,a0,a1,.006,.011,0)


def wheel(p,s,r,truck=False):
    axis,p,w = s*X,V(p),r*.616
    casing(p,axis,r,w)
    lathe('fleet_steel',p,axis,[(a*w,b*r) for a,b in [
        (-.405,.554),(.441,.563),(.485,.549),(.486,.515),(.453,.495),(.296,.476),
        (.294,.44),(.386,.395),(.43,.338),(.434,.271),(.33,.216),(.33,.082)]],36)
    ring(RIM,p+axis*w*.484,axis,r*.541,.006,36)
    lathe('zinc',p,axis,[(w*.33,.051),(w*.51,.052),(w*.54,.046)],16)
    for i in range(8 if truck else 5):
        a = tau*i/(8 if truck else 5)
        point = p+(Y*cos(a)+Z*sin(a))*r*.24+axis*w*.37
        rod(RIM,point,point+axis*.027,.013,6)
    for i in range(14):
        a = tau*i/14
        point = p+(Y*cos(a)+Z*sin(a))*r*.389+axis*w*.381
        rod(FRAME,point,point+axis*.01,.016,10)
    q = p+axis*w*.424+Y*r*.457
    rod(TRIM,q,q+axis*.022,.005,8)


def running(w,r,axles,truck):
    # Box section chassis rails, exhaust and differential visible on the hoist.
    for side in SIDES:
        box(FRAME,(side*w*.51,r*.75,sum(axles)/2),(.112,.143,axles[1]-axles[0]+.45),.017)
        for z in axles:
            wheel((side*(w-r*.34),r,z),side,r,truck)
    for z in axles:
        rod(FRAME,(-w*.78,r,z),(w*.78,r,z),.064)
        lathe('iron',(0,r,z),X,[(-.178,.063),(-.09,.117),(.036,.146),(.129,.074)],20)
    box(FRAME,(0,r*.88,0),(w*1.51,r*.462,axles[1]-axles[0]-.21),.043)
    bend('zinc',[(.36,r*.61,axles[1]),(.19,r*.5,.21),(.22,r*.49,axles[0]+.29),
                 (.29,r*.91,axles[0]),(.32,r*.73,axles[0]-.55)],.034,.185)
    box('iron',(.224,r*.63,axles[0]+.652),(.251,.13,.477),.049)


def lower(paint,w,h,r,lo,hi,axles,car):
    # Side panels, rocker roll and fender return are a *single* skin.
    # Each wheel opening and the wheel-arch beading use the same samples.
    l = r*.625
    R = r+.062
    stations = [(lo,l,.165,.066),(lo+.025,l,.094,.027),(lo+.108,l,.023,.008)]
    for z in axles:
        arch = [(z-R-.028,l,0,0)]
        for i in range(25):
            a = pi*i/24
            arch.append((z-R*cos(a),r+R*sin(a),0,0))
        arch.append((z+R+.028,l,0,0))
        stations.extend(arch)
        for s in SIDES:
            path = [V((s*(w+.009),y,t)) for t,y,_,_ in arch]
            sweep(TRIM,path,.014,6)
            sweep(paint,[v+Y*.017+s*X*.003 for v in path],.012,6)
    stations += [(hi-.124,l,.022,.022),(hi-.058,l,.056,.044),(hi-.021,l,.105,.066),(hi,l,.18,.093)]
    if paint=="road_red":
        stations.extend([(-.617,l,0,0),(-.561,l,0,0)])
    loops = []
    for z,y,inset,drop in sorted(stations):
        t = w-inset
        crest = (.91 if paint=="road_red" and z<-.601 else h)-drop
        if car:
            crest -= max(0,z-.91)**1.42*.069
            crest += max(0,-z-1.3)*.025
        k = crest-y
        side = [(t-.081,y+.007),(t-.016,y),(t,y+.018),(t+.009,y+.25*k),
                (t+.012,y+.53*k),(t+.003,y+.78*k),(t-.017,crest-.053),
                (t-.039,crest-.019),(t-.095,crest+.002),(.56*t,crest+.022)]
        loops.append([V((x,y,z)) for x,y in side+[(0,crest+.03)]+[(-x,y) for x,y in side[::-1]]])
    bridge(paint,loops)
    if len(axles)==1:
        return
    for s in SIDES:
        start,end = axles[0]+R+.031,axles[1]-R-.031
        for y,mat,edge in [(l+.061,paint,.067),(.44*h+.56*l,TRIM,.041)]:
            box(mat,(s*(w+.015),y,.5*(start+end)),(.036,edge,end-start),.014)
        rod(RIM,(s*(w+.034),.44*h+.56*l+.016,start),(s*(w+.034),.44*h+.56*l+.016,end),.005,7)


def inside(w,h,front,split):
    # Dash brow, instrument pod, steering boss, front seats and rear squab.
    box('ironwood',(0,h-.004,front-.209),(w*1.65,.187,.43),.072)
    box(TRIM,(.35,h+.081,front-.26),(.404,.11,.215),.046)
    pivot = V((.349,h+.05,front-.535))
    axis = V((0,.43,-.9)).normalized()
    ring(TRIM,pivot,axis,.163,.017)
    rod(TRIM,pivot,pivot-axis*.235,.045)
    for d in (X,-X,V((0,-.9,-.43))):
        beam(TRIM,pivot,pivot+.16*d,.025,.04)
    for i in range(2 if split else 1):
        for s in SIDES:
            z = front-1.09-i*.856
            x = s*w*.427
            box('mosscloth',(x,h-.205,z+.21),(.538,.157,.524),.067)
            box('mosscloth',(x,h-.041,z),(.52,.54,.164),.065,rx(-.144))
            for j in SIDES:
                rod(RIM,(x+j*.079,h+.185,z-.037),(x+j*.079,h+.298,z-.056),.009,9)
            box('mosscloth',(x,h+.287,z-.053),(.262,.143,.116),.046)


def cab(paint,w,h,roof,back,front,tail,slope,split):
    # Arched roof skin. A and C pillars are formed returns bordering curved glass.
    a,b = back+tail, front-slope
    W,T = w-.055,w*.802
    H = roof-.085
    side = [(T-.024,H-.006),(T+.001,H+.013),(T-.009,H+.046),
            (T-.056,H+.065),(.57*T,H+.081)]
    loops=[]
    for z,drop in [(a-.023,.037),(a+.048,.011),(.5*(a+b),-.011),(b-.039,.013),(b+.023,.038)]:
        loops.append([(x,y-drop,z) for x,y in side+[(0,roof)]+[(-x,y) for x,y in side[::-1]]])
    bridge(paint,loops)
    for s,f,g in [(1,front,b),(-1,back,a)]:
        low,high=[],[]
        for i in range(17):
            u = i/8-1
            low.append(V((u*W,h+.007+.017*(1-u*u),f+s*(1-u*u)*.095)))
            high.append(V((u*T,H+.011*(1-u*u),g+s*(1-u*u)*.038)))
        for i in range(16):
            corners = [low[i],low[i+1],high[i+1],high[i]]
            part(GLASS,corners if s>0 else corners[::-1],[(0,1,2,3)])
        sweep(TRIM,low,.019,8)
        sweep(paint,high,.031,8)
        for j in (0,-1):
            beam(paint,low[j]-Y*.019,high[j]+Y*.022,.092 if s>0 else .139,.078,.024)
    for x in (-.32,.31):
        bend(TRIM,[(x+.19,h+.029,front+.096),(x+.079,h+.069,front+.044),
                   (x-.3,h+.096,front-.005)],.009)
    for s in SIDES:
        runs = [(back,a),(front,b)]
        if split:
            runs.insert(1,(-.17,-.26))
        for j,((l,u),(q,t)) in enumerate(zip(runs,runs[1:])):
            points = [V((s*W,h,l)),V((s*W,h,q)),V((s*T,H,t)),V((s*T,H,u))]
            part(GLASS,points[::-1] if s>0 else points,[(0,1,2,3)])
            sweep(TRIM,points,.025,8,True)
            if j:
                beam(TRIM,points[0],points[-1],.071,.098,.012)
            start = l+(.265 if j==0 and split else .021)
            # Door cut line wraps under the window and follows the rocker.
            foot = max(-.941,start) if split else start
            bend(TRIM,[(s*(w-.051),h+.005,start),(s*(w+.012),h-.13,start),
                       (s*(w+.014),h-.24,start),(s*(w+.016),.33,foot),
                       (s*(w+.015),.249,foot+.091)],.006,.034,6)
            x = s*(w+.004)
            box(TRIM,(x,h-.135,start+.161),(.038,.064,.202),.024)
            box(paint,(x+s*.018,h-.119,start+.158),(.033,.034,.174),.013)
        sweep(RIM,[(s*(W+.019),h+.011,back+.017),(s*(W+.019),h+.011,front-.018)],.009)
        if not split:
            # Quarter light and door cut running clear of the front wheel.
            t = front-slope-.166
            beam(TRIM,(s*W,h,t),(s*T,H,t),.035,.026,.006)
            bend(TRIM,[(s*(W+.021),h,t+.028),(s*(w+.011),h-.148,t+.028),
                       (s*(w+.014),.856,t+.028),(s*(w+.014),.597,t-.196),
                       (s*(w+.014),.346,t-.265)],.006,.088,6)
        if roof>2.39:
            continue
        bend(TRIM,[(s*W,h+.021,front-.233),(s*(w+.045),h+.052,front-.281),
                   (s*(w+.061),h+.103,front-.257)],.024)
        box(paint,(s*(w+.064),h+.114,front-.275),(.154,.107,.122),.046)
        box('mirror',(s*(w+.067),h+.116,front-.331),(.131,.088,.017),.007)
    inside(w,h,front,split)


def bumper(paint,w,r,L,side):
    # An extruded wraparound bumper with an inset impact strip.
    for m,y,depth,height in ((paint,r+.033,.079,.094),(TRIM,r+.038,.092,.026)):
        path = []
        for x,z in [(-1,-.355),(-.993,-.186),(-.963,-.086),(-.906,-.025),
                    (-.772,.025),(-.424,.063),(0,.072),(.424,.063),(.772,.025),
                    (.906,-.025),(.963,-.086),(.993,-.186),(1,-.355)]:
            axis = V((x**7,0,side*(1-abs(x)**3))).normalized()
            p = V((x*w,y,side*(L+z)))
            ring0=[p+Y*(a*height)+axis*(b*depth) for a,b in [
                (-.87,-.7),(-1,.51),(-.79,.931),(-.41,1),(.634,1),(.961,.76),(1,-.61)]]
            path.append(ring0[::-1] if side>0 else ring0)
        bridge(m,path)


def sedan(kind,paint,old=False):
    group(kind)
    w,h,r,L = .889,.894,.315,2.114
    axles = (-1.351,1.324)
    running(w,r,axles,False)
    lower(paint,w,h,r,-L,L,axles,True)
    cab(paint,w,h,1.402,-1.387,1.05,.441 if old else .624,.734,True)
    for s in SIDES:
        bumper(paint,w,r,L,s)
        # Curved corner light assemblies with cast lens ridges and chrome bead.
        for nose in SIDES:
            mat = 'ivory' if nose>0 else 'fleet_tail'
            y = .636 if nose>0 else .654
            path = []
            for x,z in [(.29,.001),(.311,.031),(.44,.042),(.68,.039),(.747,.015),
                        (.819,-.042),(.867,-.091),(.882,-.205),(.879,-.254)]:
                p = V((x*s,y,nose*(L+z)))
                axis = V((s*(x/.89)**9,0,nose*min(1.,(.89-x)*11))).normalized()
                path.append((p,axis))
            for face,dH,D,H in [(TRIM,0,.011,.083),(mat,.005,.026,.068),
                                 ('fleet_amber',-.039,.029,.019)]:
                loops = []
                for j,(p,axis) in enumerate(path):
                    k = .58 if j in (0,len(path)-1) else 1
                    row = [p+axis*a+Y*(dH+b*k*H) for a,b in [
                        (-.035,-.77),(D-.008,-1),(D,-.76),(D,.66),(D-.009,1),(-.035,.88)]]
                    loops.append(row[::-1] if nose*s>0 else row)
                bridge(face,loops)
            for dy in (.012,.033,.051):
                sweep(mat,[p+axis*.027+Y*dy for p,axis in path],.003,5)
        sweep(TRIM,[(s*.62,.91,-1.46),(s*.62,.926,-1.91),(s*.62,.902,-2.08),
                    (s*.603,.844,-L-.003),(s*.592,.753,-L-.003)],.005,6)
        sweep(TRIM,[(s*.608,.906,1.16),(s*.573,.85,1.832),(s*.532,.818,2.02)],.005,6)
    box(TRIM,(0,.625,L+.018),(.65,.182,.072),.031)
    for j in range(5):
        box(RIM,(0,.567+j*.027,L+.057),(.589,.009,.012),.003)
    box(TRIM,(0,.615,-L-.021),(.642,.24,.054),.026)
    box(RIM,(0,.745,-L-.023),(.68,.029,.031),.011)
    box('navy',(0,.814,-L-.011),(.132,.049,.024),.009)
    box(RIM,(0,.815,-L-.022),(.099,.009,.01),.004)
    for j in range(5):
        box(RIM,((j-2)*.024+.44,.806,-L-.01),(.013,.023,.007),.002)
    for s in SIDES:
        point = V((0,.357 if s==1 else .621,(L+(.167 if s==1 else .062))*s))
        box('zinc',point,(.335,.173,.021),.006)
        label(1 if old else 0,point+s*Z*.011,.315,.151,ry(pi if s<0 else 0))
    lathe('zinc',(.335,.199,-2.25),Z,[(0,.038),(.343,.038)],18)
    rod(TRIM,(.335,.199,-2.251),(.335,.199,-2.249),.031)
