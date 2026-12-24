"""Ashby Outfitters. The canoe hangs from two webbing slings in the high shop."""
from math import cos, pi, radians, sin, tau
from city_build import (X, Y, Z, beam, bend, box, group, lathe, lettering, local, part,
                        ring, rod, rx, ry, rz, section, solid, stock, doorway, apron, flat_roof)
from forms import sweep
from trade_interiors import flight, paperwork, parts_case, wash_stand
from lunch_build import elevation, glass
from lunch_furnish_build import wc
from counter_build import plaque


def decks(p):
    w,d = p["width"]/2,p["depth"]
    left,end,right,_ = p["stairs"][0]["rect"]
    group("Shell")
    stock("brick",(0,-.484,-d/2),(2*w,.943,d),collision="concrete")
    stock("wood",(0,-.006,-d/2),(2*w-.061,.014,d-.061))
    group("Interiors")
    stock("tile",(2.6,3.751,-5.948),(3.398,.009,3.242))
    for i,row in enumerate(p["floors"]):
        y=row["y"]+row["height"]
        slabs=[(-w+.11,w-.11,-d+.09,-.102)]
        if not i:
            slabs=[(-w+.11,right,-d+.09,end),(right,w-.11,-d+.09,-.102)]
        for l,r,b,a in slabs:
            x,z=(l+r)/2,(b+a)/2
            group("Shell")
            stock("plaster",(x,y-.156,z),(r-l,.288,a-b),collision="concrete")
            stock("wood",(x,y-.006,z),(r-l,.012,a-b))
    group("Interiors")
    box("walnut",((left+right)/2,3.597,end-.033),(right-left,.327,.102),.006)
    box("walnut",(right,3.593,(end-.3)/2),(.074,.332,-end-.3),.004)
    for z in (-.47,-2.116,-3.78,-5.537,-7.236,-9.486,-11.316):
        l=-2.66 if z>-8 else -4.30
        stock("walnut",((l+4.3)/2,3.379,z),(4.3-l,.143,.138),.005)
        for u in (l+.058,4.242):
            box("cast",(u,3.358,z),(.093,.183,.174),.005)
            for s in (-1,1):
                rod("steel",(u,3.345,z+s*.086),(u,3.345,z+s*.099),.016,6)


def window(o):
    u,b,w,h = o["u"],o["at"][1],o["width"],o["height"]
    glass(u,b,w,h,.30)
    with local((u,0,0)):
        group("Showcase")
        for s in (-1,1):
            x=s*(w/2-.028)
            box("walnut",(x,b+h/2,-.133),(.061,h,.359),.005)
            box("gilt",(x,b+h/2,.054),(.014,h,.018),.003)
            box("pine",(0,b+(s+1)*h/2,-.117),(w+.046,.072,.376),.005)
        box("pine",(0,.281,.034),(w+.074,.54,.088),.005)
        n=round(w/.682)
        for i in range(n):
            x=(i+.5-n/2)*w/n
            box("cast",(x,.276,.091),(w/n-.076,.343,.043),.006)
            box("pine",(x,.276,.122),(w/n-.132,.287,.046),.007)
            for s in (-1,1):
                rod("gilt",(x+s*(w/n/2-.101),.391,.141),(x+s*(w/n/2-.101),.391,.154),.008,6)
        box("granite",(0,.051,.053),(w+.088,.102,.228),.006)
        box("granite",(0,.537,.076),(w+.142,.071,.254),.009,rx(.061))
        box("pine",(0,2.41,-.102),(w,.087,.293),.006)
        for i in range(n*2):
            x=(i+.5-n)*w/(n*2)
            for s in (-1,1):
                rod("gilt",(x,2.454,-.104),(x+s*w/(n*4),2.671,-.104),.009,7)
                rod("gilt",(x,2.896,-.104),(x+s*w/(n*4),2.671,-.104),.009,7)
            ring("gilt",(x,2.671,-.098),Z,.08,.008,14)
        text={"tackle":"ROD  REPAIRS","hall_light":"LOFT","paddles":"FLIES"}
        lettering("gilt",text[o["id"]],(0,2.084,-.128),w*.672,.156,"Serif",.003)
        for s in (-1,1):
            box("gilt",(0,2.084+s*.151,-.127),(w*.8,.009,.005),.001)


