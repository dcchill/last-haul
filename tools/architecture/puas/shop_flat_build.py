"""Rowan Remedies. Iron shop front, held-over flat and back court."""
from math import cos, pi, radians, sin, tau
from city_build import (ANGLES, X, Y, Z, beam, bend, box, group, lathe, lettering, local,
                        ring, rod, rx, ry, rz, section, solid, stock, doorway, sash, apron)
from forms import sweep
from boarding_build import glass, drape
from east_flight_build import flight
from trade_interiors import paperwork, wash_stand
from lunch_build import elevation
from lunch_furnish_build import wc


def decks(p):
    d = p["depth"]
    left,end,right,front = p["stairs"][0]["rect"]
    group("Shell")
    stock("brick",(0,-.468,-d/2),(5.40,.912,d),collision="concrete")
    group("Interiors")
    stock("tile",(0,-.004,-d/2),(5.364,.016,d-.031))
    # Stop the first floor at the stair trimmer. The attic and roof
    # remain continuous across both the landing and stairwell.
    for floor in p["floors"]:
        h = floor["y"]+floor["height"]
        panels = [(-2.61,2.61,-d+.11,-.1)]
        if floor["id"]=="street":
            panels = [(-2.61,right,-d+.11,end),(right,2.61,-d+.11,-.1)]
        for l,r,b,a in panels:
            x,z = (l+r)/2,(a+b)/2
            group("Shell")
            stock("plaster",(x,h-.156,z),(r-l,.288,a-b),collision="concrete")
            stock("wood",(x,h-.006,z),(r-l,.012,a-b))
            if floor["id"]=="street":
                group("Ceiling")
                for i in range(int((a-b)/.812)):
                    box("cream",(x,h-.315,b+i*.812),(r-l,.03,.036),.003)
                for i in range(int((r-l)/.817)):
                    box("cream",(l+i*.817,h-.314,z),(.032,.028,a-b),.003)
    group("Interiors")
    box("walnut",((left+right)/2,3.597,end-.033),(right-left,.327,.102),.006)
    box("walnut",(right,3.593,(end-.3)/2),(.074,.332,-end-.3),.004)
    for room in p["rooms"]:
        if room["id"] in ("bath","kitchen"):
            l,b,r,a = room["rect"]
            stock("tile" if room["id"]=="bath" else "checkers",
                  ((l+r)/2,3.751,(a+b)/2),(r-l,.007,a-b))


def storefront(o):
    x,y,w,h = o["u"],o["at"][1],o["width"],o["height"]
    if o["id"]!="transom":
        glass(x,y+h/2,-.134,w,h)
    group("Leads")
    for s in (-1,1):
        box("pine",(x+s*(w/2-.033),y+h/2,-.137),(.066,h,.349),.005)
        box("pine",(x,y+h*(1+s)/2,-.137),(w+.074,.067,.348),.005)
        box("gilt",(x+s*(w/2-.071),y+h/2,-.073),(.012,h,.026),.002)
    # Soldered fan with an amber hub fixed to the meeting rail.
    spring = 2.57
    box("pine",(x,spring,-.138),(w,.068,.358),.004)
    box("gilt",(x,spring,.046),(w,.013,.023),.001)
    for i in range(9):
        a = pi*(i+.5)/9
        length = min((w/2-.044)/max(abs(cos(a)),.001),.361/sin(a))
        rod("cast",(x,spring,-.099),(x+length*cos(a),spring+length*sin(a),-.099),.009,7)
    for r in (.14,.279):
        sweep("gilt",[(x+r*cos(i*pi/20),spring+r*sin(i*pi/20),-.096) for i in range(21)],.009,7)
    section("ochre",[(x+.138*cos(i*pi/18),spring+.138*sin(i*pi/18)) for i in range(19)],
            (0,0,-.09),.012)
    if o["id"]=="transom":
        return
    box("pine",(x,.311,.027),(w+.204,.617,.067),.008)
    box("cast",(x,.344,.066),(w-.054,.427,.036),.006)
    box("pine",(x,.344,.094),(w-.14,.339,.038),.006)
    for s in (-1,1):
        box("gilt",(x+.429*s,.344,.115),(.011,.283,.009),.001)
        box("gilt",(x,.344+.134*s,.115),(.857,.011,.009),.001)
        rod("steel",(x+s*.446,.604,.121),(x+s*.446,.604,.129),.012,8)
    box("granite",(x,.048,.067),(w+.268,.096,.244),.009)
    box("granite",(x,.609,.061),(w+.229,.088,.259),.009,rx(.03))
    box("walnut",(x,.628,-.256),(w+.107,.081,.423),.006)
    box("pine",(x,1.589,-.108),(.029,1.856,.064),.002)
    box("pine",(x,2.063,-.108),(w,.037,.064),.002)
    # Gold leaf lettering on the inside of the display glass.
    lettering("gilt","PRESCRIPTIONS" if x>0 else "SUNDRIES",(x,2.305,-.111),w-.25,.113,"Serif",.003)
    for y in (2.166,2.445):
        box("gilt",(x,y,-.106),(w-.175,.009,.007),.001)


