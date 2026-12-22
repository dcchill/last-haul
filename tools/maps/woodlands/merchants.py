"""Mill Creek units fitted to cove_commerce.gd, metres in lot space.
blender --background --factory-startup --python tools/maps/woodlands/merchants.py
The print artwork in merchant_print.py is independent of the original fascias.
"""
import sys
from pathlib import Path
import subprocess
import bpy

sys.dont_write_bytecode = True
sys.path.insert(0,str(Path(__file__).parent/'fidelity'))
from forms import (I, V, X, Y, Z, rx, ry, rz, pi, sin, cos, tau, SIDES, box, beam,
                   part, group, bridge, lathe, ring, rod, bend, sweep, section, save)

BOLD = 'Liberation Sans:style=Bold'
SERIF = 'Liberation Serif:style=Bold'
SCRIPT = 'Liberation Serif:style=Bold Italic'
FONTS = {}


def ink(job,u,v):
    if job<24:
        x,y,w,h = job%8*256,job//8*256,256,256
    elif job<28:
        x,y,w,h = (job-24)*512,768,512,192
    elif job<32:
        x,y,w,h = (job-28)*384,960,384,512
    elif job==32:
        x,y,w,h = 1536,960,512,512
    elif job<37:
        x,y,w,h = (job-33)*512,1472,512,160
    else:
        x,y,w,h = (job-37)*512,1632,512,240
    return ((x+4+u*(w-8))/2048,1-(y+4+(1-v)*(h-8))/2048)


def printwork(job,p,w,h,R=I):
    corners = [(0,0),(1,0),(1,1),(0,1)]
    points = [V(p)+R@V(((u-.5)*w,(v-.5)*h,0)) for u,v in corners]
    part('merchant_print',points,[(0,1,2,3)],[[ink(job,u,v) for u,v in corners]])


def lettering(material,word,p,width,height,font=BOLD,depth=.035,R=I,tracking=1.07):
    # Cut-out letters with shallow returns. Scale the complete typeset line so
    # kerning, counters and bearer offsets survive the GLB conversion.
    if font not in FONTS:
        path = subprocess.check_output(['fc-match','-f','%{file}',font],text=True)
        if 'Liberation' not in path:
            raise RuntimeError('Install the Liberation typefaces before export')
        FONTS[font] = bpy.data.fonts.load(path)
    curve = bpy.data.curves.new('lettering','FONT')
    curve.font = FONTS[font]
    curve.body = word
    curve.align_x = 'CENTER'
    curve.align_y = 'CENTER'
    curve.space_character = tracking
    curve.extrude = .04
    curve.bevel_depth = .003
    curve.bevel_resolution = 0
    curve.resolution_u = 4
    ob = bpy.data.objects.new('lettering',curve)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.update()
    glyph = ob.to_mesh()
    coords = [v.co for v in glyph.vertices]
    lo,hi = V(map(min,zip(*coords))),V(map(max,zip(*coords)))
    span = hi-lo
    points = []
    for q in coords:
        q = q-lo
        points.append(V(p)+R@V(((q.x/span.x-.5)*width,(q.y/span.y-.5)*height,q.z/span.z*depth)))
    part(material,points,[list(f.vertices) for f in glyph.polygons])
    ob.to_mesh_clear()
    bpy.data.objects.remove(ob,do_unlink=True)


def star(p,r,mat='brass',count=5):
    shape = []
    for n in range(count*2):
        a = n*pi/count
        d = r*(.52 if n%2 else 1.)
        shape.append((sin(a)*d,cos(a)*d))
    section(mat,shape,p,.033)


def rail(length,y,tone='brass',z=.161):
    box(tone,(0,y,z),(length,.026,.042),.007)


