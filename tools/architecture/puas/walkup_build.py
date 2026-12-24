"""Raised residential plinth, open-well return stair and a second-floor lease."""
from math import hypot, atan2, sin, cos, pi, radians
from city_build import (ANGLES, X,Y,Z,V, box, stock, group, local, beam, section, ring, rod, bend,
                        lathe, solid, lettering, doorway, sash, flat_roof, rx, ry, rz, SIDES)
from shop_flat_build import shower
from lunch_furnish_build import basin, wc
from boarding_build import drape


def skin(p,run):
    floor=next(s for s in p["floors"] if s["id"]==run["floor"])
    lo,t=floor["y"],run["thickness"]
    cap=lo+floor["height"]
    outer=t>.24
    live={r["id"] for r in p["rooms"] if r["reachable"]}
    def piece(a,b,l,h):
        if b-a<.001 or h-l<.001:
            return
        x,y,w=(a+b)*.5,(l+h)*.5,b-a
        group("Shell")
        stock("brick" if outer else "plaster",(x,y,-t/2),(w,h-l,t),collision="concrete")
        if outer and run["face"]=="front":
            group("Lime")
            stock("stucco" if lo else "umber_stone",(x,y,.013),(w,h-l,.026))
        if floor["id"] not in ("street","one"):
            return
        group("Interiors")
        if outer:
            stock("plaster",(x,y,-t-.008),(w,h-l,.016))
        if l!=lo:
            return
        for z,sign in ([(-t,-1)] if outer else [(0,1),(-t,-1)]):
            box("walnut",(x,l+.072,z+sign*.024),(w,.144,.049),.005)
            box("umber",(x,l+.147,z+sign*.019),(w,.022,.047),.002)
            if h-l>2.718:
                box("cream",(x,cap-.365,z+sign*.034),(w,.125,.072),.006)
                box("cream",(x,cap-.424,z+sign*.022),(w,.028,.063),.003)
    with local((run["x"],0,run["z"]),ry(ANGLES[run["face"]])):
        start=-run["span"]/2
        cuts=sorted((o for o in p["openings"] if o["run"]==run["id"]),key=lambda o:o["u"])
        for o in cuts:
            x,y,w,h=o["u"],o["at"][1],o["width"],o["height"]
            j=.052 if o["kind"] in ("passage","door") else 0
            a,b=x-w/2-j,x+w/2+j
            piece(start,a,lo,cap)
            piece(a,b,lo,y)
            piece(a,b,y+h+j,cap)
            start=b
            if j:
                doorway(o,t)
                group("Hardware")
                if o["state"]=="sealed":
                    # The stair-side of the north lease is the outside of the partition.
                    box("pine",(x,y+1.681,-.061),(.489,.213,.055),.005)
                    number={"street":"1","one":"2","two":"3","three":"4","four":"5"}[floor["id"]]
                    label=number+(" A" if run["face"]=="east" else " B") if not outer else "PLANT"
                    lettering("gilt",label,(x,y+1.682,-.029),.363,.109,"Serif",.006)
                continue
            sash(dict(o,floor="street" if o["b"] in live or o["b"].endswith("_back") else "private"))
            if run["face"]=="front":
                group("Window")
                for v,m,d,z in ((.023,"umber_stone",.196,.101),(.12,"cast",.126,.171),
                                (.174,"granite",.054,.224)):
                    box(m,(x,y+h+v,z*.5),(w+.361+z,d,z+.078),.005)
                for s in SIDES:
                    box("granite",(x+s*(w*.5+.047),y+h*.5,.039),(.098,h,.108),.004)
                for i in range(-4,5):
                    box("granite",(x+i*.16,y+h+.061,.129),(.063,.093,.085),.002)
            if o["b"]=="bath":
                for i in range(14):
                    box("cream",(x,y+h-.034-.079*i,-.359),(w+.044,.018,.103),.002,rx(.498))
                rod("steel",(x+w*.45,y-.104,-.401),(x+w*.45,y+h,-.401),.004,7)
            if o["b"] in ("living","bedroom","office"):
                group("Shade")
                rod("walnut",(x-w*.66,y+h+.054,-.4),(x+w*.66,y+h+.054,-.4),.015)
                for s in SIDES:
                    rod("cast",(x+s*w*.585,y+h+.054,-.317),(x+s*w*.585,y+h+.054,-.4),.022)
                drape((x,y+h+.052,-.41),w,h+.065,.798 if o["b"]=="office" else .692)
        piece(start,run["span"]/2,lo,cap)


