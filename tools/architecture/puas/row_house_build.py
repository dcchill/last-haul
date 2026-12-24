"""Bellamy's raised masonry end house. Blender units are metres."""
from math import atan2, cos, hypot, pi, radians, sin, tau

from city_build import (ANGLES, SIDES, V, X, Y, Z, beam, bend, box, doorway, f, group,
                        lathe, lettering, local, ring, rod, rx, ry, rz, sash, section, solid, stock)
from boarding_build import drape
from lunch_build import stair
from lunch_furnish_build import wc
from neighborhood_hall_build import floor
from shop_flat_build import shower
from trade_interiors import wash_stand


def shutter(x,y,w,h,sign):
    """Hinged painted leaves. Two mortised stiles, meeting rail, sloped blades and keeper."""
    with local((x+sign*(w*.5+.273),y,.087)):
        for side in SIDES:
            box("pine",(.17*side,h*.5,0),(.052,h,.057),.004)
        for j in (0,1,2):
            box("pine",(0,.043+j*(h-.086)*.5,0),(.295,.086,.056),.004)
        for i in range(2):
            for j in range(11):
                box("cast",(0,i*h*.5+.106+j*(h*.5-.175)/10,0),(.296,.073,.017),.002,rx(.384))
        for a in (.059,h-.059):
            rod("steel",(-sign*.206,a,-.077),(-sign*.206,a,.031),.015,10)
            rod("cast",(-sign*.206,a-.043,.023),(-sign*.206,a+.043,.023),.017,10)
        rod("cast",(0,-.123,-.091),(0,-.123,.052),.013,10)
        bend("cast",[(-.04,-.185,.055),(-.043,-.161,.055),(.044,-.096,.055),
                     (.044,-.051,.055),(.024,-.054,.055)],.012,.021)


def hung(o):
    """Use the light admitted by this room. No unoccupied blind box behind a sash."""
    sash(dict(o,floor="street"))
    x,y,w,h=o["u"],o["at"][1],o["width"],o["height"]
    group("Hardware")
    top=y+h
    for side in SIDES:
        box("cream",(x+side*(w/2+.031),y+h*.5,-.326),(.072,h+.079,.055),.003)
    box("walnut",(x,y-.023,-.344),(w+.211,.067,.136),.005)
    box("cream",(x,top+.026,-.325),(w+.228,.083,.058),.004)
    if o["wall"]=="front":
        # Pair the parlor windows, preserve the gutter and entrance pier.
        for side in SIDES:
            if o["id"]=="room_2" and side==1:
                continue
            if o["id"].endswith("_0") and side==-1:
                continue
            shutter(x,y,w,h-.404 if "_arch_" in o["id"] else h,side)
    if o["b"] in ("parlor","bedroom","guest"):
        group("Shade")
        rod("walnut",(x-w*.679,top+.071,-.406),(x+w*.679,top+.071,-.406),.014,12)
        for s in SIDES:
            rod("gilt",(x+s*w*.573,top+.071,-.323),(x+s*w*.573,top+.071,-.403),.018,9)
        drape((x,top+.071,-.406),w,h+.096,.825 if o["b"]=="parlor" else .622)
    elif o["b"]=="bath":
        for j in range(15):
            box("cream",(x,top-.04-.062*j,-.364),(w+.033,.021,.077),.002,rx(.433))


def wall(p,r):
    level=next(q for q in p["floors"] if q["id"]==r["floor"])
    lo,t=level["y"],r["thickness"]
    hi=lo+level["height"]
    outside=t>.24
    def panel(a,b,y,h):
        if min(b-a,h-y)<.0001:
            return
        x,w=(a+b)*.5,b-a
        group("Shell")
        stock("brick" if outside else "plaster",(x,(y+h)/2,-t*.5),(w,h-y,t),collision="concrete")
        group("Interiors")
        if outside:
            key="wash" if not lo and r["face"]=="rear" else "plaster"
            stock(key,(x,(y+h)/2,-t-.005),(w,h-y,.01))
        for z,s in (((-t,-1),) if outside else ((-t,-1),(0,1))):
            if y==lo and h>lo+.21:
                box("walnut",(x,y+.064,z+s*.016),(w,.128,.036),.004)
                box("umber",(x,y+.132,z+s*.019),(w,.023,.044),.003)
            if h==hi and y<hi-.483:
                for v,u,d in ((.361,.143,.068),(.452,.039,.046)):
                    box("cream",(x,hi-v,z+s*(d/2-.002)),(w,u,d),.004)
    with local((r["x"],0,r["z"]),ry(ANGLES[r["face"]])):
        start=-r["span"]*.5
        for o in sorted((o for o in p["openings"] if o["run"]==r["id"]),key=lambda o:o["u"]):
            x,y,w,h=o["u"],o["at"][1],o["width"],o["height"]
            j=.052 if o["kind"] in ("door","passage") else 0
            a,b=x-w/2-j,x+w/2+j
            panel(start,a,lo,hi)
            panel(a,b,lo,y)
            panel(a,b,y+h+j,hi)
            if j:
                doorway(o,t)
                for z in (-t-.02,.019):
                    box("walnut",(x,y+h+.079,z),(w+.262,.101,.059),.004)
            else:
                hung(o)
            start=b
        panel(start,r["span"]*.5,lo,hi)


