"""Millrace Market, street level. No photo projections. Use with city_build.

The exchange built a common iron stand. Individual traders fit the tops,
bring their own shade and return the rolling trucks to the back wall.
"""
from math import cos, pi, radians, sin, tau
from city_build import (SIDES, X, Y, Z, V, beam, bend, box, f, group, lathe, local,
                        part, ring, rod, rx, ry, rz, solid)
from trade_interiors import print_ink

TRADES = {
    "fruit": ("ORCHARD  NO. 3","wine","APPLES","1.25  LB"),
    "coffee": ("KEY  ROAST","cast","DARK","6.50"),
    "seed": ("POTTER  SEED","pine","FINCH","4.25"),
    "bread": ("WYNN  BREAD","umber","RYE","3.25"),
    "canning": ("MAE'S  PANTRY","pine","PLUM","2.10"),
    "cider": ("BOTTLE  SHOP","wine","RETURN","5  CENT"),
    "grain": ("CREEK  MILL","cast","FARINA","1.90"),
    "pots": ("CLAY  WORKS","umber","GLAZED","7.50"),
    "brooms": ("BRUSH  CO.","pine","CORN","5.75"),
    "spice": ("PANTRY  SALT","wine","SALT","1.25")
}


def platen(m,x,z,y,r,h):
    """Wheel-thrown vessel. Keep the foot, rounded lip and real cavity."""
    lathe(m,(x,y,z),Y,[(0,.54*r),(.075*h,.54*r),(.12*h,.48*r),(.31*h,.61*r),
          (.53*h,.83*r),(.76*h,.943*r),(.96*h,r),(h,.983*r),(.994*h,.922*r),
          (.79*h,.865*r),(.49*h,.698*r),(.24*h,.446*r),(.185*h,.304*r)],20)


def scale():
    # Enamel spring scale with opposed dials and a removable pan.
    box("soot",(0,.014,0),(.324,.028,.242),.012)
    box("pine",(0,.049,0),(.344,.056,.255),.02)
    box("steel",(0,.081,0),(.211,.012,.191),.004)
    lathe("pine",(0,.054,0),Y,[(0,.096),(.06,.101),(.115,.093),(.35,.074),(.39,.106)],20)
    lathe("steel",(0,.392,0),Y,[(0,.076),(.013,.079),(.024,.05),(.076,.048),(.081,.118)],20)
    platen("steel",0,0,.471,.233,.089)
    for s in SIDES:
        with local((0,.243,.049*s),ry(pi if s<0 else 0)):
            lathe("cast",(0,0,0),Z,[(0,.134),(.023,.156),(.084,.156),(.11,.142)],36)
            rod("cream",(0,0,.108),(0,0,.115),.137,36)
            ring("gilt",(0,0,.115),Z,.138,.004,36)
            for i in range(-20,21):
                a=i*.128
                box("cast",(.111*sin(a),.111*cos(a),.1159),
                    (.0025,.024 if i%4==0 else .009,.0012),0,rz(-a))
            for j in range(5):
                a=(j-2)*1.024-(.143 if j==0 else 0)
                print_ink("cast",str(2*j),(.081*sin(a),.081*cos(a),.116),.014,.019,"Sans",.001)
            print_ink("pine","POUNDS",(0,-.057,.116),.068,.012,"Sans",.001)
            # Empty pan. Both pointers meet the outer zero index. The
            # numeral just past it stays visible under the needle.
            a=-16*.128
            unit=V((sin(a),cos(a),0))
            spindle=V((0,0,.118))
            rod("wine",spindle-unit*.019,spindle+unit*.108,.004,7,.0015)
            rod("gilt",(0,0,.118),(0,0,.126),.012,12)


