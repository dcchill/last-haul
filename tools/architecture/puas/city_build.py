"""Blender background exporter. Coordinates are local to the surveyed threshold.

The plan owns cuts, collision and installation positions. Run via city_compile.
"""
from contextlib import contextmanager
from hashlib import sha256
from math import atan2, cos, hypot, pi, sin, tau
from pathlib import Path
import json
from importlib import import_module
import random
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path[:0] = [str(HERE),str(ROOT),str(ROOT/"tools/maps/woodlands/fidelity")]
import forms as f
from forms import V, X, Y, Z, I, rx, ry, rz, box, part, section, rod, ring, bend, beam, lathe, group, SIDES
import build as profiles
from build import stock, solid, lettering, sash, doorway
from tools.architecture.puas import city_plan

ANGLES = dict(front=0, east=pi/2, rear=pi, west=-pi/2)


@contextmanager
def local(base, rotation=I):
    """One coordinate frame for all material groups and their matching physics."""
    offset = V(base)
    before = {name:len(rows) for name,rows in f.groups.items()}
    previous = profiles.ORIGIN, profiles.AXES
    profiles.ORIGIN = previous[0]+previous[1]@offset
    profiles.AXES = previous[1]@rotation
    try:
        yield
    finally:
        profiles.ORIGIN, profiles.AXES = previous
    for name, rows in f.groups.items():
        for i in range(before.get(name,0),len(rows)):
            m,verts,faces,tex = rows[i]
            rows[i] = m,[offset+rotation@v for v in verts],faces,tex


def quarter(key, center, inner, outer, bot, top, start=0, end=pi/2, n=24):
    """Segment of an annulus. Preserve metre UVs around the fascia and return."""
    x,z = center
    vertices,faces,uvs = [],[],[]
    for i in range(n+1):
        a = start+(end-start)*i/n
        for r,y in ((outer,bot),(outer,top),(inner,top),(inner,bot)):
            vertices.append((x+r*sin(a),y,z+r*cos(a)))
        if i == 0:
            continue
        for j in range(4):
            k = (j+1)%4
            face = (i*4+j,i*4+k,i*4+k-4,i*4+j-4)
            faces.append(face)
            if j in (0,2):
                u = outer*(a-start)
                step = outer*(end-start)/n
                uvs.append([(v,vertices[index][1]) for v,index in zip((u,u,u-step,u-step),face)])
            else:
                uvs.append([(vertices[t][0],vertices[t][2]) for t in face])
    for face in ((0,1,2,3),(4*n+3,4*n+2,4*n+1,4*n)):
        faces.append(face)
        uvs.append([(outer if k%4 in (0,1) else inner,vertices[k][1]) for k in face])
    part(key,vertices,faces,uvs)


def apron(portal, spec, *, guarded=False):
    drop,length,width = spec["drop"],spec["length"],spec["span"]
    x,y,z = portal["at"]
    axes = ry(ANGLES[portal["wall"]])
    # Hinge the top of the slab at the face. Last few cm sink below the surveyed paving.
    with local(V((x,y,z))+axes@Z*.15,axes):
        group("Grade")
        angle = rx(atan2(drop,length))
        axis = angle@Z
        size = hypot(drop,length)
        stock("granite",axis*size/2-angle@Y*.115,(width,.23,size),.008,angle,"concrete")
        # The inclined wearing course bears on a tapered fill. Extend both
        # sides below the pavement even at the downhill end of the curb.
        foot=-drop-.332
        section("umber_stone",[(0,foot),(0,-.144),(length-.012,-drop-.144),(length-.012,foot)],
                (0,0,0),width-.034,ry(-pi/2))
        for s in SIDES:
            beam("cast",(s*(width/2-.085),.005,0),(s*(width/2-.085),.005-drop,length),.021,.011)
        for i in range(1,7):
            box("umber_stone",axis*(size-.098*i)+angle@Y*.001,(width-.24,.003,.014),.0007,angle)
        for sign in SIDES:
            edge = sign*(width/2-.057)
            # Seat the nosing on the same inclined plane as the tread.
            stock("granite",X*edge+axis*(size*.5)-angle@Y*.025,
                  (.104,.191,size-.028),.006,angle)
            if guarded or drop<.71:
                continue
            slope=drop/length
            intervals=max(2,round((length-.47)/.91))
            for j in range(intervals*5+1):
                z=.338+(length-.489)*j/(intervals*5)
                y=-slope*z
                if j%5:
                    rod("cast",(edge,y+.061,z),(edge,y+.886,z),.011,10)
                else:
                    lathe("cast",(edge,y+.042,z),Y,[(0,.046),(.047,.046),(.083,.025),
                          (.783,.021),(.798,.036),(.81,.033),(.831,.023),(.89,.023)],14)
                    ring("steel",(edge,y+.127,z),Y,.029,.006,12)
            for mat,h,r in (("cast",.24,.013),("cast",.878,.019),("steel",.923,.026)):
                rod(mat,(edge,h-.322*slope,.322),(edge,h-drop+.139*slope,length-.139),r,14)
            solid("metal",X*edge+axis*(size/2+.081)+Y*.45,(.069,.94,size-.418),angle)
        if portal["id"] == "shop":
            box("mat",(0,.009,-.724),(1.8,.018,.842),.004)
            for side in SIDES:
                box("ochre",(side*.84,.019,-.724),(.018,.005,.735))
                box("ochre",(0,.019,-.724+side*.36),(1.684,.005,.017))


