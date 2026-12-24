"""Lodging exteriors. Retain the joinery profiles of the side-hall study.
The survey determines which elevations can receive habitable returns.
"""
from math import cos, pi, sin, hypot, atan2
from city_build import (ANGLES, SIDES, X, Y, Z, local, group, box, beam, rod, lathe,
                        ring, bend, stock, solid, rx, ry, rz, lettering, flat_roof)
from boarding_build import sash, glass, hood, ironwork, skylight
from loft_conversion_build import window


def sidelights(o):
    """Sun bleached roller shades, recessed daylight returns and casement furniture."""
    x,y,w,h=o["u"],o["at"][1],o["width"],o["height"]
    window(o)
    with local((x,y,0)):
        group("Tenancy")
        box("umber",(0,h/2,-1.247),(w+.234,h+.375,.032))
        for s in SIDES:
            box("walnut",(s*(w/2+.086),h/2,-.777),(.035,h+.374,.963))
            box("wood",(0,h/2+s*(h/2+.061),-.777),(w+.187,.042,.961))
        drop=.256+(cos(x*1.683+y*5.84)*.5+.5)*(h-.315)
        box("mat" if sin(2*x+3*y)>.43 else "linen",(0,h-drop/2,-.361),(w+.068,drop,.021),.002)
        rod("walnut",(-w*.51,h-drop,-.367),(w*.51,h-drop,-.367),.021,10)
        rod("cream",(w*.28,h-drop,-.383),(w*.28,h-drop-.167,-.383),.004,6)
        lathe("walnut",(w*.28,h-drop-.207,-.383),Y,[(0,.014),(.021,.016),(.041,.009)],8)
        if y<1.45:
            box("cream",(0,-.012,-.441),(w+.13,.038,.419),.004)
            if sin(x)>.05:
                lathe("terra",(-.171,.007,-.517),Y,[(0,.092),(.181,.119),(.213,.127),(.218,.107),(.188,.104)],14)
            else:
                for j in range(3):
                    box(("mat","pine","wine")[j],(.09,.042+.07*j,-.469),(.248,.068,.263),.004,ry(.12*j))


def threshold(o,info):
    front=o["wall"]=="front"
    w,h=o["width"],o["height"]
    suite=int(o["id"].split("_")[1])
    with local((o["u"],0,0)):
        group("Doors")
        stock("granite",(0,-.021,.004),(w+.243,.064,.517),.004,collision="concrete")
        solid("wood",(0,h*.5,-.124),(w,h,.091))
        if front:
            glass(0,(h+2.29)/2,-.138,w,h-2.29,False)
            group("Doors")
            box("mat",(0,2.58,-.32),(w+.05,.61,.03))
            for s in SIDES:
                box("pine",(0,2.581+.251*s,-.143),(w,.087,.239),.004)
            lettering("cream",str(info["number"]+2*suite),(0,2.575,-.082),.439,.197)
        for s in SIDES:
            x=s*w/4
            box("cast",(s*w/2,h/2,-.133),(.116,h,.265),.009)
            paint="pine" if front else "umber"
            box(paint,(x,1.146,-.158),(w/2,2.292,.068),.004)
            for j in range(3):
                y=.511+j*.637
                for k,color in enumerate(("walnut",paint,"walnut" if j==1 else paint)):
                    box(color,(x,y,-.115+.019*k),(w/2-.131-.067*k,.542-.068*k,.024),.004)
            box("gilt",(x,.095,-.11),(w/2-.075,.149,.02),.003)
            for pos in SIDES:
                for y in (.052,.139):
                    rod("cast",(x+pos*.187,y,-.099),(x+pos*.187,y,-.093),.006,8)
            box("gilt",(s*.075,1.093,-.057),(.086,.384,.033),.006)
            bend("gilt",[(s*.075,.974,-.047),(s*.075,.974,.065),
                         (s*.075,1.203,.065),(s*.075,1.203,-.047)],.014,.028,10)
        box("steel",(0,.839,-.04),(.356,.082,.04),.005)
        ring("gilt",(.026,.798,.011),Z,.043,.008,16)
        box("cast",(.026,.742,.014),(.103,.113,.058),.008)
        if front:
            # Knurled bells, paired enamel tenant numbers and a brass speaking tube.
            x=.239+w/2
            box("walnut",(x,1.448,.038),(.241,.495,.077),.006)
            box("gilt",(x,1.448,.086),(.212,.469,.026),.004)
            for i in range(len(info["levels"])):
                y=1.448+(i-(len(info["levels"])-1)*.5)*.109
                rod("cast",(x+.057,y,.098),(x+.057,y,.118),.031,14)
                rod("cream",(x+.057,y,.118),(x+.057,y,.124),.021,12)
                box("cream",(x-.029,y,.103),(.105,.062,.014),.001)
                lettering("cast",str((i+1)*10+suite+1),(x-.029,y,.112),.073,.031,depth=.002)
            hood(w,h,True)


