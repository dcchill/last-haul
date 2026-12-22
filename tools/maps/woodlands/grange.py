"""Working hardware for the valley farms. Blender 5, +Z faces the aisle.
blender -b -t 4 --factory-startup -P tools/maps/woodlands/grange.py
Units are metres. The wheel, yoke, trough and hand tools retain their own UVs.
"""
from math import pi, sin, cos, tau
from pathlib import Path
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent / 'fidelity'))
from forms import (V, X, Y, Z, SIDES, ry, rz, lathe, ring, rod, section, box,
                   bridge, group, bend, beam, sweep, save)


def oval(length, width, y, r):
    for i, (x, z) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]):
        for k in range(5):
            angle = (i+k/4)*pi/2
            yield V((x*(length/2-r)+r*cos(angle), y, z*(width/2-r)+r*sin(angle)))


def feed_buggy():
    group('feed_buggy')
    # Deep, folded-lip hopper. Form both walls and the bottom from one return.
    shell = [(.39,.804,.394,.067),(.415,.813,.4,.068),(.808,.989,.49,.077),
             (.826,.993,.494,.079),(.826,.976,.477,.071),(.805,.973,.473,.071),
             (.433,.799,.384,.055),(.415,.784,.376,.05)]
    bridge('patina', [list(reversed(list(oval(l,w,y,r)))) for y,l,w,r in shell])
    for y in [.802,.823]:
        sweep('zinc', list(oval(.99,.491,y,.077)),.008,8,True)
    # Rolled stiffeners, handles, parking feet and axle cheeks.
    for side in SIDES:
        bend('iron',[(-.375,.388,.16*side),(-.357,.026,.16*side),(-.27,.026,.16*side),
                     (-.065,.389,.16*side),(.386,.389,.16*side)],.016,.056)
        bend('zinc',[(-.31,.392,.194*side),(-.412,.721,.247*side),(-.619,.871,.231*side),
                     (-.756,.86,.224*side)],.016,.049)
        lathe('rubber',(-.77,.859,.224*side),(.99,.08,.05*side),
              [(0,.017),(.006,.022),(.124,.021),(.141,.025),(.145,.02)],16)
        for x in [-.29,.28]:
            beam('zinc',(x,.391,side*.199),(x,.791,side*.246),.039,.007,.002)
            for y in [.445,.74]:
                p = V((x,y,side*(.212+(y-.44)*.116)))
                rod('bolt',p,p+side*.009*Z,.011,8)
        section('iron',[(-.113,.389),(-.016,.15),(.044,.15),(.091,.389)],
                (.115,0,side*.165),.016)
        p = V((.115,.176,side*.249))
        lathe('rubber',p,Z,[(-.028,.115),(-.037,.143),(-.028,.166),(-.019,.173),
                           (.019,.173),(.028,.166),(.037,.143),(.028,.115),(-.028,.115)],36,False)
        lathe('oxide',p,Z*side,[(-.025,.119),(.031,.119),(.033,.111),(.019,.103),
                                (.015,.061),(.034,.043),(.038,.024)],32)
        for i in range(26):
            a=i*tau/26
            box('rubber',p+rz(a)@Y*.172,(.025,.008,.051),.002,rz(a)@ry((-1)**i*.23))
        for i in range(5):
            q = p+rz(i*tau/5)@Y*.049+side*.021*Z
            rod('bolt',q,q+side*.015*Z,.009,6)
        ring('corroded',p+.04*side*Z,Z,.022,.003)
    rod('iron',(.115,.176,-.303),(.115,.176,.303),.017)
    box('iron',(-.074,.371,0),(.641,.035,.397),.004)
    # Dented, half-round grain scoop left in the bin.
    lathe('zinc',(-.14,.504,0),(.84,.54,.08),
          [(0,.084),(.021,.098),(.331,.114),(.336,.116),(.336,.111),(.013,.082)],24)
    rod('oak',(-.139,.523,0),(-.329,.688,-.046),.022)


