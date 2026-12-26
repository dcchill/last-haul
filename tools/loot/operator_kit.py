"""Original operator fittings. Run from the root, then run pack.gd with -- operator.
The same H-7 frame and BP textile stocks are used for loose and worn pieces.
"""
import json
from pathlib import Path
import numpy as np

import form
import press
import weather
from form import at, cushion, hard_box, sweep, turn, cyl
import jcc_common as jc
import jcc_head as head
import jcc_tools as tools


def belt():
    def arc(start, end, y, radius, n):
        a = np.linspace(start, end, n)
        return np.column_stack(((169+radius)*np.sin(a), y+4*np.cos(a),
                                (131+radius)*np.cos(a)))
    jc.strap('j_pad',arc(.12,6.16,0,0,81),68,14,(0,1,0))
    jc.strap('j_canvas',arc(.14,6.14,0,8,81),59,5,(0,1,0))
    for side in (-1,1):
        sweep('j_trim',arc(.15,6.13,side*28,10,81),2.5,7,axis=(0,1,0))
        for i in range(11):
            start = side*(.22+i*.255)
            loop = arc(start,start+side*.25,0,12,7)
            loop[:,[0,2]] *= (1+.032*np.sin(np.linspace(0,np.pi,7)))[:,None]
            jc.strap('j_web',loop,33,4,(0,1,0))
        with at((side*26,4,137)):
            hard_box('j_metal',(0,0,0),(32,48,10))
            hard_box('j_trim',(side*6,0,5),(10,34,5))
            for y in (-17,17):
                cyl('j_shell',(-side*8,y,6),3,3,12,(90,0,0))
    hard_box('j_poly',(0,4,138),(29,36,14))
    for y in (-15,15):
        hard_box('iron',(0,4+y,142),(16,8,6))


def apron():
    # Bound, tapering pelvic panel with a short flexible bridge under the carrier.
    cushion('j_trim',(0,84,0),(201,172,27),12,10,soft=1.6,taper=.18)
    cushion('j_canvas',(0,87,11),(189,158,18),8,6,soft=1.2,taper=.18)
    for side in (-1,1):
        jc.strap('j_web',[(side*53,135,15),(side*56,183,10),(side*59,207,-5)],34,6)
        sweep('j_web',[(side*77,16,20),(side*85,85,21),(side*92,153,20)],2,8)
    for y in (53,91,129):
        jc.pals((0,y,20),143)
    hard_box('j_trim',(0,24,20),(76,21,5))
    jc.mark('serial',(0,24,23),70,18)


def trousers(lined):
    # Folded for storage. The worn garment follows the existing skinned atlas.
    mat = 'wool' if lined else 'olive'
    for i in range(3):
        with at((i*3,14+i*31,i*5),(0,2*i,0)):
            cushion(mat,(0,0,0),(225,37,312),17,15,soft=4,taper=.025)
            for x in (-97,97):
                sweep('web',[(x,3,-151),(x,19,-130),(x,21,20),(x,19,132),(x,4,154)],1.6)
    with at((14,98,0),(-90,0,0)):
        cushion(mat,(0,0,0),(156,172,25),10,6,soft=2.4)
        cushion(mat,(0,58,13),(163,61,9),4,3,soft=1.6)
        for x in (-61,61):
            cyl('j_trim',(x,40,18),7,3,20,(90,0,0))
        for y in (35,37,82):
            sweep('thread',[(-74,y,18),(0,y,19),(73,y,18)],.62,5)


