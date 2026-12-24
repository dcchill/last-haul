"""Optional fittings of the narrow pharmacy stair and the outfitter's loft.

The common lunch stair keeps the original pitch, string, rail and collider.
Only the two Main Street tenants have these additional fittings.
"""
from math import cos, pi, sin, tau
from city_build import f, SIDES, Y, Z, bend, box, group, lathe, lettering, local, part, ring, rod, rx, ry, rz


def flight(plan):
    from lunch_build import stair
    stairs=dict(plan,stairs=plan["stairs"][:1],floors=plan["floors"][:2])
    stair(stairs)
    left,end,right,front=stairs["stairs"][0]["rect"]
    rise=stairs["floors"][1]["y"]
    # Frosted opal diffusers. The rolled fitter covers the bottom edge.
    group("Lighting")
    for i in range(3):
        y,z = 2.37+i*rise*.36,front-.594-(front-end)*.3635*i
        with local((left+.012,y,z),ry(pi/2)):
            lathe("opal",(0,.021,.244),Y,[(.018,.093),(.041,.103),(.071,.109),(.099,.111),
                  (.125,.108),(.152,.102),(.173,.094),(.191,.082),(.206,.068),(.219,.049),
                  (.226,.029),(.229,.007)],32)
            lathe("cast",(0,0,.244),Y,[(.006,.022),(.016,.046),(.023,.069),
                  (.038,.094),(.046,.099),(.055,.102)],28)
            ring("gilt",(0,.054,.244),Y,.102,.004,28)
    # Pressed finials and brass ferrules at the landing, sized over the old acorns.
    group("Stairs")
    for x in (left+.101,right-.101):
        with local((x,rise+1.066,end-.086)):
            lathe("walnut",(0,0,0),Y,[(.05,.048),(.063,.058),(.079,.065),(.101,.069),
                  (.121,.068),(.138,.063),(.154,.055),(.17,.044),(.182,.028),(.19,.011)],32)
            ring("gilt",(0,.055,0),Y,.061,.005,28)
            ring("gilt",(0,.034,0),Y,.081,.004,32)
            lathe("gilt",(0,.179,0),Y,[(0,.034),(.007,.031),(.012,.023),(.014,.01)],24)


def wash_stand(_):
    from lunch_furnish_build import basin
    basin(0)
    # Cover the perimeter of each silvered backing plate with a stepped edge,
    # retain it on brass clips and bed a thin sheet of glass against the steel.
    for x in (-.369,.369):
        with local((x,1.571,-.219)):
            group("Porcelain")
            for s in SIDES:
                box("steel",(0,.404*s,0),(.639,.022,.026),.004)
                box("steel",(.311*s,0,0),(.021,.794,.026),.004)
                for t in SIDES:
                    box("gilt",(.282*s,.399*t,.014),(.043,.054,.013),.003)
                    rod("cast",(.282*s,.41*t,.02),(.282*s,.41*t,.025),.005,8)
            group("Glazing")
            part("glass",[(-.308,-.4,0),(.308,-.4,0),(.308,.4,0),(-.308,.4,0)],[(0,1,2,3)])
    group("Porcelain")


def print_ink(key, word, center, width, height, face, lift):
    """Retain only the printed face of each glyph, with no extruded back or sides."""
    lettering(key,word,center,width,height,face,lift)
    material,verts,faces,uv=f.groups[f.current].pop()
    front=max(v.z for v in verts)
    selected=[i for i,poly in enumerate(faces) if all(verts[j].z>=front-.00001 for j in poly)]
    if not selected:
        raise ValueError("missing printed face "+word)
    used=sorted({v for i in selected for v in faces[i]})
    mapping={v:i for i,v in enumerate(used)}
    part(material,[verts[v] for v in used],
         [[mapping[v] for v in faces[i]] for i in selected],[uv[i] for i in selected])


