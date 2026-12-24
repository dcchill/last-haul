"""Sealed retained basements, removable cast panels and mill freight hardware."""
from math import ceil, pi, radians
from city_build import (ANGLES, SIDES, X, Y, apron, beam, bend, box, group, lathe, lettering,
                        local, part, ring, rod, rx, ry, solid, stock)
from freight_depot_sites_build import cartons, wall as mill_wall, weigh
from loft_conversion_build import shutter
from neighborhood_hall_furnish_build import council, sheet
from office_slab_sites_build import directory, doors, wall as bank_wall


def shade(w,h,index,bank):
    """A single pane with two continuous mullions. Exterior steel sills
    are hemmed at the drip. Set the blinds back past the reveal in each bay.
    """
    group("Glazing")
    part("glass",[(u*w,v*h,-.138) for u,v in ((-.5,0),(.5,0),(.5,1),(-.5,1))],[(0,1,2,3)])
    solid("glass",(0,h/2,-.138),(w,h,.024))
    group("Shades")
    count=3 if w>2.23 else 2
    for i in range(count+1):
        box("cast",((i/count-.5)*w,h/2,-.14),(.063,h,.194))
    for j in (.024,h-.036,h-.591 if bank else h*.45):
        box("cast",(0,j,-.141),(w,.056,.182))
    if not bank:
        for fraction in (.219,.735):
            box("pine",(0,h*fraction,-.143),(w,.029,.047))
    stock("granite" if not bank else "steel",(0,-.047,-.101),(w+.143,.087,.423))
    box("cast",(0,-.105,.084),(w+.119,.035,.03))
    # Optical returns prevent a blank glowing room through sealed glass.
    box("soot",(0,h*.5,-.703),(w+.277,h+.221,.041))
    for s in SIDES:
        box("ghost",(s*(w*.5+.027),h*.5,-.482),(.075,h+.166,.435))
        box("umber_stone",(0,(s+1)*h/2,-.482),(w,.072,.433))
    if bank or index%4==1:
        for j in range(count):
            u=((j+.5)/count-.5)*w
            drop=h*(.061,.237,.826,.943,.436,.912,.051)[(index+7*j+j*j)%7]
            box("mat" if index%5==3 else "linen",(u,h-drop*.5,-.355),(w/count-.017,drop,.022))
            box("steel",(u,h-drop,-.359),(w/count-.018,.027,.037))
    elif index%4==3:
        for j in range(3):
            box("wood",((j-1)*w*.287,.216,-.472),(w*.278,.437,.312))


def wall(p,run):
    # Every inaccessible elevation has a full wall and frame behind the
    # optical returns. Preserve the solids and cut each physical opening.
    f=next(s for s in p["floors"] if s["id"]==run["floor"])
    y,h=f["y"],f["height"]
    bank=p["usage"]=="commercial"
    style=p["block"]["style"]
    if y==0 and p["access"]!="inaccessible":
        if bank:
            bank_wall(p,run)
        else:
            mill_wall(p,run,gate=shutter)
        return
    # A separate stone course carries the office fronts at street level.
    # Keep it on the weathered shell with the masonry and the upper finish.
    mat="brick"
    if bank:
        mat="redstone" if y==0 else "granite"
    def panel(l,r,b,t):
        if r-l<.0001 or t-b<.0001:
            return
        group("Shell")
        stock(mat,((l+r)/2,(b+t)/2,-.15),(r-l,t-b,.30),collision="concrete")
    with local((run["x"],0,run["z"]),ry(ANGLES[run["face"]])):
        last=-run["span"]/2
        for o in sorted((o for o in p["openings"] if o["run"]==run["id"]),key=lambda q:q["u"]):
            u,b,w,t=o["u"],o["at"][1],o["width"],o["height"]
            a=w/2+(.052 if o["kind"]=="door" else 0)
            panel(last,u-a,y,y+h)
            panel(u-a,u+a,y,b)
            panel(u-a,u+a,b+t,y+h)
            with local((u,b,0)):
                if o["kind"]=="door":
                    doors(o,.3)
                else:
                    shade(w,t,int(abs(u)*2.79+y*1.79+p["seed"]),bank)
            last=u+a
        panel(last,run["span"]/2,y,y+h)


