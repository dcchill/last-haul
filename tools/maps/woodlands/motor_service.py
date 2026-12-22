"""Two-bay shop and apron in the Motor Service survey frame. Units in metres.
blender --background --factory-startup --python tools/maps/woodlands/motor_service.py
Printwork shared with fleet.py is made separately by motor_print.py.
"""
import sys
from pathlib import Path
sys.dont_write_bytecode = True
sys.path.insert(0,str(Path(__file__).parent/'fidelity'))
from forms import (X,Y,Z,V,SIDES,pi,cos,sin,tau,rx,ry,rz,group,part,box,beam,
                   lathe,ring,rod,bend,section,save)
from road_fleet import label,casing

BLUE,RED,YELLOW,GREEN = 'road_blue','road_scarlet','road_amber','road_sage'
STEEL,ALLOY,BLACK = 'iron','turned','rubber'


def bolt(p,axis,r=.017):
    lathe('zinc',p,axis,[(0,r*1.21),(.005,r*1.21),(.005,r),(.021,r)],6)


def lift():
    group('hydraulic_lift')
    box(BLUE,(0,3.63,0),(3.49,.218,.284),.014)
    box(STEEL,(0,3.526,0),(3.31,.052,.207),.007)
    rod(BLACK,(-1.51,3.467,.124),(1.51,3.467,.124),.023)
    for s in SIDES:
        x = s*1.62
        # Bolted feet, two folded guide channels, ram, latch and cable return.
        box(BLUE,(x,.019,0),(.553,.038,.61),.006)
        box(BLUE,(x+s*.126,1.84,0),(.053,3.61,.426),.007)
        rod(STEEL,(x,.05,0),(x,3.603,0),.083,20)
        rod(ALLOY,(x-s*.055,.05,0),(x-s*.055,3.595,0),.039,16)
        for t in SIDES:
            box(BLUE,(x,1.842,t*.185),(.31,3.613,.071),.009)
            box(BLUE,(x-s*.127,1.842,t*.158),(.053,3.61,.074),.006)
            box(ALLOY,(x-s*.103,1.788,t*.127),(.017,3.4,.025),.003)
            for a in SIDES:
                bolt((x+a*.212,.038,t*.249),Y,.024)
                bolt((x+a*.089,3.623,.221),Z,.019)
            section(BLUE,[(-.215,.038),(.215,.038),(.149,.289),(-.149,.289)],
                    (x,0,t*.237),.021)
            # Once raised, each two-stage arm seats at a pinch weld short of the tire.
            pivot = V((x-s*.202,.522,t*.207))
            pad = V((s*.625,.522,t*.734))
            beam(YELLOW,pivot,pivot.lerp(pad,.61),.154,.188,.013)
            beam(STEEL,pivot.lerp(pad,.55),pad,.123,.137,.008)
            beam(YELLOW,pivot.lerp(pad,.652),pad,.131,.147,.008)
            for y in (.406,.617):
                box(YELLOW,(x-s*.167,y,t*.174),(.211,.045,.23),.009)
            lathe('zinc',pivot,Y,[(-.148,.061),(.11,.061),(.11,.088),(.142,.088)],18)
            bolt(pivot+Y*.142,Y,.034)
            lathe(STEEL,pad,Y,[(-.072,.082),(.072,.082),(.072,.041),(.126,.041)],16)
            rod(BLACK,pad+Y*.118,pad+Y*.167,.097,24)
            rod(BLUE,(x,3.527,t*.28),(x,3.527,t*.36),.054)
        box(BLUE,(x-s*.172,.819,0),(.086,.911,.327),.014)
        for i in range(14):
            box('fleet_frame',(x-s*.221,1.344+i*.137,-.111),(.024,.038,.088),.004)
        box(BLUE,(x,1.976,.219),(.262,3.127,.026),.009)
        label(5,(x,1.384,.235),.215,.192)
        label(6,(x,2.276,.235),.497,.21,rz(pi/2))
        bend(BLACK,[(x,1.22,.227),(x,1.09,.302),(x+.154,.768,.376),
                    (x+.078,.536,.271),(x,.432,.217)],.013,.163)
        if s<0:
            # Power pack, reservoir, motor fins, control switch and wiring.
            box(BLUE,(x-.179,1.223,0),(.068,.79,.37),.011)
            lathe('fleet_frame',(x-.356,.707,0),Y,[(0,.107),(.026,.153),(.45,.153),(.474,.08)],20)
            for y in (.82,1.116):
                ring(ALLOY,(x-.356,y,0),Y,.152,.011)
            box('zinc',(x-.348,1.219,0),(.233,.162,.294),.018)
            lathe(STEEL,(x-.331,1.297,0),Y,[(0,.137),(.218,.137),(.26,.104)],20)
            for n in range(16):
                a = tau*n/16
                box('zinc',(x-.331+.137*sin(a),1.41,.137*cos(a)),(.014,.217,.019),.002,ry(a))
            box(BLACK,(x-.345,1.374,.167),(.171,.175,.091),.012)
            rod(RED,(x-.344,1.395,.21),(x-.344,1.395,.252),.045)
            bend(BLACK,[(x-.44,1.176,.101),(x-.505,1.503,.143),(x-.197,1.733,.129),
                        (x-.177,3.748,.095),(x,3.773,.095)],.014,.149)
            bend(ALLOY,[(x-.4,1.201,.101),(x-.56,1.12,.129),(x-.6,.948,.126)],.012)
            rod(BLACK,(x-.6,.95,.126),(x-.62,.848,.126),.021)


