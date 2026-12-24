"""Raised frame hall on the measured East Main frontage."""
from math import atan2, cos, hypot, pi, sin, tau
from city_build import (V, X, Y, Z, ANGLES, SIDES, beam, bend, box, group, lathe, lettering,
                        local, ring, rod, rx, ry, rz, section, solid, stock)
from lunch_build import elevation
from east_flight_build import flight


def clapboards(p, run):
    # Each course laps the one below. Cut the weatherboards to the actual openings.
    level = next(l for l in p["floors"] if l["id"] == run["floor"])
    openings = [o for o in p["openings"] if o["run"]==run["id"]]
    with local((run["x"],0,run["z"]),ry(ANGLES[run["face"]])):
        group("Weatherboards")
        count = round(level["height"]/.144)
        pitch = level["height"]/count
        for i in range(count):
            y = level["y"]+(i+.5)*pitch
            start, end = -run["span"]/2, run["span"]/2
            for o in sorted(openings,key=lambda a:a["u"]):
                b = o["at"][1]
                if y+pitch/2 < b-.057 or y-pitch/2 > b+o["height"]+.088:
                    continue
                left = o["u"]-o["width"]/2-.08
                if left>start:
                    stock("cream",((start+left)/2,y,.029),(left-start,pitch+.013,.026),.001,rx(-.109))
                start = o["u"]+o["width"]/2+.08
            if start<end:
                stock("cream",((start+end)/2,y,.029),(end-start,pitch+.013,.026),.001,rx(-.109))
        for o in openings:
            if o["kind"]!="window":
                continue
            group("Casing")
            u,b,w,h = o["u"],o["at"][1],o["width"],o["height"]
            for s in SIDES:
                box("cream",(u+s*(w/2+.062),b+h/2,.06),(.129,h+.161,.077),.006)
            for y,d,a,m in ((b-.052,.117,.203,"cream"),(b+h+.092,.197,.258,"cream"),
                            (b+h+.215,.054,.395,"cast")):
                box(m,(u,y,.08),(w+a,d,.147),.005)
            if abs(u)<2.1 or h<1.45:
                continue
            for s in SIDES:
                x = u+s*(w/2+.413)
                for t in SIDES:
                    box("pine",(x+.236*t,b+h/2,.104),(.061,h,.064),.004)
                for y in (b+.058,b+h/2,b+h-.058):
                    box("pine",(x,y,.103),(.451,.116,.067),.004)
                for j in range(2):
                    for i in range(15):
                        y=b+.149+j*(h/2-.017)+i*(h/2-.248)/14
                        box("cast",(x,y,.104),(.434,.074,.019),.002,rx(.405))
                for y in (b+.113,b+h-.113):
                    rod("steel",(x-s*.258,y-.044,.116),(x-s*.258,y+.044,.116),.017,10)
                rod("cast",(x,b-.14,.074),(x,b-.14,.146),.014)
                bend("cast",[(x-.045,b-.196,.147),(x-.045,b-.163,.147),
                             (x+.054,b-.11,.147),(x+.054,b-.074,.147)],.012,.026)


