"""Byrd Exchange. Background Blender geometry for the private section study."""
from math import cos, pi, radians, sin, tau

from city_build import (ANGLES, SIDES, X, Y, Z, beam, bend, box, group, lathe, lettering,
                        local, part, ring, rod, rx, ry, rz, solid, stock)
from counter_sites_build import slab
from lunch_furnish_build import wc
from neighborhood_hall_furnish_build import council, sheet
from trade_interiors import wash_stand


def footing(p):
    s=p["tower"]["section"]
    y=p["origin"][1]
    group("Grade")
    d=p["depth"]
    vents={(v["wall"],v["bay"]):v for v in p["tower"]["intakes"]}
    def retainer(width,t,low,vent):
        def fill(u,w,b,f):
            stock("umber_stone",(u,(b+f)*.5,-t/2),(w,f-b,t),collision="concrete")
        if not vent:
            fill(0,width,low,-.30)
            return
        # Build the reveal through the retaining wall. The screen two
        # handspans behind the blades blocks entry and admits air.
        a=vent["sill_y_m"]-y
        b=a+vent["height_m"]
        w=width-1.044
        fill(0,width,low,a)
        fill(0,width,b,-.30)
        for side in SIDES:
            fill(side*(width+w)*.25,(width-w)*.5,a,b)
        stock("soot",(0,(a+b)*.5,.013-t),(w,b-a,.026),collision="metal")
    for i,b in enumerate(s["downhill_bands"]):
        l,_,r,_=b["rect"]
        low=b["buried_to_y_m"]-y
        top=b["service_y_m"]-y if b["service_y_m"] is not None else -.012
        # Only the downhill portion has an air gap below the entrance deck.
        stock("granite",((l+r)*.5,(low+top)*.5,-d*.5),(r-l,top-low,d),collision="concrete")
        if top<-.30:
            stock("granite",((l+r)*.5,-.156,-d/2),(r-l,.288,d),collision="concrete")
            with local(((l+r)*.5,0,0)):
                retainer(r-l,.378,top,vents.get(("front",i)))
            stock("umber_stone",((l+r)*.5,(top-.30)/2,-d+.189),(r-l,-.30-top,.378),collision="concrete")
            stock("granite",(r-.102,(top-.30)/2,-d*.5),(.204,-.30-top,d-.756),collision="concrete")
            if not i:
                stations=s["inward_m"]
                for j,(a,c) in enumerate(zip(stations,stations[1:])):
                    with local((l,0,-(a+c)*.5),ry(-pi/2)):
                        retainer(c-a,.204,top,vents.get(("west",j)))
        # Formwork reveals and tie caps continue across changes in level.
        for k in range(int((-low-.183)/.634)):
            h=-.364-k*.634
            box("cast",((l+r)/2,h,.006),(r-l,.017,.018))
            if not i:
                box("cast",(l-.006,h,-d*.5),(.018,.017,d))
            for x in (l+.281,r-.281):
                rod("steel",(x,h-.104,-.004),(x,h-.104,.027),.026,10)
        box("cast",(l+.012,(low-.314)*.5,.007),(.023,-low-.314,.023))
    group("Interiors")
    stock("tile",(0,-.006,-d/2),(p["width"]-.12,.012,d-.12),collision="concrete")
    group("Vent")
    for v in p["tower"]["intakes"]:
        wall,i=v["wall"],v["bay"]
        if wall=="front":
            a,b=s["x_axis_m"][i:i+2]
            x,z=.5*(a+b),0
        else:
            a,b=s["inward_m"][i:i+2]
            x,z=(-1 if wall=="west" else 1)*p["width"]*.5,-.5*(a+b)
        with local((x,v["sill_y_m"]-y,z),ry(ANGLES[wall])):
            w,h=b-a-1.044,v["height_m"]
            for u in SIDES:
                box("steel",(u*w/2,h/2,.069),(.106,h+.12,.138),.003)
            for j in range(8):
                box("cast",(0,.044+.092*j,.111),(w,.019,.123),.002,rx(.641))
            for j in range(5):
                u=(j-2)*w/4
                box("pine",(u,h/2,.168),(.042,h,.031),.003)
                for t in (.047,h-.047):
                    rod("steel",(u,t,.149),(u,t,.194),.014,6)
            stock("granite",(0,-.073,.104),(w+.313,.136,.265),.007,rx(.078))
            box("cast",(0,h+.031,.073),(w+.138,.067,.187),.003)


