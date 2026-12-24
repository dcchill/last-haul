"""Workshop joinery. Slotted clock cases and an end vise for trueing a spoked wheel."""
from math import cos, pi, radians, sin, tau
from city_build import (X,Y,Z,SIDES,V,beam,bend,box,group,lathe,lettering,local,ring,rod,
                        rx,ry,rz,section,solid)
from workshop_furnish_build import desk, print_face
from forms import sweep


def dial(r, a, b, case):
    """Clockwork in the local XY plane with separate bezels, minute divisions and hand arbor."""
    lathe(case,(0,0,0),Z,[(-.32*r,r),(-.025*r,r),(.02*r,1.01*r),(.062*r,.97*r),
          (.062*r,.878*r),(-.043*r,.864*r)],36)
    rod("cream",(0,0,-.055*r),(0,0,-.026*r),r*.894,36)
    ring("gilt",(0,0,.054*r),Z,.888*r,.016*r,44)
    divisions = 60 if r > .1 else 12
    for j in range(divisions):
        a0=tau*j/divisions
        major=j%5==0 or divisions==12
        radius = r*(.744 if major else .801)
        box("cast",(sin(a0)*radius,cos(a0)*radius,-.016*r),
            (r*(.052 if major else .017),r*(.165 if major else .049),.016*r),0,rz(-a0))
    for i in (3,6,9,12) if r > .1 else ():
        a0=tau*i/12
        print_face("cast",str(i),(r*.544*sin(a0),r*.544*cos(a0),-.024*r),
                   r*(.229 if i==12 else .105),r*.157)
    for j,angle in enumerate((a,b)):
        with local((0,0,r*(.017+j*.028)),rz(radians(angle))):
            section("cast",[(-.049*r,-.169*r),(.049*r,-.169*r),(.026*r,.263*r),
                    (.054*r,.349*r),(0,(.753 if j else .48)*r),(-.054*r,.349*r),
                    (-.026*r,.263*r)],(0,0,0),.025*r)
    rod("gilt",(0,0,-.129*r),(0,0,.091*r),r*.066,16)


def handles(x,y,z):
    for side in SIDES:
        rod("gilt",(x+.083*side,y,z-.013),(x+.083*side,y,z+.016),.014,12)
    bend("gilt",[(x-.083,y,z),(x-.083,y,z+.042),(x+.083,y,z+.042),(x+.083,y,z)],.008,.027,9)


def cases():
    group("Winding")
    # Twin regulators. The cabinet doors align with a pair of brass address pulls.
    box("walnut",(0,1.167,-.174),(1.618,2.307,.123),.008)
    for x in (-.769,0,.769):
        box("wood",(x,1.183,0),(.067,2.307,.491),.006)
        box("walnut",(x,1.161,.249),(.041,2.247,.028),.005)
        for s in SIDES:
            box("cast",(x,.058,s*.181),(.086,.116,.099),.006)
    for h,d,t in ((.126,.491,.123),(1.319,.499,.061),(2.282,.487,.091),(2.344,.514,.059)):
        box("walnut",(0,h,0),(1.648,t,d),.006)
    for s in SIDES:
        u=.392*s
        for j in range(4):
            y=.301+.278*j
            box("wood",(u,y,.173),(.697,.265,.111),.007)
            box("umber",(u,y,.23),(.611,.198,.022),.003)
            handles(u,y,.233)
            if j!=3:
                box("gilt",(u,y+.064,.248),(.121,.042,.015),.002)
                box("linen",(u,y+.064,.256),(.092,.027,.003))
                name=(("PINS","KEYS","DIALS") if s<0 else ("CASES","HANDS","WHEELS"))[j]
                print_face("cast",name,(u,y+.064,.258),.058,.014)
        with local((u,1.987,.159),rz(.007*s)):
            dial(.233,-47*s,69*s,"pine")
        # Bob behind the dial trim on a lightweight pendulum rod.
        rod("gilt",(u,1.472,.088),(u,1.893,.088),.009)
        rod("gilt",(u,1.491,.069),(u,1.491,.107),.079,20)
        for side in SIDES:
            x=u+.201*side
            rod("cast",(x,1.503,.07),(x,1.921,.07),.004,8)
            lathe("gilt",(x,1.41+side*.064,.07),Y,[(0,.017),(.042,.037),(.191,.037),(.205,.019)],14)


