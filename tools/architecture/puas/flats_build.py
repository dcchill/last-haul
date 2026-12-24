"""Service windows on North 18th and a freestanding lamp showroom on East Main."""
from math import cos, pi, sin, tau
from city_build import (ANGLES, X, Y, Z, beam, bend, box, group, lathe, lettering, local, part,
                        ring, rod, rx, ry, rz, section, solid, stock, sash, flat_roof)
from forms import bridge, sweep
from boarding_build import balcony, entry, sash as domestic_sash
from counter_build import lock, monitor, plaque, rain_head
from counter_variants_build import cases, crossbar, reveal, shop_door


def washer(i):
    # Front loaders sit on neoprene feet. Clamped door ring, rubber boot,
    # detergent tray, selector, paper service sticker and chipped enamel toe.
    for s in (-1,1):
        for v in (-1,1):
            rod("soot",(s*.357,0,v*.302),(s*.357,.113,v*.302),.052)
    box("cream",(0,.667,0),(.923,1.181,.791),.039)
    box("steel",(0,1.261,0),(.939,.031,.799),.007)
    box("cast",(0,.202,.399),(.866,.124,.044),.005)
    for j in range(6):
        box("steel",(0,.164+.016*j,.422),(.767,.006,.018),.001)
    lathe("steel",(0,.679,.391),Z,[(0,.343),(.019,.361),(.042,.363),(.063,.34),
          (.066,.298),(.039,.268),(.008,.269)],38,False)
    ring("soot",(0,.679,.408),Z,.264,.031,32)
    rod("cast",(0,.679,.391),(0,.679,.403),.255,32)
    for j in range(6):
        sweep("steel",[(.211*cos(.116+.12*k+j),.679+.211*sin(.116+.12*k+j),.406)
                      for k in range(6)],.006,6)
    # Reflections on the inward cupped door.
    group("Glazing")
    lathe("glass",(0,.679,.415),Z,[(0,.232),(.023,.214),(.037,.182),(.051,.129),(.056,.001)],32,False)
    group("Laundry")
    for s in (-1,1):
        box("steel",(-.351,.682+s*.176,.438),(.143,.071,.068),.013)
        rod("cast",(-.379,.631+s*.176,.463),(-.379,.736+s*.176,.463),.014)
    bend("cream",[(.327,.572,.433),(.327,.572,.519),(.327,.782,.519),(.327,.782,.433)],.023,.046)
    box("pine",(0,1.138,.391),(.901,.162,.053),.005)
    plaque(-.233,1.143,.426,.336,.106,"steel")
    box("cast",(-.233,1.137,.439),(.248,.033,.011))
    for j in range(3):
        rod("cream",(.063+j*.066,1.129,.416),(.063+j*.066,1.129,.452),.024,20)
    # Painted selector index and labels above the cycle keys.
    for k in range(10):
        a=pi*.12+k*.26
        x,y=.319+.079*cos(a),1.137+.079*sin(a)
        box("cream",(x,y,.418),(.012,.0028,.003),0,rz(a))
    for j in range(3):
        box("linen",(.063+j*.066,1.171,.418),(.041,.01,.003))
    lathe("steel",(.319,1.143,.409),Z,[(0,.064),(.013,.069),(.057,.047)],22)
    box("cast",(.319,1.143,.464),(.008,.057,.011),.002,rz(.81+i))
    plaque(-.358,.928,.398,.103,.067,"linen")
    lettering("pine",str(23+i),(-.358,.928,.404),.077,.043,"Sans",.003)
    for j in range(9):
        x=-.413+.081*j
        box("umber_stone",(x,.119+.01*sin(14*j+i),.398),(.026+.017*sin(42*j),.014,.007),.002)


