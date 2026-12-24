"""Blender counter-shop sections assembled using a surveyed tenancy record."""
from math import atan2, ceil, cos, hypot, pi, radians, sin, tau
from city_build import (ANGLES, SIDES, V, X, Y, Z, beam, bend, box, doorway, group,
                        lathe, lettering, local, ring, rod, rx, ry, rz, sash, solid, stock)
from counter_build import book, pane
from counter_variants_build import cases, chart, glasses, lens_camera, shop_door
from neighborhood_hall_build import floor
from trade_interiors import flight, register


def display(p,w,closed,tripod=False):
    """An open sample rail just inside the plate glass, or a locked, backed case."""
    trade=p["counter"]["trade"]
    group("Tackle")
    if closed and trade=="cameras" and tripod and w>1.186:
        lens_camera(0,0,-.881)
        return
    if closed and trade=="cameras":
        box("walnut",(0,.142,-.544),(w-.187,.284,.411),.008)
        box("mat",(0,.286,-.544),(w-.159,.021,.426),.003)
        box("gilt",(0,.232,-.337),(w-.211,.015,.011),.002)
        with local((0,.296,-.265)):
            display(p,w-.22,False)
        return
    z=-.537 if closed else -.26
    n=max(1,int((w-.08)/.423))
    if trade=="stationer":
        # Uneven leaders leave a gap where the bookseller pulled a sample.
        for column in range(n):
            x=(column+.5-n*.5)*(w-.076)/n
            for i in range(-2,3):
                if (column+i+p["seed"])%8==1:
                    continue
                h=.254+.019*sin(i*2.421+p["seed"])
                with local((x+i*.062,.001,z),ry(i*.027)):
                    book(("pine","wine","walnut","cast")[(column+i)%4],.06,h,.163,i%2==0)
    elif trade=="optician":
        for j in range(n):
            x=(j+.5-n*.5)*(w-.12)/n
            for u in (-.118,.118):
                lathe("gilt",(x+u,0,z),Y,[(0,.031),(.022,.034),(.039,.009),(.42,.008)],14)
            for i in range(3 if j%2 else 2):
                y=.106+.149*i
                box("walnut",(x,y-.01,z),(.319,.018,.183),.003)
                box("mat",(x,y,z),(.273,.005,.173),.001)
                with local((x,y+.054,z+.072)):
                    glasses(.201,("cast","gilt","wine")[i])
    else:
        for j in range(n):
            x=(j+.5-n*.5)*(w-.076)/n
            with local((x,0,z-.015)):
                box("cast",(0,.112,0),(.267,.224,.123),.013)
                box("mat",(0,.112,.057),(.251,.201,.031),.007)
                for s in SIDES:
                    box("steel",(0,.112+.088*s,.003),(.272,.033,.122),.004)
                    rod("steel",(s*.081,.223,.006),(s*.081,.25,.006),.032,16)
                    ring("gilt",(s*.081,.24,.006),Y,.031,.003,20)
                lathe("cast",(0,.113,.071),Z,[(0,.072),(.032,.074),(.047,.06),
                     (.094,.06),(.098,.067),(.106,.066),(.106,.041),(.066,.041)],28,False)
                rod("soot",(0,.113,.128),(0,.113,.154),.044,22)
                ring("gilt",(0,.113,.176),Z,.055,.003,22)
                for i in range(16):
                    a=tau*i/16
                    rod("steel",(.06*cos(a),.113+.06*sin(a),.123),
                        (.06*cos(a),.113+.06*sin(a),.153),.003,6)


