"""Franklin tea store. See owner studies 01, 05 and Columbian Block 01/02.

A bearing corner pier and a continuous rolled transfer carry the clipped
upper return. Keep the cart door and barred lobby on the exposed side.
"""
from math import atan2, cos, pi, sin, sqrt
from city_build import (ANGLES, SIDES, X, Y, Z, apron, beam, bend, box, doorway, group,
                        joinery, lathe, lettering, local, part, ring, rod, rx, ry, rz,
                        sash, section, solid, stock, till_print)


def masonry(p,r):
    level=next(q for q in p["floors"] if q["id"]==r["floor"])
    h,y=level["height"],level["y"]
    t=r["thickness"]
    face=r["face"]
    outer=t>.25
    lime=outer and y and face in ("west","front") and p.get("trade")!="meal"
    high=y+h if outer else y+h-.30
    def panel(a,b,low,top):
        x,v,w=(a+b)/2,(low+top)/2,b-a
        if min(w,top-low)<.001:
            return
        group("Shell")
        stock("brick" if outer else "plaster",(x,v,-t/2),(w,top-low,t),collision="concrete")
        if lime:
            group("Lime")
            stock("stucco",(x,v,.008),(w,top-low,.016))
        if y:
            return
        group("Interiors")
        if outer:
            stock("wash",(x,v,-t-.004),(w,top-low,.008))
        if low==0:
            for z in ([-t] if outer else [-t,0]):
                dz=1 if z==0 else -1
                box("walnut",(x,.084,z+.013*dz),(w,.168,.026),.004)
                box("cast",(x,.174,z+.015*dz),(w,.017,.036),.003)
                if not outer and top>1.:
                    box("walnut",(x,.92,z+.014*dz),(w,.089,.034),.004)
            if outer and face in ("front","west") and top>1.:
                stock("umber_stone",(x,.136,.022),(w,.272,.051),.004)
                stock("granite",(x,.303,.035),(w,.063,.088),.006,rx(.05))

    with local((r["x"],0,r["z"]),ry(ANGLES[face])):
        a,end=-r["span"]/2,r["span"]/2
        cuts=sorted((o for o in p["openings"] if o["run"]==r["id"]),key=lambda o:o["u"])
        for o in cuts:
            u,w,h,b=o["u"],o["width"],o["height"],o["at"][1]
            trim=.052 if o["kind"] in ("passage","door") else 0
            left,right=u-w/2-trim,u+w/2+trim
            if left<a or right>end:
                raise ValueError("opening in bevel "+o["id"])
            panel(a,left,y,high)
            panel(left,right,y,b)
            panel(left,right,b+h+trim,high)
            if o["kind"]=="shopfront":
                joinery(u,w,face=="west")
                group("Shop")
                for s in SIDES:
                    c=u+(w/2+.076)*s
                    box("cast",(c,1.999,.035),(.13,3.34,.145),.005)
                    for v,width,deep in ((.419,.208,.181),(.53,.181,.165),(3.361,.19,.174),
                                         (3.59,.229,.185)):
                        box("pine",(c,v,.043),(width,.095,deep),.005)
                    for v in (.417,3.359):
                        rod("gilt",(c,v,.119),(c,v,.145),.011,8)
                for s in SIDES:
                    u1=u+s*(w/2-.14)
                    box("cast",(u1,.673,-.295),(.072,.17,.058),.006)
                    bend("gilt",[(u1,.679,-.311),(u1,.679,-.368),
                                 (u1-s*.084,.679,-.368)],.011,.021)
            elif o["kind"]=="window":
                sash(o)
                if lime:
                    group("Lintels")
                    box("pine",(u,b+h+.092,.066),(w+.402,.126,.139),.006)
                    box("cast",(u,b+h+.191,.085),(w+.518,.063,.193),.007)
                    box("pine",(u,b-.074,.082),(w+.317,.094,.149),.007)
                if o["id"]=="packing":
                    group("Freight")
                    for z in (-.16,.16):
                        box("cast",(u,b+.614+z,.023),(w+.189,.032,.045),.002)
                    for i in range(9):
                        rod("steel",(u-.538+i*.134,b,.041),(u-.538+i*.134,b+h,.041),.013,8)
            else:
                doorway(o,t)
            a=right
        panel(a,end,y,high)


