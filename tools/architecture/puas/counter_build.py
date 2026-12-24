"""Blender hook for the Bell Bindery exterior and shallow display proxies."""
from math import atan2, cos, hypot, pi, sin, tau

from city_build import (ANGLES, V, X, Y, Z, beam, bend, box, group, lathe, lettering,
                        local, part, ring, rod, rx, ry, rz, sash, section, solid, stock)


def pane(x, y, z, width, height):
    group("Glazing")
    part("glass",[(x+a*width/2,y+b*height/2,z) for a,b in ((-1,-1),(1,-1),(1,1),(-1,1))],
         [(0,1,2,3)])
    solid("glass",(x,y,z),(width,height,.027))


def plaque(x, y, z, w, h, metal="gilt"):
    box(metal,(x,y,z),(w,h,.005),.002)
    for s in (-1,1):
        for t in (-1,1):
            rod("cast",(x+s*(w/2-.012),y+t*(h/2-.012),z),
                (x+s*(w/2-.012),y+t*(h/2-.012),z+.005),.003,8)


def book(material, breadth, height, depth, tooling):
    """A sewn account book, upright, rounded spine facing the street."""
    y = height/2
    box("linen",(0,y,-.012),(breadth-.012,height-.012,depth-.02),.003)
    for s in (-1,1):
        box(material,(s*(breadth-.006)/2,y,0),(.006,height,depth),.001)
    edge = depth/2-.012
    outline = [(.5*breadth*cos(i*pi/12),edge+.023*sin(i*pi/12)) for i in range(13)]
    section(material,outline,(0,y,0),height,rx(pi/2))
    if tooling:
        for band in (.09,.36,.74,.92):
            section("gilt",[(x*1.02,z+.001) for x,z in outline],
                    (0,height*band,0),.005,rx(pi/2))
        box("mat",(0,height*.632,edge+.022),(breadth*.62,height*.13,.004),.001)
        for i in (0,1):
            box("ochre",(0,height*(.612+i*.037),edge+.024),(breadth*.51,.003,.002),.0005)


def press():
    """Bench nipping press. Twin bridge studs, threaded ram and spoked handwheel."""
    for s in (-1,1):
        for t in (-1,1):
            lathe("cast",(.23*s,0,.169*t),Y,[(0,.041),(.021,.04),(.045,.026)],12)
        x = .248*s
        lathe("cast",(x,0,0),Y,[(.081,.049),(.151,.038),(.452,.031),
                               (.495,.042),(.526,.035),(.587,.025)],20)
        rod("gilt",(x,.58,0),(x,.605,0),.034,6)
        rod("steel",(x,.605,0),(x,.619,0),.019,16)
    for key,y,w,h,d in (("cast",.066,.61,.058,.443),("steel",.105,.498,.028,.423),
                        ("wine",.124,.412,.011,.316),("linen",.151,.393,.043,.295),
                        ("wine",.177,.412,.011,.316),("cast",.203,.412,.046,.369),
                        ("cast",.545,.589,.066,.104)):
        box(key,(0,y,0),(w,h,d),.009)
    for s in (-1,1):
        beam("cast",(0,.49,0),(.25*s,.527,0),.059,.083)
    lathe("cast",(0,0,0),Y,[(.219,.087),(.243,.071),(.267,.043),
                            (.291,.043),(.298,.024),(.766,.024)],20)
    lathe("cast",(0,0,0),Y,[(.463,.05),(.531,.068),(.596,.061),(.638,.04)],20)
    for i in range(22):
        if not 8 <= i < 17:
            ring("steel",(0,.314+.02*i,0),Y,.025,.004,16)
    ring("cast",(0,.747,0),Y,.224,.018,36)
    for i in range(5):
        a = i*tau/5
        rod("cast",(0,.747,0),(.219*cos(a),.747,.219*sin(a)),.012,10)
    rod("gilt",(0,.738,0),(0,.774,0),.037,12)
    lathe("walnut",(.218,.749,0),Y,[(0,.014),(.035,.009),(.099,.019),(.125,.013)],14)


