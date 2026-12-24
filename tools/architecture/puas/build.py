"""Blender compiler for the iron-front program. Run in background, factory startup only."""
import json
import random
import subprocess
import sys
from math import pi, cos, sin, tau, atan2, hypot
from pathlib import Path

import bpy

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parents[1]/"maps/woodlands/fidelity")]
import forms as f
from forms import V, X, Y, Z, I, rx, ry, rz, box, part, section, rod, ring, bend, beam, lathe, group, SIDES
import plan as source
import grade

P = None
OUT = source.OUT
rng = None
solids = []
ORIGIN, AXES = V((0, 0, 0)), I
FLOORS = {}
INK = {}


def solid(material, at, size, axes=I):
    solids.append([material, list(ORIGIN + AXES @ V(at)), size, [list(c) for c in (AXES @ axes).col]])


def lettering(key, word, center, w, h, face="Serif", depth=.017, axes=I):
    """Raised sign face in local metres. Fonts are outlines only, as in merchants.py."""
    if face not in INK:
        path = subprocess.check_output(["fc-match", "-f", "%{file}", f"Liberation {face}:style=Bold"], text=True)
        if "Liberation" not in path:
            raise ValueError("Install Liberation Sans and Serif before rebuilding")
        INK[face] = bpy.data.fonts.load(path)
    curve = bpy.data.curves.new("Sign", "FONT")
    curve.font, curve.body, curve.extrude = INK[face], word, .03
    curve.space_character, curve.resolution_u = 1.17, 4
    ob = bpy.data.objects.new("Sign", curve)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.update()
    glyph = ob.to_mesh()
    verts = [v.co.copy() for v in glyph.vertices]
    lo, hi = V(map(min,zip(*verts))), V(map(max,zip(*verts)))
    pts = [V(center)+axes@V(((p.x-lo.x)/(hi.x-lo.x)*w-w/2,
                           (p.y-lo.y)/(hi.y-lo.y)*h-h/2,(p.z-lo.z)/(hi.z-lo.z)*depth)) for p in verts]
    part(key, pts, [tuple(poly.vertices) for poly in glyph.polygons])
    ob.to_mesh_clear()
    bpy.data.objects.remove(ob, do_unlink=True)


def stock(key, at, size, edge=0, axes=I, collision=""):
    """Project masonry courses and flooring continuously through adjacent cut pieces."""
    pts, faces = f.billet(tuple(size), edge, 1)
    world = [V(at)+axes@p for p in pts]
    tex = []
    for face in faces:
        a,b,c = (world[i] for i in face[:3])
        normal = (b-a).cross(c-a)
        direction = max(range(3), key=lambda i:abs(normal[i]))
        u,v = ((2,1),(0,2),(0,1))[direction]
        tex.append([(world[i][u], world[i][v]) for i in face])
    part(key, world, faces, tex)
    if collision:
        solid(collision, at, size, axes)


def pier(x, y, z, high):
    """Hollow fluted castings with moulded base, neck rings and abacus."""
    group("FrontJoinery")
    box("granite", (x,y+.068,z), (.505,.136,.49), .014)
    box("cast", (x,y+.172,z), (.439,.072,.429), .011)
    lathe("cast",(x,y,z),Y,[(.208,.202),(.23,.205),(.244,.184),(.26,.177),(.295,.182),
          (.31,.195),(.327,.194),(.34,.178),(.365,.167),(.41,.149)],40)
    lathe("cast",(x,y,z),Y,[(.403,.147),(high-.38,.133)],48)
    for i in range(20):
        v = V((sin(i*tau/20),0,cos(i*tau/20)))
        rod("cast",V((x,y+.427,z))+v*.146,V((x,y+high-.388,z))+v*.132,.012,8)
    lathe("cast",(x,y,z),Y,[(high-.396,.144),(high-.37,.154),(high-.364,.164),
          (high-.33,.16),(high-.317,.137),(high-.23,.142),(high-.17,.196),
          (high-.13,.21),(high-.11,.20),(high-.077,.204)],40)
    ring("gilt",(x,y+high-.234,z),Y,.154,.009)
    box("cast",(x,y+high-.04,z),(.476,.08,.474),.008)
    for s in SIDES:
        rod("steel",(x+.16*s,y+.143,z+.169),(x+.16*s,y+.226,z+.169),.016,6)
    solid("metal",(x,y+high/2,z),(.32,high,.32))