def boots(lined):
    leather = 'j_trim' if lined else 'skin'
    for side in [-1,1]:
        with at((side*75,0,side*20),(0,side*9,0)):
            for y,r,material in [(0,57,'rubber'),(15,59,'charcoal'),(23,56,leather)]:
                cushion(material,(0,y+10,0),(r*2,23,285),r*.87,6,soft=1.3,taper=-.015)
            for z in range(-116,122,25):
                hard_box('rubber',(0,0,z),(103,9,14))
            cushion(leather,(0,48,43),(112,57,193),43,21,soft=1.2,taper=-.1)
            cushion(leather,(0,84,-30),(103,86,139),43,26,angles=(-23,0,0),soft=2.4)
            height = 212 if lined else 151
            with at((0,0,-72)):
                turn(leather,[(26,54),(47,56),(78,53),(111,48),(height-20,55),
                     (height-5,56),(height,51),(height,42),(height-18,40)],36,shape=(1,1.19))
                turn('rubber',[(height-28,54),(height-15,59),(height-5,58),
                     (height+2,54),(height+2,44),(height-3,40),(height-44,38)],36,shape=(1,1.19))
            for i in range(5 if not lined else 8):
                y = 78+15*i
                z = 50-max(0,min(i,4))*13
                for s in (-1,1):
                    cyl('brass',(s*25,y,z),5,5,12,(90,0,0))
                    sweep('black',[(s*26,y,z+3),(0,y+6,z+8),(-s*24,y+13,z-5)],2.4,7)


def insignia():
    cushion('j_trim',(0,0,0),(108,66,7),3,2,soft=.25)
    form.label((0,0,3.9),104,62.4,mat='patch')
    for name, title, bg, thread in [('rook','ROOK 07','#35362f','#d5c4a0'),
                                    ('ridge','SWITCHBACK','#383f36','#ca995a'),
                                    ('watch','NIGHT WATCH','#262d34','#a1b5b4')]:
        art = press.Plate('tab_'+name,bg,320,192)
        draw = art.d
        draw.rounded_rectangle((6,6,313,185),10,outline=thread,width=4)
        for x in range(16,303,9):
            for y in (14,177):
                draw.line((x,y,x+4,y),thread,2)
        if name == 'rook':
            draw.polygon([(114,34),(134,34),(134,52),(149,52),(149,34),(171,34),
                          (171,52),(186,52),(186,34),(206,34),(206,66),(185,77),
                          (193,95),(127,95),(135,77),(114,66)],thread)
        elif name == 'ridge':
            draw.line([(65,93),(123,50),(141,67),(190,31),(256,93)],thread,12)
            draw.line([(143,95),(189,59),(228,95)],thread,7)
        else:
            draw.ellipse((119,27,199,107),thread)
            draw.ellipse((147,20,212,85),bg)
            for x in [64,84,104,217,237]:
                draw.rectangle((x,58,x+10,72),thread)
        draw.text((160,138),title,thread,font=press.face(54 if name=='rook' else 39,True),anchor='mm')
        art.write()


def export():
    form.STAGE = Path('.godot/buildcraft/meshes')
    form.STAGE.mkdir(exist_ok=True,parents=True)
    jobs = {}
    for key, make in {
        'operator_tab':insignia, 'jcc_belt':belt, 'jcc_apron':apron,
        'jcc_zip':lambda:tools._pouch(109,110,62,'j_canvas','j_web'),
        'jcc_roll':lambda:tools._pouch(148,158,84,'j_web','j_tan'),
        'jcc_comms':lambda:[head.headset(s) for s in (-1,1)],
        'jcc_visor':lambda:head.face_window('h9'),
        'cloth_field_trousers':lambda:trousers(False),
        'cloth_lined_trousers':lambda:trousers(True),
        'cloth_trail_boots':lambda:boots(False),
        'cloth_insulated_boots':lambda:boots(True)
    }.items():
        form.start()
        make()
        print(key, min(a[:,1].min() for a,i in form.surfaces))
        jobs[key] = form.finish(key)
    weather.STAGE = form.STAGE
    for key in jobs:
        if key not in ('jcc_visor','jcc_comms','operator_tab'):
            weather.save(key,np.vstack([weather.panel(key,z,i) for i,z in enumerate(weather.raster(key))]))
    (form.STAGE/'jobs.json').write_text(json.dumps(jobs,indent=2))


if __name__ == '__main__':
    export()
