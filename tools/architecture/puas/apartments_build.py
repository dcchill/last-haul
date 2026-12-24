"""Private walk-up studies. All profiles share the compiler's opening frame.
Stair windows look into actual painted wells. Glazed apartment returns end
behind the wardrobe line. The residential and service doors are fixed leaves.
"""
from math import atan2, cos, hypot, pi, sin
from city_build import (V, X, Y, Z, SIDES, ANGLES, beam, bend, box, group, lathe,
                        local, part, ring, rod, rx, ry, rz, section, solid, stock, flat_roof)
from boarding_build import glass, sash, hood, drape
from trade_interiors import print_ink


def callbox(x,units,street):
    group("Doors")
    box("cast",(x,1.42,.051),(.263,.712,.095),.013)
    box("gilt",(x,1.42,.104),(.235,.68,.015),.004)
    box("pine",(x,1.626,.113),(.197,.183,.006),.002)
    for k in range(-4,5):
        box("soot",(x,1.627+k*.014,.117),(.085+.038*cos(k*.337),.008,.004),.001)
    for j in range(4):
        y=1.147+j*.109
        rod("cast",(x+.058,y,.11),(x+.058,y,.127),.031,18)
        rod("cream",(x+.058,y,.123),(x+.058,y,.139),.017,15)
        box("walnut",(x-.034,y,.113),(.105,.044,.008),.001)
        if j<units:
            box("cream",(x-.034,y,.118),(.096,.034,.004))
            print_ink("cast",str(101+j*100) if street else ("HOUSE" if not j else str(j)),
                      (x-.034,y,.12),.054,.017,"Sans",.0005)
    for s in SIDES:
        for t in SIDES:
            rod("steel",(x+s*.096,1.42+t*.316,.11),(x+s*.096,1.42+t*.316,.116),.006,9)
    box("cast",(x,1.791,.087),(.312,.034,.202),.003,rx(.106))


def door(o,p):
    w,h=o["width"],o["height"]
    front=o["wall"]=="front"
    twin=w>1.27
    color="wine" if p["lease"]["pattern"]=="veranda" else "pine"
    t=2.247 if front else h
    with local((o["u"],o["at"][1],0)):
        group("Doors")
        solid("wood",(0,h/2,-.129),(w,h,.084))
        stock("granite",(0,-.012,-.053),(w+.22,.062,.511),.006)
        for s in SIDES:
            box("cast",(s*(w/2-.042),h*.5,-.154),(.089,h,.261),.004)
            box("walnut",(s*(w/2-.018),h*.5,-.034),(.111,h,.054),.003)
        for s in (SIDES if twin else [1]):
            width=(w-.171)*(.5 if twin else 1)
            x=s*width*.5 if twin else 0
            box(color,(x,t*.5,-.15),(width,t,.087),.005)
            for base,height in ((.426,.486),(1.015,.521),(t*.5+.665,t-1.428)):
                box("walnut",(x,base,-.091),(width-.125,height,.033),.004)
                box(color,(x,base,-.074),(width-.197,height-.069,.026),.005)
            for j in range(3):
                y=.269+j*(t-.49)/2
                rod("steel",(x+s*width*.48,y,-.055),(x+s*width*.48,y+.113,-.055),.017,12)
            box("gilt",(x,.112,-.084),(width-.077,.122,.012),.003)
            for j in SIDES:
                for k in SIDES:
                    rod("cast",(x+j*(width/2-.064),.112+k*.042,-.08),
                        (x+j*(width/2-.064),.112+k*.042,-.074),.0055,7)
        for s in ([1,-1] if twin else [1]):
            x=.072*s if twin else w/2-.18
            box("gilt",(x,1.059,-.042),(.085,.374,.051),.007)
            bend("gilt",[(x,.977,-.02),(x,.977,.084),(x,1.211,.084),(x,1.211,-.02)],.014,.031)
            rod("cast",(x,.923,-.019),(x,.923,.003),.026,18)
            box("soot",(x,.92,.004),(.005,.027,.006))
        if not front:
            y=1.689
            text="LAUNDRY" if o["wall"]=="rear" else ("STAIR" if o["id"].endswith("gallery")
                    else str(101+100*p["lease"]["levels"].index(o["floor"])+int(o["id"][-6])))
            box("cast",(0,y,-.044),(.347,.106,.044),.006)
            print_ink("cream",text,(0,y,-.02),.214,.051,"Sans",.002)
            return
        info=p["lease"]
        entry=next(e for e in info["entries"] if abs(e["axis"]-o["u"])<.01)
        glass(0,(t+h)/2,-.193,w,h-t,False)
        group("Doors")
        box("mat",(0,(t+h)/2,-.401),(w,h-t,.062),.003)
        for v in [t,h]:
            box("cast",(0,v,-.092),(w+.158,.089,.195),.005)
        for j in SIDES:
            box("gilt",(j*.473,(h+t)/2,-.113),(.022,h-t,.027),.003)
        print_ink("cream",str(entry["number"]),(0,(h+t)/2,-.157),.484,.171,"Serif",.009)
        # Locked sliding bar, chased into the closing stile and held by two keepers.
        box("steel",(0,.78,.026),(.474,.071,.041),.004)
        for s in SIDES:
            box("cast",(s*.166,.78,-.005),(.073,.097,.134),.004)
        ring("gilt",(.068,.736,.061),Z,.034,.007,18)
        box("cast",(.068,.684,.061),(.084,.078,.039),.004)
        box("gilt",(.068,.684,.081),(.052,.039,.002))
        for s in SIDES:
            box("gilt",(s*.304,1.512,-.047),(.317,.087,.033),.005)
            box("cast",(s*.304,1.512,-.027),(.272,.034,.008),.003)
        callbox(w/2+.206,len(p["floors"]),info["pattern"]=="veranda")
        hood(w+.513,h,True)


