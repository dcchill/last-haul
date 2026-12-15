"""Valley installations. Local origin at the original fixture or floor point."""
import sys
from pathlib import Path
sys.dont_write_bytecode = True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from forms import *
from rooms import pull


def filter_vessel():
    group("scrubber")
    lathe("slate",V(),Y,[(0,.417),(.086,.417),(.09,.36),(.255,.36)],40)
    lathe("zinc",V(),Y,[(.182,.344),(.223,.384),(.28,.405),(2.157,.405),(2.202,.385),
          (2.262,.385),(2.362,.331),(2.429,.256),(2.48,.132),(2.526,.119)],40)
    for y in [.275,1.92,2.188,2.268]:
        lathe("iron",(0,y,0),Y,[(0,.391),(.005,.426),(.035,.426),(.041,.39)],36)
    for i in range(12):
        p = ry(i*tau/12)@Z*.41
        rod("bolt",p+Y*2.179,p+Y*2.322,.022,6)
    # Inspection port with seated gasket, handle and spindle gauge.
    lathe("iron",(0,.717,.362),Z,[(0,.157),(.07,.157),(.084,.193),(.111,.193)],32)
    rod("bolt",(0,.717,.472),(0,.717,.493),.145,24)
    pull(0,.716,.49,.174,"iron")
    bend("oxide",[(.131,1.963,.313),(.131,1.963,.523),(.131,1.578,.523)],.022)
    rod("iron",(.131,1.632,.5),(.131,1.632,.574),.095,32)
    rod("ivory",(.131,1.632,.57),(.131,1.632,.579),.079,32)
    for j in range(11):
        R = rz(j*.441-2.205)
        box("iron",V((.131,1.632,.58))+R@Y*.062,(.005,.014,.002),0,R)
    beam("signal",(.131,1.632,.582),(.095,1.684,.582),.006,.004,0)
    box("iron",(0,1.29,.399),(.327,.155,.028),.006)
    badge(8,(0,1.29,.416),.309,.141)


def rack():
    group("exchange")
    for s in SIDES:
        box("slate",(s*.38,1.09,0),(.044,2.153,.942),.007)
        box("bolt",(s*.341,1.08,.427),(.033,2.122,.067),.005)
        box("slate",(0,1.085+s*1.041,0),(.753,.088,.941),.009)
    box("iron",(0,1.085,-.063),(.719,2.134,.792),.008)
    for k in range(9):
        y = .27+.2*k
        box("iron",(0,y,.421),(.636,.193,.179),.005)
        box("zinc" if k%3==0 else "slate",(0,y,.515),(.658,.174,.021),.004)
        for s in SIDES:
            pull(s*.291,y,.521,.114,"bolt",True)
        for j in range(6):
            p = V((-.208+j*.056,y,.523))
            rod("bolt",p,p+Z*.018,.023,12)
            rod("rubber",p+.017*Z,p+Z*.024,.015,12)
        badge(10+k%2,(.199,y+.022,.528),.122,.055)
        for j in range(3):
            p = V((.178+j*.022,y-.036,.525))
            rod("jade" if j!=1 else "ochre",p,p+Z*.01,.007,12)
    for i in range(4):
        a = V((-.208+i*.056,1.67,.545))
        b = V((-.208+((i+2)%6)*.056,.47+i*.2,.545))
        bend(["oxide","rubber","ochre","rubber"][i],[a,a+Z*.121,a+V((-.044,-.191,.196)),
             b+V((-.029,-.116,.133)),b+Z*.068,b],.009,.108)
        for p in [a,b]:
            rod("iron",p,p+Z*.065,.017)
    box("iron",(0,2.149,0),(.74,.041,.7))


def fittings():
    group("isolator")
    box("slate",(0,.297,0),(.349,.594,.179),.019)
    box("rubber",(0,.297,.098),(.347,.59,.024),.007)
    box("enamel",(0,.298,.118),(.335,.574,.029),.008)
    badge(7,(0,.437,.135),.229,.104)
    rod("iron",(0,.219,.13),(0,.219,.149),.076,28)
    box("signal",(0,.221,.161),(.033,.119,.034),.008,rz(.385))
    for y in [.072,.437]:
        rod("bolt",(-.162,y,.119),(-.162,y+.092,.119),.013)
    for x in [-.096,.096]:
        rod("iron",(x,-.042,0),(x,.019,0),.037,8)
    group("shoe")
    box("iron",(0,.029,0),(.318,.047,.319),.005)
    for s in SIDES:
        box("iron",(0,.151,.09*s),(.164,.237,.014),.003)
        rod("bolt",(0,.202,.097*s),(0,.202,.121*s),.024,6)
        for t in SIDES:
            rod("bolt",(.119*t,.048,.118*s),(.119*t,.081,.118*s),.02,6)
    group("porcelain")
    lathe("ivory",V(),Y,[(0,.049),(.049,.049),(.055,.088),(.076,.091),(.099,.052),(.13,.052),
          (.139,.082),(.162,.079),(.181,.05),(.196,.049),(.221,.067),(.239,.058)],20)
    rod("iron",(0,-.115,0),(0,.019,0),.032)
    group("fluorescent")
    section("enamel",[(-.131,-.041),(-.074,.047),(.074,.047),(.131,-.041),(.109,-.045),
             (.061,.017),(-.061,.017),(-.109,-.045)],(0,0,0),1.388,ry(pi/2))
    for s in SIDES:
        box("iron",(s*.674,-.013,0),(.047,.133,.253),.008)
        for t in SIDES:
            box("bolt",(s*.514,.055,t*.052),(.057,.053,.047),.005)
            rod("slate",(s*.601,-.056,t*.057),(s*.673,-.056,t*.057),.036)
    group("arc")
    # Pressed parabolic receiver rather than a truncated cone.
    lathe("enamel",V(),Z,[(0,.449),(.11,.705),(.24,1.073),(.429,1.397),(.48,1.45),(.512,1.44),
          (.314,1.037),(.157,.647),(.087,.294),(.078,.039)],48)
    rod("iron",(0,0,0),(0,0,.136),.133)
    rod("slate",(0,0,.947),(0,0,1.23),.124)
    for i in range(3):
        rod("zinc",rz(tau*i/3)@X*1.395+.471*Z,Z*1.101,.031)
    group("lit_frame")
    for s in SIDES:
        box("iron",(s*.269,0,0),(.032,.273,.15),.009)
        for t in SIDES:
            box("bolt",(s*.154,.092*t,.089),(.028,.024,.055))
    for i in range(10):
        rod("iron",(-.238+.053*i,-.112,.114),(-.238+.053*i,.112,.114),.006,8)
    group("saddle")
    for s in SIDES:
        box("iron",(s*.18,.085,0),(.024,.17,.347),.004)
        for t in SIDES:
            rod("bolt",(s*.183,.121,.096*t),(s*.214,.121,.096*t),.023,6)
    box("slate",(0,.019,0),(.548,.038,.494),.007)
    for x in [-.231,.231]:
        for z in [-.209,.209]:
            rod("bolt",(x,.037,z),(x,.072,z),.022,6)


def build():
    filter_vessel()
    rack()
    fittings()


if __name__=="__main__":
    build()
    save("sitework.glb")
