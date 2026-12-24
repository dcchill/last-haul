"""N 18th counter-shop studies. A shaded arcade and the merged portrait booths."""
from math import atan2, cos, hypot, pi, sin, tau
from city_build import (ANGLES, V, Y, Z, beam, bend, box, group, lathe, lettering, local,
                        part, ring, rod, rx, ry, rz, sash, section, solid, stock)
from counter_build import lock, pane, plaque
from forms import sweep


def cases(o,arch=False):
    # Each vitrine has a visible return, a lining, an enamel foot and two
    # timber back panels. Recesses continue above the player's eye.
    w,h,b = o["width"],o["height"],o["at"][1]
    pane(0,b+h/2,-.131,w,h)
    group("Display")
    color = "cream" if arch else "pine"
    for s in (-1,1):
        box("walnut",(s*(w/2+.017),b+h/2,-.821),(.052,h+.09,1.342))
        box(color,(s*(w/2-.035),b+h/2,-.142),(.077,h,.339),.006)
        box("walnut",(0,b+h/2+s*h/2,-.81),(w+.084,.074,1.366),.005)
        box(color,(0,b+h/2+s*h/2,-.143),(w+.154,.072,.382),.006)
        box("walnut",(s*w*.249,b+h/2,-1.462),(w*.499,h+.112,.081),.006)
        box("mat" if arch else "linen",(s*w*.245,b+h/2,-1.411),(w*.476,h-.122,.027),.005)
    box("mat",(0,b+.042,-.799),(w,.01,1.279),.003)
    box("granite",(0,b-.028,.058),(w+.218,.105,.226),.007)
    box("cast",(0,.084,.043),(w+.222,.158,.151),.006)
    n = max(2,int(w/.793))
    for j in range(n):
        x = (j-(n-1)/2)*w/n
        box(color,(x,b/2+.033,.041),(w/n-.017,b-.233,.077),.005)
        box("cast",(x,b/2+.033,.087),(w/n-.103,b-.296,.014),.003)
        box(color,(x,b/2+.033,.102),(w/n-.152,b-.332,.024),.006)
    return b+.047


def crossbar(w,y):
    """Jamb plates carry two bent steel sockets. The centre staple seats in the timber."""
    with local((0,y,0)):
        for side in (-1,1):
            u=side*w/2
            # Plate against the cast frame, with a through bolt above and below the bar.
            box("cast",(u,0,.092),(.079,.267,.024),.006)
            for sign in (-1,1):
                v=sign*.099
                rod("steel",(u,v,.099),(u,v,.109),.018,16)
                rod("cast",(u,v,.105),(u,v,.12),.011,6)
            x=u-side*.119
            box("steel",(u-side*.067,0,.095),(.157,.114,.021),.005)
            box("cast",(x,0,.069),(.063,.108,.036),.004)
            for sign in (-1,1):
                box("cast",(x,sign*.047,.015),(.063,.018,.092),.003)
            box("steel",(x,0,-.024),(.064,.105,.019),.003)
            rod("cast",(x,0,.08),(x,0,.099),.013,6)
        box("cast",(0,0,-.059),(.047,.071,.098),.004)
        box("cast",(0,0,.019),(w-.156,.076,.066),.006)
        lock(0,.004,.057)


def shop_door(o,optical):
    u,y,w,h = o["u"],o["at"][1],o["width"],o["height"]
    key = "pine" if optical else "wine"
    with local((u,y,0)):
        group("DoorTrim")
        stock("walnut",(0,h/2,-.139),(w,h,.077),.005,collision="wood")
        for s in (-1,1):
            box("cast",(s*w/2,h/2,-.112),(.104,h,.391),.007)
            box("walnut",(s*(w/2+.078),h/2,.051),(.067,h,.163),.004)
            for v in (.226,1.423,2.296):
                rod("gilt",(s*(w*.5-.056),v-.063,-.044),(s*(w*.5-.056),v+.063,-.044),.013,10)
            x = w*.234*s
            for v,high in ((.466,.402),(1.563,1.571)):
                box(key,(x,v,-.076),(w*.412,high,.067),.005)
                box("cast",(x,v,-.037),(w*.352,high-.059,.021),.004)
                box(key,(x,v,-.02),(w*.312,high-.096,.021),.003)
            box("gilt",(x,.133,-.075),(w*.422,.158,.065),.005)
            bar = s*.119
            box("cast",(bar,1.128,-.012),(.083,.393,.035),.003)
            plaque(bar,1.128,.007,.082,.391)
            bend("gilt",[(bar,.996,.004),(bar,.996,.102),(bar,1.281,.102),(bar,1.281,.004)],.019,.052)
            for v in (.08,.19):
                for i in (-1,1):
                    rod("steel",(x+i*.255,v,-.043),(x+i*.255,v,-.032),.008,6)
        crossbar(w,.782)
        box("walnut",(0,h+.061,-.089),(w+.341,.127,.403),.008)
        box("cast",(0,h+.174,-.057),(w+.243,.124,.338),.008)
        lettering("cream","BY APPOINTMENT" if optical else "CLOSED",(0,h+.174,.119),
                  1.208 if optical else .669,.069,"Sans",.005)


