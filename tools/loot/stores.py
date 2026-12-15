"""Storage cases, personal effects and salvage."""
from form import *
from electrics import screws
import press as art

def case(key):
    w,h,d,body,lid,title={
        'case_med':(340,214,162,'ivory','ivory','MEDICAL'),
        'case_cooler':(369,242,228,'blue','ivory','COLD BOX'),
        'case_weapon':(864,276,136,'graphite','charcoal','TRANSIT'),
        'case_improvised':(262,177,198,'kraft','foil',''),
        'val_antibiotics':(514,314,383,'ivory','mint','ANTIBIOTICS'),
        'bio_samples':(181,104,112,'putty','gold','SAMPLES'),
        'mat_hardware':(220,84,158,'iron','steel','HARDWARE')
    }[key]
    metal=key=='mat_hardware'
    imp=key=='case_improvised'
    med=key in ['case_med','val_antibiotics','bio_samples']
    r=6 if imp or metal else 16
    z=d/2
    cushion(body,(0,h*.35,0),(w,h*.7,d),r,6,taper=.01)
    cushion('iron' if metal else 'rubber',(0,h*.705,0),(w+3,8,d+4),r,2)
    cushion(lid,(0,h*.85,0),(w+7,h*.3,d+7),r,6,taper=-.015)
    cushion(lid,(0,h*.74,0),(w+11,7,d+11),r,2)
    if imp:
        for x in [-70,65]:
            cushion('sand',(x,h/2,0),(25,h+4,d+15),6,5)
        cushion('foil',(0,h*.69,0),(w+4,17,d+5),5,2)
        return
    if metal:
        for j in range(2):
            cushion('tin',(0,h+j,0),(192-14*j,3,131-14*j),12,1)
        art.tag(key,'WORKS',title,'FASTENERS',art.RED)
        label((0,h+3,0),146,78,angles=(-90,0,0))
        return
    for side in [-1,1]:
        x=w*.36*side
        cushion('graphite',(x,h*.68,z+6),(w*.106,h*.3,12),5)
        cushion('steel',(x,h*.67,z+14),(w*.079,h*.234,9),4)
        cyl('iron',(x,h*.755,z+18),4,w*.093,16,(0,0,90))
        cyl('iron',(x,h*.7,-z-5),8,w*.15,20,(0,0,90))
        for i in [-1,1]:
            cushion('rubber',(x,2,i*z*.7),(w*.125,11,35),5)
        for i in range(3):
            cushion(body,(side*w*.5,h*.35,(i-1)*d*.21),(12,h*.625,16),5)
        if w>500:
            for i in [-1,1]:
                cushion(body,(x*.74,h*.35,z*i),(21,h*.61,15),6)
    if key=='case_weapon':
        for x in [-300,-150,0,150,300]:
            for side in [-1,1]:
                cushion(body,(x,h*.34,z*side),(39,h*.61,15),7)
    handle=min(w*.24,89)
    sweep('charcoal',[(-handle,h-4,0),(-handle,h+24,0),(-handle+14,h+37,0),(handle-14,h+37,0),(handle,h+24,0),(handle,h-4,0)],8,10,1.52,[0,0,1])
    cyl('rubber',(0,h+37,0),12,handle*1.3,18,(0,0,90))
    if key=='case_cooler':
        cushion('graphite',(0,h*.37,z),(163,89,17),7)
        cushion('glass',(-31,h*.4,z+10),(74,42,6),2)
        for i in range(3):
            cyl('mint' if i==0 else 'rubber',(23+i*18,h*.4,z+11),7,7,16,(90,0,0))
    elif med:
        art.tag(key,'MEDTAC',title,'COLD CHAIN' if key!='case_med' else 'FIELD CASE',art.RED)
        label((0,h*.36,z+1),w*.45,h*.42)
        for i in [-1,1]:
            cushion('red',(0,h*.877,i*(z+4)),(w*.83,12,3),1)

def watch(key):
    p=art.Plate(key,art.CREAM,512,512)
    for i in range(60):
        a=tau*i/60
        inner=198 if i%5==0 else 224
        p.d.line((256+inner*sin(a),256- inner*cos(a),256+235*sin(a),256-235*cos(a)),art.INK,9 if i%5==0 else 3)
    for i,num in enumerate(['XII','III','VI','IX']):
        p.text(212+int(sin(i*pi/2)*155),230-int(cos(i*pi/2)*150),88,44,num)
    p.text(185,170,142,28,'VALE',art.INK,True)
    p.write()
    with at(angles=(-90,0,0)):
        cushion('skin',(0,0,2),(21,184,5),2,2,soft=.5)
        for x in [-8,8]:
            for i in range(24):
                y=8*i-92
                sweep('sand',[(x,y,4.7),(x,y+4,4.7)],.36,5)
            for y in [-20,20]:
                cushion('brass',(x,y,8),(5,12,5),2)
        for i in range(6):
            cyl('web',(0,-50-i*7,4.6),1.3,.4,12,(90,0,0))
        sweep('brass',[(-12,86,1),(-12,105,1),(12,105,1),(12,86,1)],1.6)
        cyl('gilt',(0,94,3),1.1,24)
        with at((0,0,7),angles=(90,0,0)):
            cyl('brass',(0,0,0),23,10,50)
            cyl('paper',(0,5,0),20,1,48)
            ring('gilt',(0,5,0),21,2,n=48)
            cyl('brass',(24,0,0),3,5,18,(0,0,90))
        theta=np.linspace(0,tau,49)
        q=np.array([[[r*sin(a),r*cos(a),12.7] for a in theta] for r in [19.7,.1]])
        surface('print',q,q[:,:,:2]*[1,-1]/40+.5,True,True)
        for i,angle in enumerate([54,-63,156]):
            with at((0,0,13+i*.34),angles=(0,0,angle)):
                cushion('ink' if i<2 else 'red',(0,6,0),(1.65 if i<2 else .65,13+i*3,.35),.15)
        cyl('gilt',(0,0,14),1.7,2,16,(90,0,0))

