"""FAST high-cut accessory rails. The developed profile wraps the composite shell.

u runs from temple to nape along the shell, v is height, d is stand-off in mm.
The two T tracks meet at the rear elbow. Recesses sit below the outer lips.
"""
import numpy as np

from form import at, cyl, hard_box, pi, stock, surface

NYLON = stock('fast_rail', '68604f', .54)
LIP = stock('fast_lip', '736a55', .49)
WEB = stock('fast_channel', '494336', .63)
SLOT = stock('fast_slot', '17191a', .76)
BOLT = stock('fast_fastener', '303030', .28, .69)


def rails(side):
    from jcc_head import shell_point

    def angle(u):
        return side*(.964 + u/119)

    def wrap(q):
        s, y, d = np.moveaxis(np.asarray(q,dtype=float), -1, 0)
        return shell_point(angle(s),y,d)

    def face(mat,q,flip=False):
        surface(mat,wrap(q),back=flip != (side<0))

    def skin(mat, lower, upper, base, high, bevel=.7):
        # Swept tapered stock. Cap each bevel separately so the flats stay planar.
        a,b = np.asarray(lower,float),np.asarray(upper,float)
        def at_depth(edge,d):
            return np.column_stack((edge,np.full(len(edge),d)))
        v = b-a
        v *= bevel/np.linalg.norm(v,axis=1)[:,None]
        outline = [at_depth(a,base), at_depth(a,high-bevel), at_depth(a+v,high),
                   at_depth(b-v,high), at_depth(b,high-bevel), at_depth(b,base)]
        for q,t in zip(outline,outline[1:]):
            face(mat,[q,t])
        face(mat,[outline[5],outline[0]])
        for i in (0,-1):
            face(mat,[[q[i] for q in outline[:3]],[q[i] for q in outline[:2:-1]]],i==-1)

    # The upper edge follows the crown. The lower edge rises for the ear,
    # rolls over the corner of the cut, then drops down behind the headset.
    lower = [(0,107),(4,105),(12,104),(21,104),(27,106),(35,110),(42,112),
             (50,112),(64,112),(80,112),(93,112),(102,111),(110,108),(115,102),
             (119,92),(123,78),(127,65),(132,53),(137,47),(144,45)]
    upper = [(0,115),(4,124),(12,136),(21,143),(28,147),(35,148),(42,148),
             (50,148),(64,148),(80,148),(93,148),(104,147),(117,143),(129,136),
             (139,125),(149,111),(157,94),(165,76),(166,63),(164,54)]
    skin(WEB,lower,upper,-2,4,1.15)
    skin(NYLON,lower,upper,3.9,6,1.05)

    def channel(start,end,length,slots,teeth):
        start,end = np.array(start),np.array(end)
        direction = (end-start)/np.linalg.norm(end-start)
        up = np.array([-direction[1],direction[0]])
        def p(x,y):
            return start+x*direction+y*up

        def rib(mat,x0,x1,y0,y1,z0,z1,edge=.5):
            n = int(np.ceil((x1-x0)/8))+1
            path = np.linspace(x0,x1,n)
            skin(mat,[p(x,y0) for x in path],[p(x,y1) for x in path],z0,z1,edge)

        # Interrupted outer teeth and a narrow continuous return over both flanks.
        rib(SLOT,0,length,-8,8,5.7,6.4,.22)
        last = 0
        for x in np.linspace(7,length-7,slots):
            rib(NYLON,last,x-1.7,-8,8,6.35,8.9)
            for sign in (-1,1):
                rib(NYLON,x-1.7,x+1.7,sign*6.2-1.8,sign*6.2+1.8,6.35,8.9,.28)
            last = x+1.7
        rib(NYLON,last,length,-8,8,6.35,8.9)
        for sign in (-1,1):
            center = sign*11
            rib(WEB,-1,length+1,center-3.5,center+3.5,5.84,9.4)
            rib(LIP,-1,length+1,center-3.2,center+3.2,9.38,10.35,.41)
            for offset in (-2.9,2.9):
                rib(LIP,-1,length+1,center+offset-.94,center+offset+.94,10.2,13.1)
            for i in range(teeth+1):
                x = length*i/teeth
                rib(LIP,x-1.25,x+1.25,center-2.2,center+2.2,10.2,13.05,.28)
                if i<teeth:
                    rib(WEB if i%2 else SLOT,x+1.24,x+length/teeth-1.24,
                        center-2.06,center+2.06,10.28,10.59,.12)

    channel((26,130),(99,130),73,5,10)
    channel((131,109),(149,57),54,4,7)
    # The relief at the change of direction carries an exposed angled stop.
    skin(WEB,[(99,118),(109,117),(117,112),(121,107)],
         [(102,142),(114,137),(124,131),(135,120)],5.8,7.85)
    skin(LIP,[(99,140),(109,139),(123,132),(134,122),(144,109)],
         [(99,146),(111,144),(125,138),(139,126),(149,112)],5.75,11.3)
    skin(NYLON,[(100,112),(109,110),(116,104),(118,99)],
         [(100,116),(110,115),(119,109),(123,101)],5.8,10)
    skin('j_metal',[(108,119),(121,110)],[(111,123),(124,114)],7.8,9)
    # Recessed seats with flanged, slotted fasteners on the two ends.
    for u,y,d in [(13,117,6.3),(151,76,13.3)]:
        with at(shell_point(angle(u),y,d),(0,angle(u)*180/pi,0)):
            cyl(WEB,(0,0,.3),9.6,1.55,18,(90,0,0))
            cyl('j_metal',(0,0,1.1),7.42,1.8,20,(90,0,0))
            cyl(BOLT,(0,0,2.35),6.79,2.65,20,(90,0,0))
            hard_box(SLOT,(0,0,3.74),(10.8,1.66,.36),angles=(0,0,32*side))
            hard_box('iron',(0,.41,3.84),(8.5,.28,.2),angles=(0,0,32*side))