def glasses(width,key):
    r = width*.216
    for s in (-1,1):
        x = s*width*.264
        ring(key,(x,0,0),Z,r,.026*width,24)
        rod(key,(x+s*r,.009*width,0),(x+s*.194*width,0,-width*.721),width*.019,7)
        rod(key,(x+s*.194*width,0,-width*.717),(x+s*.147*width,-.099*width,-width*.81),width*.021,8)
        rod("gilt",(x-s*r*.94,0,.005),(x-s*r*.94,-.064*width,.003),width*.022,8)
    sweep(key,[(.059*width*cos(pi*i/8),.05*width*sin(pi*i/8),0) for i in range(9)],width*.02,7)


def optician(o):
    w = o["width"]
    y = cases(o)
    x = -.57 if o["id"].endswith("test") else .57
    group("Display")
    # Folding frame display, green cloth pads, mirrored cylindrical carrier.
    for i in range(3 if x<0 else 2):
        v,z = .22+i*.249,-.463-.274*i
        with local((x,y,z)):
            for u in (-.355,.355):
                lathe("gilt",(u,0,0),Y,[(0,.045),(.026,.048),(.047,.017),(v-.017,.017)],12)
            box("walnut",(0,v-.016,0),(.86,.032,.237),.006)
            box("mat",(0,v+.004,0),(.827,.008,.222))
            for j in (-1,0,1):
                with local((j*.258,v+.053,.049),ry(.086*j)):
                    glasses(.186,("cast","gilt","umber")[(i+j)%3])
    with local((-x,y,-.789),ry(x*.179)):
        if x>0:
            repairs()
        else:
            trial()
    if x<0:
        chart(-x)
    box("cast",(0,2.546,-.348),(.599,.067,.273),.009)
    box("opal",(0,2.501,-.348),(.546,.031,.182),.006)
    box("linen",(0,2.863,-.294),(w,.516,.022))
    for i in range(-2,3):
        box("pine",(i*w/6,2.894,-.094),(.029,.438,.062))
    box("pine",(0,2.675,-.108),(w,.063,.214),.005)
    group("Letterpress")
    lettering("cream","EYE EXAMS" if x<0 else "REPAIRS",(x,2.063,-.108),1.016,.113,"Serif",.005)


def repairs():
    # Brass frame vise with rubber jaws, hand screw, open tray and files.
    box("walnut",(0,.126,0),(.821,.251,.521),.009)
    box("umber",(0,.257,0),(.849,.019,.538),.006)
    for s in (-1,1):
        box("mat",(s*.196,.131,.264),(.362,.198,.022),.004)
        plaque(s*.196,.137,.279,.107,.045)
        lathe("gilt",(s*.196,.077,.279),Z,[(0,.034),(.012,.013),(.031,.023)],14)
    lathe("cast",(0,.266,0),Y,[(0,.121),(.023,.127),(.041,.091),(.086,.064),(.107,.069)],22)
    box("cast",(.014,.401,0),(.357,.083,.163),.016)
    for s in (-1,1):
        box("pine",(s*.082,.477,0),(.056,.113,.132),.008)
        box("soot",(s*.055,.527,0),(.016,.047,.143),.003)
    rod("steel",(-.217,.408,0),(.237,.408,0),.021,14)
    rod("gilt",(-.226,.337,0),(-.226,.487,0),.012,12)
    for y in (.337,.487):
        rod("gilt",(-.226,y-.009,0),(-.226,y+.009,0),.018,12)
    for j in range(3):
        with local((.144+.057*j,.277,.135),ry(-.071*j)):
            rod("walnut",(0,0,-.105),(0,0,-.032),.012,8)
            rod("steel",(0,0,-.032),(0,0,.101),.004,8)
    rod("gilt",(0,.389,-.169),(0,.692,-.169),.011,10)
    with local((0,.697,-.169)):
        glasses(.198,"gilt")


