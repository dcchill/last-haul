"""Mechanical salvage and tools. Coarse silhouettes follow the original carry envelopes."""
from form import *
import press as art
from electrics import screws

def flight_stores(key):
    """Closed transport packaging. Paint loss at handles and collars uses the loot shader."""
    if key == 'rocket_hr70':
        # Rolled sleeve, two raised contact bands and separate recessed end caps.
        with at((0, 69, 0), (0, 0, -90)):
            turn('moss', [(-627,53),(-624,56),(-619,57),(619,57),(624,56),(627,53)], 48)
            for sign in (-1,1):
                for y, r, length, mat in [(624,64,45,'gunmetal'), (642,66,11,'steel'),
                                           (649,56,6,'ink'), (652,50,5,'iron'),
                                           (490,69,38,'rubber'), (438,57.6,32,'yellow'),
                                           (405,57.5,7,'ivory')]:
                    cyl(mat,(0,y*sign,0),r,length,48)
                ring('iron',(0,490*sign,0),68,1.6)
                for y in (556,570):
                    ring('gunmetal',(0,y*sign,0),57.3,2)
            for y in (-230,230):
                cyl('nylon',(0,y,0),59,42,48)
                hard_box('iron',(-58,y,0),(9,50,33))
                hard_box('web',(-63,y,0),(4,40,22))
        hard_box('gunmetal',(0,69,56),(260,59,12))
        label((0,69,62.3),252,54,mat='film')
        art.tag(key,'FLIGHT STORES','HR-70','TRANSPORT',art.INK,art.KRAFT)
        return

    # Pressed sheet case with gasket, hinge barrels, pulls, over-centre catches and riveted tally.
    hard_box('pine',(0,69,0),(378,130,244),2.4)
    hard_box('rubber',(0,136,0),(379,5,245))
    hard_box('pine',(0,156,0),(380,35,246),2.6)
    for side in (-1,1):
        for z in (-92,92):
            hard_box('rubber',(side*151,3,z),(58,6,26))
        x = 127*side
        cyl('gunmetal',(x,137,-125),6,69,24,(0,0,90))
        hard_box('iron',(x,134,124),(44,53,6))
        hard_box('steel',(x,126,130),(29,38,7))
        hard_box('ink',(x,110,131),(30,6,8))
        sweep('steel',[(x-16,130,133),(x-16,154,131),(x+16,154,131),(x+16,130,133)],2)
        for sx in (-1,1):
            cyl('tin',(x+sx*14,114,128),2.4,3,12,(90,0,0))
        hard_box('gunmetal',(side*69,177,0),(28,8,36))
        cyl('steel',(side*69,183,0),6,32,20,(90,0,0))
        for z in [-94,94]:
            hard_box('pine',(side*109,175,z),(128,5,11))
    sweep('gunmetal',[(-69,182,0),(-62,210,0),(-55,214,0),(55,214,0),(62,210,0),(69,182,0)],5)
    cyl('rubber',(0,214,0),10,100,24,(0,0,90))
    for x in range(-40,41,10):
        ring('charcoal',(x,214,0),10,0.8,(0,0,90),n=16)
    hard_box('iron',(0,72,123),(174,81,4))
    for x in (-81,81):
        for y in (38,106):
            cyl('tin',(x,y,126),2.5,3,12,(90,0,0))
    label((0,72,125.3),150,71)
    label((0,174,59),123,51,angles=(-90,0,0))
    art.tag(key,'FLIGHT LINE','AIRFRAME','PATCH KIT',art.RED)


def rubber_hose(p,r=13):
    sweep('rubber',p,r,16)
    for i in [0,-1]:
        v=unit(np.subtract(p[i],p[1 if not i else -2]))
        sweep('steel',[p[i]-v*11,p[i]-v*3],r+1,20)