def draw_facade(p,r,f):
    side=r["face"]
    if r["thickness"]<.29 or side in p["block"]["blind"]:
        return
    y,h=f["y"],f["height"]
    w=r["span"]
    style=p["block"]["style"]
    group("Spandrels")
    with local((r["x"],y,r["z"]),ry(ANGLES[side])):
        stock("umber_stone" if style in ("limestone","tobacco") else "granite",
              (0,h-.131,.047),(w,.262,.134))
        box("cast",(0,h-.257,.102),(w,.024,.039))
        if style=="banded":
            box("pine",(0,h-.447,.048),(w,.335,.127))
            box("steel",(0,h-.652,.164),(w,.076,.388))
            if side=="front" and f["id"] not in ("floor_6","floor_7"):
                for u in (-9.426,-8.952,-7.467,-6.991):
                    stock("granite",(u,h*.5,.081),(.296,h,.174))
        for o in p["openings"]:
            if o["run"]!=r["id"] or o["kind"]!="window":
                continue
            x,t,b=o["u"],o["height"],o["at"][1]-y
            span=o["width"]
            if style=="limestone":
                stock("granite",(x,b+t+.188,.075),(span+.584,.26,.201))
                box("cream",(x,b+t+.324,.182),(span+.627,.04,.092))
                for s in SIDES:
                    u=x+s*(span*.5+.177)
                    stock("granite",(u,b+t*.5,.051),(.237,t+.246,.116))
                    box("umber_stone",(u,b+t*.5,.11),(.083,t+.114,.022))
            elif style=="ribbed":
                for s in SIDES:
                    u=x+s*(span*.5+.197)
                    stock("granite",(u,h*.5,.087),(.174,h,.207))
                    box("steel",(u,h*.5,.185),(.115,h,.017))
            elif style=="arcade":
                stock("umber_stone",(x,h-.472,.036),(span+.212,.346,.116))
                for s in SIDES:
                    u=x+s*(span*.5+.18)
                    box("cast",(u,h*.5,.044),(.086,h,.103))
                    box("gilt",(u,h*.5,.093),(.037,h,.013))
            elif style in ("tobacco","cartway","bonded") and y:
                stock("umber_stone",(x,b+t+.103,.036),(span+.21,.17,.086))
                box("cast",(x,b+t+.009,.069),(span+.24,.026,.071))
        if style in ("tobacco","cartway","bonded"):
            # Restraint plates follow the steel beams within the masonry.
            for j in range(max(1,round(w/5.4))):
                x=(j+.5)*w/max(1,round(w/5.4))-w/2
                box("cast",(x,h-.412,.015),(.213,.272,.052),.004 if not y else 0)
                rod("steel",(x,h-.414,.029),(x,h-.414,.089),.041,6)


def string_course(x,y,z,width,label,height=.517):
    group("Shopboard")
    with local((x,y,z)):
        box("cast",(0,0,0),(width,height,.137),.006)
        for s in SIDES:
            box("gilt",(0,s*(height/2-.047),.072),(width-.137,.014,.014))
            for j in SIDES:
                rod("steel",(s*(width*.5-.106),j*(height*.5-.092),.058),
                    (s*(width*.5-.106),j*(height*.5-.092),.084),.015,6)
        lettering("cream",label,(0,0,.079),width-.614,height*.526,"Serif",.014)


