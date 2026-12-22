"""Cove residential kit. Run homestead_textiles.py first, then
blender -b --factory-startup -P tools/maps/woodlands/homestead.py
Godot metres. Hinges and curtain poles have their own setting-out origins.
"""
import sys
from pathlib import Path
from math import exp, tau

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent/'fidelity'))
from forms import (X, Y, Z, V, SIDES, pi, sin, cos, rx, ry, rz, box, lathe,
                   beam, part, rod, group, bend, sweep, ring, section, save)

pine, white = 'homestead_pine', 'homestead_lime'
red, moss, rug = 'homestead_check', 'homestead_spruce', 'homestead_coverlet'


def cloth(mat, nx, ny, point, reverse=False):
    points, uv, faces = [], [], []
    for j in range(ny+1):
        for i in range(nx+1):
            p,u,v = point(i/nx,j/ny)
            points.append(p)
            uv.append((u,v))
            n = j*(nx+1)+i
            if i<nx and j<ny:
                faces.append([n,n+1,n+nx+2,n+nx+1])
    part(mat, points, faces, [[uv[n] for n in f] for f in faces])
    if reverse:
        faces = [f[::-1] for f in faces]
        part(mat, points, faces, [[uv[n] for n in f] for f in faces])


def dining():
    # The 764 mm serving surface and four chair backs fit the legacy
    # search and collision envelope. The carved seats face the long sides.
    for name,wood,cloth_mat in [('dining','walnut',red),('breakfast',pine,moss)]:
        group(name)
        for side in SIDES:
            box(wood,(0,.647,side*.337),(1.345,.111,.039),.005)
            box('oak',(0,.594,side*.355),(1.327,.013,.013))
            box(wood,(side*.664,.646,0),(.04,.11,.66))
            for end in SIDES:
                p = V((.667*end,0,.332*side))
                lathe(wood,p,Y,[(0,.036),(.012,.037),(.023,.032),(.237,.025),
                      (.251,.037),(.269,.038),(.29,.029),(.34,.032),(.415,.044),
                      (.447,.044),(.471,.032),(.48,.034),(.499,.044),(.545,.042),
                      (.551,.036),(.56,.039)],14)
                box(wood,p+Y*.63,(.094,.158,.092),.005)
                ring('oak',p+Y*.262,Y,.037,.003,12)
        box('oak',(0,.724,0),(1.573,.039,.834),.011)
        # Roll over the long edges. The checked cloth has a separate
        # indigo selvage and the weave follows the folds on the hanging drop.
        def drop(u,v):
            x,t = 1.615*(u-.5),1.28*(.5-v)
            r = max(0,abs(t)-.411)
            angle = min(pi/2, r/.017)
            flap = max(0,r-.017*pi/2)
            fold = .009*sin(u*58+v)+.015*sin(21*u+1.8*v)+.014
            z = min(.411,abs(t))+.017*sin(angle)+fold*flap*6
            y = .764-.017*(1-cos(angle))-flap*(.99+fold)
            return V((x,y,z if t>0 else -z)),x*1.47,t*1.47
        cloth(cloth_mat,48,54,drop)
        for side in SIDES:
            sweep('linen',[drop(i/68, .018 if side<0 else .982)[0]+Z*-.001*side for i in range(69)],.003,6)
        for side in SIDES:
            for place in SIDES:
                # Bent comb back, with tapered spindles entering a curved rail.
                shift = .008 if place*side>0 else -.012
                pivot = V((.43*place,0,(.548+shift)*side))
                turn = ry((0 if side>0 else pi)+.046*place-.008*side)
                def point(x,y,z):
                    return pivot+turn@V((x,y,z))
                for i in SIDES:
                    for j in SIDES:
                        foot = point(i*.182,0,j*.182)
                        tenon = point(i*.15,.427,j*.153)
                        lathe(wood,foot,tenon-foot,[(0,.014),(.016,.019),(.06,.015),
                              (.173,.019),(.19,.023),(.203,.018),(.36,.022),
                              (.381,.027),(.427,.024)],10)
                    rod('oak',point(i*.17,.172,-.165),point(i*.17,.172,.165),.012,9)
                    beam(wood,point(i*.161,.383,.167),point(i*.161,.383,-.167),.037,.059)
                    a,b = point(i*.162,.42,.15),point(i*.203,.967,.228)
                    lathe(wood,a,b-a,[(0,.021),(.297,.018),(.32,.021),(.35,.018),
                            (.516,.021),(.547,.025),(.564,.021),(.577,.009)],12)
                rod(wood,point(-.173,.176,0),point(.173,.176,0),.015,10)
                outline = []
                for cx,cz,m in [(.16,.14,0),(-.16,.14,1),(-.16,-.14,2),(.16,-.14,3)]:
                    for k in range(5):
                        a = (m+k/4)*pi/2
                        outline.append((cx+.052*cos(a),cz+.052*sin(a)))
                section('oak',outline,point(0,.426,0),.037,turn@rx(pi/2))
                sweep('walnut',[point(x,.437,z) for x,z in outline],.005,8,True)
                for j in range(-2,3):
                    a = point(.053*j,.438,.153-.009*j*j)
                    b = point(.065*j,.89,.25-.003*j*j)
                    rod(wood,a,b,.0125,10,.009)
                for h in (.853,.913):
                    sweep(wood,[point(i*.0194,h+.041*cos(.148*i),.253-.00039*i*i)
                                for i in range(-10,11)],.024 if h>.9 else .015,10)


