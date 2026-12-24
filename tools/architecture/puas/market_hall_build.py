"""Riveted fruit exchange, daylight monitor, arcade and attached weighing house.

See Richmond photo studies 30, 55 and 02. Model the inside and outer faces of
the eaves, termination at the piers and maintenance path under the raised roof.
"""
from math import atan2, ceil, cos, hypot, pi, sin
from city_build import (V, X, Y, Z, ANGLES, SIDES, beam, bend, box, doorway, group, lathe,
                        lettering, local, part, ring, rod, rx, ry, rz, section, solid, stock, apron)


def lattice(x,y,w,h,spacing=.68,rows=3):
    """Wood lower lights in a steel perimeter channel."""
    group("Glazing")
    part("glass",[(x+u*w,y+v*h,-.151) for u,v in ((-.5,0),(.5,0),(.5,1),(-.5,1))],[(0,1,2,3)])
    solid("glass",(x,y+.5*h,-.15),(w,h,.031))
    group("Window")
    segments=max(2,round(w/spacing))
    for s in SIDES:
        box("cast",(x+s*(w/2-.041),y+h/2,-.15),(.082,h,.208),.004)
        box("cast",(x,y+h*(1+s)/2-.04*s,-.15),(w-.116,.08,.17),.004)
    for j in range(1,segments):
        box("pine",(x+w*(j/segments-.5),y+h/2,-.132),(.054 if j%2==0 else .033,h-.142,.096),.002)
    for k in range(1,rows):
        box("pine",(x,y+h*k/rows,-.104),(w-.145,.042,.091),.002)
    box("pine",(x,y+.117,-.074),(w-.134,.056,.087),.003)


def sash(o):
    x,y,w,h=o["u"],o["at"][1],o["width"],o["height"]
    lattice(x,y,w,h)
    stock("granite",(x,y-.068,-.061),(w+.236,.135,.456),.006,rx(.065))
    box("terra",(x,y+h+.124,.028),(w+.36,.236,.091),.004)
    box("cast",(x,y+h+.024,.079),(w+.312,.051,.081),.004)
    if o["floor"]!="street":
        drop=h*(.431+.248*sin(7*x+11*y))
        box("linen" if o["floor"]=="loft" else "mat",(x,y+h-drop/2,-.323),(w+.003,drop,.016),.002)
        rod("walnut",(x-w/2,y+h-drop,-.329),(x+w/2,y+h-drop,-.329),.021,8)
    elif o["b"]=="market":
        # Sliding bolts and mounting pads visible through the street and from the aisle.
        for s in SIDES:
            u=x+s*(w/2-.12)
            box("steel",(u,y+.21,-.23),(.074,.185,.037),.003)
            rod("gilt",(u,y+.123,-.261),(u,y+.269,-.261),.018,10)
            rod("gilt",(u,y+.258,-.261),(u-s*.086,y+.258,-.261),.014,10)


def cart_gate(o):
    x,w,h=o["u"],o["width"],o["height"]
    group("Freight")
    # A continuous overlapping astragal closes the seam between the sliding leaves.
    solid("metal",(x,h/2,-.131),(w,h,.099))
    box("soot",(x,h/2,-.134),(.071,h,.156),.006)
    box("steel",(x,h/2,-.047),(.047,h,.023),.003)
    for s in SIDES:
        u=x+s*w/4
        stock("pine",(u,h/2,-.131),(w/2-.008,h,.099),.005)
        for i in range(6):
            box("cast",(u+s*(i-2.5)*w/12,h/2,-.066),(.047,h-.085,.055),.007)
        for z in (-.231,-.018):
            for dz in (.13,h*.44,h-.13):
                box("pine",(u,dz,z),(w/2-.037,.19,.084),.006)
            beam("cast",(u+s*(w/4-.125),.183,z),(u-s*(w/4-.125),h-.144,z),.118,.085)
            box("cast",(u-s*(w/4-.042),h/2,z),(.082,h,.095),.004)
        u=x+s*.21
        bend("steel",[(u,.969,-.065),(u,.969,.137),(u,1.51,.137),(u,1.51,-.065)],.024,.061)
        rod("cast",(x+s*(w/2-.06),h+.11,-.30),(x+s*(w/2-.06),h+.11,.12),.031,10)
        for j in (1,2):
            u=x+s*w*j/6
            box("cast",(u,h+.054,.082),(.113,.257,.047),.004)
            rod("steel",(u,h+.17,.054),(u,h+.17,.121),.095,16)
    box("steel",(x,h+.186,.129),(w*1.89,.092,.063),.006)
    box("cast",(x,h+.247,.028),(w*1.89,.057,.288),.004)
    box("steel",(x,1.177,.087),(.369,.116,.032),.007)
    box("ochre",(x,1.127,.122),(.082,.096,.061),.012)
    for s in SIDES:
        for z in (-.312,.051):
            u=x+s*w*.265
            box("umber",(u,2.115,z),(1.22,.347,.045),.006)
            with local((u,2.115,z),ry(pi if z<0 else 0)):
                lettering("cream","CLEAR" if s*z>0 else "KEEP",(0,0,.029),.878,.147,"Sans",.006)
                for v in SIDES:
                    rod("cast",(v*.557,0,.021),(v*.557,0,.033),.014,6)


