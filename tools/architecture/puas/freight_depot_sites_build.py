"""Quay Transfer. Recessed pier bays, freight platforms, hose tank and weigh floor."""
from math import cos, pi, radians, sin, tau
from city_build import (ANGLES, SIDES, V, X, Y, Z, beam, bend, box, doorway, group,
                        lathe, lettering, local, ring, rod, rx, ry, rz, solid, stock)
from loft_conversion_build import archway, post, shutter, window
from market_hall_build import cart_gate
from neighborhood_hall_build import floor
from office_slab_sites_build import directory
from site_flight_build import stairs
from workshop_sites_build import roof


def wall(p,r,gate=cart_gate):
    level=next(f for f in p["floors"] if f["id"]==r["floor"])
    t,y=r["thickness"],level["y"]
    outer=t>.24
    def panel(left,right,low,high):
        x,w,cy,h=(left+right)/2,right-left,(low+high)/2,high-low
        if min(w,h)<.0001:
            return
        group("Shell")
        stock("brick" if outer else "plaster",(x,cy,-t/2),(w,h,t),collision="concrete")
        if y and not any(room["floor"]==level["id"] and room["reachable"] for room in p["rooms"]):
            return
        group("Interiors")
        if outer:
            stock("wash" if not y else "plaster",(x,cy,-t-.004),(w,h,.008))
            if low==0:
                stock("umber_stone",(x,.163,.02),(w,.326,.04),.002)
                box("granite",(x,.339,.022),(w,.071,.067),.003)
        if low==y:
            for z in ([-t] if outer else [-t,0]):
                sign=1 if z==0 else -1
                box("pine",(x,y+.093,z+.019*sign),(w,.186,.043),.004)
                box("cast",(x,y+.176,z+.023*sign),(w,.032,.041),.002)
    with local((r["x"],0,r["z"]),ry(ANGLES[r["face"]])):
        start=-r["span"]/2
        for o in sorted((o for o in p["openings"] if o["run"]==r["id"]),key=lambda q:q["u"]):
            x,w,b,h=o["u"],o["width"],o["at"][1],o["height"]
            name=o["id"]
            extra=.052 if o["kind"]!="window" and name not in ("rail","freight","pickup") else 0
            a,c=x-w/2-extra,x+w/2+extra
            panel(start,a,y,y+level["height"])
            panel(a,c,y,b)
            panel(a,c,b+h+extra,y+level["height"])
            if name=="rail":
                gate(o)
            elif name in ("freight","pickup"):
                shutter(o)
            elif name=="watch":
                group("Glazing")
                stock("glass",(x,b+h/2,-.067),(w,h,.017),collision="glass")
                for u in range(5):
                    box("pine",(x+(u-2)*w/4,b+h/2,-.072),(.055,h,.229),.004)
                for v in (b,b+h):
                    box("walnut",(x,v,-.092),(w+.127,.082,.375),.005)
            elif o["kind"]=="window":
                empty=y and not any(q["reachable"] and q["floor"]==level["id"] for q in p["rooms"])
                window(dict(o,floor="lease" if empty else "street"))
                if empty:
                    box("soot",(x,b+h/2,-.721),(w+.112,h+.112,.039))
            else:
                doorway(o,t)
            start=c
        panel(start,r["span"]/2,y,y+level["height"])


