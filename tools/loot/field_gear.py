"""Non-issue equipment on the survivor's fitted chest and head datums (mm)."""
from contextlib import contextmanager

import numpy as np
from PIL import Image, ImageDraw

import form
from form import at, cushion, cyl, hard_box, label, stock, sweep
import press
import jcc_carriers as c
import jcc_common as jc
import jcc_head as head
import jcc_packs as bp
from jcc_sewing import Patterns

OPEN = ('helmet_steel', 'helmet_ballistic', 'helmet_haha')
# Face cloth, binding, webbing and recessed trim. Keep hardware and foam separate.
DYES = {
    'soft': '515456 6b6c66 393d41 25292a',
    'plate': '70764e 94956b 4a543b 383c2c',
    'leather': '754933 ac7955 503325 372520',
    'redline_field': '998467 b29d7b 776850 4b4338',
    'redline_recon': '625f42 938361 4c523e 36382c',
    'redline_heavy': '41454a 595956 313439 202228',
    'chest': '987d58 b99763 62533d 413a30',
    'outlaw': '694733 906748 3e4140 322c28',
    'trader': '826744 ae8a59 635037 42362c',
    'hunter': '4f5940 797153 40462f 313326',
    'militia': '666944 92865b 4a513b 30342c',
    'survivalist': '746244 9a805b 50583c 353a2c',
    'scavenger': '525744 787455 454036 2f322c',
    'sling': '44484d 6a6964 32363a 262729',
    'hiker': '426680 7693a1 2d4654 27363e',
    'frame': 'a68b61 bba77d 5a6342 3c4434',
    'collector': '4b533b 7e7750 343d32 262b27',
    'redline': '958469 b1a181 695e50 413e37',
}
stock('ballistic_plate','3d4249',.45,.45)
stock('red_paint','a0392e',.53,.18)
stock('sun_bleached','aa7443',.75,0,1)
stock('oxidized','99774c',.41,.72)
STAMPS = dict(transit=(8,708,310,136),ridgeline=(336,708,310,136),
              hauler=(664,708,310,136),seal=(8,860,256,120))


def artwork():
    """Field-only print sheet. Neutral woven tape picks up the item's vertex dye."""
    sheet = Image.new('RGB',(1024,1024),'#232523')
    rng = np.random.default_rng(134)
    for key,(x,y,w,h) in {**jc.WINDOWS,**STAMPS}.items():
        if key not in (*jc.CLOTH,*STAMPS,'serial','shield','wings'):
            continue
        tile = Image.new('RGB',(w,h),'#2d3130')
        d = ImageDraw.Draw(tile)
        if key in jc.CLOTH:
            v,u = np.indices((h,w))
            e,f = np.minimum(u,w-1-u),np.minimum(v,h-1-v)
            tone = 229+12*np.sin(u*2.4)+9*np.cos(v*3.5)
            tone -= 70*(e<7)+46*(f<6)
            tone += 65*((f==7)&(u%12<8))+86*((e<4)&(v%4<2))
            tile = Image.fromarray(tone.clip(0,255).astype('uint8')).convert('RGB')
        else:
            if key=='shield':
                # Collector's hand-painted skull, streaks pulled down the face cloth.
                d.rectangle((0,0,w,h),fill='#424839')
                d.ellipse((50,32,268,202),fill='#c4b794')
                for cx in (112,207):
                    d.ellipse((cx-36,91,cx+36,155),fill='#35392e')
                for i in range(6):
                    a = 87+i*26
                    d.polygon([(a,176),(a+21,176),(a+9,235+(i*43)%54)],fill='#b9ac87')
                d.polygon([(160,134),(140,174),(179,174)],fill='#393d30')
            elif key=='wings':
                for a in (136,233):
                    d.polygon([(a,265),(a+55,265),(a+156,42),(a+101,42)],fill='#bb4136')
            elif key=='serial' or key=='seal':
                d.text((w/2,h/2),'B03' if key=='seal' else 'LOT  6-14',anchor='mm',
                       font=press.face(66 if key=='seal' else 46,True),fill='#bfb59c')
            else:
                for a in (116,153):
                    d.line([(a-33,65),(a,27),(a+33,65)],fill='#cb8e47',width=9)
                d.text((w/2,91),key.upper(),anchor='mm',font=press.face(42,False),fill='#ded4b6')
            d.rectangle((6,6,w-7,h-7),outline='#191b18',width=5)
            for a in range(13,w-19,12):
                for b in (13,h-14):
                    d.line((a,b,a+7,b),fill='#9b8b71',width=2)
        pixels = np.array(tile)*rng.normal(1,.082,(h,w,1))
        sheet.paste(Image.fromarray(np.pad(pixels.clip(0,255).astype('uint8'),
                    ((4,4),(4,4),(0,0)),mode='edge')),(x-4,y-4))
    press.save('field_stamps',sheet)


