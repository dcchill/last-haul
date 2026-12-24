"""South 10th. Ventilated cast decks, split switch ramps and a locked cashier's lane."""
from math import atan2, ceil, hypot, pi
from city_build import (ANGLES, SIDES, V, X,Y,Z, beam, bend, box, doorway, group,
                        lathe, lettering, local, ring, rod, rx, ry, solid, stock)
from loft_conversion_build import window


def vent(x,b,w,h):
    # Open sightline, sealed fall screen. Deep galvanized frames bolt to the
    # cast stop. A separate mesh solid closes only the extent of the wire.
    group("Safety")
    with local((x,b,-.149)):
        solid("metal",(0,h/2,0),(w,h,.035))
        for t in SIDES:
            box("cast",(0,h*(1+t)*.5,0),(w,.088,.115),.005)
            box("steel",((w/2-.041)*t,h/2,0),(.083,h,.087),.003)
            for j in range(3):
                rod("cast",((w/2-.041)*t,.154+j*(h-.308)/2,.031),
                    ((w/2-.041)*t,.154+j*(h-.308)/2,.064),.016,6)
        n=ceil(w/.154)
        for i in range(1,n):
            box("steel",(w*(i/n-.5),h*.5,0),(.012,h,.019))
        for j in range(1,6):
            box("cast",(0,h*j/6,.012),(w,.011,.01))
        for j in range(1,4):
            box("cast",(w*(j/4-.5),h/2,.033),(.043,h,.056),.002)


def facade(p,r):
    level=next(q for q in p["floors"] if q["id"]==r["floor"])
    y=level["y"]
    span=r["span"]
    face=r["face"]
    tower=face in ("front","west")
    end=y+level["height"]
    last=level["id"]=="fourth"

    def section(l,r,b,t):
        if r-l<.001 or t-b<.001:
            return
        group("Shell")
        x=(l+r)/2
        stock("brick",(x,(b+t)/2,-.15),(r-l,t-b,.30),collision="concrete")
        if (face=="front" and x<-14.58) or (face=="west" and x>11):
            return
        group("Ribs")
        box("granite",(x,(b+t)/2,.009),(r-l,t-b,.018))
        if t-b>.42:
            box("umber_stone",(x,b+.238,.019),(r-l,.043,.028))
            for j in range(1,ceil((r-l)/2.3)):
                box("umber_stone",(l+j*(r-l)/ceil((r-l)/2.3),(b+t)/2,.021),(.014,t-b,.015))
    with local((r["x"],0,r["z"]),ry(ANGLES[face])):
        # At the open roof, only the parapet continues. Return down to
        # the lower front landing. The taller block is the walk-out tower.
        split= -14.461 if face=="front" else 11.046 if face=="west" else 0
        def panel(l,h,b,t):
            if h-l<.001:
                return
            if last and t==end:
                high=y+(2.818 if face=="rear" or face=="east" and (l+h)>15 or
                            face=="west" and (l+h)<-15 else 1.334)
                if tower and l<split<h:
                    section(l,split,b,t if face=="front" else high)
                    section(split,h,b,high if face=="front" else t)
                    return
                if not ((face=="front" and h<=split) or (face=="west" and l>=split)):
                    t=high
            section(l,h,b,t)
        low=-span/2
        for o in sorted((v for v in p["openings"] if v["run"]==r["id"]),key=lambda row:row["u"]):
            x,b,w,h=o["u"],o["at"][1],o["width"],o["height"]
            lead=x-w/2
            panel(low,lead,y,end)
            panel(lead,lead+w,y,b)
            panel(lead,lead+w,b+h,end)
            if o["id"]=="shutter":
                shutter(o)
            elif o["id"]=="pedestrian":
                doorway(o,.30)
            elif o["state"]=="glazed":
                window(o)
            else:
                vent(x,b,w,h)
            low=lead+w
        panel(low,span/2,y,end)