def jerry(key):
    body='red' if key=='fuel_gasoline' else 'pine'
    cushion(body,(0,196,0),(326,392,162),34,29,taper=-.017)
    cushion('iron',(0,17,0),(330,23,166),34,6)
    for sign in [-1,1]:
        with at(angles=(0,0 if sign>0 else 180,0)):
            for i in [-1,1]:
                sweep(body,[(i*118,69,77),(i*109,84,82),(i*39,170,82),(0,193,83),
                            (-i*36,214,82),(-i*108,303,82),(-i*119,321,76)],9)
            cushion(body,(0,194,82),(145,91,17),8,7)
            label((0,194,91),123,63,mat='film')
        sweep(body,[(-133,363,sign*36),(-109,428,sign*36),(-87,438,sign*36),
            (41,438,sign*36),(64,386,sign*36)],13,16)
    cyl('iron',(105,389,0),43,21)
    cyl(body,(105,407,0),39,19,32)
    sweep('steel',[(59,389,0),(72,420,0),(132,420,0),(139,406,0)],6)
    art.tag(key,'NORTHLINE','GASOLINE' if body=='red' else 'DIESEL','20 L',art.RED if body=='red' else art.SEA)

def wheel(key):
    tire=key=='veh_tire'
    with at(angles=(90,0,0)):
        if tire:
            turn('rubber',[(-88,195),(-96,215),(-95,268),(-84,294),(-64,306),(64,306),(84,294),(95,268),(96,216),(88,195),(-88,195)],64,False)
            for z in [-1,1]:
                for r in [217,225,265,273]:
                    ring('ink',(0,z*95,0),r,2,n=52)
            for i in range(42):
                with at(angles=(0,360*i/42,0)):
                    for s in [-1,1]:
                        cushion('rubber',(0,s*38,305),(32,68,11),4,3,(0,0,19*s),steps=2)
            turn('steel',[(-83,189),(-86,199),(83,199),(94,195),(94,183),(58,179),(41,148)],52)
            ring('tin',(0,96,0),191,4,n=48)
        else:
            cyl('steel',(0,0,0),154,26,56)
            ring('iron',(0,14,0),137,2)
            ring('iron',(0,14,0),103,1)
            cushion('cast',(129,9,0),(86,88,168),26,18)
            for i in [-1,1]:
                cyl('iron',(121,54,i*46),21,14,24)
        for i in range(6):
            with at(angles=(0,60*i,0)):
                if tire:
                    bead('gunmetal',(0,46,128),(29,6,41),16)
                cyl('iron',(0,57 if tire else 29,55),12,30,6)
        cyl('cast',(0,41 if tire else 18,0),77,17,42)
        cyl('iron',(0,59 if tire else 26,0),38,24,40)
        cyl('ink',(0,72 if tire else 39,0),23,2)

def engine(key):
    if key=='veh_transmission':
        with at(angles=(0,0,-90)):
            turn('cast',[(-304,175),(-281,179),(-274,168),(-192,131),(-134,119),(102,115),
                (137,85),(169,79),(250,49),(299,44)],40)
            for i,y in enumerate([-296,-213,-151,-114,-82,-58,86,108,144,220,280]):
                ring('iron',(0,y,0),[175,140,123,120,118,118,115,110,82,56,46][i],6)
            for i in range(12):
                a=tau*i/12
                sweep('iron',[(r*sin(a),z,r*cos(a)) for z,r in [(-294,170),(-203,139),(-130,121),(85,116)]],7)
            cyl('gunmetal',(0,-310,0),148,21,42)
            cyl('iron',(0,-321,0),75,25,32)
        cushion('gunmetal',(0,-117,0),(271,67,197),20)
        return
    stock('oxide','755b46',.76,.25)
    stock('enamel','364440',.47,.26)
    cushion('cast',(0,182,0),(457,262,294),35,22)
    cushion('cast',(0,303,0),(454,48,277),18,10)
    cushion('oxide',(0,264,145),(447,78,27),9)
    cushion('iron',(0,52,0),(437,102,245),24,18)
    for y in [98,286,318]:
        cushion('gunmetal',(0,y,0),(468,13,308),23,5)
    cushion('enamel',(0,360,0),(469,99,222),40,22)
    cushion('rubber',(0,327,0),(465,8,237),30,3)
    for x in range(-180,181,60):
        cyl('iron',(x,336,114),9,16,6)
        cyl('cast',(x,330,114),13,6,18)
    cushion('iron',(0,117,173),(322,77,72),27)
    for x in range(-168,170,112):
        cyl('ink',(x,416,0),26,25,18)
        rubber_hose([(x,421,0),(x+20,428,-75),(x,374,-114),(x,260,-153)],8)
        path=[(x,265,137)]+[(x,217+48*cos(t),176+48*sin(t)) for t in np.linspace(0,pi/2,10)]
        path.extend([(x*.94,191,225),(x*.83,154,217),(x*.71,130,180)])
        sweep('oxide',path,31,24,axis=[1,0,0])
        cyl('iron',(x,265,161),38,16,32,(90,0,0))
        for y in [125,284]:
            cyl('steel',(x+45,y,156),10,16,6,(90,0,0))
    for x in [-180,180]:
        cyl('steel',(x,392,109),7,8,6,(90,0,0))
    cushion('tin',(0,366,111),(172,49,3),1)
    art.tag(key,'PETROL','ENGINE','',art.INK,art.KRAFT)
    label((0,366,113),164,45)
    for z in [-60,-21,21,60]:
        cushion('cast',(0,409,z),(402,12,14),5)
    for y,z,r in [(120,0,90),(300,-64,71),(256,89,52)]:
        for j,m in enumerate(['iron','rubber','steel','gunmetal']):
            cyl(m,(228+16*j,y,z),r*(1-.3*max(0,j-1)),20,30,(0,0,90))
    cyl('rubber',(-145,416,55),23,17)
    cyl('gold',(-145,426,55),20,11)
    cushion('gold',(-145,432,55),(33,10,8),3)
    rubber_hose([(-201,268,-123),(-257,269,-149),(-274,126,-47),(-207,109,24)],21)

