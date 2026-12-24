"""Frame-mounted shop shutters, exposed carriage bays and fitted winding rooms."""
from math import ceil,pi,radians
from city_build import (ANGLES,V,X,Y,Z,SIDES,beam,bend,box,doorway,group,lathe,lettering,
                        local,ring,rod,rx,ry,sash,solid,stock)
from counter_sites_build import foundation_grille,old_steps,slab
from counter_variants_build import shop_door
from neighborhood_hall_build import floor
from trade_interiors import flight
from workshop_furnish_build import desk,winder


def shutter(p,o):
    """A rolled galvanized curtain retained in steel guides with an inside keeper."""
    w,h=o["width"],o["height"]
    color=p["plant"]["ink"]
    group("Shutter")
    with local((o["u"],0,0)):
        stock("cast",(0,h*.5,-.177),(w+.073,h,.057),.006,collision="metal")
        pitch=h/30
        for i in range(30):
            y=(i+.5)*pitch
            box("steel" if i not in (2,3,26) else color,(0,y,-.136),
                (w,pitch+.002,.044),.004,rx(.112))
            box("cast",(0,y-.037,-.109),(w,.014,.016),.003)
            for s in SIDES:
                x=s*(w*.5-.077)
                rod("steel",(x,y,-.132),(x,y,-.085),.012,8)
        for s in SIDES:
            x=s*(w*.5+.041)
            box("cast",(x,h/2,-.154),(.148,h,.441),.009)
            box(color,(x,h/2,.077),(.063,h,.037),.005)
            for j in range(7):
                y=.165+j*.496
                rod("steel",(x,y,.085),(x,y,.109),.017,6)
            x=s*(w*.5-.214)
            box("cast",(x,.514,-.225),(.452,.176,.053),.004)
            rod("steel",(x-.259,.516,-.265),(x+.259,.516,-.265),.023)
            bend("steel",[(x-s*.168,.627,-.144),(x-s*.168,.627,-.022),
                          (x+s*.112,.627,-.022),(x+s*.112,.627,-.144)],.019,.052)
            box("cast",(s*(w*.5+.093),3.523,-.397),(.052,.423,.532),.006)
        box(color,(0,3.538,-.41),(w+.207,.433,.497),.013)
        box(color,(0,1.713,-.079),(.964,.417,.092),.009)
        lettering("cream",p["plant"]["sign"],(0,1.779,-.032),.764,.127,"Sans",.008)
        lettering("cream","BAY   "+str(int(o["id"].split("_")[-1])+1),(0,1.595,-.032),.447,.067,"Sans",.007)
        box("cast",(0,.066,-.165),(w,.132,.144),.006)
        box("steel",(0,.019,-.14),(w,.038,.563),.005)
        # The old freight dock stays up at sill height. Keep it distinct from
        # the surveyed public ramp and clear of the carriageway.
        drop=max(p["plant"]["grade"]["floor_clearance_m"])+.276
        box("granite",(0,-.063,.114),(w+.123,.129,.349),.006)
        stock("brick",(0,-drop*.5,.108),(w+.097,drop,.277),collision="concrete")
        for s in SIDES:
            x=s*(w/2-.167)
            box("cast",(x,-.074,.276),(.243,.167,.083),.011)
            for u in SIDES:
                rod("steel",(x+.081*u,-.064,.306),(x+.081*u,-.064,.329),.013,6)