def window(o,stair=False):
    """Double hung sash with true divided lights. Backing sits behind the sill."""
    x,y=o["u"],o["at"][1]
    w,h=o["width"],o["height"]
    with local((x,y,0)):
        glass(0,h/2,-.173,w,h)
        group("Sashes")
        box("granite",(0,-.049,-.044),(w+.25,.104,.537),.006,rx(.037))
        box("umber_stone",(0,h+.073,.028),(w+.258,.148,.156),.005)
        for s in SIDES:
            box("cast",(s*(w/2-.038),h/2,-.157),(.081,h,.215),.002)
            box("cream",(0,h/2+s*(h/2-.036),-.148),(w-.087,.072,.113),.003)
            box("cream",(s*(w/2-.074),h/2,-.116),(.039,h,.087),.002)
        for v in (.268,.759):
            box("cream",(0,h*v,-.133),(w-.146,.021,.05),.002)
        box("cream",(0,h/2,-.124),(w-.122,.063,.083),.002)
        box("cream",(0,h/2,-.135),(.023,h,.059),.002)
        if stair:
            return
        group("Tenancy")
        box("umber",(0,h/2,-.967),(w+.26,h+.49,.052))
        for s in SIDES:
            box("walnut",(s*(w/2+.083),h*.5,-.617),(.033,h+.444,.701))
            box("wood",(0,h*.5+s*(h/2+.057),-.634),(w+.199,.054,.698))
        r=.5+.5*sin(3.044*x+5.083*y)
        drop=(.25+.726*r)*h
        box("mat" if r<.43 else "linen",(0,h-drop/2,-.343),(w+.096,drop,.021),.002)
        rod("walnut",(-w*.519,h-drop,-.336),(w*.519,h-drop,-.336),.017,9)
        rod("cream",(.277*w,h-drop,-.35),(.277*w,h-drop-.116,-.35),.004,6)
        if y<1.198:
            box("cream",(0,-.012,-.485),(w+.091,.041,.446),.003)
            if r>.46:
                lathe("terra",(-.122,.011,-.575),Y,[(0,.084),(.184,.125),(.213,.126),
                      (.223,.102),(.146,.076)],16)
            else:
                for j in range(3):
                    box(("mat","wine","pine")[j],(.105,.044+j*.066,-.551),
                        (.233,.064,.167),.003,ry(j*.237))