def service(p,stamp):
    o=next(o for o in p["openings"] if o["id"]=="entry")
    group("Office")
    with local(o["reader"]):
        box("cast",(0,0,-.067),(.252,.519,.145),.011)
        box("steel",(0,-.017,.009),(.221,.436,.026),.005)
        box("wine",(0,.125,.023),(.205,.113,.013),.003)
        lettering("cream",stamp,(0,.126,.032),.161,.052,"Sans",.003)
        box("soot",(0,.033,.028),(.17,.021,.016),.003)
        for j in range(3):
            for k in range(3):
                box("pine" if k+j==3 else "cast",((j-1)*.058,-.032-k*.068,.033),(.047,.046,.027),.006)
        for s in SIDES:
            rod("gilt",(s*.097,.229,-.014),(s*.097,.229,.021),.011,6)
        rod("cast",(0,.23,-.091),(0,1.443,-.091),.021,12)
    with local((o["u"],2.645,.148)):
        box("pine",(0,0,-.051),(1.293,.264,.221),.007)
        lettering("cream","OFFICE" if stamp=="DOCK" else "WATCH",(0,0,.062),.868,.146,"Serif",.015)
        box("cast",(0,.337,.156),(1.412,.092,.791),.006,rx(.043))
        box("opal",(0,.281,.183),(.598,.05,.287),.009)
    desk=next(f for f in p["fixtures"] if f["id"]=="directory")
    with local(desk["at"],ry(radians(desk["yaw"]))):
        directory()


def loading(d):
    group("Platform")
    # Two independent platforms stand at the truck bed elevation. Steel
    # channels protect the arrises and the laminated rubber cushions.
    for x in (-9.684,3.228):
        with local((x,0,0)):
            stock("brick",(0,-.94,.696),(5.618,1.72,1.441),collision="concrete")
            stock("granite",(0,-.048,.727),(5.691,.095,1.492),.006,collision="concrete")
            box("cast",(0,-.093,1.488),(5.713,.176,.052),.005)
            for s in SIDES:
                for j in range(3):
                    x=s*(1.75+j*.148)
                    box("mat",(x,-.194,1.564),(.136,.384,.196),.016)
                    for h in (-.283,-.104):
                        rod("steel",(x,h,1.629),(x,h,1.673),.019,6)
                x=s*2.804
                box("cast",(x,-.064,.764),(.102,.179,1.474),.004)
                for i in range(3):
                    rod("ochre",(x,-.071,.297+i*.517),(x,.989,.297+i*.517),.031,12)
                for h in (.48,.989):
                    rod("steel",(x,h,.241),(x,h,1.372),.031,12)
            stock("cast",(0,4.132,1.019),(6.043,.119,2.147),.009,rx(.07),collision="metal")
            for j in range(18):
                box("steel",((j-8.5)*.337,4.206,1.018),(.021,.047,2.137),.003,rx(.07))
            for s in SIDES:
                x=s*2.387
                box("cast",(x,4.917,.068),(.331,.392,.143),.013)
                rod("steel",(x,4.974,.099),(x,4.052,1.931),.028,16)
                rod("pine",(x,4.598,.847),(x,4.414,1.211),.054,10)
                box("pine",(x,3.971,1.018),(.117,.212,2.143),.006,rx(.07))
                for side in SIDES:
                    rod("steel",(x+side*.101,5.041,.129),(x+side*.101,5.041,.166),.025,6)
            box("pine",(0,3.949,2.027),(6.09,.204,.159),.004)
            box("steel",(0,3.958,1.011),(1.45,.117,.254),.008)
            box("opal",(0,3.898,1.011),(1.237,.059,.193),.005)
    with local((3.228,0,-d),ry(pi)):
        stock("granite",(0,-.318,.163),(4.673,.639,.341),.009,collision="concrete")
        for s in SIDES:
            box("cast",(s*2.254,.122,.322),(.133,.423,.074),.007)