def boards(p):
    w,d=p["width"]/2,p["depth"]
    low,up=p["floors"]
    a,b=up["y"],up["y"]+up["height"]
    left,end,right,_=p["stairs"][0]["rect"]
    depth=round(max(p["row"]["grade"]["floor_clearance_m"])+.34,4)
    group("Grade")
    stock("brick",(0,-depth/2-.008,-d/2),(2*w,depth,d),collision="concrete")
    group("Interiors")
    stock("wood",(0,-.004,-d/2),(2*w-.217,.012,d-.216))
    # Header over the entry vestibule. The first four treads have a head
    # under the bedroom floor. The landing and stair do not share the same slab.
    floor(p,a,-w+.08,left,-d+.08,-.08)
    floor(p,a,left,w-.08,-d+.08,end)
    floor(p,a,left,w-.08,-4,-.08)
    floor(p,b,-w+.08,w-.08,-d+.08,-.08)
    box("walnut",((w+left-.08)/2,a-.158,-3.986),(w-left-.08,.325,.074),.004)
    for room in p["rooms"]:
        if room["id"] in ("kitchen","bath","laundry"):
            l,v,r,u=room["rect"]
            tile="tile" if room["floor"]=="upper" else "checkers"
            stock(tile,((l+r)/2,(a if tile=="tile" else 0)+.003,(u+v)/2),(r-l,.006,u-v))
    # Landing trimmer and rake use the same opening.
    stair(p)


