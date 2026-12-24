"""Narrow grills, split-front coffee houses and closed bread shops.

The local facade origin is the front face of a 300 mm bearing wall. Sign
supports land on the fascia. The window heads carry the awning weights.
"""
from math import ceil, cos, pi, sin, radians
from city_build import (X,Y,Z,ANGLES,SIDES,local,stock,solid,box,rod,beam,bend,ring,lathe,
                        group,ry,rx,section,lettering,apron,flat_roof,doorway,f)
from lunch_build import stair, lights, glass
from lunch_furnish_build import RECIPES
from catering_build import shade,iron_post
from apartments_build import window
from bill_build import menus
from roast_build import bar
from trade_interiors import register,ticket


PAINT={"grill":"wine","bakery":"umber","tea":"cast","coffee":"pine"}
GOODS={"grill":["HOT   PLATES","BREAKFAST"],"bakery":["PIES","FRESH   RYE","ROLLS","PASTRY"],
       "tea":["LEAF   TEA","BISCUITS"],"coffee":["ROAST   HOUSE","FRESH   BEANS"]}


def decking(p):
    w,d=p["width"]/2,p["depth"]
    h=p["service"]["rise"]
    top=h+p["floors"][1]["height"]
    base=p["service"]["foundation"]
    group("Shell")
    stock("brick",(0,-base/2,-d/2),(w*2,base,d),collision="concrete")
    group("Interiors")
    stock("checkers" if p["service"]["trade"]=="grill" else "tile",(0,-.002,-d/2),(w*2,.013,d))
    fields=[(-w+.06,w-.06,-d+.067,-.067,top)]
    if p["access"]=="full":
        l,b,r,_=p["stairs"][0]["rect"]
        left,right=(-w+.06,l) if l>0 else (r,w-.06)
        fields.extend([(-w+.06,w-.06,-d+.067,b,h),(left,right,b,-.067,h)])
        box("walnut",((l+r)/2,h-.147,b-.055),(r-l+.078,.316,.119),.007)
        box("walnut",(l if l>0 else r,h-.154,b/2),(.095,.328,-b),.006)
        stair(p)
    else:
        fields.append((-w+.06,w-.06,-d+.067,-.067,h))
    for l,r,b,a,y in fields:
        group("Shell")
        stock("plaster",((l+r)/2,y-.156,(a+b)/2),(r-l,.288,a-b),collision="concrete")
        if y!=h:continue
        stock("wood",((l+r)/2,y-.006,(a+b)/2),(r-l,.012,a-b))
        group("Ceiling")
        for j in range(1,int((a-b)/.871)+1):
            box("cast",((l+r)/2,h-.308,b+j*.871),(r-l,.018,.03),.002)
        for j in range(1,int((r-l)/.871)+1):
            box("cream",(l+j*.871,h-.307,(a+b)/2),(.029,.023,a-b),.003)
    if p["access"]=="full":
        l,b,r,a=next(o for o in p["rooms"] if o["id"]=="wash")["rect"]
        group("Interiors")
        stock("tile",((l+r)/2,h+.001,(a+b)/2),(r-l,.007,a-b))