def cabinet(w):
    # The street looks into a timber window box with a sliding rear panel.
    group("Display")
    box("walnut",(0,.7,-.655),(w+.14,.102,.982),.008)
    box("mat",(0,.757,-.655),(w,.012,.922),.003)
    box("wine",(0,1.96,-1.145),(w+.19,2.76,.067),.004)
    for s in (-1,1):
        box("walnut",(s*(w/2+.03),1.96,-.637),(.06,2.76,1.05),.004)
        box("mat",(s*w*.249,1.62,-1.094),(w*.462,1.563,.045),.003)
        box("walnut",(s*.047,1.62,-1.055),(.021,.218,.035),.003)
    box("linen",(0,2.86,-.34),(w+.022,.851,.011),.002)
    rod("walnut",(-w/2,2.434,-.335),(w/2,2.434,-.335),.016)
    box("walnut",(0,3.262,-.65),(w+.11,.076,1.025),.004)
    with local((-.105,.763,-.669),ry(.12)):
        press()
    box("walnut",(.68,.978,-.707),(.816,.431,.61),.009)
    box("umber",(.68,1.194,-.707),(.871,.027,.623),.005)
    for s in (-1,1):
        for t in (-1,1):
            box("mat",(.68+s*.185,.984+t*.096,-.396),(.342,.154,.019),.004)
            plaque(.68+s*.185,.984+t*.096,-.379,.135,.059)
    palette = ("cast","wine","walnut","pine","umber","pine","wine","mat","umber")
    for start,base,z,k in ((.329,1.208,-.619,9),(-1.081,.763,-.736,7)):
        for i in range(k):
            h = (.387,.376,.41,.373,.35)[i%5]
            with local((start+.077*i,base,z+.029*sin(i*3.43)),ry(.07*cos(i*4.1))):
                book(palette[i],.071,h,.279,i%3!=2)
    for x,y,z,count in ((-.847,.763,-.346,2),(.655,.763,-.291,1)):
        for i in range(count):
            with local((x,y+.032+i*.064,z),ry(.09-i*.28)@rz(pi/2)):
                book(("wine","pine")[i],.064,.391,.173,True)
    for x in (-.91,.799):
        bend("cast",[(x,2.356,-1.121),(x,2.356,-.892),(x,2.21,-.892)],.011,.07)
        lathe("gilt",(x,2.137,-.892),Y,[(0,.112),(.018,.111),(.061,.033),(.091,.032)],18)


def display(o):
    x,y,_ = o["at"]
    w,h = o["width"],o["height"]
    with local((x,0,0)):
        pane(0,y+h/2,-.15,w,h)
        cabinet(w)
        group("Shop")
        stock("wine",(0,y/2,-.146),(w,y,.31),.004,collision="wood")
        for i in range(3):
            u = w*((i+.5)/3-.5)
            for key,front,height,span in (("umber",.019,.412,.692),
                                          ("wine",.029,.376,.655),
                                          ("umber",.04,.321,.599)):
                box(key,(u,.337,front),(span,height,.016),.005)
        for material,v,t,d in (("granite",.059,.118,.418),("cast",.127,.035,.424),
                               ("wine",.618,.101,.469),("gilt",.676,.018,.489),
                               ("walnut",.721,.072,.372),("wine",2.559,.117,.373),
                               ("gilt",2.619,.013,.393),("wine",3.221,.097,.413)):
            box(material,(0,v,-.124),(w+.034,t,d),.005)
        for s in (-1,1):
            box("cast",(s*(w/2-.031),1.932,-.074),(.069,2.591,.194),.003)
            box("walnut",(s*(w/2-.062),1.932,-.075),(.046,2.591,.075),.005)
        for j in range(1,6):
            x = w*(j/6-.5)
            box("wine",(x,2.905,-.103),(.041,.591,.123),.003)
        for i in range(6):
            x = w*((i+.5)/6-.5)
            for s in (-1,1):
                beam("cast",(x-.177,2.91,-.134),(x,2.91+.264*s,-.134),.016,.011,.001)
                beam("cast",(x+.177,2.91,-.134),(x,2.91+.264*s,-.134),.016,.011,.001)
        # Separate gilded lettering on the glass, viewed against the felt backing.
        group("Letterpress")
        lettering("cream","BOOKS   &   LEDGERS",(0,2.034,-.142),1.829,.143,"Serif",.004)
        for v,d in ((1.915,1.151),(1.897,.912)):
            box("gilt",(0,v,-.141),(d,.005,.004),.001)


def lock(x,y,z):
    with local((x,y,z)):
        box("steel",(0,0,0),(.326,.072,.016),.006)
        for s in (-1,1):
            for t in (-1,1):
                rod("cast",(s*.146,.021*t,.006),(s*.146,.021*t,.016),.006,6)
        box("cast",(0,.002,.02),(.109,.041,.034),.004)
        bend("steel",[(-.024,-.048,.037),(-.024,.037,.037),(.024,.037,.037),
                      (.024,-.048,.037)],.007,.024,12)
        box("gilt",(0,-.079,.037),(.078,.078,.032),.009)
        rod("cast",(0,-.073,.051),(0,-.073,.056),.009,16)
        box("cast",(0,-.085,.054),(.007,.018,.004),.001)


