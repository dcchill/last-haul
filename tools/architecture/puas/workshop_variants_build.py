"""The watchmaker's iron frontage and the cycle club's ventilated gable."""
from math import cos,sin,atan2,pi,tau,hypot
from city_build import (X,Y,Z,V,SIDES,ANGLES,bend,beam,box,group,lathe,lettering,local,part,ring,
                        rod,rx,ry,rz,section,solid,stock,sash,doorway,apron)
from build import pier
from workshop_variants_furnish_build import joinery,dial,wheel


def face(p,r):
    floor=next(f for f in p["floors"] if f["id"]==r["floor"])
    y,t=floor["y"],r["thickness"]
    top=y+floor["height"]
    outer=t>.25
    def panel(a,b,l,h):
        if min(b-a,h-l)<.001:
            return
        x,v=(a+b)/2,(h+l)/2
        group("Shell")
        stock("brick" if outer else "plaster",(x,v,-t/2),(b-a,h-l,t),collision="concrete")
        if y:
            return
        group("Interiors")
        if outer:
            stock("wash",(x,v,-t-.004),(b-a,h-l,.008))
        if l:
            return
        if outer and r["face"]=="front":
            stock("umber_stone",(x,.274,.021),(b-a,.548,.042))
            box("granite",(x,.564,.027),(b-a,.039,.073),.003)
        for z in ([-t] if outer else [-t,0]):
            s=-1 if z else 1
            box("walnut",(x,.088,z+.015*s),(b-a,.176,.03),.003)
            box("pine",(x,.178,z+.019*s),(b-a,.023,.038),.002)
            if h>1.14 and r["face"] in ("east","west"):
                box("walnut",(x,.963,z+.017*s),(b-a,.093,.034),.004)
                if p["pattern"]=="watch":
                    stock("wood",(x,.549,z+.012*s),(b-a,.725,.024))
                    for j in range(round((b-a)/.506)):
                        box("walnut",(a+.213+j*.506,.561,z+.022*s),(.052,.723,.022),.003)
    with local((r["x"],0,r["z"]),ry(ANGLES[r["face"]])):
        start=-r["span"]/2
        for o in sorted((q for q in p["openings"] if q["run"]==r["id"]),key=lambda q:q["u"]):
            u,w,h,b=o["u"],o["width"],o["height"],o["at"][1]
            jamb=.052 if o["kind"] in ("door","passage") else 0
            left,right=u-w/2-jamb,u+w/2+jamb
            panel(start,left,y,top)
            panel(left,right,y,b)
            panel(left,right,b+h+jamb,top)
            if jamb:
                doorway(o,t)
            elif o["kind"]=="shopfront" or not outer:
                group("Glazing")
                part("glass",[(u+dx*w/2,b+dy*h,-t/2) for dx,dy in ((-1,0),(1,0),(1,1),(-1,1))],[(0,1,2,3)])
                solid("glass",(u,b+h/2,-t/2),(w,h,.026))
                group("Sashes")
                for s in SIDES:
                    box("pine",(u+s*(w/2-.043),b+h/2,-t/2),(.086,h,t+.051),.005)
                    box("pine",(u,b+h*(s+1)/2-s*.043,-t/2),(w,.086,t+.046),.005)
                if outer:
                    box("pine",(u,b+h-.398,-t/2),(w,.081,t+.078),.006)
                    for i in range(-4,5):
                        box("gilt",(u+.243*i,b+h-.211,-t/2),(.017,.322,.066))
                    box("granite",(u,b-.039,.064),(w+.217,.082,.237),.007)
                    lettering("gilt","TIMEPIECES",(u,2.258,-.137),1.599,.121,"Serif",.004)
                    box("gilt",(u,2.135,-.133),(1.837,.009,.009))
                else:
                    for i in (-1,1):
                        box("walnut",(u+i*w/6,b+h/2,-t/2),(.049,h-.042,t+.021),.004)
            else:
                sash(dict(o,floor="street"))
                if y:
                    group("Tenancy")
                    drop=h*(.319+.229*(cos(12*u+3*y)+1))
                    box("linen",(u,b+h-drop/2,-.369),(w+.081,drop,.019),.004)
                    rod("walnut",(u-w/2,b+h-drop,-.373),(u+w/2,b+h-drop,-.373),.018,10)
                    if r["face"]=="front":
                        box("wood",(u,b-.181,-.687),(w-.073,.368,.441),.006)
                        for j in range(3):
                            box(("wine","pine","umber")[j],(u-.172+.129*j,b+.159,-.616),
                                (.123,.317,.211),.002)
            start=right
        panel(start,r["span"]/2,y,top)