def wall(p,r):
    f=next(q for q in p["floors"] if q["id"]==r["floor"])
    y,t=f["y"],r["thickness"]
    outer=t>=.25
    h=f["height"]-(.296 if not outer and y else 0.)
    cuts=sorted((q for q in p["openings"] if q["run"]==r["id"]),key=lambda q:q["u"])
    def near_entry(v):
        return any(q["id"]=="entry" and abs(abs(q["u"]-v)-q["width"]/2-.052)<.001 for q in cuts)
    def panel(a,b,low,high):
        if b-a<.001 or high-low<.001:
            return
        x,v,w=(a+b)/2,(low+high)/2,b-a
        group("Shell")
        stock("brick" if outer else "wash",(x,v,-t/2),(w,high-low,t),collision="concrete")
        group("Interiors")
        if outer:
            stock("wash" if not y else "plaster",(x,v,-t-.004),(w,high-low,.008))
        if low==y:
            for side in ([-t] if outer else [0,-t]):
                sign=-1 if side else 1
                box("cast",(x,y+.09,side+sign*.016),(w,.18,.032),.002)
                if not y and not outer:
                    box("walnut",(x,.892,side+sign*.021),(w,.124,.041),.004)
                    box("steel",(x,.958,side+sign*.023),(w,.019,.046),.003)
            if not y and outer:
                # Stop the plinth against the metal jamb shoes. Do not run the
                # sill through either post at player eye level.
                l=a+(.157 if near_entry(a) else 0)
                r=b-(.157 if near_entry(b) else 0)
                if r>l+.008:
                    stock("umber_stone",((l+r)/2,.306,.037),(r-l,.612,.074),.002)
                    stock("granite",((l+r)/2,.687,.057),(r-l,.151,.126),.005,rx(.032))
    with local((r["x"],0,r["z"]),ry(ANGLES[r["face"]])):
        start=-r["span"]/2
        for o in cuts:
            u,b,w=o["u"],o["at"][1],o["width"]
            extra=0 if o["kind"]=="window" or o["id"]=="cart_gate" else .052
            begin,end=u-w/2-extra,u+w/2+extra
            panel(start,begin,y,y+h)
            panel(begin,end,y,b)
            panel(begin,end,b+o["height"]+extra,y+h)
            if o["kind"]=="window":
                sash(o)
            elif o["id"]=="cart_gate":
                cart_gate(o)
            else:
                doorway(o,t)
                if o["id"]=="entry":
                    for s in SIDES:
                        shoe=u+s*(w/2+.127)
                        box("cast",(shoe,.396,.067),(.191,.792,.151),.007)
                        for k in (.046,.681,.781):
                            box("pine",(shoe,k,.073),(.197,.044,.159),.004)
                        for k in (.131,.598):
                            rod("steel",(shoe,k,.139),(shoe,k,.157),.013,8)
            start=end
        panel(start,r["span"]/2,y,y+h)