def showcase(p,o):
    x,b,w,h=o["u"],o["at"][1],o["width"],o["height"]
    closed=p["access"]=="inaccessible"
    color=p["counter"]["ink"]
    with local((x,0,0)):
        if closed:
            y=cases(o,arch=p["counter"]["trade"]=="cameras")
        else:
            pane(0,b+h*.5,-.091,w,h)
            group("Tackle")
            for s in SIDES:
                box("walnut",(s*(w/2-.033),b+h*.5,-.115),(.076,h,.371),.005)
                box(color,(s*(w/2-.036),b+h*.5,.067),(.093,h,.074),.004)
                box("gilt",(s*(w/2-.034),b+h*.5,.106),(.019,h,.018),.001)
                box(color,(0,b+h*.5+s*h*.5,-.099),(w+.068,.083,.377),.004)
            box(color,(0,b+h-.466,-.086),(w,.074,.221),.004)
            count=ceil(w/.59)
            for j in range(count):
                xx=(j+.5-count/2)*w/count
                for s in SIDES:
                    beam("gilt",(xx,b+h-.44,-.077),(xx+s*w/(2*count),b+h-.019,-.077),.014,.025)
                ring("gilt",(xx,b+h-.212,-.077),Z,.087,.009,16)
                box(color,(xx,.289,.038),(w/count-.017,.541,.086),.004)
                box("cast",(xx,.309,.086),(w/count-.069,.427,.036),.004)
                box(color,(xx,.31,.113),(w/count-.111,.373,.039),.004)
                for s in SIDES:
                    rod("gilt",(xx+s*(w/count*.5-.079),.455,.132),
                        (xx+s*(w/count*.5-.079),.455,.141),.009,7)
            box("granite",(0,.584,.043),(w+.131,.101,.241),.007,rx(.053))
            box("granite",(0,.063,.049),(w+.137,.124,.22),.008)
            box("walnut",(0,.641,-.29),(w,.066,.388),.005)
            box("mat",(0,.677,-.293),(w-.06,.008,.322),.001)
            box("gilt",(0,.694,-.474),(w,.046,.013),.002)
            y=.681
        with local((0,y,0)):
            display(p,w,closed,o["id"]=="shopfront_0")
        group("Tackle")
        lettering("cream",p["counter"]["stock"],(0,1.833,-.069),min(.623*w,1.18),.099,"Serif",.004)
        for s in SIDES:
            box("gilt",(0,1.833+s*.113,-.071),(w*.716,.009,.005))


def panel(p,r,lo,hi,t,a,b,y,cap):
    if min(b-a,cap-y)<.00001:
        return
    w,x=b-a,(a+b)/2
    high=cap-y
    ext=t>.24
    group("Shell")
    stock("brick" if ext else "plaster",(x,(y+cap)/2,-t*.5),(w,high,t),collision="concrete")
    group("Interiors")
    if r["id"]=="street_front" and high>.52 and y<.02:
        stock(p["counter"]["ink"],(x,high/2,.009),(w,high,.023))
    if ext:
        stock("wash" if not lo else "plaster",(x,(y+cap)/2,-t-.005),(w,high,.01))
    for axis,s in (((-t,-1),) if ext else ((-t,-1),(0,1))):
        if lo==y and high>.169:
            box("walnut",(x,y+.072,axis+s*.012),(w,.144,.031),.002)
            box("umber",(x,y+.143,axis+s*.019),(w,.026,.043),.003)
        if hi==cap and high>.469:
            box("cream",(x,hi-.358,axis+s*.021),(w,.121,.046),.004)
            box("walnut",(x,hi-.424,axis+s*.019),(w,.019,.044),.003)


def wall(p,r):
    level=next(v for v in p["floors"] if v["id"]==r["floor"])
    y,t=level["y"],r["thickness"]
    high=y+level["height"]
    x=-r["span"]*.5
    with local((r["x"],0,r["z"]),ry(ANGLES[r["face"]])):
        for o in sorted((o for o in p["openings"] if o["run"]==r["id"]),key=lambda o:o["u"]):
            u,b,w,h=o["u"],o["at"][1],o["width"],o["height"]
            jamb=.052 if o["kind"] in ("door","passage") else 0
            left,right=u-w/2-jamb,u+w/2+jamb
            panel(p,r,y,high,t,x,left,y,high)
            panel(p,r,y,high,t,left,right,y,b)
            panel(p,r,y,high,t,left,right,b+h+jamb,high)
            if o["id"]=="entry" and o["state"]=="sealed":
                shop_door(o,p["counter"]["trade"]=="optician")
            elif jamb:
                doorway(o,t)
                group("DoorTrim")
                for z in (-t-.021,.018):
                    box("walnut",(u,b+h+.074,z),(w+.239,.09,.059),.005)
            elif o["kind"]=="shopfront":
                showcase(p,o)
            else:
                sash(dict(o,floor="street"))
                group("Sashes")
                for s in SIDES:
                    box("walnut",(u+s*(w/2+.046),b+h*.5,-.314),(.09,h+.056,.047),.005)
                box("walnut",(u,b-.007,-.342),(w+.21,.051,.133),.004)
                count=ceil((h-.12)/.064) if p["access"]=="inaccessible" else 4+p["seed"]%4
                for j in range(count):
                    box("linen",(u,b+h-.044-j*.064,-.271),(w+.012,.023,.084),.002,rx(.388))
                if p["access"]=="inaccessible":
                    box("mat",(u,b+h*.5,-.34),(w+.084,h+.011,.046))
            x=right
        panel(p,r,y,high,t,x,r["span"]*.5,y,high)