def wall(p,row):
    """Layered front, private rear loft and lighted living-room sash."""
    t,face = row["thickness"],row["face"]
    if face not in ("front","rear") or t<.2 or row["id"]=="street_rear":
        elevation(p,row)
        return
    floor = next(q for q in p["floors"] if q["id"]==row["floor"])
    base = floor["y"]
    def panel(x1,x2,y1,y2):
        if min(x2-x1,y2-y1)<.001:
            return
        x,y = (x1+x2)/2,(y1+y2)/2
        group("Shell")
        stock("brick",(x,y,-.15),(x2-x1,y2-y1,.3),collision="concrete")
        if face=="front":
            group("Coating")
            stock("stucco" if base else "pine",(x,y,.008),(x2-x1,y2-y1,.016))
        group("Interiors")
        stock("plaster",(x,y,-.306),(x2-x1,y2-y1,.012))
        if y1==base:
            box("walnut",(x,base+.079,-.327),(x2-x1,.158,.035),.003)
    with local((row["x"],0,row["z"]),ry(ANGLES[face])):
        cuts = [o for o in p["openings"] if o["run"]==row["id"]]
        cursor = -row["span"]/2
        for o in sorted(cuts,key=lambda r:r["u"]):
            passage = o["kind"] in ("door","passage")
            x,y,w = o["u"],o["at"][1],o["width"]
            a,b = x-w/2-.052*passage,x+w/2+.052*passage
            cap = base+floor["height"]
            panel(cursor,a,base,cap)
            panel(a,b,base,y)
            high = y+o["height"]+.052*passage
            if o["id"]=="shop":
                # Solid fan panel over the doorway mirrors the side lights.
                with local((0,0,.147)):
                    storefront(dict(o,id="transom",at=[0,2.571,0],height=.38))
            panel(a,b,high,cap)
            if passage:
                doorway(o,.30)
            elif o["kind"]=="shopfront":
                storefront(o)
            else:
                sash(dict(o,floor="street"))
                group("Window")
                top = y+o["height"]
                if o["floor"]=="attic":
                    # Individual shade boxes stay inside the blind party walls.
                    # The adjoining sash has its own overlapping light stop.
                    group("Tenancy")
                    drop = (.73 if x<0 else .58 if x>0 else .84)*o["height"]
                    box("linen",(x,top-drop/2,-.349),(w+.045,drop,.014),.003)
                    rod("walnut",(x-w/2,top-drop,-.341),(x+w/2,top-drop,-.341),.015)
                    box("umber",(x,y+o["height"]/2,-1.279),(w+.35,o["height"]+.618,.052))
                    for s in (-1,1):
                        box("umber",(x+s*(w/2+.146),y+o["height"]/2,-.774),
                            (.041,o["height"]+.634,1.021))
                    group("Window")
                if face=="front":
                    for z,d,h,dy,key in ((.059,.125,.12,.061,"pine"),(.076,.182,.047,.135,"cast"),
                                         (.085,.237,.051,.183,"cream")):
                        box(key,(x,top+dy,z),(w+.24+d,h,d),.004)
                    for j in range(-5,6):
                        box("cream",(x+j*.119,top+.071,.13),(.064,.069,.044),.003)
                if o["floor"]=="flat":
                    group("Shade")
                    rod("walnut",(x-.69,top+.108,-.389),(x+.69,top+.108,-.389),.013)
                    pull={"flat_front_0":.52,"flat_front_1":.88,"flat_front_2":.38,
                          "flat_rear_0":.65,"flat_rear_1":.17}[o["id"]]
                    drape((x,top+.099,-.389),w,o["height"]+.191,pull)
                    for side in (-1,1):
                        rod("gilt",(x+side*.62,top+.108,-.311),(x+side*.62,top+.108,-.397),.015)
            cursor = b
        panel(cursor,row["span"]/2,base,base+floor["height"])


