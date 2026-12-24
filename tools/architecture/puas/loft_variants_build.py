"""Private loft studies. All coordinates derive from the wall schedule and levels."""
from math import atan2, cos, hypot, radians, pi, sin, tau
from city_build import (V,X,Y,Z,ANGLES,SIDES,beam,bend,box,doorway,group,lathe,
                        lettering,local,part,ring,rod,rx,ry,rz,section,solid,stock,apron,flat_roof)
from loft_conversion_build import post, window, shutter, archway
from loft_conversion_furnish_build import press, desk, shelving, vat
from workshop_furnish_build import cabinets
from boarding_build import drape
from trade_interiors import print_ink, wash_stand
from lunch_furnish_build import wc
from lunch_build import stair
from shop_flat_build import shower


def blind(p,o):
    """Blind pocket, inner reveal and silhouettes behind the return."""
    x,y,w,h=o["u"],o["at"][1],o["width"],o["height"]
    seed=sum(ord(c) for c in o["id"])+p["seed"]
    group("Private")
    drop=h*(.61+.272*sin(seed*7.237))
    linen=("linen","mat","cream","pine")[seed%4]
    if o["floor"] not in ("lease","attic"):
        rod("cast",(x-w/2-.073,y+h,-.361),(x+w/2+.073,y+h,-.361),.043,12)
        box(linen,(x,y+h-drop*.5,-.363),(w+.057,drop,.018),.003)
        box("cast",(x,y+h-drop,-.363),(w+.057,.033,.027),.003)
        for i in range(2):
            u=x-.399*w+i*.798*w
            rod("cast",(u,y+h,-.359),(u,y+h,-.302),.019)
    box("plaster" if seed%4 else "walnut",(x,y+h*.5,-1.717),(w+.36,h+.34,.05))
    for s in SIDES:
        box("walnut",(x,y+h*.5+s*(h/2+.079),-1.003),(w+.36,.038,1.437))
        box("plaster",(x+s*(w/2+.13),y+h*.5,-1.003),(.024,h+.221,1.437))
    if seed%5:
        for j in range(seed%3+1):
            box("wood" if j%2 else "umber",(x-.18+.13*j,y+.071+j*.291,-1.265),
                (w*(.43-j*.084),.297,.481),.005)
    else:
        box("walnut",(x+.07,y+.355,-1.14),(.814,.912,.369))
        box("cast",(x+.07,y+.516,-.942),(.337,.039,.049))


def walls(p):
    levels={f["id"]:f for f in p["floors"]}
    rooms={r["id"]:r for r in p["rooms"]}
    for run in p["walls"]:
        key=run["floor"]
        base=levels[key]["y"]
        top=base+levels[key]["height"]
        t=run["thickness"]
        exterior=t>.25
        def segment(l,r,b,a):
            if min(r-l,a-b)<.0001:
                return
            x,y=(l+r)*.5,(a+b)*.5
            group("Shell")
            stock("brick" if exterior else "plaster",(x,y,-t/2),(r-l,a-b,t),collision="concrete")
            group("Interiors")
            if exterior and key in ("loft","street"):
                stock("wash",(x,y,-t-.005),(r-l,a-b,.01))
            if exterior and p["former"]["face"]=="wash" and key!="street":
                group("Coating")
                stock("wash",(x,y,.006),(r-l,a-b,.012))
            if b!=base:
                return
            group("Lining")
            for sign in ((-1,) if exterior else SIDES):
                z=-t if sign<0 else 0
                box("walnut",(x,b+.097,z+sign*.019),(r-l,.194,.038),.003)
                box("cast",(x,b+.204,z+sign*.021),(r-l,.022,.043),.002)
            if exterior and not b:
                stock("umber_stone",(x,.269,.023),(r-l,.54,.059))
                stock("granite",(x,.571,.031),(r-l,.075,.084),.004)
        with local((run["x"],0,run["z"]),ry(ANGLES[run["face"]])):
            start=-run["span"]/2
            for o in sorted((o for o in p["openings"] if o["run"]==run["id"]),key=lambda r:r["u"]):
                w,u,b=o["width"],o["u"],o["at"][1]
                edge=.052 if o["kind"]!="window" and o["id"]!="freight" else 0
                end=u+w/2+edge
                l=u-w/2-edge
                segment(start,l,base,top)
                segment(l,end,base,b)
                segment(l,end,b+o["height"]+edge,top)
                if o["kind"]=="window":
                    window(o)
                    if not rooms[o["b"]]["reachable"]:
                        blind(p,o)
                elif o["id"]=="freight":
                    shutter(o)
                else:
                    doorway(o,t)
                    if o["id"].endswith("_lift"):
                        box("pine",(u,b+1.445,-t-.027),(.979,.323,.052),.004)
                        with local((u,b+1.451,-t-.056),ry(pi)):
                            lettering("cream","LIFT  SHUT",(0,0,0),.738,.111,"Sans",.004)
                        for j in range(2):
                            box("steel",(u,b+.636+.25*j,-t-.027),(w+.178,.061,.052),.003)
                start=end
            segment(start,run["span"]/2,base,top)


