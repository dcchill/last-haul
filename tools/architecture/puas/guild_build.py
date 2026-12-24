"""Brick hiring hall with a shuttered timber lodge on top and an iron gallery."""
from math import sin,cos,pi,tau
from city_build import (X,Y,Z,ANGLES,SIDES,beam,bend,box,group,lathe,lettering,local,
                        ring,rod,rx,ry,section,solid,stock,flat_roof)
from neighborhood_hall_build import platform,clapboards,pediment,floor,lantern
from neighborhood_hall_furnish_build import joinery
from lunch_build import elevation


def gallery(p,h):
    group("Veranda")
    # Twin file columns with tied arch spandrels. Sloped cheek walls meet the brick base.
    for s in SIDES:
        for u in (1.156,1.883):
            x=s*u
            box("granite",(x,.079,1.292),(.351,.158,.352),.009)
            lathe("pine",(x,.158,1.292),Y,[(0,.166),(.181,.164),(.207,.131),(.236,.146),
                (.301,.127),(.697,.128),(.774,.118),(h-.921,.096),(h-.869,.119),
                (h-.753,.145),(h-.719,.175),(h-.659,.162)],24)
            solid("metal",(x,(h-.48)/2,1.292),(.247,h-.48,.247))
            for y,r in ((.436,.132),(.978,.126),(h-.696,.111),(h-.581,.151)):
                ring("ochre",(x,y,1.292),Y,r,.014,22)
            box("cast",(x,h-.52,1.292),(.386,.131,.398),.007)
            for side in SIDES:
                if u<1.5 and side==s:
                    continue
                beam("pine",(x,h-1.171,1.292),(x+.59*side,h-.496,1.292),.058,.061,.006)
                ring("cast",(x+.183*side,h-.721,1.292),Z,.114,.019,24)
        x=s*1.882
        box("cast",(x,h-.506,.688),(.218,.222,1.396),.006)
        box("granite",(s*.839,1.398,.046),(.152,2.791,.19),.006)
        for j in range(6):
            box("granite",(s*.863,j*.444+.216,.107),(.252,.428,.083),.004)
        # Returns and balcony spindles.
        box("pine",(s*2.103,h+.37,.746),(.074,.075,1.541),.005)
        for j in range(8):
            rod("cast",(s*2.103,h-.123,.071+j*.19),(s*2.103,h+.87,.071+j*.19),.017,9)
        box("pine",(s*2.103,h+.884,.749),(.088,.093,1.497),.007)
    for y,d,m in ((h-.359,.232,"cast"),(h-.184,.12,"pine"),(h-.091,.065,"granite")):
        box(m,(0,y,.76),(4.539,d,1.547),.009)
    box("cast",(0,h-.091,.764),(4.567,.027,1.561),.004)
    for j in range(23):
        x=.19*(j-11)
        lathe("cast",(x,h-.093,1.51),Y,[(0,.041),(.118,.032),(.158,.048),(.197,.018),
            (.709,.016),(.788,.038),(.861,.025),(.917,.031)],10)
        if j%2:
            ring("ochre",(x,h+.37,1.509),Z,.173,.013,23)
    box("pine",(0,h+.861,1.51),(4.264,.113,.106),.007)
    box("cast",(0,h-.397,1.581),(4.736,.574,.139),.011)
    lettering("cream","PORTERS’  EXCHANGE",(0,h-.385,1.66),3.821,.299,"Serif",.006)
    for s in SIDES:
        box("gilt",(0,h-.397+s*.239,1.662),(4.62,.016,.017),.002)
    for x,y,z in p["lamps"]:
        if x:
            box("cast",(x,y+.161,.156),(.161,.263,.105),.011)
            beam("cast",(x,y+.22,.156),(x,y+.22,z),.047,.051,.006)
            beam("cast",(x,y+.051,.164),(x,y+.212,z-.062),.027,.028,.003)
            for dy in (.071,.239):
                rod("gilt",(x,y+dy,.197),(x,y+dy,.216),.016,9)
        else:
            rod("cast",(x,y+.134,z),(x,h-.401,z),.027,10)
        lathe("cast",(x,y,z),Y,[(-.266,.013),(-.169,.137),(-.117,.131),(.137,.141),
            (.156,.192),(.234,.053),(.241,.021)],8)
        rod("opal",(x,y-.112,z),(x,y+.119,z),.144,8)
        for j in range(8):
            a=tau*j/8
            u,v=x+.143*cos(a),z+.143*sin(a)
            rod("cast",(u,y-.147,v),(u,y+.141,v),.012,7)
    group("Reader")
    x,y,z=p["openings"][0]["reader"]
    with local((x,y,z)):
        box("cast",(0,0,-.075),(.291,.424,.15),.014)
        box("steel",(0,0,.004),(.253,.386,.025),.005)
        box("pine",(0,.085,.024),(.212,.121,.024),.004)
        lettering("cream","HALL",(0,.091,.039),.153,.057,"Sans",.002)
        for j in range(3):
            for k in range(3):
                box("cast",((j-1)*.059,-.02-.056*k,.03),(.043,.038,.024),.004)
        box("opal",(0,.162,.025),(.173,.016,.009),.002)
        bend("cast",[(0,.123,-.077),(0,.634,-.077),(.114,.634,-.077),(.114,2.699,-.077)],.014,.053)
        box("pine",(.071,-.419,-.067),(.638,.281,.132),.008)
        lettering("cream","DEANE  MARKET",(.071,-.382,.004),.563,.066,"Sans",.002)
        lettering("cream","HALL  PASS",(.071,-.475,.004),.492,.054,"Sans",.002)


