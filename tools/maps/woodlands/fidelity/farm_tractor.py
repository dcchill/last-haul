"""Cove Farm's open-station utility tractor. Build through ../fleet.py.

Original design in Godot metres, +Z nose, Y up. The axle heights include
tyre deflection at the four surveyed contact patches on this farm's grade.
"""
from math import pi, tau, sin, cos
from forms import X, Y, Z, V, SIDES, rx, ry, group, box, beam, bridge, lathe, ring, rod, bend, sweep

REAR, FRONT = -.956, 1.13
RED = 'farm_vermilion'
OAT = 'farm_enamel'
CAST = 'farm_cast'
TIRE = 'farm_tire'
DARK = 'fleet_trim'
RIM = 'fleet_steel'
RAW = 'farm_iron'
NUT = 'zinc'


def cleats(p):
    # Alternating traction bars. Shoulders roll down the carcass and the
    # leading edge tapers towards the centre. The two halves never cross.
    path = [(-.014,.074,.734),(.042,.031,.734),(.129,-.040,.722),
            (.174,-.100,.699),(.198,-.133,.654),(.201,-.139,.624)]
    for hand in SIDES:
        for j in range(15):
            phase = (j+.25*hand)*tau/15 + pi
            loops = []
            for x, lead, base in path:
                alpha = phase+lead/.76
                out, along = rx(alpha)@Y, rx(alpha)@Z
                origin = p+X*(x*hand)+out*base
                height = min(1., max(.09,(.215-x)*17))
                span = min(1.,(.245-x)*10)
                contour = [(-.030,-.043),(.011,-.035),(.042,-.019),(.048,.029),
                           (.039,.041),(.020,.045),(-.011,.043),(-.026,.035)]
                # Coordinates are [radial, circumferential], looking out +X.
                loops.append([origin+out*(r*height)+along*(z*span)
                              for r,z in contour[::hand]])
            bridge(TIRE,loops)