def pane(o,closed,t,index):
    base,width,h=o["at"][1],o["width"],o["height"]
    ground=o["floor"]=="street"
    edge=.004 if ground else 0
    depth=-t*.5
    # One sheet of safety glazing per aperture. The aluminium face and
    # internal channels clasp the glazing plane on opposite sides.
    group("Glazing")
    part("glass",[(a*width*.5,v,depth) for a,v in ((-1,0),(1,0),(1,h),(-1,h))],[(0,1,2,3)])
    solid("glass",(0,h*.5,depth),(width,h,.04))
    group("Shades")
    if o["id"]=="counter":
        for a in SIDES:
            box("steel",(a*(width*.5-.027),h*.5,depth),(.057,h,t+.08),.004)
            box("cast",(0,(1+a)*h*.5,depth),(width,.067,t+.115),.005)
        box("walnut",(0,-.013,.122),(width+.261,.071,.277),.006)
        box("gilt",(0,-.008,.258),(width+.245,.044,.019),.003)
        for i in range(3):
            for j in range(-3,4):
                rod("cast",(.027*j,.367+.029*i,depth-.009),(.027*j,.367+.029*i,depth+.009),.008,8)
        box("cast",(0,h+.216,.057),(1.886,.327,.123),.008)
        lettering("cream",o.get("sign","KEY CONTROL"),(0,h+.216,.123),1.524,.139,"Sans",.008)
        return
    for k in range(5):
        u=(k-2)*width*.25
        box("cast",(u,h/2,depth),(.076,h,.281),edge)
        box("steel",(u,h/2,-.008),(.028,h,.014))
    for v in (.031,h-.671,h-.037):
        box("cast",(0,v,depth),(width,.077,.218),edge)
    stock("granite",(0,-.061,-.072),(width+.193,.139,.399),edge)
    if closed:
        # Blind rooms still have depth between the rolled screen, matching
        # partition and back wall. Keep occasional empty bays visible.
        box("soot",(0,h/2,-1.514),(width+.45,h+.333,.075))
        box("plaster",(0,h+.016,-.893),(width+.441,.075,1.364))
        box("umber_stone",(0,-.026,-.926),(width+.425,.057,1.266))
        for sign in SIDES:
            box("ghost",(sign*(width/2+.061),h/2,-.928),(.174,h+.101,1.269))
        for k in range(4):
            u=(k-1.5)*width*.25
            cover=(.149,.813,.663,.931,.447,.067)[(index+3*k+k//2)%6]
            height=cover*h
            box("mat" if index%5==1 else "linen",(u,h-height*.5,-.451),(width*.246,height,.023))
            box("steel",(u,h-height,-.451),(width*.249,.024,.039))
        if index%3==1:
            box("ghost",(0,h/2,-1.092),(.111,h,.949))
    if ground:
        for j in range(7):
            u=(j-3)*width/7
            box("soot",(u,.086,-.045),(.079,.011,.017),.001)
            rod("steel",(u,.075,-.103),(u,.075,-.036),.006,6)


def doors(o,t):
    width,h=o["width"],o["height"]
    group("DoorTrim")
    lift=o["id"].startswith("lift_")
    for a in SIDES:
        u=a*(width*.5+.025)
        box("steel" if lift else "cast",(u,h*.5,-t*.5),(.054,h,t+.091),.004)
        box("gilt",(u,h*.5,.043),(.023,h,.021),.002)
    box("cast",(0,h+.026,-t*.5),(width+.102,.055,t+.117),.003)
    box("steel",(0,.005,-t*.5),(width,.012,t+.073),.002)
    if o["state"]=="sealed":
        solid("metal",(0,h/2,-t/2),(width,h,.091))
        box("cast",(0,h/2,-t/2),(width,h,.087),.004)
        if lift:
            for a in SIDES:
                box("steel",(a*width*.25,h/2,-.029),(width/2-.014,h-.035,.023),.003)
                box("cast",(a*width*.25,.164,-.013),(width/2-.079,.139,.021),.004)
            box("pine",(0,h+.19,.041),(.571,.212,.094),.005)
            lettering("cream","CAR  "+("A" if o["id"]=="lift_1" else "B"),(0,h+.19,.092),.443,.103,"Sans",.004)
        else:
            for a in SIDES:
                box("steel",(0,h*.5+a*.913,-.027),(width-.034,.255,.031),.004)
                box("steel",(.281*a,1,-.011),(.072,.371,.069),.003)
            box("gilt",(0,1,.049),(.803,.087,.087),.009)
            lettering("cream","STAFF",(0,1.644,-.033),.386,.085,"Sans",.007)
    labels={"bath":"WASHROOM","staff_in":"KEY ROOM","conference":"BOARD","to_files":"RECORDS","to_lifts":"ELEVATORS"}
    if o["id"] in labels:
        box("pine",(0,h+.234,.027),(1.223,.258,.062),.006)
        lettering("cream",labels[o["id"]],(0,h+.234,.061),.884,.108,"Sans",.007)


def wall(p,run):
    f=next(v for v in p["floors"] if v["id"]==run["floor"])
    y,h=f["y"],f["height"]
    t=run["thickness"]
    outer=t>.2
    def panel(a,b,lo,hi):
        if min(b-a,hi-lo)<.002:
            return
        group("Shell")
        mid=(a+b)*.5
        stock("granite" if outer else "plaster",(mid,(lo+hi)/2,-t*.5),(b-a,hi-lo,t),collision="concrete")
        if not y and not lo:
            group("Interiors")
            for sign in ((-1,) if outer else SIDES):
                z=sign*.014+(-t if sign<0 else 0)
                box("cast",(mid,.056,z),(b-a,.112,.029),.004)
                box("steel",(mid,.117,z),(b-a,.015,.031),.002)
    with local((run["x"],0,run["z"]),ry(ANGLES[run["face"]])):
        a=-run["span"]*.5
        for o in sorted((o for o in p["openings"] if o["run"]==run["id"]),key=lambda o:o["u"]):
            window=o["kind"]=="window"
            u,g=o["u"],o["at"][1]
            radius=o["width"]*.5+(0 if window else .052)
            panel(a,u-radius,y,y+h)
            panel(u-radius,u+radius,y,g)
            panel(u-radius,u+radius,g+o["height"],y+h)
            with local((u,g,0)):
                if window:
                    closed=not next(r["reachable"] for r in p["rooms"] if r["id"]==o["b"])
                    pane(o,closed,t,int(round(abs(u)+g*3)))
                else:
                    doors(o,t)
            a=u+radius
        panel(a,run["span"]*.5,y,y+h)


def cladding(p,top):
    w,d=p["width"]/2,p["depth"]
    s=p["tower"]["section"]
    group("Piers")
    for wall in ("front","west","east"):
        face=wall=="front"
        span=2*w if face else d
        x=0 if face else (-w if wall=="west" else w)
        n=8 if face else 7
        with local((x,0,0 if face else -d*.5),ry(ANGLES[wall])):
            base=p["floors"][1]["y"]
            for i in range(1,n):
                u=span*(i/n-.5)
                # Cast rain nose and paired steel shadow slot at the podium.
                stock("granite",(u,(base-.318)/2,.127),(.685,base-.318,.273),.012,collision="concrete")
                for sign in SIDES:
                    box("cast",(u+sign*.278,base*.5-.168,.261),(.013,base-.313,.012))
                stock("umber_stone",(u,.131,.157),(.794,.262,.352),.007)
                depth=.431 if i in (1,n-1) else .252
                stock("granite",(u,(base+top)/2,depth/2-.038),(.883,top-base+.161,depth+.088),.012)
                for j,level in enumerate(p["floors"][1:]):
                    y=level["y"]
                    box("umber_stone",(u,y+.064,depth+.007),(.861,.025,.012))
                    box("cast",(u,y+1.976,depth+.009),(.064,3.735,.012))
            for level in p["floors"][1:]:
                y=level["y"]
                stock("cast",(0,y+.281,.036),(span,.551,.084))
                box("steel",(0,y+.518,.088),(span,.034,.023))
            for y,height,dep,mat in ((base-.338,.198,.311,"cast"),(base-.141,.227,.462,"granite"),
                    (top-.174,.324,.337,"granite"),(top+.031,.117,.394,"cast")):
                stock(mat,(0,y,dep*.5-.037),(span,height,dep),.011)
    # Keep the party wall blind and contained inside its survey line.
    for level in p["floors"]:
        y=level["y"]
        box("umber_stone",(0,y+.136,.003-d),(2*w-.045,.042,.012))
    # Occupied room ceiling and structural support above the large glazed bays.
    group("Ceilings")
    for level in p["floors"][1:]:
        y=level["y"]
        stock("plaster",(0,y-.15,-d*.5),(w*2-.147,.3,d-.147),collision="concrete")
    x=s["x_axis_m"][5]
    for u in s["x_axis_m"][5:8]:
        for z in s["inward_m"][1:4]:
            # The square posts align with returns of the partitions.
            stock("granite",(u-.084,2.217,-z-.081),(.316,4.434,.316),.01,collision="concrete")
    for j in range(16):
        box("steel",(x+1.187*j,4.524,-9.798),(.038,.034,18.994))
    for j in range(31):
        box("steel",(x+8.971,4.524,-.571-j*.619),(17.991,.033,.024))


def roof(p,top):
    w,d=p["width"]/2,p["depth"]
    group("Roof")
    stock("roof",(0,top-.15,-d*.5),(2*w-.106,.30,d-.106),collision="concrete")
    for side in SIDES:
        for x,z,width,length in ((0,-d*.5+side*(d/2-.139),2*w-.111,.159),(side*(w-.132),-d/2,.156,d-.309)):
            stock("granite",(x,top+.329,z),(width,.658,length),.004,collision="concrete")
            box("cast",(x,top+.674,z),(width+.059,.059,length+.057),.005)
    for j in range(25):
        box("cast",(0,top+.005,-1.798*(j+.7)),(2*w-.481,.017,.071))
    # The plant floor caps the shaft. Four screened louvers on each long
    # wall and two cowl fans over vibration isolators near the risers.
    l,b,r,f=p["tower"]["section"]["reserved_core_rect_m"]
    with local(((l+r)/2,top,(b+f)/2)):
        stock("cast",(0,1.957,0),(r-l,3.914,f-b),.027,collision="metal")
        stock("granite",(0,3.965,0),(r-l+.471,.226,f-b+.473),.011)
        for s in SIDES:
            with local((s*(r-l)/2,0,0),ry(s*pi/2)):
                for i in range(15):
                    box("steel",(0,.612+.186*i,.053),(f-b-.214,.034,.218),.003,rx(.627))
                for j in range(5):
                    box("pine",((j-2)*(f-b-.116)/4,1.945,.157),(.114,3.894,.113),.004)
        for sign in SIDES:
            with local((sign*2.406,4.078,.968)):
                for a in SIDES:
                    box("cast",(a*.837,.098,0),(.217,.196,2.41),.004)
                lathe("steel",(0,.158,0),Y,[(0,1.27),(.15,1.286),(.161,1.194),(.998,1.194),
                      (1.069,1.265),(1.168,1.274),(1.168,1.116),(.414,1.116)],48)
                rod("soot",(0,.441,0),(0,.529,0),1.106,48)
                for j in range(8):
                    with local((0,.895,0),ry(tau*j/8)):
                        box("pine",(.612,0,0),(.875,.053,.317),.009,rx(.343))
                rod("steel",(0,.66,0),(0,1.033,0),.241,28)
                for j in range(5):
                    ring("cast",(0,1.309,0),Y,.25+j*.211,.018,40)
                for j in range(4):
                    box("cast",(0,1.322,0),(2.353,.039,.035),.003,ry(j*pi/4))


def entrance(p):
    o=next(o for o in p["openings"] if o["id"]=="exchange")
    x=o["u"]
    slab(dict(p,counter=p["tower"]),o)
    a=p["aprons"][0]
    group("Grade")
    for sign in SIDES:
        u=x+sign*(a["span"]*.5-.073)
        d,h=a["length"],a["drop"]
        for i in range(6):
            t=.041+.181*i
            y,z=-h*t,d*t
            box("cast",(u,y+.362,z),(.059,.753,.065),.004)
            box("steel",(u,y+.028,z),(.129,.063,.136),.003)
            rod("steel",(u,y+.734,z),(u,y+.979,z),.023,12)
            for s in SIDES:
                rod("cast",(u,y+.023,z+s*.044),(u,y+.081,z+s*.044),.011,6)
        for y in (.183,.587,.942):
            rod("steel",(u,y,.086),(u,y-h,d-.021),.021 if y<.9 else .037,18)
        # Individual solids follow the shallow rake without blocking either
        # the moving leaf or the street-level approach at the foot.
        for i in range(14):
            solid("metal",(u,.423-h*(i+.5)/14,d*(i+.5)/14),(.076,.948,d/14))
    group("Portico")
    with local((x-1.989,0,0)):
        stock("granite",(0,3.163,.751),(5.467,.287,1.61),.013,collision="concrete")
        for side in SIDES:
            beam("steel",(side*2.357,3.942,.011),(side*2.357,3.217,1.369),.059,.059,.006)
            box("cast",(side*2.357,3.954,.035),(.166,.193,.077),.007)
        for i in range(21):
            box("cast",((i-10)*.25,3.009,.783),(.041,.053,1.477),.004)
        box("cast",(1.989,2.973,.824),(.738,.097,.407),.009)
        box("opal",(1.989,2.921,.824),(.673,.041,.368),.011)
        box("cast",(0,3.218,1.571),(5.505,.562,.108),.006)
        lettering("cream",p["title"].upper(),(0,3.215,1.637),
                  min(len(p["title"])*.341,4.936),.337,"Sans",.026)
        box("gilt",(0,2.964,1.628),(5.39,.027,.016),.002)
        with local((-1.064,1.526,.067)):
            box("pine",(0,0,0),(1.799,.859,.143),.018)
            lettering("gilt","NORTH 10TH",(0,.211,.078),1.371,.147,"Sans",.017)
            lettering("cream","MANAGEMENT",(0,-.089,.081),1.352,.116,"Sans",.016)
            lettering("cream","KEY CONTROL",(0,-.288,.081),1.203,.086,"Sans",.014)
            for i in SIDES:
                for j in SIDES:
                    rod("steel",(i*.833,j*.36,.067),(i*.833,j*.36,.087),.024,8)
    with local(o["reader"]):
        box("cast",(0,0,-.047),(.287,.519,.134),.011)
        box("steel",(0,.015,.021),(.243,.429,.026),.007)
        lettering("cast","OFFICE",(0,.148,.037),.185,.042,"Sans",.004)
        box("soot",(0,.081,.041),(.201,.027,.027),.003)
        for j in range(3):
            for k in range(3):
                box("cast" if j+k!=2 else "pine",((j-1)*.056,.019-k*.064,.041),(.044,.046,.033),.008)
        for side in SIDES:
            rod("gilt",(side*.107,-.223,.017),(side*.107,-.223,.027),.011,6)
        rod("steel",(0,.214,-.089),(0,1.619,-.089),.016,12)


def directory():
    """Pivot terminal mounted to the desk. Connect beneath the rear wire edge."""
    group("Directory")
    with local((.212,.7875,-.052)):
        box("mat",(0,.008,.263),(.644,.016,.321),.006)
        box("cast",(0,.024,0),(.363,.048,.227),.013)
        box("steel",(0,.176,-.041),(.123,.277,.057),.013)
        rod("cast",(-.107,.333,-.075),(.107,.333,-.075),.064,18)
        box("cast",(0,.335,.021),(.572,.393,.108),.019)
        box("steel",(0,.329,.075),(.551,.369,.019),.009)
        box("soot",(0,.348,.086),(.509,.299,.013),.006)
        lettering("opal","FIELD OS",(-.052,.405,.095),.287,.054,"Sans",.003)
        lettering("cream","TENANCIES",(-.08,.331,.095),.218,.029,"Sans",.003)
        box("pine",(0,.271,.094),(.426,.043,.005),.001)
        lettering("opal","GET FLOOR PLAN",(-.038,.271,.098),.277,.023,"Sans",.003)
        for i in range(4):
            rod("cast",(.143+.031*i,.17,.082),(.143+.031*i,.17,.092),.009,12)
        box("cast",(0,.033,.313),(.483,.037,.183),.007)
        for j in range(4):
            for i in range(12):
                mat="steel" if j==1 and i in (2,5,8) else "ochre" if i==11 else "cream"
                box(mat,((i-5.5)*.039,.056,.254+j*.039),(.035,.014,.036),.004)
        bend("soot",[(.185,.033,.248),(.254,.037,.166),(.294,.036,-.126),
             (.12,.055,-.22),(.089,.21,-.012)],.006,.03)
        bend("soot",[(-.053,.209,-.023),(-.171,.094,-.219),(-.091,.011,-.436),
             (-.147,-.083,-.493),(-.167,-.593,-.493),(-.164,-.593,-.347)],.009,.051)
        solid("metal",(0,.273,.01),(.572,.521,.136))


def rail():
    """Turned, through-bolted supports and worn upper tubes at the queue."""
    group("Queue")
    for i in range(4):
        u=(i-1.5)*1.012
        lathe("cast",(u,0,0),Y,[(0,.093),(.013,.093),(.027,.078),(.051,.071),(.072,.046),
             (.161,.046),(.186,.031),(.874,.031),(.896,.054),(.928,.047),(.947,.031)],18)
        for sign in SIDES:
            rod("gilt",(u+.067*sign,.024,0),(u+.067*sign,.042,0),.011,6)
        ring("gilt",(u,.804,0),Y,.031,.006,16)
        rod("gilt",(u-.057,.971,0),(u+.057,.971,0),.053,20)
    for y in (.314,.724,.971):
        radius=.039 if y>.8 else .022
        rod("steel" if y>.8 else "cast",(-1.583,y,0),(1.583,y,0),radius,20)
    for i in (-1.196,-.233,.611):
        rod("gilt",(i-.111,.971,0),(i+.124,.971,0),.04,20)


def collection():
    group("KeyControl")
    box("cast",(0,.057,0),(3.55,.114,.72),.004)
    box("walnut",(0,.566,0),(3.498,.915,.65),.007)
    for j in range(5):
        x=.68*(j-2)
        for k in range(3):
            y=.262+.284*k
            box("umber",(x,y,-.342),(.656,.261,.055),.006)
            box("walnut",(x,y,-.373),(.602,.238,.039),.003)
            bend("gilt",[(x-.089,y,-.388),(x-.089,y,-.417),(x+.089,y,-.417),(x+.089,y,-.388)],.009,.016)
    box("granite",(0,1.039,0),(3.611,.07,.816),.011)
    box("steel",(0,1.031,-.411),(3.497,.034,.018),.003)
    sheet(-.711,1.074,.092,pi+.114,True)
    sheet(-.497,1.079,.032,pi-.067,False)
    # Low-sided rubber-lined iron receiving tray with a leather return tag.
    with local((.526,1.074,.061),ry(.131)):
        box("cast",(0,.011,0),(.621,.022,.443),.005)
        box("mat",(0,.026,0),(.582,.011,.394),.003)
        for s in SIDES:
            box("cast",(s*.306,.04,0),(.015,.062,.439),.004)
            box("cast",(0,.04,s*.218),(.604,.062,.015),.004)
        box("wine",(-.061,.038,.008),(.166,.014,.087),.006)
        ring("gilt",(.049,.051,.008),Y,.046,.004,24)
        box("steel",(.142,.037,.021),(.14,.011,.029),.002)
        for j in range(3):
            box("steel",(.166+j*.013,.037,.041),(.009,.01,.014+.009*sin(j)),.001)
        lettering("cream","417",(-.072,.046,.012),.082,.031,"Sans",.0015,rx(-pi/2))


def keyboard():
    """Metal hooks, returned keys and empty numbered bays behind the hatch."""
    group("KeyControl")
    box("cast",(0,.069,0),(4.349,.138,.404),.006)
    box("walnut",(0,.462,0),(4.399,.692,.433),.008)
    box("wood",(0,.842,0),(4.491,.069,.49),.008)
    box("pine",(0,1.5,-.172),(4.441,1.313,.187),.011)
    for s in SIDES:
        box("walnut",(s*2.211,1.508,-.108),(.065,1.321,.313),.006)
        box("steel",(0,1.51+.653*s,-.123),(4.487,.054,.299),.006)
    for col in range(8):
        x=.517*(col-3.5)
        box("umber",(x,.461,.219),(.503,.576,.044),.007)
        box("walnut",(x,.456,.243),(.466,.514,.016),.004)
        box("gilt",(x,.631,.261),(.127,.036,.027),.003)
        box("cast",(x,1.991,-.046),(.442,.18,.073),.004)
        lettering("cream",str(100*(col+1)),(x,1.991,-.006),.192,.078,"Sans",.005)
        for row in range(3):
            y=1.801-row*.293
            box("steel",(x,y,-.056),(.467,.041,.043),.004)
            for side in SIDES:
                u=x+.113*side
                bend("gilt",[(u,y,-.051),(u,y,-.002),(u,y+.019,.017),(u,y+.032,.017)],.008,.017,8)
                if (col+row*2+side)%4 in (0,1):
                    continue
                # Hook through a vertical split ring. The tag, bow and blade
                # share the ring. A few lower clips retain only the tag.
                ring("steel",(u,y-.022,.006),Z,.032,.004,20)
                box("ochre" if row!=1 else "wine",(u-.033,y-.099,-.011),(.072,.127,.014),.005,rz(-.238))
                rod("gilt",(u-.016,y-.054,-.013),(u-.016,y-.054,.01),.006,8)
                if row==2 and col%3==0:
                    continue
                ring("gilt",(u+.024,y-.065,.014),Z,.021,.005,16)
                box("steel",(u+.024,y-.129,.014),(.019,.101,.009),.002)
                for j in range(3):
                    box("steel",(u+.036,y-.169+j*.013,.014),(.016+.009*cos(j),.009,.008),.001)


def lift_station(p):
    group("Call")
    x=p["tower"]["section"]["x_axis_m"][5]
    with local((x,1.149,-16.304),ry(pi/2)):
        box("cast",(0,.051,.021),(.242,.481,.067),.011)
        box("steel",(0,.051,.057),(.222,.453,.028),.006)
        for i in SIDES:
            for j in SIDES:
                rod("cast",(i*.088,.051+j*.199,.06),(i*.088,.051+j*.199,.078),.009,8)
        for sign in SIDES:
            with local((0,.043+.096*sign,.071)):
                rod("cast",(0,0,-.003),(0,0,.023),.061,26)
                ring("steel",(0,0,.021),Z,.054,.004,22)
                rod("gilt" if sign>0 else "pine",(0,0,.023),(0,0,.034),.046,24)
                for a in SIDES:
                    beam("cast",(a*.018,-.007*sign,.035),(0,.017*sign,.035),.008,.006)
        # Adhesive residue around a hand-lettered service outage slip.
        with local((.079,.521,.007),rz(-.078)):
            box("linen",(0,0,0),(.432,.257,.016),.001)
            for i in SIDES:
                box("mat",(i*.143,.123,.006),(.051,.079,.009),.002,rz(-.16*i))
            lettering("wine","BOTH CARS",(0,.041,.011),.339,.061,"Sans",.003)
            lettering("cast","OUT OF SERVICE",(0,-.054,.011),.361,.034,"Sans",.003)


def build(p):
    if "block" in p:
        from retained_blocks_build import build as retained
        return retained(p)
    footing(p)
    for r in p["walls"]:
        wall(p,r)
    top=sum(q["height"] for q in p["floors"])
    cladding(p,top)
    roof(p,top)
    entrance(p)
    lift_station(p)
    desk=next(f for f in p["fixtures"] if f["id"]=="directory")
    with local(desk["at"]):
        directory()
    recipes={"wc":lambda:wc(0),"basin":lambda:wash_stand(0),"table":lambda:council(("TENANTS",)),
             "rail":rail,"counter":collection,"keyboard":keyboard}
    for f in p["joinery"]:
        with local(f["at"],ry(radians(f["yaw"]))):
            recipes[f["id"]]()
            solid(f["surface"],f["center"],f["size"])
            if f["id"]=="basin":
                # Packer behind the paired mirrors and tap feeds.
                box("plaster",(0,1.375,-.302),(1.632,1.743,.024),.003)