def sash(o):
    x,y,w,h = o["u"],o["at"][1],o["width"],o["height"]
    arch = "_arch_" in o["id"]
    top = y+h
    spring = top-w*.396 if arch else top
    mid = (y+spring)/2
    group("Window")
    if arch:
        # True segmental opening. Fill only the spandrel above the voussoirs.
        half, rise = w/2, top-spring
        curve = [(x+half*cos(i*pi/24),spring+rise*sin(i*pi/24)) for i in range(25)]
        for i in range(24):
            a,b = curve[i:i+2]
            section("brick",[a,b,(b[0],top+.045),(a[0],top+.045)],(0,0,-.148),.298)
        for i in range(13):
            fan = []
            for r, j in ((0,.018),(0,.982),(.185,.982),(.185,.018)):
                a = (i+j)*pi/13
                fan.append((x+(half+r)*cos(a),spring+(rise+r)*sin(a)))
            section("granite" if i==6 else "redstone",fan,(0,0,-.015),.176 if i==6 else .128)
        f.sweep("cream",[(a,b,-.116) for a,b in curve],.036,12)
        f.sweep("cast",[(a,b,-.087) for a,b in curve],.017,10)
        for i in range(4,24,4):
            rod("cream",(x,spring,-.123),(*curve[i],-.123),.015,8)
        ring("cream",(x,spring,-.112),Z,.17,.019)
        for s in SIDES:
            box("granite",(x+s*(half+.063),spring-.052,.017),(.27,.104,.153),.008)
    else:
        box("granite",(x,top+.085,-.05),(w+.34,.17,.215),.008)
        box("redstone",(x,top+.188,.014),(w+.38,.042,.115),.005)
    group("Glazing")
    # Single pane, no doubled alpha on exit.
    part("glass",[(x+dx*w/2,y+dy*h,-.155) for dx,dy in ((-1,0),(1,0),(1,1),(-1,1))],[(0,1,2,3)])
    solid("glass",(x,y+h/2,-.155),(w,h,.032))
    group("Window")
    for s in SIDES:
        for m,off,d,width in (("cast",.036,-.158,.072),("cream",.063,-.118,.043)):
            box(m,(x+s*(w/2-off),mid,d),(width,spring-y,.092),.004)
            box(m,(x,mid+s*((spring-y)/2-off),d),(w-.115,width,.089),.004)
    box("cream",(x,mid,-.115),(w-.13,.053,.092),.004)
    for i in range(1,3 if w>=1.35 else 2):
        bx = x-w/2+i*w/(3 if w>=1.35 else 2)
        box("cream",(bx,mid,-.136),(.024,spring-y-.122,.047),.003)
    box("granite",(x,y-.054,-.061),(w+.24,.108,.38),.008,rx(.035))
    box("cast",(x,y-.101,.11),(w+.15,.023,.019),.003)
    if o["floor"] != "street":
        group("Tenancy")
        # Recessed shade, roll, return wall and blind stop behind the reveal.
        drop = rng.uniform(.32,.84)*h
        box("linen",(x,top-drop/2,-.342),(w+.045,drop,.014),.003)
        rod("walnut",(x-w/2,top-drop,-.333),(x+w/2,top-drop,-.333),.015)
        box("umber",(x,y+h/2,-1.48),(w+1.2,h+1.03,.08))
        for s in SIDES:
            box("umber",(x+s*(w/2+.21),y+h/2,-.904),(.045,h+.71,1.20))
        if arch:
            box("walnut",(x,y+.146,-.625),(w-.12,.292,.41),.007)
            for i in range(5):
                box(rng.choice(["linen","umber","wine"]),(x-.35+i*.133,y+.438,-.626),(.124,.288,.315))


def doorway(o, t):
    x,y,w,h = o["u"],o["at"][1],o["width"],o["height"]
    group("DoorTrim")
    for side in SIDES:
        box("cast",(x+side*(w/2+.026),y+h/2,-t/2),(.052,h,t+.031),.004)
        for out in (.026,-t-.026):
            box("walnut",(x+side*(w/2+.056),y+h/2,out),(.112,h,.041),.005)
    box("cast",(x,y+h+.027,-t/2),(w+.19,.054,t+.10),.006)
    box("steel",(x,y+.006,-t/2),(w,.012,t+.07),.003)
    if o["state"]=="sealed":
        box("wine",(x,y+h/2,-.133),(w,h,.06),.008)
        solid("wood",(x,y+h/2,-.133),(w,h,.06))
        for n in range(3):
            box("umber",(x,y+.379+n*.72,-.094),(w-.18,.57,.034),.007)
        rod("gilt",(x+.456,y+1,-.085),(x+.456,y+1,.011),.047)
    if o["a"]=="exterior":
        box("granite",(x,y+h+.143,-.04),(w+.52,.174,.246),.01)