def entry(p,o):
    x,w=o["u"],o["width"]
    h=p["floors"][0]["height"]
    color=p["counter"]["ink"]
    group("Castings")
    for sign in SIDES:
        u=sign*(p["width"]*.5-.149)
        box("granite",(u,.126,.071),(.284,.252,.295),.008)
        box(color,(u,.387,.101),(.247,.297,.221),.007)
        lathe(color,(u,0,.113),Y,[(.497,.088),(.534,.133),(.582,.132),(.62,.094),
              (.673,.108),(.719,.083),(2.737,.072),(2.76,.096),(2.821,.117),
              (2.895,.092),(2.928,.138),(2.986,.139)],24)
        for i in range(7):
            vec=V((u,0,.113))+ry(-pi/2+pi*i/6)@Z*.077
            rod(color,vec+Y*.734,vec+Y*2.74,.011,8)
        box("cast",(u,2.991,.103),(.293,.065,.33),.006)
        for y in (.521,2.815):
            ring("gilt",(u,y,.113),Y,.127 if y<1 else .114,.009,20)
    with local((x,0,0)):
        if o["state"]!="sealed":
            for s in SIDES:
                z=-.067
                rod("steel",(s*(w*.5+.085),.356,z),(s*(w*.5+.085),2.246,z),.016,10)
                for y in (.374,1.131,2.215):
                    rod("gilt",(s*(w*.5+.085),y-.071,z),(s*(w*.5+.085),y+.071,z),.024,12)
            box(color,(0,2.698,.066),(w+.176,.283,.155),.007)
            lettering("cream","COLLECTION" if p["condition"] else "OPEN",(0,2.715,.144),
                      w*.724,.117,"Serif",.009)
        box("steel",(0,2.912,.267),(w+.383,.09,.733),.01,rx(.077))
        box("cast",(0,2.839,.435),(.427,.079,.277),.009)
        box("opal",(0,2.798,.435),(.36,.036,.189),.007)
    if o["state"]=="conditional":
        with local(o["reader"]):
            box("steel",(0,0,-.063),(.233,.427,.118),.012)
            box("cast",(0,0,-.01),(.201,.395,.038),.007)
            box("pine",(0,.087,.012),(.174,.123,.016),.004)
            lettering("cream","PASS",(0,.087,.021),.134,.05,"Sans",.005)
            for j in range(3):
                for i in range(3):
                    box("steel",((i-1)*.055,-.043-.041*j,.011),(.041,.026,.018),.004)
            box("steel",(0,.218,.009),(.289,.033,.276),.004,rx(-.13))
            rod("cast",(0,.213,-.085),(0,1.589,-.085),.018,12)
    width=p["width"]
    sign_height=h-3.226
    for y,hi,d,mat in ((2.997,.104,.349,"cast"),(3.081,.066,.287,"gilt"),
                        (3.114+sign_height*.5,sign_height,.209,color),
                        (h-.132,.055,.271,"gilt"),(h-.058,.093,.343,"steel")):
        stock(mat,(0,y,d*.5-.018),(width-.017,hi,d),.006)
    lettering("cream",p["title"].upper(),(0,3.114+sign_height*.5,.198),
              min(width*.799,len(p["title"])*.356),min(.349,sign_height*.602),"Serif",.022)
    for i in range(ceil(width/.32)):
        for y in (3.013,h-.072):
            u=(i+.5)*width/ceil(width/.32)-width*.5
            rod("steel",(u,y,.312),(u,y,.343),.014,8)


def slab(p,o):
    """A sloped granite apron follows the full surveyed plane, down to a buried toe."""
    a=p["aprons"][0]
    span,drop,length=a["span"],a["drop"],a["length"]
    angle=rx(atan2(drop,length))
    size=hypot(drop,length)
    group("Grade")
    with local((o["u"],0,0)):
        stock("granite",angle@V((0,-.104,size*.5)),(span,.208,size),.006,angle,"concrete")
        for j in range(1,ceil(size/.45)):
            distance=j*size/ceil(size/.45)
            box("umber_stone",angle@V((0,0,distance)),(span-.12,.005,.012),0,angle)
        for sign in SIDES:
            x=sign*(span*.5-.076)
            a=(x,.003,0)
            b=(x,.003-drop,length)
            beam("cast",a,b,.023,.013)
            for j in range(ceil(size/.643)):
                distance=(j+.5)*size/ceil(size/.643)
                rod("steel",angle@V((x,.002,distance)),angle@V((x,.011,distance)),.008,6)
            # Fill exposed edges with masonry as grade falls. No deep rectangular
            # coping projecting through the pavement at the bottom of the ramp.
            height=max(p["counter"]["grade"]["floor_clearance_m"])+.261
            for j in range(ceil(length/.41)):
                cut=length/ceil(length/.41)
                hi=-drop*(j+1)*cut/length-.026
                z=(j+.5)*cut
                box("brick",(x,(hi-height)/2,z),(.13,hi+height,cut),.002)


