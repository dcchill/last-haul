"""Engine House 16. Carriage doors, drying bars and an overhead exhaust track."""
from math import atan2, hypot, pi, radians
from city_build import (SIDES, V, X, Y, Z, beam, bend, box, group, lathe, lettering,
                        local, ring, rod, rx, ry, solid, stock)
from counter_sites_build import slab
from freight_depot_sites_build import service, wall
from loft_conversion_build import archway
from neighborhood_hall_build import floor
from trade_interiors import flight
from workshop_sites_build import roof


def engine_door(o):
    """Solid hardwood skirts and divided lights on a single stop, secured inside."""
    group("Carriage")
    with local((o["u"],0,0)):
        w,h=o["width"]/2,o["height"]
        for s in SIDES:
            x=s*w/2
            solid("wood",(x,h/2,-.133),(w+.008,h,.169))
            for y,a in ((.798,1.596),(3.524,.856)):
                box("wine",(x,y,-.134),(w,a,.135),.004)
            group("Glazing")
            box("glass",(x,2.346,-.137),(w,1.511,.019))
            group("Carriage")
            for i in range(4):
                u=x+(i-1.5)*(w-.119)/3
                box("wine",(u,2.342,-.133),(.068,1.564,.119),.005)
                for z in (-.192,-.074):
                    box("cream",(u,2.342,z),(.033,1.515,.009),.002)
            for y in (1.616,2.344,3.075):
                box("wine",(x,y,-.133),(w,.066,.108),.004)
                box("cream",(x,y,-.073),(w,.021,.014),.002)
            for edge in SIDES:
                box("wine",(x+edge*(w/2-.059),h/2,-.134),(.115,h,.184),.007)
            for i in range(3):
                u=x+(i-1)*(w-.244)/3
                for y in (.497,1.138,3.495):
                    a,b=(w-.244)/3-.051,.565
                    box("walnut",(u,y,-.059),(a,b,.013),.004)
                    box("wine",(u,y,-.052),(a-.031,b-.031,.029),.007)
                    for t in SIDES:
                        box("ochre",(u+t*(a-.089)/2,y,-.035),(.012,b-.084,.007),.002)
                        box("ochre",(u,y+t*(b-.089)/2,-.035),(a-.088,.012,.007),.002)
            box("cast",(x,.087,-.052),(w,.164,.034),.005)
            for j in range(6):
                u=x+(j-2.5)*(w-.178)/5
                rod("gilt",(u,.132,-.041),(u,.132,-.024),.011,6)
            for y in (.269,1.487,3.767):
                u=s*(w-.291)
                box("cast",(u,y,-.021),(.587,.084,.046),.003)
                rod("cast",(s*(w-.006),y-.121,.01),(s*(w-.006),y+.121,.01),.041,12)
                for i in range(4):
                    k=u+(i-1.5)*.119
                    rod("steel",(k,y,-.012),(k,y,.011),.013,6)
            u=s*.193
            box("cast",(u,1.117,-.022),(.114,.478,.051),.007)
            for y in (.952,1.282):
                rod("gilt",(u,y,-.008),(u,y,.021),.047,16)
                for t in SIDES:
                    rod("steel",(u+.029*t,y,.017),(u+.029*t,y,.026),.008,6)
            bend("gilt",[(u,.952,.007),(u,.952,.121),(u,1.282,.121),(u,1.282,.007)],.021,.053,14)
            for y in (1.021,1.212):
                ring("cast",(u,y,.121),Y,.022,.004,18)
            # Keepers return to the rear faces, with clearance for the stop bar.
            for u in (.711*s,1.806*s):
                bend("cast",[(u,.931,-.178),(u,.931,-.369),(u,1.206,-.369),
                             (u,1.206,-.178)],.031,.043)
        box("walnut",(0,1.051,-.272),(3.981,.164,.127),.009)
        box("cast",(0,1.977,-.031),(.032,h,.029),.004)