def deck(p):
    q=p["former"]
    w,d=p["width"]/2,p["depth"]
    deep=q["foot"]
    high=q["pattern"]=="barrels"
    group("Shell")
    stock("brick",(0,-deep/2,-d/2),(w*2,deep,d),collision="concrete")
    group("Grade")
    for a,b in ((-w,w),):
        stock("umber_stone",((a+b)/2,-deep/2,.021),(b-a,deep,.05))
    group("Deck")
    stock("paving" if high else "wood",(0,-.006,-d/2),(w*2-.01,.016,d-.01))
    for i,f in enumerate(p["floors"]):
        top=f["y"]+f["height"]
        rects=[(-w+.144,w-.144,-d+.141,-.144)]
        if not i and high:
            rects=[(-9.58,w-.144,-d+.141,-.144),(-w+.144,-9.58,-d+.141,-10.426),
                   (-w+.144,-9.58,-3.274,-.144)]
        for l,r,b,a in rects:
            x,z=(l+r)/2,(a+b)/2
            group("Shell")
            stock("plaster",(x,top-.156,z),(r-l,.288,a-b),collision="concrete")
            group("Deck")
            stock("wood",(x,top-.006,z),(r-l,.012,a-b))
        if i>int(high):
            continue
        # Transfer beams bear on the stair and fire walls. Keep the posts on
        # the gridded map floor clear of drafting tables and all three routes.
        group("Timber")
        l,r=(-9.571,6.457) if high else (-5.051,w-.224)
        lines=(-3.318,-6.825,-10.374) if high else (-4.851,-10.409)
        for z in lines:
            box("walnut",((l+r)/2,top-.486,z),(r-l,.371,.274),.009)
            if high:
                for x in (-5.628,-1.131,2.684):
                    box("cast",(x,top-.461,z),(.189,.417,.314),.004)
                    for j in SIDES:
                        rod("steel",(x,top-.508,z+j*.149),(x,top-.508,z+j*.173),.023,6)
            else:
                for x,seat in q["posts"]:
                    if z==seat:
                        post(x,0,z,top-.617)
        for j in range(int((r-l)/.648)):
            x=l+.347+j*.648
            box("walnut",(x,top-.348,(q["rear"]-.26)/2),(.087,.126,-q["rear"]-.251),.003)
    if high:
        stair(dict(p,floors=p["floors"][:2],stairs=p["stairs"][1:]))
        group("Lining")
        box("walnut",(-10.642,4.176,-10.483),(2.177,.32,.129),.005)
        group("Deck")
        stock("tile",(4.4345,4.344,-10.7605),(3.733,.01,4.28))
        for fixture in p["plumbing"]:
            with local(fixture["at"],ry(radians(fixture["yaw"]))):
                {"joinery/basin":wash_stand,"joinery/shower":shower,"joinery/wc":wc}[fixture["asset"]](0)
                solid("concrete",fixture["center"],fixture["size"])


def dock(p):
    o,=[v for v in p["openings"] if v["id"]=="freight"]
    h=p["former"].get("dock",.676 if p["former"]["pattern"]=="barrels" else 1.918)
    with local((o["u"],0,0)):
        group("Shipping")
        stock("paving",(0,-.124,.537),(3.795,.248,1.134),.012,collision="concrete")
        for x in (-1.491,0,1.491):
            stock("brick",(x,-(h+.302)/2,.456),(.424,h+.158,.761),collision="concrete")
            box("cast",(x,-.336,.684),(.424,.196,.639),.011)
            box("soot",(x,-.131,1.103),(.412,.21,.133),.018)
            for j in SIDES:
                rod("steel",(x+j*.148,-.127,1.16),(x+j*.148,-.127,1.184),.018,6)
        for s in SIDES:
            x=s*1.774
            bend("cast",[(x,0,.078),(x,.934,.078),(x,.934,.997),(x,0,.997)],.029,.078,14)
            rod("cast",(x,.44,.078),(x,.44,.997),.017,10)
            solid("metal",(x,.471,.532),(.063,.942,1.01))
        stock("roof",(0,3.648,.771),(4.081,.101,1.629),.012,rx(.09),"metal")
        for s in SIDES:
            x=s*1.852
            beam("pine",(x,3.632,-.028),(x,3.492,1.552),.097,.134)
            beam("pine",(x,2.792,.007),(x,3.527,1.218),.071,.081)
            box("pine",(x,3.212,.045),(.172,.983,.121),.006)
        for i in range(10):
            box("cast",(-1.836+i*.408,3.711,.765),(.033,.039,1.613),.003,rx(.09))


