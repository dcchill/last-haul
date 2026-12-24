"""Masonry fronts and sealed light wells of the larger apartment courts."""
from math import ceil,cos,pi,sin
from city_build import (ANGLES,X,Y,Z,SIDES,local,group,ry,rx,stock,box,solid,ring,rod,
                        bend,beam,lettering,doorway)
from apartments_build import window
from lunch_build import glass
from trade_interiors import print_ink
from walkup_grade_build import plinth,grate
from court_fit_build import floorplates


def upper(o,paint):
    """Sealed proxy room behind a double-hung sash, below a cast lintel."""
    x,y=o["u"],o["at"][1]
    w,h=o["width"],o["height"]
    glass(x,y,w,h,.318)
    group("Tenancy")
    with local((x,y,0)):
        stock("granite",(0,-.046,-.053),(w+.228,.093,.483),.004,rx(.03))
        box("umber_stone",(0,h+.066,.037),(w+.327,.14,.166))
        box("umber",(0,h*.5,-.827),(w+.193,h+.159,.054))
        for s in SIDES:
            box("cast",(s*(w+.073)*.5,h*.5,-.565),(.082,h+.152,.521))
            box("wood",(0,(1+s)*h*.5,-.552),(w+.086,.05,.51))
            box(paint,((w-.056)*s*.5,h*.5,-.109),(.069,h,.177))
            box(paint,(0,h*.5+s*(h*.5-.033),-.111),(w,.069,.11))
        box(paint,(0,.516*h,-.084),(w,.072,.106))
        box(paint,(0,h*.5,-.127),(.034,h,.069))
        s=.5+.5*sin(x*3.112+y*8.151)
        drop=(.202+.758*s)*h
        box("linen" if s>.512 else "mat",(0,h-drop*.5,-.341),(w+.042,drop,.038))
        box("cast",(0,h-drop,-.33),(w+.042,.029,.038))


def walls(p,paint):
    wallmap={f["id"]:f for f in p["floors"]}
    for wall in p["walls"]:
        if wall["thickness"]!=.30:continue
        level=wallmap[wall["floor"]]
        y,h=level["y"],level["height"]
        def masonry(l,r,lo,hi):
            if min(r-l,hi-lo)<.0001:return
            group("Shell")
            stock("brick",((l+r)*.5,.5*(lo+hi),-.15),(r-l,hi-lo,.30),collision="concrete")
        with local((wall["x"],0,wall["z"]),ry(ANGLES[wall["face"]])):
            start=-wall["span"]*.5
            holes=sorted((o for o in p["openings"] if o["run"]==wall["id"]),key=lambda o:o["u"])
            for o in holes:
                x=o["u"]
                jamb=.052 if o["kind"]=="door" else 0
                l,r=x-o["width"]*.5-jamb,x+o["width"]*.5+jamb
                bot=o["at"][1]
                masonry(start,l,y,y+h)
                masonry(l,r,y,bot)
                masonry(l,r,bot+o["height"]+jamb,y+h)
                start=r
                if jamb:doorway(o,.30)
                elif y:upper(o,paint)
                else:window(o)
            masonry(start,wall["span"]*.5,y,y+h)