def raised_signs():
    # Pharmacy. Porcelain over a folded steel tray with continuous cappings.
    group('dispensary_sign')
    box('patina',(0,0,.067),(8.68,.754,.139),.018)
    box('shop_green',(0,0,.139),(8.56,.671,.036),.008)
    for s in SIDES:
        rail(8.665,s*.355)
        rail(8.516,s*.299,'patina')
        box('brass',(s*4.28,0,.161),(.022,.706,.034),.004)
        for j in SIDES:
            rod('bolt',(s*4.213,j*.24,.154),(s*4.213,j*.24,.178),.018,8)
        star((s*3.836,0,.179),.174,count=8)
    lettering('enamel','PHARMACY',(0,0,.154),6.85,.478,SERIF,.059,tracking=1.25)
    # Two backlit porcelain faces and a bolted wall bracket instead of a cube.
    group('rx_disc')
    p = V((0,0,.834))
    lathe('shop_green',p,X,[(-.116,.541),(-.083,.602),(.083,.602),(.116,.541)],56)
    for s in SIDES:
        ring('brass',p+s*X*.106,X,.554,.021,48)
        R = ry(s*pi/2)
        ctr = p+s*X*.118
        pts = [(cos(tau*i/48)*.538,sin(tau*i/48)*.538) for i in range(48)]
        part('merchant_print',[ctr+R@V((x,y,0)) for x,y in pts],[list(range(48))],
             [[ink(32,x*.79+.5,y*.79+.5) for x,y in pts]])
        y = s*.409
        box('iron',(0,y,.008),(.136,.34,.358),.009)
        rod('iron',(0,y,.137),(0,y,.557),.038)
        for t in SIDES:
            rod('bolt',(0,y+t*.111,.171),(0,y+t*.111,.201),.019,8)
    beam('iron',(0,.98,.048),(0,.558,.907),.041,.053)
    box('iron',(0,.958,-.038),(.191,.256,.242))
    # Post and sheriff use raised municipal lettering over the masonry band.
    group('post_sign')
    box('cast',(0,0,.058),(8.31,.754,.12),.012)
    for s in SIDES:
        rail(8.337,s*.331,'zinc',.131)
        for i in range(3):
            star((s*(3.081+.31*i),0,.147),.078,'navy')
    lettering('shop_ink','POST OFFICE',(0,-.065,.118),5.619,.342,BOLD,.039,tracking=1.36)
    lettering('shop_ink','UNITED  STATES',(0,.201,.118),2.381,.118,SERIF,.021,tracking=1.22)
    group('county_sign')
    box('olive',(0,0,.061),(7.552,.719,.137),.015)
    for s in SIDES:
        rail(7.61,s*.348,'iron',.127)
        rail(7.363,s*.248,'brass',.128)
        lathe('shop_green',(s*3.264,0,.122),Z,[(0,.245),(.036,.237)],26)
        star((s*3.264,0,.176),.218,count=6)
    lettering('enamel','SHERIFF',(0,0,.128),4.228,.395,SERIF,.043,tracking=1.47)
    # The bank's pediment is supported at the sides of the portico.
    group('loan_sign')
    box('cast',(0,0,.05),(5.176,.68,.113),.012)
    for s in SIDES:
        rail(5.255,s*.33,'iron',.086)
        rail(5.148,s*.285,'brass',.113)
        box('iron',(s*2.514,0,.122),(.034,.609,.037),.007)
    lettering('iron','VALLEY BANK',(0,0,.102),4.575,.429,SERIF,.053,tracking=1.11)
    # Feed and tools. Porcelain letters over rebated boards and faded trim.
    group('tool_sign')
    for j in range(4):
        box('ironwood' if j!=1 else 'walnut',(0,(j-1.5)*.183,.061),(9.89,.18,.126),.005)
    for s in SIDES:
        rail(9.987,s*.35,'iron',.139)
        box('redpaint',(s*4.919,0,.137),(.113,.714,.047),.009)
        for y in [-.24,0,.24]:
            rod('bolt',(s*4.919,y,.146),(s*4.919,y,.174),.023,6)
        lettering('ochre','TOOLS' if s<0 else 'FEED',(s*4.058,0,.123),1.209,.216,BOLD,.024)
    lettering('enamel','HARDWARE',(0,0,.119),6.046,.479,BOLD,.056,tracking=1.14)
    # Rolled zinc marquee, returned ends, glass tubing and shield.
    group('diner_sign')
    box('redpaint',(0,0,.063),(10.063,.744,.128),.022)
    for s in SIDES:
        rail(9.988,s*.318,'turned',.132)
        rail(9.986,s*.274,'oxide',.131)
        for j in range(3):
            y = (j-1)*.117
            box('turned',(s*3.921,y,.124),(1.272-.235*abs(j-1),.048,.041),.011)
    lettering('enamel','Cove Diner',(0,0,.122),5.961,.493,SCRIPT,.052)
    group('tonsorial_sign')
    box('enamel',(0,0,.073),(6.77,.736,.152),.014)
    for s in SIDES:
        rail(6.73,s*.331,'navy',.136)
        rail(6.65,s*.288,'redpaint',.137)
        for i in range(6):
            box('navy' if i%2 else 'redpaint',(s*(2.336+.159*i),0,.151),(.095,.463,.023),.004,rz(.286))
    lettering('navy','BARBER',(0,0,.146),3.941,.43,SERIF,.041,tracking=1.28)
    group('lodging_sign')
    box('ironwood',(0,0,.048),(11.971,.745,.139),.014)
    for s in SIDES:
        rail(12.028,s*.346,'brass',.121)
        for j in range(9):
            p = V((s*(3.76+j*.244),0,.114))
            rod('brass',p,p+Z*.041,.085)
            lathe('ivory',p,Z,[(.039,.061),(.082,.059),(.103,.041),(.117,.016)],14)
    lettering('ivory','Mountain Hotel',(0,0,.109),6.964,.506,SCRIPT,.057)


