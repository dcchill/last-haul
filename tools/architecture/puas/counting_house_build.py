"""Load-bearing arcade and teller screens. Local +Z faces the public walk."""
from math import pi, tau, cos, sin, atan2
from city_build import (Y, Z, rx, ry, box, stock, section, rod, bend, ring, lathe, group, SIDES,
                        local, solid, lettering, sash, doorway, apron, flat_roof, ANGLES, f, part)


def pier(x, spring):
    with local((x,0,.219)):
        group("Arcade")
        stock("granite",(0,.011,0),(.611,1.842,.594),.014,collision="concrete")
        for z,m,width,height in ((.299,"umber_stone",.416,.652),(.314,"granite",.368,.588)):
            box(m,(0,.447,z),(width,height,.04),.006)
        box("granite",(0,.928,0),(.713,.103,.692),.012)
        lathe("granite",(0,0,0),Y,[(.975,.326),(1.029,.321),(1.05,.284),(1.065,.263),
             (1.09,.28),(1.119,.274),(1.175,.236),(spring-.464,.211),
             (spring-.45,.241),(spring-.414,.239),(spring-.4,.216),(spring-.201,.303),
             (spring-.161,.294),(spring-.122,.323),(spring-.086,.32)],32)
        solid("concrete",(0,(spring+.95)/2,0),(.431,spring-.95,.432))
        # Fillets between the concave flutes end below a carved acanthus bell.
        for j in range(18):
            a = j*tau/18
            dx,dz = sin(a),cos(a)
            rod("granite",(dx*.228,1.143,dz*.228),(dx*.209,spring-.456,dz*.209),.019,8)
            if j%2:
                continue
            with local((0,spring,0),ry(a)):
                for s in SIDES:
                    f.sweep("granite",[(0,-.396,.22),(.061*s,-.309,.259),
                            (.075*s,-.248,.321),(.047*s,-.217,.339),(.036*s,-.254,.349)],.027,7)
                section("granite",[(-.055,-.271),(0,-.358),(.055,-.271),(0,-.219)],(0,0,.291),.076)
        box("granite",(0,spring-.034,0),(.716,.109,.71),.009)


def archivolt(x,r,base):
    # Radial voussoirs with individually recessed joints and a proud key.
    group("Arcade")
    for i in range(15):
        k = i==7
        pts=[]
        for u,v in ((.014,0),(.986,0),(.986,.216),(.014,.216)):
            angle=(i+u)*pi/15
            radius=r+v+(v*.38-.047 if k else 0)
            pts.append((x+cos(angle)*radius,base+sin(angle)*radius))
        section("granite",pts,(0,0,.201),.685 if k else .502)
    for shift,z,size in ((.21,.462,.041),(.081,.466,.021),(.016,.412,.032)):
        f.sweep("granite",[(x+(r+shift)*cos(pi*i/36),base+(r+shift)*sin(pi*i/36),z)
                            for i in range(37)],size,10)
    for i in range(5):
        z=.552+.015*cos((i-2)*.6)
        box("granite",(x+(i-2)*.047,base+r+.14,z),(.035,.21-abs(2-i)*.036,.063),.009)


