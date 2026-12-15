"""Soft goods, vessels, botanical dressing, cable work, and shop accessories."""
from forms import *
from rooms import pillow,pull


def bags():
    for name,w,h,d,m in [("duffel_bag",.954,.375,.541,"mosscloth"),("child_backpack",.307,.394,.174,"hide"),
                        ("dry_bag",.343,.522,.312,"ochre"),("torn_refuse_sack",.619,.292,.46,"rubber")]:
        group(name)
        pillow(m,(0,.477*h,0),(w,h,d),0,.47)
        if name=="torn_refuse_sack":
            for i in range(5):
                box("kraft",(.254+i*.044,.034,i*.039),(.211,.028,.168),.01,ry(i*2))
            continue
        if name=="child_backpack":
            box("denim",(0,.124,.089),(.244,.192,.096),.039)
            badge(21,(0,.155,.139),.096,.04)
        for s in SIDES:
            x = s*w*.265
            bend("iron",[(x,-.004*h,0),(x,h*.056,d*.43),(x,h*.48,d*.49),(x,h*.89,d*.408),(x,h*.975,0),
                         (x,h*.9,-d*.397),(x,h*.44,-d*.509),(x,.079*h,-d*.346),(x,.028*h,0)],.014,.049)
            box("bolt",(x,h*.705,d*.46),(.04,.046,.022),.006)
        bend("rubber",[(-w*.24,h*.901,0),(-w*.218,h*1.083,0),(w*.219,h*1.083,0),(w*.241,h*.901,0)],.012)
    for split in [False,True]:
        group("fertilizer_sacks_split" if split else "fertilizer_sacks")
        for i in range(2 if split else 3):
            x,z = .027*i,.03*i
            pillow("kraft",(x,.076+i*.128,z),(.57,.159,.382),.17+i*1.47,.31)
            badge(20,(x,.156+i*.128,z),.227,.132,ry(.17+i*1.47)@rx(-pi/2))
        if split:
            for j in range(24):
                box("walnut",(.301+.121*sin(j*4),.013+.008*cos(j*2),j*.022-.357),(.061,.032,.113),.014,ry(j*2))
    group("folded_burlap_sack")
    for i in range(3):
        pillow("kraft",(0,.019+i*.026,0),(.423,.032,.295),i*.047,.19)
    group("suitcase")
    box("navy",(0,.413,0),(.451,.674,.257),.073,steps=5)
    for i in range(6):
        box("slate",((i-2.5)*.063,.412,.121),(.035,.531,.032),.015)
    for s in SIDES:
        rod("bolt",(s*.073,.69,-.105),(s*.073,.947,-.105),.012)
        rod("rubber",(s*.171,.057,-.064),(s*.171,.057,.027),.057,24)
        box("iron",(s*.171,.124,0),(.071,.067,.093))
    box("rubber",(0,.942,-.105),(.189,.039,.04),.017)