def entry(p):
    q=p["former"]
    cask=q.get("hand")==1 or q["pattern"]=="barrels"
    sign=-1 if cask else 1
    o,=[v for v in p["openings"] if v["id"]=="entry"]
    width=o["width"]
    apron(o,p["aprons"][0])
    with local((q["entry"],0,0)):
        group("Vestibule")
        # The active opening is permanently open. A glazed leaf is held to
        # the return and occupied by its own thin stationary collider.
        with local((sign*(width/2-.026),0,-.16-width*.5),ry(-sign*pi/2)):
            for s in SIDES:
                box("pine",(s*(width/2-.062),1.277,0),(.123,2.546,.076),.006)
                box("gilt",(s*(width/2-.122),1.447,.012),(.022,1.903,.074),.002)
                for y in (.323,1.132,2.074):
                    rod("steel",(sign*(width/2-.013),y,0),(sign*(width/2-.013),y+.163,0),.023,12)
            for y,h in ((.217,.423),(1.993,.091),(2.462,.184)):
                box("pine",(0,y,0),(width-.157,h,.077),.005)
            box("gilt",(0,.123,.039),(width-.227,.177,.005))
            x=width*.5-.195
            bend("gilt",[(x,.825,.007),(x,.825,.124),(x,1.249,.124),(x,1.249,.007)],.019,.042,14)
            solid("metal",(0,1.271,0),(width,2.542,.086))
            group("Glazing")
            part("glass",[(s*(width/2-.099),y,0) for s,y in ((-1,.41),(1,.41),(1,2.48),(-1,2.48))],[(0,1,2,3)])
        group("Vestibule")
        u=-sign*(width/2+.317)
        box("cast",(u,1.481,.058),(.202,.484,.122),.011)
        for i in range(4):
            box("cream",(u+.023,1.35+.084*i,.117),(.103,.053,.013),.003)
            rod("gilt",(u-.06,1.35+.084*i,.115),(u-.06,1.35+.084*i,.138),.019,12)
            print_ink("cast","0"+str(i+1),(u+.021,1.35+.084*i,.126),.058,.029,"Sans",.001)
        face="wine" if cask else "pine"
        box(face,(0,2.936,.066),(width+.366,.365,.148),.008)
        lettering("cream",q.get("plate","WEST  STAIR" if cask else "CHARTS"),(0,2.931,.143),width-.114,.15,"Sans",.008)
        # Folded zinc canopy carried by bolted side arms and two stays.
        stock("roof",(0,3.352,.619),(width+.533,.119,1.326),.005,rx(.11),"metal")
        for s in SIDES:
            x=s*(width/2+.17)
            box("cast",(x,3.365,.062),(.105,.341,.132),.004)
            rod("cast",(x,3.218,.079),(x,3.214,1.272),.032,12)
            rod("cast",(x,3.854,.024),(x,3.211,1.244),.016,10)
        box("opal",(0,3.239,.682),(.62,.056,.156),.009)
        box("cast",(0,3.279,.682),(.674,.047,.194),.011)


