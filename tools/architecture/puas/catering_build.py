"""Rolled iron tea-room front and the later coffee storefront inserted under a brick loft."""
from math import sin,cos,pi,tau
from city_build import (X,Y,Z,f,ry,rx,stock,box,beam,bend,rod,lathe,part,ring,section,
                        lettering,local,group,SIDES,flat_roof,apron,canvas)
from lunch_build import elevation
from east_flight_build import flight
from lunch_furnish_build import joinery


def iron_post(x,high,paint):
    with local((x,0,.094)):
        box("granite",(0,.081,0),(.335,.162,.313),.012)
        lathe(paint,(0,.162,0),Y,[(0,.164),(.074,.164),(.096,.146),(.423,.133),(.445,.157),
            (.475,.156),(.509,.116),(high-.622,.105),(high-.596,.131),(high-.566,.125),
            (high-.394,.143),(high-.368,.164),(high-.338,.164)],22)
        for i in range(14):
            a=i*tau/14
            rod(paint,(.114*sin(a),.704,.114*cos(a)),(.104*sin(a),high-.473,.104*cos(a)),.013,8)
            if i%2==0:
                beam("ochre",(.111*sin(a),high-.386,.111*cos(a)),
                     (.157*sin(a),high-.225,.157*cos(a)),.023,.018,.002)
        for y,r in ((.701,.121),(.637,.151),(high-.434,.129),(high-.249,.16)):
            ring("gilt",(0,y,0),Y,r,.009,22)
        box(paint,(0,high-.083,0),(.349,.167,.346),.009)


def shade(u,w,h,text):
    """Sloping fabric, scalloped valance with stitched edge, rigid support at the toe."""
    with local((u,h,.17)):
        count=max(4,round(w/.431))
        for i in range(count):
            x0=-w/2+i*w/count
            x1=x0+w/count
            mat="pine" if i%2==0 else "linen"
            part(mat,[(x0,0,0),(x0,-.473,1.21),(x1,-.473,1.21),(x1,0,0)],[(0,1,2,3)])
            rod("pine",(x0,.001,0),(x0,-.472,1.21),.009,6)
            pts=[]
            for j in range(13):
                pts.append((x0+(x1-x0)*j/12,-.643-.073*sin(j*pi/12),1.21))
            for a,b in zip(pts,pts[1:]):
                part(mat,[(a[0],-.472,1.21),a,b,(b[0],-.472,1.21)],[(0,1,2,3)])
            f.sweep("gilt",pts,.008,5)
        for side in SIDES:
            x=side*(w/2-.06)
            beam("cast",(x,-1.16,.022),(x,-.491,1.159),.025,.026,.002)
            beam("cast",(x,-.491,1.166),(x,-.012,.009),.026,.026,.003)
            box("cast",(x,-1.158,-.069),(.086,.158,.216),.009)
        rod("cast",(-w/2,-.49,1.18),(w/2,-.49,1.18),.021,12)
        box("pine",(0,-.602,1.224),(w*.69,.201,.024),.003)
        lettering("cream",text,(0,-.592,1.24),w*.52,.114,"Serif",.003)


