"""Enclosed retail and the stair to the owner's rooms. All axes refer to the plan."""
from math import cos, sin, pi, radians
from city_build import (X,Y,Z,local,ry,rx,rz,stock,box,beam,bend,rod,ring,lathe,
                        group,lettering,apron,flat_roof,section,f,SIDES)
from lunch_sites_build import walls, sealed_steps
from lunch_build import stair, glass
from shop_flat_build import shower
from lunch_furnish_build import wc
from trade_interiors import register,wash_stand,ticket
from flats_build import shade,washer


COLOR={"chemist":"pine","stationer":"wine","lamps":"cast","tailor":"umber"}


def floorwork(p):
    w,d=p["width"]/2,p["depth"]
    s=p["service"]
    height=s["foundation"]
    group("Shell")
    stock("brick",(0,-height*.5,-d/2),(w*2,height,d),collision="concrete")
    group("Interiors")
    stock("tile" if s["trade"]=="chemist" else "wood",(0,-.002,-d/2),(w*2,.012,d))
    for level in p["floors"]:
        h=level["y"]+level["height"]
        runs=[(-w+.069,w-.069,-d+.054,-.054)]
        if p["fixtures"] and level["id"]=="street":
            stair(dict(stairs=p["stairs"][:1],floors=p["floors"][:2]))
            l,b,u,a=p["stairs"][0]["rect"]
            runs=[(-w+.069,w-.069,-d+.054,b)]
            runs.append((-w+.069,l,b,-.054) if l>0 else (u,w-.069,b,-.054))
            group("Stairs")
            box("walnut",((l+u)/2,h-.155,b-.067),(u-l+.109,.317,.137),.004)
            box("walnut",(l if l>0 else u,h-.15,b*.5),(.099,.33,-b),.007)
        for l,u,b,a in runs:
            group("Shell")
            stock("plaster",((l+u)*.5,h-.156,(a+b)*.5),(u-l,.288,a-b),collision="concrete")
            stock("wood",((l+u)*.5,h-.006,(a+b)*.5),(u-l,.012,a-b))
            if level["id"]!="attic":
                group("Ceiling")
                for j in range(1,int((a-b)/1.782)+1):
                    box("cream",((l+u)/2,h-.322,b+1.782*j),(u-l,.047,.083),.005)
    if p["fixtures"]:
        # A folded ladder sits above the closed panel in the landing ceiling.
        l,b,u,a=p["stairs"][1]["rect"]
        y=p["floors"][2]["y"]-.314
        x,z=(l+u)*.5,(a+b)*.5
        group("Hatch")
        box("walnut",(x,y-.041,z),(u-l,.105,a-b),.009)
        box("pine",(x,y-.092,z),(u-l-.111,.043,a-b-.111),.005)
        for i in SIDES:
            box("steel",(x+i*.316,y-.131,z-.503),(.064,.043,.181),.005)
            rod("cast",(x+i*.316-.047,y-.157,z-.549),(x+i*.316+.047,y-.157,z-.549),.019,10)
        rod("gilt",(x,y-.096,z+.331),(x,y-.222,z+.331),.013)
        ring("gilt",(x,y-.261,z+.331),Z,.048,.008)
        # The landing lamp is wall-mounted, outside the ladder's swing.
        j=s["side"]
        with local((j*(w-.3),s["rise"]+2.21,-9.167),ry(-j*pi/2)):
            box("walnut",(0,.078,.022),(.148,.277,.055),.011)
            bend("gilt",[(0,.154,.036),(0,.154,.184),(0,.1,.184)],.016,.052)
            lathe("opal",(0,0,.184),Y,[(-.076,.025),(-.055,.081),(.013,.104),
                  (.093,.051),(.117,.033)],24)
            ring("gilt",(0,.106,.184),Y,.045,.009)
        l,b,u,a=next(v["rect"] for v in p["rooms"] if v["id"]=="bath")
        group("Interiors")
        stock("tile",((l+u)/2,s["rise"]+.001,(a+b)/2),(u-l,.007,a-b))


