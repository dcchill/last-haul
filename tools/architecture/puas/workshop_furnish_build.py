"""Permanent shop furniture for Franklin Coil, in the fronts and floor frames of the plan."""
from math import cos, pi, radians, sin, tau

from city_build import (SIDES, X, Y, Z, V, beam, bend, box, group, lathe, lettering, local,
                        ring, rod, rx, ry, rz, solid)


def print_face(ink, text, pos, width, height):
    lettering(ink, text, pos, width, height, "Sans", .0012)


def job_card(at, angle):
    # Bent brass clip, removable work ticket, test marks and ruled sign-off rows.
    with local(at, ry(angle) @ rx(-pi/2)):
        box("walnut", (0,0,.005), (.234,.315,.01), .003)
        box("plaster", (0,0,.011), (.212,.286,.003), .001)
        box("steel", (0,.146,.016), (.107,.031,.009), .002)
        box("wine", (0,.097,.013), (.189,.037,.002), .0005)
        print_face("cream","REPAIR  67", (0,.097,.0144), .163,.019)
        print_face("cast","JUNIPER", (-.02,.051,.0136), .116,.015)
        for i in range(6):
            y = .033-.028*i
            box("pine", (0,y,.013), (.18,.0015,.001), .0002)
            if i < 4:
                box("cast", (-.054,y-.014,.013), (.063-.004*i,.004,.001), .0002, rz(.018*i))
                box("wine", (.062,y-.01,.013), (.004,.017,.001), .0002, rz(-.59))


def desk(sign="SERVICE", trim="pine"):
    group("Dispatch")
    # Panelled oak service counter. Metal toe and customer edge take the wear.
    for s in SIDES:
        box("walnut",(s*1.139,.48,0),(.094,.948,.797),.008)
        for t in SIDES:
            box("cast",(s*1.132,.041,.337*t),(.114,.082,.132),.004)
        box("wood",(0,.126,s*.367),(2.237,.151,.068),.006)
        box("walnut",(0,.856,s*.367),(2.241,.148,.068),.006)
        box("wood",(0,.477,s*.344),(2.208,.619,.041),.004)
        for x in (-.386,.386):
            box("walnut",(x,.488,s*.375),(.087,.59,.067),.005)
        for i in range(3):
            x = (i-1)*.737
            box("umber",(x,.491,.371*s),(.643,.541,.028),.004)
            box("walnut",(x,.491,.389*s),(.606,.5,.029),.006)
        box("gilt",(0,.131,s*.412),(2.222,.108,.019),.002)
        for i in range(9):
            rod("steel",((i-4)*.262,.127,.414*s),((i-4)*.262,.127,.426*s),.008,7)
    box(trim,(0,.928,0),(2.425,.081,.868),.006)
    box("walnut",(0,.996,0),(2.45,.078,.92),.009)
    box("gilt",(0,.988,.46),(2.438,.039,.012),.002)
    box(trim,(0,.514,.411),(.617,.226,.019),.005)
    print_face("cream",sign, (0,.522,.422), .482,.061)
    for s in SIDES:
        rod("gilt",(.276*s,.516,.42),(.276*s,.516,.425),.01,12)
    # Wired terminal with a deep rear case, louvres, pointer and curled cable.
    x = -.218
    box("cast",(x,1.054,-.159),(.29,.038,.278),.01)
    box("cast",(x,1.192,-.206),(.096,.261,.073),.009,rx(-.075))
    box("soot",(x,1.354,-.156),(.427,.309,.18),.023)
    box("pine",(x,1.366,-.072),(.586,.399,.106),.016)
    box("soot",(x,1.366,-.018),(.531,.343,.013),.004)
    box("soot",(x,1.366,-.01),(.506,.319,.006),.002)
    box("gilt",(x,1.464,-.006),(.427,.003,.002),.0004)
    print_face("opal","FIELD OS", (x-.103,1.418,-.005),.206,.039)
    print_face("opal","PLANS", (x-.132,1.302,-.005),.139,.027)
    box("ochre",(x+.166,1.308,-.005),(.046,.022,.003),.001)
    box("opal",(x+.166,1.308,-.003),(.029,.005,.001),.0004)
    for i in range(4):
        box("ochre",(x+.125+.021*i,1.382+.009*i,-.005),(.013,.015+.018*i,.002),.0005)
    rod("opal",(x+.233,1.182,-.022),(x+.233,1.182,-.016),.003)
    for i in range(14):
        box("cast",(x+(i-6.5)*.021,1.421,-.247),(.008,.115,.005),.001)
    box("cast",(x,1.049,.215),(.458,.027,.166),.006)
    for j in range(5):
        for i in range(14):
            if j == 4 and 3 < i < 9:
                continue
            join = j == 4 and i == 3
            box("cream" if i<12 else "steel",(x+(i-6.5+(2.5 if join else 0))*.031,1.067,.16+.028*j),
                (.182 if join else .028,.012,.025),.002)
    box("pine",(.159,1.056,.236),(.069,.042,.112),.017)
    for i in (-.175,.158):
        bend("soot",[(i,1.052,.181),(i+.011,1.043,.113),(.125,1.042,.072),(.153,1.042,-.198),
                     (.113,1.089,-.239),(-.077,1.225,-.246)],.004,.04,8)
    solid("metal",(x,1.295,-.115),(.587,.517,.241))
    if sign != "SERVICE":
        return
    job_card((.78,1.035,.167),-.131)
    # Shipping tubes, brass grommet and loose pencils.
    lathe("pine",(-.863,1.035,-.16),Y,[(0,.06),(.003,.063),(.123,.057),(.123,.052),(.009,.054)],24)
    for i in range(6):
        a = tau*i/6
        rod("ochre" if i%2 else "wine",(-.863,1.053,-.16),
            (-.863+.053*sin(a),1.254+.012*cos(i*7),-.16+.053*cos(a)),.0045,6)
    for i in range(2):
        z = -.227+.123*i
        rod("linen",(.524,1.093,z),(1.12-i*.14,1.093,z),.058,24)
        ring("wine",(.673,1.093,z),X,.059,.004)


