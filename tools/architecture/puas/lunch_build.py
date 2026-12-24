"""Traditional narrow lunch rooms, 2 floors, stair at the blind party wall."""
from math import atan2, cos, hypot, pi, sin, tau
from city_build import (V, X, Y, Z, I, rx, ry, rz, box, part, section, rod, ring, bend, beam,
                        lathe, group, SIDES, f, local, stock, solid, lettering, sash,
                        doorway, apron, flat_roof, ANGLES)


def stair(p):
    spec, = p["stairs"]
    left, end, right, front = spec["rect"]
    x = (left+right)/2
    base, upper = p["floors"]
    width, run, rise = right-left,front-end,upper["y"]-base["y"]
    count = spec["steps"]
    tread, riser = run/count,rise/count
    angle = rx(atan2(rise,run))
    center = V((x,base["y"]+rise/2,(end+front)/2))
    group("Stairs")
    # Stair collision follows the rake through the tread noses with half-step allowance.
    solid("wood",center-angle@Y*.059,(width,.243,hypot(run,rise)),angle)
    for i in range(count):
        z,y = front-i*tread,base["y"]+(i+1)*riser
        stock("walnut",(x,y-.027,z-tread/2+.013),(width-.115,.054,tread+.031),.005)
        stock("cream",(x,y-riser*.5-.017,z-.019),(width-.119,riser-.029,.034),.003)
        # Antislip strips are screwed across the traffic path. Retain wood at the sides.
        for dz in (-.052,-.083):
            box("cast",(x,y+.002,z+dz),(width-.263,.005,.017),.001)
        rod("gilt",(x-width/2+.067,y-.025,z+.026),(x+width/2-.067,y-.025,z+.026),.014,10)
        for side in SIDES:
            rod("steel",(x+side*.603,y+.003,z-.052),(x+side*.603,y+.007,z-.052),.005,6)
        if i in (0,1,2):
            for j in range(-4,5):
                scroll = []
                for k in range(26):
                    t = k/25.
                    r = .052-.036*t
                    scroll.append((x+j*.139+r*cos(tau*t*1.37),y-.115+r*sin(tau*t*1.37),z+.002))
                f.sweep("cast",scroll,.004,5)
    for side in SIDES:
        u = x+side*(width/2-.055)
        beam("walnut",(u,-.041,front+.05),(u,rise-.041,end+.05),.095,.289,.006)
        # Carried string shields the enclosed stair void.
        section("walnut",[(front,0),(end,rise),(end,0)],(u,0,0),.064,ry(-pi/2))
        u -= .046*side
        hand = [(u,.864,front+.13),(u,1.07,front+.13),(u,1.07,front),
                (u,rise+1.07,end),(u,rise+1.07,end-.189),(u,rise+.859,end-.189)]
        bend("walnut",hand,.044,.133,15)
        for i in range(0,count,4):
            y,z = .939+i*riser,front-i*tread
            rod("gilt",(u,y,z),(u,y+.138,z),.016)
            rod("cast",(u,y,z),(u+.106*side,y,z),.021)
            rod("gilt",(u+.079*side,y,z),(u+.101*side,y,z),.055)
        for i,z in enumerate((front+.063,end-.086)):
            y = i*rise
            lathe("cream",(u,y,z),Y,[(0,.076),(.15,.076),(.173,.067),(.196,.071),(.254,.05),
                 (.811,.052),(.867,.065),(.901,.062),(.924,.072),(1.018,.071),(1.067,.062)],24)
            # Turned neck, brass fillet and a continuous egg-shaped hand stop.
            turn=[(0,.071),(.021,.08),(.033,.081),(.044,.078),(.055,.069),(.058,.036)]
            turn.extend((.114+.069*sin(t),.059*cos(t)) for t in [-.94+.175*j for j in range(15)])
            lathe("walnut",(u,y+1.066,z),Y,turn,32)
            ring("gilt",(u,y+1.123,z),Y,.044,.006,28)
    for i in range(3):
        y,z = base["y"]+2.37+i*rise*.36,front-.594-run*.3635*i
        with local((left+.012,y,z),ry(pi/2)):
            group("Lighting")
            box("pine",(0,0,.043),(.177,.249,.081),.011)
            bend("gilt",[(0,-.05,.081),(0,-.05,.246),(0,.04,.246)],.014,.055)
            lathe("cast",(0,-.041,.244),Y,[(0,.015),(.026,.032),(.043,.059),
                  (.062,.079),(.069,.081),(.077,.076)],28)
            lathe("opal",(0,.021,.244),Y,[(.011,.069),(.025,.084),(.039,.094),(.056,.1),
                  (.077,.103),(.099,.103),(.121,.1),(.143,.094),(.163,.084),(.181,.072),
                  (.196,.056),(.206,.039),(.213,.021),(.215,.005)],32)
            ring("gilt",(0,.03,.244),Y,.079,.006,28)