def joinery(x, w, side):
    """Cast sash channel, oiled sill, hinged toplights and paneled kick plates."""
    group("Shop")
    box("pine",(x,.25,.012),(w,.48,.055),.009)
    count = max(2,round(w/.81))
    for i in range(count):
        u = x + w*((i+.5)/count-.5)
        width = w/count
        box("cast",(u,.265,.042),(width-.09,.317,.023),.006)
        box("pine",(u,.267,.061),(width-.144,.257,.018),.005)
        for v in (-.36,.36):
            rod("gilt",(u+v*width,.147,.066),(u+v*width,.076,.066),.006,8)
    for h,t,d,m in ((.055,.103,.112,"cast"),(.504,.076,.162,"pine"),(.554,.026,.131,"gilt"),
                    (2.60,.12,.181,"pine"),(2.673,.016,.205,"gilt"),(3.598,.098,.16,"pine")):
        box(m,(x,h,-.088),(w,t,d+.164),.005)
    for i in range(count*2+1):
        u = x+w*(i/(count*2)-.5)
        box("pine",(u,3.122,-.12),(.03,.899,.081),.003)
        if i%4==0 or i==count*2 or i==count:
            box("pine",(u,1.55,-.152),(.063,2.05,.157),.005)
            box("gilt",(u,1.55,-.063),(.013,2.05,.021),.002)
    for s in SIDES:
        u = x+s*(w/2-.045)
        box("pine",(u,2.075,-.15),(.084,3.1,.302),.007)
    group("Glazing")
    part("glass",[(x+s*w/2,h,-.15) for s,h in ((-1,.52),(1,.52),(1,3.62),(-1,3.62))],[(0,1,2,3)])
    solid("glass",(x,2.07,-.15),(w,3.10,.038))
    group("Shop")
    depth = .57 if side else .594
    stock("walnut",(x,.243,-.308-depth/2),(w+.117,.486,depth),.009,collision="wood")
    box("pine",(x,.49,-.308-depth/2),(w+.124,.029,depth+.024),.005)


def wall(plan, run, *, upper="stucco", lining="wash", panelled=False):
    floor = next(v for v in plan["floors"] if v["id"]==run["floor"])
    y = floor["y"]
    high = y+floor["height"]
    t = run["thickness"]
    outer = t>.2
    lime = y>0 and run["face"] in ("front","east")
    def panel(left,right,bottom,top):
        w,h = right-left,top-bottom
        if min(w,h)<.001:
            return
        x,mid = (left+right)*.5,(bottom+top)*.5
        group("Shell")
        stock("brick" if outer else "plaster",(x,mid,-t/2),(w,h,t),collision="concrete")
        if outer and lime and upper:
            group("Lime")
            stock(upper,(x,mid,.009),(w,h,.018))
        if y:
            return
        group("Interiors")
        if outer:
            stock(lining,(x,mid,-t-.004),(w,h,.008))
        if bottom==0:
            for v in ([-t] if outer else [-t,0]):
                s = -1 if v else 1
                if panelled and w>.18 and h>.55:
                    # The bead dies at the sill. Divide between jambs,
                    # keeping the profile within the existing skirting.
                    top=min(h-.066,1.064)
                    count=max(1,round(w/.608))
                    box("walnut",(x,(top+.15)*.5,v+s*.012),(w,top-.15,.013),.002)
                    for index in range(count):
                        u=left+w*(index+.5)/count
                        box("umber",(u,(top+.218)*.5,v+s*.019),(w/count-.061,top-.276,.008),.003)
                        box("walnut",(u,(top+.218)*.5,v+s*.024),(w/count-.104,top-.319,.012),.005)
                    box("walnut",(x,top,v+s*.021),(w,.056,.039),.003)
                    box("gilt",(x,top-.026,v+s*.037),(w,.009,.011),.002)
                box("walnut",(x,.102,v+s*.02),(w,.204,.04),.003)
                box("pine",(x,.21,v+s*.022),(w,.017,.048),.003)
                if not outer and h>1.19 and not (run["id"]=="street_clerk" and v==0):
                    box("walnut",(x,1.16,v+s*.018),(w,.056,.036),.004)

    with local((run["x"],0,run["z"]),ry(ANGLES[run["face"]])):
        a = -run["span"]/2
        for o in sorted((o for o in plan["openings"] if o["run"]==run["id"]),key=lambda o:o["u"]):
            u,w,h,b = o["u"],o["width"],o["height"],o["at"][1]
            jamb = .052 if o["kind"] in ("passage","door") else 0
            l,r = u-w/2-jamb,u+w/2+jamb
            panel(a,l,y,high)
            panel(l,r,y,b)
            panel(l,r,b+h+jamb,high)
            if o["kind"]=="window":
                sash(o)
                if lime:
                    group("Lintels")
                    for s in SIDES:
                        box("pine",(u+s*(w/2+.048),b+h/2-.065,.026),(.097,h-.083,.078),.008)
                    box("pine",(u,b-.083,.127),(w+.32,.129,.082),.007)
                    if "_arch_" not in o["id"]:
                        box("pine",(u,b+h+.134,.102),(w+.36,.163,.117),.009)
                        box("cast",(u,b+h+.23,.104),(w+.48,.033,.189),.004)
            elif o["kind"]=="shopfront":
                joinery(u,w,run["face"]=="east")
            else:
                doorway(o,t)
            a = r
        panel(a,run["span"]/2,y,high)