def perimeter(w,q,back,margin=0):
    # Horizontal section through a three-sided corner with equal projection
    # on both streets, including the 45 degree mitres at the blind bay.
    c=(sqrt(2)-1)*margin
    return [(-w-margin,-back),(w,-back),(w,margin),
            (-w+q-c,margin),(-w-margin,-q+c)]


def profile(w,q,y,back,t,inner,outer,key):
    """Continuous mitered band, trimmed against both blind walls."""
    a=perimeter(w,q,back,inner)
    b=perimeter(w,q,back,outer)
    for i,j in ((2,3),(3,4),(4,0)):
        section(key,[a[i],a[j],b[j],b[i]],(0,y,0),t,rx(pi/2))


def corner(p):
    group("Corner")
    w,q=p["width"]/2,p["bevel"]
    L=q*sqrt(2)
    for f in p["floors"][1:]:
        y,h=f["y"],f["height"]
        with local((-w+q/2,0,-q/2),ry(-pi/4)):
            # The transferred bay is blind. The wall extends far enough to
            # meet both wall returns, preserving the full depth at the joint.
            stock("brick",(0,y+h/2,-.15),(L,h,.30),collision="concrete")
            stock("stucco",(0,y+h/2,.008),(L+.014,h,.016))
            mid=y+1.784
            for s in SIDES:
                stock("wash",(s*.61,mid,.041),(.066,2.13,.056),.003)
                box("pine",(0,mid+1.062*s,.078),(1.37,.117,.16),.008)
            box("cast",(0,mid+1.169,.085),(1.552,.083,.201),.007)
            box("cast",(0,mid-1.132,.061),(1.221,.051,.125),.004)
            rod("cast",(0,mid-.499,.013),(0,mid-.499,.074),.023,10)
    with local((-w+q/2,0,-q/2),ry(-pi/4)):
        box("pine",(0,7.82,.066),(1.624,.481,.099),.013)
        for s in SIDES:
            box("gilt",(0,7.82+s*.198,.117),(1.54,.012,.011),.002)
            rod("cast",(s*.761,7.82,.112),(s*.761,7.82,.132),.016,6)
        lettering("cream","MOSS",(0,7.831,.124),1.211,.252,"Serif",.009)
    group("Cornice")
    for y,t,u,v,m in ((3.668,.085,.014,.17,"cast"),(3.902,.411,.017,.104,"pine"),
                      (4.121,.061,.016,.21,"cast"),(4.205,.092,.011,.285,"pine"),
                      (4.281,.071,.013,.343,"cast"),(4.336,.049,.004,.362,"steel")):
        # Square lower transfer; the upper chamfer starts on its cap.
        box(m,(-v*.5,y,(v-.004)/2),(2*w+v,t,v+.004),.005)
        box(m,(-w-(v-.004)/2,y,(-p["depth"]-.004)/2),(v+.004,t,p["depth"]-.004),.005)
        box("cast",(-w-.004,y,.012),(.046,t,.049),.002)
    for f,d in zip(p["floors"][1:],(p["depth"],18.18)):
        y=f["y"]
        profile(w,q,y+.69,d,.083,.013,.066,"pine")
    top=sum(f["height"] for f in p["floors"])
    for y,t,j,m in ((-.359,.068,.102,"pine"),(-.263,.126,.136,"cast"),
                    (-.108,.19,.105,"pine"),(.033,.112,.328,"pine"),(.122,.067,.427,"cast"),
                    (.214,.118,.38,"pine"),(.302,.074,.485,"steel")):
        profile(w,q,top+y,18.18,t,.01,j,m)
    for x,z,yaw,span in ((q/2,0,0,2*w-q),(-w,-9.09-q/2,-pi/2,18.18-q),
                         (-w+q/2,-q/2,-pi/4,L)):
        with local((x,top,z),ry(yaw)):
            count=round(span/.432)
            for i in range(count):
                u=span*((i+.5)/count-.5)
                box("cast",(u,-.108,.194),(.137,.192,.254),.005)
                box("pine",(u,-.188,.139),(.119,.113,.187),.005,rx(-.263))
                box("cast",(u,-.242,.156),(.087,.087,.082),.007)