def rotor():
    # Disassembled alternator armature across two bearing stands. Radial slot shoes
    # retain the windings, which fold around both ends of the lamination stack.
    o = V((-.216,1.249,.024))
    for s in SIDES:
        x = o.x+.545*s
        box("pine",(x,.948,o.z),(.225,.076,.411),.008)
        for t in SIDES:
            beam("pine",(x,.97,o.z+t*.134),(x,1.244,o.z+t*.031),.073,.085,.005)
            rod("steel",(x,.975,o.z+t*.165),(x,1.004,o.z+t*.165),.015,6)
        lathe("cast",(x,o.y,o.z),X,[(-.063,.066),(-.055,.083),(.055,.083),(.063,.066)],32)
        ring("steel",(x+.063*s,o.y,o.z),X,.054,.009)
        # Bolted bearing cap, split line and grease nipple.
        for t in SIDES:
            for y in (1.237,1.261):
                box("pine",(x,y,o.z+.086*t),(.107,.021,.061),.003)
            rod("steel",(x,1.223,o.z+.097*t),(x,1.276,o.z+.097*t),.011,12)
            rod("gilt",(x,1.271,o.z+.097*t),(x,1.283,o.z+.097*t),.017,6)
        lathe("steel",(x,o.y+.078,o.z),Y,[(0,.017),(.012,.014),(.016,.008),(.023,.011)],12)
    lathe("steel",o,X,[(-.76,.028),(-.751,.035),(-.44,.035),(-.436,.042),(.468,.042),
                        (.475,.035),(.736,.035),(.741,.031)],32)
    lathe("cast",o,X,[(-.307,.104),(-.299,.143),(.299,.143),(.307,.104)],36)
    for i in range(18):
        a = tau*i/18
        with local(o,rx(a)):
            box("steel",(0,.143,0),(.596,.034,.021),.003)
            for side in SIDES:
                bend("gilt" if i%3 else "ochre",
                     [(0,.143,.019),(.304*side,.143,.019),(.356*side,.117,.024),
                      (.376*side,.097,.053),(.358*side,.085,.093),(.309*side,.115,.104)],.012,.026,8)
    for i in range(10):
        ring("steel",o+X*(i-4.5)*.058,X,.161,.0037,36)
    for dx in (.435, .487):
        lathe("gilt",o+dx*X,X,[(-.018,.072),(-.014,.076),(.014,.076),(.018,.072)],28)
    for s in SIDES:
        ring("linen",o+X*.34*s,X,.134,.007,36)
        ring("cast",o+X*.678*s,X,.036,.003,28)
        ring("cast",o+X*.695*s,X,.036,.003,28)
    box("cast",(o.x+.708,o.y+.034,o.z),(.066,.004,.012),.001)
    # Braided insulating sleeve tied around the cable tail.
    bend("wine",[(.082,1.32,.157),(.136,1.35,.183),(.186,1.296,.222),
                 (.195,1.037,.256),(.226,.933,.311),(.271,.92,.361)],.008,.039,10)
    rod("gilt",(.265,.92,.353),(.287,.92,.373),.009,12)
    ring("gilt",(.298,.92,.38),Y,.014,.004,16)