def platform(p):
    spec = p["aprons"][0]
    flat, end, fall, width, count = (spec[k] for k in ("landing","length","drop","span","steps"))
    length = end-flat
    angle = rx(atan2(fall,length))
    group("Grade")
    # A level platform and a second sloping collider. The visible nosings follow the rake.
    stock("brick",(0,-.527,flat/2),(4.12,.938,flat),.008,collision="concrete")
    stock("granite",(0,-.029,flat/2),(4.17,.058,flat),.005,collision="concrete")
    solid("concrete",V((0,0,flat))+angle@V((0,-.139,hypot(length,fall)/2)),
          (width,.278,hypot(length,fall)),angle)
    tread,rise = length/count,fall/count
    for i in range(count):
        z,y = flat+(i+.5)*tread,-rise*(i+.5)
        stock("brick",(0,(y-1.16)/2,z),(width,1.16+y,tread),.003)
        stock("granite",(0,y-.014,z+.016),(width+.123,.075,tread+.042),.006)
        box("cast",(0,y+.024,z+tread*.385),(width-.027,.004,.023),.001)
    for side in SIDES:
        x = side*(width/2+.052)
        section("brick",[(flat,-1.144),(end,-1.144),(end,.13-fall),(flat,.13)],(x,0,0),.181,ry(-pi/2))
        beam("granite",(x,.145,flat),(x,.145-fall,end),.207,.073,.007)
        for z,y in ((flat,.144),(end,.144-fall)):
            box("cream",(x,y+.454,z),(.131,.962,.131),.006)
            box("cream",(x,y+.95,z),(.184,.065,.184),.007)
            lathe("gilt",(x,y+.98,z),Y,[(0,.066),(.028,.057),(.065,.073),(.116,.042),(.141,.006)])
        for i in range(1,13):
            t = i/13
            lathe("cream",(x,.151-t*fall,flat+length*t),Y,[(0,.024),(.178,.024),(.233,.037),
                (.264,.023),(.526,.018),(.637,.031),(.688,.022),(.856,.025)],10)
        beam("walnut",(x,1.015,flat),(x,1.015-fall,end),.113,.071,.012)
        solid("wood",V((x,.588,flat))+angle@Z*hypot(length,fall)/2,(.137,.976,hypot(length,fall)),angle)
        for j in range(5):
            u = (1.279+.127*j)*side
            box("cream",(u,.448,flat-.073),(.048,.893,.045),.004)
        box("walnut",(side*1.566,.923,flat-.073),(.774,.076,.095),.011)
        for j in range(8):
            box("cream",(side*1.91,.448,.138+j*.141),(.049,.893,.045),.004)
        stock("walnut",(side*1.91,.921,.723),(.09,.074,1.378),.009)
        solid("wood",(side*1.91,.453,.715),(.09,.91,1.414))
        solid("wood",(side*1.547,.459,flat-.075),(.791,.932,.093))


def pediment(x,y,z,width,rise,label=False):
    a = width*.5
    section("cream",[(-a,0),(a,0),(0,rise)],(x,y,z),.169)
    for sign in SIDES:
        for dy,d,material in ((-.072,.091,"cream"),(.029,.059,"cast"),(.087,.041,"steel")):
            beam(material,(x+sign*(a+.086),y+dy,z+.056),(x,y+rise+dy,z+.056),.177,d,.003)
    for up,d,m in ((-.161,.227,"cream"),(-.013,.071,"walnut"),(.031,.052,"cream")):
        box(m,(x,y+up,z+.031),(width+.224,d,.278),.004)
    count = round(width/.137)
    for i in range(count):
        box("cream",(x-a+width*(i+.5)/count,y-.072,z+.182),(.061,.087,.073),.002)
    mid = y+rise*.415
    if label:
        box("pine",(x,mid,z+.098),(1.649,.237,.033),.005)
        lettering("cream",label,(x,mid,z+.117),1.412,.138,"Serif",.003)
    else:
        rod("cast",(x,mid,z+.077),(x,mid,z+.105),.311,36)
        for r in (.308,.369):
            ring("cream",(x,mid,z+.104),Z,r,.033,42)
        for i in range(-3,4):
            box("pine",(x,mid+i*.081,z+.111),(2*(.306**2-(.081*i)**2)**.5,.061,.034),.004,rx(.42))


