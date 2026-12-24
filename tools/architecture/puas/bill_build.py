"""Slot menus, chalk tally and lettered tea panels for three occupied premises."""
from math import pi
from city_build import box,group,lettering,local,rod,ry,SIDES


def menus(p):
    for panel in p["bills"]:
        w,h=panel["size"]
        x,y=w/2,h/2
        kind=panel["type"]
        wood="walnut" if kind!="slats" else "pine"
        edge="gilt" if kind=="tea" else "steel"
        field="cream" if kind=="tea" else "soot"
        ink="pine" if kind=="tea" else "cream"
        group("Interiors")
        with local(panel["at"],ry(panel["yaw"]*pi/180)):
            box(wood,(0,0,.019),(w,h,.041),.006)
            box(field,(0,0,.042),(w-.09,h-.09,.016),.003)
            for sign in SIDES:
                box(wood,(sign*(x-.027),0,.046),(.054,h,.057),.005)
                box(wood,(0,sign*(y-.027),.046),(w-.108,.054,.057),.005)
                box(edge,(sign*(x-.059),0,.056),(.013,h-.112,.013),.002)
                for tip in SIDES:
                    rod(edge,(sign*(x-.027),tip*(y-.029),.071),(sign*(x-.027),tip*(y-.029),.078),.009,10)
            if kind=="slats":
                box("wine",(0,y-.17,.054),(w-.137,.191,.021),.003)
            if kind=="chalk":
                box(wood,(0,-y+.038,.092),(w-.076,.035,.111),.005)
                for i in range(2):
                    rod("cream",(-.59+i*.11,-y+.064,.123),(-.53+.115*i,-y+.064,.123),.008,9)
            lettering(ink,panel["title"],(0,y-.169,.066),w*.65,.11,"Serif",.003)
            step=(h-.35)/len(panel["offers"])
            for i,(food,price) in enumerate(panel["offers"]):
                center=y-.275-step*(i+.5)
                if kind in {"tea","slats"}:
                    box(edge,(0,center+step*.5,.054),(w-.133,.012,.015),.001)
                if kind=="slats":
                    box("cream",(0,center,.054),(w-.166,step-.019,.012),.002)
                color="cast" if kind=="slats" else ink
                lettering(color,food,(-w*.119,center,.061),w*.481,.068,"Serif" if kind=="tea" else "Sans",.003)
                lettering(color,price,(w*.311,center,.061),w*.132,.068,"Sans",.003)
