"""Street exchange and deep insurance office. All window treatments register
to the actual cuts, including the rear stair and the open west return."""
from math import pi
from city_build import (Y, Z, ANGLES, SIDES, stock, box, rod, ring, lathe, bend, beam, group,
                        ry, rx, local, lettering, apron, flat_roof, wall)
from counting_house_build import screen, pier


def lantern(x,y,z):
    box("pine",(x,y-.131,.042),(.146,.341,.098),.012)
    bend("cast",[(x,y-.195,.056),(x,y-.195,z),(x,y-.062,z)],.022,.05)
    lathe("cast",(x,y,z),Y,[(-.123,.031),(-.057,.055),(-.048,.103),(-.022,.132),(.013,.112)],20)
    lathe("opal",(x,y,z),Y,[(0,.096),(.02,.125),(.123,.125),(.173,.109),(.196,.054)],20)
    for sign in SIDES:
        rod("cast",(x+sign*.129,y,z),(x+sign*.129,y+.175,z),.008)
    lathe("cast",(x,y,z),Y,[(.164,.15),(.193,.149),(.229,.061),(.237,.071),(.297,.017)],20)


def plaque(x,y,lines,width):
    height=.093+len(lines)*.091
    box("cast",(x,y,.065),(width+.027,height+.024,.103),.013)
    box("gilt",(x,y,.121),(width,height,.015),.004)
    box("pine",(x,y,.132),(width-.018,height-.018,.011),.003)
    for side in SIDES:
        for t in SIDES:
            u=x+side*(width/2-.026)
            v=y+t*(height/2-.026)
            rod("gilt",(u,v,.134),(u,v,.144),.009,10)
            box("umber",(u,v,.144),(.012,.003,.002))
    for i,word in enumerate(lines):
        lettering("cream",word,(x,y+((len(lines)-1)*.5-i)*.091,.139),
                  (width-.057)*min(1.,len(word)/6),.055,"Sans",.003)


def roll_grille(x,w,h):
    # Link-and-rod grille seated in side tracks. The lock hasp bridges the bottom rail.
    group("Shutter")
    for s in SIDES:
        box("cast",(x+s*(w/2+.019),h/2,.122),(.073,h,.125),.005)
        box("steel",(x+s*(w/2+.012),h/2,.187),(.035,h,.011))
    box("pine",(x,h+.129,.142),(w+.252,.268,.327),.025)
    box("cast",(x,.058,.131),(w,.114,.068),.006)
    rows,n=round(h/.164),round(w/.159)
    for j in range(rows):
        y=.105+j*(h-.105)/rows
        rod("steel",(x-w/2,y,.134),(x+w/2,y,.134),.014,9)
        for i in range(n):
            u=x-w/2+(i+.25+.5*(j%2))*w/n
            box("cast",(u,y+(h-.105)/rows*.5,.138),(.024,(h-.105)/rows+.018,.036),.004)
    box("gilt",(x,.069,.184),(.141,.104,.046),.008)
    rod("cast",(x,.077,.205),(x,.077,.214),.019)
    box("soot",(x,.077,.214),(.021,.004,.003))


def closed_bay(o,i):
    x,y,w,h=o["u"],o["at"][1],o["width"],o["height"]
    group("Tenancy")
    box("umber",(x,y+h/2,-1.537),(w+.486,h+.524,.09))
    for s in SIDES:
        box("umber",(x+s*(w/2+.113),y+h/2,-.862),(.051,h+.398,1.336))
    drop=h*(.381,.597,.201,.519)[i%4]
    box("linen",(x,y+h-drop/2,-.412),(w+.066,drop,.023))
    rod("pine",(x-w/2,y+h-drop,-.396),(x+w/2,y+h-drop,-.396),.019)
    if o["wall"]=="front":
        # Former deposit desks behind the lower lights. Fill the returns with binders.
        box("walnut",(x,y+.045,-.795),(w+.116,.31,.519),.011)
        box("umber",(x,y+.233,-.765),(w+.127,.074,.647),.009)
        for j in range(3+i%4):
            box(("linen","pine","wine")[(i+j)%3],(x+.107*j-.433,y+.431,-.886),(.098,.332,.263),.004)
            box("linen",(x+.107*j-.433,y+.528,-.748),(.074,.047,.009))
    for s in SIDES:
        box("pine",(x,y+h/2+s*h*.391,.137),(w+.258,.062,.074),.005)
    n=round(w/.164)
    for j in range(n):
        u=x+((j+.5)/n-.5)*w
        rod("cast",(u,y+.077,.158),(u,y+h-.077,.158),.015,9)
        if o["wall"]=="front":
            ring("cast",(u,y+.61,.156),Z,w/n*.488,.009,16)