def portico(p):
    group("Portico")
    for side in SIDES:
        for u in (1.117,1.91):
            x=side*u
            box("granite",(x,.091,1.318),(.339,.182,.339),.011)
            lathe("cream",(x,.147,1.318),Y,[(0,.159),(.061,.163),(.077,.179),(.121,.172),
                 (.158,.147),(.231,.137),(2.654,.115),(2.686,.136),(2.724,.142),
                 (2.736,.167),(2.788,.184),(2.829,.165)],28)
            for i in range(12):
                a = tau*i/12
                rod("cream",(x+.135*cos(a),.384,1.318+.135*sin(a)),
                    (x+.113*cos(a),2.781,1.318+.113*sin(a)),.012,7)
            box("cream",(x,3.003,1.318),(.386,.098,.387),.009)
            solid("wood",(x,1.535,1.318),(.288,3.067,.288))
        x = side*1.91
        box("cream",(x,1.503,.067),(.247,3.006,.165),.005)
        box("cream",(x,2.979,.73),(.286,.223,1.333),.006)
        box("cream",(side*.969,1.267,.069),(.203,2.534,.123),.005)
        box("cream",(side*1.063,1.267,.127),(.049,2.534,.038),.004)
        box("cream",(side*.965,.113,.086),(.229,.226,.137),.005)
        for h in (.247,1.192,2.179):
            rod("gilt",(side*.872,h-.082,-.363),(side*.872,h+.082,-.363),.019)
            box("gilt",(side*.921,h,-.352),(.087,.145,.013),.002)
        # Pair of hinged leaves secured open with hooked stays.
        with local((side*.906,0,-.351),ry(-side*pi/2)):
            box("wine",(-side*.424,1.217,0),(.852,2.428,.078),.005)
            solid("wood",(-side*.424,1.217,0),(.852,2.428,.078))
            for k in range(3):
                for s in SIDES:
                    box("walnut",(-side*.424,.414+.787*k,s*.041),(.667,.618,.041),.005)
                    box("umber",(-side*.424,.414+.787*k,s*.068),(.571,.523,.016),.003)
            rod("gilt",(-side*.764,.997,-.113),(-side*.764,.997,.113),.042)
            box("gilt",(-side*.764,.964,side*.044),(.096,.236,.019),.007)
            lathe("gilt",(-side*.764,.997,side*.104),Z*side,[(0,.028),(.018,.043),(.049,.049),(.081,.024),(.087,.009)],14)
    box("cream",(0,2.639,.108),(3.517,.188,.151),.005)
    for j in range(3):
        box("cream",(0,2.713+.062*j,.119),(3.547+.077*j,.067,.185+.033*j),.003)
    stock("cream",(0,3.086,.799),(4.446,.192,1.698),.006)
    stock("roof",(0,3.204,.84),(4.465,.078,1.728),.009)
    pediment(0,3.302,1.542,4.418,.643,p["hall"]["fascia"])
    for sign in SIDES:
        transom = 1.377*sign
        box("pine",(transom,1.415,.078),(.511,2.221,.043),.004)
        for j in range(6):
            box("cream",(transom,.529+j*.352,.11),(.518,.037,.041),.004)
        box("cream",(transom,1.418,.105),(.032,2.157,.036),.003)
    lathe("cast",(0,2.713,.846),Y,[(-.204,.008),(-.154,.046),(-.13,.116),(-.101,.114),
          (.13,.114),(.152,.143),(.231,.023),(.315,.017)],8)
    lathe("opal",(0,2.713,.846),Y,[(-.1,.117),(.107,.117)],8)
    for i in range(8):
        a=tau*i/8
        rod("cast",(.114*cos(a),2.591,.846+.114*sin(a)),(.114*cos(a),2.844,.846+.114*sin(a)),.008,6)


def lantern(top):
    with local((0,top,-5.85)):
        group("Lantern")
        lathe("pine",(0,0,0),Y,[(-.636,1.071),(.173,1.071),(.224,1.126),(.268,1.126),
              (.323,1.037),(.349,.964),(1.639,.964),(1.694,1.057),(1.786,1.077)],8)
        for j in range(8):
            with local((0,0,0),ry((j+.5)*pi/4)):
                box("cast",(0,1,.907),(.721,1.331,.072),.004)
                for side in SIDES:
                    box("cream",(side*.329,1,.918),(.083,1.326,.105),.004)
                for i in range(11):
                    box("pine",(0,.451+i*.107,.942),(.61,.099,.038),.003,rx(.456))
                box("cream",(0,1.622,.912),(.758,.102,.127),.006)
        lathe("roof",(0,0,0),Y,[(1.781,1.115),(1.84,1.127),(2.358,.424),(2.644,.125)],8)
        for j in range(8):
            a = j*tau/8
            rod("steel",(1.121*cos(a),1.84,1.121*sin(a)),(.123*cos(a),2.646,.123*sin(a)),.013,8)
        lathe("gilt",(0,2.609,0),Y,[(0,.146),(.102,.094),(.151,.111),(.209,.124),(.247,.105),
               (.298,.043),(.787,.021),(.851,.007)],20)
        rod("cast",(-.517,3.179,0),(.519,3.179,0),.016,8)
        section("gilt",[(-.502,3.324),(-.241,3.253),(-.241,3.108),(-.502,3.034)],(0,0,0),.025)
        section("gilt",[(.426,3.253),(.637,3.179),(.426,3.108)],(0,0,0),.026)