def wall(p,r):
    level=next(a for a in p["floors"] if a["id"]==r["floor"])
    y,t=level["y"],r["thickness"]
    high=level["height"]+y
    exterior=t>.24
    def panel(a,b,base,top):
        if min(b-a,top-base)<.00001:
            return
        x,z,h=(a+b)*.5,(base+top)*.5,top-base
        group("Shell")
        stock("brick" if exterior else "plaster",(x,z,-t/2),(b-a,h,t),collision="concrete")
        group("Interiors")
        if exterior:
            stock("plaster" if y else "wash",(x,z,-t-.004),(b-a,h,.008))
            if base==0 and h>.47:
                stock("umber_stone",(x,.177,.017),(b-a,.354,.034))
                box("granite",(x,.35,.019),(b-a,.067,.072),.004)
        if base==y:
            for face in ([-t] if exterior else [-t,0]):
                sign=-1 if face else 1
                box("walnut",(x,y+.082,face+.014*sign),(b-a,.164,.041),.004)
                box("cast",(x,y+.17,face+.017*sign),(b-a,.037,.041),.002)
    with local((r["x"],0,r["z"]),ry(ANGLES[r["face"]])):
        left=-r["span"]/2
        for o in sorted((v for v in p["openings"] if v["run"]==r["id"]),key=lambda q:q["u"]):
            x,b,w,h=o["u"],o["at"][1],o["width"],o["height"]
            extra=.052 if o["kind"] in ("door","passage") else 0
            a,c=x-w*.5-extra,x+w*.5+extra
            panel(left,a,y,high)
            panel(a,c,y,b)
            panel(a,c,b+h+extra,high)
            if o["id"].startswith("shutter_"):
                shutter(p,o)
            elif o["id"]=="shop" and o["state"]=="sealed":
                shop_door(o,False)
            elif extra:
                doorway(o,t)
            else:
                sash(dict(o,floor="street"))
                group("Tenancy")
                box("walnut",(x,b-.014,-.334),(w+.172,.058,.116),.005)
                for s in SIDES:
                    box("walnut",(x+s*(w*.5+.031),b+h*.5,-.312),(.083,h+.041,.059),.006)
                closed=p["access"]=="inaccessible" or bool(y and p["access"]=="partial")
                length=h-.081 if closed else .178+.091*(p["seed"]%4)
                box("linen",(x,b+h-length/2,-.359),(w+.072,length,.024),.003)
                rod("walnut",(x-w/2,b+h-length,-.359),(x+w/2,b+h-length,-.359),.017,12)
                if closed:
                    box("mat",(x,b+h/2,-.425),(w+.061,h+.057,.069))
            left=c
        panel(left,r["span"]/2,y,high)


def entrance(p,o):
    color=p["plant"]["ink"]
    width=p["width"]
    x,w=o["u"],o["width"]
    group("Transfer")
    h=p["floors"][0]["height"]-.799
    box("cast",(0,h+.325,.047),(width,.59,.205),.006)
    box(color,(0,h+.324,.151),(width-.104,.493,.094),.005)
    for sign in SIDES:
        y=h+.325+sign*.291
        box("steel",(0,y,.132),(width,.081,.276),.004)
        for i in range(ceil(width/.438)):
            u=(i+.5)*width/ceil(width/.438)-width*.5
            rod("cast",(u,y,.259),(u,y,.292),.017,6)
    lettering("cream",p["title"].upper(),(0,h+.318,.2),min(width*.813,len(p["title"])*.363),.285,"Sans",.015)
    if o["state"]!="sealed":
        box("walnut",(x,2.548,.109),(w+.117,.142,.098),.007)
        lettering("cream","SERVICE",(x,2.547,.159),w*.61,.078,"Serif",.007)
    box("steel",(x,2.895,.283),(w+.261,.063,.677),.007,rx(.092))
    box("cast",(x,2.832,.441),(.557,.062,.262),.007)
    box("opal",(x,2.784,.441),(.487,.057,.183),.01)
    if o["state"]=="conditional":
        with local(o["reader"]):
            box("cast",(0,0,-.065),(.229,.445,.155),.009)
            box("steel",(0,0,.012),(.207,.402,.036),.006)
            box(color,(0,.093,.033),(.179,.129,.011),.004)
            lettering("cream","CREW",(0,.094,.039),.141,.048,"Sans",.004)
            for i in range(3):
                for j in range(3):
                    box("cast",((i-1)*.056,-.028-.049*j,.034),(.043,.039,.022),.004)
            rod("steel",(0,.111,-.093),(0,2.033,-.093),.02,14)
            for j in range(3):
                box("cast",(0,.45+.51*j,-.093),(.122,.044,.077),.004)


