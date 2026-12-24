"""Dressmaker's work table, bolt case and domestic wash equipment."""
from math import cos,sin,pi,tau
from city_build import (SIDES,V,X,Y,Z,beam,bend,box,f,group,lathe,lettering,local,
                        ring,rod,rx,ry,rz,solid,stock)
from neighborhood_hall_furnish_build import pull
from trade_interiors import print_ink


def treadle():
    group("Tailoring")
    # Repaired work surface. The cast end frames share a through spindle.
    for i in range(4):
        box("walnut",(0,.813,(i-1.5)*.187),(1.721,.045,.186),.004)
    for s in SIDES:
        x=s*.613
        box("cast",(x,.121,0),(.068,.098,.724),.008)
        box("cast",(x,.771,0),(.07,.047,.698),.006)
        for t in SIDES:
            lathe("cast",(x,0,t*.282),Y,[(0,.066),(.008,.066),(.022,.049),(.104,.041)],16)
            beam("cast",(x,.132,.297*t),(x,.771,-.256*t),.042,.047,.006)
        ring("cast",(x,.412,0),X,.174,.012,28)
        ring("gilt",(x+.019,.412,0),X,.094,.007,22)
        rod("cast",(x-.046,.412,0),(x+.047,.412,0),.033,18)
    rod("cast",(-.657,.143,.146),(.659,.143,.146),.018,16)
    with local((0,.143,.146),rx(-.127)):
        box("cast",(0,.014,0),(.492,.038,.257),.008)
        for j in range(-7,8):
            box("steel",(j*.031,.034,0),(.008,.004,.234),.001)
    for y,wire in ((.4,.02),(.671,.028)):
        rod("cast",(-.613,y,-.21),(.613,y,-.21),wire,12)
    box("walnut",(-.592,.668,.085),(.398,.245,.544),.012)
    box("umber",(-.592,.656,.355),(.369,.191,.026),.005)
    pull(-.592,.65,.365)
    with local((-.113,.836,.006)):
        machine()
    # A tapered chalked pattern and shears lie clear of the hand wheel.
    with local((.517,.836,.036),ry(.11)):
        box("linen",(0,.005,0),(.379,.012,.592),.002)
        for i in range(8):
            box("mat",(-.125,.0118,-.23+i*.067),(.004,.001,.034),.0002)
        for s in SIDES:
            ring("gilt",(.039+s*.04,.023,.167),Y,.031,.008,22)
            beam("gilt",(.039+s*.039,.021,.147),(.039,.021,.058),.014,.012,.002)
            with local((.039,.023+s*.003,.062),ry(.116*s)):
                rod("steel",(0,0,0),(0,0,-.179),.012,8,.002)
        rod("cast",(.039,.008,.061),(.039,.035,.061),.011,14)
    for i,col in enumerate(("wine","linen","pine")):
        with local((-.741+.101*i,.834,-.207)):
            reel(col)
    # A dark measuring rule with rubbed upper edge is screwed to the front.
    box("ochre",(0,.811,.376),(1.594,.028,.012),.002)
    for j in range(101):
        high=.021 if j%10==0 else (.015 if j%5==0 else .008)
        box("cast",((j-50)*.015,.824-high*.5,.383),(.002,high,.002),.0002)
    for s in SIDES:
        rod("steel",(.778*s,.811,.377),(.778*s,.811,.387),.007,12)


def reel(col):
    lathe("walnut",(0,0,0),Y,[(0,.036),(.01,.037),(.014,.029),(.089,.029),(.094,.037),(.099,.037)],18)
    rod(col,(0,.012,0),(0,.091,0),.034,18)
    for j in range(5):
        ring(col,(0,.017+j*.016,0),Y,.033,.002,16)
    rod("soot",(0,.098,0),(0,.1,0),.009,12)


def machine():
    # Needle, presser foot and split throat plate. Cast neck converges into the bed.
    box("cast",(0,.024,0),(.686,.053,.303),.018)
    box("gilt",(0,.046,0),(.649,.013,.273),.006)
    box("cast",(0,.052,0),(.631,.008,.261),.004)
    box("steel",(-.201,.054,.024),(.146,.007,.163),.003)
    lathe("cast",(.181,.053,0),Y,[(0,.111),(.021,.101),(.032,.087),(.128,.066),(.255,.066),
          (.306,.073),(.323,.067),(.349,.046),(.355,.009)],26)
    lathe("cast",(-.21,.319,0),X,[(0,.064),(.1,.056),(.283,.064),(.414,.071),(.47,.068),(.481,.058)],24)
    lathe("cast",(-.21,.319,0),Y,[(-.123,.04),(-.116,.056),(-.051,.061),(.028,.064),(.059,.047),(.071,.019)],22)
    rod("steel",(-.219,.167,0),(-.219,.441,0),.011,12)
    rod("steel",(-.219,.063,0),(-.219,.167,0),.002,7)
    bend("steel",[(-.186,.21,.001),(-.186,.076,.001),(-.188,.064,.001),(-.212,.064,.021)],.006,.009)
    ring("gilt",(-.21,.273,.057),Z,.028,.006,18)
    rod("cast",(-.21,.273,.045),(-.21,.273,.086),.012,14)
    rod("steel",(.245,.319,0),(.372,.319,0),.024,16)
    for x in (.302,.342):
        ring("cast",(x,.319,0),X,.118,.017,34)
    for i in range(6):
        a=tau*i/6
        rod("cast",(.324,.319,0),(.324,.319+.119*sin(a),.119*cos(a)),.009,9)
    ring("gilt",(.355,.319,0),X,.118,.005,30)
    rod("steel",(.121,.379,0),(.121,.511,0),.005,10)
    with local((.121,.385,0)):
        reel("wine")
    f.sweep("wine",[(.121,.449,.035),(-.219,.437,.013),(-.211,.27,.084),(-.22,.074,.001)],.0018,5)
    box("gilt",(.184,.208,.064),(.077,.083,.011),.006)
    rod("pine",(.184,.211,.069),(.184,.211,.073),.026,12)
    for x in (-.143,.058):
        for s in SIDES:
            ring("gilt",(x,.32,0),X,.064+s*.003,.002,22)
    print_ink("gilt","BELLAMY",(-.042,.318,.064),.149,.021,"Serif",.001)
    solid("metal",(0,.217,0),(.722,.429,.301))