def decks(p):
    w,d=p["width"],p["depth"]
    watch=p["pattern"]=="watch"
    group("Shell")
    stock("brick",(0,-.606,-d/2),(w,1.178,d),collision="concrete")
    group("Interiors")
    stock("wood" if watch else "paving",(0,-.0085,-d/2),(w,.017,d))
    high=0
    for floor in p["floors"]:
        high+=floor["height"]
        stock("plaster",(0,high-.157,-d/2),(w-.21,.286,d-.201),collision="concrete")
        stock("wood",(0,high-.007,-d/2),(w-.14,.014,d-.134))
    group("Rafters")
    h=p["floors"][0]["clear"]
    if watch:
        for i in range(22):
            z=-.831-.962*i
            stock("walnut",(0,h-.094,z),(4.944,.189,.14),.005)
            for s in SIDES:
                box("cast",(s*2.362,h-.19,z),(.211,.04,.219),.004)
    else:
        # Steel joists bear either side of the transverse partition.
        for z in (-3.192,-7.612):
            for x,l in ((-2.616,5.608),(2.884,5.072)):
                box("cast",(x,h-.159,z),(l,.318,.071),.005)
                for y in (h-.307,h-.023):
                    box("pine",(x,y,z),(l,.053,.226),.004)
                for s in SIDES:
                    box("cast",(x+s*(l/2-.13),h-.363,z),(.254,.127,.269),.005)
                for j in range(11):
                    x0=x+(j-5)*.418
                    rod("steel",(x0,h-.237,z-.05),(x0,h-.237,z+.053),.019,8)
        for x in (-5.29,5.29):
            bend("cast",[(x,.018,-8.724),(x,2.143,-8.724),(x,2.143,-.687),(x,.018,-.687)],.031,.131)
            for z in (-8.724,-.687):
                rod("steel",(x,0,z),(x,.072,z),.055,14)
            for i in range(5):
                box("steel",(x,2.143,-.905-i*1.893),(.211,.082,.043),.004)


def clock():
    group("Clock")
    # Projecting, double-faced clock on a triangulated iron wall saddle.
    box("cast",(0,.129,.136),(.352,2.277,.271),.011)
    for s in SIDES:
        for y in (-.874,-.115,.817,1.177):
            rod("gilt",(.1*s,y,.247),(.1*s,y,.308),.029,6)
    for h in (-.59,1.079):
        beam("pine",(0,h,.251),(0,h,.867),.147,.083,.006)
        beam("cast",(0,h-.175,.267),(0,h,.862),.067,.053,.006)
        for v in (.362,.619):
            rod("gilt",(-.081,h,v),(.081,h,v),.016,8)
    with local((0,0,1.265)):
        box("pine",(0,.391,0),(.291,1.983,1.131),.011)
        box("cast",(0,-.606,0),(.447,.118,1.317),.007)
        box("pine",(0,-.709,0),(.368,.099,1.223),.004)
        box("cast",(0,1.408,0),(.46,.118,1.32),.006)
        box("gilt",(0,1.449,0),(.479,.021,1.352),.003)
        for s in SIDES:
            with local((.189*s,0,0),ry(s*pi/2)):
                dial(.522,87,-35,"pine")
                # The dial already carries 3, 6, 9 and 12 on both faces.
                for j in (1,2,4,5,7,8,10,11):
                    a=tau*j/12
                    lettering("cast",str(j),(.29*sin(a),.29*cos(a),-.006),
                              .071 if j>=10 else .047,.073,"Serif",.005)
                box("cast",(0,.584,.023),(1.079,.069,.096),.005)
                box("plaster",(0,.993,.014),(1.023,.697,.061),.006)
                lettering("pine","HALE",(0,1.059,.055),.778,.228,"Serif",.017)
                lettering("wine","WATCHES",(0,.824,.054),.774,.084,"Serif",.014)
                for j in SIDES:
                    x=.551*j
                    lathe("gilt",(x,0,.036),Y,[(-.556,.036),(-.476,.04),(-.439,.024),
                          (1.186,.022),(1.239,.041),(1.269,.043),(1.288,.034),(1.362,.048)],12)
                    with local((0,1.248,.054)):
                        beam("gilt",(0,-.027,.001),(.398*j,.016,.001),.015,.011,.002)
        section("pine",[(-.631,1.459),(.631,1.459),(0,1.709)],(0,0,0),.402,ry(pi/2))
        for s in SIDES:
            beam("pine",(0,1.465,.701*s),(0,1.725,-.015*s),.511,.057,.005)
        lathe("pine",(0,1.629,0),Y,[(0,.188),(.084,.137),(.181,.056),(.212,.084)],18)
        lathe("opal",(0,1.894,0),Y,[(-.089,.065),(-.053,.104),(.019,.122),(.093,.094),(.126,.021)],24)


