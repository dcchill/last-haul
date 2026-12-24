"""Corner stores with an independent stair, scalloped stays and a pilastered corner."""
from math import ceil,cos,sin,pi,tau
from city_build import (ANGLES,SIDES,X,Y,Z,apron,beam,bend,box,flat_roof,group,lathe,
                        lettering,local,ring,rod,rx,ry,solid,stock,till_print)
from corner_store_build import masonry,canopy
from boarding_build import skylight
from market_furnish_build import scale
from city_build import f,V


def iron_shade(x,width):
    """Shallow, seamed delivery canopy with through-bolted knee braces."""
    group("Canopy")
    with local((x,0,0)):
        with local((0,3.341,.586),rx(.348)):
            box("roof",(0,0,0),(width,.044,1.147),.007)
            n=ceil(width/.409)
            for j in range(n+1):
                box("steel",((width-.032)*(j/n-.5),.025,0),(.023,.034,1.15),.005)
        box("cast",(0,3.094,1.113),(width+.034,.164,.083),.007)
        box("gilt",(0,3.047,1.156),(width+.042,.017,.011),.003)
        for side in SIDES:
            a=(width/2-.087)*side
            box("cast",(a,3.049,.149),(.089,.882,.079),.007)
            for y in (2.69,3.382):
                rod("steel",(a,y,.172),(a,y,.206),.024,8)
            beam("cast",(a,3.067,.113),(a,3.067,1.116),.066,.069,.006)
            beam("cast",(a,2.723,.159),(a,3.065,.918),.056,.053,.006)
            ring("cast",(a,2.916,.334),X,.116,.013,24)


def bag(index):
    # Equal grain density. Scale the tied bag, seam, ticket and knot together.
    with local((0,0,0),f.Matrix.Scale(((index+1)/4)**(1/3),3)):
        tied_bag(index)


def tied_bag(index):
    """A flat-bottomed flour sack. Pleats gather into a tied throat."""
    rings=[]
    for y,r in ((0,.139),(.018,.181),(.09,.201),(.23,.188),(.328,.176),
                (.401,.154),(.48,.076),(.519,.039),(.536,.046),(.588,.095)):
        loop=[]
        for j in range(36):
            a=tau*j/36
            v=r*(1+.038*cos(3*a+index+y*5)+(.022+.086*(y>.4))*sin(9*a+y*3))
            height=y+(.013*sin(4*a+index) if y>.56 else 0)
            loop.append(V((v*cos(a)+.046*y*sin(index),height,-.744*v*sin(a))))
        rings.append(loop)
    f.bridge("linen",rings)
    for y in (.51,.52):
        ring("walnut",(.046*y*sin(index),y,0),Y,.045,.007,20)
    box("umber",(.017,.338,.144),(.154,.107,.008),.003,rx(.087))
    lettering("cream",str(8*(index+1))+" LB",(.017,.34,.151),.103,.037,"Sans",.002)
    rod("cast",(.017,.389,.141),(.017,.389,.154),.008,10)


def weigh(p):
    group("Shop")
    for bench in p["fixtures"]:
        if bench["id"] not in ("collect","allotments"):
            continue
        with local(bench["at"],ry(bench["yaw"]*pi/180)):
            if bench["id"]=="collect":
                with local((-.192,.9,0)):
                    scale()
                with local((.411,.9,-.094),ry(-.216)):
                    bag(0)
            else:
                for i in range(4):
                    with local((-.956+.467*i,.9,.082*(-1)**i),ry(.247*sin(i+2))):
                        bag(i)


def cornice(length,h):
    group("Cornice")
    for v,t,d,mat in ((-.304,.129,.201,"pine"),(-.107,.303,.161,"pine"),(.072,.087,.284,"gilt"),
                      (.162,.113,.372,"pine"),(.259,.115,.491,"pine"),(.387,.159,.542,"granite")):
        box(mat,(0,h+v,d/2-.036),(length+.226,t,d),.006)
    n=round(length/.345)
    for i in range(n):
        x=length*((i+.5)/n-.5)
        box("pine",(x,h-.077,.149),(.173,.303,.227),.004)
        box("cast",(x,h+.028,.231),(.199,.078,.153),.004)


