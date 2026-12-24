"""Meeting room carpentry, posted records and relief desk. Nominal bearing surfaces in metres."""
from math import cos, pi, radians, sin
from city_build import (X, Y, Z, V, SIDES, beam, bend, box, group, lathe, lettering, local,
                        ring, rod, rx, ry, rz, solid)
from forms import bridge


def label(text,pos,width,height,ink="cream"):
    lettering(ink,text,pos,width,height,"Sans",.001)


def pull(x,y,z):
    bend("gilt",[(x-.077,y,z),(x-.077,y,z+.044),(x+.077,y,z+.044),(x+.077,y,z)],.007,.019,8)
    for s in SIDES:
        rod("gilt",(x+s*.076,y,z-.005),(x+s*.076,y,z+.009),.018,12)


def leg(x,z,h):
    lathe("walnut",(x,0,z),Y,[(0,.058),(.032,.064),(.079,.049),(.139,.039),
            (.181,.052),(.21,.045),(h-.184,.058),(h-.115,.069),(h,.068)],14)


def sheet(x,y,z,angle,marked,shift=False):
    with local((x,y,z),ry(angle)@rx(-pi/2)):
        box("plaster",(0,0,.002),(.22,.286,.004),.001)
        box("wine" if marked else "pine",(0,.107,.004),(.19,.027,.002),.0004)
        names = ("HOURS","PAY") if shift else ("INTAKE","CLAIM")
        label(names[int(marked)],(0,.107,.0055),.117,.014)
        for i in range(6):
            h=.069-.031*i
            box("cast",(-.011,h,.005),(.149,.002,.001),.0002)
            box("pine",(-.047,h+.009,.005),(.034+.021*cos(i),.006,.001),.0003)
            if marked and i<4:
                box("wine",(.062,h+.006,.006),(.005,.019,.001),.0002,rz(-.613))


def seat(_):
    for s in SIDES:
        x = .899*s
        for z in (-.199,.212):
            box("walnut",(x,.217,z),(.073,.431,.076),.005)
            box("cast",(x,.025,z),(.085,.05,.091),.004)
        beam("walnut",(x,.395,-.201),(x,.944,-.264),.061,.062,.005)
        box("walnut",(x,.631,.014),(.086,.061,.517),.009)
        lathe("walnut",(x,.42,.182),Y,[(0,.039),(.051,.043),(.122,.028),(.218,.042)],10)
    box("umber",(0,.345,-.16),(1.857,.119,.057),.005)
    for j in range(3):
        box("wood",(0,.433,-.128+.139*j),(1.936,.054,.137),.005)
    for j in range(3):
        box("walnut",(0,.581+.116*j,-.212-.014*j),(1.778,.112,.058),.006,rx(-.106))
    box("umber",(0,.918,-.262),(1.956,.085,.075),.011)
    for s in SIDES:
        for y,z in ((.636,.212),(.344,-.16)):
            rod("gilt",(.926*s,y,z),(.945*s,y,z),.012,8)


def roll_call():
    """Lacquered desk on a tube frame. The clerk advances four brass number wheels."""
    for s in SIDES:
        x = s*.307
        box("cast",(x,.033,0),(.107,.066,.539),.008)
        for z in (-.194,.194):
            rod("steel",(x,.056,z),(x,1.002,z),.027,16)
            ring("cast",(x,.068,z),Y,.032,.009,18)
            rod("gilt",(x,.067,z),(x,.084,z),.036,8)
        beam("pine",(x,.078,.194),(x,.977,-.194),.036,.042,.004)
        box("cast",(0,.924,s*.193),(.646,.064,.061),.004)
    box("pine",(0,.659,.193),(.647,.418,.071),.006)
    box("cast",(0,.621,.231),(.574,.239,.037),.009)
    label("NEXT   CREW",(0,.808,.231),.441,.054)
    rod("gilt",(-.298,.62,.251),(.298,.62,.251),.014)
    for i,digit in enumerate("0137"):
        x = (i-1.5)*.134
        box("walnut",(x,.625,.255),(.121,.183,.026),.006)
        label(digit,(x,.625,.271),.062,.113,"ochre")
        for s in SIDES:
            rod("gilt",(x+s*.04,.706,.248),(x+s*.04,.706,.276),.007,9)
    box("walnut",(0,.973,0),(.851,.062,.577),.009)
    box("pine",(0,1.008,0),(.801,.008,.511),.004)
    sheet(-.074,1.012,.054,pi-.089,True,True)
    rod("ochre",(.076,1.017,-.036),(.096,1.017,.128),.005,6)
    # Spring-loaded hand bell. The strike button sits above the spun brass skirt.
    lathe("cast",(.262,1.012,.071),Y,[(0,.077),(.014,.077),(.021,.049),(.059,.034)],24)
    lathe("gilt",(.262,1.012,.071),Y,[(.032,.072),(.048,.07),(.067,.06),(.081,.044),
            (.09,.022),(.092,.009),(.104,.009),(.11,.021),(.116,.021)],32)


