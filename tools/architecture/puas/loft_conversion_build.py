"""Brick freight house, daylit sorting shed, timber bents and raised service dock."""
from math import atan2, cos, hypot, pi, sin, tau
from city_build import (V, X, Y, Z, ANGLES, SIDES, beam, bend, box, doorway, group, lathe,
                        lettering, local, part, ring, rod, rx, ry, rz, section, solid, stock,
                        apron, flat_roof)
from lunch_build import stair


def window(o):
    x,y,w,h=o["u"],o["at"][1],o["width"],o["height"]
    group("Glazing")
    part("glass",[(x+u*w/2,y+v*h,-.151) for u,v in ((-1,0),(1,0),(1,1),(-1,1))],[(0,1,2,3)])
    solid("glass",(x,y+h/2,-.151),(w,h,.034))
    group("Window")
    stock("granite",(x,y-.064,-.06),(w+.223,.127,.398),.006,rx(.036))
    stock("brick",(x,y+h+.114,.017),(w+.349,.231,.073),.001)
    box("cast",(x,y+h+.018,.039),(w+.292,.037,.092),.002)
    for s in SIDES:
        box("cast",(x+s*(w/2-.041),y+h*.5,-.146),(.082,h,.16),.004)
        box("cast",(x,y+h*(s+1)/2-s*.04,-.146),(w-.141,.08,.151),.003)
    for j in range(1,4):
        box("pine",(x,y+h*j/4,-.114),(w-.137,.041 if j==2 else .026,.076),.002)
    n=max(2,round(w/.598))
    for j in range(1,n):
        box("pine",(x-w/2+w*j/n,y+h/2,-.126),(.032,h-.124,.072),.002)
    rod("steel",(x-.102,y+h*.48,-.195),(x+.102,y+h*.48,-.195),.012,8)
    if o["floor"] in ("lease","attic"):
        # The closed leases retain actual return walls, locksets, blinds and stored goods.
        drop=.484+.385*(cos(17*x+3*y)+1)
        box("linen" if o["floor"]=="lease" else "mat",(x,y+h-drop*.5,-.373),(w+.024,drop,.019),.003)
        rod("cast",(x-w/2,y+h-drop,-.382),(x+w/2,y+h-drop,-.382),.026,8)


def shutter(o):
    x,h,w=o["u"],o["height"],o["width"]
    group("Freight")
    stock("cast",(x,h/2,-.145),(w,h,.078),.004,collision="metal")
    for j in range(26):
        y=h*(j+.5)/26
        box("steel" if j not in (1,2,22) else "ochre",(x,y,-.082),(w,h/26-.002,.053),.004,rx(.113))
    for side in SIDES:
        u=x+side*(w/2+.012)
        box("pine",(u,h/2,-.129),(.127,h,.423),.007)
        box("steel",(u,h/2,.082),(.065,h,.029),.003)
        for j in range(6):
            rod("cast",(u,.144+j*.565,.091),(u,.144+j*.565,.113),.014,6)
        bend("steel",[(u-side*.526,.579,-.083),(u-side*.526,.579,.061),
                      (u-side*.185,.579,.061),(u-side*.185,.579,-.083)],.024)
        rod("steel",(u-side*.478,.641,-.207),(u,.641,-.207),.031)
    box("pine",(x,h+.103,-.331),(w+.181,.414,.397),.009)
    box("pine",(x,1.736,.014),(1.472,.339,.047),.005)
    lettering("cream","OUTBOUND" if o["id"]=="freight" else "RETURNS",(x,1.736,.044),1.134,.163)
    box("steel",(x,.022,-.101),(w,.044,.451),.005)