def bench(clock):
    group("Winding")
    h,d,m=(1.013,.931,"walnut") if clock else (.9,.846,"cast")
    for side in SIDES:
        x=side*1.032
        for j in SIDES:
            z=j*.312
            box(m,(x,h/2,z),(.094,h-.023,.103),.006)
            box("cast",(x,.043,z),(.133,.086,.155),.006)
            rod("steel",(x,.137,z),(x+.058*side,.137,z),.021,6)
            rod("steel",(x,h-.161,z),(x+.058*side,h-.161,z),.021,6)
        box(m,(0,.144,side*.295),(2.003,.095,.086),.004)
        box(m,(0,h-.127,side*.287),(2.026,.164,.099),.006)
        beam(m,(x,.208,-.281),(x,h-.153,.274),.065,.062,.005)
    box("wood",(0,.201,0),(2.037,.046,.641),.004)
    box(m,(0,h-.043,0),(2.326,.076,d),.009)
    box("wood",(0,h-.007,0),(2.309,.014,d-.017),.003)
    box("gilt" if clock else "steel",(0,h-.041,d*.49),(2.312,.037,.019),.002)
    for i in range(11):
        u=(i-5)*.224
        rod("steel",(u,h-.041,d*.48),(u,h-.041,d*.49+.013),.006,7)
    # Fine cuts stay within the plank, beneath the watchmaker's loupe.
    for i in range(13):
        x=.073*sin(2.44*i)-(.671 if clock else .118)
        box("umber",(x,h+.00014,d/2-.069-.016*cos(3*i)),
            (.026+.017*cos(i),.0008,.0008+.0003*sin(i)),0,ry(.098*i))
    x,y,z=(-.732,.782,.437) if clock else (.661,.675,.397)
    for j in range(3):
        v=y-j*.165
        box(m,(x,v,-.024),(.441,.16,.693),.006)
        box("wood" if clock else "pine",(x,v,z-.066),(.455,.156,.143),.006)
        handles(x,v,z)
    box("cast",(x,.279,0),(.47,.066,.702),.004)
    box("pine",(.129,h+.008,.026),(.846,.016,.531),.004)
    if clock:
        # Articulated inspection lamp, enamel hood and spring pivots.
        lathe("pine",(.588,h,-.246),Y,[(0,.124),(.016,.124),(.057,.076),(.082,.061)],18)
        path=[V((.588,h+.068,-.246)),V((.733,h+.484,-.179)),V((.313,h+.722,-.034))]
        for s in SIDES:
            for u,v in zip(path,path[1:]):
                rod("pine",u+Z*s*.023,v+Z*s*.023,.014,9)
        for v in path:
            rod("gilt",v-Z*.041,v+Z*.041,.031,12)
        with local(path[-1],rz(-.466)):
            lathe("pine",(0,0,0),Y,[(-.196,.142),(-.184,.147),(-.112,.124),
                  (-.047,.071),(-.027,.037),(.034,.028)],24)
            rod("opal",(0,-.214,0),(0,-.193,0),.079,18)
        # Removed railway movement tilted on three steel bench dogs.
        with local((.133,h+.071,.019),rx(-pi/2)):
            dial(.172,-83,142,"gilt")
        for j in range(3):
            a=tau*j/3
            x,z=.133+.178*cos(a),.019+.178*sin(a)
            rod("cast",(x,h+.012,z),(x,h+.087,z),.017,9)
            rod("steel",(x,h+.084,z),(x,h+.091,z),.012,6)
            box("walnut",(x,h+.092,z),(.019,.003,.003),0,ry(a))
        # Disassembled train over the green baize pad. Spoked wheels with
        # separate pinions, notches and brass retaining screws.
        for x,z,r,count in ((-.167,.169,.052,32),(-.073,.226,.036,24),(.019,.241,.022,18)):
            ring("gilt",(x,h+.021,z),Y,r,.0048,32)
            for j in range(5):
                a=tau*j/5
                beam("gilt",(x,h+.021,z),(x+r*sin(a),h+.021,z+r*cos(a)),.005,.004,.0005)
            for j in range(count):
                a=tau*j/count
                box("gilt",(x+(r+.005)*sin(a),h+.021,z+(r+.005)*cos(a)),
                    (.004,.004,.006),0,ry(a))
            rod("gilt",(x,h+.016,z),(x,h+.031,z),.011,16)
            rod("cast",(x,h+.031,z),(x,h+.039,z),.004,9)
        for j in range(3):
            x=.339+j*.043
            rod("gilt",(x,h+.016,.161),(x,h+.024,.161),.011,12)
            box("cast",(x,h+.024,.161),(.016,.001,.002),0,ry(.79*j))
        lathe("cast",(-.674,h,.099),Y,[(0,.039),(.012,.046),(.078,.032),(.094,.036)],16)
        rod("steel",(-.674,h+.094,.099),(-.674,h+.096,.099),.023,14)
        for i in range(5):
            x=-.954+i*.039
            rod("steel",(x,h+.008,-.141),(x,h+.008,.012),.004,8)
            rod("wine" if i==0 else "cast",(x,h+.011,.009),(x,h+.011,.103),.011,9)
            rod("gilt",(x,h+.011,.104),(x,h+.011,.111),.012,14)
        box("pine",(-.461,h+.004,.034),(.281,.009,.271),.003)
        with local((-.461,h+.009,.034),rx(-pi/2)):
            sweep("steel",[((.021+.087*i/168)*cos(tau*i/32),
                  (.021+.087*i/168)*sin(tau*i/32),.003) for i in range(169)],.0027,5)
            rod("cast",(0,0,0),(0,0,.012),.021,20)
    else:
        for s in SIDES:
            x=.115+s*.12
            beam("pine",(x,h+.012,.054),(x,h+.531,.063),.061,.094,.004)
            box("pine",(x,h+.028,.069),(.121,.031,.427),.003)
            for j in SIDES:
                v=.069+j*.176
                rod("steel",(x,h+.04,v),(x,h+.062,v),.018,6)
            rod("steel",(x,h+.317,.127),(x,h+.317,-.116),.019,12)
            ring("gilt",(x,h+.317,-.106),Z,.036,.008,12)
            box("cast",(x,h+.317,-.121),(.023,.121,.014),.003,rz(-.642))
            for i in range(9):
                box("cream",(x,h+.148+.011*i,.116),(.035 if i%4==0 else .017,.002,.003))
            beam("pine",(x,h+.063,.241),(x,h+.136,.079),.027,.024,.002)
            box("cast",(x,h+.551,.063),(.112,.112,.151),.005)
            rod("steel",(x-.103,h+.574,.063),(x+.102,h+.574,.063),.017,8)
            rod("gilt",(x+.012,h+.287,.079),(x+.012,h+.287,.17),.018,8)
        with local((.116,h+.571,.063),ry(pi/2)):
            wheel(False)
        solid("metal",(.116,h+.462,.064),(.246,.831,.701))
        for i in range(4):
            h0=h+i*.042
            x=-.824+.018*sin(i*5.72)
            ring("soot",(x,h0+.021,.003),Y,.216,.021,44)
            rod("gilt",(x,h0+.021,.203),(x,h0+.021,.171),.006,9)
        for i in range(3):
            z=.027+i*.068
            x=.634+i*.033
            rod("steel",(x,h+.013,z),(x+.308,h+.013,z),.012,18)
            for t in (.024,.27):
                rod("cast",(x+t,h+.013,z),(x+t+.021,h+.013,z),.016,6)
        for j in range(4):
            ring("gilt",(.651+j*.086,h+.005,-.105),Y,.027,.0048,20)