def floors(p):
    m=p["market"]
    a,w,d,z=m["side"],p["width"]/2,p["depth"],m["service"]
    group("Deck")
    # The almost three metres of terrain fall at the service corner is retained.
    depth=m["fills"][1]+.29
    stock("umber_stone",(0,-.004-depth/2,-d/2),(2*w,depth,d),.004)
    solid("concrete",(0,-depth/2,-d/2),(2*w,depth,d))
    stock("tile",((a-w+.08)/2,-.025,(z-.08)/2),(w+a-.08,.05,-z-.08))
    stock("paving",((a-w+.08)/2,-.025,(z-d+.08)/2),(w+a-.08,.05,d+z-.08))
    stock("wood",((a+w-.08)/2,-.025,-7.8),(w-a-.08,.05,15.44))
    stock("paving",((a+w-.08)/2,-.025,-(d+15.44)/2),(w-a-.08,.05,d-15.60))
    box("steel",(a+1.141,.002,-18.75),(.19,.004,2.226),.001)
    for i in range(32):
        box("cast",(a+1.141,.004,-18.75+(i-15.5)*.068),(.127,.003,.033),.001)
    # Inlaid borders stop short of the cart throat and the vestibule.
    for x in (-w+1.48,m["aisle"]-1.82,m["aisle"]+1.82,a-1.48):
        box("terra",(x,.001,z/2),(.136,.004,-z-.62),0)
        box("umber_stone",(x+.093,.001,z/2),(.021,.004,-z-.62),0)
    for x in (m["aisle"]-10.21,m["aisle"]+10.59):
        box("steel",(x,.002,z-1.036),(2.29,.004,.177),0)
        for i in range(33):
            box("cast",(x+(i-16)*.067,.0047,z-1.036),(.031,.002,.128),0)
    # Rear pan and parapet against the taller market and weighing house.
    stock("roof",((a-w+.08)/2,4.194,(z-d)/2),(w+a-.08,.308,d+z-.16),.005,collision="concrete")
    box("plaster",((a-w+.08)/2,4.045,(z-d)/2),(w+a-.08,.02,d+z-.16),0)
    box("brick",((a-w)/2,4.361,-d+.128),(w+a,.432,.257))
    box("granite",((a-w)/2,4.627,-d+.128),(w+a+.22,.102,.421),.004)
    box("brick",(-w+.108,4.361,(z-d)/2),(.216,.432,d+z),.004)
    box("granite",(-w+.112,4.627,(z-d)/2),(.364,.114,d+z+.157),.004)
    # Keep an actual flight opening at each landing, even with the office leases sealed.
    l,b,r,t=p["stairs"][0]["rect"]
    for f in p["floors"][1:]:
        y=f["y"]
        for x0,z0,x1,z1 in ((a+.08,.08-d,w-.08,b),(a+.08,t,w-.08,-.08),
                            (a+.08,b,l,t),(r,b,w-.08,t)):
            stock("wood",((x0+x1)/2,y-.146,(z0+z1)/2),(x1-x0,.292,z1-z0),.003,collision="wood")
            stock("plaster",((x0+x1)/2,y-.295,(z0+z1)/2),(x1-x0,.018,z1-z0))
    for f in p["floors"][:2]:
        rise=f["height"]/2
        for i in range(2):
            x=l+.82+i*1.732
            start=t if not i else b+1.34
            run=(t-b-1.34)*(-1 if not i else 1)
            y=f["y"]+rise*i
            for j in range(12):
                stock("walnut",(x,y+rise*(j+1)/12-.081,start+run*(j+.5)/12),
                      (1.566,.162,abs(run)/12+.012),.004)
            for s in SIDES:
                u=x+s*.747
                beam("cast",(u,y-.201,start),(u,y+rise-.201,start+run),.101,.222)
                rod("steel",(u,y+.93,start),(u,y+rise+.93,start+run),.035)
                for j in range(5):
                    rod("cast",(u,y+rise*j/4-.225,start+run*j/4),
                        (u,y+rise*j/4+.94,start+run*j/4),.027,8)
        stock("wood",((l+r)/2,f["y"]+rise-.11,b+.671),(r-l,.22,1.345),.003)
    top=sum(f["height"] for f in p["floors"])
    for f in p["floors"][1:]:
        y=f["y"]
        for x,sign in ((w,1),(a,-1)):
            box("terra",(x+.033*sign,y-.124,-d/2),(.102,.204,d),.003)
            box("granite",(x+.052*sign,y-.013,-d/2),(.132,.049,d+.08),.004)
        for end,sign in ((0,1),(-d,-1)):
            box("terra",((a+w)/2,y-.124,end+.034*sign),(w-a+.174,.204,.111),.003)
            box("granite",((a+w)/2,y-.013,end+.059*sign),(w-a+.249,.049,.129),.004)
    stock("roof",((a+w)/2,top-.15,-d/2),(w-a-.16,.3,d-.16),.005,collision="concrete")
    for sign,x in ((1,w),(-1,a)):
        stock("brick",(x-.112*sign,top+.224,-d/2),(.224,.448,d))
        box("granite",(x-.117*sign,top+.491,-d/2),(.392,.104,d+.089),.006)
    for end in (0,-d):
        with local(((a+w)/2,top,end),ry(pi if end else 0)):
            stock("brick",(0,.27,-.116),(w-a,.54,.236))
            for off,h,dep,key in ((-.61,.113,.061,"terra"),(-.17,.21,.118,"brick"),
                                   (.003,.099,.164,"granite"),(.542,.142,.19,"granite")):
                stock(key,(0,off,.019),(w-a+.155,h,dep),.004)
            for i in range(13):
                box("terra",((i-6)*.567,-.339,.047),(.281,.21,.107),.005)
            box("pine",(0,.264,.062),(4.624,.388,.114),.005)
            lettering("cream","SCALE  HOUSE",(0,.264,.127),3.811,.211,"Serif",.009)


