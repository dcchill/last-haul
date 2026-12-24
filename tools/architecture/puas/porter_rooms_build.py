"""Counter equipment and service hardware bolted to a lodge's existing joinery."""
from math import pi
from city_build import X,Y,Z,local,ry,rz,box,rod,lathe,ring,bend,group
from trade_interiors import print_ink


def legend(word,at,width,h=.018,ink="cast",font="Sans"):
    print_ink(ink,word,at,width,h,font,.001)


def fastener(x,y,z):
    rod("steel",(x,y,z-.003),(x,y,z+.002),.008,10)
    box("soot",(x,y,z+.0025),(.011,.002,.001),0,rz(.583))


def plunger():
    """Small brass hotel bell with a thumb-polished stem and dark base."""
    lathe("walnut",(0,0,0),Y,[(0,.097),(.006,.099),(.012,.099),(.021,.089),
          (.024,.075),(.026,.043)],24)
    ring("gilt",(0,.014,0),Y,.096,.0026,24)
    rod("cast",(0,.022,0),(0,.078,0),.024,12)
    lathe("gilt",(0,.031,0),Y,[(.003,.079),(0,.084),(.004,.087),(.016,.083),
          (.039,.072),(.056,.055),(.063,.041),(.067,.027),(.068,.016)],32)
    lathe("steel",(0,.098,0),Y,[(0,.011),(.018,.009),(.021,.023),(.028,.024),(.031,.019)],20)


def test_set():
    """The old electromagnetic sounder is set upright in a bench vise stand."""
    box("cast",(0,.019,0),(.392,.038,.284),.007)
    box("walnut",(0,.257,-.067),(.356,.458,.049),.008)
    box("umber",(0,.255,-.038),(.328,.428,.016),.004)
    for s in (-1,1):
        for h in (.072,.443):
            fastener(.142*s,h,-.029)
        box("steel",(s*.134,.066,-.003),(.03,.057,.064),.004)
        # Two wrapped field coils and their projecting contacts.
        x=s*.044
        rod("cast",(x,.061,.051),(x,.198,.051),.021,12)
        for y in (.065,.177):
            rod("cast",(x,y,.051),(x,y+.011,.051),.037,18)
        rod("wine",(x,.075,.051),(x,.178,.051),.031,20)
        for j in range(7):
            ring("umber",(x,.084+j*.013,.051),Y,.031,.0022,16)
        box("steel",(x,.099,.004),(.054,.021,.078),.002)
        bend("wine",[(s*.044,.088,.072),(s*.107,.062,.069),(s*.136,.072,.022)],.004,.013,8)
    # The striker clears the rim. Its brass hex nut fixes the center bolt.
    rod("steel",(0,.343,-.056),(0,.343,.087),.017,16)
    lathe("gilt",(0,.343,-.012),Z,[(.004,.109),(0,.114),(.008,.117),(.021,.114),
          (.041,.103),(.063,.078),(.077,.047),(.082,.027),(.082,.016)],28)
    rod("cast",(0,.343,.063),(0,.343,.087),.024,6)
    box("steel",(-.073,.203,.017),(.019,.023,.104),.002)
    rod("steel",(-.079,.2,.067),(.073,.2,.067),.009,10)
    rod("steel",(.033,.194,.066),(.065,.224,.033),.004,10)
    rod("cast",(.065,.224,.013),(.065,.224,.045),.012,12)
    box("cream",(0,.018,.143),(.182,.027,.004),.001)
    legend("LOBBY   3A",(0,.018,.146),.139,.016)