def trial():
    # A lens test wheel and its two brass reading arms. Rotate about the
    # vertical stand, with each rim seated inside the circular disk.
    lathe("cast",(0,0,0),Y,[(0,.238),(.026,.243),(.037,.211),(.049,.159),(.079,.08),
                           (.096,.067),(.102,.024),(.763,.024),(.792,.032)],20)
    for s in (-1,1):
        u = s*.149
        rod("gilt",(0,.747,0),(u,.747,0),.024)
        lathe("cast",(u,.633,-.048),Z,[(0,.131),(.017,.146),(.077,.146),(.091,.133)],28)
        ring("gilt",(u,.633,.047),Z,.133,.009,24)
        for j in range(7):
            a = j*tau/7
            ring("steel",(u+.089*cos(a),.633+.089*sin(a),.052),Z,.023,.004,12)
        rod("steel",(u,.633,.043),(u,.633,.096),.047,20)
        rod("soot",(u,.633,.094),(u,.633,.099),.039,16)
        rod("gilt",(u,.747,.043),(u,.859,.043),.009,10)
        rod("cast",(u,.829,.043),(u,.864,.043),.027,12)
    box("walnut",(0,.217,.042),(.223,.127,.212),.009)
    plaque(0,.22,.151,.164,.072)


def chart(x):
    box("cream",(x,2.322,-1.352),(.497,.948,.023),.004)
    for i,line in enumerate(("E","F P","T O Z","L P E D","P E C F D","E D F C Z P")):
        lettering("cast",line,(x,2.669-.201*i+.015*i*i,-1.338),.116+.051*i,.146/(1+i*.434),"Sans",.002)


def lens_camera(x,base,z):
    group("Photographic")
    with local((x,base,z),ry(-.237)):
        for i in range(3):
            with local((0,0,0),ry(tau*i/3)):
                beam("walnut",(0,.008,.437),(0,1.007,.097),.086,.057)
                for s in (-1,1):
                    beam("walnut",(.064*s,.422,.304),(.064*s,1.064,.081),.039,.069)
                for v,t in ((.017,.435),(.451,.291),(.637,.229)):
                    box("gilt",(0,v,t),(.178 if v>.2 else .116,.038,.081),.004,rx(-.328))
                rod("cast",(-.107,.974,.129),(.107,.974,.129),.019)
        lathe("cast",(0,1.013,0),Y,[(0,.156),(.038,.178),(.107,.134),(.121,.153)],24)
        box("walnut",(0,1.163,0),(.536,.063,.836),.006)
        for s in (-1,1):
            z = s*.337
            box("walnut",(0,1.516,z),(.51,.734,.085),.011)
            box("umber",(0,1.517,z+s*.044),(.402,.571,.034),.006)
            for side in (-1,1):
                box("gilt",(side*.218,1.51,z+.051),(.023,.632,.021),.003)
                for y,metal in ((1.379,"gilt"),(1.216,"cast")):
                    rod(metal,(side*.248,y,z),(side*.279,y,z),.024,16)
                    rod("steel",(side*.253,y,z),(side*.261,y,z),.036,16)
                rod("gilt",(side*.268,1.379,z),(side*.31,1.379,z),.043,16)
                rod("cast",(side*.264,1.216,z),(side*.293,1.216,z),.044,16)
        # Leather bellows run between the two uprights.
        for j in range(17):
            r = .008*cos(j*pi)
            box("soot" if j%2 else "mat",(0,1.544,-.278+j*.035),(.431+r,.546+r,.04),.005)
        lathe("gilt",(0,1.547,.397),Z,[(0,.128),(.03,.146),(.058,.131),(.068,.096),
              (.193,.096),(.216,.111),(.227,.106),(.233,.086),(.194,.084)],32,False)
        rod("soot",(0,1.547,.566),(0,1.547,.594),.087,28)
        ring("steel",(0,1.547,.58),Z,.093,.009,28)
        for j in range(18):
            a = j*tau/18
            rod("cast",(.099*cos(a),1.547+.099*sin(a),.475),
                (.099*cos(a),1.547+.099*sin(a),.519),.004,6)
        for side in (-1,1):
            for dy in (-.245,.245):
                rod("gilt",(.174*side,1.546+dy,.392),(.174*side,1.546+dy,.411),.011,8)
            box("gilt",(side*.181,1.218,.397),(.058,.062,.046),.003)
        box("cast",(0,1.337,.402),(.21,.082,.013),.003)
        plaque(0,1.337,.41,.203,.076)
        lettering("cast","No. 684",(0,1.338,.414),.147,.034,"Sans",.002)
        rod("gilt",(.284,1.394,.356),(.284,1.394,.395),.013,12)
        bend("cast",[(.284,1.394,.39),(.401,1.275,.426),(.424,.906,.527),
             (.317,.616,.539)],.007,.102)
        lathe("mat",(.317,.616,.539),(.303,.902,-.014),[(-.082,.017),(-.041,.029),(.015,.011)],14)