def grille(o):
    x,_,z = o["at"]
    w,h = o["width"],o["height"]
    with local((x,0,z)):
        group("DoorTrim")
        stock("wine",(0,h/2,0),(w,h,.085),.005,collision="wood")
        for i,y in enumerate((.382,1.038,1.879)):
            for sign in (-1,1):
                u = sign*w*.207
                height = .84 if i==2 else .543
                box("umber",(u,y,.051),(w*.381,height,.024),.004)
                box("walnut",(u,y,.064),(w*.324,height-.074,.017),.004)
        box("gilt",(0,.123,.069),(w-.092,.139,.014),.003)
        plate = .428*w
        plaque(-plate,1.028,.058,.061,.262)
        lathe("gilt",(-plate,1.022,.061),Z,[(0,.033),(.047,.013),(.066,.036),(.09,.028)],16)
        for s in (-1,1):
            box("cast",(s*w/2,h/2,.033),(.092,h,.264),.004)
            box("steel",(0,h/2+s*(h/2-.041),.218),(w,.071,.044),.003)
        box("cast",(0,h+.463,.034),(w,.923,.144),.006)
        box("umber",(0,h+.436,.115),(w-.125,.669,.039),.005)
        group("Letterpress")
        lettering("gilt","1799",(0,h+.452,.147),.512,.181,"Serif")
        group("Grille")
        width = w-.065
        solid("metal",(0,h/2,.211),(width,h,.067))
        for i in range(9):
            u = width*(i/8-.5)
            box("cast",(u,h/2,.197),(.021 if i%4 else .042,h-.104,.02),.002)
        for j in range(9):
            y = .093+(h-.186)*j/8
            for i in range(9):
                u = width*(i/8-.5)
                if (i+j)%2==0:
                    rod("steel",(u,y,.207),(u,y,.245),.011,10)
                    if j<8:
                        for s in (-1,1):
                            if 0<=i+s<=8:
                                beam("cast",(u,y,.222),(u+s*width/8,y+(h-.186)/8,.222),.023,.014,.001)
        for u in (-width/8,width/8):
            box("cast",(u,h*.5,.221),(.039,.084,.058),.003)
        lock(0,h*.5,.251)


def pilaster(x):
    group("Columns")
    stock("cast",(x,1.689,-.116),(.259,3.378,.389),.006,collision="metal")
    for y,t,w,d,key in ((.08,.16,.32,.444,"granite"),(.211,.117,.302,.411,"cast"),
                        (.34,.19,.266,.4,"wine"),(.461,.056,.32,.423,"cast"),
                        (.501,.02,.3,.407,"gilt"),(3.047,.027,.268,.399,"gilt"),
                        (3.115,.094,.322,.426,"cast"),(3.224,.13,.332,.46,"wine"),
                        (3.307,.048,.346,.482,"cast")):
        box(key,(x,y,-.079),(w,t,d),.006)
    for i in range(-3,4):
        u = x+i*.031
        rod("cast",(u,.491,.082),(u,3.047,.082),.014,10)
    for i in (-1,1):
        rod("gilt",(x+i*.134,3.224,.144),(x+i*.134,3.224,.159),.008,8)
    for i in range(6):
        angle = i*tau/6
        rod("cast",(x,3.224,.148),(x+.077*cos(angle),3.224+.054*sin(angle),.148),.013,10)
    rod("gilt",(x,3.224,.148),(x,3.224,.174),.024,12)


def entrance(p, door):
    """Storefront edge, stone stoop, locked inset sash and tiled reveal."""
    x,_,z = door["at"]
    w = door["width"]
    h,t = 3.31,.3
    group("Shell")
    for a,b in ((.53,x-w/2),(x+w/2,2.39)):
        stock("wine",((a+b)/2,h/2,z),(b-a,h,t),collision="wood")
    for a,b in ((-2.39,-2.13),(.27,.53)):
        stock("wine",((a+b)/2,h/2,-.15),(b-a,h,t),collision="wood")
    for x1 in (.402,2.238):
        stock("wine",(x1,h/2,-.494),(.264,h,.389),collision="wood")
        for i in range(5):
            box("umber",(x1,1.66,-.342-i*.081),(.273,3.31,.071),.003)
        box("cast",(x1,.109,-.478),(.298,.218,.424),.005)
    stock("wood",(1.46,3.256,-.358),(1.856,.107,.716),collision="wood")
    for u in (-2.221,.408,2.22):
        pilaster(u)
    grille(door)
    group("Grade")
    # Granite nosings, worn shoe strips and a brass scraper set into the landing.
    for i in range(4):
        y = -.168*i
        width = 1.61+i*.051
        depth = .288 if i else .391
        center = .391+(i-.5)*.288 if i else .1955
        stock("umber_stone",(x,y/2-.516,center),(width,1.032+y,depth),.004,collision="concrete")
        box("granite",(x,y-.041,center+.012),(width+.036,.091,depth+.021),.007)
        for n in range(3):
            box("cast",(x,y+.004,center+depth/2-.034-.021*n),(width-.16,.003,.01),.001)
    box("tile",(x,.006,-.374),(1.581,.012,.743),.004)
    box("cast",(x,.015,-.363),(.82,.012,.416),.004)
    for i in range(-13,14):
        box("gilt",(x+i*.029,.024,-.363),(.011,.009,.389),.002)
    for u in (x-.629,x+.629):
        box("umber_stone",(u,.014,-.369),(.07,.008,.741),.002)
    for s in (-1,1):
        u = x+s*.755
        for i in (0,1):
            v = .147+i*.948
            y = -.168*i*3
            lathe("cast",(u,y,v),Y,[(0,.061),(.019,.061),(.034,.041),(.064,.027),(.863,.019)],16)
            for side in (-1,1):
                rod("steel",(u+side*.049,y,v),(u+side*.049,y+.026,v),.007,6)
        bend("cast",[(u,.813,.147),(u,.927,.147),(u,.927,.274),
                     (u,.408,1.095),(u,.257,1.095)],.023,.073,14)
        rod("cast",(u,.468,.147),(u,-.03,1.095),.011,12)
        for j in range(1,6):
            v = .147+j*.158
            rod("cast",(u,.468-.083*j,v),(u,.932-.076*j,v),.009,10)
        solid("metal",(u,.158,.63),(.044,.933,1.01),rx(.49))