def entrance(x,y,label):
    group("Ironwork")
    box("pine",(x,y,.081),(1.438,.313,.163),.008)
    lettering("cream",label,(x,y,.167),.781,.146,"Sans",.009)
    box("cast",(x,y+.26,.314),(1.787,.065,.749),.006,rx(.059))
    rod("opal",(x-.264,y+.191,.366),(x+.264,y+.191,.366),.048,12)
    for s in SIDES:
        box("cast",(x+s*.264,y+.203,.366),(.033,.108,.118),.006)
        beam("cast",(x+s*.804,y-.104,.05),(x+s*.804,y+.206,.562),.037,.047,.003)


def hale(p):
    for x in (-2.474,-.504,2.497):
        pier(x,0,.087,3.263)
    group("Cornice")
    box("pine",(0,3.548,.096),(5.476,.551,.206),.011)
    for y in (3.277,3.836):
        box("cast",(0,y,.156),(5.507,.087,.318),.005)
        box("gilt",(0,y,.316),(5.417,.026,.015),.003)
    lettering("cream","HALE   WATCH   REPAIR",(0,3.551,.21),4.43,.242,"Serif",.019)
    for x in (-2.479,2.479):
        stock("brick",(x,7.293,.057),(.399,6.812,.117),.004)
        for y in (4.067,7.461,10.391):
            box("granite",(x,y,.109),(.462,.153,.246),.007)
    for y in (4.145,7.469):
        box("redstone",(0,y,.053),(4.863,.138,.153),.005)
    entrance(-1.419,2.767,"1795")
    with local((-2.416,4.724,0)):
        clock()
    group("Cornice")
    for i in range(-7,8):
        x=i*.348
        box("cream",(x,10.497,.131),(.178,.216,.284),.005)
        box("pine",(x,10.561,.208),(.122,.111,.293),.004)
    for y,w,d,h in ((10.689,5.415,.634,.161),(10.793,5.499,.804,.059),(10.851,5.513,.859,.104)):
        box("pine",(0,y,.184),(w,h,d),.006)
    group("Roof")
    stock("roof",(0,10.873,-11.13),(5.52,.117,22.26),axes=rx(-.0138))
    for i in range(-4,5):
        box("steel",(.543*i,10.941,-11.13),(.018,.033,22.214),.003,rx(-.0138))
    for s in SIDES:
        x=s*2.658
        stock("brick",(x,10.977,-11.13),(.244,.634,22.26))
        box("granite",(x,11.323,-11.13),(.289,.072,22.268),.005)
        stock("brick",(0,10.964,-11.13+s*11.027),(5.116,.671,.206))
        box("granite",(0,11.343,-11.13+s*11.027),(5.106,.092,.259),.006)
    stock("brick",(2.091,11.582,-13.79),(.811,1.721,.651))
    box("granite",(2.091,12.482,-13.79),(.891,.109,.789),.007)
    for x in (1.894,2.287):
        lathe("redstone",(x,12.499,-13.79),Y,[(0,.168),(.249,.133),(.316,.158),(.361,.154)],16)
        rod("soot",(x,12.861,-13.79),(x,12.871,-13.79),.119,16)
    for z in (-5.643,-17.347):
        lathe("steel",(-1.421,10.948,z),Y,[(-.267,.308),(.251,.247),(.291,.319),(.406,.165),(.432,.046)],24)
    for s in SIDES:
        x=s*2.379
        bend("pine",[(x,10.884,-22.119),(x,10.884,-22.431),(x,-.072,-22.431),(x,-.178,-22.631)],.066,.118)
        for i in range(6):
            y=.665+1.893*i
            ring("steel",(x,y,-22.431),Y,.072,.011,14)
            box("cast",(x,y,-22.341),(.205,.061,.137),.003)
    group("Rear")
    # Open gravel light yard. Service plant anchored to the masonry above grade.
    for x in (-.676,.226):
        box("steel",(x,.452,-22.539),(.796,.593,.544),.011)
        rod("cast",(x,.45,-22.849),(x,.45,-22.795),.215,22)
        for r in (.061,.116,.165,.203):
            ring("steel",(x,.45,-22.858),Z,r,.009,22)
        solid("metal",(x,.452,-22.539),(.796,.593,.544))
        for s in SIDES:
            beam("cast",(x+s*.269,-.098,-22.257),(x+s*.269,.173,-22.736),.044,.044,.004)