def portraits(o):
    w = o["width"]
    base = cases(o,True)
    if o["id"]=="collection":
        for i in (0,1,2):
            for j in range(-2,3):
                with local((j*.407,base+.154+i*.313,-.861)):
                    box("walnut",(0,0,0),(.405,.311,.552),.008)
                    box("umber",(0,0,.277),(.349,.254,.026),.005)
                    plaque(0,.041,.298,.158,.074)
                    rod("gilt",(0,-.064,.29),(0,-.064,.339),.018,12)
                    rod("gilt",(0,-.064,.337),(0,-.064,.361),.034,12)
                    lettering("cast",str(51+5*i+j),(0,.041,.305),.093,.041,"Sans",.002)
        box("cast",(0,2.257,-.332),(.658,.071,.246),.009)
        box("opal",(0,2.221,-.332),(.579,.041,.168),.005)
        box("wine",(0,2.287,-.077),(w,.056,.171),.004)
        box("mat",(0,2.475,-.192),(w,.411,.016))
        lettering("cream","COLLECTION",(0,2.476,-.119),1.411,.132,"Serif",.004)
        return
    lens_camera(-.348,base,-.946)
    group("Photographic")
    top = o["at"][1]+o["height"]
    rise = w*.336
    spring = top-rise
    curve = [(w*.5*cos(i*pi/30),spring+rise*sin(i*pi/30)) for i in range(31)]
    for a,b in zip(curve,curve[1:]):
        section("plaster",[a,b,(b[0],top+.028),(a[0],top+.028)],(0,0,-.15),.338)
    for j in range(17):
        arch=[]
        for i,extra in ((.015,0),(.985,0),(.985,.182),(.015,.182)):
            a=(j+i)*pi/17
            arch.append(((w*.5+extra)*cos(a),spring+(rise+extra)*sin(a)))
        section("granite" if j==8 else "umber_stone",arch,(0,0,.018),.198 if j==8 else .116)
    sweep("cast",[(u,v,-.076) for u,v in curve],.046,12)
    for j in (5,10,15,20,25):
        rod("cast",(0,spring,-.082),(*curve[j],-.082),.022,10)
    box("cast",(0,spring,-.066),(w+.092,.107,.221),.005)
    box("mat",(0,spring+.758,-.226),(w,1.789,.048))
    box("cast",(0,spring+.433,-.041),(3.657,.398,.086),.007)
    for s in (-1,1):
        box("gilt",(0,spring+.433+s*.181,.009),(3.58,.013,.013))
        rod("gilt",(s*1.729,spring+.431,0),(s*1.729,spring+.431,.024),.023,10)
    lettering("cream","POE  STUDIO",(0,spring+.433,.018),3.231,.249,"Serif",.012)
    box("cast",(.322,spring-.092,-.304),(.498,.066,.282),.005)
    box("opal",(.322,spring-.133,-.284),(.416,.046,.14),.006)
    for s in (-1,1):
        x = s*w*.242
        box("cast",(x,(spring+base)/2,-.061),(.083,spring-base,.21),.005)
        # Hand-cut sample frames. Mount only the archival cards, no portraits.
        for i in range(3):
            with local((s*(1.314+.212*i),base,-.561-.295*i),ry(-s*.052*i)):
                h = .769+.36*i
                box("walnut",(0,h/2,0),(.733,h,.167),.007)
                box("linen",(0,h/2,.097),(.649,h-.07,.031),.004)
                box("mat",(0,h/2,.124),(.46,h-.286,.035),.005)
                if i==0:
                    landscape(s)
                for side in (-1,1):
                    box("gilt",(side*.347,h/2,.087),(.013,h-.019,.012))
                    box("gilt",(0,h/2+side*(h/2-.019),.087),(.711,.013,.012))
        lettering("cream","STILLS" if s<0 else "PRINTS",
                  (s*w*.364,spring-.268,-.114),.788,.096,"Serif",.003)