def wall(p,r):
    level=next(f for f in p["floors"] if f["id"]==r["floor"])
    front=r["face"]=="front"
    base=level["y"]
    top=base+level["height"]
    def stone(a,b,y,end):
        if min(b-a,end-y)<.00001:
            return
        group("Shell")
        stock("brick",((a+b)/2,(y+end)/2,-.15),(b-a,end-y,.3),collision="concrete")
        if front and p["lodging"]["suites"]==2 and not base:
            group("Render")
            box("stucco",((a+b)/2,(y+end)/2,.005),(b-a,end-y,.015))
    with local((r["x"],0,r["z"]),ry(ANGLES[r["face"]])):
        left=-r["span"]/2
        for o in sorted((o for o in p["openings"] if o["run"]==r["id"]),key=lambda v:v["u"]):
            a,b=o["u"]-o["width"]/2,o["u"]+o["width"]/2
            y=o["at"][1]
            stone(left,a,base,top)
            stone(a,b,base,y)
            stone(a,b,y+o["height"],top)
            if o["kind"]=="door":
                threshold(o,p["lodging"])
            elif front and ((p["lodging"]["suites"]==2 and o["u"]<0) or
                            (p["lodging"]["suites"]==1 and (abs(o["u"])<4 or o["u"]<-6))):
                sash(o)
            else:
                sidelights(o)
            left=b
        stone(left,r["span"]/2,base,top)


def rail(x,start,top,end,foot):
    # Continuous grasp rail with mortised turned newels. Span by stair pitch.
    length=end-start
    group("Porch")
    for y in (.164,.881):
        beam("cast",(x,top+y,start),(x,foot+y,end),.036,.052,.003)
    beam("walnut",(x,top+.953,start),(x,foot+.953,end),.072,.078,.012)
    n=round(length/.137)
    for j in range(n+1):
        z=start+j/n*length
        y=top+(foot-top)*j/n
        if j in (0,n):
            lathe("cast",(x,y-.175,z),Y,[(0,.083),(.36,.082),(.39,.061),(.93,.047),
                  (1.09,.066),(1.135,.073),(1.142,.032),(1.185,.062),(1.234,.034),(1.25,.008)],14)
        else:
            rod("cast",(x,y+.143,z),(x,y+.908,z),.012,8)
    solid("metal",(x,(top+foot)*.5+.493,(start+end)*.5),
          (.068,.824,hypot(length,top-foot)),rx(atan2(top-foot,length)))


def stair(info):
    group("Porch")
    n,drop,pad=info["steps"],info["drop"],info["landing"]
    high=n>4
    dep=info.get("canopy",2.086 if high else 2.426)
    width=2.138 if high else 3.054
    bottom=-drop-.365
    stock("granite",(0,bottom*.5,pad*.5),(width,-bottom,pad),.005,collision="concrete")
    for j in range(1,n):
        y=-j*drop/n
        z=pad+.322*(j-.5)
        stock("umber_stone",(0,(y+bottom)*.5,z),(width,y-bottom,.322),.004,collision="concrete")
        box("granite",(0,y-.021,z+.014),(width+.027,.052,.348),.005)
    for s in SIDES:
        if high:
            x=s*(width*.5-.053)
            rail(x,pad,0,pad+.322*(n-1),-drop*(n-1)/n)
            with local((x,0,pad*.473),ry(pi/2)):
                ironwork(pad*.938)
        group("Porch")
        x=s*(width*.5-.027)
        pad_z=pad-.213
        if high:
            lathe("cream",(x,0,pad_z),Y,[(0,.137),(.318,.137),(.345,.112),(.421,.082),
                  (2.663,.076),(2.684,.108),(2.793,.093),(2.864,.142),(2.955,.141)],16)
            solid("wood",(x,1.481,pad_z),(.194,2.962,.194))
            beam("pine",(x,2.501,pad_z),(x,2.956,pad_z-.471),.083,.071,.004)
        else:
            # Eye bolts and tiebars support the street canopy without blocking curb egress.
            x=1.699*s
            box("cast",(x,3.847,.061),(.161,.258,.123),.008)
            rod("cast",(x,3.872,.096),(x,3.078,dep-.218),.028,12)
            ring("gilt",(x,3.748,.096+.15617*(dep-.314)),X,.079,.013,12)
    group("Canopy")
    span=width+.59 if high else 5.434
    stock("pine",(0,3.052,dep/2),(span,.187,dep),.007,collision="metal")
    box("cast",(0,3.186,dep/2),(span+.083,.082,dep+.092),.006)
    for j in range(round(span/.362)):
        box("steel",(j*.362-span/2+.191,3.232,dep/2),(.024,.025,dep),.003)
    for s in SIDES:
        box("gilt",(0,3.053+.087*s,dep+.018),(span+.068,.028,.037),.002)
    if not high:
        lettering("cream",info.get("marquee","C Y P R E S S    H O T E L"),(0,3.046,dep+.023),3.77,.123)
    rod("cast",(0,2.863,.852),(0,2.967,.852),.021)
    lathe("opal",(0,2.718,.852),Y,[(0,.035),(.054,.117),(.135,.102),(.166,.072)],18)
    ring("cast",(0,2.854,.852),Y,.112,.014,20)