def decks(plan):
    w,d,r = plan["width"]/2,plan["depth"],plan["radius"]
    # Three regions meet exactly on the two tangents of the corner.
    for level in [*plan["floors"],dict(y=sum(v["height"] for v in plan["floors"]))]:
        y = level["y"]
        h = .96 if not y else .30
        for x,z,sx,sz in ((-r/2,-d/2,2*w-r,d),(w-r/2,-(d+r)/2,r,d-r)):
            group("Shell")
            if y:
                # Keep slab edges inside the masonry, including the party wall.
                margin = .088
                x += margin/2 if x<0 else -margin/2
                z += 0 if x<0 else margin/2
                sx -= margin
                sz -= 2*margin if x<0 else margin
            stock("brick" if not y else "plaster",(x,y-h/2-.005,z),(sx,h-.01,sz),collision="concrete")
            stock("wood",(x,y-.005,z),(sx,.01,sz))
            if not y:
                group("Interiors")
                stock("tile",(x,y+.003,z),(sx,.006,sz))
        group("Deck")
        quarter("brick" if not y else "plaster",(w-r,-r),.0001,r-(.09 if y else 0),y-h,y-.004)
        quarter("tile" if not y else "wood",(w-r,-r),.0001,r,y-.004,y+.006 if not y else y)
        # A box up to each chord, inside the round foundation.
        for i in range(8):
            b = (i+1)*r/8
            z = (r*r-b*b)**.5
            if z>.01:
                solid("concrete",(w-r+(i+.5)*r/8,y-h/2,-r+z/2),(r/8,h,z))
    group("Girders")
    for z in (-3.32,-6.55,-9.80,-12.70):
        box("pine",(0,3.881,z),(2*w-.59,.327,.037),.004)
        for y in (3.716,4.03):
            box("pine",(0,y,z),(2*w-.59,.037,.239),.004)
        for i in range(-5,6):
            x = i*1.32
            box("cast",(x,3.87,z),(.018,.298,.181),.002)
            for side in SIDES:
                for y in (3.76,3.978):
                    rod("steel",(x+.041*side,y,z-.037),(x+.041*side,y,z+.037),.015,8)
        for s in SIDES:
            box("granite",(s*(w-.405),3.581,z),(.296,.241,.31),.016)
            box("cast",(s*(w-.43),3.683,z),(.352,.036,.363),.005)