def wall(p,r):
    f=next(level for level in p["floors"] if level["id"]==r["floor"])
    t,base,h=r["thickness"],f["y"],f["height"]
    outer=t>.25
    def segment(a,b,y,k):
        if min(k-y,b-a)<.001:
            return
        x,v,w=(a+b)/2,(k+y)/2,b-a
        group("Shell")
        stock("brick" if outer else "plaster",(x,v,-t/2),(w,k-y,t),collision="concrete")
        group("Lining")
        if outer and f["id"] in ("loft","street"):
            stock("wash",(x,v,-t-.004),(w,k-y,.008))
        if y==base:
            for face in ([-t] if outer else [-t,0]):
                s=-1 if face else 1
                stock("pine",(x,y+.109,face+.014*s),(w,.218,.028),.002)
                if not outer:
                    stock("walnut",(x,y+1.152,face+.019*s),(w,.097,.038),.004)
            if outer and not y:
                stock("umber_stone",(x,.307,.043),(w,.614,.086),.002)
                stock("granite",(x,.639,.052),(w,.055,.105),.002)
    with local((r["x"],0,r["z"]),ry(ANGLES[r["face"]])):
        start=-r["span"]/2
        for o in sorted((q for q in p["openings"] if q["run"]==r["id"]),key=lambda q:q["u"]):
            wide=o["id"] in ("pickup","freight")
            extra=.052 if o["kind"]!="window" and not wide else 0
            u,b,w=o["u"],o["at"][1],o["width"]
            a,end=u-w/2-extra,u+w/2+extra
            segment(start,a,base,base+h)
            segment(a,end,base,b)
            segment(a,end,b+o["height"]+extra,base+h)
            if wide:
                shutter(o)
            elif o["kind"]=="window":
                window(o)
            else:
                doorway(o,t)
                if o["id"].endswith("lift") or o["id"]=="lift_gate":
                    box("cast",(u,b+1.694,-t-.023),(.93,.226,.038),.004)
                    with local((u,b+1.694,-t-.044),ry(pi)):
                        lettering("cream","LIFT OUT",(0,0,0),.656,.093)
                    for i in range(2):
                        box("ochre",(u,b+.734+i*.388,-t-.027),(w+.184,.093,.05),.005)
            start=end
        segment(start,r["span"]/2,base,base+h)


def archway(x,y,w,rise):
    # Segmental piers built forward of a continuous brick load-bearing wall.
    a=w/2
    curve=[(x+a*cos(i*pi/18),y+rise*sin(i*pi/18)) for i in range(19)]
    for i in range(18):
        c,d=curve[i:i+2]
        section("brick",[c,d,(d[0],y+rise+.332),(c[0],y+rise+.332)],(0,0,.118),.247)
    for j in range(17):
        stones=[]
        for u,t in ((0,.021),(0,.979),(.195,.979),(.195,.021)):
            angle=(j+t)*pi/17
            stones.append((x+(a+u)*cos(angle),y+(rise+u)*sin(angle)))
        section("redstone" if j!=8 else "terra",stones,(0,0,.251),.068)