def stoop(p):
    x=p["spawn"][0]
    e=p["aprons"][0]
    width,length,flat,drop,count=e["span"],e["length"],e["landing"],e["drop"],e["steps"]
    run=length-flat
    angle=rx(atan2(drop,run))
    distance=hypot(drop,run)
    with local((x,0,0)):
        group("Grade")
        stock("brick",(0,-.451,flat/2),(width,.768,flat),.004,collision="concrete")
        stock("granite",(0,-.036,flat/2),(width+.057,.072,flat),.005,collision="concrete")
        solid("concrete",V((0,0,flat))+angle@V((0,-.123,distance*.5)),(width,.246,distance),angle)
        tread=run/count
        for i in range(count):
            z=flat+(i+.5)*tread
            y=-drop*(i+.5)/count
            stock("brick",(0,(y-.791)*.5,z),(width,y+.742,tread),.002)
            stock("granite",(0,y-.031,z+.014),(width+.053,.068,tread+.037),.005)
            box("umber_stone",(0,y+.003,z+tread*.38),(width-.201,.005,.024),.001)
            for u in (-.572,.564):
                rod("steel",(u,y+.002,z+tread*.38),(u,y+.007,z+tread*.38),.008,8)
        for s in SIDES:
            a=s*.845
            for y,z in ((0,flat),(-drop,length-.051)):
                box("cast",(a,y+.069,z),(.153,.143,.141),.007)
                lathe("cast",(a,y,z),Y,[(.127,.064),(.171,.064),(.193,.046),(.643,.033),
                      (.703,.045),(.754,.036),(.948,.038),(.957,.052),(.978,.052)],14)
                lathe("gilt",(a,y+.978,z),Y,[(0,.043),(.031,.043),(.053,.027),(.071,.035),
                      (.104,.041),(.139,.019),(.143,.005)],16)
                solid("metal",(a,y+.461,z),(.109,.93,.109))
            for i in range(1,12):
                t=i/12
                z=flat+t*(run-.051)
                rod("cast",(a,.121-drop*t,z),(a,.931-drop*t,z),.013,8)
                if i%2:
                    ring("cast",(a,.724-drop*t,z),X,.063,.007,16)
            for y,mat,r in ((.119,"cast",.023),(.933,"cast",.032),(.964,"gilt",.011)):
                rod(mat,(a,y,flat),(a,y-drop,length-.051),r,12)
            solid("metal",V((a,.492,flat))+angle@Z*distance*.5,(.077,.914,distance),angle)
            rod("cast",(a,.914,.01),(a,.914,flat),.029)
            solid("metal",(a,.45,flat*.5),(.069,.911,flat))
            for j in range(1,7):
                rod("cast",(a,.005,j*.151),(a,.921,j*.151),.014,8)
            # Turned porch column sits just behind the iron post.
            z=1.011
            stock("granite",(a,.065,z),(.222,.135,.237),.009)
            lathe("cream",(a,.124,z),Y,[(0,.106),(.057,.106),(.064,.086),(.093,.095),(.126,.083),
                  (2.209,.065),(2.236,.084),(2.27,.077),(2.321,.102),(2.349,.104)],24)
            for j in range(12):
                v=V((cos(tau*j/12),0,sin(tau*j/12)))
                rod("cream",V((a,.264,z))+v*.082,V((a,2.338,z))+v*.065,.006,6)
            box("cream",(a,2.499,z),(.234,.074,.244),.006)
            solid("concrete",(a,1.255,z),(.178,2.515,.178))
            box("cream",(a,1.291,.039),(.156,2.534,.113),.004)
            box("cream",(a,2.634,.602),(.214,.201,1.221),.005)
        group("Portico")
        box("cream",(0,2.638,.578),(1.916,.183,1.148),.004)
        box("walnut",(0,2.636,1.161),(1.907,.166,.039),.005)
        lettering("cream","BELLAMY",(0,2.636,1.181),.79,.102,"Serif",.002)
        section("cream",[(-.976,0),(.976,0),(0,.398)],(0,2.723,.593),1.196)
        section("pine",[(-.718,0),(.718,0),(0,.292)],(0,2.772,1.192),.024)
        for s in SIDES:
            beam("cast",(s*1.01,2.73,.592),(0,3.136,.592),.063,1.294,.005)
            beam("cream",(s*.985,2.704,1.204),(0,3.101,1.204),.067,.072,.003)
        for i in range(-9,10):
            box("cream",(i*.094,2.744,1.219),(.046,.044,.063),.002)
        ring("gilt",(0,2.894,1.217),Z,.079,.008,18)
        box("cast",(0,2.539,.664),(.267,.054,.275),.008)
        box("opal",(0,2.499,.664),(.162,.052,.162),.011)
        box("pine",(-.685,1.186,.076),(.098,.236,.074),.008)
        rod("gilt",(-.685,1.191,.092),(-.685,1.191,.139),.029)


def chimney(x,y,z,w,d,h):
    stock("brick",(x,y+h/2,z),(w,h,d),.003)
    for v,u in ((-.128,.041),(-.058,.083),(.041,.121)):
        box("redstone" if v<0 else "granite",(x,y+h+v,z),(w+u,.092,d+u),.005)
    for s in SIDES:
        lathe("terra",(x,y+h+.07,z+s*.185),Y,[(0,.134),(.216,.111),(.226,.129),
              (.273,.13),(.274,.091),(.128,.089)],18)