def decks(p):
    w,q,d=p["width"]/2,p["bevel"],p["depth"]
    group("Shell")
    stock("brick",(0,-.36,-d/2),(2*w,.72,d),collision="concrete")
    group("Interiors")
    for m,a,b in (("wood",0,-11.62),("checkers",-11.62,-17.98),("tile",-17.98,-d)):
        stock(m,(0,.003,(a+b)/2),(2*w-.37,.006,a-b))
    # Four inch capped transition from the square corner post to the first
    # mitre. The two floor penetrations clear both legs of the stair.
    group("Deck")
    for i,y in enumerate((4.35,8.03,8.03+p["floors"][2]["height"])):
        depth=d if i<2 else 18.18

        profile_points=perimeter(w-.09,q-.13,depth-.094,-.091)
        # The stair well lies between west wall and divider. Keep the top
        # roof continuous and both intermediate ceilings open to the flights.
        left=-w+.086
        right=w-.09
        if i<2:
            for x0,x1,b,f in ((left,right,-13.165,-.087),(left,right,-depth+.084,-17.835),
                               (-2.581,right,-17.835,-13.165)):
                if i==1 and f>-.10:
                    section("plaster",perimeter(w-.09,q-.13,-b,-.091),(0,y-.15,0),.30,rx(pi/2))
                    solid("concrete",(.67,y-.15,(b+f)/2),(2*w-1.46,.30,f-b))
                    solid("concrete",(-w+.747,y-.15,(b+f-1.356)/2),(1.24,.30,f-b-1.356))
                    continue
                stock("plaster",((x0+x1)/2,y-.15,(b+f)/2),(x1-x0,.30,f-b),collision="concrete")
        else:
            section("plaster",profile_points,(0,y-.15,0),.30,rx(pi/2))
            solid("concrete",(.67,y-.15,-depth/2),(2*w-1.46,.30,depth-.26))
            solid("concrete",(-w+.747,y-.15,-depth/2-.673),(1.24,.30,depth-1.61))
    group("Frame")
    for z in (-3.77,-7.389,-11.39):
        for y,t,h in ((4.021,.223,.051),(3.826,.029,.357),(3.632,.237,.045)):
            box("cast",(0,y,z),(2*w-.404,h,t),.004)
        for x in (-w+.352,w-.352):
            box("pine",(x,3.824,z),(.134,.418,.273),.005)
            for s in SIDES:
                for y in (3.71,3.95):
                    rod("steel",(x,y,z+s*.13),(x,y,z+s*.146),.017,8)
    group("Private")
    for y,rise in ((0,4.35),(4.35,3.68)):
        for x,s in ((-4.89,-1),(-3.33,1)):
            n=12 if not y else 11
            rise_step=rise/(2*n)
            for j in range(n):
                f=(j+.5)/n
                z=-13.128-3.411*f if s<0 else -16.539+3.411*f
                v=y+rise_step*(j+.5)+(rise/2 if s>0 else 0)
                box("walnut",(x,v,z),(1.454,rise_step,3.411/n+.011),.003)
                if j%3==0:
                    rod("cast",(x-.621*s,v,z),(x-.621*s,v+.964,z),.017,9)
            a,b=(-13.128,-16.539) if s<0 else (-16.539,-13.128)
            base=y+.962+(rise/2 if s>0 else 0)
            for dx in SIDES:
                beam("cast",(x+.621*dx,base,a),(x+.621*dx,base+rise*.5,b),.05,.05)
                beam("walnut",(x+.621*dx,base-1.042,a),(x+.621*dx,base-1.042+rise*.5,b),.114,.193)
        box("walnut",(-4.133,y+rise/2-.098,-17.195),(3.038,.196,1.334),.007)