def elevation(p):
    top=sum(f["height"] for f in p["floors"])
    spring=top-.859
    group("Arcade")
    for i in range(7):
        u=(i-3)*3.71
        x=u if i not in (0,6) else u*.983
        width=.528 if i not in (0,6) else .477
        stock("brick",(x,(top-.126)/2,.116),(width,top-.126,.251),.003,collision="concrete")
        for h,d,m in ((.353,.691,"umber_stone"),(.742,.095,"granite"),(spring-.095,.184,"terra")):
            box(m,(x,h,.126),(width+.056,d,.292),.005)
        for floor in p["floors"][1:]:
            h=floor["y"]
            box("cast",(x,h,.259),(.282,.339,.042),.004)
            rod("steel",(x,h,.278),(x,h,.309),.058,6)
    for i in range(6):
        archway((i-2.5)*3.71,spring,3.184,.488)
    for h,d,breadth,mat in ((-.13,.113,.27,"brick"),(-.051,.063,.321,"terra"),(.119,.277,.368,"brick"),
                          (.281,.062,.449,"redstone"),(.371,.117,.477,"brick"),(.49,.111,.551,"granite")):
        stock(mat,(0,top+h,breadth/2),(22.473,d,breadth),.004)
    # The freight sign survives below the pattern company boards.
    for i in range(51):
        box("brick",((i-25)*.433,top+.11,.382),(.197,.201,.147),.004)
    for i in range(2):
        x=(i-.5)*10.979
        box("pine",(x,4.069,.313),(10.843,.853,.113),.013)
        for s in SIDES:
            box("gilt",(x,4.069+s*.34,.376),(10.676,.024,.018),.002)
        lettering("cream",("RIVERBEND","PATTERN  WORKS")[i],(x,4.068,.384),8.572,.489,"Serif",.006)
        for u in (-3.492,0,3.492):
            box("cast",(x+u,4.464,.324),(.133,.091,.185),.005)
            bend("cast",[(x+u,4.437,.388),(x+u,4.877,.388),(x+u,4.877,1.16),(x+u,4.622,1.16)],.021,.124)
            lathe("pine",(x+u,4.53,1.16),Y,[(0,.184),(.014,.186),(.061,.11),(.147,.031)],16)
            rod("opal",(x+u,4.501,1.16),(x+u,4.549,1.16),.08,12)
    x=-9.275
    box("brick",(x,6.207,.079),(3.074,2.751,.141),.007)
    rod("cast",(x,6.259,.157),(x,6.259,.212),1.007,48)
    ring("terra",(x,6.259,.21),Z,1.013,.06,48)
    lettering("cream","19",(x,6.314,.215),.966,.931,"Serif",.005)
    lettering("gilt","FREIGHT",(x,5.689,.216),.914,.151,"Sans",.003)


def entry(p):
    group("Reader")
    with local(next(o["reader"] for o in p["openings"] if o["id"]=="tenant")):
        box("steel",(0,0,-.104),(.308,.456,.1),.012)
        box("cast",(0,0,-.043),(.265,.428,.111),.014)
        box("pine",(0,.117,.018),(.198,.106,.018),.004)
        lettering("cream","PASS",(0,.117,.029),.148,.052,"Sans",.002)
        for i in range(3):
            for j in range(3):
                box("steel",((i-1)*.059,-.012-.047*j,.021),(.044,.032,.021),.004)
        box("opal",(0,-.172,.019),(.128,.018,.017),.003)
        box("steel",(0,.25,-.019),(.376,.038,.271),.005,rx(-.121))
        bend("cast",[(0,.207,-.08),(0,.528,-.08),(.154,.528,-.08),(.154,1.75,-.08)],.019)
        box("pine",(0,-.463,-.092),(.619,.317,.11),.007)
        lettering("cream","LEASE  PASS",(0,-.391,-.031),.518,.063,"Sans",.003)
        lettering("cream","DEANE MARKET",(0,-.523,-.029),.521,.055,"Sans",.003)
    with local((-5.565,0,0)):
        stock("pine",(0,3.231,.62),(3.249,.124,1.54),.005,rx(.068),"metal")
        for s in SIDES:
            beam("cast",(s*1.373,3.113,.071),(s*1.373,3.053,1.371),.074,.091,.005)
            rod("cast",(s*1.411,3.611,.074),(s*1.411,3.15,1.231),.021)
        for i in range(11):
            box("steel",((i-5)*.3,3.31,.63),(.026,.044,1.509),.002,rx(.068))
        box("cast",(0,3.146,.744),(.644,.079,.211),.006,rx(.068))
        box("opal",(0,3.084,.744),(.548,.084,.174),.006)
        box("pine",(0,2.871,.078),(1.899,.323,.119),.007)
        lettering("cream","101   /   N  19",(0,2.876,.143),1.394,.186)
    with local((5.565,0,0)):
        angle=rx(atan2(.448,2.283))
        axis=angle@Z
        stock("paving",axis*1.163-angle@Y*.117,(3.182,.234,2.326),.009,angle,"concrete")
        for s in SIDES:
            x=s*1.394
            box("ochre",V((x,0,0))+axis*1.162+angle@Y*.002,(.06,.004,2.324),.001,angle)