def stamp(key, pos, width, angles=(0,0,0)):
    x,y,w,h = STAMPS[key]
    label(pos,width,width*h/w,tuple(i/1024 for i in (x,y,x+w,y+h)),angles,'patch')


@contextmanager
def fabric(style):
    saved = form.stocks.copy()
    face,edge,tape,trim = DYES[style].split()
    try:
        for name,color in zip(('j_canvas','j_tan','j_web','j_trim',bp.GROUND),
                              (face,edge,tape,trim,trim)):
            stock(name,color,.61 if style=='leather' else .84,0,1)
        yield
    finally:
        form.stocks.update(saved)


def vest(style,bare):
    leather = style=='leather'
    heavy = style=='redline_heavy'
    if style in ('plate','redline_field'):
        c.carrier(2 if style=='plate' else 3,bare)
        return
    for front in (True,False):
        with at((0,0,183 if front else -145),(0,0 if front else 180,0)), \
                c.curve(.00115 if front else .00083,-.091 if front else .065) as patch:
            c.panel('j_canvas',[(0,128),(4,145),(14,154),(92,158),(159,155),
                    (207,136),(265,120),(327,117),(346,105),(350,87)],29,'j_web',1.65)
            if heavy:
                # Three overlapping graphite scales on a flexible, bound foundation.
                for i,(w,h) in enumerate(((134,116),(125,114),(110,127))):
                    with at((0,10+101*i,12+4*i)):
                        c.panel('ballistic_plate',[(0,w-28),(5,w-19),(25,w),(h-20,w),
                                (h-3,w-17),(h,w-26)],16)
                        sweep('red_paint',[(-w+16,19,0),(-w+30,6,1),(w-30,6,1),
                                          (w-16,19,0)],1.7,6)
                        for s in (-1,1):
                            head.bolt(s*(w-16),35,1,4)
                if front:
                    patch('wings',271,21,101,11)
            elif leather:
                c.strap('j_trim',[(0,y,3) for y in (5,80,170,250,347)],32,6)
                for y in (56,148,240,307):
                    c.strap('j_web',[(x,y,7 if abs(x)<30 else 2) for x in
                            (-74,-50,-24,0,24,50,74)],24,5,(0,1,0))
                    if front:
                        with at((11,y,12),(0,0,90)):
                            c.slide(25)
                    for x in (-63,63):
                        cyl('oxidized',(x,y,6),5,4,12,(90,0,0))
            else:
                for y in (44,104,262):
                    c.strap('j_web',[(x,y,3) for x in np.linspace(-117,117,11)],
                            39,5,(0,1,0))
                if front:
                    c.keeper('j_trim',(0,291,3),(91,34,6))
                    jc.mark('serial',(0,291,7),72,27)
            if front and bare:
                for y in (188,222):
                    jc.pals((0,y,23 if heavy else 8),210,'j_trim')
            if not front:
                c.strap('j_web',[(-88,300,8),(-52,301,35),(0,301,38),
                         (52,301,35),(88,300,8)],25,6,(0,1,0))
    for s in (-1,1):
        c.strap_pad(s,False,heavy)
        c.side_band(s,False,not heavy)
        if heavy:
            c.shoulder_guard(s,'wings')
    if heavy:
        c.collar()