def cycle(p):
    group("Crown")
    for i,x in enumerate((-5.373,-.113,5.373)):
        stock("brick",(x,4.032,.071),(.486,7.899,.137))
        for y in (.541,4.487,7.769):
            box("granite",(x,y,.117),(.591,.136,.276),.007)
    box("pine",(2.646,3.97,.097),(4.753,.814,.198),.012)
    for y in (3.543,4.396):
        box("cast",(2.646,y,.127),(4.841,.089,.342),.005)
    lettering("cream","CANAL  CYCLE",(2.646,4.005,.217),4.166,.387,"Sans",.023)
    box("steel",(-2.613,4.482,.091),(5.01,.156,.179),.007)
    lettering("ghost","WHEEL   WORKS",(-2.605,.361,.057),3.55,.164,"Sans",.016)
    entrance(3.816,2.721,"1809")
    with local((0,0,-11.38),ry(pi)):
        entrance(3.27,2.683,"LANE")
    group("Roof")
    rise,span=1.977,5.72
    angle=atan2(rise,span)
    for s in SIDES:
        z=-5.69+s*5.564
        section("brick",[(-span,7.883),(span,7.883),(0,9.911)],(0,0,z),.251)
        for i in SIDES:
            beam("granite",(0,9.984,z),(span*i,8.006,z),.201,.372,.005)
        box("granite",(0,7.887,z),(11.43,.183,.369),.006)
        x=s*span/2
        stock("roof",(x,8.902,-5.691),(hypot(span,rise),.131,11.016),axes=rz(-angle*s))
        for j in range(18):
            box("steel",(x,8.981,-.419-.619*j),(hypot(span,rise),.043,.021),.002,rz(-angle*s))
        rod("cast",(s*5.691,7.923,-11.298),(s*5.691,7.923,-.075),.083)
        bend("pine",[(s*5.691,7.892,-11.14),(s*5.691,7.892,-11.584),
                     (s*5.691,-.069,-11.584),(s*5.691,-.229,-11.79)],.062,.106)
    box("cast",(0,9.928,-5.69),(1.113,.867,5.81),.006)
    for s in SIDES:
        for i in range(6):
            box("pine",(.583*s,9.919+.077*i,-5.689),(.138,.048,5.796),.003,rz(.339*s))
        box("steel",(.365*s,10.482,-5.69),(.807,.083,6.02),.005,rz(-.314*s))
    group("Badge")
    rod("pine",(0,8.653,-.021),(0,8.653,.037),.621,36)
    with local((0,8.653,.09)):
        wheel(True)
        ring("gilt",(0,0,-.041),Z,.557,.021,36)
    for x in (-3.589,3.589):
        for j in range(4):
            box("cast",(x,8.117+.062*j,.046),(.768,.044,.089),.004,rx(.153))
    for x in (-1.77,-3.599):
        with local((x,1.536,-.528),ry(.291)):
            wheel(True)
            rod("cast",(-.425,0,0),(.425,0,0),.031)
            rod("cast",(0,0,0),(0,0,-.088),.024)
            rod("cast",(0,-1.511,-.088),(0,0,-.088),.024)
            box("cast",(0,-1.503,-.088),(.592,.068,.331),.008)
            solid("metal",(0,-.628,-.04),(.711,1.786,.265))
    lean_to()