def shut_display(o,paint,index):
    # A shutter sits 65 cm behind glass. The foreground remains a shallow
    # display cabinet with a tray, its route ticket, bolts and a lift strap.
    x,y=o["u"],o["at"][1]
    w,h=o["width"],o["height"]
    group("Tenancy")
    box("walnut",(x,y+.062,-.577),(w+.061,.134,.727),.007)
    box("umber",(x,y+h/2,-.931),(w+.141,h+.235,.054))
    for side in SIDES:
        box("walnut",(x+side*(w*.5-.019),y+h*.5,-.567),(.053,h,.73),.004)
        box("cast",(x+side*(w*.5-.072),y+h*.5,-.872),(.054,h,.091),.004)
    for j in range(26):
        z=y+.166+j*.078
        box("mat",(x,z,-.883),(w-.114,.087,.054),.006,rx(.188))
        box("cast",(x,z-.034,-.852),(w-.11,.009,.023))
    bend("steel",[(x-.133,y+.333,-.854),(x-.133,y+.333,-.776),
                  (x+.133,y+.333,-.776),(x+.133,y+.333,-.854)],.014,.041)
    box("cast",(x,y+1.736,-.551),(w-.162,.077,.469),.009)
    box("opal",(x,y+1.687,-.563),(w*.641,.029,.074),.006)
    count=max(1,int((w-.126)/.666))
    for j in range(count):
        u=x+(j-(count-1)*.5)*.653
        with local((u,y+.129,-.526),ry(sin(j+index*3)*.077)):
            box("steel",(0,.009,0),(.602,.018,.409),.004)
            for side in SIDES:
                box("steel",(0,.057,side*.196),(.6,.102,.017),.004)
                box("steel",(side*.292,.057,0),(.019,.098,.396),.004)
                rod("cast",(side*.237,.083,.202),(side*.237,.083,.21),.011,8)
            if (j+index)%3==0:
                for i in range(3):
                    box("linen",(-.016+i*.013,.032+i*.033,.002),(.406,.033,.274),.016,ry(.046-.023*i))
            if j==0:
                with local((0,.179,.205)):
                    ticket("BREAD   RUN","TRAY   COUNT",str(81+index),"wine")


def bay(o,p,index):
    w,h=o["width"],o["height"]
    x,b=o["u"],o["at"][1]
    t=.3
    trade=p["service"]["trade"]
    paint=PAINT[trade]
    glass(x,b,w,h,t)
    group("Sashes")
    for sign in SIDES:
        xj=x+sign*(w*.5-.045)
        box(paint,(xj,b+h*.5,-.148),(.089,h,.35),.006)
        box("gilt",(xj,b+h*.5,.033),(.023,h,.019),.003)
        box("walnut",(x,b+h*(sign+1)/2,-.144),(w+.095,.087,.361),.006)
    top=b+h-.444
    box(paint,(x,top,-.096),(w,.097,.274),.007)
    n=max(3,round(w/.259))
    for j in range(1,n):
        rod("gilt",(x+w*(j/n-.5),top+.024,-.102),(x+w*(j/n-.5),b+h,-.102),.012,8)
    if w>1.794:
        box("walnut",(x,(b+top)/2,-.122),(.062,top-b,.243),.004)
        box("gilt",(x,(b+top)/2,.007),(.012,top-b,.018),.002)
    box("granite",(x,b-.043,.048),(w+.153,.107,.316),.008,rx(.038))
    box(paint,(x,b/2,.038),(w+.099,b,.088),.005)
    n=max(1,int(w/.54))
    for j in range(n):
        u=x+w*((j+.5)/n-.5)
        box("cast",(u,.288,.077),(w/n-.043,.391,.042),.004)
        box(paint,(u,.288,.103),(w/n-.091,.318,.029),.005)
        for sign in SIDES:
            rod("gilt",(u+sign*(w/n*.5-.081),.299,.115),(u+sign*(w/n*.5-.081),.299,.126),.012,8)
    goods=GOODS[trade]
    text=goods[index%len(goods)]
    if trade in ("tea","coffee") and w>1.751 and p["service"]["approach"]>2.005:
        shade(x,w+.109,3.039,text)
    else:
        # Gilded line and screen text on glass. Keep the narrow opening clear.
        panes=2 if w>1.794 else 1
        u=x if panes==1 else x-.245*w
        for sign in SIDES:
            box("gilt",(u,1.961+sign*.107,-.138),(w*.738/panes,.012,.006))
        lettering("cream",text,(u,1.962,-.141),w*.677/panes,.081,"Serif",.003)
    if p["access"]=="inaccessible":shut_display(o,paint,index)