def pockets(style):
    """Choose opening, capacity and fastening for the job. Front follows the ribs."""
    def place(x,y=5):
        return at((x,y,175-.00175*x*x),(-3,x*.183,0))

    def pouch(x,w,h,d,mat='j_canvas'):
        with place(x):
            c.covered(w,h,d,mat)

    if style=='redline_heavy':
        with place(0,39):
            c.keeper('j_trim',(0,31,2),(150,59,9))
            cushion('gunmetal',(0,32,9),(105,54,12),7,3,steps=3)
            hard_box('ballistic_plate',(0,32,16),(76,39,5))
            jc.mark('wings',(0,32,19),57,36)
            for s in (-1,1):
                with at((s*62,32,10),(0,0,90)):
                    c.slide(42)
        for s in (-1,1):
            pouch(s*122,80,133,62)
            with at((s*180,5,82),(0,70*s,0)):
                c.side_utility()
    elif style=='militia':
        for x in (-115,-38,38,115):
            with place(x):
                c.mag()
        for s in (-1,1):
            with at((s*177,9,79),(0,69*s,0)):
                c.covered(68,152,48)
    elif style=='chest':
        with place(-77):
            c.support_bag()
        for x in (47,124):
            pouch(x,72,151,54)
    elif style=='trader':
        for x in (-128,-64,0,64,128):
            pouch(x,60,127 if x else 159,57,'j_tan' if not x else 'j_canvas')
        for s in (-1,1):
            with at((s*173,10,79),(0,71*s,0)):
                c.side_utility()
    elif style=='hunter':
        pouch(-70,166,121,51,'j_web')
        pouch(86,115,142,48)
        with place(-70):
            # Elastic shell loops stitched down between rounds.
            for x in range(-56,57,28):
                cyl('sun_bleached',(x,38,65),10,61,14)
                cyl('oxidized',(x,65,65),11,11,16)
                c.strap('j_trim',[(x-13,32,48),(x-11,32,71),(x,32,78),
                                  (x+11,32,71),(x+13,32,48)],25,3,(0,1,0))
    elif style=='scavenger':
        pouch(-97,116,150,69)
        pouch(103,99,122,49,'j_web')
        with place(6):
            for x in (-24,16):
                for y in (44,97):
                    c.strap('j_canvas',[(x-21,y,1),(x-16,y,22),(x,y,32),
                                       (x+16,y,22),(x+21,y,1)],24,5,(0,1,0))
                if x<0:
                    cyl('iron',(x,86,15),10,153,12)
                    cushion('safety',(x,145,15),(26,53,24),7,4,steps=2)
    elif style=='outlaw':
        for x,w,h in [(-112,77,147),(-22,85,126),(83,112,158)]:
            pouch(x,w,h,60,'j_web' if x==-22 else 'j_canvas')
        with place(83):
            with at((-25,104,61),(0,0,-13)):
                c.keeper('sun_bleached',(0,0,0),(33,54,6))
    elif style=='survivalist':
        pouch(-61,89,135,50)
        pouch(42,104,112,54,'j_web')
    elif style=='redline_field':
        for x in (-100,0,100):
            pouch(x,93,161,64)
    elif style=='redline_recon':
        for x in (-117,-39,39,117):
            pouch(x,74,99,37,'j_web' if x<0 else 'j_canvas')
        with place(0):
            hard_box('j_trim',(0,123,6),(83,40,7))
            jc.mark('wings',(0,123,10),62,39)
    else:
        raise ValueError(style)


