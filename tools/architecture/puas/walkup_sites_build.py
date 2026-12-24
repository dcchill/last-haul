"""Apartment masonry, a projecting vestibule hood and working ground-floor fittings."""
from math import radians, ceil
from city_build import (X,Y,Z,SIDES,local,ry,rx,stock,box,rod,ring,bend,beam,group,
                        lettering,apron,flat_roof)
from lunch_sites_build import walls
from walkup_build import concierge,notices
from trade_interiors import print_ink
from lunch_furnish_build import wc
from trade_interiors import wash_stand
from shop_flat_build import shower


PAINT={"rooms":"wine","porters":"cast","tenement":"pine"}


def bell(labels,paint):
    group("Bell")
    rows=ceil(len(labels)/2)
    top=.11+rows*.048
    box(paint,(0,0,.048),(.388,2*top,.104),.012)
    box("gilt",(0,0,.104),(.362,2*top-.019,.015),.004)
    box("umber",(0,top-.102,.117),(.286,.138,.016),.007)
    for i in range(6):
        box("cast",(0,top-.057-.018*i,.126),(.166,.009,.006),.002)
    for i,name in enumerate(labels):
        x=(i%2-.5)*.168
        y=top-.238-.096*(i//2)
        box("cream",(x-.029,y,.115),(.076,.042,.016),.004)
        print_ink("cast",name,(x-.029,y,.124),.055,.027,"Sans",.001)
        rod("cast",(x+.044,y,.119),(x+.044,y,.13),.029,16)
        rod("cream",(x+.044,y,.126),(x+.044,y,.145),.018,16)
    for sign in SIDES:
        for y in (top-.033,.027-top):
            rod("steel",(sign*.162,y,.105),(sign*.162,y,.117),.008,10)
    box(paint,(0,top+.009,.101),(.43,.037,.22),.005,rx(.115))


def mail(labels,paint):
    group("Mail")
    cols=2 if len(labels)<=6 else 3
    rows=ceil(len(labels)/cols)
    w=cols*.492+.049
    h=rows*.265+.053
    box("cast",(0,0,-.049),(w,h,.304),.009)
    for i,name in enumerate(labels):
        x=(i%cols-(cols-1)*.5)*.492
        y=((rows-1)*.5-i//cols)*.265
        box(paint,(x,y,.12),(.474,.241,.045),.007)
        box("soot",(x,y+.054,.146),(.387,.031,.012),.003)
        box("steel",(x,y+.075,.158),(.406,.014,.032),.002)
        box("gilt",(x-.098,y-.044,.147),(.161,.075,.014),.003)
        print_ink("cast",name,(x-.098,y-.04,.155),.093,.041,"Sans",.001)
        rod("gilt",(x+.157,y-.041,.143),(x+.157,y-.041,.173),.029,16)
        box("cast",(x+.157,y-.041,.175),(.008,.031,.006))
        if i==1:
            box("cream",(x,y+.039,.224),(.225,.009,.173),.002,rx(.168))
            box("wine",(x+.074,y+.041,.25),(.042,.005,.025),.001,rx(.168))
    if len(labels)%cols:
        for j in range(len(labels)%cols,cols):
            x=(j-(cols-1)*.5)*.492
            box("umber",(x,-.1325*(rows-1),.12),(.474,.241,.043),.005)


def courses(p):
    w,d=p["width"]/2,p["depth"]
    s=p["service"]
    height=s["foundation"]
    group("Shell")
    stock("brick",(0,-height*.5,-d/2),(w*2,height,d),collision="concrete")
    for i,f in enumerate(p["floors"]):
        y=f["y"]
        group("Shell")
        stock("plaster",(0,y+f["height"]-.15,-d/2),(w*2-.12,.3,d-.102),collision="concrete")
        if i:
            group("Band")
            stock("umber_stone",(0,y-.083,.054),(w*2,.188,.166),.005)
            box("granite",(0,y-.158,.081),(w*2,.083,.194),.003)
    for r in p["rooms"]:
        if not r["reachable"]:continue
        l,b,u,a=r["rect"]
        group("Interiors")
        tile=r["id"] in ("lobby","kitchen","bath","repair")
        stock("tile" if tile else "wood",((l+u)/2,-.002,(a+b)/2),(u-l,.012,a-b))
        for side in SIDES:
            box("walnut",((l+u)/2,s["rise"]-.329,(a+b+side*(a-b-.061))/2),(u-l,.067,.068),.005)
            box("walnut",((l+u+side*(u-l-.061))/2,s["rise"]-.329,(a+b)/2),(.068,.067,a-b),.005)


def entrance(p,paint):
    s=p["service"]
    x=s["entry"]
    with local((x+s["side"]*1.154,1.473,0)):
        bell(list(p["directory"].values()),paint)
    group("Entrance")
    # Bracket tails bolt through the granite cheeks on the two jambs.
    for sign in SIDES:
        u=x+sign*.764
        stock("granite",(u,1.258,.054),(.184,2.519,.177),.009)
        stock("umber_stone",(u,.186,.079),(.221,.371,.226),.006)
        h=s["foundation"]
        stock("granite",(u,-h*.5,.068),(.224,h,.238),.005)
        box(paint,(u,2.633,.141),(.134,.682,.116),.005)
        for y in (2.381,2.873):
            rod("gilt",(u,y,.172),(u,y,.226),.028,9)
        beam(paint,(u,2.415,.173),(u,2.949,.934),.084,.068,.005)
        ring("gilt",(u,2.807,.406),X,.123,.018)
        box(paint,(u,2.938,.532),(.106,.095,1.011),.006)
    box(paint,(x,3.001,.519),(1.976,.106,1.087),.005)
    box("gilt",(x,3.056,.537),(1.995,.027,1.123),.003)
    box(paint,(x,2.928,1.043),(1.947,.203,.081),.005)
    lettering("cream",p["title"].upper(),(x,2.944,1.089),1.647,.092,"Serif",.003)
    rod("cast",(x,2.686,.414),(x,2.969,.414),.024,18)
    for y in (2.486,2.703):
        rod(paint,(x,y-.018,.414),(x,y+.018,.414),.165,22)
        ring("gilt",(x,y,.414),Y,.169,.011)
    rod("opal",(x,2.488,.414),(x,2.691,.414),.136,24)
    for sign in SIDES:rod("cast",(x+sign*.149,2.478,.414),(x+sign*.149,2.699,.414),.009,10)
    body=next(o for o in p["openings"] if o["id"]=="entry")
    apron(body,p["aprons"][0])


def facade(p):
    w=p["width"]*.5
    s=p["service"]
    paint=PAINT[s["trade"]]
    entrance(p,paint)
    h=sum(f["height"] for f in p["floors"])
    group("Crown")
    for y,d,span in ((h-.161,.129,.081),(h-.078,.162,.098),(h+.051,.196,.169),
                     (h+.147,.265,.053),(h+.211,.333,.08)):
        box(paint,(0,y,d*.5-.008),(w*2,span,d),.004)
    count=int(w*2/.487)
    for j in range(count):
        box("cream" if s["deep"] else "granite",((j+.5)*w*2/count-w,h+.01,.2),
            (.167,.161,.109),.004)
    # Upper safety rails have individual welded returns at both masonry jambs.
    for o in p["openings"]:
        if o["wall"]!="front" or o["kind"]!="window":continue
        x,y,width=o["u"],o["at"][1],o["width"]
        guard=s["deep"] and o["b"].endswith("stair") or not s["deep"] and o["floor"]!="street"
        group("Fascia")
        if guard:
            for y0 in (y+.057,y+.367):
                p1=width*.5+.172
                bend(paint,[(x-p1,y0,.006),(x-p1,y0,.245),(x+p1,y0,.245),(x+p1,y0,.006)],.023,.043)
                for side in SIDES:
                    rod(paint,(x+side*p1,y0,-.012),(x+side*p1,y0,.046),.064,12)
            for j in range(11):
                u=x+(j-5)*(width+.199)/10
                rod(paint,(u,y+.061,.245),(u,y+.362,.245),.011,8)
        lintel=y+o["height"]
        box("granite",(x,lintel+.174,.067),(width+.426,.055,.186),.003)
        if o["floor"]=="street":
            box("umber_stone",(x,lintel+.113,.059),(.206,.221,.158),.003)
            for side in SIDES:
                u=x+side*(width/2+.027)
                box("granite",(u,y-.217,.033),(.157,.249,.181),.006)
    if "rear" not in p["party"]:
        group("Service")
        for side in SIDES:
            x=side*(w-.24)
            d=p["depth"]
            rod("cast",(x,-s["foundation"]*.9,-d-.098),(x,h+.152,-d-.098),.057,12)
            for j in range(int(h/1.7)):
                rod("cast",(x,j*1.7+.716,-d-.126),(x,j*1.7+.716,-d+.031),.063,12)


def build(p):
    courses(p)
    walls(p)
    facade(p)
    if "retaining" in p:
        from walkup_grade_build import build as retained_base
        retained_base(p)
    flat_roof(p)
    if any(f["id"] in {"bell_samples","receipt_box"} for f in p["fixtures"]):
        from porter_rooms_build import joinery
        joinery(p)
    for f in p["fixtures"]:
        if not f["asset"].startswith("joinery/"):continue
        name=f["asset"].split("/")[1]
        with local(f["at"],ry(radians(f["yaw"]))):
            if name=="concierge":concierge()
            elif name=="mail":mail(list(p["directory"].values()),PAINT[p["service"]["trade"]])
            elif name=="leases":notices(False)
            else:{"wc":wc,"basin":wash_stand,"shower":shower}[name](int(p["service"]["side"]==1))