def lean_to():
    # Roof bears on a ledger and individual dressed piers. Alley grade remains untouched.
    group("LeanTo")
    for x in (-.323,5.461):
        for z in (-14.962,-19.074):
            stock("brick",(x,.115,z),(.356,1.499,.371),.003,collision="concrete")
            box("granite",(x,.894,z),(.394,.086,.423),.006)
            h=3.956+.12*(z+11.38)
            stock("walnut",(x,(h+.937)/2,z),(.201,h-.937,.201),.006,collision="wood")
            for s in SIDES:
                box("cast",(x+.113*s,.971,z),(.038,.338,.206),.004)
                rod("steel",(x+.087*s,1.06,z),(x+.156*s,1.06,z),.017,6)
            beam("walnut",(x,h-.851,z),(x,h-.267,z+.622),.112,.13,.005)
        box("walnut",(x,3.294,-15.286),(.197,.264,7.816),.006,rx(-.1194))
    box("cast",(2.58,3.757,-11.469),(6.153,.215,.181),.006)
    for i in range(11):
        z=-11.605-i*.747
        box("wood",(2.58,3.991+.12*(z+11.38),z),(6.081,.159,.132),.004)
    stock("roof",(2.58,3.639,-15.338),(6.194,.079,8.017),axes=rx(-.1194))
    for j in range(11):
        box("steel",(-.346+j*.581,3.699,-15.338),(.032,.049,8.017),.003,rx(-.1194))
    box("steel",(2.581,3.339,-16.156),(1.348,.101,.239),.009,rx(-.1194))
    rod("opal",(2.063,3.284,-16.156),(3.093,3.284,-16.156),.038,14)
    for x in (2.043,3.119):
        box("cast",(x,3.346,-16.09),(.075,.16,.121),.004)
    for x in (1.291,3.899):
        rod("cast",(x-.876,2.814,-18.407),(x+.876,2.814,-18.407),.043)
        for u in (x-.764,x+.764):
            # Offset clamp bears on the penultimate roof joist at z=-18.328.
            rod("steel",(u,2.814,-18.407),(u,3.077,-18.407),.019)
            box("cast",(u,3.065,-18.375),(.124,.033,.163),.005)
            for s in SIDES:
                rod("steel",(u+s*.041,3.039,-18.328),(u+s*.041,3.098,-18.328),.012,6)
        solid("metal",(x,2.313,-18.458),(1.517,.964,.659))
        for j in range(4):
            u=x-.649+j*.379
            bend("steel",[(u,2.794,-18.407),(u,2.489,-18.407),(u,2.489,-18.494),(u,2.578,-18.494)],.011)
            with local((u,2.196,-18.458),ry(pi/2)):
                ring("soot",(0,0,0),Z,.329,.027,36)


def build(p):
    for r in p["walls"]:
        face(p,r)
    decks(p)
    (hale if p["pattern"]=="watch" else cycle)(p)
    for spec in p["aprons"]:
        apron(next(o for o in p["openings"] if o["id"]==spec["portal"]),spec)
    joinery(p)