def canvas(name,tone,width,count,depth,drop):
    # Each drop is a sewn double-turned scallop. Warranted slack is between
    # the wall cleat and front pipe. Warp thread follows the roll direction.
    group(name)
    pitch = width/count
    for j in range(count):
        mat = tone if j%2==0 else 'linen'
        rows = []
        for k in range(10):
            row = []
            for i in range(9):
                u,v = i/8,min(k,6)/6
                t = (j+u)*pitch-width/2
                curl = .009*cos(3.9*t+v)*sin(u*pi)
                if k<=6:
                    pos = (t,-drop*v-(.046+curl)*sin(v*pi),v*depth)
                else:
                    y = -.041 if k==7 else -.125 if k==8 else -.138-.069*sin(u*pi)**.64
                    pos = (t,-drop+y,depth+.013+.01*sin(k)+curl)
                row.append(V(pos))
            rows.append(row)
        pts = sum(rows,[])
        uv = [(p.x,(i//9)*.184) for i,p in enumerate(pts)]
        faces = [(i,i+9,i+10,i+1) for i in range(len(pts)-9) if i%9!=8]
        part(mat,pts,faces,[[uv[n] for n in f] for f in faces])
        # Reverse with a 3 mm offset, so the underside casts and receives light.
        rev = [f[::-1] for f in faces]
        part(mat,[p-Y*.003-Z*.003 for p in pts],rev,[[uv[n] for n in f] for f in rev])
        sweep('kraft',rows[-1],.006,5)
    for s in SIDES:
        x = s*(width/2-.071)
        box('iron',(x,-.64,.063),(.087,.49,.125))
        rod('iron',(x,-.781,.089),(x,-drop-.049,depth-.048),.019,10)
        rod('zinc',(x,-.039,.049),(x,-drop-.046,depth-.05),.022,10)
        for y in [-.81,-.51]:
            rod('bolt',(x,y,.12),(x,y,.147),.017,6)
    rod('iron',(-width/2,-drop-.046,depth-.057),(width/2,-drop-.046,depth-.057),.043)
    box('zinc',(0,-.026,.034),(width+.087,.08,.18),.006)


def services():
    group('service_cooler')
    box('iron',(0,.055,.231),(.87,.084,.497),.008)
    box('enamel',(0,.287,.224),(.814,.413,.558),.021)
    box('iron',(0,.289,.503),(.767,.371,.023),.011)
    for j in range(15):
        box('zinc',(0,.127+j*.023,.519),(.748,.012,.039),.002,rx(.411))
    for s in SIDES:
        box('zinc',(s*.338,-.176,-.05),(.067,.53,.219))
        beam('iron',(s*.338,-.426,.028),(s*.338,.043,.443),.043,.046)
        for j in range(11):
            box('iron',(s*.407,.293,.159+j*.026),(.014,.268,.013),.002)
    bend('rubber',[(.183,.095,.288),(.183,-.079,.288),(.309,-.125,.149),(.286,-.11,.036)],.016)
    group('gas_service')
    # Keep the regulator outside the two door swings with a union and cleanout
    # below. Stand-off straps support the cast body clear of the brick face.
    for s in SIDES:
        x = .184*s
        box('iron',(x,-.084,.093),(.067,.259,.186),.008)
        rod('zinc',(x,.133,.173),(x,.407,.173),.031,12)
        for y in [.159,.351]:
            rod('iron',(x,y,.173),(x,y+.043,.173),.048,6)
    box('zinc',(0,0,.201),(.491,.377,.29),.068)
    box('iron',(0,.094,.347),(.272,.122,.034),.012)
    for i in range(5):
        lathe('enamel',(-.097+i*.048,.094,.363),Z,[(0,.021),(.011,.02)],12)
    bend('iron',[(-.184,.403,.173),(-.184,.604,.173),(-.511,.604,.173),(-.511,-.36,.173)],.026,.089)
    bend('zinc',[(.184,.396,.173),(.184,.607,.173),(.527,.607,.173),(.527,.607,0)],.027,.041)
    lathe('iron',(-.511,.26,.173),Y,[(-.16,.04),(-.061,.127),(-.025,.131),(.012,.126),(.078,.042),(.15,.036)],18)
    box('redpaint',(-.511,-.134,.211),(.041,.146,.025))
    for y in [-.311,.463]:
        box('iron',(-.511,y,.096),(.144,.044,.186))
        ring('zinc',(-.511,y,.173),Y,.03,.011,12)
    group('curb_drain')
    box('iron',(0,-.038,0),(.706,.083,.411),.016)
    box('rubber',(0,.004,0),(.635,.008,.342),.002)
    for j in range(15):
        box('iron',((j-7)*.042,.004,0),(.021,.019,.35),.004)
    for s in SIDES:
        box('iron',(0,.003,s*.166),(.679,.022,.034),.006)
        for k in SIDES:
            rod('zinc',(k*.335,0,s*.17),(k*.335,.013,s*.17),.014,6)
    group('collection_box')
    for s in SIDES:
        for j in SIDES:
            box('navy',(.248*s,.131,.195*j),(.053,.262,.052),.009)
            box('iron',(.248*s,.017,.195*j),(.112,.034,.103),.009)
    section('navy',[(-.236,.222),(.236,.222)]+[(cos(pi*i/22)*.236,1.049+.236*sin(pi*i/22)) for i in range(23)],(0,0,0),.583,ry(-pi/2))
    box('navy',(0,.568,.241),(.481,.633,.028),.007)
    printwork(39,(0,.614,.258),.386,.184)
    box('iron',(0,.987,.239),(.524,.144,.029))
    box('navy',(0,.989,.252),(.488,.118,.034),.009)
    bend('turned',[(-.133,1.011,.257),(-.133,1.011,.319),(.133,1.011,.319),(.133,1.011,.257)],.013)
    rod('turned',(.19,.338,.253),(.19,.338,.278),.03)
    for name,job in [('delivery_plate',37),('staff_plate',38),('bell_plate',40)]:
        group(name)
        box('iron',(0,0,.009),(.53,.254,.021))
        printwork(job,(0,0,.021),.521,.243)
        for s in SIDES:
            rod('bolt',(s*.237,0,.02),(s*.237,0,.028),.008,8)
    group('pole')
    for s in SIDES:
        box('iron',(0,s*.376,.074),(.129,.279,.147))
        rod('iron',(0,s*.402,.124),(0,s*.402,.339),.035)
        lathe('turned',(0,s*.399,.337),Y,[(-.053,.12),(-.026,.162),(.021,.161),(.056,.12)],26)
    lathe('ivory',(0,0,.337),Y,[(-.364,.124),(.362,.124)],40)
    for offset,tone in [(0,'redpaint'),(pi,'navy')]:
        for j in range(48):
            def point(n,a):
                angle = tau*n/48+offset
                return (.126*cos(angle),-.356+.712*n/62+a,.337+.126*sin(angle))
            pts = [point(j,0),point(j,.158),point(j+1,.158),point(j+1,0)]
            part(tone,pts,[(0,1,2,3)])
    for s in SIDES:
        lathe('turned',(0,s*.442,.337),s*Y,[(0,.123),(.043,.121),(.091,.067),(.102,.052)],24)
    lathe('ivory',(0,.642,.337),Y,[(.138*sin(i*pi/16),.139*cos(i*pi/16)) for i in range(-7,8)],24)


def parcel(job,w,h,d):
    # Flap sits just inside the fold and back of the front panel. Separate
    # batch coding wraps onto the carton side on the aisle-facing product.
    box('ivory',(0,h*.5,0),(w,h,d),.002)
    printwork(job,(0,h*.5,d/2+.0007),w-.002,h-.003)
    for s in SIDES:
        printwork(16+job%8,(s*(w/2+.0006),h*.5,0),d-.002,h-.006,ry(s*pi/2))
    box('ivory',(0,h+.0004,.004),(w-.002,.001,d-.01),.0004)
    printwork(16+job%8,(0,h+.0014,0),w*.63,d*.59,rx(-pi/2))


def bottle(job,r,h,colour,cap,style):
    # Size is through the body. The shoulder taper and fill line vary by
    # closure type. The wider pump and travel cap fit their own neck lands.
    high = h*(.57 if style=='pump' else .71)
    neck = r*(.88 if style=='tub' else .69 if style=='jar' else .51)
    head = h*.719 if style=='pump' else h*.842
    lathe(colour,(0,0,0),Y,[(0,r*.84),(.004,r*.955),(.012,r),(high,r),
           ((high+head)/2,r*.94),(head-.003,neck),(head,neck)],18)
    end = head+.019 if style=='pump' else h
    lip = neck+.004
    lathe(cap,(0,0,0),Y,[(head-.006,lip*.96),(head,lip),(end-.003,lip),(end,lip*.93)],18)
    lathe('ivory',(0,0,0),Y,[(head-.003,lip*1.012),(head+.0007,lip*1.012)],18)
    if style=='pump':
        rod(cap,(0,end,0),(0,h-.008,0),.01,12)
        bend(cap,[(0,h-.025,0),(0,h-.008,0),(.064,h-.01,.011),(.065,h-.018,.011)],.007,.008,7)
    elif style=='tub':
        ring(cap,(0,end-.004,0),Y,lip-.003,.002,16)
    count = 18
    for j in range(count):
        def point(index,top):
            a = (index-count*.5)*tau/count
            return ((r+.0007)*sin(a),high-.003 if top else .012,(r+.0007)*cos(a))
        side = j<5 or j>=13
        l = ((j+5)%count)/10 if side else (j-5)/8
        rr = l+(.1 if side else .125)
        samples = [(l,0),(rr,0),(rr,1),(l,1)]
        part('merchant_print',[point(j,0),point(j+1,0),point(j+1,1),point(j,1)],
             [(0,1,2,3)],[[ink(16+job%8 if side else job,u,v) for u,v in samples]])


def prescriptions():
    for job,w,h,d in [(0,.130,.168,.043),(1,.115,.116,.081),(2,.142,.211,.081),
                      (3,.105,.138,.064),(9,.133,.096,.072),(15,.074,.094,.026)]:
        group('sundry%d'%job)
        parcel(job,w,h,d)
    for job,r,h,colour,cap,style in [
        (4,.048,.124,'ivory','jade','jar'),(5,.042,.203,'amber','ivory','tall'),
        (6,.037,.123,'ivory','jade','jar'),(7,.052,.085,'amber','redpaint','tub'),
        (8,.041,.204,'jade','ivory','tall'),(10,.037,.183,'ivory','ochre','tall'),
        (11,.043,.229,'ivory','patina','pump'),(12,.039,.192,'ivory','ivory','pump'),
        (13,.049,.201,'ivory','navy','tall'),(14,.037,.124,'amber','ivory','jar')]:
        group('sundry%d'%job)
        bottle(job,r,h,colour,cap,style)
    for i in range(3):
        group('department%d'%i)
        box('ironwood',(0,0,-.018),(1.243,.443,.038),.01)
        printwork(24+i,(0,0,.002),1.218,.417)
        for s in SIDES:
            box('brass',(0,s*.221,.003),(1.266,.018,.039),.003)
            rod('bolt',(s*.554,0,.001),(s*.554,0,.009),.009,8)
    for name,job in [('hours',28),('pie',29),('walk_ins',30),('keys',31)]:
        group(name)
        box('ironwood',(0,0,-.021),(.449,.584,.042),.009)
        printwork(job,(0,0,.001),.42,.56)
        for y in SIDES:
            box('brass',(0,y*.289,.003),(.463,.018,.018))
    group('counter_pickup')
    box('walnut',(0,.015,0),(.338,.03,.131),.006)
    rod('brass',(0,.027,0),(0,.327,0),.01)
    box('brass',(0,.275,0),(.415,.118,.016),.005)
    printwork(27,(0,.275,.009),.41,.113)
    group('paper_bag')
    # Folded bottom seam, narrow gussets and rolled top stapled to the receipt.
    shape = [(-.079,-.047),(-.066,-.002),(-.08,.049),(.08,.049),(.068,.001),(.079,-.046)]
    bridge('kraft',[[V((x+off,y,z*f)) for x,z in shape] for off,y,f in [
        (0,0,.91),(.002,.012,.98),(-.001,.143,1.),(.007,.217,.24),(.012,.234,.19)]])
    box('kraft',(.009,.218,.013),(.171,.027,.011),.003,rx(.319))
    box('ivory',(-.014,.179,.047),(.078,.092,.002),.001,rx(-.449))
    printwork(17,(-.014,.179,.049),.067,.075,rx(-.449))
    box('iron',(-.012,.217,.032),(.018,.004,.003))
    group('fill_shelf')
    # Counter bridge, two ranks of white stock bottles, interrupted at the
    # check desk. Open side faces the prescription clerk, not the public.
    for s in SIDES:
        for t in SIDES:
            box('patina',(s*.429,.377,t*.111),(.038,.739,.035))
            box('brass',(s*.429,.017,t*.111),(.074,.034,.067))
    for y in [.294,.551,.777]:
        box('enamel',(0,y,0),(.979,.041,.287),.006)
        box('brass',(0,y+.013,.143),(.984,.017,.015))
    for j in range(2):
        y = .3145+j*.257
        for i in range(7):
            if (j,i) in [(1,3),(1,5),(0,2)]:
                continue
            x = (i-3)*.116
            p = V((x,y,-.028))
            r = .041+.004*(i%2)
            h = .114+.018*((i+2*j)%4)
            lathe('ivory',p,Y,[(0,r-.003),(.008,r),(h-.023,r),(h,r*.64)],14)
            rod('ivory' if i%3 else 'navy',p+Y*(h-.004),p+Y*(h+.021),r*.73,12)
            printwork(16+i,p+V((0,h*.43,r+.0006)),.051,.06)
    group('drop_tray')
    box('patina',(0,.011,0),(.364,.022,.226),.007)
    for s in SIDES:
        for y in [.031,.063]:
            box('patina',(s*.178,y,0),(.014,.021,.219))
            box('patina',(0,y,s*.107),(.367,.021,.012))
    for i in range(9):
        p = V((-.144+.036*i,.019,.033*sin(i)))
        h = .084+.019*(i%3)
        rod('amber',p,p+Y*h,.016,12)
        rod('ivory',p+Y*h,p+Y*(h+.016),.017,12)
        rod('ivory',p+Y*.024,p+Y*(h-.016),.0166,12)
    group('display_pedestal')
    box('walnut',(0,.048,0),(.649,.096,.277),.011)
    box('brass',(0,.089,0),(.663,.021,.283))
    box('ivory',(0,.103,0),(.668,.014,.294),.004)


def counter_wall():
    group('pill_drawers')
    # The upper cupboard takes two horizontal runs of vials, plus the
    # pharmacist's folded parcels. Each board has a brass retaining lip.
    box('ironwood',(0,1.048,-.218),(2.631,2.092,.049))
    for s in SIDES:
        box('walnut',(s*1.297,1.034,0),(.041,2.071,.485))
        box('walnut',(s*.655,.482,.183),(1.278,.718,.036))
        for j in SIDES:
            box('patina',(s*.655,.481+j*.249,.211),(1.176,.043,.032))
            box('patina',(s*.655+.567*j,.481,.212),(.043,.488,.032))
        bend('brass',[(s*.104,.603,.19),(s*.104,.603,.246),
                      (s*.104,.738,.246),(s*.104,.738,.19)],.009,.018)
    for j in range(5):
        y = .867+j*.301
        box('oak',(0,y,0),(2.633,.042,.481),.006)
        box('brass',(0,y,.239),(2.644,.017,.016))
    for j in range(6):
        x = (j-2.5)*.424
        box('patina',(x,1.021,.007),(.411,.245,.424))
        bend('brass',[(x-.068,1.071,.208),(x-.068,1.071,.257),
                      (x+.068,1.071,.257),(x+.068,1.071,.208)],.009,.014)
        box('brass',(x,.98,.227),(.168,.056,.014))
        printwork(16+j,(x,.98,.235),.122,.044)
    group('script_header')
    box('walnut',(0,0,.083),(3.541,.633,.169),.023)
    box('shop_green',(0,0,.174),(3.465,.571,.036),.014)
    lettering('enamel','Prescriptions',(0,0,.191),3.042,.369,SCRIPT,.031)
    for s in SIDES:
        rail(3.51,s*.303,'brass',.172)
    group('supply_carton')
    box('kraft',(0,.091,0),(.289,.182,.267),.009)
    for s in SIDES:
        box('kraft',(0,.184,s*.067),(.285,.006,.126),.003)
    box('straw',(0,.188,0),(.284,.004,.033))
    box('straw',(-.05,.088,.135),(.021,.174,.005))
    printwork(20,(.046,.094,.135),.134,.11)
    group('work_station')
    # Low prescription staging shelf under the two long hopper windows.
    # The toe recess returns the edge of the carcase safely from the lane.
    box('ironwood',(0,.059,.196),(2.516,.118,.269))
    box('walnut',(0,.461,.203),(2.594,.745,.319),.012)
    box('patina',(0,.852,.212),(2.653,.071,.384),.009)
    box('turned',(0,.888,.213),(2.671,.016,.393),.006)
    for n in range(6):
        x = (n-2.5)*.423
        for j in range(3):
            y = .218+j*.238
            box('enamel',(x,y,.36),(.411,.224,.038),.009)
            box('iron',(x,y+.025,.384),(.158,.065,.024),.006)
            box('ivory',(x,y+.029,.397),(.136,.041,.003))
            bend('turned',[(x-.063,y-.013,.38),(x-.063,y-.013,.414),
                           (x+.063,y-.013,.414),(x+.063,y-.013,.38)],.008,.017,7)
    group('service_bell')
    box('iron',(0,0,.025),(.182,.299,.056),.009)
    printwork(40,(0,.074,.054),.163,.083)
    lathe('brass',(0,-.048,.047),Z,[(0,.052),(.017,.052),(.021,.044),(.034,.043)],16)
    rod('rubber',(0,-.048,.078),(0,-.048,.093),.024)


def street_end():
    group('bay_roof')
    # Hardware: strapped standing-seam hood, one dented panel, separate folded
    # eave and two suspended tie rods captured through the lintel.
    pitch = .173
    for n in range(16):
        x = (n-7.5)*.579
        low = -.031 if n==4 else 0
        mat = 'iron' if n not in [2,3,13] else ('corroded' if n==3 else 'zinc')
        box(mat,(x,-.146+low,.794),(.584,.041,1.598),.003,rx(pitch-low))
        box('iron',(x-.283,-.121,.814),(.032,.069,1.639),.003,rx(pitch))
        rod('bolt',(x-.19,-.383,1.582),(x-.19,-.383,1.613),.014,6)
        for m in [-.132,.126]:
            box(mat,(x+m,-.122+low,.799),(.01,.012,1.586),.002,rx(pitch-low))
    box('iron',(0,-.362,1.545),(9.363,.179,.105),.011)
    box('zinc',(0,-.292,1.605),(9.398,.02,.066))
    for s in SIDES:
        for m in [.917,4.49]:
            x = s*m
            beam('iron',(x,-.097,.029),(x,-.351,1.494),.081,.077)
            box('iron',(x,-.38,.079),(.124,.701,.165),.012)
            beam('zinc',(x,-.674,.093),(x,-.362,1.22),.047,.057)
            for y in [-.228,-.599]:
                rod('bolt',(x,y,.161),(x,y,.178),.017,6)
    group('vent')
    box('iron',(0,0,.038),(.631,.492,.083),.009)
    box('rubber',(0,0,.081),(.564,.441,.013))
    for j in range(7):
        box('zinc',(0,-.184+j*.062,.113),(.545,.022,.112),.004,rx(.612))
    box('iron',(0,.242,.101),(.641,.027,.208),.007,rx(.211))
    for x in SIDES:
        for y in SIDES:
            rod('bolt',(x*.297,y*.218,.074),(x*.297,y*.218,.093),.009,6)
    group('bollard')
    # Cast iron and chain anchor beside the county entrance.
    lathe('iron',(0,0,0),Y,[(0,.142),(.061,.142),(.077,.111),(.104,.092),(.695,.076),
          (.717,.107),(.763,.106),(.803,.077),(.836,.033)],20)
    ring('brass',(0,.648,0),Y,.075,.013,16)
    for s in SIDES:
        for t in SIDES:
            rod('bolt',(s*.083,.056,t*.084),(s*.083,.081,t*.084),.014,6)
    group('lantern')
    box('iron',(0,0,.068),(.192,.641,.137),.012)
    bend('iron',[(0,-.219,.126),(0,-.219,.317),(0,-.161,.317)],.025)
    lathe('iron',(0,-.203,.317),Y,[(0,.048),(.067,.141),(.088,.136)],8)
    lathe('opal',(0,-.114,.317),Y,[(0,.099),(.344,.124)],8)
    lathe('iron',(0,.228,.317),Y,[(0,.172),(.026,.176),(.107,.044),(.143,.024)],8)
    for i in range(8):
        a = (i+.5)*tau/8
        rod('iron',(.106*cos(a),-.121,.317+.106*sin(a)),(.138*cos(a),.243,.317+.138*sin(a)),.008,6)


def closed_shops():
    # Keep wall widths and the coved kick. Wood in the hotel, brownstone
    # plinths at the bank and countersunk stamped aprons on the civic bays.
    for name,outer,inner,lip in [('spandrel','ironwood','walnut','iron'),
                                  ('socle','cast','cast','iron'),('base','navy','slate','zinc'),
                                  ('plinth','shop_green','olive','brass'),
                                  ('bulkhead','ivory','enamel','redpaint')]:
        group(name)
        box(outer,(0,.39,0),(1,.772,.046),.006)
        for x in SIDES:
            xx = x*.249
            box(inner,(xx,.408,.031),(.433,.553,.022),.008)
            for y in SIDES:
                box(outer,(xx,.401+y*.259,.047),(.432,.029,.038),.008)
                box(outer,(xx+.201*y,.398,.048),(.031,.519,.036),.007)
            if name=='socle':
                for n in range(6):
                    box(inner,(xx+(n-2.5)*.056,.391,.047),(.025,.432,.033),.009)
        for h in [.064,.729,.781]:
            box(lip if h<.76 else outer,(0,h,.054),(1,.03,.101),.006)
    group('cage_light')
    # Sealed utility light and wire guard at the centre of a service canopy.
    lathe('iron',(0,0,0),-Y,[(0,.119),(.036,.119),(.057,.087),(.083,.087)],16)
    lathe('opal',(0,0,0),-Y,[(.056,.074),(.161,.073),(.191,.052),(.201,.013)],16)
    for n in range(6):
        a = tau*n/6
        bend('iron',[(.085*cos(a),-.053,.085*sin(a)),(.085*cos(a),-.201,.085*sin(a)),
                     (0,-.226,0)],.004,.041,6)
    ring('iron',(0,-.144,0),Y,.086,.008,16)
    group('gutter_head')
    section('zinc',[(-.21,-.004),(.21,-.004),(.21,-.181),(.087,-.346),(-.087,-.346),(-.21,-.181)],
            (0,0,.133),.269)
    for y in [-.041,-.132]:
        box('iron',(0,y,.14),(.433,.022,.3),.005)
    box('iron',(0,-.367,.112),(.173,.07,.174))
    for x in SIDES:
        rod('bolt',(x*.145,-.091,.259),(x*.145,-.091,.286),.016,6)
    group('pipe_switch')
    box('iron',(0,0,.043),(.46,.659,.085),.021)
    box('zinc',(0,0,.082),(.423,.612,.021),.008)
    box('iron',(0,.191,.113),(.317,.082,.043))
    for j in range(4):
        box('iron',(0,-.256+j*.026,.098),(.318,.013,.041),.002,rx(.373))
    bend('iron',[(.128,.07,.091),(.128,-.049,.176),(-.115,-.049,.176),(-.115,.07,.091)],.014)
    rod('redpaint',(-.084,-.049,.176),(.085,-.049,.176),.023)
    for s in SIDES:
        for t in SIDES:
            rod('bolt',(s*.186,t*.267,.082),(s*.186,t*.267,.106),.012,6)


closed_shops()
counter_wall()
street_end()
raised_signs()
canvas('script_awning','shop_canvas',3.041,13,1.123,.237)
canvas('barber_awning','hide',6.609,27,1.422,.285)
services()
prescriptions()
save('merchants.glb')