def structure(p):
    """Ellet, Todd and Lawrence joint. Bearing saddle, paired bolts and corbels."""
    high=p["floors"][0]["clear"]
    group("Framing")
    for a,b,z in p["plant"]["beams"]:
        stock("walnut",((a+b)*.5,high-.163,z),(b-a,.326,.252),.008)
        for x in (a+.063,b-.063):
            box("redstone",(x,high-.392,z),(.173,.142,.329),.007)
            box("cast",(x,high-.318,z),(.194,.033,.351),.005)
    for x,z in p["plant"]["posts"]:
        h=high-.546
        stock("walnut",(x,h*.5,z),(.314,h,.312),.011,collision="wood")
        box("cast",(x,.095,z),(.364,.19,.366),.01)
        box("walnut",(x,h+.103,z),(1.316,.242,.341),.009)
        for s in SIDES:
            beam("walnut",(x+s*.099,h-.588,z),(x+s*.702,h+.089,z),.183,.171,.009)
            box("cast",(x,h+.075,z+s*.181),(.286,.546,.03),.004)
            box("cast",(x,h+.095,z+s*.186),(1.027,.069,.027),.003)
            for y in (h-.077,h+.268):
                rod("steel",(x,y,z+s*.182),(x,y,z+s*.218),.03,6)
            for u in SIDES:
                rod("steel",(x+.441*u,h+.095,z+s*.187),(x+.441*u,h+.095,z+s*.218),.023,6)
    for room in p["rooms"]:
        if room["floor"]!="street" or room["id"]=="hall" or not room["reachable"]:
            continue
        l,b,e,f=room["rect"]
        for sign in SIDES:
            x=e-.069 if sign>0 else l+.069
            for j in range(2):
                y=high-.613-j*.081
                rod("steel",(x,y,b),(x,y,f),.021,10)
            for i in range(ceil((f-b)/1.473)):
                z=b+(i+.5)*(f-b)/ceil((f-b)/1.473)
                box("cast",(x,high-.654,z),(.151,.153,.041),.004)
        if room["id"]=="work":
            x=e-.069 if p["plant"]["hand"]>0 else l+.069
            if "east_loft" in p["plant"]:
                f-=2.591
            bend("steel",[(x,1.393,f-6.217),(x,high-.613,f-6.217),(x,high-.613,f-6.889)],.021,.128)


def roof(p,front,depth,h,top):
    group("Roof")
    w=p["width"]/2
    d=depth-front
    angle=rx(-.009)
    stock("roof",(0,h+.062+.0045*d,-front-d/2),(w*2-.197,.136,d-.157),axes=angle)
    count=ceil((2*w-.474)/.621)
    for i in range(count):
        x=(i+.5-count/2)*(2*w-.474)/count
        box("steel",(x,h+.135+.0045*d,-front-d/2),(.027,.017,d-.286),.002,angle)
    for s in SIDES:
        for j in range(3):
            z=-front-d*(j+.5)/3
            high=.674-j*.117
            stock("brick",(s*(w-.126),h+high*.5,z),(.252,high,d/3))
            box("granite",(s*(w-.126),h+high+.037,z),(.303,.078,d/3),.006)
        x=s*(w-.476)
        rod("cast",(x,h+.089,-depth+.438),(x,h+.168,-depth+.438),.173,16)
        for radius in (.059,.097,.136):
            ring("steel",(x,h+.162,-depth+.438),Y,radius,.011,16)
        for j in range(ceil(d/11.7)):
            z=-front-(j+.5)*d/ceil(d/11.7)
            y=h+.121+.009*(depth+z)
            x=s*(w-1.123)
            box("steel",(x,y,z),(.739,.093,.742),.008,angle)
            lathe("steel",(x,y,z),Y,[(0,.279),(.127,.237),(.164,.298),(.199,.298),
                  (.226,.172),(.549,.172),(.564,.289),(.711,.287),(.829,.032)],24)
            for i in range(3):
                ring("cast",(x,y+.283+i*.099,z),Y,.178,.012,22)
    stock("brick",(0,h+.218,-depth+.121),(w*2-.504,.436,.242))
    box("granite",(0,h+.468,-depth+.121),(w*2-.504,.067,.284),.005)
    if not top:
        return
    stock("brick",(0,h+.324,-.124),(w*2-.504,.648,.248))
    box("granite",(0,h+.693,-.124),(w*2-.504,.096,.305),.007)
    for j in range(ceil(w*2/.214)):
        x=(j+.5)*w*2/ceil(w*2/.214)-w
        box("redstone",(x,h+.159,.071),(.143,.282,.159),.004)
    for y,mat,size in ((.006,"granite",.116),(.338,"brick",.159),(.466,"granite",.211)):
        box(mat,(0,h+y,size*.5-.019),(w*2,.113,size),.005)