def front(p):
    half, pitch, axes = p["width"]/2,p["pitch"],p["bays"]
    cap = sum(s["height"] for s in p["floors"])
    base, radius = 2.753,pitch*.5-.3
    for x in [axes[0]-pitch/2]+[a+pitch/2 for a in axes]:
        pier(x,base)
    for x in axes:
        archivolt(x,radius,base)
        if not x:
            box("pine",(0,2.97,.042),(1.43,.584,.126),.008)
            lettering("gilt","1813",(0,3.042,.119),.843,.23)
            lettering("cream","CLAIMS OFFICE",(0,2.799,.12),1.207,.091,"Sans",.009)
            for s in SIDES:
                u=s*1.028
                bend("cast",[(u,1.868,.038),(u,1.868,.39),(u,2.119,.39)],.03,.074)
                lathe("cast",(u,1.966,.39),Y,[(0,.046),(.098,.047),(.13,.122),(.163,.116)],18)
                lathe("opal",(u,2.11,.39),Y,[(0,.077),(.039,.137),(.12,.168),
                      (.201,.15),(.253,.103),(.282,.045),(.29,.01)],24)
        else:
            stock("granite",(x,.034,.122),(pitch-.524,.934,.334),.005)
            stock("granite",(x,.511,.201),(pitch-.53,.079,.497),.007)
            for i in range(-5,6):
                rod("cast",(x+i*.16,.502,.222),(x+i*.16,1.183,.222),.012)
                ring("cast",(x+i*.16,1.021,.22),Z,.078,.008,14)
            for y in (.902,1.121):
                rod("cast",(x-1.112,y,.217),(x+1.112,y,.217),.022)
    group("Arcade")
    box("cast",(.958,1.317,.084),(.198,.369,.15),.013)
    box("steel",(.958,1.317,.163),(.176,.327,.018),.005)
    box("pine",(.958,1.372,.179),(.154,.164,.022),.004)
    lettering("cream","PASS",(.958,1.377,.195),.138,.048,"Sans",.003)
    for j in range(3):
        for i in range(4):
            box("cast",(.898+.04*i,1.201+j*.033,.178),(.029,.022,.019),.003)
    box("pine",(-.983,1.347,.057),(.369,.416,.083),.006)
    for j,word in enumerate(("CLAIMS","DEANE","MARKET")):
        lettering("gilt" if not j else "cream",word,(-.983,1.451-.104*j,.101),.316,.062,"Sans",.007)
    for y,h,m,z in ((4.018,.093,"granite",.48),(4.237,.379,"granite",.412),
                    (4.467,.103,"umber_stone",.448),(4.593,.169,"granite",.571),
                    (8.027,.144,"granite",.156),(cap-.091,.266,"granite",.216),
                    (cap+.092,.101,"pine",.266),(cap+.197,.138,"granite",.371),
                    (cap+.401,.272,"granite",.228),(cap+.551,.087,"pine",.296)):
        stock(m,(0,y,z/2-.005),(p["width"]+.079,h,z+.01),.008)
    lettering("cast",p["title"].upper(),(0,4.238,.416),p["width"]*.735,.266)
    for i in range(int(p["width"]/.226)):
        x = -half+.147+i*.226
        box("granite",(x,cap+.005,.232),(.129,.139,.156),.005)
    for x in axes:
        for y in (5.028,8.742):
            stock("granite",(x,y,.058),(2.18,.166,.211),.009)
        box("granite",(x,7.616,.068),(2.179,.157,.23),.009)
        for side in SIDES:
            x0=x+.977*side
            stock("granite",(x0,6.285,.023),(.127,2.424,.123),.006)
            box("granite",(x0,7.529,.09),(.216,.197,.172),.006)