def exhibit(p,o):
    x,y,w=o["u"],o["at"][1],o["width"]
    trade=p["service"]["trade"]
    sealed=not p["fixtures"]
    group("Showroom")
    depth=.971 if sealed else .176
    box("walnut",(x,y-.019,-.211-depth/2),(w+.059,.081,depth+.061),.007)
    if o["id"]=="stair_display":return
    if sealed:
        box("umber",(x,y+1.13,-1.238),(w+.056,2.43,.074))
        for side in SIDES:
            box("walnut",(x+side*(w/2-.026),y+1.119,-.733),(.058,2.262,1.082))
        box("cast",(x,y+2.039,-.641),(w-.086,.086,.872),.011)
        box("opal",(x,y+1.985,-.448),(w*.488,.043,.067),.007)
    if trade=="chemist":
        n=max(2,int(w/.221))
        for j in range(n):
            with local((x+w*((j+.5)/n-.5),y+.0215,-.311)):
                h=.31+.068*sin(j*8.74)
                lathe("umber",(0,0,0),Y,[(0,.068),(.016,.076),(h-.091,.076),(h-.067,.062),
                       (h-.053,.037),(h,.037)],26)
                lathe("cream",(0,h*.184,0),Y,[(0,.0764),(.116,.0764)],26)
                lathe("gilt",(0,h,0),Y,[(-.026,.043),(.012,.041),(.046,.026),(.056,.006)],20)
                for i in SIDES:ring("pine",(0,h*.184+.058+i*.046,0),Y,.077,.002)
                lettering("wine",str(43+j),(0,h*.184+.062,.078),.041,.031,"Serif",.001)
    elif trade=="stationer":
        count=int(w/.241)
        for i in range(count):
            u=x+w*((i+.5)/count-.5)
            with local((u,y+.0215,-.31),ry(.036*sin(i*7))):
                height=.248+.071*cos(i*4.85)
                box("linen",(0,height/2,0),(.187,height,.118),.004)
                for side in SIDES:box("wine",(side*.094,height/2,0),(.009,height+.014,.129),.002)
                box("pine",(0,height*.54,.062),(.195,.069,.009),.002)
                lettering("cream","NOTES",(0,height*.54,.069),.118,.026,"Serif",.001)
    elif trade=="lamps":
        with local((x,y+.0215,-.728)):
            rise=.984+.235*cos(3*x)
            radius=min(w*.35,.358)
            mat="terra" if x<-.8 else "pine"
            lathe("gilt",(0,0,0),Y,[(0,.164),(.036,.167),(.061,.126),(.084,.078)],26)
            lathe(mat,(0,.074,0),Y,[(0,.126),(.042,.143),(.183,.178),(.33,.164),(.41,.097),
                           (.489,.062),(.515,.073),(.55,.067)],28)
            for h,r in ((.092,.136),(.286,.177),(.592,.075)):
                ring("gilt",(0,h,0),Y,r,.006)
            rod("gilt",(0,.564,0),(0,rise+.364,0),.022)
            with local((0,rise,0)):
                shade("linen" if x>0 else "awning",radius,.324)
                lathe("gilt",(0,.334,0),Y,[(0,.026),(.022,.037),(.053,.024),(.082,.008)],19)
            for i in range(9):
                drop=rise-.043*(i+1)
                rod("gilt",(.103,drop,0),(.103,drop+.012,0),.008)
            bend("gilt",[(0,rise+.046,0),(.103,rise+.049,0),(.103,rise-.437,0)],.005,.023)
            lathe("gilt",(.103,rise-.458,0),Y,[(0,.008),(.014,.017),(.043,.009)])
    elif w>=1.053:
        with local((x,y+.0215,-.671)):washer(1)
    else:
        from tailor_build import display
        with local((x,y+.0215,-.67)):display(p["title"].split()[0].upper())