def oriel(o,rise):
    """Canted bays stand on paired cast consoles at the ends of the long front."""
    w,h=o["width"],o["height"]
    y=o["at"][1]
    with local((o["u"],y,0)):
        group("Oriel")
        for s in SIDES:
            if o["floor"]=="one":
                section("cast",[(-.008,-.906),(.129,-.906),(.199,-.56),(.646,-.287),
                        (.674,-.129),(-.008,-.129)],(s*w*.278,0,0),.169,ry(-pi/2))
                ring("gilt",(s*w*.278,-.581,.177),X,.086,.014,15)
            # The adjacent storeys share a timber apron. It tapers to the sill above.
            box("cast",(s*w*.316,h*.5,.631),(.11,h+.17,.129),.006)
        for m,t,d,y1 in (("pine",.165,.792,-.083),("gilt",.026,.815,-.171),
                        ("cast",.109,.79,h+.047),("steel",.047,.828,h+.119)):
            box(m,(0,y1,d/2-.09),(w+.103,t,d),.005)
        solid("glass",(0,h/2,-.151),(w,h,.038))
        solid("wood",(0,h*.5,.292),(w,h,.606))
        for j in (0,-1,1):
            a=atan2(.626,.183*w)
            u=0 if not j else j*w*.4085
            depth=.626 if not j else .313
            width=w*.634 if not j else hypot(.626,.183*w)
            with local((u,0,depth),ry(j*a)):
                glass(0,h/2,0,width,h,False)
                group("Oriel")
                for v in (-.044,.446,.933):
                    box("pine",(0,h*v+.081,.026),(width,.071,.088),.002)
                for k in (0,1) if not j else (1,):
                    box("cream",((k-.5)*width*.445 if not j else 0,h/2,.024),(.034,h,.062),.002)
                for side in SIDES:
                    box("pine",(side*width*.5,h/2,.021),(.081,h,.122),.004)
                box("gilt",(0,h-.227,.026),(width,.031,.038),.003)
        group("Tenancy")
        box("mat",(0,h/2,-1.15),(w+.047,h+.124,.04))
        group("Shade")
        drape((0,h+.03,-.096),w*.86,h+.037,.74 if o["u"]<0 else .38)
        group("Oriel")
        for i in range(4):
            box(("wine","walnut","pine","umber")[i],(-.345,.046+.084*i,.315),
                (.397,.081,.282),.005,ry(i*.236))
        if o["floor"]=="one":
            for i in range(5):
                u=(i-2)*w*.18
                y=(rise+h)/2-.022
                apron=rise-h-.24
                box("pine",(u,y,.469),(w*.179,apron,.36),.009)
                box("walnut",(u,y,.655),(w*.159,apron-.072,.036),.004)
                box("pine",(u,y,.683),(w*.135,apron-.152,.04),.005)


def wall(p,run):
    level=next(f for f in p["floors"] if f["id"]==run["floor"])
    bottom=level["y"]
    top=bottom+level["height"]
    court=p["lease"]["pattern"]=="court"
    def piece(left,right,low,high):
        if min(right-left,high-low)<.0001:
            return
        group("Shell")
        x,y,a,b=(left+right)/2,(high+low)/2,right-left,high-low
        stock("brick",(x,y,-.15),(a,b,.30),collision="concrete")
        if court and bottom and run["face"]!="rear":
            group("Render")
            stock("stucco",(x,y,.009),(a,b,.021))
    with local((run["x"],0,run["z"]),ry(ANGLES[run["face"]])):
        left=-run["span"]/2
        cuts=sorted((o for o in p["openings"] if o["run"]==run["id"]),key=lambda q:q["u"])
        for o in cuts:
            w,h=o["width"],o["height"]
            y=o["at"][1]
            a,b=o["u"]-w*.5,o["u"]+w*.5
            piece(left,a,bottom,top)
            piece(a,b,bottom,y)
            piece(a,b,y+h,top)
            left=b
            if o["kind"]=="door":
                door(o,p)
            elif o["id"].endswith("_oriel"):
                oriel(o,level["height"])
            elif o["wall"]=="front" and any(abs(e["axis"]-o["u"])<.01 for e in p["lease"]["entries"]):
                window(o,True)
            elif o["wall"]=="front" and (not court or not bottom):
                sash(dict(o,id=o["id"]+("_left" if o["u"]<0 else "_right")))
            else:
                window(o)
        piece(left,run["span"]/2,bottom,top)