def crown(p):
    w,d=p["width"]*.5,p["depth"]
    info=p["lodging"]
    h=sum(f["height"] for f in p["floors"])
    flat_roof(p)
    group("Roof")
    # Extend the deep hotel's parapet above the area of greatest roof fall.
    if d>30:
        box("brick",(0,h+.751,-.121),(2*w,.543,.246))
        box("granite",(0,h+1.06,-.121),(2*w+.06,.089,.321),.006)
        for s in SIDES:
            box("brick",(s*(w-.13),h+.78,-d*.18),(.264,.308,d*.36))
            box("granite",(s*(w-.13),h+.972,-d*.18),(.344,.094,d*.36),.005)
    for core in p["stairs"]:
        x,z,u,v=core["rect"]
        center=(z+v)/2
        skylight({"skylight":dict(x=(x+u)/2,z=center,width=u-x-.218,depth=v-z-.44)},
                 h+.015*(center+d))
    group("Cornice")
    rail=info["suites"]==1
    key="pine" if rail else "cream"
    for y,t,b in ((-.494,.082,.121),(-.337,.24,.194),(-.116,.183,.359),(.017,.071,.426),
                  (.12,.11,.469),(.217,.095,.521)):
        # A neighboring cross wing at right can stop a projecting cornice.
        end=info["cornice_stop"] if b>.25 else w+.052
        box(key,((end-w-.052)*.5,h+y,b/2-.021),(w+.052+end,t,b),.007)
        if end<w:
            box(key,((w+end)*.5,h+y,.079),(w-end,t,.193),.005)
    n=round(w*2/.262)
    for i in range(n):
        x=(i+.5)*2*w/n-w
        if x+.064<info["cornice_stop"]:
            box(key,(x,h-.268,.182),(.128,.249,.284),.006)
    for x in info["portals"]:
        height=1.667 if rail else .788
        span=5.12 if rail else 2.665
        stock("brick",(x,h+height*.5,-.168),(span,height,.35))
        box("granite",(x,h+height+.066,-.122),(span+.212,.133,.56),.006)
        if rail:
            box("pine",(x,h+1.041,.045),(4.848,.925,.11),.008)
            lettering("cream",info.get("name","CYPRESS"),(x,h+1.02,.11),4.063,.636)
        else:
            box("granite",(x,h+.49,.044),(1.084,.413,.104),.008)
            lettering("cast","1891",(x,h+.512,.11),.752,.237)
    group("Masonry")
    for level in p["floors"][1:]:
        box("granite",(0,level["y"]-.187,.049),(2*w+.046,.185,.133),.005)
        if rail:
            for s in SIDES:
                if ("east" if s>0 else "west") in p["party"]:
                    continue
                box("terra",(s*(w+.031),level["y"]-.187,-d/2),(.089,.151,d))
    for s in SIDES:
        x=s*(w-.196)
        box("brick",(x,h/2,.049),(.382,h-.092,.112))
        for i in range(9):
            box("granite" if not rail else "terra",(x,.229+.411*i,.079),(.419,.396,.186),.004)
    if rail:
        for i in range(1,info["count"]):
            z=-.3-i*(d-.6)/info["count"]
            for s in SIDES:
                if ("east" if s>0 else "west") in p["party"]:
                    continue
                x=s*(w+.075)
                box("brick",(x,h/2,z),(.16,h,.386))
                box("granite",(x,h-.073,z),(.231,.156,.447),.004)
                if i%3==0:
                    rod("cast",(x+s*.15,-1.16,z),(x+s*.15,h+.08,z),.057,12)
                    for j in range(int(h*.6)):
                        y=.37+j*1.66
                        box("cast",(x+s*.084,y,z),(.117,.069,.159),.003)
                        ring("steel",(x+s*.15,y,z),Y,.065,.008,12)