def ticket(name, subject, code, ink="pine"):
    """Duplicate book leaf on a metal bulldog clip, local normal +Z."""
    box("walnut",(0,0,.01),(.246,.358,.021),.006)
    box("mat",(0,-.009,.023),(.218,.304,.004),.001,rz(.038))
    box("cream",(0,-.012,.027),(.216,.31,.004),.001)
    box("steel",(0,.145,.029),(.117,.035,.011),.003)
    bend("cast",[(-.034,.15,.035),(-.028,.186,.034),(.028,.186,.034),(.034,.15,.035)],.005,.012,8)
    box(ink,(0,.092,.031),(.192,.049,.003))
    print_ink("cream",name,(0,.092,.033),.162,.028,"Serif",.001)
    print_ink("cast",subject,(0,.043,.03),.167,.017,"Sans",.001)
    for i in range(5):
        y=.019-.026*i
        box("pine",(0,y,.03),(.184,.0014,.001))
        if i<4:
            box("cast",(-.041,y-.012,.03),(.073+.016*sin(4*i),.004,.001),0,rz(.018*i))
            box(ink,(.054,y-.012,.03),(.005,.016,.001),0,rz(-.4+i*.03))
    print_ink(ink,code,(.027,-.129,.03),.114,.016,"Sans",.001)
    for j in range(5):
        box("cast",(-.084+.007*j,-.128,.03),(.002 if j%2 else .004,.018,.001))


def register(p,label,job,code,ink="pine"):
    """Local service dockets over the paper in main_street/point_of_sale.

    The roll and the three 2 mm sheets are part of market.register(). Cover
    the inherited form down to the barcode. Keep the original linen margin.
    """
    till,=[f for f in p["fixtures"] if f["id"]=="till"]
    (_,x,y,z,a),=[s for s in till["stock"] if s[0]=="main_street/point_of_sale"]
    group("Interiors")

    def slip(w,h,full):
        box("cream",(0,h*.075,.0002),(w*1.005,h*.856,.00051),0)
        if not full:
            return
        box(ink,(0,h*.398,.00053),(.967*w,h*.175,.00021),0)
        print_ink("cream",label,(0,h*.398,.00071),w*.82,h*.117,"Sans",.00014)
        print_ink("cast",job,(0,h*.211,.00052),w*.83,h*.079,"Sans",.00014)
        print_ink(ink,code,(w*.137,-h*.23,.00052),w*.53,h*.094,"Sans",.00014)
        for i in range(4):
            v=h*(.113-i*.077)
            box("cast",(-.183*w,v,.00054),((.32+.127*cos(i*3.72))*w,.021*h,.00016),0)
            box(ink,(.316*w,v,.00054),((.104+.059*sin(i*2))*w,.021*h,.00016),0)
            box(ink,(-.42*w,v,.00054),(.018*w,.053*h,.00016),0,rz(-.21-i*.104))

    with local(till["at"],ry(till["yaw"]*pi/180)),local((x,y,z),ry(a*pi/180)):
        with local((-.1554,1.18,1.774),ry(-pi/2)):
            slip(.073,.065,True)
        for j,turn in enumerate((.182,-.179,.066)):
            with local((-.19,.9873+j*.002,.491),ry(turn-pi/2)@rx(-pi/2)):
                slip(.211,.279,j==2)


def paperwork(p):
    group("Interiors")
    if p["id"]=="main_1793":
        register(p,"ROWAN","REFILL   ORDER","RX   186")
        rear=-p["depth"]+.30
        stock=next(r["rect"] for r in p["rooms"] if r["id"]=="reserve")
        with local((stock[2]-.012,1.544,stock[3]-3.645),ry(-pi/2)):
            ticket("ROWAN","COLD  STORAGE","RX  186")
        with local((2.388,5.328,rear+2.244),ry(-pi/2)):
            ticket("ROWAN","ACCOUNTS","APR  17","wine")
        return
    if p["id"]!="main_1821":
        raise ValueError("unknown tenant for service tickets")
    register(p,"ASHBY","BOAT   HIRE","SLIP   23","wine")
    with local((4.29,1.537,-4.192),ry(-pi/2)):
        ticket("ASHBY","BOAT  HIRE","SLIP   23")
    with local((1.208,1.751,-8.22),ry(pi)):
        ticket("ASHBY","RETURNS","BOAT  14","wine")
    with local((.90,5.328,-10.73),ry(pi/2)):
        ticket("ASHBY","DEPOSITS","MAY   3")
    # Spare hardware against the cork, returned reel diagram over the chest.
    with local((-2.66,5.657,-5.27),ry(pi/2)):
        cork("ASHBY    /    REPAIRS",[
            ("174","ROD  TIP","THU  2"),("175","GUIDES","FRI  3"),("176","GRIP","FRI  3")],reel=True)


