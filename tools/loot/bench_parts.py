"""Bench salvage 050–069. Dimensions in mm, front is +Z.

Stamped shields, cast sockets, recessed controls and screw seats interrupt the
flat faces. The shared finish abrades raised edges and darkens protected seams.
Artwork is original. Reference photos are not shipped with the meshes.
"""
import numpy as np

import press
from form import at, cushion, cyl, hard_box, label, ring, sweep, turn, stock

FRONT = (90, 0, 0)
SIDE = (0, 0, 90)
stock('pcb_green', '185944', .39)
stock('epoxy', '1b2427', .61)
stock('anodized', '303339', .34, .67)
stock('chrome', 'c6cccd', .23, .93)
stock('moulded', 'c2451f', .49)


def block(mat, x, y, z, w, h, depth, edge=None):
    hard_box(mat, (x,y,z), (w,h,depth), edge)


def panel(mat,x,y,z,w,h,d,r,edge=None):
    cushion(mat,(x,y,z),(w,d,h),r,edge,angles=FRONT,steps=3)


def disc(mat,x,y,z,r,d,n=20):
    cyl(mat,(x,y,z),r,d,n,FRONT)


def screw(x,y,z,r=1.6):
    disc('ink',x,y,z,r*1.23,.35,14)
    disc('steel',x,y,z+.2,r,.45,14)
    for angle in (15,105):
        hard_box('ink',(x,y,z+.45),(1.45*r,.24*r,.09),0,(0,0,angle))


def sticker(key,title,code,x,y,z,w,h):
    p=press.Plate(key,'#dad9ca')
    p.band(0,57,press.INK)
    p.text(13,10,166,36,'NORTHSYS',press.CREAM)
    p.text(220,12,272,30,code,press.CREAM,True)
    p.text(15,71,485,60,title)
    p.text(14,147,482,19,'ASSEMBLED  07/19    REV C     SN 83K-0951-BA',mono=True)
    rng=np.random.default_rng(sum(map(ord,key)))
    for i in range(16,405,4):
        p.d.rectangle((i,185,i+int(rng.integers(0,4)),231),press.INK)
    for i,j in rng.integers(0,13,(93,2)):
        p.d.rectangle((430+i*4,184+j*4,434+i*4,188+j*4),press.INK)
    p.write()
    label((x,y,z),w,h)


def contacts(x,y,z,num,pitch=1):
    for i in range(num):
        block('gilt',x+i*pitch,y,z,pitch*.72,4*pitch,.12,0)


def pcb(w,h,thickness=1.6):
    block('pcb_green',0,0,-thickness/2,w,h,thickness,.09)
    # Copper traces under solder mask, with exposed plated vias.
    for i in range(5):
        x=-w*.42+i*w*.021
        sweep('pine',[(x,-h*.42,.015),(x,-h*.22,.015),(x+w*.12,-h*.1,.015),
                      (x+w*.12,h*.32,.015)],.095,4)
    for i in range(7):
        disc('brass',w*.44,h*(i-3)*.13,.04,.37,.1,8)


def sink(x,y,w,h,depth,n,mat='anodized'):
    block(mat,x,y,1.5,w,h,3)
    for i in range(n):
        block(mat,x+w*((i+.5)/n-.5),y,depth/2+2,w*.42/n,h,depth,0)


def passive_row(x,y,count,step=4):
    for i in range(count):
        xx=x+i*step
        block('tin',xx,y,.44,2,3,.88,0)
        block('cast',xx,y,.68,2,1.9,.62,0)