def wall(run):
    global ORIGIN, AXES
    ORIGIN = V((run["x"],0,run["z"]))
    AXES = ry({"front":0,"rear":pi,"west":-pi/2,"east":pi/2}[run["face"]])
    first = {name:len(rows) for name,rows in f.groups.items()}
    floor = FLOORS[run["floor"]]
    a = -run["span"]/2
    t = run["thickness"]
    y = floor["y"]
    top = y+floor["height"]
    openings = sorted((o for o in P["openings"] if o["run"]==run["id"]),key=lambda o:o["u"])
    outer = t>.2

    def panel(l,r,low,high):
        if r-l<.001 or high-low<.001:
            return
        group("Shell")
        center = ((l+r)/2,(low+high)/2,-t/2)
        stock("brick" if outer else "plaster",center,(r-l,high-low,t),collision="concrete")
        if y==0:
            group("Interiors")
            if outer:
                stock("wash",((l+r)/2,(low+high)/2,-t-.004),(r-l,high-low,.008))
            if low == 0:
                for z in ([-t] if outer else [-t,0]):
                    sign = -1 if z else 1
                    box("walnut",((l+r)/2,.097,z+sign*.014),(r-l,.194,.028),.003)
                    box("cast",((l+r)/2,.202,z+sign*.021),(r-l,.019,.046),.004)
    if run["id"]=="street_front":
        for s in SIDES:
            panel(3.9 if s==1 else -4.5,4.5 if s==1 else -3.9,0,top)
        panel(-3.9,3.9,3.28,top)
        shopfront(openings)
    else:
        for o in openings:
            x,base,w,h = o["u"],o["at"][1],o["width"],o["height"]
            jamb = .052 if o["kind"]!="window" else 0
            left,right = x-w/2-jamb,x+w/2+jamb
            panel(a,left,y,top)
            panel(left,right,y,base)
            panel(left,right,base+h+jamb,top)
            if o["kind"]=="window":
                sash(o)
            else:
                doorway(o,t)
            a = right
        panel(a,run["span"]/2,y,top)
    for name, rows in f.groups.items():
        for i in range(first.get(name,0),len(rows)):
            key,verts,polys,tex = rows[i]
            rows[i] = key, [ORIGIN+AXES@p for p in verts], polys,tex
    ORIGIN, AXES = V((0,0,0)), I


def shopfront(openings):
    entry = next(o for o in openings if o["id"]=="shop")
    setback = -entry["at"][2]
    height = entry["height"]
    for o in openings:
        if o["kind"]!="shopfront":
            continue
        x,z = o["u"],o["at"][2]
        w = o["width"]
        group("FrontJoinery")
        box("wine",(x,.286,z),(w,.572,.144),.008)
        for level,depth,span,key in ((.068,.093,.21,"cast"),(.124,.023,.228,"gilt"),(.564,.06,.199,"cast"),
                                    (.613,.045,.263,"walnut"),(height,.113,.151,"wine"),(3.22,.12,.182,"wine")):
            box(key,(x,level,z),(w,depth,span),.006)
        for i in range(3):
            u = x+(i-1)*w/3
            box("umber",(u,.34,z+.078),(w/3-.09,.337,.021),.004)
            box("wine",(u,.34,z+.091),(w/3-.17,.262,.022),.006)
            for s in SIDES:
                rod("gilt",(u+s*.33,.18,z+.09),(u+s*.33,.18,z+.103),.008,8)
        for i in range(7):
            u = x+(i-3)*w/6
            box("wine",(u,2.845,z),(.035,.693,.094))
            if i%3==0:
                box("wine",(u,1.537,z),(.069,1.859,.097))
                box("cast",(u,1.537,z+.056),(.022,1.859,.02))
        group("Glazing")
        part("glass",[(x+dx*w/2,y,z) for dx,y in ((-1,.6),(1,.6),(1,3.23),(-1,3.23))],[(0,1,2,3)])
        solid("wood",(x,.3,z),(w,.6,.16))
        solid("glass",(x,1.94,z),(w,2.68,.066))
    for side in SIDES:
        for x in (side*1.125,side*3.91):
            pier(x,0,.032,3.28)
        group("FrontJoinery")
        x = side*.939
        for y,h,key in ((.3,.6,"wine"),(2.85,.82,"wine"),(1.519,1.84,"glass")):
            box(key,(x,y,-(setback+.16)/2),(.082 if key!="glass" else .008,h,setback-.16))
        for z in (-setback,-.211):
            box("wine",(x,1.63,z),(.16,3.26,.136),.009)
        for y in (.121,.601,2.415):
            box("cast",(x,y,-.68),(.139,.062,.96))
        solid("glass",(x,1.635,-(setback+.15)/2),(.088,3.27,setback-.15))
        # Both storm leaves parked against the returns, with real pivots and pulls.
        x = side*.805
        z = -setback+.417
        box("wine",(x,.238,z),(.061,.476,.828),.007)
        box("wine",(x,2.374,z),(.064,.108,.828))
        for s in SIDES:
            box("wine",(x,1.397,z+s*.38),(.068,1.87,.069))
            rod("gilt",(x,1.06,z+.37),(x-side*.083,1.06,z+.37),.015)
        bend("gilt",[(x,1.03,z+.34),(x-side*.104,1.03,z+.34),
                     (x-side*.104,1.35,z+.34),(x,1.35,z+.34)],.014)
        box("gilt",(x-side*.035,.143,z),(.007,.183,.783))
        group("Glazing")
        box("glass",(x,1.395,z),(.007,1.836,.71),0)
        solid("wood",(x,1.21,z),(.067,2.42,.828))
    group("FrontJoinery")
    box("wine",(0,2.857,-setback),(1.78,.812,.115))
    box("cast",(0,2.824,-setback+.06),(1.62,.42,.041))
    for h in (2.64,3.01):
        box("gilt",(0,h,-setback+.089),(1.55,.014,.011))
    lettering("cream","17   •   WHARF",(0,2.815,-setback+.089),1.26,.143,"Sans")
    box("plaster",(0,3.294,-.51),(1.86,.065,1.40))
    box("steel",(0,.008,-setback),(1.71,.016,.176))
    for u in (-.46,.46):
        box("cast",(u,3.23,-.626),(.738,.068,.156),.01)
        box("opal",(u,3.19,-.626),(.674,.029,.106),.009)
    # Folded metal fascia, raised brass letters and cornice nose.
    box("wine",(0,3.666,.074),(8.97,.727,.212),.013)
    box("umber",(0,3.66,.182),(8.68,.601,.023))
    for h,d,w,m in ((3.302,.083,.53,"cast"),(3.39,.022,.474,"gilt"),(3.93,.023,.473,"gilt"),
                    (4.01,.088,.522,"cast"),(4.076,.065,.676,"cast"),(4.117,.018,.72,"steel")):
        box(m,(0,h,.044),(9.13,d,w),.006)
    lettering("cream","WICK  &  VALE",(0,3.657,.198),4.56,.39,depth=.047)
    for s,copy in zip(SIDES,("DRUGGISTS","SUNDRIES")):
        lettering("gilt",copy,(s*3.32,3.663,.199),1.397,.126,"Sans")
        for k in (-1,1):
            box("gilt",(s*3.32,3.66+k*.131,.198),(1.395,.009,.007))
        for i in range(5):
            rod("gilt",(s*4.172,3.44+i*.11,.19),(s*4.172,3.44+i*.11,.206),.017,12)
    clock()


