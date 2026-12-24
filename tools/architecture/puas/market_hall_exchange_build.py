"""Compact fruit exchange. A bowstring span and roof-level office over delivery."""
from math import atan2, cos, hypot, pi, sin

from city_build import (V, X, Y, Z, SIDES, apron, beam, bend, box, group, lathe, lettering,
                        local, part, ring, rod, rx, ry, rz, section, solid, stock)
from market_hall_build import lattice, plaque, roof_equipment


def service(p):
    m=p["market"]
    w,base,d=p["width"]/2,m["service"],p["depth"]
    embed=m["fills"][1]+.17
    group("Deck")
    stock("umber_stone",(0,-embed/2-.004,-d/2),(2*w,embed,d),.004)
    solid("concrete",(0,-embed/2,-d/2),(2*w,embed,d))
    stock("tile",(0,-.012,(base-.08)/2),(w*2-.16,.024,-base-.08))
    stock("paving",(0,-.012,(base-d+.08)/2),(w*2-.16,.024,d+base-.08))
    for x in (-w+1.244,-1.53,1.53,w-1.244):
        box("redstone",(x,.001,base/2),(.128,.003,-base-.604),0)
        box("umber_stone",(x+.079,.001,base/2),(.016,.003,-base-.604),0)
    for x in (m["cart"],.04):
        box("steel",(x,.002,base-.543),(2.031,.004,.168),.001)
        for i in range(31):
            box("cast",(x+(i-15)*.062,.005,base-.543),(.024,.003,.108),0)
    # The auction floor is behind the high side windows. Its own stair comes
    # up in front of a short landing. A locked service door closes the bottom.
    l,b,r,t=p["stairs"][0]["rect"]
    for x0,z0,x1,z1 in ((.08-w,.08-d,l,base-.08),(r,.08-d,w-.08,base-.08),
                        (l,t,r,base-.08),(l,.08-d,r,b)):
        stock("wood",((x0+x1)/2,4.013,(z0+z1)/2),(x1-x0,.294,z1-z0),.005,collision="wood")
        stock("plaster",((x0+x1)/2,3.86,(z0+z1)/2),(x1-x0,.017,z1-z0))
    group("Stair")
    run=t-b
    for j in range(22):
        box("walnut",((l+r)/2,(j+1)*4.16/22-.088,t-run*(j+.5)/22),
            (r-l,.176,run/22+.013),.006)
    for x in (l+.061,r-.061):
        beam("cast",(x,-.147,t),(x,4.014,b),.121,.241)
        rod("pine",(x,1.047,t),(x,5.207,b),.041,12)
        for j in range(12):
            h=4.16*j/11
            z=t-run*j/11
            rod("cast",(x,h-.168,z),(x,h+1.061,z),.025,8)
    # Flat roofing returns against the tapered metal hall.
    group("Roof")
    extra=m.get("extra",0.)
    with local((0,extra,0)):
        stock("roof",(0,7.561,(base-d)/2),(2*w-.16,.298,d+base-.16),.003,collision="concrete")
        for s in SIDES:
            stock("brick",((w-.112)*s,7.942,(base-d)/2),(.227,.464,d+base))
            stock("granite",((w-.097)*s,8.196,(base-d)/2),(.327,.114,d+base+.117),.004)
        for z in (-d+.112,base-.112):
            stock("brick",(0,7.947,z),(w*2,.474,.228))
            stock("granite",(0,8.205,z),(w*2+.119,.103,.351),.004)
        roof_equipment(w-5.087,7.71,2.03-d)
    group("Roof")
    for x in (-w+.438,-1.436,2.537,w-.438):
        box("brick",(x,5.944,-d-.046),(.506,3.568,.129),.003)
        box("terra",(x,7.147,-d-.084),(.566,.189,.177),.004)
    box("granite",(0,7.466,-d-.046),(w*2+.157,.17,.211),.005)
    box("terra",(0,4.145,-d-.082),(w*2+.199,.16,.147),.004)
    for s in SIDES:
        box("terra",(s*(w+.051),4.145,(base-d)/2),(.165,.16,d+base+.211),.004)
    box("pine",(0,4.161,base+.031),(w*2-.56,.212,.091),.004)
    box("cast",(0,4.049,base+.053),(w*2-.54,.056,.119),.004)
    # Removable daylight shades and empty stamped auction benches.
    for j in range(3):
        x=-w+2.12+j*(w-1.52)/2
        box("linen",(x,6.938-.32,-d+.34),(1.943,.641,.028),.004)
        rod("walnut",(x-.993,6.31,-d+.37),(x+.993,6.31,-d+.37),.033,10)
        z=base-4.811
        box("wood",(x,4.987,z),(2.451,.071,1.113),.008)
        for s in SIDES:
            for r in SIDES:
                box("pine",(x+.985*s,4.564,z+r*.401),(.102,.812,.102),.006)
    if m.get("sign"):
        # Fill the real fall below the raised dock. A loading edge on a
        # downhill yard needs side walls to the ground, even at a sealed gate.
        group("Dock")
        stock("umber_stone",(m["cart"],-embed/2-.123,-d-.725),
              (4.136,embed-.17,1.452),.004,collision="concrete")
        for side in SIDES:
            x=m["cart"]+side*1.847
            rod("cast",(x,-.502,-d-1.551),(x,-.08,-d-1.551),.066)
            box("cast",(x,-.296,-d-1.485),(.243,.468,.065),.008)
    with local((m["cart"],0,-d),ry(pi)):
        group("Dock")
        pitch=rx(atan2(.124,1.446))
        stock("paving",pitch@V((0,-.095,.728)),(4.152,.19,1.457),.009,pitch,"concrete")
        for x in (-2.42,2.42):
            beam("cast",(x,2.844,.084),(x,3.756,1.412),.105,.155)
            box("pine",(x,3.471,.077),(.192,1.281,.154),.004)
            for y in (2.913,3.781):
                rod("steel",(x,y,.111),(x,y,.187),.021,8)
        box("steel",(0,3.934,.842),(5.651,.126,1.766),.006,rx(.114))
        for i in range(11):
            box("pine",((i-5)*.526,4.007,.842),(.033,.057,1.754),.002,rx(.114))
        box("pine",(0,3.801,1.713),(5.689,.176,.103),.003)
        box("cast",(0,3.765,.581),(1.17,.104,.352),.003)
        box("opal",(0,3.697,.581),(1.099,.066,.281),.005)
    for x in (w-.98,w-.671):
        group("Service")
        bend("steel",[(x,7.613+extra,-d+.866),(x,8.656+extra,-d+.866),(x,8.656+extra,-d-.153),
                      (x,-.467,-d-.153),(x,-.467,-d+.05)],.055,.108)
        for y in ((.41,2.103,4.302,6.946,8.811,10.826) if extra else (.41,2.103,4.302,6.946)):
            box("cast",(x,y,-d-.079),(.111,.059,.156),.002)
            ring("steel",(x,y,-d-.153),Y,.061,.014,14)