def cornice(p,bank):
    h=sum(l["height"] for l in p["floors"])
    w=p["width"]
    mid=p["floors"][1]["y"]
    for y,thick,proj,mat in ((mid-.586,.081,.324,"granite"),(mid-.325,.449,.283,"granite"),
            (mid-.086,.058,.359,"cast"),(mid+.027,.157,.46,"granite"),
            (p["floors"][2]["y"],.156,.176,"granite"),(h-.35,.169,.211,"granite"),
            (h-.097,.321,.166,"granite"),(h+.117,.127,.358,"granite"),
            (h+.22,.103,.442,"cast"),(h+.381,.25,.31,"granite"),(h+.53,.071,.398,"granite")):
        box(mat,(0,y,proj/2-.012),(w,thick,proj+.032),.008)
    n=round(w/.266)
    for i in range(n):
        x=w*((i+.5)/n-.5)
        box("granite",(x,h-.026,.202),(.132,.161,.163),.005)
    length=min(11.813,w*.844)
    lettering("cast",p["title"].upper(),(0,mid-.319,.294),length,.301)
    if bank:
        for s in SIDES:
            lettering("cast","EST. 1911" if s<0 else "EXCHANGE",(s*w*.355,mid-.328,.295),3.101,.212)
    for x in p["axes"]:
        box("granite",(x,h-.528,.072),(1.966,.182,.211),.005)


def stair(x,z,width,drop,n):
    for j in range(n):
        y=-drop*j/n
        stock("granite",(x,y-drop*.69,z+.21+j*.321),(width,1.38*drop,.446),.008,collision="concrete")
        box("umber_stone",(x,y-.041,z+.437+j*.321),(width-.079,.029,.012),.002)


def exchange(p):
    group("Arcade")
    w=p["width"]
    pitch=p["pitch"]
    h=p["floors"][1]["y"]
    # A screened central cash entrance, subsidiary door to the upper offices.
    for s in SIDES:
        pier(s*1.694,h-.777)
        lantern(s*1.27,2.605,.31)
    for i in range(len(p["axes"])+1):
        x=pitch*(i-len(p["axes"])/2)
        if abs(x)<pitch:
            continue
        for y,height,reach,span in ((.149,1.926,.293,.682),(1.119,.122,.312,.748),
                                    (h/2+.193,h-1.965,.174,.526),(h-.871,.21,.264,.7),
                                    (h-.718,.197,.343,.782)):
            box("granite",(x,y,reach/2-.011),(span,height,reach+.028),.008)
        for j in range(4):
            box("granite",(x,h+1.516+.804*j,.053),(.418,.797,.137),.004)
    for o in p["openings"]:
        if o["run"]!="street_front":
            continue
        x=o["u"]
        if o["kind"]=="window":
            box("granite",(x,-.125,.079),(pitch-.614,1.411,.176),.008)
            box("granite",(x,.581,.113),(pitch-.533,.136,.323),.008)
        elif o["id"] in p["street_grilles"]:
            main=o["id"]=="cash"
            rise=.406 if main else .178
            stair(x,0,o["width"]+.551,rise,3 if main else 2)
            roll_grille(x,o["width"],o["height"])
            box("pine",(x,3.315,.034),(o["width"]+.182,.537,.084),.008)
            for s in SIDES:
                box("gilt",(x,3.317+s*.211,.078),(o["width"]+.126,.014,.022),.002)
            lettering("gilt","CASHIERS" if main else "OFFICES",(x,3.314,.08),o["width"]*.832,.224)
    with local((0,0,-p["depth"]),ry(pi)):
        stair(0,0,2.531,.689,4)
        roll_grille(0,1.889,2.469)
        for s in SIDES:
            beam("cast",(1.257*s,2.693,.926),(1.257*s,3.357,.011),.055,.057)
        box("pine",(0,2.789,.514),(3.021,.118,1.101),.012,rx(.097))
        plaque(1.318,1.639,["WAGE","PICKUP","CLOSED"],.433)