def bow(p):
    r = p["radius"]
    x,z = center = (p["width"]/2-r,-r)
    roof = sum(v["height"] for v in p["floors"])
    group("Shop")
    quarter("pine",center,r-.895,r+.038,0,.52)
    quarter("pine",center,r-.301,r+.024,3.62,4.35)
    quarter("gilt",center,r-.304,r+.047,.504,.545)
    for y,depth,h in ((.059,.07,.115),(2.6,.059,.115),(3.581,.069,.112)):
        quarter("pine",center,r-.237,r+depth,y-h/2,y+h/2)
    group("Lime")
    quarter("stucco",center,r-.301,r+.018,4.35,roof+.39)
    for o in [o for o in p["openings"] if o["wall"]=="bow"]:
        group("Glazing")
        a = o["angle"]*pi/180
        phi = (a-pi/16,a+pi/16)
        verts = [(x+(r-.15)*sin(j),y,z+(r-.15)*cos(j)) for j in phi for y in (.52,3.62)]
        part("glass",verts,[(0,2,3,1)])
        group("Shop")
        with local(center3(center),ry(a)):
            box("cast",(0,.258,r+.04),(.686,.343,.029),.004)
            box("pine",(0,.26,r+.059),(.627,.278,.018),.004)
            solid("wood",(0,.26,r-.42),(.805,.52,.94))
            solid("glass",(0,2.07,(r-.15)*cos(pi/16)),(.782,3.10,.035))
            solid("concrete",(0,(3.62+roof)/2,r-.15),(.81,roof-3.62,.31))
            for j in range(-1,2):
                box("pine",(.185*j,3.101,1.80),(.022,.94,.042))
    for i in range(5):
        with local(center3(center),ry(i*pi/8)):
            box("pine",(0,2.052,r-.151),(.106,3.119,.337),.007)
            box("gilt",(0,1.601,r+.023),(.018,2.057,.013),.002)
    group("Lintels")
    for y in [4.35,7.87]:
        for mat,rel,a,b in (("pine",.087,.564,.701),("pine",.102,2.846,2.98),("cast",.148,2.97,3.018)):
            quarter(mat,center,r+.01,r+rel,y+a,y+b,.38,pi/2-.38,14)
        for a in [.414,pi/2-.414]:
            with local(center3(center),ry(a)):
                box("granite",(0,y+1.778,r+.028),(.088,2.155,.045),.004)
    group("Letterpress")
    with local(center3(center),ry(pi/4)):
        box("cast",(0,7.836,r+.095),(2.23,.459,.102),.016)
        for s in SIDES:
            box("gilt",(0,7.836+s*.197,r+.15),(2.17,.012,.018),.002)
            box("pine",(.919*s,7.836,r-.081),(.085,.317,.312))
            rod("gilt",(.995*s,7.836,r+.146),(.995*s,7.836,r+.171),.023,12)
        lettering("cream","DEANE  1896",(0,7.836,r+.148),1.8,.216)


def center3(center):
    return (center[0],0,center[1])


def band(p,mat,y,h,d,back=.072):
    w,r,depth = p["width"]/2,p["radius"],p["depth"]
    box(mat,(-r/2,y,(d-back)/2),(2*w-r,h,d+back),.004)
    box(mat,(w+(d-back)/2,y,-(depth+r)/2),(d+back,h,depth-r),.004)
    quarter(mat,(w-r,-r),r-back,r+d,y-h/2,y+h/2)


def cornice(p):
    w,r,d = p["width"]/2,p["radius"],p["depth"]
    group("Cornice")
    for mat,y,h,rel in (("pine",3.668,.076,.097),("gilt",3.727,.042,.132),
                        ("pine",4.001,.526,.129),("cast",4.282,.092,.197),
                        ("pine",4.364,.087,.291),("cast",4.418,.035,.342),
                        ("gilt",4.444,.019,.314)):
        band(p,mat,y,h,rel)
    y = sum(level["height"] for level in p["floors"])
    for a,h,rel,key in ((-.375,.071,.095,"cast"),(-.283,.129,.119,"pine"),
                        (-.072,.334,.146,"pine"),(.091,.066,.244,"cast"),
                        (.179,.119,.351,"pine"),(.267,.066,.463,"cast"),
                        (.341,.088,.429,"pine"),(.417,.071,.516,"cast")):
        band(p,key,y+a,h,rel)
    # Pressed modillions turn the corner with the fascia.
    positions = [((i*.312-w+.22,0,0),0) for i in range(39)]
    positions += [((w,0,-r-.23-i*.312),pi/2) for i in range(42)]
    positions += [((w-r+r*sin(i*pi/22),0,-r+r*cos(i*pi/22)),i*pi/22) for i in range(12)]
    for i,(at,a) in enumerate(positions):
        with local(at,ry(a)):
            box("pine",(0,y+.019,.211),(.142,.202,.228),.004)
            box("cast",(0,y-.102,.194),(.13,.05,.147),.004)
            if i%4==2:
                section("pine",[(0,-.583),(.107,-.583),(.147,-.372),(.361,-.098),(.361,.154),(0,.154)],
                        (0,y,0),.183,ry(-pi/2))
                rod("gilt",(-.104,y-.162,.225),(.104,y-.162,.225),.053,12)
            box("pine",(0,4.252,.185),(.113,.121,.101),.004)


