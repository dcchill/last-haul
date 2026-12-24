"""The lease spans two of the industrial store's broad outer bays."""
from math import pi
from city_build import (box, stock, group, lettering, local, ry, rod, ring, bend, Y, flat_roof)
from loft_variants_build import walls, entry, dock, joinery, archway
from boarding_build import skylight
from loft_conversion_furnish_build import joinery as cloth


def frame(p):
    q=p["former"]
    deep,w,d=q["foot"],p["width"]/2,p["depth"]
    group("Grade")
    stock("umber_stone",(0,-deep/2,-d/2),(2*w,deep,d),collision="concrete")
    group("Deck")
    stock("wood",(0,-.007,-d/2),(w*2-.181,.015,d-.182))
    for f in p["floors"]:
        h=f["height"]+f["y"]
        group("Deck")
        stock("wood",(0,h-.15,-d/2),(2*w-.286,.30,d-.29),collision="wood")
    # Deep flitched beams rest in pockets in the two internal bearing walls.
    group("Timber")
    l,r=q["tenant"]
    for z in (-2.487,-5.961,-9.109,-12.632):
        box("walnut",((l+r)/2,4.153,z),(r-l+.084,.511,.323),.008)
        for j in (-1,1):
            box("cast",((l+r)/2,4.162,z+j*.151),(r-l,.462,.038),.003)
            for k in range(13):
                x=l+.613+(r-l-1.226)*k/12
                rod("steel",(x,4.216,z+j*.147),(x,4.216,z+j*.197),.024,6)
    for i in range(28):
        x=l+.336+i*(r-l-.672)/27
        box("walnut",(x,4.299,(q["rear"]-.249)/2),(.119,.174,-q["rear"]-.229),.004)


def bays(p,h):
    q=p["former"]
    w,d=p["width"]/2,p["depth"]
    spring=h-.77
    group("Arcade")
    side=q["hand"]
    lines=q["lines"][:]
    lines.insert(1,(lines[0]+lines[1])/2)
    lines.insert(3,(lines[2]+lines[3])/2)
    for i,x in enumerate(lines):
        u=side*x
        # Leave clearance for the iron canopy where the threshold hugs the corner.
        low=3.917 if i==0 else 0
        stock("brick",(u,(spring+low)/2,.134),(.552,spring-low,.288),.004,collision="concrete")
        if not low:
            stock("granite",(u,.481,.171),(.598,.962,.382),.006,collision="concrete")
        for f in p["floors"][1:]:
            y=f["y"]
            box("cast",(u,y,.296),(.238,.318,.073),.007)
            rod("steel",(u,y,.327),(u,y,.389),.073,6)
        box("terra",(u,spring-.088,.152),(.61,.181,.313),.005)
    for a,b in zip(lines,lines[1:]):
        archway(side*(a+b)*.5,spring,b-a-.552,.397)
    for y,t,e in ((-.084,.129,.342),(.151,.342,.454),(.401,.187,.547),(.55,.129,.591)):
        box("granite" if y>.5 else "brick",(0,h+y,e*.5-.015),(w*2+.046,t,e),.006)
    # Raised front coping covers the high side of the sloping roof.
    if d>26:
        box("brick",(0,h+.766,-.112),(w*2,.583,.247))
        box("granite",(0,h+1.132,-.112),(w*2+.039,.154,.31),.006)
        for j in (-1,1):
            box("brick",(j*(w-.133),h+.767,-d*.17),(.256,.359,d*.34))
            box("granite",(j*(w-.133),h+.993,-d*.17),(.331,.108,d*.34),.004)
    mid=sum(q["tenant"])*.5
    group("Lettering")
    for j in (-1,1):
        box("cast",(mid+j*7.541,4.214,.222),(.209,.394,.52),.008)
    box("pine",(mid,4.348,.477),(17.546,.837,.181),.009)
    for j in (-1,1):
        box("gilt",(mid,4.346+j*.358,.569),(17.4,.026,.023),.002)
    lettering("cream",p["title"].upper(),(mid,4.343,.575),15.46,.539,"Serif",.009)
    # Segmented pipe runs down each free return just inside the jamb.
    for sign,face in ((-1,"west"),(1,"east")):
        if face in p["party"]:
            continue
        foot=q["corners"][int(sign>0)]-p["origin"][1]+.106
        with local((sign*w,0,-.63),ry(sign*pi/2)):
            bend("pine",[(0,h+.626,-.323),(0,h+.626,.216),(0,foot+.224,.216),
                         (0,foot,.467)],.064,.079,12)
            for i in range(int(h/1.782)+1):
                y=i*1.782+.261
                box("cast",(0,y,.098),(.161,.048,.231),.003)
                ring("steel",(0,y,.219),Y,.073,.009,14)


def build(p):
    walls(p)
    frame(p)
    entry(p)
    dock(p)
    h=sum(f["height"] for f in p["floors"])
    flat_roof(p)
    bays(p,h)
    # Tall side buttresses follow the gaps between window stacks. Give
    # the street-level return a capped plinth and ties through each beam.
    for sign,face in ((-1,"west"),(1,"east")):
        if face in p["party"]:
            continue
        axes=sorted(o["at"][2] for o in p["openings"] if o["floor"]=="upper" and o["wall"]==face)
        if not axes:
            axes=sorted(o["at"][2] for o in p["openings"] if o["floor"]=="lease" and o["wall"]==face)
        for a,b in zip(axes,axes[1:]):
            z=(a+b)/2
            with local((sign*p["width"]/2,0,z),ry(sign*pi/2)):
                group("Arcade")
                stock("brick",(0,h*.5,.149),(.568,h,.313),.003,collision="concrete")
                for y in (.144,h-.252):
                    box("granite",(0,y,.175),(.618,.198,.376),.005)
                for f in p["floors"][1:]:
                    y=f["y"]
                    box("cast",(0,y,.335),(.206,.282,.071),.005)
                    rod("steel",(0,y,.351),(0,y,.397),.058,6)
    l,b,r,t=p["stairs"][0]["rect"]
    # Keep the long lantern clear of the two original condensing units.
    x,z=(l+r)/2,(b+t)/2
    z-=7.652 if abs(x)<5.73 else 0
    y=h+.015*(p["depth"]+z)
    group("Roof")
    box("granite",(x,y+.142,z),(3.148,.299,4.988),.009)
    skylight(dict(skylight=dict(x=x,z=z,width=2.936,depth=4.809)),y+.072)
    if p["trade"]=="charts":
        joinery(p)
    else:
        cloth(p)