def face(p,tea):
    w=p["width"]/2
    h=p["floors"][0]["height"]
    top=sum(f["height"] for f in p["floors"])
    mat="cast" if tea else "pine"
    a=0 if tea else .993
    width=2*w-.43 if tea else 2*w-2.239
    group("Arcade")
    if tea:
        for x in (-3.768,-1.52,.434,1.98,3.779):
            iron_post(x,3.007,mat)
        # Fanlight on the stair axis and the projecting oval crest above it.
        for x,y,r in ((2.977,3.001,.633),(0,top+.154,.934)):
            box(mat,(x,y-.009,.092),(2*r,.093,.192),.009)
            outline=[(x+r*cos(i*pi/30),y+r*.64*sin(i*pi/30)) for i in range(31)]
            section(mat,outline,(0,0,.1),.126)
            f.sweep("gilt",[(u,v,.187) for u,v in outline],.018,8)
            for j in range(1,10):
                t=j*pi/10
                rod("ochre",(x+.158*cos(t),y+.133*sin(t),.194),
                    (x+(r-.066)*cos(t),y+(r-.066)*.64*sin(t),.194),.014,7)
            lathe("gilt",(x,y,.185),Z,[(0,.14),(.022,.159),(.048,.121),(.069,.068),(.073,.009)],24)
        width,a=5.855,-.904
        for x in (-2.622,1.181):
            lettering("gilt","IMPORTS" if x<0 else "SUPPER",(x,.328,.155),.875,.107,"Serif",.004)
    else:
        for x in (-3.182,.448,2.42,5.161):
            box("granite",(x,.316,.092),(.314,.628,.266),.008)
            box(mat,(x,1.871,.087),(.227,2.551,.244),.013)
            for offset in (-.069,0,.069):
                box("cast",(x+offset,1.826,.218),(.026,2.217,.031),.004)
            for y in (.627,3.044,3.127):
                box("cream",(x,y,.152),(.322,.074,.298),.007)
        shade(-1.383,3.47,3.067,"ROAST HOUSE")
        shade(3.769,2.58,3.067,"FRESH BEANS")
        lettering("cream","PRIVATE",(-4.33,1.735,-.065),.821,.144,"Serif",.003)
        box("pine",(-4.33,3.122,.071),(1.79,.438,.179),.009)
        lettering("gilt","N. 18",(-4.33,3.117,.174),1.069,.208,"Serif",.005)
    y=h-.475
    box(mat,(a,y,.182),(width,.719,.254),.011)
    for s in SIDES:
        box("gilt",(a,y+s*.302,.317),(width-.113,.019,.014),.003)
        box("cast",(a,y+s*.369,.158),(width+.105,.067,.423),.009)
    lettering("cream","FENNEL   TEA   ROOMS" if tea else "BROADLEAF   COFFEE",
              (a,y+.017,.321),width*.817,.349 if tea else .443,"Serif",.009)
    for i in range(4 if tea else 5):
        x=a+width*((i+.5)/(4 if tea else 5)-.5)
        bend(mat,[(x,y+.415,.16),(x,y+.415,.611),(x,y+.318,.611)],.016,.062)
        lathe(mat,(x,y+.317,.611),Y,[(0,.054),(-.072,.064),(-.144,.139),(-.158,.14),(-.15,.124)],16,False)
        rod("opal",(x,y+.167,.611),(x,y+.203,.611),.115,16)
    for yy,ext,dy,m in ((-.105,.17,.128,"granite"),(.008,.239,.062,mat),(.158,.156,.237,mat),
                       (.322,.309,.086,mat),(.386,.365,.049,"cream"),(.459,.416,.089,mat)):
        box(m,(0,top+yy,ext/2),(w*2-.082,dy,ext),.005)
    count=round(w*(3.56 if tea else 1.55))
    for i in range(count):
        x=(i-(count-1)/2)*(2*w-.36)/count
        box("ochre" if tea else "granite",(x,top+.179,.194),(.091,.178,.156),.007)
        if not tea:
            box("pine",(x,top-.067,.138),(.248,.501,.227),.011)
            for dx in (-.056,.056):
                beam("pine",(x+dx,top-.232,.177),(x+dx,top+.231,.346),.057,.061,.007)
    x=-.55 if tea else 1.42
    for x in [x] if tea else [x,-4.33]:
        z=.494 if x>-4 else .33
        beam("pine",(x,2.797,.196),(x,2.797,z),.043,.045,.004)
        rod("opal",(x,2.625,z),(x,2.798,z),.076)
        for y in (2.631,2.795):
            ring("gilt",(x,y,z),Y,.082,.014)