def reveal(o):
    """Shades terminate against splayed, dark-lined recesses inside the envelope."""
    x,w,y,h = o["u"],o["width"],o["at"][1],o["height"]
    group("Tenancy")
    drop = h*(.449+.287*cos(x*3.27))
    box("linen",(x,y+h-drop/2,-.338),(w+.036,drop,.017))
    rod("walnut",(x-w/2,y+h-drop,-.334),(x+w/2,y+h-drop,-.334),.016)
    box("umber",(x,y+h/2,-1.079),(w+.183,h+.266,.038))
    for s in (-1,1):
        box("mat",(x+s*(w/2+.067),y+h/2,-.68),(.051,h+.218,.804))
        box("walnut",(x,y+h/2+s*(h/2+.077),-.68),(w+.149,.053,.806))
    if o["floor"]=="street":
        for j in range(9):
            u = x+(j-4)*w*.105
            rod("cast",(u,y-.093,.142),(u,y+h+.082,.142),.011,8)
        for v in (y-.073,y+h+.053):
            box("cast",(x,v,.119),(w+.216,.036,.086),.004)
            for s in (-1,1):
                rod("steel",(x+s*w*.471,v,.047),(x+s*w*.471,v,.181),.014,8)


def envelope(p,run):
    if run["thickness"]<.25:
        return
    level = next(row for row in p["floors"] if row["id"]==run["floor"])
    base,face = level["y"],run["face"]
    top = base+level["height"]
    studio = p["pattern"]=="studio"
    def panel(a,b,y,v):
        if min(b-a,v-y)<=.001:
            return
        x,h = (a+b)/2,(y+v)/2
        group("Shell")
        stock("brick",(x,h,-.15),(b-a,v-y,.30),collision="concrete")
        if face=="front":
            group("Render")
            key = "stucco" if studio else "cream" if base else "pine"
            stock(key,(x,h,.008),(b-a,v-y,.016))
    with local((run["x"],0,run["z"]),ry(ANGLES[face])):
        prev = -run["span"]/2
        for o in sorted((o for o in p["openings"] if o["run"]==run["id"]),key=lambda r:r["u"]):
            u,y,h,w = o["u"],o["at"][1],o["height"],o["width"]
            a,b = u-w/2,u+w/2
            panel(prev,a,base,top)
            panel(a,b,base,y)
            panel(a,b,y+h,top)
            if o["kind"]=="window":
                sash(dict(o,floor="street"))
                reveal(o)
            elif o["kind"]=="door" and o["state"]=="sealed":
                shop_door(o,not studio)
            elif o["kind"]=="shopfront":
                with local((u,0,0)):
                    (portraits if studio else optician)(o)
            else:
                raise ValueError("unsupported front opening")
            prev=b
        panel(prev,run["span"]/2,base,top)


def column(x,y,z,h,width,material):
    group("Arcade")
    with local((x,y,z)):
        box("granite",(0,.094,0),(width*2.93,.188,width*2.98),.009)
        box(material,(0,.232,0),(2.628*width,.113,2.628*width),.006)
        lathe(material,(0,0,0),Y,[(.274,1.266*width),(.345,1.284*width),(.371,1.156*width),
              (.398,1.09*width),(.429,1.122*width),(.453,width),(h-.38,.817*width),
              (h-.326,width),(h-.271,.954*width),(h-.212,width),(h-.128,width*1.26)],24)
        for i in range(16):
            a = i*tau/16
            rod(material,(width*cos(a),.471,width*sin(a)),
                (.837*width*cos(a),h-.341,.837*width*sin(a)),.11*width,7)
        for v,scale in ((.347,1.26),(h-.322,1.013)):
            ring("gilt",(0,v,0),Y,scale*width,.009,16)
        for side in (-1,1):
            rod("gilt",(side*.899*width,h-.201,width*.76),
                (side*.899*width,h-.201,width*1.132),.265*width,14)
        box(material,(0,h-.066,0),(width*2.814,.136,width*2.788),.006)
        if y==0:
            solid("metal",(0,h/2,0),(width*2.219,h,width*2.219))