def canvas(span, sail, drop, stripes):
    """Welded frame and sewn stripe panels. Catenary hem and slight sag between battens."""
    group("Shade")
    for a in SIDES:
        x = a*(span/2-.048)
        box("cast",(x,-.142,.038),(.076,.395,.067),.005)
        for y in (-.217,-.037):
            rod("steel",(x,y,.056),(x,y,.093),.014,8)
        rod("pine",(x,-.067,.072),(x,-drop-.044,sail-.055),.021,12)
        rod("cast",(x,-drop-.224,.04),(x,-drop-.044,sail-.055),.017,10)
        rod("steel",(x-.033,-drop-.044,sail-.055),(x+.033,-drop-.044,sail-.055),.034,12)
    rod("pine",(-span/2,-drop-.046,sail-.045),(span/2,-drop-.046,sail-.045),.023,14)
    for i in range(stripes):
        mat = "linen" if i%2 else "awning"
        verts,faces = [],[]
        for k in range(7):
            u = k/6
            x = span*((i+u)/stripes-.5)
            for j in range(9):
                v = j/8
                y = -drop*v**1.25-.028*sin(pi*u)*sin(v*pi)
                verts.append((x,y,.088+(sail-.088)*v))
            verts.append((x,-drop-.059,sail+.014))
            verts.append((x,-drop-.178-.055*sin(pi*u),sail+.007*sin(pi*u)))
        for k in range(6):
            for j in range(10):
                a = k*11+j
                faces.append((a,a+1,a+12,a+11))
        part(mat,verts,faces)
        f.sweep("linen",[verts[11*k+10] for k in range(7)],.008,6)


def grocer_sign(p):
    group("Letterpress")
    with local((1.15,0,0)):
        lettering("cream","D E A N E     M A R K E T",(-1.96,3.979,.134),7.36,.337)
        box("cast",(0,2.979,.024),(1.966,1.22,.064),.006)
        for s in SIDES:
            box("gilt",(s*.934,2.894,.064),(.023,.983,.023))
            box("gilt",(0,2.894+s*.481,.064),(1.892,.019,.018))
        lettering("cream","1801",(0,2.748,.074),.685,.237)
        for s in SIDES:
            box("pine",(s*1.081,1.817,.026),(.235,3.634,.246),.01)
            box("cast",(s*1.081,.283,.13),(.327,.567,.31),.01)
            box("pine",(s*1.081,.634,.13),(.345,.146,.324),.009)
            for dx in (-.069,-.033,0,.033,.069):
                rod("pine",(s*1.081+dx,.722,.152),(s*1.081+dx,3.494,.152),.014,10)
            box("cast",(s*1.081,3.517,.123),(.377,.168,.323),.008)
            for y in (.137,.478):
                rod("gilt",(s*1.081,y,.276),(s*1.081,y,.304),.027,8)
        # Raised entrance hood leaves the address visible below the fabric.
        with local((0,3.649,.09)):
            canvas(2.79,1.361,.489,11)
    with local((7.2,0,-5.633),ry(pi/2)):
        group("Letterpress")
        lettering("cream","GROCERIES    •    COFFEE",(0,3.964,.144),5.97,.286)
        for x in (-1.743,1.743):
            with local((x,3.667,.111)):
                canvas(3.331,1.028,.649,13)
    for x in (-5.02,-1.869):
        with local((x,3.677,.068)):
            canvas(3.048,1.043,.681,13)
    # Hanging blade, bolted strap plates and a bent compression brace.
    with local((-6.898,0,0)):
        group("Blade")
        box("cast",(0,3.317,.037),(.203,.747,.054),.006)
        rod("pine",(0,3.559,.062),(0,3.559,1.557),.034)
        bend("cast",[(0,3.029,.052),(0,3.527,.805),(0,3.527,1.309)],.021,.198)
        for z in (.639,1.247):
            for i in range(4):
                ring("gilt",(0,3.542-i*.055,z),Z if i%2 else X,.033,.009,12)
        rod("cast",(-.049,2.967,.942),(.049,2.967,.942),.518,48)
        for s in SIDES:
            ring("gilt",(.048*s,2.967,.942),X,.465,.016,46)
            lettering("cream","D",(.054*s,2.967,.942),.457,.493,axes=ry(s*pi/2))


