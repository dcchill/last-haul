"""North 19th rehearsal hall. The west doors sit a full loading height above Franklin."""
from math import atan2, cos, hypot, pi, radians, sin
from city_build import (Y, Z, SIDES, apron, beam, bend, box, group, lathe, lettering,
                        local, part, ring, rod, rx, ry, rz, section, solid, stock)
from lunch_build import elevation, stair
from neighborhood_hall_build import clapboards, floor, pediment
from neighborhood_hall_furnish_build import joinery


def cabinet(text,base,width,height,field="pine",face="cream"):
    with local(base):
        box("walnut",(0,0,0),(width+.089,height+.094,.091),.009)
        box(field,(0,0,.044),(width,height,.039),.005)
        for s in SIDES:
            box("gilt",(0,s*(height/2-.03),.064),(width-.075,.009,.003),.0008)
            for t in SIDES:
                x,y=s*(width/2-.057),t*(height/2-.058)
                rod("steel",(x,y,.062),(x,y,.071),.012,8)
        lettering(face,text,(0,.002,.065),width-.221,height*.431,"Serif",.002)


def shade(width,y,depth):
    # Brackets carry a zinc drip with a bead, lamps and copper straps below.
    pitch=rx(.13)
    run=hypot(depth,depth*.13)
    stock("roof",(0,y-depth*.065,depth*.5),(width,.096,run),.005,pitch,"metal")
    for i in range(7):
        u=width*(i-3)*.154
        beam("steel",(u,y+.061,0),(u,y+.061-depth*.13,depth),.021,.028,.002)
    for x in SIDES:
        u=x*(width/2-.172)
        box("wine",(u,y-.494,.092),(.121,.866,.125),.007)
        beam("walnut",(u,y-.063,.134),(u,y-depth*.13-.071,depth-.086),.113,.107,.005)
        beam("wine",(u,y-.864,.035),(u,y-depth*.13-.075,depth-.246),.079,.091,.005)
        ring("gilt",(u,y-.361,.286),(1,0,0),.138,.017,20)
        rod("gilt",(u,y-.212,.286),(u,y-.096,.286),.018,9)
        rod("gilt",(u,y-.472,.378),(u,y-.751,.378),.017,9)
        for a in (.231,.752):
            rod("gilt",(u,y-a,.14),(u,y-a,.179),.022,8)
    box("wine",(0,y-depth*.13-.063,depth-.036),(width,.128,.105),.006)
    box("gilt",(0,y-depth*.13-.106,depth+.019),(width,.023,.009),.002)
    box("cast",(0,y-.094,.684),(.532,.086,.208),.008)
    box("opal",(0,y-.165,.684),(.491,.084,.184),.011)