def arcade(p):
    w,r,n = p["width"]/2,p["recess"],p["bays"]
    x = w-.30
    pitch = 2*x/n
    low,high = p["floors"][0]["height"],sum(row["height"] for row in p["floors"])
    group("Arcade")
    stock("tile",(0,.006,-r/2),(2*w,.012,r))
    stock("plaster",(0,low-.163,-r/2),(2*w,.298,r+.08),collision="concrete")
    for side in (-1,1):
        for u in (x,x*.291):
            column(side*u,0,-.267,3.538,.157,"cast")
        group("Arcade")
        beam("pine",(side*x,3.635,-.101),(side*x,3.635,-r),.27,.405,.007)
        box("pine",(side*x*.671,3.682,-r+.56),(.092,.39,.084),.004)
        lathe("cast",(side*x*.671,3.341,-r+.56),Y,[(0,.177),(.042,.173),
              (.121,.061),(.164,.037)],20)
        lathe("opal",(side*x*.671,3.227,-r+.56),Y,[(0,.053),(.045,.096),(.123,.107)],20)
    for i in range(n+1):
        column(i*pitch-x,low+.182,.037,3.457,.112,"cream")
    group("Fascia")
    for y,h,depth,key in ((3.564,.105,.379,"cast"),(3.814,.427,.301,"pine"),
                          (4.073,.082,.398,"cast"),(4.184,.153,.477,"cream"),
                          (4.329,.162,.187,"granite"),(7.78,.236,.299,"cream"),
                          (8.034,.298,.317,"granite"),(8.263,.176,.397,"pine"),
                          (8.406,.127,.499,"cream"),(8.503,.056,.597,"cast")):
        stock(key,(0,y,depth*.5-.258 if y<4.3 else depth*.5-.066),(2*w-.022,h,depth),.008)
    lettering("gilt","HARLAN  OPTICAL",(0,3.823,.051),5.861,.246,"Serif",.024)
    for s in (-1,1):
        box("gilt",(0,3.828+s*.161,.062),(2*x,.013,.011),.001)
        with local((s*(x-.59),3.819,.104)):
            for t in (-1,1):
                ring("gilt",(.117*t,0,0),Z,.094,.011,32)
            rod("gilt",(-.031,0,0),(.031,0,0),.009)
    for i in range(n):
        u = (i+.5)*pitch-x
        for y in (4.487,8.043):
            rod("cream",(u,y,.145),(u,y,.297),.122,20)
            ring("granite",(u,y,.306),Z,.091,.012,20)
            rod("gilt",(u,y,.293),(u,y,.319),.046,12)
        for j in range(-2,3):
            box("cream",(u+j*pitch/5,8.213,.341),(.136,.185,.16),.004)
    # The middle globe lights the mortise lock and appointments plaque.
    box("pine",(0,3.682,-r+.56),(.092,.39,.084),.004)
    lathe("cast",(0,3.341,-r+.56),Y,[(0,.177),(.042,.173),(.121,.061),(.164,.037)],20)
    lathe("opal",(0,3.227,-r+.56),Y,[(0,.053),(.045,.096),(.123,.107)],20)
    # Matched brass spectacle sign with hinged temples returning to the bracket.
    with local((x-.086,0,.083),ry(pi/2)):
        for y in (4.379,5.917):
            rod("cast",(0,y,0),(-1.547,y,0),.032,14)
            beam("cast",(-.56,y,0),(0,y+.257,0),.041,.044)
        for u in (-.552,-1.183):
            rod("cast",(u,4.373,0),(u,5.917,0),.022,10)
            ring("gilt",(u,5.129,0),Z,.272,.047,36)
            ring("cast",(u,5.129,0),Z,.32,.017,36)
        rod("gilt",(-.832,5.129,0),(-.901,5.129,0),.036)
    # Cast repair plates on the exposed workroom return.
    with local((w,0,-p["depth"]/2),ry(pi/2)):
        for u in (-3.926,1.982,4.571):
            for y in (3.694,7.55):
                for turn in range(5):
                    a = tau*turn/5
                    beam("cast",(u,y,.033),(u+.168*cos(a),y+.168*sin(a),.033),.035,.032)
                rod("steel",(u,y,.014),(u,y,.093),.036,8)
        bend("cast",[(.015,-.819,.051),(.015,2.212,.051),(.279,2.449,.051),
             (.279,6.109,.051),(.279,6.109,-.167)],.032,.081)
        for y in (.371,1.403,3.534,5.236):
            box("steel",(.015 if y<2 else .279,y,.036),(.16,.035,.105))
        box("pine",(.015,1.292,.093),(.467,.683,.186),.021)
        rod("cast",(.015,1.322,.188),(.015,1.322,.241),.139,24)
        rod("cream",(.015,1.322,.241),(.015,1.322,.248),.114,24)
        rod("cast",(.015,1.322,.249),(.082,1.357,.249),.008)