def agency(p):
    group("Arcade")
    for x in (-3.256,-.987,1.346,3.322):
        entry=x>1
        for y,h,w,z in ((.21,1.009,.263,.24),(.738,.118,.299,.272),
                        (2.071,2.613,.186,.172),(3.431,.122,.311,.275),
                        (3.594,.219,.341,.374)):
            if entry and x<3 and 1.<y<3:
                continue
            box("granite",(x,y,z/2-.011),(w,h,z+.038),.007)
    lantern(1.33,2.876,.276)
    plaque(1.411,1.47,["CLAIMS","8 TO 4","REAR","FILES"],.523)
    x=next(o["u"] for o in p["openings"] if o["id"]=="shop")
    box("pine",(x,2.918,.062),(1.398,.711,.164),.009)
    lettering("gilt","BASIN",(x,3.061,.151),1.088,.172)
    lettering("cream","FREIGHT   /   FIRE",(x,2.799,.151),1.144,.097,"Sans",.005)
    for o in p["openings"]:
        if "desk_arch" in o["id"]:
            x=o["u"]
            box("granite",(x,.126,.106),(1.884,.941,.248),.006)
            for s in SIDES:
                box("granite",(x+s*.916,1.641,.082),(.153,2.35,.221),.005)
            box("granite",(x,.601,.149),(1.939,.114,.354),.005)
            for j in range(-4,5):
                u=x+j*.172
                rod("cast",(u,.652,.236),(u,1.315,.236),.012)
                ring("cast",(u,1.144,.236),Z,.082,.011,18)
            for y in (1.033,1.329):
                rod("cast",(x-.911,y,.236),(x+.911,y,.236),.02)
    desk,=[f for f in p["fixtures"] if f["asset"]=="joinery/cashiers"]
    with local(desk["at"]):
        screen()
    survey_board(p)
    group("Files")
    for o in p["openings"]:
        if o["id"] not in ("admit","private","filing"):
            continue
        label={"admit":"SURVEYORS","filing":"RECORDS","private":"PRIVATE"}[o["id"]]
        with local((o["at"][0],o["height"],o["at"][2]+.086)):
            box("pine",(0,.221,.038),(1.205,.219,.082),.008)
            lettering("gilt",label,(0,.218,.081),.961,.122)
    w=p["width"]/2-.339
    # Framed timber ceiling panels across the public hall, returning at the desk.
    for i in range(5):
        z=-.624-i*1.969
        box("walnut",(0,3.908,z),(w*2,.211,.231),.007)
        box("umber",(0,3.793,z),(w*2,.046,.278),.004)
    for s in SIDES:
        box("walnut",(s*(w-.036),3.855,-4.612),(.182,.287,8.466),.007)
        box("gilt",(s*(w-.069),3.708,-4.612),(.143,.021,8.466),.003)