def front(p):
    def panel(l,r,b,h):
        if min(r-l,h-b)<.001:
            return
        x,y=(l+r)/2,(b+h)/2
        group("Shell")
        stock("brick",(x,y,-.15),(r-l,h-b,.30),collision="concrete")
        group("Showcase")
        stock("pine",(x,y,.016),(r-l,h-b,.032))
        stock("wash",(x,y,-.306),(r-l,h-b,.012))
    cursor=-p["width"]/2
    for o in sorted((o for o in p["openings"] if o["run"]=="street_front"),key=lambda q:q["u"]):
        jamb=.052 if o["kind"]=="passage" else 0
        x,y,w,h=o["u"],o["at"][1],o["width"],o["height"]
        a,b=x-w/2-jamb,x+w/2+jamb
        panel(cursor,a,0,3.75)
        panel(a,b,0,y)
        panel(a,b,y+h+jamb,3.75)
        if jamb:
            doorway(o,.30)
            box("cast",(x,2.621,.115),(1.729,.217,.074),.009)
            lettering("cream","1821   EAST   MAIN",(x,2.624,.156),1.229,.127,"Sans",.007)
        else:
            window(o)
        cursor=b
    panel(cursor,p["width"]/2,0,3.75)
    group("Shop")
    for u,w in ((-4.388,.318),(-2.744,.316),(.327,.129),(2.25,.138),(4.378,.304)):
        box("pine",(u,1.497,.074),(w,2.994,.094),.007)
        for s in (-1,1):
            box("gilt",(u+s*.366*w,1.623,.122),(.012,2.532,.019),.003)
        for y,h,d,mat in ((.078,.156,.261,"granite"),(.217,.123,.222,"cast"),
                          (.356,.159,.209,"pine"),(.452,.046,.228,"gilt"),
                          (2.787,.053,.203,"gilt"),(2.891,.16,.251,"cast")):
            box(mat,(u,y,.095),(w+.065,h,d),.005)
    for y,h,d,mat in ((2.987,.087,.314,"walnut"),(3.287,.529,.174,"pine"),
                      (3.562,.075,.287,"gilt"),(3.641,.094,.388,"walnut"),(3.708,.062,.421,"steel")):
        stock(mat,(0,y,d/2-.026),(9.193,h,d),.004)
    lettering("cream","ASHBY   OUTFITTERS",(0,3.283,.176),6.065,.344,"Serif",.043)
    for s in (-1,1):
        with local((s*3.782,3.276,.183),ry(0 if s<0 else pi)):
            fish()
        bend("cast",[(s*2.083,3.679,.242),(s*2.083,3.911,.762),
                     (s*2.083,3.785,.842)],.023,.075)
        lathe("cast",(s*2.083,3.666,.842),Y,[(0,.188),(.024,.195),(.093,.062),(.13,.047)],20)
        rod("opal",(s*2.083,3.661,.842),(s*2.083,3.676,.842),.151,20)
    for y,h,d,mat in ((6.936,.136,.094,"redstone"),(7.147,.287,.182,"brick"),
                      (7.315,.095,.276,"granite"),(7.428,.119,.344,"pine"),
                      (7.507,.038,.367,"gilt"),(7.555,.063,.401,"steel")):
        stock(mat,(0,y,d/2-.012),(9.183,h,d),.006)
    for i in range(-14,15):
        box("granite",(i*.311,7.168,.113),(.112,.21,.223),.006)
    # West return faces a clear lot. Remnants survive under the cornice.
    with local((-4.602,0,-4.504),ry(-pi/2)):
        stock("granite",(-1.727,3.934,.041),(12.48,.132,.139),.007)
        stock("pine",(0,2.363,.014),(8.397,1.683,.036),.004)
        lettering("linen","CANOE   HIRE",(0,2.679,.042),7.554,.762,"Serif",.012)
        lettering("ochre","SHUTTLE    AT    THE    LANDING",(0,1.89,.043),6.605,.273,"Sans",.012)
        for i in range(63):
            x=3.927*sin(i*7.312)
            stock("redstone" if i%2 else "umber",(x,2.36+.737*sin(i*17.419),.053),
                  (.063+.052*cos(i*.384),.019+.013*sin(i*8.4),.009))