def service_stairs():
    group("Service")
    z = -16.101
    # Landings are carried by wall brackets. Locked grille at the narrow lane.
    for a,b,y0,y1,n,stop in ((5.794,-.354,-.261,4.35,25,-1.89),(-1.89,-5.47,4.35,7.87,17,-7.034)):
        box("cast",((b+stop)/2,y1-.074,z),(b-stop,.134,1.221),.007)
        for x in (stop+.14,b-.13):
            beam("cast",(x,y1-.93,-15.49),(x,y1-.12,z-.534),.073,.071)
            box("cast",(x,y1-.579,-15.499),(.156,1.029,.052))
        for j in range(n):
            t = (j+.5)/n
            x,y = a+t*(b-a),y0+(y1-y0)*(j+1)/n
            box("steel",(x,y-.028,z),((a-b)/n+.015,.053,1.088),.004)
            box("cast",(x+(a-b)/n/2,y-.031,z),(.026,.079,1.11))
            if j%3 == 0:
                rod("cast",(x,y-.09,z-.558),(x,y+1.045,z-.558),.018,8)
        for sign in SIDES:
            u = z+sign*.563
            beam("pine",(a,y0-.053,u),(b,y1-.053,u),.078,.136)
            if sign<0:
                for h in (.544,1.117):
                    bend("cast",[(a,y0+h,u),(b,y1+h,u),(stop,y1+h,u)],.029)
        for x in (b,stop):
            rod("cast",(x,y1-.04,z-.566),(x,y1+1.115,z-.566),.025)
    for x in (6.955,-7.015):
        box("cast",(x,.915,z),(.092,.14,1.235))
        for u in (z-.61,z+.61):
            box("pine",(x,1.01,u),(.103,3.59,.113),.007)
        for u in (-.189,2.29):
            box("pine",(x,u,z),(.096,.104,1.221),.006)
        for j in range(10):
            rod("cast",(x,-.26,z-.524+j*.114),(x,2.526,z-.524+j*.114),.019,9)
        box("steel",(x,.962,z-.421),(.157,.178,.139),.011)
    # Closed stair enclosure and skirt along the gap to the adjoining property.
    for i in range(14):
        box("cast",(-6.79+1.045*i,.897,z-.65),(.044,3.04,.054))
    for h in (-.13,.818,2.386):
        box("cast",(0,h,z-.65),(14.2,.052,.065))
    for j in range(120):
        rod("cast",(-7.02+.117*j,-.471,z-.65),(-7.02+.117*j,2.436,z-.65),.011,6)
    solid("metal",(0,1.04,z),(14.109,3.354,1.315))


def flat_roof(p):
    w,d,r = p["width"]/2,p["depth"],p["radius"]
    h = sum(row["height"] for row in p["floors"])
    group("Roof")
    for x,z,sx,sz in ((-r/2,-d/2,2*w-r,d),(w-r/2,-(d+r)/2,r,d-r)):
        if sx<=.001:
            continue
        stock("roof",(x,h+.048+.015*(z+d),z),(sx,.096,sz),axes=rx(-.015))
    if r:
        quarter("roof",(w-r,-r),.0001,r,h,h+.096+.015*(d-r))
    for i in range(int(2*w)):
        x = i-w+.51
        end = -r if x>w-r else -.12
        z = (end-d)/2
        box("roof",(x,h+.101+.015*(z+d),z),(.044,.019,d+end),.003,rx(-.015))
    for sign in SIDES:
        end = -r if sign>0 else 0
        length = d+end
        for j in range(3):
            z = end-(j+.5)*length/3
            y = .65-.089*j
            x = sign*(w-.136)
            stock("brick",(x,h+y/2,z),(.268,y,length/3))
            box("granite",(x,h+y+.051,z),(.355,.102,length/3),.008)
            box("steel",(x-sign*.137,h+y-.139,z),(.015,.281,length/3))
    stock("brick",(0,h+.219,-d+.117),(2*w-.536,.438,.234))
    box("granite",(0,h+.469,-d+.117),(2*w-.536,.062,.31),.007)
    stock("brick",(-r/2,h+.249,-.122),(2*w-r,.498,.244))
    box("granite",(-r/2,h+.534,-.122),(2*w-r,.072,.302),.007)
    if r:
        quarter("brick",(w-r,-r),r-.24,r,h,h+.487)
        quarter("granite",(w-r,-r),r-.288,r+.05,h+.487,h+.57)
    for side in SIDES:
        x,z = side*(w-.78),-d*.68
        stock("brick",(x,h+.843,z),(.792,1.686,.662))
        box("granite",(x,h+1.743,z),(.941,.114,.788),.009)
        for s in SIDES:
            lathe("redstone",(x+.19*s,h+1.793,z),Y,[(0,.161),(.083,.154),(.32,.128),(.33,.151),
                  (.387,.15),(.387,.106),(.156,.109)],22,False)
            rod("soot",(x+.19*s,h+1.859,z),(x+.19*s,h+1.961,z),.128)
    for x in (-w+.346,w-.336):
        if "rear" in p.get("party",{}):
            rod("cast",(x,h+.077,-d+.41),(x,h+.143,-d+.41),.167,20)
            for radius in (.06,.104,.151):
                ring("steel",(x,h+.146,-d+.41),Y,radius,.009,18)
            continue
        bend("pine",[(x,h+.2,-d+.23),(x,h+.2,-d-.144),(x,-.145,-d-.144),
                    (x,-.32,-d-.372)],.074,.106,16)
        box("cast",(x,h+.023,-d-.165),(.321,.387,.24),.014)
        for j in range(int((h-.614)/1.737)+1):
            y = j*1.737+.614
            box("pine",(x,y,-d-.061),(.21,.058,.13),.006)
            ring("steel",(x,y,-d-.144),Y,.079,.011,16)
    for x,z in ((-2,-5.214),(2,-min(11.21,d-1.65))):
        y = h+.094+.015*(d+z)
        box("steel",(x,y+.108,z),(1.56,.231,1.104),.014)
        box("cream",(x,y+.517,z),(1.429,.63,1.002),.016)
        for i in range(12):
            box("cast",(x,y+.292+i*.041,z-.501),(1.263,.022,.043),.002,rx(.316))
        rod("cast",(x,y+.821,z),(x,y+.867,z),.398,32)
        for i in range(1,7):
            ring("steel",(x,y+.87,z),Y,.061*i,.009,32)
        bend("steel",[(x-.718,y+.27,z),(x-1,y+.27,z),(x-1,y-.112,z)],.043)




