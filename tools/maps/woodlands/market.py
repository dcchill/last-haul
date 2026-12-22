"""Rebuild the General Store fixture kit. Run with Blender --background --factory-startup --python.
Uses the same isolated background export as the other Woodlands fittings.
"""
import sys
from pathlib import Path
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent/'fidelity'))
from forms import (V, X, Y, Z, I, SIDES, ry, rx, rz, part, group, box, lathe, rod,
                   bridge, section, bend, ring, beam, sweep, save, pi, cos, sin)


def uv(i, u, v):
    return ((i%8+.02+.96*u)/8,1-(i//8+.98-.96*v)/8)


def print_face(i,p,w,h,R=I):
    corners = [(0,0),(1,0),(1,1),(0,1)]
    part('market_print',[V(p)+R@V(((u-.5)*w,(v-.5)*h,0)) for u,v in corners],
         [(0,1,2,3)],[[uv(i,u,v) for u,v in corners]])


def sleeve(front,back,r,base,top):
    # The printed sleeve *is* the cylinder, sharing the profile endpoints.
    # Overlaid, differently clocked cylinders can break through on the GPU.
    for j in range(2):
        a = j*pi-pi/2
        loops = [[V((sin(a+k*pi/10)*r,y,cos(a+k*pi/10)*r))
                  for k in range(11)] for y in [base,top]]
        faces = [(k,k+1,k+12,k+11) for k in range(10)]
        part('market_print',sum(loops,[]),faces,
             [[uv(front if j==0 else back,k%11/10,k//11) for k in f] for f in faces])


def goods():
    for i in range(28):
        group('sku_%02d'%i)
        if i<8:
            # Folded 6-inch cartons. Print extends onto the covers and spine.
            w,h,d = .155,.242,.056
            box('kraft',(0,h/2,0),(w,h,d),.0017)
            for s in SIDES:
                print_face(i if s>0 else i+24,(0,h/2,s*(d/2+.00035)),w-.002,h-.002,
                           I if s>0 else ry(pi))
                print_face(i+24,(s*(w/2+.00035),h/2,0),d-.002,h-.002,ry(s*pi/2))
            box('linen',(0,h+.0006,.009),(w-.003,.0012,.034),.0003)
        elif i<16:
            # Double seam, depressed lid, printed wrap. The join is at the rear.
            r = .043
            lathe('turned',(0,0,0),Y,[(0,r+.001),(.004,r+.001),(.006,r)],20)
            lathe('turned',(0,0,0),Y,[(.137,r),(.139,r+.001),(.143,r+.001),(.143,r-.002),
                  (.139,r-.003)],20)
            ring('turned',(0,.139,0),Y,.028,.0007,16)
            sleeve(i,i+16,r,.006,.137)
        elif i<24:
            # Crimped bags with curved gussets and a twisted seam.
            for s in SIDES:
                rows = []
                for j,(y,width,depth) in enumerate([(0,.053,.015),(.023,.061,.032),
                        (.117,.068,.035),(.188,.068,.012),(.206,.068,.001),(.225,.068,.001)]):
                    for k in range(9):
                        t = (k-4)/4
                        z = depth*(1-t**4)*(1+.13*sin(7*k+3*j+i))
                        rows.append((s*t*width,y+.003*sin(i+k) if j>3 else y,
                                     s*z+.026*t*y+.01*sin(i)*y))
                faces = [(k,k+1,k+10,k+9) for k in range(45) if k%9!=8]
                part('market_print',rows,faces,
                     [[uv(i if s>0 else i+8,k%9/8,rows[k][1]/.228) for k in f] for f in faces])
                if s==1:
                    part('kraft',rows[:9]+[(x,y,-z) for x,y,z in rows[:9]],
                         [(k,k+9,k+10,k+1) for k in range(8)])
            box('kraft',(0,.217,0),(.135,.014,.0015),.0002)
        else:
            # Moulded soda bottles, returnable neck and crown cap.
            lathe('smoke',V(),Y,[(0,.029),(.008,.034),(.022,.034),(.024,.033)],20)
            sleeve(i+32,i,.033,.024,.112)
            lathe('smoke',V(),Y,[(.112,.033),(.118,.034),(.126,.034),(.137,.032),
                  (.149,.026),(.163,.019),(.189,.014),(.217,.013),(.219,.016),
                  (.223,.016),(.225,.013),(.236,.013)],20)
            lathe('redpaint',V(),Y,[(.226,.016),(.232,.015),(.236,.015),(.238,.013)],16)
    for i in range(16):
        group('ticket_%02d'%i)
        special = i>=8
        h=.071 if special else .037
        R=rx(-.19) if special else I
        p=R@V((0,-h/2,0))
        box('linen',p,(.071,h,.001),0,R)
        print_face(32+i,p+R@Z*.0007,.07,h-.0008,R)


def bay(count):
    group('wall_bay' if count==5 else 'low_bay')
    # Rear origin. Adjustable cream enamel shelving with slotted standards,
    # braced feet and a hook-in backing panel under folded cap.
    height = .165+count*.36
    box('enamel',(0,height/2,.021),(1.106,height,.018))
    for j in range(count):
        for k in range(4):
            print_face(50,((k-1.5)*.275,.345+j*.36,.0304),.275,.36)
    for s in SIDES:
        x=s*.56
        box('enamel',(x,height/2,.031),(.026,height,.057))
        for j in range(count):
            print_face(51,(x,.345+j*.36,.060),.024,.36)
        box('iron',(x,.069,.26),(.029,.097,.503))
        for z in [.057,.46]:
            rod('bolt',(x,0,z),(x,.026,z),.019,10)
        box('zinc',(s*.56,.128,.258),(.027,.027,.505))
    box('enamel',(0,height,.03),(1.145,.019,.062))
    box('slate',(0,.085,.46),(1.093,.116,.026))
    box('iron',(0,.036,.476),(1.097,.025,.022))
    for j in range(count):
        y=.165+j*.36
        d=.525 if not j else .467
        # Brake-formed shelf with return lip and ticket channel.
        profile = [(.054,0),(d-.002,0),(d,-.002),(d,-.042),(d-.024,-.042),
                   (d-.024,-.039),(d-.005,-.039),(d-.005,-.009),(.054,-.009)]
        section('enamel',profile,(0,y,0),1.099,ry(-pi/2))
        box('patina',(0,y-.022,d+.002),(1.098,.036,.004),.0005)
        for dy in [-.004,-.042]:
            box('zinc',(0,y+dy,d+.005),(1.098,.004,.012),.0006)
        for s in SIDES:
            outline = [(.058,-.01),(d-.01,-.01),(d-.01,-.041),(.174,-.086),
                       (.091,-.118),(.058,-.118)]
            section('enamel',outline,(.54*s,y,0),.012,ry(-pi/2))


def crate():
    group('orchard')
    for s in SIDES:
        for t in SIDES:
            box('walnut',(.303*s,.158,.207*t),(.028,.316,.031))
        for j in range(3):
            y=.067+j*.102
            box('oak',(0,y,.231*s),(.674,.086,.016))
            if j==2:
                # Hand aperture with real through clearance.
                box('oak',(.326*s,y+.031,0),(.016,.024,.444))
                box('oak',(.326*s,y-.033,0),(.016,.020,.444))
                for t in SIDES:
                    box('oak',(.326*s,y-.002,t*.148),(.016,.047,.146))
            else:
                box('oak',(.326*s,y,0),(.016,.086,.444))
            for t in SIDES:
                rod('iron',(.301*t,y,.239*s),(.301*t,y,.242*s),.004,8)
        print_face(49,(0,.167,s*.24),.231,.082,I if s==1 else ry(pi))
    for j in range(5):
        box('oak',(0,.009,(j-2)*.087),(.615,.018,.083))


def till():
    # Back faces the employee. Surface at .985 m. Cable returns are drilled
    # through the counter under the card terminal and printer.
    group('till')
    box('rubber',(0,.059,0),(.771,.118,4.20),.01)
    box('walnut',(0,.524,0),(.848,.816,4.26),.006)
    for j in range(6):
        z=(j-2.5)*.704
        for k in range(6):
            box('patina',(.433,.523,z+(k-2.5)*.109),(.017,.661,.107),.002)
        box('walnut',(.448,.522,z-.34),(.066,.826,.061),.005)
        if j==5:
            box('walnut',(.448,.522,z+.34),(.066,.826,.061),.005)
        # Fixed drawer banks along the clerk side.
        for k in range(3):
            y=.25+.261*k
            box('oak',(-.44,y,z),(.034,.252,.695),.005)
            bend('brass',[(-.453,y+.052,z+q) if abs(q)>.135 else (-.501,y+.052,z+q)
                        for q in [-.146,-.134,.134,.146]],.008,.016)
            box('brass',(-.46,y-.038,z),(.006,.058,.119))
            box('ivory',(-.464,y-.039,z),(.002,.041,.104),0)
    for y in [.158,.885]:
        box('walnut',(.451,y,0),(.074,.104,4.268),.005)
        box('oak',(.49,y,0),(.013,.037,4.255),.005)
    for s in SIDES:
        box('oak',(0,.526,2.141*s),(.846,.787,.021))
        for x in [-.37,.37]:
            box('walnut',(x,.526,2.161*s),(.094,.801,.027))
    box('iron',(0,.924,0),(.997,.018,4.342))
    for j in range(5):
        box('oak',((j-2)*.203,.959,0),(.2025,.052,4.359),.003)
    box('walnut',(.519,.958,0),(.028,.054,4.368),.009)
    box('brass',(.534,.953,0),(.003,.011,4.302),.001)
    register()
    # Two-tier wire basket for countertop sales.
    for s in SIDES:
        bend('iron',[(.107,.985,.048+s*.379),(.108,1.38,.048+s*.379),
                     (.436,1.301,.048+s*.379),(.436,.985,.048+s*.379)],.008,.023)
    for j in range(2):
        y=1.017+j*.177
        box('zinc',(.272,y,.048),(.321,.009,.765))
        for s in SIDES:
            for h in [.041,.089]:
                rod('iron',(.272+s*.158,y+h,-.331),(.272+s*.158,y+h,.427),.003,8)
            for k in range(11):
                zz=-.329+k*.0755
                rod('iron',(.272+s*.158,y,zz),(.272+s*.158,y+.091,zz),.003,8)
    # Packing station with a partly opened shipping carton, folded flaps.
    for i in range(2):
        x,z=.101-i*.28,-1.695+i*.669
        box('kraft',(x,.994,z),(.424,.018,.532))
        for s in SIDES:
            box('kraft',(x+.211*s,1.145,z),(.006,.317,.528),.001)
            box('kraft',(x,1.145,z+.264*s),(.412,.317,.006),.001)
            R=rz(-s*(1.18 if not i else .36))
            box('kraft',V((x+.211*s,1.302,z))+R@Y*.092,(.005,.189,.531),.001,R)
            R=rx(s*.43)
            box('kraft',V((x,1.30,z+.264*s))+R@Y*.051,(.407,.107,.005),.001,R)
        print_face(48,(x+.215,1.121,z),.168,.208,ry(pi/2))
        print_face(49,(x,1.146,z+.269),.269,.114)
    # Cash-only card leaning back in its clip.
    box('brass',(.329,.994,1.004),(.062,.018,.106),.004)
    R=ry(pi/2)@rx(-.132)
    p=V((.329,.995,1.004))+R@Y*.088
    box('linen',p,(.158,.176,.003),.0005,R)
    print_face(62,p+R@Z*.0018,.157,.175,R)
    # Roll of packing tape and felt-tip marker.
    lathe('kraft',(-.325,.985,-.416),Y,[(0,.058),(.044,.058),(.044,.038),
                                        (0,.038),(0,.058)],28,False)
    rod('rubber',(-.405,.991,-.713),(-.339,.991,-.543),.006)
    rod('oxide',(-.398,.991,-.695),(-.408,.991,-.72),.007)


def register():
    # Till drawer and POS screen.
    z=1.32
    box('rubber',(-.135,1.001,z),(.407,.032,.452),.006)
    box('iron',(-.135,1.07,z),(.432,.107,.483),.013)
    box('slate',(-.353,1.069,z),(.012,.081,.462),.005)
    rod('turned',(-.358,1.069,z),(-.367,1.069,z),.014)
    box('rubber',(-.368,1.069,z),(.003,.012,.002))
    lathe('iron',(-.051,1.123,z),Y,[(0,.103),(.01,.103),(.028,.042),(.223,.039)])
    rod('iron',(-.052,1.355,z),(-.147,1.355,z),.041)
    R=rz(-.233)
    p=V((-.164,1.36,z))
    box('rubber',p,(.056,.306,.446),.014,R)
    box('smoke',p-R@X*.027,(.006,.261,.409),.002,R)
    for i in range(17):
        box('iron',p+R@V((.028,.082,(i-8)*.019)),(.002,.039,.006),.0005,R)
    box('slate',(.188,1.331,z),(.054,.151,.293),.012)
    box('smoke',(.216,1.331,z),(.008,.121,.261),.004)
    rod('iron',(.188,.985,z),(.188,1.266,z),.022)
    # Angled card reader with a row of coloured keys and a coiled data cable.
    rod('iron',(.39,.985,1.66),(.39,1.112,1.66),.018)
    R=rz(-.34)
    p=V((.39,1.128,1.66))
    box('rubber',p,(.198,.045,.106),.012,R)
    box('smoke',p+R@V((-.046,.024,0)),(.083,.005,.087),.002,R)
    for i in range(4):
        for j in range(3):
            key = 'iron' if i<3 else ['oxide','ochre','jade'][j]
            box(key,p+R@V((.012+i*.021,.026,.027*(j-1))),(.017,.01,.021),.002,R)
    sweep('rubber',[(.31,1.143,1.66)]+[(.26+.01*cos(i),1.11-.002*i,1.66+.01*sin(i))
                                       for i in range(66)],.003,6)
    # Thermal printer, receipt with rolled lip.
    box('rubber',(-.141,1.061,1.774),(.21,.152,.179),.018)
    box('iron',(-.143,1.138,1.774),(.176,.014,.139),.006)
    box('smoke',(-.154,1.146,1.774),(.019,.004,.098),.001)
    box('linen',(-.154,1.18,1.774),(.002,.067,.076),0)
    print_face(48,(-.1554,1.18,1.774),.073,.065,ry(-pi/2))
    # Inbound manifest and half-empty cup of pens.
    for j,a in enumerate([.182,-.179,.066]):
        R=ry(a)
        y=.986+j*.002
        box('linen',(-.19,y,.491),(.303,.002,.238),0,R)
        print_face(48,(-.19,y+.0013,.491),.211,.279,R@ry(-pi/2)@rx(-pi/2))
    lathe('patina',(.065,.985,.826),Y,[(0,.04),(.117,.045),(.117,.042),(.012,.037)])
    for j in range(5):
        rod(['oak','oxide','slate'][j%3],(.065,.999,.826),
            (.065+.043*cos(j*2),1.15+.017*sin(j),.826+.049*sin(j*2)),.004,8)


def leaflet(index,p,w,h,turn=0):
    # Double-sided printed sheet, lifted crease, folded lower edge.
    R=rz(turn)
    points = [V(p)+R@V(((u-.5)*w,(v-.5)*h,z))
              for v,z in [(0,.009),(.09,.001),(.47,.0025),(1,.0006)] for u in [0,1]]
    faces = [(k,k+1,k+3,k+2) for k in [0,2,4]]
    part('market_print',points,faces,[[uv(index,n%2,[0,.09,.47,1][n//2]) for n in f] for f in faces])
    part('linen',points,[f[::-1] for f in faces])


def dispatch():
    group('noticeboard')
    box('kraft',(0,0,.016),(1.57,.965,.032))
    for s in SIDES:
        box('walnut',(s*.781,0,.023),(.039,1.004,.052),.004)
        box('walnut',(0,s*.481,.023),(1.537,.04,.052),.004)
    jobs=[(48,-.597,.183,.205,.314,.146),(53,-.28,.171,.325,.439,-.034),
          (54,.129,.205,.372,.299,.02),(63,.519,.217,.278,.273,-.09),
          (55,.111,-.189,.252,.311,.06),(48,-.181,-.225,.167,.248,.124),
          (60,-.53,-.188,.312,.168,-.182),(54,.514,-.168,.262,.211,.128)]
    for i,x,y,w,h,t in jobs:
        leaflet(i,(x,y,.032),w,h,t)
        p=V((x,y,.032))+rz(t)@Y*(h/2-.018)
        rod('redpaint',p,p+Z*.014,.007,10)
    group('wheat')
    leaflet(52,(0,0,0),.33,.41,.065)
    for s in SIDES:
        box('kraft',(s*.099,.194+s*.006,.004),(.04,.082,.002),.0004,rz(s*.12))
    group('ration')
    leaflet(61,(0,-.119,0),.161,.225,-.097)
    for s in SIDES:
        box('zinc',(s*.046,-.013,.002),(.022,.042,.007),.001)
    group('waybill')
    leaflet(48,(0,0,0),.204,.278)
    group('fair')
    leaflet(53,(0,0,0),.326,.456)
    # Outer wrapper, creased seam, one lifted flap and frayed packing tape.
    group('case_pack')
    box('kraft',(0,.141,0),(.598,.282,.358),.005)
    for s in SIDES:
        box('kraft',(0,.285,.091*s),(.595,.006,.176),.001)
        box('oak',(.299*s,.258,0),(.002,.049,.059),0)
        box('oak',(.299*s,.019,0),(.002,.037,.059),0)
    box('oak',(0,.289,0),(.596,.002,.06),0)
    print_face(60,(-.102,.148,.18),.269,.154)
    print_face(48,(.168,.115,.18),.126,.171,rz(-.045))
    print_face(48,(-.301,.112,0),.141,.155,ry(-pi/2))
    # Rear stock mezzanine rails bolt into the brick, clear of the receiving door.
    group('reserve')
    for k in range(4):
        box('oak',(0,-.022,.071+k*.136),(6.88,.044,.134),.003)
    box('iron',(0,-.052,.551),(6.893,.086,.021),.004)
    for j in range(7):
        x=(j-3)*1.082
        box('iron',(x,-.213,.023),(.065,.396,.046))
        box('iron',(x,-.065,.28),(.061,.041,.51))
        beam('iron',(x,-.33,.022),(x,-.066,.473),.033,.043)
        for y in [-.14,-.371]:
            rod('zinc',(x,y,.045),(x,y,.058),.013,6)
    # Wire shopping basket with curved wire handles and welded rods.
    group('basket')
    box('patina',(0,.008,0),(.367,.016,.237),.005)
    for y in (.029,.087,.154,.211):
        a=.18+.139*y
        b=.117+.106*y
        sweep('patina',[(a-.02,y,b),(-a+.02,y,b),(-a,y,b-.02),(-a,y,-b+.02),
                        (-a+.02,y,-b),(a-.02,y,-b),(a,y,-b+.02),(a,y,b-.02)],.005,8,True)
    for s in SIDES:
        for i in range(-6,7):
            rod('patina',(i*.027,.01,s*.116),(i*.031,.211,s*.14),.0035,6)
        for j in range(-3,4):
            rod('patina',(s*.181,.01,j*.027),(s*.21,.211,j*.031),.0035,6)
        bend('zinc',[(-.204,.20,0),(-.221,.222,.147*s),(.221,.222,.147*s),
                     (.204,.2,0)],.005,.041)
        rod('rubber',(-.09,.222,.147*s),(.09,.222,.147*s),.012)


if __name__=='__main__':
    goods()
    bay(5)
    bay(4)
    crate()
    till()
    dispatch()
    save('market.glb')
