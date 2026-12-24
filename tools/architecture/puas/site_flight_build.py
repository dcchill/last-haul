"""Cut-stone commercial steps, returned iron guards and a common walk surface.

Photographs 45 and 03 inform the worn noses, plain cast pickets, paired seat
plates and brightened handrail. Keep all fittings inside the surveyed width.
"""
from math import atan2, hypot
from city_build import V, X, Y, Z, SIDES, box, group, lathe, local, ring, rod, rx, solid, stock


def stairs(axis, spec, fall):
    flat,end,drop,width,n=(spec[k] for k in ("landing","length","drop","span","steps"))
    run=end-flat
    angle=rx(atan2(drop,run))
    size=hypot(run,drop)
    # The measured toe of the walk plane ends below the lower edge
    # of the paving. Leave a sloped granite shoe there. Its pitch
    # follows the collision and all level treads meet it at mid-run.
    shoe=min(.126,drop*.127)
    length=run*(1-shoe/drop)
    tread=length/n
    rise=(drop-shoe)/n
    base=max(fall,drop)+.263
    with local((axis,0,0)):
        group("Grade")
        stock("brick",(0,-(base+.076)/2,flat/2),(width-.044,base-.076,flat),collision="concrete")
        stock("granite",(0,-.038,flat/2),(width,.076,flat),.006,collision="concrete")
        solid("concrete",V((0,0,flat))+angle@V((0,-.113,size/2)),(width,.226,size),angle)
        stone=hypot(run-length,shoe)
        heel=V((0,0,flat))+angle@Z*(size-stone)
        stock("granite",heel+angle@V((0,-.071,stone/2)),(width,.142,stone+.012),.004,angle)
        for i in range(n):
            z=flat+(i+.5)*tread
            y=-rise*(i+.5)
            stock("umber_stone",(0,(y-.081-base)/2,z),(width-.044,base+y-.081,tread))
            stock("granite",(0,y-.041,z+.009),(width,.082,tread+.022),.005)
            for dz in (.049,.087):
                box("cast",(0,y+.001,z+tread/2-dz),(width-.265,.003,.015),.001)
        group("Iron")
        for s in SIDES:
            x=s*(width/2-.076)
            for i in range(n+1):
                z=flat+tread*i
                y=-rise*i
                if i in (0,n,n//2):
                    lathe("cast",(x,y-.106,z),Y,[(0,.064),(.202,.064),(.255,.044),
                          (.743,.031),(.898,.049),(.963,.03),(1.12,.048)],14)
                    lathe("gilt",(x,y+1.01,z),Y,[(0,.045),(.039,.046),(.064,.019),
                          (.088,.044),(.113,.031),(.132,.003)],16)
                else:
                    rod("cast",(x,y+.119,z),(x,y+.927,z),.015,9)
                    ring("cast",(x,y+.713,z),X,.077,.009,16)
                if i<n:
                    rod("cast",(x,y-rise/2-.036,z+tread/2),
                        (x,y-rise/2+.932,z+tread/2),.016,10)
            for y,key,r in ((.129,"cast",.021),(.922,"cast",.032),(.957,"gilt",.012)):
                rod(key,(x,y,flat),(x,y-rise*n,flat+length),r,12)
                rod(key,(x,y,.012),(x,y,flat),r,12)
            for i in range(6):
                z=flat*(i+.5)/6
                rod("cast",(x,.006,z),(x,.94,z),.017,10)
            solid("metal",V((x,.476,flat))+angle@Z*((size-stone)/2),(.089,.912,size-stone),angle)
            solid("metal",(x,.473,flat/2),(.089,.946,flat))