def fitout(p,tea):
    w,d=p["width"]/2,p["depth"]
    h=p["floors"][0]["height"]
    top=h+p["floors"][1]["height"]
    # Fitted library cabinets with worn shelf nosings, books and return trays.
    if tea:
        with local((-1.985,h,-6.391)):
            group("Library")
            stock("walnut",(0,1.241,.197),(3.313,2.482,.394),.008,collision="wood")
            for sign in SIDES:
                box("walnut",(sign*1.637,1.236,.544),(.075,2.472,.38),.005)
            box("walnut",(0,2.479,.356),(3.361,.059,.782),.009)
            for j in range(4):
                x=(j-1.5)*.811
                box("umber",(x,.388,.427),(.765,.706,.078),.009)
                box("walnut",(x,.39,.47),(.676,.593,.033),.012)
                rod("gilt",(x,.638,.485),(x,.638,.547),.023)
            for j in range(5):
                y=.79+j*.387
                box("walnut",(0,y,.55),(3.292,.049,.339),.006)
                box("gilt",(0,y+.008,.722),(3.286,.011,.008))
                if j==4:
                    break
                for i in range(38):
                    if (i*13+j*17)%41 < 9:
                        continue
                    x=(i-18.5)*.084
                    height=.232+((i*7+j)%11)*.009
                    key=("pine","wine","linen","umber","cast","ochre")[(i*5+j)%6]
                    box(key,(x,y+.026+height/2,.547),(.078,height,.256),.005)
                    box("gilt",(x,y+.087,.677),(.067,.007,.007))
    else:
        group("Tenancy")
        # Visible treads behind the closed lease and through its landing light.
        for j in range(23):
            y=(j+1)*h/23
            box("walnut",(-4.33,y-.104,-2.233-j*.282),(1.64,.207,.31),.007)
        for o in p["openings"]:
            if o["floor"]=="loft" and o["wall"] in ("west","front"):
                from city_build import ANGLES
                with local(o["at"],ry(ANGLES[o["wall"]])):
                    t=o["height"]*(.36+(.19*abs(o["u"]))%.51)
                    box("linen",(0,o["height"]-t/2,-.226),(o["width"]+.047,t,.014),.002)
                    rod("walnut",(-.55,o["height"]-t,-.232),(.55,o["height"]-t,-.232),.018)
        # Spreader plates mark the rafter ends along the blind service elevation.
        with local((0,0,-d),ry(pi)):
            group("Service")
            for high in (h-.171,top-.19):
                box("redstone",(0,high+.076,.04),(p["width"],.098,.081),.004)
                for i in range(5):
                    a=(i-2)*(p["width"]-.91)/4
                    for dy in [0,.087,-.087]:
                        box("cast",(a,high+dy,.062),(.115 if dy else .298,.103,.041),.006)
                    rod("steel",(a,high,.077),(a,high,.14),.035,6)
            for side in SIDES:
                x=side*(w-.781)
                bend("cast",[(x,-.48,.082),(x,h+.327,.082),(x,h+.443,.031)],.037,.052)
                box("pine",(x,1.33,.191),(.453,.61,.188),.017)
                for j in range(6):
                    box("steel",(x,1.285+j*.047,.284),(.337,.022,.032),.002,rx(-.27))
            for x in (-2.42,1.992):
                yy=2.375
                box("terra",(x,yy,.032),(2.735,1.614,.061))
                box("granite",(x,yy-.806,.06),(2.838,.132,.105),.005)
                for j in range(7):
                    box("redstone",(x,yy-.59+.19*j,.071),(2.588,.161,.034))
                box("cast",(x,yy+.891,.079),(2.873,.193,.131),.006)
            lettering("cream","GREEN   COFFEE",(0,5.813,.038),5.479,.467,"Serif",.006)
            lettering("cream","DRY   STORAGE",(0,5.282,.038),3.716,.263,"Serif",.006)
    group("Kitchen")
    x,z=next((r["at"][0],r["at"][2]) for r in p["fixtures"] if r["id"]=="range")
    rod("steel",(x,top+.108,z),(x,top+1.12,z),.25,24)
    for y,r in ((.331,.357),(.376,.294),(.962,.269),(1.133,.392)):
        ring("cast",(x,top+y,z),Y,r,.023)
    lathe("steel",(x,top+1.069,z),Y,[(0,.302),(.076,.421),(.271,.262),(.287,.228)],24)
    for i in range(-4,5):
        rod("cast",(x-.182,top+1.365,z+i*.045),(x+.182,top+1.365,z+i*.045),.009,6)
    # Rear electrical service. Avoid the kitchen and toilet windows.
    if tea:
        with local((.13,0,-d),ry(pi)):
            for dx in (-.157,.082):
                bend("cast",[(dx,-.402,.044),(dx,.863,.044),(dx,1.028,.109)],.023,.041)
            box("pine",(0,1.329,.074),(.512,.686,.16),.018)
            lathe("cast",(0,1.432,.15),Z,[(0,.133),(.068,.124),(.092,.097)],28)
            rod("opal",(0,1.432,.236),(0,1.432,.251),.083)
            rod("wine",(0,1.432,.259),(.034,1.486,.259),.006)
            lettering("cream","1791",(0,1.142,.16),.273,.064,"Serif",.003)