def lock_bar(x,y,z,w):
    """A through-bolted sliding bolt drops into a keeper on the opposite leaf."""
    with local((x,y,z)):
        for s in SIDES:
            u=s*w*.297
            box("steel",(u,0,.018),(.136,.286,.048),.006)
            box("cast",(u,0,.054),(.099,.196,.065),.007)
            for a in SIDES:
                rod("cast",(u,.114*a,.028),(u,.114*a,.055),.014,6)
        rod("steel",(-.422*w,0,.058),(.417*w,0,.058),.041,16)
        # The shutter tab and the underside of the bar have adjacent
        # through eyes. One side of the shackle passes through both.
        box("cast",(.011,-.128,.032),(.104,.176,.083),.005)
        for x in (-.021,.009):
            rod("cast",(x,-.094,.04),(x,-.094,.126),.014,12)
            ring("steel",(x,-.094,.161),X,.039,.011,20)
        bend("gilt",[(-.021,-.014,.069),(-.021,-.039,.123),(-.021,-.064,.144)],.014,.018)
        bend("gilt",[(-.046,-.186,.161),(-.046,-.083,.161),(.041,-.083,.161),
             (.041,-.186,.161)],.011,.034)
        box("ochre",(0,-.233,.161),(.146,.122,.073),.008)
        rod("cast",(0,-.232,.193),(0,-.232,.208),.032,16)
        box("steel",(0,-.229,.208),(.007,.027,.003),.001)


def receiving(x,y,width,h,truck):
    """Shutter tracks and the pressed kick panel project from the setback
    wall. At truck height a reinforced landing carries laminated buffers.
    """
    group("Loading")
    with local((x,y,0)):
        for s in SIDES:
            stock("granite",(s*(width/2+.153),h*.5,.098),(.321,h,.238),.006)
            box("cast",(s*width/2,h*.5,.114),(.102,h,.114),.005)
        stock("granite",(0,h+.139,.129),(width+.685,.281,.318),.005)
        box("steel",(0,h+.291,.167),(width+.768,.048,.358),.003,rx(.041))
        box("soot",(0,h*.5,.015),(width,h,.041))
        if truck:
            for i in range(19):
                box("steel" if i not in (2,3) else "ochre",(0,(i+.5)*h/19,.042),
                    (width-.09,h/19-.006,.039),.002,rx(.089))
            for s in SIDES:
                for j in range(6):
                    u=s*(width*.5-.032)
                    rod("steel",(u,.17+j*.403,.139),(u,.17+j*.403,.178),.016,6)
        else:
            for s in SIDES:
                u=width*.25*s
                box("pine",(u,h*.5,.042),(width*.5-.018,h,.08),.004)
                box("steel",(u,.191,.089),(width*.5-.056,.327,.021),.003)
                for sign in SIDES:
                    box("gilt",(u+sign*(width*.25-.082),h*.5,.087),(.016,h-.119,.021),.002)
                for v in (1.34,1.862):
                    rod("cast",(s*.133,v,.051),(s*.133,v,.153),.046,14)
                rod("gilt",(s*.133,1.32,.162),(s*.133,1.884,.162),.034,14)
        lock_bar(0,1.022,.063 if truck else .082,width)
        stock("cast",(0,-.038,.143),(width+.234,.082,.35),.004)


def dock_lip(x,y,w,depth):
    with local((x,y,0)):
        group("Loading")
        stock("brick",(0,-depth/2-.031,.561),(w,depth,1.141),collision="concrete")
        stock("granite",(0,-.055,.572),(w+.086,.113,1.184),.008,collision="concrete")
        box("cast",(0,-.121,1.17),(w+.05,.221,.055),.003)
        for s in SIDES:
            for j in range(4):
                u=s*(w*.5-.286-j*.115)
                box("mat",(u,-.202,1.224),(.111,.373,.196),.014)
                for v in (-.311,-.111):
                    rod("steel",(u,v,1.303),(u,v,1.347),.016,8)