def winder():
    group("Winding")
    for s in SIDES:
        for t in SIDES:
            x,z = 1.219*s,.401*t
            box("pine",(x,.432,z),(.092,.814,.092),.004)
            box("cast",(x,.029,z),(.148,.058,.122),.005)
            beam("pine",(x,.377,z),(.963*s,.797,z),.044,.049)
            rod("steel",(x,.749,z),(x,.749,z+.052*t),.016,6)
        box("pine",(1.219*s,.166,0),(.073,.107,.808),.004)
    box("cast",(0,.146,-.316),(2.441,.142,.054),.004)
    box("pine",(0,.802,0),(2.711,.073,1.011),.005)
    for j in range(6):
        box("wood",(0,.874,(j-2.5)*.18),(2.78,.072,.179),.003)
    box("steel",(0,.874,.535),(2.766,.061,.014),.002)
    # The upper pull is the service search. Worn label holders are offset to its right.
    box("cast",(-.805,.519,.069),(.661,.502,.819),.008)
    for i in range(3):
        y = .359+.162*i
        box("pine",(-.805,y,.477),(.637,.152,.044),.005)
        bend("steel",[(-.925,y+.033,.49),(-.925,y+.033,.548),(-.685,y+.033,.548),(-.685,y+.033,.49)],
             .01,.021)
        box("gilt",(-.578,y+.006,.503),(.124,.061,.011),.002)
        box("linen",(-.578,y+.006,.51),(.108,.047,.004),.001)
        print_face("cast",("LUGS","SEALS","BRUSH")[i],(-.578,y+.006,.513),.082,.017)
    rotor()
    solid("metal",(-.216,1.149,.024),(1.51,.48,.41))
    # Rolled steel catch pan, paired reels of magnet wire and the rejected bearing.
    with local((-.042,.91,.312),ry(.073)):
        box("steel",(0,.005,0),(.422,.01,.246),.004)
        for s in SIDES:
            box("steel",(s*.208,.021,0),(.009,.041,.247),.002)
            box("steel",(0,.021,s*.12),(.416,.041,.008),.002)
        for j in range(5):
            x,z = -.153+j*.072,.039*cos(4*j)
            ring("gilt",(x,.016,z),Y,.023,.006,16)
            lathe("cast",(x,.021,z),Y,[(0,.014),(.014,.014),(.014,.007),(0,.007)],6,False)
        for j in range(3):
            v=-.092+.066*j
            rod("cast",(v-.019,.016,.081),(v+.019,.016,.081),.006,12)
            rod("steel",(v+.018,.016,.081),(v+.028,.016,.081),.01,6)
    for dx, z, r in ((.821,-.204,.145),(1.151,.034,.118)):
        lathe("walnut",(dx,.91,z),Y,[(0,r),(.022,r),(.022,.055),(.232,.055),(.232,r),(.252,r)],32)
        rod("ochre",(dx,.932,z),(dx,1.141,z),r*.84,32)
        for j in range(12):
            ring("gilt" if j%4 else "ochre",(dx,.94+j*.017,z),Y,r*.84,.0037,28)
        ring("cast",(dx,1.162,z),Y,.033,.004)
    bend("ochre",[(.819,1.017,-.083),(.681,.967,.094),(.753,.913,.189),(.965,.913,.289),
                  (1.168,.913,.324)],.0028,.071)
    lathe("steel",(.478,.91,.342),Y,[(0,.072),(.028,.072),(.031,.069),(.031,.057),(0,.057)],36,False)
    ring("cast",(.478,.927,.342),Y,.044,.014,32)
    job_card((-1.162,.91,.231),.079)
    for j in range(4):
        x = -.763+.084*j
        z = .435-j*.012
        rod("steel",(x,.918,.266),(x,.923,z),.008,12)
        rod("steel",(x,.923,z),(x,.923,z+.014),.014,6)
        ring("cast",(x,.923,z-.008),Z,.012,.002,16)
    for i in range(17):
        x = -.513+.103*cos(13*i)+.026*sin(4*i)
        z = .454+.04*sin(.76*i)
        beam("umber",(x,.9102,z),(x+.013+.02*cos(2*i),.9102,z+.016*sin(i)),.0017,.0006,0)
    box("pine",(0,.992,-.495),(2.716,.216,.043),.004)
    box("cast",(.211,1.014,-.454),(.527,.124,.071),.008)
    for i in range(4):
        x = .046+.11*i
        rod("cream",(x,1.014,-.423),(x,1.014,-.408),.044,16)
        for s in SIDES:
            box("cast",(x+.013*s,1.014,-.407),(.007,.021,.006),.001)
    # Hinged enamel bench lamp with a lead running behind the bench.
    x = -1.194
    lathe("pine",(x,.91,-.282),Y,[(0,.12),(.035,.11),(.045,.061),(.058,.041)],28)
    for t in SIDES:
        beam("cast",(x,.961,-.282+.021*t),(x-.048,1.515,-.302+.021*t),.019,.013,.002)
        beam("pine",(x-.048,1.515,-.302+.021*t),(-.793,1.718,-.167+.021*t),.019,.013,.002)
    rod("steel",(x-.048,1.515,-.348),(x-.048,1.515,-.256),.022)
    with local((-.793,1.718,-.167),rz(.241)@rx(-.15)):
        lathe("pine",(0,0,0),Y,[(-.186,.141),(-.178,.143),(-.12,.127),(-.064,.081),
                               (-.055,.047),(.016,.041),(.027,.032)],32)
        rod("opal",(0,-.197,0),(0,-.184,0),.122,28)
    bend("soot",[(x,.941,-.349),(-1.147,1.128,-.491),(-1.051,1.113,-.572),
                 (-.582,.528,-.631),(.448,.624,-.588),(.691,.961,-.52)],.008,.111)


