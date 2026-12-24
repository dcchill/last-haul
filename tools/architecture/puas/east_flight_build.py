"""Enclosed straight runs on East Main, from the submitted Richmond album.

Mutual Building 46 supplies the pale spindle work under dark lacquer. Masons
Hall 02 sets the paired guards. Columbian Block 05 shows a bolted iron nose.
Ellet Todd Lawrence 03 supplies the workshop's heavy string and saddle bolts.
Preserve the common walking plane, rise, tread depth and lighting positions.
"""
from math import atan2, cos, hypot, pi, sin, tau
from city_build import (V, Y, Z, SIDES, rx, ry, beam, bend, box, group, lathe,
                        local, ring, rod, section, solid, stock)


def post(kind):
    if kind=="works":
        # A socket with four anchors takes the returned steel pipe.
        box("cast",(0,.011,0),(.156,.023,.156),.005)
        lathe("steel",(0,0,0),Y,[(.021,.06),(.032,.056),(.051,.046),(.17,.044),
              (.18,.05),(.201,.049),(.204,.036)],16)
        for s in SIDES:
            for t in SIDES:
                rod("steel",(.057*s,.021,.057*t),(.057*s,.036,.057*t),.012,6)
        return
    if kind=="hall":
        box("cream",(0,.122,0),(.149,.244,.149),.005)
        lathe("cream",(0,0,0),Y,[(.221,.071),(.247,.088),(.266,.084),(.299,.053),
              (.386,.069),(.432,.069),(.669,.036),(.803,.029),(.82,.053),
              (.852,.047),(.869,.034),(.899,.068),(.915,.066)],24)
        box("cream",(0,.995,0),(.139,.17,.139),.004)
        box("walnut",(0,1.082,0),(.179,.035,.179),.008)
        lathe("gilt",(0,1.099,0),Y,[(0,.061),(.014,.063),(.043,.037),(.067,.015),(.069,.002)],24)
        return
    # Mortised box posts with framed inset panels on the principal faces.
    body,edge=("pine","gilt") if kind=="club" else ("walnut","wood")
    box(body,(0,.543,0),(.131,1.086,.131),.005)
    for y,w,h,m in ((.097,.153,.194,body),(.207,.169,.033,edge),(.912,.15,.022,edge),
                     (1.084,.175,.044,body),(1.109,.165,.012,edge),(1.129,.143,.034,body)):
        box(m,(0,y,0),(w,h,w),.005)
    for i in range(4):
        with local((0,0,0),ry(i*pi/2)):
            for s in SIDES:
                box(edge,(s*.042,.561,.068),(.008,.583,.008),.002)
                box(edge,(0,.561+s*.287,.068),(.079,.008,.008),.002)
            if kind=="club":
                ring("gilt",(0,.988,.067),Z,.036,.007,18)
            else:
                rod("gilt",(0,.988,.064),(0,.988,.074),.015,10)


def sconce(kind):
    """Opal light centered over the existing sill bracket."""
    group("Lighting")
    if kind=="works":
        box("cast",(0,.114,.042),(.183,.299,.083),.022)
        bend("steel",[(0,.21,.063),(0,.21,.244),(0,.162,.244)],.021,.027)
        lathe("cast",(0,0,.244),Y,[(.16,.121),(.171,.124),(.19,.067),(.197,.028)],24)
        lathe("opal",(0,0,.244),Y,[(-.057,.014),(-.041,.048),(-.009,.067),
              (.11,.069),(.153,.061),(.164,.047)],24)
        for j in range(6):
            a=tau*j/6
            bend("cast",[(.078*cos(a),.163,.244+.078*sin(a)),(.078*cos(a),-.075,.244+.078*sin(a)),
                         (0,-.075,.244)],.005,.049,6)
        for h in (-.014,.093):
            ring("cast",(0,h,.244),Y,.078,.006,18)
        return
    trim="cast" if kind=="flat" else "gilt"
    lathe(trim,(0,0,0),Z,[(0,.108),(.019,.113),(.03,.096),(.049,.061),(.063,.031)],24)
    bend(trim,[(0,0,.031),(0,0,.244),(0,.067,.244)],.015,.047)
    if kind=="hall":
        # Flared schoolhouse glass over a spun socket.
        lathe("opal",(0,0,.244),Y,[(.031,.049),(.069,.057),(.112,.124),(.146,.142),
              (.176,.144),(.199,.119),(.219,.074),(.229,.036),(.234,.006)],28)
        ring(trim,(0,.165,.244),Y,.144,.005)
    elif kind=="club":
        lathe("opal",(0,0,.244),Y,[(.023,.058),(.068,.065),(.231,.119),(.244,.121)],24)
        for h,r in ((.238,.122),(.055,.064)):
            ring(trim,(0,h,.244),Y,r,.006,24)
        for j in range(6):
            a=tau*j/6
            rod(trim,(.064*cos(a),.054,.244+.064*sin(a)),(.122*cos(a),.238,.244+.122*sin(a)),.004,6)
    else:
        lathe("opal",(0,0,.244),Y,[(.022,.043),(.047,.072),(.194,.069),(.217,.059),(.234,.027)],20)
        for h in (.189,.205,.22):
            ring("gilt",(0,h,.244),Y,.071-(h-.189)*.55,.005,18)
    lathe(trim,(0,0,.244),Y,[(-.015,.021),(.004,.041),(.027,.069),(.048,.069)],22)