def stairs(x,y,riser,n):
    # These two short flights end at fixed doors. Each granite tread has its
    # own solid and projects over a stone riser seated into the town paving.
    group("Grade")
    for j in range(n):
        height=(n-j)*riser+.461
        z=.406 if j==0 else .817+(j-.5)*.351
        run=.818 if j==0 else .351
        top=y-riser*j
        stock("umber_stone",(x,top-height/2-.031,z),(2.68,height,run),collision="concrete")
        stock("granite",(x,top-.036,z+.017),(2.727,.074,run+.027),.005,collision="concrete")
        for i in (1,2):
            box("cast",(x,top+.001,z+run/2-i*.045),(2.571,.003,.014))
    for s in SIDES:
        u=x+s*1.241
        for z,v in [(.102,0),(.739,0)]+([(.818+(n-1)*.351-.093,-(n-1)*riser)] if n>1 else []):
            rod("cast",(u,y+v,z),(u,y+v+.898,z),.026,18)
            rod("cast",(u,y+v,z),(u,y+v+.087,z),.051,18)
        bend("steel",[(u,y+.727,.071),(u,y+.902,.071),(u,y+.902,.751)]+(
             [(u,y+.902-(n-1)*riser,.818+(n-1)*.351-.093)] if n>1 else []),.03,.051)


def closed_front(p):
    style=p["block"]["style"]
    gates=p["block"]["closed_front"]
    if style=="tobacco":
        for j,gate in enumerate(gates):
            x,y=gate["x"],gate["y"]
            receiving(x,y,gate["span"],2.483,True)
            dock_lip(x,y,5.457,2.63)
            string_course(x,y+2.618,.35,1.676,"BAY  %02d"%(j+1),.236)
        string_course(-1.048,4.27,.057,16.055,p["title"].upper(),.831)
    elif style=="ribbed":
        string_course(0,-1.744,.057,13.817,p["title"].upper(),.807)
        for j in range(6):
            vent((j-2.5)*3.681,-.716,2.548)
    elif style=="banded":
        string_course(22.318,.171,.066,6.864,p["title"].upper(),.533)
        vent(17.618,-1.19,3.617)
    else:
        string_course(-7.938,3.668,.06,3.42,p["title"].upper(),.461)
    if style!="tobacco":
        for gate in gates:
            x,y=gate["x"],gate["y"]
            if y<0:
                receiving(x,y,gate["span"],2.684 if style=="ribbed" else 2.552,False)
            stairs(x,y,gate["rise"],gate["treads"])
            with local((x,y+2.849,.164)):
                box("cast",(0,0,.413),(2.871,.123,1.165),.006,rx(.036))
                box("opal",(0,-.081,.263),(.731,.058,.183),.006)
                for s in SIDES:
                    rod("steel",(s*1.196,.301,-.118),(s*1.196,.039,.799),.023)


def vent(x,y,w):
    box("cast",(x,y,.041),(w,.672,.099),.004)
    for j in range(8):
        box("steel",(x,y+(j-3.5)*.076,.098),(w-.09,.022,.097),.002,rx(.41))
    for s in SIDES:
        box("cast",(x+s*w/2,y,.107),(.057,.698,.116),.003)