def clock():
    group("Clock")
    x,y,z = 4.04,3.04,1.04
    for dy in (0,.62):
        box("cast",(x,y+dy,.068),(.25,.224,.136),.01)
        rod("cast",(x,y+dy,.12),(x,y+dy,z),.036)
    bend("cast",[(x,y-.275,.108),(x,y-.275,.47),(x,y,.869)],.023,.112)
    lathe("cast",(x-.145,y,z),X,[(0,.41),(.044,.425),(.058,.392),(.24,.392),(.254,.425),(.298,.41)],48)
    for s in SIDES:
        rod("cream",(x+s*.149,y,z),(x+s*.161,y,z),.356,48)
        ring("gilt",(x+s*.164,y,z),X,.373,.016,48)
        for i in range(12):
            a = tau*i/12
            box("cast",(x+s*.166,y+.303*cos(a),z+.303*sin(a)),(.011,.072,.021),.003,rx(a))
        for a,b in ((-s*1.131,.233),(s*2.353,.171)):
            beam("cast",(x+s*.175,y,z),(x+s*.175,y+b*cos(a),z+b*sin(a)),.021,.026)
        rod("gilt",(x+s*.163,y,z),(x+s*.208,y,z),.032)
    lathe("cast",(x,y+.39,z),Y,[(0,.082),(.087,.06),(.11,.13),(.14,.124),(.19,.065),(.256,.059)],28)
    rod("opal",(x,y+.649,z),(x,y+.713,z),.077,24)


def roof():
    group("Roof")
    # Tapered insulation to rear collector, flashed masonry upstands.
    for start,end,h in ((0,-11.2,11.25),(-11.2,-14,4.15)):
        length = start-end
        mid = (start+end)/2
        stock("roof",(0,h+.041+.009*length,mid),(8.68,.082,length),axes=rx(-.018))
        for x in range(-4,5):
            box("roof",(x,h+.092+.009*length,mid),(.041,.018,length),.004,rx(-.018))
        for s in SIDES:
            for j in range(2):
                run = length/2
                z = start-(j+.5)*run
                high = .42+.019*(2-j)*run
                stock("brick",(s*4.397,h+high/2,z),(.206,high,run))
                box("granite",(s*4.397,h+high+.046,z),(.314,.092,run),.009)
                box("steel",(s*4.284,h+.213+.018*(1-j)*run,z),(.024,.194,run))
        stock("brick",(0,h+.161,end+.087),(8.59,.322,.174))
        box("granite",(0,h+.356,end+.087),(8.601,.074,.252),.006)
    group("Crown")
    n = P["settings"]["upper_bays"]
    for i in range(n+1):
        x = (i-n/2)*8.1/n
        stock("brick",(x,7.631,.054),(.352,6.95,.109))
        for h in (4.236,7.642,11.029):
            box("granite",(x,h,.055),(.44,.114,.184),.009)
    for h,d,z,m in ((7.623,.092,.153,"redstone"),(7.705,.072,.186,"granite"),
                    (11.16,.142,.234,"granite"),(11.32,.286,.206,"cast"),
                    (11.51,.113,.423,"cast"),(11.613,.096,.525,"steel")):
        box(m,(0,h,z/2-.066),(9.12,d,z),.006)
    stock("brick",(0,11.443,-.13),(8.67,.386,.26))
    for i in range(23):
        x = (i-11)*.391
        box("cream",(x,11.366,.131),(.153,.178,.204),.006)
        section("cast",[(-.084,0),(.084,0),(.073,-.112),(.024,-.17),(-.039,-.17),(-.081,-.097)],
                (x,11.444,.185),.097)
    for side in SIDES:
        x,z = side*3.69,-6.72
        stock("brick",(x,11.964,z),(.77,1.428,.581))
        box("granite",(x,12.682,z),(.912,.124,.72),.011)
        for s in SIDES:
            lathe("redstone",(x+.19*s,12.74,z),Y,[(0,.159),(.063,.164),(.31,.125),
                  (.34,.152),(.38,.152),(.38,.097),(.115,.11)],28,False)
            rod("soot",(x+.19*s,12.805,z),(x+.19*s,12.858,z),.125)
    for x,z,y in ((2.31,-8.4,11.42),(-2.47,-12.78,4.237)):
        box("steel",(x,y+.099,z),(1.43,.202,1.01),.009)
        box("cream",(x,y+.493,z),(1.33,.637,.926),.012)
        for i in range(12):
            box("cast",(x,y+.26+i*.041,z-.47),(1.16,.022,.043),.002,rx(.32))
        rod("cast",(x,y+.798,z),(x,y+.839,z),.392,40)
        for i in range(1,7):
            ring("steel",(x,y+.842,z),Y,.06*i,.008,40)
        for i in range(6):
            a = i*pi/6
            beam("steel",(x-.38*cos(a),y+.852,z-.38*sin(a)),(x+.38*cos(a),y+.852,z+.38*sin(a)),.012,.009)
        bend("steel",[(x-.67,y+.26,z),(x-1,y+.26,z),(x-1,y-.24,z)],.043)