def curtains():
    # One sewn pair fits a 1.35 m opening. Pole and finials stay above
    # the casing, and a draw band gathers each panel a third above its hem.
    for name,body,binding in [('parlor',moss,'straw'),('cafe',red,'linen')]:
        group(name)
        rod('iron',(-.974,0,0),(.974,0,0),.014,12)
        for s in SIDES:
            lathe('brass',(s*.93,0,0),s*X,[(0,.023),(.023,.024),(.028,.017),
                        (.048,.03),(.064,.028),(.079,.01)],12)
            rod('iron',(s*.889,.001,0),(s*.889,-.04,-.152),.012)
            rod('brass',(s*.889,-.04,-.161),(s*.889,-.04,-.131),.034)
            for k in range(7):
                ring('brass',(s*(.448+.068*k),0,0),X,.023,.004,12)
            def at(u,v):
                tie = exp(-((v-.648)/.155)**2)
                span = .436-.267*tie+.03*v
                wave = 11.8*pi*u+.52*sin(u*8+v*3)
                x = s*(.651+tie*.099)+(u-.5)*span
                y = -.022-1.608*v+.013*v*cos(13*u+1)+.008*v*sin(wave)
                z = (.039-.021*tie)*cos(wave)+.016*sin(v*3)+.009*sin(u*7)
                return V((x,y,z)),u*.84,v*1.28
            cloth(body,36,16,at)
            for v in [.03,.957,.989]:
                sweep(binding,[at(i/36,v)[0] for i in range(37)],.005,6)
            for y in [-1.028,-1.044,-1.06]:
                sweep(binding,[(s*.75+.108*cos(i*tau/20),y,.009+.038*sin(i*tau/20))
                               for i in range(20)],.01,6,True)
            lathe(binding,(s*.696,-1.188,.044),Y,[(0,.021),(.06,.011),(.073,.014),(.14,.003)],10)
        # Shallow scallops on a gathered pelmet.
        def valance(u,v):
            z = .055+.019*cos(34*pi*u+.68*v)
            return V((1.81*(u-.5),-.008-v*(.136+.053*sin(2*pi*u)**2),z)),2.74*u,v*.21
        cloth(body,74,3,valance)
        sweep(binding,[valance(i/74,1)[0] for i in range(75)],.005,6)


def bedding():
    group('braid')
    # Historical rug sizes vary by room. The normalized support is scaled
    # in plan only, preserving the height of the woven edge.
    def panel(u,v):
        p = (u-.5, .013+.002*sin(18*u+7*v)*cos(v*22),.5-v)
        return V(p),u,v
    cloth(rug,22,26,panel)
    for s in SIDES:
        for i in range(54):
            x = (i-26.5)*.018
            beam('straw',(x,.009,s*.494),(x+.002*sin(i),.004,s*.517),.012,.005,0)
        box('ironwood',(s*.499,.008,0),(.003,.011,1),.001)
    group('reading')
    for side in SIDES:
        for end in SIDES:
            lathe('walnut',(side*.444,0,end*.19),Y,[(0,.021),(.025,.024),(.031,.02),
                     (.082,.017),(.118,.024),(.152,.022),(.178,.028),(.24,.017),(.343,.024)],14)
        box('walnut',(0,.34,side*.192),(.921,.063,.044),.004)
    box('oak',(0,.133,0),(.941,.022,.441),.005)
    box('walnut',(0,.382,0),(1.033,.041,.566),.011)
    box('oak',(0,.421,0),(1.098,.038,.598),.011)
    for j,tone in enumerate(['mosscloth','denim','hide','straw']):
        x,y = .146+.008*j,.16+.033*j
        box(tone,(x,y,.049),(.35,.033,.228),.002,ry(.04*j))
        box('linen',(x,y,.04),(.334,.025,.226),.002,ry(.04*j))