def site():
    group("water_tank")
    for i in range(6):
        d = ry(i*tau/6)@Z
        beam("iron",d*1.242,d*1.242+Y*2.029,.129,.144,.006)
        beam("iron",d*1.242,ry(tau/6)@d*1.242+Y*2,.077,.084)
        box("cast",d*1.242+Y*.13,(.358,.26,.358),.013)
    lathe("walnut",V(),Y,[(2,1.476),(2.13,1.467),(5.138,1.467)],56)
    for i in range(52):
        R = ry(i*tau/52)
        box("oak" if i%7==2 else "walnut",R@Z*1.485+Y*3.59,(.177,3.1,.057),.005,R)
    for h in [2.09,2.631,3.39,4.204,5.037]:
        rod("iron",(0,h,0),(0,h+.093,0),1.537,56)
    lathe("slate",V(),Y,[(5.099,1.628),(5.19,1.638),(5.933,.161),(6.001,.144)],56)
    for s in SIDES:
        rod("iron",(.209*s,0,1.61),(.209*s,5.264,1.61),.031)
        for y in [2.118,3.421,5.076]:
            rod("iron",(.209*s,y,1.448),(.209*s,y,1.611),.027)
    for i in range(16):
        rod("bolt",(-.214,i*.31+.225,1.618),(.214,i*.31+.225,1.618),.023)
    group("chair")
    lathe("iron",V(),Y,[(.061,.056),(.211,.056),(.244,.042),(.418,.041)],22)
    for i in range(5):
        p = ry(tau*i/5)@Z*.244
        beam("iron",(0,.152,0),p+.069*Y,.051,.038,.008)
        rod("rubber",p+Y*.047-X*.024,p+Y*.047+X*.024,.047)
    pillow("denim",(0,.452,0),(.526,.119,.484),soft=.213)
    bend("iron",[(0,.398,0),(0,.387,-.233),(0,.804,-.275)],.032,.071)
    box("denim",(0,.779,-.216),(.445,.406,.115),.047,rx(-.156),5)
    for s in SIDES:
        bend("iron",[(.158*s,.417,0),(.219*s,.416,0),(.231*s,.607,0)],.019)
        box("rubber",(.234*s,.624,.021),(.061,.036,.238),.012)
    group("iv_stand")
    rod("bolt",(0,.128,0),(0,1.236,0),.024)
    rod("turned",(0,1.177,0),(0,1.867,0),.014)
    rod("iron",(0,1.181,0),(0,1.253,0),.032)
    for i in range(5):
        p = ry(tau*i/5)@Z*.256
        rod("bolt",Y*.153,p+Y*.072,.02)
        rod("rubber",p+Y*.037-X*.017,p+Y*.037+X*.017,.036)
    bend("bolt",[(-.146,1.875,0),(-.143,1.809,0),(-.096,1.861,0),(.153,1.861,0),(.15,1.803,0),(.187,1.836,0)],.008)
    pillow("surgical",(.118,1.68,0),(.123,.275,.06))
    badge(14,(.119,1.692,.034),.085,.06)
    bend("ivory",[(.123,1.568,0),(.167,1.363,0),(.207,1.109,-.03),(.11,.788,.044),(.028,.824,0)],.004,.12)
    group("wheelchair")
    for s in SIDES:
        x = .257*s
        p = V((x,.308,-.095))
        ring("rubber",p,X,.286,.021,40)
        ring("bolt",p+X*.033*s,X,.249,.009,36)
        for i in range(20):
            rod("bolt",p-X*s*.021,p+rx(i*tau/20)@Y*.282,.003,6)
        rod("iron",p-X*.038,p+X*.038,.047)
        x *= .808
        bend("bolt",[(x,.223,-.228),(x,.964,-.228),(x,1,-.418)],.018)
        bend("bolt",[(x,.416,-.247),(x,.416,.193),(x,.135,.294)],.021)
        box("rubber",(x,.668,.023),(.062,.043,.357),.015)
        rod("iron",(x,.406,.108),(x,.671,.108),.014)
        box("iron",(x*.597,.114,.328),(.21,.027,.133))
        rod("rubber",(x-.023,.084,.251),(x+.023,.084,.251),.083)
        beam("bolt",(x,.221,-.176),(-x,.424,.083),.031,.028)
    box("denim",(0,.451,0),(.428,.069,.426),.022)
    box("denim",(0,.776,-.211),(.431,.328,.052),.019)


def vessels():
    for name,r,h,m in [("open_paint_tin",.091,.218,"navy"),("oil_drain_pan",.223,.091,"iron")]:
        group(name)
        lathe(m,V(),Y,[(0,r*.84),(.006,r*.941),(.021,r),(h,r),(h+.004,r*.961),(.017,r*.939),(.012,r*.867)],32)
        ring("bolt",Y*h,Y,r,.004)
        rod("rubber",Y*.018,Y*(h*.47),r*.937,32)
        if name=="open_paint_tin":
            badge(12,(0,.119,r+.003),.105,.053)
            sweep("bolt",[(cos(i*pi/20)*r,h*.796-sin(i*pi/20)*r,.01+sin(i*pi/20)*r) for i in range(21)],.003)
        if name=="oil_drain_pan":
            bend("rubber",[(-.083,.064,-.192),(-.081,.064,-.312),(.081,.064,-.312),(.081,.064,-.192)],.011)
    group("crushed_food_tin")
    loops = []
    for k in range(7):
        row = []
        for i in range(24):
            a = tau*i/24
            collapse = sin(pi*k/6)*cos(a*2+.27*k)
            row.append(V((.044*cos(a)*(1+.31*collapse),.009*k+.005*sin(2*a+k*.3),.034*sin(a)*(1+.72*collapse))))
        loops.append(row)
    # Both skins of the folded can are visible from eye height.
    outer = [list(reversed(row)) for row in loops]
    bridge("bolt",outer,False)
    bridge("iron",[[V((p.x*.964,p.y,p.z*.964)) for p in row] for row in loops],False)
    part("bolt",outer[0],[list(range(len(outer[0])))])
    part("iron",loops[0],[list(range(len(loops[0])))])
    sweep("iron",loops[0],.0018,6,True)
    sweep("iron",loops[-1],.002,6,True)
    group("wash_bottle")
    lathe("ivory",V(),Y,[(0,.029),(.011,.033),(.139,.033),(.162,.029),(.178,.016),(.195,.016)],28)
    rod("signal",Y*.182,Y*.204,.022,24)
    bend("signal",[(0,.194,0),(0,.244,0),(.079,.228,0),(.079,.217,0)],.006,.026)
    badge(14,(0,.092,.034),.042,.027)
    group("watering_can")
    lathe("patina",V(),Y,[(0,.099),(.008,.114),(.18,.106),(.196,.099),(.198,.092),(.014,.106)],32)
    for h in [.017,.176]:
        ring("bolt",Y*h,Y,.113,.005)
    rod("patina",(.082,.051,0),(.287,.246,0),.036,24,.02)
    rod("bolt",(.287,.246,0),(.326,.281,0),.021,24,.056)
    bend("iron",[(-.078,.165,0),(-.093,.311,0),(.083,.311,0),(.076,.176,0)],.013,.078)
    bend("patina",[(-.084,.042,0),(-.184,.063,0),(-.184,.164,0),(-.093,.176,0)],.013,.046)
    group("camp_lantern")
    lathe("olive",V(),Y,[(0,.074),(.011,.084),(.063,.069),(.079,.053)],28)
    lathe("ivory",V(),Y,[(.07,.05),(.106,.069),(.203,.052),(.227,.036)],28)
    lathe("olive",V(),Y,[(.212,.074),(.222,.069),(.24,.034),(.27,.03)],28)
    for s in SIDES:
        bend("olive",[(s*.052,.03,0),(s*.084,.103,0),(s*.071,.217,0),(s*.022,.232,0)],.008)
    sweep("iron",[(.079*cos(i*pi/24),.21+.137*sin(i*pi/24),0) for i in range(25)],.004)
    group("coffee_maker")
    box("iron",(0,.023,0),(.213,.046,.27),.018)
    box("rubber",(0,.177,-.09),(.192,.295,.089),.029)
    box("iron",(0,.293,0),(.217,.134,.269),.04)
    badge(29,(0,.306,.137),.121,.057)
    lathe("smoke",(0,0,.042),Y,[(.039,.063),(.057,.079),(.106,.084),(.156,.073),(.197,.041)],32)
    rod("rubber",(0,.188,.042),(0,.206,.042),.064)
    bend("rubber",[(.053,.057,.041),(.114,.074,.041),(.114,.181,.041),(.049,.19,.041)],.009)
    group("nursery_pot_stack")
    for i in range(3):
        for j in range(6-i*2):
            p = V((.213*(i-1),j*.042,.068*sin(i*3.99)))
            lathe("iron" if i!=1 else "kraft",p,Y,[(0,.066),(.149,.093),(.151,.101),(.171,.1),(.171,.092),(.01,.061)],24)
    group("old_fuse_cartridge")
    rod("ivory",(-.031,0,0),(.031,0,0),.008,24)
    for s in SIDES:
        rod("brass",(.019*s,0,0),(.032*s,0,0),.009,24)


