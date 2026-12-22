"""Blender 5.3, factory background export. Metres in the local lot frame.
The lunch room and pharmacy share an old millwork shop, with different plans,
materials and fixtures. Rebuild the original label atlas with main_street_print.py.
"""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0,str(Path(__file__).parent/'fidelity'))
sys.path.insert(0,str(Path(__file__).parent))
from market import register, print_face
from forms import X, Y, Z, I, V, SIDES, pi, cos, sin, rx, ry, rz, part, group, box, beam, ring, rod, lathe, bend, section, sweep, save
from rooms import pillow, pull


def letter(i,p,w,h,R=I):
    if i<8:
        x,y,a,b = 4,192*i+4,2040,184
    else:
        x,y,a,b = 256*(i%8)+4,1536+256*((i-8)//8)+4,248,248
    corners = [(0,0),(1,0),(1,1),(0,1)]
    uv = [((x+a*u)/2048,1-(y+b*(1-v))/2048) for u,v in corners]
    part('main_street_print',[V(p)+R@V(((u-.5)*w,(v-.5)*h,0)) for u,v in corners],
         [(0,1,2,3)],[uv])


def service():
    # Clerk drawer and card reader share the approved shop's mounting and UVs.
    group('point_of_sale')
    register()
    group('entry_mat')
    box('rubber',(0,.006,0),(1.231,.012,.708),.005)
    for j in range(-17,18):
        box('fleet_trim',(j*.034,.013,0),(.014,.009,.676),.003)
    group('cupboard')
    box('ironwood',(0,1.048,-.218),(2.631,2.092,.049))
    for s in SIDES:
        box('walnut',(s*1.297,1.034,0),(.041,2.071,.485))
        box('walnut',(s*.655,.482,.183),(1.278,.718,.036))
        for j in SIDES:
            box('patina',(s*.655,.481+j*.249,.211),(1.176,.043,.032))
        pull(s*.104,.649,.205,.132,'brass',True)
    for j in range(5):
        y = .867+j*.301
        box('oak',(0,y,0),(2.633,.042,.481),.006)
        box('brass',(0,y,.239),(2.644,.017,.016))
    for j in range(6):
        x = (j-2.5)*.424
        box('patina',(x,1.021,.007),(.411,.245,.424))
        pull(x,1.07,.219,.121,'brass')
        box('brass',(x,.98,.227),(.168,.056,.014))
        print_face(32+j,(x,.98,.235),.122,.044)
    for j in range(3):
        x = j*.268-.734
        for k in range(3-j):
            box('kraft',(x,1.547+k*.159,.047),(.245,.15,.311),.003)
            print_face(49,(x,1.547+k*.159,.204),.186,.118)
    for j in range(11):
        x = .17+j*.095
        lathe('amber',(x,1.49,.127),Y,[(0,.041),(.129,.041),(.157,.026),(.169,.026)],16)
        rod('ivory',(x,1.652,.127),(x,1.687,.127),.03,16)
        letter(8+j%3,(x,1.555,.169),.048,.066)
    group('break_room')
    # Rolled tray, enamel pot, stacked cups and chipped pie plates.
    box('turned',(0,.007,0),(.591,.014,.316),.005)
    for side in SIDES:
        box('turned',(side*.291,.022,0),(.011,.043,.307),.004)
        box('turned',(0,.022,side*.153),(.583,.043,.011),.004)
    p = V((-.127,.015,.018))
    lathe('patina',p,Y,[(0,.072),(.011,.081),(.156,.081),(.195,.054),(.201,.053),(.211,.061)],24)
    ring('turned',p+Y*.21,Y,.061,.005)
    lathe('iron',p,Y,[(.214,.061),(.228,.027),(.232,.018),(.249,.021)])
    bend('rubber',[p+V((x,y,0)) for x,y in [(-.069,.172),(-.135,.162),(-.123,.052),(-.071,.049)]],.012)
    rod('turned',p+V((.063,.101,0)),p+V((.105,.21,0)),.025,16,.016)
    for x,z in [(.049,-.066),(.178,-.057),(.137,.077)]:
        mug(V((x,.015,z)))
    group('kitchen_rack')
    for j in range(2):
        y = j*.325
        box('turned',(0,y,0),(2.18,.026,.331))
        for s in SIDES:
            box('zinc',(s*.986,y-.081,-.138),(.041,.181,.039))
            beam('zinc',(s*.986,y-.17,-.121),(s*.986,y-.014,.109),.029,.017)
        for k in range(6-j):
            lathe('ivory',(-.814,y+.013+k*.024,0),Y,[(0,.074),(.026,.134),(.03,.128),(.011,.082)],20)
        for k in range(9):
            if (k+j)%5:
                mug(V((-.519+k*.143,y+.014,.007)))
        for k in range(2):
            box('kraft',(.787+k*.145,y+.105,.013),(.132,.182,.088))
            print_face(2+j,(.787+k*.145,y+.105,.059),.128,.178)
    group('coffee')
    mug(V((0,0,0)))


def millwork():
    for i in range(8):
        group('fascia%d'%i)
        tone = ('oxide','patina','navy','ironwood','walnut','olive','navy','iron')[i]
        box(tone,(0,0,.053),(8,.769,.113),.012)
        letter(i,(0,0,.111),7.911,.706)
        for side in SIDES:
            box('brass' if i in (1,4,7) else 'zinc',(0,side*.375,.117),(8.07,.037,.079),.009)
            box(tone,(side*3.99,0,.109),(.059,.76,.074),.008)
            for y in (-.299,.299):
                rod('bolt',(side*3.912,y,.105),(side*3.912,y,.129),.018,8)
    group('pressed_cap')
    # Brake-formed water table and returned drip edge above smaller dentils.
    section('cast',[(0,-.111),(-.163,-.111),(-.187,-.081),(-.198,-.039),
                    (-.26,-.031),(-.291,.026),(-.317,.031),(-.321,.095),
                    (-.012,.095)],(0,0,0),1,ry(pi/2))
    box('zinc',(0,.108,.132),(1,.038,.43),.004,rx(.04))
    box('iron',(0,.081,.344),(1,.055,.015),.002)
    for x in (-.375,-.125,.125,.375):
        box('cast',(x,-.165,.066),(.112,.139,.146),.006)
    group('lockup')
    for s in SIDES:
        x = s*.38
        box('ironwood',(x,1.216,0),(.756,2.43,.081),.006)
        box('smoke',(x,1.587,.041),(.56,1.396,.019),.003)
        for y in (.251,.801,.858,1.801,2.302):
            box('walnut',(x,y,.061),(.64,.051,.075),.009)
        for j in SIDES:
            box('walnut',(x+j*.305,1.23,.064),(.072,2.271,.056),.005)
            box('brass',(x+j*.103,1.583,.059),(.021,1.398,.024),.002)
        box('walnut',(x,.521,.048),(.498,.426,.027),.009)
        box('brass',(x,.129,.049),(.739,.193,.016),.003)
        box('brass',(s*.091,1.112,.099),(.081,.394,.015))
        pull(s*.091,1.112,.105,.249,'brass',True)
        for height in (.31,1.27,2.148):
            rod('brass',(s*.764,height,.089),(s*.764,height+.107,.089),.018)
    box('iron',(0,.777,.116),(.458,.082,.021))
    bend('turned',[(-.022,.741,.143),(-.022,.79,.143),(.022,.79,.143),(.022,.741,.143)],.007)
    box('brass',(0,.708,.143),(.075,.084,.033),.006)
    group('bracket_lamp')
    lathe('iron',(0,0,0),Z,[(0,.11),(.028,.11),(.045,.066),(.05,.028)])
    bend('iron',[(0,0,.041),(0,.14,.32),(0,.143,.49),(0,.028,.553)],.018,.095)
    shade((0,0,.553))
    group('pendant')
    shade((0,0,0))
    for i in range(2):
        group('chair_rail%d'%i)
        tone = ('oxide','patina')[i]
        box(tone,(0,.388,0),(1,.772,.052),.004)
        for x in (-.25,.25):
            box('ironwood',(x,.403,.031),(.448,.588,.018),.005)
            box(tone,(x,.403,.046),(.415,.551,.018),.005)
        for height in (.066,.682,.749):
            box('turned' if i==0 else 'brass',(0,height,.048),(1,.021,.039),.003)
        box('walnut',(0,.787,0),(1,.057,.167),.013)


def shade(p):
    lathe('patina',p,Y,[(-.085,.214),(-.074,.216),(-.063,.189),(-.024,.123),
          (.033,.104),(.056,.089),(.067,.048),(.121,.046),(.132,.032)],36)
    ring('turned',V(p)-Y*.079,Y,.213,.007,36)
    lathe('opal',p,Y,[(-.144,.03),(-.132,.082),(-.113,.12),(-.085,.148)],32)
    for y in [.071,.103,.121]:
        ring('iron',V(p)+Y*y,Y,.045,.004,18)


def diner():
    group('diner_booth')
    for s in SIDES:
        box('rubber',(0,.098,s*.809),(1.153,.196,.448),.012)
        box('ironwood',(0,.256,s*.781),(1.251,.225,.492),.018)
        box('turned',(0,.311,s*.782),(1.268,.045,.512),.009)
        pillow('vinyl',(0,.431,s*.746),(1.296,.169,.576),soft=.146)
        box('vinyl',(0,.768,s*.977),(1.287,.683,.139),.037,rx(.097*s))
        for n in range(9):
            x = (n-4)*.136
            box('vinyl' if n not in (1,7) else 'ivory',(x,.793,s*.904),
                (.136,.577,.115),.036,rx(.128*s))
        for j in SIDES:
            bend('ivory',[(j*.636,.432,s*.919),(j*.636,1.1,s*1.004),
                          (j*.588,1.103,s*1.004)],.008)
        rod('turned',(-.6,1.102,s*1.008),(.6,1.102,s*1.008),.012)
    for x in (-.393,.393):
        lathe('turned',(x,0,0),Y,[(0,.182),(.021,.182),(.033,.164),(.055,.074),(.08,.052),
              (.641,.051),(.662,.067),(.686,.103),(.702,.104)])
    box('turned',(0,.718,0),(1.267,.063,.743),.021)
    box('ivory',(0,.748,0),(1.246,.018,.732),.006)
    for y in (.708,.727):
        box('rubber',(0,y,0),(1.268,.005,.744),.002)
    group('breakfast')
    for j in range(2):
        x,z = j*.367-.235,j*.201-.115
        p = V((x,0,z))
        lathe('ivory',p,Y,[(0,.074),(.009,.094),(.027,.125),(.031,.124),(.017,.093),(.011,.076)],32)
        ring('patina',p+Y*.028,Y,.119,.002)
        for i in range(2):
            box('turned',(x+.157+i*.032,.007,z),(.012,.007,.151),.003)
            if i:
                box('turned',(x+.186,.009,z+.068),(.024,.006,.084))
            else:
                for k in range(3):
                    box('turned',(x+.15+k*.007,.008,z+.091),(.004,.005,.047),.001)
    mug(V((-.381,0,.127)))
    group('table_set')
    for i in range(3):
        p = V((.027*(i%2),0,(i-1)*.085))
        r = [.029,.036,.034][i]
        lathe(['ironwood','signal','ochre'][i],p,Y,[(0,r-.005),(.009,r),(.132,r),(.16,r*.83),(.184,.016),(.213,.015)],16)
        lathe('ivory',p,Y,[(.206,.019),(.221,.019),(.222,.009),(.242,.005)],14)
        for side in SIDES:
            letter(16+i,p+V((side*(r+.001),.085,0)),r*1.28,.067,ry(side*pi/2))
    bend('turned',[(-.063,0,-.132),(-.063,.09,-.132),(-.063,.09,.132),(-.063,0,.132)],.005)
    group('ticket')
    letter(22,(0,.001,0),.108,.154,rx(-pi/2))
    rod('ochre',(-.062,.006,-.039),(.075,.006,.033),.004,8)


def mug(p):
    lathe('ivory',p,Y,[(0,.032),(.011,.039),(.094,.044),(.097,.042),(.097,.039),(.012,.035)],24)
    ring('patina',p+Y*.089,Y,.043,.002)
    bend('ivory',[p+V((x,y,0)) for x,y in [(.039,.086),(.073,.084),(.072,.039),(.035,.03)]],.007,.019)


def pharmacy():
    group('dispensary')
    box('ironwood',(0,.089,-.013),(2.374,.178,.852),.009)
    box('enamel',(0,.931,-.424),(2.39,1.391,.031))
    for j in range(8):
        x = (j-3.5)*.293
        box('patina',(x,.233,.413),(.287,.214,.042),.005)
        pull(x,.247,.433,.115,'brass')
    for j in range(3):
        box('patina',((j-1)*1.177,.947,-.078),(.042,1.402,.722),.006)
    for j in range(5):
        y = .355+.302*j
        depth = .883-j*.09
        box('enamel',(0,y,-.448+depth/2),(2.393,.032,depth),.005)
        box('patina',(0,y,-.448+depth),(2.39,.056,.034),.006)
        box('brass',(0,y+.017,-.428+depth),(2.389,.009,.008),.002)
        for i in range(6):
            x = (i-2.5)*.381
            box('ivory',(x,y,-.427+depth),(.091,.032,.004),.001)
            print_face(32+(i+2*j)%8,(x,y,-.424+depth),.084,.031)
    box('walnut',(0,1.623,-.201),(2.4,.054,.486),.011)
    for i in range(8):
        group('remedy%d'%i)
        box('ivory',(0,.083,0),(.122,.166,.056),.002)
        letter(i+8,(0,.083,.0285),.121,.159)
        for s in SIDES:
            letter(8+(i+1)%8,(s*.0615,.082,0),.052,.139,ry(s*pi/2))
    for i in range(3):
        group('jar%d'%i)
        lathe('amber' if i<2 else 'ivory',(0,0,0),Y,
              [(0,.034),(.008,.041),(.109,.041),(.124,.037),(.136,.022),(.149,.022)],14)
        lathe('ivory',(0,0,0),Y,[(.139,.028),(.145,.028),(.149,.026),(.166,.026),(.168,.025)],16)
        ring('patina',(0,.148,0),Y,.027,.002,14)
        for j in range(12):
            def arc(k,h):
                a = (k/12-.5)*pi*1.34
                return (.0417*sin(a),h,.0417*cos(a))
            u = (256*i+5+246*j/12)/2048
            part('main_street_print',[arc(j,.024),arc(j+1,.024),arc(j+1,.104),arc(j,.104)],
                 [(0,1,2,3)],[[(u,.002+1/8),(u+.01,.002+1/8),(u+.01,.122+1/8),(u,.122+1/8)]])


def counter(lunch):
    group('lunch_counter' if lunch else 'script_counter')
    tone = 'vinyl' if lunch else 'patina'
    edge = 'turned' if lunch else 'brass'
    box('rubber',(0,.063,0),(.84,.126,4.37),.016)
    box('ironwood',(0,.54,0),(.983,.85,4.494),.016)
    for j in range(6):
        z = (j-2.5)*.741
        box(tone,(.49,.514,z),(.033,.746,.713),.009)
        if lunch:
            for k in range(7):
                box('turned',(.509,.53,z+(k-3)*.093),(.012,.724,.014),.004)
        else:
            for s in SIDES:
                box('walnut',(.516,.514,z+s*.306),(.032,.683,.038))
                box('walnut',(.516,.514+s*.326,z),(.032,.038,.619))
        for n in range(4):
            y = .218+n*.207
            box('walnut',(-.497,y,z),(.031,.193,.731),.004)
            bend(edge,[(-.51,y,z-.063),(-.554,y,z-.063),(-.554,y,z+.063),(-.51,y,z+.063)],.007)
    for s in SIDES:
        box(tone,(0,.531,s*2.246),(.981,.782,.029),.012)
    box(edge,(0,.98,0),(1.15,.098,4.641),.028)
    box('ivory' if lunch else 'oak',(0,1.026,0),(1.137,.038,4.63),.013)
    for y in (.967,.991):
        box('iron',(0,y,0),(1.152,.007,4.643),.003)
    if lunch:
        rod('turned',(.655,.173,-2.14),(.655,.173,2.14),.032)
        for i in range(5):
            rod('turned',(.489,.118,i-2),(.655,.173,i-2),.023)


if __name__=='__main__':
    service()
    millwork()
    diner()
    pharmacy()
    counter(True)
    counter(False)
    save('main_street.glb')