def fascia(p):
    w = p["width"]
    group("Shell")
    stock("brick",(0,3.686,-.15),(w,.788,.30),collision="concrete")
    stock("walnut",(-.93,3.269,-.138),(2.42,.047,.288),collision="wood")
    group("Entablature")
    for key,v,h,d in (("cast",3.344,.087,.215),("wine",3.624,.492,.179),
                      ("umber",3.618,.413,.209),("gilt",3.393,.017,.228),
                      ("gilt",3.856,.016,.228),("wine",3.913,.089,.249),
                      ("cast",4.004,.104,.321),("steel",4.086,.024,.391)):
        box(key,(0,v,d/2-.061),(w,h,d),.005)
    for x in (-2.21,2.21):
        outline = [(-.012,3.33),(.115,3.33),(.129,3.563),(.15,3.688),(.235,3.858),(.29,3.975),(-.012,3.975)]
        section("wine",outline,(x,0,0),.234,ry(-pi/2))
        for i in (-1,1):
            ring("ochre",(x+i*.111,3.879,.143),X,.081,.012,24)
            rod("gilt",(x+i*.1,3.879,.143),(x+i*.128,3.879,.143),.019,8)
    for s in (-1,1):
        box("gilt",(s*1.85,3.621,.161),(.283,.011,.012),.003)
        box("ochre",(s*1.85,3.621,.17),(.094,.094,.023),.005,rz(pi/4))
        rod("gilt",(s*1.85,3.621,.181),(s*1.85,3.621,.195),.019,12)
    group("Letterpress")
    lettering("cream","BELL  BINDERY",(0,3.627,.174),3.17,.257,"Serif",.021)


def shutters(o):
    """Ventilated hinged shades and cast holdbacks return to the brick face."""
    x,y,w,h = o["u"],o["at"][1],o["width"],o["height"]
    height = h-w*.396-.061
    group("Shutters")
    for s in (-1,1):
        u = x+s*(w/2+.202)
        for face in (-1,1):
            box("wine",(u+face*.122,y+height/2,.054),(.041,height,.061),.004)
            box("wine",(u,y+height/2+face*(height/2-.031),.054),(.22,.062,.059),.004)
        for i in range(25):
            box("umber",(u,y+.095+i*(height-.19)/24,.041),(.213,.07,.024),.002,rx(-.55))
        for edge in (.187,height*.5,height-.187):
            box("wine",(u,y+edge,.066),(.237,.063,.047),.004)
            box("cast",(u-s*.086,y+edge,.094),(.182,.027,.013),.002)
            rod("cast",(u-s*.177,y+edge-.052,.083),(u-s*.177,y+edge+.052,.083),.014)
        bend("cast",[(u,y-.177,.019),(u,y-.177,.191),(u,y+.094,.191)],.013,.034)


