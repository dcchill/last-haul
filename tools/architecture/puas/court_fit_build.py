"""U-shaped residential galleries, each return built out to its own stack."""
from math import ceil,pi,radians
from city_build import (ANGLES,X,Y,Z,SIDES,local,group,ry,rx,stock,box,solid,ring,rod,
                        bend,beam,lettering,apron)
from lunch_sites_build import walls
from flats_build import washer
from trade_interiors import print_ink


def floorplates(p):
    d=p["ops"]["footing_depth"]
    group("Shell")
    for l,b,r,a in p["volumes"][0]["plates"]:
        stock("brick",((l+r)/2,-d/2,(b+a)/2),(r-l,d,a-b),collision="concrete")
    for row,volume in zip(p["floors"],p["volumes"],strict=True):
        y=row["y"]+row["height"]
        for l,b,r,a in volume["plates"]:
            stock("plaster",((l+r)/2,y-.15,(b+a)/2),(r-l-.056,.30,a-b-.056),collision="concrete")
    group("Interiors")
    for r in p["rooms"]:
        if not r["reachable"]:continue
        l,b,u,a=r["rect"]
        x,z=(l+u)*.5,(a+b)*.5
        finish={"lobby":"checkers","office":"wood","street_gallery":"tile"}.get(r["id"],"tile")
        stock(finish,(x,-.002,z),(u-l,.012,a-b))
        for sign in SIDES:
            box("cast",(x,p["service"]["rise"]-.334,z+sign*(a-b-.063)/2),(u-l,.074,.073),.005)
            box("cast",(x+sign*(u-l-.063)/2,p["service"]["rise"]-.334,z),(.073,.074,a-b),.005)


def cappings(p):
    # Follow all eight exposed runs, retaining the court from grade to sky.
    h=sum(row["height"] for row in p["floors"])
    group("Roof")
    for l,b,r,a in p["volumes"][-1]["plates"]:
        step=(r-l)/ceil((r-l)/.857)
        z,y=(a+b)/2,h+.087+(a-b)*.006
        stock("roof",((l+r)/2,y,z),(r-l,.159,a-b),axes=rx(-.012))
        for n in range(1,round((r-l)/step)):
            box("steel",(l+n*step,y+.087,z),(.024,.022,a-b),.002,rx(-.012))
    for wall in p["walls"]:
        if wall["floor"]!="street" or wall["thickness"]!=.30 or wall["id"].endswith("_core"):continue
        span=wall["span"]
        end=span*.5
        with local((wall["x"],0,wall["z"]),ry(ANGLES[wall["face"]])):
            stock("brick",(0,h+.312,-.143),(span,.624,.286))
            # Keep parapet caps inside the outside wall on shared sites.
            n=ceil(span/1.721)
            for j in range(n):
                box("granite",((j+.5)*span/n-end,h+.653,-.155),(span/n-.004,.073,.302),.004)
            box("steel",(0,h+.459,-.288),(span,.329,.015))
            if wall["face"] in p["party"] and not wall["id"].endswith("_return"):continue
            group("Plinth")
            base=p["ops"]["footing_depth"]
            n=max(1,round(span/1.246))
            size=span/n
            # Stepped ashlar cladding continues through the grade line.
            for j in range(ceil(base/.43)):
                count=n+j%2
                w=span/count
                for i in range(count):
                    x=w*(i+.5)-end
                    box("umber_stone" if (i+3*j)%7==0 else "granite",
                        (x,-.209-.43*j,.019),(w-.006,.425,.054),.003)
            group("Roof")
    for riser in p["ops"]["risers"]:
        x,z=riser["through_floor_xz"]
        stock("brick",(x,h+.757,z),(.466,1.514,.447))
        box("granite",(x,h+1.547,z),(.573,.094,.562),.006)
        rod("cast",(x,h+1.573,z),(x,h+1.877,z),.112,16)
        ring("steel",(x,h+1.856,z),Y,.111,.012,18)
        rod("soot",(x,h+1.875,z),(x,h+1.878,z),.104,16)
    l,b,r,a=p["volumes"][0]["court"]
    group("Drainage")
    for sign in SIDES:
        x=sign*(r-.243)
        bend("cast",[(x,h+.123,a+.51),(x,h+.123,a-.161),
                     (x,-.051,a-.161),(x,-.192,a-.361)],.061,.123,15)
        for i in range(ceil(h/1.911)):
            y=.427+i*1.911
            ring("steel",(x,y,a-.161),Y,.063,.009,14)
            rod("steel",(x,y,a-.155),(x,y,a+.022),.027,10)
        box("cast",(x,h-.052,a-.144),(.329,.455,.261),.009)