def services():
    group("Service")
    for x,y,z in [(-3.76,11.44,-11.2),(3.918,4.35,-14)]:
        # Flashed through-wall scupper into the collection box.
        box("cast",(x,y-.043,z+.109),(.321,.127,.289))
        box("steel",(x,y-.096,z+.233),(.385,.021,.278),.003)
        box("soot",(x,y-.033,z+.262),(.249,.084,.014))
        for u in (-.072,0,.072):
            rod("steel",(x+u,y-.079,z+.274),(x+u,y+.015,z+.274),.006,8)
        box("cast",(x,y-.153,z-.107),(.378,.332,.226),.014)
        box("steel",(x,y-.042,z-.139),(.434,.061,.291),.006)
        end = 4.39 if y>10 else .203
        bend("steel",[(x,y-.265,z-.129),(x,end,z-.129),(x,end-.068,z-.393)],.067,.09,20)
        for i in range(int((y-end)/1.6)+1):
            h = end+.24+1.56*i
            lathe("cast",(x,h,z-.129),Y,[(0,.083),(.032,.083),(.045,.072),(.103,.072)],20)
            box("cast",(x,h+.018,z-.045),(.234,.046,.087))
    # Cable trunk and saddles on the former party-wall return.
    bend("steel",[(-4.572,1.735,-1.46),(-4.572,3.716,-1.46),(-4.572,3.716,-7.58),
                  (-4.572,4.179,-7.58),(-4.572,4.179,-7.78)],.022)
    bend("steel",[(-4.673,.676,-11.581),(-4.673,-.091,-11.581)],.027)
    solid("metal",(-4.64,1.019,-11.075),(.29,.94,1.116))
    for i in range(6):
        box("cast",(-4.548,3.718,-1.799-i*1.052),(.112,.078,.035))
    for y in (4.018,7.542,11.081):
        for z in (-1.14,-4.36,-7.16,-10.54):
            for s in SIDES:
                if s>0 and (z==-7.16 and y==7.542 or z==-4.36 and y==7.542):
                    continue
                rod("cast",(s*4.498,y,z),(s*4.535,y,z),.077,16)
                for angle in (-.691,.691):
                    box("cast",(s*4.531,y,z),(.036,.483,.044),.004,rx(angle))
                rod("steel",(s*4.534,y,z),(s*4.583,y,z),.038,6)
    # Chamfered water table at the exposed foundation, turning at the returns.
    for side in SIDES:
        stock("granite",(side*4.512,.152,-6.996),(.054,.35,14.04),.004)
        box("granite",(side*4.53,.348,-6.996),(.084,.075,14.064),.008)
        box("granite",(side*4.216,.148,.028),(.588,.349,.063),.005)
    # Supported rain hood over the delivery, clear of the office service unit.
    for x in (-2.586,-.514):
        beam("cast",(x,2.447,-14.048),(x,2.802,-14.862),.043,.043)
        box("cast",(x,2.669,-14.032),(.082,.528,.064))
    box("cast",(-1.55,2.888,-14.524),(2.39,.072,1.075),.009,rx(-.108))
    for i in range(10):
        box("steel",(-2.708+i*.257,2.931,-14.521),(.027,.037,1.075),.004,rx(-.108))
    box("steel",(-1.55,2.791,-15.059),(2.395,.134,.046),.006)
    # Secondary supply, meter bank, cut-off handle and visible riser saddles.
    for i in range(2):
        x = .172+i*.437
        box("steel",(x,1.48,-14.089),(.376,.52,.178),.014)
        lathe("cast",(x,1.515,-14.161),-Z,[(0,.14),(.065,.138),(.086,.113)],32)
        rod("cream",(x,1.515,-14.236),(x,1.515,-14.254),.104,32)
        ring("steel",(x,1.515,-14.258),Z,.119,.012,36)
        box("cast",(x,1.521,-14.256),(.119,.052,.009))
        for j in range(4):
            box("cream",(x-.039+j*.025,1.521,-14.262),(.011,.029,.005))
        bend("steel",[(x,1.29,-14.09),(x,.49,-14.09),(x+.151,.354,-14.09),(x+.151,-.11,-14.09)],.032)
        bend("steel",[(x,1.68,-14.09),(x,3.122+i*.093,-14.09),(-1.55,3.122+i*.093,-14.09),(-1.55,2.65,-14.06)],.021)
        for y in (.77,2.19):
            box("cast",(x,y,-14.059),(.131,.032,.124))
    box("cast",(-1.55,2.652,-14.12),(.68,.172,.232),.022)
    box("opal",(-1.55,2.63,-14.245),(.579,.099,.036),.011)
    lettering("cream","DELIVERIES",(-1.55,2.331,-14.169),1.013,.103,"Sans",.009,ry(pi))
    for x in (-2.62,-.442):
        lathe("ochre",(x,-.064,-14.788),Y,[(0,.114),(.85,.114),(.929,.10),(.964,.066),(.972,.01)],24)
        ring("cast",(x,.699,-14.788),Y,.115,.018)
        solid("metal",(x,.417,-14.788),(.216,.956,.216))
    # Covered collection barrel with lid, hinge and castor foot.
    for x in (2.49,3.178):
        z = -14.676
        lathe("pine",(x,.026,z),Y,[(-.056,.222),(-.046,.238),(0,.238),(.036,.236),(.743,.291),(.762,.32),(.798,.317)],32)
        for i in range(14):
            a = i*tau/14
            rod("pine",(x+.227*cos(a),.107,z+.227*sin(a)),(x+.291*cos(a),.753,z+.291*sin(a)),.013,8)
        lathe("cast",(x,.819,z),Y,[(0,.322),(.031,.322),(.066,.29),(.122,.18),(.134,.082)],32)
        bend("cast",[(x-.09,.927,z),(x-.09,.995,z),(x+.09,.995,z),(x+.09,.927,z)],.016)
        solid("metal",(x,.45,z),(.549,.943,.557))