def goods(o):
    """Corrugated shutter set inside a pair of angles below a hood."""
    x,h,w = o["u"],o["height"],o["width"]
    group("Delivery")
    with local((x,0,0)):
        stock("steel",(0,h/2,-.133),(w,h,.044),.004,collision="metal")
        for i in range(30):
            y = h*(i+.5)/30
            box("cast",(0,y,-.105),(w-.041,h/30-.006,.035),.004,rx(-.198))
            box("steel",(0,y-.021,-.082),(w-.064,.012,.017),.002)
        for s in (-1,1):
            u = s*(w/2-.016)
            box("cast",(u,h/2,-.041),(.106,h,.136),.004)
            for j in range(7):
                rod("steel",(u,.112+.38*j,.022),(u,.112+.38*j,.041),.011,6)
            bend("steel",[(u*.612,.211,-.066),(u*.612,.211,.051),(u*.388,.211,.051),
                          (u*.388,.211,-.066)],.013,.04)
        box("granite",(0,h+.142,-.056),(w+.57,.28,.272),.008)
        box("cast",(0,h+.11,.108),(w+.33,.37,.189),.011)
        box("steel",(0,h+.313,.121),(w+.399,.036,.304),.007,rx(.094))
        box("steel",(0,.066,-.063),(w,.132,.088),.006)
        box("cast",(0,.149,-.016),(.16,.266,.069),.006)
        lock(0,.166,.024)
        for u in (-1.252,1.252):
            lathe("ochre",(u,-.04,.58),Y,[(0,.119),(.031,.119),(.054,.085),
                                          (.847,.085),(.884,.072),(.903,.033)],18)
            for y in (.622,.729):
                rod("cast",(u,y,.58),(u,y+.049,.58),.087)
            solid("metal",(u,.418,.58),(.179,.883,.179))


def wall(p, run):
    level = next(f for f in p["floors"] if f["id"]==run["floor"])
    t = run["thickness"]
    y = level["y"]
    top = y+level["height"]
    def panel(left,right,bottom,high):
        if min(right-left,high-bottom)>.0001:
            group("Shell")
            stock("brick",((left+right)/2,(bottom+high)/2,-t/2),(right-left,high-bottom,t),
                  collision="concrete")
    with local((run["x"],0,run["z"]),ry(ANGLES[run["face"]])):
        a = -run["span"]/2
        for o in sorted((o for o in p["openings"] if o["run"]==run["id"]),key=lambda op:op["u"]):
            u,w,h,b = o["u"],o["width"],o["height"],o["at"][1]
            left,right = u-w/2,u+w/2
            panel(a,left,y,top)
            panel(left,right,y,b)
            panel(left,right,b+h,top)
            if o["kind"]=="window":
                sash(o)
                if run["face"]=="front":
                    shutters(o)
                if run["face"]=="east":
                    group("Delivery")
                    box("linen",(u,b+h/2,-.411),(w+.09,h+.06,.012))
                    for j in range(11):
                        v = u+(j/10-.5)*(w-.11)
                        rod("cast",(v,b-.04,.044),(v,b+h+.044,.044),.011,10)
                    for v in (b+.041,b+h-.041):
                        box("cast",(u,v,.057),(w+.22,.037,.027),.004)
            elif o["id"]=="goods":
                goods(o)
            else:
                raise ValueError("No envelope design for "+o["id"])
            a = right
        panel(a,run["span"]/2,y,top)


def monitor(m,y):
    w,d,h = m["width"],m["depth"],m["rise"]
    angle = atan2(h,d)
    length = hypot(h,d)
    # High face overlooks the service court, away from direct street sun.
    with local((0,y,m["z"]),ry(pi)):
        group("Roof")
        for s in (-1,1):
            section("steel",[(-d/2,0),(d/2,0),(d/2,h)],(s*w/2,0,0),.065,ry(-pi/2))
            solid("metal",(s*w/2,h*.24,.25*d),(.065,h*.49,.5*d))
            box("steel",(0,.035,s*d/2),(w+.15,.07,.189),.004)
            box("steel",(s*w/2,.047,0),(.179,.093,d),.004)
        stock("cast",(0,h/2+.039,0),(w+.217,.098,length+.233),.004,rx(-angle),"metal")
        pane(0,h/2,d/2,w,h)
        group("Roof")
        for i in range(8):
            x = w*(i/7-.5)
            box("steel",(x,h/2+.094,0),(.032,.055,length+.179),.003,rx(-angle))
            box("cast",(x,h/2,d/2),(.052,h,.086),.003)
        for i in (0,1,2):
            box("cast",(0,h*i/2,d/2),(w,.033,.062),.002)
        # Cased vent throat, suspended reflector and a tie beam below the skylight.
        box("wash",(0,-.491,0),(w+.103,.041,d+.039))
        box("cast",(0,-.213,.625),(w+.132,.124,.104))
        for x in (-w/2,w/2):
            box("wash",(x,-.238,0),(.056,.477,d))
        for z in (-d/2,d/2):
            box("wash",(0,-.238,z),(w,.477,.056))


def rain_head(u, y, z, low):
    with local((u,0,z),ry(pi)):
        group("Drainage")
        bend("cast",[(0,y+.108,-.308),(0,y+.108,.14),
                     (0,low+.198,.14),(0,low+.104,.317)],.057,.08,14)
        box("steel",(0,y+.079,.116),(.272,.227,.222),.012)
        box("cast",(0,y+.179,.113),(.295,.046,.242),.004)
        for i in range(3):
            v = low+.451+i*(y-low-.881)/2
            box("cast",(0,v,.051),(.213,.046,.119),.004)
            ring("steel",(0,v,.138),Y,.061,.008,16)