def tailor():
    group("Laundry")
    # A cloth-covered form on an adjustable dressmaker's stand.
    lathe("cast",(-.336,0,-.879),Y,[(0,.179),(.03,.197),(.056,.138),(.083,.067),
          (.129,.051),(.173,.022),(.531,.022),(.556,.035),(.603,.031)],20)
    lathe("gilt",(-.336,.322,-.879),Y,[(0,.031),(.047,.033),(.058,.023)],16)
    rod("gilt",(-.314,.349,-.879),(-.235,.349,-.879),.014)
    loops=[]
    for y,x in ((.566,.221),(.623,.222),(.752,.203),(.926,.153),(1.045,.172),
                  (1.184,.199),(1.282,.217),(1.321,.166),(1.346,.069),(1.415,.073)):
        loops.append([(-.336+x*cos(i*tau/32),y,-.879-x*.711*sin(i*tau/32)) for i in range(32)])
    bridge("linen",loops)
    for i in (17,20,24,28,31):
        sweep("mat",[q[i] for q in loops],.003,5)
    ring("walnut",(-.336,1.409,-.879),Y,.075,.011)
    lathe("walnut",(-.336,1.406,-.879),Y,[(0,.044),(.022,.052),(.053,.031),(.086,.046),(.108,.005)])
    # One tape end falls in front of the garment, the other curls on the shoulder.
    sweep("ochre",[(-.459,.671,-.715),(-.463,1.158,-.721),(-.449,1.293,-.771),
                    (-.418,1.342,-.897),(-.337,1.349,-.958),(-.236,1.34,-.889),
                    (-.199,1.287,-.783),(-.189,.89,-.724)],.011,7)
    for j in range(18):
        box("cream",(-.461,.719+.028*j,-.709-j*.0003),(.017,.005,.004))
    # Returned collars and paper bands.
    box("walnut",(.441,.196,-.774),(.568,.391,.633),.012)
    for j in range(4):
        with local((.448,.434+.086*j,-.744),ry(.071*sin(j*17))):
            box("linen" if j!=1 else "awning",(0,0,0),(.463,.086,.492),.024)
            box("cream",(0,0,.235),(.124,.087,.026),.003)
            box("cream",(0,.043,0),(.124,.003,.486))
            lettering("cast",str(170+j),(0,0,.25),.079,.044,"Sans",.003)
    rod("steel",(-.901,1.941,-1.054),(.922,1.941,-1.054),.022)
    for x in (-.879,.891):
        rod("steel",(x,1.94,-1.052),(x,2.479,-1.052),.019)
    for i in range(3):
        with local((.206+i*.182,1.948,-1.054),ry(.934)):
            sweep("steel",[(.039,.004,0),(.022,.032,0),(-.019,.031,0),
                           (-.027,.007,0),(0,-.055,0),(0,-.103,0)],.005,7)
            for s in (-1,1):
                beam("walnut",(0,-.104,0),(s*.204,-.193,0),.021,.028)
            rod("steel",(-.204,-.196,0),(.204,-.196,0),.007)