def cables():
    for name,r,thick,layers,m in [("coiled_extension_cord",.154,.007,3,"ochre"),("mooring_rope_coil",.276,.021,4,"kraft"),
                   ("loose_hose_with_fittings",.351,.016,2,"rubber"),("tangled_wire_scraps",.129,.007,4,"rubber")]:
        group(name)
        pts = []
        for i in range(42*layers):
            t = i*tau/42
            d = r+thick*1.5*sin(t*.39)+.009*cos(t*4.24)
            pts.append(V((d*cos(t),thick*(1+i/32+.542*sin(t*1.71)),d*.778*sin(t))))
        sweep(m,pts,thick)
        for p,s in [(pts[0],-1),(pts[-1],1)]:
            end = p+V((.105*s,-p.y+thick*1.3,.138*s))
            bend(m,[p,p+Z*.071*s,end],thick)
            if m!="kraft":
                rod("brass" if m=="rubber" else "iron",end,end+.053*Z*s,thick*1.73,12)
    group("tire_stack")
    for i in range(4):
        p = V((.017*sin(i*2),.193*i,0))
        lathe("rubber",p,Y,[(0,.203),(.009,.259),(.023,.316),(.051,.335),(.149,.335),(.178,.313),(.19,.249),(.193,.198),(.171,.187),(.018,.187),(0,.203)],36,False)
        for j in range(32):
            R = ry(j*tau/32)
            box("rubber",p+R@Z*.335+.103*Y,(.034,.107,.011),0,R@rz(.28))


def botany():
    for name,w,h,m in [("dry_grass_tufts",.39,.26,"straw"),("flattened_grass_patch",.679,.11,"mosscloth"),
                       ("foundation_broadleaf_weeds",.521,.296,"leaf"),("weeds_through_pavement",.603,.195,"leaf")]:
        group(name)
        for k in range(8):
            base = V((.33*w*cos(2.41*k),0,.289*w*sin(1.63*k)))
            axis = Y*h*(.74+.24*cos(k*5))
            if m=="leaf":
                rod("mosscloth",base,base+axis,.0027,7,.001)
            for j in range(9):
                R = ry(k*2.4+j*2.23)
                start = base+axis*j*.092 if m=="leaf" else base
                d = R@Z*w*(.11+.091*cos(k*7+j*5))
                rise = axis*(.29 if m=="leaf" else .79+.235*sin(j*3.31))
                mid,end = start+d*.37+rise*.81,start+d+rise
                span = R@X*(.029 if m=="leaf" else .008 if name=="flattened_grass_patch" else .004)
                pts = [start,mid-span,mid+Y*.01,mid+span,end]
                faces = [(0,1,2),(0,2,3),(1,4,2),(2,4,3)]
                part(m,pts,faces)
                part(m,pts,[f[::-1] for f in faces])


def build():
    bags()
    site()
    vessels()
    cables()
    botany()