def facade():
    group("Castings")
    for x in (-2.441,-.826,.958,2.471):
        with local((x,0,.05)):
            box("granite",(0,.079,0),(.296,.158,.343),.011)
            box("pine",(0,.371,0),(.229,.442,.232),.007)
            lathe("pine",(0,0,0),Y,[(.547,.122),(.595,.136),(.621,.129),(.641,.106),(.675,.114),
                (.739,.083),(.782,.079),(2.69,.077),(2.722,.099),(2.76,.091),
                (2.841,.116),(2.875,.126),(2.928,.106),(2.957,.138),(3.011,.139)],24)
            for i in range(13):
                a = tau*i/13
                rod("pine",(.079*cos(a),.774,.079*sin(a)),(.079*cos(a),2.713,.079*sin(a)),.013,7)
            for y,r in ((.63,.114),(2.746,.098),(2.869,.124)):
                ring("gilt",(0,y,0),Y,r,.008,20)
            box("cast",(0,3.025,0),(.31,.086,.319),.006)
            for s in (-1,1):
                for y in (.207,.527):
                    rod("gilt",(s*.076,y,.111),(s*.076,y,.126),.011,8)
            solid("metal",(0,1.507,0),(.194,3.01,.219))
    # Double-leaf door held open against the outer cheeks. The small
    # latch guard, scuffs near the closer and opposing pulls remain.
    for s in (-1,1):
        u = .111+s*.799
        with local((u,0,-.389),ry(-s*pi/2)):
            glass(0,1.354,0,.512,1.417)
            group("Castings")
            for end in (-1,1):
                box("pine",(.291*end,1.166,0),(.083,2.283,.072),.005)
            box("pine",(0,.348,0),(.597,.655,.071),.005)
            box("pine",(0,2.147,0),(.597,.232,.071),.006)
            box("cast",(0,.337,.043),(.455,.461,.027),.006)
            box("pine",(0,.337,.059),(.382,.388,.022),.005)
            box("gilt",(0,.126,.083),(.567,.17,.015),.003)
            for end in (-1,1):
                for y in (.064,.187):
                    rod("steel",(end*.239,y,.089),(end*.239,y,.101),.009,8)
            bend("gilt",[(.284,.893,.031),(.284,.893,.129),(.284,1.373,.129),
                         (.284,1.373,.031)],.016,.054,12)
            solid("wood",(0,1.151,0),(.664,2.287,.076))
    for y,h,d,k in ((3.037,.069,.201,"cast"),(3.117,.094,.276,"cream"),
                    (3.438,.572,.182,"pine"),(3.691,.047,.229,"gilt"),
                    (3.783,.132,.287,"pine"),(3.88,.081,.339,"granite")):
        stock(k,(0,y,d/2),(5.389,h,d),.006)
    lettering("cream","ROWAN REMEDIES",(.105,3.415,.19),4.449,.277,"Serif",.026)
    for s in (-1,1):
        box("gilt",(0,3.42+.208*s,.19),(5.065,.013,.011),.001)
        rod("gilt",(2.473*s,3.418,.179),(2.473*s,3.418,.219),.038,12)
    for j in range(27):
        box("cream",((j-13)*.192,3.756,.288),(.081,.061,.058),.004)
    box("pine",(.111,2.464,.071),(1.749,.197,.115),.004)
    lettering("cream","1793",(.111,2.464,.137),.413,.124,"Serif",.008)
    # Rack for the chemist's sign. Mortar, pestle and shaft modelled
    # separately, with the same enamel roundel on each face.
    with local((-2.452,0,.039)):
        for y in (3.93,5.429):
            box("cast",(0,y,.081),(.206,.288,.251),.007)
            rod("cast",(0,y,.117),(0,y,1.512),.034,12)
            beam("cast",(0,y-.205,.081),(0,y,.544),.036,.049)
            for dz in (.713,1.167):
                rod("cast",(0,y,dz),(0,4.681,dz),.026)
        for r,key,thick in ((.642,"cast",.099),(.611,"cream",.112),(.582,"pine",.126)):
            rod(key,(-thick,4.681,.94),(thick,4.681,.94),r,48)
        for s in (-1,1):
            with local((s*.125,4.681,.94),ry(s*pi/2)):
                ring("gilt",(0,0,.003),Z,.52,.013,48)
                section("cream",[(-.338,.134),(.338,.134),(.301,.014),(.214,-.113),
                        (.08,-.173),(.08,-.224),(.238,-.268),(.241,-.304),(-.241,-.304),
                        (-.238,-.268),(-.08,-.224),(-.08,-.173),(-.214,-.113),(-.301,.014)],
                        (0,0,.013),.024)
                box("cream",(0,.172,.023),(.746,.068,.037),.014)
                rod("gilt",(.034,.209,.014),(.217,.394,.014),.038,16,.054)
                box("gilt",(0,.071,.031),(.564,.019,.013),.004)
    group("Lighting")
    for x in (-.436,.668):
        bend("cast",[(x,3.031,.114),(x,3.031,.392),(x,2.884,.392)],.018,.071)
    box("pine",(.111,2.853,.392),(1.312,.099,.219),.019)
    box("opal",(.111,2.79,.392),(1.183,.067,.191),.012)
    # Banded dentil cornice and paired acanthus scrolls under the cap.
    group("Crown")
    for y,h,d,key in ((9.982,.091,.131,"granite"),(10.143,.257,.143,"pine"),
                       (10.317,.107,.249,"cream"),(10.42,.105,.329,"pine"),
                       (10.536,.145,.256,"cream"),(10.701,.193,.283,"pine"),
                       (10.842,.086,.372,"granite")):
        stock(key,(0,y,d/2),(5.388,h,d),.005)
    for i in range(23):
        box("cream",((i-11)*.227,10.197,.184),(.105,.117,.097),.005)
    for j in range(-4,5):
        x = j*.581
        box("pine",(x,10.217,.105),(.228,.413,.329),.012)
        for side in (-1,1):
            sweep("cream",[(x+side*(.102-.067*i/29)*cos(tau*i/22),
                            10.142+(.102-.067*i/29)*sin(tau*i/22),.278) for i in range(30)],.009,6)