def shell(p):
    levels={l["id"]:l for l in p["floors"]}
    w,d = p["width"],p["depth"]
    group("Grade")
    stock("granite",(0,-.621,-d/2),(w,1.242,d),collision="concrete")
    stock("tile",(0,-.003,-d/2),(w,.013,d))
    for level in levels.values():
        group("Shell")
        y=level["y"]+level["height"]
        stock("plaster",(0,y-.15,-d/2),(w-.136,.3,d-.14),collision="concrete")
    for run in p["walls"]:
        t=run["thickness"]
        level=levels[run["floor"]]
        bottom=level["y"]
        mat="plaster" if t<.2 else "brick"
        def panel(a,b,lo,hi):
            if min(b-a,hi-lo)<.001:
                return
            center=((a+b)*.5,(lo+hi)*.5,-t/2)
            group("Shell")
            stock(mat,center,(b-a,hi-lo,t),collision="concrete")
            if bottom:
                return
            group("Interiors")
            for z,sign in ([(-t,-1)] if t>.2 else [(-t,-1),(0,1)]):
                x=(a+b)/2
                if t>.2:
                    stock("plaster",(x,(lo+hi)*.5,z-.01),(b-a,hi-lo,.02))
                if lo or hi<.51:
                    continue
                h=min(1.053,hi-.02)
                stock("walnut",(x,h/2,z+sign*.028),(b-a,h,.057))
                box("umber",(x,h-.013,z+sign*.044),(b-a,.067,.091),.008)
                box("cast",(x,.071,z+sign*.041),(b-a,.142,.093),.003)
                if h>.8:
                    count=max(1,round((b-a)/.699))
                    for j in range(count):
                        if (b-a)/count>.22:
                            u=a+(j+.5)*(b-a)/count
                            box("umber",(u,.569,z+sign*.061),((b-a)/count-.072,.733,.02),.004)
                            box("walnut",(u,.569,z+sign*.079),((b-a)/count-.11,.694,.024),.009)
        with local((run["x"],0,run["z"]),ry(ANGLES[run["face"]])):
            start=-run["span"]/2
            top=bottom+level["height"]
            for o in sorted((o for o in p["openings"] if o["run"]==run["id"]),key=lambda o:o["u"]):
                x,y,width,h=o["u"],o["at"][1],o["width"],o["height"]
                jamb=.052 if o["kind"]=="door" or o["kind"]=="passage" else 0
                a,b=x-width/2-jamb,x+width/2+jamb
                panel(start,a,bottom,top)
                panel(a,b,bottom,y)
                panel(a,b,y+h+jamb,top)
                if jamb:
                    doorway(o,t)
                elif o["id"]=="glass":
                    group("Glazing")
                    solid("glass",(x,y+h/2,-t/2),(width,h,.035))
                    part("glass",[(u,v,-t/2) for u,v in ((a,y),(b,y),(b,y+h),(a,y+h))],[(0,1,2,3)])
                    group("Interiors")
                    for j in range(5):
                        box("walnut",(a+j*width/4,y+h/2,-t/2),(.055,h,t+.045),.005)
                    for v in (y,y+h-.369,y+h):
                        box("walnut",(x,v,-t/2),(width+.084,.079,t+.054),.005)
                else:
                    sash(o)
                start=b
            panel(start,run["span"]/2,bottom,top)
    group("Interiors")
    y=levels["street"]["clear"]
    for x in p["bays"]:
        box("granite",(x,y-.059,-4.79),(.154,.117,9.044),.008)
    for i in range(5):
        stock("granite",(0,y-.05,-.529-i*2.134),(w-.652,.101,.131),.007)
    for x in (-w/2+.38,w/2-.38):
        for i in range(5):
            u=x-.028 if x>0 else x+.028
            box("granite",(u,y-.114-i*.031,-d/2),(.083-i*.009,.033,d-.66),.002)


def rail(p):
    spec=p["aprons"][0]
    apron(next(o for o in p["openings"] if o["id"]=="shop"),spec,guarded=True)
    group("Grade")
    length, drop = spec["length"],spec["drop"]
    slope=drop/length
    # Solid stone cheeks, a hollow cast rail and scuffed bronze grip.
    for s in SIDES:
        x=s*(spec["span"]/2+.089)
        profile=[(.015,-1.12),(.015,.221),(length,.221-drop),(length,-1.12)]
        section("granite",profile,(x,0,0),.269,ry(-pi/2))
        solid("concrete",(x,-.463,(length+.015)*.5),(.26,1.263,length),rx(atan2(drop,length)))
        for i in range(13):
            z=.534+i*(length-.716)/12
            y=-z*slope
            rod("cast",(x,y+.187,z),(x,y+.952,z),.035 if i%6==0 else .016,10)
            if not i%6:
                box("cast",(x,y+.224,z),(.127,.047,.127),.004)
                for height in (.36,.779):
                    ring("pine",(x,y+height,z),Y,.038,.009,14)
        for key,y,r in (("cast",.398,.019),("cast",.878,.021),("gilt",.972,.035)):
            rod(key,(x,y-.5*slope,.5),(x,y-drop+.093*slope,length-.093),r,16)
    group("Roof")
    y=sum(row["height"] for row in p["floors"])+.172
    z=2.48-p["depth"]
    stock("brick",(0,y+.341,z),(3.748,1.018,2.16))
    box("granite",(0,y+.855,z),(3.871,.127,2.276),.012)
    for s in SIDES:
        box("cast",(0,y+1.211,z+.976*s),(3.69,.593,.055),.007)
        for j in range(-4,5):
            box("steel",(j*.396,y+1.221,z+1.018*s),(.345,.447,.044),.003)
        box("pine",(0,y+1.696,z+.571*s),(4.081,.099,1.277),.007,rx(.321*s))
        for x in SIDES:
            section("pine",[(-1.035,.829),(-1.035,1.497),(0,1.873),(1.035,1.497),(1.035,.829)],
                    (x*1.813,y,z),.076,ry(pi/2))