def drives(key,num):
    if num==50:
        panel('anodized',0,0,0,100,69.8,6,3,.7)
        panel('ink',0,0,3,99,69,.9,3,.22)
        for x in (-45,45):
            for y in (-29,29):
                screw(x,y,3.5)
        # Edge connectors sit in two separate keyed SATA recesses.
        block('rubber',-48,4,0,5,46,6.98)
        for y,count in ((-12,7),(9,15)):
            with at((-48,y,3.51),(0,0,90)):
                contacts(-(count-1)*.56,0,0,count,1.12)
        sticker(key,'512 GB   /   SATA SSD','S2   6 Gb/s',3,0,3.65,70,46)
    else:
        # Drive tray faces the player, with the stamped motor boss on top.
        block('steel',0,0,0,146,41,151)
        block('tin',0,20.6,0,145,1,149)
        for r in (24,55):
            ring('steel',(0,21,0),r,1.25,n=48)
        for x in (-64,64):
            for z in (-64,64):
                cyl('iron',(x,21,z),2.6,1.3,12)
        panel('ink',0,0,76,148,42,4,2,.6)
        panel('graphite',0,5,78,141,26,2,1.8,.45)
        panel('anodized',0,5,79,137,23,1,1.6)
        panel('grey',52,-14,78.6,18,5,2,2)
        disc('ink',32,-14,78.2,.9,.6)
        block('mint',-56,-14,78.4,6,1,1)
        p=press.Plate(key,press.INK)
        p.text(20,32,470,96,'DVD  RW',press.CREAM)
        p.text(35,166,442,44,'MULTI RECORDER',press.CREAM,True)
        p.write()
        label((0,5,79.65),28,12)


def slot_card(w,h,d,count):
    pcb(w,h)
    left=-w/2
    block('steel',left,5,d*.45,1.4,h+25,d+4)
    block('steel',left-5,h/2+17,d*.45,11,1.4,d+4)
    for x,n in [(left+17,11),(left+30,count)]:
        block('pcb_green',x+n/2,-h/2-4,-.8,n,9,1.6)
        contacts(x+.5,-h/2-5,.02,n)
    for y in (-h*.31,h*.31):
        block('iron',left+5,y,d/2,12,16,d*.8)
        block('tin',left+4,y,d*.89,12,16,1)
        block('ink',left+4,y,d*.89+.5,8,11,.4)


def small_boards(key,num):
    if num==52:
        slot_card(128,66,17,10)
        sink(8,1,44,47,12,13)
        for y in (-13,13):
            block('epoxy',-34,y,2,18,16,4)
            passive_row(35,y,6)
        sticker(key,'2 PORT  GbE','LAN / T2',44,0,.24,27,11)
    elif num==53:
        pcb(22,30,.9)
        panel('steel',0,.5,.95,20,22,2,1,.25)
        sticker(key,'AX  2x2','WLAN 06',0,.5,2.04,18,17)
        for x in (-8,8):
            disc('brass',x,13,.55,1.5,1,16)
            disc('ink',x,13,1.08,.84,.24,14)
            disc('gilt',x,13,1.3,.3,.4,10)
        disc('brass',0,13,.1,1.8,.2)
        disc('ink',0,13,.23,1.25,.12)
        contacts(-9,-13.2,.1,17,.8)
        contacts(6,-13.2,.1,5,.8)
    elif num==54:
        pcb(51,73)
        for x in (-22,22):
            for y in (-33,33):
                disc('tin',x,y,.15,2.2,.3)
                disc('ink',x,y,.33,1.45,.16)
        panel('steel',0,3,2,46,59,4,1)
        block('epoxy',0,3,4,44,58,.8)
        block('glass',0,3,4.5,41,52,.5)
        block('copper',0,-28,1,21,9,2)
        block('ink',0,-32,2,27,4,3)
        for i in range(12):
            block('brass',-14+i*2.54,-37,0,.65,12,.8,0)
        p=press.Plate(key,'#202b32')
        p.band(35,2,'#36515a')
        p.text(8,1,190,29,'TFT   320x240','#95a6a4',True)
        p.write()
        label((0,3,4.84),41,52,mat='film')
    elif num==56:
        pcb(54,72,1.3)
        panel('steel',0,0,1,50,61,2,4,.7)
        panel('chrome',0,0,2.3,46,56,1.5,3,.5)
        for s in (-1,1):
            block('tin',0,s*31,.65,26,4,1.3)
            passive_row(-14,s*34,8)
        p=press.Plate(key,'#c2c4bf')
        p.text(8,28,480,84,'NX / 32C','#5b5c59')
        p.text(12,152,470,40,'SERVER   2.40 GHz   SR4-B','#555956',True)
        p.write()
        label((0,0,3.12),35,18)
    else:
        pcb(80,22,.95)
        for x in (-29,-12,5):
            block('epoxy',x,0,.7,15,17,1.4)
        block('cast',22,0,1,13,13,2)
        passive_row(14,8.5,5)
        sticker(key,'1.92 TB   NVMe','M.2  2280',-20,0,1.54,33,15)
        with at((37.8,0,.1),(0,0,90)):
            contacts(-9,0,0,17,.8)
            contacts(6,0,0,5,.8)
        disc('brass',-38,0,.12,1.8,.2)
        disc('ink',-38,0,.25,1.2,.15)