def vehicle(key):
    if key=='veh_suspension':
        cyl('iron',(0,159,0),33,318)
        cyl('steel',(0,385,0),19,220)
        for y,r in [(28,41),(172,88),(468,88),(492,58)]:
            cyl('gunmetal',(0,y,0),r,19,32)
        t=np.linspace(0,14*pi,257)
        sweep('red',radial(t,72,np.linspace(178,457,len(t))),9,10)
        cyl('rubber',(0,522,0),39,46)
        cyl('steel',(0,548,0),22,12,6)
    elif key=='veh_radiator':
        cushion('iron',(0,210,0),(572,411,52),9)
        for x in range(-270,275,10):
            cushion('steel',(x,210,0),(3,377,58),1,steps=1)
        for i in [-1,1]:
            cushion('charcoal',(287*i,209,0),(54,418,83),14)
            rubber_hose([(287*i,224+i*131,32),(287*i,224+i*131,103),(243*i,215+i*100,147)],21)
        cyl('steel',(279,421,0),29,20)
    elif key=='veh_fuel_tank':
        cushion('cast',(0,104,0),(693,208,346),71,47)
        cushion('iron',(0,113,0),(709,10,362),70,4)
        for x in [-211,211]:
            cushion('gunmetal',(x,104,0),(47,219,368),21,20)
        for x in range(-135,140,45):
            cushion('iron',(x,104,170),(28,114,17),8)
        cyl('gunmetal',(0,209,0),65,12)
        sweep('iron',[(286,181,0),(311,246,0),(371,274,0)],26,20)
    elif key=='veh_window':
        cushion('wool',(0,21,0),(538,42,363),20,16,soft=4)
        cushion('glass',(0,45,0),(562,9,331),19,3)
        for x in [-174,174]:
            cushion('sand',(x,29,0),(79,72,378),17,16,soft=4)
    elif key=='veh_headlight':
        with at(angles=(90,0,0)):
            turn('charcoal',[(-82,41),(-60,55),(-25,71),(22,86),(32,85)],42)
            ring('tin',(0,34,0),82,5)
            bead('glass',(0,33,0),(78,17,78),40)
            for x in range(-61,62,12):
                v=np.sqrt(77**2-x*x)
                sweep('grey',[(x,33+.22*v*cos(a),v*sin(a)) for a in np.linspace(-1.54,1.54,12)],.85,6)
    else:
        # Bare door rests on its inside so the bulky carry silhouette stays below the view.
        with at(angles=(-90,0,0)):
            cushion('moss',(0,0,0),(712,442,78),34,24)
            cushion('iron',(0,34,-39),(632,315,14),7)
            cushion('graphite',(0,191,37),(652,22,18),6)
            cushion('rubber',(0,202,40),(683,11,12),4)
            for side in [-1,1]:
                x=side*340
                cushion('iron',(x,-41,25),(38,273,18),6)
                for y in [-118,57]:
                    cushion('moss',(x+side*12,y,32),(51,61,32),8)
                    cyl('gunmetal',(x+side*28,y,41),13,78)
                    cyl('steel',(x,y,49),7,6,6,(90,0,0))
            cushion('moss',(0,-14,39),(639,159,17),8,6)
            for y in [-191,-178,-165]:
                cushion('iron',(0,y,34),(594,5,16),2)
            for y in [-135,147]:
                cushion('charcoal',(0,y,41),(699,22,12),5)
            border=[(-331,187,0),(-328,498,0),(-316,527,0),(-284,549,0),(171,549,0),
                    (201,537,0),(218,511,0),(331,231,0),(331,179,0)]
            sweep('moss',border,23,18)
            sweep('rubber',np.array(border)*[.946,.967,1]+[0,0,7],8,12)
            cyl('tin',(-151,99,42),13,10,26,(90,0,0))
            cushion('ink',(-151,99,48),(3,16,2),1)
            cushion('moss',(0,-137,-61),(589,38,25),8)
            for x in [-238,238]:
                cushion('ink',(x,-78,-52),(86,116,27),10)
            cushion('ink',(-247,106,46),(131,42,24),11)
            sweep('steel',[(-303,106,51),(-287,106,73),(-193,106,73),(-181,106,51)],8)