def old_steps(p,door):
    """A locked shop keeps its stone steps and forged handrails down to grade."""
    info=p["counter"]["steps"]
    w,run,first=info["width"],info["run"],info["landing"]
    n,drop=info["count"],info["drop"]
    rise=drop/n
    group("Grade")
    with local((door["u"],0,0)):
        base=drop+.346
        for i in range(n):
            d=run if i else first
            y=-i*rise
            z=first+run*i-d*.5
            high=base+y-.079
            stock("brick",(0,-base+high*.5,z),(w-.066,high,d),collision="concrete")
            stock("granite",(0,y-.041,z+.011),(w,.082,d+.023),.007,collision="concrete")
            box("cast",(0,y,z+d*.5-.049),(w-.183,.005,.026),.002)
        if n<3:
            return
        for sign in SIDES:
            x=sign*(w*.5-.091)
            lo,hi=first-.117,info["length"]-.117
            beam("cast",(x,.862,lo),(x,.862-drop+rise,hi),.038,.056)
            beam("cast",(x,.862,.084),(x,.862,lo),.038,.056)
            for i in range(-1,n):
                z=.084 if i<0 else lo+run*i
                y=-max(i,0)*rise
                radius=.026 if i in (-1,0,n-1) else .016
                rod("cast",(x,y,z),(x,y+.868,z),radius,12)
                lathe("cast",(x,y,z),Y,[(0,.051),(.016,.051),(.027,.041),
                      (.066,.039),(.094,radius)],16)
                ring("gilt",(x,y+.749,z),Y,radius+.004,.008,14)
                if i==n-1:
                    lathe("cast",(x,y+.857,z),Y,[(0,.026),(.057,.031),
                          (.076,.05),(.104,.052),(.132,.042),(.148,.009)],18)
            solid("metal",(x,.416,lo*.5),(.063,.893,lo))
            for i in range(n):
                solid("metal",(x,.42-i*rise,lo+i*run),(.062,.847,.289))


def foundation_grille(x,y,width):
    """Fixed cast-iron airbrick set into the exposed course below a raised floor."""
    group("Grade")
    with local((x,y,0)):
        stock("umber_stone",(0,0,.015),(width+.137,.516,.046),.005)
        box("mat",(0,0,.038),(width,.343,.02),.004)
        for s in SIDES:
            box("cast",(0,s*.167,.055),(width,.046,.044),.006)
            box("cast",(s*(width*.5-.019),0,.057),(.042,.346,.041),.004)
            box("granite",(0,s*.235,.031),(width+.191,.091,.131),.007)
            for t in SIDES:
                x=s*(width*.5-.047)
                rod("steel",(x,t*.167,.066),(x,t*.167,.085),.013,6)
        for j in range(5):
            box("cast",(0,(j-2)*.054,.058),(width-.064,.049,.034),.003,rx(.452))
        n=ceil((width-.042)/.137)
        for i in range(1,n):
            rod("cast",((i/n-.5)*(width-.042),-.174,.078),
                       ((i/n-.5)*(width-.042),.174,.078),.012,10)