def roof(p):
    d = p["depth"]
    h = sum(level["height"] for level in p["floors"])
    group("Roof")
    stock("roof",(0,h+.067+.008*d,-d/2),(5.259,.144,d-.174),axes=rx(-.016))
    for i in range(-3,4):
        box("cast",(i*.688,h+.149+.008*d,-d/2),(.033,.027,d-.32),.003,rx(-.016))
    for s in (-1,1):
        for i in range(3):
            x,y,z = s*2.559,.689-.098*i,-d*(i+.5)/3
            stock("brick",(x,h+y/2,z),(.263,y,d/3))
            box("granite",(x,h+y+.039,z),(.278,.078,d/3),.004)
            box("steel",(x-.127*s,h+y-.147,z),(.028,.293,d/3),.003)
        x = 2.059*s
        stock("brick",(x,h+.879,-13.798),(.647,1.758,1.216))
        box("granite",(x,h+1.809,-13.798),(.769,.115,1.388),.008)
        for j in (-1,1):
            z = -13.798+.29*j
            lathe("redstone",(x,h+1.857,z),Y,[(0,.189),(.116,.177),(.406,.126),
                  (.429,.155),(.48,.156),(.48,.101),(.132,.1)],24,False)
            rod("soot",(x,h+1.909,z),(x,h+2.07,z),.113,20)
    for y,z in ((.514,-.114),(.415,-d+.118)):
        stock("brick",(0,h+y/2,z),(4.87,y,.227))
        box("granite",(0,h+y+.041,z),(4.892,.082,.278),.007)