def fish():
    section("gilt",[(-.498,-.119),(-.313,-.052),(-.199,-.11),(.137,-.141),
            (.324,-.106),(.426,-.055),(.522,.013),(.408,.093),(.255,.11),
            (.099,.135),(-.033,.201),(-.113,.106),(-.315,.045),(-.485,.158),
            (-.436,.011)],(0,0,0),.043)
    for s in (-1,1):
        rod("cast",(.374,.039,s*.021),(.374,.039,s*.032),.024,14)
        sweep("pine",[(.31-.061*cos(i*pi/10),.1*sin(i*pi/10) -.003,s*.024)
                      for i in range(-5,6)],.01,6)
        for j in range(3):
            for i in range(6-j):
                rod("umber",(.178-i*.071,.086-j*.042,s*.018),(.178-i*.071,.086-j*.042,s*.029),.011,7)


def boat():
    # Successive transverse stations follow the keel rocker. A sheer strake
    # caps the planking. The two ash seats and yoke tie both sides together.
    group("Tackle")
    def hull(t,a):
        # t = length from stern to bow, a = transverse angle from the keel
        x=2.389*t
        y=.268*abs(t)**3+.446*(1-cos(a))
        z=.46*(1-abs(t)**2.12)*sin(a)
        return x,y,z
    for s in (-1,1):
        for j in range(11):
            a,b=s*j*pi/22,s*(j+1)*pi/22
            mat="gilt" if j==8 else ("pine" if 4<j<10 else "walnut")
            verts=[hull(i/22,c) for i in range(-22,23) for c in (a,b)]
            faces=[(2*i,2*i+1,2*i+3,2*i+2)[::-s] for i in range(44)]
            uv=[[(verts[k][0],.071*(j+k%2)) for k in face] for face in faces]
            part(mat,verts,faces,uv)
            if j in (2,5,8,9,10):
                sweep("walnut" if j!=8 else "cream",[hull(i/22,b) for i in range(-22,23)],
                      .023 if j==10 else .006,8)
        for i in range(-17,18,2):
            x,y,z=hull(i/22,s*pi/2)
            rod("gilt",(x,y+.02,z),(x,y+.026,z),.009,7)
        x,y,z=hull(s*.402,pi/2)
        for v in (-1,1):
            box("walnut",(x+v*.166,y-.089,0),(.043,.047,z*1.944),.006)
        box("linen",(x,y-.092,0),(.303,.017,.562),.004)
        for j in range(-6,7):
            box("ochre",(x,y-.081,j*.041),(.311,.005,.009),.001)
        sweep("walnut",[(s*2.39,.266+.446*(1-cos(i*pi/22)),0) for i in range(12)],.022,10)
        # Two band slings, clevis eyes and struts tied into the deck overhead.
        u=.549*s
        path=[hull(u,i*pi/32) for i in range(-16,17)]
        x=path[0][0]
        for v in (-1,1):
            sweep("ochre",[(x+v*.011,y-.018,z*1.053) for _,y,z in path],.015,7)
            z=v*.376
            rod("cast",(x,.472,z),(x,.71,z),.017,10)
            ring("gilt",(x,.739,z),Z,.049,.013,14)
            rod("steel",(x,.784,z),(x,.983,z),.013,10)
            box("cast",(x,.993,z),(.197,.047,.163),.006)
    box("walnut",(0,.417,0),(.086,.058,.862),.007)
    for i in range(-9,10):
        t=i*.099
        sweep("walnut",[hull(t,j*pi/24) for j in range(-12,13)],.012,6)
    for i in range(-2,3):
        t=i*.4
        solid("wood",(2.39*t,.23+.268*abs(t)**3,0),(.958,.471,.92*(1-t*t)))