def freight_bays(p):
    """Brick pilasters and through-wall ties carry the long rows of windows."""
    h=sum(f["height"] for f in p["floors"])
    w,d=p["width"]/2,p["depth"]
    group("Arcade")
    for side,bays in enumerate((p["former"]["piers"],p["former"]["returns"])):
        with local((side*w,0,0),ry(side*pi/2)):
            edges=[]
            for i,x in enumerate(bays):
                width=.194 if not i and not side else (.351 if i in (0,len(bays)-1) else .466)
                edges.append((x-width/2,x+width/2))
                stock("brick",(x,h/2,.117),(width,h,.251),.003,collision="concrete")
                for y,height,depth,key in ((.31,.622,.315,"umber_stone"),(.666,.093,.327,"granite"),
                                           (h-.893,.094,.291,"terra"),(h-.804,.089,.278,"brick")):
                    stock(key,(x,y,depth/2-.016),(width+.031,height,depth),.004)
                for floor in p["floors"][1:]:
                    y=floor["y"]-.063
                    box("cast",(x,y,.246),(min(width-.023,.227),.301,.026),.005)
                    rod("steel",(x,y,.257),(x,y,.294),.047,6)
                    for j in SIDES:
                        rod("steel",(x,y+.104*j,.254),(x,y+.104*j,.279),.013,6)
            left,right=edges[0][0],edges[-1][1]
            for a,b in zip(edges,edges[1:]):
                archway((a[1]+b[0])/2,h-.766,b[0]-a[1]+.008,.42)
            for y,height,depth,k in ((-.055,.102,.311,"redstone"),(.073,.168,.336,"brick"),
                                     (.208,.109,.373,"terra"),(.328,.137,.406,"brick"),
                                     (.468,.147,.457,"granite"),(.561,.047,.483,"cast")):
                stock(k,((right+left)/2,h+y,depth/2-.007),(right-left,height,depth),.004)
            count=round((right-left)/.424)
            for i in range(count):
                box("redstone",(left+(i+.5)*(right-left)/count,h+.073,.352),(.173,.162,.079),.003)
    group("Cask")
    # A narrow face of old enamel over the newer lease office, screwed through
    # small stand-offs into the three central piers.
    left,right=-9.5,6.38
    for x in p["former"]["piers"][1:-1]:
        box("cast",(x,4.177,.297),(.144,.468,.138),.004)
    x=(left+right)/2
    box("wine",(x,4.131,.382),(right-left+.165,.817,.077),.009)
    lettering("cream","CASK    HOUSE    LOFTS",(x,4.126,.423),13.396,.432,"Serif",.009)
    for j in SIDES:
        box("gilt",(x,4.131+.351*j,.424),(15.96,.021,.012),.002)
        for i in p["former"]["piers"][1:-1]:
            rod("cast",(i,4.131+.293*j,.416),(i,4.131+.293*j,.435),.024,8)
    # Repaired exposed cast-iron building drain on the end return.
    for x in (-9.124,6.825):
        bend("cast",[(x,h+.053,-.085),(x,h+.053,.199),(x,.259,.199),(x,.113,.383)],.058,.106,14)
        for j in range(1,int(h/1.5)+1):
            y=j*1.475
            box("cast",(x,y,.091),(.21,.056,.158),.005)
            ring("steel",(x,y,.198),Y,.062,.01,18)
    # The stair rise has no first-floor street window. Mount an iron cask
    # medallion, with hoops in relief and a cast bail, in the left blind bay.
    with local((-10.657,6.32,.051)):
        rod("cast",(0,0,-.107),(0,0,.041),.822,32)
        ring("gilt",(0,0,.043),Z,.784,.023,36)
        section("walnut",[(-.313,.469),(.313,.469),(.416,0),(.313,-.469),(-.313,-.469),(-.416,0)],(0,0,.061),.047)
        for s in SIDES:
            box("ochre",(0,s*.341,.086),(.692,.062,.023),.003)
        lettering("linen","CH",(0,0,.086),.517,.343,"Serif",.005)