def screen():
    group("Cashiers")
    stock("walnut",(0,.5,0),(3.92,1.,.816),.009)
    stock("umber",(0,.102,.42),(3.944,.197,.123),.007)
    for i in range(-2,3):
        x=.759*i
        box("umber",(x,.59,.409),(.694,.669,.051),.01)
        box("walnut",(x,.591,.439),(.639,.617,.035),.009)
        for y in (.292,.892):
            box("gilt",(x,y,.456),(.617,.008,.009))
        # Individually faced drawers, file labels, cupped brass handles on the working side.
        for j in range(4):
            y=.186+j*.219
            box("wine",(x,y,-.419),(.746,.206,.043),.007)
            bend("gilt",[(x-.089,y,-.44),(x-.089,y,-.498),(x+.088,y,-.498),(x+.088,y,-.44)],.012,.031)
            if not j:
                box("linen",(x+.237,y,-.444),(.178,.069,.011))
    box("granite",(0,1.012,0),(4.007,.092,.981),.015)
    rod("gilt",(-1.986,1.002,.49),(1.986,1.002,.49),.014)
    for i in (-3,-1,1,3):
        x=i*.618
        lathe("pine",(x,1.038,.146),Y,[(0,.059),(.053,.054),(.108,.038),(.912,.031),
              (.947,.052),(1.013,.049),(1.046,.065)],12)
    for s in SIDES:
        x=s*1.236
        for j in range(-7,8):
            u=x+.071*j
            if abs(j)>2:
                rod("gilt",(u,1.069,.148),(u,1.914,.148),.009,9)
            else:
                rod("gilt",(u,1.342,.148),(u,1.914,.148),.009,9)
        for y in (1.344,1.886):
            rod("gilt",(x-.617,y,.146),(x+.617,y,.146),.016)
        box("steel",(x,1.071,.216),(.415,.023,.446),.007)
        box("cast",(x,1.082,.218),(.326,.012,.421),.005)
        box("pine",(x,1.792,.181),(.527,.14,.054),.006)
        lettering("cream","FREIGHT" if s<0 else "FIRE",(x,1.798,.218),.412,.082,"Serif",.004)
    box("pine",(0,2.048,.138),(3.913,.163,.147),.009)
    box("gilt",(0,2.147,.142),(3.972,.038,.17),.003)
    lettering("cream","ADJUSTMENTS",(0,2.051,.218),1.513,.107,"Serif",.004)
    # FIELD OS reader faces the visitors. The terminal's display owns the interaction anchor.
    box("cast",(.113,1.073,.049),(.363,.029,.223),.009)
    box("steel",(.113,1.211,.038),(.081,.311,.058),.007)
    box("cast",(.113,1.364,.107),(.559,.369,.079),.016)
    box("pine",(.113,1.367,.15),(.519,.31,.007),.002)
    for y,word in ((1.416,"FIELD OS"),(1.305,"PLANS")):
        lettering("cream",word,(.113,y,.158),.333,.057,"Sans",.002)
    for i in range(3):
        x=-.544+.041*i
        box("linen",(x,1.065+i*.011,-.091),(.324,.01,.378),.001,ry(.053*i))
    box("wine",(-.453,1.102,-.079),(.311,.016,.389),.004)
    rod("gilt",(.654,1.06,.347),(.654,1.166,.347),.042)
    rod("cast",(.654,1.124,.347),(.691,1.293,.403),.009)