def lights_wall(span,count):
    """Arcade clerestory below the truss bearing line."""
    group("Arcade")
    w=span/count-.766
    for y,h in ((4.89,1.46),(7.877,1.406)):
        stock("brick",(0,y,-.15),(span,h,.30),collision="concrete")
        stock("wash",(0,y,-.304),(span,h,.008))
    for i in range(count+1):
        x=span*(i/count-.5)
        size=.766 if 0<i<count else .383
        center=x if 0<i<count else x+(size/2 if not i else -size/2)
        group("Arcade")
        stock("brick",(center,6.397,-.15),(size,1.554,.30),collision="concrete")
        stock("wash",(center,6.397,-.304),(size,1.554,.008))
        if i<count:
            lattice(x+span/count/2,5.62,w,1.554,.812,2)
    group("Arcade")
    for y,h,d,mat in ((4.325,.132,.179,"granite"),(5.522,.097,.14,"terra"),
                      (7.277,.139,.143,"granite"),(8.226,.119,.222,"terra")):
        stock(mat,(0,y,.037),(span+.024,h,d),.004)
    box("cast",(0,8.49,-.18),(span,.18,.618),.003)


def truss(c,w,z):
    """Paired angles around gusset plates, tension ties and a riveted bottom flange."""
    group("Truss")
    span=w/2-.164
    pitch=span/6
    seat=8.478
    for s in SIDES:
        x=c+s*span
        box("pine",(x,8.56,z),(.337,.277,.434),.006)
        beam("cast",(x,8.931,z),(c,11.921,z),.122,.189,.002)
        for off in (-.116,.116):
            beam("pine",(x,8.935,z+off),(c,11.925,z+off),.093,.056,.002)
        # Tapered knee braces over the pier caps.
        for t in SIDES:
            beam("pine",(x-s*.048,7.531,z+t*.091),(x-s*1.442,seat,z+t*.091),.109,.113,.002)
        box("cast",(x-s*.082,7.928,z),(.194,1.141,.341),.004)
        box("steel",(x-s*.091,7.437,z),(.26,.088,.42),.003)
    box("cast",(c,seat,z),(span*2,.204,.081),.002)
    for s in SIDES:
        box("pine",(c,seat+s*.105,z),(span*2,.041,.339),.003)
    for j in range(-6,7):
        x=c+pitch*j
        high=11.921-abs(j)*2.99/6
        box("pine",(x,(high+seat)/2,z),(.071,high-seat,.138),.002)
        if j:
            # Inclined tie from the upper joint toward the centre of the lower chord.
            dx=pitch*(1 if j<0 else -1)
            rod("cast",(x,high,z),(x+dx,seat,z),.039,8)
        for side in SIDES:
            box("cast",(x,seat+.141,z+.104*side),(.371,.37,.038),.003)
            box("cast",(x,high-.095,z+.116*side),(.291,.306,.044),.003)
            for off in (-.133,.133):
                rod("steel",(x+off,seat+.175,z+.119*side),
                    (x+off,seat+.153,z+.164*side),.022,6)
    for x in (c-.83*span,c-.58*span,c-.29*span,c,c+.29*span,c+.58*span,c+.83*span):
        box("gilt",(x,seat-.124,z),(.136,.071,.377),.003)


def light(x,z):
    """Spun enamel reflector and a porcelain socket on conduit and anti-sway lines."""
    group("Lamps")
    for s in SIDES:
        rod("steel",(x+s*.77,8.415,z),(x,5.18,z),.009,6)
    rod("cast",(x,8.39,z),(x,4.918,z),.022,8)
    box("pine",(x,8.348,z),(.212,.119,.264),.004)
    lathe("cast",(x,4.678,z),Y,[(0,.381),(.023,.409),(.051,.398),
          (.141,.212),(.196,.123),(.315,.112),(.324,.071),(.371,.063)],24)
    lathe("cream",(x,4.654,z),Y,[(0,.312),(.014,.392),(.039,.375)],24)
    lathe("opal",(x,4.601,z),Y,[(0,.082),(.021,.211),(.066,.334)],24)