def build(key,bare=False):
    category,style = key.split('_',1)
    if category=='helmet':
        helmet(style,bare)
        return
    with fabric(style):
        if category=='bag':
            pack(style)
            return
        c.patterns = Patterns()
        try:
            if category=='armor':
                vest(style,bare)
            else:
                level = 1 if style in ('survivalist','redline_recon','redline_heavy') else 2
                c.rig(level,bare,lambda: pockets(style))
            if style=='redline_recon':
                # Break up the webbing with muted brush shapes in the cloth dye.
                for v,_ in form.surfaces:
                    if v[0,9]!=.125:
                        continue
                    x,y,z = v[:,:3].T
                    m = np.sin(x*.067+y*.04)+np.sin(z*.113-y*.158)+np.cos(y*.21+x*.163)
                    v[m>.82,6:9] *= [1.26,1.17,1.08]
                    v[m<-.48,6:9] *= [.66,.75,.78]
            c.patterns.pack(key+('_bare' if bare else ''))
        finally:
            c.patterns = None


# Width, height, depth. The bedroll is above the bag and the frame rails
# terminate at the boot. Align the bottom and lumbar pads across styles.
PACKS = dict(sling=(213,314,124),hiker=(282,455,168),frame=(326,545,202),
             trader=(302,420,194),militia=(269,375,164),survivalist=(309,470,188),
             scavenger=(291,436,186),collector=(293,445,205),redline=(266,413,148))


def outer_pocket(w,h,d,base,mat):
    with at((0,base,d*.5-7)):
        bp.sack(mat,w,h,d,min(22,h*.21),2.7,.024)
        seam = bp.outline(w*.5-8,28,h-7,d*.41,21)
        sweep('j_trim',seam,4.1,7,axis=(0,0,1),loop=True)
        sweep('j_tan',seam+[0,0,3],1.55,6,axis=(0,0,1),loop=True)
        bp.slider((w*.5-7,h*.72,d*.46),-12)
        bp.slider((-w*.5+8,h*.58,d*.46),7)


def sling_harness():
    # Single shoulder pad feeding a diagonally adjustable cross-body strap.
    path = [(64,157,147),(86,253,110),(110,306,73),(115,320,25),
            (117,314,-35),(111,293,-83),(89,243,-125),(41,185,-148)]
    jc.strap('black',path,55,14)
    jc.strap('charcoal_f',[(x,y+5,z-5) for x,y,z in path[2:]],42,6)
    jc.strap('black',[(66,212,-142),(32,174,-150),(-69,88,-148),
             (-134,42,-104),(-166,13,-31),(-152,2,59),(-104,-9,113),
             (-54,-16,147)],33,5,(0,1,0))
    bp.clip((17,161,-157),(0,180,48))


