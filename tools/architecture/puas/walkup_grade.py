"""Downhill apartment bases with separate rear or side service exposure."""
from .plan import require


def retaining(p,frame,hall):
    s=p["service"]
    g=frame["grade"]
    rise=g["floor_clearance_m"][1]
    corners=[round(p["origin"][1]-v,5) for v in g["corners_y_m"]]
    require(1.80<rise<=4.11 and len(corners)==4 and min(corners)>=.07999
            and max(corners)<=rise+.00003 and max(corners[:2])<=1.061
            and min(corners[2:])>max(corners[:2])+.826 and s["deep"]
            and frame["entry"]["landing_m"]==0,"need a measured downhill retaining wall")
    # Reserve the high part of the plinth for louvres and plant inspection.
    # Shared boundaries must remain solid through the complete foundation.
    returns=frame["returns"]
    if "rear" not in p["party"] and isinstance(returns["rear"],dict) and returns["rear"]["gap_m"]>=2.14:
        face="rear"
    else:
        require("west" not in p["party"] and isinstance(returns["left"],dict)
                and returns["left"]["gap_m"]>=1.87 and p["depth"]<=33.25 and
                rise<2.85 and s["side"]==1, "no exposed return for service")
        face="west"
    paired=p["depth"]>33.25
    require(not paired or face=="rear" and min(corners[2:])>2.621,
            "no independent daylight for the rear flats")
    s.update(hall=hall,paired=paired)
    p["retaining"]=dict(face=face,corners=corners,issue="undercroft review",height=rise,
                        finish="stepped ashlar on retained masonry",return_width_m=
                        returns["rear" if face=="rear" else "left"]["gap_m"])
    p["construction"]+=", retained service base on the low side"


def paired(g,f,core):
    """At the centre of longer blocks a cross hall serves both ends."""
    key=f.key
    w,b=g.width,g.back
    c=b*.5
    l=core+.16
    rear,front=c-.971,c+.971
    hall=key+"_corridor"
    g.divide(f,"stair",l,b,-.3)
    f.room(key+"_stair","private_stair",g.rect(0,b,core,-.3),False)
    f.room(hall,"private_hall",g.rect(l,rear,w,front),False)
    g.cross(f,"near",front+.16,l,w)
    g.cross(f,"far",rear,l,w)
    g.door(f,hall,"stair",key+"_stair",c,hall,1.169,"sealed")
    i=0
    for run,back,end in (("near",front+.16,-.3),("far",b,rear-.16)):
        split=(l+w+.16)*.5
        g.divide(f,run+"_divide",split,back,end)
        for a,d in ((l,split-.16),(split,w)):
            j=key+"_flat"+str(i)
            f.room(j,"flat",g.rect(a,back,d,end),False)
            dst,src=(hall,j) if run=="near" else (j,hall)
            g.door(f,j,run,dst,g.x((a+d)*.5),src,1.146,"sealed")
            g.p["directory"][j]=str(1+int(key[-1]))+chr(65+i)
            i+=1