def ridge(p):
    """The two eaves drain away from a raised, ventilated run of roof lights."""
    m=p["market"]
    a,w,z=m["side"],p["width"]/2,m["service"]
    c,span=(a-w)/2,a+w
    center=z/2-.11
    depth=-z+.22
    with local((c,0,0)):
        lights_wall(span,m["front_bays"]+1)
    with local((-w,0,z/2-.15),ry(-pi/2)):
        lights_wall(-z-.30,m["bays"])
        stock("wash",(0,8.921,-.15),(-z-.30,.691,.30),collision="concrete")
        box("pine",(0,8.902,.021),(-z-.30,.131,.069),.004)
    with local((c,0,z-.22),ry(pi)):
        lights_wall(span,m["front_bays"])
    # Fascia on the inside of the lowered packing-room roof. Its rolled pipe
    # sits below the raised sill and turns through the service wall at both ends.
    box("pine",(c,4.163,z+.091),(span-.6,.267,.091),.003)
    bend("steel",[(.68-w,4.151,z-.04),(.68-w,4.151,z+.197),
                  (a-.67,4.151,z+.197),(a-.67,4.151,z-.04)],.041,.101)
    for j in range(10):
        x=c+(j-4.5)*(span-2.931)/9
        box("cast",(x,4.151,z+.133),(.046,.145,.102),.002)
        ring("cast",(x,4.151,z+.197),X,.045,.008,10)
    for k in m["trusses"]:
        truss(c,span,k)
    for x,_,t in p["lamps"][:-2]:
        light(x,t)
    group("Truss")
    # Longitudinal ties restrain the first and last bays.
    for j,k in ((0,1),(-2,-1)):
        for s in SIDES:
            rod("cast",(c+s*span*.326,8.584,m["trusses"][j]),
                (c-s*span*.326,8.584,m["trusses"][k]),.026,8)
    eave,delta,monitor=9.24,2.99,3.072
    slope=delta/(span*.5)
    curb=eave+delta-slope*monitor
    head=curb+1.347
    top=head+.593
    for end in (0,z-.22):
        with local((c,0,end),ry(pi if end else 0)):
            group("Gable")
            section("wash",[(-span/2,8.58),(span/2,8.58),(span/2,eave),(0,eave+delta),
                            (-span/2,eave)],(0,0,-.17),.30)
            section("pine",[(-monitor,curb),(monitor,curb),(monitor,head),(0,top),
                           (-monitor,head)],(0,0,-.167),.318)
            for s in SIDES:
                beam("cast",(s*span/2,eave-.141,.037),(0,eave+delta-.141,.037),.179,.111)
                beam("cast",(s*monitor,head-.142,.037),(0,top-.142,.037),.149,.103)
            for j in range(-6,7):
                x=j*span/14
                h=eave+delta-abs(x)*slope-8.672
                box("pine",(x,8.58+h/2,.014),(.107,h,.061),.002)
            box("cast",(0,head-.55,.029),(5.411,.884,.126),.005)
            for k in range(6):
                box("steel",(0,head-.891+k*.131,.125),(5.26,.134,.107),.002,rx(.441))
    for s in SIDES:
        edge=c+s*span/2
        group("Roof")
        # Purlins seat beneath the sheet above the paired angles.
        for i in range(9):
            x=span*i/16
            box("cast",(c+s*x,eave+delta-slope*x-.146,center),(.127,.145,depth),.002,rz(-s*atan2(delta,span*.5)))
        for x0,x1,y0,y1,over in ((monitor,span/2,curb,eave,.143),(0,monitor,top,head,.382)):
            angle=rz(-s*atan2(y0-y1,x1-x0))
            length=hypot(x1-x0,y0-y1)+over
            middle=V((c+s*(x0+x1)*.5,(y0+y1)*.5,center))+angle@X*s*over*.442
            stock("steel",middle,(length,.147,depth+.559),.003,angle,"metal")
            for j in range(ceil(depth/.61)+1):
                off=depth*(j/ceil(depth/.61)-.5)
                box("pine",middle+angle@Y*.095+Z*off,(length,.059,.039),.003,angle)
        with local((c+s*monitor,0,center),ry(pi/2*s)):
            lattice(0,curb,depth-.298,head-curb,.77,2)
            group("Roof")
            box("pine",(0,curb,-.121),(depth,.141,.489),.004)
            box("cast",(0,head,-.085),(depth,.135,.667),.003)
            for j in range(6):
                u=(depth-.37)*(j/5-.5)
                box("pine",(u,(head+curb)/2,-.148),(.161,head-curb,.337),.003)
        for i in range(2):
            box("cast",(edge+s*(.047+i*.225),9.123,center),(.033,.217,depth+.294),.003)
        box("pine",(edge+s*.159,9.014,center),(.263,.031,depth+.294),.003)
    group("Roof")
    box("cast",(c,top+.076,center),(.235,.127,depth+.584),.009)
    for t in (-.54,z+.69):
        x=-w-.162
        bend("pine",[(x,9.095,t),(x,.257,t),(x-.149,.115,t)],.071,.077)
        for h in (.454,2.214,4.17,6.237,8.607):
            box("cast",(x+.09,h,t),(.173,.061,.099),.003)
            ring("steel",(x,h,t),Y,.074,.011,16)
    # Fire main follows a wall, with paired branches under the diaphragm.
    group("Service")
    for t in m["trusses"][1:-1]:
        rod("wine",(-w+.154,7.047,t),(a+.02,7.047,t),.043,10)
        for i in range(-3,4):
            x=c+i*3.713
            rod("cast",(x,8.455,t),(x,7.033,t),.013,6)
            ring("steel",(x,7.047,t),X,.052,.012,12)
            rod("gilt",(x,7.042,t),(x,6.934,t),.023,8)
            rod("gilt",(x,6.934,t),(x,6.921,t),.065,10)