def pack(style):
    w,h,d = PACKS[style]
    z,x = d/2,w/2
    tall = style in ('frame','survivalist','collector')
    military = style in ('redline','militia')
    bp.sack('j_canvas',w,h,d,39,4.1,.069 if style=='sling' else .029)
    bp.frame(w,h,d,tall)
    if style!='sling':
        bp.sides(w,h,d,3 if tall else 1)
    cushion('j_trim',(0,34,0),(w*1.022,67,d*1.04),37,21,soft=3,steps=4,taper=-.025)
    for off in ((-.38,.35) if military or tall else (.04,)):
        run = bp.outline(x-3,h*.26,h-1,z*off,59,False)
        for delta,mat,r in [(0,'j_pad',5),(-5,'j_web',3),(5,'j_tan',2)]:
            sweep(mat,run+[0,0,delta],r,7,axis=(0,0,1))
        for s in (-1,1):
            with at((s*(x-3),h*(.78+.065*s),z*off),(0,s*90,0)):
                bp.slider((0,0,6),s*11)
    if military:
        with at((0,32,0)):
            bp.pouch(w-32,h-69,z,3)
        if style=='militia':
            for s in (-1,1):
                xc = s*76
                jc.strap('j_tan',[(xc,21,z-7),(xc,51,z+46),(xc,169,z+51),
                         (xc,h-56,z+50),(xc,h-17,z-4)],23,5)
                bp.clip((xc,191,z+53))
        else:
            hard_box('j_trim',(0,h-87,z+49),(78,49,6))
            jc.mark('wings',(0,h-87,z+53),72,45)
        return
    low = 149 if style=='sling' else 194 if style=='frame' else 164
    with at((0,0,z)):
        outer_pocket(w-34,low,50,22,'j_web')
        outer_pocket(w-38,h-low-81,42,low+33,'j_canvas')
    if style in ('sling','hiker','frame'):
        y = h-113
        hard_box('j_trim',(0,y,z+37),(105,47,6))
        stamp(dict(sling='transit',hiker='ridgeline',frame='hauler')[style],(0,y,z+41),97)
        # Tensioned shock cord returns through four pairs of stitched tabs.
        for s in (-1,1):
            path = []
            for i,y in enumerate(np.linspace(52,low-5,4)):
                sign = s*(-1)**i
                a = sign*(x-53)
                path.extend([(a,y-3,z+53),(a,y+4,z+53)])
                hard_box('j_trim',(a,y,z+47),(21,16,8))
                if s==1:
                    cyl('iron',(a,y,z+53),4.7,4,12,(90,0,0))
            sweep('j_pad',path,2.4,7,axis=(0,0,1))
    if style in ('collector','frame'):
        # Bent tubing, toe rail and fabric sleeves keep the load off the floor.
        r = x-19
        sweep('gunmetal',[(-r,h-28,-z),(-r,28,-z),(-r,10,-z+17),(-r,9,z+8),
              (-r+16,9,z+33),(r-16,9,z+33),(r,9,z+8),(r,10,-z+17),(r,28,-z),
              (r,h-28,-z)],9,12)
        for s in (-1,1):
            for y in (60,h-66):
                cushion('j_web',(s*r,y,-z),(44,48,39),9,4,steps=2)
    if style in ('trader','survivalist','collector'):
        # Invert the lower lash points around the top seam.
        with at((0,h-4,12),(0,0,180),.85):
            bp.bedroll(0)
        for s in (-1,1):
            a = s*79
            jc.strap('j_web',[(a,h+20,69),(a,h-12,z+1),(a,h-61,z+37),
                     (a,low+68,z+41),(a,low+20,z+6)],24,5)
            bp.clip((a,low+98,z+43))
    if style=='collector':
        cushion('j_web',(0,h-153,z+37),(137,138,8),4,2,steps=2)
        jc.mark('shield',(0,h-153,z+42),131,131)
        with at((x+35,123,8)):
            cyl('oxidized',(0,0,0),34,139,24)
            cyl('gunmetal',(0,79,0),19,22,16)
            cyl('j_poly',(0,93,0),22,14,16)
            for y in (-41,40):
                cyl('j_trim',(0,y,0),36,21,24)
    elif style=='scavenger':
        for a,y,rot in [(-56,110,-17),(39,271,24)]:
            with at((a,y,z+(45 if y<150 else 36)),(0,0,rot)):
                hard_box('sun_bleached',(0,0,0),(70,55,5))
                for i in range(-2,3):
                    sweep('thread',[(i*11-3,-22,3),(i*11+5,22,3)],.95,5)
        with at((x+26,242,0),(0,90,0)):
            sweep('oxidized',[(-26,-75,0),(-34,14,0),(-20,32,0),(24,32,0),
                               (34,19,0),(25,-77,0)],6,9)
    elif style=='survivalist':
        sweep('red_paint',[(x+36,37,13),(x+36,h-8,13),(x+17,h+15,13),
                            (x-3,h+18,13)],8,10)
        for y in (97,267,h-48):
            cushion('j_web',(x+21,y,13),(55,26,32),6,3,steps=2)
    if style in ('trader','survivalist','collector'):
        for j in range(3):
            jc.pals((0,61+36*j,z+45),w-83,'j_web' if j!=1 else 'j_trim')