def till_print(p, label):
    """Local letterheads on the shared packing counter's slips and placard."""
    from trade_interiors import print_ink
    fixture,=[q for q in p["fixtures"] if q["asset"]=="market/till"]
    group("Interiors")
    # The paper and the brass clip belong to market/till. Work in the
    # unscaled coordinates of market.py so these labels move with the till.
    def heading(width,height):
        box("pine",(0,height*.405,.00042),(width*1.004,height*.194,.0009),.0002)
        print_ink("cream",label,(0,height*.405,.001),
                  width*.75,height*.102,"Sans",.00028)

    with local(fixture["at"],ry(fixture["yaw"]*pi/180)):
        card=ry(pi/2)@rx(-.132)
        with local(V((.329,.995,1.004))+card@V((0,.088,.0018)),card):
            heading(.157,.175)
        for i in range(2):
            with local((.316-i*.28,1.121,-1.695+i*.669),ry(pi/2)):
                heading(.168,.208)
        with local((-.1554,1.18,1.774),ry(-pi/2)):
            heading(.073,.065)
        for j,a in enumerate((.182,-.179,.066)):
            with local((-.19,.9873+j*.002,.491),ry(a-pi/2)@rx(-pi/2)):
                heading(.211,.279)


def store_finishes():
    from city_furnish import PREP_FEED
    group("ServiceTrim")
    # Flush hand-chain roller with an open curtain above the clear passage.
    box("cast",(1.15,2.478,-.285),(2.128,.281,.366),.018)
    for i in range(6):
        box("steel",(1.15,2.318+.034*i,-.087),(1.877,.031,.031),.004)
    for side in SIDES:
        x = 1.15+side*.976
        box("steel",(x,1.138,-.28),(.039,2.273,.093),.004)
        for h in (.133,.778,1.402,2.098):
            rod("cast",(x,h,-.343),(x,h,-.315),.009,6)
    # The grocer's enamel plaque and the later order limit, tied to the right jamb.
    with local((2.262,1.574,.192)):
        box("cast",(0,0,-.017),(.378,.526,.04),.012)
        box("pine",(0,0,.008),(.336,.491,.018),.006)
        for y in (-.198,.198):
            for x in (-.139,.139):
                rod("gilt",(x,y,.012),(x,y,.031),.009,8)
        lettering("gilt","DEANE",(0,.129,.019),.259,.052,"Serif",.004)
        lettering("cream","GROCERS",(0,.063,.019),.213,.033,"Sans",.004)
        with local((-.038,-.121,.022),rz(.079)):
            box("linen",(0,0,0),(.331,.178,.003),.0006)
            for x in SIDES:
                box("mat",(x*.113,.086,.003),(.037,.056,.002),.0003,rz(.21*x))
            lettering("umber","WATER LIMIT",(0,.031,.003),.278,.037,"Sans",.001)
            lettering("wine","2 PER FAMILY",(0,-.031,.003),.264,.032,"Sans",.001)
    # Half-height slatted shades and the remaining weighted pull cords.
    for x,n in ((-5.25,6),(-1.12,9),(3.32,4)):
        for i in range(n):
            box("linen",(x,2.801-i*.091,-15.111),(1.69,.019,.103),.003,rx(.58))
        box("walnut",(x,2.878,-15.117),(1.73,.075,.107),.005)
        for s in SIDES:
            rod("linen",(x+s*.611,2.875,-15.06),(x+s*.611,2.798-n*.091,-15.06),.005,6)
        rod("linen",(x+.782,2.87,-15.048),(x+.782,1.823,-15.048),.006,6)
        rod("walnut",(x+.782,1.762,-15.048),(x+.782,1.858,-15.048),.019,8)
    for x,z in ((-1.08,-9.778),(3.2,-9.778)):
        box("pine",(x,2.694,z),(1.346,.342,.062),.014)
        for s in SIDES:
            rod("gilt",(x+s*.605,2.693,z+.03),(x+s*.605,2.693,z+.05),.017,10)
        lettering("cream","PREP" if x<0 else "RECEIVING",(x,2.688,z+.037),.596 if x<0 else 1.066,.141,"Sans",.009)
    # Overhead cold-water feed and steel conduit return to the side meter.
    for x,z,normal in ((-6.844,-8.943,1),PREP_FEED,(6.84,-14.346,-1)):
        with local((x,0,z),ry(normal*pi/2)):
            for j in range(2):
                u = -.165+j*.127
                bend("steel",[(u,-.006,0),(u,3.525,0),(u,3.525,.586),(u,3.853,.586),
                              (u,3.853,1.646),(u,4.057,1.646)],.022,.089)
                for h in (.327,2.176,3.203):
                    box("cast",(u,h,-.035),(.083,.029,.07),.002)
                    ring("steel",(u,h,0),Y,.026,.006,12)
            box("pine",(-.092,1.462,.032),(.312,.46,.12),.012)
            box("steel",(-.092,1.462,.099),(.233,.345,.014),.003)
            for i in range(3):
                box("cast",(-.094,1.54-i*.077,.121),(.088,.035,.047),.004)
    # Isolate chilled cases and the stock counter with worn protective foot rails.
    for x in (3.814,-3.439):
        bend("gilt",[(x,.025,-3.16),(x,.147,-3.16),(x,.147,-6.926),(x,.025,-6.926)],.019,.088)
        for z in (-3.16,-6.926):
            rod("cast",(x,.009,z),(x,.035,z),.057)
    # Two stamped anti-fatigue mats are fixed to the floor, level with the door saddle.
    for x,z,w,d in ((-2.159,-12.478,.685,2.079),(5.499,-4.924,.719,3.226)):
        box("mat",(x,.013,z),(w,.016,d),.005)
        for j in range(1,11):
            box("soot",(x+w*(j/11-.5),.021,z),(.021,.005,d-.073),.002)