def usb_stack(x, tongue, ethernet=False):
    # The board's rear is +Y. The shell projects 2 mm past the PCB edge.
    # Leave the insertion path open above each tongue, back to the insulator.
    with at((x,124,0)):
        block('epoxy',0,-11,7.5,14,6,14.5)
        for side in (-1,1):
            block('steel',side*6.85,-7,7.5,.7,14,15,.06)
            block('tin',side*7.3,-8,.5,1.8,3,1)
        for z in (.45,7.5,14.55):
            block('steel',0,-7,z,13,14,.9,.08)
        for z in (2.6,9.65):
            block(tongue,0,-4.55,z,11.4,7.3,1.65,.13)
            for pin in (-3.5,-1,1,3.5):
                block('brass',pin,-4.45,z+.85,.65,5.5,.12,0)
            for side in (-1,1):
                block('iron',side*6.4,-4,z+1.25,.25,4,1.8,0)
        if ethernet:
            # Combination jack above the two USB sockets, with a latch notch.
            block('iron',0,-12,21.5,15,12,13)
            block('ink',0,-6,21,13,1,11)
            for side in (-1,1):
                block('steel',side*7,-3,21,1.6,6,12)
                block('steel',side*4.7,-3,26,3.5,6,2)
                block('mint' if side==1 else 'gold',side*5,-.1,26,2,.5,1.3)
            block('tin',0,-9,27.5,15.6,18,1)
            for pin in range(8):
                block('brass',pin-3.5,-4,16,.45,4,.5,0)


def rear_io():
    # Group connectors behind the CPU instead of spanning the PCI slots.
    for x in (26,46):
        usb_stack(x,'blue',ethernet=True)
    usb_stack(68,'blue')
    usb_stack(88,'epoxy')
    for x in (26,46,68,88):
        z=28 if x<50 else 15
        for side in (-1,1):
            block('iron',x+side*3.2,117,z+.02,1.4,3.6,.12,0)
    # Adjacent shielded video pair and keyed D-sub connector.
    block('steel',109,116,7.5,18,16,15)
    for z in (4,11):
        block('ink',109,124,z,15,.5,4.8)
        block('graphite',109,124.3,z,11,.4,1.1)
    block('steel',133,115,7,20,15,14)
    block('steel',133,121,7,29,1,12)
    block('blue',133,123,7,18,3,9)
    for side in (-1,1):
        cyl('tin',(133+side*12,121,7),2.5,7,6)
    for row in range(3):
        for col in range(5):
            cyl('ink',(127+col*2.8+row%2,124.5,4.6+row*2.4),.68,.35,8,edge=0)