def deck(p):
    w,d = p["width"]/2,p["depth"]
    left,end,right,front = p["stairs"][0]["rect"]
    group("Shell")
    stock("brick",(0,-.51,-d/2),(2*w,1.0,d),collision="concrete")
    group("Interiors")
    stock("checkers",(0,-.003,-d/2),(2*w,.014,d))
    group("Shell")
    # Floor slab reaches the top nose. Trim the rest of the headwell, including the approach.
    for y,l,r,a,b in ((3.85,-w+.07,right,-d+.09,end),(3.85,right,w-.07,-d+.09,-.075),
                      (7.25,-w+.06,w-.06,-d+.06,-.06)):
        center = ((l+r)/2,y-.156,(a+b)/2)
        stock("plaster",center,(r-l,.288,b-a),collision="concrete")
        stock("wood",(center[0],y-.006,center[2]),(r-l,.012,b-a))
        if y==3.85:
            group("Ceiling")
            for i in range(int((b-a)/.889)):
                box("pine",(center[0],y-.31,a+i*.889),(r-l,.02,.033),.003)
            for i in range(int((r-l)/.896)):
                box("pine",(l+i*.896,y-.31,center[2]),(.023,.024,b-a),.002)
            group("Shell")
    # Header, trimmer, frieze above the first landing.
    group("Interiors")
    stock("tile",(2.57,3.851,-12.05),(4.518,.008,3.44))
    box("walnut",(-4.032,3.687,end-.043),(1.687,.319,.133),.007)
    box("walnut",(right,3.682,-4.206),(.078,.346,7.898),.005)


def glass(x,b,w,h,t):
    group("Glazing")
    part("glass",[(x+s*w/2,y,-t/2) for s,y in ((-1,b),(1,b),(1,b+h),(-1,b+h))],[(0,1,2,3)])
    solid("glass",(x,b+h/2,-t/2),(w,h,.04))


def lights(o,t):
    x,b,w,h = o["u"],o["at"][1],o["width"],o["height"]
    glass(x,b,w,h,t)
    group("Sashes")
    hatch = o["id"]=="pass"
    for s in SIDES:
        box("walnut",(x+s*(w/2-.043),b+h/2,-t/2),(.086,h,t+.047),.006)
        box("walnut",(x,b+h*(s+1)/2,-t/2),(w+.094,.082,t+.044),.006)
    box("gilt",(x,b+.045,-t/2),(w,.025,t+.085),.003)
    box("walnut",(x,b+h/2,-t/2),(.066,h,t-.055),.003)
    if hatch:
        box("steel",(x,b,-t/2),(w+.185,.078,t+.53),.014)
        for s in SIDES:
            u = x+s*.805
            beam("pine",(u,b-.216,.014),(u,b-.045,.219),.033,.046)
            box("pine",(u,b-.143,.02),(.087,.249,.034),.006)
            rod("cast",(u,b+.191,-.013),(u,b+.327,-.013),.019)
        return
    box("wine",(x,b+h-.548,-t/2),(w,.102,t+.074),.006)
    for i in range(1,8):
        box("gilt",(x+(i-4)*w/8,b+h-.261,-t/2),(.019,.47,.059))
    box("wine",(x,b/2,.031),(w+.114,b,.092),.006)
    for i in (-1,0,1):
        box("umber",(x+i*w/3,b/2,.084),(w/3-.071,b-.144,.041),.008)
        box("wine",(x+i*w/3,b/2,.115),(w/3-.134,b-.236,.034),.007)
    box("granite",(x,b-.031,.061),(w+.193,.093,.277),.013)
    screen = "SANDWICHES" if x<0 else "BREAKFAST"
    lettering("cream",screen,(x,2.144,-.124),1.704,.132,"Serif",.003)
    for dy in (-.122,.122):
        box("gilt",(x,2.144+dy,-.12),(1.907,.009,.005))