def bay(o,p,index):
    x,y,w,h=o["u"],o["at"][1],o["width"],o["height"]
    paint=COLOR[p["service"]["trade"]]
    glass(x,y,w,h,.3)
    group("Showroom")
    for side in SIDES:
        u=x+side*(w*.5-.04)
        box(paint,(u,y+h*.5,-.134),(.082,h,.333),.006)
        box("gilt",(u,y+h*.5,.039),(.019,h,.018),.003)
        box("cast",(x,y+h*.5+side*h*.5,-.126),(w+.085,.077,.32),.005)
    box("walnut",(x,y+h-.43,-.117),(w,.093,.298),.004)
    box("granite",(x,y-.033,.059),(w+.144,.083,.275),.006,rx(.043))
    box(paint,(x,y*.5,.04),(w+.053,y,.095),.005)
    box("umber",(x,.282,.097),(w-.066,.417,.047),.005)
    box(paint,(x,.284,.123),(w-.135,.347,.031),.005)
    n=max(1,round(w/.417))
    for j in range(n):
        u=x+((j+.5)/n-.5)*(w-.137)
        for sign in SIDES:
            rod("gilt",(u,y+h-.382,-.091),(u+(w-.137)*.5*sign/n,y+h-.227,-.091),.009,8)
            rod("gilt",(u+(w-.137)*.5*sign/n,y+h-.227,-.091),(u,y+h-.043,-.091),.009,8)
    exhibit(p,o)


def front(p):
    s=p["service"]
    w,h=p["width"]*.5,s["rise"]
    shop=s["trade"]
    paint=COLOR[shop]
    h2=h+3.376
    top=h2+3.213
    x=s["entry"]
    group("Fascia")
    cuts=sorted((o for o in p["openings"] if o["run"]=="street_front"),key=lambda o:o["u"])
    spans=[(-w,cuts[0]["u"]-cuts[0]["width"]/2)]
    for i,o in enumerate(cuts):
        spans.append((o["u"]+o["width"]/2,cuts[i+1]["u"]-cuts[i+1]["width"]/2 if i<len(cuts)-1 else w))
        if o["state"]=="sealed":sealed_steps(p,dict(o,id="flat") if o["id"]=="tenant" else o)
    group("Fascia")
    for a,b in spans:
        x0=(a+b)*.5
        k=min(.265,b-a-.017)
        box("granite",(x0,(.617-s["foundation"])*.5,.076),(k,.617+s["foundation"],.227),.008)
        box(paint,(x0,(h-.147)/2,.076),(k*.814,h-1.331,.204),.008)
        for j in (-1,0,1):
            box("cast",(x0+j*k*.231,h*.465,.187),(k*.115,h-1.72,.022),.003)
        for y in (.611,.683,h-.971,h-.774):
            box("cream",(x0,y,.084),(k+.01,.063,.249),.005)
    light=2.704
    box("cast",(x,light,.032),(.131,.244,.085),.008)
    bend("gilt",[(x,light,.06),(x,light,.422),(x,light-.072,.422)],.018,.043)
    lathe(paint,(x,light-.041,.422),Y,[(0,.022),(-.061,.053),(-.112,.13),(-.147,.126),(-.146,.117)],20,False)
    rod("opal",(x,light-.142,.422),(x,light-.188,.422),.095,18)
    box(paint,(0,h-.438,.172),(2*w-.04,.727,.364),.012)
    for side in SIDES:
        box("cast",(0,h-.438+side*.351,.159),(2*w-.008,.054,.439),.005)
        box("gilt",(0,h-.438+side*.29,.358),(2*w-.208,.021,.02),.003)
        rod("gilt",(side*(w-.179),h-.438,.347),(side*(w-.179),h-.438,.383),.034,10)
    lettering("cream",p["title"].upper(),(0,h-.417,.364),min(2*w*.827,.429*len(p["title"])),.371,"Serif",.01)
    # A timber head carries the iron window hoods. A blind medallion picks out
    # the stair with no projecting opening over the headwell.
    if p["fixtures"]:
        x=next(o["u"] for o in cuts if o["id"]=="stair_display")
        with local((x,h+1.571,.018)):
            box("umber_stone",(0,0,.019),(1.083,1.682,.098),.008)
            lathe(paint,(0,0,.041),Z,[(0,.464),(.051,.476),(.079,.448),(.082,.004)],32)
            ring("gilt",(0,0,.127),Z,.391,.017,36)
            lettering("cream",p["title"][0],(0,0,.132),.333,.446,"Serif",.012)
    group("Cornice")
    for y,m,dy,depth in ((h2-.083,"granite",.129,.126),(h2+.039,"redstone",.107,.091),
                        (top-.184,"granite",.137,.173),(top+.018,paint,.295,.197),
                        (top+.194,"cream",.069,.248),(top+.287,paint,.128,.343),
                        (top+.391,"granite",.086,.414),(top+.463,paint,.089,.441)):
        box(m,(0,y,depth*.5),(2*w-.027,dy,depth),.006)
    for j in range(s["bays"]+1):
        u=(j/s["bays"]-.5)*(w*2-.388)
        box(paint,(u,top-.04,.112),(.224,.904,.247),.009)
        for sign in SIDES:
            box("cream",(u+sign*.071,top-.161,.241),(.034,.472,.038),.004)
        for dy,depth in ((-.481,.141),(-.416,.17),(.104,.202),(.183,.247)):
            box(paint,(u,top+dy,depth*.5+.1),(.278,.076,depth),.005)
        beam(paint,(u,top-.297,.236),(u,top+.347,.389),.076,.069,.006)
        rod("gilt",(u,top-.36,.238),(u,top-.36,.274),.033,10)
    for i in range(int(w*7.15)):
        x=(2*(i+.5)/int(w*7.15)-1)*(w-.093)
        box("cream",(x,top+.112,.206),(.065,.144,.116),.004)
    if shop in ("chemist","lamps"):
        outline=[(.947*cos(i*pi/32),.483*sin(i*pi/32)) for i in range(33)]
        section(paint,outline,(0,top+.429,.177),.189)
        f.sweep("gilt",[(x,y+top+.429,.278) for x,y in outline],.019,9)
        for i in range(11):
            a=pi*(i+1)/12
            rod("cream",(.126*cos(a),top+.429+.102*sin(a),.277),
                (.871*cos(a),top+.429+.423*sin(a),.277),.014,8)