def hood(p,paint):
    o=next(o for o in p["openings"] if o["id"]=="entry")
    apron(o,p["aprons"][0])
    x=o["u"]
    with local((x,0,0)):
        group("Entrance")
        for sign in SIDES:
            u=sign*.767
            box("granite",(u,1.231,.063),(.143,2.473,.157),.006)
            box(paint,(u,2.672,.169),(.122,.651,.089),.006)
            beam(paint,(u,2.419,.166),(u,2.932,1.259),.084,.067,.006)
            ring("gilt",(u,2.754,.466),X,.147,.018,20)
            box(paint,(u,2.912,.744),(.097,.096,1.431),.006)
            for y in (2.466,2.819):
                rod("gilt",(u,y,.186),(u,y,.223),.025,12)
        box("steel",(0,3.009,.669),(1.941,.109,1.528),.009)
        box(paint,(0,2.956,1.427),(1.949,.246,.099),.008)
        print_ink("cream",p["title"].upper(),(0,2.968,1.479),1.807,.106,"Serif",.003)
        for y in (2.864,3.057):
            box("gilt",(0,y,1.475),(1.945,.024,.021),.002)
        for n in range(8):
            box("steel",(-.846+n*.239,3.069,.718),(.025,.028,1.451),.003)
        rod("cast",(0,2.699,.433),(0,2.989,.433),.04,14)
        rod("opal",(0,2.533,.433),(0,2.735,.433),.155,24)
        for y in (2.541,2.727):
            ring(paint,(0,y,.433),Y,.153,.017)
            rod("steel",(0,y-.021,.433),(0,y+.007,.433),.167,24)
        for sign in SIDES:
            rod(paint,(sign*.155,2.54,.433),(sign*.155,2.726,.433),.012,9)
        with local((1.009 if x<0 else -1.009,1.448,0)):
            box(paint,(0,0,.059),(.269,.488,.137),.009)
            box("gilt",(0,0,.129),(.247,.466,.017),.004)
            for j in range(6):
                box("cast",(0,.157-.022*j,.139),(.164,.011,.008),.003)
            print_ink("cast","DESK",(0,-.016,.139),.163,.043,"Sans",.001)
            rod("cast",(0,-.125,.133),(0,-.125,.169),.058,18)
            rod("cream",(0,-.125,.165),(0,-.125,.182),.039,18)


