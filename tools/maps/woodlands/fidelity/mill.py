"""Roller line 02, in the local frame of the existing mill. Run in Blender."""
import sys
sys.dont_write_bytecode = True
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from forms import *


def roll():
    group("roll")
    lathe("turned",(-.914,0,0),X,[(0,.133),(.014,.151),(.043,.157),(.48,.157),
          (.52,.161),(1.31,.161),(1.35,.157),(1.79,.157),(1.814,.151),(1.828,.133)],32)
    for s in SIDES:
        a = s*X
        box("iron",a*1.031-Y*.07,(.122,.077,.384),.004)
        rod("iron",a*.902,a*1.157,.059,16)
        rod("oxide",a*.913,a*.93,.116,24)
        # Flanged bearing with a cast shoulder, seal and two mounting ears.
        R = ry(s*pi/2)
        section("patina",[(-.186,-.092),(-.181,.025),(-.138,.061),(-.071,.072),
                (-.04,.089),(.04,.089),(.071,.072),(.138,.061),(.181,.025),(.186,-.092)],
                a*1.083,.05,R)
        lathe("patina",a*1.102,a,[(0,.104),(.029,.099),(.042,.085)],16)
        rod("rubber",a*1.142,a*1.154,.078)
        rod("turned",a*1.151,a*1.165,.05)
        for end in SIDES:
            p = a*1.105+Z*(end*.135)-Y*.024
            rod("turned",p,p+a*.021,.026,6)


def trestle():
    group("trestle")
    beam("iron",(-1.08,.63,0),(1.08,.63,0),.14,.14,.004)
    for s in SIDES:
        x = 1.005*s
        box("iron",(x,.402,0),(.14,.75,.15),.009)
        box("patina",(x,.032,0),(.334,.064,.34),.005)
        for j in SIDES:
            rod("bolt",(x+.116*s,.062,j*.108),(x+.116*s,.095,j*.108),.023,6)
            section("iron",[(0,0),(.15,0),(0,.166)],(x,.061,j*.072),.016,ry(-s*pi/2))
        beam("patina",(x,.26,0),(s*.596,.63,0),.072,.09)
        box("patina",(x,.737,0),(.204,.084,.312),.004)


def housing():
    group("infeed")
    for s in SIDES:
        x = s*1.445
        # Separate folded jambs and removable cheek plates.
        box("iron",(x,.07,0),(.576,.14,1.89),.013)
        for z in [-.67,.67]:
            box("patina",(x,1.61,z),(.463,3.04,.404),.023)
            box("iron",(x,.26,z),(.505,.29,.428),.012)
        box("patina",(x,1.51,0),(.39,2.7,.97),.021)
        for face in SIDES:
            R = ry(face*pi/2)
            box("rubber",(x+face*.201,1.53,0),(.021,2.34,.806),.005)
            box("ochre",(x+face*.222,1.53,0),(.043,2.305,.762),.015)
            for y in [.497,1.55,2.58]:
                for z in [-.318,.318]:
                    rod("bolt",(x+face*.24,y,z),(x+face*.261,y,z),.023,6)
            badge(5,(x+face*.246,1.92,0),.49,.236,R)
        for face in SIDES:
            R = ry(0 if face==1 else pi)
            box("iron",(x,1.59,face*.879),(.42,1.696,.09),.016)
            box("ochre",(x,1.59,face*.928),(.394,1.654,.056),.013)
            box("iron",(x,1.421,face*.959),(.316,.593,.026),.008)
            for j in range(8):
                box("patina",(x,1.18+j*.071,face*.987),(.283,.022,.089),.004,rx(face*.48))
            if face==1:
                badge(6,(x,2.09,.959),.257,.129)
                for y in [.84,2.31]:
                    for xx in [x-.153,x+.153]:
                        rod("bolt",(xx,y,.946),(xx,y,.973),.017,6)
        for z in [-.67,.67]:
            section("patina",[(0,0),(.44,0),(.44,-.43)],(1.02*s,2.97,z),.26,ry(0 if s>0 else pi))
    # Folded extraction hood, rolled lip and the two hold-down rolls in the throat.
    bridge("slate",[[V((x*s,y,-z*t)) for s,t in [(-1,-1),(1,-1),(1,1),(-1,1)]]
                     for y,x,z in [(2.885,1.793,1.016),(3.55,1.793,1.016),(3.963,.84,.686)]])
    for s in SIDES:
        box("iron",(0,3.548,s*1.031),(3.61,.072,.075),.006)
        box("ochre",(0,2.94,s*1.036),(3.585,.162,.126),.018)
        rod("iron",(-1.23,2.535,.54*s),(1.23,2.535,.54*s),.213,28)
        for i in range(12):
            x = -.99+.18*i
            rod("turned",(x-.017,2.535,.54*s),(x+.017,2.535,.54*s),.226,24)
        for x in [-1.55,-1.18,1.18,1.55]:
            rod("bolt",(x,3.3,s*1.01),(x,3.3,s*1.049),.026,6)
        box("iron",(s*1.804,3.26,0),(.054,.492,1.55),.014)
        box("patina",(s*1.838,3.26,0),(.028,.456,1.51),.008)
        for i in range(9):
            box("iron",(s*1.86,3.26,i*.13-.52),(.026,.29,.041),.005,rz(-.18*s))