def canopy(x,width,drop=.83,projection=1.18):
    """Quarter barrel fabric with scalloped rake, wire hems and steel stays."""
    group("Canopy")
    y=3.642
    segments=9
    pitch=width/segments
    for i in range(segments):
        u=x-width/2+i*pitch
        color="awning" if i%2==0 else "linen"
        outline=[]
        for j in range(13):
            a=j*pi/24
            outline.extend(((u,y-drop*(1-cos(a)),.117+projection*sin(a)),
                            (u+pitch,y-drop*(1-cos(a)),.117+projection*sin(a))))
        part(color,outline,[(2*j,2*j+1,2*j+3,2*j+2) for j in range(12)])
        ends=[(u+pitch*(1-cos(j*pi/14))/2,y-drop-.076-.137*sin(j*pi/14)) for j in range(15)]
        section(color,[(u,y-drop+.009),*ends,(u+pitch,y-drop+.009)],
                (0,0,.117+projection),.009)
        if i%3==0 or i==segments-1:
            for side in ([0,1] if i==segments-1 else [0]):
                t=u+pitch*side
                rod("cast",(t,y-drop-.015,.113),(t,y-drop-.015,.117+projection),.018,10)
                rod("cast",(t,y-.036,.109),(t,y-drop,.121+projection),.015,10)
    for s in SIDES:
        t=x+s*width/2
        rod("steel",(t,y-drop+.058,.088),(t,y-.014,.088),.03,12)
        box("cast",(t,y-.044,.069),(.092,.252,.169),.007)
        box("cast",(t,y-drop-.011,.069),(.091,.169,.168),.007)
    rod("cast",(x-width/2,y-drop,.1+projection),(x+width/2,y-drop,.1+projection),.024)


def upper_roof(p):
    w,q,d=p["width"]/2,p["bevel"],p["depth"]
    top=sum(f["height"] for f in p["floors"])
    group("Roof")
    # Sheet runs across the narrow dimension to two west-side hoppers.
    for y,front,back in ((top,-.185,-17.986),(8.03,-18.183,-d+.184)):
        deep=front-back
        mid=(front+back)/2
        bvl=q if y==top else 0
        edge=back+.3
        a=atan2(.17,2*w)
        for i in range(2):
            low=front-(bvl if i==0 else 0)
            if i and not bvl:
                continue
            cx=(bvl*.5 if i==0 else w*.5)
            width=2*w-bvl-.26 if i==0 else w-.26
            z0,z1=(low,back) if not i else (front,front-bvl)
            if bvl:
                width=2*w-.26 if not i else 2*w-.27-bvl
                cx=0 if not i else bvl/2
            stock("roof",(cx,y+.159+cx*.0142,(z0+z1)/2),(width,.165,z0-z1),axes=rz(a))
        if bvl:
            section("roof",[(-w+.131,-bvl-.171),(-w+bvl+.171,-bvl-.171),(-w+bvl+.171,-.133)],
                    (0,y+.086,0),.168,rx(pi/2))
        for j in range(1,int(deep/.682)+1):
            z=back+.682*j
            u=max(0,bvl+.16+z)
            box("roof",(u*.5,y+.249+u*.007,z),(2*w-.39-u,.033,.049),.004,rz(a))
        # Close parapet ends inside the 150 mm rear lot margin.
        for x in SIDES:
            u=x*(w-.105)
            stop=front+.185 if x>0 or not bvl else -q
            h=.503+x*.066
            center=(stop+back-.184)/2
            stock("brick",(u,y+h/2,center),(.207,h,stop-back+.184))
            stock("granite",(u,y+h+.06,center),(.286,.12,stop-back+.215),.004)
            box("steel",(u-x*.11,y+h-.158,center),(.017,.366,stop-back+.184))
        h=.49
        stock("brick",(0,y+.245,back-.081),(2*w-.413,.49,.197))
        stock("granite",(0,y+.544,back-.081),(2*w-.338,.109,.266),.005)
        if bvl:
            profile(w,q,y+.219,17.996,.437,-.194,.018,"brick")
            profile(w,q,y+.49,17.996,.114,-.236,.024,"granite")
        # Both scuppers vent into leaders running down the street side.
        with local((-w,0,edge+.29),ry(-pi/2)):
            bend("cast",[(0,y+.261,-.50),(0,y+.261,.22),(0,-.138,.22),(0,-.236,.451)],.068,.11)
            box("pine",(0,y+.118,.206),(.289,.36,.283),.016)
            box("cast",(0,y+.296,.206),(.35,.057,.344),.008)
            for j in range(int(y/1.931)+1):
                v=.415+1.928*j
                box("cast",(0,v,.086),(.193,.041,.181),.005)
                ring("steel",(0,v,.22),Y,.073,.01,16)
    for x,z,y in ((3.726,-8.934,top),(-2.08,-14.778,top),(1.446,-21.591,8.03)):
        stock("brick",(x,y+.93,z),(.722,1.86,.794))
        stock("granite",(x,y+1.912,z),(.822,.116,.906),.005)
        for s in SIDES:
            lathe("terra",(x,y+1.97,z+s*.189),Y,[(0,.152),(.417,.127),(.418,.151),(.49,.152),
                  (.492,.117),(.221,.102)],24,False)
            rod("soot",(x,y+2.071,z+s*.189),(x,y+2.24,z+s*.189),.116,16)
    for x,z in ((-3.388,-20.27),(4.445,-21.722)):
        y=8.03+.247+x*.0142
        box("cast",(x,y+.101,z),(1.672,.218,1.372),.013)
        box("cream",(x,y+.511,z),(1.536,.667,1.244),.023)
        for i in range(10):
            box("steel",(x,y+.323+i*.048,z+.623),(1.201,.017,.052),.005,rx(.457))
        rod("cast",(x,y+.835,z),(x,y+.862,z),.436,32)
        for i in range(6):
            ring("steel",(x,y+.873,z),Y,.071*(i+1),.011,22)
        bend("cast",[(x-.466,y+.341,z-.5),(x-.466,y+.341,z-.924),(x-.466,y-.064,z-.924)],
             .054,.11)


