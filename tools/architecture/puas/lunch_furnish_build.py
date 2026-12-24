"""Juniper Lunch stationary joinery. Exactly one render for each plan fixture.

Godot builds the furniture bodies and stock from these same origins. The
additional wing returns and grab bars here own separate supports.
"""
from math import cos, pi, radians, sin, tau
from city_build import V, X, Y, Z, beam, bend, box, group, lathe, local, ring, rod, ry, solid
from forms import bridge, part, sweep


def ceramic(profile, material="cream", caps=True):
    # Section stations are height, transverse radius, front-to-back radius
    # and eccentricity. Continue around the lip into the recessed inner bowl.
    bridge(material,[[(a*cos(i*tau/48),y,z-b*sin(i*tau/48)) for i in range(48)]
                     for y,a,b,z in profile],caps)


def wc(index):
    group("Porcelain")
    ceramic([(0,.129,.226,.021),(.016,.136,.228,.021),(.033,.133,.216,.021),
             (.051,.105,.188,.03),(.124,.083,.146,.014),(.183,.102,.166,.038),
             (.224,.151,.213,.081),(.271,.189,.268,.102),(.318,.21,.281,.102),
             (.357,.215,.286,.102),(.378,.222,.29,.102),(.399,.219,.29,.102),
             (.406,.201,.281,.103),(.406,.177,.243,.121),(.393,.172,.239,.121),
             (.369,.179,.244,.121),(.322,.166,.218,.118),(.253,.113,.126,.093),
             (.191,.064,.088,.023),(.149,.057,.058,-.021)])
    rod("soot",(0,.147,-.021),(0,.154,-.021),.061,28)
    ceramic([(.414,.211,.279,.103),(.425,.215,.282,.103),(.439,.208,.273,.106),
             (.442,.184,.249,.111),(.442,.167,.214,.122),(.437,.143,.197,.126),
             (.422,.143,.197,.126),(.414,.149,.205,.126),
             (.414,.211,.279,.103)],"cast",False)
    box("cream",(0,.516,-.24),(.292,.233,.132),.033)
    box("cream",(0,.616,-.274),(.436,.368,.237),.037)
    box("cream",(0,.803,-.274),(.45,.051,.252),.019)
    box("steel",(.154,.735,-.156),(.104,.022,.063),.006)
    rod("steel",(.151,.735,-.128),(.201,.704,-.089),.011,12)
    for s in (-1,1):
        rod("steel",(s*.099,.437,-.148),(s*.099,.437,-.058),.012)
        rod("steel",(s*.115,.018,.04),(s*.115,.047,.04),.014,6)
        box("cream",(s*.152,.407,.177),(.03,.018,.081),.004)
    # Feed pipe and quarter-turn valve.
    bend("steel",[(-.166,.493,-.315),(-.166,.136,-.315),(-.166,.136,-.431)],.012,.052)
    rod("steel",(-.166,.136,-.417),(-.166,.136,-.431),.039,20)
    rod("steel",(-.166,.136,-.371),(-.237,.136,-.371),.013)
    ring("cast",(-.237,.136,-.371),X,.037,.007)
    # Grab bars are bolted to blocking on either side of the shared partition.
    sign = 1 if index else -1
    plane = .842*sign
    for z in (-.124,.744):
        rod("steel",(plane,.873,z),(plane-.019*sign,.873,z),.043,20)
    bend("steel",[(plane,.873,-.124),(.747*sign,.873,-.124),(.747*sign,.873,.744),
                  (plane,.873,.744)],.019,.043,12)
    for z in (.21,.362):
        bend("steel",[(plane,.605,z),(.737*sign,.605,z),(.737*sign,.546,z)],.009,.023,10)
    rod("steel",(.737*sign,.55,.202),(.737*sign,.55,.37),.009)
    if index==0:
        rod("linen",(.737*sign,.55,.227),(.737*sign,.55,.342),.068,24)
        box("linen",(.669*sign,.492,.284),(.002,.114,.114),.0003)