def plaque(text,x,y,z,width,height,face="Sans"):
    group("Signs")
    box("pine",(x,y,z),(width,height,.061),.007)
    for side in SIDES:
        box("ochre",(x,y+side*(height/2-.021),z+.031),(width-.021,.021,.013),.002)
        for v in (-1,1):
            rod("steel",(x+side*(width/2-.053),y+v*height*.31,z+.028),
                (x+side*(width/2-.053),y+v*height*.31,z+.052),.012,6)
    lettering("cream",text,(x,y,z+.044),width*.817,height*.493,face,.009)


def elevation(p):
    m=p["market"]
    w,a,t=p["width"]/2,m["side"],p["spawn"][0]
    start=t+1.44
    group("Arcade")
    for z in m["trusses"][1:-1]:
        for x in (-w+.378,a-.081):
            stock("pine",(x,4.33,z),(.168,8.44,.168),.004,collision="metal")
            for h,dim in ((.216,.418),(.537,.155),(7.383,.062),(8.33,.21)):
                box("cast",(x,h,z),(.251,dim,.321),.005)
            for s in SIDES:
                box("pine",(x,3.956,z+s*.093),(.224,6.717,.032),.003)
            for y in (.27,.485,2.171,4.217,6.24):
                rod("steel",(x-.155,y,z),(x+.155,y,z),.019,8)
        stock("brick",(-w-.036,3.99,z),(.177,7.98,.48),.004)
        stock("granite",(-w-.052,.294,z),(.221,.697,.563),.005)
    for i in range(m["front_bays"]+1):
        x=start+(a-start)*i/m["front_bays"]
        stock("brick",(x,2.027,.051),(.456,4.054,.151),.004)
        for y,h,key in ((.286,.671,"umber_stone"),(.652,.082,"granite"),
                         (3.389,.177,"terra"),(3.509,.064,"granite")):
            box(key,(x,y,.091),(.553,h,.199),.005)
        beam("pine",(x,2.865,.116),(x,3.457,1.091),.084,.104)
        box("cast",(x,3.213,.141),(.146,1.042,.063),.003)
        box("pine",(x,3.52,.672),(.089,.114,1.236),.004,rx(.087))
        for y in (2.822,3.558):
            rod("steel",(x,y,.087),(x,y,.194),.028,6)
        if not i:
            continue
        width=(a-start)/m["front_bays"]
        center=x-width*.5
        # Worn canvas on hinged stretchers. Narrow strips trace a sagging valance.
        for j in range(13):
            u=center+(j-6)*width/13
            mat="awning" if j%2==0 else "linen"
            box(mat,(u,3.59,.676),(width/13+.001,.034,1.316),.004,rx(.086))
            box(mat,(u,3.42,1.322),(width/13+.001,.239,.027),.004)
            box("mat",(u,3.312,1.339),(width/13,.017,.013),.002)
        rod("steel",(x-width,3.54,1.272),(x,3.54,1.272),.034,8)
    c=(a-w)/2
    plaque("MILLRACE   MARKET",c,4.923,.087,13.419,1.02,"Serif")
    for s in SIDES:
        plaque("GROWERS" if s<0 else "FISH  &  GAME",c+s*10.323,4.926,.052,4.193,.674)
    group("Entrance")
    entry=next(o for o in p["openings"] if o["id"]=="entry")
    post=entry["width"]/2+.184
    for s in SIDES:
        u=t+s*post
        stock("cast",(u,1.647,.076),(.154,3.296,.213),.005)
        for y,h in ((.166,.33),(.365,.054),(2.634,.067),(3.134,.153)):
            box("pine",(u,y,.081),(.211,h,.246),.006)
        beam("steel",(u,2.677,.122),(u,3.188,.949),.065,.079)
        box("cast",(u,3.186,.952),(.158,.065,.231),.004,rx(.087))
        for y in (.087,.287,2.718):
            rod("steel",(u,y,.144),(u,y,.226),.018,8)
    box("steel",(t,3.289,.607),(2.453,.119,1.24),.007,rx(.087))
    box("cast",(t,3.154,1.238),(2.508,.239,.078),.007)
    box("pine",(t,3.124,.591),(.738,.128,.353),.005)
    box("opal",(t,3.046,.591),(.63,.043,.273),.004)
    plaque("MAIN  HALL",t,3.762,.067,2.37,.694)
    if t+w>1.9:
        plaque("TUE  /  SAT",t-1.499,1.521,.037,.714,.284)
    box("mat",(t,.009,-.93),(1.674,.018,.994),.005)
    for j in range(13):
        box("soot",(t,.018,-1.34+j*.068),(1.55,.005,.019),.001)
    for s in SIDES:
        box("ochre",(t+s*.816,.019,-.929),(.033,.003,.916),.001)
    for o in p["openings"]:
        names=dict(stock_in="DRY  STORES",wash_in="WASH",cart_in="CART  RETURN",
                   weigh="OFFICE",chill="COLD  STORE")
        if o["id"] not in names:
            continue
        x,_,z=o["at"]
        rear=o["wall"]=="front"
        with local((x,0,z),ry(0 if rear else -pi/2)):
            plaque(names[o["id"]],0,o["height"]+.351,.153,o["width"]+.43,.41)
    apron(entry,p["aprons"][0])


