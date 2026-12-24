"""The Linden. Closed vestibule, bracket clock, iron rail and linen court."""
from math import atan2, cos, hypot, pi, sin, tau
from city_build import (ANGLES, V, X, Y, Z, beam, bend, box, group, lathe, lettering, local,
                        part, ring, rod, rx, ry, rz, section, solid, stock)
from forms import bridge, sweep


def glass(x,y,z,w,h,solid_pane=True):
    group("Glazing")
    part("glass",[(x+i*w/2,y+j*h/2,z) for i,j in ((-1,-1),(1,-1),(1,1),(-1,1))],[(0,1,2,3)])
    if solid_pane:
        solid("glass",(x,y,z),(w,h,.029))


def drape(p, w, h, pulled=.2, cloth="linen"):
    """Hanging cloth. Space the folds more closely where the tie pulls in the panel."""
    width = w*.645
    for side in (-1,1):
        nodes,faces,uvs = [],[],[]
        cols,rows = 27,14
        for j in range(rows+1):
            v = j/rows
            a = .75*pulled*(.18+.82*sin(pi*v*.86)**3)
            for i in range(cols+1):
                u = i/cols
                dz = .027*cos(tau*4.6*u+v*.623)+.009*sin(tau*10*u)
                x = side*(w*.61-u*width*(1-a))
                dy = h*v + v**6*.013*cos(tau*4.6*u)
                n = len(nodes)
                nodes.append(V(p)+V((x,-dy,dz)))
                if i and j:
                    face = [n-cols-2,n-cols-1,n,n-1]
                    if side<0:
                        face.reverse()
                    faces.append(face)
                    uvs.append([(m%(cols+1)*width/cols,m//(cols+1)*h/rows) for m in face])
        part(cloth,nodes,faces,uvs)


def reveal(o):
    """Shallow panelled room, varying rail height and curtain position by use."""
    w,h = o["width"],o["height"]
    x,y = o["u"],o["at"][1]
    front = o["wall"]=="front"
    parlor = front and o["floor"]=="street"
    left = o["id"].endswith("_left")
    pull = (.85 if left else .37) if parlor else (.07 if left else .42)
    group("Tenancy")
    with local((x,y,0)):
        box("umber",(0,h/2,-1.337),(w+.66,h+.95,.062),.003)
        for side in (-1,1):
            box("walnut",(side*(.28+w/2),h/2,-.793),(.042,h+.95,1.045),.004)
            box("walnut",(0,h/2+side*(.34+h/2),-.771),(w+.562,.048,1.074),.003)
        box("walnut",(0,-.026,-.563),(w+.093,.066,.739),.004)
        group("Shade")
        rod("walnut",(-w*.61,h+.07,-.405),(w*.61,h+.07,-.405),.017)
        drape((0,h+.06,-.405),w,h+.083,pull,"linen" if front else "awning")
        group("Tenancy")
        if parlor and left:
            # Salvaged brass table lamp with a pleated shade.
            lathe("gilt",(0,.012,-.707),Y,[(0,.125),(.029,.12),(.052,.067),(.096,.035),
                  (.132,.049),(.22,.055),(.311,.036),(.333,.018),(.54,.018)],20)
            lathe("linen",(0,.349,-.707),Y,[(0,.208),(.265,.128)],30,False)
            for y1,r in ((.349,.21),(.614,.128)):
                ring("walnut",(0,y1,-.707),Y,r,.007)
        elif not left:
            z = -.643
            lathe("terra",(-.069,.008,z),Y,[(0,.054),(.015,.063),(.057,.072),(.196,.122),
                  (.234,.127),(.252,.069),(.291,.051),(.319,.063)],18)
        if parlor:
            for j in range(3):
                box(("pine","mat","wine")[j],(.345,.036+.06*j,-.625),(.192,.059,.291),.004,ry(.074*j))


def hood(w,top,street):
    group("Hoods")
    key = "cast" if street else "granite"
    for v,h,d,pad in ((.059,.105,.094,.239),(.138,.063,.143,.298),
                      (.187,.034,.202,.363),(.226,.049,.251,.386)):
        box(key,(0,top+v,d/2-.006),(w+pad,h,d),.004)
    for s in (-1,1):
        x = s*(w/2+.057)
        section(key,[(-.019,-.183),(.033,-.183),(.063,-.116),(.142,.073),
                     (.193,.146),(-.019,.146)],(x,top,0),.099,ry(-pi/2))
        rod("granite",(x,top+.071,.105),(x,top+.071,.13),.026,10)
    box("steel",(0,top+.254,.121),(w+.428,.019,.279),.004,rx(.07))


def sash(o):
    x,y = o["u"],o["at"][1]
    w,h = o["width"],o["height"]
    front = o["wall"]=="front"
    glass(x,y+h*.5,-.149,w,h)
    group("Sashes")
    with local((x,y,0)):
        box("granite",(0,-.047,-.079),(w+.26,.094,.476),.006,rx(.041))
        box("cast",(0,-.1,.124),(w+.19,.032,.048),.003)
        for s in (-1,1):
            box("cast",(s*(w/2-.04),h/2,-.136),(.082,h,.168),.004)
            box("cast",(0,h/2+s*(h/2-.033),-.136),(w-.133,.069,.164),.004)
            box("cream",(s*(w/2-.079),h/2,-.063),(.029,h-.046,.026),.003)
        box("cream",(0,h/2,-.102),(.025,h-.117,.053),.002)
        box("cream",(0,h/2,-.089),(w-.122,.062,.086),.003)
        for m in (.249,.751):
            box("cream",(0,h*m,-.107),(w-.13,.019,.039),.002)
        hood(w,h,front)
    reveal(o)


def entry(o):
    x,y = o["u"],o["at"][1]
    h,w = o["height"],o["width"]
    front = o["wall"]=="front"
    ground = o["floor"]=="street" and front
    leaf = 2.297 if front else h
    with local((x,y,0)):
        group("Doors")
        box("granite",(0,.008,-.048),(w+.21,.026,.475),.005)
        if leaf<h:
            glass(0,(leaf+h)/2,-.144,w,h-leaf)
            group("Doors")
            box("mat",(0,(leaf+h)/2,-.328),(w+.051,h-leaf+.067,.024),.003)
            for s in (-1,1):
                box("cream",(s*w*.292,(leaf+h)/2,-.11),(.039,h-leaf,.046),.003)
            box("cast",(0,leaf,-.094),(w,.079,.274),.004)
            if ground:
                lettering("cream","1789",(0,(leaf+h)/2,-.092),.413,.154,depth=.009)
        for s in (-1,1):
            box("walnut",(s*(w/2-.026),h/2,-.158),(.059,h,.296),.005)
            box("cream",(s*(w/2+.052),h/2,.047),(.162,h,.104),.007)
            box("cast",(s*(w/2-.011),h/2,.026),(.057,h,.164),.004)
            # Hardware is fastened to the two stiles. Lower fields are raised timber.
            u = s*(w/4-.021)
            box("umber",(u,leaf/2,-.126),(w/2-.043,leaf,.072),.005)
            for key,breadth in (("walnut",.138),("umber",.181),("walnut",.224)):
                extra = breadth-.138
                box(key,(u,.422,-.087+extra*.182),(w/2-breadth,.553-extra,.017),.004)
            box("gilt",(u,.091,-.081),(w/2-.103,.135,.015),.003)
            for i in range(5):
                v = .882+i*.256
                box("walnut",(u,v,-.084),(w/2-.162,.212,.019),.004)
                box("cast",(u,v,-.067),(w/2-.218,.164,.022),.004)
                for j in range(4):
                    box("pine",(u,v-.061+j*.041,-.049),(w/2-.229,.041,.025),.002,rx(.274))
            box("gilt",(s*.069,1.107,-.081),(.066,.29,.016),.004)
            bend("gilt",[(s*.069,1.222,-.078),(s*.069,1.222,.022),
                         (s*.069,1.064,.022),(s*.069,1.064,-.078)],.012,.029,10)
        solid("wood",(0,leaf/2,-.126),(w,leaf,.07))
        # A closed deadlock through the fixed leaf. No operable receiver.
        box("cast",(0,.903,-.041),(.261,.117,.061),.008)
        rod("gilt",(0,.903,-.011),(0,.903,.014),.037)
        box("soot",(0,.902,.015),(.006,.024,.005),.001)
        for s in (-1,1):
            rod("steel",(s*.106,.903,-.019),(s*.106,.903,.003),.011,6)
        hood(w,h,front)
        if ground:
            box("pine",(0,3.024,.074),(1.689,.206,.153),.006)
            lettering("cream","THE LINDEN",(0,3.023,.155),1.291,.117,depth=.01)


def wall(p,run):
    level = next(row for row in p["floors"] if row["id"]==run["floor"])
    y = level["y"]
    high = y+level["height"]
    front = run["face"]=="front"
    def panel(a,b,base,top):
        if min(b-a,top-base)<.0001:
            return
        group("Shell")
        stock("brick",((a+b)/2,(base+top)/2,-.15),(b-a,top-base,.3),collision="concrete")
        if front:
            group("Render")
            stock("stucco",((a+b)/2,(base+top)/2,.008),(b-a,top-base,.016))
    with local((run["x"],0,run["z"]),ry(ANGLES[run["face"]])):
        left = -run["span"]/2
        for o in sorted((o for o in p["openings"] if o["run"]==run["id"]),key=lambda t:t["u"]):
            a,b = o["u"]-o["width"]/2,o["u"]+o["width"]/2
            v = o["at"][1]
            panel(left,a,y,high)
            panel(a,b,y,v)
            panel(a,b,v+o["height"],high)
            (entry if o["kind"]=="door" else sash)(o)
            left = b
        panel(left,run["span"]/2,y,high)


def clock():
    """Two dial plates in a pressed copper case with bracket struts and a frosted globe."""
    group("Clock")
    with local((-1.391,2.842,1.141)):
        stock("cast",(0,0,0),(.321,1.217,.901),.018,collision="metal")
        for h in (-.416,.471):
            box("cast",(0,h,-1.094),(.279,.241,.113),.009)
            box("cast",(0,h,-.764),(.097,.079,.671),.005)
            for s in (-1,1):
                for t in (-1,1):
                    rod("steel",(.083*s,h+.091*t,-1.041),(.083*s,h+.091*t,-1.022),.011,6)
        beam("cast",(0,.457,-.517),(0,-.401,-1.071),.043,.059)
        for y,h,w,d in ((-.614,.073,.404,.978),(-.551,.033,.364,.943),
                        (.563,.043,.381,.967),(.613,.052,.42,1.025)):
            box("cast",(0,y,0),(w,h,d),.006)
        for s in (-1,1):
            with local((s*.162,0,0),ry(s*pi/2)):
                for t in (-1,1):
                    lathe("gilt",(t*.393,-.568,.014),Y,[(0,.042),(.091,.034),(.122,.02),
                          (1.009,.021),(1.041,.041),(1.116,.044)],14)
                rod("cream",(0,-.114,0),(0,-.114,.011),.342,48)
                ring("gilt",(0,-.114,.025),Z,.36,.019,48)
                for i in range(60):
                    a = tau*i/60
                    box("cast",(.313*sin(a),-.114+.313*cos(a),.015),
                        (.009,.024 if i%5==0 else .011,.006),.001,rz(-a))
                    if i%5==0:
                        value = str(i//5 or 12)
                        lettering("cast",value,(.261*sin(a),-.114+.261*cos(a),.017),
                                  .039*len(value),.053,depth=.004)
                for a,r in ((-.811,.176),(1.279,.241)):
                    beam("cast",(0,-.114,.034),(r*sin(a),r*cos(a)-.114,.034),.017,.023,.003)
                rod("gilt",(0,-.114,.035),(0,-.114,.061),.026)
                box("pine",(0,.398,.012),(.681,.227,.026),.005)
                lettering("gilt","LINDEN",(0,.397,.034),.581,.112,depth=.012)
        bridge("pine",[[(s*w,y,t*d) for s,t in ((1,1),(1,-1),(-1,-1),(-1,1))]
              for y,w,d in ((.633,.192,.461),(.657,.192,.461),(.687,.161,.393),
                            (.728,.108,.195),(.793,.061,.072))])
        lathe("opal",(0,.794,0),Y,[(0,.039),(.034,.087),(.082,.108),(.137,.101),
              (.168,.079),(.191,.041),(.203,.009)],24)


def stoop():
    group("Grade")
    with local((-2.274,0,0)):
        for i in range(3):
            top = -i*.174
            z,d = (.413,.826) if i==0 else (.826+(i-.5)*.337,.337)
            stock("umber_stone",(0,(top-.829)/2,z),(1.995,top+.829,d),.004,collision="concrete")
            box("granite",(0,top-.049,z+.014),(2.037,.105,d+.042),.008)
            for j in range(3):
                box("cast",(0,top+.005,z+d/2-.032-.018*j),(1.692,.004,.009),.001)
        for s in (-1,1):
            x = .909*s
            for z,h in ((.23,0),(.742,0),(1.387,-.348)):
                lathe("cast",(x,h,z),Y,[(0,.067),(.036,.069),(.076,.036),(.811,.026),
                      (.852,.045),(.888,.036),(.93,.047),(.966,.021)],16)
            bend("cast",[(x,.884,.064),(x,.884,.743),(x,.532,1.407),(x,.412,1.407)],.026,.055,12)
            for i in range(7):
                z = .352+i*.146
                v = max(0,z-.742)*.539
                rod("cast",(x,.134-v,z),(x,.869-v,z),.011,10)
            bend("cast",[(x,.135,.221),(x,.135,.742),(x,-.214,1.388)],.011,.035,10)
            solid("metal",(x,.314,.783),(.062,1.016,1.29))
        box("mat",(0,.011,.398),(1.115,.021,.583),.004)
        for s in (-1,1):
            box("ochre",(0,.022,.398+s*.253),(1.056,.003,.009))
        # Gilt key escutcheons and a row of speaking buttons.
        x = .948
        box("walnut",(x,1.435,.044),(.213,.689,.081),.008)
        box("gilt",(x,1.435,.093),(.178,.648,.022),.005)
        for u in (-.069,.069):
            for v in (-.304,.304):
                rod("steel",(x+u,1.435+v,.103),(x+u,1.435+v,.106),.006,12)
                box("soot",(x+u,1.435+v,.106),(.009,.0015,.0009),0,rz(12*u+v))
        for i in range(5):
            y = 1.205+i*.113
            # Dark bakelite surround, burnished brass lip and domed porcelain button.
            lathe("cast",(x+.041,y,.103),Z,[(0,.028),(.004,.028),(.006,.025),
                  (.017,.024),(.021,.021)],24)
            ring("gilt",(x+.041,y,.124),Z,.019,.002,24)
            lathe("cream",(x+.041,y,.121),Z,[(0,.015),(.006,.015),(.011,.013),
                  (.013,.009),(.014,.002)],24)
            with local((x-.033,y,.104),rz(.02*cos(i*3))):
                box("walnut",(0,0,.001),(.084,.044,.005),.002)
                box("cream",(0,0,.004),(.077,.036,.003),.001)
                for s in (-1,1):
                    box("steel",(s*.038,0,.005),(.004,.039,.004),.0008)
                lettering("cast",("DESK","201","202","301","302")[i],(0,0,.006),.054,.016,"Sans",.002)
        box("cast",(.928,1.792,.089),(.252,.022,.178),.003,rx(.095))


def ironwork(width):
    group("Balcony")
    box("walnut",(0,1.001,0),(width,.055,.064),.009)
    for h in (.112,.777,.943):
        box("cast",(0,h,0),(width,.026,.036),.003)
    n = max(2,round(width/.16))
    for j in range(n+1):
        x = width*(j/n-.5)
        rod("cast",(x,.097,0),(x,.954,0),.009,8)
        if j<n:
            u = x+width/(2*n)
            ring("cast",(u,.859,0),Z,width/(2*n)-.011,.008,13)
            for sign in (-1,1):
                bend("cast",[(u,.149,0),(u+sign*width/(2*n),.366,0),(u,.735,0)],
                     .008,.022,7)
    solid("metal",(0,.547,0),(width,.921,.061))


def balcony(y):
    group("Balcony")
    with local((1.039,y,0)):
        stock("cast",(0,-.108,.513),(4.597,.214,1.148),.007,collision="metal")
        box("granite",(0,-.079,1.048),(4.631,.111,.112),.009)
        for x in (-2.105,-.874,.874,2.105):
            box("cast",(x,-.346,.061),(.118,.559,.126),.008)
            beam("cast",(x,-.558,.139),(x,-.227,.968),.068,.075,.004)
            bend("cast",[(x,-.548,.117),(x,-.328,.204),(x,-.282,.584)],.022,.094,12)
        for s in (-1,1):
            x = s*2.198
            with local((x,0,.506),ry(pi/2)):
                ironwork(.989)
            lathe("cast",(x,.001,1.009),Y,[(0,.074),(.107,.058),(.144,.029),(.897,.033),
                  (.971,.058),(1.019,.047),(1.087,.073),(1.126,.023)],20)
        with local((0,0,1.013)):
            ironwork(4.392)


def pressed_linen(line, centre, width, drop, fabric):
    # Fold over the cord. The fixed pegs gather the top while the lower
    # edges can splay, ripple and skew with the weight of the wet hems.
    group("Shade")
    sections = [(-drop*v/10,.021+v*.008) for v in range(10,0,-1)]
    sections += [(-.018,.014),(.004,.011),(.011,0),(.004,-.011),(-.018,-.016)]
    sections += [(-drop*v/17,-.023-v*.012) for v in range(1,9)]
    cols = 32
    def point(i,j):
        u = i/cols - .5
        a = centre+u*width
        dy,z = sections[j]
        v = -dy/drop
        folds = sin(22*u+v*.46) + .37*sin(47*u-.29*v)
        return V((a+v*(.044*u+.021*centre),line(a)+dy+.04*v*(u+.41*folds),
                  z+min(1.,max(0.,v*4))*(.037*folds+.017*u)))
    for j in range(len(sections)-1):
        nodes = [point(i,k) for i in range(cols+1) for k in (j,j+1)]
        faces = [(2*i,2*i+2,2*i+3,2*i+1) for i in range(cols)]
        tex = [[(k//2*width/cols,(j+k%2)*drop/11) for k in face] for face in faces]
        band = "cream" if fabric == "awning" else "pine"
        part(band if j in (1,3,len(sections)-3) else fabric,nodes,faces,tex)
    for s in (-1,1):
        peg = centre+s*width*.393
        with local((peg,line(peg)+.012,0),rx(.126*s)):
            for side in (-1,1):
                box("wood",(0,0,.014*side),(.017,.083,.011),.001,rx(-.083*side))
            rod("steel",(-.012,.006,0),(.012,.006,0),.005,10)


def veranda(p):
    group("Veranda")
    grade = p["yard"]["grade"]
    with local((0,0,-p["depth"]),ry(pi)):
        for h in (.0,p["floors"][1]["y"],p["floors"][2]["y"]):
            if not h:
                stock("brick",(0,-.451,.998),(6.611,.845,1.992),collision="concrete")
                for i in range(2):
                    top = -.189*(i+1)
                    stock("granite",(2.264,(top-.701)/2,2.151+.322*i),
                          (1.758,.701+top,.329),.005,collision="concrete")
            stock("walnut",(0,h-.089,1.027),(6.631,.176,2.062),.005,collision="wood")
            for i in range(12):
                box("wood",(0,h-.004,.089+i*.17),(6.598,.022,.166),.003)
            box("pine",(0,h-.135,2.046),(6.702,.241,.045),.004)
            if h:
                width=6.301
                for v in (.164,.856,.996):
                    box("cream",(0,h+v,1.801),(width,.043,.066),.004)
                for i in range(42):
                    x = (i-20.5)*.149
                    box("pine",(x,h+.501,1.801),(.033,.927,.033),.003)
                solid("wood",(0,h+.548,1.801),(width,.973,.071))
                for s in (-1,1):
                    for v in (.192,.623,.983):
                        box("cream",(s*3.107,h+v,.869),(.089,.066,1.779),.004)
                    solid("wood",(s*3.107,h+.527,.91),(.093,1.003,1.786))
            for x in (-3.107,-1.029,1.109,3.107):
                top = next(f for f in p["floors"] if f["y"]==h)["height"]-.236
                box("cream",(x,h+top/2,1.8),(.115,top,.129),.004)
                box("pine",(x,h+.226,1.8),(.149,.452,.151),.005)
                box("pine",(x,h+top-.083,1.8),(.177,.167,.164),.005)
                beam("pine",(x,h+top-.452,1.8),(x,h+top-.023,1.314),.066,.076)
                solid("wood",(x,h+top/2,1.8),(.134,top,.143))
            box("pine",(0,h+top+.059,1.799),(6.469,.139,.142),.004)
        height = sum(f["height"] for f in p["floors"])
        stock("cast",(0,height-.103,1.172),(6.891,.102,2.361),.006,rx(.088),"metal")
        for x in range(-6,7):
            box("steel",(x*.539,height-.047,1.172),(.027,.057,2.349),.003,rx(.088))
        # Exterior screen guards the shared laundry room. Ends return to masonry.
        for z in (0.128,1.724):
            box("pine",(-1.027,1.427,z),(.113,2.871,.088),.004)
        for i in range(25):
            box("cream",(-1.027,1.876+i*.031,.909),(.034,.034,1.623),.003,rz(.45))
        # Drying lines tied to stanchions, two towels left on the upper level.
        with local((0,p["floors"][1]["y"],1.347)):
            for x in (-2.995,2.995):
                rod("cast",(x,0,0),(x,2.21,0),.024)
            for j in range(16):
                x = -3+j*.375
                def line(u):
                    return 1.823+.0177*u*u
                rod("mat",(x,line(x),0),(x+.375,line(x+.375),0),.005,6)
            pressed_linen(line,-2.153,.618,.714,"awning")
            pressed_linen(line,-1.483,.527,.593,"linen")
            pressed_linen(line,-.271,.774,.862,"linen")
        group("Service")
        for x in (-3.268,3.268):
            bend("pine",[(x,height+.217,-.316),(x,height+.217,.124),(x,grade+.21,.124),
                         (x,grade+.105,.417)],.055,.088,14)
            for h in range(6):
                v = .53+h*1.806
                box("cast",(x,v,.047),(.128,.054,.132),.004)
                ring("steel",(x,v,.123),Y,.058,.007,16)


def skylight(p,h):
    sky = p["skylight"]
    w,d = sky["width"],sky["depth"]
    x0,z0 = sky["x"],sky["z"]
    group("Roof")
    with local((x0,h+.214,z0)):
        for s in (-1,1):
            stock("pine",(s*w/2,.151,0),(.106,.344,d+.117),.004,collision="metal")
            section("pine",[(-w/2,0),(w/2,0),(w/2,.365),(0,.914),(-w/2,.365)],
                    (0,0,s*d/2),.115)
            solid("metal",(0,.239,s*d/2),(w,.477,.121))
            angle = rz(-s*atan2(.556,w/2))
            span = hypot(.556,w/2)
            with local((s*w/4,.608,0),angle):
                group("Glazing")
                part("glass",[(a*span/2,0,b*d/2) for a,b in ((1,1),(1,-1),(-1,-1),(-1,1))],[(0,1,2,3)])
                solid("glass",(0,0,0),(span,.044,d))
                group("Roof")
                box("linen",(0,-.161,0),(span,.021,d+.06))
                for i in range(9):
                    box("cast",(0,.029,d*(i/8-.5)),(span+.129,.056,.052),.004)
        rod("cast",(0,.926,-d/2-.087),(0,.926,d/2+.087),.067,20)


def crown(p):
    w,d = p["width"],p["depth"]
    top = sum(f["height"] for f in p["floors"])
    sky = p["skylight"]
    x,z = sky["x"],sky["z"]
    a,b = x-sky["width"]/2,x+sky["width"]/2
    e,f = z-sky["depth"]/2,z+sky["depth"]/2
    group("Roof")
    for l,r,t,u in ((-w/2,w/2,-d,e),(-w/2,w/2,f,0),(-w/2,a,e,f),(b,w/2,e,f)):
        stock("roof",((l+r)/2,top+.033,(t+u)/2),(r-l,.366,u-t),collision="concrete")
    for s in (-1,1):
        for j in range(3):
            y = top+.627-.095*j
            x = s*(w/2-.127)
            z = -(j+.5)*d/3
            stock("brick",(x,(y+top)/2,z),(.254,y-top,d/3),collision="concrete")
            box("granite",(x,y+.043,z),(.267,.086,d/3),.004)
            box("cast",(x-s*.136,top+.282,z),(.086,.186,d/3),.004)
        box("brick",(0,top+.205,-d/2+s*(d/2-.126)),(w-.499,.41,.252),.004)
        box("granite",(0,top+.454,-d/2+s*(d/2-.126)),(w-.499,.088,.287),.004)
    for x,z in ((-2.788,-3.845),(2.682,-6.167),(2.682,-17.12)):
        stock("brick",(x,top+.912,z),(.736,1.594,.824),collision="concrete")
        box("granite",(x,top+1.774,z),(.832,.134,.902),.008)
        for s in (-1,1):
            u = z+s*.184
            lathe("terra",(x,top+1.841,u),Y,[(0,.161),(.047,.162),(.316,.121),
                  (.34,.154),(.394,.154),(.394,.092),(.017,.092)],20,False)
            rod("soot",(x,top+1.905,u),(x,top+2.028,u),.127)
    skylight(p,top)
    group("Cornice")
    for h,t,r,key in ((-.445,.087,.116,"cast"),(-.314,.171,.146,"pine"),
                      (-.169,.099,.237,"cream"),(-.093,.053,.262,"gilt"),
                      (.006,.172,.297,"cast"),(.103,.056,.412,"cream"),
                      (.181,.092,.523,"pine"),(.241,.031,.548,"steel")):
        box(key,(0,top+h,r/2),(w,t,r),.004)
    for j in range(39):
        box("cream",((j-19)*.176,top-.311,.161),(.087,.133,.08),.004)
    for j in range(9):
        x = (j-4)*.811
        section("cast",[(.045,-.396),(.176,-.396),(.187,-.243),(.229,-.026),(.372,.063),
                          (.413,.114),(.046,.119)],(x,top,0),.127,ry(-pi/2))
    box("granite",(0,3.586,.041),(w,.137,.16),.004)
    box("pine",(0,3.674,.067),(w,.052,.184),.004)


def court(p):
    """Keep the yard pitched to the service gate beyond the last high grade sample."""
    yard = p["yard"]
    x0,z0,x1,z1 = yard["rect"]
    grade,low = yard["grade"],yard["gate_grade"]
    w = x1-x0
    k = -36.48
    length = hypot(k-z0,grade-low)
    angle = rx(-atan2(grade-low,k-z0))
    group("Court")
    stock("lot_grit",(0,grade-.29,(k+z1)/2),(w,.582,z1-k),collision="concrete")
    stock("lot_grit",V((0,grade,k))-angle@V((0,.271,length/2)),
          (w,.542,length),axes=angle,collision="concrete")
    # Paved walking strip, yard gully and stone curb.
    for z,d,pos,rot in ((z1,z1-k,V((-2.255,grade,z1)),rx(0)),
                        (k,length,V((-2.255,grade,k)),angle)):
        with local(pos,rot):
            stock("paving",(0,.012,-d/2),(1.757,.039,d),.003)
            for s in (-1,1):
                box("umber_stone",(s*.878,.029,-d/2),(.087,.048,d),.004)
            for j in range(1,7):
                box("umber_stone",(0,.031,-d*j/7),(1.696,.009,.014),.002)
    for s in (-1,1):
        x = s*(w/2-.132)
        for i in range(6):
            a = z1+(z0-z1)*i/6
            b = z1+(z0-z1)*(i+1)/6
            y = grade-min(.36,.14*max(0,i-3))
            stock("brick",(x,y+.733,(a+b)/2),(.258,2.236,a-b),collision="concrete")
            box("granite",(x,y+1.901,(a+b)/2),(.267,.108,a-b),.006)
            z = b+.242
            stock("brick",(x-s*.099,y+.791,z),(.42,2.463,.453),collision="concrete")
            box("granite",(x-s*.099,y+2.067,z),(.445,.09,.483),.008)
    with local((0,low,z0+.141),ry(pi)):
        stock("brick",(-.898,.927,0),(4.438,1.879,.264),collision="concrete")
        box("granite",(-.898,1.917,0),(4.465,.119,.289),.005)
        stock("brick",(1.324,1.029,0),(.358,2.077,.306),collision="concrete")
        box("granite",(1.324,2.104,0),(.404,.101,.335),.004)
        with local((2.298,0,0)):
            for i in range(11):
                x = (i-5)*.143
                box("pine",(x,.686,0),(.139,1.301,.059),.005)
                rod("cast",(x,1.32,0),(x,1.957,0),.014,9)
                lathe("cast",(x,1.962,0),Y,[(0,.018),(.059,.047),(.169,.005)],8)
            for y in (.138,.774,1.311,1.783,1.951):
                box("cast",(0,y,.011),(1.607,.056,.087),.003)
            for s in (-1,1):
                box("cast",(s*.768,1,0),(.053,1.997,.084),.004)
                for y in (.211,1.694):
                    rod("steel",(s*.773,y,.047),(s*.773,y+.126,.047),.021,12)
            solid("metal",(0,1,0),(1.603,1.981,.095))
            box("cast",(-.69,.982,.062),(.295,.162,.067),.005)
            rod("gilt",(-.69,.982,.094),(-.69,.982,.113),.029,16)
            box("soot",(-.69,.982,.116),(.006,.023,.006),.002)
    # A failed drain has shut down the laundry. Empty lines, folded racks
    # and a wheeled basket remain behind the locked privacy wall.
    for z in (-27.49,-34.916):
        lathe("cast",(.981,grade,z),Y,[(0,.146),(.127,.122),(.166,.053),(2.154,.037)],16)
        rod("cast",(-.273,grade+2.089,z),(2.235,grade+2.089,z),.039)
        solid("metal",(.981,grade+1.072,z),(.109,2.153,.109))
        for u in (-.195,2.157):
            beam("cast",(.981,grade+1.431,z),(u,grade+2.078,z),.039,.042)
    for i in range(5):
        x = -.154+i*.559
        sweep("mat",[(x,grade+1.922+.165*((j-12)/12)**2,-27.49-j*7.426/24)
                     for j in range(25)],.006,6)
    with local((1.158,grade,-25.558),ry(.121)):
        box("cast",(0,.19,0),(1.078,.069,.682),.006)
        for s in (-1,1):
            for t in (-1,1):
                x,z = s*.454,t*.256
                rod("steel",(x,.073,z),(x,.16,z),.022)
                rod("soot",(x-.031,.069,z),(x+.031,.069,z),.069)
        bridge("linen",[[(s*w,h,t*d) for s,t in ((1,1),(1,-1),(-1,-1),(-1,1))]
                         for h,w,d in ((.202,.481,.279),(.402,.556,.334),
                                       (.846,.577,.368),(.899,.574,.371),(.899,.536,.331),(.227,.453,.246))])
        for s in (-1,1):
            bend("steel",[(s*.551,.196,.319),(s*.592,.943,.373),
                          (s*.592,.943,-.373),(s*.551,.196,-.319)],.017,.064)
        for z in (-.377,.377):
            rod("steel",(-.588,.89,z),(.588,.89,z),.017)
        solid("metal",(0,.489,0),(1.157,.856,.711))
    with local((x0+.26,grade,-29.638),ry(pi/2)):
        bend("steel",[(0,0,.067),(0,.723,.067),(0,.723,.261),(0,.628,.261)],.022,.063)
        ring("wine",(0,.856,.154),Y,.079,.011)
        rod("steel",(0,.722,.154),(0,.854,.154),.013)
        for i in range(6):
            ring("pine",(.621,.507,.067+i*.025),Z,.324,.012,36)
        box("cast",(.621,.819,.101),(.292,.058,.248),.006)


def build(p):
    if p["archetype"]!="boarding_house/1" or p["access"]!="inaccessible":
        raise ValueError("The Linden is an inaccessible side-hall lodging house")
    group("Grade")
    stock("granite",(0,-.599,-p["depth"]/2),(p["width"],1.198,p["depth"]),collision="concrete")
    # Metal cover above the narrow construction joint with Franklin Coil.
    stock("cast",(-3.58,3.417,-.084),(.20,8.051,.086),collision="metal")
    box("cast",(-3.58,3.417,-.011),(.212,8.051,.067),.005)
    for run in p["walls"]:
        if run["thickness"]>.25:
            wall(p,run)
    stoop()
    clock()
    balcony(p["floors"][1]["y"])
    veranda(p)
    crown(p)
    court(p)
