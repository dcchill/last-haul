"""Electrical salvage, credentials, watches and portable electronics."""
from form import *
import press as art

def screws(w,h,z,r=2,y=0):
    for x in [-w/2,w/2]:
        for v in [y-h/2,y+h/2]:
            cyl('steel',(x,v,z),r,r*.8,12,(90,0,0))
            cushion('ink',(x,v,z+r*.4),(1.5*r,.32*r,.2),.09,angles=(0,0,x+v))

def board(key):
    bare=key=='elec_board'
    data={
        'fot_storage1':('STORAGE','MK 1    /    4 GB',art.SEA,'pine'),
        'fot_storage2':('STORAGE','MK 2    /    16 GB',art.GOLD,'blue'),
        'fot_communications1':('COMMS','MK 1',art.BLUE,'navy'),
        'fot_interface1':('INTERFACE','MK 1',art.RED,'rust'),
        'fot_positioning1':('POSITION','MK 1',art.INK,'moss'),
        'wo_memory':('MEMORY','CASSETTE',art.BLUE,'ivory'),
        'maint_optic_service':('SERVICE','OPTICS',art.SEA,'charcoal'),
        'val_shard':('ARCHIVE','MEDTAC',art.RED,'ivory'),
    }
    if key in data:
        title,sub,accent,body=data[key]
        brand='FOT' if key.startswith('fot') else ('EIDOS' if key=='wo_memory' else ('MEDTAC' if key=='val_shard' else 'EIDOLON'))
        art.tag(key,brand,title,sub,accent)
    with at(angles=(-90,0,0),scale=1.65 if bare else (.7 if key=='val_shard' else 1)):
        cushion('pine',(0,0,0),(103,65,2.1),.8)
        for i in range(23):
            cushion('brass',(-41+3.7*i,-28,1),(2.6,9,.4),.18,steps=1)
        for side in [1,-1]:
            for i in range(8):
                a=i*2.8
                sweep('mint',[(-45,a-7,side),(-27,a-7,side),(-17,a+3,side),(45,a+3,side)],.29,5)
        for x in [-36,-10,16,37]:
            cushion('ink',(x,8,2.5),(18,22,3),1.2)
            for j in range(7):
                for side in [-1,1]:
                    cushion('tin',(x+side*9,7+3*(j-3),2),(3,1.3,1.9),.45,steps=1)
        if bare:
            for x in [-36,-22,-8]:
                cyl('navy',(x,-15,10),5.5,19,22,(90,0,0))
                cyl('tin',(x,-15,19.6),4.8,1.3,22,(90,0,0))
            for x in [16,37]:
                cushion('steel',(x,-16,5),(18,16,9),1)
                cushion('ink',(x,-24,5),(15,2,6),.7)
            screws(95,49,1,1.8,3)
        else:
            cushion('rubber',(0,6,-4),(106,56,7),3)
            cushion(body,(0,6,6),(105,56,9),4)
            label((-7,6,10.9),62,33)
            screws(94,44,10.5,1.6,6)
            if key in ['wo_memory','fot_storage2','maint_optic_service']:
                for i in range(7):
                    cushion('iron',(35,6+(i-3)*5,11),(16,2,5),1)
                cushion('steel',(0,34,3),(78,6,20),2)
            elif key=='fot_positioning1':
                cyl('brass',(34,6,12),10,4,32,(90,0,0))
                cyl('ivory',(34,6,14),8,2,32,(90,0,0))
            elif key=='fot_communications1':
                for x in [30,42]:
                    cyl('brass',(x,39,3),4.6,15)
                    cyl('ink',(x,47,3),2.7,2)
            elif key=='fot_interface1':
                for y in [-5,16]:
                    cushion('steel',(44,y,8),(23,15,9),1.2)
                    cushion('ink',(55,y,8),(3,12,6),1)
            else:
                for i in range(3):
                    cushion('ink',(30+6*i,7,10.5),(3,26,2),.9)