def headhouse(p):
    flat_roof(p)
    h=sum(f["height"] for f in p["floors"])
    group("Lift")
    with local((8.59,h,-7.41)):
        stock("brick",(0,1.696,0),(4.39,3.392,5.238),collision="concrete")
        for y,d,z,key in ((3.28,.141,0,"redstone"),(3.421,.141,.163,"granite"),(3.544,.122,.201,"roof")):
            stock(key,(0,y,0),(4.57+z,d,5.412+z),.008)
        for s in SIDES:
            with local((0,0,2.619*s),ry(0 if s>0 else pi)):
                for x in (-1.108,1.108):
                    box("cast",(x,1.962,.027),(1.278,1.495,.076),.006)
                    for j in range(13):
                        stock("steel",(x,1.305+j*.109,.099),(1.193,.038,.155),.003,rx(.461))
                    stock("granite",(x,1.182,.055),(1.467,.118,.218),.003)
        with local((-2.201,0,0),ry(-pi/2)):
            box("cast",(0,1.47,.017),(1.322,2.39,.119),.004)
            box("pine",(0,1.475,.087),(1.164,2.24,.038),.005)
            bend("gilt",[(.41,1.23,.09),(.41,1.23,.189),(.41,1.608,.189),(.41,1.608,.09)],.024,.036)
            box("paving",(0,.492,.387),(1.439,.248,.841),.006)
    with local((-4.93,h,-16.803)):
        stock("brick",(0,.389,0),(3.841,.775,7.434))
        for s in SIDES:
            section("cast",[(-1.952,.745),(1.952,.745),(0,1.579)],(0,0,s*3.677),.157)
            box("steel",(0,.791,s*3.709),(3.974,.186,.114),.004)
            a=rz(-s*atan2(.812,1.95))
            box("cast",(.975*s,1.172,0),(2.139,.055,7.399),.004,a)
            for j in range(11):
                z=(j-5)*.664
                box("steel",(.975*s,1.213,z),(2.092,.051,.647),.003,a)
                box("cast",(.975*s,1.244,z+.331),(2.205,.078,.046),.003,a)
        box("steel",(0,1.634,0),(.139,.089,7.497),.004)


def flats_steps(p):
    """Street runs downhill at the tenants' west door. Return along the wall."""
    o,=[o for o in p["openings"] if o["id"]=="flats"]
    group("Stoop")
    with local((o["u"],0,0)):
        stock("brick",(0,-.941,.658),(1.937,1.699,1.321),collision="concrete")
        stock("granite",(0,-.059,.675),(1.981,.118,1.376),.009,collision="concrete")
        for j in range(8):
            x,y=-.974-(j+.5)*.293,-(j+1)*.164
            stock("brick",(x,(y-1.808)/2,.673),(.293,1.694+y,1.351),collision="concrete")
            stock("granite",(x,y-.057,.693),(.33,.114,1.393),.006,collision="concrete")
        for z in (.158,1.324):
            for j in range(9):
                x,y=-.937-.29*j,-.164*j
                rod("cast",(x,y-.017,z),(x,y+.993,z),.024,12)
                rod("cast",(x,y-.041,z),(x,y+.07,z),.055,9)
            for h in (.443,.984):
                rod("cast",(-.937,h,z),(-3.257,h-1.312,z),.034)
                if z>1:
                    bend("cast",[(-.953,h,z),(.922,h,z),(.922,h,.03)],.034,.094,11)
                    for j in range(6):
                        x=-.653+.316*j
                        rod("cast",(x,-.019,z),(x,.987,z),.017 if j!=5 else .031,10)
        box("cast",(0,2.934,.074),(2.091,.325,.154),.007)
        lettering("cream","TENANTS",(0,2.924,.153),1.497,.174,"Serif",.006)


def gables(p):
    """Paired storehouses with raking zinc, separators and stepped fire walls."""
    h=sum(f["height"] for f in p["floors"])
    w,d=p["width"]/2,p["depth"]
    group("Roof")
    half=w/2
    # The depth of the eave trough and the central valley is reserved before
    # setting out the folded standing seams.
    rise=2.411
    for sx in SIDES:
        x=half*sx
        for s in SIDES:
            a=rz(-s*atan2(rise,half))
            run=hypot(rise,half)
            stock("roof",(x+s*half/2,h+.136+rise/2,-d/2),(run,.162,d-.222),.005,a)
            for i in range(1,15):
                u=i/15
                box("steel",(x+s*half*u,h+.229+rise*(1-u),-d/2),(.047,.054,d-.241),.004,a)
        rod("steel",(x,h+rise+.237,-d+.122),(x,h+rise+.237,-.098),.126,12)
        for end in SIDES:
            with local((x,0,-.126 if end>0 else -d+.126),ry(0 if end>0 else pi)):
                for j in range(-4,5):
                    size=half/4.5
                    height=.491+rise*(1-abs(j)/4.5)
                    u=j*size
                    stock("brick",(u,h+height/2,0),(size,height,.276))
                    stock("wash",(u,h+height/2,.147),(size,height,.024))
                    stock("granite",(u,h+height+.06,.065),(size,.122,.426),.005)
                for y,hh,b,key in ((-.293,.212,.251,"brick"),(-.123,.118,.304,"redstone"),
                                    (-.013,.105,.384,"granite")):
                    stock(key,(0,h+y,.117),(w,hh,b),.004)
                for j in range(-17,18):
                    box("brick",(j*.548,h-.289,.247),(.214,.204,.097),.004)
                rod("cast",(0,h+1.462,.133),(0,h+1.462,.211),.786,32)
                ring("terra",(0,h+1.462,.196),Z,.796,.116,32)
                for j in range(-5,6):
                    y=j*.122
                    rod("steel",(-.944*cos(j*.18),h+1.462+y,.235),(.944*cos(j*.18),h+1.462+y,.235),.048,12)
        with local((x+sx*(half-.106),h,-d/2)):
            box("steel",(0,.132,0),(.171,.188,d-.217),.005)
        for z in (-7.316,-21.136):
            y=h+rise*.793+.111
            box("brick",(x+sx*3.818,y,z),(.916,1.571,.827))
            box("granite",(x+sx*3.818,y+.843,z),(1.074,.132,.946),.009)
            for s in SIDES:
                rod("redstone",(x+sx*3.818+s*.239,y+.893,z),(x+sx*3.818+s*.239,y+1.27,z),.159,16)
                rod("soot",(x+sx*3.818+s*.239,y+1.249,z),(x+sx*3.818+s*.239,y+1.287,z),.127,16)
    for side in SIDES:
        stock("brick",(side*(w-.149),h+.147,-d/2),(.298,.295,d-.291))
    for x in (-w+.329,0,w-.329):
        bend("cast",[(x,h+.131,-d+.099),(x,h+.131,-d-.115),(x,-.142,-d-.115),
                     (x,-.363,-d-.429)],.073,.1,14)
        for i in range(int(h/1.649)):
            y=.616+1.65*i
            box("cast",(x,y,-d-.061),(.194,.062,.122),.003)
            ring("steel",(x,y,-d-.116),Y,.079,.013,18)