def roof_equipment(x,y,z):
    """A paired fan condenser with bolted shoes, pipe elbows and guards."""
    group("Service")
    with local((x,y,z)):
        for s in SIDES:
            box("cast",(0,.077,.497*s),(2.569,.169,.173),.007)
            for u in (-1.153,1.153):
                box("steel",(u,.164,.497*s),(.192,.016,.212),.003)
                rod("cast",(u,.158,.497*s),(u,.194,.497*s),.032,6)
        box("steel",(0,.631,0),(2.221,.942,1.287),.013)
        box("cast",(0,1.119,0),(2.281,.062,1.356),.006)
        for s in SIDES:
            u=.554*s
            rod("soot",(u,1.129,0),(u,1.168,0),.455,24)
            rod("steel",(u,1.135,0),(u,1.209,0),.096,16)
            for j in range(4):
                ring("cast",(u,1.218,0),Y,.137+.099*j,.011,20)
            for j in range(6):
                vec=ry(pi*j/3)@X
                rod("steel",V((u,1.209,0)),V((u,1.209,0))+vec*.466,.015,6)
            box("soot",(0,.632,s*.647),(2.067,.735,.039),.003)
            for j in range(10):
                box("cast",(0,.309+j*.072,s*.673),(2.054,.045,.081),.002,rx(.271*s))
            for v in (-.97,0,.97):
                box("steel",(v,.631,s*.694),(.063,.821,.055),.003)
            bend("cast",[(1.075,.487,s*.194),(1.614,.487,s*.194),(1.614,-.041,s*.194)],.063,.118)
            ring("steel",(1.614,.149,s*.194),Y,.069,.014,14)
        box("cast",(1.614,.071,0),(.426,.139,.816),.003)