def studio(p):
    w,l = p["width"]/2,p["lantern"]
    d = p["depth"]
    door = next(o for o in p["openings"] if o["id"]=="entry")
    order = next(o for o in p["openings"] if o["id"]=="collection")
    x,span = order["u"],order["width"]+.356
    group("Fascia")
    for s in (-1,1):
        u = w-.149
        box("granite",(s*u,.165,.037),(.236,.33,.161),.006)
        box("umber_stone",(s*u,2.203,.041),(.182,3.774,.119),.006)
        for j in range(9):
            box("granite",(s*u,.488+.433*j,.108),(.217,.063,.063),.004)
    box("wine",(door["u"],3.371,.047),(1.914,.919,.167),.007)
    box("umber",(door["u"],3.37,.143),(1.744,.734,.037),.004)
    lettering("cream","PORTRAITS",(door["u"],3.496,.166),1.427,.152)
    lettering("gilt","&  ENLARGEMENTS",(door["u"],3.227,.166),1.417,.093)
    bend("cast",[(door["u"],3.061,.084),(door["u"],3.061,.443),
         (door["u"],2.918,.443)],.014,.06)
    rod("cast",(door["u"],2.904,.443),(door["u"],2.949,.443),.109,18)
    lathe("opal",(door["u"],2.811,.443),Y,[(0,.041),(.038,.077),(.101,.069)],20)
    for z in (.03,.981):
        rod("cast",(x-span/2,3.103-.601*z,z),(x+span/2,3.103-.601*z,z),.027)
    with local((x,2.849,.489),rx(.541)):
        group("Shade")
        box("awning",(0,0,0),(span,.041,1.153),.006)
        for i in range(7):
            box("linen",(span*(i/6-.5),.029,0),(.021,.013,1.149),.003)
    group("Fascia")
    box("awning",(x,2.421,.974),(span,.193,.024),.007)
    box("linen",(x,2.354,.991),(span,.016,.013))
    for s in (-1,1):
        u = x+s*(span/2-.025)
        beam("steel",(u,2.468,.013),(u,2.498,.977),.041,.041)
        beam("steel",(u,2.187,.036),(u,2.49,.597),.041,.041)
    # Stepped coping follows the taller studio and drops at the narrow office.
    for u,width,height in ((l["x"]-.144,l["w"]/.638+.31,8.881),
                           ((w+p["split"])/2,w-p["split"],8.472)):
        stock("stucco",(u,(height+8.023)/2,-.068),(width,height-8.023,.213))
        for y,h,q,key in ((height-.27,.051,.17,"granite"),(height-.112,.176,.248,"stucco"),
                          (height,.074,.338,"umber_stone")):
            stock(key,(u,y,.041),(width,h,q),.004)
    for i in range(11):
        u = l["x"]+(i-5)*l["w"]*.13
        box("granite",(u,8.461,.102),(.248,.118,.131),.004)
    # Raised light with kerb, two pitched flanks and lead cames.
    group("Roof")
    with local((l["x"],8.266,l["z"])):
        width,depth = l["w"],l["d"]
        stock("cast",(0,.084,0),(width+.211,.256,depth+.209))
        for s in (-1,1):
            section("pine",[(-width/2,.209),(0,.992),(width/2,.209)],(0,0,depth*s/2),.087)
            with local((s*width/4,.595,0),rz(-s*atan2(.79,width/2))):
                top = hypot(.79,width/2)
                box("steel",(0,0,0),(top,.047,depth),.004)
                for j in range(9):
                    box("pine",(0,.041,depth*(j/8-.5)),(top,.058,.046),.004)
        rod("cast",(0,.992,-depth/2-.066),(0,.992,depth/2+.066),.061,12)


def shell(p):
    w,d = p["width"]/2,p["depth"]
    studio = p["pattern"]=="studio"
    h = sum(level["height"] for level in p["floors"])
    group("Grade")
    stock("granite",(0,-.613,-d/2),(2*w,1.226,d),collision="concrete")
    # Steps fully supported down to the sloping sidewalk.
    door = next(o for o in p["openings"] if o["id"] in ("entry","door"))
    x = door["u"]
    for i in range(3 if studio else 2):
        stock("granite",(x,-.401-i*.069,.174+i*.349),(2.419+i*.156,.799-.137*i,.348),.009,
              collision="concrete")
        box("umber_stone",(x,-.002-i*.137,.281+i*.349),(2.279,.007,.022),.002)
    group("Shell")
    for level in p["floors"]:
        y = level["y"]+level["height"]
        stock("plaster",(0,y-.155,-d/2),(2*w-.141,.292,d-.157),collision="concrete")
    group("Roof")
    stock("roof",(0,h+.065+d*.006,-d/2),(2*w-.143,.137,d-.158),axes=rx(-.012))
    for j in range(13):
        box("cast",((j-6)*w*.141,h+.142+d*.006,-d/2),(.028,.021,d-.296),.002,rx(-.012))
    for s in (-1,1):
        stock("brick",(s*(w-.131),h+.182,-d/2),(.248,.364,d-.041))
        box("granite",(s*(w-.131),h+.41,-d/2),(.261,.092,d-.032),.004)
    stock("brick",(0,h+.168,-d+.116),(2*w-.428,.336,.217))
    box("granite",(0,h+.377,-d+.12),(2*w-.394,.092,.231),.006)
    if not studio:
        stock("brick",(0,h+.149,-.137),(2*w-.383,.298,.256))
        x,z = w-1.314,-d+2.127
        box("steel",(x,h+.39,z),(1.221,.618,.883),.014)
        for i in range(9):
            box("cast",(x,h+.23+i*.043,z+.442),(1.073,.024,.043),.003,rx(.37))
        lathe("pine",(x,h+.683,z),Y,[(0,.285),(.137,.383),(.159,.426),(.294,.449),(.393,.351)],28)
        rod("cast",(x,h+1.071,z),(x,h+1.084,z),.31,32)
        for i in range(1,6):
            ring("steel",(x,h+1.086,z),Y,.052*i,.008,24)


