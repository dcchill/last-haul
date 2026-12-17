"""Trade salvage. Local profiles are scaled to the measured envelope in FORMS.
The shared loot shader rubs exposed edges and deposits dirt around seams.
"""
import form
from form import (at, bead, cushion, cyl, hard_box as box, label, np, ring,
                  sin, cos, pi, tau, sweep, turn)
import press
from salvage_forms import FORMS

FRONT = (90, 0, 0)
SIDE = (0, 0, 90)


def build(key, name):
    number, kind, length = FORMS[key]
    group = (number - 1) // 20
    paint = ['iron','ivory','graphite','yellow','blue','gunmetal','signal','petrol',
             'ivory','moss','olive','putty','navy','gilt','ivory'][group]
    accent = ['rust','red','cyan','ink','signal','red','ink','yellow','mint',
              'signal','sand','cyan','brass','tin','plum'][group]
    if number >= 281:
        paint = ['ivory','gunmetal','navy'][number % 3]
    if number in (61, 80, 138, 218, 252, 257):
        paint = 'red'
    if number in (261, 268, 273, 280):
        paint = 'tin'

    def mark(x, y, z, w, h):
        label((x,y,z+.28),w,h)
        brand = ['FORGE','LINE','NODE','FORGE','MILLWORK','TORQUE','AERO','GRID',
                 'MEDICAL','RIDGE','FIELD','LAB','RECORD','ASSAY','EIDOLON'][group]
        press.tag(key,brand+'   /   '+str(number).zfill(4),name.upper(),
                  'LOT  %02d-%04d     |     QC %02d' % (group+1,number*17,number%29),
                  [press.SEA,press.RED,press.BLUE,press.INK][group%4])

    def face(mat,x,y,z,r,h,n=24):
        cyl(mat,(x,y,z),r,h,n,FRONT)

    def screw(x,y,z):
        face('steel',x,y,z,2.6,1.8,10)
        box('ink',(x,y,z+1),(3.3,.6,.3),0)

    def tube(mat,r,bore,height,n=32):
        a = height/2
        e = min(.75,height*.15,(r-bore)*.2)
        turn(mat,[(-a+e,r), (a-e,r), (a,r-e), (a,bore+e), (a-e,bore),
                  (-a+e,bore),(-a,bore+e),(-a,r-e),(-a+e,r)],n,False)

    if 50 <= number <= 69:
        import bench_parts
        bench_parts.build(key, number)
    elif kind in ('bolts','nuts','washers'):
        for j in range(4):
            with at(((j%2-.5)*24,0,(j//2-.5)*24),(0,11*j,0)):
                if kind=='bolts':
                    cyl('iron',(0,0,0),5,52,16)
                    if number==82:
                        turn('steel',[(23,5),(31,10),(33,10)],18)
                        box('iron',(0,33,0),(13,1,2))
                    else:
                        cyl('steel',(0,29,0),10,8,6)
                    for y in range(-25,0,3):
                        cyl('steel',(0,y,0),5.65,1.4,12,edge=0)
                else:
                    tube('steel',11,5,9 if kind=='nuts' else 2,6 if kind=='nuts' else 24)
        if kind=='bolts':
            box('kraft',(0,2,0),(38,13,38))
            mark(0,2,19,27,11)
    elif kind=='spring':
        sweep('gunmetal',[(19*sin(t),1.9*t,19*cos(t)) for t in np.linspace(0,16*pi,209)],3,10)
    elif kind in ('gear','bearing','seal','clamp','tape','coupling','wheel','dish','stove'):
        r = 42
        h = {'seal':5,'clamp':14,'gear':18,'coupling':85,'tape':26 if number==22 else 44,
             'dish':15,'wheel':9,'stove':47}.get(kind,26)
        metal = {6:'rubber',22:'ink',81:'grey',164:'ivory',143:'red',225:'glass',107:'brass'}.get(number,'steel')
        tube(metal,r,35 if kind in ('dish','wheel','clamp','stove') else 19,h)
        if kind=='gear':
            count = 12 if number==11 else 20
            for j in range(count):
                with at(angles=(0,j*360/count,0)):
                    box('iron',(0,0,44),(100/count,h,8))
            tube('steel',24,13,32)
            if number==15:
                with at((0,20,0),scale=.59):
                    tube('iron',41,22,16)
                    for j in range(12):
                        with at(angles=(0,j*30,0)):
                            box('steel',(0,0,42),(9,15,7))
        elif kind=='bearing':
            tube('iron',21,14,h+5)
            if number in (19,113):
                tube('cast',55,40,8)
                for angle in range(0,360,60):
                    with at(angles=(0,angle,0)):
                        cyl('iron',(0,9,48),4,19,6)
            for j in range(10):
                with at(angles=(0,j*36,0)):
                    if number==13:
                        cyl('tin',(0,h/2,31),5,11,12)
                    else:
                        bead('tin',(0,h/2,31),(5,5,5),12)
        elif kind=='clamp':
            cyl('gunmetal',(0,0,42),8,34,16,SIDE)
            cyl('steel',(18,0,42),6,8,6,SIDE)
        elif kind=='wheel':
            tube('red',10,5,20)
            for j in range(5):
                with at(angles=(0,j*72,0)):
                    box('red',(0,0,22),(7,7,30))
        elif kind=='tape':
            tube('paper',19.2,17,h+.4)
            box(metal,(0,0,42),(16,h,.8))
        elif kind=='coupling':
            tube('iron',47,40,27,6)
            for y in [-34,34]:
                ring('steel',(0,y,0),42,2)
        elif kind in ('dish','stove'):
            cyl('steel' if kind=='stove' else 'mint',(0,0,0),36,5)
            if kind=='stove':
                for j in range(3):
                    with at(angles=(0,j*120,0)):
                        box('iron',(0,14,44),(5,32,27))
    elif kind in ('shaft','piston','injector','probe','syringe','driver','pen','wand','fuse','plug','bulb','torch'):
        if kind in ('driver','pen','probe','syringe','injector','wand'):
            r=4 if number!=208 else 1.8
            cyl('tin' if number!=208 else 'ink',(0,40,0),r,110,16)
            grip='glass' if kind=='syringe' else paint
            turn(grip,[(-93,7),(-89,12),(-78,14),(-19,14),(-12,10),(-6,13),(0,13),(2,8)],24)
            for y in (-76,-12,-5):
                ring('rubber',(0,y,0),13,1.5,n=20)
            if kind=='syringe':
                box('ivory',(0,-88,0),(53,4,20))
                cyl('ivory',(0,-106,0),6,33)
                cyl('ivory',(0,-123,0),16,4)
            if number==61:
                box('steel',(0,95,0),(10,15,2))
            if number==62:
                for angle in [0,90]:
                    box('steel',(0,95,0),(7,9,2),angles=(0,angle,0))
            if number in (72,269):
                turn('brass',[(92,4),(107,.6)],16)
            if number==124:
                cyl('red',(0,48,0),11,96)
        elif kind in ('plug','bulb','fuse'):
            cyl('glass' if kind=='fuse' else 'ivory',(0,0,0),13,58)
            for s in [-1,1]:
                cyl('tin',(0,s*29,0),15,17)
            if kind=='bulb':
                bead('lcd',(0,39,0),(20,32,20))
            if number==101:
                cyl('steel',(0,-16,0),19,13,6)
                for y in range(0,23,5):
                    ring('ivory',(0,y,0),13,2)
            elif kind=='plug':
                for s in [-1,1]:
                    box('brass',(s*6,-45,0),(3,18,6))
        else:
            cyl('tin',(0,0,0),10,180)
            if kind=='piston':
                cyl('iron',(0,-36,0),23,113)
                if number==16:
                    box('graphite',(26,-48,0),(34,89,32))
                    cyl('steel',(26,0,0),14,12)
                for y in [-87,15]:
                    cyl('steel',(0,y,0),26,10)
                ring('iron',(0,101,0),12,6,FRONT)
            if kind=='torch':
                turn('ink',[(-91,17),(-87,19),(40,19),(56,29),(93,29)],32)
                cyl('glass',(0,94,0),26,3)
                face('rubber',0,21,19,7,5)
            if number==18:
                for y in [-62,62]:
                    cyl('iron',(0,y,0),14,19)
    elif kind in ('spool','roll','coil','filter','cap','bottle','tube','vial','cup','capsule','lamp','bank'):
        if kind in ('spool','roll','coil','filter','bank'):
            for x in ([-58,0,58] if kind=='bank' else [0]):
                with at((x,0,0)):
                    body={21:'signal',32:'copper',33:'copper',92:'linen',98:'sand',103:'paper',
                          185:'olive',202:'moss'}.get(number,paint)
                    cyl(body,(0,0,0),27,82)
                    for y in [-42,42]:
                        cyl('graphite',(0,y,0),34 if kind=='spool' else 29,5)
                    if kind in ('spool','coil'):
                        for y in range(-36,40,5):
                            ring(body,(0,y,0),27,2.5,n=24)
                    elif kind=='filter':
                        for j in range(28):
                            with at(angles=(0,j*360/28,0)):
                                box(body,(0,0,27),(3,76,5))
                    elif kind=='roll':
                        tube('kraft',8,6,94)
                        cyl('web',(0,0,0),28,14)
                    else:
                        cyl('brass',(0,46,0),8,7)
            if kind=='bank':
                box('iron',(0,-42,0),(186,9,65))
                box('rubber',(0,0,26),(172,25,6))
                mark(0,0,29,51,20)
        elif kind=='cup':
            tube('tin' if number==187 else 'glass',38,35,85)
            cyl('steel',(0,-41,0),36,3)
            if number==187:
                ring('steel',(43,0,0),23,4,FRONT)
            else:
                for y in range(-30,38,10):
                    box('ivory',(0,y,38),(14,1,1))
        else:
            body='glass' if kind in ('vial','capsule','lamp') else paint
            radius=32 if kind in ('lamp','capsule') else 19
            neck=6 if kind=='tube' else radius*(.96 if kind in ('cap','vial') else .65)
            turn(body,[(0,radius-3),(4,radius),(82,radius),(88,radius-2),(96,neck),(105,neck)],36)
            cyl(accent,(0,105,0),neck+2,14)
            if kind=='tube':
                turn('ivory',[(111,5),(137,1.6)],16)
            if kind=='cap':
                cyl('iron',(0,100,0),20,18)
                for s in [-1,1]:
                    cyl('tin',(s*7,120,0),1.5,24,10)
            if kind in ('lamp','capsule'):
                for y in [6,88]:
                    cyl(paint,(0,y,0),36,15)
                for j in range(4):
                    with at(angles=(0,j*90,0)):
                        box('steel',(0,47,32),(5,82,4))
                if kind=='lamp':
                    ring('iron',(0,119,0),20,3,FRONT)
                elif number>=281:
                    for y in range(14,80,12+number%5):
                        ring('iron',(0,y,0),34,2,n=24)
                    cyl('tin',(0,115,0),15,12,8)
            turn('print',[(25,radius+.35),(62,radius+.35)],40,False,print_uv=(0,0,1,1))
            press.tag(key,'EIDOLON' if group==14 else 'SERIES  /  %03d'%number,name.upper(),'LOT %04d'% (number*23),press.SEA if group>=8 else press.RED)

    elif kind in ('motor','pump','turbo','joint','valve'):
        with at(angles=FRONT):
            turn(paint,[(-68,27),(-52,41),(-46,45),(40,45),(47,49),(56,49),(57,34),(65,31)],32)
            cyl('steel',(0,72,0),13,45)
            for j in range(12):
                with at(angles=(0,j*30,0)):
                    box('iron',(0,-2,44),(4,88,10))
                    cyl('steel',(0,58,40),4,6,6)
        if kind=='turbo':
            ring('cast',(0,0,62),46,19,FRONT)
            cyl('steel',(45,40,62),18,85)
        elif kind in ('valve','pump','joint'):
            cyl('iron',(0,0,0),20,152,24,SIDE)
            for s in [-1,1]:
                cyl('brass',(s*75,0,0),25,14,12,SIDE)
        elif number==119:
            with at((0,0,-97),FRONT):
                turn('cast',[(-81,16),(-72,23),(0,36),(30,42)],28)
                for j in range(8):
                    with at(angles=(0,j*45,0)):
                        box('iron',(0,-21,29),(5,88,7),angles=(12,0,0))
        else:
            box('iron',(0,-47,0),(110,9,101))
            box('graphite',(0,50,0),(47,19,64))
            mark(0,50,32,37,14)
    elif kind in ('cable','hose','elbow','belt','chain','clip','necklace','bracelet','ring','scope'):
        if kind in ('hose','elbow'):
            sweep('rubber' if kind=='hose' else 'ivory',
                  [(-57,0,0),(-29,0,0),(-16,3,0),(-5,12,0),(0,25,0),(0,59,0)],15,24)
            cyl('steel',(-50,0,0),17,12,24,SIDE)
            cyl('steel',(0,53,0),17,12)
        elif kind=='scope':
            sweep('navy',[(-34,87,0),(-38,42,0),(0,0,0),(0,-78,0),(24,-94,0),(67,-71,0)],5)
            sweep('tin',[(0,0,0),(35,42,0),(32,87,0)],4)
            face('steel',67,-71,0,21,10)
        elif kind in ('chain','necklace','bracelet'):
            count=28 if kind!='necklace' else 40
            for j in range(count):
                with at(angles=(0,0,360*j/count)):
                    ring('iron' if kind=='chain' else paint,(0,60,0),8 if count==28 else 6,
                         2.2,(90 if j%2 else 0,0,0),.67,12)
            if kind=='necklace':
                bead('foil' if number==279 else 'gilt',(0,-70,0),(8,12,5),12)
        elif kind=='ring':
            ring('gilt',(0,0,0),20,2.7,FRONT)
            cyl('foil',(0,23,0),8,9,7)
        elif kind=='cable':
            jacket={28:'ink',41:'putty',44:'blue',46:'red'}[number]
            for z in [-6,0,6]:
                ring(jacket,(0,0,z),58,3,FRONT,.67)
            for s in [-1,1]:
                sweep(jacket,[(0,39,s*6),(s*48,39,s*6),(s*72,24,0)],3)
                box('graphite',(s*77,19,0),(14,20,8))
                box('tin',(s*77,6,0),(11,9,5))
            box('web',(0,-39,0),(13,9,21))
        else:
            ring('steel' if kind=='clip' else 'rubber',(0,0,0),41,5,FRONT,1.65)
            box(accent if kind=='clip' else 'web',(40,0,0),(13,38,12))
    elif kind in ('hammer','wrench','pliers','scissors','knife','saw','caliper','drill','wiper','shovel'):
        if kind in ('pliers','scissors'):
            for s in [-1,1]:
                sweep('steel',[(s*18,-75,0),(s*13,-35,0),(0,0,s*2),(-s*6,23,0),
                               (-s*3,53,0)],4 if kind=='scissors' else 6)
                if kind=='pliers':
                    sweep('red' if number!=74 else 'iron',[(s*18,-75,0),(s*13,-35,0)],8)
                else:
                    ring('steel',(s*18,-87,0),13,3,FRONT,1.3)
            face('iron',0,0,0,8,15)
            if number==71:
                box('yellow',(0,31,0),(29,20,14))
                for x in [-8,0,8]:
                    face('ink',x,32,7,3,2,8)
            if number==170:
                box('steel',(0,-61,0),(33,5,5))
        elif kind=='drill':
            cushion('ink',(0,-53,0),(64,22,43),7)
            cushion(paint,(0,-5,0),(30,80,34),12,taper=-.13)
            cyl(paint,(0,42,0),27,88,28,SIDE)
            cyl('ink',(50,42,0),19,29,24,SIDE)
            cyl('steel',(71,42,0),11,21,18,SIDE)
            box('rubber',(18,11,0),(13,18,22))
            mark(0,42,27,38,17)
        elif kind=='saw':
            sweep('iron',[(-89,-10,0),(-80,45,0),(-69,52,0),(69,52,0),(81,45,0),(90,-10,0)],5)
            box('steel',(0,-9,0),(184,11,2))
            cushion('red',(-92,-20,0),(18,65,16),7,angles=(0,0,-12))
        else:
            box('wood' if kind=='hammer' else 'steel',(0,0,0),(13,173,8))
            if kind not in ('caliper','wiper'):
                cushion('rubber',(0,-46,0),(20,89,17),7)
            if kind=='hammer':
                cyl('iron',(0,79,0),12,65,20,SIDE)
                for z in [-5,5]:
                    sweep('iron',[(30,80,z),(43,78,z),(57,68,z)],4)
            elif kind=='wrench':
                if number==64:
                    box('steel',(0,88,0),(48,18,15))
                    for s in [-1,1]:
                        box('steel',(s*18,103,0),(12,26,15))
                    cyl('iron',(0,88,7),6,19,16,SIDE)
                else:
                    ring('steel',(0,91,0),16,7,FRONT)
                    face('iron',0,91,0,12,21,6)
                    if number==75:
                        cyl('tin',(0,-39,0),13,90)
                        cyl('ink',(0,-84,0),14,11)
            elif kind=='shovel':
                cushion('moss',(0,103,0),(68,78,8),4,taper=-.22)
                face('iron',0,68,5,8,9)
            elif kind=='caliper':
                for y in (45,81):
                    box('iron',(8,y,0),(60,8,10))
                box('ink',(0,44,6),(27,27,8))
                box('lcd',(0,44,11),(21,12,3))
            elif kind=='wiper':
                sweep('ink',[(0,-88,5),(0,0,15),(0,88,5)],4)
            else:
                cushion(paint,(0,-7,0),(29,125,19),7)
                box('ink',(0,11,10),(11,26,4))
    elif kind in ('angle','bracket','hinge','mesh','pads','rack','buckle','plate','visor','wedge'):
        if kind=='mesh':
            for j in range(-60,61,10):
                box('iron',(j,0,0),(2,124,2),0)
                box('steel',(0,j,1.9),(124,2,2),0)
        elif kind in ('plate','visor'):
            arc=np.linspace(-.92,.92,21)
            rows=[]
            for y,w in [(-55,.9),(-48,1),(24,1),(54,.68)]:
                rows.append([(59*sin(a*w),y,59*cos(a*w)) for a in arc])
            for j in (0,-1):
                sweep('rubber',rows[j],3)
            for j in (0,-1):
                sweep('rubber',[row[j] for row in rows],3)
            form.surface('glass' if kind=='visor' else 'olive',rows)
            form.surface('graphite',rows,back=True)
        elif kind=='rack':
            for y in [-35,14]:
                box('putty',(0,y,0),(130,6,36))
            for j in range(-2,3):
                cyl('glass',(j*24,0,0),9,73)
                cyl('mint',(j*24,37,0),10,8)
        elif kind=='buckle':
            for x in [-40,40]:
                box('graphite',(x,0,0),(9,60,8))
            for y in [-26,0,26]:
                box('graphite',(0,y,0),(79,8,8))
        elif kind=='wedge':
            cushion('yellow',(0,0,0),(91,59,90),5,taper=-.85)
            box('ink',(0,-24,0),(118,8,118))
        elif kind=='pads':
            for y in [0,18]:
                cushion('iron',(0,y,0),(90,12,48),14)
                cushion('ink',(0,y+8,0),(76,7,41),11)
        else:
            for s in [-1,1]:
                with at(angles=(0,85 if s==1 and kind!='hinge' else 0,0)):
                    box('steel',(s*23,0,0),(46,71,5))
                    for y in [-22,22]:
                        screw(s*23,y,3)
            cyl('iron',(0,0,0),6,74)

    elif kind in ('watch','dial','coin','medal','pendant','gem','bar','glasses','headset','optics','camera'):
        if kind in ('watch','dial'):
            if kind=='watch' and number!=264:
                for s in [-1,1]:
                    cushion('skin' if number==270 else paint,(0,s*58,0),(26,62,6),3)
                    for j in range(6):
                        box('iron',(0,s*(35+9*j),3),(25,1,1))
            face(paint,0,0,0,33,15,42)
            face('ink',0,0,8,29,3,40)
            for j in range(12):
                with at(angles=(0,0,j*30)):
                    box('ivory',(0,24,10),(1.6,6,1))
            if number in (130,193,277):
                for sign in [-1,1]:
                    with at(angles=(0,0,sign*90+32)):
                        box('red' if sign==1 else 'tin',(0,12,11),(4,24,2))
            for angle,h in ([] if number in (130,193,277) else [(43,22),(-65,16)]):
                with at(angles=(0,0,angle)):
                    box('red' if angle<0 else 'tin',(0,h/2,11),(2,h,1))
            cyl('steel',(34,0,0),4,7,16,SIDE)
            if number in (264,277):
                ring(paint,(0,39,0),7,2,FRONT)
        elif kind in ('coin','medal','pendant'):
            metal='tin' if number in (45,266,273) else 'gilt'
            face(metal,0,0,0,27,5,48)
            ring(metal,(0,0,2.5),25,1,FRONT)
            face('brass' if number!=45 else 'steel',0,0,2,17,2,8)
            if kind!='coin':
                ring(metal,(0,31,0),6,2,FRONT)
            for angle in [0,90]:
                box(metal,(0,0,3),(18,4,1),angles=(0,0,angle))
        elif kind=='gem':
            turn('cyan',[(-21,1),(0,24),(3,24),(13,14)],8)
        elif kind=='bar':
            cushion(paint,(0,0,0),(51,16,102),4,taper=-.15)
            for j in range(4):
                box('brass',(0,8,9*j-14),(15+j*4,1,2))
        elif kind in ('headset','glasses'):
            if kind=='headset':
                sweep('ink',[(63*sin(a),63*cos(a),0) for a in np.linspace(-1.8,1.8,28)],6,10,2)
            for s in [-1,1]:
                if kind=='headset':
                    cyl(paint,(s*62,-21,0),32,26,28,SIDE)
                    cyl('rubber',(s*48,-21,0),31,11,28,SIDE)
                else:
                    sweep('iron',[(s*58,3,0),(s*64,3,-6),(s*58,3,-99),(s*56,-9,-117)],2)
                    face('glass',s*32,-9,0,30,5)
                    ring('iron',(s*32,-9,0),30,2,FRONT)
            if kind=='headset':
                sweep('ink',[(-68,-32,0),(-58,-57,38),(-12,-55,70)],3)
                bead('rubber',(-12,-55,70),(11,6,7))
            else:
                box('steel',(0,0,0),(15,5,5))
        else:
            cushion('moss' if number in (195,200) else 'ink',(0,0,0),(118,65,44),12)
            if number==216:
                ring('iron',(0,0,0),64,8,FRONT)
                cyl('graphite',(0,69,0),24,16)
            if number==200:
                face('rubber',0,0,-48,22,57)
            for x in ([-31,31] if number==198 else [0]):
                face('graphite',x,0,26,29,68)
                face('glass',x,0,60,24,5)
                for z in [30,36,42,48,56]:
                    ring('rubber',(x,0,z),29,1.7,FRONT,1,24)
            cyl('tin',(38,34,0),10,9)
            if kind=='camera':
                box('tin',(0,26,0),(120,14,45))
                box('ink',(-38,26,23),(16,10,4))
    elif kind in ('board','chip','fan','solar'):
        w,h = {43:(133,31),49:(42,42),56:(65,65),57:(80,22),58:(121,108),
               42:(110,110),290:(66,66)}.get(number,(142,65+number%4*7))
        box('pine' if kind!='solar' else 'ink',(0,0,0),(w,h,3))
        for j in range(16):
            box('gilt',((j-7.5)*w/19,-h*.45,1.6),(w/27,h*.1,.5),0)
        if kind=='fan':
            count={42:1,55:2,59:1,60:3}[number]
            for j in range(count):
                x=(j-(count-1)*.5)*w/count
                r=min(h,w/count)*.44
                face('ink',x,0,4,r,8)
                ring('iron',(x,0,10),r,3,FRONT)
                for k in range(9):
                    with at((x,0,10),(0,0,k*40)):
                        cushion('graphite',(0,r*.54,0),(r*.27,r*.76,4),2,angles=(0,21,14))
                face('steel',x,0,10,r*.26,9)
        elif kind=='chip':
            box('tin',(0,0,3),(w*.79,h*.77,4))
            if number==290:
                face('glass',0,0,6,15,4)
        else:
            for j in range(6):
                for k in range(1 if number==43 else 2):
                    box('navy' if kind=='solar' else 'ink',((j-2.5)*w*.15,k*h*.41-h*.17,3),
                        (w*.13,h*.36,4))
            if kind!='solar':
                mark(0,h*.24,5,w*.32,h*.27)
    elif kind in ('book','file','card','carton','sheets','pouch','bag','cassette'):
        w,h,d={'card':(86,54,1.4),'book':(106,150,18),'file':(111,153,5),'bag':(83,133,29),
               'sheets':(143,106,6),'cassette':(130,75,17),'carton':(96,61,38)}.get(kind,(115,86,15))
        if kind in ('book','file'):
            box('paper',(0,0,0),(w-4,h-3,d))
            for s in [-1,1]:
                box(paint if kind=='book' else 'kraft',(0,0,s*d/2),(w,h,1.6))
            box('skin',(-w/2,0,0),(6,h,d+2))
            mark(0,h*.16,d/2+1,w*.78,39)
            box(accent,(0,-h*.34,d/2+1),(w,4,.5))
        elif kind in ('pouch','bag'):
            mat='foil' if number==191 else 'linen' if group==8 else 'nylon'
            cushion(mat,(0,0,0),(w,h,d),7,soft=2.2,taper=.04)
            for s in [-1,1]:
                box('thread',(0,s*(h/2-2),0),(w,7,4))
            if kind=='bag':
                cyl('mint',(0,-74,0),6,21)
            mark(0,0,d/2+1,68,32)
        elif kind=='cassette':
            box('ink',(0,0,0),(w,h,d))
            for s in [-1,1]:
                face('putty',s*32,-7,9,15,2)
                face('ink',s*32,-7,10,6,2,8)
            mark(0,23,9,84,18)
        else:
            mat={84:'kraft',91:'tin',95:'graphite',97:'putty',100:'iron',245:'paper'}.get(number,paint)
            box(mat,(0,0,0),(w,h,d))
            if kind=='carton':
                box('kraft',(0,0,0),(w+2,h-3,d-2))
            if kind=='card':
                box('brass',(-29,0,1),(17,14,1))
                mark(11,0,1,55,33)
            elif kind!='sheets' or number in [245,237]:
                mark(0,0,d/2,w*.89,h*.78)
    elif kind in ('module','drive','panel','meter','screen','power','radio','case','usb','junction',
                  'outlet','relay','switch','breaker','lock','lighter','measure'):
        w,h,d={'meter':(73,132,34),'screen':(154,99,14),'radio':(71,121,48),
               'case':(175,104,79),'usb':(39,86,15),'panel':(158,103,90),
               'lighter':(48,87,19),'breaker':(43,105,65),'lock':(73,60,36),
               'outlet':(79,112,12),'measure':(86,76,36),'power':(148,85,108),
               'drive':(142,41,160)}.get(kind,(120,69+number%5*5,22+number%4*6))
        a,b,z=w/2,h/2,d/2
        cushion(paint,(0,0,0),(w,h,d),min(9,d*.3),2)
        if kind=='lighter':
            box('tin',(0,b,0),(46,24,18))
            face('iron',-12,b+12,0,9,21,16)
            box('ink',(10,b+12,0),(20,6,17))
        elif kind=='lock':
            sweep('steel',[(24*sin(t),b+37*cos(t),0) for t in np.linspace(-1.8,1.8,23)],7)
            face('iron',0,0,z,10,2)
        elif kind=='measure':
            face('graphite',0,0,z,32,3)
            box('rubber',(0,b,0),(22,8,24))
            mark(0,0,z+2,44,21)
        elif kind=='case':
            cushion('ink',(0,b-18,0),(w+2,6,d+2),9)
            sweep('graphite',[(-35,b,0),(-31,b+16,0),(31,b+16,0),(35,b,0)],5)
            for s in [-1,1]:
                box('steel',(s*56,b-21,z),(16,33,6))
                box('ink',(s*56,b-21,z+4),(12,13,3))
            mark(0,-5,z,77,36)
        elif kind in ('meter','screen','radio','panel'):
            cushion('rubber',(0,0,0),(w+3,h-8,d+2),6)
            box('glass',(0,h*.15,z+2),(w*.81,h*.5,4))
            box('lcd' if kind=='meter' else 'navy',(0,h*.15,z+4),(w*.72,h*.41,1))
            for j in range(4):
                face('signal' if j==0 else 'grey',(j-1.5)*w*.18,-h*.2,z+2,4,4,12)
            if kind=='radio':
                antenna={131:83,132:18,137:9,199:52,210:98,212:15,218:31}[number]
                cyl('ink',(-20,b+antenna/2,0),5,antenna+3)
                cyl('rubber',(19,b+5,0),10,13)
            if number in (175,179,215):
                sweep('ink',[(-52,b-4,0),(-48,b+19,0),(48,b+19,0),(52,b-4,0)],5)
            if number in (174,179):
                sweep('rubber',[(a-3,0,0),(a+28,-5,0),(a+24,-49,0),(a+12,-57,0)],3)
                cyl('putty',(a+12,-47,0),9,38)
            if number in (73,80):
                face('ink',0,-45,z+4,15,10)
                box('ivory',(0,-45,z+10),(4,23,3),angles=(0,0,32))
            else:
                mark(0,-h*.36,z+1,w*.6,h*.14)
        elif kind=='outlet':
            for y in [-25,25]:
                face('putty',0,y,z,22,3)
                for x in [-8,8]:
                    box('ink',(x,y,z+2),(4,12,2))
        else:
            for s in [-1,1]:
                for t in [-1,1]:
                    screw(s*(a-8),t*(b-8),z)
            if kind in ('relay','switch','breaker'):
                box('ink',(0,0,z),(26,48,5))
                box('red',(0,7,z+8),(20,21,15),angles=(25,0,0))
            else:
                mark(0,4,z,w*.57,min(h*.54,w*.32))
            if kind in ('power','drive','module'):
                for j in range(7):
                    box('iron',((j-3)*w*.1,b,0),(w*.043,5,d*.83))
            if kind=='usb':
                box('tin',(0,b+14,0),(32,30,11))
            else:
                for j in range(3):
                    cyl('brass',((j-1)*w*.18,-b-3,0),4,10,10)
    else:
        raise ValueError(kind)

    vertices = np.concatenate([v[:,:3] for v,_ in form.surfaces])
    scale = length / np.ptp(vertices,axis=0).max()
    center = (vertices.max(axis=0)+vertices.min(axis=0))/2
    for v,_ in form.surfaces:
        v[:,:3] = (v[:,:3]-center)*scale