def roof(p):
    """The slate-metal roof is dimensioned between the actual party returns."""
    w,d=p["width"]*.5,p["depth"]
    h=sum(row["height"] for row in p["floors"])
    count=ceil((w*2-.442)/.667)
    pitch=.017 if d<15 else .011
    angle=rx(-pitch)
    group("Roof")
    stock("roof",(0,h+.043+d*pitch/2,-d*.5),(2*w-.262,.085,d-.271),axes=angle)
    for j in range(count):
        x=(j+.5-count/2)*(2*w-.442)/count
        box("roof",(x,h+.087+d*pitch*.5,-d*.5),(.024,.033,d-.339),.003,angle)
    for sign in SIDES:
        x=sign*(w-.116)
        # Through-wall tie plates along the joist line do not open party faces.
        y=p["floors"][0]["height"]-.183
        for j in range(ceil(d/3.15)):
            z=-(j+.5)*d/ceil(d/3.15)
            at=sign*w
            box("cast",(at,y,z),(.028,.191,.196),.006,rx(.7854))
            rod("steel",(at,y,z),(at+sign*.037,y,z),.047,8)
            rod("cast",(at,y,z),(at+sign*.054,y,z),.026,6)
        for j in range(3):
            z=-(j+.5)*d/3
            high=.704-.109*j
            stock("brick",(x,h+high/2,z),(.232,high,d/3))
            box("granite",(x,h+high+.034,z),(.288,.072,d/3),.005)
            box("steel",(x-sign*.117,h+high-.118,z),(.024,.251,d/3))
        z=-d*(.684 if sign==1 else .419)
        u=sign*(w-.682)
        stock("brick",(u,h+.817,z),(.659,1.634,.652))
        box("granite",(u,h+1.648,z),(.77,.118,.749),.007)
        for off in SIDES:
            lathe("redstone",(u+.139*off,h+1.704,z),Y,[(0,.117),(.23,.103),(.264,.122),
                   (.309,.122),(.309,.091),(.069,.084)],24,False)
            rod("soot",(u+.139*off,h+1.722,z),(u+.139*off,h+1.817,z),.087,18)
        xx=sign*(w-.479)
        # External rain leaders only on exposed rear courts. The roof drains
        # run inside the end masonry at blind party returns.
        if any(o["wall"]=="rear" for o in p["openings"]):
            u=sign*(w-.174)
            rod("cast",(u,-.271,-d-.089),(u,h+.16,-d-.089),.061,14)
            rod("cast",(u,h+.103,-d+.106),(u,h+.103,-d-.142),.071,14)
            for j in range(ceil(h/1.683)):
                y=.349+j*1.683
                box("cast",(u,y,-d-.026),(.216,.061,.066),.005)
                ring("steel",(u,y,-d-.089),Y,.063,.012,16)
                for k in SIDES:
                    rod("steel",(u+.091*k,y,-d-.037),(u+.091*k,y,-d-.069),.012,6)
        rod("cast",(xx,h+.073,-d+.446),(xx,h+.119,-d+.446),.169,20)
        for radius in (.065,.111,.148):
            ring("steel",(xx,h+.127,-d+.446),Y,radius,.009,16)
    for z,high in ((-.115,.677),(-d+.115,.426)):
        stock("brick",(0,h+high*.5,z),(2*w-.464,high,.229))
        box("granite",(0,h+high+.038,z),(2*w-.464,.081,.283),.004)
    group("Crown")
    for y,hi,d,mat in ((h-.097,.105,.081,"redstone"),(h+.011,.097,.148,"granite"),
                       (h+.291,.097,.181,"redstone"),(h+.462,.142,.229,"cream")):
        box(mat,(0,y,d*.5-.02),(2*w-.041,hi,d),.004)
    teeth=ceil(w*2/.231)
    for j in range(teeth):
        x=(j+.5-teeth/2)*(w*2-.129)/teeth
        box("cream",(x,h+.365,.064),(.104,.161,.137),.004)


def fitted_case(p):
    """Shallow sample drawers with sliding glass tracks and paired shelf brackets."""
    color=p["counter"]["ink"]
    group("Tackle")
    solid("wood",(0,.985,.169),(2.155,1.97,.338))
    box("walnut",(0,.378,.146),(2.155,.756,.294),.005)
    box("walnut",(0,1.904,.147),(2.155,.137,.294),.005)
    box(color,(0,1.334,.016),(2.149,1.104,.036),.005)
    for i in range(4):
        x=(i-1.5)*.512
        for j in range(3):
            y=.197+j*.216
            box("umber",(x,y,.301),(.502,.204,.036),.005)
            box("walnut",(x,y,.324),(.473,.179,.021),.004)
            box("gilt",(x,y+.025,.337),(.141,.06,.012),.003)
            box("cream",(x,y+.024,.345),(.128,.047,.007))
            lettering("cast",str(1+i+j*4),(x,y+.023,.35),.043,.029,"Sans",.003)
            for s in SIDES:
                rod("gilt",(x+s*.075,y-.046,.33),(x+s*.075,y-.046,.379),.008,10)
            rod("gilt",(x-.082,y-.046,.379),(x+.082,y-.046,.379),.01,10)
    for s in SIDES:
        box("walnut",(s*1.044,1.322,.162),(.063,1.109,.308),.006)
        box("gilt",(s*1.044,1.322,.316),(.018,1.02,.012),.002)
    for y in (.762,1.293,1.858):
        box("walnut",(0,y,.162),(2.184,.044,.319),.005)
        box("gilt",(0,y,.322),(2.127,.013,.009),.002)
        if y<1.858:
            with local((0,y+.022,.409)):
                display(p,1.946,False)
    lettering("cream",p["counter"]["job"],(0,1.918,.296),1.644,.064,"Serif",.006)