def facade(p,top):
    group("Arcade")
    archway(1.628,3.958,4.194,.806)
    for x in (-4.013,-.748,4.013):
        stock("brick",(x,2.469,.089),(.437,4.938,.202),.005,collision="concrete")
        for y,h,w,d,m in ((.244,.488,.46,.282,"umber_stone"),(.527,.088,.462,.278,"granite"),
                          (3.794,.179,.451,.245,"terra"),(3.903,.082,.461,.311,"granite")):
            box(m,(x,y,d/2-.02),(w,h,d),.005)
        for y in (.856,1.448,2.037,2.626,3.215):
            box("redstone",(x,y,.192),(.361,.112,.056),.003)
    for y,h,d,m in ((5.047,.153,.316,"granite"),(5.291,.358,.184,"terra"),
                    (5.504,.078,.247,"granite"),(top-.452,.113,.158,"redstone")):
        box(m,(0,y,d/2-.01),(p["width"],h,d),.006)
    box("cast",(0,5.291,.191),(4.938,.356,.061),.004)
    lettering("cream","ENGINE     HOUSE     16",(0,5.297,.223),4.147,.251,"Serif",.027)
    for s in SIDES:
        rod("gilt",(s*2.32,5.295,.198),(s*2.32,5.295,.249),.039,6)
        u=1.628+s*2.235
        box("cast",(u,3.319,.198),(.189,.448,.154),.014)
        lathe("opal",(u,3.192,.304),Y,[(0,.052),(.028,.079),(.21,.079),(.283,.03)],20)
        for y in (3.192,3.436):
            rod("cast",(u,y,.304),(u,y+.041,.304),.096,20)
        for t in SIDES:
            rod("steel",(u+t*.077,3.208,.335),(u+t*.077,3.453,.335),.007,8)
    # Low-profile tie plates and downspouts stay below the side joint gap.
    for s in SIDES:
        with local((s*p["width"]/2,0,-p["depth"]/2),ry(s*pi/2)):
            for x in (-7.47,-3.762,0,3.762,7.47):
                for y in (5.041,8.638):
                    box("cast",(x,y,.014),(.257,.254,.031),.007)
                    rod("steel",(x,y,.022),(x,y,.071),.061,6)
                    rod("cast",(x,y,.048),(x,y,.086),.03,10)
            u=s*8.811
            bend("cast",[(u,.23,.113),(u,.309,.061),(u,8.945,.061),(u,8.978,-.087)],.041,.039,12)
            for j in range(6):
                y=.827+j*1.471
                box("steel",(u,y,.02),(.156,.046,.046),.003)
                ring("steel",(u,y,.061),Y,.046,.009,16)
                for sign in SIDES:
                    rod("cast",(u+.063*sign,y,.04),(u+.063*sign,y,.055),.009,6)
    for j in range(4):
        x=(j-1.5)*1.941
        box("granite",(x,6.003,.06),(1.45,.143,.253),.005)
        for t in SIDES:
            box("terra",(x+t*.546,5.864,.071),(.144,.161,.187),.005)
    # A cast company bell in a wall bracket over the watch entrance.
    with local((p["spawn"][0],4.024,0)):
        box("redstone",(0,0,.04),(1.573,1.264,.093),.018)
        rod("cast",(0,0,.083),(0,0,.128),.594,48)
        ring("gilt",(0,0,.129),Z,.569,.015,40)
        box("steel",(0,.36,.281),(.069,.081,.337),.009)
        rod("cast",(0,.146,.408),(0,.363,.408),.041)
        lathe("gilt",(0,-.268,.408),Y,[(0,.252),(.022,.257),(.041,.224),(.103,.19),
              (.258,.158),(.421,.143),(.461,.105),(.476,.035)],32)
        ring("cast",(0,-.123,.408),Y,.18,.009,24)
        rod("steel",(0,-.341,.408),(0,-.264,.408),.037)
        lathe("gilt",(0,-.395,.408),Y,[(0,.023),(.024,.061),(.071,.067),(.099,.033)],16)