def drive():
    group("drive")
    # Transverse reduction box, longitudinal finned motor on a slotted saddle.
    box("iron",(0,.32,0),(.462,.119,1.448),.014)
    for z in [-.54,.54]:
        box("iron",(0,.156,z),(.36,.309,.126),.01)
        box("patina",(0,.031,z),(.439,.056,.248),.005)
    box("patina",(0,.668,.41),(.423,.62,.48),.049)
    lathe("iron",(0,.925,.42),X,[(0,.21),(.231,.21),(.265,.174),(.274,.112)],32)
    rod("turned",(.258,.925,.42),(.297,.925,.42),.095)
    rod("iron",(-.49,.94,.42),(-.04,.94,.42),.084)
    for i in range(8):
        p = V((.23,.925+.175*cos(i*pi/4),.42+.175*sin(i*pi/4)))
        rod("bolt",p,p+.026*X,.016,6)
    p = V((0,.618,.18))
    lathe("slate",p,-Z,[(0,.131),(.081,.176),(.145,.179),(.155,.153),(.59,.153),(.604,.183),(.72,.182),(.776,.151)],32)
    for i in range(22):
        R = rz(tau*i/22)
        box("slate",p+R@V((0,.16,-.381)),(.014,.058,.431),0,R)
    for i in range(8):
        box("iron",(0,.513+i*.03,-.598),(.177,.016,.014),.002)
    box("patina",(.136,.722,-.15),(.156,.191,.242),.016)
    badge(7,(.217,.72,-.15),.192,.091,ry(pi/2))
    bend("rubber",[(.135,.67,-.24),(.19,.31,-.52),(.13,.12,-.68),(-.485,.1,-.68)],.025,.084)
    for s in SIDES:
        box("slate",(s*.102,.425,-.16),(.083,.09,.414),.006)


def panel():
    group("console")
    box("iron",(0,.043,0),(.701,.086,.647),.015)
    box("patina",(0,.125,0),(.508,.095,.46),.012)
    for s in SIDES:
        for t in SIDES:
            rod("bolt",(.281*s,.08,.239*t),(.281*s,.117,.239*t),.028,6)
    box("patina",(0,.669,-.045),(.396,1.081,.342),.023)
    box("iron",(0,.676,.129),(.346,.911,.025),.009)
    box("enamel",(0,.68,.149),(.322,.882,.025),.01)
    for y in [.357,.957]:
        rod("turned",(-.152,y-.058,.165),(-.152,y+.058,.165),.014)
    rod("iron",(.115,.73,.153),(.115,.73,.188),.033)
    box("bolt",(.115,.713,.19),(.013,.054,.012))
    badge(7,(0,.95,.165),.208,.104)
    for i in range(5):
        box("iron",(0,.34+i*.039,.167),(.195,.014,.024),.003,rx(.41))
    for x in [-.11,.11]:
        rod("iron",(x,.923,-.256),(x,.923,-.2),.043,8)
        bend("rubber",[(x,.923,-.244),(x,-.0+.9,-.294),(x*.92,.16,-.282),(x*.9,.068,-.201)],.022,.056)
    # Sloped top at ~36 degrees. Controls and the gasket share the same datum.
    R = rx(-.946)
    p = V((0,1.477,.032))
    section("patina",[(-.321,1.155),(.32,1.155),(.32,1.685),(-.321,1.235)],(0,0,0),.684,ry(pi/2))
    for m,d,h,w,t in [("iron",-.022,.811,.724,.055),("enamel",.008,.786,.703,.029),("slate",.026,.707,.638,.018)]:
        box(m,p+R@V((0,0,d)),(w,h,t),.011,R)
    def at(x,y,z): return p+R@V((x,y,z))
    for s in SIDES:
        for t in SIDES:
            rod("turned",at(s*.329,t*.365,.022),at(s*.329,t*.365,.033),.012,8)
    badge(0,at(0,.241,.037),.485,.156,R)
    for i,x in enumerate([-.216,-.053,.089]):
        badge(1+i,at(x,-.024,.037),.119,.047,R)
        lathe("turned",at(x,-.128,.034),R@Z,[(0,.052),(.012,.054),(.022,.045)],28)
        rod("rubber",at(x,-.128,.055),at(x,-.128,.07),.041,24)
        lathe(["signal","enamel","jade"][i],at(x,-.128,.064),R@Z,
              [(0,.032),(.021,.052),(.052,.051),(.058,.045)] if not i else [(0,.034),(.019,.034),(.022,.031)],28)
    badge(4,at(.211,.07,.037),.168,.081,R)
    lathe("iron",at(.213,-.062,.036),R@Z,[(0,.068),(.016,.066),(.019,.047),(.067,.041)],24)
    box("enamel",at(.213,-.036,.104),(.008,.026,.006),.001,R)
    for x in [-.219,-.145,-.071]:
        rod("rubber",at(x,.072,.034),at(x,.072,.048),.023,20)
        rod("ochre" if x<-.21 else "jade",at(x,.072,.047),at(x,.072,.057),.016,20)