def private_stair():
    group("FireEscape")
    # Locked lower cage across the full width, three strings, 24 risers.
    top = next(o for o in P["openings"] if o["id"]=="private")
    x = 5.217
    y = top["at"][1]
    z = top["at"][2]+.809
    run = .271*24
    box("cast",(x,y-.073,z-.816),(1.434,.146,1.632),.007)
    solid("metal",(x,y-.073,z-.816),(1.434,.146,1.632))
    for offset in (-.617,.01,.617):
        beam("cast",(x+offset,-.073,z+run),(x+offset,y-.094,z),.092,.181)
    def step(i):
        return (y+.03)*i/24-.03,z+run*(1-i/24)
    for i in range(1,25):
        h,d = step(i)
        box("cast",(x,h-.027,d+.13),(1.32,.054,.278),.005)
        box("steel",(x,h-.016,d+.265),(1.321,.039,.026))
    for s in SIDES:
        u = x+s*.662
        for i in range(25):
            h,d = step(i)
            rod("cast",(u,h-.06,d),(u,h+1.04,d),.032 if i%4==0 else .016,10)
        for h in (.58,1.035):
            rod("cast",(u,h,z+run),(u,y+h,z),.028)
        rod("cast",(u,-.067,z-1.471),(u,y+.04,z-1.471),.058)
        beam("cast",(u,2.62,z-1.479),(u,y-.085,z-.056),.062,.062)
        for h in (y+.52,y+1.03):
            rod("cast",(4.5,h,z-1.584),(x+.662,h,z-1.584),.028)
            rod("cast",(x+.662,h,z-1.584),(x+.662,h,z),.028)
        for j in range(6):
            rod("cast",(x+.662,y,z-j*.309),(x+.662,y+1.04,z-j*.309),.022)
    start = z+run+.12
    for i in range(13):
        rod("cast",(x-.68+i*.113,-.04,start),(x-.68+i*.113,2.31,start),.018,10)
    for h in (.087,1.1,2.294):
        box("cast",(x,h,start),(1.43,.074,.062))
    for j in range(20):
        rod("cast",(x+.69,-.05,start-j*.151),(x+.69,2.31,start-j*.151),.018,8)
    box("cast",(x+.69,2.294,start-1.49),(.058,.084,3.01))
    box("steel",(x+.45,1.056,start+.04),(.304,.33,.05),.007)
    lathe("gilt",(x+.45,1.056,start+.06),Z,[(0,.053),(.044,.053),(.052,.038)])
    solid("metal",(x,1.137,start),(1.42,2.33,.062))
    solid("metal",(x+.69,1.137,start-1.48),(.058,2.33,3.03))
    solid("metal",(x,y/2-.151,z+run/2),(1.364,.254,hypot(run,y)),rx(atan2(y,run)))
    solid("metal",(x,y/2,z-1.471),(1.356,y,.127))
    # Painted outline name left from the previous occupant.
    group("Letterpress")
    lettering("ghost","VALE",(4.512,8.833,-4.55),5.75,1.32,axes=ry(pi/2),depth=.004)
    lettering("ghost","FINE  PAPERS",(4.512,7.623,-4.55),5.62,.483,"Sans",.004,ry(pi/2))
    for h in (7.12,9.84):
        box("ghost",(4.513,h,-4.55),(.006,.047,6.28))
    # Two concealed hinges per leaf and keeper fixed into the brick.
    for h in (.35,1.89):
        box("cast",(4.534,h,start),(.082,.224,.164),.004)
        rod("steel",(4.578,h-.082,start+.03),(4.578,h+.082,start+.03),.033)
        box("cast",(4.69,h,start+.023),(.236,.081,.036),.003)
    box("cast",(x+.674,1.055,start+.03),(.095,.355,.121),.004)
    box("steel",(x+.594,1.083,start+.087),(.20,.034,.046),.003)
    bend("steel",[(x+.239,.94,start+.012),(x+.239,.94,start+.121),
                  (x+.239,1.26,start+.121),(x+.239,1.26,start+.012)],.019,.044)