def well(p):
    """Private switchback visible through the front windows. No traversable landing."""
    group("Well")
    height=sum(f["height"] for f in p["floors"])
    for edge in SIDES:
        box("plaster",(edge*1.612,height*.5,-3.66),(.081,height,6.85))
    box("plaster",(0,height*.5,-6.981),(3.229,height,.139))
    for idx,level in enumerate(p["floors"]):
        y=level["y"]
        h=level["height"]
        box("wood",(0,y-.102,-1.064),(3.211,.204,1.6))
        if idx==len(p["floors"])-1:
            break
        box("wood",(0,y+h*.5-.102,-5.915),(3.211,.204,1.78))
        for side in SIDES:
            with local((side*.834,y+(h*.5 if side>0 else 0),-5.054 if side>0 else -1.829),
                       ry(pi if side>0 else 0)):
                for j in range(11):
                    z=-(j+.5)*.293
                    k=(j+1)*h/22
                    box("walnut",(0,k-.091,z),(1.396,.182,.30),.003)
                    box("cream",(.668,k+.36,z),(.021,.889,.021),.002)
                for x in (-.69,.69):
                    beam("cream",(x,-.15,-.019),(x,h*.5-.15,-3.221),.066,.221)
                rod("walnut",(.668,.839,0),(.668,.839+h*.5,-3.221),.038,14)
                for z,k in ((0,0),(-3.223,h/2)):
                    box("cream",(.668,k+.427,z),(.094,.977,.094),.005)
                    lathe("walnut",(.668,k+.912,z),Y,[(0,.067),(.025,.067),(.053,.034),
                          (.088,.048),(.124,.019)],10)


def stoop(e):
    count=e["steps"]
    rise=e["drop"]/count
    end=1.031+(count-1)*.292
    group("Grade")
    for j in range(count):
        z,length=(.5155,1.031) if not j else (1.031+(j-.5)*.292,.292)
        y=-j*rise
        deep=e["drop"]+.216+y
        stock("umber_stone",(0,y-deep/2-.041,z),(2.297,deep-.082,length),collision="concrete")
        stock("granite",(0,y-.041,z+.009),(2.336,.082,length+.028),.006,collision="concrete")
        for k in range(3):
            box("cast",(0,y+.001,z+length/2-.021-k*.018),(1.892,.004,.008),.001)
    box("mat",(0,.018,.582),(1.339,.026,.632),.006)
    for s in SIDES:
        box("ochre",(0,.032,.582+.273*s),(1.251,.003,.008))
        x=1.073*s
        z0=.924
        z1=end-.103
        d=rise*(count-1)
        for z,h in ((.163,0),(z0,0),(z1,-d)):
            lathe("cast",(x,h,z),Y,[(0,.072),(.053,.072),(.094,.043),(.871,.027),
                  (.903,.044),(.944,.032),(.988,.059),(1.027,.046),(1.052,.016)],14)
            ring("gilt",(x,h+.815,z),Y,.029,.004,15)
        for k in range(1,2*count-2):
            t=k/(2*count-2)
            z=z0+(z1-z0)*t
            rod("cast",(x,.158-d*t,z),(x,.953-d*t,z),.011,8)
        for j in range(5):
            box("cast",(x,.513,.242+j*.142),(.024,.791,.024),.002)
        for y,r,m in ((.938,.028,"walnut"),(.147,.014,"cast")):
            bend(m,[(x,y,.09),(x,y,z0),(x,y-d,z1),(x,y-d-.132,z1)],r,.044,12)
        solid("metal",(x,.491,.489),(.074,.959,.955))
        solid("metal",(x,.491-d/2,(z0+z1)/2),(.075,.811,hypot(d,z1-z0)),rx(atan2(d,z1-z0)))
    group("Porch")
    for s in SIDES:
        for a,b in [((s*1.092,2.697,.055),(s*1.092,3.165,.717)),
                    ((s*1.092,3.162,.015),(s*1.092,3.162,.813))]:
            rod("cast",a,b,.026,10)
    box("cast",(0,3.187,.419),(2.453,.088,.878),.008,rx(.035))
    box("gilt",(0,3.179,.86),(2.46,.037,.024),.003)
    for s in SIDES:
        beam("pine",(0,3.575,.818),(s*1.263,3.207,.818),.097,.163)
        beam("steel",(0,3.589,.41),(s*1.266,3.222,.41),.044,.941)
    part("pine",[(-1.192,3.211,.815),(1.192,3.211,.815),(0,3.566,.815)],[(0,1,2)])
    ring("gilt",(0,3.358,.829),Z,.089,.011,22)
    rod("cast",(0,3.17,.421),(0,3.028,.421),.039,12)
    lathe("opal",(0,2.837,.421),Y,[(0,.046),(.033,.093),(.082,.117),(.138,.104),(.203,.047)],20)