def roof(p):
    """The springing follows a row of flanged seats, with standing seams to the crown."""
    m=p["market"]
    w,z=p["width"]/2,m["service"]
    mid=(z-.24)/2
    n=24
    def top(u):
        return 8.743-1.938*(u/w)**2
    points=[(-w+2*w*i/n,top(-w+2*w*i/n)) for i in range(n+1)]
    group("Roof")
    for i,((x,h),(u,k)) in enumerate(zip(points,points[1:])):
        angle=rz(atan2(k-h,u-x))
        length=hypot(k-h,u-x)
        key="steel" if i%3 else "pine"
        stock(key,((x+u)/2,(h+k)/2,mid),(length+.026,.107,-z+.534),
              .003,angle,"metal")
        box("cast",(x,h-.096,mid),(.083,.131,-z+.206),.002,angle)
        box("steel",(x,h+.067,mid),(.036,.045,-z+.541),.002,angle)
        for j in range(2):
            box("pine",((x+u)/2,(h+k)/2,(z-.046 if j else .098)),(length+.02,.284,.164),.004,angle)
    for k in m["trusses"]:
        group("Truss")
        for side in SIDES:
            u=side*(w-.367)
            box("pine",(u,6.412,k),(.317,.482,.436),.006)
            beam("cast",(u,5.543,k),(u-1.49*side,6.342,k),.114,.146)
        box("cast",(0,6.379,k),(w*2-.507,.193,.133),.003)
        for s in SIDES:
            box("pine",(0,6.379+s*.098,k),(w*2-.486,.039,.296),.003)
        for j in range(0,n+1,2):
            x,h=points[j]
            h-=.225
            box("cast",(x,(h+6.379)/2,k),(.091,h-6.379,.079),.003)
            if j<n:
                a,b=points[j+2]
                beam("cast",(x,h,k),(a,b-.225,k),.145,.152)
                if j<n//2:
                    rod("pine",(x,h,k),(a,6.367,k),.042,8)
                else:
                    rod("pine",(a,b-.225,k),(x,6.367,k),.042,8)
            for s in SIDES:
                box("pine",(x,6.45,k+.093*s),(.274,.213,.046),.002)
                for t in SIDES:
                    rod("steel",(x+.092*t,6.47,k+.111*s),(x+.092*t,6.47,k+.149*s),.017,6)
        if k in m["trusses"][1:-1]:
            group("Lamps")
            for x in (-6.1,0.,6.1):
                rod("cast",(x,4.219,k),(x,6.45,k),.021,8)
                for s in SIDES:
                    rod("steel",(x+s*.462,6.336,k),(x,4.207,k),.011,6)
                box("pine",(x,6.302,k),(.253,.16,.334),.003)
                lathe("pine",(x,4.019,k),Y,[(0,.369),(.033,.373),(.161,.153),(.233,.091),(.271,.073)],24)
                lathe("opal",(x,3.959,k),Y,[(0,.092),(.033,.257),(.076,.343)],24)
    for side in SIDES:
        # Continuous transoms with true openings above returned stall walls.
        with local((side*w,0,(z-.3)/2),ry(pi/2*side)):
            span=-z-.30
            group("Arcade")
            if ("east" if side>0 else "west") in p["party"]:
                stock("brick",(0,5.495,-.15),(span,2.67,.30),collision="concrete")
                for k in m["trusses"][1:-1]:
                    u=side*((z-.3)/2-k)
                    stock("pine",(u,3.14,-.381),(.201,6.28,.166),.004,collision="metal")
                    for h in (.139,.506,5.531):
                        box("cast",(u,h,-.389),(.31,.119,.218),.004)
                continue
            stock("brick",(0,4.391,-.15),(span,.462,.3),collision="concrete")
            stock("brick",(0,6.221,-.15),(span,1.217,.30),collision="concrete")
            n=m["bays"]+1
            for i in range(n+1):
                u=span*(i/n-.5)
                half=i in (0,n)
                center=u+(.12 if i==0 else (-.12 if i==n else 0))
                stock("brick",(center,5.121,-.15),(.24 if half else .48,1.017,.3),collision="concrete")
                if i<n:
                    lattice(u+span/(2*n),4.62,span/n-.48,.994,.658,2)
                if not half:
                    group("Arcade")
                    stock("brick",(u,3.11,.064),(.458,6.22,.154),.003)
                    stock("pine",(u,3.14,-.381),(.201,6.28,.166),.004,collision="metal")
                    for h in (.139,.506,5.531):
                        box("cast",(u,h,-.389),(.31,.119,.218),.004)
            box("terra",(0,4.057,.052),(span,.191,.165),.004)
            box("cast",(0,6.677,.081),(span+.347,.194,.181),.004)
            for u in (span*.5-.342,-span*.5+.342):
                bend("pine",[(u,6.732,.084),(u,6.559,.183),(u,-.109,.183),(u,-.194,.344)],.063,.052)
                for h in (.43,2.17,4.19,6.07):
                    box("steel",(u,h,.081),(.076,.052,.166),.002)
                    ring("cast",(u,h,.183),Y,.068,.009,12)
    # Close the bowed ends against the street and the taller rear lease.
    group("Gable")
    for y,t in ((4.16,-.15),(7.71,z-.119)):
        profile=[(x,h) for x,h in points if h>y]
        if len(profile)<len(points):
            a=w*((8.743-y)/1.938)**.5
        else:
            a=w
        for j,((x,h),(u,k)) in enumerate(zip(profile,profile[1:])):
            section("wash",[(x,y),(u,y),(u,k),(x,h)],(0,0,t),.296)
        if a<w:
            for s in SIDES:
                section("wash",[(a*s,y),(profile[-1][0]*s,y),(profile[-1][0]*s,profile[-1][1])],
                        (0,0,t),.296)
    for j in range(-7,8):
        x=w*j/8
        h=top(x)-.16
        box("cast",(x,(h+6.187)/2,.036),(.074,h-6.187,.086),.002)


