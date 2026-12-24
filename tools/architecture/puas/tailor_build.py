"""Fitted linen display form for narrow alterations bays, on a cast stand."""
from math import pi, sin, cos
from city_build import (X,Y,Z,f,group,box,local,ry,rx,beam,lathe,rod,ring)
from trade_interiors import ticket,print_ink


def display(name):
    group("Cloth")
    with local((-.057,0,-.027),ry(-.237)):
        lathe("cast",(0,0,0),Y,[(0,.201),(.023,.211),(.036,.206),(.049,.173),
              (.061,.083),(.092,.053),(.132,.039),(.164,.026)],28)
        ring("gilt",(0,.036,0),Y,.208,.005)
        rod("steel",(0,.114,0),(0,.842,0),.022,16)
        lathe("walnut",(0,.109,0),Y,[(0,.033),(.062,.053),(.109,.049),
              (.166,.031),(.38,.038),(.428,.044),(.462,.03)],22)
        rod("cast",(0,.56,0),(0,.604,0),.041,16)
        rod("gilt",(.027,.588,0),(.078,.588,0),.007,12)
        rod("cast",(.071,.588,0),(.097,.588,0),.022,16)
        # Successive cross sections carry the cloth grain and piping
        # continuously over the hips, waist, upper chest and neck block.
        stations=[(.774,.193,.119),(.806,.201,.127),(.914,.203,.133),
                  (1.036,.163,.109),(1.081,.157,.107),(1.174,.173,.115),
                  (1.281,.198,.135),(1.332,.204,.131),(1.408,.208,.113),
                  (1.468,.211,.086),(1.483,.186,.082),(1.526,.085,.069),
                  (1.542,.068,.063),(1.604,.068,.064)]
        def pt(a,v,offset=0):
            y,w,d=v
            return sin(a)*(w+offset),y,cos(a)*(d+offset)
        def loop(v,h=0):return [pt(i*pi/20,v,h) for i in range(40)]
        f.bridge("linen",[loop(v) for v in stations],uv=lambda i,j:(i/38,stations[j][0]))
        for a in (-1.54,-.693,0,.693,1.54):
            f.sweep("umber",[pt(a,v,.0011) for v in stations],.0021,7)
        for j in (0,4,12):
            f.sweep("walnut",loop(stations[j],.002),.003,7,True)
        lathe("walnut",(0,1.602,0),Y,[(0,.075),(.023,.077),(.032,.058),
              (.043,.034),(.052,.023),(.067,.031),(.091,.018),(.097,.008)],20)
        # A cloth measuring tape runs around the waist with its loose end
        # hanging vertically outside the widest part of the lower section.
        f.bridge("ochre",[loop((y,.164,.114)) for y in (1.069,1.09)],False)
        for i in range(71):
            a=i*pi/36
            at=pt(a,(1.083,.164,.114),.001)
            box("cast",at,(.0019,.013 if i%5==0 else .006,.0019),.0003,ry(a))
        f.sweep("ochre",[(.021,1.081,.113),(.021,1.047,.143),(.021,.701,.152)],.003,8)
        box("ochre",(.021,.872,.146),(.023,.351,.003),.0007,rx(-.027))
        box("gilt",(.021,.698,.151),(.024,.009,.004),.0007)
        for i in range(31):
            box("cast",(.017,.721+.01*i,.152-.00027*i),(.014 if i%5==0 else .007,.0015,.003),.0004)
        for y,v in ((.86,"8"),(1.268,name)):
            d=.132 if y<1 else .136
            print_ink("wine",v,(0,y,d+.004),.043 if y<1 else .067,.028,"Serif",.002)
    with local((.168,0,.227),ry(-.172)):
        box("walnut",(0,.017,0),(.269,.034,.131),.005)
        with local((0,.208,0),rx(-.132)):ticket(name,"ALTERATIONS","17")