def castor(p,r=.053):
    p = V(p)
    rod(BLACK,p-X*.027,p+X*.027,r,18)
    for s in SIDES:
        rod('bolt',p+s*X*.027,p+s*X*.038,r*.49,12)
        beam('zinc',p+s*X*.033,p+Y*.061+s*X*.033-Z*.023,.042,.017)
    rod(STEEL,p+Y*.056-Z*.023,p+Y*.109-Z*.023,.031)


def jack():
    group('trolley_jack')
    for s in SIDES:
        section(RED,[(-.46,.039),(-.452,.098),(-.323,.124),(-.16,.142),(.059,.211),(.279,.216),
                    (.353,.094),(.352,.039)],(.134*s,0,0),.019,ry(-pi/2))
        rod(BLACK,(s*.141,.051,-.385),(s*.183,.051,-.385),.051,22)
        bolt((s*.184,.051,-.385),X*s,.022)
        castor((s*.112,.04,.295),.04)
        beam(RED,(s*.046,.123,.062),(s*.046,.176,-.348),.057,.067,.011)
        for z in (-.305,-.122,.034,.196):
            bolt((s*.144,.094,z),X*s,.018)
    rod('zinc',(-.136,.114,.134),(.136,.114,.134),.038)
    box(STEEL,(0,.084,0),(.211,.033,.366),.007)
    lathe(STEEL,(0,.161,-.348),Y,[(0,.034),(.025,.038),(.04,.081),(.064,.081)])
    for j in range(4):
        a = pi*j/2
        box(BLACK,(.071*cos(a),.234,-.348+.071*sin(a)),(.014,.021,.059),.003,ry(-a))
    a = V((0,.111,.204))
    d = V((0,.746,.585))
    lathe(STEEL,a,d,[(0,.043),(.175,.043),(.186,.021),(.931,.021)],12)
    rod(BLACK,a+d*.68,a+d,.028)
    box(RED,(0,.207,.159),(.26,.014,.142),.004)
    label(5,(0,.215,.159),.143,.096,rx(-pi/2))