def entries(p):
    group("Signs")
    for x in (-2.44,.72,3.88):
        canopy(x,3.026,.755,1.12)
    canopy(-4.957,1.779,.765,1.113)
    with local((-p["width"]/2,0,0),ry(-pi/2)):
        for o in p["openings"]:
            if o["kind"]=="shopfront" and o["wall"]=="west":
                canopy(o["at"][2],o["width"]+.352,.839,1.214)
        group("Signs")
        lettering("cream","MOSS    •    TEA   &   GROCERY",(-5.537,3.909,.11),8.716,.262,"Serif",.017)
        for z,key,span in ((-12.71,"STUDIOS",2.289),(-20.41,"RECEIVING",2.663)):
            group("Service")
            box("cast",(z,2.974,.541),(span,.107,1.164),.008,rx(.112))
            box("pine",(z,2.971,1.118),(span,.214,.076),.005)
            box("opal",(z,2.875,.424),(.531,.105,.272),.008)
            box("cast",(z,2.804,.089),(span*.715,.269,.046),.008)
            lettering("cream",key,(z,2.804,.119),span*.576,.153,"Sans",.008)
            # Grating and latch sit in front of the private door only.
            if key=="STUDIOS":
                for j in range(11):
                    rod("cast",(z-.61+.122*j,.01,.09),(z-.61+.122*j,2.482,.09),.021,10)
                for v in (.191,.933,2.299):
                    box("cast",(z,v,.089),(1.391,.097,.059),.004)
                box("steel",(z+.522,.927,.161),(.198,.174,.088),.008)
                box("ochre",(z+.533,.834,.22),(.084,.117,.045),.013)
                bend("steel",[(z+.509,.881,.22),(z+.509,.947,.22),
                              (z+.557,.947,.22),(z+.557,.881,.22)],.008,.019)
                rod("soot",(z+.533,.827,.239),(z+.533,.827,.245),.009,10)
                for s in SIDES:
                    box("steel",(z+.677,.941+s*.044,.128),(.243,.046,.061),.003)
                    for h in (.191,.933,2.299):
                        u=z+s*.702
                        box("cast",(u,h,.061),(.154,.172,.13),.009)
                        for dy in (-.05,.05):
                            rod("steel",(u,h+dy,.123),(u,h+dy,.141),.012,8)
                for i in range(2):
                    v=.012+.094*i
                    stock("granite",(z,-v-.321,.203+.36*i),(1.747,.642,.385),.009,collision="concrete")
            else:
                # Separate delivery saddle is under the sealed loading door.
                stock("granite",(z,-.342,.253),(2.018,.655,.557),.011,collision="concrete")
                box("cast",(z,-.065,.534),(2.031,.119,.033),.006)
                for s in SIDES:
                    box("cast",(z+s*.86,.457,.084),(.126,.982,.191),.009)
                for v in (.739,1.786):
                    box("steel",(z,v,-.017),(1.706,.062,.032),.005)
                    for s in SIDES:
                        u=z+.811*s
                        box("cast",(u,v,-.008),(.126,.139,.128),.006)
                        rod("steel",(u,v,.049),(u,v,.078),.014,8)
                # Interior crossbuck, toe plate and bolted sliding lock.
                for h in (.146,1.174,2.396):
                    box("walnut",(z,h,-.191),(1.615,.158,.061),.006)
                for i in (0,1):
                    s=1-2*i
                    beam("walnut",(z-.705*s,.224+i*1.028,-.191),
                         (z+.705*s,1.095+i*1.222,-.191),.104,.056)
                box("cast",(z,1.174,-.242),(1.601,.067,.041),.004)
                for s in SIDES:
                    for h in (.146,1.174,2.396):
                        u=z+.716*s
                        rod("steel",(u,h,-.266),(u,h,-.198),.018,8)
                bend("steel",[(z+.45,.883,-.151),(z+.45,.883,-.262),
                              (z+.45,1.048,-.262),(z+.45,1.048,-.151)],.017,.038)
            for s in SIDES:
                u=z+s*(span*.5-.202)
                box("pine",(u,2.651,.071),(.107,.72,.142),.004)
                beam("cast",(u,2.356,.11),(u,2.883,.922),.068,.078)
                for h in (2.427,2.761):
                    rod("steel",(u,h,.13),(u,h,.162),.016,8)
        # Isolator, weatherproof conduit and gas meter beyond the loading door.
        group("Utilities")
        z=-18.384
        box("pine",(z,1.428,.061),(.544,.72,.131),.009)
        box("steel",(z,1.426,.131),(.461,.614,.056),.005)
        for i in range(3):
            box("cast",(z,1.528-.104*i,.168),(.273,.036,.039),.004)
        for s in SIDES:
            u=z+.172*s
            for a,b in ((-.396,1.083),(1.77,3.672)):
                rod("cast",(u,a,.058),(u,b,.058),.033,12)
            for v in (.466,2.116,3.291):
                ring("steel",(u,v,.058),Y,.039,.009,14)
                box("cast",(u,v,.014),(.109,.046,.051),.006)
    group("Signs")
    lettering("cream","MOSS     TEA   &   GROCERY",(.497,3.902,.115),8.776,.26,"Serif",.014)
    x=p["spawn"][0]
    # Small brass runners at the two ends of the timber saddle.
    box("mat",(x,.014,-.821),(1.203,.014,.886),.007)
    for i in range(21):
        box("soot",(x-.55+i*.055,.022,-.821),(.028,.004,.788),.001)
    for s in SIDES:
        u=x+s*.68
        box("cast",(u,.291,.037),(.123,.577,.156),.007)
        for v in (.085,.489):
            rod("steel",(u,v,.087),(u,v,.127),.013,8)
    box("opal",(x,2.94,.51),(.416,.092,.225),.008)
    rod("cast",(x,2.978,.51),(x,3.606,.51),.024,10)
    box("pine",(x,2.674,.081),(1.487,.179,.061),.006)
    lettering("cream","COME IN",(x,2.679,.117),.988,.115,"Serif",.009)
    box("cast",(x,2.713,-.333),(1.52,.216,.214),.013)
    for i in range(3):
        box("steel",(x,2.541+i*.029,-.247),(1.232,.025,.046),.003)
    # Burnished handle on the rolled shutter pull, ticket on the tenant side.
    with local((x+.879,1.452,.064)):
        box("cast",(0,0,0),(.336,.476,.113),.009)
        box("wine",(0,0,.061),(.297,.431,.021),.004)
        for v in SIDES:
            rod("gilt",(0,v*.18,.062),(0,v*.18,.08),.012,8)
        lettering("cream","MOSS",(0,.088,.076),.237,.064,"Serif",.006)
        lettering("linen","OPEN",(0,-.017,.076),.198,.046,"Sans",.004)
        lettering("linen","7 AM",(0,-.089,.076),.191,.042,"Sans",.004)


