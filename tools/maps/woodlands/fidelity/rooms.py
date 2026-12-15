"""Joinery, padded seating, food service, storage and medical furnishings."""
from forms import *


def pillow(m,p,size,yaw=0,soft=.16):
    # Seamed elliptical loft. Puckering increases at the perimeter, not the crown.
    a,b,c = [d*.5 for d in size]
    loops = []
    for j,(h,k) in enumerate([(-1,.36),(-.93,.78),(-.71,.93),(-.42,.995),(0,1),(.5,.984),(.81,.914),(.97,.66),(1,.38)]):
        row = []
        for i in range(36):
            t = i*tau/36
            x,z = cos(t),-sin(t)
            ripple = sin(7*t+p[0]*5)*sin(13*t+p[2])
            def squircle(v):
                return (abs(v)**soft if v>0 else -abs(v)**soft)*k*(1+ripple*.03*soft)
            row.append(V(p)+ry(yaw)@V((a*squircle(x),b*(h+ripple*.063*k*k),c*squircle(z))))
        loops.append(row)
    bridge(m,loops)
    sweep("linen" if m=="linen" else m,loops[4],min(.004,b*.057),6,True)


def pull(x,y,z,w=.145,m="bolt",vertical=False):
    a = Y if vertical else X
    p = V((x,y,z))
    bend(m,[p-a*w/2,p-a*w/2+Z*.036,p+a*w/2+Z*.036,p+a*w/2],.009,.026)


def drawers(p,w,h,d,rows,finish="oak",frame="walnut",doors=0):
    x,y,z = p
    front = z+d/2
    box(frame,(x,y+h/2,z),(w,h,d),.009)
    for i in range(rows):
        q = y+(i+.5)*h/rows
        box(finish,(x,q,front+.013),(w-.021,h/rows-.013,.032),.006)
        pull(x,q+.017,front+.025,w*.4,"brass" if finish in ["oak","walnut"] else "bolt")
    for i in range(doors):
        dx = x+((i+.5)/doors-.5)*w
        box(finish,(dx,y+h/2,front+.014),(w/doors-.012,h-.022,.036),.006)
        box(frame,(dx,y+h/2,front+.032),(w/doors-.088,h-.113,.014),.005)
        box(finish,(dx,y+h/2,front+.04),(w/doors-.107,h-.134,.009),.003)
        pull(dx+(w/doors/2-.059)*(-1 if i%2 else 1),y+h*.51,front+.043,.173,vertical=True)


def bench():
    group("shopbench")
    for s in SIDES:
        for t in SIDES:
            x,z = s*1.084,t*.319
            box("iron",(x,.424,z),(.073,.797,.073),.006)
            box("bolt",(x,.026,z),(.118,.048,.118),.005)
            beam("iron",(x,.36,z),(s*.779,.802,z),.04,.045)
        drawers((s*.751,.449,0),.573,.355,.637,2,"patina","slate")
        box("slate",(s*1.079,.184,0),(.048,.081,.626))
    box("slate",(0,.16,-.296),(2.178,.151,.047),.005)
    box("iron",(0,.799,0),(2.34,.055,.762))
    for i in range(5):
        box("oak",(0,.862,i*.163-.326),(2.449,.076,.162),.004)
    box("turned",(0,.869,.404),(2.45,.049,.019))
    box("walnut",(0,.938,-.382),(2.45,.099,.051),.005)
    for s in SIDES:
        badge(12,(s*.748,.513,.35),.102,.046)