def verge():
    # Bolted tube guard at the exposed edge, returning into the refuse screen.
    x = -6.29
    for i in range(10):
        z = .58-i*1.65
        lathe("cast",(x,-.03,z),Y,[(0,.098),(.026,.098),(.054,.047),(.093,.036),
              (1.07,.036),(1.10,.044),(1.13,.044),(1.156,.023)],16)
        for s in SIDES:
            rod("steel",(x+.076*s,-.022,z),(x+.076*s,.014,z),.011,6)
    for y in (.445,.949):
        rod("cast",(x,y,.58),(x,y,-14.27),.026,12)
    solid("metal",(x,.524,-6.845),(.079,1.11,14.85))
    # Catch basin at the end of each flat service strip.
    for x in (-5.18,5.52):
        for z in (-13.735,-.35):
            box("cast",(x,-.036,z),(.69,.016,.384),.003)
            for s in SIDES:
                box("steel",(x,-.027,z+.182*s),(.688,.012,.019))
                box("steel",(x+.333*s,-.027,z),(.023,.012,.354))
            for i in range(12):
                box("cast",(x-.302+i*.055,-.024,z),(.021,.012,.356),.002)
    # Brick beds on the level rear pad, clear of both service aisles.
    for x,z in ((-5.26,-17.82),(5.617,-14.82)):
        stock("brick",(x,.126,z),(1.34,.312,1.33),.008,collision="concrete")
        box("soil",(x,.29,z),(1.12,.044,1.12))
        for s in SIDES:
            box("granite",(x+s*.621,.316,z),(.163,.09,1.40),.008)
            box("granite",(x,.316,z+s*.621),(1.075,.09,.161),.008)
        solid("wood",(x,2.136,z),(.234,3.76,.237))


def decks():
    for level, volume in zip(P["floors"], P["volumes"]):
        low = level["y"]
        depth = -volume["rect"][1]
        group("Shell")
        if low==0:
            stock("wood",(0,-.096,-depth/2),(9,.192,depth),collision="wood")
        stock("plaster",(0,low+level["clear"]+.107,-depth/2),(8.41,.214,depth-.596),collision="concrete")
        if low>0:
            stock("wood",(0,low-.048,-depth/2),(8.41,.096,depth-.596))
    group("Interiors")
    for z in (-2,-5,-8,-11):
        box("cast",(0,3.682,z),(8.429,.321,.062),.004)
        for y in (3.521,3.822):
            box("cast",(0,y,z),(8.43,.042,.221),.004)
        for s in SIDES:
            box("cast",(s*4.118,3.66,z),(.144,.347,.297))
            for a in range(3):
                rod("steel",(s*4.082,3.565+a*.087,z-.17),(s*4.082,3.565+a*.087,z+.17),.012,8)
    for i in range(13):
        box("cream",((i-6)*.64,3.831,-7),(.024,.037,13.36))
    for i in range(11):
        box("cream",(0,3.832,-.654-i*1.23),(8.38,.036,.022))
    for z in (-8.388,-8.562):
        for x in (-3.031,.187,3.712):
            box("cream",(x,1.26,z),(.111,.17,.021),.009)
            box("cast",(x,1.272,z+(.011 if z>-8.4 else -.011)),(.039,.081,.021))
            rod("steel",(x,1.317,z),(x,3.847,z),.013)
    # Grit mat, brass edge and worn coir inset.
    box("soot",(0,.007,-1.903),(1.764,.014,1.16),.007)
    box("mat",(0,.016,-1.903),(1.676,.009,1.083),.004)