def service(p):
    w=p["width"]/2
    d=p["depth"]
    with local((0,0,-d),ry(pi)):
        group("Service")
        for x in (-1.187,1.187):
            stock("granite",(x,1.397,.097),(.198,2.91,.267),.008)
            box("cast",(x,2.964,.493),(.071,.074,1.115),.004)
            rod("cast",(x,3.601,.022),(x,3.034,.921),.024)
        box("pine",(0,3.032,.546),(3.126,.078,1.174),.006,rx(.091))
        box("cast",(0,2.959,.315),(.769,.119,.18),.011)
        box("opal",(0,2.891,.31),(.686,.054,.149),.006)
        box("pine",(-.24,1.711,-.056),(.999,.285,.046),.004)
        lettering("cream","STAFF ONLY",(-.24,1.708,-.021),.841,.119,"Sans",.004)
        for sign in SIDES:
            x=sign*2.777
            box("cast",(x,.938,.124),(.573,.844,.219),.009)
            box("steel",(x,.935,.224),(.536,.806,.047),.006)
            for n in range(6):
                box("cast",(x,.67+n*.04,.252),(.376,.012,.019),.002)
            for n in range(2):
                u=x-.077+.154*n
                bend("steel",[(u,.678,.121),(u,.328,.12),(u+.439*sign,.329,.12),
                     (u+.439*sign,-.211,.12)],.029,.054)
    for side in SIDES:
        # Blind firewalls have attic vents, plugged ties and flashed string courses.
        with local((w*side,0,-d/2),ry(side*pi/2)):
            group("Service")
            for y in (4.49,8.19,11.29):
                stock("brick",(0,y,.023),(d,.213,.045))
                for i in range(7):
                    x=-d*.41+i*d*.136
                    rod("cast",(x,y-.233,0),(x,y-.233,.044),.095,6)
                    rod("steel",(x,y-.233,.044),(x,y-.233,.077),.034,6)
            for x in (-d*.26,d*.348):
                box("cast",(x,10.187,.022),(1.819,.937,.055),.015)
                for i in range(9):
                    box("steel",(x,9.804+i*.091,.067),(1.702,.049,.103),.004,rx(.491))


def adjuster(p):
    """Pin loss statements to cork above the case desk, with the last street still on its hook."""
    desk=next(r for r in p["fixtures"] if r["id"]=="ledger")
    with local((-p["width"]/2+.333,1.77,desk["at"][2]),ry(pi/2)):
        group("Files")
        box("walnut",(0,0,.024),(2.194,1.134,.068),.012)
        box("umber_stone",(0,0,.063),(2.141,1.081,.021),.005)
        for i,(x,word) in enumerate(((-.761,"CARY"),(-.25,"MAIN"),(.226,"GRACE"),(.748,"CANAL"))):
            box("pine",(x,.394,.093),(.449,.149,.046),.005)
            lettering("cream",word,(x,.394,.119),.352,.068,"Sans",.004)
            for j in range((2,3,1,2)[i]):
                u=x-.074+j*.059
                with local((u,.015-.084*j,.088+j*.024),f.rz(.047*(i-2)+.012*j)):
                    box("linen" if i%2 else "plaster",(0,0,0),(.315,.432,.014),.002)
                    box("wine",(0,.136,.01),(.294,.027,.005))
                    for line in range(9):
                        extent=.267-((j+line+i)%3)*.034
                        box("umber_stone",(-.133+extent/2,.084-line*.029,.009),(extent,.006,.003))
                    rod("cast",(0,.181,.009),(0,.181,.026),.011,10)
                    if i==1 and j==2:
                        with local((.018,-.074,.018),f.rz(-.19)):
                            box("wine",(0,0,0),(.217,.121,.005))
                            lettering("cream","DEANE",(0,.011,.003),.188,.044,"Sans",.002)
    # A paired conduit descends from the blind outer wall for the radio and lamp circuit.
    with local((-p["width"]/2+.335,0,desk["at"][2]+1.186),ry(pi/2)):
        for x in (0,.074):
            rod("steel",(x,1.16,.008),(x,4.18,.008),.015)
        for y in (1.331,2.717,3.922):
            box("cast",(.037,y,.021),(.167,.028,.027),.003)
        box("pine",(.036,1.164,.049),(.19,.194,.082),.007)
        for x in (0,.074):
            rod("cast",(x,1.169,.083),(x,1.169,.109),.029)
        bend("soot",[(0,1.165,.101),(0,1.165,.163),(0,.923,.173),(.328,.803,.283)],.008,.052)