def domestic():
    for name,w,cover in [("bed_double",1.64,"denim"),("bed_single",1.04,"mosscloth")]:
        group(name)
        for s in SIDES:
            for t in SIDES:
                x = s*(w/2-.064)
                lathe("walnut",(x,0,t*.962),Y,[(0,.05),(.08,.052),(.12,.039),(.23,.054),(.29,.05),(.33,.066),(.45 if t>0 else 1.156,.057)])
            box("oak",(s*(w/2-.029),.29,0),(.054,.201,1.928),.008)
            box("walnut",(0,.311,s*.97),(w-.183,.174,.056))
        box("oak",(0,.784,-.982),(w-.155,.681,.047),.01)
        for i in range(5):
            box("walnut",((i-2)*(w-.231)/5,.77,-.95),((w-.255)/5,.561,.029),.005)
        box("oak",(0,1.144,-.979),(w,.073,.103),.014)
        pillow("linen",(0,.438,0),(w-.076,.233,1.94),soft=.078)
        pillow(cover,(0,.578,.287),(w-.044,.12,1.474),soft=.074)
        box("linen",(0,.637,-.36),(w-.092,.034,.164),.015)
        for x in ([-.34,.335] if w>1.5 else [0]):
            pillow("linen",(x,.623,-.682),(.683,.201,.439),.07-x*.33,.37)
    group("sofa")
    box("denim",(0,.292,0),(1.965,.336,.871),.095)
    box("denim",(0,.559,-.356),(1.973,.692,.213),.085,rx(-.092))
    for s in SIDES:
        for t in SIDES:
            box("walnut",(.847*s,.077,t*.31),(.093,.158,.101),.017)
        box("denim",(.882*s,.447,.023),(.249,.592,.874),.098,steps=5)
    for i in [-1,0,1]:
        pillow("denim",(i*.503,.461,.119),(.5,.152,.661))
        box("denim",(i*.511,.7,-.182),(.508,.457,.251),.095,rx(-.14),5)
        for s in SIDES:
            rod("denim",(i*.511+s*.101,.721,-.082),(i*.511+s*.101,.721,-.047),.019)
    for name,w,h,d,rows in [("nightstand",.5,.56,.45,2),("dresser",1.2,.934,.475,4),("wardrobe",1.22,2,.591,0)]:
        group(name)
        drawers((0,.094,0),w-.023,h-.131,d,rows,doors=0 if rows else 2)
        box("walnut",(0,h-.022,0),(w,.052,d+.065),.011)
        box("walnut",(0,.083,0),(w-.015,.054,d+.022),.007)
        for s in SIDES:
            for t in SIDES:
                box("walnut",(s*(w*.5-.06),.035,t*(d*.5-.041)),(.078,.07,.082),.009)
        if name=="dresser":
            box("walnut",(0,1.322,-.199),(.998,.811,.055),.012)
            box("mirror",(0,1.326,-.167),(.902,.718,.016),.005)
    for name,w,h,d in [("dining_table",1.597,.77,.882),("coffee_table",1.104,.44,.604)]:
        group(name)
        box("oak",(0,h-.023,0),(w,.046,d),.012)
        for s in SIDES:
            box("walnut",(0,h-.09,s*(d/2-.084)),(w-.135,.099,.031))
            box("walnut",(s*(w/2-.08),h-.09,0),(.033,.099,d-.125))
            for t in SIDES:
                x,z = s*(w/2-.084),t*(d/2-.084)
                lathe("walnut",(x,0,z),Y,[(0,.031),(.028,.038),(.076,.029),(h-.23,.043),(h-.21,.05),(h-.179,.04),(h-.037,.048)])
        if name=="coffee_table":
            box("oak",(0,.163,0),(w-.142,.031,d-.131),.006)
            badge(25,(.14,.442,-.04),.244,.154,ry(.31)@rx(-pi/2))
        else:
            for t in SIDES:
                for x in [-.478,.478]:
                    z = .563*t
                    box("oak",(x,.441,z),(.405,.051,.423),.017)
                    for s in SIDES:
                        for j in SIDES:
                            beam("walnut",(x+.167*s,0,z+.166*j),(x+.143*s,.445,z+.153*j),.04,.04,.005)
                        beam("walnut",(x+.16*s,.419,z+.159*t),(x+.16*s,.987,z+.235*t),.04,.04)
                    for y in [.643,.813,.929]:
                        box("oak",(x,y,z+(.159+(y-.419)*.134)*t),(.326,.073,.034),.008,rx(.128*t))
            lathe("ivory",(-.439,.77,.092),Y,[(0,.079),(.007,.083),(.025,.125),(.031,.12),(.012,.079)],24)
    group("bench")
    for s in SIDES:
        for t in SIDES:
            box("iron",(.689*s,.206,.195*t),(.059,.412,.071),.007)
        bend("iron",[(s*.694,.329,.209),(s*.694,.639,.194),(s*.694,.626,-.209),(s*.694,.374,-.209)],.023)
        beam("iron",(s*.694,.4,-.168),(s*.694,.845,-.279),.056,.049)
        box("iron",(s*.694,.374,0),(.076,.043,.507))
    for j in range(4):
        box("oak",(0,.428,j*.132-.191),(1.8,.053,.121),.012)
    for j in range(3):
        box("oak",(0,.567+j*.123,-.174-j*.032),(1.8,.109,.051),.009,rx(-.24))
    group("diner_booth")
    for s in SIDES:
        box("walnut",(0,.314,.816*s),(1.297,.577,.471),.022)
        box("walnut",(0,.793,1.01*s),(1.284,.663,.094),.031)
        box("hide",(0,.543,.731*s),(1.297,.154,.503),.064)
        for i in range(6):
            box("hide",((i-2.5)*.211,.824,.881*s),(.209,.575,.166),.058,rx(.109*s))
    rod("iron",(0,0,0),(0,.739,0),.079)
    rod("iron",(0,0,0),(0,.039,0),.243,32)
    box("turned",(0,.747,0),(1.177,.055,.737),.017)
    box("oak",(0,.771,0),(1.169,.023,.729),.008)