def roof(p):
    upper = -p["volumes"][1]["rect"][1]
    low = p["floors"][0]["height"]
    top = low + p["floors"][1]["height"]
    d,w = p["depth"],p["width"]
    group("Roof")
    # Deliberate roof cuts. Each sawtooth has a glazed wall and a sloped cover.
    last = -upper
    for m in p["monitors"]:
        depth,span = m["depth"],m["width"]
        end = m["z"]+depth/2
        stock("roof",(0,low-.087,(last+end)/2),(w-.554,.264,last-end),collision="concrete")
        for s in (-1,1):
            stock("roof",(s*(span+w-.554)/4,low-.087,m["z"]),
                  ((w-.554-span)/2,.264,depth),collision="concrete")
        last = end-depth
        monitor(m,low+.045)
    stock("roof",(0,low-.087,(last-d)/2),(w-.554,.264,d+last),collision="concrete")
    stock("roof",(0,top-.064,-upper/2),(w-.554,.301,upper-.222),collision="concrete")
    for i in range(-2,3):
        box("roof",(i*.821,top+.091,-upper/2),(.043,.016,upper-.398))
    for z,y in ((-.113,top),(-upper+.113,top),(-d+.113,low)):
        stock("brick",(0,y+.202,z),(w-.554,.405,.226),collision="concrete")
        box("granite",(0,y+.437,z),(w-.554,.069,.305),.007)
    for s in (-1,1):
        for a,b,height in ((0,upper,top),(upper,d,low)):
            x,z = s*(w/2-.139),-(a+b)/2
            stock("brick",(x,height+.224,z),(.278,.448,b-a),collision="concrete")
            box("granite",(x,height+.493,z),(.298,.092,b-a),.005)
            box("cast",(x-s*.143,height+.139,z),(.024,.216,b-a))
            box("cast",(x-s*.189,height+.068,z),(.136,.031,b-a))
    stock("brick",(-1.592,top+.707,-9.736),(.709,1.416,.995),collision="concrete")
    box("granite",(-1.592,top+1.451,-9.736),(.812,.087,1.124),.008)
    for z in (-9.508,-9.963):
        lathe("redstone",(-1.592,top+1.494,z),Y,[(0,.174),(.084,.174),(.365,.116),
              (.388,.139),(.456,.14),(.456,.099),(.041,.111)],20,False)
        rod("soot",(-1.592,top+1.531,z),(-1.592,top+1.756,z),.117)
    rain_head(-1.996,top,-upper,low+.045)
    rain_head(-1.987,low,-d,-.025)
    group("Cornice")
    for m,h,t,reach in (("granite",-.607,.117,.103),("brick",-.388,.332,.061),
                        ("cast",-.186,.096,.226),("wine",-.094,.071,.315),
                        ("cast",.013,.16,.377),("gilt",.113,.033,.413),("cast",.162,.052,.46)):
        box(m,(0,top+h,reach/2-.031),(w,t,reach),.005)
    for i in range(23):
        x = (i-11)*.204
        box("granite",(x,top-.311,.078),(.089,.182,.149),.003)
    for i in range(-4,5):
        x = .548*i
        section("wine",[(0,-.59),(.092,-.59),(.115,-.421),(.238,-.232),(.337,-.16),
                         (.354,.033),(0,.033)],(x,top,0),.152,ry(-pi/2))
    # Flash the narrow joint to the higher building on Main.
    group("Grade")
    stock("cast",(w/2+.049,3.668,-.069),(.102,9.212,.092),collision="metal")