def grocer(p):
    import_module("curb_build").assembly(p)
    for run in p["walls"]:
        wall(p,run)
    decks(p)
    bow(p)
    cornice(p)
    grocer_sign(p)
    store_finishes()
    till_print(p,"DEANE")
    flat_roof(p)
    service_stairs()
    for spec in p["aprons"]:
        apron(next(o for o in p["openings"] if o["id"]==spec["portal"]),spec)
    with local((7.2,0,-12.32),ry(pi/2)):
        group("Service")
        box("cast",(0,2.89,.44),(2.41,.112,.947),.008,rx(.088))
        for s in SIDES:
            beam("pine",(.938*s,2.389,.035),(.938*s,2.826,.76),.049,.071)
        for z in (.14,.826):
            box("steel",(0,2.961-.088*z,z),(2.399,.021,.082),.003,rx(.088))
        box("opal",(0,2.764,.244),(.627,.071,.192),.011)
        box("pine",(1.527,1.751,.045),(.882,.321,.09),.007)
        lettering("cream","DELIVERY",(1.527,1.758,.092),.775,.126,"Sans")


def export():
    name = sys.argv[sys.argv.index("--")+1]
    file = Path(sys.argv[sys.argv.index("--")+2])/(name+".json")
    p = json.loads(file.read_text())
    profiles.rng = random.Random(p["seed"])
    profiles.solids.clear()
    if p["archetype"]=="corner_store/1" and name=="main_1801":
        grocer(p)
    else:
        family, version = p["archetype"].split("/")
        from tools.architecture.puas.city_compile import RECIPES
        source = RECIPES[name][0]
        # The original bindery owns the common shopfront sections for the closed variants.
        if source == "counter_variants":
            source = "counter"
        if not source.isidentifier() or version!="1" or not (HERE/(source+"_build.py")).is_file():
            raise ValueError(p["archetype"])
        import_module(source+"_build").build(p)
        if p.get("streetscape"):
            import_module("curb_build").verge(p)
    if p.get("notices"):
        from trade_interiors import cork, ticket
        group("Interiors")
        for notice in p["notices"]:
            with local(notice["at"],ry(notice["yaw"]*pi/180)):
                if notice["label"]:
                    cork(notice["label"],notice["cards"])
                else:
                    ticket(*notice["cards"][0])
    for surface,at,dim,axes in profiles.solids:
        if min(dim)<=0:
            raise ValueError(f"invalid {surface} collider at {at}")
    path = file.with_suffix(".glb")
    from slab_finish import seat_partitions
    seat_partitions(p,f.groups)
    f.save(path)
    receipt = dict(groups=sorted(f.groups), solids=profiles.solids,
                   geometry_sha256=sha256(path.read_bytes()).hexdigest(),
                   manifest_sha256=sha256(file.read_bytes()).hexdigest())
    file.with_suffix(".assembly.json").write_text(json.dumps(receipt,separators=(",",":"))+"\n")


if __name__=="__main__":
    # One module for custom family hooks and these helpers when Blender uses __main__.
    sys.modules["city_build"] = sys.modules[__name__]
    export()