def engine():
    group('shop_crane')
    for s in SIDES:
        beam(RED,(s*.224,.163,-.666),(s*.474,.163,.721),.107,.109,.009)
        castor((s*.457,.054,.717))
        castor((s*.398,.054,-.691))
        beam(RED,(s*.36,.205,-.622),(0,1.173,-.493),.045,.066)
        bolt((s*.224,.222,-.437),Y,.021)
    box(RED,(0,.187,-.636),(.973,.13,.155),.007)
    beam(RED,(0,.19,-.627),(0,1.691,-.402),.12,.14,.008)
    beam(RED,(0,1.648,-.461),(0,1.855,.423),.113,.123,.009)
    beam(STEEL,(0,1.847,.359),(0,1.938,.744),.097,.099,.007)
    for y,z in [(1.639,-.405),(1.841,.341),(.38,-.546),(1.728,.134)]:
        rod('zinc',(-.081,y,z),(.081,y,z),.031,9)
        bolt((.079,y,z),X)
    a,b = V((0,.355,-.542)),V((0,1.742,.146))
    lathe(BLACK,a,b-a,[(0,.059),(.8,.059),(.83,.072),(.878,.072),(.881,.029),(1.54,.029)],18)
    rod(ALLOY,(-.068,.393,-.535),(-.231,.893,-.29),.014)
    for j in range(10):
        ring('zinc',(0,1.866-j*.039,.71),X if j%2 else Z,.029,.007,12)
    # Small block on a chain sling, distributor and exhaust headers.
    for s in SIDES:
        rod(STEEL,(0,1.513,.71),(s*.24,1.192,.606),.013)
        box('iron',(s*.14,1.047,.607),(.204,.262,.478),.027,rz(-s*.46))
        box('zinc',(s*.213,1.171,.61),(.174,.094,.511),.038,rz(-s*.46))
        for j in range(4):
            bend('corroded',[(s*.19,1.06,.461+j*.098),(s*.31,.972,.461+j*.098),
                             (s*.294,.79,.542+j*.03),(s*.189,.731,.621)],.025)
            bend(BLACK,[(s*.07,1.157,.353),(s*.268,1.277,.43+j*.1),
                        (s*.32,1.125,.451+j*.104),(s*.209,1.051,.473+j*.1)],.006)
    box('iron',(0,.91,.61),(.356,.284,.461),.029)
    box('fleet_frame',(0,.742,.603),(.28,.103,.413),.032)
    for x,y,r in [(0,.905,.12),(-.153,1.07,.069),(.168,1.063,.082),(0,1.164,.065)]:
        lathe('zinc',(x,y,.839),Z,[(0,r),(.034,r),(.039,r*.56),(.054,r*.48)],18)
        bolt((x,y,.894),Z)


def stock(x,y,z,i):
    if i==11:
        box('kraft',(x,y+.076,z),(.166,.152,.165),.004)
        label(i,(x,y+.077,z+.083),.147,.129)
    else:
        box('ivory' if i==9 else 'fleet_amber',(x,y+.108,z),(.148,.216,.081),.023)
        box('ivory' if i==9 else 'fleet_amber',(x+.024,y+.203,z),(.105,.072,.076),.021)
        rod(RED,(x+.036,y+.228,z),(x+.036,y+.267,z),.026)
        label(i,(x,y+.113,z+.041),.131,.118)


def bench():
    group('parts_bench')
    for s in SIDES:
        for z in (-.297,.297):
            box(STEEL,(s*.836,.449,z),(.066,.897,.068),.005)
            box(RED,(s*.836,.03,z),(.105,.06,.104),.003)
    for y in (.189,.869):
        box(STEEL,(0,y,0),(1.791,.064,.718),.014)
    box('oak',(0,.914,0),(1.813,.043,.763),.009)
    box(GREEN,(0,1.414,-.329),(1.813,.97,.071),.009)
    for i in range(3):
        t = .907+i*.48
        box('iron',(0,t,-.26),(1.793,.036,.217),.004)
    for i in range(9):
        stock((i-4)*.182,1.406,-.229,11 if i<4 else (10 if i<7 else 9))
    for i in range(4):
        stock(.133+i*.16,.222,.12,9 if i%2 else 10)
    for j in range(2):
        for i in range(3):
            stock(-.621+i*.174,.222+.152*j,-.017,11)
    # Offset combination wrenches, drivers, folded vise and socket bar.
    for i in range(9):
        x = -.767+.086*i
        y = 1.303
        r = .032-i*.0017
        ring(ALLOY,(x,y,-.269),Z,r,.006,14)
        rod(STEEL,(x,y+.024,-.321),(x,y+.024,-.252),.007,7)
        l = .263-i*.013
        beam(ALLOY,(x,y-r,-.269),(x,y-l,-.269),.018,.009)
        for s in SIDES:
            beam(ALLOY,(x,y-l,-.269),(x+s*r,y-l-r,-.269),.017,.013)
    box('zinc',(.332,1.135,-.252),(.594,.043,.088))
    for i in range(8):
        x = .109+i*.063
        rod('bolt',(x,1.014,-.246),(x,1.197,-.246),.008,8)
        rod(RED if i%3 else YELLOW,(x,1.169,-.246),(x,1.284,-.246),.021)
    box(BLACK,(.164,.957,.024),(.546,.044,.091),.007)
    for i in range(11):
        r = .009+.0012*i
        lathe('zinc',(-.061+.044*i,.971,.023),Y,[(0,r),(.044,r),(.044,r*.74),(.02,r*.74)],12)
    box(GREEN,(-.641,1.029,.167),(.274,.148,.138),.043)
    for n in (-.71,-.57):
        box('iron',(n,1.118,.167),(.052,.069,.196),.011)
    rod(ALLOY,(-.452,.966,.17),(-.452,1.133,.17),.011)
    rod(ALLOY,(-.628,1.047,.17),(-.413,1.047,.17),.018)
    # Wheel bearing job under way. Open bearing cup, ratchet, log and brass shim stock.
    lathe(ALLOY,(.598,.937,.148),Y,[(0,.113),(.036,.113),(.043,.066),(.098,.064),
                                   (.106,.056),(.106,.042),(.015,.042)],24)
    for i in range(6):
        a = tau*i/6
        rod(STEEL,(.598+.089*sin(a),.966,.148+.089*cos(a)),(.598+.089*sin(a),1.016,.148+.089*cos(a)),.009)
    box('linen',(-.189,.94,.032),(.237,.008,.294),.002,ry(.303))
    for i in range(9):
        p=V((-.189,.945,.032))+ry(.303)@V((-.019,0,.083-i*.017))
        box('kraft',p,(.171 if i%3 else .126,.001,.003),0,ry(.303))
    rod('zinc',(.037,.949,.257),(.344,.949,.207),.012)
    rod(BLACK,(.27,.949,.219),(.425,.949,.194),.016)
    lathe(ALLOY,(.054,.939,.254),Y,[(0,.026),(.02,.026),(.022,.014),(.034,.014)],14)
    ring('brass',(.308,.941,.333),Y,.028,.005,20)