def landing(p,paint):
    s=p["service"]
    rise=s["drop"]
    short=p["site"]["frontage"]["gap_m"]<1.35
    length=.762 if short else 1.427
    n=max(1,ceil(rise/.179))
    dy=rise/n
    with local((s["entry"],0,0)):
        group("Grade")
        if n<=2:
            for j in range(n):
                base=rise+.26
                t=base-j*dy
                z=length-.316*j
                stock("granite",(0,-base+t*.5,z*.5-.006),(1.89,t,z),.008,collision="concrete")
                box("cast",(0,.002-j*dy,z-.052),(1.718,.006,.018),.001)
        else:
            # The long rise turns toward the high side, parallel to the pavement.
            base=rise+.476
            stock("granite",(0,-base*.5,.928),(2.201,base,1.857),.009,collision="concrete")
            for i in range(n):
                t=base-dy*(i+1)
                x=-1.1-.289*(i+.5)
                stock("umber_stone",(x,t*.5-base,1.008),(.288,t,1.686),.004,collision="concrete")
                box("granite",(x-.016,-dy*(i+1),1.008),(.302,.041,1.72),.003)
                if i%3==0 or i==n-1:
                    for z in (.217,1.818):
                        rod(paint,(x,-dy*(i+1),z),(x,1.-dy*(i+1),z),.029,10)
                        rod("steel",(x,-dy*(i+1),z),(x,.064-dy*(i+1),z),.068,12)
            for z in (.217,1.818):
                u=-1.1-.289*(n-.5)
                bend(paint,[(u,.627-rise,z),(u,1.-rise,z),(-1.1+.1445,1.,z),
                    (-.924,1.,z)],.032,.019)
            bend(paint,[(-.925,1.,1.818),(1.02,1.,1.818),(1.02,1.,-.012)],.032,.109)
            for x in (-.926,.053,1.014):
                rod(paint,(x,-.025,1.818),(x,1.,1.818),.031,11)
            for i in range(13):
                for a,b in ((.145*i-.821,1.818),(1.017,.109+i*.126)):
                    rod(paint,(a,-.011,b),(a,.994,b),.011,7)
            solid("metal",(0,.516,1.818),(2.179,1.014,.069))
            solid("metal",(1.014,.516,.926),(.069,1.014,1.761))
        group("Entry")
        for side in SIDES:
            u=side*.877
            stock("granite",(u,1.313,.091),(.272,2.627,.283),.006)
            box("umber_stone",(u,.185,.154),(.371,.37,.327),.005)
            for y in (.46,2.417,2.503):
                box(paint,(u,y,.157),(.369,.054,.326),.005)
            beam(paint,(u,2.378,.191),(u,2.973,length-.157),.082,.068,.007)
            box(paint,(u,2.949,length*.445),(.12,.113,length),.009)
            for j in range(3):rod("steel",(u,2.298+j*.146,.219),(u,2.298+j*.146,.269),.019,8)
        box(paint,(0,3.044,length*.45),(2.511,.139,length+.084),.009)
        box("steel",(0,3.135,length*.446),(2.628,.061,length+.144),.008)
        box(paint,(0,3.017,length*.949),(2.521,.299,.103),.009)
        print_ink("gilt",p["title"].upper(),(0,3.02,length*.949+.056),2.249,.146,"Serif",.004)
        rod("cast",(0,2.779,.479),(0,3.058,.479),.032,14)
        rod("opal",(0,2.55,.479),(0,2.797,.479),.159,20)
        for y in (2.561,2.799):
            rod("cast",(0,y-.024,.479),(0,y+.018,.479),.184,20)
            ring("gilt",(0,y,.479),Y,.19,.009,16)
        # Lettering identifies the lease even if the canopy falls in deep
        # shade. The date and unit numbers are not taken from a real tenant.
        series=s["trade"]
        title={"exchange":"PRIVATE   LEASE","mill":"NO   ENTRY","garden":"RESIDENTS"}.get(series,"PRIVATE")
        metal="gilt" if series in ("exchange","rooms") else "steel"
        box(metal,(0,1.763,-.069),(.882,.255,.058),.007)
        box(paint,(0,1.763,-.038),(.857,.226,.027),.004)
        print_ink("cream",title,(0,1.781,-.022),.703,.082,"Sans",.002)
        print_ink("cream",p["title"].upper(),(0,1.703,-.022),.672,.035,"Serif",.002)
        for side in SIDES:
            rod(metal,(side*.395,1.764,-.029),(side*.395,1.764,-.018),.014,12)
            box("soot",(side*.395,1.764,-.016),(.017,.002,.002))
        if series=="exchange":
            for side in SIDES:
                a=side*1.374
                box("granite",(a,1.392,.061),(.442,2.794,.141),.006)
                box("gilt",(a,1.443,.132),(.394,.697,.045),.005)
                box("cast",(a,1.451,.157),(.347,.666,.016),.004)
                for j in range(6):
                    u=1.667-j*.079
                    box("walnut",(a,u,.168),(.286,.066,.008),.002)
                    print_ink("cream",("EAST" if side>0 else "WEST")+" "+str(j+1),(a,u,.175),.213,.038,"Sans",.001)
            box("steel",(0,1.262,-.058),(.571,.142,.06),.005)
            box("soot",(0,1.254,-.024),(.491,.07,.009))
            box("gilt",(0,1.287,-.01),(.508,.038,.047),.003)
        elif series=="garden":
            for j in range(3):
                u=1.025+.194*j
                box("steel",(-.516,u,-.026),(.211,.083,.188),.007)
                rod("gilt",(-.507,u,.04),(-.507,u,.078),.029,10)
                print_ink("cast",str(j+1),(-.457,u,.069),.041,.044,"Sans",.001)
        elif series=="mill":
            group("Security")
            box("cast",(0,.637,.038),(1.613,.093,.071),.007)
            for side in SIDES:
                u=.728*side
                box("steel",(u,.632,.083),(.107,.151,.141),.009)
                for v in (-1,1):
                    rod("gilt",(u,.633+v*.047,.147),(u,.633+v*.047,.169),.017,8)
            box("steel",(-.158,.661,.071),(.216,.171,.051),.005)
            bend("steel",[(-.197,.572,.153),(-.197,.655,.153),(-.097,.655,.153),
                         (-.097,.572,.153)],.012,.031)
            rod("steel",(-.154,.669,.081),(-.154,.669,.155),.023,12)
            box("gilt",(-.147,.551,.153),(.158,.111,.062),.009)
            box("soot",(-.147,.551,.184),(.011,.04,.006))
        x=.456
        box("steel",(x,1.021,-.067),(.121,.419,.069),.009)
        rod("cast",(x,.913,-.045),(x,.913,-.01),.037,12)
        rod("gilt",(x,1.,-.041),(x,1.,.046),.064,20)
        box("soot",(x,.913,-.009),(.011,.03,.007))
        for y in (.848,1.173):rod("cast",(x,y,-.052),(x,y,-.026),.009,8)