def elevation(p,r):
    level = next(l for l in p["floors"] if l["id"]==r["floor"])
    y,t = level["y"],r["thickness"]
    cap = y+level["height"]
    exterior = t>.2
    def panel(a,b,base,high):
        if min(b-a,high-base)<.001:
            return
        w,x,mid = b-a,(a+b)/2,(base+high)/2
        group("Shell")
        stock("brick" if exterior else "plaster",(x,mid,-t/2),(w,high-base,t),collision="concrete")
        group("Interiors")
        if exterior:
            stock("wash" if y==0 else "plaster",(x,mid,-t-.005),(w,high-base,.01))
        if base!=y:
            return
        for face in ([-t] if exterior else [-t,0]):
            sign = -1 if face else 1
            h = min(.17,high-base-.01)
            box("walnut",(x,y+h/2,face+sign*.021),(w,h,.041),.004)
            if high-y>1.17 and r["face"] in ("west","east") and not r["id"].endswith("string"):
                stock("walnut",(x,y+.553,face+sign*.017),(w,.827,.034))
                box("umber",(x,y+.993,face+sign*.028),(w,.073,.059),.006)
                for j in range(int(w/.621)):
                    box("umber",(a+.08+j*.621,y+.568,face+sign*.042),(.067,.769,.026),.003)
    with local((r["x"],0,r["z"]),ry(ANGLES[r["face"]])):
        start = -r["span"]/2
        for o in sorted((o for o in p["openings"] if o["run"]==r["id"]),key=lambda o:o["u"]):
            u,b,h,w = o["u"],o["at"][1],o["height"],o["width"]
            jamb = .052 if o["kind"] in ("door","passage") else 0
            l,stop = u-w/2-jamb,u+w/2+jamb
            panel(start,l,y,cap)
            panel(l,stop,y,b)
            panel(l,stop,b+h+jamb,cap)
            if jamb:
                doorway(o,t)
            elif o["id"]=="pass" or o["kind"]=="shopfront":
                lights(o,t)
            else:
                sash(dict(o,floor="street"))
                if y:
                    group("Window")
                    for side in SIDES:
                        x = u+side*(w/2+.048)
                        box("walnut",(x,b+.968,.021),(.097,2.02,.086),.005)
                        box("wine",(x,b+.962,.077),(.052,2.033,.031),.003)
                    box("wine",(u,b+h+.112,.077),(w+.295,.172,.143),.007)
                    box("cream",(u,b+.692,-.236),(w-.08,.059,.084))
                    for j in range(4+int((u+2)*2)%6):
                        box("linen",(u,b+h-.04-j*.046,-.293),(w+.01,.013,.062),.002,rx(.4))
            start = stop
        panel(start,r["span"]/2,y,cap)