def trim(p,high,top):
    w,d=p["width"]/2,p["depth"]
    group("Casing")
    for y in (high,top):
        box("cream",(0,y-.08,.068),(2*w,.163,.129),.005)
        box("cream",(-w-.061,y-.08,-d/2),(.142,.163,d),.005)
        for j in range(8):
            z=-.841-2.346*j
            box("cast",(w+.018,y-.36,z),(.042,.318,.191),.005)
            rod("steel",(w+.034,y-.36,z),(w+.061,y-.36,z),.036,6)
            x=-w+.837+j*2.268
            box("cast",(x,y-.302,-d-.018),(.266,.266,.039),.005,rz(pi/4))
            rod("steel",(x,y-.302,-d-.031),(x,y-.302,-d-.066),.042,6)
    for x in (-w+.051,1.098,8.629):
        box("cream",(x,top/2,.081),(.141,top,.133),.005)
    for z in (-.137,-d+.181):
        box("cream",(-w-.063,top/2,z),(.15,top,.375),.005)
    with local((7.75207,0,0)):
        shade(2.079,3.097,1.737)
        cabinet("TICKETS",(0,2.768,1.783),1.978,.297,"wine")
        # Open frame retained on the windward side of the replaced doors.
        for s in SIDES:
            x=.676*s
            box("wine",(x,1.27,.082),(.177,2.542,.153),.006)
            box("walnut",(x,.197,.116),(.201,.363,.173),.007)
            box("gilt",(x,2.406,.151),(.151,.041,.079),.003)
            bend("gilt",[(x,.774,.149),(x,.774,.254),(x,1.445,.254),(x,1.445,.149)],.019,.048,12)
    cabinet("NORTH 19TH MUSIC SOCIETY",(-2.974,high-.186,.139),7.911,.593)
    for x in (-w+.473,1.098):
        bend("pine",[(x,top+.051,.173),(x,top-.241,.173),(x,top-.356,.131),
                     (x,-.271,.131),(x,-.387,.289),(x,-.387,.43)],.048,.113,12)
        for j in range(6):
            ring("cast",(x,.528+1.359*j,.131),Y,.052,.01,14)
    group("Grade")
    for z in (-5.628,-8.962,-12.289):
        box("granite",(-w-.031,-.442,z),(.091,.479,.989),.009)
        box("cast",(-w-.082,-.442,z),(.038,.364,.883),.005)
        for j in range(6):
            box("steel",(-w-.1,-.579+j*.055,z),(.046,.018,.814),.003,rz(.293))
    for run in p["aprons"]:
        apron(next(o for o in p["openings"] if o["id"]==run["portal"]),run)
    # The front trim stops at the two jambs. The music society has no stair on this face.
    for l,r in [(-w,7.008),(8.493,w)]:
        box("cream",((l+r)/2,.018,.053),(r-l,.147,.146),.005)


def load_in(p):
    with local((-p["width"]/2,0,-16.38),ry(-pi/2)):
        group("Dock")
        cabinet("INSTRUMENTS",(0,2.457,.101),1.53,.245,"wine")
        shade(2.534,3.142,1.881)
        for s in SIDES:
            box("wine",(.897*s,1.269,.052),(.167,2.553,.113),.005)
            box("cast",(.934*s,.872,.087),(.101,1.233,.037),.004)
        for i in range(3):
            for s in SIDES:
                u=.788*s
                box("cast",(u,.271+i*.747,-.053),(.252,.054,.038),.004)
                rod("gilt",(u,.271+i*.747,-.034),(u,.271+i*.747,-.019),.014,8)
        for x in SIDES:
            rod("cast",(.986*x,.711,.089),(.986*x,1.19,.089),.046,14)
            bend("steel",[(.986*x,.802,.017),(.986*x,.802,.139),
                          (.986*x,1.099,.139),(.986*x,1.099,.017)],.021,.057,10)
        stock("brick",(0,-.958,.893),(2.277,1.687,1.786),collision="concrete")
        stock("granite",(0,-.067,.941),(2.376,.134,1.882),.007,collision="concrete")
        # Franklin falls 81 mm across the toe. The tenth tread meets the crossfall.
        run,drop,count=2.913,1.669,10
        depth,step=run/count,drop/count
        for i in range(count):
            z=1.882+(i+.5)*depth
            level=-step*(i+1)
            stock("granite",(0,level-.096,z),(2.274,.192,depth+.042),.006)
            box("cast",(0,level+.002,z+.074),(2.124,.005,.032),.001)
        angle=rx(atan2(drop,run))
        solid("concrete",(0,-drop/2-.117,1.882+run/2),(2.237,.239,hypot(run,drop)),angle)
        for s in SIDES:
            x=1.067*s
            section("brick",[(0,-1.843),(run,-1.843),(run,-drop-.021),(0,-.026)],
                    (x,0,1.882),.151,ry(-pi/2))
            beam("granite",(x,.022,1.882),(x,-drop+.022,1.882+run),.181,.137,.006)
            for z,y in ((.146,0),(1.755,0),(3.338,-drop/2),(4.797,-drop)):
                rod("pine",(x,y,z),(x,y+1.081,z),.038,14)
                lathe("cast",(x,y,z),Y,[(0,.11),(.045,.11),(.063,.074),(.158,.059),(.17,.038)],16)
                for i in SIDES:
                    rod("steel",(x+.079*i,y+.042,z),(x+.079*i,y+.052,z),.013,6)
            for h in (.51,1.06):
                bend("pine",[(x,h,.143),(x,h,1.882),(x,h-drop,4.796),(x,h-drop,4.844)],.029,.049)
            solid("metal",(x,.512,.941),(.074,1.024,1.882))
            solid("metal",(x,-drop/2+.483,3.338),(.082,1.101,hypot(drop,run)),angle)