def painted_store(p):
    group("Coating")
    w,d=p["width"]/2,p["depth"]
    h=sum(f["height"] for f in p["floors"])
    for side in (0,1):
        width=d if side else w*2
        with local((-w*side,0,-d/2*side),ry(-pi/2*side)):
            for y,height,depth,key in ((.521,.099,.151,"granite"),(3.684,.124,.114,"brick"),
                                       (4.56,.19,.193,"granite"),(4.691,.096,.121,"redstone")):
                if side==0 and y<1.:
                    continue
                stock(key,(0,y,depth/2-.016),(width,height,depth),.004)
            for i,x in enumerate([d/2-v for v in p["former"]["returns"]] if side else p["former"]["piers"]):
                stock("brick",(x,2.28,.078),(.291,4.559,.167),.003,collision="concrete")
                for j in range(8):
                    box("umber_stone",(x,.381*j+.207,.148),(.331,.224,.092),.004)
                for level in p["floors"][1:]:
                    y=level["y"]+.064
                    box("cast",(x,y,.107),(.236,.258,.072),.003,rz(.785))
                    rod("steel",(x,y,.13),(x,y,.179),.043,6)
                if i%3==0:
                    stock("wash",(x,(h+4.71)/2,.066),(.288,h-4.69,.111))
    group("Colter")
    box("pine",(9.57,4.11,.217),(18.801,.811,.112),.007)
    for x in p["former"]["piers"][4:]:
        box("cast",(x,4.023,.152),(.16,.578,.059),.004)
    lettering("cream","COLTER   MAP   COMPANY",(9.57,4.114,.277),16.544,.546,"Serif",.008)
    for s in SIDES:
        box("ochre",(9.57,4.113+.354*s,.281),(18.65,.022,.019),.001)
    # Slotted iron rail carrying the loading block and a parked pair of sheaves.
    u=next(o for o in p["openings"] if o["id"]=="freight")["u"]
    with local((u,4.169,0)):
        box("cast",(0,.022,.912),(.074,.296,2.022),.004)
        for s in SIDES:
            box("cast",(0,.022+.161*s,.912),(.257,.044,2.027),.003)
            rod("steel",(s*.024,.118,1.368),(s*1.091,.827,.025),.033,12)
            box("cast",(s*1.091,.827,.041),(.172,.343,.086),.003)
            box("cast",(s*.148,-.174,1.501),(.028,.311,.241),.005)
            rod("steel",(s*.025,-.036,1.502),(s*.174,-.036,1.502),.065,12)
        rod("ochre",(-.16,-.271,1.501),(.16,-.271,1.501),.12,16)
        ring("cast",(0,-.451,1.505),X,.126,.032,18)
    # The old directional rose occupies one blocked window-sized sign bay.
    with local((-2.523,4.095,.036)):
        rod("pine",(0,0,-.054),(0,0,.041),.462,24)
        ring("gilt",(0,0,.047),Z,.433,.014,22)
        for i in range(8):
            with local((0,0,.047),rz(i*pi/4)):
                a=.381 if not i%2 else .249
                section("cream",[(-.068,.076),(0,.028),(0,a)],(0,0,.008),.017)
                section("gilt",[(0,.028),(.068,.076),(0,a)],(0,0,.008),.017)
        rod("gilt",(0,0,.041),(0,0,.094),.053,12)


