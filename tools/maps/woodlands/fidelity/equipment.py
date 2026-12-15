"""Stock handling, housings, shop equipment and site services."""
from forms import *
from rooms import pull,pillow,drawers


def cabinet(name,w,h,d,m,open_right=False):
    group(name)
    medical = "cabinet" in name
    box("iron",(0,.064,0),(w-.047,.121,d-.071),.012)
    box(m,(0,h/2,-d/2+.02),(w,h,.04),.007)
    for s in SIDES:
        box(m,(s*(w/2-.018),h/2,0),(.036,h,d),.005)
        box(m,(0,h/2+s*(h/2-.021),0),(w,.041,d),.005)
        if open_right and s==1:
            for y in [.14,.518,.94,1.32,1.67]:
                box("slate",(w*.25,y,-.013),(w*.43,.026,d-.041),.004)
                box("bolt",(w*.25,y-.008,d/2-.033),(w*.43,.041,.021))
            for y in [.23,1.61]:
                rod("iron",(w/2-.018,y,d/2),(w/2-.018,y+.108,d/2),.014)
            continue
        x,z = w*s*.239,d/2
        stocked = name=="medical_cabinet"
        if stocked:
            # Leave the upper door open between the enamel stiles and rails.
            bottom,top = h*.471,h*.915
            width,opening = w*.464,w*.341
            for lo,hi in [(h*.509-h/2+.055,bottom),(top,h*.509+h/2-.055)]:
                box(m,(x,(lo+hi)/2,z),(width,hi-lo,.046),.006)
            for side in SIDES:
                box(m,(x+side*(width+opening)/4,(bottom+top)/2,z),
                    ((width-opening)/2,top-bottom,.046),.004)
            if s==1:
                # Fixed shelves span both bays, from the back to behind the doors.
                for i in range(3):
                    box("bolt",(0,h*(.516+.148*i),0),(w-.072,.014,d-.08),.003)
        else:
            box("iron",(x,h*.509,z-.028),(w*.47,h-.096,.05),.007)
            box(m,(x,h*.509,z),(w*.464,h-.11,.046),.012)
        if medical:
            if stocked:
                for shelf in range(3):
                    y = h*(.516+.148*shelf)
                    for j in range(3 if shelf!=1 else 2):
                        p = V((x+(j-1)*.082,y+.007,z-.132))
                        size = .089+.012*((shelf*5+j)%4)
                        lathe("ivory" if j!=1 else "surgical",p,Y,[(0,.031),(size,.031),(size+.011,.022)],14)
                        rod("patina",p+Y*(size+.009),p+Y*(size+.032),.023,14)
                box("enamel",(x,h*.226,z+.03),(w*.407,.557,.014),.007)
            else:
                box("bolt",(x,h*.693,z+.021),(w*.376,h*.471,.025),.005)
                box("smoke",(x,h*.693,z+.035),(w*.341,h*.443,.012))
                for i in range(3):
                    box("bolt",(x,h*(.516+.148*i),z+.044),(w*.34,.014,.022))
            if s==1:
                badge(13,(x,.52,z+(.039 if name=="medical_cabinet" else .025)),.261,.119)
        else:
            for y in [.147,h-.412]:
                box("iron",(x,y+.086,z+.023),(.279,.21,.009))
                for i in range(5):
                    box(m,(x,y+i*.045,z+.033),(.287,.015,.044),.004,rx(.642))
            badge(18,(x,h-.514,z+.026),.175,.078)
        box("iron",(s*.091,h*.469,z+.027),(.067,.263,.023))
        pull(s*.09,h*.478,z+.037,.142,vertical=True)
        rod("brass",(s*.09,h*.411,z+.036),(s*.09,h*.411,z+.051),.016)
        for y in [.284,1.655]:
            rod("bolt",(s*(w*.5-.018),y,z),(s*(w*.5-.018),y+.104,z),.014)
    box(m,(0,h*.5,0),(.032,h-.04,d-.025))