def shutter(o):
    group("Gate")
    w,h=o["width"],o["height"]
    with local((o["u"],0,0)):
        stock("cast",(0,h/2,-.152),(w,h,.063),collision="metal")
        for i in range(26):
            box("steel" if i not in (1,10,11) else "ochre",(0,h*(i+.5)/26,-.113),(w,h/26-.005,.032),.006)
        box("cast",(0,.064,-.084),(w,.126,.112),.007)
        for i in range(18):
            x=w*((i+.5)/18-.5)
            rod("steel",(x,.069,-.064),(x,.069,-.013),.016,6)
        box("pine",(0,h+.218,.111),(w+.275,.399,.266),.007)
        for s in SIDES:
            x=s*(w/2-.038)
            box("cast",(x,h/2,-.054),(.122,h,.183),.006)
            for j in range(5):
                rod("gilt",(x,.174+j*.564,.027),(x,.174+j*.564,.059),.013,6)
            box("opal",(s*1.7,h+.038,.152),(.661,.08,.281),.006)
            box("wine",(s*1.7,1.562,-.084),(1.522,.435,.046),.006)
            lettering("cream","CLOSED",(s*1.7,1.562,-.057),1.215,.215,"Sans",.011)
        lettering("cream","SOUTH  TENTH      /      PARKING",(0,h+.223,.249),5.981,.213,"Sans",.013)


def cashier():
    group("Toll")
    with local((6.32,0,0)):
        grade=rx(.061)
        stock("paving",grade @ V((0,-.163,1.468)),(7.932,.326,2.965),.007,grade,collision="concrete")
        stock("granite",(0,-.017,1.323),(.619,.457,2.322),.023,rx(.071),collision="concrete")
        for s in SIDES:
            for j in range(5):
                box("ochre",(s*.274,.188-.071*(.455+j*.412),.45+j*.412),(.044,.011,.308),.001,rx(.071))
        with local((0,.088,.991)):
            stock("cast",(0,.671,0),(.443,1.291,.444),.024,collision="metal")
            box("steel",(0,.832,.219),(.388,.885,.033),.007)
            box("wine",(0,1.198,.238),(.375,.123,.012),.004)
            lettering("cream","TICKETS",(0,1.199,.246),.316,.065,"Sans",.003)
            box("soot",(0,1.033,.246),(.275,.128,.017),.007)
            lettering("ochre","STOP",(0,1.034,.257),.162,.066,"Sans",.002)
            box("cast",(0,.855,.261),(.316,.111,.076),.004)
            box("soot",(0,.861,.301),(.286,.026,.008),.002)
            for j in range(4):
                box("linen",(-.086,.855+j*.002,.323),(.081,.002,.043+j*.008),0,rx(-.052))
            for i in range(2):
                x=(i-.5)*.119
                rod("cast",(x,.641,.228),(x,.641,.262),.051,18)
                rod("wine" if i else "ochre",(x,.641,.262),(x,.641,.274),.039,18)
                ring("steel",(x,.641,.273),Z,.039,.004,20)
            for s in SIDES:
                for y in (.431,1.224):
                    rod("cast",(.178*s,y,.231),(.178*s,y,.244),.01,6)
                for j in range(11):
                    box("soot",(.22*s,.516+.026*j,0),(.009,.011,.231),.001)
            box("steel",(0,1.312,.032),(.493,.056,.564),.009)
            for s in SIDES:
                bend("ochre",[(s*.239,.017,.526),(s*.239,.654,.526),(s*.239,.654,.369),
                       (s*.239,.017,.369)],.038,.09,12)
        for x in (-3.842,3.842):
            with local((x,-.052,.567)):
                lathe("ochre",(0,0,0),Y,[(-.153,.113),(.891,.113),(.937,.109),
                        (.974,.083),(.992,.052),(.999,.015)],20)
                rod("cast",(0,.671,0),(0,.767,0),.116,20)
                solid("metal",(0,.463,0),(.208,1.06,.208))