def lectern(args):
    if args[0]=="SHIFT ROSTER":
        return roll_call()
    box("walnut",(0,.064,0),(.801,.128,.536),.015)
    box("umber",(0,.574,0),(.653,.934,.434),.012)
    box("walnut",(0,.581,.227),(.557,.783,.037),.005)
    ring("gilt",(0,.692,.251),Z,.137,.009,28)
    label("IV",(0,.692,.251),.092,.087,"gilt")
    for s in SIDES:
        lathe("walnut",(.316*s,.105,.211),Y,[(0,.051),(.055,.061),(.106,.042),(.832,.041),(.925,.06)],12)
    box("walnut",(0,1.066,0),(.764,.096,.49),.009)
    box("wood",(0,1.145,0),(.877,.055,.584),.009,rx(-.192))
    box("walnut",(0,1.122,-.272),(.813,.039,.032),.004)
    bend("cast",[(.262,1.154,.198),(.262,1.334,.198),(.16,1.449,-.016)],.009,.059)
    rod("soot",(.16,1.449,-.016),(.141,1.469,-.056),.024,12)


def council(args):
    shift = args[0]=="SHIFT ROSTER"
    for s in SIDES:
        for z in (-1.8,0,1.8):
            leg(.672*s,z,.721)
        box("walnut",(.664*s,.635,0),(.083,.123,3.901),.004)
        box("walnut",(0,.634,s*1.818),(1.368,.123,.077),.004)
    box("walnut",(0,.742,0),(1.591,.08,4.122),.017)
    box("mat" if shift else "pine",(0,.785,0),(.682,.006,3.981),.003)
    for side in SIDES:
        box("gilt",(.326*side,.789,0),(.006,.002,3.923),.0004)
        for i in range(4):
            z=1.474-i*.989
            if shift and i==2+side:
                continue
            sheet(side*.548,.782,z,-side*pi/2+.128*sin(i),i%2,shift)
            rod("ochre",(side*.479,.788,z+.164),(side*.654,.788,z+.18),.005,6)
        x,z=.161*side,.809*side
        lathe("steel",(x,.788,z),Y,[(0,.056),(.216,.055),(.231,.041),(.25,.046)],20)
        rod("cast",(x,1.035,z),(x,1.066,z),.044)
    for i in range(3):
        box("wine" if i==1 else "walnut",(0,.804+.035*i,0),(.441,.034,.327),.004,ry(i*.094))


def register(args):
    shift = args[0]=="SHIFT ROSTER"
    group("Register")
    box("walnut",(0,.424,0),(1.815,.84,.691),.009)
    for x in (-.59,0,.59):
        for j in range(3):
            y=.257+.238*j
            box("umber",(x,y,.359),(.574,.229,.039),.005)
            box("walnut",(x,y,.38),(.496,.184,.012),.003)
            pull(x,y+.022,.383)
    box("cast",(0,.064,0),(1.847,.107,.69),.005)
    box("wood",(0,.89,0),(1.92,.088,.779),.008)
    box("gilt",(0,.886,.389),(1.916,.04,.012),.002)
    # Requisition terminal on a pivoting desk cradle.
    box("cast",(.246,.966,-.054),(.318,.064,.233),.009)
    box("cast",(.246,1.103,-.061),(.141,.286,.071),.005)
    box("pine",(.246,1.257,.008),(.583,.367,.142),.013)
    box("soot",(.246,1.257,.081),(.527,.307,.014),.004)
    label("FIELD OS",(.201,1.3,.09),.316,.051,"opal")
    label("PLANS",(.159,1.204,.09),.227,.028,"opal")
    for i in range(4):
        box("ochre",(.409+.018*i,1.191+.011*i,.092),(.009,.017+.021*i,.004),.0009)
    box("cast",(.213,.948,.238),(.436,.025,.145),.005)
    for i in range(11):
        for j in range(4):
            box("cream" if i!=10 else "ochre",(.213+.037*(i-5),.965,.191+.032*j),(.033,.011,.027),.002)
    bend("soot",[(.213,.945,.178),(.492,.945,.09),(.573,.945,-.183),(.269,1.207,-.086)],.004)
    solid("metal",(.246,1.186,.008),(.583,.504,.141))
    sheet(-.354,.934,.192,.086,True,shift)
    sheet(-.639,.934,.114,-.195,False,shift)
    lathe("gilt",(-.251,.934,-.189),Y,[(0,.055),(.114,.053),(.114,.047),(.021,.046)])
    for i in range(5):
        rod("wine" if i%2 else "ochre",(-.253,.963,-.19),(-.252+.046*sin(i*4),1.152+.013*cos(i),-.19+.044*cos(i*4)),.005,6)
    group("HallJoinery")