def fork():
    group('hay_fork')
    lathe('oak',(0,.316,0),Y,[(0,.013),(.25,.021),(.86,.017),(1.13,.021),(1.26,.022),
                                 (1.453,.018),(1.493,.02),(1.501,.012)])
    lathe('iron',(0,.28,0),Y,[(0,.014),(.07,.025),(.103,.026),(.254,.022),(.26,.018)])
    rod('bolt',(0,.47,-.026),(0,.47,.026),.005,10)
    for side in SIDES:
        bend('iron',[(0,.357,0),(side*.055,.309,.002),(side*.121,.287,.009),
                     (side*.128,.184,.027),(side*.114,.105,.046)],.008,.074)
        rod('turned',(side*.114,.105,.046),(side*.106,.001,.085),.008,10,.001)
    bend('iron',[(0,.375,0),(0,.208,.013),(0,.105,.042)],.009,.059)
    rod('turned',(0,.105,.042),(0,0,.084),.009,10,.001)


def running_gear():
    group('slider')
    # Cast box strap, flange, rail roller and projecting square carriage nuts.
    section('iron',[(-.044,-.388),(-.044,-.139),(-.092,-.058),(-.092,.048),
                    (-.055,.091),(.055,.091),(.092,.048),(.092,-.058),
                    (.044,-.139),(.044,-.388),(0,-.429)],(0,0,0),.017)
    lathe('corroded',(0,0,0),Z,[(-.114,.081),(-.106,.081),(-.099,.064),
                                (-.048,.064),(-.041,.081),(-.029,.081)],26)
    for y in [0,-.211,-.348]:
        lathe('zinc',(0,y,0),Z,[(.009,.027),(.013,.027),(.016,.019),(.029,.018)],8)
    group('pull')
    for s in SIDES:
        box('iron',(0,s*.165,0),(.091,.139,.017),.008)
        for v in SIDES:
            rod('bolt',(0,s*.165+v*.047,0),(0,s*.165+v*.047,.016),.011,6)
    bend('iron',[(0,-.165,0),(0,-.165,.084),(0,.165,.084),(0,.165,0)],.016,.078)
    lathe('ironwood',(0,0,.084),Y,[(-.102,.018),(-.09,.023),(.09,.023),(.102,.018)])
    group('tackle')
    for side in SIDES:
        section('ironwood',[(-.174,.11),(-.107,.213),(.107,.213),(.174,.11),
                            (.174,-.1),(.073,-.201),(-.073,-.201),(-.174,-.1)],
                (0,0,.067*side),.04)
        bend('iron',[(0,-.2,.082*side),(0,.201,.09*side),(0,.278,0)],.019,.043)
    lathe('zinc',(0,0,0),Z,[(-.113,.033),(-.104,.033),(-.102,.017),
         (-.033,.017),(-.033,.162),(0,.135),(.033,.162),(.033,.017),(.103,.017),(.103,.033),(.114,.032)],24)
    ring('iron',(0,.295,0),Z,.056,.014)
    sweep('kraft',[(.157*cos(i*pi/24),.157*sin(i*pi/24),0) for i in range(25)],.014)


def marker():
    group('slate_marker')
    # Shouldered, round-topped limestone resting on a dressed two-course plinth.
    outline = [(-.281,0),(.281,0),(.281,.469),(.245,.515),(.215,.523)]
    outline += [(.216*cos(i*pi/24),.515+.207*sin(i*pi/24)) for i in range(25)]
    outline += [(-.245,.515),(-.281,.469)]
    section('cast',outline,(0,.118,0),.14)
    box('cast',(0,.027,0),(.76,.145,.348),.018)
    box('cast',(0,.118,0),(.67,.063,.271),.009)
    for s in SIDES:
        sweep('cast',[(x,y+.118,.071*s) for x,y in outline[1:-1]],.009)
        ring('cast',(0,.627,s*.073),Z,.101,.012)
        box('cast',(0,.625,s*.076),(.029,.154,.021),.003)
        box('cast',(0,.641,s*.077),(.11,.026,.022),.003)
        box('cast',(0,.357,s*.061),(.45,.177,.034),.012)


feed_buggy()
fork()
running_gear()
marker()
save('grange.glb')