def work(p):
    till=next(f for f in p["fixtures"] if f["id"]=="till")
    label=p["title"].upper().split()[0]
    register(p,label,p["counter"]["job"],"ORDER   29",p["counter"]["ink"])
    hand=p["counter"]["hand"]
    for room in p["rooms"]:
        l,b,e,f=room["rect"]
        if room["id"]=="sales" and e-l<=4.35:
            # Place the drawer carcass against the blind stair partition.
            x=l if hand>0 else e
            with local((x,0,till["at"][2]),ry(hand*pi/2)):
                fitted_case(p)
        if room["id"]=="office" and p["stairs"] and f-b>5.823:
            y=p["floors"][0]["height"]
            x=e if hand>0 else l
            with local((x,y,b+1.837),ry(-hand*pi/2)):
                fitted_case(p)
    for f in p["fixtures"]:
        if f["id"] not in ("till","samples","finishing"):
            continue
        with local(f["at"],ry(radians(f["yaw"]))):
            if f["id"]=="till":
                group("Tackle")
                # Oak facing on the customer's return, leaving the clerk's
                # drawer, toe recess and the till paper free.
                box("walnut",(0,.707,.467),(1.983,.126,.04),.006)
                box("gilt",(0,.719,.488),(1.847,.014,.012),.001)
                for side in SIDES:
                    for x in (-.883,.883):
                        rod("cast",(x,.704+side*.037,.482),(x,.704+side*.037,.501),.009,8)
            else:
                with local((0,.901,.221)):
                    display(p,1.204,False)
                if p["counter"]["trade"]=="optician" and not p["stairs"]:
                    box("walnut",(0,1.895,-.601),(.61,1.058,.044),.006)
                    with local((0,-.427,.786)):
                        chart(0)


def build(p):
    for run in p["walls"]:
        wall(p,run)
    door=next(o for o in p["openings"] if o["id"]=="entry")
    entry(p,door)
    w,d=p["width"]*.5,p["depth"]
    thick=max(p["counter"]["grade"]["floor_clearance_m"])+.341
    group("Grade")
    stock("brick",(0,-.007-thick*.5,-d*.5),(2*w,thick,d),collision="concrete")
    group("Interiors")
    stock("wood",(0,-.004,-d*.5),(2*w-.217,.012,d-.217))
    if p["access"]!="inaccessible":
        slab(p,door)
        work(p)
        specialist(p)
    else:
        old_steps(p,door)
        retained=p["counter"].get("retained")
        if retained:
            with local((0,0,-d if retained=="rear" else 0),ry(pi if retained=="rear" else 0)):
                for sign in SIDES:
                    foundation_grille(sign*w*.64,-.699,min(.971,w*.319))
    if p["stairs"] and p["stairs"][0]["state"]=="open":
        rise=p["floors"][0]["height"]
        a,b,c,_=p["stairs"][0]["rect"]
        office=next(r for r in p["rooms"] if r["id"]=="office")
        head=office["rect"][1]-.16
        if a<0:
            floor(p,rise,c,w-.07,-d+.07,-.07)
            l,r=-w+.07,c
        else:
            floor(p,rise,-w+.07,a,-d+.07,-.07)
            l,r=a,w-.07
        floor(p,rise,l,r,-d+.07,b)
        floor(p,rise,l,r,head,-.07)
        box("walnut",((l+r)*.5,rise-.167,head+.039),(r-l,.344,.081),.004)
        flight(p)
    elif len(p["floors"])>1:
        floor(p,p["floors"][0]["height"],-w+.07,w-.07,-d+.07,-.07)
    floor(p,sum(r["height"] for r in p["floors"]),-w+.07,w-.07,-d+.07,-.07)
    # Glazed ceramic number grounds and room badges fixed to the entrance reveal.
    group("Porcelain")
    side=1 if door["u"]<=0 else -1
    x=door["u"]+side*(door["width"]*.5+.061)
    box("cream",(x,1.872,.047),(.092,.226,.031),.006)
    for i,ch in enumerate(p["title"][:2].upper()):
        if ch.strip():
            lettering("cast",ch,(x,1.924-i*.101,.065),.048,.068,"Serif",.006)
    for sign in SIDES:
        rod("gilt",(x,1.872+sign*.095,.058),(x,1.872+sign*.095,.072),.006,8)
    roof(p)