def entry(p):
    o=next(o for o in p["openings"] if o["id"]=="entry")
    style=p["block"]["style"]
    apron(o,p["aprons"][0])
    group("Directory")
    with local(o["reader"]):
        box("cast",(0,0,-.063),(.27,.463,.136),.013)
        box("steel",(0,0,.006),(.234,.412,.024),.006)
        box("pine",(0,.132,.024),(.216,.091,.013),.002)
        lettering("cream","ACCESS",(0,.132,.032),.176,.047,"Sans",.002)
        for j in range(4):
            for i in range(3):
                box("ochre" if i==0 and j==3 else "cast",((i-1)*.064,.037-j*.06,.033),(.048,.047,.022),.005)
        rod("steel",(0,.227,-.104),(0,1.405,-.104),.013,12)
        for y in (.383,1.263):
            box("cast",(0,y,-.108),(.086,.043,.037),.003)
    x=o["u"]
    with local((x,2.955,.085)):
        box("pine",(0,0,.217),(1.812,.112,.731),.006,rx(.043))
        box("opal",(0,-.088,.203),(.768,.059,.211),.007)
        for s in SIDES:
            beam("cast",(s*.81,.017,.547),(s*.81,.432,-.069),.034,.044)
    x0,z0={"arcade":(-8.784,4.231),"cartway":(0,4.232),"bonded":(15.686,4.064)}[style]
    string_course(x0,z0,.294 if style=="arcade" else .065,5.872 if style=="cartway" else 10.357,p["title"].upper(),.657)
    if style=="bonded":
        for u in (-14.709,-7.188):
            dock_lip(u,0,4.864,2.037)
            for s in SIDES:
                beam("cast",(u+2.117*s,4.881,.033),(u+2.117*s,4.024,1.113),.041,.054)
            box("pine",(u,4.095,.691),(5.237,.146,1.447),.005,rx(.088))
        string_course(-2.763,4.121,.071,4.372,"PUBLIC SCALE",.414)
    elif style=="cartway":
        # Rail-side rack on the far return. Rollers bear on a wall-mounted
        # bracket above the rear parcel door. Keep it inside the building width.
        with local((0,0,-p["depth"]),ry(pi)):
            dock_lip(-1.185,0,4.163,1.458)
            for s in SIDES:
                u=-1.161+s*1.711
                beam("cast",(u,4.352,.013),(u,3.926,1.135),.067,.059)
            box("pine",(-1.161,3.994,.671),(4.337,.128,1.421),.009,rx(.091))
    else:
        # Deep projecting vanes defer solar gain in the low arcade. Each
        # pier sits against the solid masonry between adjacent apertures.
        for x in (-12.26,-8.26,-4.023,-.162,3.557,7.184,11.628,14.316):
            stock("granite",(x,2.776,.102),(.284,5.552,.253),.002)
            stock("umber_stone",(x,.315,.116),(.354,.63,.311),.005)
            box("steel",(x,.633,.119),(.372,.037,.324),.003)
    desk=next(f for f in p["fixtures"] if f["id"]=="directory")
    with local(desk["at"],ry(radians(desk["yaw"]))):
        directory()


def grade(p):
    w,d=p["width"]/2,p["depth"]
    top=p["floors"][0]["height"]
    block=p["block"]
    base=-max(block["grade"]["floor_clearance_m"])-.416
    bank=p["usage"]=="commercial"
    group("Grade")
    stock("umber_stone" if bank else "brick",(0,base/2-.009,-d/2),(w*2,-base-.018,d),collision="concrete")
    stock("tile" if bank else "paving",(0,-.009,-d/2),(w*2,.018,d))
    if block["extension"]["required"]:
        # Below the plate, only sealed storage and fill. The upper plate
        # and the ground floor meet over the full thickness of the cross wall.
        depth=block["full"]-d
        stock("umber_stone" if bank else "brick",(0,(base+top-.30)*.5,-d-depth*.5),
              (2*w,top-.30-base,depth),collision="concrete")
        for s,face in ((1,"east"),(-1,"west")):
            if face in block["blind"]:
                continue
            with local((w*s,0,-d-depth/2),ry(ANGLES[face])):
                for i in range(ceil(depth/4.931)):
                    x=(i+.5)*depth/ceil(depth/4.931)-depth*.5
                    box("granite",(x,(base+top-.30)*.5,.018),(.281,top-.30-base,.116))
                    # Restricted louvers at the low, downhill end only.
                    if s*x<-.238*depth:
                        vent(x+1.049,top-1.137,1.487)
        if "rear" not in block["blind"]:
            with local((0,0,-block["full"]),ry(pi)):
                stock("granite",(0,top-.614,.063),(2*w,.632,.134))
                box("cast",(0,top-.959,.097),(2*w,.054,.079))
    # Floors between leases are real so the recesses never expose a hollow
    # facade. Keep the retaining plate over the full measured extension.
    for i,(f,volume) in enumerate(zip(p["floors"],p["volumes"])):
        a,b,r,v=volume["rect"]
        if i==0 and block["extension"]["required"]:
            b=-block["full"]
        y=f["y"]+f["height"]
        top_floor=i+1==len(p["floors"])
        terrace=not top_floor and p["volumes"][i+1]["rect"]!=[a,b,r,v]
        group("Roof" if top_floor or terrace else "Shell")
        stock("granite" if terrace else "roof" if top_floor else "paving",((a+r)/2,y-.15,(b+v)/2),
              (r-a-.018,.30,v-b-.018),collision="concrete")
        if top_floor or terrace:
            for side in SIDES:
                z=v-.103 if side==1 else b+.103
                x=r-.103 if side==1 else a+.103
                if top_floor or (v if side==1 else b)!=p["volumes"][i+1]["rect"][3 if side==1 else 1]:
                    box("granite",((a+r)*.5,y+.179,z),(r-a,.384,.204))
                    box("cast",((a+r)*.5,y+.386,z),(r-a,.038,.234))
                if top_floor or (r if side==1 else a)!=p["volumes"][i+1]["rect"][2 if side==1 else 0]:
                    box("granite",(x,y+.179,(b+v)*.5),(.204,.384,v-b-.407))
                    box("cast",(x,y+.386,(b+v)*.5),(.234,.038,v-b-.418))
    roof(p)