def dock(p):
    q = p["yard"]
    x0,z0,x1,z1 = q["rect"]
    y,t,d,e = q["grade"],q["lower"],q["dock_end"],q["slope_start"]
    width = x1-x0
    # Retain the high unloading floor, step down to the local back-lane grade.
    group("Court")
    for a,b,h,thick in ((z1,d,y,1.087),(d,e,t,.531)):
        stock("paving",(0,h-thick/2,(a+b)/2),(width,thick,a-b),collision="concrete")
    angle = rx(-atan2(t-q["gate_grade"],e-z0))
    length = hypot(t-q["gate_grade"],e-z0)
    stock("paving",V((0,t,e))-angle@V((0,.231,length/2)),(width,.462,length),
          .002,angle,"concrete")
    for j,z in enumerate((-36.78,-38.21,-41.598)):
        box("umber_stone",(0,(t if j==2 else y)+.002,z),(width-.436,.006,.028),.001)
    for s in (-1,1):
        x = s*(width/2-.108)
        for a,b,h,k in ((z1,d,y,1.827),(d,e,t,2.112),(e,z0,q["gate_grade"],2.041)):
            stock("brick",(x,h+k/2,(a+b)/2),(.216,k,a-b),collision="concrete")
            box("granite",(x,h+k+.047,(a+b)/2),(.231,.095,a-b),.006)
        for z,head,base in ((z1-.218,y+2.068,y),(d,y+2.068,t),
                            (e,t+2.287,q["gate_grade"]),(z0+.218,q["gate_grade"]+2.23,q["gate_grade"])):
            stock("brick",(x-s*.087,(head+base)/2,z),(.331,head-base,.411),collision="concrete")
            box("granite",(x-s*.087,head+.037,z),(.366,.079,.457),.007)
    with local((0,y,d),ry(pi)):
        # Rectangular dock bumpers, doubled channels and through-bolted rubber.
        box("cast",(.486,-.051,-.004),(3.192,.102,.102),.005)
        for s in (-1,1):
            x = .524+s*.973
            box("cast",(x,-.272,.031),(.364,.54,.055),.007)
            for j in range(-2,3):
                u = x+j*.068
                box("soot",(u,-.261,.097),(.065,.441,.104),.009)
                for v in (-.401,-.126):
                    rod("steel",(u,v,.14),(u,v,.162),.014,6)
            solid("metal",(x,-.264,.087),(.358,.455,.141))
        for i in range(5):
            top = -(y-t)*i/5
            z = .01+i*.327
            box("granite",(-1.52,top-.052,z),(1.11,.106,.325),.008)
            box("steel",(-1.52,top,z+.127),(1.008,.008,.027),.002)
        slope = rx(atan2(y-t,1.635))
        stock("umber_stone",V((-1.52,0,0))+slope@V((0,-.236,hypot(1.635,y-t)/2)),
              (1.084,.423,hypot(1.635,y-t)),.004,slope,"concrete")
        for x in (-2.038,-1.001):
            for i in (0,4):
                v = -(y-t)*i/5
                lathe("cast",(x,v,.01+i*.327),Y,[(0,.032),(.022,.032),(.027,.019),(.929,.019)],12)
            rod("cast",(x,.923,.01),(x,.923-(y-t)*.8,1.318),.024,12)
            rod("cast",(x,.468,.01),(x,.468-(y-t)*.8,1.318),.014,12)
            solid("metal",(x,.108,.651),(.047,.847,1.436),slope)
    with local((0,q["gate_grade"]+.018,z0+.17),ry(pi)):
        for s in (-1,1):
            u = .949*s
            stock("cast",(u,1.133,.013),(1.896,2.066,.084),.006,collision="metal")
            for i in range(22):
                x = u+(i-10.5)*.084
                box("steel",(x,1.139,.058),(.044,1.926,.033),.002,ry(.165))
            for v in (.136,1.104,2.115):
                box("cast",(u,v,.088),(1.887,.076,.062),.004)
                for i in (-.837,.837):
                    rod("steel",(u+i,v,.112),(u+i,v,.131),.012,6)
            for sign in (-1,1):
                box("cast",(u+sign*.909,1.133,.076),(.07,2.071,.109),.004)
                box("cast",(u+sign*.909,1.133,-.065),(.07,2.071,.086),.004)
            beam("cast",(s*1.861,.173,-.071),(s*.04,2.117,-.071),.066,.067)
            for v in (.233,1.833):
                rod("cast",(s*1.895,v,.116),(s*1.895,v+.166,.116),.031,12)
        lock(0,1.104,.128)
    # Return skids and the grate of the trapped yard drain.
    for x,z,n,a in ((1.34,-37.87,4,.123),(-1.39,-42.112,2,-.135)):
        with local((x,y if z>d else t,z),ry(a)):
            for k in range(n):
                for i in (-1,0,1):
                    box("walnut",(i*.372,.061+k*.142,0),(.067,.122,1.187),.004)
                for j in range(7):
                    box("mat" if k in (0,2) else "walnut",(0,.132+k*.142,(j-3)*.177),
                        (1.009,.02,.129),.002)
            solid("wood",(0,n*.071,0),(1.009,.142*n,1.187))
    box("cast",(-1.89,y+.003,-35.37),(.438,.011,.374),.003)
    for i in range(11):
        box("steel",(-1.89+(i-5)*.035,y+.009,-35.37),(.016,.014,.328),.002)


def build(p):
    if p.get("pattern") in ("arcade","studio"):
        import counter_variants_build
        return counter_variants_build.build(p)
    named = {o["id"]:o for o in p["openings"]}
    if p["access"] != "inaccessible" or p["id"]!="main_1799":
        raise ValueError("Bell Bindery is a locked, site-specific exterior")
    w,d = p["width"],p["depth"]
    group("Grade")
    stock("granite",(0,-.815,-d/2),(w,1.63,d),collision="concrete")
    for run in p["walls"]:
        if run["id"] not in {"street_entry","street_front","street_transfer"}:
            wall(p,run)
    entrance(p,named["grille"])
    display(named["samples"])
    fascia(p)
    roof(p)
    dock(p)
    service(p)