def post(x,y,z,height):
    stock("walnut",(x,y+height/2,z),(.281,height,.289),.008,collision="wood")
    box("cast",(x,y+.109,z),(.328,.219,.338),.007)
    box("steel",(x,y+.2,z),(.338,.032,.349),.003)
    box("walnut",(x,y+height-.112,z),(1.479,.221,.342),.008)
    for side in SIDES:
        beam("walnut",(x,y+height-.767,z),(x+side*.618,y+height-.138,z),.113,.142,.007)
        box("cast",(x,y+height-.169,z+side*.173),(.084,.356,.025),.002)
        for a in (-.079,.079):
            rod("steel",(x+a,y+height-.149,z+side*.169),(x+a,y+height-.149,z+side*.202),.022,6)


def deck(p):
    high=p["floors"][1]["y"]
    d=p["depth"]
    group("Shell")
    stock("brick",(0,-.684,-d/2),(22.4,1.329,d),collision="concrete")
    group("Interiors")
    stock("paving",(0,-.01,-d/2),(22.4,.02,d))
    for i,level in enumerate(p["floors"]):
        y,h=level["y"],level["height"]
        top=y+h
        rects=[(-11.09,11.09,-14.456,-.136)] if i else [(-9.16,11.09,-14.456,-.136),(-11.09,-9.16,-14.456,-11.3)]
        for l,r,b,a in rects:
            x,z=(l+r)/2,(b+a)/2
            group("Shell")
            stock("plaster",(x,top-.156,z),(r-l,.288,a-b),collision="concrete")
            group("Interiors")
            stock("wood",(x,top-.006,z),(r-l,.012,a-b))
        group("Timber")
        # The ground transfer girders span the ticket room. The upper tenancies
        # remain articulated at both post lines, passing joists over the knees.
        for z in (-3.398,-6.983,-10.628):
            l=-9.134 if i<2 else -10.969
            stock("walnut",((11+l)/2,top-.481,z),(11-l,.362,.286),.006)
            for x in (-4.741,5.482):
                if x>0 or i:
                    post(x,y,z,h-.631)
            if not i:
                box("cast",(-4.541,top-.484,z),(9.101,.316,.311),.003)
                box("steel",(-4.541,top-.646,z),(9.111,.059,.396),.002)
        if i<2:
            for j in range(33):
                x=-8.862+.601*j
                box("walnut",(x,top-.322,-7.296),(.096,.122,14.015),.003)
    group("Timber")
    for j in range(4):
        z=-14.6-j*(d-14.6)/3
        stock("pine",(0,high-.237,z),(21.861,.288,.23),.005)
        for x in (-3.751,3.751):
            if j in (1,2):
                post(x,0,z,high-.333)
    stair(dict(p,floors=p["floors"][:2],stairs=p["stairs"][:1]))
    group("Lining")
    # Rehang the shift assignments by the counter and the press shutoff.
    for x,y,z,heading in ((-4.81,1.87,-6.881,"DISPATCH"),(2.364,2.616,-14.288,"PRESS  /  02")):
        with local((x,y,z)):
            box("mat",(0,0,.042),(1.913,1.216,.084),.006)
            for s in SIDES:
                box("walnut",(.934*s,0,.077),(.061,1.256,.062),.004)
                box("walnut",(0,.572*s,.077),(1.878,.066,.063),.004)
            box("pine",(0,.414,.092),(1.661,.182,.026),.003)
            lettering("cream",heading,(0,.421,.107),1.018,.103)
            for n in range(4):
                with local(((n-1.5)*.415,-.099,.089),rz(.072*cos(4*n))):
                    box("plaster",(0,0,.002),(.306,.536,.004),0)
                    box("wine",(0,.193,.006),(.282,.061,.004),0)
                    lettering("cream",("A1","C3","C4","D7")[n],(0,.198,.009),.124,.039)
                    for j in range(6):
                        box("cast",(0,.113-j*.056,.006),(.277,.005,.002),0)
                        box("pine",(-.058,.129-j*.056,.006),(.117+.029*sin(j*n+1),.015,.002),0)
                    rod("gilt",(0,.241,.002),(0,.241,.024),.017,10)
    # A separate rolled-steel runway and suspended traveling hoist serve the loading door.
    group("Freight")
    z=-(14.6+d)/2
    for y,h,w in ((high-.415,.041,.261),(high-.551,.236,.048),(high-.694,.048,.289)):
        stock("pine",(1.229,y,z),(w,h,d-14.647),.003)
    with local((1.229,high-.751,-d+4.491)):
        for i in SIDES:
            x=i*.153
            box("ochre",(x,.011,0),(.038,.254,.677),.005)
            for s in SIDES:
                rod("steel",(i*.041,.121,.231*s),(i*.182,.121,.231*s),.069,12)
        box("ochre",(0,-.162,0),(.414,.257,.429),.014)
        rod("cast",(-.231,-.184,0),(.231,-.184,0),.13)
        for s in SIDES:
            rod("steel",(s*.083,-.23,0),(s*.083,-.596,0),.012,8)
        rod("ochre",(0,-.589,-.047),(0,-.589,.047),.096)
        bend("steel",[(0,-.625,0),(0,-.741,0),(-.097,-.817,0),(-.067,-.903,0),
                      (.017,-.916,0),(.091,-.836,0)],.023,.048)