def service(p):
    """Keep the catchment and locked loft ladder clear of the delivery door."""
    group("Service")
    with local((0,0,-p["depth"]),ry(pi)):
        for s in (-1,1):
            x = s*2.421
            bend("pine",[(x,10.56,-.276),(x,10.56,.143),(x,-.195,.143),
                         (x,-.334,.347)],.069,.115,16)
            box("cast",(x,10.383,.139),(.301,.372,.235),.016)
            for j in range(6):
                y = .454+j*1.727
                box("pine",(x,y,.061),(.211,.073,.129),.004)
                ring("steel",(x,y,.143),Y,.073,.01,16)
        for i in range(2):
            x = -.33+.129*i
            rod("steel",(x,-.501,.074),(x,7.201,.074),.03)
            for y in (.208,2.751,4.372,6.685):
                ring("cast",(x,y,.074),Y,.033,.008,12)
                box("cast",(x,y,.026),(.102,.036,.053),.004)
        box("pine",(-.28,1.203,.134),(.439,.581,.176),.019)
        lathe("steel",(-.28,1.249,.197),Z,[(0,.146),(.025,.164),(.112,.132),(.131,.13)])
        rod("cream",(-.28,1.249,.319),(-.28,1.249,.333),.119,26)
        for j in range(14):
            a = -.56+j*.334
            rod("soot",(-.28+.102*cos(a),1.249+.102*sin(a),.337),
                (-.28+.084*cos(a),1.249+.084*sin(a),.337),.004,6)
        rod("cast",(-.28,1.249,.344),(-.331,1.308,.344),.007,8)
        # Grated platform. Suspended ladder is folded and held by a pinned
        # steel strap above reach. No low rungs or path to the upper door.
        for x in (.331,1.852):
            beam("cast",(x,6.364,.027),(x,7.062,1.061),.063,.068)
            box("cast",(x,6.709,.039),(.102,.841,.089),.003)
            box("cast",(x,7.032,.517),(.119,.119,1.085),.004)
        for j in range(19):
            box("cast",(1.141,7.077,.041+j*.056),(1.866,.027,.028),.003)
        box("cast",(1.141,7.028,1.044),(1.866,.138,.068),.003)
        solid("metal",(1.141,7.052,.535),(1.866,.083,1.069))
        for x in (.239,1.361,2.049):
            rod("cast",(x,7.072,1.041),(x,8.128,1.041),.024)
        for y in (7.595,8.13):
            rod("cast",(.234,y,1.041),(1.354,y,1.041),.025)
            for x in (.237,2.049):
                rod("cast",(x,y,.028),(x,y,1.041),.025)
        for i in range(7):
            x = .378+i*.139
            rod("cast",(x,7.086,1.041),(x,8.117,1.041),.011,8)
        for x in (1.403,1.994):
            bend("cast",[(x,3.126,1.133),(x,8.114,1.133),(x,8.114,.876)],.029,.131,12)
            box("cast",(x,5.116,1.209),(.066,3.937,.046),.004)
            for y in (3.382,6.689,7.557):
                rod("steel",(x,y,1.074),(x,y,1.244),.029,12)
        for i in range(13):
            y = 3.272+i*.308
            rod("cast",(1.408,y,1.133),(1.996,y,1.133),.018,10)
            rod("steel",(1.408,y+.052,1.216),(1.996,y+.052,1.216),.016,10)
        solid("metal",(1.699,5.626,1.132),(.639,5.028,.145))
        # Glare hood and perforated light over the service leaf.
        box("cast",(-1.228,2.927,.579),(2.042,.093,1.179),.012,rx(.114))
        for x in (-2.11,-.356):
            beam("pine",(x,2.437,.051),(x,2.812,.992),.041,.061)
        box("cream",(-1.229,2.811,.462),(.636,.095,.219),.012)
        box("opal",(-1.229,2.747,.462),(.551,.06,.175),.008)
        box("pine",(-1.23,2.469,.144),(1.479,.264,.145),.006)
        lettering("cream","DELIVERIES",(-1.23,2.473,.22),1.091,.127,"Sans",.009)