def window_merchandise(p):
    """Shop-window stock is display only. Set the tins on the joiner's ledge."""
    group("Blend")
    bays=[(-2.444,0,0,"MINT","pine",4),(.728,0,0,"BUD","wine",2),
          (-p["width"]/2,-2.681,-pi/2,"TEA","wine",3),
          (-p["width"]/2,-9.24,-pi/2,"MINT","pine",5)]
    for k,(x,z,yaw,title,finish,count) in enumerate(bays):
        with local((x,.5045,z),ry(yaw)):
            for j in range(count):
                u=(j-(count-1)/2)*.251-.11
                with local((u,0,-.582+.021*cos(j*4)),ry((j-k)*.105)):
                    lathe(finish,(0,0,0),Y,[(0,.097),(.015,.112),(.289,.112),(.298,.109)],24,False)
                    rod("steel",(0,.285,0),(0,.312,0),.115,24)
                    for y in (.017,.273):
                        ring("gilt",(0,y,0),Y,.111,.005,22)
                    box("cream",(0,.139,.108),(.133,.168,.012),.003)
                    lettering("wine",title,(0,.144,.118),.115,.035,"Serif",.003)
            # Pocket labels, board feet and brass catches on the display side.
            u=count*.125+.14
            box("walnut",(u,.126,-.549),(.306,.249,.038),.006,rx(-.08))
            box("cream",(u,.132,-.521),(.264,.209,.026),.006,rx(-.08))
            box("gilt",(u,.021,-.559),(.336,.043,.161),.005)
            lettering("umber","MOSS",(u,.166,-.504),.214,.046,"Serif",.003)
            lettering("wine","4  OZ",(u,.089,-.501),.135,.031,"Sans",.003)