def paddle():
    # Glued cedar blade, laminated center strip, ferrule and palm grip.
    p=[(-.012,0),(-.073,.009),(-.102,.045),(-.115,.126),(-.094,.478),(-.071,.523),
       (-.027,.595),(-.022,.673)]
    section("walnut",p+[(-x,y) for x,y in p[::-1]],(0,0,0),.036)
    for s in (-1,1):
        box("ochre",(0,.325,s*.019),(.024,.634,.006),.002)
        for j in range(3):
            x=.032+j*.017
            box("cream",(s*x,.233,.02),(.009,.309,.005),.001)
    lathe("walnut",(0,.538,0),Y,[(0,.017),(.114,.025),(.906,.019),(.929,.036),
          (.957,.041),(.984,.046)],16)
    rod("gilt",(0,.663,0),(0,.702,0),.027)
    lathe("pine",(-.076,1.526,0),X,[(0,.017),(.014,.035),(.073,.039),(.137,.034),(.15,.014)],16)


def reel():
    rod("cast",(0,.011,0),(0,.105,0),.017,12)
    rod("gilt",(0,.126,-.047),(0,.126,.048),.087,22)
    for s in (-1,1):
        ring("cast",(0,.126,s*.048),Z,.087,.009,22)
        for i in range(9):
            x=.062*cos(i*tau/9)
            y=.126+.062*sin(i*tau/9)
            rod("umber",(x,y,s*.047),(x,y,s*.052),.013,9)
    rod("cast",(0,.126,.034),(0,.126,.084),.016)
    rod("steel",(0,.126,.079),(.069,.126,.079),.009)
    rod("walnut",(.069,.126,.078),(.069,.126,.124),.011)


def fly_case():
    group("Tackle")
    box("walnut",(0,.419,0),(1.77,.838,.784),.011)
    for s in (-1,1):
        box("pine",(0,.078,0),(1.781,.156,.809),.007)
        box("pine",(0,.836,0),(1.783,.056,.811),.008)
        box("gilt",(0,.873,0),(1.764,.018,.789),.004)
        box("mat",(0,.882,0),(1.724,.009,.739),.004)
        for i in range(-1,2):
            for j in range(3):
                x,y=i*.553,.268+.199*j
                box("umber",(x,y,s*.397),(.536,.187,.022),.005)
                box("walnut",(x,y,s*.409),(.478,.138,.016),.005)
                if s>0:
                    plaque(x,y+.022,.419,.122,.053)
                    lathe("gilt",(x,y-.031,.417),Z,[(0,.026),(.017,.014),(.037,.021)],10)
        for end in (-1,1):
            rod("gilt",(s*.856,.863,end*.372),(s*.856,1.307,end*.372),.019)
        rod("gilt",(s*.856,1.307,-.373),(s*.856,1.307,.373),.018)
        rod("gilt",(-.856,1.307,s*.373),(.856,1.307,s*.373),.018)
        group("Glazing")
        for pts in ([(-.856,.878,s*.373),(.856,.878,s*.373),(.856,1.307,s*.373),(-.856,1.307,s*.373)],
                    [(s*.856,.878,-.373),(s*.856,.878,.373),(s*.856,1.307,.373),(s*.856,1.307,-.373)]):
            part("glass",pts,[(0,1,2,3)])
        group("Tackle")
    group("Glazing")
    part("glass",[(-.856,1.307,-.373),(-.856,1.307,.373),(.856,1.307,.373),(.856,1.307,-.373)],[(0,1,2,3)])
    group("Tackle")
    for i in range(4):
        x=-.606+i*.394
        box("walnut",(x,.933,-.086),(.332,.097,.385),.007)
        box("linen",(x,.989,-.086),(.319,.015,.351),.003)
        with local((x,.985,-.12),ry((i-1)*.36)):
            reel()
        box("cream",(x,.894,.267),(.284,.014,.097),.002)
        for j in range(3):
            u=x+(j-1)*.079
            bend("steel",[(u-.023,.9035,.288),(u+.028,.9035,.288),(u+.028,.9035,.261)],.003,.011,7)
            for s in (-1,1):
                rod("wine" if i%2 else "ochre",(u,.9085,.289),(u-.026,.9275,.289+s*.022),.008,7,.002)
    lettering("cream","TACKLE",(0,.489,-.427),.583,.104,"Serif",.004,ry(pi))