def elevations(p,top):
    w,d=p["width"]/2,p["depth"]
    group("Masonry")
    for side,x,z,bays,pitch in (("front",0,0,6,6.456),("east",w,-d/2,5,5.648),("rear",0,-d,6,6.456)):
        with local((x,0,z),ry(ANGLES[side])):
            for i in range(bays+1):
                x=(i-bays/2)*pitch
                stock("brick",(x,(top-.518)/2,.107),(.546,top-.518,.225),collision="concrete")
                for k in (.22,5.274,top-.549):
                    box("granite",(x,k,.136),(.637,.137,.284),.004)
                for j in range(3):
                    h=5.647+3.841*j
                    box("cast",(x,h,.223),(.253,.31,.059),.008)
                    rod("steel",(x,h,.217),(x,h,.297),.048,6)
                if i<bays:
                    archway(x+pitch/2,top-1.02,pitch-.544,.484)
            box("granite",(0,top-.124,.122),(bays*pitch,.142,.439),.006)
    with local((1.318,4.713,0)):
        box("pine",(0,0,.327),(11.276,.778,.198),.011)
        box("cast",(0,0,.437),(11.014,.643,.046),.006)
        lettering("cream",p["title"].upper(),(0,0,.469),8.742,.432,"Serif",.031)
        for s in SIDES:
            for x in range(-5,6):
                box("steel",(x,0,.137),(.044,.514,.308),.004)
                rod("gilt",(x,.276*s,.423),(x,.276*s,.481),.022,6)


def headhouse(y):
    group("Roof")
    with local((-15.866,y,-25.841)):
        stock("brick",(0,1.826,0),(5.794,3.652,4.614),collision="concrete")
        box("granite",(0,3.721,0),(6.113,.293,4.989),.017)
        for i in range(13):
            box("steel",(0,1.171+i*.137,2.401),(3.35,.154,.092),.005,rx(.526))
        for s in SIDES:
            box("cast",(s*1.677,1.996,2.374),(.143,1.991,.132),.006)
    with local((-6.456,y,-17.344)):
        for side in SIDES:
            for s in SIDES:
                stock("granite",(s*1.176,.337,side*1.176),(.428,.674,.428))
                box("cast",(s*1.176,1.79,side*1.176),(.167,2.348,.167),.008)
                beam("steel",(s*1.176,.721,side*1.176),(-s*1.176,2.847,side*1.176),.087,.116,.006)
            box("cast",(side*1.176,2.955,0),(.211,.253,3.216),.007)
        lathe("walnut",(0,3.061,0),Y,[(0,1.989),(.09,2.037),(3.461,2.037),(3.501,2.119)],56)
        for j in range(9):
            ring("steel",(0,3.29+j*.374,0),Y,2.043,.037,56)
        lathe("steel",(0,6.543,0),Y,[(0,2.207),(.081,2.207),(.876,.132),(1.019,.072)],56)
        rod("cast",(0,0,0),(0,3.153,0),.123,16)


def cartons(i):
    """Two pallets of banded cases, one returned with only the bottom tier."""
    group("Cargo")
    for col in range(2):
        for row in range(2):
            with local(((col-.5)*1.273,0,(row-.5)*1.198)):
                for j in range(3):
                    box("walnut",((j-1)*.52,.072,0),(.128,.115,1.103),.005)
                for s in SIDES:
                    for j in range(6):
                        box("wood",(0,.069+s*.056,(j-2.5)*.187),(1.193,.027,.155),.003)
                tiers=1+(i+row+col)%3
                for j in range(tiers):
                    y=.142+.31+.622*j
                    box("ochre" if (i+j)%4 else "wood",(0,y,0),(1.115,.618,1.012),.007)
                    for s in SIDES:
                        box("pine",(s*.333,y,0),(.047,.626,1.019),.002)
                        box("walnut",(0,y+s*.241,0),(1.128,.076,1.027),.002)
                    box("linen",(0,y,.513),(.311,.156,.01),.003)
                    lettering("cast","B "+str(i*7+row*2+col+111),(0,y,.521),.241,.061,"Sans",.002)


