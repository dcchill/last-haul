"""Governor clinics. Precast reveals, covered transfer door and mobile ward furniture."""
from math import ceil,cos,pi,radians,sin
from city_build import (ANGLES, SIDES, X,Y,Z, beam,bend,box,group,lathe,lettering,
                        local,part,ring,rod,rx,ry,solid,stock)
from counter_sites_build import slab
from freight_depot_sites_build import cartons
from office_slab_sites_build import directory,wall
from site_flight_build import stairs


def trolley(observation):
    """Steel chassis, paired braked casters, backrest, half rails and end buffers."""
    group("Ward")
    box("cast",(0,.243,0),(.792,.076,1.883),.014)
    for s in SIDES:
        box("steel",(s*.372,.326,0),(.064,.134,1.671),.009)
        for t in SIDES:
            x,z=s*.395,.878*t
            with local((x,0,z),ry(.176*s+.156*t)):
                rod("steel",(0,.115,0),(0,.263,0),.032,14)
                for u in SIDES:
                    box("cast",(.051*u,.119,0),(.014,.114,.104),.005)
                    rod("mat",(.018*u,.076,0),(.046*u,.076,0),.076,22)
                    rod("steel",(0,.076,0),(.067*u,.076,0),.023,10)
                box("wine",(.039,.163,.086),(.072,.025,.119),.004,rx(.29))
            rod("cast",(x,.453,.756*t),(x,.672,.756*t),.024,14)
        beam("steel",(s*.315,.262,.623),(s*.315,.568,-.578),.054,.039,.006)
        beam("steel",(s*.319,.262,-.623),(s*.319,.568,.578),.056,.041,.006)
        rod("steel",(s*.277,.342,.354),(s*.277,.544,-.446),.036,12)
    box("steel",(0,.61,0),(.958,.098,2.017),.017)
    box("linen",(0,.729,.374),(.916,.151,1.264),.037)
    box("ghost" if observation else "cream",(0,.821,.516),(.932,.041,.987),.018)
    for j in range(2):
        box("linen",(0,.842,.075+j*.034),(.921,.019,.027),.007)
    tilt=.296 if observation else .186
    with local((0,.70,-.229),rx(tilt)):
        box("cast",(0,-.024,-.367),(.931,.062,.759),.009)
        box("linen",(0,.044,-.382),(.916,.151,.752),.038)
        box("cream",(0,.167,-.489),(.624,.131,.402),.059)
    for side in SIDES:
        x=.491*side
        bend("steel",[(x,.591,-.662),(x,.923,-.662),(x,.923,.448),(x,.591,.448)],.024,.087,16)
        rod("steel",(x,.796,-.654),(x,.796,.446),.013,14)
        for j in (-.64,.439):
            box("cast",(x,.634,j),(.084,.126,.091),.007)
            rod("gilt",(x,.631,j),(x+.043*side,.631,j),.021,8)
        z=side*1.042
        height=1.174 if side<0 else 1.048
        bend("steel",[(-.45,.514,z),(-.45,height,z),(.45,height,z),(.45,.514,z)],.025,.079,16)
        box("cream",(0,.763,z),(.886,.32,.052),.016)
        if side>0:
            box("steel",(0,.807,z+.028),(.241,.064,.012),.006)
            lettering("cast","GW  037" if observation else "OP  126",(0,.806,z+.036),.168,.035,"Sans",.002)