def veranda(p,h):
    """Gallery bents sit on independent granite shoes. Rain drains at the outer edge."""
    group("Gallery")
    width=p["width"]/2
    rev=p["lease"]["bents"]
    start,end=rev[0],rev[-1]
    length=end-start
    with local((width,0,0),ry(pi/2)):
        for x in rev:
            stock("granite",(x,-.278,1.42),(.347,.921,.339),.012,collision="concrete")
            stock("pine",(x,(h-.254)/2,1.42),(.106,h-.254,.106),.005,collision="metal")
            for y in (.184,.376):
                box("cast",(x,y,1.42),(.177,.113,.177),.004)
            for floor in p["floors"]:
                y=floor["y"]+floor["height"]-3.287
                beam("cast",(x,y+2.416,1.42),(x,y+3.063,.687),.061,.102)
                box("cast",(x,y+3.046,.762),(.114,.111,1.534),.004)
                for k in SIDES:
                    if x==rev[0] and k<0 or x==rev[-1] and k>0:
                        continue
                    beam("pine",(x,y+2.538,1.42),(x+k*.622,y+3.098,1.42),.049,.085)
                box("gilt",(x,y+2.514,1.42),(.115,.045,.116),.002)
                box("cast",(x,y+2.974,1.42),(.156,.114,.156),.004)
        mid=(start+end)*.5
        for i,floor in enumerate(p["floors"]):
            y=floor["y"]
            stock("wood",(mid,y-.071,.744),(length+.094,.142,1.486),.004,collision="wood")
            for j in range(10):
                box("walnut",(mid,y+.003,.079+.145*j),(length+.096,.011,.14),.001)
            for u in (y-.127,y+floor["height"]-.226):
                box("pine",(mid,u,1.465),(length+.194,.229,.154),.005)
                box("cream",(mid,u-.061,1.551),(length+.184,.021,.021),.002)
            for k,x in enumerate(rev):
                if k:
                    a=rev[k-1]
                    if i or k!=1:
                        with local(((x+a)/2,y,1.417)):
                            balustrade(x-a)
                if i and x in (rev[0],rev[-1]):
                    with local((x,y,.708),ry(pi/2)):
                        balustrade(1.416)
        # A fixed security grille closes the street-level walkway at the first bent.
        with local(((rev[0]+rev[1])/2,0,1.421)):
            width=rev[1]-rev[0]
            solid("metal",(0,.946,0),(width,1.892,.051))
            for j in range(3):
                box("cast",(0,.083+j*.887,0),(width,.059,.063),.003)
            for j in range(1,26):
                x=width*(j/26-.5)
                rod("cast",(x,.064,0),(x,1.968,0),.013,8)
        for x in (start,end):
            with local((x,0,.704),ry(pi/2)):
                balustrade(1.408)
        box("roof",(mid,h-.284,.797),(length+.221,.085,1.664),.009,rx(.078))
        box("steel",(mid,h-.372,1.632),(length+.239,.122,.137),.009)
        bend("cast",[(end,h-.337,1.681),(end,h-.712,1.681),(end,h-.839,1.531),
                     (end,.221,1.531),(end,.077,1.819)],.049,.086,12)


def balustrade(width):
    solid("metal",(0,.536,0),(width,.972,.074))
    for y,m in ((.109,"pine"),(.779,"pine"),(.981,"walnut")):
        box(m,(0,y,0),(width,.061 if y>.96 else .029,.067),.006)
    n=round(width/.167)
    for j in range(n):
        x=(j+.5)*width/n-width/2
        box("cream",(x,.54,0),(.021,.85,.021),.002)
        if j%2:
            ring("gilt",(x,.876,0),Z,.081,.007,11)


