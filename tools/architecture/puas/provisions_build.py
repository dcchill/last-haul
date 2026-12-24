"""Packet Provisions, at the change of grade on Fifteenth.

The projected body of the oriel rests on bolted iron knees.
The glazed cabinet stops at the return. Shadecloth gives way to a fixed
railway canopy over the clerk's entry and the shuttered delivery dock.
"""
from math import pi,cos,sin
from city_build import (ANGLES, X,Y,Z,SIDES, apron,beam,bend,box,flat_roof,group,lathe,
    lettering,local,ring,rod,rx,ry,section,solid,stock,till_print)
from corner_store_build import masonry,canopy


def sections(p):
    w,d=p["width"]/2,p["depth"]
    group("Shell")
    stock("brick",(0,-.705,-d*.5),(2*w,1.388,d),collision="concrete")
    group("Interiors")
    stock("tile",(0,-.005,-d*.5),(2*w-.027,.018,d-.027))
    for i,f in enumerate(p["floors"]):
        top=f["y"]+f["height"]
        group("Deck")
        stock("plaster",(0,top-.155,-d/2),(2*w-.274,.29,d-.274),collision="concrete")
        stock("wood",(0,top-.005,-d/2),(2*w-.284,.01,d-.284))
        if i:
            continue
        for z in (-3.019,-7.157,-11.18,p["cross"]-3.274,-22.003):
            box("walnut",(0,top-.414,z),(2*w-.574,.23,.208),.006)
            for s in SIDES:
                x=s*(w-.412)
                box("cast",(x,top-.571,z),(.256,.195,.245),.005)
                beam("walnut",(x,top-1.124,z),(x-s*.821,top-.477,z),.103,.126,.004)
    flat_roof(p)
    group("Service")
    # The western end of the alley drops farther from floor height.
    x=-w+.346
    bend("pine",[(x,-.32,-d-.372),(x,-.391,-d-.396),(x,-.985,-d-.396),
                 (x,-1.109,-d-.613)],.074,.081,16)
    box("cast",(x,-.776,-d-.159),(.197,.064,.336),.006)
    ring("steel",(x,-.776,-d-.396),Y,.082,.012,18)
    # Two stair returns are visible behind the half-shaded high light.
    group("Tenancy")
    for i,f in enumerate(p["floors"][:2]):
        z0=p["cross"]-.384
        for j in range(26):
            z=z0-(j if j<13 else 25-j)*.324
            x=5.252 if j<13 else 3.742
            y=f["y"]+(j+1)*f["height"]/26
            box("walnut",(x,y-.083,z),(1.448,.164,.331),.003)
            box("cream",(x,y-.088,z+.149 if j<13 else z-.149),(1.413,.157,.022),.002)
        box("walnut",(4.497,f["y"]+f["height"]*.5-.09,z0-4.737),(2.995,.18,1.375),.004)


def ledge(w,d,h,t,v,key):
    box(key,(v*.5,h,v*.5-.016),(2*w+v,t,v+.032),.006)
    box(key,(w+v*.5-.016,h,-d/2-.018),(v+.032,t,d-.036),.006)


def iron(x):
    lathe("cast",(x,.038,.079),Y,[(0,.144),(.192,.149),(.239,.174),(.281,.169),
        (.309,.125),(.478,.122),(.529,.139),(.592,.111),(3.114,.106),
        (3.241,.132),(3.294,.118),(3.437,.152),(3.502,.18),(3.548,.164),(3.611,.166)],28)
    for j in range(11):
        a=j*pi/10
        rod("pine",(x+.112*cos(a),.629,.079+.112*sin(a)),
            (x+.107*cos(a),3.141,.079+.107*sin(a)),.014,9)
    for y in (.32,.577,3.273,3.486):
        ring("gilt",(x,y,.079),Y,.144 if y>=3.4 else .132,.009,28)
    box("cast",(x,3.662,.087),(.374,.126,.339),.006)