def signs(p):
    group("Wayfinding")
    entry=next(o for o in p["openings"] if o["id"]=="entry")
    wide=p["clinic"]["broad"]
    with local((entry["u"],0,0)):
        width=6.375 if wide else 4.697
        box("cast",(0,3.376,.999),(width,.189,2.116),.013,rx(.046))
        box("steel",(0,3.359,2.013),(width+.079,.478,.134),.009)
        box("pine",(0,3.363,2.082),(width-.114,.403,.031),.006)
        lettering("cream",p["title"].upper(),(0,3.367,2.101),width-1.34,.249,"Sans",.009)
        for s in SIDES:
            box("opal",(s*.5,3.204,1.854),(.87,.058,.194),.005,rx(.046))
            x=(width*.5-.371)*s
            box("cast",(x,3.821,.073),(.185,.359,.147),.009)
            rod("steel",(x,3.939,.066),(x,3.335,1.836),.018,14)
            for k in (3.722,3.926):
                rod("cast",(x,k,.128),(x,k,.174),.032,6)
        for i in range(8):
            box("steel",((i-3.5)*(width-.104)/8,3.473,1.018),(.044,.024,2.019),.003,rx(.046))
        if wide:
            with local((-1.133,1.406,.147)):
                box("cast",(0,0,-.082),(.281,.642,.182),.013)
                box("steel",(0,.013,.015),(.246,.586,.021),.007)
                box("wine",(0,.182,.032),(.205,.142,.013),.003)
                lettering("cream","RELIEF",(0,.18,.04),.166,.056,"Sans",.002)
                for j in range(4):
                    for i in (-1,0,1):
                        box("cast" if j+i!=2 else "pine",(.063*i,.042-.059*j,.034),(.054,.047,.022),.005)
                box("soot",(0,-.207,.041),(.19,.032,.021),.004)
                rod("steel",(0,.276,-.11),(0,1.963,-.11),.019,12)
    for o in p["openings"]:
        labels=dict(to_consult="CONSULT",to_exam="EXAM",to_linen="SUPPLY",to_care="OBSERVATION",
                    to_lifts="LIFTS",to_waiting="RECEPTION",triage="RECOVERY",wards="STAFF")
        if o["id"] not in labels:
            continue
        x,y,z=o["at"]
        with local((x,y+o["height"]+.287,z),ry(ANGLES[o["wall"]])):
            for side in SIDES:
                with local((0,0,.089*side),ry(0 if side>0 else pi)):
                    box("pine",(0,0,0),(1.244,.248,.046),.006)
                    lettering("cream",labels[o["id"]],(0,0,.026),.987,.116,"Sans",.008)
    o=next(o for o in p["openings"] if o["id"]=="lift_1")
    with local((o["at"][0]-o["width"]*.5-.331,1.24,o["at"][2]+.092)):
        box("steel",(0,0,0),(.169,.554,.058),.009)
        for s in SIDES:
            ring("cast",(0,.103*s,.032),Z,.052,.008)
            rod("gilt",(0,.103*s,.022),(0,.103*s,.047),.041,18)
            for a in SIDES:
                beam("soot",(.021*a,.092*s,.049),(0,.12*s,.049),.007,.005)


def roof(p,top):
    group("Roof")
    w,d=p["width"]/2,p["depth"]
    stock("roof",(0,top-.134,-d/2),(w*2-.164,.284,d-.184),collision="concrete")
    for s in SIDES:
        for x,z,l,b in ((0,-d/2+(d/2-.133)*s,w*2,.26),((w-.139)*s,-d/2,.263,d-.454)):
            box("granite",(x,top+.241,z),(l,.494,b))
            box("cast",(x,top+.501,z),(l+.057,.078,b+.067),.004)
    for i in range(1,ceil(d/2.133)):
        box("cast",(0,top+.011,-d*i/ceil(d/2.133)),(2*w-.543,.021,.033))
    a,b,c,e=p["clinic"]["tower"]
    with local(((a+c)/2,top,(b+e)/2)):
        box("stucco",(0,1.019,0),(c-a-1.077,2.038,e-b-.301),.003)
        for s in SIDES:
            z=((e-b)/2-.127)*s
            box("cast",(0,1.233,z),(c-a-1.169,1.309,.068))
            for i in range(11):
                box("steel",(0,.632+i*.119,z+.039*s),(c-a-1.434,.037,.132),.003,rx(.516*s))
            x=(c-a)*.216*s
            lathe("steel",(x,2.036,0),Y,[(0,.669),(.21,.652),(.224,.544),(.61,.531),(.662,.615),(.682,.615)],24)
            rod("cast",(x,2.709,0),(x,2.724,0),.51,22)
            for j in range(4):
                ring("steel",(x,2.744,0),Y,.195+.111*j,.017,26)
            for t in SIDES:
                box("steel",(x,2.75,0),(1.13,.036,.061),.005,ry(pi/4*t))


