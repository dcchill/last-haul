"""Richmond rail lodgings, shuttered clock, office bell and room key register."""
from math import pi, sin, cos, tau
from city_build import (X,Y,Z,SIDES,box,stock,section,beam,bend,ring,lathe,rod,
                        lettering,rx,ry,rz,local,group,apron,flat_roof)
from lunch_sites_build import walls
from site_flight_build import stairs


def clock():
    group("Clock")
    for h in (-.438,.463):
        box("cast",(0,h,-.563),(.176,.21,.105),.012)
        beam("cast",(0,h,-.552),(0,h,.434),.082,.094,.005)
        for s in SIDES:
            rod("steel",(.058*s,h,-.52),(.058*s,h,-.499),.013)
    box("pine",(0,0,.067),(.436,1.072,.747),.029)
    for y in (-.512,.512):
        box("cast",(0,y,.069),(.492,.092,.811),.006)
        box("gilt",(0,y*1.061,.069),(.511,.024,.826),.004)
    lathe("cast",(0,.557,.068),Y,[(0,.057),(.082,.038),(.128,.052),(.191,.035),(.21,.027)],14)
    for s in SIDES:
        with local((s*.209,0,.068),ry(s*pi/2)):
            box("umber",(0,0,.014),(.691,.921,.026),.013)
            lettering("cream","ROOMS",(0,.352,.031),.522,.094,"Serif",.004)
            with local((0,-.089,.029)):
                rod("linen",(0,0,.002),(0,0,.025),.304,42)
                ring("gilt",(0,0,.027),Z,.309,.013,44)
                for i in range(60):
                    a=tau*i/60
                    with local((0,0,.026),rz(-a)):
                        box("cast",(0,.269,.002),(.012 if not i%5 else .006,.036 if not i%5 else .017,.004))
                for i in range(12):
                    a=tau*i/12
                    lettering("cast",str(i or 12),(.212*sin(a),.212*cos(a),.03),
                              .048 if i in (0,10,11) else .025,.041,"Sans",.002)
                for angle,length,y in ((-1.1,.224,.039),(-3.748,.142,.049)):
                    box("cast",(-sin(angle)*length*.43,cos(angle)*length*.43,y),
                        (.017,length*1.14,.008),.003,rz(angle))
                rod("gilt",(0,0,.035),(0,0,.067),.027,18)


def registration(p):
    f=next(f for f in p["fixtures"] if f["id"]=="hotel")
    x,y,z=f["at"]
    group("Luggage")
    with local((x,y+.90,z)):
        # A press bell with a rolled lip, a brass plunger and a turned foot.
        lathe("walnut",(-.881,0,.202),Y,[(0,.089),(.018,.091),(.031,.08),(.038,.062)],24)
        lathe("gilt",(-.881,.029,.202),Y,[(0,.072),(.017,.071),(.024,.066),(.04,.063),
            (.055,.055),(.067,.039),(.073,.025),(.073,.009),(.101,.009),(.105,.021),(.111,.019)],28)
        box("walnut",(.447,.017,-.132),(.457,.034,.285),.006)
        box("steel",(.447,.155,-.171),(.07,.281,.042),.007)
        box("cast",(.447,.301,-.098),(.557,.346,.127),.013)
        box("pine",(.447,.301,-.034),(.511,.305,.014),.004)
        for h,word in ((.355,"FIELD OS"),(.249,"PLANS")):
            lettering("cream",word,(.447,h,-.025),.354 if h>.25 else .251,.065,"Sans",.003)
        for j in range(3):
            a=.856+j*.083
            box("linen",(a,.012,.152),(.067,.021,.134),.002)
            lettering("cast",str(28+j),(a,.024,.143),.042,.023,"Sans",.002,rx(-pi/2))
        for j in range(-3,4):
            box("walnut",(j*.327,-.431,.414),(.326,.828,.044),.006)
            box("umber",(j*.327,-.427,.442),(.262,.69,.015),.003)
            box("walnut",(j*.327,-.427,.452),(.224,.654,.018),.004)
        box("pine",(0,-.147,.461),(1.719,.159,.029),.005)
        lettering("cream","REGISTER   AT   BELL",(0,-.148,.481),1.293,.09)
    # One row per lodging floor. Empty brass hooks are still numbered.
    s=p["service"]
    c=s["register"]
    with local((c,1.671,-7.341)):
        lines=s["levels"]-1
        count=s["keys"]
        width=max(1.011,.213*count+.148)
        box("walnut",(0,0,.049),(width,1.103,.119),.014)
        box("umber",(0,0,.109),(width-.094,1.002,.025),.009)
        lettering("cream","ROOM   KEYS",(0,.467,.129),.747,.064,"Serif",.003)
        for j in range(lines):
            for i in range(count):
                u=(i-(count-1)*.5)*.213
                y=.278-j*.286
                n=100*(j+1)+i+1
                box("gilt",(u,y+.091,.125),(.158,.063,.011),.004)
                lettering("cast",str(n),(u,y+.09,.133),.103,.037,"Sans",.002)
                bend("gilt",[(u,y+.037,.116),(u,y+.016,.188),(u,y+.049,.211)],.007,.008,9)
                if (n+p["seed"])%4==2:continue
                ring("steel",(u,y-.007,.183),Z,.031,.004,14)
                lathe("gilt",(u,y-.126,.187),Z,[(0,.04),(.016,.046),(.028,.035)],14)
                box("gilt",(u,y-.076,.194),(.018,.097,.009),.003)
                box("steel",(u+.023,y-.079,.182),(.016,.135,.004),.001)
                for dy in (-.129,-.108):
                    box("steel",(u+.032,y+dy,.182),(.034,.015,.006),.002)
        for y in (-.564,.564):
            box("walnut",(0,y,.089),(width+.077,.051,.206),.005)