def build(p):
    w,d=p["width"]/2,p["depth"]
    h=p["floors"][1]["y"]
    t=h+p["floors"][1]["height"]
    for r in p["walls"]:
        elevation(p,r)
        if r["thickness"]>.2 and r["floor"]=="upper" and r["face"] in ("front","west"):
            clapboards(p,r)
    group("Shell")
    stock("brick",(0,-.664,-d/2),(2*w,1.306,d),collision="concrete")
    group("Interiors")
    stock("wood",(0,-.006,-d/2),(2*w,.012,d))
    floor(p,h,-w+2.08,w-.071,-d+.082,-.071)
    floor(p,h,-w+.071,-w+2.08,-d+.082,-10.17)
    floor(p,t,-w+.073,w-.071,-d+.08,-.073)
    group("Tenancy")
    for i in range(26):
        box("walnut",(-w+1.197,h*(i+.5)/26,-2.236-i*.302),(1.644,h/26+.005,.324),.004)
    for o in p["openings"]:
        if o["floor"]=="upper" and o["a"]=="exterior":
            with local(o["at"],ry(ANGLES[o["wall"]])):
                drop=(.481+.361*sin(1.33*o["u"]))*o["height"]
                box("linen",(0,o["height"]-drop/2,-.214),(o["width"]+.066,drop,.029),.003)
                rod("walnut",(-o["width"]/2,.016+o["height"]-drop,-.202),
                    (o["width"]/2,.016+o["height"]-drop,-.202),.021,12)
    group("Trim")
    for s in SIDES:
        for u in [w-.222,3.893]:
            x=u*s
            box("cream",(x,(t+h)/2,.085),(.278,t-h,.152),.007)
            for j in range(10):
                box("granite",(x,.213+j*(h-.18)/10,.062),(.328 if j%2 else .467,(h-.32)/10,.136),.005)
            box("cream",(x,t-.181,.139),(.441,.214,.328),.007)
        for z in (-.152,-d+.167):
            box("cream",(-w-.021,(t+h)/2,z),(.143,t-h,.271),.005)
        for y in (h-.146,t+.113):
            box("cream",(s*(w-.237),y,-d/2),(.663,.121,d+.071),.006)
    for y,j,mat in ((-.114,.215,"granite"),(h-.138,.19,"granite"),(h+.051,.119,"cream"),
                    (t-.066,.186,"cream"),(t+.179,.31,"pine"),(t+.363,.387,"cream")):
        box(mat,(0,y,.087),(2*w+.034,.231 if j>.29 else .125,j),.007)
    for y in (h-.162,t-.166):
        for j in range(8):
            x=(j-3.5)*(2*w-1.6)/7
            box("cast",(x,y,-d-.031),(.214,.347,.067),.009)
            rod("steel",(x,y,-d-.041),(x,y,-d-.129),.056,7)
            for s in SIDES:
                rod("cast",(x,y+.13*s,-d-.036),(x,y+.13*s,-d-.098),.023,8)
    # Painted position marks on the stair flank. Keep all of the stair lights exposed.
    group("Ironwork")
    with local((-w,0,-7.83),ry(-pi/2)):
        for edge in (-1,1):
            box("redstone",(0,1.792+edge*.497,.031),(5.444,.058,.061),.007)
        lettering("granite","SHIFT   OFFICE",(0,1.944,.054),4.954,.376,"Serif",.008)
        lettering("terra","HALL    ENTRANCE",(0,1.514,.054),3.521,.233,"Serif",.008)
        for i in range(3):
            x=-1.934+i*1.932
            box("cast",(x,.283,.016),(.938,.497,.066),.008)
            for j in range(5):
                box("steel",(x,.104+.087*j,.079),(.803,.049,.049),.004,rx(.49))
    # Wire handrail and its attachment flanges are visible through the lower window.
    x=-w+.415
    beam("walnut",(x,1.014,-2.047),(x,h+1.014,-10.17),.083,.084,.009)
    for j in range(7):
        z=-2.1-j*1.301
        y=.803+j*1.301*h/8.123
        bend("cast",[(x-.129,y,z),(x,y,z),(x,y+.225,z)],.019,.044)
        rod("gilt",(x-.135,y,z),(x-.092,y,z),.055)
    platform(p)
    gallery(p,h)
    flat_roof(p)
    group("Pediments")
    for s in SIDES:
        pediment(s*(w+3.876)/2,t+.462,.17,w-4.111,1.253)
    with local((-w+2.27,0,0)):
        lantern(t+.624)
    group("Details")
    # A dated brass roll-call board on the chamber wall, paired battens and key bins.
    with local((0,0,-12.222)):
        for s in SIDES:
            x=2.29*s
            box("walnut",(x,1.843,.038),(2.043,1.292,.074),.008)
            box("pine",(x,1.843,.09),(1.927,1.178,.044),.005)
            lettering("cream","WEST  SHIFT" if s<0 else "EAST  SHIFT",(x,2.26,.115),1.317,.135,"Serif",.002)
            for j in range(4):
                for i in range(7):
                    u=x+.253*(i-3)
                    y=2.043-.208*j
                    box("gilt",(u,y,.116),(.214,.122,.016),.004)
                    lettering("cast",str(100+(s+1)*50+7*j+i),(u,y,.128),.147,.061,"Sans",.001)
                    if (i+j)%3:
                        rod("gilt",(u,y-.065,.115),(u,y-.065,.172),.013,7)
                        ring("steel",(u,y-.092,.161),Z,.026,.004,16)
    for j in range(4):
        z=-5.243-2.068*j
        box("walnut",(0,h-.433,z),(7.627,.274,.205),.007)
        for s in SIDES:
            beam("walnut",(s*3.736,h-1.163,z),(s*3.063,h-.466,z),.121,.142,.006)
    # Reception uses a lockable shift board and a dated punch clock to the right of the rail.
    with local((-6.56,1.648,-3.144),ry(pi/2)):
        box("walnut",(0,0,.126),(.318,.487,.224),.014)
        box("cast",(0,.118,.265),(.317,.277,.073),.016)
        rod("opal",(0,.126,.287),(0,.126,.31),.117,22)
        ring("gilt",(0,.126,.312),Z,.111,.009,24)
        for j in range(12):
            a=pi*j/6
            rod("cast",(.083*cos(a),.126+.083*sin(a),.316),(.097*cos(a),.126+.097*sin(a),.316),.005,5)
        rod("wine",(0,.126,.316),(.013,.199,.316),.006,7)
        rod("cast",(0,.126,.316),(-.041,.113,.316),.008,7)
        box("pine",(0,-.114,.273),(.282,.104,.107),.004)
        box("cast",(0,-.083,.318),(.203,.027,.026),.003)
    # Steel document trays stand on a continuous back cleat over the dispatch desk.
    with local((-6.554,1.571,-8.597),ry(pi/2)):
        box("walnut",(0,0,.042),(1.893,.689,.072),.006)
        for i in range(5):
            x=(i-2)*.353
            box("linen",(x,.056,.146),(.278,.445,.037),.005,rx(-.183))
            box("pine",(x,-.126,.207),(.327,.303,.031),.004,rx(-.243))
            box("ochre",(x,-.121,.227),(.219,.076,.011),.003,rx(-.243))
            lettering("umber",str(21+i),(x,-.122,.252),.097,.047,"Serif",.002)
            for side in SIDES:
                box("pine",(x+side*.155,-.145,.141),(.022,.26,.148),.003)
            box("pine",(x,-.278,.123),(.331,.018,.144),.003)
    # Support the keys on two horizontal wall battens in the chamber.
    for side in SIDES:
        x=side*3.796
        with local((x,1.997,-8.319),ry(-side*pi/2)):
            box("walnut",(0,0,.032),(2.31,1.041,.062),.006)
            box("pine",(0,0,.067),(2.182,.929,.022),.004)
            for i in range(5):
                u=(i-2)*.397
                box("linen",(u,.041,.084),(.334,.571,.017),.002)
                for j in range(11):
                    box("umber",(u-.031+.008*(j%5),.237-j*.041,.096),(.166+.018*(j%5),.009,.003))
            lettering("cream","TURN   ORDERS" if side<0 else "WEEKLY   PAY",(0,-.366,.085),1.092,.117,"Serif",.004)
    joinery(p)