def refractor():
    """Paired selector wheels carried by a hinged arm above the patient's left shoulder."""
    group("Tackle")
    box("walnut",(-.462,1.479,.038),(.162,.796,.086),.008)
    rod("steel",(-.462,1.126,.122),(-.462,1.865,.122),.021,18)
    for y in (1.167,1.784):
        rod("cast",(-.462,y,.065),(-.462,y,.134),.049,16)
        for s in SIDES:
            rod("gilt",(-.462+s*.063,y,.073),(-.462+s*.063,y,.092),.011,8)
    links=[(-.462,.122),(-.398,.805),(0,.783)]
    for (x,z),(u,w) in zip(links,links[1:]):
        for y in (1.612,1.69):
            beam("cast",(x,y,z),(u,y,w),.031,.054)
        rod("steel",(x,1.565,z),(x,1.737,z),.035,16)
        ring("gilt",(x,1.697,z),Y,.034,.004,16)
    rod("steel",(0,1.316,.783),(0,1.736,.783),.026,18)
    box("cast",(0,1.322,.783),(.25,.039,.058),.007)
    for s in SIDES:
        x=s*.081
        with local((x,1.21,.783)):
            rod("cast",(0,.01,0),(0,.113,0),.018,14)
            rod("cast",(0,0,-.056),(0,0,.052),.079,32)
            for z in (-.042,.021,.052):
                ring("steel",(0,0,z),Z,.077,.004,32)
            for i in range(24):
                a=tau*i/24
                box("cream",(.069*sin(a),.069*cos(a),.053),(.003,.011 if i%3==0 else .006,.003),0,rz(-a))
            rod("steel",(-s*.039,0,.048),(-s*.039,0,.074),.024,20)
            rod("soot",(-s*.039,0,.073),(-s*.039,0,.076),.019,20)
            ring("gilt",(-s*.039,0,.076),Z,.019,.002,18)
            for y in (-.031,.031):
                rod("cast",(s*.043,y,.05),(s*.043,y,.086),.015,14)
                ring("gilt",(s*.043,y,.081),Z,.015,.002,14)


def portrait():
    """Roll paper, lower clamp and hanging chain on a pair of timber brackets."""
    group("Photographic")
    box("linen",(0,1.184,.112),(2.024,2.252,.012))
    for s in SIDES:
        x=1.104*s
        box("walnut",(x,2.311,.121),(.064,.193,.251),.006)
        beam("walnut",(x,2.032,.018),(x,2.288,.212),.042,.035)
        rod("cast",(x,2.31,.189),(x+s*.082,2.31,.189),.033,16)
    rod("walnut",(-1.125,.079,.108),(1.125,.079,.108),.031,16)
    rod("linen",(-1.078,2.31,.189),(1.078,2.31,.189),.081,32)
    for x in (1.139,1.162):
        rod("gilt",(x,1.354,.189),(x,2.301,.189),.004,8)
    ring("gilt",(1.151,1.355,.189),Z,.0115,.004,12)


def enlarger():
    """Rack-focus enlarger, black paper mask, steel carrier and bellows."""
    group("Photographic")
    box("walnut",(0,.028,-.005),(.65,.056,.667),.007)
    box("cast",(0,.068,.078),(.527,.023,.398),.003)
    box("cream",(0,.081,.081),(.434,.003,.295))
    for s in SIDES:
        box("steel",(s*.21,.088,.078),(.029,.012,.371),.002)
        box("steel",(0,.091,.078+s*.141),(.468,.012,.027),.002)
    lathe("cast",(0,.055,-.25),Y,[(0,.078),(.021,.079),(.063,.034),(1.252,.031)],18)
    beam("cast",(0,.836,-.262),(0,.836,.063),.079,.08)
    rod("steel",(-.149,.832,-.235),(.149,.832,-.235),.018,14)
    for s in SIDES:
        rod("cast",(s*.107,.832,-.235),(s*.157,.832,-.235),.055,20)
        ring("steel",(s*.146,.832,-.235),X,.054,.005,20)
    with local((0,.516,.078)):
        lathe("cast",(0,0,0),Y,[(0,.041),(.042,.043),(.064,.054),(.097,.056)],22)
        ring("gilt",(0,.016,0),Y,.043,.004,24)
        for i in range(9):
            h=.172+.004*i
            box("mat",(0,.098+i*.022,0),(h,.017,h),.004)
            box("soot",(0,.109+i*.022,0),(h-.019,.012,h-.019),.003)
        box("steel",(0,.299,0),(.319,.024,.225),.004)
        lathe("cast",(0,.308,0),Y,[(0,.129),(.026,.132),(.168,.143),
              (.213,.131),(.259,.093),(.27,.055),(.302,.055)],28)
        for y in (.332,.463,.481,.499):
            ring("steel",(0,y,0),Y,.137,.004,28)
        box("wine",(0,.397,.14),(.131,.043,.011),.003)
        lettering("cream","FOCUS",(0,.397,.147),.104,.021,"Sans",.002)
    for i in range(3):
        x=.484+i*.195
        lathe("steel",(x,0,-.15),Y,[(0,.077),(.144,.077),(.15,.082),(.181,.082)],18)
        ring("wine",(x,.109,-.15),Y,.078,.009,18)