def flood_chart(index):
    """A pencilled flood revision on the smooth face of an office linen sheet."""
    group("Charts")
    box("walnut",(0,0,.021),(2.449,1.57,.055),.006)
    box("plaster",(0,0,.051),(2.349,1.466,.012))
    for s in SIDES:
        box("cast",(s*1.192,0,.064),(.055,1.518,.051),.003)
        box("cast",(0,s*.739,.064),(2.355,.047,.051),.003)
    for k in range(13):
        x=.17*(k-6)
        box("ochre",(x,-.058,.058),(.002,1.13,.002))
    for i in range(8):
        box("ochre",(0,-.055+.157*(i-3.5),.058),(2.173,.002,.002))
    for j in range(-4,5):
        trace=[]
        for i in range(19):
            x=(i-9)*.118
            y=-.093+.223*sin(3.3*x+index)+.087*cos(6*x+index)+.047*j+.049*sin(j*x)
            trace.append((x,y,.061))
        for a,b in zip(trace,trace[1:]):
            beam("pine" if not j else "wine" if abs(j)==2 else "umber",a,b,
                 .032 if j==0 else .006 if abs(j)==2 else .002,.002)
    for j in range(5):
        x=-.894+.337*j
        y=.157*sin(j*4)
        rod("wine",(x,y,.055),(x,y,.083),.021,10)
    print_ink("pine",("LOWER  JAMES","MILL  RACE","NORTH  BANK")[index],(-.356,.602,.066),1.366,.109,"Serif",.001)
    print_ink("wine","FLOOD   0"+str(index+1),(.733,.586,.066),.576,.074,"Sans",.001)
    for j in range(10):
        box("cast" if j%2 else "cream",(.618+.042*j,-.556,.064),(.042,.026,.005))


def build(p):
    walls(p)
    deck(p)
    entry(p)
    dock(p)
    if p["former"]["pattern"]=="barrels":
        freight_bays(p)
        headhouse(p)
        west(p)
        curtains(p)
    else:
        flats_steps(p)
        gables(p)
        painted_store(p)
        for i,(x,z,yaw) in enumerate(((11.656,p["former"]["service"],0),(-4.899,-2.557,pi/2),
                                       (6.189,-6.934,-pi/2))):
            with local((x,1.944,z),ry(yaw)):
                flood_chart(i)
    joinery(p)


def west(p):
    # Historic trade sign on the blind stair return, with visible attachment
    # plates and a later galvanized feeder running beneath.
    h=sum(f["height"] for f in p["floors"])
    group("Cask")
    with local((-p["width"]/2,0,0),ry(-pi/2)):
        x=-6.842
        stock("wine",(x,5.933,.023),(11.327,3.124,.061),.007)
        for j in SIDES:
            box("ochre",(x,5.933+1.481*j,.058),(11.119,.037,.011),.001)
            for i in range(8):
                rod("steel",(x+(i-3.5)*1.568,5.933+j*1.369,.053),
                    (x+(i-3.5)*1.568,5.933+j*1.369,.081),.031,8)
        lettering("linen","CASK    &    STAVE",(x,6.385,.061),10.034,1.148,"Serif",.012)
        lettering("ochre","BONDED    WAREHOUSE",(x,5.192,.061),8.673,.531,"Sans",.006)
        for u in (-1.004,-12.896):
            rod("pine",(u,-.312,.116),(u,h+.094,.116),.069,16)
            for i in range(int(h/1.67)):
                y=.581+i*1.644
                box("cast",(u,y,.043),(.225,.044,.094),.002)
                ring("steel",(u,y,.114),Y,.071,.013,16)
        for j in range(4):
            u=-2.796-j*1.479
            box("steel",(u,1.368,.096),(.665,1.139,.194),.008)
            rod("cast",(u,1.523,.179),(u,1.523,.273),.139,18)
            rod("cream",(u,1.523,.271),(u,1.523,.277),.11,18)
            rod("cast",(u,1.516,.283),(u+.052*cos(j),1.516+.075*sin(j),.283),.008)
            for i in (-1,0,1):
                x=u+i*.178
                rod("cast",(x,-1.233,.083),(x,.844,.083),.036,12)
                rod("steel",(x,.729,.083),(x,.818,.083),.049,12)