def wheel(tire):
    if tire:
        ring("soot",(0,0,0),Z,.331,.024,46)
    ring("steel",(0,0,0),Z,.309,.012,44)
    lathe("steel",(0,0,0),Z,[(-.111,.009),(-.046,.017),(-.037,.026),
          (.037,.026),(.046,.017),(.111,.009)],16)
    for s in SIDES:
        rod("cast",(0,0,s*.031),(0,0,s*.038),.047,16)
    for j in range(32):
        a=j*tau/32
        b=a+(-.739 if j%4<2 else .739)
        rod("steel",(.301*cos(a),.301*sin(a),0),(.041*cos(b),.041*sin(b),.035*(-1)**j),.0021,5)
    rod("gilt",(.288,0,0),(.314,0,0),.005,8)


def stand():
    group("Winding")
    for s in SIDES:
        x=.552*s
        box("cast",(x,.042,0),(.07,.084,.78),.004)
        rod("pine",(x,.084,0),(x,.917,0),.027,10)
        beam("cast",(x,.078,-.323),(x,.464,0),.051,.043,.002)
        for side in SIDES:
            rod("steel",(x,.072,.343*side),(x,.091,.343*side),.016,6)
    rod("cast",(-.613,.917,0),(.613,.917,0),.035)
    for j in range(3):
        with local((-.146+.146*j,.478,0),ry(.833)):
            wheel(j!=1)
        u=-.146+.146*j
        bend("gilt",[(u,.926,0),(u,.926,.054),(u,.782,.054),(u,.782,-.067),(u,.846,-.067)],.009)