def roof(p):
    w,d=p["width"]/2,p["depth"]
    h=sum(q["height"] for q in p["floors"])
    group("Roof")
    # Steeper principal pitch over the front rooms, a separate single
    # pitch from the masonry crosswall above the service return.
    back=-10.971
    peak=1.753
    ridge=.5*back
    eaves=.169
    for x in (-w+.077,w-.077):
        section("brick",[(0,0),(0,.225),(ridge,peak+.165),(back,.152),(back,0)],(x,h,0),.155,ry(-pi/2))
        section("brick",[(back,.988),(back,0),(-d,0),(-d,.183)],(x,h,0),.155,ry(-pi/2))
    stock("brick",(0,h+.454,back),(2*w,.976,.16),.002)
    for z0,z1,dy in ((.259,ridge,peak),(back+.072,ridge,peak),(-d-.28,back-.037,.807)):
        l=hypot(z0-z1,dy)
        pitch=rx(atan2(dy if z0>z1 else -dy,abs(z1-z0)))
        stock("roof",(0,h+eaves+dy*.5,(z0+z1)*.5),(2*w+.144,.159,l),.004,pitch,"metal")
        for j in range(-6,7):
            x=j*(w-.067)/6
            beam("steel",(x,h+eaves+.094,z0),(x,h+eaves+dy+.094,z1),.021,.038,.004)
        for s in SIDES:
            x=s*(w+.013)
            beam("cast",(x,h+.02,z0),(x,h+.02+dy,z1),.107,.188,.004)
    rod("pine",(-w-.086,h+peak+.243,ridge),(w+.086,h+peak+.243,ridge),.082,18)
    chimney(-w+.417,h,-5.795,.584,.774,2.592)
    chimney(-w+.43,h,-13.812,.619,.804,1.615)
    for s in SIDES:
        z=.241 if s>0 else -d-.253
        for y,b,v in ((-.322,.187,.201),(-.192,.097,.276),(-.109,.062,.354),(-.037,.091,.385),(.054,.099,.442)):
            box("cream" if s>0 else "cast",(0,h+y,z-s*.141),(2*w+.075,b,v),.004)
        for i in range(33):
            box("cream",((i-16)*(w-.142)/16,h-.223,z+s*.016),(.077,.154,.143),.004)
        # Cast gutter return and offset to the leader.
        rod("pine",(-w,h+.082,z+s*.083),(w,h+.082,z+s*.083),.074)
        x=-w+.157 if s>0 else w-.206
        bottom=-.553 if s>0 else .146
        bend("pine",[(x,h+.063,z+s*.088),(x,h-.279,z+s*.088),(x,h-.489,z-s*.102),
                     (x,bottom+.138,z-s*.102),(x,bottom,z+s*.117)],.054,.084,16)
        for j in range(5):
            y=.428+j*1.322
            ring("cast",(x,y,z-s*.102),Y,.058,.013,18)
            rod("cast",(x,y,z-s*.354),(x,y,z-s*.147),.019)
    # Box gutter at the step between roof sections. Discharge down the open return.
    box("cast",(.104,h+.142,back+.111),(2*w+.211,.166,.211),.006)
    bend("cast",[(w+.113,h+.141,back+.112),(w+.159,h-.047,back+.112),
                 (w+.118,.038,back+.112),(w+.391,-.089,back+.112)],.058,.098)
    for j in range(5):
        y=.547+j*1.256
        ring("cast",(w+.132,y,back+.112),Y,.061,.011,16)
        rod("cast",(w-.04,y,back+.112),(w+.095,y,back+.112),.018)