def shutters():
    for variant,tone in [('shutter',pine),('storm','walnut')]:
        group(variant)
        for side in SIDES:
            box(tone,(side*.188,0,0),(.064,1.37,.051),.004)
            box(tone,(0,side*.638,0),(.31,.094,.051),.003)
            box('iron',(0,side*.629,.029),(.388,.043,.008),.003)
            for x in [-.153,0,.153]:
                rod('brass',(x,side*.629,.032),(x,side*.629,.039),.009,8)
        box(tone,(0,-.029,0),(.32,.073,.051))
        for i in range(21):
            if i==10:
                continue
            box(tone,(0,(i-10)*.056,0),(.313,.021,.083),.002,rx(.802))
        for j in (-1,1):
            rod('iron',(j*.223,-.548,.019),(j*.223,-.457,.019),.012,10)
    group('door')
    # Origin at hinge. Solid raised panels below three narrow lites.
    for edge in [0,.602]:
        box(pine,(edge+.037,1.18,0),(.074,2.36,.052),.004)
    for y,h in [(.096,.192),(.979,.132),(2.26,.2)]:
        box(pine,(.338,y,0),(.529,h,.052),.004)
    for j in range(2):
        x = .208+j*.26
        box(pine,(x,.551,0),(.246,.717,.026),.006)
        box(pine,(x,.55,0),(.203,.667,.053),.011)
        for a in SIDES:
            box('oak',(x+a*.108,.552,0),(.008,.674,.039),.002)
    box(pine,(.338,.55,0),(.04,.723,.054))
    box('laminate',(.338,1.602,0),(.526,1.112,.009),.001)
    for x in [.249,.427]:
        box(pine,(x,1.603,0),(.021,1.13,.035))
    box(pine,(.339,1.828,0),(.543,.019,.036))
    for s in SIDES:
        box('iron',(.635,.958,s*.029),(.045,.179,.009),.004)
        lathe('brass',(.634,.992,s*.028),s*Z,[(0,.022),(.012,.025),(.016,.012),
              (.044,.013),(.051,.024),(.067,.029),(.081,.024),(.087,.014)],16)
    for y in [.229,1.263,2.138]:
        rod('iron',(0,y-.06,0),(0,y+.06,0),.014)
    group('bracket')
    # A sawn ogee with a raised bead, through-bolted to post and lintel.
    points = [(0,0),(.541,0),(.541,-.079),(.511,-.094)]
    for i in range(18):
        t = i*pi/34
        points.append((.517-.417*sin(t),-.515+.416*cos(t)))
    points += [(.074,-.543),(0,-.543)]
    section(white,points,(0,0,0),.073)
    for s in SIDES:
        sweep(pine,[(x-.031,y+.026,s*.036) for x,y in points[4:22]],.011,8)
        for x,y in [(.042,-.441),(.453,-.038),(.069,-.069)]:
            rod('iron',(x,y,.033*s),(x,y,.046*s),.012,8)
            ring('brass',(x,y,.039*s),Z,.016,.004,12)
    group('porch_lamp')
    lathe('iron',(0,0,0),Z,[(0,.084),(.023,.087),(.031,.069)],24)
    bend('iron',[(0,0,.028),(0,.11,.15),(0,.117,.264),(0,.026,.272)],.016,.057)
    lathe('patina',(0,.038,.27),-Y,[(0,.032),(.04,.051),(.074,.125),(.092,.161),
         (.101,.163),(.108,.155),(.093,.136),(.073,.101)],24)
    lathe('opal',(0,-.017,.27),-Y,[(0,.041),(.062,.068),(.128,.065),
         (.162,.049),(.174,.022)],20)
    for j in range(6):
        p = ry(j*pi/3)@X
        sweep('iron',[V((0,-.038,.27))+p*.085,V((0,-.173,.27))+p*.075,
                      V((0,-.195,.27))+p*.028],.004,6)
    ring('iron',(0,-.153,.27),Y,.077,.005)