def engine_berth(w):
    group("Apparatus")
    # Separate from the watch door. The truck ramp sinks into the crossfall
    # before the sidewalk without flattening or displacing its surveyed samples.
    grade=rx(atan2(.357,3))
    length=hypot(3,.357)
    with local((1.628,0,0),grade):
        stock("paving",(0,-.196,length/2),(4.312,.392,length),.006,collision="concrete")
        for j in range(1,6):
            box("umber_stone",(0,.0005,j*length/6),(4.239,.004,.011))
    for s in SIDES:
        for i in range(9):
            box("ochre",(1.628+s*1.886,.004,-.938-i*1.529),(.074,.005,1.082),.001)
        for j in range(5):
            z=-2.317-2.253*j
            x=1.628+s*1.235
            box("umber_stone",(x,.002,z),(.267,.002,2.119))
            for i in range(3):
                box("soot",(x+(i-1)*.086,.003,z),(.014,.002,2.031))
    for z in (-1.081,-12.837):
        box("cast",(1.625,.006,z),(3.482,.008,.244))
        for i in range(46):
            box("steel",(1.625+(i-22.5)*.075,.012,z),(.027,.012,.207),.002)
    for z in (-4.874,-8.917,-12.937):
        box("cast",(1.621,4.721,z),(4.533,.297,.047),.004)
        for s in SIDES:
            box("steel",(1.621,4.721+.141*s,z),(4.533,.039,.181),.003)
    # Exhaust carriage, banded flexible drop, rolled flared mouth and flue.
    x,y,z=2.263,4.352,-12.549
    box("cast",(x,y,-8.873),(.063,.218,8.614),.005)
    for s in SIDES:
        box("steel",(x,y+s*.105,-8.873),(.22,.044,8.614),.004)
    for a in (-4.874,-8.917,-12.937):
        box("cast",(x,4.532,a),(.285,.118,.226),.004)
    bend("steel",[(x,3.785,z),(x,4.026,z),(w-.537,4.026,z),(w-.537,9.939,z)],.138,.198,22)
    for a in (2.68,3.104,3.458):
        ring("cast",(a,4.026,z),X,.14,.017,22)
    for a in (4.565,6.253,7.741,9.342):
        ring("cast",(w-.537,a,z),Y,.147,.017,22)
        box("cast",(w-.407,a,z),(.283,.043,.079),.002)
    for a in (5.242,9.181):
        box("steel",(w-.537,a,z),(.441,.105,.471),.009)
    solid("metal",(w-.537,6.949,z),(.287,3.412,.287))
    lathe("cast",(w-.537,9.659,z),Y,[(0,.16),(.057,.172),(.167,.152),
          (.184,.239),(.264,.242),(.368,.041)],24)
    with local((x,2.545,z)):
        box("ochre",(0,1.621,0),(.489,.131,.417),.012)
        for s in SIDES:
            rod("steel",(0,1.628,.118*s),(0,1.531,.118*s),.043,8)
        rod("mat",(0,.309,0),(0,1.308,0),.131,20)
        for i in range(15):
            ring("cast",(0,.34+i*.064,0),Y,.131,.013,20)
        lathe("ochre",(0,0,0),Y,[(0,.229),(.046,.226),(.151,.181),(.192,.171),
              (.273,.143),(.318,.139)],22)
        ring("cast",(0,.021,0),Y,.226,.018,22)
        rod("soot",(0,-.009,0),(0,.007,0),.201,22)
        bend("cast",[(.138,.224,0),(.297,.224,0),(.297,.063,0),(.194,.063,0)],.017)


def nozzle(x,y,z):
    """Cast hose tails, male half-couplings and the spanner lugs."""
    with local((x,y,z)):
        lathe("gilt",(0,0,0),Y,[(0,.066),(.025,.067),(.044,.062),(.056,.071),
              (.106,.071),(.111,.064),(.134,.062),(.151,.061),(.182,.058)],24)
        for j in range(5):
            ring("steel",(0,.012+j*.007,0),Y,.068,.002,24)
        for i in range(4):
            with local((0,.081,0),ry(i*pi/2)):
                box("gilt",(0,0,.071),(.038,.046,.024),.003)
                rod("steel",(0,0,.078),(0,0,.087),.008,6)
        rod("soot",(0,-.004,0),(0,.008,0),.052,22)
        ring("cast",(0,.163,0),Y,.06,.008,24)