def duct():
    group("exhaust")
    # Centrelines share a swept section through the elbows.
    bend("zinc",[(-2,3.87,1),(-2,5.1,1),(10.58,5.1,1),(12,6.6,1),(12,12,1),(14.1,12,1)],.42,.91,36)
    rod("iron",(-2,3.93,1),(-2,4.067,1),.478,36)
    for x in [-1.11,.19,2.38,4.62,6.86,9.1,10.29]:
        lathe("bolt",(x,5.1,1),X,[(-.063,.418),(-.045,.448),(.045,.448),(.063,.418)],32)
        box("iron",(x,5.54,1),(.123,.093,.186),.006)
        if x in [.19,4.62,9.1]:
            for side in SIDES:
                rod("iron",(x,5.09,1+side*.44),(x,6.34,1+side*.44),.022)
                box("iron",(x,6.33,1+side*.44),(.144,.097,3.04),.005)
    for y in [7.43,9.13,10.82]:
        rod("iron",(12,y,1),(12,y+.087,1),.453,32)
        beam("iron",(12,y,1),(14.1,y,.04),.112,.122)


def bark(seed):
    group("log_"+str(seed))
    n = 40
    loops = []
    for j in range(12):
        t = j/11
        ringpts = []
        for i in range(n):
            a = tau*i/n
            r = (.377+.016*t+.006*cos(5*a+seed)+.004*sin(8*a+4*t)+.003*cos(17*a+seed))
            ringpts.append(V((cos(a)*r+.012*sin(t*pi*2),sin(a)*r,(t-.5)*8.6)))
        loops.append(ringpts)
    bridge("rind",loops,False,lambda i,j:(i/n*1.5+seed*.27,7.3*j/11))
    for end,loop in [(-1,loops[0]),(1,loops[-1])]:
        inside = [V((p.x*.927,p.y*.927,p.z+.002*end)) for p in loop]
        bridge("ironwood",[loop,inside] if end>0 else [inside,loop],False)
        order = list(range(n))[::end]
        part("endgrain",inside,[order],[[(.5+inside[i].x*1.24,.5+inside[i].y*1.24) for i in order]])
    for j in range(4):
        a = seed+j*2.47
        dir = V((cos(a),sin(a),0))
        p = dir*.342+Z*(j*1.81-2.81)
        if dir.y>-.5:
            rod("rind",p,p+dir*.076,.095,16,.054)
            rod("oak",p+dir*.076,p+dir*.078,.046,16)


def chips():
    import random
    rng = random.Random(1407)
    group("sweepings")
    for i in range(370):
        x = rng.gauss(0,.18)
        z = rng.gauss(0,.52)
        d = rng.uniform(.01,.086)
        section("ironwood" if i%4 else "oak",[(-d*.55,0),(d*.37,-.005),(d*.55,.006),(-d*.3,.009)],
                (x,.005+rng.random()*.006,z),.005,ry(i*2.4)@rx(-1.55))


roll()
trestle()
housing()
drive()
panel()
duct()
chips()
for i in range(3):
    bark(i)
save("timberworks.glb")