def shed(p):
    group("Roof")
    high=p["floors"][1]["y"]
    d=p["depth"]
    run=(d-14.6)/3
    rise=1.18
    pitch=rx(atan2(rise,run))
    for i in range(3):
        z=-14.6-i*run
        length=hypot(run,rise)
        # Slopes face the yard. Vertical glazing closes the high edge.
        limit=7.966 if not i else 11.2
        w=11.2+limit
        center=(limit-11.2)/2
        stock("roof",(center,high+.5*rise,z-.5*run),(w,.146,length+.074),.007,pitch,"metal")
        for j in range(int(w/.7)):
            beam("steel",(-11.01+j*.7,high+.099,z),(-11.01+j*.7,high+rise+.099,z-run),.038,.059)
        if not i:
            stock("roof",(9.583,high+rise*.5,z-.5*run),(3.234,.146,length+.074),.007,pitch,"metal")
        for s in SIDES:
            section("brick",[(z,0),(z-run,0),(z-run,rise)],(s*11.08,high,0),.24,ry(-pi/2))
        for y in (high+.042,high+rise-.041):
            box("pine",(0,y,z-run),(22.401,.147,.305),.003)
        for j in range(27):
            box("cast",(-10.955+j*.843,high+rise/2,z-run),(.069,rise,.201),.003)
        group("Glazing")
        part("glass",[(x,y,z-run) for x,y in [(-11.07,high),(11.07,high),(11.07,high+rise),(-11.07,high+rise)]],[(0,1,2,3)])
        solid("glass",(0,high+rise/2,z-run),(22.14,rise,.059))
        group("Roof")
        for j in range(3):
            box("cast",(0,high+rise*(j+.5)/3,z-run),(22.12,.033,.133),.002)
        for x in (-7.116,0,7.121):
            zz=z-.51*run
            beam("steel",(x,high-.308,zz),(x,high+.545,zz),.033,.036,.002)
            box("cast",(x,high+.526,zz),(.157,.042,.201),.002,pitch)
            box("cast",(x,high-.304,zz),(1.803,.064,.233),.002)
    # External lift tower and removable service cap.
    top=sum(l["height"] for l in p["floors"])+2.211
    stock("brick",(9.315,(top+high)/2,-15.737),(2.681,top-high,2.275),.005,collision="concrete")
    for v,d,m in ((-.347,.079,"terra"),(-.216,.164,"brick"),(-.071,.142,"granite")):
        box(m,(9.315,top+v,-15.737),(2.866,d,2.44),.004)
    with local((9.315,top-1.34,-16.897),ry(pi)):
        box("cast",(0,0,0),(1.758,.858,.076),.005)
        for i in range(9):
            box("pine",(0,-.341+.086*i,.062),(1.628,.086,.037),.003,rx(.341))
        box("pine",(0,-1.21,.054),(1.892,.458,.075),.005)
        lettering("cream","FREIGHT",(0,-1.21,.096),1.536,.213)
    for j in range(4):
        box("redstone",(9.314,high+1.081+j*3.543,-15.687),(2.757,.137,2.489),.004)
    for x in (-10.643,7.545):
        bend("pine",[(x,top-1.934,-14.233),(x,top-1.934,-14.762),
                     (x,high+.403,-14.762),(x,high+.311,-15.029)],.067,.138)
        for i in range(6):
            ring("steel",(x,high+.982+i*1.78,-14.762),Y,.072,.012,14)
    for i in range(3):
        z=-14.6-run*i
        box("pine",(0,high+.148,z-.099),(22.488,.098,.162),.004)
        x=-11.257
        bend("pine",[(x+.196,high+.227,z-.099),(x,high+.227,z-.099),(x,high-.263,z-.099),
             (x,-.547,z-.099),(x-.231,-.633,z-.099)],.066,.091)
        for k in range(3):
            ring("steel",(x,.817+k*1.495,z-.099),Y,.07,.013,12)
    flat_roof(dict(p,depth=14.6))