def appliances():
    group("kitchen_counter")
    for i in [-1,0,1]:
        x = .803*i
        drawers((x,.09,0),.796,.765,.566,0,"oak","walnut",2)
        drawers((x,1.448,-.118),.796,.64,.328,0,"walnut","oak",2)
    box("walnut",(0,.05,0),(2.329,.099,.489))
    box("ivory",(0,.871,0),(2.43,.064,.653),.012)
    box("ivory",(0,.95,-.279),(2.42,.137,.054))
    box("bolt",(.63,.906,0),(.657,.018,.406),.008)
    box("iron",(.63,.915,0),(.565,.009,.324),.004)
    bend("turned",[(.65,.916,-.223),(.65,1.224,-.223),(.65,1.224,.028),(.65,1.144,.028)],.021,.109,16)
    for x in [.531,.768]:
        rod("bolt",(x,.892,-.222),(x,.983,-.222),.036)
    group("stove")
    box("iron",(0,.458,-.024),(.74,.879,.548),.034)
    box("enamel",(0,.451,.251),(.722,.574,.051),.018)
    box("smoke",(0,.431,.282),(.611,.388,.026),.011)
    pull(0,.685,.278,.575)
    box("enamel",(0,.814,.251),(.731,.144,.062),.014)
    for i in range(5):
        x = .135*(i-2)
        rod("rubber",(x,.814,.281),(x,.814,.323),.044,24)
        box("ivory",(x,.838,.324),(.006,.021,.006),0)
    box("enamel",(0,.907,-.012),(.761,.064,.619),.015)
    for s in SIDES:
        for t in SIDES:
            p = V((s*.184,.94,t*.134-.021))
            rod("iron",p,p+Y*.014,.12,28)
            for k in range(4):
                ring("rubber",p+Y*.017,Y,.029+k*.022,.006,24)
    group("fridge")
    box("iron",(0,.894,-.015),(.728,1.788,.593),.029)
    for y,h in [(.646,1.104),(1.503,.577)]:
        box("enamel",(0,y,.323),(.738,h,.112),.036)
        pull(-.297,y+.35 if y<1 else 1.384,.379,.236,vertical=True)
        for t in SIDES:
            rod("bolt",(.358,y+t*(h/2-.054)-.039,.285),(.358,y+t*(h/2-.054)+.039,.285),.019)
    for i in range(5):
        box("iron",(0,.018+i*.015,.301),(.648,.007,.039),0)
    box("enamel",(0,.944,-.081),(.75,1.712,.548),.028)
    badge(18,(.19,1.642,.381),.197,.098)


def clinical():
    for name in ["cot","gurney"]:
        group(name)
        roll = name=="gurney"
        h = .697 if roll else .404
        for s in SIDES:
            x = s*.291
            rod("bolt",(x,h,-.935),(x,h,.935),.021)
            for t in SIDES:
                if roll:
                    bend("bolt",[(x,.194,t*.695),(x,h,t*.695),(0,h,t*.695)],.019)
                    box("iron",(x,.15,t*.695),(.049,.101,.093))
                    rod("rubber",(x-.023,.071,t*.695),(x+.023,.071,t*.695),.071,24)
                    rod("bolt",(x-.026,.071,t*.695),(x+.026,.071,t*.695),.032)
                    bend("bolt",[(x,h,t*.479),(x,h+.157,t*.479),(x,h+.157,t*.073),(x,h,t*.073)],.015)
                else:
                    a,b = (x,0,t*.792),(-x,h,t*.673)
                    rod("iron",a,b,.016)
                    rod("rubber",a,V(a).lerp(V(b),.083),.024)
            if roll:
                rod("iron",(x,.239,-.701),(x,.239,.701),.022)
        box("ivory" if roll else "mosscloth",(0,h-.012,0),(.577,.045,1.87),.012)
        pillow("linen" if roll else "denim",(0,h+.047,.115),(.561,.109,1.516),soft=.084)
        pillow("linen",(0,h+.066,-.675),(.456,.137,.367),-.059,.32)
    group("privacy_screen")
    for i in [-1,0,1]:
        x = i*.574
        for s in SIDES:
            bend("bolt",[(x+s*.281,.107,0),(x+s*.281,1.74,0),(x,1.74,0)],.015)
            rod("rubber",(x+s*.219,.052,-.024),(x+s*.219,.052,.024),.05)
            box("iron",(x+s*.232,.102,0),(.137,.057,.135))
        for j in range(31):
            a = (j-15)*.0178
            z = .024*sin(j*1.217+i)
            b = .024*sin((j+1)*1.217+i)
            box("surgical",(x+a,.957,(z+b)/2),(.001+sqrt(.0178**2+(z-b)**2),1.43,.006),0,ry(-atan2(b-z,.0178)))
            if j%5==0:
                ring("bolt",(x+a,1.703,0),X,.046,.005,14)


def build():
    bench()
    domestic()
    appliances()
    clinical()