def stacks():
    # Laid and rag papers, interleaved garnet boards and a brass edge ruler.
    for i in range(4):
        x=-.468+i*.299
        for j in range(3+i%3):
            with local((x+.003*j,j*.041,.215),ry(.043*sin(i+1.334*j))):
                box("linen",(0,.022,0),(.255,.038,.267),.003)
                box("wine",(0,.001,0),(.259,.002,.269),.001)
                box("cream",(0,.022,.132),(.068,.041,.014),.002)
                box("cream",(0,.041,0),(.068,.002,.263))
                box("pine",(0,.022,.141),(.031,.013,.004))
    box("gilt",(0,.006,.377),(1.225,.011,.042),.002)
    for i in range(58):
        box("cast",((i-28)*.021,.012,.371),(.001,.002,.021 if i%5==0 else .011))


def interiors(p):
    s=p["service"]
    register(p,p["title"].split()[0].upper(),"COLLECTION",str(111+p["seed"]%777))
    for item in p["fixtures"]:
        with local(item["at"],ry(radians(item["yaw"]))):
            if item["id"].startswith("paper_"):
                group("Bindery")
                with local((0,.896,0)):stacks()
                box("walnut",(0,1.953,-.014),(1.679,.295,.112),.006)
                word="STATIONERY" if item["id"]=="paper_0" else "FINE   PAPER"
                lettering("cream",word,(0,1.959,.046),1.198,.143,"Serif",.006)
            if item["asset"].startswith("joinery/"):
                {"joinery/wc":wc,"joinery/basin":wash_stand,"joinery/shower":shower}[item["asset"]](int(s["side"]==1))
    group("Interiors")
    for key,text in (("orders","PRESCRIPTIONS" if s["trade"]=="chemist" else "COLLECTION"),
                     ("stock","STAFF   ONLY"),("vestibule","RESIDENCE")):
        o=next(o for o in p["openings"] if o["id"]==key)
        x,_,z=o["at"]
        with local((x,2.648,z),ry(-s["side"]*pi/2 if key=="vestibule" else 0)):
            box("walnut",(0,0,.092),(1.315,.326,.105),.006)
            box("cream",(0,0,.148),(1.206,.226,.015),.003)
            lettering("cast",text,(0,0,.163),1.058,.127,"Serif",.005)


def build(p):
    floorwork(p)
    walls(p,bay)
    front(p)
    for spec in p["aprons"]:
        apron(next(o for o in p["openings"] if o["id"]==spec["portal"]),spec)
    flat_roof(p)
    if p["fixtures"]:interiors(p)
