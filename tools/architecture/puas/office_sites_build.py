"""Carved office portals, mechanical ticket windows and an undercroft at steep sites."""
from math import pi
from city_build import (V,Y,Z,ANGLES,SIDES,stock,box,section,rod,ring,lathe,bend,group,
                        ry,rx,rz,local,lettering,apron,flat_roof,wall)
from accounts_build import cornice,lantern,closed_bay,lower_course
from market_furnish_build import scale
from counting_house_build import archivolt


def window(x,w,style):
    # The full ground-storey opening is cut before applying the arch stones.
    group("Arcade")
    for s in SIDES:
        a=x+s*(w/2+.094)
        box("granite",(a,1.994,.062),(.147,2.55,.221),.007)
        for h in (.671,3.235):
            box("granite",(a,h,.131),(.244,.189,.275),.009)
    if style=="segment":
        for s in SIDES:
            for i in range(3):
                box("cast",(x+s*(w*.5+.096),1.98,.184+i*.018),(.084-.013*i,2.237,.03),.005)
    box("granite",(x,.633,.134),(w+.445,.13,.312),.009)
    for a in (.784,1.276):
        rod("cast",(x-w/2-.05,a,.176),(x+w/2+.05,a,.176),.019,10)
    n=max(5,round(w/.162))
    for i in range(n):
        u=x+w*((i+.5)/n-.5)
        rod("cast",(u,.695,.175),(u,1.34,.175),.012,9)
        ring("cast",(u,1.172,.181),Z,w/n*.483,.009,16)
        lathe("gilt",(u,1.344,.175),Y,[(-.041,.018),(-.015,.032),(.015,.032),(.062,.007)],12)


def portal(p):
    group("Arcade")
    x=p["portal_at"]
    arch=p["trade"] in ("exchange","pensions","assay")
    for side in SIDES:
        u=x+.864*side
        for y,h,a,d in ((.168,.699,.278,.264),(.552,.102,.294,.281),(1.525,1.846,.204,.137),
                        (2.464,.101,.265,.212),(2.541,.054,.299,.252)):
            box("granite",(u,y,d/2-.011),(a,h,d+.038),.006)
        for i in range(-2,3):
            rod("granite",(u+i*.032,.607,.132),(u+i*.032,2.409,.132),.014,10)
        box("granite",(u,2.308,.136),(.232,.168,.239),.008)
        for j in range(3):
            for s in SIDES:
                a=u+(j-1)*.064
                bend("granite",[(a,2.23,.259),(a+s*.022,2.314,.277),
                        (a+s*.022,2.381,.302),(a,2.379,.332)],.014,.015)
    if arch:
        archivolt(x,.754,2.568)
    else:
        box("granite",(x,2.708,.122),(2.121,.289,.339),.006)
        for sign in SIDES:
            box("granite",(x+sign*.494,3.063,.156),(1.203,.13,.452),.007,rz(-.361*sign))
    box("pine",(x,2.718,.187),(1.404,.227,.254),.009)
    lettering("cream",p["site_label"],(x,2.714,.319),1.261,.101,"Sans",.004)
    # Bolted lantern below the carved key. Keep the optical reader proud
    # of the working jamb and outside the sweep of the security leaf.
    lantern(x,2.994,.643)
    if p["condition"]:
        rx0=next(o for o in p["openings"] if o["id"]=="shop")["reader"][0]
        box("cast",(rx0,1.309,.172),(.196,.396,.075),.01)
        box("steel",(rx0,1.316,.215),(.159,.256,.027),.005)
        box("pine",(rx0,1.336,.231),(.141,.169,.009),.002)
        for j in range(3):
            box("gilt",(rx0+.039*(j-1),1.226,.233),(.026,.013,.009),.002)
        for radius in (.025,.039,.053):
            ring("steel",(rx0,1.341,.237),Z,radius,.0035,16)
        for s in SIDES:
            rod("cast",(rx0,1.302+s*.16,.203),(rx0,1.302+s*.16,.218),.013,12)