def tea_room():
    group("Blend")
    # Handled tins and the open sampler sit on the central bench. There are
    # no loot proxies outside the three measured search compartments.
    with local((2.149,.902,-14.826),ry(pi/2)):
        for i in range(3):
            with local((-.16+i*.257,0,-.211),ry((i-1)*.136)):
                lathe("pine",(0,0,0),Y,[(0,.091),(.015,.103),(.277,.105),(.282,.114),
                      (.291,.113),(.292,.097),(.237,.097)],28,False)
                for y in (.013,.271):
                    ring("gilt",(0,y,0),Y,.104,.005,24)
                if i==1:
                    rod("umber",(0,.221,0),(0,.25,0),.097,22)
                    rod("steel",(.086,0,.242),(.086,.034,.242),.113,24)
                else:
                    rod("steel",(0,.282,0),(0,.312,0),.111,26)
                box("cream",(0,.144,.103),(.112,.127,.016),.004)
                lettering("umber",("MINT","TEA","BUD")[i],(0,.144,.114),.096,.024,"Sans",.003)
    with local((.30,2.798,-11.504)):
        box("wine",(0,0,.04),(1.938,.356,.079),.009)
        lettering("cream","BLENDING",(0,.004,.085),1.533,.158,"Serif",.01)
    for x,name in ((-.62,"STORES"),(3.38,"BOOKS")):
        box("pine",(x,2.622,-17.844),(1.508,.25,.075),.007)
        lettering("cream",name,(x,2.628,-17.799),1.107,.128,"Sans",.009)
    for x,z,u in ((-2.36,-16.838,1),(5.67,-17.679,-1)):
        with local((x,0,z),ry(u*pi/2)):
            for dx in (-.082,.065):
                bend("steel",[(dx,.01,.048),(dx,3.755,.048),(dx,3.755,.414),(dx,4.064,.414)],.019,.047)
                for y in (.641,1.677,3.466):
                    box("cast",(dx,y,.014),(.079,.033,.038),.003)
                    ring("steel",(dx,y,.048),Y,.022,.007,10)


def build(p):
    for r in p["walls"]:
        masonry(p,r)
    corner(p)
    decks(p)
    upper_roof(p)
    entries(p)
    window_merchandise(p)
    tea_room()
    till_print(p,"MOSS")
    apron(next(o for o in p["openings"] if o["id"]=="entry"),p["aprons"][0])