def urn():
    # A rolled insulated shell, bail handles, a sight glass and a worn tap.
    lathe("soot",(0,0,0),Y,[(0,.152),(.015,.152),(.024,.143),(.085,.136),(.117,.146)],28)
    lathe("steel",(0,.11,0),Y,[(0,.143),(.019,.155),(.45,.155),(.466,.148),(.48,.145)],32)
    lathe("gilt",(0,.57,0),Y,[(0,.161),(.016,.161),(.03,.149),(.052,.085),(.055,.029)],32)
    lathe("soot",(0,.618,0),Y,[(0,.023),(.028,.026),(.034,.038),(.054,.033)],20)
    for s in SIDES:
        ring("gilt",(0,.337+.163*s,0),Y,.155,.006,28)
        bend("soot",[(s*.144,.489,.069),(s*.22,.493,.069),
                      (s*.22,.493,-.069),(s*.144,.489,-.069)],.013,.025)
    for y in (.194,.504):
        rod("cast",(-.083,y,.108),(-.083,y,.161),.022,12)
    rod("cream",(-.083,.194,.158),(-.083,.504,.158),.012,12)
    for i in range(9):
        box("cast",(-.088,.229+.028*i,.171),(.016,.004,.002),0)
    bend("gilt",[(0,.186,.15),(0,.186,.227),(0,.129,.227)],.018,.013)
    rod("steel",(0,.19,.227),(0,.235,.227),.01)
    rod("soot",(0,.229,.226),(0,.277,.267),.023,12,.029)


def potter():
    for j in range(3):
        for i in range(3):
            x,z=.375*(i-1),.255*(j-1)
            glaze=("terra","cream","pine","wine")[(i+3*j)%4]
            if j==0 and i:
                lathe(glaze,(x,0,z),Y,[(0,.063),(.01,.062),(.04,.076),(.115,.099),
                      (.16,.091),(.211,.045),(.242,.036),(.272,.048),(.279,.047),(.273,.039),
                      (.237,.029),(.203,.034),(.146,.076),(.04,.061)],24)
                f.sweep(glaze,[(x+.073+.081*cos(a*.29-1.58),.158+.092*sin(a*.29-1.58),z)
                               for a in range(13)]+[(x+.029,.223,z)],.014,9)
                ring("gilt",(x,.21,z),Y,.046,.003,20)
            else:
                platen(glaze,x,z,0,.112,.089+.045*(i==1))
                if i==0 and j:
                    platen("cream",x,z,.046,.113,.092)


def bread():
    # The case has been cleared. Crumbs remain on the cloth under the trays.
    for y in (.012,.229):
        box("walnut",(0,y,0),(.617,.024,.548),.005)
        box("linen",(0,y+.015,0),(.597,.006,.516),.002)
        for k in range(3):
            box("steel",(0,y+.018,.245*(k-1)),(.589,.018,.015),.003)
        for i in range(13):
            x=.206*sin(i*152.2)
            z=.089+.08*cos(i*24)
            box("ochre",(x,y+.019,z),(.009,.003,.005),.001,ry(i))
    for s in SIDES:
        for t in SIDES:
            box("gilt",(s*.296,.224,.26*t),(.018,.44,.018),.003)
        box("steel",(s*.296,.453,0),(.023,.022,.552),.003)
    box("walnut",(0,.462,0),(.632,.04,.562),.005)
    group("Glazing")
    part("glass",[(s*.295,y,.26) for y in (.02,.442) for s in SIDES],[(0,1,3,2)])
    group("Stalls")


def sweepers():
    for i in range(3):
        x,z=.373*(i-1),-.137+.037*i
        rod("walnut",(x,.173,z),(x,1.257,z),.014,12)
        for j in range(11):
            u=(j-5)/5
            rod("ochre",(x+.111*u,0,z),(x+.043*u,.254,z),.016,8,.009)
        for y in (.124,.21):
            box("wine",(x,y,z),(.203-y*.32,.022,.049),.006)