def service(p):
    w,d=p["width"]*.5,p["depth"]
    info=p["lodging"]
    if info.get("lightwell"):
        return
    group("Service")
    with local((0,0,-d),ry(pi)):
        for x in info["portals"]:
            with local((-x,0,0)):
                if info["suites"]==1:
                    stock("granite",(0,-1.018,.82),(3.158,1.999,1.64),.006,collision="concrete")
                    for j in range(6):
                        top=-.177*(j+1)
                        stock("granite",(0,(-2.008+top)/2,1.806+.31*j),(1.89,2.008+top,.316),
                              .005,collision="concrete")
                    for s in SIDES:
                        rail(s*.92,1.64,0,3.5,-1.062)
                else:
                    stock("granite",(0,-.305,.287),(1.715,.573,.593),.008,collision="concrete")
                group("Service")
                for s in SIDES:
                    beam("cast",(s*.893,2.25,.073),(s*.893,2.861,1.117),.056,.061,.003)
                box("pine",(0,2.937,.662),(2.276,.098,1.372),.007,rx(.082))
                box("cream",(0,1.643,.017),(.571,.19,.041),.004)
                lettering("cast","CLOSED",(0,1.649,.041),.461,.097)
                with local((1.124,.892,.181)):
                    box("cast",(0,0,-.072),(.218,.351,.224),.011)
                    rod("cast",(0,.091,-.029),(0,.091,.122),.093,20)
                    rod("cream",(0,.091,.121),(0,.091,.129),.074,20)
                    box("cast",(0,.093,.131),(.007,.084,.006),.001,rz(.65))
                    rod("cast",(0,-1.761,0),(0,-.143,0),.041)
                    bend("pine",[(0,.171,0),(0,1.068,0),(0,1.068,-.202)],.028,.048)


def build(p):
    if p["archetype"]!="boarding_house/1" or p["access"]!="inaccessible":
        raise ValueError("These lodging returns require closed leases")
    w,d=p["width"]/2,p["depth"]
    info=p["lodging"]
    group("Grade")
    deep=info["foundation"]
    stock("umber_stone",(0,-deep/2,-d/2),(2*w,deep,d),collision="concrete")
    # Running bond on the battered foundation. Keep the individual edges
    # visible at the joints without a checkerboard colour pattern.
    for j in range(int(deep/.369)):
        left=-w
        for i in range(15):
            end=min(w,-w+w/7*(i+1-.5*(j%2)))
            if end-left>.05:
                box("umber_stone",((left+end)/2,-.186-j*.369,.033+.004*sin(j+i)),
                    (end-left-.006,.361,.085),.007)
            left=end
    box("granite",(0,-.11,.079),(2*w+.068,.182,.161),.006)
    detail(p)
    for run in p["walls"]:
        if run["id"]==run["floor"]+"_"+run["face"]:
            wall(p,run)
    for x in info["portals"]:
        with local((x,0,0)):
            stair(info)
    crown(p)
    service(p)