def motherboard(key):
    pcb(305,244,2)
    for x in (-144,5,144):
        for y in (-113,112):
            disc('brass',x,y,.2,4,.5,14)
            disc('ink',x,y,.55,2.2,.4,12)
    for i,x in enumerate((-130,-109,-86,-64,-42,-20)):
        mat='ivory' if i<2 else 'epoxy'
        h=86 if i!=3 else 41
        panel(mat,x,88-h/2,5,10,h,10,1)
        block('ink' if i<2 else 'grey',x,88-h/2,10,2,h-5,1,0)
        block(mat,x,71,10.4,4,4,1)
    rear_io()
    # Socket, load plate, hinge and retaining lever.
    panel('iron',65,39,3,77,74,6,4)
    block('epoxy',65,39,6,67,64,5)
    for s in (-1,1):
        block('tin',65+s*31,39,9,9,64,3)
        block('tin',65,39+s*29,9,56,7,3)
        for t in (-1,1):
            screw(65+s*33,39+t*32,10,2)
    sweep('chrome',[(29,72,9),(100,72,9),(104,68,8),(104,2,6),(98,-3,6)],1.6)
    # Contact field.
    for j in range(11):
        block('cast',65,19+4*j,8.6,44,1,.4,0)
    sink(-39,-60,46,46,9,11)
    for i in range(4):
        y=-33-16*i
        mat='blue' if i%2 else 'ink'
        block(mat,65,y,5,133,7,10)
        block('cast',65,y,10,126,2,.5,0)
        for x in (-3,133):
            block('ivory',x,y,6,6,9,14)
    block('putty',68,-110,5,58,13,12)
    for i in range(12):
        block('ink',43+i*4.6,-110,11,3,8,.4,0)
    for i in range(6):
        x=-135+(i%3)*19
        y=-96+(i//3)*24
        block('epoxy',x,y,2,14,15,4)
        passive_row(x-6,y+10,4)
    for i in range(7):
        disc('tin',10,10+i*11,5,4,10,12)
        block('graphite',20,10+i*11,4,8,8,8)
    for y in (-59,-34,-9,16,41):
        block('ink',145,y,6,12,18,12)
        block('signal',145,y,12,5,14,.5,0)
    disc('iron',-84,-44,3,13,6)
    disc('tin',-84,-44,6,11,2)
    sticker(key,'MB  /  780','ATX  REV 2',-38,-101,.3,52,18)


def accelerator(key,num):
    w=206 if num==59 else 255
    slot_card(w,97,36,62)
    # A dark fin stack is exposed at the exhaust end.
    block('anodized',0,0,15,w-8,94,29)
    for y in range(-42,44,6):
        block('iron',w/2-5,y,18,9,2,32,0)
    block('graphite',0,0,-2.5,w-5,96,2)
    if num==55:
        panel('anodized',0,0,31,w-12,94,7,6,1)
        block('brass',0,42,35,w-20,4,1)
        disc('epoxy',69,0,35,41,1.5,48)
        ring('iron',(69,0,36),40,1.6,FRONT,n=48)
        for angle in range(0,360,12):
            with at((69,0,36),(0,0,angle)):
                hard_box('graphite',(0,29,0),(2.7,16,3),.2,(0,0,19))
        disc('rubber',69,0,37,23,4,36)
        disc('anodized',69,0,39,20,2,36)
    elif num==59:
        panel('steel',0,0,32,w-12,95,6,5,.8)
        panel('red',0,0,35,w-18,48,1,3,.35)
        for s in (-1,1):
            for i in range(3):
                block('iron',0,s*(29+i*5),35,123,2,1)
    else:
        panel('cast',0,0,32,w-12,94,7,4,.8)
        block('anodized',0,-36,35.6,w-14,17,1)
        for j in range(5):
            block('steel',-42,17+j*4,35.6,138,1.4,.55,0)
    for x in (-w/2+14,w/2-14):
        for y in (-39,39):
            screw(x,y,35.7)
    p=press.Plate(key,press.RED if num==59 else press.INK)
    p.text(14,28,483,95,{55:'STUDIO  48',59:'FABRIC  X2',60:'TENSOR  80'}[num],press.CREAM)
    p.text(12,160,482,39,{55:'PRO SERIES',59:'FPGA   /   PCIe',60:'COMPUTE   /   HBM'}[num],press.GOLD,True)
    p.write()
    label((-65 if num==55 else 0,0,36),70,26)


def driver(num):
    paint='moulded' if num==61 else 'blue'
    turn('rubber',[(0,8),(2,13),(9,16),(25,17),(60,16),(79,13),(87,11),(94,15),
                   (98,15),(101,9)],28)
    for j in range(6):
        with at(angles=(0,j*60,0)):
            sweep(paint,[(0,7,14),(0,19,16),(0,58,15),(0,75,13),(0,83,11)],1.6,8,2.3,[0,0,1])
    cyl(paint,(0,96,0),15.4,6)
    cyl('steel',(0,102,0),7,6)
    cyl('chrome',(0,148,0),3.2,91,18)
    if num==61:
        cushion('iron',(0,196,0),(7.4,15,1.8),.6,taper=.18)
    else:
        turn('iron',[(190,3.35),(197,2.4),(202,.65)],16)
        for a in (0,90):
            with at(angles=(0,a,0)):
                cushion('gunmetal',(0,198,0),(5,9,1.1),.4,taper=-.68)


def hammer():
    # Swollen hickory handle and forged curved, split claw.
    turn('wood',[(0,12),(4,16),(17,16),(59,14),(126,13),(204,11),
                 (260,13),(295,16),(322,15)],24,shape=(1,.68))
    turn('rubber',[(1,13),(5,16.5),(22,16.5),(66,15),(123,14),(136,15)],24,shape=(1,.72))
    for y in (18,126):
        cyl('moulded',(0,y,0),15,4)
    panel('iron',0,301,0,51,39,28,7,2)
    with at((-22,300,0),SIDE):
        turn('steel',[(0,14),(17,10),(25,11),(34,16),(41,16),(42,14)],28)
    for s in (-1,1):
        sweep('iron',[(19,306,s*6),(34,304,s*6),(48,297,s*7),(63,284,s*9),
                      (72,273,s*10)],5.5,10,1.3,[0,0,1])
    block('wood',0,322,0,24,2,14)
    block('steel',0,323,0,18,1,2)


def wrench(num):
    if num==64:
        turn('iron',[(0,9),(4,13),(16,14),(57,12),(128,10),(151,13),(172,20)],
             24,shape=(1,.4))
        panel('gunmetal',0,80,4,13,122,2,5)
        disc('ink',0,12,5,6,2)
        with at((0,167,0),(0,0,-19)):
            panel('steel',0,5,0,58,35,15,10)
            # Fixed and sliding jaws with exposed adjustment wheel.
            sweep('steel',[(-17,6,0),(-26,20,0),(-26,36,0),(-15,49,0)],8,10)
            block('chrome',-15,35,0,9,30,15)
            cushion('steel',(17,28,0),(19,34,15),3,taper=-.44)
            block('chrome',9,32,0,5,25,15)
            block('gunmetal',0,7,7,32,19,3)
            cyl('iron',(0,7,9),7,27,16,SIDE)
            for x in range(-11,13,4):
                cyl('tin',(x,7,9),8,1.6,16,SIDE)
    else:
        turn('chrome',[(1,9),(19,10),(114,10),(127,8),(184,7),(204,10),(216,12)],
             24,shape=(1,.72))
        turn('rubber',[(0,10),(4,14),(16,14),(84,12),(98,14),(105,14),(111,10)],24)
        for s in [-1,1]:
            panel('blue',0,54,s*12,13,77,3,6)
        disc('chrome',0,225,0,20,17,30)
        disc('iron',0,225,9,15,3)
        disc('steel',0,225,12,8,5)
        block('steel',0,225,-14,12,12,13)
        hard_box('ink',(4,211,12),(17,6,4),.35,(0,0,24))


def pliers():
    for s in (-1,1):
        sweep('iron',[(s*22,0,0),(s*20,45,0),(s*13,83,0),(s*16,102,0),
                      (0,125,s*3),(-s*10,150,0)],6,10)
        sweep('moulded',[(s*22,0,0),(s*21,29,0),(s*15,74,0),(s*16,95,0),
                         (s*19,103,0)],9,12)
        sweep('rubber',[(s*29,4,0),(s*28,29,0),(s*22,74,0),(s*23,91,0)],4,8,1.35)
        with at((s*8,164,0),(0,0,s*7)):
            cushion('steel',(0,0,0),(13,48,14),2,taper=-.44)
            for j in range(6):
                block('iron',-s*4,5+3*j,0,3.5,1.2,14)
    disc('steel',0,128,0,17,17)
    disc('iron',0,128,9,9,2)
    disc('tin',0,128,10,7,1)


def knife():
    panel('cast',0,4,0,31,130,18,10,2)
    with at((0,0,0),(0,0,-4)):
        panel('steel',0,0,0,30,137,15,9,2)
    for y in (-50,5):
        screw(0,y,9.2,3)
    for i in range(7):
        hard_box('iron',(0,-40+5*i,9),(23,1.5,.85),0,(0,0,-10))
    panel('ink',0,43,9,8,46,2,3)
    panel('yellow',0,36,12,13,21,5,3)
    for y in range(30,44,3):
        block('iron',0,y,15,10,1,1)
    # Angled trapezoidal blade with a honed edge.
    cushion('tin',(0,76,0),(17,27,1.5),.45,taper=-.45)
    hard_box('chrome',(-7,77,0),(2,24,1.7),.1,(0,0,-8))


def tape(key):
    panel('rubber',0,0,0,74,70,38,18,4)
    panel('yellow',0,3,0,71,61,42,19,4)
    panel('rubber',0,-27,0,76,17,41,6)
    disc('anodized',0,5,21,23,3,32)
    ring('iron',(0,5,23),21,1,FRONT)
    p=press.Plate(key,press.INK)
    p.text(10,9,492,134,'5 m',press.GOLD)
    p.text(8,172,495,46,'19 mm   /   II',press.CREAM,True)
    p.write()
    label((0,5,22.75),34,18)
    block('yellow',-43,-27,0,18,1,19)
    block('steel',-51,-31,0,2,12,22)
    panel('graphite',-34,3,0,9,18,22,4)
    for y in range(-3,10,4):
        block('iron',-39,y,0,2,2,19)
    for x in (-26,26):
        screw(x,-27,20.7,2)


def hacksaw():
    sweep('steel',[(-153,0,0),(-141,85,0),(-136,101,0),(-122,111,0),
                   (117,111,0),(132,108,0),(144,94,0),(153,0,0)],8,12,1.36,[0,0,1])
    block('blue',0,0,0,310,13,1.6)
    block('steel',0,-6,0,306,2,1.8,0)
    for x in range(-150,151,5):
        hard_box('tin',(x,-7,0),(3,3,1.6),0,(0,0,45))
    for s in (-1,1):
        panel('iron',s*153,4,0,23,26,19,6)
        screw(s*153,2,10,4)
    sweep('ink',[(-144,94,0),(-189,98,0),(-205,89,0),(-236,12,0),
                 (-230,1,0),(-151,1,0)],10,10)
    sweep('moulded',[(-203,87,0),(-213,65,0),(-235,14,0)],15,12)
    cyl('iron',(169,3,0),6,27,16,SIDE)
    panel('steel',178,3,0,9,34,11,4)


def build(key,num):
    # Parts rest on their backs. The drive chassis and tape have flat feet.
    with at(angles=(0 if num in (51,67) else -90,0,0)):
        _model(key,num)


def _model(key,num):
    if num in (50,51):
        drives(key,num)
    elif num in (52,53,54,56,57):
        small_boards(key,num)
    elif num==58:
        motherboard(key)
    elif num in (55,59,60):
        accelerator(key,num)
    elif num in (61,62):
        driver(num)
    elif num==63:
        hammer()
    elif num in (64,69):
        wrench(num)
    elif num==65:
        pliers()
    elif num==66:
        knife()
    elif num==67:
        tape(key)
    elif num==68:
        hacksaw()
    else:
        raise ValueError(num)