def cabinets(p):
    from trade_interiors import parts_case
    for item in p["casework"]:
        with local(item["at"],ry(radians(item["yaw"]))):
            parts_case(item["labels"])


def joinery(p):
    cabinets(p)
    recipes = {"joinery/winding_bench": winder, "joinery/service_desk": desk}
    for item in p["fixtures"]:
        if item["asset"].startswith("joinery/"):
            with local(item["at"],ry(radians(item["yaw"]))):
                if item["asset"]=="joinery/work_orders":
                    orders(item["room"]=="contracts")
                else:
                    recipes[item["asset"]]()


def orders(archive):
    group("Dispatch")
    box("mat",(0,0,.014),(1.592,.993,.029),.004)
    for s in SIDES:
        box("walnut",(0,.477*s,.029),(1.582,.047,.048),.005)
        box("walnut",(.774*s,0,.029),(.046,.908,.048),.005)
    box("pine",(0,.357,.033),(1.436,.125,.01),.003)
    print_face("cream","FRANKLIN  /  ACCOUNTS" if archive else "FRANKLIN  /  DISPATCH",
               (0,.358,.039),1.094,.062)
    # Two annotated winding diagrams with brass tags beside the job queue.
    with local((-.377,-.071,.032),rz(-.012 if archive else .017)):
        box("plaster",(0,0,0),(.633,.619,.003),.0006)
        print_face("wine","WINDING   3 PH", (0,.239,.003),.403,.033)
        for j in range(2):
            o=V((0,.072-j*.236,.004))
            for i in range(8):
                x=(i-3.5)*.067
                rod("pine",o+X*x-Y*.061,o+X*x+Y*.061,.004,6)
                for s in SIDES:
                    ring("cast",o+X*x+Y*.065*s,Z,.011,.0027,10)
            for i in range(4):
                x=(i-1.5)*.134
                wire="wine" if (i+j)%2 else "cast"
                bend(wire,[o+X*(x-.034)+Y*.065,o+X*(x-.034)+Y*.099,
                           o+X*(x+.034)+Y*.099,o+X*(x+.034)+Y*.065],.003,.012,6)
        for s in SIDES:
            rod("gilt",(.285*s,.282,0),(.285*s,.282,.017),.011)
    rows = ("LABOR", "HELD", "PARTS", "RENT") if archive else ("URGENT","JUNIPER","RETEST","PICK UP")
    for j,label in enumerate(rows):
        with local((.174+(j%2)*.334,.101-(j//2)*.341,.034),rz(.047*cos(9*j+int(archive)))):
            box("plaster",(0,0,0),(.262,.304,.005),.001)
            box("wine" if j==0 else "pine",(0,.089,.004),(.224,.073,.002),.0005)
            print_face("cream",label,(0,.09,.006),.172,.032)
            for i in range(5):
                y=.024-.032*i
                box("cast",(0,y,.004),(.222,.002,.001),.0004)
                box("pine",(-.051,y+.012,.004),(.082+.029*cos(i+j),.006,.001),.0004)
                if (i+j)%3:
                    box("wine",(.072,y+.013,.004),(.006,.021,.002),.0005,rz(-.973))
            rod("gilt",(0,.136,0),(0,.136,.014),.012)