def slabs(p):
    w,d=p["width"]/2,p["depth"]
    a,b,c,e=p["stairs"][0]["rect"]
    group("Grade")
    stock("brick",(0,-.94,-d*.5),(2*w,1.88,d),collision="concrete")
    group("Interiors")
    stock("tile",(0,.001,-d*.5),(2*w-.172,.006,d-.149))
    for floor in p["floors"]:
        h=floor["y"]+floor["height"]
        l,r,start,end=-w+.079,w-.079,-d+.088,-.086
        panels=[(l,r,start,end)]
        if floor["id"]=="street":
            panels=[(l,a,start,end),(c,r,start,end),(a,c,start,b),(a,c,e,end)]
        for left,right,back,front in panels:
            x,z=(left+right)*.5,(front+back)*.5
            group("Shell")
            stock("plaster",(x,h-.156,z),(right-left,.288,front-back),collision="concrete")
            stock("wood",(x,h-.006,z),(right-left,.012,front-back))
    for room in p["rooms"]:
        if room["id"] in ("kitchen","bath"):
            l,b,r,a=room["rect"]
            group("Interiors")
            stock("tile" if room["id"]=="bath" else "checkers",((l+r)/2,p["floors"][1]["y"]+.001,
                  (a+b)/2),(r-l,.007,a-b))


def newel(x,y,z):
    box("walnut",(x,y+.433,z),(.115,.903,.115),.008)
    lathe("walnut",(x,y+.88,z),Y,[(0,.071),(.039,.079),(.069,.057),(.093,.056),
          (.109,.069),(.124,.053),(.167,.076),(.206,.061),(.225,.033),(.231,.005)],18)
    for v in (.128,.81):
        box("gilt",(x,y+v,z),(.131,.026,.131),.003)