def curtains(p):
    group("Window")
    for o in p["openings"]:
        if o["floor"]!="loft" or o["b"] not in ("parlor","bedroom") or o["kind"]!="window":
            continue
        x,y,w,h=o["u"],o["at"][1],o["width"],o["height"]
        rod("walnut",(x-w*.667,y+h+.087,-.436),(x+w*.667,y+h+.087,-.436),.021,12)
        for s in SIDES:
            u=x+s*w*.589
            rod("cast",(u,y+h+.087,-.444),(u,y+h+.087,-.305),.023)
            for i in range(5):
                ring("gilt",(x+s*w*(.194+i*.098),y+h+.062,-.436),X,.044,.009,12)
        drape((x,y+h+.034,-.446),w,h+.117,.406 if x<0 else .846,"linen" if x<0 else "awning")


def survey_table(i):
    group("Proofing")
    for s in SIDES:
        x=s*1.428
        for j in SIDES:
            z=.675*j
            box("walnut",(x,.461,z),(.107,.922,.104),.005)
            box("cast",(x,.054,z),(.128,.108,.129),.006)
            beam("walnut",(x,.554,z),(x-s*.366,.92,z),.102,.086,.005)
        box("walnut",(x,.708,0),(.112,.283,1.412),.005)
        box("steel",(x,.126,0),(.118,.088,1.459),.003)
        box("walnut",(0,.819,.678*s),(2.796,.186,.089),.004)
        for j in SIDES:
            rod("cast",(x,.846,j*.705),(x,.846,j*.75),.027,6)
    box("wood",(0,.945,0),(3.459,.06,1.799),.009)
    box("gilt",(0,.978,.856),(3.365,.008,.069),.003)
    for j in range(101):
        box("cast",((j-50)*.033,.982,.858),(.002,.002,.047 if j%5==0 else .026))
    # A linen sheet on a timber backing, with a long parallel rule held by a
    # hinged double arm. The pinned revision corresponds to the posted survey.
    with local((.231,.976,-.028),ry(.02*(i-1))@rx(-pi/2)):
        flood_chart(i)
    group("Proofing")
    for k in range(3):
        x=-1.51+.181*k
        r=.069+.005*cos(k)
        length=1.404+.072*sin(k+i)
        z=-length/2
        lathe("linen" if k!=1 else "plaster",(x,.975+r,z),Z,
              [(.066,.036),(0,.036),(0,r),(length,r),(length,.036),(length-.063,.036)],24,False)
        for t in (.181,length-.216):
            ring("pine",(x,.975+r,t+z),Z,r,.004,20)
        rod("walnut",(x,.975+r,z+.069),(x,.975+r,z+.081),.037,16)
        rod("walnut",(x,.975+r,-z-.081),(x,.975+r,-z-.06),.037,16)
    box("cast",(1.589,1.011,-.283),(.161,.078,.729),.004)
    for t in (-.529,-.315):
        rod("steel",(1.594,1.045,t),(1.594,1.093,t),.034,10)
        beam("steel",(1.594,1.085,t),(.971,1.085,t+.421),.038,.021,.002)
        rod("gilt",(.971,1.071,t+.421),(.971,1.13,t+.421),.022,12)
    box("walnut",(.307,1.081,-.108),(1.462,.032,.069),.004)
    box("cast",(.971,1.109,-.021),(.039,.022,.283),.002)
    d=.024*(i-1)
    rod("ochre",(1.586,.985,.789),(1.576+d,.985,.114),.011,8)
    rod("walnut",(1.576+d,.985,.114),(1.574+d,.985,.084),.011,8,.002)


def joinery(p):
    cabinets(p)
    group("Proofing")
    recipes=dict(press=press,warehouse_desk=desk,racking=shelving,drum=vat)
    surveys={"atlas":0,"west_sheet":1,"east_sheet":2}
    for j,f in enumerate(p["fixtures"]):
        if f["asset"].startswith("joinery/"):
            with local(f["at"],ry(radians(f["yaw"]))):
                if f["asset"]=="joinery/pattern_table":
                    survey_table(surveys[f["id"]])
                else:
                    recipes[f["asset"].split("/")[-1]](j)
