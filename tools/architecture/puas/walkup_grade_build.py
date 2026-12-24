"""Retained basement faces for deep lots. All trim stays on exposed walls."""
from math import pi, ceil
from city_build import (Z, SIDES, local, ry, rx, stock, box, rod, ring, bend, group)
from trade_interiors import print_ink


def plinth(length,ends,skip=None):
    """Staggered courses stop at the stair cheeks and run below grade."""
    group("Foundation")
    l,r=-length*.5,length*.5
    segments=((l,r),) if skip is None else ((l,skip-.864),(skip+.864,r))
    for a,b in segments:
        if b-a<.04:continue
        for material,top,height,reach in (("granite",-.008,.097,.112),("umber_stone",-.105,.036,.089)):
            stock(material,((a+b)*.5,top-height*.5,reach*.42),(b-a,height,reach),.004)
        w=(b-a)/max(1,round((b-a)/1.129))
        for row in range(ceil(max(ends)/.407)+1):
            y=-.137-row*.407
            x=a
            while b-x>.009:
                step=min(b-x,w*(.536 if x==a and row%2 else 1.))
                t=(x+step*.5-l)/length
                if step>.019 and -y<(1-t)*ends[0]+t*ends[1]+.367:
                    stock("granite" if row%4!=2 else "umber_stone",(x+step*.5,y-.2035,.022),
                          (step-.008,.398,.062),.004)
                x+=step


def grate(x,y,width,rows):
    h=.065*rows+.059
    group("Louvres")
    box("cast",(x,y,.075),(width,h,.071),.006)
    box("soot",(x,y,.112),(width-.073,h-.058,.024),.004)
    for j in range(rows):
        box("cast",(x,y+(j-.5*(rows-1))*.065,.134),(width-.071,.014,.093),.002,rx(.531))
    for side in SIDES:
        u=x+side*(width*.5-.021)
        box("cast",(u,y,.128),(.042,h,.059),.003)
        for sign in SIDES:
            rod("steel",(u,y+sign*(h/2-.023),.154),(u,y+sign*(h/2-.023),.166),.009,8)
    box("umber_stone",(x,y+h/2+.043,.097),(width+.194,.085,.188),.005,rx(.027))
    box("granite",(x,y-h/2-.043,.089),(width+.114,.082,.182),.004)


def heat_return(x,y):
    group("Plant")
    box("cast",(x,y,.094),(.898,.717,.104),.012)
    box("pine",(x,y,.154),(.855,.681,.047),.008)
    box("cream",(x,y+.204,.181),(.577,.117,.016),.005)
    print_ink("cast","HEAT RETURN",(x,y+.204,.191),.518,.061,"Sans",.002)
    for i in range(4):
        box("cast",(x-.115,y-.041-i*.056,.184),(.478,.017,.025),.002,rx(.275))
    for sign in SIDES:
        box("steel",(x-.421,y+sign*.223,.163),(.022,.093,.041),.003)
    rod("steel",(x+.342,y-.107,.176),(x+.342,y-.107,.213),.034,12)
    box("cast",(x+.342,y-.151,.216),(.021,.107,.022),.003)
    for j in range(2):
        u=x+.526+.146*j
        v=y+.511-.134*j
        bend("cast",[(u,v,-.017),(u,v,.135),(u,y-.464-.127*j,.135),(x+.184-.187*j,y-.464-.127*j,.135),
                     (x+.184-.187*j,y-.319,.135)],.018,.056)
        for z in (.185,-.206):
            rod("steel",(u,y+z,.041),(u,y+z,.159),.029,10)
        ring("steel",(u,v,.062),Z,.057,.012)
        rod("cast",(u,v,.039),(u,v,.076),.063,12)


def build(p):
    info=p["retaining"]
    w,d=p["width"],p["depth"]
    a,b,c,e=info["corners"]
    plinth(w,(a,b),p["service"]["entry"])
    if info["face"]=="rear":
        with local((0,0,-d),ry(pi)):
            plinth(w,(c,e))
            for side in SIDES:
                grate(side*w*.296,-.864,1.343,12)
                u=side*(w*.5-.24)
                for y in (-.564,-2.131):
                    rod("cast",(u,y,.042),(u,y,.172),.073,14)
            heat_return(0,1.571-(c+e)*.5)
            for o in p["openings"]:
                if o["wall"]!="rear":continue
                x,y=-o["u"],o["at"][1]
                box("umber_stone",(x,y+o["height"]+.157,.062),(o["width"]+.454,.114,.161),.005)
    else:
        with local((-w*.5,0,-d*.5),ry(-pi/2)):
            plinth(d,(e,a))
            for t in (.136,.282,.47):
                grate(d*(t-.5),-.463,.936,5)