def keys(key):
    if key=='val_watch':
        watch(key)
    elif key in ['veh_key','key_collector_armory']:
        car=key=='veh_key'
        body='steel' if car else 'brass'
        cushion('rubber' if car else body,(-16,4,0),(32,8,28),11,2.5)
        cushion(body,(20,4,0),(53,3,10),1,.6)
        cushion('iron',(20,5.5,2),(46,.45,1.4),.38,.17)
        for i in range(4):
            cushion(body,(18+6*i,4,5),(5,3,3+i%2),.6,.4,(0,30,0))
        ring('tin',(-43,5,0),15,1.5)
        if not car:
            t=np.linspace(0,tau,44)
            sweep('olive',[(-72+26*cos(a),6+3*sin(2*a),13*sin(a)) for a in t],3.1,10,loop=True,axis=[0,1,0])
            for x in range(-69,-53,4):
                ring('black',(x,6,0),14,2,(0,0,90),.36,n=18)
        else:
            cushion('graphite',(-16,8,0),(16,2,15),4)
    elif key=='val_collector_id':
        art.tag(key,'COLLECTOR','ID','',art.INK,art.KRAFT)
        for i in [0,1]:
            with at((i*8,i*4,0),(0,27*i,0)):
                cushion('iron',(0,2,0),(58,3,32),10,1)
                cushion('tin',(0,3,0),(54,2,28),8,.65)
                label((3,4.2,0),39,20,angles=(-90,0,0))
        for i in range(32):
            t=i*tau/32
            bead('steel',(-48+26*cos(t),5+2*sin(t),18*sin(t)),(2.4,2.4,2.4),8)
    else:
        title,sub,body={'wo_executive':('DIRECTOR','BOREALIS','brass'),
            'overseer_key':('COMMAND','BOREALIS','gunmetal'),
            'key_eidolon_cache':('SUBSTRUCTURE','SECURITY CACHE','navy')}[key]
        art.tag(key,'EIDOLON',title,sub,art.INK,art.KRAFT if body=='brass' else art.CREAM)
        cushion(body,(0,6,0),(78,12,43),12,4)
        cushion('gilt' if body=='brass' else 'steel',(0,8,0),(79,2,44),12,.8)
        cushion('ink',(0,12,0),(61,2,34),6)
        label((0,13.25,0),55,29,angles=(-90,0,0))
        ring('brass',(-45,6,0),11,1.8)
        for x in range(-17,18,6):
            cushion('brass',(x,.35,0),(4,1.1,18),.8)

def material(key):
    if key=='mat_fabric':
        for i,name in enumerate(['olive','sand','denim']):
            cushion(name,(0,20+34*i,0),(297-i*5,42,213),20,18,(0,3*i,0),soft=4)
            cushion('thread',(0,16+34*i,106),(252,3,3),1)
        for x in [-80,80]:
            cushion('web',(x,53,0),(26,121,226),10,9)
    elif key=='mat_lumber':
        for i in range(5):
            with at((6*i,14+28*(i//2),(-1)**i*47),(0,1.3*i,0)):
                cushion('wood',(0,0,0),(620-i*26,28,90),2,.9)
                for x in [-210,197]:
                    cyl('rust',(x,14,0),4,1,12)
    elif key=='mat_panel':
        for i in range(3):
            cushion('putty',(0,i*22,0),(507,21,328),3,1)
            cushion('iron',(0,i*22,157),(512,23,17),3)
            for x in [-244,244]:
                cushion('steel',(x,i*22,0),(14,23,323),4)
        for x in range(-219,230,45):
            cushion('ivory',(x,55,0),(14,4,290),3)
    else:
        for i in range(4):
            cushion(['iron','cast','rust','steel'][i],(0,i*8,0),(327-i*22,8,189),3,1,(0,9*i,0))
        for i in range(3):
            with at((0,47,(i-1)*44),(0,0,90)):
                turn('rust' if i==1 else 'iron',[(-165,19),(165,19),(165,15),(-165,15),(-165,19)],24,False)