def yard(p):
    w,d=p["width"]/2,p["depth"]
    a=p["market"]["side"]
    top=sum(f["height"] for f in p["floors"])
    roof_equipment(a-3.03,4.348,2.52-d)
    # Separate exhausts on the upper tenancies and the wash house.
    for x,y,z in ((w-2.46,top,2.94-d),(w-5.69,top,-4.63),(a-5.87,4.348,2.599-d)):
        box("cast",(x,y+.053,z),(.962,.118,.962),.006)
        lathe("steel",(x,y+.087,z),Y,[(0,.41),(.087,.401),(.167,.249),
              (.663,.249),(.672,.323),(.736,.354),(.837,.177)],18)
        rod("cast",(x,y+.446,z),(x,y+.741,z),.294,20)
        for i in range(5):
            ring("steel",(x,y+.454+i*.061,z),Y,.302,.017,16)
    # Surface channel and conduits stay beside the brick piers on the exposed plinth.
    with local((w,0,-d+.564),ry(pi/2)):
        for u in (-.172,.14):
            bend("cast",[(u,3.359,-.031),(u,3.359,.167),(u,-1.131,.167),(u,-1.131,-.072)],.061,.109)
            for h in (-.906,.246,1.886,3.048):
                box("cast",(u,h,.079),(.063,.083,.181),.003)
                ring("steel",(u,h,.167),Y,.069,.011,12)
        for k in range(2):
            # East facade tangent points toward the rear. Keep both grilles
            # within the run of wall between the rear return and the side stair.
            x=-1.432-2.544*k
            box("cast",(x,-.651,.027),(1.099,.603,.086),.006)
            box("soot",(x,-.651,.074),(.992,.494,.021),.004)
            for j in range(6):
                box("steel",(x,-.856+.081*j,.083),(.961,.057,.103),.003,rx(.369))
    group("Stair")
    with local((w,0,-12.51),ry(pi/2)):
        plaque("OFFICES   CLOSED",0,3.096,.053,1.531,.308)
        box("pine",(0,3.761,.553),(2.408,.111,1.153),.005,rx(.103))
        box("cast",(0,3.679,1.095),(2.45,.179,.077),.006)
        for s in SIDES:
            x=.924*s
            beam("cast",(x,2.941,.041),(x,3.681,.986),.081,.086)
            box("steel",(x,3.037,.026),(.121,.369,.093),.006)
        box("cast",(.818,1.398,.032),(.136,.296,.068),.007)
        for k in range(4):
            box("steel",(.818,1.461+.014*k,.067),(.104,.007,.008),.001)
        rod("gilt",(.818,1.342,.055),(.818,1.342,.092),.031)
        down=.984+.047*(w-17)*2
        n=ceil(down/.18)
        length=n*.278
        stock("granite",(0,-1.14,.542),(2.021,2.28,1.084),.005,collision="concrete")
        angle=rx(atan2(down,length))
        hyp=hypot(down,length)
        solid("concrete",V((0,0,1.084))+angle@V((0,-.084,hyp/2)),(2.021,.168,hyp),angle)
        for j in range(n):
            y=-down*(j+.54)/n
            box("granite",(0,y-.113,1.084+length*(j+.5)/n),(2.017,.226,.291),.004)
        for s in SIDES:
            x=s*.922
            section("umber_stone",[(1.074,-2.28),(1.084+length,-2.28),
                    (1.084+length,-down-.081),(1.074,-.081)],(x,0,0),.162,ry(-pi/2))
            solid("concrete",(x,-(2.28+down)/2,1.084+length*.5),(.162,2.28-down,length))
            for offset in (.068,1.084,1.084+length/2,1.084+length):
                h=-down*max(0,(offset-1.084)/length)
                rod("cast",(x,h-.159,offset),(x,h+1.014,offset),.033,10)
                box("cast",(x,h-.048,offset),(.151,.081,.124),.005)
                ring("steel",(x,h+.963,offset),Y,.038,.008,12)
            for y in (.546,1.014):
                bend("pine",[(x,y,0),(x,y,1.084),(x,y-down,1.084+length),
                             (x,y-down,1.173+length),(x,y-down-.114,1.173+length),
                             (x,y-down-.114,1.084+length)],.032,.085)
            solid("metal",(x,.515,.589),(.071,1.038,1.032))
            solid("metal",(x,.51-down/2,1.084+length/2),(.071,1.091,hyp),angle)
    with local((p["market"]["aisle"],0,-d),ry(pi)):
        group("Dock")
        # The paving crosses this locked loading apron on a crown. Finish the
        # slope just above its high side and carry a metal lip down to grade.
        drop=.102+.022*(d-26)
        angle=rx(atan2(drop,1.624))
        stock("paving",angle@V((0,-.104,hypot(drop,1.624)/2)),(4.844,.208,hypot(drop,1.624)),
              .005,angle,"concrete")
        lip=rx(.38)
        edge=V((0,-drop,1.624))
        stock("cast",edge+lip@V((0,-.035,.133)),(4.617,.083,.291),.004,lip,"metal")
        for i in range(3):
            box("steel",edge+lip@V((0,.007,.029+.034*i)),(4.456,.006,.013),.002,lip)
        for s in SIDES:
            x=2.355*s
            box("steel",(x,-.048,.823),(.088,.154,1.677),.005,angle)
            rod("cast",(x,.213,0),(x,-drop+.213,1.618),.057,12)
            for z in (.203,1.481):
                rod("cast",(x,-.085-drop*z/1.624,z),(x,.222-drop*z/1.624,z),.041,12)
            solid("metal",(x,.097-drop/2,.816),(.11,.286,1.63),angle)
        for x in (-4.074,-2.494,2.494,4.074):
            beam("pine",(x,3.12,.03),(x,3.904,1.897),.113,.103)
            box("cast",(x,3.626,.045),(.144,1.108,.128),.004)
        box("steel",(0,4.074,1.013),(8.729,.104,2.13),.005,rx(.094))
        box("pine",(0,3.934,2.07),(8.826,.184,.101),.004)
        box("cast",(0,3.946,.568),(1.283,.11,.434),.005)
        box("opal",(0,3.872,.568),(1.168,.083,.362),.009)
        for u in (-7.12,-6.79):
            bend("steel",[(u,4.025,-.622),(u,5.326,-.622),(u,5.326,.176),
                          (u,-.629,.176),(u,-.629,-.05)],.066,.114)
            for y in (.311,1.787,3.97):
                box("cast",(u,y,.079),(.111,.061,.157),.003)
                ring("steel",(u,y,.176),Y,.07,.014,14)


def build(p):
    from market_furnish_build import joinery
    for r in p["walls"]:
        wall(p,r)
    if p["market"]["layout"]=="exchange":
        from market_hall_exchange_build import build as exchange
        exchange(p)
    else:
        floors(p)
        ridge(p)
        elevation(p)
        yard(p)
    joinery(p)