def walls(p,shop_bay=bay):
    levels={v["id"]:v for v in p["floors"]}
    reachable={v["id"] for v in p["rooms"] if v["reachable"]}
    for run in p["walls"]:
        outside=run["thickness"]>.2
        y=levels[run["floor"]]["y"]
        h=y+levels[run["floor"]]["height"]
        t=run["thickness"]
        def panel(a,b,low,high):
            if min(b-a,high-low)<.0001:return
            width,x,mid=b-a,(a+b)/2,(low+high)/2
            group("Shell")
            stock("brick" if outside else "plaster",(x,mid,-t/2),(width,high-low,t),collision="concrete")
            group("Interiors")
            if outside:
                stock("plaster" if y else "wash",(x,mid,-t-.004),(width,high-low,.008))
            if low!=y or p["access"]=="inaccessible":return
            for wall in ([-t] if outside else [-t,0]):
                sign=1 if not wall else -1
                rise=min(.174,high-low-.001)
                box("walnut",(x,y+rise*.5,wall+sign*.019),(width,rise,.038),.003)
                box("umber",(x,y+rise,wall+sign*.023),(width,.034,.048),.002)
                if high-low<1.123 or "string" in run["id"]:continue
                if run["face"] in ("east","west"):
                    stock("walnut",(x,y+.576,wall+sign*.016),(width,.778,.033))
                    box("umber",(x,y+.965,wall+sign*.026),(width,.072,.052),.005)
                    count=int(width/.563)
                    for i in range(count):
                        box("umber",(a+width*(i+.5)/count,y+.547,wall+sign*.036),(.043,.77,.022),.003)
        with local((run["x"],0,run["z"]),ry(ANGLES[run["face"]])):
            start=-run["span"]/2
            cuts=[o for o in p["openings"] if o["run"]==run["id"]]
            for j,o in enumerate(sorted(cuts,key=lambda v:v["u"])):
                x,b,w,v=o["u"],o["at"][1],o["width"],o["height"]
                jamb=.052 if o["kind"] in ("passage","door") else 0
                l,r=x-w/2-jamb,x+w/2+jamb
                panel(start,l,y,h)
                panel(l,r,y,b)
                panel(l,r,b+v+jamb,h)
                if jamb:doorway(o,t)
                elif o["id"]=="pass":lights(o,t)
                elif o["kind"]=="shopfront":shop_bay(o,p,j)
                else:window(o,stair=o["b"] in reachable)
                start=r
            panel(start,run["span"]/2,y,h)


def sealed_steps(p,o):
    x=o["u"]
    s=p["service"]
    a,b=s["curb"]
    fall=a+(b-a)*(.5+x/p["width"])
    rise=max(.135,fall)
    count=max(1,ceil(rise/.183))
    run=min(.329,(s["approach"]-.15)/count)
    group("Grade")
    for j in range(count):
        depth=(count-j)*run
        # Corner heights describe the facade. The toe may be downhill of
        # either corner, so carry the first course below its full footprint.
        top=-rise+(j+1)*rise/count
        low=top-rise/count if j else -max(s["foundation"],rise+.269)
        stock("granite",(x,(top+low)/2,depth*.5-.008),
              (o["width"]+.282,top-low,depth+.018),.007,collision="concrete")
        box("cast",(x,top,depth-.042),(o["width"]+.136,.006,.011))
    group("Lock")
    # The existing strike and spindle at +456 mm carry a single knob.
    bolt=x+.456
    box("cast",(bolt,1.012,-.09),(.132,.377,.041),.012)
    lathe("gilt",(bolt,1.,-.014),Z,[(0,.041),(.019,.048),(.037,.042),(.056,.026),(.059,.004)],20)
    for side in SIDES:
        rod("steel",(bolt,1.012+side*.155,-.074),(bolt,1.012+side*.155,-.061),.011,9)
    rod("gilt",(bolt,.904,-.073),(bolt,.904,-.054),.029)
    box("soot",(bolt,.904,-.051),(.01,.024,.008))
    box("pine",(x,1.783,-.063),(.634,.222,.054),.006)
    for side in SIDES:
        rod("gilt",(x+side*.284,1.783,-.046),(x+side*.284,1.783,-.029),.011)
    caption="PRIVATE" if o["id"]=="flat" else "CLOSED"
    lettering("cream",caption,(x,1.783,-.032),.459,.073,"Sans",.002)


