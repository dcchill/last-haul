"""Bearing brick, joisted office, saw-cut repair bay and high cast carriage opening."""
from math import cos, pi, sin, tau
from city_build import (V, X, Y, Z, I, rx, ry, rz, box, part, section, rod, ring, bend,
                        beam, lathe, group, SIDES, f, local, stock, solid, lettering,
                        sash, doorway, flat_roof, ANGLES)
from east_flight_build import flight


def rollup(o):
    x,_,z = o["at"]
    w,h = o["width"],o["height"]
    group("Shutter")
    # Galvanized interlocking curtain, end locks and inside slide bolts.
    stock("cast",(x,h/2,z),(w+.09,h,.052),.005,collision="metal")
    for j in range(28):
        y = (j+.5)*h/28
        box("steel" if j not in (2,3,24) else "ochre",(x,y,z+.036),(w,.116,.046),.005,rx(.093))
        box("cast",(x,y-.043,z+.064),(w,.017,.018),.003)
        for s in SIDES:
            u = x+s*(w/2-.108)
            rod("cast",(u,y,z+.049),(u,y,z+.071),.011,7)
    for s in SIDES:
        u = x+s*(w/2+.041)
        box("cast",(u,h/2,-.129),(.149,h,.401),.011)
        box("pine",(u,h/2,.08),(.072,h,.027),.004)
        for j in range(7):
            q = (u,.197+j*.489,.088)
            rod("steel",q,V(q)+Z*.024,.018,6)
        box("cast",(u-s*.334,.511,-.197),(.681,.188,.069),.004)
        rod("steel",(u-s*.719,.533,-.25),(u,.533,-.25),.028)
        bend("steel",[(u-s*.52,.668,-.089),(u-s*.52,.668,.018),
                      (u-s*.201,.668,.018),(u-s*.201,.668,-.089)],.022,.059)
    box("pine",(x,3.55,-.324),(w+.326,.434,.492),.013)
    for s in SIDES:
        box("cast",(x+s*2.29,3.577,-.371),(.047,.394,.501),.004)
    # The loading company stencilled a single bay number before the conversion.
    box("pine",(x,1.886,-.052),(.752,.482,.048),.009)
    lettering("cream","03",(x,1.886,-.022),.417,.353,"Sans",.008)
    box("cast",(x,.052,-.147),(w,.106,.203),.006)
    box("steel",(x,.019,-.109),(w,.038,.607),.003)
    # Loading apron slopes down to the pavement without crossing the pedestrian ramp.
    axis = rx(.126)
    slab = (w+.198,.167,1.974)
    stock("paving",V((x,0,0))+axis@V((0,-.088,.977)),slab,.012,axis,"concrete")
    for u in (x-1.23,x+1.23):
        box("steel",V((u,0,0))+axis@V((0,-.005,.977)),(.067,.014,1.965),.003,axis)


