"""Sewn layers and carriers. Shoulder webs have an open neck and returning back panel."""
from form import *
import press as art
from electrics import screws

def helmet(key):
    # Same head-bone datum and cut line as the existing Blender strap and fittings.
    steel=key=='helmet_steel'
    a=np.linspace(-pi,pi,57)
    c=np.cos(a)
    rim=(21+np.where(c>0,17,-21)*c*c if steel else
         53+np.where(c>0,17,-53)*c*c+15*np.sin(a)**6)
    top=154 if steel else 182
    h=63 if steel else 110
    def section(rx,rz,y):
        return np.stack(np.broadcast_arrays(np.sin(a)*rx,y,c*rz),axis=1)
    q=[section(116 if steel else 109,130 if steel else 122,rim),
       section(116 if steel else 110,130 if steel else 123,rim+4),
       section(106,119,rim+15),section(106,120,h)]
    for b in np.linspace(.09,1.54,13):
        q.append(section(106*cos(b),120*cos(b),h+(top-h)*sin(b)))
    surface('moss' if steel else 'olive',q,wrap=True)
    cap('moss' if steel else 'olive',q[-1],True)
    inner=np.asarray(q)*[.924,1,.928]-[0,5,0]
    inner[0,:,1]=rim
    inner[1,:,1]=rim+3
    surface('web',inner,wrap=True,back=True)
    cap('web',inner[-1],False)
    surface('iron' if steel else 'rubber',[inner[0],q[0]],wrap=True)
    sweep('iron' if steel else 'rubber',q[0],2.5,8,loop=True,axis=[0,1,0])
    for side in [-1,1]:
        for z in [-35,24]:
            cyl('gunmetal',(side*104,h-4,z),6,6,18,(0,0,90))
        if not steel:
            cushion('web',(side*105,100,0),(10,28,96),4,4)
            for z in [-33,33]:
                cyl('iron',(side*111,100,z),6,5,12,(0,0,90))

def carrier(key,buckle):
    rig=key=='rig_chest'
    plate=key=='armor_plate'
    body='sand' if rig else ('olive' if plate else 'charcoal_f')
    w,h=(405,176) if rig else (334,327)
    depth=176 if rig else 127
    for sign in [1,-1]:
        if sign<0 and rig:
            continue
        z=sign*depth
        cushion(body,(0,h*.5,z),(w,h,43),20,17,soft=3,taper=-.16 if not rig else 0)
        cushion('web',(0,h*.18,z),(w*1.08,62,47),20,13,soft=1)
        if not rig:
            for side in [-1,1]:
                x=side*w*.29
                cushion('web',(x,h-16,z),(62,85,32),13,11,angles=(0,0,-side*9),soft=2)
        if plate:
            cushion('nylon',(0,h*.57,z+sign*18),(231,248,29),13,12,soft=2,taper=-.08)
            for i in range(5):
                y=h*.26+i*34
                cushion(body,(0,y,z+34*sign),(213,22,6),2)
                for j in range(6):
                    cushion('web',(-95+38*j,y,z+sign*37),(2,22,2),.6,steps=1)
        if rig:
            for i in range(-2,3):
                x=i*77
                cushion('nylon',(x,84,z+39),(75,152,66),13,10,soft=2)
                cushion(body,(x,132,z+70),(74,64,15),7,5,soft=1.5)
                cushion('web',(x,72,z+78),(20,105,5),2)
                buckle(x,65,z+82,20)
    for i in [-1,1]:
        x=i*100
        sweep(body,[(x,h-40,depth),(x,h+26,depth-7),(x,h+63,depth-39),(x*.86,h+75,0),
            (x,h+59,-depth+40),(x,h+21,-depth),(x,h-40 if not rig else 46,-depth)],9,12,3.4,[1,0,0])
        sweep('web',[(i*w*.42,54,depth),(i*w*.55,54,depth*.7),(i*w*.56,54,-depth*.7),
            (i*w*.41,54,-depth),(0,54,-depth)],7,10,4,[0,1,0])
        buckle(x,h+6,depth+15,38)