def stair(p):
    spec=p["stairs"][0]
    left,back,right,front=spec["rect"]
    path=spec["ascent"]
    count=spec["steps"]//2
    end=path[2][2]
    h=path[2][1]
    z=(end+back)/2
    group("Stair")
    stock("plaster",(0,h-.139,z),(right-left,.254,end-back),collision="concrete")
    stock("wood",(0,h-.012,z),(right-left,.024,end-back))
    # Model both flights in the direction of ascent. Cross the well on a full-width half landing.
    for j in (0,1):
        x,base,start=path[1+4*j]
        width=1.876
        length=end*-1+front
        angle=rx(atan2(h,length))
        size=hypot(h,length)
        with local((x,base,start),ry(pi*j)):
            solid("wood",angle@V((0,-.071,-size/2)),(width,.261,size),angle)
            box("plaster",angle@V((0,-.151,-size/2)),(width,.175,size),.003,angle)
            for i in range(count):
                top,z=(i+1)*h/count,-i*length/count
                box("cream",(0,top-h/(2*count)-.027,z-.012),(width-.05,h/count-.035,.029),.002)
                stock("walnut",(0,top-.022,z-.143),(width-.044,.044,length/count+.026),.005)
                for u in (-.044,-.072):
                    box("cast",(0,top+.002,z+u),(width-.152,.006,.016),.001)
                for offset in (.068,.214):
                    u=.85
                    yy=top-offset*h/length-.01
                    lathe("cream",(u,yy,z-offset),Y,[(-.033,.026),(.153,.026),(.18,.032),(.206,.02),
                           (.414,.023),(.466,.033),(.516,.022),(.738,.019),(.761,.029),(.86,.026)],10)
            for side in SIDES:
                u=side*.873
                beam("walnut",(u,.027,0),(u,h+.027,-length),.114,.263,.006)
                beam("walnut",(u,.983,0),(u,h+.983,-length),.116,.097,.012)
                rod("gilt",(u,1.019,0),(u,h+1.019,-length),.029,16)
                newel(u,0,.011)
                newel(u,h,-length-.023)
                if side<0:
                    for offset in (.091,1.412,2.883):
                        y=.917+offset*h/length
                        rod("cast",(u,y,-offset),(-.958,y,-offset),.017)
                        rod("cast",(u,y-.059,-offset),(u,y+.071,-offset),.013)
            # Board the low underside to prevent entering the wedge below the rake.
            solid("wood",(0,.383,-length*.769),(width,.766,length*.431))
            for side in SIDES:
                section("walnut",[(0,0),(-length,h),(-length,0)],(side*.892,0,0),.063,ry(-pi/2))
            solid("wood",angle@V((.867,.474,-size/2+.177)),(.131,1.117,size+.236),angle)
    # A balustrade closes the edge above the ascending street flight.
    for i in range(14):
        x=-1.916+.13*i
        rod("cream",(x,2*h,front+.067),(x,2*h+.968,front+.067),.023,9)
    box("walnut",(-1.013,2*h+.979,front+.067),(1.981,.109,.119),.014)
    solid("wood",(-1.013,2*h+.504,front+.067),(1.981,1.008,.128))
    for side in SIDES:
        # Wrap the wall-hung fitting around the glass so light reaches both nosing and rail.
        x=side*1.976
        with local((x,2.949 if side<0 else 2*h+1.234,-6.72),ry(-side*pi/2)):
            box("pine",(0,0,.026),(.254,.296,.067),.01)
            rod("gilt",(0,-.061,.041),(0,-.061,.234),.028)
            lathe("opal",(0,-.088,.221),Y,[(0,.066),(.051,.102),(.164,.127),(.256,.083)],18)
    box("pine",(0,h+2.06,-10.841),(.862,.227,.186),.011)
    box("opal",(0,h+2.036,-10.734),(.741,.163,.046),.008)