def arcade(p):
    w,m=p["width"]/2,p["market"]
    t=p["spawn"][0]
    start,end=(t+1.21,w-.30) if t<=0 else (-w+.30,t-1.21)
    pitch=(end-start)/m["front_bays"]
    group("Arcade")
    for j in range(m["front_bays"]+1):
        x=start+j*pitch
        stock("brick",(x,2.883,.074),(.436,5.767,.221),.004)
        for y,h,key in ((.292,.61,"umber_stone"),(.649,.12,"granite"),(3.131,.142,"terra"),
                       (5.449,.115,"granite")):
            box(key,(x,y,.081),(.528,h,.267),.005)
        if not j:
            continue
        center=x-pitch*.5
        box("pine",(center,3.773,.538),(pitch,.161,1.162),.005,rx(.118))
        box("steel",(center,3.657,1.101),(pitch,.203,.083),.004)
        for s in SIDES:
            u=center+s*(pitch/2-.27)
            rod("cast",(u,4.299,.094),(u,3.786,1.015),.031,10)
            box("cast",(u,4.292,.06),(.151,.221,.116),.004)
        for i in range(8):
            box("steel",(x-pitch*(i+.5)/8,3.854,.539),(.039,.043,1.159),.002,rx(.118))
    box("granite",(0,5.708,.097),(2*w+.17,.192,.337),.006)
    box("pine",(0,6.027,.069),(2*w+.13,.111,.228),.003)
    plaque(m.get("sign","MILLRACE   EXCHANGE"),0,4.931,.242,min(12.73,w*1.24),1.172,"Serif")
    box("cast",(0,7.112,.116),(5.012,1.226,.241),.005)
    for j in range(9):
        box("steel",(0,6.631+.12*j,.267),(4.892,.113,.131),.004,rx(.42))
    box("pine",(t,3.136,.531),(2.011,.118,1.151),.006,rx(.095))
    for s in SIDES:
        x=t+s*.803
        beam("cast",(x,2.711,.116),(x,3.074,.831),.085,.081)
        box("cast",(x,2.972,.063),(.162,.692,.149),.003)
    box("steel",(t,3.032,.463),(.677,.089,.276),.004)
    box("opal",(t,2.964,.463),(.598,.063,.234),.005)
    plaque("ENTER",t,3.626,.074,1.689,.496)
    for o in p["openings"]:
        signs=dict(cart_in="CARTS",wash_in="WASH",dispatch_in="OFFICE",stair_in="CLOSED")
        if o["id"] in signs:
            plaque(signs[o["id"]],o["at"][0],o["height"]+.333,m["service"]+.042,o["width"]+.29,.393)
    if "steps" in p["aprons"][0]:
        from site_flight_build import stairs
        stairs(t,p["aprons"][0],m["fills"][1])
    else:
        apron(next(o for o in p["openings"] if o["id"]=="entry"),p["aprons"][0])


def build(p):
    service(p)
    roof(p)
    arcade(p)