def roof(p):
    group("Roof")
    a,b,r,v=p["volumes"][-1]["rect"]
    top=sum(f["height"] for f in p["floors"])
    bank=p["usage"]=="commercial"
    width=r-a
    depth=v-b
    if not bank:
        for j in range(ceil(width/.884)):
            x=a+(j+.5)*width/ceil(width/.884)
            box("steel",(x,top+.006,(v+b)/2),(.027,.023,depth-.357))
    # The lift overrun sits directly over the stair and car reservation.
    l,back,right,front=p["block"]["core"]
    x=max(a+1.473,min(r-1.473,(l+right)/2))
    z=max(b+1.906,min(v-1.906,(back+front)/2))
    with local((x,top,z)):
        box("granite" if bank else "brick",(0,1.271,0),(2.248,2.542,3.206))
        box("cast",(0,2.623,0),(2.447,.164,3.382))
        with local((0,0,1.572)):
            vent(0,1.759,1.737)
        for s in SIDES:
            rod("steel",(s*.546,2.647,-.51),(s*.546,3.192,-.51),.161,14)
            box("cast",(s*.546,3.184,-.51),(.475,.073,.461))
    n=1 if width<9 else 2 if width<40 else 4
    for j in range(n):
        u=a+width*(j+.5)/n
        z0=v-depth*.71
        if abs(u-x)<2.362 and abs(z0-z)<2.932:
            continue
        with local((u,top,z0)):
            box("cast",(0,.191,0),(2.059,.391,2.491))
            box("steel",(0,.639,0),(1.868,.593,2.338))
            for s in SIDES:
                rod("soot",(0,.901,s*.51),(0,1.024,s*.51),.454,24)
                for rad in (.43,.35,.27,.19):
                    ring("steel",(0,1.024,s*.51),Y,rad,.013,24)


def grain_samples():
    group("Grain")
    for x in (-1.517,-.47,.47,1.517):
        box("walnut",(x,.505,0),(.081,1.011,.48),.003)
    box("umber",(0,.184,0),(3.158,.047,.519),.004)
    box("walnut",(0,1.021,0),(3.256,.086,.594),.007)
    for j,name in enumerate(("WHEAT","RYE","CORN","OATS","WHEAT","RYE")):
        x=(j-2.5)*.495
        box("ochre" if j%3 else "wood",(x,.543,0),(.466,.612,.429),.009)
        box("linen",(x,.547,.217),(.306,.139,.017),.003)
        lettering("cast",name,(x,.549,.228),.261,.054,"Sans",.002)
        # Crimped sample tins and wire bale catches on the front lip.
        with local((x,1.064,-.011)):
            lathe("cast" if j%2 else "steel",(0,0,0),Y,
                [(0,.116),(.021,.131),(.038,.124),(.218,.124),(.224,.131),(.243,.129),(.246,.117)],22)
            ring("gilt",(0,.244,0),Y,.125,.007,24)
            box("linen",(0,.119,.119),(.107,.098,.016),.003)
            lettering("cast",str(37+j),(0,.119,.129),.083,.062,"Sans",.002)
            bend("steel",[(-.057,.245,0),(-.057,.277,0),(.057,.277,0),(.057,.245,0)],.009,.014)