def flight(plan,kind):
    if kind not in ("hall","club","flat","works"):
        raise ValueError("Unknown straight flight "+kind)
    spec=plan["stairs"][0]
    left,end,right,front=spec["rect"]
    count=spec["steps"]
    width,run,rise=right-left,front-end,plan["floors"][1]["y"]
    if spec["travel"]!="-z" or plan["floors"][0]["y"]!=0 or width<1.4 or run<=0:
        raise ValueError("Expected a straight street flight")
    x=(left+right)/2
    tread,riser=run/count,rise/count
    angle=rx(atan2(rise,run))
    group("Stairs")
    solid("wood",V((x,rise/2,(end+front)/2))-angle@Y*.059,(width,.243,hypot(run,rise)),angle)
    works=kind=="works"
    string={"works":"cast","hall":"cream","flat":"wood","club":"pine"}[kind]
    for i in range(count):
        z,y=front-i*tread,(i+1)*riser
        stock("wood" if kind=="flat" else "walnut",(x,y-.027,z-tread/2+.013),(width-.115,.054,tread+.031),.005)
        stock(string,(x,y-riser*.5-.017,z-.019),(width-.119,riser-.029,.034),.003)
        if kind=="club":
            # Upholstered stair runner. Brass keepers press it into each junction.
            box("awning",(x,y+.004,z-tread/2+.018),(.953,.009,tread+.041),.004)
            box("awning",(x,y-riser/2,z+.034),(.953,riser+.007,.009),.003)
            rod("gilt",(x-.522,y-riser+.016,z+.047),(x+.522,y-riser+.016,z+.047),.011,12)
            for s in SIDES:
                box("linen",(x+s*.423,y+.009,z-tread/2+.018),(.017,.002,tread+.043),0)
                box("linen",(x+s*.423,y-riser/2,z+.039),(.017,riser+.012,.002),0)
                box("gilt",(x+s*.501,y-riser+.014,z+.045),(.029,.03,.039),.004)
        elif works:
            box("cast",(x,y+.004,z-.058),(width-.118,.009,.181),.003)
            box("steel",(x,y-.021,z+.032),(width-.118,.05,.009),.003)
            for j in range(4):
                box("steel",(x,y+.009,z-.035*j),(width-.212,.005,.008),.001)
            for s in SIDES:
                rod("steel",(x+s*(width/2-.129),y-.071,z-.009),(x+s*(width/2-.129),y-.071,z+.009),.016,6)
        elif kind=="hall":
            box("mat",(x,y+.003,z-.107),(width-.387,.007,.216),.003)
            rod("gilt",(left+.105,y-.019,z+.028),(right-.105,y-.019,z+.028),.011,12)
        else:
            rod("walnut",(left+.076,y-.022,z+.027),(right-.076,y-.022,z+.027),.018,14)
            for s in SIDES:
                rod("walnut",(x+s*.519,y+.001,z-.08),(x+s*.519,y+.003,z-.08),.009,10)
    for side in SIDES:
        u=x+side*(width/2-.055)
        beam(string,(u,-.041,front+.05),(u,rise-.041,end+.05),.095,.289,.006)
        section(string,[(front,0),(end,rise),(end,0)],(u,0,0),.064,ry(-pi/2))
        u-=.046*side
        grip="steel" if works else "walnut"
        radius=.031 if works else .041
        hand=[(u,.125 if works else 1.03,front+.099),(u,1.07,front+.099),
              (u,1.07,front),(u,rise+1.07,end),(u,rise+1.07,end-.105),
              (u,rise+(.125 if works else 1.03),end-.105)]
        bend(grip,hand,radius,.082,16)
        for i,z in enumerate((front+.099,end-.105)):
            with local((u,i*rise,z)):
                post(kind)
        if kind=="hall":
            beam("cream",(u,.997,front),(u,rise+.997,end),.068,.078)
            for i in range(count):
                y,z=(i+1)*riser,front-(i+.5)*tread
                lathe("cream",(u,y-.066,z),Y,[(0,.033),(.18,.033),(.21,.042),(.26,.026),
                      (.33,.033),(.67,.018),(.71,.028),(.786,.024),(.953,.031)],14)
        else:
            for i in range(1,count,4):
                y,z=.937+i*riser,front-i*tread
                trim="cast" if works else "gilt"
                rod(trim,(u,y,z),(u,y+.134,z),.015,12)
                rod(trim,(u,y,z),(u+.107*side,y,z),.016,12)
                rod(trim,(u+.073*side,y,z),(u+.105*side,y,z),.067,16)
                for b in SIDES:
                    rod("steel",(u+.078*side,y+.045*b,z),(u+.068*side,y+.045*b,z),.008,6)
        if kind=="club":
            beam("pine",(u+.055*side,.128,front),(u+.055*side,rise+.128,end),.042,.149)
            beam("pine",(u+.055*side,0.895,front),(u+.055*side,rise+0.895,end),.042,.089)
            for i in range(0,count+1,2):
                y,z=i*riser,front-i*tread
                box("pine",(u+.054*side,y+.511,z),(.041,.746,.057),.003)
    for i in range(3):
        with local((left+.012,2.37+i*rise*.36,front-.594-run*.3635*i),ry(pi/2)):
            sconce(kind)