def canopy(tenant,width,color):
    w=width*.5-.103
    # Rear electrical chase and lamp cross rail. Front legs bear on the counter
    # uprights. Through-fasteners and the brass knuckle stay visible below.
    for s in SIDES:
        x=s*w
        lathe("cast",(x,.946,-.309),Y,[(0,.061),(.041,.061),(.061,.035),
              (1.714,.035),(1.74,.044),(1.866,.044),(1.89,.033),(2.063,.033)],14)
        solid("metal",(x,1.907,-.309),(.076,1.916,.076))
        lathe("gilt",(x,2.965,-.309),Y,[(0,.046),(.081,.046),(.106,.024),(.14,.031),
              (.164,.029),(.18,.011)],14)
        rod("cast",(x,2.789,-.339),(x,2.789,.372),.027,12)
        rod("steel",(x,2.414,-.309),(x,2.789,.337),.016,12)
        rod("gilt",(x-.05,2.414,-.304),(x+.05,2.414,-.304),.026,10)
        for y in (1.112,2.706):
            rod("gilt",(x,y,-.309),(x,y+.036,-.309),.041,12)
    rod("cast",(-w,2.79,0),(w,2.79,0),.026,12)
    rod("cast",(-w,2.791,.368),(w,2.791,.368),.029,12)
    rod("steel",(-w-.061,3.01,-.317),(w+.061,3.01,-.317),.045,14)
    # Some shade rollers are tied back. The remainder have a scalloped hem,
    # stitched panels, side struts and tension across the lower brass spar.
    raised=tenant in ("pots","canning","spice","bread")
    reach=.412 if raised else .792
    stop=2.876 if raised else 2.682
    rod("gilt",(-w-.039,stop,reach),(w+.039,stop,reach),.024,12)
    for s in SIDES:
        rod("cast",(s*w,2.786,.341),(s*w,stop,reach),.015,10)
    group("Shade")
    n=13
    for j in range(n):
        verts=[]
        for k in range(6):
            t=k/5
            x=(w+.041)*(2*(j+t)/n-1)
            y=stop-.09-.051*sin(t*pi)
            verts.extend([(x,3.052,-.319),(x,2.942 if not raised else 2.997,.018),
                          (x,stop+.02,reach+.027),(x,y,reach+.037+.007*sin(5*j+t))])
        part("awning" if not j%2 else "linen",verts,
             [(i,i+1,i+5,i+4) for r in range(5) for i in range(4*r,4*r+3)])
    group("Stalls")
    # Hung partition numbers can be changed without touching the cloth.
    span=min(1.512,width-.595)
    for s in SIDES:
        rod("gilt",(s*span*.4,2.367,.347),(s*span*.4,2.798,.347),.006,9)
    box(color,(0,2.328,.352),(span,.266,.038),.012)
    solid("wood",(0,2.328,.352),(span,.266,.038))
    for s in SIDES:
        box("gilt",(0,2.328+.113*s,.374),(span-.043,.005,.003),0)
        rod("gilt",(s*(span*.5-.056),2.328,.372),(s*(span*.5-.056),2.328,.38),.011,10)
    print_ink("cream",TRADES[tenant][0],(0,2.324,.373),span-.219,.121,"Serif",.0012)


def slatted(width,height,depth,top,frame):
    # Galvanized shoes, trestle knees and a boarded shelf under the worktop.
    half=width/2-.096
    for s in SIDES:
        x=half*s
        for t in SIDES:
            z=t*(depth*.5-.102)
            box("cast",(x,.033,z),(.097,.066,.097),.004)
            box(frame,(x,height/2,z),(.076,height-.045,.076),.004)
            box("steel",(x,.075,z),(.08,.029,.08),.002)
            beam("steel",(x,height-.422,z),(x-.349*s,height-.079,z),.045,.025)
        box(frame,(x,.213,0),(.064,.082,depth-.153),.003)
        box(frame,(0,height-.099,(depth*.5-.098)*s),(width-.127,.107,.054),.004)
    for j in range(4):
        box("walnut",(0,.269,(j-1.5)*.136),(width-.109,.031,.129),.003)
    box(top,(0,height-.028,0),(width,.056,depth),.008)
    box("gilt" if top=="walnut" else "steel",(0,height-.026,depth/2),(width-.026,.029,.009),.002)