def shopfront(p):
    front = next(r for r in p["walls"] if r["id"]=="street_front")
    def panel(left,right,a,b):
        if right-left<=.001 or b-a<=.001:
            return
        x,mid = (left+right)/2,(a+b)/2
        group("Shell")
        stock("brick",(x,mid,-.15),(right-left,b-a,.30),collision="concrete")
        group("Interiors")
        stock("wash",(x,mid,-.304),(right-left,b-a,.008))
        if not a:
            stock("umber_stone",(x,.312,.022),(right-left,.624,.044),.003)
            box("granite",(x,.639,.033),(right-left,.044,.089),.004)
    a = -front["span"]/2
    for o in sorted((o for o in p["openings"] if o["run"]==front["id"]),key=lambda o:o["u"]):
        u,y,w,h = o["u"],o["at"][1],o["width"],o["height"]
        jamb = .052 if o["kind"]=="door" else 0
        l,r = u-w/2-jamb,u+w/2+jamb
        panel(a,l,0,4.18)
        panel(l,r,0,y)
        panel(l,r,y+h+jamb,4.18)
        if o["id"]=="overhead":
            rollup(o)
        elif o["id"]=="shop":
            doorway(o,.30)
        else:
            sash(o)
        a=r
    panel(a,front["span"]/2,0,4.18)
    group("Steelwork")
    # Built-up steel lintel with angle flanges, bolted cover plate and weather lip.
    for y in (3.483,4.061):
        box("cast",(0,y,.066),(10.221,.069,.312),.004)
    box("pine",(0,3.766,.1),(10.182,.533,.098),.004)
    for i in range(39):
        x = -4.94+i*.26
        for y in (3.558,3.976):
            rod("steel",(x,y,.14),(x,y,.161),.013,9)
    lettering("cream","FRANKLIN  COIL",(0,3.76,.155),5.77,.294,"Sans",.018)
    # Raised gable on the front office. A belt course dies into blind fire walls.
    group("Crown")
    section("brick",[(-5.12,7.286),(5.12,7.286),(5.12,8.076),(4.308,8.076),(4.308,8.418),
          (3.652,8.418),(3.652,8.801),(2.417,8.801),(2.417,9.141),(-2.417,9.141),
          (-2.417,8.801),(-3.652,8.801),(-3.652,8.418),(-4.308,8.418),
          (-4.308,8.076),(-5.12,8.076)],(0,0,-.084),.296)
    for side in SIDES:
        for x,y,w in ((4.73,8.078,.88),(3.98,8.418,.719),(3.02,8.801,1.316)):
            box("granite",(side*x,y+.044,-.084),(w,.088,.394),.009)
        stock("brick",(4.815*side,5.834,.042),(.471,3.291,.084))
        box("granite",(4.818*side,7.407,.046),(.57,.157,.172),.007)
    box("granite",(0,9.191,-.09),(4.994,.103,.422),.011)
    box("cast",(0,7.631,.09),(8.922,.129,.189),.005)
    lettering("ghost","MOTOR  WORKS",(0,8.277,.069),5.318,.557,"Sans",.004)
    for i in range(4):
        with local((-3.612+i*2.42,7.419,.049)):
            bend("cast",[(0,0,0),(0,.128,.35),(0,.127,.711),(0,-.129,.737)],.021,.206)
            lathe("pine",(0,-.271,.73),Y,[(0,.201),(.018,.202),(.061,.106),(.124,.061),(.166,.034)],20)
            rod("opal",(0,-.295,.73),(0,-.236,.73),.076)
    group("Reader")
    with local(next(o["reader"] for o in p["openings"] if o["id"]=="shop")):
        box("steel",(0,0,-.087),(.279,.462,.093),.011)
        box("cast",(0,0,-.043),(.238,.421,.097),.013)
        box("pine",(0,.087,.009),(.174,.123,.019),.004)
        lettering("cream","PASS",(0,.101,.021),.131,.041,"Sans",.004)
        for i in range(3):
            for j in range(3):
                box("steel",((i-1)*.055,-.043-.041*j,.011),(.041,.026,.018),.004)
        box("opal",(0,.166,.009),(.106,.01,.013),.003)
        box("steel",(0,.234,.008),(.341,.033,.291),.005,rx(-.13))
        bend("steel",[(0,.237,-.079),(0,.634,-.079),(.211,.634,-.079),(.211,2.116,-.079)],.016)
        box("pine",(0,-.409,-.086),(.616,.238,.083),.007)
        lettering("cream","SERVICE  PASS",(0,-.377,-.037),.496,.062,"Sans",.004)
        lettering("cream","JUNIPER  /  1785",(0,-.466,-.037),.534,.044,"Sans",.004)
    box("pine",(-3.36,2.882,.054),(1.593,.359,.102),.007)
    lettering("cream","1787",(-3.36,2.876,.11),.796,.198)
    box("cast",(-3.36,3.189,.392),(2.12,.071,.911),.005,rx(.06))
    box("opal",(-3.36,3.106,.334),(.477,.086,.143),.007)