def facade(p,paint):
    h=sum(row["height"] for row in p["floors"])
    w=p["width"]
    group("Crown")
    for y,d,t in ((h-.09,.178,.088),(h,.232,.114),(h+.153,.293,.214),(h+.294,.353,.071)):
        box(paint,(0,y,d/2-.008),(w,t,d),.004)
    narrow=p["service"]["layout"]=="narrow"
    face=p["service"]["trade"]=="laundry"
    if not narrow:
        n=ceil(w/(.532 if face else .784))
        for j in range(n):
            x=-w/2+(j+.5)*w/n
            box("cream" if face else "cast",(x,h+.119,.293),(.194,.146,.134),.004)
            if not face:
                box("umber_stone",(x,h-.049,.176),(.154,.237,.204),.005)
    if not face or narrow:
        span=4.842 if narrow else 6.722
        step=.326 if narrow else .493
        stock("brick",(0,h+.583,-.142),(span,.681,.282))
        box("granite",(0,h+.941,-.107),(span+.129,.103,.421),.007)
        box(paint,(0,h+.586,.059),(span-.147,.416,.144),.007)
        print_ink("cream",p["title"].upper(),(0,h+.594,.137),span-.512,.262,"Serif",.003)
        for side in SIDES:
            x=side*(span/2+step/2)
            box("granite",(x,h+.541,-.068),(step+.061,.578,.466),.008)
            box("umber_stone",(x,h+.832,-.068),(step+.118,.075,.512),.005)
    group("Trim")
    for row in p["floors"][1:]:
        y=row["y"]
        box("granite",(0,y-.089,.043),(w,.175,.111),.004)
        if row["id"]=="lease1":
            box("umber_stone",(0,y-.211,.079),(w,.113,.196),.005)
    # A later service frontage has vertical masonry piers. The older parcel
    # office uses iron rails under paired keys at the street windows.
    for o in p["openings"]:
        if o["wall"]!="front" or o["kind"]!="window":continue
        x,y,span=o["u"],o["at"][1],o["width"]
        top=y+o["height"]
        if face:
            for side in SIDES:
                box("granite",(x+side*(span/2+.081),y+o["height"]*.5,.059),
                    (.097,o["height"],.157),.003)
            box("umber_stone",(x,top+.181,.089),(span+.389,.067,.215),.004)
        elif o["floor"]=="street":
            d=span*.5+.15
            for v in (y+.055,y+.474):
                bend("cast",[(x-d,v,-.012),(x-d,v,.271),(x+d,v,.271),(x+d,v,-.012)],.022,.06,9)
            for i in range(12):
                u=x+span*(i/11-.5)
                rod("cast",(u,y+.063,.271),(u,y+.467,.271),.012,8)
        if o["floor"]=="street" or o["floor"]=="lease4":
            box("granite",(x,top+.116,.117),(.19,.229,.098),.004)
    hood(p,paint)
    # Retaining piers mark the return behind each gate. Corners and courts
    # carry a different sill schedule from the public street windows.
    for row in p["walls"]:
        if row["floor"]!="street" or row["thickness"]!=.30:continue
        if row["face"]=="front" or row["id"].endswith("_core"):continue
        if row["face"] in p["party"] and not row["id"].endswith("_return"):continue
        span=row["span"]
        with local((row["x"],0,row["z"]),ry(ANGLES[row["face"]])):
            for y in (p["service"]["rise"]-.194,h-.235):
                box("umber_stone",(0,y,.023),(span,.135,.101),.004)
                box("granite",(0,y+.107,.039),(span,.097,.154),.004)
            for side in SIDES:
                u=side*(span*.5-.176)
                stock("brick",(u,h/2,.041),(.293,h,.119))
                for v in p["floors"]:
                    y=v["y"]
                    box("granite",(u,y+.034,.056),(.353,.151,.142),.005)


def hardware(p,paint):
    group("Tenant")
    flats={}
    for level,f in enumerate(p["floors"],1):
        keys=[r["id"] for r in p["rooms"] if r["use"]=="flat" and r["floor"]==f["id"]]
        for i,key in enumerate(keys):
            flats[key]=str(level)+chr(65+i)
    for o in p["openings"]:
        if o["floor"]!="street" or o["kind"] not in ("passage","door") or o["a"]=="exterior":continue
        if "street_gallery" not in (o["a"],o["b"]):continue
        x=o["at"][0]
        face=o["a"]=="street_gallery"
        with local((x,0,o["at"][2]),ry(0 if face else pi)):
            if o["state"]=="sealed":
                z=.078 if face else .101
                box(paint,(0,1.677,z),(.501,.207,.045),.006)
                text=flats.get(o["a"],"STAIR" if o["b"].endswith("stair") else "WATER")
                print_ink("gilt",text,(0,1.677,z+.026),.351,.094,"Serif",.001)
                if not face:
                    for v in (.44,1.13,1.894):
                        box("umber",(0,v,.084),(1.009,.504,.057),.009)
                    rod("gilt",(.434,.94,.089),(.434,.94,.18),.039,12)
            else:
                key=o["b"] if face else o["a"]
                y=2.567
                z=.167 if face else .106
                box("walnut",(0,y,z),(1.199,.235,.066),.004)
                label={"street_right_store":"SERVICE","lobby":"LOBBY","repair":"WORKROOM",
                       "parcels":"POST","office":"RENT","laundry":"LAUNDRY"}[key]
                print_ink("cream",label,(0,y,z+.035),1.033,.093,"Sans",.001)
    return list(flats.values())