def indicator(labels):
    """A gravity-drop indicator. Each call releases a numbered brass flag."""
    box("walnut",(0,0,.047),(1.017,.826,.102),.011)
    box("umber",(0,.005,.101),(.957,.747,.027),.006)
    box("cast",(0,.009,.118),(.898,.694,.016),.005)
    for s in (-1,1):
        box("walnut",(0,.395*s,.084),(1.073,.063,.177),.008)
        box("gilt",(0,.346*s,.127),(.904,.006,.008),.002)
        for j in (-1,1):fastener(.433*s,.315*j,.127)
    legend("HOUSE   CALLS",(0,.243,.128),.586,.068,"cream","Serif")
    for i,name in enumerate(labels):
        x=.158*(i-(len(labels)-1)/2)
        box("gilt",(x,.046,.135),(.145,.184,.019),.003)
        box("soot",(x,.052,.145),(.126,.168,.012),.002)
        box("wine" if name=="3A" else "pine",(x,.055,.152),(.109,.137,.006),.001)
        legend(name,(x,.054,.156),.084,.048,"cream")
        rod("steel",(x,-.131,.12),(x,-.131,.153),.026,16)
        rod("gilt",(x,-.131,.15),(x,-.131,.174),.018,12)
    box("gilt",(0,-.251,.129),(.513,.071,.009),.002)
    legend("PUSH   TO   RESET",(0,-.251,.135),.389,.032)
    # A screwed junction above the molding and a clipped surface conduit.
    rod("cast",(.299,.407,.024),(.299,1.131,.024),.015,12)
    for h in (.539,.899):
        box("steel",(.299,h,.021),(.075,.025,.05),.004)
    box("cast",(.299,1.144,.044),(.159,.132,.098),.009)
    for x in (.238,.36):
        fastener(x,1.144,.093)


def pigeonholes(labels):
    """One sorting tray per tenant. Files hang by brass pulls over a bottom rail."""
    box("walnut",(0,0,.019),(1.084,.818,.049),.008)
    for s in (-1,1):
        box("walnut",(.513*s,0,.11),(.039,.843,.232),.004)
        box("walnut",(0,.401*s,.11),(1.144,.045,.242),.005)
    box("walnut",(0,0,.111),(.03,.784,.219),.003)
    for h in (-.132,.129):
        box("umber",(0,h,.114),(1.047,.029,.209),.004)
    for i,name in enumerate([*labels,"OUT"]):
        x=(i%2-.5)*.506
        b=.145-.26*(i//2)
        for j in range((i*5+3)%7):
            box("linen" if j%3 else "cream",(x+.017*(j%3),b+.007+j*.013,.143),
                (.293,.013,.168),.002,ry(.036*j-.079))
        box("walnut",(x,b+.029,.213),(.47,.068,.023),.003)
        box("gilt",(x,b+.031,.229),(.17,.061,.012),.002)
        box("cream",(x,b+.031,.236),(.148,.046,.004))
        legend(name,(x,b+.031,.239),.115,.031)


def writing_set():
    # A short stack of receipted envelopes, the stamp pad and a rubber stamp.
    for j in range(4):
        with local((.013*j,.006+.011*j,.008*j),ry(.045*j-.128)):
            box("cream",(0,0,0),(.266,.012,.151),.002)
            box("wine",(-.109,.007,-.048),(.031,.002,.034),.001)
            for i in range(3):
                box("cast",(.012,.007,-.012+i*.012),(.097-.013*i,.002,.004))
    box("cast",(.256,.019,0),(.127,.038,.094),.004)
    box("pine",(.256,.039,0),(.111,.005,.086),.001)
    box("walnut",(.253,.053,0),(.084,.021,.061),.003)
    lathe("wine",(.253,.061,0),Y,[(0,.018),(.029,.014),(.043,.026),(.059,.027),(.066,.02)],12)


def joinery(p):
    """All additions bear on existing desk tops or project from the office wall."""
    group("Concierge")
    items={f["id"]:f for f in p["fixtures"]}
    call="bell_samples" in items
    floor=next(r for r in p["rooms"] if r["id"]=="office")
    with local((floor["rect"][2]-.004,1.749,-3.353),ry(-pi/2)):
        (indicator if call else pigeonholes)(list(p["directory"].values()))
    x,_,z=items["manager"]["at"]
    with local((x+.872,1.02,z+.197 if call else z-.226)):
        plunger()
    # Riveted, enamelled department plate on the customer side.
    # Fasteners run through the raised center panel.
    with local((x,.622,z+.477)):
        box("gilt",(0,0,.009),(.548,.236,.023),.006)
        box("pine" if call else "wine",(0,0,.021),(.514,.207,.009),.003)
        legend("NIGHT" if call else "RENT",(0,.039,.027),.351,.071,"cream","Serif")
        legend("PORTER" if call else "OFFICE",(0,-.048,.027),.322,.056,"cream")
        for i in (-1,1):
            for j in (-1,1):
                fastener(.245*i,.083*j,.026)
    if call:
        a,_,b=items["bell_samples"]["at"]
        with local((a+.043,.9,b),ry(pi/2+.127)):
            test_set()
    else:
        a,_,b=items["rent_books"]["at"]
        with local((a+.056,.7875,b+.641),ry(pi/2)):
            writing_set()