def decks(p):
    w,d=p["width"]/2,p["depth"]
    info=p["plant"]
    h=p["floors"][0]["height"]
    height=max(info["grade"]["floor_clearance_m"])+.319
    group("Grade")
    stock("brick",(0,-height*.5-.016,-d*.5),(2*w,height,d),collision="concrete")
    stock("paving",(0,-.011,-d*.5),(2*w,.023,d))
    stair=p["stairs"][0]
    if stair["state"]=="open":
        a,b,c,_=stair["rect"]
        if a<0:
            l,r=-w+.05,c
            floor(p,h,c,w-.053,-d+.053,-.05)
        else:
            l,r=a,w-.05
            floor(p,h,-w+.053,a,-d+.053,-.05)
        floor(p,h,l,r,-d+.053,b)
        floor(p,h,l,r,info["split"]-.16,-.05)
        box("walnut",((l+r)/2,h-.166,b-.044),(r-l,.331,.09),.005)
        flight(p)
    else:
        floor(p,h,-w+.05,w-.05,-d+.05,-.05)
    high=h+p["floors"][1]["height"]
    loft=info["loft"]
    if "east_loft" in info:
        # Cap each side of the cross shop at its own bearing elevation.
        start=info["east_loft"]
        floor(p,high,start+.054,w-.05,-loft+.05,-.05)
        for a,b,y in ((-w,start,h),(start,w,high)):
            with local(((a+b)/2,0,0)):
                roof(dict(p,width=b-a),0,d,y,True)
        # Deep brick plinth on the downhill alley wall. Service vents and
        # capped cast iron ties sit above the highest surveyed alley grade.
        with local((w,0,-d/2),ry(ANGLES["east"])):
            for i in range(4):
                x=(i-1.5)*(d-.821)/4
                foundation_grille(x,-.91,1.354)
                for u in (-1,1):
                    box("cast",(x+u*.897,-.91,.039),(.172,.389,.063),.009)
                    rod("steel",(x+u*.897,-.91,.044),(x+u*.897,-.91,.105),.051,6)
        return
    floor(p,high,-w+.05,w-.05,-loft+.05,-.05)
    roof(p,0,loft,high,True)
    if d>loft:
        roof(p,loft,d,h,False)


def fit(p):
    for f in p["fixtures"]:
        if not f["asset"].startswith("joinery/"):
            continue
        with local(f["at"],ry(radians(f["yaw"]))):
            if f["id"]=="winding":
                winder()
                # A fresh shop ticket held over the sample form by the same clip.
                # Leave the clip hinge, backing and lower signature rows exposed.
                with local((-1.162,.91,.231),ry(.079)@rx(-pi/2)):
                    box("linen",(0,.078,.0152),(.21,.094,.0018),.0006)
                    box(p["plant"]["ink"],(0,.097,.0165),(.189,.037,.0014),.0004)
                    lettering("cream","JOB  "+str(p["plant"]["order"]),(0,.097,.0176),
                              .119,.019,"Sans",.0012)
                    lettering("cast",p["plant"]["call"][0],(-.018,.053,.0166),
                              .117,.016,"Sans",.0012)
                    box("wine",(.069,.051,.0167),(.024,.008,.001),.0002)
            elif f["id"]=="dispatch":
                desk(p["plant"]["sign"],p["plant"]["ink"])
                # Perforated repair slips under the weighted hinge, to the
                # clerk's right. This tenancy has its own shop docket.
                group("Dispatch")
                with local((.694,1.035,.092),ry(.116)):
                    box("walnut",(0,.006,0),(.336,.012,.414),.004)
                    box("cream",(0,.014,0),(.289,.008,.391),.001)
                    box("steel",(0,.023,-.169),(.217,.013,.056),.003)
                    lettering("cast",p["title"].upper(),(0,.019,-.102),.252,.022,"Sans",.002,rx(-pi/2))
                    for i in range(6):
                        box("cast",(-.024,.019,-.043+i*.031),(.199,.002,.003))
                        box("wine",(.085,.019,-.043+i*.031),(.013,.002,.008))
                for j in range(2):
                    x=-.972+.174*j
                    lathe("cast",(x,1.035,-.122),Y,[(0,.072),(.047,.072),(.049,.06),(.163,.06),(.176,.023)],16)
                    ring("gilt",(x,1.099,-.122),Y,.059,.005,16)


def build(p):
    for run in p["walls"]:
        wall(p,run)
    door=next(o for o in p["openings"] if o["id"]=="shop")
    decks(p)
    entrance(p,door)
    surface=dict(p,counter=p["plant"])
    if p["access"]=="inaccessible":
        old_steps(surface,door)
        return
    if "steps" in p["aprons"][0]:
        from site_flight_build import stairs
        stairs(door["u"],p["aprons"][0],max(p["plant"]["grade"]["floor_clearance_m"]))
        for o in p["openings"]:
            if o["id"].startswith("shutter_"):
                # Set into the raised loading sill, outboard of the wall.
                with local((o["u"],0,.2465)):
                    foundation_grille(0,-.81,min(o["width"]*.42,1.231))
    else:
        slab(surface,door)
    structure(p)
    fit(p)