def partition(_,finish="pine"):
    group("Privacy")
    box(finish,(0,1.007,0),(.036,1.694,1.941),.005)
    for s in (-1,1):
        z = s*.884
        box("steel",(0,.962,z),(.054,1.824,.064),.004)
        box("steel",(0,.027,z),(.093,.054,.106),.005)
        box("steel",(0,.108,z),(.064,.165,.081),.005)
        for v in (.241,1.765):
            rod("steel",(-.029,v,z),(.029,v,z),.008,8)
        for i in (-1,1):
            x = s*(.146 if i<0 else 1.557)
            box(finish,(x,1.012,.922),(.292,1.686,.037),.005)
            box("steel",(x-s*.131,.972,.922),(.036,1.876,.038),.004)
            box("steel",(x-s*.131,.022,.922),(.067,.044,.076),.004)
            solid("metal",(x,1.012,.922),(.292,1.686,.046))
            for v in (.274,1.651):
                box("steel",(x,v,.952),(.118,.046,.031),.003)
                rod("steel",(x,v,.957),(x,v,.971),.007,10)
        # Both salvaged doors have been taken off. Keep their worn hinge pins.
        for v in (.318,1.623):
            box("steel",(s*.273,v,.957),(.091,.073,.026),.003)
            rod("steel",(s*.314,v-.053,.967),(s*.314,v+.053,.967),.011,12)
    box("steel",(0,1.909,.918),(3.406,.061,.068),.004)
    solid("metal",(0,1.909,.918),(3.406,.061,.068))
    box("steel",(0,1.889,0),(.056,.073,1.932),.005)


def towel_station(p):
    """Fennel keeps linen on a wall rack. Juniper has a used towel chute."""
    room,=[r for r in p["rooms"] if r["use"]=="washroom"]
    datum=next(f["y"] for f in p["floors"] if f["id"]==room["floor"])
    left,back,_,_=room["rect"]
    group("Privacy")
    if p["id"]=="main_1791":
        # Clear the opening below the high rear window and the basin return.
        with local((left+1.223,datum+.976,back)):
            box("walnut",(0,.039,.115),(.927,.047,.239),.007)
            for s in (-1,1):
                x=.342*s
                box("walnut",(x,-.139,.019),(.073,.329,.039),.004)
                beam("gilt",(x,-.235,.021),(x,.023,.192),.032,.026)
                for y in (-.259,-.057):
                    rod("gilt",(x,y,.034),(x,y,.048),.011,10)
                rod("gilt",(x,-.142,.033),(x,-.142,.163),.018,12)
            rod("gilt",(-.36,-.142,.155),(.36,-.142,.155),.014,16)
            for j in range(2):
                for i in range(3-j*2):
                    with local((-.222+.404*j+.013*i,.063+i*.04,.116-.009*i),ry(.01-.037*i)):
                        box("linen",(0,.02,0),(.326,.041,.174),.015)
                        box("cream",(0,.02,.078),(.315,.023,.021),.009)
                        box("pine",(.111,.021,.086),(.009,.021,.006),.002)
            for j in range(3):
                x=-.155+j*.161
                bend("linen",[(x,-.461,.186),(x,-.115,.181),(x,-.115,.13),
                               (x,-.375,.122)],.018,.031,12)
                box("linen",(x,-.313,.182),(.167,.321,.021),.008)
                box("linen",(x,-.304,.134),(.161,.311,.022),.008)
                box("linen",(x,-.152,.157),(.166,.109,.074),.013)
                box("pine",(x,-.436,.193),(.157,.009,.003),.001)
            solid("wood",(0,-.162,.12),(.927,.64,.24))
    elif p["id"]=="main_1785":
        with local((1.865,datum+.655,back)):
            box("steel",(0,0,.132),(.623,.708,.269),.028)
            box("cast",(0,-.012,.261),(.584,.634,.034),.012)
            box("cream",(0,-.012,.276),(.569,.617,.028),.009)
            box("cast",(0,.125,.292),(.461,.148,.019),.009)
            box("steel",(0,.132,.313),(.427,.112,.016),.005)
            rod("steel",(-.227,.192,.316),(.227,.192,.316),.012,12)
            rod("cast",(.212,-.218,.285),(.212,-.218,.295),.015,12)
            for y in (-.184,.104):
                rod("steel",(-.286,y,.278),(-.286,y+.061,.278),.011,12)
            for y in (-.29,.29):
                for s in (-1,1):
                    rod("steel",(s*.245,y,.286),(s*.245,y,.295),.007,10)
            from trade_interiors import print_ink
            print_ink("wine","USED  TOWELS",(0,-.039,.291),.282,.033,"Sans",.0009)
            solid("metal",(0,0,.162),(.623,.708,.324))