def weigh(label="QUAY   LB"):
    group("Platform")
    box("cast",(0,.067,0),(1.582,.127,1.489),.023)
    box("steel",(0,.142,0),(1.527,.071,1.419),.014)
    for j in range(26):
        box("cast",((j-12.5)*.056,.179,0),(.022,.006,1.374),.002)
    with local((0,1.282,-.56)):
        for sign in SIDES:
            rod("pine",(sign*.147,-1.16,0),(sign*.147,-.246,0),.054,16)
        lathe("cast",(0,0,-.114),Z,[(0,.341),(.195,.357),(.214,.329),(.276,.318)],36)
        rod("cream",(0,0,.15),(0,0,.168),.322,40)
        ring("steel",(0,0,.162),Z,.331,.027,40)
        for j in range(61):
            t=(j-30)*.088
            u,v=sin(t),cos(t)
            beam("cast",(.299*u,.299*v,.17),(.252*u,.252*v,.17),.006 if j%5 else .014,.004)
            if j%10==0:
                lettering("cast",str(j*10),(.211*u,.211*v,.172),.068,.031,"Sans",.001)
        lettering("cast",label,(0,-.099,.173),.19,.032,"Sans",.002)
        beam("wine",(0,0,.182),(.276*sin(-2.64),.276*cos(-2.64),.182),.014,.008)
        rod("gilt",(0,0,.157),(0,0,.206),.023,14)


def build(p):
    if "block" in p:
        from retained_blocks_build import build as retained
        return retained(p)
    x,d=p["width"]/2,p["depth"]
    top=sum(f["height"] for f in p["floors"])
    for r in p["walls"]:
        wall(p,r)
    group("Grade")
    stock("brick",(0,-.968,-d*.5),(2*x,1.905,d),collision="concrete")
    stock("paving",(0,-.011,-d*.5),(2*x,.023,d))
    stairs(p["spawn"][0],p["aprons"][0],max(p["dock"]["grade"]["floor_clearance_m"]))
    for f in p["floors"][1:]:
        floor(p,f["y"],-x+.05,x-.05,-d+.05,-.05)
    floor(p,top,-x+.05,x-.05,-d+.05,-.05)
    roof(p,0,d,top,True)
    headhouse(top)
    elevations(p,top)
    loading(d)
    service(p,"DOCK")
    group("Bents")
    for z in (-5.948,-11.596,-17.244,-22.892):
        stock("walnut",(0,4.646,z),(2*x-.406,.413,.293),.009)
        for y in (3.713,3.808):
            rod("steel",(-x+.301,y,z),(x-.301,y,z),.023,10)
    for x,z in p["dock"]["posts"]:
        post(x,0,z,4.442)
    for x in (-9.684,3.228):
        for s in SIDES:
            for i in range(12):
                box("ochre",(x+s*2.303,.003,-1.421-1.816*i),(.091,.004,1.198))
        # Ceiling-mounted monorail. A static hook and trolley at each bay.
        box("cast",(x,4.209,-11.436),(.055,.311,21.126),.004)
        for s in SIDES:
            box("steel",(x,4.209+.152*s,-11.436),(.262,.053,21.126),.003)
        for z in (-5.948,-11.596,-17.244):
            box("cast",(x,4.417,z),(.491,.086,.277),.003)
        with local((x,3.965,-3.847 if x<0 else -13.631)):
            box("ochre",(0,0,0),(.484,.251,.654),.009)
            for s in SIDES:
                for j in SIDES:
                    rod("cast",(s*.103,.149,.202*j),(s*.231,.149,.202*j),.084,14)
                rod("steel",(.093*s,0,0),(.093*s,-.613,0),.011,10)
            rod("cast",(0,-.63,-.073),(0,-.63,.073),.123,18)
            bend("steel",[(0,-.681,0),(0,-.947,0),(.145,-.947,0),(.169,-.867,0)],.026,.068)
    for i,f in enumerate(p["joinery"]):
        if f["id"].startswith("post_"):
            continue
        with local(f["at"],ry(radians(f["yaw"]))):
            if f["id"]=="scales":
                weigh()
            else:
                cartons(i)
            solid(f["surface"],f["center"],f["size"])