def shade(color,r,h):
    # Pleated cloth on two wire hoops and a central spider.
    pts,faces,tex=[],[],[]
    for i in range(49):
        rr=r*(1-.042*(i%2))
        a=tau*i/48
        pts.extend([(v*rr*cos(a),y,v*rr*sin(a)) for v,y in ((1,0),(.632,h))])
        if i:
            j=i*2
            faces.append((j-2,j-1,j+1,j))
            tex.append([(r*tau*(k//2)/48,h*(k%2)) for k in faces[-1]])
    part(color,pts,faces,tex)
    for y,v in ((0,r),(h,.632*r)):
        ring("gilt",(0,y,0),Y,v,.008,32)
    for i in range(3):
        rod("cast",(0,h,0),(.632*r*cos(i*tau/3),h,.632*r*sin(i*tau/3)),.004)


def lamps(side):
    # Cut glass and ceramic table lamps on a stepped walnut witness stand.
    group("Showroom")
    box("walnut",(0,.166,-.816),(2.492,.332,.972),.014)
    box("gilt",(0,.264,-.319),(2.468,.014,.016))
    for j in range(3):
        x=(j-1)*.815
        y=(.332,.587,.429)[j] if side else (.591,.36,.618)[j]
        if y>.34:
            box("walnut",(x,(y+.332)/2,-.817),(.743,y-.332,.932),.006)
        with local((x,y,-.752)):
            high=(.663,1.027,.884)[j] if side else (.942,.838,.652)[j]
            mat=("pine","wine","terra")[(j+int(side))%3]
            lathe("gilt",(0,0,0),Y,[(0,.203),(.018,.209),(.046,.189),(.074,.113)],24)
            if not side:
                lathe("gilt",(0,.054,0),Y,[(0,.134),(.026,.174),(.066,.094),(.142,.061),
                      (.212,.072),(.251,.062),(.559,.042),(.596,.079),(.684,.047),(.714,.067)],24)
            else:
                lathe(mat,(0,.052,0),Y,[(0,.126),(.016,.138),(.051,.122),(.132,.181),
                      (.243,.211),(.326,.197),(.407,.111),(.438,.071),(.469,.057),(.483,.066)],28)
                for radius,v in ((.119,.102),(.211,.287),(.067,.539)):
                    ring("gilt",(0,v,0),Y,radius,.006,28)
            rod("gilt",(0,.504,0),(0,high+.424,0),.021)
            lathe("opal",(0,high+.034,0),Y,[(0,.023),(.025,.028),(.046,.041),
                  (.058,.049),(.069,.054),(.081,.055),(.091,.054),(.107,.049),
                  (.121,.039),(.129,.031),(.136,.017),(.139,.004)],28)
            with local((0,high,0)):
                shade("awning" if j==1 else "linen",.322,.386)
                lathe("gilt",(0,.391,0),Y,[(0,.031),(.032,.023),(.065,.034),(.093,.005)],14)
            if j!=2:
                bend("cast",[(.127,.037,0),(.252,.011,.015),(.282,.011,-.104),
                             (.205,.011,-.218),(.196,.011,-.502)],.007,.032,7)
        plaque(x,.161,-.321,.369,.097,"cream")
        lettering("cast",str(31+j+3*int(side)),(x,.16,-.315),.144,.067,"Serif",.003)


def display(o):
    w=o["width"]
    y=cases(o)
    group("Laundry" if o["id"] in ("machine","forms") else "Showroom")
    with local((0,y,0)):
        if o["id"]=="machine":
            for i in range(2):
                with local((i*1.108-.554,0,-.871)):
                    washer(i)
        elif o["id"]=="forms":
            tailor()
        else:
            lamps(o["id"].endswith("1"))
    top=o["at"][1]+o["height"]
    high=top-.355
    box("cast",(0,high,-.116),(w,.074,.134),.005)
    for i in range(6):
        box("cream",((i-2.5)*w/6,top-.192,-.109),(.021,.302,.046),.003)
    box("cast",(0,top-.076,-.572),(1.138,.068,.344),.006)
    box("opal",(0,top-.115,-.572),(1.057,.041,.163),.006)
    label={"forms":"ALTERATIONS","machine":"WASH   &   FOLD","display_0":"BRASS","display_1":"CERAMICS"}
    lettering("cream",label[o["id"]],(0,high-.189,-.106),w*.68,.121,"Serif",.003)


def envelope(p,wall):
    if wall["thickness"]<.25:
        return
    floor=next(f for f in p["floors"] if f["id"]==wall["floor"])
    y,top=floor["y"],floor["y"]+floor["height"]
    cleaner=p["pattern"]=="cleaners"
    face=wall["face"]
    def panel(a,b,c,d):
        if min(b-a,d-c)<.001:
            return
        x,h=(a+b)/2,(c+d)/2
        group("Shell")
        stock("brick",(x,h,-.15),(b-a,d-c,.30),collision="concrete")
        if face=="front" and not y:
            group("Shop")
            stock("cream" if cleaner else "wine",(x,h,.016),(b-a,d-c,.032))
        if face=="front" and y and cleaner:
            group("Render")
            stock("stucco",(x,h,.008),(b-a,d-c,.016))
    with local((wall["x"],0,wall["z"]),ry(ANGLES[face])):
        cursor=-wall["span"]/2
        for o in sorted((o for o in p["openings"] if o["run"]==wall["id"]),key=lambda r:r["u"]):
            u,b,h,w=o["u"],o["at"][1],o["height"],o["width"]
            a,end=u-w/2,u+w/2
            panel(cursor,a,y,top)
            panel(a,end,y,b)
            panel(a,end,b+h,top)
            if o["kind"]=="window":
                if y and cleaner:
                    domestic_sash(o)
                else:
                    sash(dict(o,floor="street"))
                    reveal(o)
            elif o["kind"]=="door" and o["state"]=="sealed":
                if face=="front":
                    laundry_door(o) if cleaner else shop_door(o,False)
                else:
                    entry(o)
                    if not y:
                        group("Doors")
                        lock(u,.822,.011)
            elif o["kind"]=="shopfront":
                with local((u,0,0)):
                    display(o)
            else:
                raise ValueError("unexpected shop-flat access")
            cursor=end
        panel(cursor,wall["span"]/2,y,top)


def steps(x,width,count):
    group("Grade")
    for j in range(count):
        h=1.24-.155*j
        stock("granite",(x,-1.24+h/2,.181+j*.362),(width+.129*j,h,.361),.006,collision="concrete")
        box("umber_stone",(x,h-1.237,.296+j*.362),(width-.113+.129*j,.007,.026),.001)
    if count<4:
        return
    high=.886
    for s in (-1,1):
        u=x+s*(width*.5-.08)
        pts=[]
        for j in (0,count-1):
            y,z=-.155*j,.17+j*.362
            lathe("cast",(u,y,z),Y,[(0,.092),(.032,.093),(.067,.041),(.803,.033),(.858,.058),
                  (.918,.046),(.931,.052),(.982,.016)],18)
            ring("gilt",(u,y+.797,z),Y,.035,.008,14)
            pts.append((u,y+high,z))
        rod("cast",*pts,.027)
        for i in range(count-1):
            z=.17+i*.362
            y=-i*.155
            rod("cast",(u,y+.307,z),(u,y+.152,z+.362),.013,8)
            if i>0:
                rod("cast",(u,y,z),(u,y+high,z),.019,9)
        mid=(width/2-.08)*s
        solid("metal",(x+mid,high/2-.0775*(count-1),.17+.181*(count-1)),(.083,.879,.383*(count-1)),rx(.405))


def street(p):
    cleaner=p["pattern"]=="cleaners"
    w=p["width"]/2
    y=3.643 if cleaner else 3.876
    color="pine" if cleaner else "wine"
    group("Shop")
    for h,t,d,mat in ((-.391,.122,.223,"cast"),(-.319,.044,.253,"gilt"),
                      (0,.617,.179,color),(.343,.114,.244,"walnut"),(.41,.041,.298,"gilt"),
                      (.485,.113,.363,"cast"),(.541,.041,.41,"steel")):
        stock(mat,(0,y+h,d/2-.004),(2*w-.031,t,d),.005)
    lettering("cream", "LAUREL    CLEANERS" if cleaner else "FENWICK    FURNISHINGS",
              (0,y,.193),w*1.575,.368,"Serif",.032)
    for s in (-1,1):
        x=s*w*.893
        for r in (.175,.214):
            ring("gilt",(x,y,.192),Z,r,.009,26)
        if cleaner:
            for i in range(7):
                a=tau*i/7
                rod("gilt",(x,y,.195),(x+.124*cos(a),y+.124*sin(a),.195),.013,8)
        else:
            section("cream",[(-.122,-.028),(.122,-.028),(.067,.104),(-.067,.104)],(x,y,.202),.019)
            rod("gilt",(x,y-.154,.197),(x,y-.021,.197),.016)
    posts=((-4.355,.292),(-2.698,.241),(.276,.107),(1.963,.132),(4.354,.293)) if cleaner else (
           (-5.239,.377),(-2.01,.213),(.061,.237),(3.488,.337),(5.221,.411))
    for x,v in posts:
        box(color,(x,1.641,.079),(v,3.277,.142),.008)
        for s in (-1,1):
            box("walnut",(x+s*v*.312,1.716,.152),(.019,2.646,.022),.003)
        for high,t,d,k in ((.094,.188,.272,"granite"),(.279,.179,.234,"cast"),(.432,.083,.205,"gilt"),
                            (2.961,.059,.205,"gilt"),(3.111,.217,.248,"cast"),(3.242,.061,.31,"cream")):
            box(k,(x,high,.106),(v+.071,t,d),.005)
    # Shallow lettering band and brackets are in front of the jamb section.
    for o in p["openings"]:
        if o["kind"]!="door" or o["a"]!="exterior" or o["floor"]!="street":
            continue
        with local((o["at"][0],0,o["at"][2]),ry(ANGLES[o["wall"]])):
            front=o["wall"]=="front"
            h=(3.127 if o["id"]=="show" else 2.934) if front else 3.076
            group("Lighting")
            box("cast",(0,h,.163),(.244,.112,.417),.008)
            lathe("cast",(0,h-.144,.359),Y,[(0,.169),(.019,.172),(.096,.092),(.144,.054)],18)
            rod("opal",(0,h-.169,.359),(0,h-.126,.359),.12)
            if front:
                if o["id"]=="side":
                    group("DoorTrim")
                    plaque(.239,1.578,.028,.357,.189,"gilt")
                    lettering("cast","1891 A",(.239,1.576,.035),.297,.083,"Sans",.006)
                steps(0,o["width"]+.328,3 if cleaner else (5 if o["id"]=="side" else 6))
            else:
                steps(0,o["width"]+.354,7 if cleaner else 2)


def laundry(p):
    w,d=p["width"]/2,p["depth"]
    top=sum(f["height"] for f in p["floors"])
    flat_roof(p)
    group("Crown")
    for h,v,r,k in ((-.397,.109,.132,"granite"),(-.287,.071,.195,"pine"),
                    (-.147,.207,.169,"cream"),(.019,.136,.268,"pine"),(.128,.111,.357,"cream"),
                    (.219,.079,.389,"steel")):
        box(k,(0,top+h,r/2),(2*w-.022,v,r),.006)
    for i in range(48):
        box("granite",((i-23.5)*.186,top-.133,.137),(.101,.183,.154),.005)
    for y in (4.264,7.595):
        box("granite",(0,y,.056),(2*w-.027,.136,.134),.008)
        box("cast",(0,y+.088,.053),(2*w-.023,.036,.149),.005)
    for i in range(p["bays"]+1):
        x=8.52*(i/p["bays"]-.5)
        box("granite",(x,7.361,.031),(.176,6.329,.067),.006)
        for h in (4.464,7.311,7.825,10.343):
            box("cream",(x,h,.062),(.254,.14,.127),.007)
            rod("cast",(x,h,.099),(x,h,.143),.039,10)
    # The two service galleries are bolted to the rear brick wall.
    with local((0,0,-d),ry(pi)):
        for level in p["floors"][1:]:
            balcony(level["y"])
        group("Plant")
        u=-2.653
        bend("steel",[(u,.322,-.061),(u,.322,.328),(u,top+.943,.328),
                      (u,top+.943,-.479)],.114,.227,22)
        for i in range(8):
            y=.628+i*1.314
            box("cast",(u,y,.114),(.34,.054,.284),.005)
            ring("cast",(u,y,.329),Y,.123,.013,22)
        solid("metal",(u,5.574,.286),(.249,10.825,.351))
        box("cast",(u,top+.56,-.434),(.677,.849,.763),.018)
        for j in range(9):
            box("steel",(u,top+.337+j*.052,-.817),(.539,.025,.021),.002,rx(.379))


def warehouse(p):
    w,d,wing=p["width"]/2,p["depth"],p["wing"]
    base=p["floors"][0]["height"]
    top=base+p["floors"][1]["height"]
    group("Roof")
    stock("roof",(0,base+.082,-(d+wing)/2),(2*w,.164,d-wing))
    for j in range(15):
        box("steel",((j-7)*.707,base+.166,-(d+wing)/2),(.029,.027,d-wing-.024),.003)
    for s in (-1,1):
        x=s*(w-.146)
        stock("brick",(x,base+.223,-(d+wing)/2),(.284,.446,d-wing))
        box("granite",(x,base+.491,-(d+wing)/2),(.316,.091,d-wing),.006)
        rain_head(x-s*.247,base+.137,-d,-.416)
    monitor({"width":6.584,"depth":(d-wing)*.524,"rise":1.226,"z":-(d+wing)/2},base+.166)
    # Hipped tin roof over the owner’s apartment. Full hips at both ends
    # terminate a short ridge parallel to the street return.
    group("Roof")
    r=w+.306
    ridge=top+2.221
    a=.31
    b=-wing-.31
    corners=[(-r,top,a),(r,top,a),(r,top,b),(-r,top,b)]
    pts=corners+[(0,ridge,a-r),(0,ridge,b+r)]
    faces=[(0,1,4),(1,2,5,4),(2,3,5),(3,0,4,5)]
    part("roof",pts,faces)
    rod("cast",pts[4],pts[5],.094,16)
    for j in range(4):
        u,v=corners[j],corners[(j+1)%4]
        k=4 if j in (0,1) else 5
        rod("cast",u,pts[k],.081)
        beam("steel",u,v,.107,.132,.006)
        for i in range(1,22):
            start=[x+i*(y-x)/22 for x,y in zip(u,v)]
            end=[x+i*(y-x)/22 for x,y in zip(pts[k],pts[9-k])] if j in (1,3) else pts[k]
            rod("steel",start,end,.013,7)
    for s in (-1,1):
        x=s*(w-.956)
        z=-wing*.711
        stock("brick",(x,top+1.153,z),(.677,2.306,.747))
        box("granite",(x,top+2.373,z),(.815,.136,.861),.006)
        for end in (-1,1):
            lathe("terra",(x,top+2.414,z+end*.165),Y,[(0,.121),(.11,.119),(.38,.103),
                  (.396,.131),(.474,.128),(.474,.091),(.117,.097)],18,False)
        group("Cornice")
        for y,h,pad,k in ((top-.316,.094,.134,"granite"),(top-.21,.129,.214,"walnut"),
                          (top-.112,.091,.291,"pine"),(top-.024,.081,.358,"steel")):
            box(k,(0,y,-wing/2+s*(wing/2+pad/2)),(2*w+2*pad,h,pad),.005)
            box(k,(s*(w+pad/2),y,-wing/2),(pad,h,wing),.005)
        for j in range(15):
            x=(j-7)*.757
            box("walnut",(x,top-.317,-wing/2+s*(wing/2+.147)),(.092,.247,.293),.005)
        # Wrought iron tie plates with a square-headed center nut.
        with local((w*s,0,0),ry(s*pi/2)):
            for z in (4.52,8.518,wing-.308,wing+4.934,d-.324):
                with local((s*z,3.678,.035)):
                    for j in range(5):
                        a=j*tau/5
                        rod("cast",(0,0,0),(.213*cos(a),.213*sin(a),0),.022,10)
                    rod("cast",(0,0,-.033),(0,0,.044),.083,14)
                    rod("steel",(0,0,.042),(0,0,.073),.044,6)
    shed_services(p)
    group("Canopy")
    # Iron outriggers carry the portico roof over both shop and stair.
    stock("roof",(0,3.398,.683),(10.928,.109,1.423),.007,rx(.076),collision="metal")
    for u in (-5.231,-4.662,4.662,5.213):
        rod("cast",(u,4.553,.038),(u,3.442,1.31),.021,12)
        beam("cast",(u,3.334,0),(u,3.243,1.405),.079,.088,.005)
        rod("cast",(u,4.562,0),(u,4.562,.079),.082)
    box("wine",(0,3.278,1.394),(10.979,.194,.082),.005)
    box("gilt",(0,3.211,1.431),(10.901,.024,.025),.002)


def build(p):
    if p["access"]!="inaccessible" or p["fixtures"] or p["searches"] or p["loot_table"]:
        raise ValueError("unexpected fitting or accessible room at closed address")
    group("Grade")
    d=p["depth"]
    stock("granite",(0,-.652,-d/2),(p["width"],1.304,d),collision="concrete")
    group("Shell")
    for floor,v in zip(p["floors"],p["volumes"],strict=True):
        a,b,c,e=v["rect"]
        stock("plaster",((a+c)/2,floor["y"]+floor["height"]-.153,(b+e)/2),
              (c-a-.111,.302,e-b-.118),collision="concrete")
    for wall in p["walls"]:
        envelope(p,wall)
    street(p)
    {"cleaners":laundry,"gallery":warehouse}[p["pattern"]](p)


def laundry_door(o):
    # Blue-green enamel and brass push plates below wired security glass.
    # The private door retains the two tenant bells and a brass letter slit.
    private=o["id"]=="private"
    w,h=o["width"],o["height"]
    with local((o["u"],0,0)):
        group("DoorTrim")
        stock("pine",(0,h/2,-.141),(w,h,.079),.006,collision="metal")
        for s in (-1,1):
            box("cream",(s*w/2,h/2,-.112),(.098,h,.391),.008)
            box("cast",(s*w/2,h/2,.081),(.064,h,.052),.006)
            for y in (.228,1.263,2.263):
                rod("gilt",(s*(w/2-.057),y-.065,-.064),(s*(w/2-.057),y+.065,-.064),.017)
            u=s*w*.197
            box("cast",(u,.461,-.095),(w*.344,.427,.044),.006)
            box("pine",(u,.461,-.069),(w*.287,.352,.033),.006)
            box("gilt",(u,.114,-.091),(w*.413,.157,.037),.005)
        box("cast",(0,1.689,-.071),(w-.389,1.346,.076),.007)
        box("mat",(0,1.689,-.039),(w-.451,1.295,.022),.002)
        if not private:
            for i in range(9):
                box("steel",(0,1.073+.151*i,-.019),(w-.429,.017,.02),.002)
        for i in range(5):
            box("cream",((i-2)*(w-.411)*.248,1.689,-.009),(.021,1.321,.034),.003)
        u=w/2-.136
        plaque(u,1.121,-.085,.134,.419)
        bend("steel",[(u,.969,-.083),(u,.969,.073),(u,1.279,.073),(u,1.279,-.083)],.021,.052)
        rod("cast",(u,.787,-.103),(u,.787,-.031),.046)
        rod("gilt",(u,.787,-.041),(u,.787,-.021),.034)
        box("soot",(u,.787,-.019),(.009,.023,.005),.001)
        if private:
            plaque(0,.879,-.087,.457,.119)
            box("cast",(0,.886,-.078),(.393,.066,.017),.003)
            box("gilt",(0,.896,-.061),(.383,.058,.013),.003,rx(.342))
            plaque(-u,1.343,-.075,.108,.29)
            for y in (1.286,1.397):
                rod("cast",(-u,y,-.069),(-u,y,.013),.034,16)
                rod("cream",(-u,y,.009),(-u,y,.019),.021,16)
        else:
            crossbar(w,.869)
        box("pine",(0,h+.073,-.03),(w+.149,.147,.266),.005)
        box("cream",(0,h+.163,.031),(w+.193,.033,.183),.004)
        box("cream",(0,1.62,.024),(w*.55,.183,.036),.005)
        lettering("pine","116  A" if private else "CLOSED",(0,1.621,.047),w*.418,.101,"Sans",.006)


def shed_services(p):
    # Side service equipment below the high windows. Weatherhead, fused
    # disconnect, ribbed conduit, bolted strut, cast meter and sight glass.
    group("Plant")
    for s in (-1,1):
        with local((s*5.56,0,-p["wing"]-.118),ry(s*pi/2)):
            for u in (-.462,.419):
                box("steel",(u,1.332,.043),(.048,1.627,.092),.005)
                for h in (.623,2.065):
                    rod("cast",(u,h,.076),(u,h,.118),.014,6)
                rod("steel",(u,-.536,.124),(u,.959,.124),.043)
            box("pine",(0,1.37,.219),(1.109,1.055,.297),.014)
            for i in range(3):
                x=(i-1)*.348
                box("cast",(x,1.382,.378),(.329,.959,.047),.008)
                box("steel",(x,1.396,.406),(.291,.883,.036),.008)
                for j in range(6):
                    box("cast",(x,1.051+j*.044,.429),(.217,.019,.013),.003,rx(.29))
                lathe("cast",(x,1.611,.417),Z,[(0,.118),(.033,.137),(.072,.119)],20)
                rod("linen",(x,1.611,.481),(x,1.611,.493),.107,22)
                rod("cast",(x,1.611,.497),(x+.079*sin(i+2),1.611+.079*cos(i+2),.497),.005)
                plaque(x,1.382,.428,.177,.054,"cream")
                lettering("cast",str(441+i),(x,1.382,.433),.117,.032,"Sans",.003)
            solid("metal",(0,1.004,.229),(1.116,1.833,.462))
            bend("cast",[(0,1.781,.122),(0,4.072,.122),
                         (s*(p["depth"]-p["wing"]-.574),4.072,.122),
                         (s*(p["depth"]-p["wing"]-.574),3.738,-.054)],.037,.113)
            for i in range(7):
                u=s*(.195+i*(p["depth"]-p["wing"]-1.196)/6)
                rod("steel",(u,4.068,.002),(u,4.068,.124),.016)
                ring("steel",(u,4.071,.122),X,.041,.009,11)
            # The assembly shed's vent and unloading sign mark the warehouse entrance.
            z=(p["depth"]-p["wing"])*.5
            with local((s*z,0,0)):
                box("cast",(0,2.671,.089),(1.109,.973,.184),.007)
                for j in range(9):
                    box("pine",(0,2.281+j*.094,.174),(1.012,.084,.069),.006,rx(.417))
                box("cream",(0,1.67,.032),(1.477,.457,.069),.009)
                lettering("wine","DELIVERIES",(0,1.705,.073),1.223,.181,"Sans",.009)
                section("wine",[(-.56,-.02),(.434,-.02),(.433,-.065),(.56,0),
                        (.433,.064),(.434,.02),(-.56,.02)],(0,1.547,.073),.008,rz(0 if s>0 else pi))