def basin(_):
    group("Porcelain")
    # Two integral hand basins. The bridge between them supports soap.
    for x in (-.369,.369):
        with local((x,0,.007)):
            ceramic([(.598,.062,.061,.021),(.627,.074,.077,.024),(.672,.168,.149,.063),
                     (.722,.239,.191,.054),(.778,.274,.222,.056),(.839,.293,.229,.056),
                     (.875,.302,.237,.056),(.893,.296,.233,.056),(.902,.286,.225,.056),
                     (.903,.264,.197,.06),(.891,.25,.188,.063),(.846,.243,.18,.063),
                     (.761,.199,.139,.066),(.704,.103,.083,.038),(.681,.031,.03,.023)])
            rod("steel",(0,.677,.023),(0,.686,.023),.031,24)
            for i in range(6):
                a = i*tau/6
                rod("soot",(.018*cos(a),.685,.023+.018*sin(a)),
                    (.018*cos(a),.687,.023+.018*sin(a)),.003,8)
            bend("steel",[(0,.842,-.181),(0,1.061,-.181),(0,1.061,-.015),(0,1.004,.021)],
                 .016,.068,16)
            rod("steel",(0,.894,-.181),(0,.932,-.181),.034,20)
            bend("steel",[(0,.623,.024),(0,.367,.024),(0,.367,-.094),
                          (0,.478,-.094),(0,.478,-.311)],.024,.053,14)
            for s in (-1,1):
                xh = s*.126
                lathe("steel",(xh,.899,-.201),Y,[(0,.032),(.016,.033),(.031,.017),(.059,.017)],16)
                rod("steel",(xh,.955,-.201),(xh*1.54,.955,-.201),.012,12)
                rod("wine" if s<0 else "pine",(xh,.955,-.201),(xh,.968,-.201),.012)
                bend("steel",[(xh,.829,-.201),(xh,.438,-.201),(xh,.438,-.309)],.009,.029,10)
            box("cast",(0,1.571,-.27),(.665,.837,.046),.021)
            box("steel",(0,1.571,-.238),(.634,.811,.019),.011)
            box("cast",(0,2.107,-.211),(.642,.106,.181),.014)
            box("opal",(0,2.087,-.112),(.478,.068,.043),.011)
    box("cream",(0,.869,-.224),(1.58,.066,.139),.009)
    box("cream",(0,.916,-.272),(1.586,.114,.042),.008)
    box("cream",(0,.874,-.011),(.147,.056,.491),.009)
    for s in (-1,1):
        x = s*.741
        box("cream",(x,.863,-.014),(.152,.078,.558),.009)
        beam("steel",(x,.842,.183),(x,.406,-.279),.043,.038)
        box("steel",(x,.618,-.273),(.081,.438,.045),.005)


def trestle(index):
    group("Hall")
    for s in (-1,1):
        box("walnut",(s*.414,.656,0),(.041,.108,3.264),.005)
        box("walnut",(0,.656,s*1.602),(.793,.108,.045),.004)
        box("walnut",(0,.069,s*1.176),(.766,.092,.146),.014)
        for end in (-1,1):
            box("cast",(end*.313,.017,s*1.176),(.099,.034,.119),.005)
            beam("walnut",(0,.332,s*1.176),(.314*end,.633,s*1.176),.068,.089,.005)
        lathe("walnut",(0,.105,s*1.176),Y,[(0,.085),(.023,.093),(.043,.071),(.218,.068),
              (.247,.082),(.269,.083),(.291,.069),(.526,.078),(.551,.091)],20)
        rod("gilt",(0,.256,s*1.193),(0,.256,s*1.262),.018,6)
        box("walnut",(0,.673,s*1.176),(.852,.069,.129),.006)
    box("walnut",(0,.255,0),(.095,.084,2.369),.008)
    box("walnut",(0,.724,0),(.945,.056,3.418),.008)
    # Woven drop has a straight tabletop and soft, weighted selvedges.
    box("linen",(0,.753,0),(.944,.006,3.419),.002)
    for s in (-1,1):
        for j in range(86):
            pairs = []
            for x in (j,j+1):
                z = (x/86-.5)*3.419
                fold = (.013*sin(z*18+index)+.007*sin(z*33+s)+.023)
                pairs.append([(s*.471,.756,z),(s*.477,.749,z),
                              (s*(.474+fold*.45),.665,z),(s*(.479+fold),.537+fold*.41,z)])
            for i in range(3):
                a,b = pairs
                loop = [a[i],a[i+1],b[i+1],b[i]]
                part("linen",loop,[(0,1,2,3)], [[(z,y) for _,y,z in loop]])
        sweep("pine",[(s*(.479+k),.546+k*.41,z) for z in [(j/86-.5)*3.419 for j in range(87)]
               for k in [.013*sin(z*18+index)+.007*sin(z*33+s)+.023]],.004,6)


RECIPES = {"joinery/wc":wc,"joinery/basin":basin,"joinery/partition":partition,"joinery/trestle":trestle}


def joinery(p):
    finish={"main_1785":"pine","main_1791":"walnut","n18_cafe":"wine"}[p["id"]]
    towel_station(p)
    for item in p["fixtures"]:
        if item["asset"].startswith("joinery/"):
            with local(item["at"],ry(radians(item["yaw"]))):
                if item["asset"]=="joinery/partition":
                    partition(0,finish)
                else:
                    RECIPES[item["asset"]](int(item["id"].endswith("_1")))