def structure(p):
    group("Shell")
    stock("brick",(0,-.42,-14.70),(10.26,.82,29.4),collision="concrete")
    group("Interiors")
    stock("paving",(0,-.007,-14.70),(10.26,.014,29.4))
    group("Shell")
    # Split deck and trimmers form the stair head. The low deck behind is a roof only.
    for l,r,a,b,y in ((-5.08,3.22,-11.9,-.06,4.18),(3.22,5.08,-11.90,-9.31,4.18),
                       (-5.08,5.08,-29.34,-11.9,4.18),(-5.08,5.08,-11.84,-.06,7.64)):
        c = (l+r)*.5
        z = (a+b)*.5
        stock("plaster",(c,y-.159,z),(r-l,.282,b-a),collision="concrete")
        stock("wood",(c,y-.009,z),(r-l,.018,b-a))
    group("Framing")
    stock("walnut",(4.041,4.025,-9.391),(1.642,.31,.162),.009)
    stock("walnut",(3.233,4.025,-4.821),(.11,.31,9.092),.009)
    for z in (-14.5,-18.5,-23.4,-27.2):
        stock("walnut",(0,3.716,z),(9.654,.328,.258),.009)
        stock("walnut",(0,1.772,z),(.314,3.45,.314),.01,collision="wood")
        stock("walnut",(0,3.387,z),(1.126,.281,.366),.011)
        box("cast",(0,.084,z),(.373,.168,.372),.009)
        for side in SIDES:
            beam("walnut",(side*.117,2.761,z),(side*.832,3.561,z),.194,.194,.007)
            box("cast",(0,3.508,z+side*.191),(.226,.388,.029),.004)
            box("cast",(0,3.388,z+side*.182),(.976,.063,.021),.003)
            for y in (3.394,3.596):
                rod("steel",(0,y,z+side*.191),(0,y,z+side*.221),.034,6)
            for x in (-.439,.439):
                rod("steel",(x,3.39,z+side*.187),(x,3.39,z+side*.213),.022,6)
        for s in SIDES:
            box("redstone",(s*4.779,3.452,z),(.168,.224,.339),.007)
    # Bent return conduit and straps run along the masonry just below the joists.
    for side in SIDES:
        x = side*4.756
        # The higher run takes the outer radius. Both sweeps land in the
        # gland plates rather than collapsing to a single riser at the bend.
        for offset in (0,.077):
            y = 3.146+offset
            front, rear = -12.252+offset, -28.743-offset
            bend("steel",[(x,1.953,front),(x,y,front),(x,y,rear),(x,1.953,rear)],.023,.147+offset)
            for z in (front,rear):
                rod("cast",(x,1.958,z),(x,2.036,z),.034,12)
        for z in (-12.2135,-28.7815):
            box("cast",(x,1.834,z),(.162,.302,.278),.009)
            box("pine",(x-side*.085,1.834,z),(.024,.276,.254),.006)
            for y in (1.73,1.938):
                for s in SIDES:
                    rod("steel",(x-side*.092,y,z+.09*s),(x-side*.107,y,z+.09*s),.009,6)
            for y in (2.312,2.83):
                box("cast",(x,y,z),(.166,.04,.176),.005)
        for i in range(1,9):
            box("cast",(x,3.185,-12.162-i*1.914),(.147,.165,.036),.004)
    group("Roof")
    # Patch panels sit above the roof decking. Joist bearings continue to the back wall.
    stock("roof",(0,4.371,-20.626),(10.031,.154,17.659),axes=rx(-.0129))
    for j in range(-8,9):
        box("steel",(j*.599,4.45,-20.626),(.018,.026,17.479),.003,rx(-.0129))
    for s in SIDES:
        x = s*5.014
        stock("brick",(x,4.464,-20.62),(.209,.648,17.514))
        box("granite",(x,4.826,-20.62),(.244,.076,17.583),.005)
        y = 4.41
        for z in (-15.706,-24.16):
            lathe("steel",(s*3.926,y,z),Y,[(-.144,.281),(.146,.236),(.184,.298),(.207,.296),
                (.224,.159),(.547,.159),(.567,.282),(.717,.297),(.818,.036)],24)
        bend("cast",[(s*4.73,4.371,-29.108),(s*4.73,4.371,-29.535),
                     (s*4.73,-.107,-29.535),(s*4.73,-.218,-29.711)],.069,.086)
        for y in (.724,2.679,4.213):
            ring("steel",(s*4.73,y,-29.535),Y,.079,.012)
            box("cast",(s*4.73,y,-29.462),(.184,.056,.198),.006)
    stock("brick",(0,4.361,-29.29),(9.863,.369,.231))
    stock("granite",(0,4.581,-29.29),(9.861,.071,.262))
    # Internal drains keep the office runoff out of the main workroom.
    small = dict(p,depth=11.91,party={"rear":"repair"})
    flat_roof(small)