def yard(p):
    group("Dock")
    d=p["depth"]
    # Dock and stair stand on the original sampled grade. The west alley
    # stays open past the yard to a return bay clear of the gate and pallet.
    with local((0,0,-d),ry(pi)):
        stock("brick",(0,-.857,1.641),(18.506,1.426,3.282),.004,collision="concrete")
        stock("paving",(0,-.091,1.647),(18.719,.182,3.294),.009,collision="concrete")
        box("steel",(0,-.071,3.297),(18.731,.134,.047),.005)
        for i in range(32):
            x=(i-15.5)*.568
            box("ochre",(x,-.07,3.323),(.341,.105,.01),.001)
        for s in SIDES:
            x=2.412*s
            stock("soot",(x,-.346,3.427),(.292,.628,.266),.019,collision="metal")
            box("cast",(x,-.346,3.563),(.171,.39,.012),.002)
            for side in SIDES:
                rod("steel",(x,-.346+side*.14,3.565),(x,-.346+side*.14,3.588),.026,6)
        for x in (-8.657,-5.882,-3.223,3.223,5.882,8.657):
            beam("pine",(x,2.748,.091),(x,3.813,1.647),.078,.104,.004)
            beam("cast",(x,3.916,.122),(x,3.717,3.818),.067,.155,.004)
            rod("cast",(x,4.287,.071),(x,3.801,3.47),.033,10)
        stock("roof",(0,3.947,1.923),(18.522,.1,3.815),.005,rx(.052),"metal")
        box("pine",(0,3.776,3.806),(18.601,.279,.105),.006)
        for j in range(31):
            box("steel",((j-15)*.614,4.021,1.919),(.031,.054,3.815),.003,rx(.052))
        box("cast",(0,3.723,1.551),(1.683,.28,.419),.007)
        box("opal",(0,3.566,1.551),(1.499,.092,.356),.005)
        for x in (-8.95,4.611,8.95,-4.611):
            stock("ochre",(x,.591,3.049),(.131,1.182,.131),.01,collision="metal")
            box("cast",(x,.073,3.049),(.273,.148,.273),.009)
        for left,right in ((-8.95,-4.611),(4.611,6.265),(8.007,8.95)):
            for h in (.586,1.128):
                rod("ochre",(left,h,3.049),(right,h,3.049),.031)
            solid("metal",((left+right)*.5,.562,3.049),(right-left,1.124,.09))
        # The stair interrupts the west guard, which ends at both newel posts.
        x,z,span,run,down=7.136,3.294,1.742,2.448,1.123
        pitch=rx(atan2(down,run))
        solid("concrete",V((x,0,z))+pitch@V((0,-.105,hypot(run,down)*.5)),(span,.21,hypot(run,down)),pitch)
        for i in range(7):
            y=-down*(i+.5)/7
            box("paving",(x,y-.099,z+run*(i+.5)/7),(span,.198,run/7+.018),.004)
        for s in SIDES:
            u=x+s*span/2
            rod("ochre",(u,.019,3.049),(u,1.136,3.049),.048,10)
            rod("ochre",(u,1.007,3.049),(u,1.007,z),.041,10)
            for j in range(4):
                rod("ochre",(u,-down*j/3-.091,z+run*j/3),(u,-down*j/3+1,z+run*j/3),.041,10)
            beam("pine",(u,-.112,z),(u,-.112-down,z+run),.097,.196)
            rod("ochre",(u,1,z),(u,1-down,z+run),.047,12)
            solid("metal",V((u,.444,z))+pitch@Z*hypot(run,down)*.5,(.085,1.126,hypot(run,down)),pitch)
    # Retaining walls and stepped cap around the two blind neighbors.
    stock("brick",(0,-.415,-47.03),(22.084,2.291,.232),.005,collision="concrete")
    stock("granite",(0,.806,-47.03),(22.169,.152,.33),.007)
    for i in range(4):
        w=(46.921-d)*.25
        z=-d-w*(i+.5)
        stock("brick",(10.926,-.188-.1*i,z),(.232,2.694,w),.005,collision="concrete")
        box("granite",(10.926,1.216-.1*i,z),(.341,.115,w),.005)
    for i in range(6):
        x=-10.711+4.277*i
        box("brick",(x,-.222,-46.913),(.384,2.435,.382),.005)
        box("granite",(x,1.021,-46.913),(.45,.136,.451),.005)
    # Empty shipping stillages and forklift pockets. Measured hardstands step to the court.
    for i in range(2):
        with local((6.892,-1.092-.093*i,-39.018-4.162*i),ry(.035-.05*i)):
            stock("paving",(0,-.246,0),(4.379,.492,3.286),.006,collision="concrete")
            for j in range(4):
                x,z=(j%2-.5)*1.663,(j//2-.5)*1.398
                solid("wood",(x,.641,z),(1.45,1.282,1.15))
                for u in (-.591,0,.591):
                    box("walnut",(x+u,.082,z),(.122,.16,1.142),.004)
                stock("wood",(x,.737,z),(1.357,1.134,1.062),.007)
                for s in SIDES:
                    for y in (.221,1.249):
                        box("walnut",(x,y,z+.549*s),(1.452,.103,.052),.004)
                        box("walnut",(x+.701*s,y,z),(.052,.103,1.07),.004)
                    for t in SIDES:
                        box("walnut",(x+.671*s,.734,z+.505*t),(.105,.946,.121),.004)
                    beam("walnut",(x+.694*s,.269,z-.431),(x+.694*s,1.195,z+.431),.058,.084,.004)
                    box("cast",(x+.441*s,.733,z),(.046,1.154,1.157),.002)
                    box("plaster",(x-.223,.747,z+.533*s),(.272,.191,.012),.001)
                    for k in range(5):
                        box("cast",(x-.261,.797-.028*k,z+.541*s),(.146,.008,.002),0)
                    # Stencil the bay number above the brace on the exposed ends.
                    box("pine",(x+.677*s,.949,z-.193),(.023,.194,.319),.002)
                    with local((x+.692*s,.949,z-.193),ry(s*pi/2)):
                        lettering("cream","R %02d"%(i*4+j+1),(0,0,0),.184,.077,"Sans",.002)
                    for t in SIDES:
                        rod("steel",(x+.687*s,.949,z-.193+t*.137),(x+.705*s,.949,z-.193+t*.137),.012,6)
                    for k in range(4):
                        box("cast",(x+.681*s,.386+k*.219,z),(.004,.006,1.027),0)


def build(p):
    from loft_conversion_furnish_build import joinery
    for r in p["walls"]:
        wall(p,r)
    deck(p)
    elevation(p)
    entry(p)
    shed(p)
    yard(p)
    apron(next(o for o in p["openings"] if o["id"]=="tenant"),p["aprons"][0])
    joinery(p)