def tying_station():
    """Pedestal fly vise, spool pegs, fine tackle, binding thread and a sample hook."""
    group("Tackle")
    box("cast",(-.328,.018,.149),(.319,.036,.216),.013)
    for s in (-1,1):
        for t in (-1,1):
            x,z=-.328+s*.116,.149+t*.074
            rod("steel",(x,.036,z),(x,.042,z),.009,8)
    lathe("steel",(-.422,.036,.149),Y,[(0,.044),(.027,.041),(.047,.029),
          (.06,.015),(.254,.015),(.261,.023),(.307,.021)],22)
    rod("cast",(-.449,.317,.149),(-.318,.317,.149),.024,20)
    for sign in (-1,1):
        z=.149+sign*.018
        rod("steel",(-.337,.317,z),(-.206,.387,.149+sign*.008),.016,15,.007)
        rod("gilt",(-.407,.301,z),(-.407,.301,z+sign*.017),.018,16)
    bend("cast",[(-.151,.39,.149),(-.216,.39,.149),(-.213,.359,.149),
                 (-.19,.358,.149)],.003,.014,7)
    rod("wine",(-.185,.39,.149),(-.153,.39,.149),.01,16,.006)
    for j in range(9):
        rod("ochre" if j%2 else "cream",(-.178,.396,.149),
            (-.236+.024*sin(j),.43+.017*cos(3*j),.149+.019*cos(j)),.003,6,.0006)
    box("walnut",(.088,.016,-.185),(.846,.032,.176),.005)
    for i,color in enumerate(("wine","pine","ochre","linen","cast","wine")):
        x=-.246+i*.134
        h=.112+.026*sin(i*4)
        rod("gilt",(x,.03,-.182),(x,.198,-.182),.008)
        lathe("cream",(x,.032,-.182),Y,[(0,.052),(.012,.052),(.012,.021),(h,.021),
              (h,.053),(h+.013,.053)],20)
        rod(color,(x,.044,-.182),(x,h+.032,-.182),.044,24)
        for u in (.03,.043,.069):
            ring(color,(x,u+.032,-.182),Y,.044,.0019,18)
    box("walnut",(.226,.021,.121),(.357,.042,.201),.004)
    for i in range(3):
        x=.116+.112*i
        box("cream",(x,.043,.124),(.101,.009,.181),.002)
        for j in range(3):
            z=.071+j*.053
            bend("steel",[(x+.024,.052,z),(x-.027,.052,z),(x-.027,.052,z+.021)],.002,.009,6)
            rod("ochre" if i%2 else "wine",(x+.013,.055,z),(x-.018,.058,z),.008,8,.005)