def scarf(x, index):
    """Fold a wool strip across the lowest part of a brass hook."""
    sections = []
    def cross(angle, drop):
        # The curved return sits over the peg, not in front of its tip.
        # The two lengths flare and relax independently below that bearing.
        normal = V((cos(angle),sin(angle),0))
        flare = min(1.,drop/.27)
        center = V((x,1.599-drop,-.131)) + normal*(.020+.027*flare)
        center.z += flare*(.061+.022*cos(index+drop*7)+.028*cos(angle))
        strip = []
        for side in SIDES:
            for j in range(-6*side,7*side,side):
                t = j/6
                width = .026+.036*flare
                fold = (.003+.009*flare)*cos(t*6.5+index+.73*drop)
                p = center+normal*(side*.004+fold)+Z*(t*width)
                p.y += (1-flare)*abs(t)*.017+flare*.009*sin(t*4+index)
                strip.append(p)
        sections.append(strip)
    long,short = {1:(.946,.579),2:(.719,.821),6:(.899,.445)}[index]
    for j in range(15,0,-1):
        cross(pi,long*j/15)
    for j in range(13):
        cross(pi*(1-j/12),0)
    for j in range(1,16):
        cross(0,short*j/15)
    bridge("mat" if index!=2 else "linen",sections)


def apron(x,colour,drop):
    # A loop over the crook carries the bib. The hem hangs clear of the bench.
    bend(colour,[(x-.085,1.428,-.086),(x-.014,1.621,-.135),(x+.014,1.621,-.135),
                 (x+.085,1.428,-.086)],.008,.021,10)
    sections=[]
    for i in range(33):
        t = i/32
        half = .102+.093*min(1.,t*3.4)
        row=[]
        for side in SIDES:
            for j in range(12*side,-13*side,-side):
                u = j/12
                z = -.086+.039*t+(.013+t*.011)*sin(8*u+t*1.44+x)+.018*u*u
                y = 1.44-drop*t-.057*abs(u)*t-.004*sin(13*u)
                row.append(V((x+u*half,y,z+.003*side)))
        sections.append(row)
    bridge(colour, sections)
    for s in SIDES:
        rod("gilt",(x+s*.086,1.415,-.114),(x+s*.086,1.415,-.051),.009)
        bend(colour,[(x+s*.173,1.2,-.086),(x+s*.215,1.177,-.094),
             (x+s*.194,.924,-.038),(x+s*.216,.869,-.043)],.009,.024)


def rail(args):
    shift = args[0]=="SHIFT ROSTER"
    box("walnut",(0,.933,-.231),(2.194,1.866,.073),.004)
    box("wood",(0,.241,0),(2.194,.461,.551),.009)
    box("walnut",(0,.477,0),(2.212,.074,.587),.009)
    for i in range(2):
        x=(i-.5)*.906
        box("umber",(x,.252,.276),(.881,.324,.031),.005)
        pull(x,.251,.281)
    for i in range(9):
        x=(i-4)*.219
        bend("gilt",[(x,1.677,-.229),(x,1.591,-.138),(x,1.643,-.064)],.012,.033)
        if shift:
            box("cast",(x,1.767,-.186),(.161,.063,.019),.004)
            label(str(31+i),(x,1.767,-.174),.074,.04)
            if i in (1,5):
                apron(x,"pine" if i==1 else "linen",.703 if i==1 else .783)
        elif i in (1,2,6):
            scarf(x,i)
    box("walnut",(0,1.853,-.104),(2.207,.053,.34),.005)