def detail(p):
    """Street-scale signs and iron artefacts. Paired cellar vents at the hill lease,
    pressed tin letters and arrival board at the railway crew hotel."""
    group("Fittings")
    info=p["lodging"]
    w,d=p["width"]/2,p["depth"]
    h=sum(f["height"] for f in p["floors"])
    hill=info["suites"]==2
    for sign in SIDES:
        x=sign*(w-.278)
        # Reserve all high projections at a returning party wall. Discharge
        # behind the parapet there, along the internal stack instead.
        if x+.1>info["cornice_stop"]:
            for radius in (.059,.112,.161):
                ring("steel",(x-.349,h+.132+.015*d,-.491),Y,radius,.009,18)
            rod("cast",(x-.349,h+.062+.015*d,-.491),(x-.349,h+.122+.015*d,-.491),.171,20)
        else:
            # Drain the front entrance roofs along a booted pipe by the masonry return.
            bottom=-info.get("boots",[info["drop"]]*2)[int(sign>0)]+.121
            bend("pine",[(x,h+.618,-.452),(x,h+.618,.318),(x,bottom+.141,.318),
                         (x,bottom,.507)],.061,.084,14)
            for i in range(int((h-bottom)/1.759)+1):
                y=bottom+.26+i*1.759
                box("cast",(x,y,.213),(.163,.057,.21),.004)
                ring("steel",(x,y,.318),Y,.066,.012,14)
            for y in (bottom+.21,bottom+.543,bottom+.971):
                ring("cast",(x,y,.318),Y,.066,.015,14)
            solid("metal",(x,(bottom+2.42)/2,.318),(.143,2.42-bottom,.143))
        for level in p["floors"][1:]:
            # Rosette and tie rod at the two principal floor joists.
            a=sign*(2.971 if hill else 3.126)
            v=level["y"]-.179
            rod("cast",(a,v,.12),(a,v,.162),.102,16)
            for i in range(3):
                box("cast",(a,v,.164),(.059,.364,.039),.007,rz(pi*i/3))
            rod("steel",(a,v,.167),(a,v,.214),.041,6)
        if hill:
            with local((sign*1.426,-1.121,.089)):
                box("soot",(0,0,.01),(1.255,.773,.041))
                for t in SIDES:
                    box("granite",(0,t*.379,.062),(1.371,.098,.189),.004)
                    box("granite",(t*.644,0,.051),(.103,.713,.148),.004)
                for i in range(8):
                    box("pine",(0,.283-.082*i,.067),(1.199,.038,.092),.003,rx(.469))
                for i in range(9):
                    rod("cast",((i-4)*.132,-.35,.149),((i-4)*.132,.35,.149),.012,10)
            with local((sign*7.46,-2.25,.159)):
                box("cast",(0,0,.045),(.312,.476,.173),.014)
                rod("cast",(0,-1.371,0),(0,2.172,0),.069,14)
                for y in (-.653,.587,1.679):
                    box("cast",(0,y,-.053),(.187,.056,.181),.004)
                lathe("gilt",(0,.039,.129),Z,[(0,.121),(.036,.093),(.077,.093),(.093,.112)],16)
                rod("cream",(0,.039,.222),(0,.039,.232),.094,16)
                box("cast",(0,.039,.243),(.013,.137,.021),.002,rz(.77))
    if hill:
        box("granite",(0,1.687,.096),(1.471,.947,.223),.014)
        box("cast",(0,1.694,.228),(1.361,.814,.042),.009)
        for s in SIDES:
            for t in SIDES:
                rod("gilt",(.592*s,1.694+.316*t,.251),(.592*s,1.694+.316*t,.27),.028,8)
        for label,y,size in [("LEE COURT",1.839,.137),("PRIVATE ROOMS",1.568,.087)]:
            lettering("gilt",label,(0,y,.261),1.051,size)
        for x in info["portals"]:
            # A clothes balcony above each porch is supported by a brick ledger.
            with local((x,p["floors"][1]["y"],0)):
                stock("pine",(0,-.068,.338),(2.293,.141,.75),.005,collision="metal")
                with local((0,0,.664)):
                    ironwork(2.194)
                for sign in SIDES:
                    with local((sign*1.096,0,.338),ry(pi/2)):
                        ironwork(.641)
        return
    # Spandrel-mounted blade with a capped, riveted box and restrained pilot lights.
    x=info.get("blade",-6.174)
    with local((x,5.916,1.018)):
        for v in (-1.414,1.514):
            box("pine",(0,v,-.974),(.336,.404,.118),.009)
            beam("cast",(0,v,-.99),(0,v,-.294),.083,.076,.005)
            beam("cast",(0,v-.192,-.971),(0,v,-.522),.041,.048,.004)
        stock("wine",(0,0,0),(.346,3.642,.926),.019,collision="metal")
        for s in SIDES:
            box("cast",(0,1.812*s,0),(.424,.139,1.048),.011)
            with local((.181*s,0,0),ry(s*pi/2)):
                for t in SIDES:
                    box("gilt",(t*.394,0,.016),(.031,3.479,.061),.004)
                    for i in range(12):
                        rod("opal",(t*.315,1.631-i*.296,.011),(t*.315,1.631-i*.296,.052),.019,10)
                for i,ch in enumerate(info.get("category","HOTEL")):
                    lettering("cream",ch,(0,1.298-i*.649,.013),.384,.472)
    with local((info["board"],1.563,.059)):
        box("pine",(0,0,0),(.639,.92,.097),.008)
        box("umber",(0,0,.055),(.566,.853,.021),.003)
        for j,label in enumerate(info.get("notice",("CREW DESK","CHECK OUT","06  15","NO KEYS","HELD"))):
            y=.303-j*.148
            box("mat",(0,y,.081),(.527,.137,.032),.002)
            lettering("cream",label,(0,y,.101),.443,.055)
        for x in (-.246,.246):
            for y in (-.41,.41):
                rod("gilt",(x,y,.051),(x,y,.081),.012,8)
