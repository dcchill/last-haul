"""Broadleaf's reused plaster-and-walnut counter, commercial twin-group machine."""
from math import cos, pi, sin
from city_build import box,group,lathe,lettering,local,rod,ry,rx,bend,ring,SIDES,solid,X,Y,Z


def espresso():
    # Customer looks from +Z. Group heads, steam wand, drain and levers
    # are on the server's side. Sight gauge and relief valve at the right.
    group("Boiler")
    solid("metal",(0,.292,0),(1.123,.584,.506))
    for x in (-.46,.46):
        for z in (-.184,.184):
            lathe("soot",(x,0,z),Y,[(0,.034),(.027,.032),(.029,.026),(.058,.025)],16)
    box("steel",(0,.079,0),(1.17,.086,.552),.027)
    box("pine",(0,.278,.142),(1.163,.36,.261),.028)
    box("steel",(0,.437,.033),(1.174,.173,.493),.034)
    box("pine",(0,.542,.033),(1.116,.067,.438),.02)
    for sign in SIDES:
        box("pine",(.54*sign,.302,.024),(.101,.407,.509),.032)
        box("gilt",(sign*.51,.519,.021),(.021,.038,.47),.004)
    for i in range(31):
        box("cast",(-.449+.0299*i,.124,-.132),(.012,.007,.218),.002)
    # Three hot cups rest upside down on the warming tray.
    for x,z,a in ((-.379,.052,-.32),(-.214,-.041,1.21),(.319,.083,2.91)):
        with local((x,.575,z),ry(a)):
            lathe("cream",(0,0,0),Y,[(0,.045),(.008,.047),(.046,.041),(.069,.032),(.076,.029),(.078,.002)],24)
            ring("cream",(.046,.043,0),Z,.022,.005,20)
    bend("steel",[(-.529,.549,.197),(-.529,.649,.197),(.529,.649,.197),(.529,.549,.197)],.008,.036)
    for x in (-.199,.199):
        lathe("gilt",(x,.271,-.109),Y,[(0,.028),(.011,.043),(.016,.066),(.04,.067),
              (.045,.054),(.061,.054),(.073,.069),(.089,.069)],20)
        rod("cast",(x,.294,-.15),(x+.019,.294,-.297),.012)
        rod("walnut",(x,.294,-.222),(x+.019,.294,-.329),.023)
        for j in (-1,1):
            lathe("steel",(x+j*.044,.445,-.202),-Z,[(0,.018),(.018,.018),(.026,.023),(.032,.018)],14)
    for x in (-.398,.398):
        bend("steel",[(x,.387,-.178),(x,.311,-.211),(x*1.052,.185,-.162)],.009,.019)
        rod("cast",(x,.447,-.17),(x,.447,-.25),.041,18)
        ring("gilt",(x,.447,-.251),Z,.03,.004,24)
        # Independent steam and pump gauges. Pointer hubs rise off the dial.
        rod("cream",(x,.447,-.249),(x,.447,-.252),.027,24)
        for i in range(11):
            a=-.70+.447*i
            r=.017 if i%5==0 else .021
            rod("wine" if i<2 else "cast",(x+r*cos(a),.447+r*sin(a),-.253),
                (x+.025*cos(a),.447+.025*sin(a),-.253),.00092,6)
        a=.29 if x<0 else -.37
        rod("cast",(x,.447,-.255),(x+.019*cos(a),.447+.019*sin(a),-.255),.0013,6)
        rod("gilt",(x,.447,-.252),(x,.447,-.257),.004,12)
    box("pine",(0,.334,.278),(1.055,.271,.023),.009)
    for s in SIDES:
        box("gilt",(0,.334+s*.092,.291),(.972,.006,.004))
    lettering("cream","B R O A D L E A F",(0,.336,.292),.736,.079,"Serif",.002)
    for i in range(13):
        box("cast",(-.189+.0315*i,.153,.276),(.019,.044,.009),.003)


def bar(f):
    with local(f["at"],ry(f["yaw"]*pi/180)):
        group("CoffeeBar")
        box("cast",(0,.064,0),(.885,.128,4.391),.009)
        box("walnut",(0,.527,0),(.985,.861,4.474),.012)
        for sign in SIDES:
            with local((0,.526,2.232*sign),ry(pi if sign<0 else 0)):
                box("umber",(0,0,.016),(.863,.694,.028),.004)
                box("walnut",(0,0,.028),(.785,.622,.016),.005)
        for i in range(5):
            z=(i-2)*.885
            with local((.492,.529,z),ry(pi/2)):
                box("pine",(0,0,.007),(.811,.702,.021),.005)
                box("gilt",(0,0,.018),(.737,.614,.009),.003)
                box("pine",(0,0,.023),(.721,.598,.009),.003)
                for j in range(7):
                    box("cast",((j-3)*.093,0,.03),(.014,.513,.011),.004)
            for j in range(3):
                y=.252+.264*j
                box("walnut",(-.503,y,z),(.036,.252,.865),.005)
                bend("gilt",[(-.519,y,z-.105),(-.558,y,z-.105),(-.558,y,z+.105),(-.519,y,z+.105)],.009,.015)
        for j in (-2,0,2):
            rod("gilt",(.501,.182,j),(.668,.182,j),.019)
            rod("steel",(.514,.182,j),(.539,.182,j),.042)
        rod("gilt",(.667,.182,-2.125),(.667,.182,2.125),.036,20)
        for y,width,depth,height,m in ((.953,1.144,4.636,.067,"walnut"),(.991,1.152,4.643,.017,"gilt"),
                                        (1.022,1.139,4.626,.046,"granite")):
            box(m,(0,y,0),(width,height,depth),min(.012,height*.27))
        with local((-.113,1.045,-.841),ry(pi/2)):
            espresso()