def oriel(p):
    # Original folded copper corner case, plant junctions concealed behind a tin parapet.
    w=p["width"]/2
    base=p["floors"][1]["y"]
    cap=sum(f["height"] for f in p["floors"])
    group("Oriel")
    with local((w,0,-1.865),ry(pi*.5)):
        for s in SIDES:
            x=s*.764
            box("cast",(x,4.135,.079),(.155,.723,.168),.007)
            beam("cast",(x,3.869,.112),(x,4.482,.871),.103,.126,.006)
            ring("cast",(x,4.301,.366),X,.141,.017,28)
            for y in (3.934,4.336):
                rod("steel",(x,y,.13),(x,y,.195),.023,8)
        for level in [base,p["floors"][2]["y"],cap]:
            for dy,height,dep,key in [(-.109,.16,.942,"cast"),(.058,.212,.884,"pine"),
                                      (.214,.105,1.035,"cast"),(.337,.132,1.071,"pine")]:
                box(key,(0,level+dy,dep/2),(2.122,height,dep+.014),.011)
        for f in p["floors"][1:]:
            y=f["y"]
            h=f["height"]
            for z in (0.,.858):
                for side in SIDES:
                    box("pine",(side*.951,y+h*.5,z+.024),(.112,h,.131),.006)
            for x,z,angle,size,n in [(0,.888,0,1.907,3),(-.949,.446,-pi/2,.828,1),(.949,.446,pi/2,.828,1)]:
                with local((x,y,z),ry(angle)):
                    for v in (.609,h-.376):
                        box("pine",(0,v,0),(size,.589,.101),.005)
                        box("cast",(0,v,.054),(size-.134,.353,.024),.005)
                        box("pine",(0,v,.074),(size-.229,.289,.027),.003)
                    box("glass",(0,h*.5,0),(size,h-1.45,.016))
                    for j in range(n+1):
                        box("cast",(size*(j/n-.5),h*.5,0),(.049,h-1.197,.092),.003)
                    for v in (.951,h-.887,h-1.411):
                        box("cream",(0,v,.007),(size,.057,.087),.003)
        box("pine",(0,cap+.576,.449),(2.21,.373,1.043),.012)
        for j in range(7):
            box("cast",((j-3)*.326,cap+.608,.996),(.137,.345,.116),.004)
        box("steel",(0,cap+.783,.462),(2.329,.105,1.144),.008)
        from forms import bridge
        rings=[]
        for dh,k in ((0,1),(.055,.93),(.143,.888),(.285,.851),(.398,.797),(.514,.712),(.648,.549),(.747,.438)):
            rings.append([(x*1.13*k,cap+.836+dh,.455+z*.534*k)
                          for x,z in [(-1,-1),(-1,1),(1,1),(1,-1)]])
        bridge("pine",rings)
        for a,b in zip(rings,rings[1:]):
            for u,v in zip(a,b):
                rod("cast",u,v,.019,10)
        box("cast",(0,cap+1.613,.455),(1.082,.072,.516),.009)