def wash_yard(p):
    """A tensioned line is bolted to the masonry and a steel post at each end."""
    w,d=p["width"]/2,p["depth"]
    group("Service")
    with local((0,0,-d),ry(pi)):
        # The wash court slopes back up from the base. Ends penetrate the sampled terrain.
        for s in SIDES:
            x=2.589*s
            stock("granite",(x,-.147,1.485),(.233,.383,.22),.009)
            rod("cast",(x,-.051,1.485),(x,2.394,1.485),.052,16)
            solid("metal",(x,1.125,1.485),(.119,2.537,.119))
            lathe("cast",(x,2.377,1.485),Y,[(0,.067),(.038,.068),(.063,.052),(.079,.016)],18)
            rod("pine",(x,2.174,1.106),(x,2.174,1.854),.036,16)
            for t in SIDES:
                box("cast",(x,2.324+t*.118,.021),(.118,.11,.064),.003)
                rod("gilt",(x,2.324+t*.118,.028),(x,2.324+t*.118,.076),.019,8)
            beam("cast",(x,2.317,.022),(x,2.317,1.476),.043,.052,.003)
        for i in (0,1):
            z=1.209+i*.571
            f.sweep("mat",[(x,2.197-(.113+i*.057)*(1-(x/2.589)**2),z)
                           for x in (2.589*(k/12-1) for k in range(25))],.007,7)
            for k in range(5):
                x=(-1.633 if i else .763)+k*.106
                y=2.197-(.113+i*.057)*(1-(x/2.589)**2)
                box("walnut",(x,y+.019,z),(.021,.081,.021),.002,rx(-.163*(i*2-1)))
                rod("gilt",(x-.018,y+.017,z),(x+.018,y+.017,z),.007,7)
        # Utility intake and meter below the house's pipe duct.
        for u in (-.342,.168):
            bend("steel",[(u,-.441,.139),(u,.686,.139),(u*.59,.726,.139)],.035,.034)
        box("pine",(-.113,.748,.112),(.319,.331,.217),.017)
        rod("cast",(-.113,.756,.148),(-.113,.756,.243),.114,24)
        rod("cream",(-.113,.756,.239),(-.113,.756,.249),.089,24)
        ring("steel",(-.113,.756,.253),Z,.095,.011,21)
        for j in range(9):
            a=pi*.73*(j/4-1)
            rod("cast",(-.113+.064*sin(a),.756+.064*cos(a),.252),
                (-.113+.08*sin(a),.756+.08*cos(a),.252),.003,6)
        beam("wine",(-.113,.755,.254),(-.157,.795,.254),.007,.009,.001)
        box("cast",(w-.517,2.467,.046),(.416,.289,.097),.006)
        for j in range(7):
            box("steel",(w-.517,2.383+j*.031,.097),(.36,.039,.048),.002,rx(.341))
        for h in (.314,1.106,2.083,3.283,4.928,6.105):
            rod("steel",(.453,h,.005),(.453,h,.09),.025,10)
            ring("cast",(.453,h,.102),Y,.06,.015,16)
        rod("steel",(.453,-.373,.102),(.453,6.978,.102),.051,14)
        box("cast",(.453,1.614,.121),(.415,.617,.166),.013)
        box("pine",(.453,1.607,.211),(.381,.585,.048),.008)
        rod("steel",(.601,1.619,.217),(.601,1.619,.263),.027,12)
        bend("cast",[(.453,6.941,.102),(.453,7.298,.102),(.453,7.328,.234)],.045,.067)


def exterior(p):
    w,d=p["width"]/2,p["depth"]
    h=p["floors"][0]["height"]
    group("Masonry")
    # Continuous belt and basement vents on the exposed streetside plinth.
    for y,t,a,m in ((.032,.109,.094,"granite"),(.114,.047,.063,"redstone"),
                    (h-.18,.116,.067,"redstone"),(h-.106,.032,.12,"granite")):
        start=-w
        end=w if y>1 else p["spawn"][0]-.916
        stock(m,((start+end)/2,y,.016),(end-start,t,a),.005)
        stock(m,(w+.016,y,-d/2),(a,t,d),.005)
    for x in (-2.226,.024):
        box("granite",(x,-.294,.018),(.719,.284,.093),.005)
        box("soot",(x,-.294,.072),(.598,.238,.027),.003)
        for j in range(9):
            rod("cast",(x-.261+j*.065,-.421,.094),(x-.261+j*.065,-.167,.094),.009,8)
        box("cast",(x,-.294,.104),(.607,.027,.021),.002)
    # Herringbone headers at the windowless stair flank.
    with local((w,0,-6.517),ry(pi/2)):
        for i in range(3):
            u=(i-1)*1.729
            for j in range(8):
                for s in SIDES:
                    box("redstone",(u+.038*j*s,h+.11-.031*j,.016),(.12,.044,.049),.003,rz(s*.685))
        for i in range(4):
            x=(i-1.5)*1.754
            for y in (h-.573,h+2.47):
                box("cast",(x,y,.022),(.146,.146,.042),.006,rz(pi/4))
                rod("cast",(x,y,.037),(x,y,.073),.041,8)
                rod("steel",(x,y,.068),(x,y,.094),.017,8)


def build(p):
    from row_house_joinery import bolts,medicine,treadle,washstand
    for r in p["walls"]:
        wall(p,r)
    boards(p)
    stoop(p)
    exterior(p)
    roof(p)
    wash_yard(p)
    for item in p["fixtures"]:
        if not item["asset"].startswith("joinery/"):
            continue
        with local(item["at"],ry(radians(item["yaw"]))):
            key=item["asset"].split("/")[1]
            if key in ("basin","shower","wc"):
                {"basin":wash_stand,"shower":shower,"wc":wc}[key](0)
            else:
                {"medicine":medicine,"bolts":bolts,"treadle":treadle,"washstand":washstand}[key]()