def walkout():
    group("Tower")
    with local((-17.385,0,0)):
        stock("granite",(0,-.099,.624),(1.691,.215,1.312),.009,rx(.074),collision="concrete")
        box("cast",(0,2.556,.151),(2.032,.337,.315),.008)
        box("opal",(0,2.396,.218),(.646,.053,.246),.006)
        lettering("cream","STAIR  A",(0,2.561,.312),1.189,.192,"Sans",.012)
        box("cast",(0,1.121,-.034),(1.519,.118,.115),.005)
        for s in SIDES:
            x=s*.658
            box("cast",(x,1.115,.007),(.166,.341,.147),.007)
            for t in SIDES:
                rod("steel",(x,1.118+t*.102,.038),(x,1.118+t*.102,.109),.017,6)
        box("cast",(.49,1.112,.041),(.094,.086,.144),.005)
        bend("gilt",[(.438,1.036,.097),(.438,1.151,.097),(.535,1.151,.097),(.535,1.036,.097)],.012,.027)
        box("gilt",(.487,1.018,.097),(.161,.109,.074),.011)
        rod("cast",(.484,.997,.122),(.484,.997,.143),.018,10)
    for x in (-19.497,-14.704):
        box("redstone",(x,6.864,.051),(.423,13.729,.163),.005)
        box("granite",(x,.573,.085),(.475,1.146,.221),.006)
    for i in range(4):
        y=i*3.21
        box("brick",(-17.135,y+1.586,-8.303),(5.173,3.189,.267))
        box("brick",(-14.491,y+1.597,-5.291),(.28,3.221,5.931))
        box("cast",(-14.491,y+1.204,-1.22),(.153,2.408,1.853),.008)
        box("brick",(-14.491,y+2.808,-1.22),(.28,.804,1.853))
        if i==3:
            break
        box("paving",(-17.146,y+1.477,-7.21),(4.927,.256,1.938))
        for s in SIDES:
            x=-17.146+s*1.213
            for j in range(9):
                u=j if s<0 else 17-j
                box("paving",(x,y+1.605*(u+1)/9-.086,-2.483-.432*j),(2.12,.172,.433),.003)
                box("cast",(x,y+1.605*(u+1)/9-.004,-2.483-.432*j+.16*s),(2.087,.009,.049),.001)
            for t in SIDES:
                x1=x+t*.964
                rod("steel",(x1,y+2.616+.802*s,-2.266),(x1,y+2.616,-6.201),.036,10)
    group("Shell")
    stock("brick",(-17.135,13.337,-4.104),(5.565,1.023,8.213))
    group("Roof")
    box("roof",(-17.135,13.913,-4.104),(5.792,.152,8.515),.011)
    box("granite",(-17.135,13.801,-4.104),(5.85,.178,8.571),.006)


def ramp(side,y):
    angle=rx(side*atan2(1.605,15.))
    length=hypot(15.,1.605)
    with local((side*6.32,y+.8025,-19.5),angle):
        box("paving",(0,-.148,0),(7.6,.296,length),.003)
        for s in SIDES:
            box("granite",(s*3.723,.231,0),(.15,.665,length),.009)
            box("ochre",(s*3.568,.006,0),(.081,.012,length),.001)
            for j in range(9):
                rod("cast",(s*3.718,.517,(j-4)*1.848),(s*3.718,1.121,(j-4)*1.848),.024,8)
            for h in (.73,1.092):
                rod("cast",(s*3.718,h,-7.495),(s*3.718,h,7.495),.023,9)
        for i in range(11):
            box("cream",(0,.006,(i-5)*1.358),(.097,.011,.924))