def public_records(p):
    """Weekly cargo tariff in a hinged, two-leaf display opposite the call slips."""
    group("Files")
    with local((-p["width"]/2+.313,1.943,-4.139),ry(pi/2)):
        stock("walnut",(0,0,.045),(2.096,1.32,.102),.015)
        box("pine",(0,0,.104),(2.003,1.238,.037),.006)
        for s in SIDES:
            for y in (-.371,.329):
                box("gilt",(s*1.011,y,.127),(.075,.127,.032),.005)
                rod("gilt",(s*.984,y-.068,.15),(s*.984,y+.068,.15),.019)
            box("walnut",(s*.93,0,.124),(.064,1.135,.063),.007)
            box("gilt",(0,s*.558,.142),(1.924,.017,.026),.003)
        lettering("gilt","RIVER   FREIGHT",(0,.402,.13),1.366,.133,"Serif",.005)
        box("gilt",(0,.272,.135),(1.672,.009,.012))
        for i,(left,right) in enumerate([("SLIP","BARGE  02"),("BASIN","TUG  17"),("MILL","LOAD  03"),("DOCK","HOLD")]):
            y=.148-.178*i
            box("umber",(0,y,.136),(1.697,.17,.018),.003)
            lettering("linen",left,(-.539,y,.147),.104*len(left),.087,"Sans",.005)
            box("wine" if i==3 else "pine",(.352,y,.153),(.857,.148,.021),.005)
            lettering("cream",right,(.358,y,.166),.082*len(right),.084,"Sans",.005)
            for s in SIDES:
                rod("gilt",(.354+s*.406,y,.162),(.354+s*.406,y,.176),.012,12)
        for y in (-.22,.162):
            rod("gilt",(.854,y,.149),(.854,y,.213),.015)
        rod("gilt",(.854,-.22,.213),(.854,.162,.213),.018)
    # Recessed sliding year tabs make the rows legible above the steel bays.
    for item in p["fixtures"]:
        if item["asset"]!="valley_props/shelf_metal":
            continue
        x,_,z=item["at"]
        with local((x,1.962,z),ry(item["yaw"]*pi/180)):
            box("cast",(0,0,.337),(1.786,.142,.054),.005)
            for i in range(4):
                u=(i-1.5)*.427
                box("gilt",(u,0,.371),(.397,.112,.02),.003)
                box("linen",(u,0,.384),(.374,.093,.012))
                name=("COLD","FIRE","PIER","MILL") if item["id"]=="cartons" else ("HULL","TOW","LIFT","RAIL")
                lettering("pine",name[i],(u,0,.391),.265,.061,"Sans",.003)
    for key,label in (("issue","CASE FILES"),("private","LIFT")):
        o=next(v for v in p["openings"] if v["id"]==key)
        x,_,z=o["at"]
        turn=-pi/2 if key=="issue" else 0
        with local((x,o["height"]+.237,z),ry(turn)):
            box("walnut",(0,0,.124),(1.106,.255,.115),.007)
            box("pine",(0,0,.186),(1.026,.201,.019),.004)
            lettering("cream",label,(0,0,.197),.09*len(label),.097,"Serif",.005)


def build(p):
    shell(p)
    front(p)
    rail(p)
    flat_roof(p)
    service(p)
    adjuster(p)
    public_records(p)
    desk, = [a for a in p["fixtures"] if a["asset"]=="joinery/cashiers"]
    with local(desk["at"]):
        screen()