def service_apron(p):
    """Cast curb returns and a rubbed lip fitted to Franklin's sloping walk."""
    from math import atan2, hypot
    x = next(o for o in p["openings"] if o["id"]=="shop")["at"][0]
    spec = p["aprons"][0]
    span,run,drop = spec["span"],spec["length"],spec["drop"]
    # Millimetres below the threshold at z=.45 and .82, left to right every
    # 152.5 mm on the actual baked walk. Keep the lip within 5 mm of contact.
    if (x,span,run,drop)!=(-3.36,1.83,.82,.192):
        raise ValueError("resurvey the service apron at this door")
    near = [167,160.4,153.8,147.2,140.6,133.9,127.3,120.7,114.1,109.1,104.9,100.8,100.3]
    toe  = [183.4,176.7,170.1,163.5,156.9,150.3,145.5,141.3,137.1,132.9,128.6,124.4,120.2]

    def surface(i,z):
        t=(z-.45)/.37
        paving=-.001*(near[i]*(1-t)+toe[i]*t)
        return max(-z*drop/run,paving)+.0028

    with local((x,0,0)):
        group("Grade")
        angle=rx(atan2(drop,run))
        solid("concrete",angle@V((0,-.096,hypot(drop,run)*.5)),
              (span,.192,hypot(drop,run)),angle)
        # The walking plane is the union of the incline and the original paving.
        # Fit the wearing course over both surfaces so the joint stays transverse.
        stations=[0,.16,.30,.38]+[.40+i*.015 for i in range(29)]
        loops=[]
        for z in stations:
            loops.append([(-span/2,-.236,z),(span/2,-.236,z)]+[
                ((i-6)*.1525,surface(i,z),z) for i in range(12,-1,-1)])
        f.bridge("granite",loops)
        for s,i in ((-1,0),(1,12)):
            caps=[]
            u=s*(span/2-.043)
            for z in stations:
                y=surface(i,z)+.067*min(1,(run-z)/.36)+.006
                caps.append([(u+dx,v,z) for dx,v in ((-.043,-.22),(.043,-.22),(.043,y-.009),
                                                      (.034,y),(-.034,y),(-.043,y-.009))])
            f.bridge("granite",caps)
        for j in range(5):
            z=.126+j*.055
            box("umber_stone",(0,-z*drop/run+.004,z),(span-.239,.004,.014),.0008,angle)
        box("mat",(0,.009,-.724),(1.8,.018,.842),.004)
        for s in SIDES:
            box("ochre",(s*.84,.019,-.724),(.018,.005,.735))
            box("ochre",(0,.019,-.724+s*.36),(1.684,.005,.017))


def build(p):
    from city_build import wall
    from lunch_build import elevation
    import workshop_furnish_build
    for run in p["walls"]:
        if run["id"]=="street_front":
            shopfront(p)
        elif run["floor"]=="street":
            wall(p,run)
        else:
            elevation(p,run)
    structure(p)
    flight(p,"works")
    service_apron(p)
    workshop_furnish_build.joinery(p)