def elevations(p):
    w,d=p["width"]/2,p["depth"]
    top=sum(f["height"] for f in p["floors"])
    for r in p["walls"]:
        masonry(p,r)
    group("Entablature")
    for y,t,v,key in ((3.741,.094,.279,"cast"),(4.014,.462,.164,"pine"),
                    (4.278,.086,.284,"cast"),(4.369,.096,.367,"steel"),
                    (p["floors"][2]["y"]-.048,.134,.113,"granite"),(top-.341,.091,.154,"cast"),
                    (top-.213,.166,.122,"pine"),(top+.028,.168,.253,"cast"),
                    (top+.158,.113,.412,"pine"),(top+.247,.074,.487,"steel")):
        ledge(w,d,y,t,v,key)
    for width,x,z,yaw in [(2*w,0,0,0),(d,w,-d/2,pi/2)]:
        with local((x,0,z),ry(yaw)):
            count=round(width/.426)
            for i in range(count):
                u=width*((i+.5)/count-.5)
                box("cast",(u,top-.099,.182),(.149,.228,.212),.006)
                box("pine",(u,top-.189,.148),(.114,.086,.161),.005,rx(-.272))
    for x in (-5.847,-2.911,.031,2.944,5.74):
        iron(x)
    lettering("cream","PACKET   PROVISIONS",(-1.38,4.014,.173),8.493,.303,"Serif",.008)
    lettering("cream","FIFTEENTH",(4.391,4.018,.173),2.206,.226,"Serif",.006)
    with local((w,0,-6.31),ry(pi/2)):
        lettering("cream","PACKED    LUNCHES",(0,4.014,.174),7.363,.288,"Serif",.007)
        for z in (-5.179,-1.766,1.766,5.179):
            iron(z)
        for x in (-3.53,0,3.53):
            canopy(x,2.909,.734,1.082)
    group("Alley")
    with local((0,0,-d),ry(pi)):
        for u in (-4.993,3.551):
            box("cast",(u,2.701,.012),(.187,.297,.046),.006)
            rod("steel",(u,2.701,.028),(u,2.701,.106),.057,8)
        for j in range(7):
            x=1.861+.139*j
            rod("cast",(x,1.067,.168),(x,3.394,.168),.015)
            rod("cast",(x+2.237,1.067,.168),(x+2.237,3.394,.168),.015)
        for x in (2.472,4.709):
            for y in (1.089,3.326):
                box("cast",(x,y,.112),(1.478,.077,.183),.006)
        # Recessed dock bumpers and a shut roller screen at the freight door.
        for j in range(25):
            box("steel",(-1.551,.075+j*.105,.058),(2.322,.101,.048),.007)
        for s in SIDES:
            x=-1.551+1.272*s
            box("cast",(x,1.427,.065),(.171,2.863,.194),.008)
            box("soot",(x,.247,.178),(.208,.688,.21),.015)
        box("pine",(-1.551,1.584,.083),(1.623,.328,.064),.006)
        lettering("cream","PACKET   /   IN",(-1.551,1.584,.119),1.372,.171,"Sans",.005)
    oriel(p)