def covers(p,h):
    # The fire wall ends the shallow east roof. Its upper edge laps into the taller gable.
    w,d=p["width"]/2,p["depth"]
    low,high,ridge,east=-w-.124,1.733,-3.469,w-.134
    start,end=.223,-d-.079
    group("Roof")
    for z in (.004,-d+.015):
        section("cream",[(low,0),(high,0),(ridge,2.356)],(0,h,z),.143)
        section("brick",[(high,0),(east,0),(high,1.698)],(0,h,z),.139)
    for a,b,ra,rb in ((low,ridge,0,2.356),(ridge,high,2.356,0),(high,east,1.698,0)):
        length=hypot(b-a,rb-ra)
        stock("roof",((a+b)/2,h+(ra+rb)/2,(start+end)/2),
              (length,.121,start-end),.004,rz(atan2(rb-ra,b-a)),"metal")
        for i in range(35):
            z=start-.133-i*.531
            beam("steel",(a,h+ra+.079,z),(b,h+rb+.079,z),.026,.054,.004)
    rod("pine",(ridge,h+2.444,start),(ridge,h+2.444,end),.102,18)
    stock("brick",(high,h+.875,-d/2),(.193,1.786,d))
    stock("brick",(w-.092,h+.319,-d/2),(.184,.656,d))
    for x,y in ((high,1.771),(w-.092,.661)):
        box("granite",(x,h+y+.039,-d/2),(.265,.107,d+.061),.007)
    for x in (low+.015,east-.159):
        rod("cast",(x,h-.014,start),(x,h-.014,end),.079,16)
    for j in range(95):
        box("cream",(-w-.076,h-.188,-.049-j*.192),(.138,.138,.062),.004)
    pediment((low+high)/2,h+.049,.228,high-low,2.348)
    # Return the pediment into the standing seam rake beneath it.
    section("cream",[(low,.014),(high,.014),(ridge,2.351)],(0,h,.146),.163)
    for s in SIDES:
        beam("cream",(ridge+5.31*s,h+.028,.129),(ridge,h+2.405,.129),.298,.102,.003)
    stock("brick",(5.133,h+1.154,-13.267),(.769,2.312,.868),.005)
    for i,k in enumerate((.815,.847,.892)):
        box("granite",(5.133,h+2.328+i*.084,-13.267),(k,.098,k+.081),.008)
    for s in SIDES:
        lathe("redstone",(5.133+.192*s,h+2.518,-13.267),Y,
              [(0,.148),(.171,.136),(.327,.145),(.391,.162),(.402,.11),(.066,.104)],18,False)
        rod("soot",(5.133+.192*s,h+2.519,-13.267),(5.133+.192*s,h+2.708,-13.267),.106,16)


def rostrum():
    box("walnut",(0,.052,0),(.769,.104,.557),.014)
    for s in SIDES:
        box("umber",(.318*s,.566,0),(.052,.979,.434),.007)
        box("walnut",(0,.109,.215*s),(.728,.067,.056),.006)
    box("wine",(0,.569,-.194),(.598,.967,.041),.007)
    for y in (.538,.943):
        box("wood",(0,y,.014),(.619,.04,.398),.006)
    for i in range(2):
        box("pine",(-.047,.583+i*.048,.034),(.376,.046,.271),.004,ry(.104*i))
    with local((0,1.097,0),rx(-.238)):
        box("walnut",(0,0,0),(.785,.063,.562),.009)
        box("gilt",(0,.045,.256),(.762,.047,.013),.002)
        box("linen",(0,.035,.059),(.356,.008,.31),.003)
        with local((0,.04,.059),rx(-pi/2)):
            lettering("cast","AUDITIONS",(0,.084,.003),.257,.043,"Serif",.001)
            for i in range(4):
                box("pine",(0,.021-i*.038,.003),(.269,.003,.002))
        rod("cream",(-.317,.038,-.179),(.21,.038,-.192),.007,10)
        rod("walnut",(.136,.044,-.188),(.254,.044,-.193),.014,12)