def garment(key,zipline):
    # Packed sleeves turn back over the front. Collar binding follows the neck.
    body,trim,depth,tall={
        'cloth_issue_shirt':('sand','wool',48,0),'cloth_issue_jacket':('nylon','web',85,1),
        'cloth_thermal':('charcoal_f','denim',54,0),'cloth_vent_shirt':('linen','wool',41,0),
        'cloth_fleece':('olive','fir',89,1),'cloth_parka':('denim','navy',145,1),
        'cloth_rainshell':('safety','web',68,1),'cloth_hazmat':('yellow','rubber',122,1)
    }[key]
    hood=key in ['cloth_parka','cloth_rainshell','cloth_hazmat']
    z=depth*.5
    cushion(body,(0,187,0),(303,374,depth),z*.84,18,soft=5,taper=.05)
    cushion(trim,(0,22,0),(302,33,depth+5),z*.85,6,soft=2)
    for sign in [-1,1]:
        with at((sign*151,228,z*.8),(3,0,sign*-18)):
            cushion(body,(0,0,0),(92,253 if tall else 167,depth*.81),z*.68,21,soft=5)
            cushion(trim,(0,-100 if tall else -70,0),(92,30,depth*.85),z*.67,5,soft=2)
            for y in [24,35]:
                cushion(body,(0,y,0),(96,13,depth*.84),z*.66,5,angles=(0,0,sign*9),soft=2)
        if key in ['cloth_issue_jacket','cloth_issue_shirt','cloth_parka'] and (sign<0 or tall):
            x=sign*76
            cushion(trim,(x,223,z+2),(88,92,15),6,6,soft=2)
            cushion(body,(x,255,z+10),(90,31,12),4,4,soft=1)
            cyl('iron',(x,251,z+16),5,4,16,(90,0,0))
    if hood:
        bead(body,(0,382,-4),(114,102,z*1.38),34)
        bead(trim,(0,392,z*.6),(87,72,z*.98))
        ring(body,(0,394,z*1.24),85,9,(90,0,0),.83)
        if key=='cloth_hazmat':
            bead('glass',(0,405,z*1.3),(79,46,28))
            cyl('rubber',(0,338,z*1.51),29,23,32,(90,0,0))
            for j in range(4):
                cushion('grey',(0,327+j*7,z*1.51+12),(38,3,2),.9)
    else:
        cyl(trim,(0,373,0),51,28,32)
        cyl('black',(0,388,0),38,4,32)
        for sign in [-1,1]:
            cushion(trim,(sign*43,359,z),(66,55,18),8,7,angles=(0,0,sign*-28),soft=2)
    if tall:
        with at((0,184,z+5),(0,0,90)):
            zipline(0,0,0,311 if hood else 335)
    elif key=='cloth_issue_shirt':
        for i in range(6):
            cyl('skin',(0,48+i*50,z+2),6,4,18,(90,0,0))
    else:
        for i in range(3 if key=='cloth_thermal' else 7):
            cushion(trim,(0,103+i*30,z+3),(227,12 if i%2 else 6,4),1.6,soft=.8)
    if key=='cloth_parka':
        for i in range(4):
            cushion(body,(0,74+72*i,0),(312,24,depth+5),z*.9,11,soft=2)

def soft(key):
    if key=='cloth_gloves':
        for side in [-1,1]:
            with at((side*75,0,0),(0,0,side*9)):
                cushion('skin',(0,79,0),(101,105,44),21,17,soft=2)
                cushion('web',(0,26,0),(100,52,45),15,9,soft=1)
                cushion('nylon',(0,30,24),(104,21,9),4)
                for i in range(4):
                    x=side*(i*24-36)
                    h=[67,78,71,54][i]
                    cushion('skin',(x,123+h/2,0),(24,h,31),11,10,soft=1)
                    cushion('web',(x,131,14),(21,34,8),3)
                cushion('skin',(-side*55,98,1),(34,84,35),15,9,angles=(0,0,side*32),soft=1)
        return
    if key=='cloth_sunhat':
        turn('sand',[(0,85),(3,169),(8,174),(11,157),(14,98),(85,84),(91,79),(92,59)],56,shape=(1,1.09))
        cyl('nylon',(0,32,0),99,31,52)
        ring('skin',(0,9,0),170,3,ratio=1.09)
        for a in range(0,360,45):
            with at(angles=(0,a,0)):
                ring('iron',(0,63,94),6,2,(90,0,0),n=15)
    else:
        turn('wool',[(0,88),(10,101),(58,99),(97,96),(135,86),(164,57),(174,30),(177,8)],42)
        cyl('charcoal_f',(0,33,0),105,57,52)
        for i in range(56):
            a=i*tau/56
            sweep('charcoal_f',[(105*sin(a),7,105*cos(a)),(105*sin(a),59,105*cos(a))],1.6,6)
        cushion('skin',(0,36,105),(56,35,4),1.8)

def brace(key):
    leg=key=='eframe_mobility'
    l=316 if leg else 156
    for sign in [-1,1]:
        x=sign*67
        for z in [0,l]:
            with at((x,46,z),(0,0,90)):
                cyl('rubber',(0,0,0),43,76,32)
                cyl('steel',(0,0,0),37,85,32)
                cyl('graphite',(0,0,0),31,91,32)
                cyl('iron',(0,0,0),17,96,6)
        for i in [-1,1]:
            cyl('steel',(x+22*i,46,l/2),10,l,22,(90,0,0))
        cyl('graphite',(x,46,l*.5),31,l*.62,30,(90,0,0))
        cyl('ivory',(x,46,l*.4),33,l*.33,32,(90,0,0))
        for i in range(6):
            ring('rubber',(x,46,l*.65+i*4),32,2,(90,0,0),n=20)
        cushion('signal',(x,79,l*.4),(20,3,25),2)
        sweep('ink',[(x,55,0),(x+42*sign,56,l*.28),(x+37*sign,57,l*.68),(x,47,l)],4)
        if leg and sign==1:
            cushion('web',(0,43,-47),(230,71,56),23,17,soft=4)
            cushion('graphite',(0,73,-49),(109,33,71),9,6)
            screws(82,15,-12,3,74)