def cork(title,cards,*,reel=False):
    """Front faces local +Z. Four job cards, or three plus a reel diagram."""
    if len(cards)!=(3 if reel else 4):
        raise ValueError("wrong number of job cards on "+title)
    box("mat",(0,0,.021),(1.462,.937,.043),.005)
    for s in SIDES:
        box("walnut",(0,s*.451,.038),(1.473,.044,.051),.004)
        box("walnut",(s*.713,0,.038),(.042,.861,.051),.004)
    box("pine",(0,.331,.046),(1.311,.141,.017),.003)
    print_ink("cream",title,(0,.331,.055),1.043,.078,"Sans",.002)
    for j,(tag,name,due) in enumerate(cards):
        x=-.52+.283*j if reel else -.4815+.321*j
        with local((x,-.074+.054*sin(j*4),.044),rz(.047*cos(j*2))):
            ticket(tag,name,due,"wine" if j==1 else "pine")
    if reel:
        with local((.416,-.071,.045),rz(-.028)):
            box("cream",(0,0,0),(.472,.523,.004))
            print_ink("wine","SPOOL   4",(0,.188,.003),.308,.042,"Sans",.001)
            for r in (.021,.127,.138,.169):
                ring("pine",(0,-.036,.004),Z,r,.002,36)
            for j in range(9):
                a=j*tau/9
                ring("cast",(.094*cos(a),.094*sin(a)-.036,.004),Z,.021,.002,12)
            for s in SIDES:
                rod("gilt",(s*.196,.212,0),(s*.196,.212,.013),.011,10)


def parts_case(captions):
    """Fitted parts drawers in the footprint of the old provision cupboard.

    Orient the case as a fixture. The matching wood collider is baked here.
    """
    from city_build import solid
    if len(captions)!=4:
        raise ValueError("four label holders required")
    group("Interiors")
    solid("wood",(0,1.047,.011),(2.645,2.094,.51))
    box("pine",(0,1.023,-.216),(2.614,2.016,.056),.005)
    for s in SIDES:
        box("walnut",(s*1.287,1.033,.004),(.052,2.033,.478),.005)
        box("pine",(s*.924,.761,.211),(.597,1.257,.045),.004)
        box("walnut",(s*.924,.794,.232),(.497,1.064,.019),.004)
        box("mat",(s*.924,.794,.246),(.453,1.024,.013),.003)
        for j in range(10):
            y=.351+.098*j
            box("walnut",(s*.924,y,.248),(.451,.096,.025),.002)
            box("gilt",(s*.875,y,.259),(.148,.041,.006),.002)
            box("linen",(s*.875,y,.263),(.123,.029,.002))
            rod("gilt",(s*1.103,y,.259),(s*1.103,y,.274),.015,12)
    for y,h,key in ((.071,.142,"walnut"),(1.424,.046,"walnut"),(1.738,.038,"pine"),
                    (2.064,.058,"walnut")):
        box(key,(0,y,.006),(2.644,h,.483),.004)
        box("gilt",(0,y,.249),(2.592,.01,.012),.002)
    for i,label in enumerate(captions):
        y=.294+i*.316
        box("walnut",(0,y,.004),(1.214,.309,.435),.005)
        box("pine",(0,y,.225),(1.114,.217,.029),.004)
        box("gilt",(0,y,.243),(.361,.127,.013),.003)
        box("cream",(0,y,.252),(.33,.092,.007),.001)
        print_ink("cast",label,(0,y,.256),.261,.046,"Sans",.001)
        for s in SIDES:
            bend("gilt",[(s*.304,y,.231),(s*.304,y,.264),(s*.456,y,.264),
                         (s*.456,y,.231)],.011,.018,8)
    for i in (-3,-2,-1,0,2,3):
        with local((i*.338,1.447,.02),ry(.043*cos(i))):
            box("umber",(0,.097,0),(.309,.194,.378),.004)
            box("wine" if i%3 else "pine",(0,.184,0),(.318,.046,.386),.005)
            box("gilt",(0,.091,.191),(.174,.058,.008),.002)
            box("cream",(0,.091,.196),(.145,.044,.004))
            print_ink("cast",str(165+i),(0,.091,.199),.081,.031,"Sans",.001)
