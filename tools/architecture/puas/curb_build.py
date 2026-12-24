"""Curb furniture for the East Main study. Ironwork and brackets in local metres."""
from math import atan, cos, pi, radians, sin, tau
from city_build import (V,X,Y,Z,local,box,rod,lathe,group,ry,rx,rz,bend,ring,solid,
                        lettering,beam,SIDES)


def lantern(corner):
    group("Lantern")
    lathe("cast",(0,0,0),Y,[(-.12,.205),(.06,.206),(.092,.186),(.116,.154),(.269,.134),
          (.291,.147),(.678,.138),(.711,.151),(.764,.115),(.802,.107),(.825,.097),
          (.885,.093),(.909,.082),(3.976,.067),(4.057,.127),(4.125,.149),
          (4.171,.21),(4.245,.229),(4.283,.234)],24)
    for i in range(12):
        a = V((sin(tau*i/12),0,cos(tau*i/12)))
        rod("pine",a*.141+Y*.291,a*.134+Y*.676,.013,7)
        if i%3==0:
            rod("steel",a*.17+Y*.059,a*.17+Y*.126,.017,6)
    for y,r in ((.704,.141),(.832,.096),(3.94,.076),(4.208,.221)):
        ring("pine",(0,y,0),Y,r,.017)
    lathe("opal",(0,4.245,0),Y,[(0,.177),(.142,.231),(.344,.256),(.506,.218),(.566,.136)],20)
    lathe("pine",(0,4.765,0),Y,[(0,.229),(.034,.254),(.058,.226),(.101,.176),(.133,.099),
          (.154,.096),(.172,.04),(.193,.033),(.25,.049),(.312,.008)],22)
    for i in range(6):
        v = ry(i*pi/3)@Z
        bend("cast",[Y*4.221+v*.216,Y*4.574+v*.287,Y*4.818+v*.224],.012,.103)
    if corner:
        for index,street in enumerate(corner):
            with local((0,3.37-index*.277,0),ry(index*pi/2)):
                ring("steel",(0,0,0),Y,.09,.017)
                box("cast",(.627,0,0),(1.165,.135,.044),.003)
                for s in SIDES:
                    box("pine",(.729,0,.032*s),(1.349,.234,.023),.005)
                    for side in SIDES:
                        box("cream",(.729,.093*side,.046*s),(1.292,.008,.007))
                    lettering("cream",street,(.729,0,.051*s),1.133,.132,"Sans",.005,ry(pi if s<0 else 0))
    solid("metal",(0,2.03,0),(.221,4.33,.221))


def plug():
    group("Hydrant")
    lathe("wine",(0,0,0),Y,[(-.135,.155),(.076,.153),(.083,.191),(.125,.191),
         (.148,.142),(.638,.141),(.682,.163),(.71,.177),(.746,.177),(.783,.162),
         (.853,.134),(.907,.074),(.92,.039)],32)
    for h in (.121,.738):
        ring("cast",(0,h,0),Y,.177,.013)
        for i in range(8):
            p = ry(tau*i/8)@Z*.167 +Y*h
            rod("steel",p-Y*.041,p+Y*.032,.014,6)
    rod("cast",(0,.919,0),(0,.962,0),.034,6)
    for sign in (-1,0,1):
        with local((0,.46,0),ry(sign*pi/2)):
            s = .071 if sign else .095
            lathe("wine",(0,0,0),Z,[(.071,s),(.171,s),(.189,s*1.14),(.216,s*1.14),
                  (.232,s),(.249,s),(.26,s*.68)],24)
            rod("cast",(0,0,.244),(0,0,.296),.037,6)
            for i in range(16):
                v = (i-7.5)/7.5
                ring("cast",(.156-.115*v,-.243+.212*v*v,.128+.116*v),X if i%2 else Z,.019,.004,9)
    solid("metal",(0,.423,0),(.434,.995,.422))


def bin_body():
    group("Basket")
    lathe("cast",(0,0,0),Y,[(-.091,.279),(.059,.322),(.113,.315),(.16,.292),
          (.815,.322),(.904,.352),(.937,.347),(.952,.274),(.924,.258),(.46,.204)],28)
    for i in range(24):
        v = ry(i*pi/12)@Z
        rod("pine",v*.307+Y*.132,v*.331+Y*.89,.016,7)
    for h,r in ((.142,.316),(.663,.332),(.877,.346)):
        ring("pine",(0,h,0),Y,r,.019)
    rod("soot",(0,.438,0),(0,.492,0),.224)
    for i in range(5):
        box("linen" if i%2 else "mat",(.104*sin(i*3),.53+i*.033,.088*cos(i*3)),(.176,.079,.117),.026,ry(i*2)@rx(i*.9))
    solid("metal",(0,.41,0),(.642,1.03,.642))


def assembly(p):
    from bill_build import menus
    menus(p)
    verge(p)


def verge(p):
    for item in p["streetscape"]:
        kind = item["kind"]
        yaw = radians(item["yaw"])
        u,v = item["slopes"]
        with local(item["at"],ry(yaw)):
            if kind=="lamp":
                lantern(item.get("junction"))
            elif kind=="hydrant":
                plug()
            elif kind=="bin":
                bin_body()
            elif kind=="hoop":
                group("Cycles")
                bend("cast",[(0,-.072,-.382),(0,.881,-.382),(0,.881,.382),(0,-.072,.382)],.031,.233,14)
                for s in SIDES:
                    rod("steel",(0,-.036,.382*s),(0,.058,.382*s),.109,20)
                    for a in SIDES:
                        rod("cast",(a*.084,.051,.382*s),(a*.084,.072,.382*s),.012,6)
                solid("metal",(0,.402,0),(.089,.965,.816))
            elif kind.endswith("maple"):
                group("TreeWell")
                with local((0,.044,0),rz(atan(u))@rx(-atan(v))):
                    lathe("soil",(0,0,0),Y,[(-.155,.696),(.008,.693)],28)
                    for radius in (.323,.458,.671):
                        ring("cast",(0,.026,0),Y,radius,.023,30)
                    for i in range(24):
                        a = ry(i*pi/12)@Z
                        beam("cast",a*.325+Y*.022,a*.667+Y*.022,.019,.036)
                solid("wood",(0,2.34,0),(.325,4.82,.325))
            elif kind in ("car_rust","delivery_van"):
                van = kind=="delivery_van"
                with local((0,0,0),rz(atan(u))@rx(-atan(v))):
                    if van:
                        solid("metal",(0,1.19,0),(5.236,2.21,1.958))
                    else:
                        solid("metal",(0,.54,0),(1.757,.899,4.414))
                        solid("metal",(0,1.127,-.136),(1.564,.53,2.141))