def device(key):
    drive=key=='elec_drive'
    damaged=key=='eq_damaged_terminal'
    probe=key=='wo_probe'
    w,h,d={'elec_drive':(100,146,25),'elec_scanner':(96,170,45),
        'eq_damaged_terminal':(308,236,71),'wo_probe':(54,117,30)}[key]
    z=d*.5
    body='steel' if drive else ('ivory' if not damaged else 'grey')
    cushion('rubber',(0,h*.5,-2),(w,h,d-4),d*.27,4)
    cushion(body,(0,h*.51,d*.19),(w*.97,h*.96,d*.62),d*.19,4)
    screws(w*.8,h*.84,z,2,h*.5)
    if drive:
        cyl('iron',(0,91,z),43,3,40,(90,0,0))
        cyl('steel',(0,91,z+2),40,3,40,(90,0,0))
        ring('iron',(0,91,z+4),34,.7,(90,0,0))
        art.tag(key,'MEDTAC','ENCRYPTED','ARCHIVE DRIVE',art.BLUE)
        label((0,91,z+3.8),65,35)
        cushion('ink',(0,26,z),(81,20,2),1)
        for j in range(9):
            cushion('brass',(-21+5*j,26,z+1),(3,13,1),.3,steps=1)
        return
    y=h*.63
    cushion('ink',(0,y,z),(w*.85,h*.45,6),2.8)
    cushion('glass',(0,y,z+3),(w*.78,h*.37,3),1.3)
    for i in range(3):
        x=w*.22*(i-1)
        cyl('cyan' if i==1 else 'charcoal',(x,h*.27,z),w*.07,6,20,(90,0,0))
    for i in range(6):
        cushion('iron',(0,h*.2-i*2.5,-z),(w*.5,1.5,2),.7)
    if damaged:
        for i in range(7):
            a=tau*i/7
            sweep('grey',[(-20,y,z+5),(-20+cos(a)*19,y+sin(a)*12,z+5),
                (-31+cos(a)*38,y+sin(a)*20,z+5),(-21+cos(a)*85,y+sin(a)*41,z+5)],.65,5)
        for i in [-1,1]:
            cushion('rubber',(i*w*.485,h*.5,0),(20,h*.82,d+9),8)
    if probe:
        sweep('rubber',[(10,h-2,0),(12,h+22,0),(41,h+18,0),(50,h*.8,0),(46,32,0)],2.5)
        cyl('steel',(46,28,0),4,55)
        cyl('iron',(-12,h+12,0),4,30)
    art.tag(key,'BOREALIS' if probe else 'MEDTAC','PROBE' if probe else 'DIAGNOSTICS','',art.BLUE)
    label((0,h*.111,z+.4),w*.49,h*.13)

def cell(key):
    car=key=='veh_battery'
    w,h,d=(273,187,170) if car else (78,139,72)
    cushion('charcoal' if car else 'yellow',(0,h*.46,0),(w,h*.92,d),9,6)
    cushion('ink',(0,h*.94,0),(w+4,h*.12,d+3),7,3)
    cushion('rubber',(0,h*.045,0),(w+4,h*.09,d+3),5)
    for i in [-1,1]:
        x=i*w*.345
        cyl('red' if i<0 else 'graphite',(x,h+3,d*.25),w*.08,9)
        cyl('steel',(x,h+11,d*.25),w*.06,12)
        for j in range(3):
            cushion('graphite',(i*(w*.5-3),h*.49,(j-1)*d*.27),(10,h*.77,6),2)
    sweep('rubber',[(-w*.3,h,-5),(-w*.28,h+19,-5),(w*.28,h+19,-5),(w*.3,h,-5)],5,10,1.8,[0,0,1])
    art.tag(key,'NORTHLINE','STARTER' if car else 'POWER CELL','12 V' if car else 'RECHARGEABLE',art.RED if car else art.INK)
    label((0,h*.56,d*.5+.3),w*.87,min(w*.5,h*.54))

def industrial(key):
    if key=='ind_wire':
        for y in [6,111]:
            cyl('charcoal',(0,y,0),66,10,42)
            ring('graphite',(0,y+5,0),52,2.3)
        cyl('copper',(0,58,0),54,96,40)
        t=np.linspace(0,tau*23,740)
        sweep('copper',radial(t,54,np.linspace(12,104,len(t))),2,6)
        sweep('copper',[(0,104,54),(34,94,53),(63,77,22),(77,13,10)],2)
        cyl('ink',(0,116,0),20,3)
    elif key=='ind_gears':
        for i in [0,1]:
            r=44-i*14
            with at((0,10+i*19,0)):
                cyl('iron',(0,0,0),r,20,40)
                ring('steel',(0,10,0),r*.68,2)
                for j in range(20):
                    with at(angles=(0,18*j,0)):
                        cushion('steel',(0,0,r+2),(8-i*2,19,10),1.6,steps=2)
        cyl('cast',(0,22,0),16,44)
        cyl('ink',(0,44,0),9,1)
    else:
        fuse=key=='ind_fuse'
        with at(angles=(0,0,90),scale=1 if fuse else .42):
            cyl('ivory' if fuse else 'navy',(0,0,0),18,98,36)
            for s in [-1,1]:
                cyl('iron',(0,49*s,0),19,16,32)
                ring('tin',(0,44*s,0),19,1)
                if fuse:
                    cushion('brass',(0,66*s,0),(22,24,5),1)
                else:
                    cyl('tin',(0,58*s,0),10 if s==1 else 15,5)
            cyl('gold',(0,-29,0),18.4,10)
            wrap_panel=np.linspace(-.9,.9,22)
            surface('print',radial(wrap_panel,18.5,np.array([[-18],[35]])),uv_grid(22,2,(1,0,0,1))[:,:,::-1])
            art.tag(key,'NORTHLINE','RELAY' if fuse else 'CELL','',art.INK)