def rack(name,w,h,d,n):
    group(name)
    retail = name=="store_shelf"
    filters = name=="filter_cartridge_rack"
    cylinders = name=="oxygen_rack"
    for s in SIDES:
        for t in SIDES:
            x,z = (w/2-.032)*s,(d/2-.032)*t
            box("slate",(x,h/2,z),(.055,h,.045),.004)
            box("slate",(x+s*.032,h/2,z-t*.04),(.012,h,.116))
            box("iron",(x,.021,z),(.087,.043,.091))
        if not retail:
            beam("bolt",(s*(w/2-.024),.151,-d*.42),(s*(w/2-.024),h-.121,d*.42),.026,.033)
    if retail:
        box("enamel",(0,h/2,-d*.477),(w-.05,h,.044))
    for j in range(n):
        y = .093+j*(h-.15)/(n if retail or filters else max(1,n-1))
        box("bolt" if not retail else "enamel",(0,y-.026,0),(w-.059,.053,d-.028),.006)
        box("ochre" if name=="rack_pallet" else "slate",(0,y-.014,d/2-.018),(w-.068,.064,.027))
        if retail:
            for i in range(9):
                if (i+j*3)%7 in [0,1]:
                    continue
                x = (i-4)*.239
                z = .126+.105*sin(i*39+j*7)
                m = ["oxide","patina","oak","ochre","ivory"][(i+j*3)%5]
                if (i//3+j)%2:
                    lathe(m,(x,y,z),Y,[(0,.087),(.007,.091),(.161,.09),(.169,.083)],16)
                    rod("bolt",(x,y+.167,z),(x,y+.179,z),.092)
                    badge(22,(x,y+.091,z+.094),.119,.065)
                else:
                    box("kraft",(x,y+.113,z),(.19,.226,.264),.005)
                    badge(21+(j%3),(x,y+.119,z+.134),.166,.106)
                if i%3==0:
                    badge(25,(x,y-.015,d/2),.078,.038)
        elif filters or cylinders:
            for x in ([-.419,-.141,.141,.419] if cylinders else [-.296,0,.296]):
                r = .116
                if filters:
                    lathe("ivory",(x,y,0),Y,[(0,r),(.051,r+.013),(.471,r+.013),(.52,r)],28)
                    for k in range(16):
                        R = ry(k*tau/16)
                        box("linen",V((x,y+.257,0))+R@Z*.13,(.012,.426,.012),0,R)
                    for dy in [0,.48]:
                        rod("slate",(x,y+dy,0),(x,y+dy+.042,0),.14,24)
                    badge(8,(x,y+.291,.137),.143,.064)
                else:
                    lathe("patina",(x,y,0),Y,[(0,.109),(.03,r),(.989,r),(1.056,.104),(1.107,.068),(1.124,.044)],24)
                    rod("enamel",(x,y+.756,0),(x,y+.906,0),.119,24)
                    rod("brass",(x,y+1.122,0),(x,y+1.218,0),.031)
                    rod("iron",(x,y+1.215,0),(x,y+1.249,0),.059)
            if cylinders:
                for t in SIDES:
                    box("bolt",(0,.981,t*.148),(w,.066,.022))
        elif j<n-1:
            for i in range(3):
                if (i+j)%5==1: continue
                x = (i-1)*w*.286
                a,b,c = w*.228,(h/n)*(.56+.241*cos(j*4+i)),d*.725
                box("kraft",(x,y+b/2,0),(a,b,c),.008)
                box("oak",(x,y+b/2,c/2),(.046,b,.007),0)
                box("oak",(x,y+b,0),(.046,.007,c),0)
                badge(26,(x-a*.223,y+b*.644,c/2+.005),a*.31,a*.146)


def storage():
    for name in ["steel_locker","steel_locker_damaged","med_cabinet","medical_cabinet"]:
        cabinet(name,.9,1.95,.5,"enamel" if "cabinet" in name else "slate",name.endswith("damaged"))
    rack("store_shelf",2.4,1.65,.9,4)
    rack("rack_pallet",2.9,4.5,1.1,4)
    rack("shelf_metal",1.94,2,.6,4)
    rack("filter_cartridge_rack",.96,1.36,.44,2)
    rack("oxygen_rack",1.22,1.41,.36,1)
    for name in ["barrel","plastic_chemical_barrel"]:
        group(name)
        m = "oxide" if name=="barrel" else "navy"
        if name=="barrel":
            lathe(m,(0,0,0),Y,[(0,.274),(.024,.29),(.048,.279),(.845,.279),(.878,.29),(.896,.266)],44)
            for y in [.028,.288,.599,.876]:
                ring(m if .1<y<.7 else "iron",(0,y,0),Y,.281,.016,40)
        else:
            lathe(m,(0,0,0),Y,[(0,.241),(.014,.264),(.043,.276),(.13,.279),(.145,.269),(.163,.279),
                  (.718,.279),(.735,.263),(.749,.279),(.805,.269),(.835,.238),(.861,.237),
                  (.862,.278),(.891,.278),(.896,.213)],48)
            for y in [.207,.675]:
                ring(m,(0,y,0),Y,.279,.005,48)
        for s in SIDES:
            rod("bolt",(.164*s,.896,0),(.164*s,.917,0),.043 if s==1 else .027,8)
        badge(16 if name=="barrel" else 27,(0,.448,.284),.202,.102)
    group("pallet_stack")
    for i in range(5):
        y = .14*i
        for s in [-1,0,1]:
            box("walnut",(.514*s,y+.013,0),(.14,.026,1),.002)
            for z in [-.428,0,.428]:
                box("oak",(.514*s,y+.059,z),(.135,.067,.132))
            box("oak",(0,y+.101,.428*s),(1.2,.018,.13))
        for k in range(7):
            box("oak" if (i+k)%4 else "walnut",((k-3)*.178,y+.125,0),(.142,.03,1+.012*sin(i*12+k)),.002)
    group("crate")
    for i in range(7):
        x = (i-3)*.153
        for s in SIDES:
            box("oak",(x,.603,.464*s),(.15,1.162,.046))
            box("oak",(.543*s,.596,x*.841),(.052,1.16,.124))
        box("oak",(x,1.143,0),(.15,.053,.904))
    for s in SIDES:
        for t in SIDES:
            box("walnut",(s*.553,.596,.462*t),(.107,1.19,.113),.005)
            box("walnut",(0,.6+.531*t,.488*s),(1.106,.127,.066))
        beam("walnut",(-.493,.135,s*.484),(.493,1.062,s*.484),.113,.068)
    badge(26,(.333,.373,.491),.227,.106)
    group("concrete_roadblock")
    section("cast",[(-.542,0),(-.542,.17),(-.214,.541),(-.161,1),(-.128,1.027),(.128,1.027),(.161,1),(.214,.541),(.542,.17),(.542,0)],(0,0,0),1.32,ry(pi/2))
    for s in SIDES:
        for j in range(4):
            box("ochre" if j%2 else "ivory",(-.459+j*.306,.762,s*.193),(.3,.226,.013),.002,rx(-s*.117))
        bend("iron",[(s*.467,.988,0),(s*.467,1.11,0),(s*.311,1.11,0),(s*.311,.988,0)],.014,.062)


def machines():
    group("generator")
    box("iron",(0,.113,0),(2.283,.223,1.059),.027)
    box("olive",(0,.731,0),(2.231,1.093,1.024),.056)
    for s in SIDES:
        R = ry(0 if s==1 else pi)
        for x in [-.726,.0,.727]:
            box("rubber",(x,.741,s*.511),(.693,.949,.023),.009)
            box("olive",(x,.741,s*.532),(.666,.919,.036),.012)
            for y in [.407,1.078]:
                box("iron",(x-.292,y,s*.562),(.046,.125,.034))
            if x<.1:
                box("iron",(x,.747,s*.558),(.503,.682,.015),.006)
                for i in range(11):
                    box("olive",(x,.433+i*.063,s*.581),(.534,.019,.076),.004,rx(.491*s))
            else:
                box("iron",(x,.826,s*.572),(.478,.363,.056),.007)
                for i in [-1,0,1]:
                    rod("bolt",(x+i*.132,.871,s*.595),(x+i*.132,.871,s*.624),.053,20)
                    rod("rubber",(x+i*.132,.871,s*.62),(x+i*.132,.871,s*.632),.043)
                badge(7,(x,.711,s*.606),.188,.093,R)
                badge(16,(x,.462,s*.555),.211,.096,R)
        box("iron",(s*1.142,.097,0),(.053,.111,.872),.006)
    lathe("iron",(.792,1.267,0),Y,[(0,.092),(.131,.092),(.152,.146),(.289,.146),(.31,.084),(.412,.084)])
    group("electrical_box")
    box("slate",(0,.394,0),(.602,.788,.216),.021)
    box("iron",(0,.413,.115),(.604,.748,.028),.007)
    box("enamel",(0,.415,.144),(.601,.733,.047),.011)
    box("iron",(0,.801,0),(.657,.036,.309),.006,rx(.038))
    box("slate",(0,.786,-.102),(.594,.024,.049),.003)
    for side in SIDES:
        box("iron",(side*.317,.781,0),(.016,.049,.294),.003,rx(.038))
    badge(7,(0,.61,.171),.272,.134)
    pull(.244,.38,.171,.151,vertical=True)
    for i in range(6):
        box("slate",(0,.119+.027*i,.169),(.264,.012,.032),.003,rx(.41))
    for y in [.134,.616]:
        rod("bolt",(-.287,y,.145),(-.287,y+.084,.145),.019)
    group("bench_grinder")
    box("iron",(0,.014,0),(.248,.027,.167),.006)
    box("slate",(0,.062,0),(.142,.087,.117),.012)
    lathe("slate",(-.119,.137,0),X,[(0,.039),(.036,.075),(.2,.075),(.238,.039)],32)
    for i in range(14):
        R = rx(i*tau/14)
        box("slate",Y*.137+R@Y*.075,(.133,.014,.008),0,R)
    for s in SIDES:
        rod("iron",(.108*s,.137,0),(.197*s,.137,0),.016)
        rod("cast",(.126*s,.137,0),(.161*s,.137,0),.072,32)
        rod("bolt",(.16*s,.137,0),(.185*s,.137,0),.034)
        box("iron",(.142*s,.092,.082),(.076,.009,.076))
        for i in range(15):
            a = -2.45+.204*i
            box("slate",(.143*s,.137+.081*cos(a),.081*sin(a)),(.062,.012,.018),.002,rx(a))
        beam("iron",(.141*s,.036,.013),(.14*s,.087,.092),.011,.01)
    box("signal",(0,.059,.062),(.04,.023,.018),.003)
    group("tool_chest")
    drawers((0,.183,0),1.086,1.012,.496,7,"slate","iron")
    box("rubber",(0,1.213,0),(1.133,.05,.538),.009)
    badge(30,(-.372,1.112,.284),.192,.078)
    for s in SIDES:
        for t in SIDES:
            rod("rubber",(s*.462,.083,t*.183),(s*.408,.083,t*.183),.084,20)
            box("bolt",(s*.438,.151,t*.183),(.096,.088,.075),.007)


def smalls():
    group("chipped_ceramic_mug")
    lathe("ivory",V(),Y,[(0,.031),(.007,.036),(.016,.039),(.101,.045),(.105,.044),(.105,.041),(.015,.035),(.012,.032)],40)
    bend("ivory",[(.04,.088,0),(.08,.096,0),(.083,.03,0),(.036,.022,0)],.006,.024,12)
    rod("walnut",(0,.03,0),(0,.032,0),.036,36)
    for name,m,w,h,d in [("tool_box","oxide",.512,.23,.251),("medical_case","ivory",.57,.25,.41),
                   ("spill_kit","ochre",.451,.326,.339),("pharma_case","navy",.671,.403,.46)]:
        group(name)
        box(m,(0,h*.336,0),(w,h*.677,d),.031)
        box("rubber",(0,h*.677,0),(w+.007,.02,d+.007),.006)
        box(m,(0,h*.832,0),(w,h*.304,d),.026)
        for s in SIDES:
            box("iron",(s*w*.346,h*.675,d*.499),(.051,.112,.032),.006)
            box("bolt",(s*w*.346,h*.672,d*.531),(.04,.073,.023),.005)
            for t in SIDES:
                box("rubber",(s*w*.409,.015,t*d*.372),(.056,.03,.051),.006)
        if name=="tool_box":
            bend("rubber",[(-.089,h-.013,0),(-.089,h+.058,0),(.089,h+.058,0),(.089,h-.013,0)],.016)
            badge(12,(0,h*.317,d*.5+.003),.122,.052)
        else:
            pull(0,h*.404,d*.5,.178,"rubber")
            badge(13 if name!="spill_kit" else 5,(0,h*.987,0),w*.61,d*.45,rx(-pi/2))
    group("cash_register")
    box("iron",(0,.054,0),(.419,.107,.441),.016)
    box("slate",(0,.065,.219),(.389,.068,.021),.007)
    pull(0,.059,.23,.12)
    section("ivory",[(-.196,.099),(.192,.099),(.192,.313),(.106,.313),(-.196,.157)],(0,0,0),.408,ry(pi/2))
    R = rx(-1.091)
    for j in range(5):
        for i in range(8):
            box("rubber" if i<6 else "ochre",((i-3.5)*.044,.168+.027*j,.158-.052*j),(.038,.048,.024),.006,R)
    box("iron",(-.081,.352,-.156),(.201,.128,.058),.011)
    badge(24,(-.081,.355,-.125),.18,.084)
    box("linen",(.116,.374,-.136),(.101,.138,.009),.003,rx(-.19))
    group("portable_radio")
    box("rubber",(0,.103,0),(.291,.207,.086),.016)
    box("iron",(0,.112,.04),(.27,.154,.024),.006)
    badge(28,(.063,.151,.054),.119,.049)
    for i in range(10):
        box("bolt",(-.069,.049+i*.014,.056),(.103,.006,.009),.001)
    for x in [.039,.099]:
        rod("bolt",(x,.076,.048),(x,.076,.069),.024,24)
    rod("bolt",(.12,.173,0),(.169,.401,0),.004)
    bend("rubber",[(-.119,.187,0),(-.119,.256,0),(.078,.256,0),(.078,.18,0)],.009)


def build():
    storage()
    machines()
    smalls()