def displays(p):
    bench=next(f for f in p["fixtures"] if f["id"]=="tying")
    x,y,z=bench["at"]
    with local((x,y+bench["size"][1],z),ry(radians(bench["yaw"]))):
        tying_station()
    for f in p["fixtures"]:
        if f["asset"].startswith("joinery/"):
            with local(f["at"],ry(radians(f["yaw"]))):
                {"fly_box":fly_case,"sample":boat,"wc":lambda:wc(0),"basin":lambda:wash_stand(0)}[f["id"]]()
    with local((-.317,0,-7.764)):
        parts_case(("LINES","REELS","HOOKS","GUIDES"))
        # Restored spools from the tackle counter. The loop handles sit clear of the shelves.
        for j in (-4,-3,-2,1,2,3):
            with local((.256*j,1.757,.011),ry(.327*sin(j))):
                rod("gilt",(0,0,0),(0,.038,0),.076,18)
                lathe("pine",(0,.038,0),Y,[(0,.103),(.026,.102),(.026,.069),
                    (.152,.069),(.152,.102),(.176,.101)],20)
                rod("ochre" if j%2 else "linen",(0,.064,0),(0,.19,0),.087,22)
                rod("steel",(0,.214,0),(0,.226,0),.016,8)
    group("Tackle")
    # West retail wall carries full-height paddles clear of the vestibule.
    with local((-2.538,0,-3.244),ry(pi/2)):
        for h in (.539,1.612):
            box("pine",(0,h,-.062),(1.836,.083,.131),.006)
            box("walnut",(0,h,.062),(1.836,.039,.024),.004)
            for i in (-.899,-.539,-.179,.181,.541,.901):
                rod("gilt",(i,h,-.069),(i,h,.079),.009,8)
        box("walnut",(0,.263,0),(1.809,.052,.162),.007)
        for i in range(-2,3):
            with local((i*.359,.288,.021),ry(.274*sin(i+2))):
                paddle()
        box("pine",(0,2.169,-.086),(1.749,.334,.081),.006)
        lettering("linen","JAMES  RIVER",(0,2.168,-.038),1.493,.197,"Serif",.008)
        solid("wood",(0,1.008,0),(1.83,1.638,.158))
    with local((-2.181,4.65,-2.793),ry(pi/2)):
        with local((.783,.042,.132),rz(pi/2)):
            paddle()
        for u in (-.369,.504):
            box("umber",(u,.01,.142),(.102,.021,.257),.003)
    # Meter, return valve, standoff clamps and disconnected steam line.
    with local((-.164,0,-p["depth"]),ry(pi)):
        group("Utility")
        box("cast",(0,1.097,.144),(.544,.801,.269),.015)
        for s in (-1,1):
            x=s*.139
            rod("steel",(x,-.369,.145),(x,.748,.145),.035,14)
            rod("steel",(x,1.227,.258),(x,1.227,.316),.103,24)
            rod("linen",(x,1.227,.316),(x,1.227,.328),.084,24)
            rod("cast",(x,1.227,.328),(x+s*.052,1.274,.331),.005)
            box("steel",(x,1.029,.287),(.138,.043,.019),.004)
        bend("cast",[(.146,1.486,.146),(.146,3.307,.146),(3.658,3.307,.146),
                     (3.658,-.49,.146)],.038,.172,12)
        for j in range(7):
            u=.217+.537*j
            ring("steel",(u,3.307,.146),X,.041,.009,10)
            rod("steel",(u,3.307,0),(u,3.307,.146),.013)
        ring("wine",(3.658,1.046,.309),Z,.113,.012,22)
        rod("cast",(3.658,1.046,.146),(3.658,1.046,.337),.019)
        for i in range(5):
            rod("wine",(3.658,1.046,.309),(3.658+.113*sin(i*1.257),1.046+.113*cos(i*1.257),.309),.008)
        solid("metal",(0,.813,.151),(.546,1.428,.301))
    # Rolled guides and tapered bamboo rods in the inside wall racks.
    for u,h,z,n in ((-.439,2.372,-8.006,2),(-2.597,5.441,-2.752,3)):
        with local((u,h,z),ry(pi/2 if n==3 else 0)):
            for v in (-.72,.62):
                box("walnut",(v,.2,.044),(.079,.609,.09),.006)
            for i in range(n):
                y=.18*i
                rod("ochre",(-.946,y,.127),(.968,y,.127),.012,10,.004)
                rod("walnut",(-.949,y,.127),(-.624,y,.127),.023)
                for j in range(6):
                    x=-.597+.296*j
                    rod("gilt",(x,y,.127),(x+.036,y,.127),.014,9)
                    ring("steel",(x+.018,y+.024,.127),X,.014,.004,9)
                for v in (-.72,.62):
                    rod("gilt",(v,y-.018,.062),(v,y-.018,.156),.009)
    group("Lighting")
    for x,z in ((1.28,0),(-4.60,-10.242)):
        with local((x,0,z),ry(0 if not z else -pi/2)):
            box("cast",(0,2.903,.227),(.284,.094,.517),.007)
            rod("opal",(0,2.779,.414),(0,2.897,.414),.111,20)
            ring("cast",(0,2.776,.414),Y,.108,.009,18)


def build(p):
    decks(p)
    front(p)
    for r in p["walls"]:
        if r["id"]!="street_front":
            elevation(p,r)
    flight(p)
    paperwork(p)
    flat_roof(p)
    for spec in p["aprons"]:
        apron(next(o for o in p["openings"] if o["id"]==spec["portal"]),spec)
    displays(p)