def darkroom():
    group("Photographic")
    for s in SIDES:
        rod("cast",(s*.932,.984,-.531),(s*.932,.984,-.197),.032,16)
    rod("steel",(-1.01,.984,-.211),(1.01,.984,-.211),.017,16)
    for i in range(7):
        x=(i-3)*.251
        z=-.201
        h=.438+.224*sin(i*2.2)
        box("cast",(x,.968,z),(.076,.085,.039),.004)
        box("gilt",(x,.945,z+.021),(.055,.043,.012),.002)
        box("umber",(x,.928-h*.5,z),(.097,h,.007))
        for j in range(int(h/.103)):
            y=.87-.103*j
            box("soot",(x,y,z+.004),(.073,.093,.004))
            for s in SIDES:
                for v in (-.033,0,.033):
                    box("cream",(x+s*.042,y+v,z+.004),(.006,.011,.004))
    for i,title in enumerate(("DEVELOP","STOP","FIX")):
        with local((-.377+i*.507,0,.006)):
            box("mat",(0,.016,0),(.465,.029,.558),.006)
            for s in SIDES:
                box("cast",(s*.226,.054,0),(.019,.099,.558),.004)
                box("cast",(0,.054,s*.271),(.466,.099,.017),.004)
            lettering("cream",title,(0,.048,.281),.186,.033,"Sans",.003)


def specialist(p):
    poses={a["id"]:a["at"] for a in p["fixtures"]}
    if "patient" in poses:
        x,h,z=poses["patient"]
        with local((x-.59,h,z),ry(pi/2)):
            refractor()
        l,b,e,f=next(q["rect"] for q in p["rooms"] if q["id"]=="sales")
        with local((e-1.535,0,b)):
            fitted_case(p)
    if "proofs" in poses:
        x,h,z=poses["chair"]
        with local((x-.991,h,z),ry(pi/2)):
            portrait()
        with local((x+2.31,h,z-.062),ry(-1.334)):
            lens_camera(0,0,0)
            solid("wood",(0,.947,.063),(.936,1.894,1.111))
        l,b,e,f=next(q["rect"] for q in p["rooms"] if q["id"]=="sales")
        with local((e,0,poses["samples"][2]),ry(-pi/2)):
            # Film stock above the sample bodies. Empty brass shoes mark sold rolls.
            group("Photographic")
            box("walnut",(0,1.891,.029),(1.93,.716,.063),.009)
            box("cast",(0,1.893,.064),(1.84,.617,.015),.004)
            lettering("cream","ROLL FILM    /    120",(0,2.104,.074),1.145,.081,"Serif",.004)
            for j in range(3):
                x=(j-1)*.592
                for v in (-.256,.256):
                    beam("gilt",(x+v,1.574,.059),(x+v,1.74,.187),.021,.017)
                box("walnut",(x,1.72,.152),(.572,.029,.176),.003)
                box("gilt",(x,1.74,.236),(.562,.034,.017),.002)
                for i in range(5):
                    if (j,i) in ((1,1),(1,2),(2,4)):
                        continue
                    u=x+(i-2)*.106
                    box(("wine","pine","umber")[j],(u,1.863,.131),(.098,.251,.105),.003)
                    box("cream",(u,1.87,.185),(.092,.078,.004),.001)
                    lettering("cast",("50","125","400")[j],(u,1.87,.188),.073,.038,"Sans",.002)
        with local((e,0,-10.223),ry(-pi/2)):
            fitted_case(p)
        for key,device in (("proofs",enlarger),("wash",darkroom)):
            x,h,z=poses[key]
            with local((x,h+.901,z),ry(-pi/2)):
                device()