def survey_board(p):
    """Slide-in tally slips and stamps on an oak sorting frame."""
    group("Files")
    desk=next(f for f in p["fixtures"] if f["id"]=="ledger")
    with local((-p["width"]/2+.312,1.79,desk["at"][2]),ry(pi/2)):
        box("walnut",(0,0,.038),(1.934,1.041,.085),.013)
        box("pine",(0,.381,.09),(1.837,.186,.042),.009)
        lettering("gilt","CARGO   /   LOSS   SURVEYS",(0,.389,.118),1.684,.093)
        for j in range(5):
            x=(j-2)*.359
            box("umber",(x,-.116,.098),(.343,.66,.046),.005)
            for i in range(2):
                y=-.379+.312*i
                if j!=3 or not i:
                    box("linen",(x,y+.132,.163),(.251,.273,.014),.002,rx(-.217))
                    box("wine" if j==1 else "pine",(x,y+.203,.161),(.211,.036,.007))
                    for s in range(3):
                        box("umber_stone",(x,y+.109+.023*s,.184-s*.005),(.192-.014*s,.007,.007))
                box("walnut",(x,y,.164),(.328,.132,.119),.004)
                box("gilt",(x,y,.23),(.189,.093,.018),.003)
                box("linen",(x,y,.242),(.168,.076,.009))
                lettering("cast",str(104+j+5*i),(x,y,.249),.12,.047,"Sans",.002)
        for j in range(2):
            x=1.146+.073*j
            rod("steel",(x,-.557,.032),(x,2.223,.032),.014)
        box("pine",(1.179,-.59,.057),(.224,.217,.117),.008)
        for j in range(2):
            rod("cast",(1.132+j*.088,-.602,.111),(1.132+j*.088,-.602,.132),.029)
        bend("soot",[(1.132,-.602,.134),(1.132,-.602,.196),(1.13,-.908,.208),
                     (.717,-.995,.347)],.009,.044)


def lower_course(p):
    # The Cary parcel falls a full basement level. Connect both roof boots
    # to standpipes in wall-mounted catch boxes instead of spilling from height.
    group("Service")
    w,d=p["width"],p["depth"]
    with local((0,0,-d),ry(pi)):
        for x in (-w/2+.336,w/2-.346):
            box("cast",(x,-.447,.228),(.343,.315,.469),.021)
            box("pine",(x,-.321,.234),(.397,.063,.509),.006)
            rod("cast",(x,-.513,.194),(x,-p["foundation"],.194),.086,18)
            for j in range(3):
                y=-.764-1.098*j
                box("pine",(x,y,.073),(.302,.086,.157),.008)
                ring("steel",(x,y,.194),Y,.092,.014,18)
        box("granite",(0,-.203,.056),(w-.058,.239,.162),.011)
        for i in range(4):
            x=(i-1.5)*1.291
            box("granite",(x,-1.069,.041),(1.053,.757,.14),.008)
            box("soot",(x,-1.069,.118),(.915,.618,.063),.004)
            for j in range(9):
                box("cast",(x,-1.328+.065*j,.155),(.922,.052,.086),.003,rx(.385))
            for s in SIDES:
                box("steel",(x+s*.261,-1.068,.19),(.032,.628,.027),.004)


def build(p):
    bank=p["access"]=="inaccessible"
    w,d,deep=p["width"],p["depth"],p["foundation"]
    group("Grade")
    stock("granite",(0,-deep/2,-d/2),(w,deep,d),collision="concrete")
    stock("tile",(0,-.003,-d/2),(w,.013,d))
    for level in p["floors"]:
        group("Shell")
        y=level["y"]+level["height"]
        stock("plaster",(0,y-.15,-d/2),(w-.136,.3,d-.14),collision="concrete")
    for run in p["walls"]:
        wall(p,run)
        with local((run["x"],0,run["z"]),ry(ANGLES[run["face"]])):
            for i,o in enumerate(p["openings"]):
                if o["run"]==run["id"] and o["kind"]=="window" and o["floor"]=="street":
                    if bank or o["wall"]=="rear":
                        closed_bay(o,i)
    for spec in p["aprons"]:
        apron(next(o for o in p["openings"] if o["id"]==spec["portal"]),spec)
    (exchange if bank else agency)(p)
    group("Arcade")
    cornice(p,bank)
    flat_roof(p)
    if not bank:
        lower_course(p)
    group("Roof")
    x1,z1,x2,z2=p["stairs"][0]["rect"]
    x,z=(x1+x2)*.5,(z1+z2)*.5
    box("brick",(x,y+.653,z),(2.202,1.277,2.446),.008)
    for s in SIDES:
        box("granite",(x,y+1.333,z+.635*s),(2.465,.099,1.444),.007,rx(.198*s))
        box("cast",(x,y+.841,z+1.226*s),(1.413,.574,.07),.004)
        for i in range(7):
            box("steel",(x,y+.615+i*.073,z+1.264*s),(1.365,.054,.105),.003,rx(.459))