def bolts():
    group("Tailoring")
    for s in SIDES:
        box("walnut",(.817*s,.975,0),(.061,1.927,.616),.006)
        for t in SIDES:
            box("umber",(.776*s,.064,.273*t),(.099,.13,.095),.005)
    box("umber",(0,1.019,-.303),(1.61,1.796,.029))
    for j in range(4):
        base=.098+j*.604
        box("walnut",(0,base,0),(1.639,.052,.638),.004)
        box("umber",(0,base,.316),(1.679,.078,.021),.002)
        if j==3:
            continue
        for k in range(8):
            if (j,k) in ((1,4),(1,5),(0,2),(2,6)):
                continue
            x=(k-3.5)*.194
            m=("linen","mat","pine","wine","linen","mat","linen")[(j*3+k)%7]
            h=.499-.043*((2*k+j)%3)
            y=base+.026+h/2
            z=.129-.015*((k+2*j)%4)
            # Bolt ends folded over a chipboard core. The ticket wraps the middle.
            box("mat",(x,y,z-.034),(.141,h,.353),.019)
            for i in range(3):
                box(m,(x+(i-1)*.047,y,z),(.046,h-.021,.334-.007*i),.017)
            box("cream",(x,y,z),(.149,.078,.346),.004)
            box("pine",(x,y,z+.173),(.097,.052,.005),.002)
            for n in range(2):
                box("cream",(x,y+.014-n*.027,z+.176),(.071,.003,.001),.0002)
        box("gilt",(0,base,.334),(.402,.068,.016),.003)
        print_ink("cast",("LINING","CHECK","TWILL")[j],(0,base,.343),.327,.037,"Sans",.001)


def washstand():
    group("Laundry")
    box("pine",(0,.46,0),(1.361,.761,.636),.013)
    for s in SIDES:
        box("cream",(.337*s,.464,.326),(.656,.709,.04),.005)
        box("pine",(.337*s,.449,.345),(.594,.628,.014),.004)
        pull(.337*s,.593,.35)
        for t in SIDES:
            box("cast",(.608*s,.047,t*.267),(.083,.096,.094),.008)
    box("walnut",(0,.836,0),(1.395,.078,.708),.005)
    # Grooved washboard stands over the left side of the bench.
    with local((-.327,1.251,-.113),rx(-.248)):
        box("walnut",(0,.326,0),(.417,.105,.053),.004)
        for s in SIDES:
            box("walnut",(.201*s,0,0),(.047,.827,.07),.006)
        box("steel",(0,-.021,0),(.364,.514,.037),.004)
        for i in range(19):
            rod("steel",(-.186,-.264+i*.026,.017),(.186,-.264+i*.026,.017),.01,10)
        print_ink("cream","PEARL",(0,.33,.028),.312,.061,"Serif",.001)
    for i in range(3):
        with local((.318, .874+.085*i,.009),ry((i-1)*.071)):
            box("linen" if i%2 else "mat",(0,.044,0),(.475,.09,.481),.029,steps=4)
            box("linen",(0,.048,.236),(.406,.013,.019),.004)
            for s in SIDES:
                box("wine",(.18*s,.048,.247),(.023,.014,.006),.001)


def medicine():
    group("Porcelain")
    box("cream",(0,1.432,0),(.738,.756,.197),.012)
    box("cast",(0,1.432,.096),(.661,.663,.034),.011)
    box("pine",(0,1.432,.116),(.609,.623,.018),.006)
    for y in (1.154,1.692):
        box("steel",(-.331,y,.113),(.068,.094,.033),.003)
        rod("steel",(-.354,y-.046,.128),(-.354,y+.046,.128),.011)
    rod("gilt",(.219,1.432,.119),(.219,1.432,.173),.028,14)
    print_ink("cream","FIRST AID",(-.049,1.433,.126),.367,.058,"Sans",.001)