def board(clock):
    group("Winding")
    box("mat",(0,0,.038),(1.392,.77,.083),.006)
    for s in SIDES:
        box("wood",(s*.696,0,.061),(.048,.781,.075),.004)
        box("wood",(0,s*.386,.061),(1.435,.039,.082),.004)
    box("pine",(0,.291,.086),(1.312,.125,.014),.002)
    print_face("cream","HALE   /   TIMING" if clock else "CANAL   /   TRUING",(0,.295,.096),.984,.062)
    for j in range(4):
        x=-.532+j*.221
        with local((x,-.014,.084),rz(sin(j*2)*.069)):
            box("plaster",(0,0,0),(.185,.295,.006),.002)
            rod("wine",(0,.128,-.01),(0,.128,.017),.009,10)
            box("pine",(0,.066,.004),(.151,.047,.003))
            for i in range(5):
                box("cast",(-.018,-.092+.026*i,.004),(.087+.018*sin(2*i+j),.005,.003))
    for j in range(4):
        x=.316+j*.079
        rod("gilt",(x,.149,.079),(x,.149,.129),.009,8)
        ring("steel",(x,.141,.112),Z,.023,.008,12)
        y=-.219+.052*j
        rod("steel",(x,.118,.112),(x,y,.112),.011,8)
        for s in SIDES:
            beam("steel",(x,y,.112),(x+s*.023,y-.042,.112),.011,.014,.002)


def register(clock):
    desk("REGULATORS" if clock else "WHEEL SHOP","wine" if clock else "pine")
    # The same wired station takes different work at each counter.
    if clock:
        box("wine",(.739,1.04,-.129),(.7,.01,.277),.004)
        for i in range(3):
            x=.513+i*.231
            box("walnut",(x,1.063,-.136),(.204,.035,.217),.007)
            box("linen",(x,1.083,-.136),(.192,.007,.203),.003)
            with local((x,1.106,-.136),rx(-pi/2)):
                dial(.064,26-46*i,62*i,"gilt" if i==1 else "steel")
                ring("gilt",(0,.082,-.013),Z,.017,.003,20)
    else:
        box("cast",(.755,1.044,-.146),(.736,.018,.281),.006)
        for i in range(3):
            x=.511+i*.227
            lathe("steel",(x,1.055,-.138),Y,[(0,.07),(.005,.069),(.015,.044),
                  (.14,.039),(.161,.068),(.174,.068)],28)
            rod("cast",(x,1.215,-.138),(x,1.255,-.138),.025,12)
            for j in range(12):
                a=tau*j/12
                u,v=x+.056*sin(a),-.138+.056*cos(a)
                rod("cast",(u,1.228,v),(u,1.23,v),.006,8)
    box("walnut",(.78,1.042,.167),(.235,.014,.315),.004,ry(-.131))
    with local((.78,1.035,.167),ry(-.131)@rx(-pi/2)):
        box("linen",(0,-.009,.016),(.217,.266,.004),.001)
        box("pine",(0,.073,.019),(.185,.041,.004))
        print_face("cream","RATE   37" if clock else "RIM   19",(0,.073,.022),.129,.021)
        for i in range(5):
            box("cast",(-.017,.026-.031*i,.019),(.084+.013*cos(4*i),.004,.003))


def joinery(p):
    clock=p["pattern"]=="watch"
    funcs={"watch_bench":lambda:bench(True),"cases":cases,"wheel":stand,
           "press_stand":lambda:bench(False),"toolboard":lambda:board(clock),
           "service_desk":lambda:register(clock)}
    for fixture in p["fixtures"]:
        if fixture["asset"].startswith("joinery/"):
            with local(fixture["at"],ry(radians(fixture["yaw"]))):
                funcs[fixture["asset"].split("/")[1]]()