def facade(p):
    s=p["service"]
    x=s["entry"]
    h=sum(f["height"] for f in p["floors"])
    w=p["width"]/2
    d=p["depth"]
    step=p["aprons"][0]
    if "steps" in step:stairs(x,step,s["base"])
    else:apron(next(o for o in p["openings"] if o["id"]=="entry"),step)
    group("Reception")
    for face in SIDES:
        a=x+face*.801
        for off,width,z in ((.0,.178,.044),(.017,.112,.091),(.038,.039,.137)):
            box("walnut",(a+off,1.394,z),(width,2.82,.103),.007)
        for y in (.153,2.313,2.747):
            box("umber_stone",(a,y,.134),(.284,.132,.331),.007)
        rod("cast",(a,3.468,.043),(a,2.918,1.205),.023,12)
    stock("pine",(x,2.876,.624),(1.918,.161,1.267),.013,collision="metal")
    box("gilt",(x,2.849,1.269),(1.963,.028,.042),.005)
    box("pine",(x,2.561,.084),(1.46,.313,.177),.006)
    lettering("cream",str(s["number"]),(x,2.56,.184),.612,.147)
    lathe("opal",(x,2.541,.639),Y,[(0,.06),(.034,.141),(.123,.158),(.192,.133),(.241,.061)],24)
    rod("cast",(x,2.77,.639),(x,2.802,.639),.083)
    # The blade clears the landing hood and the single gallery sash.
    with local((x+s["side"]*1.205,4.505,.62)):
        if s["trade"]=="weekly":
            group("Weekly")
            for a in (-.317,.392):
                beam("cast",(0,a,-.62),(0,a,.638),.085,.076,.004)
            box("walnut",(0,.035,.113),(.184,.899,1.011),.016)
            for sign in SIDES:
                with local((sign*.093,.035,.113),ry(sign*pi/2)):
                    box("wine",(0,0,.006),(.964,.835,.015),.004)
                    lettering("cream","WEEKLY",(0,.131,.018),.756,.167,"Serif",.006)
                    lettering("cream","LAUNDRY",(0,-.153,.018),.768,.109,"Sans",.006)
                    for z in (-.366,.368):
                        box("gilt",(0,z,.021),(.893,.018,.016),.003)
        else:
            clock()
    # Narrow letter transoms on the two public passages.
    for key,text in (("account","HOUSE    OFFICE"),("porter","BAGGAGE"),("private","RESIDENTS")):
        u,_,z=next(o for o in p["openings"] if o["id"]==key)["at"]
        z+=.08
        box("walnut",(u,2.557,z+.029),(1.421,.308,.064),.006)
        box("pine",(u,2.557,z+.063),(1.369,.247,.011),.004)
        lettering("cream",text,(u,2.557,z+.076),1.083,.109,"Serif",.006)
    group("Lintels")
    for o in p["openings"]:
        if o["wall"]!="front" or o["kind"]!="window":continue
        u,b,_=o["at"]
        r=o["width"]/2
        y=b+o["height"]
        box("granite",(u,b-.061,.097),(2*r+.283,.117,.217),.006)
        for j in range(11):
            a=u+(j-5)*(2*r+.336)/11
            box("umber_stone" if j!=5 else "granite",(a,y+.125,.043),
                ((2*r+.317)/11,.257 if j==5 else .216,.142),.004,rz((5-j)*.021))
        if o["floor"]=="street" and s["trade"]=="weekly":
            box("pine",(u,y+.041,.152),(2*r+.304,.187,.322),.012)
            for sign in SIDES:
                box("granite",(u+sign*(r+.057),y-.155,.111),(.166,.327,.244),.007)
        elif o["floor"]=="street":
            with local((u,y+.074,.137),rx(.399)):
                for j in range(11):
                    a=(j-5)*(2*r+.239)/11
                    box("linen" if j%2 else "wine",(a,0,.403),((2*r+.249)/11,.025,.823),.004)
                    box("linen" if j%2 else "wine",(a,-.103,.806),((2*r+.251)/11,.208,.025),.004,rx(-.399))
                for sign in SIDES:
                    a=sign*(r+.129)
                    rod("cast",(a,-.592,.104),(a,-.034,.813),.017,10)
    group("Crown")
    for y,t,z,m in [(3.639,.307,.165,"pine"),(3.84,.106,.216,"granite"),
                    (h-.306,.186,.18,"granite"),(h-.104,.121,.252,"cast"),
                    (h+.118,.134,.321,"granite"),(h+.21,.071,.393,"cast")]:
        box(m,(0,y,z*.5-.008),(2*w,t,z+.038),.008)
    if s["trade"]=="weekly":
        for i in range(-3,4):
            x=i*.89
            stock("brick",(x,h+.147,-.135),(.89,.96-abs(i)*.215,.259))
            box("granite",(x,h+.671-abs(i)*.1075,-.127),(.91,.11,.377),.007)
    lettering("cream",p["title"].upper(),(0,3.648,.183),w*1.134,.187,"Serif",.01)
    n=round(2*w/.312)
    for i in range(n):
        box("granite",((i+.5)*2*w/n-w,h+.018,.156),(.113,.131,.249),.005)
    # Carry the parapet past the pitched seams on the deep tenancies.
    rise=.015*d+.373
    stock("brick",(0,h+(rise+.523)*.5,-.122),(2*w-.528,rise-.458,.244))
    box("granite",(0,h+rise+.065,-.122),(2*w-.493,.101,.337),.007)
    for sign in SIDES:
        u=sign*(w-.136)
        section("brick",[(0,.53),(0,rise),(-d*.76,.471),(-d*.76,.336)],(u,h,0),.265,ry(-pi/2))
        beam("granite",(u,h+rise+.048,0),(u,h+.526,-d*.76),.345,.099,.006)
    loft=p["stairs"][0]["rect"]
    with local(((loft[0]+loft[2])/2,h+.015*(d-10.47),-10.47)):
        stock("brick",(0,.249,0),(1.714,.499,3.51))
        for sign in SIDES:
            with local((sign*.411,.743,0),rz(-sign*.474)):
                box("glass",(0,0,0),(.973,.056,3.644))
                for j in range(-4,5):
                    box("cast",(0,.04,.448*j),(1.012,.057,.057),.003)
            section("pine",[(-.898,0),(0,.478),(.898,0)],(0,.499,1.78*sign),.069)
        box("cast",(0,1.003,0),(.125,.076,3.73),.006)


def build(p):
    w,d=p["width"],p["depth"]
    base=p["service"]["base"]
    group("Deck")
    stock("brick",(0,-base*.5,-d*.5),(w,base,d),collision="concrete")
    stock("wood",(0,-.006,-d*.5),(w-.138,.019,d-.138))
    for f in p["floors"]:
        stock("plaster",(0,f["y"]+f["height"]-.15,-d*.5),(w-.219,.30,d-.192),collision="concrete")
    walls(p)
    flat_roof(p)
    facade(p)
    registration(p)
