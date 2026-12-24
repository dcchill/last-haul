"""Survey exchange. An enclosed second flight and print office above the cart hall."""
from math import pi
from city_build import (SIDES,Y,Z,box,stock,beam,rod,lathe,group,ry,local,lettering)
from market_hall_build import build as hall


def factors(p):
    w,d=p["width"]/2,p["depth"]
    z=p["market"]["service"]
    y=7.71
    l,b,r,t=p["stairs"][0]["rect"]
    group("Deck")
    for x0,z0,x1,z1 in ((.08-w,.08-d,l,z-.08),(r,.08-d,w-.08,z-.08),
                        (l,t,r,z-.08),(l,.08-d,r,b)):
        stock("wood",((x0+x1)/2,y-.15,(z0+z1)/2),(x1-x0,.30,z1-z0),.005,collision="wood")
    group("Stair")
    run=t-b
    for j in range(20):
        box("walnut",((l+r)/2,4.16+(j+.5)*3.55/20,t-run*(j+.5)/20),
            (r-l,.1775,run/20+.012),.006)
    for x in (l+.061,r-.061):
        beam("cast",(x,4.015,t),(x,y-.146,b),.121,.241)
        rod("pine",(x,5.207,t),(x,y+1.047,b),.041,12)
        for j in range(11):
            h=4.16+3.55*j/10
            v=t-run*j/10
            rod("cast",(x,h-.168,v),(x,h+1.061,v),.026,9)
    group("Offices")
    box("granite",(0,y-.144,-d-.051),(2*w+.165,.204,.219),.004)
    for i,o in enumerate(p["openings"]):
        if o["floor"]!="factors" or o["wall"]!="rear":
            continue
        x=o["at"][0]
        with local((x,y,1.405-d),ry(pi)):
            box("walnut",(0,.782,0),(2.012,.086,.91),.008)
            for s in SIDES:
                box("pine",(s*.792,.376,0),(.128,.751,.771),.003)
            for j in range(5):
                box("linen" if j%2 else "wine",(-.387,.856+.051*j,.024),(.28,.051,.391),.004,ry(.081*j))
            rod("cast",(.513,.831,0),(.513,1.539,0),.017,10)
            lathe("cast",(.513,.829,0),Y,[(0,.172),(.017,.163),(.062,.044),(.091,.024)],16)
            lathe("pine",(.513,1.423,0),Y,[(0,.249),(.027,.251),(.208,.133),(.229,.055)],20)
            if i%2:
                box("wood",(.132,1.008,.227),(.423,.351,.051),.008)
                lettering("cream","BIDS",(.132,1.008,.255),.263,.083)


def build(p):
    hall(p)
    if p["market"].get("extra"):
        factors(p)