def teller(p):
    group("Cashiers")
    pension=p["trade"]=="pensions"
    assay=p["trade"]=="assay"
    metal="steel" if assay else "gilt"
    lacquer={"pensions":"pine","freight":"wine","assay":"cast","exchange":"walnut"}.get(p["trade"],"umber")
    start=10+((p["seed"]//31)%72)
    box("walnut",(0,.54,0),(3.896,.963,.838),.013)
    for y,h,w in ((.079,.151,3.95),(.168,.052,3.975),(.927,.094,3.964)):
        box("umber",(0,y,0),(w,h,.911),.007)
    for j in range(-2,3):
        x=j*.761
        box(lacquer,(x,.538,.425),(.704,.642,.05),.01)
        box(metal,(x,.538,.45),(.649,.587,.012),.004)
        box("walnut",(x,.538,.46),(.636,.574,.026),.007)
        for i in range(3):
            y=.312+i*.232
            box(lacquer,(x,y,-.436),(.747,.22,.065),.01)
            box(metal,(x+.226,y,-.475),(.174,.094,.014),.005)
            box("linen",(x+.226,y,-.483),(.152,.074,.005),.002)
            lettering("cast",str(start+3*(j+2)+i),(x+.226,y,-.488),.087,.042,"Sans",.002,ry(pi))
            bend(metal,[(x-.138,y,-.459),(x-.138,y,-.514),(x+.076,y,-.514),(x+.076,y,-.459)],.013,.026)
    box("walnut" if pension else "granite",(0,1.017,0),(3.995,.097,.971),.013)
    for x in (-1.862,-.368,.368,1.862):
        lathe(metal,(x,1.063,.191),Y,[(0,.064),(.068,.064),(.121,.037),(.779,.036),
                                       (.858,.056),(.886,.051),(.902,.067)],20)
    for side in SIDES:
        x=side*1.119
        box("cast",(x,1.074,.256),(.511,.029,.402),.005)
        box("steel",(x,1.091,.284),(.416,.012,.339),.004)
        if pension:
            # The open interview wicket has only a clerestory grille.
            for j in range(-5,6):
                ring(metal,(x+j*.129,1.848,.19),Z,.064,.008,16)
            heights=(1.78,1.915)
        else:
            for j in range(-7,8):
                u=x+j*.094
                rod(metal,(u,1.296 if abs(j)<=2 else 1.062,.19),(u,1.963,.19),.009,8)
                if assay:
                    for s in SIDES:
                        rod(metal,(u,1.338,.19),(u+s*.094,1.482,.19),.006,8)
                else:
                    ring(metal,(u,1.782,.19),Z,.044,.005,12)
            heights=(1.302,1.482,1.769,1.883) if assay else (1.302,1.718,1.846)
        for h in heights:
            rod(metal,(x-.746,h,.189),(x+.746,h,.189),.014,10)
        h=1.849 if pension else 1.601
        box(lacquer,(x,h,.215),(.746,.146,.046),.006)
        lettering("cream",p["wickets"][int(side>0)],(x,h,.241),.348,.088)
    box("walnut",(0,2.014,.188),(3.876,.171,.161),.008)
    box("gilt",(0,2.12,.188),(3.94,.041,.178),.005)
    lettering("cream",p["site_label"],(0,2.019,.276),1.452,.109)
    # Match the terminal centre from the physical socket on the counter.
    box("cast",(.113,1.084,.049),(.363,.034,.223),.008)
    box("steel",(.113,1.211,.038),(.081,.311,.058),.007)
    box("cast",(.113,1.364,.107),(.559,.369,.079),.016)
    box("pine",(.113,1.367,.15),(.519,.31,.007),.002)
    for y,word in ((1.416,"FIELD OS"),(1.305,"PLANS")):
        lettering("cream",word,(.113,y,.158),.333,.057,"Sans",.002)
    for i in range(4):
        box("linen",(-.56,1.072+i*.012,-.076),(.349,.011,.404),.002,ry(.03*i))
    box("wine",(-.569,1.126,-.082),(.31,.016,.369),.003)
    rod("gilt",(.624,1.066,.389),(.624,1.158,.389),.039)
    rod("cast",(.624,1.128,.389),(.685,1.316,.423),.009)


def weighing_desk(f):
    x,y,z=f["at"]
    with local((x,y+.90,z),ry(-pi/2)):
        group("Assay")
        with local((-.327,0,.074)):
            scale()
        box("walnut",(-.935,.027,.013),(.421,.054,.302),.011)
        for j in range(3):
            a=-1.067+j*.132
            h=.059+.023*j
            r=.031+.007*j
            lathe("gilt",(a,.054,.009),Y,[(0,r*.9),(.011,r),(h,r),(h+.004,r*.72),
                                         (h+.008,.013),(h+.031,.012),(h+.038,.026),(h+.052,.026)],18)
            box("linen",(a,.013,.172),(.081,.021,.007))
            lettering("cast",str(4*(2**j)),(a,.014,.176),.032,.012)
        # The tray is bolted to the bench. Keep loose papers on the right.
        box("wine",(.195,.023,-.073),(.271,.046,.388),.006,ry(-.06))
        box("linen",(.199,.05,-.069),(.238,.008,.357),.002,ry(-.06))


def stanchions(p):
    group("Lobby")
    room=p["rooms"][0]["rect"]
    l,b,r,f=room
    # Inlaid, flush wayfinding stripe up to the high public wicket.
    if p["section"]!="row" and b<-6.56:
        desk=next(f for f in p["fixtures"] if f["id"]=="claims_window")
        cx,_,cz=desk["at"]
        for side in SIDES:
            u=cx+side*1.876
            length=abs(cz)-1.331
            box("umber_stone",(u,.0056,cz+.663+length*.5),(.129,.003,length),0)
            box("gilt",(u+side*.052,.0077,cz+.663+length*.5),(.012,.002,length),0)
            for j in range(5):
                box("redstone",(u,.008,cz+.72+.21*j),(.061,.003,.061),.001,ry(pi/4))
    # Staff window. The paper shelves stop at the opening's two jambs.
    for o in p["openings"]:
        if o["id"]!="service":
            continue
        x,y,z=o["at"]
        box("walnut",(x,y-.047,z),(o["width"]+.183,.095,.591),.009)
        for u in (-1.032,1.032):
            for s in SIDES:
                box("cast",(x+u,y-.216,z+s*.113),(.051,.304,.062),.005)
                rod("cast",(x+u,y-.327,z+s*.143),(x+u,y-.079,z+s*.249),.018)
        box("pine",(x,y+1.494,z+.113),(2.166,.28,.073),.009)
        lettering("cream",p["site_label"]+"   /   02",(x,y+1.494,z+.151),1.951,.145)


def build(p):
    w,d,deep=p["width"],p["depth"],p["foundation"]
    group("Grade")
    stock("granite",(0,-deep*.5,-d*.5),(w,deep,d),collision="concrete")
    relief=p["trade"]=="pensions"
    assay=p["trade"]=="assay"
    stock("wood" if relief else "tile",(0,-.003,-d*.5),(w,.013,d))
    for level in p["floors"]:
        group("Shell")
        y=level["y"]+level["height"]
        stock("plaster",(0,y-.15,-d*.5),(w-.136,.30,d-.14),collision="concrete")
    for run in p["walls"]:
        upper={"freight":None,"pensions":"granite"}.get(p["trade"],"stucco")
        wall(p,run,upper=upper,lining="plaster" if relief else "brick" if assay else "wash",panelled=relief)
        with local((run["x"],0,run["z"]),ry(ANGLES[run["face"]])):
            for i,o in enumerate(p["openings"]):
                if o["run"]!=run["id"] or o["floor"]!="street":
                    continue
                if o["kind"]=="window" and o["wall"]=="rear":
                    closed_bay(o,i)
                elif o["kind"]=="window" and o["wall"]=="front" and o["a"]=="exterior":
                    window(o["u"],o["width"],"segment" if p["trade"] in ("leases","assay") else "frame")
    for spec in p["aprons"]:
        apron(next(o for o in p["openings"] if o["id"]==spec["portal"]),spec)
    portal(p)
    group("Arcade")
    cornice(dict(p,axes=[a[0] for a in p["axes"]]),False)
    desk=next(f for f in p["fixtures"] if f["id"]=="claims_window")
    with local(desk["at"]):
        teller(p)
    stanchions(p)
    for f in p["fixtures"]:
        if f["id"]=="sample_desk":
            weighing_desk(f)
        if f.get("instrument")=="spring_scale":
            group("Assay")
            x,y,z=f["at"]
            with local((x-.521,y+.9,z-.033)):
                scale()
    flat_roof(p)
    if "rear" not in p["party"] and deep>.626:
        lower_course(p)
    group("Roof")
    # The roof membrane rises toward the street. Keep coping and rakes
    # above the raised sheet on long, narrow sites.
    if .015*d+.102>.465:
        height=.015*d+.318
        stock("brick",(0,y+.5*(height+.545),-.122),(w-.543,height-.545,.244))
        box("granite",(0,y+height+.052,-.122),(w-.51,.104,.337),.008)
        for side in SIDES:
            x=side*(w/2-.136)
            stock("brick",(x,y+.5*(height+.716),-d/6),(.268,height-.716,d/3))
            box("granite",(x,y+height+.052,-d/6),(.355,.104,d/3),.008)
    a,b,c,e=p["stairs"][0]["rect"]
    x,z=(a+c)*.5,(b+e)*.5
    box("brick",(x,y+.592,z),(2.072,1.184,1.748),.007)
    box("granite",(x,y+1.225,z),(2.291,.146,1.917),.009)
    for s in SIDES:
        box("cast",(x,y+.792,z+.883*s),(1.336,.562,.052),.005)
        for j in range(6):
            box("steel",(x,y+.567+j*.083,z+.916*s),(1.291,.063,.102),.004,rx(.386*s))