def lamps():
    group('standard')
    lathe('brass',(0,0,0),Y,[(0,.174),(.019,.174),(.026,.136),(.041,.124),
          (.051,.057),(.08,.024),(.123,.018),(1.29,.014),(1.304,.025)],24)
    lathe('walnut',(0,1.01,0),Y,[(0,.023),(.035,.028),(.051,.024),(.086,.039),
          (.111,.045),(.138,.039),(.178,.027),(.212,.021)],16)
    for y,r in [(1.172,.221),(1.488,.124)]:
        ring('walnut',(0,y,0),Y,r,.007,36)
    def shade(u,v):
        a,r = -u*tau, .22-.097*v+.006*cos(u*tau*30)
        return V((cos(a)*r,1.172+.316*v,sin(a)*r)),u,v*.3
    cloth('linen',90,2,shade,True)
    lathe('opal',(0,1.242,0),Y,[(0,.03),(.062,.045),(.08,.04),(.098,.02)],14)
    rod('brass',(.062,1.274,.02),(.062,1.096,.02),.002)
    rod('walnut',(.062,1.111,.02),(.062,1.069,.02),.009)


def decoration():
    for name,index,w,h in [('landscape',-1,1.027,.511),('fern',0,.194,.363),('sorrel',3,.213,.39)]:
        group(name)
        a,b=w/2,h/2
        border=.092 if index<0 else .047
        box('linen',(0,0,.016),(w+2*border,h+2*border,.028),.005)
        for s in SIDES:
            box('walnut',(0,s*(b+border),.028),(w+border*2+.041,.041,.052),.006)
            box('walnut',(s*(a+border),0,.028),(.041,h+border*2-.041,.052),.006)
            box('brass',(0,s*(b+border-.026),.041),(w+border*2-.041,.011,.019))
            box('brass',(s*(a+border-.026),0,.041),(.011,h+border*2-.041,.019))
        def sheet(u,v):
            p=V(((u-.5)*w,(v-.5)*h,.031))
            if index<0:
                return p,.006+.988*u,.508+v*.486
            return p,(index+.008+.984*u)*.25,.008+.484*v
        cloth('homestead_ridge',1,1,sheet)
    group('loose_pages')
    # Open paperback and half a dozen dog's ears near the front.
    for s in SIDES:
        R=rz(.085*s)
        box('hide',(s*.07,.009,0),(.143,.006,.195),.003,R)
        box('linen',(s*.071,.019,0),(.132,.016,.184),.004,R)
        for j in range(2):
            def leaf(u,v):
                k=u if s>0 else 1-u
                p=(u-.5)*.136+s*.069,.027+.008*sin(k*pi)+k*(.014+j*.004)+v*v*k**5*.006,.092-.184*v
                return p,u,v
            cloth('linen',14,3,leaf,True)
        for j in range(21):
            if j in (2,12):
                continue
            z=(j-10)*.007
            width = .06 if j in (1,11,20) else .099
            sweep('ironwood',[(s*(.021+width*k/9),.027+.008*sin((.021+width*k/9)*pi/.136)
                      +.018*(.021+width*k/9)/.136+.0005,z) for k in range(10)],.00053,4)
    rod('ochre',(.158,.007,-.066),(.19,.007,.102),.005,8)
    rod('rind',(.158,.007,-.066),(.156,.007,-.079),.005,8,.001)
    group('pots')
    for x,h,tone in [(-.228,.241,'patina'),(-.032,.196,'ivory'),(.132,.167,'redpaint')]:
        p=V((x,0,0))
        r=h*.389
        lathe(tone,p,Y,[(0,r*.95),(.006,r),(.014,r*1.012),(h*.88,r),(h*.91,r*.91),(h*.96,r*.92)],24)
        lathe('iron',p+Y*h*.93,Y,[(0,r),(.01,r),(.02,r*.31),(.025,r*.14),(.037,r*.15),(.043,r*.216)],24)
        ring('brass',p+Y*h*.18,Y,r,.003,24)
        ring('brass',p+Y*h*.77,Y,r,.002,24)
    group('stockpot')
    lathe('patina',(0,0,0),Y,[(0,.09),(.008,.098),(.114,.102),(.118,.107),(.129,.106)],28)
    lathe('enamel',(0,.129,0),Y,[(0,.107),(.007,.107),(.031,.046),(.033,.013)],28)
    rod('iron',(0,.155,0),(0,.179,0),.019)
    ring('iron',(0,.118,0),Y,.106,.004)
    for s in SIDES:
        bend('iron',[(s*.095,.086,-.036),(s*.137,.086,-.036),(s*.137,.086,.036),(s*.095,.086,.036)],.009)
    group('place')
    lathe('ivory',(0,0,0),Y,[(0,.072),(.005,.074),(.019,.118),(.023,.118),(.023,.105),(.007,.071)],28)
    ring('patina',(0,.022,0),Y,.112,.002)
    lathe('enamel',(0,.008,0),Y,[(0,.042),(.008,.043),(.018,.059),(.065,.086),
          (.072,.087),(.073,.082),(.032,.062),(.009,.04)],24)
    ring('patina',(0,.079,0),Y,.086,.003)
    lathe('turned',(.154,.006,.019),-Z,[(-.082,.006),(-.063,.009),(.026,.004)],12)
    lathe('turned',(.154,.008,-.035),Y,[(0,.011),(.008,.018),(.009,.016),(.002,.009)],16)
    group('pegboard')
    # Work apron slipped over one of four bent coat hooks.
    box('walnut',(0,0,.026),(.96,.139,.046),.009)
    for j in range(4):
        x=(j-1.5)*.221
        rod('brass',(x,0,.047),(x,0,.058),.026)
        bend('brass',[(x,0,.057),(x,.014,.146),(x,.066,.169)],.011)
        rod('walnut',(x,.05,.161),(x,.073,.17),.016)
    sweep('denim',[(-.097,-.332,.076),(-.29,-.018,.106),(-.327,.021,.107),
                   (-.39,.017,.105),(-.467,-.332,.072)],.013)
    def bib(u,v):
        t=1-v
        x=-.26+(u-.5)*(.32+.288*t)
        z=.079+.043*t+.019*cos(25*u+1.4*t)
        return (x,-.28-.817*t+.018*t*cos(12*u),z),u*.61,t
    cloth('denim',26,14,bib,True)
    for v in [.04,.643]:
        sweep('linen',[bib(i/26,v)[0] for i in range(27)],.006,6)
    group('rail')
    for x in SIDES:
        rod('brass',(x*.398,0,0),(x*.398,0,.09),.017)
        rod('brass',(x*.398,0,0),(x*.398,0,.021),.042)
    rod('brass',(-.432,0,.089),(.432,0,.089),.014)
    for x,tone in [(-.196,moss),(.148,red)]:
        def towel(u,v):
            z=.119+.018*cos(u*27+v*.56)
            return (x+.293*(u-.5),.011-(1-v)*(.619+x*.66)+.011*sin(u*9),z),u*.49,v*.67
        cloth(tone,34,4,towel)
        for v in [.044,.079]:
            sweep('linen',[towel(i/34,v)[0] for i in range(35)],.004,6)