def grade(p,x,z):
    # Only the depth of stepped facing is interpolated. The enclosing
    # structural base always reaches the lowest clipped triangle.
    if p["court"]["void"]:
        index=p["court"]["outer"].index([x,z]) if [x,z] in p["court"]["outer"] else -1
        return p["ops"]["corners"][index] if index>=0 else p["ops"]["footing_depth"]
    a,b,c,d=p["ops"]["corners"]
    t,u=x/p["width"]+.5,-z/p["depth"]
    return (1-u)*(a*(1-t)+b*t)+u*(d*(1-t)+c*t)


def edges(p,paint):
    h=sum(row["height"] for row in p["floors"])
    c=p["court"]
    s=p["service"]
    group("Roof")
    for l,b,r,a in c["plates"]:
        stock("roof",((l+r)/2,h+.032,(a+b)/2),(r-l,.133,a-b))
        n=ceil((r-l)/.867)
        for i in range(1,n):
            box("steel",(l+i*(r-l)/n,h+.106,(a+b)/2),(.031,.023,a-b))
        # Raised access hatch and paired stacks on the service side.
        x,z=l+2.1,b+2.077
        box("cast",(x,h+.207,z),(1.38,.298,1.611),.012)
        for sign in SIDES:
            u=x+sign*.334
            rod("cast",(u,h+.336,z),(u,h+1.615,z),.165,18)
            rod("steel",(u,h+1.594,z),(u,h+1.652,z),.218,20)
            rod("soot",(u,h+1.652,z),(u,h+1.665,z),.15,18)
            for y in (.403,1.212):ring("steel",(u,h+y,z),Y,.164,.018,19)
    wallmap={r["id"]:r for r in p["walls"] if r["floor"]=="street"}
    for k,loop in enumerate((c["outer"],c["void"])):
        for i,(A,B) in enumerate(zip(loop,loop[1:]+loop[:1])):
            run="street_"+("front" if not k and not i else ("court" if k else "wall")+str(i))
            wall=wallmap[run]
            t=wall["span"]
            face=wall["face"]
            with local((wall["x"],0,wall["z"]),ry(ANGLES[face])):
                group("Roof")
                stock("brick",(0,h+.286,-.15),(t,.572,.3))
                box("granite",(0,h+.607,-.144),(t,.081,.312),.007)
                box("steel",(0,h+.426,-.296),(t,.391,.041),.003)
                if not k and face in p["party"] and (len(loop)!=8 or i not in (3,4,5)):continue
                a,b=grade(p,*A),grade(p,*B)
                site=run=="street_front"
                skip=s["entry"]-wall["x"] if site else None
                plinth(t,(a,b),skip)
                # Break up the lower wall with paired airbricks, water
                # courses and storm drainage away from the entrance.
                if not k:
                    n=max(1,int(t/5.157))
                    for j in range(n):
                        m=(j+.5)/n
                        x=t*(m-.5)
                        if site and (abs(x-skip)<2.5 or c["void"] and -8.8<x-skip<1.88):continue
                        if (1.-m)*a+m*b>1.632:
                            grate(x,-.678,1.137,8)
                    if min(a,b)>2.53:
                        box("umber_stone",(0,-1.8,.072),(t,.162,.191),.004)
                group("Cornice")
                for y,z,w in ((-.231,.092,.214),(-.081,.171,.153),(.127,.271,.176)):
                    box(paint if y<0 else "granite",(0,h+y,z*.5-.02),(t,w,z),.005)
                if site or k:
                    for level in p["floors"][1:]:
                        box("granite",(0,level["y"]-.097,.058),(t,.134,.164),.004)
                if site:
                    width=min(t*.77,8.521)
                    if s["trade"]=="exchange":
                        for v in (-1,1):
                            x=skip+v*1.656
                            stock("granite",(x,h*.5+.027,.102),(.307,h+.011,.238))
                            box("granite",(x,h+.122,.154),(.507,.541,.42),.007)
                        box("granite",(skip,h+.49,-.053),(width,.851,.338),.011)
                        box("walnut",(skip,h+.56,.131),(width-.219,.544,.064),.006)
                        print_ink("gilt",p["title"].upper(),(skip,h+.554,.169),width-.595,.381,"Serif",.004)
                    elif s["trade"]=="mill":
                        box("umber_stone",(0,h+.461,-.082),(width,.644,.372),.007)
                        print_ink("cast",p["title"].upper(),(0,h+.493,.112),width-.492,.412,"Serif",.006)
                        box("granite",(0,h+.837,-.071),(width+.314,.147,.431),.007)
                    elif s["trade"]=="garden":
                        for n in range(ceil(t/.459)):
                            x=t*((n+.5)/ceil(t/.459)-.5)
                            box("cream",(x,h-.157,.139),(.194,.228,.174),.005)
                if s["trade"]=="mill" and (site or face=="east"):
                    # Segmental heads and recessed light shafts follow the
                    # window cuts. The masonry keeps the large upset base.
                    windows=[o for o in p["openings"] if o["run"]==run and o["kind"]=="window"]
                    for o in windows:
                        u,v=o["u"],o["width"]*.5+.207
                        for sign in SIDES:
                            x=u+sign*v
                            stock("brick",(x,h*.5-.07,.148),(.234,h-.361,.391))
                            box("granite",(x,.236,.167),(.284,.473,.429),.008)
                        points=[(u+v*cos(j*pi/12),h-.619+.253*sin(j*pi/12),.211) for j in range(13)]
                        for u1,u2 in zip(points,points[1:]):beam("brick",u1,u2,.223,.249,.004)
                if s["trade"]=="garden":
                    for o in (q for q in p["openings"] if q["run"]==run and q["kind"]=="window"):
                        x,u,wid=o["u"],o["at"][1],o["width"]*.5+.076
                        if wid<.68:continue
                        box("cast",(x,u-.073,.337),(2*wid+.166,.112,.407),.005)
                        for sign in SIDES:
                            v=x+sign*(wid-.179)
                            beam("cast",(v,u-.541,-.009),(v,u-.085,.423),.042,.031,.004)
                        for j in range(9):
                            v=x+wid*(j*.25-1.)
                            rod(paint,(v,u-.122,.509),(v,u+.412,.509),.013,8)
                        bend(paint,[(x-wid,u+.412,-.009),(x-wid,u+.412,.512),
                                    (x+wid,u+.412,.512),(x+wid,u+.412,-.009)],.029,.036)
                        solid("metal",(x,u+.157,.241),(2*wid+.163,.542,.552))
                if not site and t>5.1:
                    group("Drainage")
                    x=-t*.5+.356
                    bend("cast",[(x,h+.274,-.376),(x,h+.274,.2),
                                  (x,.316-a,.2),(x,.161-a,.382)],.058,.101)
                    for j in range(int((h+a)/1.713)):
                        y=h-.271-j*1.713
                        rod("steel",(x,y,-.012),(x,y,.176),.026,10)
                        ring("cast",(x,y,.2),Y,.058,.013,12)


def build(p):
    paint={"mill":"cast","garden":"pine","exchange":"wine"}[p["service"]["trade"]]
    floorplates(p)
    walls(p,paint)
    edges(p,paint)
    landing(p,paint)