def details(p):
    group("Fascia")
    w,d=p["width"]/2,p["depth"]
    for x,y,z in p["lamps"]:
        normal=0 if z>0 else (pi/2 if x>w else pi)
        with local((x,y,z),ry(normal)):
            box("pine",(0,.122,-.346),(.211,.316,.109),.009)
            bend("cast",[(0,.176,-.376),(0,.176,0),(0,.068,0)],.022,.063,14)
            lathe("cast",(0,.052,0),Y,[(-.055,.195),(-.036,.194),(.014,.115),(.037,.09),(.078,.031)],28)
            lathe("opal",(0,0,0),Y,[(-.123,.019),(-.105,.046),(-.073,.063),(-.001,.077)],24)
    with local((4.386,0,0)):
        box("cast",(0,2.837,.067),(1.917,.286,.177),.007)
        lettering("cream","RAIL   ORDERS",(0,2.833,.16),1.627,.148,"Sans",.004)
        box("pine",(0,3.297,.615),(2.221,.157,1.308),.008,rx(.043))
        box("steel",(0,3.271,1.241),(2.241,.173,.067),.005)
        for s in SIDES:
            x=s*.952
            beam("cast",(x,3.678,.012),(x,3.33,1.111),.021,.022,.003)
            # Brass rail drops with the sloping apron. Keep the outer tread visible.
            bend("gilt",[(x,.004,.081),(x,.979,.081),(x,.425,1.876),(x,-.616,1.876)],.034,.096,18)
            for j in range(3):
                z=.081+.8975*j
                box("cast",(x,-.026-.308*z,z),(.138,.123,.139),.006,rx(.296))
                rod("cast",(x,-.308*z,z),(x,.942-.308*z,z),.024,14)
                ring("gilt",(x,.103-.308*z,z),Y,.031,.008,18)
    with local((w,0,p["cross"]-2.125),ry(pi/2)):
        box("pine",(0,3.163,.076),(2.344,.389,.153),.009)
        lettering("cream","LEASES   CLOSED",(0,3.154,.159),1.922,.167,"Serif",.004)
        for i in range(3):
            box("granite",(0,-.099-i*.138,.166+.298*i),(1.94,.198,.345),.005)
            box("cast",(0,-.027-i*.138,.328+.298*i),(1.854,.043,.026),.004)
    for o in p["openings"]:
        if o["kind"]!="shopfront":
            continue
        # Display trays are built onto the shelf just inside the sash, out of the queue.
        x,y,z=o["at"]
        with local((x,0,z),ry(ANGLES[o["wall"]])):
            group("Merchandise")
            for j in range(3):
                dx=(j-1)*.57
                box("wood",(dx,.548,-.431),(.544,.089,.418),.005)
                lot=(int(o["id"][-1])+int(o["wall"]=="east")+j)%3
                for i in range(6-(j+lot)%3):
                    u=dx+.083*(i-2.5)
                    rod("steel",(u,.593,-.377),(u,.742,-.377),.039,16)
                    rod(("pine","ochre","wine")[lot],(u,.605,-.377),(u,.731,-.377),.04,16)
                    ring("cast",(u,.741,-.377),Y,.037,.003,14)
                    box("cream",(u,.663,-.337),(.041,.025,.004),.001)
                box("plaster",(dx,.546,-.219),(.263,.082,.009),.002)
                lettering("cast",("PEAS","CORN","HAM")[lot],(dx,.546,-.211),.166,.029,"Sans",.001)
    group("Interiors")
    # Short lead runs behind the splashback and plugs in beneath the cupboard.
    counter=next(f for f in p["fixtures"] if f["id"]=="pantry")
    with local(counter["at"],ry(pi/2)):
        box("cream",(-.706,1.178,-.379),(.11,.171,.041),.006)
        box("soot",(-.706,1.173,-.344),(.053,.063,.039),.005)
        bend("soot",[(-.706,1.173,-.329),(-.706,1.173,-.236),
                     (-.779,1.075,-.211),(-.898,1.032,-.209),(-.968,1.035,-.175)],.006,.026,12)
        for y in (1.105,1.244):
            rod("steel",(-.706,y,-.36),(-.706,y,-.35),.005,7)
    for x,y,z,word in [(1.342,2.924,p["cross"],"MEAL   LINE"),
                         (-3.681,2.663,p["cross"]-6.18,"ACCOUNTS"),(.614,2.903,p["cross"]-6.18,"DELIVERY")]:
        box("pine",(x,y,z+.041),(1.418,.272,.084),.009)
        lettering("cream",word,(x,y,z+.088),1.137,.113,"Sans",.004)
        for side in SIDES:
            rod("gilt",(x+side*.649,y,z+.083),(x+side*.649,y,z+.095),.012,9)
    # Clocked coupon rack with returned meal slips behind the ledger.
    with local((-p["width"]/2+.302,1.626,p["cross"]-9.524),ry(pi/2)):
        box("walnut",(0,0,.062),(1.486,.741,.122),.006)
        for j in range(5):
            x=(j-2)*.276
            if j!=3:
                box("linen",(x,.009,.151),(.213,.413,.034),.002,rx(-.008))
                for i in range(4):
                    box("wine",(x,.159-.033*i,.169),(.129,.011,.006))
            box("pine",(x,-.127,.195),(.254,.318,.046),.005)
            box("pine",(x,-.279,.155),(.258,.026,.079),.002)
            for side in SIDES:
                box("pine",(x+side*.123,-.134,.154),(.013,.317,.081),.002)
            lettering("cream",str(42+j),(x,-.135,.219),.147,.083,"Serif",.003)
        lettering("cream","SHIFT   TICKETS",(0,.296,.125),1.151,.072,"Serif",.004)
    till_print(p,"PACKET")


def build(p):
    sections(p)
    elevations(p)
    apron(p["openings"][0],p["aprons"][0])
    details(p)