def facade(p):
    w=p["width"]/2
    cap=sum(s["height"] for s in p["floors"])
    group("Crown")
    # Broad stone belt above the high basement. Overhanging sheet-metal drip on corbels.
    for y,h,depth,m in ((-.126,.247,.138,"granite"),(3.389,.192,.162,"granite"),
                        (3.531,.105,.23,"umber_stone"),(3.617,.076,.147,"granite"),
                        (cap-.107,.204,.168,"pine"),(cap+.061,.147,.233,"cast"),
                        (cap+.187,.143,.389,"pine"),(cap+.287,.066,.436,"cast"),
                        (cap+.431,.224,.274,"pine"),(cap+.583,.103,.318,"cast")):
        stock(m,(0,y,depth/2),(2*w+.117,h,depth),.007)
    for j in range(int(w*4)):
        x=-w+.26+j*.50
        box("cast",(x,cap-.019,.193),(.136,.196,.311),.006)
        box("pine",(x,cap+.093,.218),(.19,.048,.342),.005)
        box("gilt",(x,cap-.055,.355),(.084,.061,.017),.005)
    for s in SIDES:
        for x in (s*1.905,s*(w-.243)):
            n=int((cap-3.69)/.432)
            for j in range(n):
                y=3.69+(cap-3.69)*(j+.5)/n
                stock("granite",(x,y,.068),(.366+.089*(j%2),.416,.124),.006)
        x=1.299*s
        stock("granite",(x,1.321,.123),(.375,2.642,.293),.007)
        stock("granite",(x,.231,.153),(.538,.462,.426),.008)
        for i in range(-2,3):
            box("umber_stone",(x+i*.064,1.465,.273),(.034,1.89,.016),.003)
        for h,d in ((2.481,.413),(2.56,.462),(2.629,.547)):
            box("granite",(x,h,.167),(d,.079,d*.78),.004)
    box("pine",(0,2.846,.181),(3.599,.369,.477),.01)
    lettering("cream","ORCHARD COURT",(0,2.847,.431),2.656,.216)
    section("granite",[(-1.864,3.037),(0,3.516),(1.864,3.037)],(0,0,.172),.578)
    for side in SIDES:
        beam("granite",(side*1.99,3.038,.216),(0,3.594,.216),.712,.131,.006)
    box("cast",(0,2.468,.461),(.445,.079,.613),.007)
    lathe("opal",(0,2.242,.664),Y,[(0,.021),(.049,.119),(.104,.168),(.168,.172),(.209,.132)],18)
    for s in SIDES:
        x=s*(w-.61)
        for j in range(8):
            z=-p["depth"]*.5+(j-3.5)*1.876
            u=x+.61*s
            rod("cast",(u-.102*s,6.742,z),(u+.066*s,6.742,z),.067,6)
        # Stone air grilles at the exposed basement.
        for j in range(3):
            u=s*(4.046+2.601*j)
            stock("umber_stone",(u,-.782,.054),(1.393,.546,.148),.009)
            box("cast",(u,-.782,.137),(1.219,.432,.031),.004)
            for k in range(6):
                box("pine",(u,-.961+.069*k,.162),(1.103,.026,.051),.003,rx(.385))
    spec=p["aprons"][0]
    flat,end,fall,width,count=(spec[k] for k in ("landing","length","drop","span","steps"))
    length=end-flat
    angle=rx(atan2(fall,length))
    group("Grade")
    stock("brick",(0,-1.001,flat/2),(3.991,1.911,flat))
    stock("granite",(0,-.046,flat/2),(4.027,.092,flat),.006,collision="concrete")
    solid("concrete",V((0,0,flat))+angle@V((0,-.113,hypot(length,fall)/2)),
          (width,.226,hypot(length,fall)),angle)
    tread,rise=length/count,fall/count
    for i in range(count):
        z,y=flat+(i+.5)*tread,-rise*(i+.5)
        stock("umber_stone",(0,(y-1.929)/2,z),(width,1.929+y,tread))
        stock("granite",(0,y+.01,z+.012),(width+.051,.076,tread+.029),.007)
        for dz in (.201,.157):
            box("cast",(0,y+.049,z+dz),(width-.118,.004,.018))
    for s in SIDES:
        x=s*(width/2+.136)
        section("brick",[(flat,-1.94),(end,-1.94),(end,.156-fall),(flat,.156)],(x,0,0),.293,ry(-pi/2))
        beam("granite",(x,.189,flat),(x,.189-fall,end),.412,.109,.012)
        for j in range(29):
            z=flat+j*length/28
            y=.224-j*fall/28
            rod("cast",(x,y,z),(x,y+.893,z),.036 if j%7==0 else .017,10)
            if j%2:
                ring("cast",(x,y+.592,z),X,.087,.012,14)
        for y,r in ((.408,.018),(.906,.022),(1.108,.046)):
            rod("cast",(x,y,flat),(x,y-fall,end),r,14)
        solid("metal",V((x,.062,flat))+angle@V((0,0,hypot(length,fall)/2)),
              (.297,1.995,hypot(length,fall)),angle)
        for z,y in ((flat,.222),(end,.222-fall)):
            lathe("cast",(x,y,z),Y,[(0,.099),(.097,.088),(.143,.067),(.766,.046),
                  (.822,.084),(.869,.086),(.911,.053),(.979,.087),(1.022,.063),(1.054,.014)],14)
    box("mat",(0,.008,-.774),(1.974,.016,.879),.004)