def foundation(p):
    w,d=p["width"]*.5,p["depth"]
    deep=p["lease"]["foundation"]
    group("Grade")
    stock("umber_stone",(0,-deep/2,-d/2),(w*2,deep,d),collision="concrete")
    for face,width in (("front",w*2),("east",d),("west",d)):
        if face in p["party"]:
            continue
        with local((0,0,0) if face=="front" else (w if face=="east" else -w,0,-d/2),ry(ANGLES[face])):
            box("granite",(0,-.074,.066),(width+.082,.143,.176),.006)
            for j in range(round(deep/.306)):
                l=-width/2
                for k in range(int(width/.842)+2):
                    r=min(width/2,l+(.464 if j%2 and k==0 else .842))
                    if r-l>.045:
                        box("umber_stone",((r+l)/2,-.307-j*.306,.02+.007*cos(j+1.61*k)),
                            (r-l-.006,.297,.095),.009)
                    l=r
    if p["lease"]["pattern"]=="court":
        for x in (-11.344,-9.514,-3.149,-1.194,1.753,3.441):
            z=.119
            stock("cast",(x,-.787,z),(.995,.598,.128),.006,collision="metal")
            box("soot",(x,-.787,z+.071),(.923,.516,.015),.002)
            for j in range(10):
                box("steel",(x,-.991+j*.043,z+.099),(.873,.029,.065),.002,rx(.411))
            for s in SIDES:
                rod("cast",(x+s*.213,-1.054,.256),(x+s*.213,-.51,.256),.018,10)


def trim(p,h):
    w=p["width"]*.5
    court=p["lease"]["pattern"]=="court"
    group("Cornice")
    for z,b,y,m in ((.104,.154,-.331,"granite"),(.241,.091,-.252,"cast"),
                    (.307,.071,-.181,"pine"),(.421,.133,.125,"pine"),
                    (.464,.062,.211,"gilt"),(.495,.051,.259,"steel")):
        box(m,(0,h+y,z/2),(w*2+.087,b,z),.004)
    for j in range(int(2*w/.26)):
        x=(j+.5)*2*w/int(2*w/.26)-w
        box("cast",(x,h-.034,.179),(.104,.234,.366),.005)
        box("cream",(x,h-.128,.282),(.142,.041,.199),.002)
    for floor in p["floors"][1:2 if court else None]:
        y=floor["y"]
        box("granite",(0,y-.177,.075),(w*2+.124,.198,.181),.006)
        box("cast",(0,y-.052,.121),(w*2+.197,.056,.283),.004)
    for s in SIDES:
        x=s*(w-.339)
        rod("pine",(x,-.041,.177),(x,h-.28,.177),.063,12)
        for k in range(int(h/1.46)):
            y=k*1.46+.419
            box("cast",(x,y,.073),(.204,.055,.143),.004)
            ring("steel",(x,y,.177),Y,.066,.008,13)
        box("pine",(x,h-.412,.159),(.241,.257,.198),.013)
        bend("pine",[(x,.371,.177),(x,.089,.177),(x,-.194,.377)],.064,.112,12)
    # Local service conduit and lockable meter with an embossed unit number.
    with local((-w,0,-p["depth"]*.5),ry(-pi/2)):
        group("Service")
        for s in SIDES:
            u=s*(1.284 if not court else 1.207)
            box("cast",(u,.811,.144),(.614,.806,.231),.016)
            box("pine",(u,.817,.273),(.559,.736,.043),.004)
            rod("steel",(u,1.018,.282),(u,1.018,.364),.129,20)
            rod("cream",(u,1.018,.356),(u,1.018,.369),.097,16)
            print_ink("cast",str(1274+s*13),(u,1.018,.372),.115,.029,"Sans",.001)
            bend("cast",[(u,.44,.148),(u,-.056,.148),(u,-.377,.108),(u,-1.64,.108)],.031,.127)
            bend("steel",[(u,1.204,.148),(u,2.617,.148),(0,2.617,.148)],.025,.13)
            solid("metal",(u,.815,.159),(.617,.81,.417))
        for y in (2.642,h-.375):
            box("cast",(0,y,.081),(.287,.136,.182),.004)
        bend("steel",[(0,2.642,.147),(0,h-.354,.147),(0,h-.354,-.251)],.029,.131)


def build(p):
    if p["archetype"]!="walkup/1" or p["access"]!="inaccessible":
        raise ValueError("closed walk-up design required")
    foundation(p)
    for r in p["walls"]:
        if r["id"]==r["floor"]+"_"+r["face"]:
            wall(p,r)
    for e in p["lease"]["entries"]:
        with local((e["axis"],0,0)):
            stoop(e)
            well(p)
    h=sum(l["height"] for l in p["floors"])
    if p["lease"]["pattern"]=="veranda":
        veranda(p,h)
    flat_roof(p)
    trim(p,h)