def frontage(p):
    s=p["service"]
    trade=s["trade"]
    w,h=p["width"]/2,s["rise"]
    top=h+3.512
    paint=PAINT[trade]
    cuts=sorted((o for o in p["openings"] if o["run"]=="street_front"),key=lambda o:o["u"])
    def foot(x,width):
        # Continue each projecting bearing back to the full embedded base.
        deep=s["foundation"]
        group("Grade")
        stock("granite",(x,-deep*.5,.094),(width,deep+.003,.326),.004)
        box("umber_stone",(x,-.083,.115),(width+.018,.057,.32),.005)
        group("Arcade")
    a=-w
    for o in cuts:
        x,wid=o["u"],o["width"]
        l=x-wid/2
        post=(a+l)/2
        if l-a>.333:
            group("Arcade")
            if trade in ("grill","tea"):
                foot(post,.351)
                iron_post(post,h-.768,paint)
            else:
                foot(post,.299)
                box("granite",(post,.281,.096),(.283,.562,.277),.011)
                box(paint,(post,(h-.21)*.5,.083),(.223,h-1.242,.247),.006)
                for j in range(3):
                    box("umber" if trade=="coffee" else "cream",(post+.064*(j-1),1.738,.216),(.022,2.147,.023),.003)
                for y in (.597,2.909,2.979):
                    box("cream",(post,y,.096),(.309,.076,.301),.008)
        elif l-a>.112:
            foot(post,.127)
            box(paint,(post,(h-.741)*.5,.072),(.117,h-.741,.177),.004)
        a=x+wid/2
        if o["state"]=="sealed":sealed_steps(p,o)
        if o["id"]=="entry":
            group("Lighting")
            box(paint,(x,2.792,.018),(.196,.217,.137),.009)
            beam("cast",(x,2.789,.038),(x,2.789,.452),.046,.056,.005)
            rod("opal",(x,2.602,.411),(x,2.793,.411),.074,18)
            for y in (2.594,2.789):
                rod("cast",(x,y-.014,.411),(x,y+.014,.411),.099,22)
                ring("gilt",(x,y,.411),Y,.099,.007)
            for j in range(4):
                u=x+.08*cos(j*pi/2)
                z=.411+.08*sin(j*pi/2)
                rod("cast",(u,2.601,z),(u,2.787,z),.006,8)
    group("Arcade")
    foot((w+a)*.5,.351 if trade in ("grill","tea") else .295)
    if trade in ("grill","tea"):iron_post((w+a)*.5,h-.768,paint)
    else:box(paint,((w+a)*.5,(h-.733)*.5,.068),(.26,h-.733,.216),.009)
    beam_y=h-.431
    span=2*w-.184
    group("Marquee")
    box(paint,(0,beam_y,.127),(span,.718,.296),.013)
    for sign in SIDES:
        box("gilt",(0,beam_y+sign*.296,.281),(span-.131,.022,.017),.003)
        box("cast",(0,beam_y+sign*.37,.131),(span+.082,.07,.407),.006)
        box("gilt",(sign*(span/2-.086),beam_y,.28),(.02,.575,.016),.003)
    lettering("cream",p["title"].upper().replace(" ","   "),(0,beam_y+.009,.281),
              min(span*.795,.392*len(p["title"])),.354,"Serif",.009)
    for i in range(ceil(w/1.31)):
        x=(2*(i+.5)/ceil(w/1.31)-1)*(w-.21)
        bend("cast",[(x,h-.04,.136),(x,h-.04,.622),(x,h-.153,.622)],.018,.043)
        lathe(paint,(x,h-.116,.622),Y,[(0,.034),(-.074,.055),(-.134,.115),(-.155,.12),(-.15,.113)],22,False)
        rod("opal",(x,h-.275,.622),(x,h-.252,.622),.091,18)
    group("Cornice")
    for u,dy,z,mat in ((-.152,.107,.117,"granite"),(.051,.311,.173,paint),(.229,.059,.239,"cream"),
                        (.302,.098,.287,paint),(.392,.081,.339,"cream"),(.466,.097,.404,paint)):
        box(mat,(0,top+u,z*.5-.011),(2*w-.04,dy,z+.03),.006)
    count=max(2,round(w*4.79))
    for j in range(count):
        x=(2*(j+.5)/count-1)*(w-.159)
        box("gilt" if trade=="tea" else "granite",(x,top+.127,.189),(.091,.169,.127),.004)
    for i in range(s["bays"]+1):
        x=(2*i/s["bays"]-1)*(w-.201)
        box(paint,(x,top-.093,.136),(.205,.548,.209),.006)
        beam(paint,(x,top-.241,.226),(x,top+.425,.386),.102,.088,.007)
        box("cream",(x,top-.288,.153),(.237,.068,.256),.004)
    if p["access"]=="full":
        # The last bay over the stair is blind. Set a round crest into the
        # matching masonry recess instead of opening a window into a void.
        x=next(o["u"] for o in cuts if o["id"]=="stair_glass")
        y=h+1.627
        box("redstone",(x,y,.021),(1.096,1.756,.108),.007)
        box(paint,(x,y,.072),(.952,1.581,.054),.004)
        for radius in (.406,.348):
            ring("gilt",(x,y,.111),Z,radius,.022,46)
        lettering("cream",p["title"][0],(x,y,.117),.392,.432,"Serif",.013)
        for j,word in enumerate(("SUPPER","CLUB")):
            lettering("cream",word,(x,y+.572-j*1.144,.109),.723 if j==0 else .456,.105,"Serif",.005)
    if trade=="tea":
        pts=[(.948*cos(i*pi/32),.472*sin(i*pi/32)) for i in range(33)]
        section(paint,pts,(0,top+.426,.087),.201)
        f.sweep("gilt",[(x,y+top+.426,.194) for x,y in pts],.018,10)
        for j in range(1,10):
            a=pi*j/10
            rod("gilt",(.099*cos(a),top+.446,.201),(.86*cos(a),top+.428+.39*sin(a),.201),.012)
    # A street-facing return carries a painted trade panel above the sill.
    for side,face in ((1,"east"),(-1,"west")):
        if face not in s["open_sides"]:continue
        with local((side*w,h-.164,-min(p["depth"]*.38,4.56)),ry(side*pi/2)):
            box(paint,(0,0,.027),(5.287,.541,.087),.009)
            lettering("cream",p["title"].upper(),(0,.006,.078),4.212,.278,"Serif",.007)