def stand(index):
    # Three hinged stays carry a telescopic stem, pivot and rolled steel rack.
    for j in range(3):
        with local((0,0,0),ry(j*2*pi/3+.074*index)):
            beam("cast",(0,.209,0),(0,.033,.241),.026,.028,.004)
            beam("steel",(0,.089,0),(0,.093,.163),.014,.011,.002)
            rod("soot",(0,.016,.235),(0,.049,.235),.022,12)
            rod("gilt",(-.022,.206,0),(.022,.206,0),.009,8)
    lathe("cast",(0,0,0),Y,[(.067,.029),(.246,.028),(.255,.019),(.677,.018),(.684,.026),(.731,.026)],16)
    rod("steel",(0,.728,0),(0,1.051,0),.013,14)
    for y in (.709,1.04):
        rod("gilt",(0,y,0),(.059,y,0),.009,10)
        rod("soot",(.052,y-.024,0),(.052,y+.024,0),.014,10)
    with local((0,1.056,.023),rx(-.351-.048*index)):
        box("cast",(0,0,-.008),(.552,.361,.021),.007)
        box("pine",(0,0,.004),(.539,.349,.006),.003)
        for i in range(3):
            box("steel",((i-1)*.191,0,-.028),(.021,.302,.022),.004)
        box("cast",(0,-.171,.054),(.574,.019,.123),.006)
        rod("steel",(-.283,-.159,.109),(.283,-.159,.109),.007,8)
        for i in range(4):
            x=i*.154-.232
            rod("gilt",(x,-.143,.011),(x,-.143,-.02),.008,9)
        if index==1:
            box("wine",(0,-.025,.017),(.398,.274,.017),.004)
            box("cream",(0,.034,.028),(.296,.071,.004),.001)
            lettering("cast","SECTION B",(0,.034,.031),.239,.041,"Serif",.001)
            for s in SIDES:
                bend("gilt",[(.226*s,-.148,.05),(.226*s,-.068,.042),
                     (.177*s,-.061,.03),(.161*s,.047,.031)],.004,.015,8)


def treatment():
    # Herringbone acoustic panels sit in a timber rail with blank reveals above the instruments.
    group("HallJoinery")
    with local((-3.234,0,-14.71)):
        for x in (-1.472,0,1.472):
            box("walnut",(x,1.409,.048),(1.419,2.139,.096),.008)
            for side in SIDES:
                box("gilt",(x+.662*side,1.409,.101),(.023,2.022,.019),.003)
                for i in range(9):
                    y=.537+i*.212
                    box("pine" if i%3 else "wine",(x+.303*side,y,.112),
                        (.627,.189,.052),.005,rz(.164*side))
        for y in (.276,2.518):
            box("umber",(0,y,.056),(4.512,.125,.131),.007)
        for s in SIDES:
            with local((s*2.401,0,0)):
                # Deep, irregular folds run through a fabric return to a gathered brass rail.
                rod("gilt",(-.497,6.364,.217),(.497,6.364,.217),.029,14)
                for f in SIDES:
                    rod("cast",(.386*f,6.364,0),(.386*f,6.364,.225),.019,10)
                    ring("gilt",(.426*f,6.364,.222),(1,0,0),.063,.024,14)
                for i in range(9):
                    x=.089*(i-4)
                    ring("gilt",(x,6.364,.217),(1,0,0),.044,.009,12)
                n=57
                levels=[.309,.443,.497,.51,.526,1.2,2.2,3.2,4.2,5.2,6.337]
                for j,(a,b) in enumerate(zip(levels,levels[1:])):
                    m={1:"ochre",3:"gilt"}.get(j,"wine")
                    pts=[]
                    for y in (a,b):
                        q=y/6.337
                        for i in range(n):
                            t=i/(n-1)
                            x=(t-.5)*(.873-.134*q)+s*.052*sin(q*pi)
                            z=.212+sin(t*50.265+.061*q)*(.074-.029*q)
                            pts.append((x,y+.018*sin(21*t)*(1-q),z))
                    faces=[(i,i+1,i+1+n,i+n) for i in range(n-1)]
                    part(m,pts,faces)
                    part(m,[(x,y,z-.004) for x,y,z in pts],[tuple(reversed(face)) for face in faces])
        # A suspended fan of return boards eases the high wall into the rafters.
        for i in range(17):
            x=(i-8)*.223
            h=1.127+.763*cos(x*1.648)
            box("walnut",(x,4.229+h/2,.058),(.162,h,.107),.006)
            for side in SIDES:
                rod("gilt",(x,4.229+h/2+side*(h/2-.096),.101),
                    (x,4.229+h/2+side*(h/2-.096),.126),.016,8)
        for x in (-1.023,1.023):
            box("pine",(x,3.937,.064),(.174,.236,.106),.007)
            bend("gilt",[(x,3.887,.106),(x,3.887,.427),(x,3.986,.427)],.016,.067)
            lathe("opal",(x,3.948,.427),Y,[(0,.131),(.117,.109),(.19,.046)],20)
            ring("cast",(x,3.954,.427),Y,.131,.009,24)