def ground():
    group("Site")
    # Survey cut with a stem wall. The street and apron collision is baked
    # directly from this GLB surface, including the rolled loading curb.
    lot = json.loads(source.LOT.read_text())
    group("Grade")
    for key, tri in grade.panels(lot):
        axes = (2,1) if key=="granite" and abs(tri[0][0]-tri[2][0])<.001 else (0,2)
        if key=="granite" and abs(tri[0][2]-tri[1][2])<.001 and abs(tri[1][2]-tri[2][2])<.06:
            axes = (0,1)
        part(key,tri,[(0,1,2)], [[(p[axes[0]],p[axes[1]]) for p in tri]])
    group("Site")
    for s in SIDES:
        stock("paving",(s*5.5,-.093,-7),(2,.126,14),collision="concrete")
    stock("paving",(0,-.093,-16.5),(13,.126,5),collision="concrete")
    stock("soot",(0,-.119,1.9),(13,.116,3.8),collision="concrete")
    solid("concrete",(0,-.056,1.90),(13,.052,3.8))
    # Staggered brick walk with soldier course, kerb stones and the forecourt utility lid.
    for row in range(30):
        z = .06+row*.12
        start = -6.5
        while start < 6.499:
            width = min(.12 if row%2 and start == -6.5 else .24,6.5-start)
            key = rng.choice(["paver","paver","paver","terra","umber_stone"])
            if width>.007:
                # Only exposed bevel and top. The mortar bed closes the recessed sides.
                w, h = (width-.005)/2, .057
                y = -.030 + rng.uniform(-.0015,.0015)
                cx = start+width/2
                loops = [[(cx+i*(w-d),y-d,z+j*(h-d)) for i,j in [(-1,-1),(-1,1),(1,1),(1,-1)]]
                         for d in (0,.005)]
                loops[0] = [(u,v-.013,a) for u,v,a in loops[0]]
                loops[1] = [(u,v+.005,a) for u,v,a in loops[1]]
                f.bridge(key,loops,False)
                part(key,loops[1],[(0,1,2,3)])
            start += width
    for i in range(13):
        box("granite",(i-6,-.121,3.70),(.993,.182,.20),.009)
    for x,z in ((-5.47,2.566),(5.43,2.566)):
        box("soil",(x,-.026,z),(1.18,.026,1.24),.01)
        for s in SIDES:
            box("cast",(x+s*.604,-.016,z),(.04,.046,1.27))
            box("cast",(x,-.016,z+s*.621),(1.24,.046,.046))
        solid("wood",(x,2.79,z),(.311,5.66,.311))
    rod("cast",(3.642,-.045,1.352),(3.642,-.023,1.352),.326,40)
    for i in range(1,7):
        ring("steel",(3.642,-.021,1.352),Y,.05*i,.004,32)
    # Raised stone ends to the short walk. Keep a clear hand-truck line
    # down the middle. Two cast hydrant-side hoops at the cycle stand.
    for x in (-4.03,-3.34):
        bend("cast",[(x,-.075,3.43),(x,.821,3.43),(x,.821,2.41),(x,-.08,2.41)],.031,.221,16)
        for z in (2.41,3.43):
            lathe("steel",(x,-.03,z),Y,[(0,.103),(.017,.102),(.028,.054),(.06,.047)],24)
            for s in SIDES:
                rod("cast",(x+.076*s,-.02,z),(x+.076*s,.014,z),.012,6)
        solid("metal",(x,.39,2.92),(.077,.842,1.08))
    # Delivery van parked on the level apron with the tail toward receiving.
    solid("metal",(2.88,1.013,-17.47),(5.14,2.08,2.12))
    # Waste court screen and gate posts, inside the retained service platform.
    for i in range(4):
        z = -14.372-i*1.436
        box("cast",(-6.157,.938,z),(.084,1.938,.084),.007)
        box("steel",(-6.157,1.919,z),(.114,.03,.114),.004)
    for y in (.218,1.685):
        box("steel",(-6.134,y,-16.526),(.062,.104,4.34))
    for i in range(29):
        box("walnut",(-6.077,.949,-14.436-i*.149),(.044,rng.uniform(1.72,1.774),.14),.004)
    solid("wood",(-6.114,.914,-16.522),(.169,1.888,4.38))
    verge()


def build():
    global P, rng, FLOORS
    P = source.compile_plan()
    rng = random.Random(P["seed"])
    FLOORS = {r["id"]:r for r in P["floors"]}
    for run in P["walls"]:
        wall(run)
    decks()
    roof()
    services()
    private_stair()
    ground()
    for tag, pos, size, basis in solids:
        source.require(min(size)>0, f"bad collider {tag} at {pos}")
    # forms.save accepts an absolute path. Never export over a benchmark GLB.
    f.save(OUT/"wharf.glb")
    source.write(P)
    receipt = dict(plan_sha256=source.digest(P), solids=solids, groups=sorted(f.groups),
                   inputs=source.inputs(),
                   manifest_sha256=source.sha256((OUT/"wharf.json").read_bytes()).hexdigest(),
                   geometry_sha256=source.sha256((OUT/"wharf.glb").read_bytes()).hexdigest())
    (OUT/"assembly.json").write_text(json.dumps(receipt, separators=(",",":"))+"\n")


if __name__=="__main__":
    build()