def vendor(q):
    tenant=q["trade"]
    name,color,product,price=TRADES[tenant]
    width=q["size"][0]
    group("Stalls")
    slatted(width,.948,.97,"walnut",color)
    # Fluted counter fronts step around the posts. The service side remains
    # open for bags, the weighing pan, stacked carrier baskets and wrap.
    for j in range(3):
        span=(width-.24)/3
        x=span*(j-1)
        box(color,(x,.522,.42),(span-.01,.69,.031),.004)
        box("walnut",(x,.522,.432),(span-.093,.606,.03),.003)
        box(color,(x,.522,.445),(span-.133,.563,.027),.003)
    for s in SIDES:
        box("pine",(0,.529+s*.348,.446),(width-.132,.063,.04),.004)
        for j in range(6):
            x=(width-.29)*(j/5-.5)
            rod("gilt",(x,.524+s*.349,.464),(x,.524+s*.349,.473),.009,8)
    canopy(tenant,width,color)
    x=-.484
    with local((x,.948,.056)):
        if tenant=="coffee":
            urn()
        elif tenant=="bread":
            bread()
        elif tenant in ("pots","brooms"):
            with local((-x,0,0)):
                (potter if tenant=="pots" else sweepers)()
        elif tenant in ("fruit","grain"):
            scale()
        else:
            # A packing spindle on a bolted iron cradle, ratchet feed at one end.
            for s in SIDES:
                box("cast",(.208*s,.019,0),(.044,.038,.29),.004)
                box("pine",(.208*s,.144,0),(.023,.254,.048),.004)
                rod("gilt",(.217*s,.236,0),(.251*s,.236,0),.028,12)
            rod("steel",(-.223,.236,0),(.223,.236,0),.017,12)
            rod("linen",(-.191,.236,0),(.193,.236,0),.107,24)
            for s in SIDES:
                ring("walnut",(.194*s,.236,0),X,.034,.003,16)
            box("linen",(0,.151,.108),(.38,.17,.001),0)
            rod("cast",(-.208,.097,0),(.208,.097,0),.012,10)
    # Local chalk prices. No screen-space signage.
    with local((.268,.784,.486),rx(-.086)):
        box("walnut",(0,0,0),(.336,.191,.024),.003)
        box("cast",(0,0,.012),(.305,.164,.006),.001)
        print_ink("cream",product,(0,.035,.016),.176,.034,"Sans",.001)
        print_ink("cream",price,(0,-.034,.016),.19,.051,"Serif",.001)
        for s in SIDES:
            rod("gilt",(s*.116,.074,.016),(s*.116,.147,-.027),.006,8)


def cart():
    # Riveted corner irons, front steering forks and a bent steel push bar.
    # Built load envelope follows the 284 mm high timber deck.
    for i in range(6):
        box("walnut",(.046,.26,(i-2.5)*.13),(1.424,.048,.126),.004)
    for s in SIDES:
        box("pine",(.037,.227,.39*s),(1.45,.107,.032),.004)
        box("pine",(.033+s*.708,.23,0),(.03,.108,.759),.004)
        for t in SIDES:
            x=.042+.537*t
            z=.286*s
            rod("steel",(x,.146,z),(x,.225,z),.047,10)
            box("cast",(x,.204,z),(.152,.027,.191),.004)
            with local((x,.081,z),ry(.229 if t<0 else 0)):
                lathe("soot",(0,0,0),Z,[(-.032,.062),(-.027,.077),(-.021,.081),
                      (.021,.081),(.027,.077),(.032,.062)],14)
                for i in SIDES:
                    rod("steel",(0,0,.029*i),(0,0,.036*i),.048,12)
                    box("cast",(0,.036,.043*i),(.048,.093,.009),.002)
                    rod("steel",(0,0,.043*i),(0,0,.058*i),.016,8)
        box("steel",(-.667,.297,.341*s),(.075,.183,.068),.005)
        for x in (-.62,-.31,.31,.623):
            rod("steel",(x,.227,.404*s),(x,.227,.412*s),.009,8)
    bend("steel",[(-.666,.279,-.338),(-.748,1.047,-.338),
                  (-.748,1.047,.338),(-.666,.279,.338)],.021,.087,12)
    rod("soot",(-.748,1.047,-.194),(-.748,1.047,.19),.028,14)
    rod("steel",(-.694,.532,-.336),(-.694,.532,.336),.015,10)


def rinse():
    # Deep double sink, traps below each drain. Do not cap the openings with
    # a flat top. Turns in the high pressure feed clear both bowls.
    for s in SIDES:
        for t in SIDES:
            x,z=s*1.219,.327*t
            rod("steel",(x,0,z),(x,.91,z),.032,12)
            rod("soot",(x,0,z),(x,.044,z),.041,10)
        box("steel",(1.217*s,.895,0),(.137,.057,.79),.004)
        box("steel",(0,.887,.361*s),(2.702,.072,.088),.005)
        box("steel",(1.148*s,.742,0),(.022,.309,.651),.005)
        x=.579*s
        box("steel",(x,.591,0),(1.136,.025,.651),.005)
        rod("cast",(x,.601,0),(x,.606,0),.062)
        for j in range(5):
            box("steel",(x+.016*(j-2),.609,0),(.008,.005,.087),.001)
        bend("steel",[(x,.589,0),(x,.237,0),(x,.237,-.22),(x,.427,-.22),(x,.427,-.48)],
             .031,.099,12)
        for y in (.519,.415):
            rod("cast",(x,y,0),(x,y+.017,0),.038,12)
        box("steel",(0,.726,.324*s),(2.31,.268,.02),.004)
        bend("steel",[(.148*s,.974,-.356),(.148*s,1.039,-.356),(.199*s,1.039,-.302)],
             .017,.013,10)
        rod("wine" if s<0 else "pine",(.193*s,1.039,-.302),(.276*s,1.039,-.302),.013)
    box("steel",(0,.966,-.385),(2.678,.099,.046),.006)
    box("steel",(0,.749,0),(.036,.352,.639),.004)
    bend("steel",[(0,.982,-.361),(0,1.359,-.361),(0,1.359,-.091),(0,1.218,-.091)],
         .023,.157,14)
    rod("cast",(0,1.169,-.091),(0,1.227,-.091),.033,12)
    solid("metal",(0,1.17,-.215),(.064,.422,.343))