def fittings(p):
    menus(p)
    for v in p["fixtures"]:
        key=v["asset"]
        if key=="joinery/roast_bar":
            bar(v)
            # Engraved concession plate on the reconditioned Broadleaf machine.
            with local(v["at"],ry(radians(v["yaw"]))),local((-.113,1.045,-.841),ry(pi/2)):
                box("cast",(0,.334,.293),(.898,.145,.014),.004)
                for side in SIDES:
                    rod("gilt",(.419*side,.334,.297),(.419*side,.334,.307),.011,10)
                lettering("cream",p["title"].split()[0].upper(),(0,.334,.302),.716,.078,"Serif",.002)
        elif key in RECIPES:
            with local(v["at"],ry(radians(v["yaw"]))):RECIPES[key](0)
    register(p,p["title"].split()[0].upper(),"TABLE   CHECK",str(100+p["seed"]%899),"wine")
    # Timber lintel and a fired enamel direction sign on the public side.
    o=next(o for o in p["openings"] if o["id"]=="swing")
    x,_,z=o["at"]
    group("Hall")
    box("walnut",(x,2.551,z+.106),(1.376,.283,.07),.007)
    box("cream",(x,2.552,z+.145),(.87,.218,.021),.006)
    lettering("cast","KITCHEN",(x,2.549,z+.161),.694,.098,"Sans",.003)
    # Opaque privacy rail carrying the closing-room hook strip.
    r=next(v for v in p["rooms"] if v["id"]=="wash")
    y=next(v["y"] for v in p["floors"] if v["id"]==r["floor"])
    l,b,u,a=r["rect"]
    group("Privacy")
    with local((l+.006,1.862+y,b+2.372),ry(pi/2)):
        box("walnut",(0,0,.061),(1.034,.131,.107),.006)
        for i in range(3):
            x=.369*(i-1)
            rod("gilt",(x,0,.111),(x,0,.131),.035,18)
            bend("gilt",[(x,0,.122),(x,0,.187),(x,.055,.187)],.013,.022)
        for side in SIDES:
            rod("steel",(side*.467,0,.106),(side*.467,0,.128),.012,8)


def build(p):
    decking(p)
    walls(p)
    frontage(p)
    for spec in p["aprons"]:
        apron(next(o for o in p["openings"] if o["id"]==spec["portal"]),spec)
    flat_roof(p)
    if p["fixtures"]:fittings(p)