def roof(p, y):
    a,b,rise = p["width"]/2,p["depth"]/2,p["hall"]["pitch"]
    group("Roof")
    for end in SIDES:
        section("cream",[(-b,0),(b,0),(0,rise)],(a*end,y,-b),.165,ry(pi/2))
        for i in range(1,13):
            h = rise*i/13
            box("cream",(a*end,y+h,-b),(.174,.021,2*b*(1-h/rise)),.002)
    for side in SIDES:
        z = -b + side*(b+.178 if side>0 else b+.104)
        pitch = rx(side*atan2(rise,abs(z+b)))
        length = hypot(rise,z+b)
        center = (0,y+rise*.5,(z-b)/2)
        stock("roof",center,(a*2+.183,.121,length),.005,pitch,"metal")
        for j in range(27):
            u=(j-13)*.498
            beam("steel",(u,y+.096,z),(u,y+rise+.096,-b),.028,.071,.005)
        for n,h,d in ((-.267,.223,.213),(-.128,.094,.321),(-.029,.107,.453)):
            box("cream",(0,y+n,z-side*.143),(2*a+.093,h,d),.003)
        for j in range(81):
            u=(j-40)*.16
            box("cream",(u,y-.213,z+side*.036),(.069,.092,.147),.004)
    rod("pine",(-a-.084,y+rise+.079,-b),(a+.084,y+rise+.079,-b),.096,16)
    pediment(0,y+.022,.18,6.192,1.338)
    for s in SIDES:
        x,z = 5.916*s,-7.482
        stock("brick",(x,y+1.424,z),(.61,2.883,.835),.004)
        for h, w in ((2.69,.667),(2.782,.715),(2.921,.793)):
            box("granite",(x,y+h,z),(w,.098,w+.174),.004)
        for side in SIDES:
            lathe("terra",(x,y+2.947,z+side*.221),Y,[(0,.139),(.336,.126),(.343,.153),
                      (.403,.149),(.403,.089),(.199,.089)],20)
    lantern(y+rise)


def floor(p, y, left, right, back, front):
    x,z = (left+right)/2, (back+front)/2
    w,d = right-left,front-back
    group("Shell")
    stock("plaster",(x,y-.158,z),(w,.284,d),collision="concrete")
    group("Interiors")
    stock("wood",(x,y-.008,z),(w,.016,d))


def build(p):
    from neighborhood_hall_furnish_build import joinery
    low, high = p["floors"]
    a,b = high["y"], high["y"]+high["height"]
    for run in p["walls"]:
        elevation(p,run)
        if run["face"] in ("front","west") and run["thickness"]>.2:
            clapboards(p,run)
    group("Shell")
    stock("brick",(0,-.748,-5.85),(13.08,1.474,11.7),collision="concrete")
    group("Interiors")
    stock("wood",(0,-.006,-5.85),(13.08,.012,11.7))
    floor(p,a,-4.59,6.451,-11.602,-.067)
    floor(p,a,-6.468,-4.59,-11.602,-8.901)
    floor(p,b,-6.458,6.458,-11.583,-.061)
    group("Trim")
    for x in (-6.452,-2.768,2.768,6.452):
        box("cream",(x,b/2,.066),(.148,b,.127),.003)
    for z in (-.21,-11.495):
        box("cream",(-6.574,b/2,z),(.141,b,.425),.004)
    # Blind rear party wall. Cast anchor plates mark the truss and joist ends.
    for h in (a-.182,b-.221):
        for i in range(6):
            x,z = (i-2.5)*2.294,-11.723
            box("cast",(x,h,z),(.226,.339,.036),.005)
            rod("steel",(x,h,z),(x,h,z-.061),.043,6)
            for s in SIDES:
                rod("steel",(x,h+.119*s,z),(x,h+.119*s,z-.029),.019,8)
        box("brick",(0,h+.343,-11.731),(13.081,.136,.075),.006)
    for h in (.018,a):
        box("cream",(0,h,.076),(13.148,.139,.165),.005)
        box("cream",(-6.581,h,-5.85),(.157,.139,11.689),.005)
    for x in (-6.323,6.324):
        bend("pine",[(x,b-.11,.254),(x,b-.443,.254),(x,b-.529,.12),
             (x,-.318,.12),(x,-.412,.286),(x,-.412,.391)],.044,.09,12)
        for i in range(6):
            ring("steel",(x,.395+1.291*i,.12),Y,.048,.008,12)
    for y in (a,b):
        for j in range(4):
            z=-4.071-2.177*j
            stock("walnut",(-.644,y-.394,z),(7.645,.196,.159),.007)
            for x in (-4.279,2.947):
                stock("umber",(x,y-.598,z),(.218,.283,.201),.005)
                box("gilt",(x,y-.485,z),(.245,.034,.231),.003)
    flight(p,"hall")
    platform(p)
    portico(p)
    roof(p,b)
    joinery(p)
