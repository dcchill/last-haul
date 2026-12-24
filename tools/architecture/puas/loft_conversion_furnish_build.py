"""Joinery and plant for a Riverbend textile pattern tenant."""
from math import cos, sin, radians, pi, tau
from city_build import X,Y,Z,SIDES,beam,bend,box,group,lathe,lettering,local,ring,rod,rx,ry,rz,solid


def mark(value,pos,width,height,color="cream"):
    lettering(color,value,pos,width,height,"Sans",.001)


def bail(x,y,z):
    bend("steel",[(x-.112,y,z),(x-.112,y,z+.051),(x+.112,y,z+.051),(x+.112,y,z)],.009,.023,8)
    for s in SIDES:
        rod("cast",(x+.112*s,y,z-.01),(x+.112*s,y,z+.012),.024,10)


def shelving(i):
    group("Racks")
    # Steel angle uprights. Open compartments hold cloth and cutting patterns,
    # stored on cores to avoid creasing. Flat masters file in two drawers below.
    for s in SIDES:
        x=1.381*s
        for z in (-.425,.446):
            box("pine",(x,1.04,z),(.066,2.08,.066),.005)
            box("steel",(x,.013,z),(.087,.026,.091),.003)
            for j in range(6):
                box("cast",(x,.479+.249*j,z+.033),(.014,.039,.002))
        box("umber",(s*.672,.334,.022),(1.318,.465,.809),.011)
        box("walnut",(s*.672,.334,.444),(1.288,.434,.047),.009)
        bail(s*.631,.463,.463)
        box("gilt",(s*.923,.302,.468),(.194,.082,.008),.002)
        box("plaster",(s*.923,.302,.473),(.163,.055,.003),0)
        mark("FILE  %02d"%(i*2+int(s>0)),(s*.923,.302,.476),.12,.03,"cast")
        beam("steel",(x,.037,-.412),(-x,1.816,-.412),.047,.018)
    box("pine",(0,.081,.008),(2.798,.049,.922),.004)
    for j in range(4):
        y=.594+.492*j
        box("pine",(0,y,0),(2.86,.051,.947),.004)
        box("ochre",(0,y,.473),(2.803,.013,.009))
    for row in range(3):
        for col in range(6):
            k=i+7*row+3*col
            if k%7<2:
                continue
            x=-1.096+col*.437
            h=.15+.038*sin(k)
            y=.62+row*.492+h
            z=.392+.048*cos(k)
            mat=("mat","linen","awning")[(k+row+col//2)%3]
            lathe(mat,(x,y,z),Z,[(-.773,h),(-.009,h),(0,h-.01),(0,.049),(-.131,.049)],28)
            rod("soot",(x,y,z-.14),(x,y,z-.1),.049,16)
            lathe("terra",(x,y,z),Z,[(0,.064),(.007,.055),(.007,.049)],24,False)
            box("plaster",(x-.034,y+h-.042,z+.001),(.069,.029,.004),0)
            for j in range(3):
                box("cast",(x-.057+j*.016,y+h-.042,z+.003),(.003+.004*j,.018,.003),0)
    group("Proofing")


def vat(index):
    for i in range(6):
        x=(i%3-1)*.553
        z=(i//3-.5)*.527
        color=("wine","cast","pine","ochre")[(i+index)%4]
        h=.777+.124*cos(i)
        profile=[(0,.217),(.014,.237),(.052,.241),(.061,.234)]
        for j in (1,2):
            profile += [(h*j/3-.016,.232),(h*j/3,.246),(h*j/3+.016,.232)]
        profile += [(h-.032,.232),(h-.018,.24),(h,.234),(h,.192),(h-.012,.184)]
        lathe(color,(x,0,z),Y,profile,20)
        rod("steel",(x+.126,h-.013,z),(x+.126,h+.028,z),.035,8)
        box("plaster",(x,.367,z+.233),(.154,.162,.022),.004)
        box("cast",(x,.392,z+.246),(.133,.029,.004))
        for j in range(3):
            box("cast",(x-.018,.355-j*.019,z+.245),(.093-.016*j,.006,.004),0)
        rod("steel",(x,0,z),(x,.022,z),.237,20)


def drafting(i):
    for side in SIDES:
        for j in SIDES:
            x,z=1.529*side,.705*j
            box("walnut",(x,.463,z),(.097,.926,.104),.005)
            box("cast",(x,.041,z),(.108,.082,.116),.006)
            beam("walnut",(x,.462,z),(x-.447*side,.899,z),.064,.065,.003)
        box("umber",(1.533*side,.813,0),(.111,.182,1.459),.006)
        box("walnut",(0,.841,.707*side),(3.041,.109,.073),.006)
        box("cast",(0,.232,.706*side),(3.019,.062,.072),.006)
    box("wood",(0,.946,0),(3.459,.058,1.799),.008)
    # A marked stock rule and ivory lettering on the near edge.
    box("gilt",(0,.974,.857),(3.359,.006,.053),.002)
    for j in range(81):
        box("cast",((j-40)*.041,.978,.861),(.003,.002,.026 if j%5 else .044),0)
    with local((.037,.975,-.006),ry(sin(i)*.119)):
        box("plaster",(0,.003,0),(1.512,.006,1.107),.002)
        for a in range(13):
            box("pine",(0,.007,(a-6)*.08),(1.407,.001,.0018),0)
        for a in range(17):
            box("pine",((a-8)*.08,.007,0),(.0018,.001,.957),0)
        for s in SIDES:
            trace=[(.10*s,.012,-.425),(.519*s,.012,-.378),(.478*s,.012,-.136),
                   (.381*s,.012,.013),(.381*s,.012,.286),(.309*s,.012,.402),
                   (.087*s,.012,.362),(.131*s,.012,.079),(.047*s,.012,-.164),(.10*s,.012,-.425)]
            bend("wine" if i%2 else "cast",trace,.004,.057,5)
        rod("ochre",(.614,.017,-.049),(.673,.017,.308),.01,8)
        box("cast",(-.576,.014,-.23),(.051,.012,.58),.003,ry(-.217))
        with local((-.572,.009,.329),rx(-pi/2)):
            box("plaster",(0,0,.002),(.277,.184,.003),0)
            box("pine",(0,.056,.005),(.267,.052,.003),0)
            mark("RV   %02d"%(i+1),(0,.056,.008),.184,.031)
            for k in range(3):
                box("cast",(-.028,.017-.036*k,.005),(.179,.003,.002),0)
                box("wine",(.094,.015-.029*k,.005),(.049,.025,.003),0,rz(.261*k))
    for k in range(4):
        x=-1.476+k*.169
        h=1.045+.011*sin(k)
        for y,z in ((h,-.704),(h,.493)):
            ring("pine",(x,y,z),Z,h-.976,.007,24)
        lathe("linen" if k%2 else "plaster",(x,h,0),Z,
              [(-.65,.033),(-.744,.033),(-.744,h-.975),(.571,h-.975),(.571,.033),(.433,.033)],28,False)
        rod("umber",(x,h,.438),(x,h,.474),.033,12)
        rod("umber",(x,h,-.675),(x,h,-.641),.033,12)
    for k in range(5):
        box(("wood","mat","walnut","pine","wine")[k],(1.292,.995+.039*k,-.252),
            (.56,.039,.653),.004,ry(.102*k))
    lathe("terra",(1.33,.975,.412),Y,[(0,.089),(.133,.086),(.156,.096),(.156,.078),(.01,.069)],12)
    for j in range(5):
        rod("ochre" if j%2 else "pine",(1.33,1.007,.412),(1.33+.068*cos(j),1.222+.03*sin(j),.412+.066*sin(j)),.007,6)


def desk(_):
    box("cast",(0,.049,0),(3.097,.098,.853),.009)
    box("pine",(0,.511,0),(3.036,.841,.792),.011)
    for i in range(3):
        x=(i-1)*.843
        for j in range(3):
            y=.234+j*.255
            box("walnut",(x,y,.414),(.826,.246,.056),.005)
            box("umber",(x,y,.447),(.734,.184,.021),.003)
            bail(x,y,.456)
    box("wood",(0,.971,0),(3.274,.086,.949),.012)
    box("gilt",(0,.955,.474),(3.242,.028,.006),.002)
    # Data terminal, cabled keypad and a loose parcel manifest.
    x=-.543
    box("cast",(x,1.043,-.097),(.337,.058,.241),.012)
    box("steel",(x,1.205,-.129),(.097,.284,.079),.007)
    box("pine",(x,1.328,-.034),(.639,.391,.178),.014)
    box("soot",(x,1.328,.059),(.587,.333,.013),.006)
    mark("FIELD OS",(x-.021,1.381,.068),.346,.063,"opal")
    mark("LEASE  01",(x-.054,1.247,.068),.289,.031,"opal")
    for j in range(4):
        box("gilt",(x+.138+.021*j,1.251+.011*j,.068),(.012,.048+j*.021,.003),0)
    solid("metal",(x,1.271,-.034),(.639,.514,.178))
    bend("cast",[(x,1.032,.169),(x-.393,1.026,.097),(x-.406,1.026,-.226),(x,1.264,-.131)],.008)
    box("cast",(x,1.036,.23),(.447,.044,.173),.006)
    for i in range(11):
        for j in range(4):
            box("cream",(x+.037*(i-5),1.064,.171+.037*j),(.034,.014,.031),.002)
    for i in range(2):
        with local((.033+i*.324,1.014,.128-.082*i),ry(-.163+i*.362)@rx(-pi/2)):
            box("plaster",(0,0,.002),(.239,.337,.004),.001)
            box("pine",(0,.119,.005),(.214,.046,.002))
            mark("DISPATCH",(0,.119,.007),.169,.023)
            for j in range(7):
                box("cast",(0,.057-.029*j,.005),(.197,.002,.002))
                box("wine",(-.055,.067-.029*j,.005),(.042+.036*sin(j),.007,.002))
    lathe("steel",(.553,1.014,.231),Y,[(0,.057),(.151,.059),(.164,.073),(.168,.053),(.012,.048)],16)
    for j in range(4):
        rod("ochre",(.553,1.042,.23),(.553+.047*cos(j*2),1.274+.017*j,.23+.041*sin(j*2)),.006,6)


def press(_):
    for s in SIDES:
        x=1.142*s
        for z in (-.794,.794):
            box("cast",(x,.061,z),(.389,.122,.351),.012)
        # Floor casting with triangular webs at the bearing plinths.
        box("pine",(x,.112,0),(.287,.122,1.948),.012)
        for j in SIDES:
            beam("pine",(x,.139,.786*j),(x,.826,.281*j),.174,.15,.015)
            box("pine",(x,.84,.339*j),(.237,.252,.223),.009)
        box("pine",(x,.94,0),(.228,.132,1.992),.012)
        box("pine",(x,1.311,0),(.183,.864,.389),.016)
        box("cast",(x,1.642,0),(.294,.158,.516),.009)
        rod("steel",(x,1.62,-.207),(x,1.861,-.207),.042,12)
        ring("wine",(x,1.804,-.207),Y,.147,.016,20)
        for a in range(3):
            rod("cast",(x,1.804,-.207),(x+.15*cos(a*tau/3),1.804,-.207+.15*sin(a*tau/3)),.013)
    box("steel",(0,.984,0),(2.387,.054,2.201),.009)
    box("linen",(0,1.014,0),(1.784,.006,2.087))
    for i in range(4):
        x=(i-1.5)*.405
        for j in range(3):
            box("wine",(x,1.019,-.83+j*.241),(.181,.002,.16),.001,ry(.45))
    for h,r in ((.72,.198),(1.25,.228),(1.594,.102)):
        rod("steel",(-1.377,h,0),(1.353,h,0),.059)
        rod("soot" if h<1.5 else "wine",(-1.026,h,0),(1.026,h,0),r,28)
        for s in SIDES:
            lathe("cast",(s*1.235,h,0),X*s,[(0,.148),(.026,.149),(.044,.118),(.086,.105)],16)
            for j in range(8):
                a=j*tau/8
                rod("gilt",(s*1.252,h+.12*cos(a),.12*sin(a)),(s*1.28,h+.12*cos(a),.12*sin(a)),.012,6)
    ring("wine",(1.383,.738,0),X,.513,.034,32)
    for j in range(6):
        a=j*tau/6
        rod("cast",(1.383,.738,0),(1.383,.738+.511*cos(a),.511*sin(a)),.027)
    rod("walnut",(1.384,.738,.443),(1.576,.738,.443),.029)
    box("ochre",(0,1.693,.09),(2.432,.087,.204),.005)
    mark("KEEP CLEAR",(0,1.693,.194),.579,.052,"cast")


def joinery(p):
    from workshop_furnish_build import cabinets
    cabinets(p)
    group("Proofing")
    recipes=dict(press=press,warehouse_desk=desk,racking=shelving,drum=vat,pattern_table=drafting)
    for index,item in enumerate(p["fixtures"]):
        if item["asset"].startswith("joinery/"):
            with local(item["at"],ry(radians(item["yaw"]))):
                recipes[item["asset"].split("/")[-1]](index)