def centrifuge():
    cushion('ivory',(0,143,0),(487,271,417),59,30,taper=-.05)
    cushion('graphite',(0,33,0),(501,33,425),57,13)
    for x in [-193,193]:
        for z in [-155,155]:
            cyl('rubber',(x,16,z),27,32)
    cyl('iron',(0,280,-20),181,19,48)
    turn('putty',[(281,180),(299,176),(318,140),(320,111)],44)
    cyl('glass',(0,321,0),94,4,42)
    cushion('graphite',(0,151,202),(367,107,25),11)
    cushion('glass',(-68,151,216),(153,72,9),4)
    screws(343,82,215,4,151)
    for i in range(3):
        cyl('mint' if i==0 else 'rubber',(43+46*i,151,222),18,16,20,(90,0,0))
    for x in [-243,243]:
        for i in range(9):
            cushion('iron',(x,109+i*12,0),(7,6,174),3)

def tools(key):
    if key=='tool_recovery':
        cyl('web',(0,101,0),79,212,46,(0,0,90))
        for x in [-113,113]:
            cyl('yellow',(x,101,0),99,17,38,(0,0,90))
            cyl('iron',(x,101,0),40,55,28,(0,0,90))
        for r in [81,85,89]:
            ring('olive',(0,101,0),r,2,(0,0,90))
        sweep('steel',[(121,101,0),(162,101,0),(183,198,34),(269,198,34)],13)
        cyl('rubber',(238,198,34),21,85,18,(0,0,90))
        cushion('olive',(0,12,87),(163,18,169),6)
        ring('iron',(0,11,176),36,9)
    elif key=='tool_bypass':
        cushion('charcoal',(0,25,0),(84,50,86),7)
        cyl('red',(0,54,0),16,14)
        for i in [-1,1]:
            c='red' if i>0 else 'ink'
            sweep(c,[(35*i,18,6),(79*i,22,-65),(121*i,33,-31),(133*i,26,72),(74*i,9,92)],4)
            cushion(c,(74*i,11,80),(24,16,59),7)
            cushion('steel',(74*i,11,43),(18,12,26),4)
    else:
        clean=key=='maint_clean'
        with at(scale=.54 if key=='tool_lockpick' else (.77 if clean else 1)):
            cushion('olive',(0,11,0),(342,22,216),10,8,soft=3)
            cyl('web',(-162,33,0),30,214,24,(90,0,0))
            for i in range(6):
                x=-101+i*44
                cyl('brass' if clean else 'steel',(x,30+i,0),6,140+i*6,16,(90,0,0))
                cyl('rubber' if i%2==0 else 'skin',(x,33,43),11,86,16,(90,0,0))
                if key=='tool_vehicle':
                    ring('steel',(x,34,-78-i*3),11+i,4,n=17)
                elif clean:
                    cyl('sand',(x,32,-63),9,39,16,(90,0,0))
                else:
                    sweep('iron',[(x,32,-58),(x,32,-92),(x+8,32,-90+i)],2)
            cushion('nylon',(20,43,49),(277,13,95),6,5,soft=2)
            for i in range(7):
                cushion('sand',(-122+i*45,48,49),(2,5,89),1)
            if key=='tool_vehicle':
                cyl('red',(158,48,0),34,132,24,(90,0,0))
                cyl('iron',(158,48,-78),18,42,18,(90,0,0))