def hutch():
    group('plate_shelf')
    # Egg cups, jam crocks, handled tinware and a stovetop trivet.
    box('walnut',(0,0,.017),(1.03,.381,.032),.004)
    for s in SIDES:
        x=.481*s
        box('oak',(x,0,.116),(.043,.446,.221),.007)
        box('walnut',(0,s*.209,.121),(1.096,.043,.242),.007)
        section('oak',[(-.156,-.143),(.031,-.143),(.031,-.27),(-.102,-.417),(-.156,-.429)],
                  (x,0,.066),.03,ry(pi/2))
    for i in range(4):
        p=V((i*.131-.389,-.188,.121))
        r=.049
        lathe(['ivory','amber','patina','amber'][i],p,Y,[(0,.041),(.008,r),(.122,r),(.164,.034),(.183,.033)],16)
        rod('brass',p+Y*.166,p+Y*.19,.039)
        ring('ivory',p+Y*.049,Y,r,.003,16)
    for i in range(4):
        p=V((.236,-.187+i*.018,.133))
        lathe('ivory',p,Y,[(0,.062),(.02,.103),(.026,.104),(.028,.1),(.006,.057)],20)
        ring('patina',p+Y*.024,Y,.102,.002,20)
    rod('brass',(-.466,-.136,.247),(.464,-.136,.247),.008)
    for j in [-1,1]:
        rod('brass',(j*.466,-.136,.181),(j*.466,-.136,.249),.008)


def quilt():
    for name,width in [('double',1.64),('single',1.04)]:
        group(name)
        def shape(u,v):
            x=(u-.5)*(width+.49)
            r=max(0,abs(x)-width*.445)
            t=min(r/.099,pi/2)
            fold=.013*cos(u*46+v*3.2)+.004*sin(v*12+u*13)
            q=min(abs(x),width*.445)+.104*sin(t)+.052*r
            y=.661-.101*(1-cos(t))-max(0,r-.156)+fold
            return (q if x>0 else -q,y,.91-.636*v+.01*sin(9*u)),u,v
        cloth(rug,52,18,shape,True)
        for v in [0,1]:
            sweep('straw',[shape(k/52,v)[0] for k in range(53)],.006,6)


if __name__=='__main__':
    dining()
    curtains()
    bedding()
    shutters()
    lamps()
    decoration()
    hutch()
    quilt()
    save('homestead.glb')