def archive(args):
    shift = args[0]=="SHIFT ROSTER"
    for s in SIDES:
        box("umber",(s*1.046,1.054,0),(.081,2.108,.546),.006)
    box("walnut",(0,2.093,0),(2.19,.073,.568),.006)
    box("umber",(0,1.054,-.214),(2.09,2.071,.092),.006)
    for i in range(3):
        box("walnut",(0,.995+.358*i,0),(2.103,.051,.487),.006)
        for j in range(11):
            if (i+j*5+3*shift)%7 < 2:
                continue
            x = -.865+j*.171
            h = .236+.042*sin(j*.7)
            y = 1.021+.358*i
            box(("wine","pine","walnut")[(i+j)%3],(x,y+h*.5,.022),(.147,h,.341),.011)
            box("plaster",(x,y+h*.61,.194),(.088,.04,.004),.001)
            code=f"{('W','E','Q')[i]}{j+1:02d}" if shift else f"{i+1}.{j+1}"
            label(code,(x,y+h*.61,.197),.057,.021,"cast")
    box("cast",(0,.523,0),(2.036,.976,.469),.007)
    for j in range(4):
        for s in SIDES:
            x = s*.484
            y = .184+j*.251
            box("walnut",(x,y,.24),(.949,.239,.039),.006)
            pull(x,y+.027,.258)
            box("gilt",(x+.246,y+.038,.265),(.191,.065,.013),.003)
            box("plaster",(x+.246,y+.038,.274),(.165,.043,.006),.001)
            names=("CARDS","WAGES","DOCKETS","ABSENCE") if shift else ("STORES","CLAIMS","MINUTES","RELIEF")
            label(names[j],(x+.246,y+.038,.278),.127,.019,"cast")


def board(args):
    usage, tag = args
    title = {"notices":usage, "banner":"WARD ASSEMBLY", "minutes":"COMMITTEE", "archives":"CLAIMS"}[tag]
    shift = usage=="SHIFT ROSTER"
    if shift:
        title={"notices":usage,"minutes":"PAY REVIEW","archives":"TIMECARDS"}[tag]
    box("mat",(0,0,.021),(1.879,1.127,.043),.009)
    for s in SIDES:
        box("walnut",(.918*s,0,.043),(.071,1.151,.067),.005)
        box("walnut",(0,.541*s,.043),(1.816,.065,.069),.005)
    box("pine",(0,.369,.051),(1.714,.187,.022),.003)
    label(title,(0,.369,.064),1.323,.081)
    if tag=="banner":
        ring("gilt",(0,-.116,.051),Z,.32,.018,44)
        label("IV",(0,-.116,.053),.322,.263,"gilt")
        for s in SIDES:
            for i in range(3):
                bar=.432-.087*i
                box("gilt",(.593*s,-.071-.06*i,.056),(bar,.018,.007),.002)
        return
    for i in range(5):
        x=-.667+i*.333
        reversed_flag = (i+len(tag))%3==1
        for j in range(2):
            if (i+2*j+len(tag))%6==3:
                continue
            y=.076-.346*j+.012*sin(i*3)
            with local((x,y,.045),rz(.067*cos(i+3*j))@rx(pi/2)):
                sheet(0,0,0,0,reversed_flag,shift)
            rod("gilt",(x,y+.136,.047),(x,y+.136,.063),.011,10)


def hatch(_):
    box("pine",(0,1.578,-.09),(1.681,1.132,.044),.007)
    for j in range(9):
        box("walnut",(0,1.071+j*.119,-.046),(1.637,.111,.048),.005)
    for s in SIDES:
        box("cast",(s*.592,1.571,-.012),(.054,1.073,.022),.002)
        for i in range(4):
            rod("steel",(s*.592,1.124+i*.293,-.012),(s*.592,1.124+i*.293,.011),.011,6)
    box("wine",(0,1.68,.004),(.918,.169,.043),.004)
    label("STORES CLOSED",(0,1.68,.028),.807,.079)


def joinery(p):
    group("HallJoinery")
    recipes = dict(ward_seat=seat, lectern=lectern, ward_table=council, ward_register=register,
                   coat_rail=rail, ward_board=board, hatch=hatch, ward_archive=archive)
    for item in p["fixtures"]:
        if item["id"] == "folio":
            with local(item["at"],ry(radians(item["yaw"]))):
                for i in range(3):
                    box("wine" if i==1 else "walnut",(-.201,.457+.034*i,-.011),(.331,.034,.241),.004,ry(i*.106))
                sheet(.192,.44,.044,.271,True,p["hall"]["duty"]=="SHIFT ROSTER")
        if item["asset"].startswith("joinery/"):
            with local(item["at"],ry(radians(item["yaw"]))):
                recipes[item["asset"].split("/")[-1]]((p["hall"]["duty"],item["id"]))