def wheel(s, rear):
    p = V((s*.842,.764,REAR)) if rear else V((s*.79,.405,FRONT))
    a, n = X*s, 60 if rear else 48
    if rear:
        profile = [(-.148,.396),(-.192,.454),(-.213,.556),(-.210,.608),
                   (-.182,.681),(-.148,.719),(-.086,.733),(.003,.736),
                   (.095,.732),(.147,.718),(.184,.686),(.205,.636),
                   (.214,.585),(.211,.528),(.191,.462),(.153,.396)]
        cleats(p)
        rings = [(.206,.517,.004),(.215,.566,.003),(.213,.598,.0035),(.198,.480,.005)]
    else:
        # Narrow, three-rib steering tyres on the undriven axle.
        profile = [(-.082,.222),(-.091,.267),(-.106,.322),(-.098,.371),
                   (-.080,.409),(-.065,.432),(-.047,.435),(-.040,.411),
                   (-.024,.411),(-.017,.442),(0.,.447),(.017,.442),
                   (.024,.411),(.040,.411),(.047,.435),(.065,.432),
                   (.080,.409),(.098,.371),(.106,.322),(.091,.267),(.082,.222)]
        rings = [(.104,.309,.004),(.102,.352,.003),(.089,.273,.005)]
    lathe(TIRE,p,a,profile,n,False)
    for x,r,b in rings:
        ring(TIRE,p+a*x,a,r,b,n)
    # Drop-centre rim, rolled lip and dished centre plate leave an open
    # crescent behind each bolted clamp. Rear discs have a deeper offset.
    k = 1. if rear else .57
    def spin(m, curve, caps=True):
        lathe(m,p,a,[(x*k,r*k) for x,r in curve],n,caps)
    spin(OAT,[(-.177,.419),(-.144,.414),(-.117,.395),(.112,.395),
              (.148,.415),(.178,.419),(.181,.408),(.172,.397),
              (.141,.395),(.117,.374),(.076,.368),(.048,.351),
              (-.043,.351),(-.077,.364),(-.121,.374),(-.15,.399),
              (-.173,.401),(-.177,.419)],False)
    spin(OAT,[(-.042,.311),(-.027,.322),(-.005,.318),(.011,.255),
              (.052,.222),(.100,.209),(.125,.181),(.138,.153),(.138,.063)])
    spin(RED,[(.125,.090),(.153,.091),(.168,.082),(.187,.075),(.194,.067)])
    ring(CAST,p+a*(.156*k),a,.090*k,.004,n//2)
    for i in range(8):
        b = rx(i*pi/4+.115)@Y
        c = p+b*(.116*k)+a*(.137*k)
        rod(CAST,c,c+a*.008,.022*k,10)
        rod(NUT,c+a*.007,c+a*(.030*k),.0165*k,6)
        if i%2 or rear:
            c = p+b*(.323*k)
            box(OAT,c,(.084*k,.083*k,.084*k),.008,rx(i*pi/4+.115))
            rod(RAW,c+a*(.041*k),c+a*(.066*k),.018*k,6)
    c = p+(rx(2.1)@Y)*(.371*k)+a*(.089*k)
    rod(DARK,c,c+(a*.049+Y*.018)*k,.008*k,8)


def fender(s):
    # A folded wheel guard with raised corrugation, wired hem and return
    # on the driver's side. Side brackets attach at the differential.
    section = [(.577,.555),(.577,.786),(.588,.825),(.611,.851),
               (.645,.864),(.727,.866),(.740,.873),(.759,.873),
               (.776,.865),(.908,.851),(.943,.833),(.953,.813),
               (.941,.811),(.933,.827),(.901,.840),(.644,.853),
               (.615,.841),(.597,.819),(.589,.783),(.589,.555)]
    def at(x,r,t):
        return V((s*x,.764+r*cos(t),REAR+r*sin(t)))
    # Looking from the rear the section runs clockwise on the right.
    bridge(OAT,[[at(x,r,-1.17+i*2.22/24) for x,r in section[::-s]] for i in range(25)])
    sweep(OAT,[at(.947,.811,-1.17+i*2.22/24) for i in range(25)],.010,8)
    for z in [-1.28,-.60]:
        beam(CAST,(s*.478,.82,REAR),(s*.561,1.417,z),.039,.057)
        rod(NUT,(s*.550,1.33,z),(s*.599,1.33,z),.018,6)
    bend(RAW,[(s*.643,1.611,-.91),(s*.566,1.75,-.88),
              (s*.566,1.747,-.48),(s*.61,1.432,-.45)],.016,.07)
    for y,z,t in [(1.611,-.91,.05),(1.432,-.45,.625)]:
        p = V((s*.618,y,z))
        box(RAW,p,(.084,.043,.07),.008,rx(t))
        rod(NUT,p+rx(t)@Y*.019,p+rx(t)@Y*.038,.014,6)
    box(RAW,(s*.753,1.252,-1.638),(.195,.074,.105),.012)
    rod(DARK,(s*.753,1.306,-1.615),(s*.753,1.306,-1.736),.060)
    lathe('fleet_tail',(s*.753,1.306,-1.736),-Z,[(0,.051),(.014,.05),(.022,.043)])
    # Amber marker in an outer crimped metal bezel.
    lathe(CAST,(s*.834,1.59,-1.111),Y,[(0,.046),(.062,.042),(.07,.057)])
    lathe('fleet_amber',(s*.834,1.66,-1.111),Y,[(0,.054),(.048,.050),(.058,.033)])


def running_gear():
    # Reduction housings, half shafts and ribbed rear differential.
    p = V((0,.764,REAR))
    lathe(CAST,p,X,[(-.371,.133),(-.264,.165),(-.211,.212),(-.162,.235),
                    (.165,.235),(.221,.207),(.277,.161),(.369,.133)])
    lathe(CAST,p+Z*.12,Z,[(0,.183),(.312,.174),(.335,.180),
                          (.461,.189),(.472,.215),(.635,.227),(.709,.242),(.86,.251)])
    for s in SIDES:
        lathe(CAST,p,s*X,[(.286,.181),(.326,.176),(.342,.143),(.511,.120),
                         (.53,.156),(.61,.16),(.627,.118),(.824,.108)])
        beam(CAST,(s*.156,.624,.042),(s*.155,.608,1.508),.097,.099,.009)
        for z in [.065,.645,1.24,1.34,1.445]:
            rod(RAW,(s*.186,.617,z),(s*.22,.617,z),.02,6)
        # Front pivot, kingpin and radius rod, with bent steering link.
        c = V((s*.584,.482,FRONT))
        beam(CAST,(0,.493,FRONT),c,.103,.091,.009)
        lathe(CAST,c,Y,[(-.118,.067),(-.037,.058),(-.011,.072),(.092,.066),(.145,.056)])
        rod(RAW,c-Y*.077,(s*.794,.405,FRONT),.054)
        beam(CAST,c+Y*.131,c+Y*.11-Z*.211,.041,.040)
        rod(CAST,c-X*(s*.12),(s*.207,.613,-.364),.030)
        rod(RAW,c-Z*.211+Y*.11,(s*.354,.705,-.069),.018)
        rod(NUT,c+Y*.138,c+Y*.164,.032,6)
    rod(RAW,(-.585,.583,.92),(.585,.583,.92),.016)
    rod(CAST,(0,.494,1.012),(0,.494,1.285),.103)
    ring(NUT,(0,.494,1.276),Z,.077,.009)
    # Link arms and drawbar. Lift cylinders stay exposed under the seat.
    for s in SIDES:
        end = V((s*.387,.398,-1.817))
        beam(RAW,(s*.212,.623,-1.07),end,.042,.068,.004)
        ring(RAW,end,X,.051,.020,18)
        rod(CAST,(s*.178,.894,-.980),(s*.305,.802,-1.404),.04)
        rod(CAST,(s*.305,.802,-1.404),(s*.155,.812,-1.45),.038)
        ring(RAW,(s*.305,.802,-1.404),X,.049,.014,14)
        rod(NUT,(s*.305,.802,-1.404),(s*.344,.463,-1.62),.022)
        rod(CAST,(s*.305,.802,-1.404),(s*.327,.587,-1.54),.036)
        rod(NUT,(s*.274,.81,-1.404),(s*.349,.81,-1.404),.019,6)
    beam(CAST,(0,.569,-1.),(0,.432,-1.84),.110,.041)
    box(CAST,(0,.910,-1.185),(.318,.097,.173),.018)
    for s in SIDES:
        box(RAW,(s*.06,.977,-1.201),(.024,.119,.154),.01)
    rod(RIM,(-.101,.996,-1.234),(.109,.996,-1.234),.022)
    ring(RAW,(.106,1.001,-1.231),Z,.035,.005,12)
    ring(RAW,(0,.432,-1.876),Y,.044,.018,18)
    lathe(RAW,(0,.70,-1.13),-Z,[(0,.106),(.093,.104),(.121,.064),(.177,.064)])


def engine():
    # A four-cylinder block on longitudinal bearers. Leave daylight through
    # the radiator fan bay and around the accessory drive and battery tray.
    lathe(CAST,(0,.804,-.116),Z,[(0,.244),(.057,.264),(.082,.255),(.166,.231),(.211,.225)])
    box(CAST,(0,.838,.516),(.415,.401,.884),.048)
    box(CAST,(0,.580,.511),(.298,.137,.705),.027)
    box(RED,(0,1.036,.529),(.437,.092,.914),.015)
    box(CAST,(0,1.138,.523),(.293,.125,.846),.044)
    for s in SIDES:
        for z in [.149,.338,.530,.722,.913]:
            rod(NUT,(s*.211,1.031,z),(s*.232,1.031,z),.014,6)
            box(CAST,(s*.197,.817,z),(.046,.230,.034),.011)
        # Engine mounts and cast steering gear under the cowl.
        lathe(CAST,(s*.186,.779,-.089),s*X,[(0,.100),(.122,.092),(.153,.071)])
        rod(CAST,(s*.331,.779,-.089),(s*.358,.666,-.064),.043)
        rod(NUT,(s*.341,.774,-.089),(s*.383,.774,-.089),.025,6)
        # Finned radiator, flange and hose unions.
        box(RAW,(s*.264,.986,1.263),(.038,.642,.138),.011)
        bend(DARK,[(s*.139,1.067,.915),(s*.163,1.18,.99),
                   (s*.162,1.219,1.163),(s*.171,1.209,1.277)],.037)
        rod(RIM,(s*.164,1.213,1.117),(s*.166,1.216,1.144),.041)
    box(DARK,(0,.992,1.275),(.526,.604,.12),.018)
    for i in range(9):
        rod(RAW,(-.252,.759+i*.051,1.211),(.252,.759+i*.051,1.211),.008,6)
    # Exhaust manifold into a mounting flange and a seam-welded muffler.
    for z in [.228,.419,.611,.802]:
        bend(RAW,[(.189,1.023,z),(.254,1.023,z),(.284,.935,z)],.035)
        rod(CAST,(.210,1.023,z),(.236,1.023,z),.050,8)
        rod(CAST,(.283,.917,z),(.283,.964,z),.044,10)
    lathe(RAW,(.289,.931,.19),Z,[(0,.043),(.044,.055),(.618,.062),(.671,.045)])
    for z in [.196,.84]:
        ring(CAST,(.289,.931,z),Z,.061,.012,16)
    bend(RAW,[(.289,.931,.823),(.291,.931,.978),(.437,.935,1.007),(.437,1.315,1.007)],.041,.084)
    lathe(RAW,(.437,1.142,1.007),Y,[(0,.044),(.175,.044),(.188,.066),
          (.205,.072),(.81,.072),(.823,.070),(.844,.043),(.855,.036),(1.184,.036),
          (1.184,.029),(1.063,.029)],18)
    for y,r in [(1.193,.043),(1.358,.073),(1.942,.073),(2.288,.037)]:
        ring(RIM,(.437,y,1.007),Y,r,.005,18)
    beam(RIM,(.331,1.414,1.007),(.446,1.414,1.007),.028,.032)
    rod(RIM,(.406,2.321,.964),(.468,2.321,.964),.009,10)
    box(RAW,(.437,2.320,.945),(.027,.026,.054),.006,rx(-.25))
    rod(RAW,(.437,2.327,1.013),(.437,2.337,1.012),.048)
    # Spin-on oil filter, starter, finned alternator and V belt.
    lathe(OAT,(.246,.681,.233),Y,[(0,.046),(.018,.064),(.218,.064),(.231,.061)],18)
    ring(CAST,(.246,.912,.233),Y,.062,.008)
    rod(CAST,(.166,.912,.233),(.258,.912,.233),.067)
    lathe(RAW,(.244,.772,.378),Z,[(0,.048),(.021,.057),(.285,.057),(.298,.042)],18)
    lathe(RIM,(.191,.829,.848),Z,[(0,.067),(.027,.091),(.168,.091),
                                  (.184,.082),(.196,.043),(.237,.043)],18)
    for i in range(14):
        d = V((.092*cos(i*tau/14),.092*sin(i*tau/14),0))
        rod(RAW,V((.191,.829,.888))+d,V((.191,.829,.995))+d,.008,6)
    lathe(CAST,(0,.744,.909),Z,[(0,.09),(.106,.071),(.12,.097),(.187,.097)])
    for side in SIDES:
        beam(DARK,(0,.744+side*.092,1.071),(.191,.829+side*.043,1.071),.009,.021)
    bend(DARK,[(.251,.781,.37),(.278,.735,.327),(.342,.761,.214),(.332,.852,.104),
               (.291,1.098,.168),(.232,1.248,.118)],.012,.084)
    for z in [.397,.646]:
        ring(CAST,(.244,.772,z),Z,.057,.008,16)
    for y in [.699,.872,.891]:
        ring(RED,(.246,y,.233),Y,.064,.005,14)
    # Bell housing access plate, retaining bolts and exposed hard lines.
    box(CAST,(.237,.884,-.098),(.027,.201,.220),.012)
    for y in [.817,.948]:
        for z in [-.165,-.031]:
            rod(NUT,(.244,y,z),(.273,y,z),.014,6)
    for i in range(2):
        bend(RIM,[(.181,1.092,.441+i*.095),(.263,1.12,.441+i*.095),
                  (.271,1.101+i*.028,.338),(.272,1.101+i*.028,-.084),
                  (.241,.966,-.104-i*.035)],.008,.033,7)
    for z in [.083,.319]:
        rod(CAST,(.268,1.086,z),(.269,1.145,z),.016,8)
    bend(DARK,[(.149,.84,.871),(.307,.874,.903),(.365,1.092,1.234),
               (.409,1.257,1.355)],.011,.053,7)
    # Injection pump and the individual lines to the head on the other side.
    box(CAST,(-.246,.832,.569),(.13,.132,.393),.021)
    for i in range(4):
        z = .430+i*.092
        rod(RIM,(-.267,.878,z),(-.267,.919,z),.019,6)
        bend(RIM,[(-.267,.916,z),(-.283,1.105,z),(-.201,1.121,.222+i*.192),
                  (-.106,1.067,.222+i*.192)],.008,.041,7)
    lathe(RAW,(-.268,.808,.192),Y,[(0,.068),(.015,.081),(.34,.081),(.364,.055)])
    for y in [.893,1.102]:
        ring(OAT,(-.268,y,.192),Y,.082,.009)
    # Clamped air cleaner with a mushroom-top intake.
    bend(DARK,[(-.262,1.16,.192),(-.261,1.207,.192),(-.228,1.284,.34)],.045)
    lathe(RAW,(-.226,1.535,.343),Y,[(0,.073),(.062,.062),(.077,.035),
                                      (.348,.035),(.379,.077),(.418,.082),(.424,.103),
                                      (.440,.102),(.463,.068),(.468,.020)])
    ring(RIM,(-.226,1.952,.343),Y,.081,.008)


def headlight(s):
    p = V((s*.436,1.307,1.382))
    beam(CAST,(s*.305,1.274,1.353),p,.048,.045)
    lathe(RED,p,Z,[(-.149,.035),(-.123,.063),(-.083,.082),(-.030,.099),(.019,.101)],28)
    lathe(RIM,p,Z,[(.014,.102),(.042,.099),(.052,.089),(.042,.078)],28)
    lathe(OAT,p,Z,[(.041,.084),(.054,.078),(.069,.052),(.074,.021)],28)
    for i in range(-3,4):
        x = i*.019
        h = (.072**2-x**2)**.5
        sweep(RIM,[p+V((x,y*h,.076-3.66*(x*x+(y*h)**2))) for y in [-1,-.5,0,.5,1]],.003,6)


def badge(s):
    # Riveted model-number plate on the flat portion of the bonnet.
    p = V((s*.358,1.423,.651))
    rotation = ry(s*.0102)
    box(RIM,p,(.019,.105,.347),.008,rotation)
    box(DARK,p+s*X*.009,(.010,.090,.333),.004,rotation)
    for dz in [-.147,.147]:
        q = p+rotation@Z*dz
        rod(NUT,q,q+s*X*.017,.006,6)
    for dz,points in [
        (-.067,[(.016,.023),(.011,.029),(-.007,.029),(-.019,.013),
                (-.019,-.019),(-.012,-.028),(.012,-.028),(.019,-.019),
                (.019,-.006),(.012,.001),(-.017,.001)]),
        (0.,[(-.019,.017),(-.012,.029),(.012,.029),(.019,.019),
              (.019,.008),(-.018,-.021),(-.018,-.028),(.021,-.028)]),
        (.067,[(-.019,.017),(-.012,.029),(.012,.029),(.019,.017),
               (.019,-.017),(.012,-.029),(-.012,-.029),(-.019,-.017),(-.019,.017)])]:
        path = [p+rotation@V((s*.017,y,-s*(dz+u+y*.13))) for u,y in points]
        sweep(OAT,path,.0055,7)


def bonnet():
    # Rolled crown, straight beltline, drawn front corners. The top has its
    # own lift seam. The exposed motor occupies the open bay below the skirt.
    stations = [(-.358,.218,1.379,1.532),(-.292,.274,1.236,1.579),
                (-.221,.333,1.196,1.612),(-.146,.349,1.207,1.633),
                (.18,.358,1.212,1.64),(1.256,.369,1.221,1.622),
                (1.437,.360,1.214,1.608),(1.513,.346,1.207,1.583),
                (1.573,.321,1.207,1.548),(1.598,.288,1.207,1.511),
                (1.615,.239,1.207,1.471)]
    loops = []
    for z,w,low,h in stations:
        contour = [(w-.042,low),(w-.007,low+.011),(w,low+.026),
                   (w,low+.057),(w-.006,low+.061),(w-.006,h-.143),
                   (w-.015,h-.092),(w-.042,h-.054),(w-.093,h-.025),(w*.45,h-.006)]
        loops.append([V((x,y,z)) for x,y in contour+[(0,h)]+[(-x,y) for x,y in contour[::-1]]])
    bridge(RED,loops)
    # Edge of hood service door, piano hinge and filler.
    for s in SIDES:
        sweep(CAST,[V((s*w*.454,h-.005,z)) for z,w,low,h in stations[2:-2]],.004,6)
        sweep(OAT,[V((s*(w-.004),low+.086,z)) for z,w,low,h in stations[2:-3]],.009,7)
        badge(s)
        for z in [.03,.81,1.24]:
            rod(RIM,(s*.16,1.635-z*.015,z-.039),(s*.16,1.635-z*.015,z+.042),.008,8)
        for i in range(6):
            z = .133+i*.041
            box(CAST,(s*(.353+z*.012),1.40,z),(.012,.102,.024),.006,rx(-.21))
            box(RED,(s*(.361+z*.012),1.40,z-.011),(.016,.104,.013),.006,rx(-.21))
        for z in [-.077,1.16]:
            c = V((s*(.352+z*.013),1.232+z*.009,z))
            box(RAW,c,(.023,.112,.041),.006)
            rod(NUT,c+Y*.036-X*.019,c+Y*.036+X*.019,.011,6)
            beam(RIM,c-Y*.047,c-Y*.089+X*(s*.016),.014,.02)
        headlight(s)
    lathe(CAST,(0,1.618,.622),Y,[(0,.072),(.031,.071),(.034,.058)])
    lathe(RIM,(0,1.650,.622),Y,[(0,.079),(.011,.082),(.032,.076),(.038,.052)])
    # Deep flanged nose and recessed radiator with shaped grille bars.
    def face(h,w,y0,z):
        side = [(w-.054,y0),(w-.024,y0+.012),(w,y0+.054),
                (w+.019,h-.170),(w+.012,h-.092),(w-.012,h-.049),
                (w-.049,h-.017),(w*.49,h-.004)]
        return [V((x,y,z)) for x,y in side+[(0,h)]+[(-x,y) for x,y in side[::-1]]]
    bridge(RED,[face(1.294,.291,.631,1.299),face(1.295,.329,.639,1.430),
                face(1.282,.296,.641,1.560),face(1.261,.246,.678,1.611)])
    bridge(DARK,[face(1.443,.277,.677,1.600),face(1.433,.273,.691,1.626)])
    sweep(OAT,face(1.449,.281,.682,1.624),.017,10,True)
    for i in range(-10,11):
        x = i*.0249
        bottom = .704+.018*(i/10)**8
        top = 1.425-.027*(i/10)**4-.008*(i/10)**10
        box(RAW,(x,(top+bottom)/2,1.634),(.008,top-bottom,.022),.002)
    for j in range(11):
        y = .723+.064*j
        w = .262+.013*j/11.
        sweep(OAT,[V((w*x,y,1.63+.034*(1.-x*x))) for x in [-1,-.63,0,.63,1]],.009,7)
    box(RED,(0,1.071,1.674),(.042,.737,.029),.012)
    lathe(RAW,(0,1.411,1.622),Z,[(0,.058),(.063,.055),(.075,.045)])
    ring(OAT,(0,1.411,1.689),Z,.045,.005,18)
    for s in SIDES:
        beam(OAT,(0,1.392,1.698),(s*.027,1.428,1.698),.007,.008)
        # Bent stock bolted to each side of the weight carrier.
        beam(RAW,(s*.187,.573,1.277),(s*.347,.582,1.766),.075,.099)
        for i in range(3):
            rod(NUT,(s*(.267+.063*i),.58,1.79),(s*(.267+.063*i),.58,1.836),.017,6)
    box(CAST,(0,.575,1.752),(1.219,.139,.125),.012)
    box(RAW,(0,.538,1.749),(1.237,.027,.151),.007)
    for i in range(-3,4):
        box(RAW,(i*.064,.582,1.794),(.054,.195,.152),.012)
    ring(RIM,(0,.469,1.773),Y,.054,.016,16)


def operator_station():
    # Sloped binnacle below the steering sector. Three inset, crimped
    # dials show individual hands and large graduations at arm's reach.
    box(RED,(0,1.113,-.143),(.469,.528,.287),.054)
    box(CAST,(0,1.390,-.274),(.482,.281,.132),.046,rx(.372))
    axis = V((0,.36,-.933)).normalized()
    for x,r in [(0,.074),(.144,.041),(-.144,.041)]:
        p = V((x,1.405,-.341))
        rod(DARK,p-axis*.035,p+axis*.013,r)
        ring(RIM,p+axis*.013,axis,r,.005,24)
        for j in range(-4,5):
            d = rx(.368)@V((sin(j*.545),cos(j*.545),0))
            rod(OAT,p+d*r*.71+axis*.014,p+d*r*.92+axis*.014,.002,5)
        tip = rx(.368)@V((-.441,.693,0))*r
        rod('fleet_amber',p+axis*.015,p+tip+axis*.015,.003,6)
        rod(RIM,p,p+axis*.018,.008)
    hub = V((0,1.608,-.572))
    a = V((0,.844,-.536)).normalized()
    lathe(CAST,hub,a,[(-.677,.057),(-.338,.039),(-.129,.031),(-.113,.028)])
    lathe(RIM,hub,a,[(-.145,.019),(-.03,.019),(-.009,.038),(.024,.036)])
    ring(DARK,hub,a,.222,.015,40)
    for j in range(3):
        v = X*cos(j*tau/3)+a.cross(X)*sin(j*tau/3)
        beam(RAW,hub-a*.013,hub+v*.220,.021,.015)
    lathe(DARK,hub,a,[(.021,.037),(.039,.033),(.044,.026)])
    # Seat mounted on a rising leaf spring and pivot pin. The compressed
    # cushion turns up into side bolsters, with a separate rolled edge.
    sweep(RAW,[V((0,.948,-.78)),V((0,.98,-.966)),V((0,1.034,-1.123)),
               V((0,1.102,-1.181))],.034)
    rod(CAST,(-.18,1.093,-1.164),(.18,1.093,-1.164),.036)
    for s in SIDES:
        bend(CAST,[(s*.141,1.087,-1.077),(s*.141,1.101,-1.388),
                   (s*.141,1.432,-1.487)],.022,.074)
    loops = []
    for z,w,up in [(-1.419,.192,.06),(-1.371,.264,.028),(-1.267,.286,.003),
                   (-1.014,.273,0),(-.953,.26,.008),(-.934,.224,.012)]:
        outline = [(w-.042,.022),(w,.071),(w,.108),(w-.024,.122),
                   (w-.054,.117),(.146,.071),(0,.061)]
        outline += [(-x,y) for x,y in outline[-2::-1]]+[(0,0)]
        loops.append([V((x,1.102+up+y,z)) for x,y in outline])
    bridge('rubber',loops)
    for j in [3,-5]:
        sweep(DARK,[row[j] for row in loops],.006,7)
    box('rubber',(0,1.365,-1.404),(.545,.259,.099),.049,rx(-.22))
    for i in range(-2,3):
        box(DARK,(i*.077,1.371,-1.36),(.012,.178,.012),.005,rx(-.22))
    # Gear and draft control levers with rubber gaiters.
    for p,d in [(V((.057,.948,-.576)),V((.16,.27,-.014))),
                (V((-.181,.862,-.683)),V((-.131,.249,-.149)))]:
        lathe(CAST,p,Y,[(-.107,.059),(-.01,.056),(-.005,.064),(.008,.061)],14)
        lathe(DARK,p,Y,[(0,.053),(.023,.037),(.026,.043),(.044,.027),(.051,.032),(.077,.019)])
        rod(RIM,p+Y*.04,p+d,.010)
        lathe(DARK,p+d,Y,[(-.021,.021),(0,.036),(.029,.034),(.046,.019)],14)
    for s in SIDES:
        # Perforated steps made from individual grating ribs held by
        # fore and aft angles. The pedals sit inboard of the step well.
        for z in [-.36,-.03]:
            bend(CAST,[(s*.174,.691,z),(s*.508,.608,z),(s*.619,.366,z),
                       (s*.829,.366,z)],.019,.033)
        for i in range(7):
            x = s*(.622+.033*i)
            box(RAW,(x,.381,-.189),(.023,.027,.386),.004)
        box(CAST,(s*.392,.649,-.335),(.256,.039,.648),.009)
        for i in range(7):
            box(RAW,(s*.410,.672,-.591+.078*i),(.176,.014,.014),.004)
        beam(CAST,(s*.255,.701,-.038),(s*.391,.772,-.197),.025,.04)
        box(RAW,(s*.411,.779,-.211),(.083,.027,.114),.008,rx(.325))
    # A steel toolbox on one mudguard. Has no inventory or interaction.
    box(CAST,(-.436,1.297,-1.017),(.256,.187,.382),.019)
    box(RED,(-.436,1.402,-1.017),(.272,.049,.391),.013)
    box(RIM,(-.436,1.362,-.817),(.058,.081,.018),.006)
    bend(RAW,[(-.436,1.424,-1.106),(-.436,1.48,-1.106),
              (-.436,1.48,-.93),(-.436,1.424,-.93)],.009,.03)


def tractor():
    group('tractor')
    running_gear()
    for s in SIDES:
        wheel(s,True)
        wheel(s,False)
        fender(s)
    engine()
    bonnet()
    operator_station()