def cooler(number):
    # Walk-in bay ends at the compressor grille. Tall cam handles, rolled
    # bullnoses and the black magnetic return separate the insulated leaves.
    box("cast",(0,.116,0),(2.534,.23,.927),.014)
    box("steel",(0,1.031,-.069),(2.741,1.887,.991),.017)
    box("soot",(0,.853,.413),(2.642,1.426,.057),.006)
    for i in range(3):
        x=(i-1)*.873
        box("cream",(x,.856,.454),(.851,1.376,.068),.011)
        box("steel",(x,.24,.489),(.82,.121,.009),.003)
        for s in SIDES:
            box("cast",(x+.411,.861+.497*s,.491),(.056,.138,.026),.005)
        bend("steel",[(x-.307,.784,.481),(x-.307,.784,.553),(x-.307,1.284,.553),
                      (x-.307,1.284,.481)],.018,.061,10)
        box("pine",(x,1.367,.493),(.192,.093,.008),.002)
        print_ink("cream",f"{chr(65+number)}  {1+i}",(x,1.367,.499),.132,.047,"Sans",.001)
    box("cast",(0,1.759,.467),(2.62,.291,.107),.008)
    for i in range(8):
        box("steel",(-.193,1.667+.027*i,.524),(2.122,.012,.039),.002,rx(-.217))
    box("cream",(1.079,1.784,.524),(.289,.147,.011),.005)
    box("soot",(1.053,1.785,.531),(.155,.088,.014),.004)
    rod("wine",(1.181,1.781,.532),(1.181,1.781,.549),.016)


def dispatch_print():
    """Local letterheads on the shared packing counter's slips and placard."""
    # The paper and the brass clip belong to market/till. Work in the
    # unscaled coordinates of market.py so these labels move with the till.
    def heading(width,height):
        box("pine",(0,height*.405,.00042),(width*1.004,height*.194,.0009),.0002)
        print_ink("cream","MILLRACE",(0,height*.405,.001),
                  width*.75,height*.102,"Sans",.00028)

    card=ry(pi/2)@rx(-.132)
    with local(V((.329,.995,1.004))+card@V((0,.088,.0018)),card):
        heading(.157,.175)
    for i in range(2):
        with local((.316-i*.28,1.121,-1.695+i*.669),ry(pi/2)):
            heading(.168,.208)
    with local((-.1554,1.18,1.774),ry(-pi/2)):
        heading(.073,.065)
    for j,a in enumerate((.182,-.179,.066)):
        with local((-.19,.9873+j*.002,.491),ry(a-pi/2)@rx(-pi/2)):
            heading(.211,.279)


def joinery(plan):
    for q in plan["fixtures"]:
        if q["asset"]=="market/till":
            with local(q["at"],ry(radians(q["yaw"]))):
                group("Porters")
                dispatch_print()
        if not q["asset"].startswith("joinery/"):
            continue
        with local(q["at"],ry(radians(q["yaw"]))):
            group("Porters")
            if q["asset"]=="joinery/vendor":
                vendor(q)
            elif q["asset"]=="joinery/prep_table":
                slatted(*q["size"],"wood","cast")
            elif q["asset"]=="joinery/dray":
                cart()
            elif q["asset"]=="joinery/rinse":
                rinse()
            elif q["asset"]=="joinery/cold_case":
                cooler(int(q["id"].split("_")[1]))
            else:
                raise ValueError("unknown Millrace furniture "+q["asset"])