def build(p):
    from bill_build import menus
    menus(p)
    tea=p["access"]=="full"
    w,d=p["width"]/2,p["depth"]
    for r in p["walls"]:
        elevation(p,r)
    h=p["floors"][0]["height"]
    top=h+p["floors"][1]["height"]
    group("Shell")
    stock("brick",(0,-.555,-d/2),(2*w,1.09,d),collision="concrete")
    group("Interiors")
    stock("tile" if tea else "wood",(0,-.003,-d/2),(2*w,.014,d))
    # The floor of the club stops at the nose. Its full-height wall guards the opening.
    group("Shell")
    split,end=(2.17,-10.54) if tea else (-3.31,-8.71)
    zones=[(-w+.07,w-.07,-d+.075,end),(-w+.07 if tea else split,split if tea else w-.07,end,-.079)]
    for y,sections in ((h,zones),(top,[(-w+.07,w-.07,-d+.075,-.077)])):
        for l,r,a,b in sections:
            x,z=(l+r)/2,(a+b)/2
            stock("plaster",(x,y-.156,z),(r-l,.288,b-a),collision="concrete")
            stock("wood",(x,y-.006,z),(r-l,.012,b-a))
            if y!=h:
                continue
            for j in range(int((b-a)/.905)):
                box("walnut" if tea else "cast",(x,y-.353,b-.75-j*.905),(r-l,.114,.085),.007)
    group("Interiors")
    wc=next(r for r in p["rooms"] if r["id"]=="wash")
    l,a,r,b=wc["rect"]
    stock("tile",((l+r)/2,(h if tea else 0)+.006,(a+b)/2),(r-l,.006,b-a))
    if tea:
        flight(p,"club")
    # Wall backs on the self-service side carry a run of graduated tea caddies.
    if tea:
        group("Canisters")
        with local((-3.715,0,-2.944),ry(pi/2)):
            for y in (1.383,1.798):
                box("walnut",(0,y,.119),(1.98,.053,.256),.005)
                box("gilt",(0,y-.012,.257),(1.978,.023,.018),.003)
                for j in range(8):
                    x=(j-3.5)*.238
                    t=.247+.021*(j%4)
                    z=.134
                    lathe(("pine","umber","wine")[j%3],(x,y+.027,z),Y,[(0,.081),(.009,.09),
                        (t-.029,.09),(t-.017,.08),(t,.078)],18)
                    rod("gilt",(x,y+t+.026,z),(x,y+t+.048,z),.085,18)
                    ring("gilt",(x,y+.045,z),Y,.09,.004,16)
                    box("linen",(x,y+.158,z+.087),(.09,.102,.01),.002)
                    lettering("umber",str(j+1),(x,y+.154,z+.097),.036,.041,"Serif",.002)
            for side in SIDES:
                beam("cast",(side*.811,1.121,.006),(side*.811,1.346,.217),.028,.031,.003)
    face(p,tea)
    flat_roof(p)
    fitout(p,tea)
    apron(next(o for o in p["openings"] if o["id"]=="shop"),p["aprons"][0])
    from trade_interiors import register
    if tea:
        register(p,"FENNEL","CLUB   SUPPER","NO   12")
    else:
        register(p,"BROADLEAF","HOUSE   ROAST","LOT   42","umber")
    from roast_build import bar
    for f in p["fixtures"]:
        if f["asset"]=="joinery/roast_bar":
            bar(f)
    joinery(dict(p,fixtures=[v for v in p["fixtures"] if v["asset"]!="joinery/roast_bar"]))