def documents():
    group("Register")
    box("walnut",(0,1.209,0),(3.552,2.418,.413),.006)
    for j in range(4):
        for i in range(5):
            x,y=(j-1.5)*.857,.318+i*.447
            box("umber",(x,y,.222),(.831,.388,.047),.006)
            box("walnut",(x,y,.245),(.784,.347,.025),.003)
            box("gilt",(x,y+.047,.261),(.285,.117,.015),.004)
            box("linen",(x,y+.047,.27),(.247,.086,.006))
            lettering("cast",f"V  {51+i*4+j}",(x,y+.047,.275),.203,.058,"Sans",.001)
            bend("gilt",[(x-.162,y-.076,.24),(x-.162,y-.076,.306),
                         (x+.162,y-.076,.306),(x+.162,y-.076,.24)],.012,.024)


def queue_desk():
    group("Register")
    box("walnut",(0,.514,.021),(3.494,1.022,.675),.007)
    for s in SIDES:
        box("umber",(s*1.238,.54,-.271),(.834,.912,.177),.004)
        for j in range(3):
            box("walnut",(s*1.238,.243+j*.294,-.353),(.771,.261,.061),.006)
            bend("gilt",[(s*1.238-.113,.25+j*.294,-.363),(s*1.238-.113,.25+j*.294,-.412),
                         (s*1.238+.113,.25+j*.294,-.412),(s*1.238+.113,.25+j*.294,-.363)],.011,.018)
    box("granite",(0,1.038,0),(3.611,.072,.816),.008)
    for j in range(3):
        sheet(.59-j*.111,1.074+j*.003,.032,pi-.093+.082*j,j%2)
    box("cast",(-.446,1.094,-.022),(.512,.039,.388),.006)
    box("mat",(-.446,1.119,-.022),(.464,.017,.351),.003)
    rod("steel",(-.446,1.114,-.053),(-.446,1.196,-.053),.072,24)
    lathe("gilt",(-.446,1.196,-.053),Y,[(0,.085),(.016,.094),(.068,.059),(.081,.044),(.104,.041)],20)


def build(p):
    grade(p)
    for r in p["walls"]:
        wall(p,r)
        draw_facade(p,r,next(level for level in p["floors"] if level["id"]==r["floor"]))
    if p["access"]=="inaccessible":
        closed_front(p)
        return
    entry(p)
    if p["usage"]=="industrial":
        group("Girders")
        d,w,h=p["depth"],p["width"],p["floors"][0]["clear"]
        # Joists run across the narrow dimension. Straps and bolted beam
        # seats tie the ledgers into the two-bearing brick walls.
        short=min(w,d)
        n=max(1,round(max(w,d)/4.91))
        for j in range(n):
            frame=((0,h,-(j+.5)*d/n),ry(0)) if d>w else ((-w/2+(j+.5)*w/n,h,-d/2),ry(pi/2))
            with local(*frame):
                box("walnut",(0,-.193,0),(short-.418,.386,.243),.005)
                for s in SIDES:
                    x=s*(short*.5-.415)
                    box("cast",(x,-.402,0),(.437,.047,.315),.004)
                    box("cast",(x,-.219,.124),(.167,.479,.021),.003)
                    for v in (-.105,-.294):
                        rod("steel",(x,v,.101),(x,v,.162),.021,6)
    for i,item in enumerate(p["joinery"]):
        with local(item["at"],ry(radians(item["yaw"]))):
            name=item["id"]
            if name=="board":
                council(("SAMPLE",))
            elif name=="records":
                documents()
            elif name=="grain":
                grain_samples()
            elif name=="intake":
                queue_desk()
            elif name=="scales":
                weigh("LB   NET")
            else:
                cartons(i+7)
            solid(item["surface"],item["center"],item["size"])