def service(p):
    """Hand-height meter, covered lead-in and a flanged exhaust down the service slot."""
    group("Works")
    with local((p["width"]/2,0,-21.447),ry(pi/2)):
        for u in (-.758,.712):
            stock("brick",(u,1.932,.056),(.194,3.858,.112))
            box("granite",(u,3.884,.068),(.276,.092,.161),.005)
            box("granite",(u,.081,.067),(.247,.173,.154),.006)
        bend("cast",[(-.326,-.791,.085),(-.326,.911,.085),(-.041,.911,.085),
                     (-.041,2.818,.085),(.349,2.818,.085),(.349,3.763,.085),
                     (.349,3.763,-.187)],.037,.104,12)
        for y,u in ((-.335,-.326),(.347,-.326),(.738,-.326),(2.258,-.041),(3.272,.349)):
            box("cast",(u,y,.034),(.189,.053,.077),.004)
            ring("steel",(u,y,.085),Y,.042,.007,16)
            for s in (-1,1):
                rod("steel",(u+s*.071,y,.067),(u+s*.071,y,.085),.009,6)
        for x,y,w,h in ((-.041,1.483,.461,.794),(.383,1.421,.284,.514)):
            box("cast",(x,y,.059),(w,h,.123),.007)
            box("pine",(x,y,.134),(w-.041,h-.023,.044),.005)
            box("steel",(x,y+h/2,.098),(w+.014,.035,.205),.004,rx(.062))
            for side in (-1,1):
                rod("cast",(x-w/2+.018,y+h*.25*side-.046,.144),
                    (x-w/2+.018,y+h*.25*side+.046,.144),.011)
            solid("metal",(x,y,.088),(w,h,.172))
        lathe("steel",(-.041,1.583,.15),Z,[(0,.174),(.043,.171),(.065,.128),(.134,.128)],32)
        rod("cream",(-.041,1.583,.279),(-.041,1.583,.285),.119,24)
        ring("cast",(-.041,1.583,.286),Z,.114,.012,28)
        for j in range(4):
            x = -.108+.044*j
            ring("cast",(x,1.606,.287),Z,.018,.002,16)
            a = j*1.813+.1
            rod("wine",(x,1.606,.29),(x+.015*cos(a),1.606+.015*sin(a),.29),.003,8)
        box("soot",(-.041,1.552,.289),(.139,.028,.009),.002)
        plaque(-.041,1.208,.159,.265,.076)
        lettering("cast","B  419",(-.041,1.208,.165),.142,.038,"Sans",.004)
        box("cast",(.383,1.399,.16),(.092,.194,.049),.004)
        bend("steel",[(.383,1.401,.17),(.383,1.401,.228),(.383,1.279,.228)],.014)
        box("wine",(.383,1.306,.228),(.051,.094,.041),.004)
    with local((p["width"]/2,0,-27.738),ry(pi/2)):
        box("steel",(0,2.166,.057),(1.123,.986,.11),.009)
        box("cast",(0,2.166,.113),(.998,.867,.029),.004)
        for i in range(11):
            box("steel",(0,1.789+i*.077,.158),(.971,.026,.109),.003,rx(.558))
        for s in (-1,1):
            for i in range(5):
                rod("cast",(.53*s,1.764+.195*i,.105),(.53*s,1.764+.195*i,.124),.009,6)
        box("cast",(0,2.682,.117),(1.215,.031,.301),.005,rx(.121))
        bend("steel",[(-.396,1.781,.063),(-.396,1.413,.063),(.783,1.413,.063),
                      (.783,1.413,-.074)],.021,.051)
    with local((0,0,-p["depth"]),ry(pi)):
        bend("steel",[(-1.462,-.131,.079),(-1.462,3.309,.079),
                      (.427,3.309,.079),(.427,3.309,-.107)],.029,.114)
        box("cast",(-1.462,1.49,.099),(.318,.469,.184),.009)
        box("pine",(-1.462,1.49,.201),(.276,.436,.066),.006)
        bend("steel",[(-1.511,1.558,.228),(-1.511,1.558,.28),(-1.511,1.421,.28),
                      (-1.511,1.421,.228)],.009,.029)
        for v in (.436,1.991,2.72):
            box("cast",(-1.462,v,.027),(.143,.042,.093),.003)
            ring("steel",(-1.462,v,.079),Y,.032,.007,14)
        box("cast",(.364,3.343,.147),(.738,.232,.273),.016)
        box("linen",(.364,3.302,.275),(.621,.124,.032),.011)
        for k in range(-3,4):
            rod("cast",(.364+k*.093,3.227,.294),(.364+k*.093,3.389,.294),.006,8)