def mail(labels,paint):
    # Hinged doors hang inside a bent lip. The retired lock still carries
    # a paper tag and the last run of blanks has closed steel faces.
    group("Boxes")
    box("cast",(0,.969,-.044),(3.691,1.938,.334),.014)
    box("steel",(0,1.92,-.022),(3.706,.047,.399),.007)
    columns=8
    rows=ceil(len(labels)/columns)
    span=1.309/rows
    for i in range(columns*rows):
        x=((i%columns)-3.5)*.451
        y=1.813-span*(i//columns+.5)
        if i>=len(labels):
            box("mat",(x,y,.137),(.441,span-.015,.037),.004)
            continue
        box(paint,(x,y,.137),(.44,span-.015,.042),.005)
        box("soot",(x,y+.062,.163),(.359,.029,.012),.003)
        box("steel",(x,y+.084,.178),(.373,.023,.037),.003)
        box("gilt",(x-.112,y-.044,.165),(.139,.069,.018),.003)
        print_ink("cast",labels[i],(x-.112,y-.043,.176),.11,.042,"Sans",.001)
        rod("steel",(x+.151,y-.046,.148),(x+.151,y-.046,.191),.023,14)
        box("cast",(x+.151,y-.046,.191),(.006,.039,.005))
    for x in (-1.293,.034,1.247):
        box("steel",(x,.239,.133),(1.17,.286,.039),.005)
        for n in range(6):box("cast",(x,.178+.027*n,.157),(1.033,.012,.012),.002)


def terminal():
    group("Records")
    box("cast",(.039,.808,-.302),(.369,.041,.301),.008)
    box("steel",(.039,.941,-.307),(.061,.303,.054),.005)
    box("cast",(.039,1.142,-.309),(.573,.365,.104),.017)
    box("pine",(.039,1.142,-.257),(.534,.313,.014),.005)
    print_ink("cream","FIELD  OS",(.039,1.177,-.247),.393,.052,"Sans",.001)
    print_ink("cream","FLOOR  PLAN",(.039,1.081,-.247),.334,.029,"Sans",.001)
    box("steel",(.039,.805,.194),(.511,.033,.197),.007)
    box("soot",(.039,.821,.194),(.487,.011,.168),.002)
    for row in range(5):
        # Tapering the last key in each row leaves a raised return key,
        # and a single long bar is reserved for the thumb.
        z=.129+row*.032
        for i in range(16):
            if row==4 and 3<=i<=10 or row in (1,2) and i==12:continue
            x=.039+(i-7.5)*.0301
            key="wine" if i==row==0 else "cast"
            box(key,(x,.835,z),(.027,.018,.028),.002)
            if row in (1,2,3):
                box("steel",(x-.004,.844,z-.003),(.008,.001,.005),.0003)
    box("cast",(.039-.0301,.835,.257),(.238,.018,.028),.002)
    box("steel",(.039+4.5*.0301,.835,.177),(.027,.018,.059),.002)
    box("cast",(.039,.825,.095),(.027,.013,.022),.002)
    bend("cast",[(.039,.824,.096),(.039,.817,.071),(.121,.797,.039),(.186,.797,-.043),
                (.191,.797,-.251),(.192,1.011,-.287)],.005,.019,8)
    for i in range(4):
        box("steel",(-.197+i*.032,.976,-.253),(.021,.011,.007),.002)
    rod("opal",(.264,.976,-.262),(.264,.976,-.246),.006,12)
    solid("metal",(.039,1.061,-.309),(.573,.546,.121))


def builtins(p,labels,paint):
    for f in p["builtins"]:
        with local(f["at"],ry(radians(f["yaw"]))):
            if f["id"]=="boxes":
                mail(labels,paint)
            else:
                group("Laundry")
                washer(int(f["id"][-1])+3)
                bend("steel",[(-.269,.935,-.38),(-.269,.935,-.559),(-.269,1.724,-.559),
                             (-.269,1.724,-.634)],.026,.065,10)
                ring("cast",(-.269,1.724,-.587),Z,.053,.011,16)
            solid("metal",f["center"],f["size"])
    desk=next(f for f in p["fixtures"] if f["id"]=="ledger")
    with local(desk["at"],ry(radians(desk["yaw"]))):
        terminal()


def build(p):
    if p["access"]=="inaccessible":
        from court_closed_build import build as compile_private
        return compile_private(p)
    paint="cast" if p["service"]["layout"]=="narrow" else (
          "pine" if p["service"]["trade"]=="laundry" else "wine")
    floorplates(p)
    walls(p)
    cappings(p)
    facade(p,paint)
    labels=hardware(p,paint)
    builtins(p,labels,paint)