def crown(style):
    """Rolled steel flare, aramid ear skirt, or swept brow over a visor gasket."""
    a = np.linspace(-np.pi,np.pi,97)
    steel = style=='steel'
    if steel:
        foot = 57+46*np.maximum(np.cos(a),0)**3
    elif style=='ballistic':
        foot = np.interp(abs(a),[0,.78,1,1.25,1.66,2.15,2.6,np.pi],
                         [108,104,98,57,51,47,42,41])
    else:
        foot = head.rim_line(a)
    def point(y,d):
        p = head.shell_point(a,y,d)
        if steel:
            p[:,2] += np.maximum(np.cos(a),0)**5*np.maximum(0,125-y)*.29
        return p
    rim = [(4,-5),(1,2),(0,9),(1,11),(3,11),(4,7),(9,2),(16,0)] if steel else [
            (6,-10),(0,-8),(0,-1),(2,1),(8,1),(11,0)]
    edge = [point(foot+y,d) for y,d in rim]
    form.surface(head.SHELL if steel else head.OIL,edge,wrap=True,
                 wear=np.linspace(-.3,.4,len(edge)))
    sweep('gunmetal' if steel else 'j_trim',edge[3],1.65,6,loop=True,axis=(0,1,0))
    q = [edge[-1],point(124,0)]
    q.extend(point(124+90*np.sin(t),0) for t in np.linspace(.095,1.55,17))
    if style=='haha':
        # Lay the existing woodland cutting pattern out by meridian length,
        # including the vertical nape. A planar projection stretches there.
        meridian = np.cumsum(np.linalg.norm(np.diff(q[::-1],axis=0),axis=2),axis=0)
        radius = np.vstack([np.full(len(a),2.),meridian+2])[::-1]
        radius *= 163/np.maximum(radius[:1],140)
        uv = .5+radius[:,:,None]*np.stack([np.sin(a),np.cos(a)*1.08],axis=1)/512
        form.surface('patch',q,uv,wrap=True)
    else:
        form.surface(head.SHELL,q,wrap=True)
    form.cap(head.SHELL,q[-1],True)
    inner = [edge[0]]+[r*[.925,1,.931]-[0,i*.82,0] for i,r in enumerate(q[1::2])]
    form.surface(head.SEAL,inner,wrap=True,back=True)
    form.cap(head.SEAL,inner[-1],False)
    head.liner()
    if steel:
        # Separate sweatband and suspension rivets below the liner.
        form.surface('skin',[point(y,d) for y,d in ((107,-7),(103,-13),(106,-16),
                     (119,-15),(123,-9))],wrap=True,back=True)
    else:
        head.nape()
    for s in (-1,1):
        for angle in (1.08,2.37):
            with at(head.shell_point(s*angle,111 if angle<2 else 78,0),
                    (0,s*np.degrees(angle),0)):
                head.bolt(0,0,0,4.8)


def thermal():
    # The five turned sensor wells sit on a hinged bridge above the smoked HUD.
    head.face_window('h9')
    for x in (-76,-38,0,38,76):
        with at((x,119,142-.0059*x*x),(0,x*.63,0)):
            cushion('sand',(0,0,-7),(43,36,38),8,4,steps=3)
            with at((0,0,12),(90,0,0)):
                form.turn('j_poly',[(-5,13),(1,15),(5,14),(6,11),(4,10)],28,False)
                form.turn('gunmetal',[(1,10),(4,10),(5,9),(4,8)],28,False)
                form.turn('glass',[(2,8),(4,7),(4.4,2)],28)
    for s in (-1,1):
        sweep('sand',[(s*107,111,21),(s*109,118,56),(s*99,118,93),
                      (s*80,118,116)],9,10)
        with at((s*108,110,25),(0,s*90,0)):
            cyl('j_trim',(0,0,0),16,17,24,(90,0,0))
            head.bolt(0,0,9,7)
        sweep('j_trim',[(s*105,125,24),(s*94,161,21),(s*67,192,19),
                         (s*36,209,19),(0,216,19)],2.7,7)