def entry():
    group("Front")
    # Revolution-era castings retained when the shop became a luncheonette.
    for x in (-3.023,-.125,1.813,4.763):
        with local((x,0,.067)):
            box("granite",(0,.111,0),(.349,.222,.365),.01)
            box("wine",(0,.405,0),(.261,.371,.279),.006)
            for y,r in ((.229,.146),(.598,.137),(.662,.114),(2.838,.122),(2.918,.143)):
                rod("umber",(0,y-.022,0),(0,y+.021,0),r,20)
            lathe("wine",(0,0,0),Y,[(.57,.118),(.691,.088),(.753,.081),(2.739,.079),
                 (2.81,.116),(2.871,.106),(2.939,.149),(3.082,.142)],24)
            for i in range(12):
                v = ry(i*pi/6)@Z*.084
                rod("wine",v+Y*.732,v+Y*2.76,.013,7)
            box("umber",(0,3.103,0),(.322,.101,.328),.011)
            for s in SIDES:
                rod("gilt",(s*.091,.543,.14),(s*.091,.543,.153),.011,8)
    with local((.85,0,0)):
        # The paired leaves fold flat to the inside trim. The stops remain in the threshold.
        for s in SIDES:
            u = s*(.84+.094)
            with local((u,0,-.421)):
                box("wine",(0,.335,0),(.077,.62,.807),.008)
                box("umber",(-s*.032,.335,0),(.025,.482,.701),.006)
                box("wine",(0,2.104,0),(.078,.18,.801),.008)
                for z in (-.377,.377):
                    box("wine",(0,1.193,z),(.077,1.993,.094),.004)
                with local((0,.603,0),ry(s*pi/2)):
                    glass(0,0,.714,1.401,.038)
                group("Front")
                solid("wood",(0,1.115,0),(.089,2.23,.799))
                bend("gilt",[(-s*.037,.891,-.266),(-s*.122,.891,-.266),
                             (-s*.122,1.363,-.266),(-s*.037,1.363,-.266)],.015,.041,12)
            for y in (.184,1.043,2.061):
                rod("gilt",(.858*s,y-.084,-.071),(.858*s,y+.084,-.071),.017,10)
        box("wine",(0,2.735,.013),(1.788,.699,.079),.008)
        box("umber",(0,2.657,.063),(1.553,.429,.041),.007)
        lettering("cream","1785",(0,2.661,.086),.734,.213,"Serif")
        for x in (-.58,.58):
            rod("gilt",(x,2.658,.084),(x,2.658,.093),.034,18)
    for y,h,d,key in ((3.113,.087,.384,"umber"),(3.238,.186,.211,"wine"),
                       (3.568,.628,.169,"wine"),(3.869,.085,.282,"umber"),
                       (3.948,.068,.318,"granite"),(4.042,.111,.196,"cream")):
        box(key,(0,y,d/2),(10.217,h,d),.007)
    lettering("cream","JUNIPER  LUNCH",(.83,3.564,.171),6.304,.383,"Serif",.038)
    for y in (3.319,3.79):
        box("gilt",(.847,y,.188),(8.296,.011,.019),.002)
    # Folded aluminum sun hood and six tension stays into the old columns.
    box("wine",(.866,3.016,.729),(8.349,.092,1.463),.014,rx(.093))
    for i in range(26):
        box("umber",(-3.077+.318*i,3.071,.74),(.032,.025,1.432),.003,rx(.093))
    box("umber",(.866,2.891,1.456),(8.367,.19,.068),.008)
    for y in (2.83,2.939):
        box("gilt",(.866,y,1.497),(8.331,.015,.016),.002)
    for x in (-3.048,-1.695,-.154,1.841,3.044,4.767):
        rod("cast",(x,3.824,.152),(x,2.972,1.425),.018,10)
        rod("gilt",(x,3.396,.79),(x,3.305,.926),.031,8)
        box("cast",(x,3.824,.189),(.133,.136,.091),.004)
    for x in (-1.627,.85,3.25):
        box("pine",(x,2.961,.617),(.612,.118,.197),.009)
        box("opal",(x,2.889,.617),(.55,.043,.131),.009)
    # Return blade reads from either end of the block.
    with local((-4.011,0,.081)):
        for y in (3.96,6.194):
            box("cast",(0,y,.021),(.234,.348,.221),.006)
            rod("cast",(0,y,.134),(0,y,1.45),.043,12)
            beam("cast",(0,y-.257,.089),(0,y,.537),.05,.053)
        box("wine",(0,5.104,.941),(.289,2.779,.91),.07)
        for s in SIDES:
            with local((s*.152,5.104,.941),ry(s*pi/2)):
                for i,ch in enumerate("LUNCH"):
                    lettering("opal",ch,(0,.976-.488*i,.004),.353,.346,"Sans",.027)
                for u in SIDES:
                    box("gilt",(u*.391,0,0),(.022,2.581,.021))
                    box("gilt",(0,1.263*u,0),(.771,.018,.019))
    group("Crown")
    for y,h,d,key in ((6.964,.121,.156,"granite"),(7.143,.23,.178,"redstone"),
                       (7.346,.175,.307,"wine"),(7.466,.083,.352,"umber"),
                       (7.587,.163,.292,"wine"),(7.694,.071,.409,"granite")):
        stock(key,(0,y,d/2),(10.239,h,d),.004)
    for i in range(32):
        x = -4.957+i*.319
        box("granite",(x,7.183,.221),(.142,.154,.123),.005)
        if i%6==0:
            box("redstone",(x,7.042,.174),(.22,.412,.16),.004)
    section("wine",[(-1.8,7.612),(-1.8,7.885),(-1.35,7.956),(-.99,8.161),
                    (.99,8.161),(1.35,7.956),(1.8,7.885),(1.8,7.612)],(0,0,.075),.315)
    box("granite",(0,8.199,.075),(2.131,.094,.386),.009)
    lettering("cream","1 9 2 4",(0,7.931,.246),1.167,.241)
    group("Service")
    # The door and stair signs are seen from the approach, not through furniture.
    for x,y,z,text,width in ((1.42,6.446,-10.151,"WASHROOM",.83),
                             (-1.3,6.446,-10.151,"OFFICE",.59),(.85,2.683,-8.146,"KITCHEN",.71)):
        box("wine",(x,y,z),(width+.216,.245,.062),.006)
        lettering("cream",text,(x,y,z+.035),width,.109,"Sans",.007)
    with local((-3.034,2.751,-1.229),ry(pi/2)):
        box("wine",(0,0,0),(1.332,.256,.087),.007)
        lettering("cream","BANQUET  HALL",(0,0,.046),1.151,.115,"Sans",.007)
    # Return water riser and kick plates below the washroom basins.
    for x in (1.03,1.169):
        rod("steel",(x,3.847,-13.703),(x,6.942,-13.703),.034)
        for y in (4.041,5.113,6.661):
            ring("cast",(x,y,-13.703),Y,.037,.009,14)
            box("cast",(x,y,-13.745),(.115,.026,.039))
    box("steel",(2.264,5.978,-13.692),(.823,.438,.111),.014)
    for i in range(9):
        box("cast",(2.264,5.823+i*.038,-13.632),(.731,.023,.042),.003,rx(-.37))
    # Enclosed grease riser on the kitchen stack, curb and upblast fan.
    box("steel",(3.739,7.641,-11.293),(.891,.644,.863),.012)
    lathe("steel",(3.739,7.92,-11.293),Y,[(0,.311),(.099,.344),(.142,.452),
          (.299,.503),(.357,.535),(.392,.503),(.411,.37)],32)
    rod("cast",(3.739,8.225,-11.293),(3.739,8.364,-11.293),.338,32)
    for j in range(9):
        z = -11.293+(j-4)*.069
        rod("steel",(3.739-.367,8.38,z),(3.739+.367,8.38,z),.011,8)


def build(p):
    import lunch_furnish_build
    for r in p["walls"]:
        elevation(p,r)
    deck(p)
    stair(p)
    entry()
    flat_roof(p)
    apron(next(o for o in p["openings"] if o["id"]=="shop"),p["aprons"][0])
    from trade_interiors import register
    register(p,"JUNIPER","MEAL   RELIEF","LOT   731","wine")
    lunch_furnish_build.joinery(p)