def platforms(p):
    w=p["width"]/2
    group("Structure")
    for x in (-10.871,-1.934,1.934,10.871):
        for z in (-12.533,-19.5,-26.467):
            box("granite",(x,5.588,z),(.534,11.177,.546),.014)
            for y in (1.024,4.234,7.444,10.654):
                box("ochre",(x,y,z),(.538,.227,.551))
    for i in range(4):
        y=i*3.21
        group("Roof" if i==3 else "Structure")
        # West corner of the front landing is reserved for the stairwell.
        box("paving",(2.769,y-.156,-6),(2*w-5.538,.312,12))
        box("paving",(-w+2.769,y-.156,-10.108),(5.538,.312,3.784))
        box("paving",(-w+2.769,y-.156,-1.132),(5.538,.312,2.264))
        box("paving",(0,y+1.449,-33),(2*w,.312,12))
        for s in SIDES:
            x=s*(w+10.12)*.5
            box("paving",(x,y-.156,-19.5),(w-10.12,.312,15))
            box("granite",(x,y+.58,-26.862),(w-10.12,1.204,.245))
            for j in range(7):
                box("cream",(s*16.904,y+.005,-11.045-2.591*j),(5.002,.008,.086))
            for j in range(5):
                box("cream",(s*16.904,y+1.609,-27.741-2.516*j),(5.002,.008,.086))
            for j in range(6):
                box("paving",(18.763*s,y+.057,-12.341-2.591*j),(.206,.114,1.806),.009)
            for j in range(4):
                box("paving",(18.763*s,y+1.662,-29.006-2.516*j),(.206,.114,1.789),.009)
            # Full-height guarding along both edges of the side decks.
            box("granite",(s*10.234,y+.28,-19.5),(.206,.58,14.834))
            for j in range(11):
                rod("cast",(s*10.234,y+.54,-12.184-j*1.461),(s*10.234,y+1.181,-12.184-j*1.461),.032,10)
            for rise in (.897,1.167):
                rod("cast",(s*10.234,y+rise,-12.136),(s*10.234,y+rise,-26.832),.032,10)
            if s>0 or i<3:
                ramp(s,y if s>0 else y+1.605)
        # Keep the light well guarded at every return. At the high end the
        # missing eighth incline needs an additional full-width return gate.
        for z,h,half in ((-11.879,y,False),(-27.123,y+1.605,i==3)):
            xa,xb=(-10.121 if half else -2.52),2.52
            box("granite",((xa+xb)/2,h+.187,z),(xb-xa,.493,.212))
            for j in range(ceil((xb-xa)/1.11)+1):
                x=xa+j*(xb-xa)/ceil((xb-xa)/1.11)
                rod("cast",(x,h+.383,z),(x,h+1.181,z),.032,10)
            for rise in (.703,.947,1.167):
                rod("cast",(xa,h+rise,z),(xb,h+rise,z),.032,10)
        # A pair of seats at each end transfers the ramps to cast columns.
        for z,h in ((-12.,y),(-27.,y+1.605)):
            for x in (-10.871,-1.934,1.934,10.871):
                box("granite",(x,h-.293,z),(.903,.187,1.423))
        for j in range(4):
            x=(j-1.5)*5.11
            if i:
                box("cast",(x,y-.394,-5.639),(2.296,.092,.163),.009)
                box("opal",(x,y-.431,-5.639),(2.193,.045,.141),.006)


def drain(p):
    group("Rain")
    for s in SIDES:
        x=s*(p["width"]*.5-.973)
        with local((x,0,-39)):
            bend("cast",[(0,12.28,.017),(0,12.28,-.116),(0,-1.82 if s<0 else .286,-.116),
                         (0,-1.842 if s<0 else .236,-.314)],.071,.07,14)
            for i in range(4):
                y=i*3.21+.936
                ring("steel",(0,y,-.116),Y,.075,.009,16)
                box("cast",(0,y,-.026),(.239,.064,.082),.003)
            for i in range(4):
                y=i*3.21+1.605
                box("cast",(0,y+.002,.619),(1.085,.012,.584))
                for j in range(12):
                    box("steel",((j-5.5)*.082,y+.012,.619),(.026,.013,.564))


def build(p):
    w,d=p["width"]/2,p["depth"]
    group("Grade")
    stock("brick",(0,-1.411,-d/2),(w*2,2.807,d),collision="concrete")
    # Base around the perimeter, rising to the rear high landing.
    for s in SIDES:
        box("granite",(s*w,-1.395,-d/2),(.176,2.791,d))
    for r in p["walls"]:
        facade(p,r)
    walkout()
    platforms(p)
    cashier()
    drain(p)