def enclosed(style):
    head.face_window('h9')
    head.mandible()
    # The visor pivots lock into the cheek guards. Raised crown ribs stop at the trim.
    for s in (-1,1):
        path = [head.shell_point(.32*s,y,1.2) for y in np.linspace(112,201,14)]
        sweep('gunmetal',path,2,7)
    if style=='redline':
        for x in (-.072,.072):
            a = np.linspace(-.036,.036,5)
            slash = [head.shell_point(a+x+(y-133)*.0039,y,1.4)
                     for y in np.linspace(115,154,10)]
            form.surface('red_paint',slash)
        with at((0,-11,143),(76,0,0)):
            form.turn('j_poly',[(-6,22),(4,24),(8,21),(9,17),(7,15)],32,False)
            cyl('j_trim',(0,6,0),16,2)
            for j in range(-2,3):
                hard_box('gunmetal',(0,8,j*5),(25-2*j*j,3,1.8))
    else:
        # Captive crown latch on a broad black gasket. Two recessed cam locks
        # retain the command shell without projecting into the visor's sweep.
        with at((0,157,111),(-23,0,0)):
            cushion(head.SEAL,(0,0,-3),(58,64,14),6,3,steps=3)
            hard_box('gunmetal',(0,0,4),(51,57,7))
            hard_box('j_poly',(0,2,8),(35,43,4))
            for y in (-15,18):
                hard_box('iron',(0,y,11),(43,7,6))
                for x in (-18,18):
                    head.bolt(x,y,14,2.6)
        # Flexible skirt between the ear cups, swept nape and neck seal.
        a = np.linspace(-np.pi,np.pi,65)
        rear = np.clip(-np.cos(a)*2,0,1)
        side = np.abs(np.sin(a))
        top = -29+rear*85+side*(1-rear)*89
        rows = []
        for t,r in [(0,80),(.15,85),(.36,83),(.51,88),(.72,87),(1,94)]:
            rows.append(np.stack([r*np.sin(a),-41+t*(top+41),
                         (r+15)*np.cos(a)],axis=1))
        form.surface('j_pad',rows,wrap=True)
        form.surface(head.SEAL,np.array(rows)*[.94,1,.94],wrap=True,back=True)
        # Insulating rolled sill and inner B03 inspection stamp.
        form.turn('j_pad',[(-54,77),(-50,86),(-37,91),(-23,83),(-27,74),(-50,71),
                          (-54,77)],48,False,(1,1.17))
        hard_box('j_trim',(0,-52,86),(45,5,24))
        stamp('seal',(0,-55,86),41,(90,0,0))
        with at((92,112,76),(0,58,0)):
            cushion('j_poly',(0,0,0),(53,45,28),6,3,steps=2)
            cyl('iron',(0,0,16),16,8,24,(90,0,0))
            cyl('red_paint',(0,0,21),12,4,24,(90,0,0))
            for x in (-20,20):
                head.bolt(x,-15,14)


def helmet(style,strap):
    from jcc_rails import rails
    from jcc_shroud import shroud
    colors = dict(steel='646945',ballistic='676f48',haha='b29e73',
                  redline='373940',overseer='aaa89d')
    with fabric('redline_heavy' if style in ('redline','overseer') else 'militia'):
        stock(head.SHELL,colors[style],.59,.43 if style=='steel' else 0)
        if strap:
            head.chin_webbing()
            if style=='steel':
                for s in (-1,1):
                    jc.strap('j_web',[(s*60,21,-80),(s*66,42,-78),(s*74,72,-75)],
                             17,3,(1,0,s))
            return
        crown(style)
        if style=='steel':
            return
        if style=='redline':
            stock(head.GLASS,'87481e',.135,.35)
        for s in (-1,1):
            rails(s)
        if style=='ballistic':
            shroud(False)
            head.hook_fields('serial')
        elif style=='haha':
            thermal()
        else:
            enclosed(style)