def yard(p):
    d=p["depth"]
    w=p["width"]/2
    h=sum(f["height"] for f in p["floors"])
    group("Service")
    with local((0,0,-d),ry(pi)):
        door=next(o for o in p["openings"] if o["id"]=="plant_entry")
        x=door["u"]
        box("pine",(x,2.713,.638),(3.122,.109,1.411),.007,rx(.098))
        for s in SIDES:
            rod("steel",(x+s*1.268,2.71,1.178),(x+s*1.268,3.077,0),.026)
        stock("granite",(x,-.171,.692),(2.218,.342,1.384),.005,collision="concrete")
        for u in (-3.228,3.228):
            box("cast",(u,1.073,.146),(.533,.721,.286),.006)
            for j in range(7):
                box("steel",(u,.844+j*.061,.294),(.434,.022,.036),.003,rx(.37))
            for s in SIDES:
                bend("steel",[(u+.111*s,1.027,.097),(u+.111*s,.467,.097),
                    (u+.352*s,.357,.097),(u+.352*s,-.619,.097)],.027,.088,12)
        for j in range(4):
            x=w-1.744-j*.832
            lathe("cast",(x,-.122,.733),Y,[(-.197,.283),(0,.298),(.693,.324),
                  (.748,.367),(.789,.367),(.812,.249),(.83,.031)],18)
            for y in (.067,.61,.673):
                ring("steel",(x,y,.733),Y,.328,.015,20)
            bend("steel",[(x-.114,.715,.733),(x-.114,.814,.733),(x+.114,.814,.733),
                 (x+.114,.715,.733)],.021,.06)
            solid("metal",(x,.173,.733),(.645,.974,.645))
    # Plumber's drain stack and inspection caps on the exposed southern return.
    with local((w,0,-d*.5),ry(pi/2)):
        group("Service")
        for x in (-4.79,2.288):
            bend("cast",[(x,-.712,.161),(x,h+.748,.161),(x,h+.748,-.618),
                         (x,h+.541,-.618)],.079,.117,16)
            for i in range(7):
                y=.742+1.895*i
                box("pine",(x,y,.055),(.235,.066,.149),.005)
                ring("steel",(x,y,.161),Y,.086,.012,18)
                if i%2==0:
                    rod("cast",(x,y+.359,.152),(x,y+.359,.312),.064,14)
                    rod("steel",(x,y+.359,.272),(x,y+.359,.323),.087,8)
            box("pine",(x,.411,.086),(.397,.427,.171),.008)
        for i in range(6):
            x=-1.681+.482*i
            box("pine",(x,1.355,.155),(.416,.521,.213),.01)
            rod("cast",(x,1.399,.228),(x,1.399,.302),.131,24)
            rod("opal",(x,1.399,.292),(x,1.399,.322),.11,24)
            box("cast",(x,1.414,.327),(.143,.037,.017),.002)
            rod("steel",(x,-.593,.115),(x,1.229,.115),.022)
            bend("steel",[(x,1.519,.124),(x,1.823,.124),(x,1.862,-.023)],.023,.065)
    # Lantern with glazed faces on the stair axis.
    group("Roof")
    stock("brick",(0,h+.196,-8.143),(3.724,.373,4.28))
    box("granite",(0,h+.397,-8.143),(3.873,.118,4.383),.011)
    for side in SIDES:
        z=-8.143+2.067*side
        section("pine",[(-1.911,.393),(1.911,.393),(1.911,1.08),(0,1.787),(-1.911,1.08)],(0,h,z),.096)
        for k in range(-3,4):
            box("steel",(k*.477,h+.758,z+side*.061),(.409,.517,.066),.005)
        box("pine",(side*.973,h+1.427,-8.143),(2.133,.108,4.498),.009,rz(-.361*side))
        box("cast",(side*1.803,h+.749,-8.143),(.094,.731,4.13))
        for j in range(9):
            box("steel",(side*1.857,h+.766,-9.913+.443*j),(.048,.511,.385),.003)