def build(p):
    w,d=p["width"]/2,p["depth"]
    low=max(p["clinic"]["grade"]["floor_clearance_m"])+.31
    group("Grade")
    stock("umber_stone",(0,-(low+.028)/2,-d/2),(2*w,low-.028,d),collision="concrete")
    stock("tile",(0,-.015,-d/2),(2*w,.031,d))
    a=p["aprons"][0]
    if "steps" in a:
        stairs(p["spawn"][0],a,low)
    else:
        slab(dict(p,counter=p["clinic"]),next(o for o in p["openings"] if o["id"]=="entry"))
    for v in p["walls"]:
        wall(p,v)
    for floor in p["floors"][1:]:
        y=floor["y"]
        group("Interiors")
        stock("plaster",(0,y-.153,-d/2),(2*w-.21,.306,d-.195),collision="concrete")
        group("Piers")
        for side in SIDES:
            for x,z,u,v in ((0,-d/2+side*d/2,2*w,.177),(w*side,-d/2,.18,d)):
                box("granite",(x,y-.096,z),(u,.293,v),.005)
                box("cast",(x,y+.057,z),(u+.013,.021,v+.014))
    top=sum(f["height"] for f in p["floors"])
    for s in SIDES:
        box("granite",(s*(w-.227),top*.5,.068),(.397,top,.174),.005)
        box("cast",(s*(w-.411),top/2,.159),(.024,top,.044),.003)
        for j in range(1,(6 if p["clinic"]["broad"] else 2)):
            x=(j/(6 if p["clinic"]["broad"] else 2)-.5)*(w*2-.6)
            if s<0:
                box("granite",(x,top/2+2.044,.088),(.317,top-4.088,.216),.004)
    roof(p,top)
    frontage(p,top)
    crash_rails(p)
    signs(p)
    t=next(f for f in p["fixtures"] if f["id"]=="directory")
    with local(t["at"],ry(radians(t["yaw"]))):
        directory()
    for f in p["joinery"]:
        with local(f["at"],ry(radians(f["yaw"]))):
            if f["id"].startswith("cartons"):
                cartons(9 if f["id"]=="cartons" else 11)
            elif f["id"] in ("drape","screen"):
                curtains(f["id"]=="screen",p["floors"][0]["clear"])
            elif f["id"] in ("journals","triage"):
                journals(f["id"]=="triage")
            elif f["id"]=="wc_cart":
                instrument_cart()
            else:
                trolley(f["id"].startswith("care"))
            solid(f["surface"],f["center"],f["size"])