def chest():
    group('rolling_chest')
    for s in SIDES:
        for t in SIDES:
            castor((s*.438,.055,t*.192))
    box(RED,(0,.631,0),(1.068,.961,.515),.023)
    box(BLACK,(0,1.129,0),(1.076,.041,.52),.009)
    box(STEEL,(0,.624,.253),(.996,.91,.027),.006)
    for i in range(7):
        y = .274+i*.147 if i<3 else .707+(i-3)*.103
        h = .139 if i<3 else .097
        box(RED,(0,y,.268),(.977,h,.026),.008)
        box(ALLOY,(0,y+h*.33,.293),(.937,.021,.044),.003)
    bend(ALLOY,[(.498,1.047,-.176),(.59,1.047,-.176),(.59,1.047,.182),(.498,1.047,.182)],.016)
    for i in range(3):
        stock(-.418+i*.17,1.15,-.094,11)
    label(6,(.36,1.047,.281),.173,.053)


def receiver():
    # Compressor and aftercooler on the return wall. The belt is inside its guard.
    group('compressor')
    lathe(BLUE,(0,.509,0),X,[(-.776,.083),(-.748,.196),(-.674,.288),(-.564,.333),
                            (.564,.333),(.674,.288),(.748,.196),(.776,.083)],32)
    for s in SIDES:
        box(BLUE,(s*.462,.161,0),(.083,.29,.394),.009)
        box(STEEL,(s*.462,.021,0),(.181,.042,.471),.006)
        ring(STEEL,(s*.524,.509,0),X,.331,.009)
        for t in SIDES:
            bolt((s*.462,.046,t*.161),Y,.024)
    box('iron',(0,.842,0),(1.114,.063,.458),.007)
    lathe(STEEL,(-.272,1.049,-.169),Z,[(0,.14),(.064,.159),(.307,.159),(.36,.118)],24)
    for j in range(15):
        a=tau*j/15
        box('zinc',(-.272+.154*cos(a),1.049+.154*sin(a),.009),(.039,.015,.217),.003,rz(a))
    box(STEEL,(.21,.967,0),(.326,.19,.234),.032)
    for s in SIDES:
        for j in range(6):
            box(STEEL,(.203+s*(.111+.014*j),1.068+j*.039,.047),(.181,.026,.211),.005,rz(-.339*s))
        box('zinc',(.202+s*.193,1.294,.047),(.171,.068,.211),.015,rz(-.339*s))
        bend('brass',[(.211+s*.19,1.308,.053),(.22+s*.257,1.299,.205),
                      (.196+s*.157,.966,.253),(.28,.686,.226)],.013)
    box(BLACK,(0,1.096,-.196),(1.076,.419,.117),.046)
    for i in range(7):
        box('iron',(0,.957+i*.043,-.26),(.942,.019,.021),.005)
    box('zinc',(0,.5,.329),(.412,.238,.033),.009)
    label(14,(0,.498,.347),.381,.216)
    bend(RED,[(.665,.611,.063),(.916,.673,.092),(.984,1.404,.023),(.843,1.594,-.16),
               (.781,1.594,-.353)],.014,.162)
    rod('brass',(.781,1.594,-.34),(.781,1.594,-.521),.029)