def porch(p):
    q=next(o for o in p["openings"] if o["id"]=="lease")
    a=next(o for o in p["openings"] if o["id"]=="entry")
    apron(a,p["aprons"][0])
    s=p["hand"]
    w,d=p["width"]/2,p["depth"]
    k=1 if s>0 else 0
    t=-q["at"][2]/d
    bottom=p["grade"][k]*(1-t)+p["grade"][3-k]*t
    fall=max(.09,p["origin"][1]-bottom)
    n=ceil(fall/.177)
    with local((s*w,0,q["at"][2]),ry(s*pi/2)):
        group("Lease")
        depth=p["foot"]+.211
        stock("brick",(0,-depth*.5,.471),(1.945,depth,.942),.003,collision="concrete")
        box("granite",(0,-.025,.485),(1.998,.066,.997),.005)
        for i in range(1,n):
            y=-fall*i/n
            z=.942+.30*(i-.5)
            stock("umber_stone",(0,(y-depth)/2,z),(1.943,depth+y,.301),.006,collision="concrete")
            box("granite",(0,y-.028,z+.016),(1.978,.066,.328),.004)
        for j in SIDES:
            x=j*.964
            if n>2:
                for i in range(n+1):
                    z=.152 if not i else .942+.3*(i-1)
                    y=-fall*max(0,i-1)/n
                    lathe("cast",(x,y-.121,z),Y,[(0,.051),(.21,.047),(.29,.028),(.948,.031),
                          (1.012,.049),(1.068,.053),(1.101,.021)],12)
                beam("pine",(x,.966,.054),(x,.966,.942),.068,.066,.009)
                beam("pine",(x,.966,.942),(x,.966-fall*(n-1)/n,.942+.3*(n-1)),.068,.066,.009)
            rod("cast",(x,2.983,1.149),(x,3.658,.026),.024,10)
        stock("roof",(0,3.009,.564),(2.236,.134,1.212),.007,rx(.076),"metal")
        box("opal",(0,2.826,.437),(.392,.188,.219),.026)
        box("cast",(0,2.917,.437),(.431,.097,.241),.007)
        box("cast",(0,1.657,-.045),(.768,.239,.072),.007)
        lettering("cream","PRIVATE",(0,1.663,-.006),.57,.121)
        box("steel",(0,1.018,.024),(1.592,.103,.07),.006)
        box("cast",(-.144,.918,.067),(.139,.147,.081),.014)
        ring("gilt",(-.144,1.015,.103),Z,.049,.009,16)
    with local((a["u"],0,0)):
        group("Shop")
        box("pine",(0,2.859,.033),(1.731,.412,.17),.006)
        lettering("cream","OPEN",(0,2.859,.126),.806,.169)
        stock("cast",(0,3.227,.438),(1.846,.109,.94),.006,rx(.104),"metal")
        for j in SIDES:
            rod("cast",(j*.796,3.181,.876),(j*.796,3.688,.064),.027,12)
        lathe("opal",(0,2.924,.584),Y,[(0,.063),(.066,.124),(.159,.131),(.238,.076),(.268,.042)],16)


def build(p):
    s=p["hand"]
    w,d=p["width"]/2,p["depth"]
    deep=p["foot"]
    group("Grade")
    stock("umber_stone",(0,-deep/2,-d/2),(2*w,deep,d),collision="concrete")
    for r in p["walls"]:
        masonry(p,r)
    group("Deck")
    stock("tile",(0,-.019,-d/2),(w*2-.221,.042,d-.215),.002)
    for f in p["floors"]:
        h=f["y"]+f["height"]
        stock("wood",(0,h-.15,-d/2),(2*w-.261,.30,d-.259),collision="wood")
    porch(p)
    flat_roof(p)
    l,b,r,t=p["stairs"][0]["rect"]
    z=(b+t)/2
    datum=h+.015*(d+z)
    group("Roof")
    box("granite",((l+r)/2,datum+.155,z),(2.047,.266,2.723),.008)
    skylight(dict(skylight=dict(x=(l+r)/2,z=z,width=1.914,depth=2.473)),datum+.032)
    cornice(w*2,h)
    with local((s*w,0,-d/2),ry(s*pi/2)):
        cornice(d,h)
        u=s*(d/2+p["cross"]*.5)
        size=-p["cross"]-.341
        box("pine",(u,4.082,.085),(size,.794,.195),.007)
        title={"orchard":"FRESH   PRODUCE","meal":"MILL   SUPPLIES","dairy":"CREAMERY"}[p["trade"]]
        lettering("cream",title,(u,4.074,.188),size*.816,.373,"Serif",.006)
    group("Shop")
    box("pine",(0,4.083,.096),(w*2+.065,.782,.218),.007)
    for j in SIDES:
        box("gilt",(0,4.082+j*.314,.214),(w*2-.267,.021,.032),.002)
    lettering("cream",p["title"].upper(),(0,4.077,.211),w*1.645,.447,"Serif",.009)
    for o in p["openings"]:
        if o["kind"]=="shopfront":
            face=o["wall"]
            with local((0,0,0) if face=="front" else (s*w,0,-d/2),ry(ANGLES[face])):
                if p["trade"]=="meal":
                    iron_shade(o["u"],o["width"]+.322)
                else:
                    canopy(o["u"],o["width"]+.322,.71,.997)
    if p["trade"]=="meal":
        weigh(p)
    # A single fluted cast return at the meeting of the two shop entablatures.
    with local((s*(w-.064),0,.088)):
        group("Shop")
        lathe("cast",(0,0,0),Y,[(0,.188),(.186,.188),(.241,.147),(.526,.136),(.594,.106),
              (3.441,.104),(3.523,.159),(3.558,.127),(3.619,.187),(3.702,.192)],20)
        for j in range(14):
            a=j*pi/7
            x,z=.106*cos(a),.106*sin(a)
            rod("pine",(x,.583,z),(x,3.498,z),.013,8)
        for y in (.395,.533,3.51,3.599):
            ring("gilt",(0,y,0),Y,.14,.012,20)
    till_print(p,p["title"].upper().split()[0])