def dryer():
    group("Drying")
    for s in SIDES:
        for t in SIDES:
            x,z=s*1.552,.301*t
            box("cast",(x,.046,z),(.182,.092,.226),.011)
            rod("steel",(x,.057,z),(x,3.122,z),.033,14)
            for u in SIDES:
                rod("gilt",(x+u*.062,.072,z),(x+u*.062,.103,z),.013,6)
        rod("cast",(s*1.552,3.122,-.346),(s*1.552,3.122,.346),.043,16)
        beam("steel",(s*1.552,.615,-.307),(s*1.552,1.291,.295),.042,.043)
    for t in SIDES:
        rod("cast",(-1.61,3.102,t*.173),(1.61,3.102,t*.173),.051,14)
        box("cast",(0,.22,.284*t),(3.21,.101,.049),.004)
    for j in range(15):
        box("steel",((j-7)*.201,.207,0),(.068,.019,.587),.002)
    for i in range(9):
        x=(i-4)*.316+.128
        h=.347+(i*17%9)*.103
        key=("ochre","linen","ochre","wine")[i%4]
        for s in SIDES:
            a=h if s>0 else .355
            box(key,(x,(a+3.187)/2,.227*s),(.122,3.187-a,.051),.013)
            for t in SIDES:
                box("cast",(x+t*.038,(a+3.175)/2,.252*s),(.011,3.086-a,.003),.001)
            for j in range(2):
                box("gilt" if j else "cast",(x,a+.038+j*.05,.228*s),(.141,.028,.061),.004)
            nozzle(x,a-.127,.227*s)
        box(key,(x,3.173,0),(.122,.044,.467),.011)
    box("cast",(0,2.64,.279),(.913,.206,.044),.006)
    lettering("cream","DRAIN  FIRST",(0,2.64,.302),.744,.097,"Sans",.003)


def hose_monitor(top):
    group("Rigging")
    with local((-1.407,top,-16.942)):
        stock("brick",(0,1.442,0),(2.097,2.884,2.411),.004)
        for s in SIDES:
            box("cast",(0,1.964,s*1.216),(1.619,1.251,.127),.008)
            for j in range(9):
                box("steel",(0,1.417+j*.134,s*1.286),(1.536,.047,.149),.005,rx(.39*s))
            for t in SIDES:
                box("terra",(t*.862,1.453,s*1.191),(.185,2.823,.237),.004)
        box("granite",(0,2.899,0),(2.273,.162,2.548),.009)
        box("roof",(0,3.032,0),(2.152,.171,2.462),.01)


def build(p):
    w,d=p["width"]/2,p["depth"]
    low,top=p["floors"][1]["y"],sum(q["height"] for q in p["floors"])
    for r in p["walls"]:
        wall(p,r,gate=engine_door)
    group("Grade")
    stock("brick",(0,-.68,-d/2),(2*w,1.33,d),collision="concrete")
    stock("paving",(0,-.011,-d/2),(2*w,.023,d))
    slab(dict(p,counter=p["dock"]),next(o for o in p["openings"] if o["id"]=="entry"))
    floor(p,low,-2.28,w-.05,-d+.05,-.05)
    floor(p,low,-w+.05,-2.28,-d+.05,-16.787)
    floor(p,low,-w+.05,-2.28,-5.90,-.05)
    flight(p)
    floor(p,top,-w+.05,w-.05,-d+.05,-.05)
    roof(p,0,d,top,True)
    hose_monitor(top)
    facade(p,top)
    service(p,"WATCH")
    engine_berth(w)
    for f in p["joinery"]:
        with local(f["at"],ry(radians(f["yaw"]))):
            dryer()
            solid(f["surface"],f["center"],f["size"])