def build(p):
    a=p["floors"][1]["y"]
    b=a+p["floors"][1]["height"]
    w,d=p["width"]/2,p["depth"]
    for wall in p["walls"]:
        elevation(p,wall)
        if wall["face"] in ("front","west") and wall["thickness"]>.2:
            clapboards(p,wall)
    group("Shell")
    stock("brick",(0,-.962,-d/2),(2*w,1.9,d),collision="concrete")
    group("Interiors")
    stock("wood",(0,-.006,-d/2),(2*w,.012,d))
    # Open void over the fan of seats. The viewing room sits on the line of columns.
    floor(p,a,-w+.112,w-.112,-4.36,-.112)
    floor(p,a,-w+.112,1.72,-d+.112,-14.71)
    floor(p,a,1.72,6.58,-d+.112,-4.36)
    floor(p,a,6.58,w-.112,-d+.112,-12.71)
    floor(p,b,-w+.112,w-.112,-d+.112,-.112)
    group("Gallery")
    stock("walnut",(1.796,a-.425,-9.534),(.361,.299,10.461),.006)
    for j,z in enumerate((-5.187,-8.112,-11.155,-13.969)):
        x=1.796
        solid("metal",(x,a/2,z),(.291,a,.291))
        lathe("pine",(x,0,z),Y,[(0,.213),(.138,.213),(.167,.181),(.284,.165),
               (.341,.151),(.409,.135),(a-.982,.121),(a-.968,.16),(a-.89,.165),
               (a-.784,.198),(a-.76,.206),(a-.641,.207),(a-.572,.168)],16)
        for h in (.231,a-.821):
            ring("gilt",(x,h,z),Y,.171,.013,18)
        box("walnut",(x,a-.619,z),(.441,.121,.538),.006)
        stock("walnut",(-3.358,b-.425,z),(10.18,.268,.156),.007)
        for s in SIDES:
            u=-3.364+4.966*s
            beam("walnut",(u,b-1.052,z),(u-s*1.175,b-.458,z),.111,.155,.005)
    treatment()
    with local((-3.234,2.986,-14.654)):
        cabinet("SOCIETY ORCHESTRA",(0,0,0),4.111,.491,"wine")
        for s in SIDES:
            for i in range(4):
                box("gilt",(s*1.798,.45+i*.062,-.041),(1.043-i*.211,.013,.019),.002)
    cabinet("CASES",(-6.933,2.668,-14.663),1.176,.223)
    stair(p)
    trim(p,a,b)
    load_in(p)
    covers(p,b)
    joinery(dict(p,fixtures=[item for item in p["fixtures"] if item["asset"]!="joinery/lectern"]))
    group("HallJoinery")
    for f in p["fixtures"]:
        if f["asset"]=="joinery/lectern":
            with local(f["at"],ry(radians(f["yaw"]))):
                if f["id"]=="conductor":
                    rostrum()
                else:
                    stand(int(f["id"][-1]))