def shower(_):
    group("Shower")
    box("cream",(0,.031,0),(1.178,.062,1.097),.017)
    for s in (-1,1):
        box("cream",(s*.559,.079,0),(.057,.069,1.093),.013)
        box("cream",(0,.079,s*.517),(1.074,.069,.056),.014)
        rod("steel",(s*.548,.092,.491),(s*.548,2.06,.491),.024,12)
    rod("steel",(-.548,2.023,.49),(.608,2.023,.49),.021)
    rod("steel",(-.548,2.023,.49),(-.548,2.023,-.632),.021)
    box("tile",(0,1.09,-.588),(1.277,2.181,.072))
    box("tile",(.618,1.09,-.021),(.073,2.182,1.231))
    glass(0,1.063,.488,1.091,1.932,False)
    group("Shower")
    rod("steel",(0,.062,0),(0,.069,0),.069,22)
    for i in range(9):
        a = tau*i/9
        rod("soot",(.043*cos(a),.068,.043*sin(a)),(.043*cos(a),.072,.043*sin(a)),.007,8)
    bend("steel",[(.588,1.046,-.119),(.519,1.046,-.119),(.519,2.041,-.119),
                  (.269,2.041,-.119),(.205,1.984,-.119)],.013,.069)
    lathe("steel",(.205,1.982,-.119),(-.54,-.84,0),[(0,.019),(.054,.083),(.078,.094)],20)
    for z in (-.227,-.011):
        rod("steel",(.584,1.047,z),(.463,1.047,z),.025)
        ring("steel",(.469,1.047,z),X,.053,.011,14)
        rod("steel",(.519,1.047,z),(.519,1.047,-.119),.017)
    with local((-.551,0,-.025),ry(-pi/2)):
        group("Shade")
        drape((0,1.984,0),.861,1.868,.091)
        for j in range(11):
            ring("steel",(-.478+j*.095,2,.006),X,.042,.005,12)