def build(p):
    if (p["pattern"] not in ("arcade","studio") or p["access"]!="inaccessible" or
            p["id"]!="n18_"+p["pattern"] or p["fixtures"] or p["searches"]):
        raise ValueError("invalid locked counter variant")
    shell(p)
    for run in p["walls"]:
        envelope(p,run)
    returns(p)
    (arcade if p["pattern"]=="arcade" else studio)(p)


def landscape(s):
    """Twin small woodcuts in the ready-made frame sizes beside the plate camera."""
    box("linen",(0,.385,.145),(.402,.423,.005),.001)
    rod("ochre",(s*.099,.49,.147),(s*.099,.49,.15),.053,18)
    for i,color in enumerate(("terra","umber_stone","pine")):
        outline = [(-.187,.198),(.187,.198)]
        for j in range(14):
            outline.append((.187-j*.374/13,.413-.046*i+.031*cos(j*.733+s+.61*i)+.026*sin(j*1.626+i)))
        section(color,outline,(0,0,.153+.003*i),.003)
    box("cream",(0,.248,.168),(.372,.079,.005))
    for i in range(4):
        box("pine",(s*.069*cos(i*3),.229+.013*i,.173),(.135+.051*sin(i*3),.003,.003))
    for j in range(3):
        x = -s*(.091+j*.029)
        section("cast",[(x-.026,.245),(x,.363+.029*j),(x+.026,.245)],(0,0,.176),.004)


def returns(p):
    """Former roof pitches and bolted spreader plates on blind party walls."""
    d,w = p["depth"],p["width"]/2
    group("Party")
    faces = ("west","rear","east") if p["pattern"]=="studio" else ("west","rear")
    for face in faces:
        run = next(r for r in p["walls"] if r["id"]=="street_"+face)
        span = run["span"]
        with local((run["x"],0,run["z"]),ry(ANGLES[face])):
            # Trapped lead flashing where the previous lean-to met the party wall.
            h = 2.651 if face=="rear" else 3.736
            direction = -1 if face=="west" else 1
            rise = .519 if face=="rear" else 1.018
            a = (.393*span*direction,h,.012)
            b = (-.421*span*direction,h+rise,.012)
            beam("umber_stone",a,b,.062,.021,.002)
            beam("steel",V(a)+Z*.014+Y*.029,V(b)+Z*.014+Y*.029,.021,.019,.002)
            for i in range(13):
                pos = V(a).lerp(V(b),i/12)
                rod("cast",pos,pos+Z*.034,.01,7)
            for j in range(3):
                x = (j-1)*.337*span
                y = p["floors"][0]["height"]-.213
                if face!="rear" and j==1:
                    y+=2.95
                box("cast",(x,y,.014),(.208,.348,.028),.007)
                for edge in (-1,1):
                    rod("steel",(x,y+.108*edge,.01),(x,y+.108*edge,.051),.026,6)
                    rod("cast",(x,y+.108*edge,.043),(x,y+.108*edge,.067),.014,10)
            if face=="rear":
                # A shallow copper leader drains to a buried shoe without
                # projecting a step into the old party line.
                for x in (-w+.45,w-.45):
                    edge = sum(l["height"] for l in p["floors"])
                    bend("cast",[(x,-.822,.074),(x,edge+.171,.074),
                                  (x,edge+.171,-.213)],.052,.071,12)
                    box("pine",(x,edge+.066,.074),(.232,.258,.142),.011)
                    for n in range(5):
                        y = .366+n*1.627
                        box("cast",(x,y,.031),(.203,.033,.055),.004)
                        ring("steel",(x,y,.074),Y,.055,.007,12)