def supplies():
    group('stack')
    for i in range(4):
        casing((.011*sin(i*5),.096+i*.196,.008*cos(i)),Y,.324,.196,28)
    group('air_reel')
    for t in SIDES:
        rod(YELLOW,(0,.295,t*.13),(0,.295,t*.143),.218,36)
        ring(STEEL,(0,.295,t*.15),Z,.209,.012)
        bend(STEEL,[(-.211,.022,t*.177),(.229,.022,t*.177),(.047,.293,t*.177),
                    (0,.305,t*.177),(-.211,.022,t*.177)],.013)
    rod(BLACK,(0,.295,-.188),(0,.295,.188),.05)
    for i in range(9):
        ring(RED,(0,.295,.027*(i-4)),Z,.184,.014)
    bend(RED,[(.051,.128,.055),(.299,.013,.049),(.591,.013,.008),(.568,.013,.176),
              (.393,.013,.151)],.013,.094)
    rod('brass',(.392,.013,.151),(.335,.013,.132),.017,12)
    group('store_rack')
    for s in SIDES:
        for z in (-.191,.191):
            box(GREEN,(1.466*s,1.202,z),(.061,2.405,.058),.005)
    for j in range(5):
        y = .263+j*.503
        box(STEEL,(0,y,0),(2.947,.064,.461),.008)
        for i in range(14):
            if (j*7+i*3)%11 in (0,1,2): continue
            x = (i-6.5)*.201
            stock(x,y+.032,.094,9+(j+i//3)%3)
            if (j+i//3)%3==2 and i%4:
                stock(x,y+.184,.092,11)


def concrete():
    group('service_slab')
    # Continuous bay floor with 100 mm fall to the graded forecourt.
    rows = [(-5.41,0), (5.51,0), (6.48,-.074), (10.04,-.086), (10.29,-.108)]
    part('road_floor',[(s*6.48,y,z) for z,y in rows for s in SIDES],
         [(i,i+2,i+3,i+1) for i in range(0,8,2)])
    for x in (-4.396,-.476,.436,4.322):
        box('ochre',(x,.004,-.108),(.067,.006,9.62),.002)
    for x in (-2.45,2.45):
        box(STEEL,(x,.002,5.39),(4.36,.009,.173),.001)
        box('fleet_frame',(x,-.075,6.699),(4.21,.016,.202),.002)
        for i in range(57):
            box('zinc',(x+(i-28)*.073,-.064,6.699),(.024,.013,.205),.002)
    for k in range(3):
        box('zinc',(0,.005+k*.001,5.412-k*.073),(.351,.011,.026),.004)


def canopy():
    group('bay_hood')
    # Corrugated overhang on anchored end brackets with a folded hem.
    for s in SIDES:
        x = s*2.053
        beam('iron',(x,4.188,.052),(x,4.024,1.446),.082,.079)
        beam('iron',(x,3.617,.055),(x,4.022,1.39),.059,.052)
        box('iron',(x,3.918,.058),(.141,.73,.061),.008)
        for y in (3.615,4.227):
            bolt((x,y,.091),Z,.024)
        box('iron',(s*2.256,4.171,.744),(.054,.136,1.496),.008,rx(.114))
    for i in range(3):
        box('iron',(0,4.192-i*.077,.155+i*.608),(4.491,.063,.058),.004)
    for i in range(12):
        x = (i-5.5)*.373
        box(GREEN,(x,4.18,.746),(.373,.048,1.511),.005,rx(.114))
        box(GREEN,(x-.181,4.224,.746),(.022,.053,1.511),.007,rx(.114))
    box(GREEN,(0,4.051,1.485),(4.57,.171,.075),.012)
    box('ivory',(0,4.093,1.521),(4.552,.024,.009),.002)
    for s in SIDES:
        beam('zinc',(s*1.682,4.637,.073),(s*1.682,4.116,1.487),.018,.018)
        bolt((s*1.682,4.622,.067),Z,.027)


def fascia():
    group('bay_letters')
    box('zinc',(0,0,0),(6.127,1.252,.134),.042)
    box(RED,(0,0,.051),(6.064,1.217,.051),.018)
    part('road_ink',[(x*2.997,y*.591,.079) for x,y in [(-1,-1),(1,-1),(1,1),(-1,1)]],
         [(0,1,2,3)], [[(.002,.752),(.998,.752),(.998,.998),(.002,.998)]])
    for x in (-2.484,-.849,.849,2.484):
        box('iron',(x,0,-.117),(.075,1.212,.137),.009)
        bend(GREEN,[(x,.534,.074),(x,.901,.094),(x,.982,.641),(x,.683,.703)],.026,.167)
        lathe(GREEN,(x,.721,.701),Y,[(-.091,.202),(-.068,.206),(-.051,.127),
                                      (.018,.079),(.064,.076),(.081,.037)],20)
        lathe('opal',(x,.641,.701),Y,[(-.053,.047),(-.022,.058),(0,.049)],16)
        for y in (-.542,.539):
            bolt((x,y,.081),Z)


def ventilation():
    group('roof_extract')
    box('iron',(0,.14,0),(1.29,.282,1.186),.011)
    box('zinc',(0,.497,0),(1.097,.585,1.08),.041)
    for s in SIDES:
        for i in range(6):
            box(STEEL,(.538*s,.316+i*.072,0),(.041,.041,.939),.004)
            box(STEEL,(0,.316+i*.072,.538*s),(.939,.041,.041),.004)
    lathe('zinc',(0,.724,0),Y,[(0,.39),(.191,.439),(.254,.559),(.283,.562),
                                 (.421,.469),(.467,.279),(.476,.074)],32)
    group('wall_vent')
    box('fleet_frame',(0,0,0),(1.76,1.124,.087),.024)
    for i in range(9):
        box('zinc',(0,-.488+i*.119,.051),(1.643,.045,.168),.006,rx(.648))
    for s in SIDES:
        box('iron',(s*.856,0,.038),(.07,1.157,.147),.008)
    box(STEEL,(0,.599,.089),(1.962,.059,.309),.009,rx(.17))
    group('meter_box')
    box(STEEL,(0,0,0),(.657,1.065,.212),.014)
    box('zinc',(0,.036,.119),(.611,.95,.058),.013)
    label(14,(0,-.175,.15),.276,.201)
    lathe('iron',(0,.266,.146),Z,[(0,.141),(.032,.147),(.105,.125)],24)
    rod('ivory',(0,.266,.217),(0,.266,.254),.107)
    for i in range(13):
        a = pi*i/12
        box(STEEL,(.077*cos(a),.266+.077*sin(a),.257),(.024,.006,.004),0,rz(a))
    beam('iron',(0,.266,.259),(-.037,.316,.259),.01,.006)


def notice():
    for k in (7,8,12,13,15):
        group('service_notice'+str(k))
        box('zinc',(0,0,0),(.836,.706,.06),.018)
        label(k,(0,0,.032),.82,.69)
        for s in SIDES:
            for t in SIDES:
                bolt((s*.366,t*.306,.034),Z,.013)


def manifold():
    group('air_manifold')
    box('iron',(0,0,0),(1.487,.115,.094),.009)
    for j in range(3):
        x = j*.457-.461
        rod('brass',(x,0,0),(x,0,.175),.034)
        for k in range(4):
            ring(RED if j==1 else BLACK,(x,-.361,.125+.026*k),Z,.328,.013,32)
        bend('brass',[(x,.01,.118),(x,.147,.121),(x,.152,.139)],.011)
        rod(STEEL,(x,.143,.12),(x,.143,.191),.064)
        rod('ivory',(x,.143,.181),(x,.143,.194),.054)
        beam(STEEL,(x,.143,.195),(x+.023,.165,.195),.006,.004)
        rod('brass',(x+.316,-.366,.128),(x+.313,-.481,.128),.017,10)


if __name__=='__main__':
    lift()
    jack()
    engine()
    bench()
    chest()
    supplies()
    concrete()
    canopy()
    fascia()
    ventilation()
    notice()
    manifold()
    receiver()
    save('motor_service.glb')