def concierge():
    group("Concierge")
    stock("walnut",(0,.474,0),(2.268,.946,.854),.008)
    stock("umber",(0,.072,0),(2.352,.144,.902),.006)
    for i in range(-1,2):
        x=i*.715
        box("umber",(x,.53,.439),(.663,.682,.046),.007)
        box("walnut",(x,.525,.466),(.594,.617,.023),.007)
        for j in range(4):
            y=.229+j*.203
            box("wine",(x,y,-.43),(.692,.181,.047),.005)
            rod("gilt",(x,y,-.451),(x,y,-.523),.034,10)
    box("granite",(0,.981,0),(2.383,.078,.964),.016)
    box("cast",(.356,1.044,-.142),(.427,.043,.246),.008)
    box("steel",(.356,1.196,-.184),(.079,.361,.054),.005)
    box("cast",(.356,1.33,-.111),(.599,.379,.109),.015)
    box("pine",(.356,1.33,-.049),(.553,.339,.022),.006)
    lettering("cream","FIELD OS",(.356,1.394,-.031),.442,.079,"Sans",.005)
    lettering("cream","PLANS",(.356,1.274,-.031),.314,.048,"Sans",.005)
    box("steel",(.323,1.04,.244),(.557,.038,.182),.007)
    for j in range(5):
        box("cast",(.323,1.069,.185+j*.029),(.521,.019,.023),.002)
    for j in range(3):
        box("linen",(-.642+j*.038,1.042+j*.041,-.062),(.481,.047,.624),.007,ry(.067*j))
    box("wine",(-.568,1.136,-.062),(.504,.014,.644),.003,ry(.134))
    for j in range(5):
        ring("gilt",(-.796,1.098,-.26+j*.092),Z,.067,.009,16)


def notices(mail):
    group("Mail")
    if mail:
        box("cast",(0,0,-.041),(1.392,.939,.301),.009)
        for j in range(3):
            for i in range(2):
                x,y=(i-.5)*.662,(j-1)*.288
                box("pine",(x,y,.133),(.633,.263,.044),.006)
                box("cast",(x,y+.052,.161),(.464,.026,.019),.003)
                box("gilt",(x-.126,y-.041,.164),(.213,.082,.022),.003)
                lettering("cast",str(j+2)+("B" if i else "A"),(x-.121,y-.04,.178),.145,.054,"Sans",.003)
                rod("steel",(x+.225,y-.052,.144),(x+.225,y-.052,.194),.034,18)
                box("cast",(x+.225,y-.052,.195),(.011,.037,.009))
        box("linen",(-.313,-.254,.199),(.285,.109,.177),.002,rx(.131))
    else:
        box("walnut",(0,0,.041),(1.533,1.014,.081),.009)
        box("umber_stone",(0,0,.091),(1.467,.95,.031))
        for i,title in enumerate(("OFFICE","RENT","TRANSIT")):
            x=(i-1)*.418
            z=.122+.011*i
            box("plaster",(x,.02,z),(.385,.562,.014),.002)
            lettering("pine",title,(x,.211,z+.009),.317,.069,"Sans",.003)
            for j in range(6):
                box("umber_stone",(x,.103-j*.044,z+.008),(.295-(j%3)*.051,.006,.004))
            rod("gilt",(x,.266,z),(x,.266,z+.031),.016,9)


def build(p):
    slabs(p)
    for run in p["walls"]:
        skin(p,run)
    stair(p)
    facade(p)
    flat_roof(p)
    yard(p)
    # A narrow sprung radiator beside the upper stair window.
    group("Service")
    height=p["floors"][1]["y"]
    for x in (-.642,.642):
        rod("cast",(x,height,-.524),(x,height+.545,-.524),.024)
        bend("steel",[(x,height+.199,-.329),(x,height+.199,-.51),
              (x*.783,height+.231,-.514)],.022,.057)
    for i in range(17):
        x=-.634+i*.079
        box("cream",(x,height+.421,-.529),(.054,.555,.156),.021)
        for y in (height+.616,height+.23):
            rod("cream",(x-.041,y,-.529),(x+.041,y,-.529),.058,10)
    solid("metal",(0,height+.381,-.524),(1.397,.741,.183))
    for item in p["fixtures"]:
        if item["asset"].startswith("joinery/"):
            with local(item["at"],ry(radians(item["yaw"]))):
                name=item["asset"].split("/")[1]
                if name in ("wc","basin","shower"):
                    {"wc":wc,"basin":basin,"shower":shower}[name](0)
                elif name=="concierge":
                    concierge()
                else:
                    notices(name=="mail")