def interiors(p):
    for item in p["fixtures"]:
        if item["asset"].startswith("joinery/"):
            with local(item["at"],ry(radians(item["yaw"]))):
                {"joinery/wc":wc,"joinery/basin":wash_stand,"joinery/shower":shower}[item["asset"]](0)
    group("Interiors")
    for x,y,z,key,word,width in ((.291,2.837,-8.022,"pine","DISPENSARY",1.631),
                                  (1.26,2.634,-p["depth"]+.344,"wine","EXIT",.467)):
        box(key,(x,y,z),(width+.231,.331,.073),.007)
        lettering("cream",word,(x,y,z+.039),width,.158,"Serif",.009)
    with local((-.722,2.768,-1.163),ry(pi/2)):
        box("pine",(0,0,0),(1.211,.273,.073),.007)
        lettering("cream","RESIDENCE",(0,0,.039),.924,.132,"Serif",.009)
    # The seller kept the turned moulding and a row of amber show jars.
    group("Apothecary")
    for j in range(4):
        x = 1.328+j*.233
        with local((x,.669,-.313)):
            h = (.276,.405,.34,.305)[j]
            lathe("umber",(0,0,0),Y,[(0,.071),(.011,.079),(.021,.083),
                  (h-.099,.083),(h-.061,.07),(h-.042,.046),(h,.047)],24)
            lathe("cream",(0,0,0),Y,[(h*.2,.0835),(h*.533,.0835)],24)
            for y in (h*.22,h*.514):
                ring("gilt",(0,y,0),Y,.0835,.003,24)
            # Follow the enamel cylinder with the painted label and pinstripe.
            for i,letter in enumerate(("ROSE","MINT","ALOE","SAGE")[j]):
                angle = .251*(i-1.5)
                with local((.084*sin(angle),h*.386,.084*cos(angle)),ry(angle)):
                    lettering("umber",letter,(0,0,.001),.009 if letter=="I" else .016,.022,"Serif",.001)
            for side in (-1,1):
                sweep("pine",[(.084*sin(.021*i),h*.291+side*.003,.084*cos(.021*i))
                              for i in range(-16,17)],.001,5)
            rod("wine",(0,h*.291,.084),(0,h*.291,.086),.006,8)
            lathe("gilt",(0,h,0),Y,[(-.01,.05),(.019,.054),(.024,.048),(.051,.036)],20)
    # Hand-written directions posted over the boarded service hatch.
    with local((2.381,1.564,-12.815),ry(-pi/2)):
        box("walnut",(0,0,.028),(1.393,1.076,.061),.006)
        box("mat",(0,0,.067),(1.298,.979,.023),.002)
        for u,y,tilt in ((-.418,.126,.074),(.371,-.189,-.12),(-.063,-.109,-.08)):
            box("linen",(u,y,.084),(.276,.385,.006),.001,rz(tilt))
            for j in range(7):
                box("umber",(u,y+.104-j*.027,.09),(.16-(j%3)*.012,.006,.004))
            rod("gilt",(u,y+.141,.083),(u,y+.141,.102),.009,8)
        box("pine",(.271,.304,.099),(.598,.248,.041),.004,rz(-.039))
        lettering("cream","REFILLS",(.271,.307,.127),.509,.104,"Sans",.009,rz(-.039))
    for x in (-2.293,-1.066):
        rod("gilt",(x,3.57,-7.92),(x,3.614,-7.92),.012,8)
    for i in range(3):
        z = -3.158-i*.994
        with local((-.932,4.662,z),ry(-pi/2)):
            box("walnut",(0,0,.021),(.568,.717,.043),.005)
            box("linen",(0,0,.052),(.49,.636,.023),.003)
            box("pine",(0,0,.07),(.381,.497,.012),.002)
            for j in range(4):
                rod("gilt",(-.12+j*.08,-.043,.071),(-.12+j*.08,.022*i+.078,.071),.007,8)
    # The parlor painting is hung with paired brass picture hooks.
    with local((-.754,5.317,-4.294),ry(pi/2)):
        box("walnut",(0,.551,.017),(2.342,.041,.031),.003)
        for i in (-1,1):
            rod("gilt",(.326*i,.541,.023),(.723*i,.281,.026),.003,6)
            bend("gilt",[(.327*i,.568,.008),(.327*i,.568,.045),
                         (.327*i,.514,.045),(.327*i,.514,.029)],.006,.009)


def build(p):
    for row in p["walls"]:
        wall(p,row)
    decks(p)
    flight(p,"flat")
    paperwork(p)
    facade()
    roof(p)
    service(p)
    interiors(p)
    for spec in p["aprons"]:
        apron(next(o for o in p["openings"] if o["id"]==spec["portal"]),spec)