def curtains(exam,clear):
    """Pleated cloth suspended from individual carriers on an overhead track."""
    group("Screens")
    box("cast",(0,2.381,0),(2.498,.076,.067),.004)
    for i in (-1,0,1):
        x=i*1.103
        rod("steel",(x,2.387,0),(x,clear,0),.018,14)
        rod("cast",(x,clear-.039,0),(x,clear,0),.071,16)
    for i in range(15):
        x=-1.237+i*2.474/14
        ring("steel",(x,2.306,0),Z,.041,.008,18)
        rod("cast",(x,2.237,0),(x,2.293,0),.008,10)
    cuts=(.168,.183,1.169,1.217,2.214,2.254)
    def point(t,h,dz):
        x=(t-.5)*2.474
        # Sharper at the carriers, deeper folds below the waist. Friction
        # bunches the bottom hem unevenly across the return.
        q=h/2.254
        phase=28*pi*t
        y=h-.024*(1+cos(phase))-.041*(1-q)**2*cos(x*5)
        z=(.052-.027*q)*sin(phase+.331*(1-q)*sin(9*x))+.009*sin(x*7)*(1-q)+dz
        return (x,y,z)
    for i,(y0,y1) in enumerate(zip(cuts,cuts[1:])):
        for s in SIDES:
            pts=[point(t/140,h,.003*s) for t in range(141) for h in (y0,y1)]
            faces=[(j,j+2,j+3,j+1)[::s] for j in range(0,280,2)]
            uv=[[(j//2*.019,h) for j,h in zip(f,[pts[idx][1] for idx in f])] for f in faces]
            part("pine" if i==2 else "linen" if exam else "ghost",pts,faces,uv)


def journals(triage):
    group("Reading")
    w,h,d=(2.022,.778,1.142) if triage else (1.612,.489,.856)
    for s in SIDES:
        for e in SIDES:
            x,z=s*(w*.5-.112),e*(d*.5-.112)
            rod("cast",(x,0,z),(x,h-.048,z),.044,18)
            rod("steel",(x,0,z),(x,.042,z),.051,18)
        box("walnut",(s*(w*.5-.114),h-.117,0),(.065,.133,d-.176),.005)
        box("walnut",(0,h-.117,s*(d*.5-.112)),(w-.205,.133,.066),.005)
    box("wood",(0,h-.031,0),(w,.062,d),.009)
    for i in range(3):
        x=(i-1)*w*.285
        with local((x,h,0),ry((.193,-.034,-.311)[i])):
            box("linen",(0,.009,.021),(.233,.018,.313),.003)
            box("wine" if i==2 else "pine",(0,.021,.021),(.241,.007,.316),.001)
            lettering("cream",("ADMIT","VISIT","INTAKE")[i] if triage else ("HOME","LIFE","AGE")[i],
                      (0,.026,-.061),.178,.036,"Serif",.001,rx(-pi/2))
            for j in range(4):
                box("cream",(-.035,.025,.015+j*.01),(.107,.001,.004))
            if triage:
                rod("ochre",(.151,.005,-.069),(.165,.005,.099),.005,6)


def instrument_cart():
    group("Ward")
    for s in SIDES:
        for e in SIDES:
            x,z=.821*s,.351*e
            rod("cast",(x,.129,z),(x,.978,z),.023,16)
            rod("steel",(x,.067,z),(x,.147,z),.039,14)
            rod("mat",(x-.034,.066,z),(x+.034,.066,z),.066,22)
        box("steel",(0,.524+.302*s,0),(1.804,.046,.843),.006)
        bend("steel",[(.824*s,.911,-.351),(.824*s,1.014,-.351),
            (.824*s,1.014,.351),(.824*s,.911,.351)],.022,.073)
    for i in range(4):
        box("linen",((i-1.5)*.419,.429,0),(.379,.363,.472),.005)
        box("mat",((i-1.5)*.419,.47,.239),(.296,.069,.013))
    for i in range(3):
        x=(i-1)*.55
        box("cream",(x,.861,0),(.473,.026,.654),.011)
        for s in SIDES:
            box("steel",(x+s*.231,.884,0),(.018,.052,.65),.006)
            box("steel",(x,.884,s*.322),(.463,.052,.018),.006)
            box("linen",(x+.021,.892,s*.134),(.332,.04,.243),.013,ry(.093*s))


def crash_rails(p):
    """Break the staff-side timber rails at the jambs and protect the wall
    below the metal bumper strip where casters wear the paint."""
    group("Rails")
    broad=p["clinic"]["broad"]
    gallery=next(r for r in p["rooms"] if r["id"]=="gallery")
    l,b,r,t=gallery["rect"]
    for wall in ("front","rear") if broad else ("west","east"):
        az=ANGLES[wall]
        # Local positive Z faces into the circulation space.
        px,pz,span={
            "front": ((l+r)*.5,b,r-l), "rear": ((l+r)*.5,t,r-l),
            "east": (l,(b+t)*.5,t-b), "west": (r,(b+t)*.5,t-b)
        }[wall]
        def param(x,z):
            return ((x-px)*cos(az)-(z-pz)*sin(az),(x-px)*sin(az)+(z-pz)*cos(az))
        clear=[]
        for o in p["openings"]:
            if "gallery" not in (o["a"],o["b"]) or o["kind"]=="window":
                continue
            x,_,z=o["at"]
            u,z=param(x,z)
            if abs(z)<.201:
                clear.append((u-o["width"]*.5-.205,u+o["width"]*.5+.205))
        clear.append((span/2-.178,span/2))
        with local((px,0,pz),ry(az)):
            a=-span/2+.178
            for end,nxt in sorted(clear):
                if end-a>.486:
                    width=end-a
                    x=(a+end)*.5
                    box("pine" if broad else "umber_stone",(x,.602,.018),(width,1.184,.035),.004)
                    box("steel",(x,.331,.042),(width,.155,.033),.005)
                    box("cast",(x,1.199,.025),(width,.047,.059),.005)
                    bend("walnut" if broad else "steel",
                         [(a,.921,.014),(a,.921,.124),(end,.921,.124),(end,.921,.014)],.031,.056)
                    n=ceil(width/1.42)
                    for i in range(n):
                        u=a+(i+.5)*width/n
                        box("steel",(u,.842,.056),(.055,.121,.061),.004)
                        rod("cast",(u,.832,.054),(u,.832,.124),.019,10)
                        rod("cast",(u,.815,.124),(u,.923,.124),.021,10)
                a=max(a,nxt)
        for i,o in enumerate(q for q in p["openings"] if "gallery" in (q["a"],q["b"]) and
                              q["kind"]!="window" and abs(param(q["at"][0],q["at"][2])[1])<.201):
            u,_=param(o["at"][0],o["at"][2])
            x=u+o["width"]/2+.452
            if x+.187>span/2:
                continue
            with local((px,0,pz),ry(az)):
                box("cast",(x,1.799,.029),(.341,.484,.057),.007)
                box("cream",(x,1.789,.058),(.315,.442,.019),.005)
                serial=(12 if wall in ("front","west") else 21)+i
                lettering("cast",str(serial),(x,1.874,.071),.227,.118,"Sans",.005)
                box("pine",(x,1.708,.074),(.214,.067,.016),.004)


def frontage(p,top):
    group("Piers")
    w,d=p["width"]*.5,p["depth"]
    wide=p["clinic"]["broad"]
    z=-d
    for s in SIDES:
        # Rear rain leaders follow the two outer stair jambs to low grade.
        x=(w-.389)*s
        low=-min(p["clinic"]["grade"]["floor_clearance_m"][-1],1.557)
        rod("cast",(x,low,z-.131),(x,top+.143,z-.131),.067,16)
        for f in p["floors"]:
            y=f["y"]+.324
            box("steel",(x,y,z-.083),(.141,.088,.19),.004)
            ring("cast",(x,y,z-.131),Y,.067,.015,16)
    for o in p["openings"]:
        if o["kind"]!="window" or o["floor"]!="street" or o["wall"]!="front":
            continue
        x,y,_=o["at"]
        span=o["width"]+.34
        box("pine" if wide else "cast",(x,y+o["height"]+.083,.166),(span,.143,.438),.005,rx(.064))
        for s in SIDES:
            box("granite",(x+s*(span/2-.069),y+o["height"]*.5,.069),(.148,o["height"]+.153,.183),.004)
    if wide:
        with local((w,0,-18.649),ry(pi/2)):
            group("Transfer")
            box("pine",(0,3.391,.842),(3.889,.128,1.783),.009,rx(.037))
            box("cast",(0,3.36,1.707),(3.919,.436,.097),.007)
            lettering("cream","TRANSFER",(0,3.372,1.763),2.482,.237,"Sans",.011)
            box("opal",(0,3.251,.463),(1.264,.154,.361),.008)
            stock("umber_stone",(0,-.462,.64),(3.409,.874,1.246),collision="concrete")
            stock("granite",(0,-.04,.667),(3.441,.081,1.346),.004,collision="concrete")
            for s in SIDES:
                beam("steel",(s*1.614,3.324,1.632),(s*1.614,3.875,.017),.058,.045)
                box("mat",(s*1.334,-.247,1.349),(.253,.442,.164),.016)
                for x in (-.075,.075):
                    rod("cast",(s*1.334+x,-.251,1.39),(s*1.334+x,-.251,1.457),.021,6)
                bend("steel",[(s*1.56,0,.103),(s*1.56,1.073,.103),
                     (s*1.56,1.073,1.171),(s*1.56,0,1.171)],.031,.061)
            lock=(0,1.051,.024)
            box("pine",lock,(2.566,.143,.099),.004)
            for a in SIDES:
                box("steel",(a*1.232,1.052,.027),(.121,.219,.123),.004)
    else:
        # The rear stair and paired lift bank have their own exhaust hood.
        for j in range(2):
            x=(j-.5)*3.151
            box("cast",(x,1.513,z-.064),(2.124,1.038,.144),.005)
            for k in range(11):
                box("steel",(x,1.109+.082*k,z-.151),(1.986,.031,.119),.003,rx(-.39))
        for j in range(3):
            box("umber_stone",((j-1)*3.06,top/2,z-.031),(.211,top,.099))

