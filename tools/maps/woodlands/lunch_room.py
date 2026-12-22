"""Cove Diner fit-out. Coordinates in metres in the Woodlands lot frame.
blender --background --factory-startup --python tools/maps/woodlands/lunch_room.py
Run lunch_finishes.py with system Python for the corresponding material sheets.
"""
import sys
from pathlib import Path
from math import exp, sqrt

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
sys.path.insert(0, str(Path(__file__).parent/'fidelity'))
from forms import (X, Y, Z, V, I, SIDES, pi, sin, cos, rx, ry, rz, box, lathe,
                   part, rod, group, bend, sweep, ring, bridge, save)

# Source rectangles on the printed sheet. All artwork is original.
PRESS = {
    'board': (0,0,1536,768), 'clock': (1536,0,512,512),
    'menu': (0,768,512,768), 'receipt': (512,768,512,768),
    'tomato': (1024,768,256,384), 'mustard': (1280,768,256,384),
    'sugar': (1536,768,256,384), 'cream': (1792,768,256,384),
    'home': (1024,1152,512,384), 'away': (1536,1152,512,384),
    'hills': (0,1536,2048,512)
}


def ink(job, u, v):
    x,y,w,h = PRESS[job]
    return ((x+4+u*(w-8))/2048,1-(y+4+(1-v)*(h-8))/2048)


def printwork(job,p,w,h,R=I):
    corners = [(0,0),(1,0),(1,1),(0,1)]
    points = [V(p)+R@V(((u-.5)*w,(v-.5)*h,0)) for u,v in corners]
    part('imprint',points,[(0,1,2,3)],[[ink(job,u,v) for u,v in corners]])


def grid(mat,rows,uv):
    cols = len(rows[0])
    faces = [(j,j+1,j+cols+1,j+cols)
             for j in range(cols*(len(rows)-1)) if j%cols!=cols-1]
    part(mat,sum(rows,[]),faces,[[uv[n] for n in f] for f in faces])


def mug(p,angle=0):
    # A heavy rolled lip and exposed foot, with clearance inside the handle.
    lathe('ivory',p,Y,[(0,.029),(.005,.03),(.008,.034),(.019,.039),(.089,.043),
                    (.095,.045),(.098,.043),(.098,.039),(.016,.034)],24)
    ring('patina',p+Y*.086,Y,.043,.0018,24)
    bend('ivory',[p+ry(angle)@V((x,y,0)) for x,y in [
         (.038,.077),(.078,.082),(.077,.039),(.036,.021)]],.0065,.023,8)


def cushion(back,s):
    """Continuous bent face with a radiused return. Tuck valleys converge into
    the piping on the back. A sliding seat has two shallow compression cups.
    """
    height = .641 if back else .53
    base = V((0,.469,-.802)) if back else V((0,.476,-.405))
    turn = ry(pi if s>0 else 0)
    R = turn @ rx(-.188 if back else -pi/2)
    origin = turn @ base
    def point(x,y):
        # Shaped corners are part of the cover, distinct from the welt around it.
        margin = min(y,height-y)
        radius = .053
        width = .644-radius+sqrt(radius**2-max(0,radius-margin)**2)
        u = x*width/.644
        edge = min(margin,width-abs(u))
        soften = sqrt(.034**2-max(0,.034-edge)**2)-.034
        fold = .0017*sin(106*u+2.4*cos(39*y)+s)*exp(-edge*19)
        if back:
            valley = abs((x+.071)%.142-.071)
            channel = (.012*abs(sin(pi*x/.142))**.62-.007*exp(-(valley/.007)**2))
            channel *= max(0,min(1,(.455-y)*42))*max(0,min(1,(.602-abs(x))*22))
            tuck = .012*exp(-((y-.458)/.009)**2)
            push = .032*sin(y*pi/height)**.53 + channel - tuck
        else:
            dent = exp(-((abs(x)-.306)/.18)**2-((y-.24)/.14)**2)
            push = .008*sin(y*pi/height)-.021*dent-.013*y/height
        return origin + R@V((u,y,push+soften+fold))

    xs = sorted({round(sx*x,5) for sx in SIDES for x in [.644,.641,.636,.624,.609,.583]} |
                {round(.142*i/8,5) for i in range(-32,33)})
    ys = sorted({round(y,5) for y in [0,.003,.008,.017,.029,.043]+
                 [height-k for k in [0,.003,.008,.017,.029,.043]]} |
                {round(.05+i*.02,5) for i in range(1+int((height-.10)/.02))} |
                ({.444,.454,.458,.465,.472} if back else set()))
    rows = [[point(x,y) for x in xs] for y in ys]
    grid('oxblood',rows,[((x+.65)/1.3,(.5 if back else 0)+(.008+y)/1.34)
                         for y in ys for x in xs])
    if back:
        # Thin pressed welt at the joint between the almond crown and the tuck.
        sweep('lunch_welt',[point(x,.455)+R@Z*.005 for x in xs],.0034,6)

    rim = rows[0][:-1]+[r[-1] for r in rows[:-1]]+rows[-1][:0:-1]+[r[0] for r in rows[:0:-1]]
    sweep('lunch_welt',rim,.004,6,True)
    # Boxed bottom / rear gusset lands on the hardwood rail. Use a tight
    # constant thickness return so the piping stays proud at handling distance.
    edge = -.075 if back else -.123
    lower = []
    for p in rim:
        local = R.transposed()@(p-origin)
        local.z = edge
        lower.append(origin+R@local)
    bridge('lunch_side',[lower,rim],False)
    sweep('lunch_welt',lower,.0037,6,True)


def rolled(w,d,r,h):
    return [V((sx*(w/2-r)+cos(a)*r,h,sz*(d/2-r)-sin(a)*r))
            for k,(sx,sz) in enumerate([(1,-1),(-1,-1),(-1,1),(1,1)])
            for a in [(k+j/6)*pi/2 for j in range(7)]]


def pedestal(x,r):
    lathe('turned',(x,0,0),Y,[(0,r-.003),(.009,r),(.018,r),(.03,r-.013),
      (.054,.079),(.067,.067),(.087,.056),(.109,.047),(.582,.047),(.613,.059),
      (.626,.082),(.655,.084),(.68,.132),(.695,.132)],32)
    for y in [.099,.587]:
        ring('iron',(x,y,0),Y,.049,.0036,24)
    for a in range(4):
        p=V((x+cos(a*pi/2)*(r-.028),.031,sin(a*pi/2)*(r-.028)))
        rod('bolt',p-Y*.012,p+Y*.005,.009,6)


def booth():
    group('diner_booth')
    for s in SIDES:
        box('rubber',(0,.086,s*.795),(1.187,.172,.487),.008)
        box('walnut',(0,.233,s*.773),(1.258,.232,.543),.012)
        box('turned',(0,.329,s*.772),(1.283,.043,.571),.008)
        box('ironwood',(0,.699,s*1.018),(1.271,.827,.084),.031,steps=5)
        # Fitted end grain cheeks carry the load from the raked backs.
        for t in SIDES:
            box('oak',(t*.628,.686,s*.956),(.029,.663,.093),.014,rx(.124*s))
            box('walnut',(t*.633,.22,s*.779),(.021,.177,.535),.006)
            for u in SIDES:
                rod('bolt',(t*.637,.224,s*.78+u*.199),(t*.647,.224,s*.78+u*.199),.011,10)
        box('walnut',(0,.688,s*.962),(1.24,.707,.121),.037,rx(.102*s),steps=5)
        cushion(False,s)
        cushion(True,s)
    # Fluted stainless edge and a glued linen-pattern top, with the same
    # corner radii all the way through the edging.
    for x in (-.398,.398):
        pedestal(x,.168)
    bridge('turned',[rolled(1.285+delta,.727+delta,.061+delta*.5,h)
                     for h,delta in [(.694,-.011),(.698,0),(.736,0),(.74,-.005)]])
    for y in [.703,.714,.725,.735]:
        sweep('bolt',rolled(1.286,.728,.061,y),.0024,6,True)
    bridge('linen_top',[rolled(1.279,.721,.058,.74),rolled(1.279,.721,.058,.754),
                        rolled(1.274,.716,.0555,.757)])


def furniture():
    group('stool')
    lathe('turned',(0,0,0),Y,[(0,.166),(.012,.174),(.031,.155),(.044,.103),(.061,.068),
          (.094,.044),(.603,.044),(.635,.077),(.644,.166),(.658,.176),(.707,.177)],32)
    for y in [.662,.675,.688,.701]:
        ring('bolt',(0,y,0),Y,.177,.005,32)
    lathe('lunch_side',(0,0,0),Y,[(.707,.17),(.716,.183),(.745,.184),(.769,.179),(.786,.159),
          (.793,.113),(.79,.031)],36)
    ring('lunch_welt',(0,.723,0),Y,.184,.003,32)
    group('two_top')
    pedestal(0,.244)
    lathe('turned',(0,0,0),Y,[(.695,.387),(.699,.393),(.736,.393),(.74,.389)],48)
    for y in [.708,.722,.734]:
        ring('bolt',(0,y,0),Y,.393,.0028,48)
    lathe('linen_top',(0,0,0),Y,[(.74,.388),(.753,.388),(.757,.384)],48)
    group('cafe_chair')
    for s in SIDES:
        bend('turned',[(s*.201,.024,.191),(s*.167,.401,.141),(s*.17,.401,-.143),
                       (s*.206,.024,-.211)],.0125,.057)
        for z in [-.212,.193]:
            rod('rubber',(s*.205,0,z),(s*.205,.047,z),.016)
        rod('turned',(-.17,.182,.173*s),(.17,.182,.173*s),.011)
    bend('turned',[(-.174,.407,-.155),(-.179,.812,-.246),
                   (.179,.812,-.246),(.174,.407,-.155)],.014,.12)
    box('lunch_side',(0,.454,0),(.423,.083,.412),.031,steps=5)
    box('iron',(0,.412,0),(.389,.028,.368),.011)
    box('lunch_side',(0,.739,-.238),(.434,.198,.064),.028,rx(-.219),steps=5)
    for s in SIDES:
        rod('bolt',(.159*s,.741,-.274),(.159*s,.741,-.255),.009)



def wrap(name,p,r,h,y,R):
    pts = []
    uv = []
    for k in range(2):
        row=[]
        for i in range(13):
            a = (i/12-.5)*1.86
            row.append(p+R@V((sin(a)*r,y+k*h,cos(a)*r)))
            uv.append(ink(name,i/12,k))
        pts.append(row)
    grid('imprint',pts,uv)


def rail():
    # Formed wire cruet stand with bottom tray, trough and a curled lifting bar.
    group('cruet')
    box('turned',(0,.006,0),(.206,.012,.283),.005)
    for s in SIDES:
        for t in SIDES:
            rod('turned',(s*.096,0,t*.134),(s*.096,.057,t*.134),.0045,8)
    for h in [.022,.055]:
        sweep('turned',rolled(.193,.269,.01,h),.004,6,True)
    bend('turned',[(.004,0,-.132),(.004,.17,-.132),(.004,.17,.132),(.004,0,.132)],.0048,.018)
    for s,kind in [(-1,'tomato'),(1,'mustard')]:
        p = V((.048,.012,.066*s))
        lathe('signal' if s<0 else 'ochre',p,Y,[(0,.032),(.005,.037),(.013,.037),
          (.021,.035),(.145,.035),(.151,.037),(.16,.037),(.17,.032),(.18,.021)],24)
        wrap(kind,p,.0356,.086,.038,ry(-1.43+.38*s))
        lathe('ivory',p,Y,[(.179,.022),(.182,.023),(.198,.023),(.201,.013),
                            (.205,.008),(.231,.004),(.233,.003)],18)
        ring('ironwood',p+Y*.201,Y,.011,.0017,16)
    for i,key in enumerate(['ivory','ironwood','ivory']):
        sugar = i==2
        p = V((-.045,.012,-.089+.081*i))
        r = .037 if sugar else .026
        h = .132 if sugar else .077
        lathe(key,p,Y,[(0,r-.003),(.007,r),(.013,r),(.017,r-.002),
                       (h-.021,r-.002),(h-.01,r-.006),(h,r-.006)],14)
        lathe('turned',p,Y,[(h-.005,r-.003),(h,r),(h+.008,r),(h+.021,r-.005),(h+.026,r-.014)],20)
        if sugar:
            wrap('sugar',p,r-.0008,.064,.023,ry(-pi/2))
            rod('iron',p+Y*(h+.025),p+Y*(h+.042)-X*.007,.009,12,.007)
        else:
            for a in range(6):
                q=p+V((cos(a*pi/3)*.008,h+.026,sin(a*pi/3)*.008))
                rod('rubber',q-Y*.001,q+Y*.0007,.0018,6)

    group('napkins')
    # A folded steel dispenser with a recessed slit and a half drawn paper.
    box('turned',(0,.073,0),(.101,.143,.129),.018,steps=5)
    box('rubber',(0,.006,0),(.094,.012,.122),.004)
    for s in SIDES:
        box('iron',(s*.049,.076,0),(.007,.127,.111),.003)
        box('bolt',(s*.053,.077,0),(.004,.12,.103),.002)
        box('rubber',(s*.056,.097,0),(.003,.029,.087),.0012)
        points = [(s*x,y,z) for x,y in [(.057,.091),(.069,.113),(.086,.108),(.094,.096)]
                  for z in [-.037,.037]]
        faces = [(i,i+1,i+3,i+2) for i in [0,2,4]]
        part('linen',points,faces)
        part('linen',points,[f[::-1] for f in faces])


def plate(p):
    lathe('ivory',p,Y,[(0,.073),(.004,.076),(.006,.082),(.013,.098),(.026,.125),
                       (.03,.126),(.033,.123),(.031,.113),(.014,.092),(.011,.076)],32)
    for r,y in [(.117,.032),(.111,.03)]:
        ring('patina',p+Y*y,Y,r,.00135,32)


def flatware(x,z,side):
    R = ry(.1*side if side==1 else pi-.08)
    p = V((x,.0035,z))
    box('linen',p,(.087,.004,.196),.001,R)
    box('linen',p+R@V((-.011,.003,.012)),(.066,.003,.17),.001,R)
    for j in SIDES:
        q=p+R@V((j*.017,.01,.017))
        box('turned',q,(.013,.005,.128),.002,R)
        if j>0:
            box('turned',q+R@V((0,.001,-.084)),(.021,.004,.066),.002,R)
        else:
            box('turned',q+R@V((0,.001,-.057)),(.022,.004,.023),.002,R)
            for n in range(4):
                box('turned',q+R@V(((n-1.5)*.006,.003,-.081)),(.003,.002,.034),.0006,R)


def booklet(x,z,a,y=0):
    p=V((x,y,z))
    R=ry(a)@rx(-pi/2)
    box('rubber',p+Y*.004,(.186,.274,.008),.003,R)
    printwork('menu',p+Y*.0084,.18,.267,R)


def meal():
    group('last_check')
    # The pair at the middle window paid for two coffees and dessert.
    booklet(-.294,.196,-.19)
    plate(V((-.168,0,-.157)))
    flatware(.044,-.151,-1)
    for x,z in [(-.394,-.112),(.049,.193)]:
        p=V((x,0,z))
        mug(p,3.51 if x>0 else 2.98)
        rod('ironwood',p+Y*.025,p+Y*(.066 if x>0 else .041),.036)
    # Dried rim and crumbs concentrated on the used plate.
    p=V((-.168,.011,-.157))
    for i in range(16):
        a=i*3.41
        q=p+V((.063*sin(a)*cos(i),.001,.051*cos(a)))
        lathe('walnut' if i%3 else 'ochre',q,Y,[(0,.003+.001*sin(i)),(.003,.002)],6)
    for arc in (0,3.5):
        sweep('walnut',[V((-.483+.033*sin(a),.0008,.025+.033*cos(a)))
                        for a in [arc+k*.16 for k in range(15)]],.001,5)
    p=V((-.479,.001,-.235))
    R=ry(.17)@rx(-pi/2)
    box('linen',p,(.089,.149,.002),.0007,R)
    printwork('receipt',p+Y*.0013,.087,.147,R)
    rod('ochre',(-.588,.004,-.165),(-.564,.004,-.291),.0038,6)
    rod('rubber',(-.564,.004,-.291),(-.562,.004,-.302),.004,8)
    group('clean_setting')
    for s in SIDES:
        plate(V((s*.062,0,s*.193)))
        flatware(-s*.13,s*.19,s)
    mug(V((-.304,0,.23)))
    booklet(-.459,-.081,pi/2)
    group('closed_menu')
    booklet(.007,-.002,-.24)
    booklet(.02,-.001,-.02,.009)


def kitchen():
    # A service shelf over the counter, waitress side to +X. Retain the
    # adjacent register and coffee machine, and keep the guest edge clear.
    group('pass')
    for s in SIDES:
        x = -.288
        z = .866*s
        rod('turned',(x,0,z),(x,.628,z),.013)
        for y in [0,.474]:
            rod('turned',(x,y,z),(x,y+.012,z),.034)
        rod('iron',(x,.449,z),(x+.14,.597,z),.011)
    box('turned',(-.238,.617,0),(.367,.027,1.931),.006)
    box('turned',(-.06,.653,0),(.02,.083,1.892),.004)
    box('iron',(-.054,.585,0),(.042,.044,1.784),.005)
    for i,z in enumerate([-.661,-.359,-.251,.212,.33,.456]):
        R=ry(pi/2)@rz(.04*sin(i*5))
        p=V((-.051,.502,z))
        box('kraft',p,(.087,.141,.002),.0006,R)
        printwork('receipt',p+X*.0013,.086,.14,R)
    for i,z in enumerate([-.748,-.451,.263,.561]):
        for n in range([3,2,4,5][i]):
            plate(V((-.234,.631+n*.025,z)))
    for z in [-.21,-.08,.057]:
        mug(V((-.226,.631,z)))
    group('dish_drain')
    box('turned',(0,.007,0),(.652,.014,.354),.005)
    for s in SIDES:
        rod('bolt',(-.303,.078,s*.153),(.302,.078,s*.153),.004)
    for k in range(8):
        x=-.253+k*.047
        bend('turned',[(x,.013,-.151),(x,.112,-.151),(x,.031,-.089),
                       (x,.031,.089),(x,.112,.151),(x,.013,.151)],.004,.023,6)
        if 1<k<6:
            p=V((x-.016,.149,.021))
            lathe('ivory',p,X,[(0,.072),(.004,.083),(.021,.114),(.029,.115),(.007,.073)],20)
    for z in [-.078,.085]:
        mug(V((.198,.014,z)))
    group('cook_pot')
    lathe('turned',(0,0,0),Y,[(0,.107),(.008,.119),(.146,.12),(.151,.124),(.154,.12),(.019,.115)],28)
    for s in SIDES:
        bend('iron',[(s*.112,.117,-.045),(s*.158,.118,-.045),
                     (s*.158,.118,.045),(s*.112,.117,.045)],.008,.02)
    group('counter_stock')
    # Stacked saucers, a glazed mug and take-away cartons by the collection point.
    for i in range(4):
        plate(V((0,.025*i,0)))
    mug(V((0,.086,0)))
    for i in range(3):
        p=V((-.249,.088*i,.018))
        box('kraft',p+Y*.042,(.183,.084,.218),.006)
        box('linen',p+Y*.078,(.192,.008,.228),.003)
        box('kraft',p+Y*.086,(.187,.004,.223),.002)



def wall():
    # Trim mounted flush to the back wall. The painted frieze is based on
    # the ridge profile, not mounted photographs of another game or diner.
    group('menu_board')
    box('ironwood',(0,0,.022),(2.049,1.059,.044),.011)
    for s in SIDES:
        box('oak',(0,s*.498,.056),(2.036,.053,.046),.007)
        box('oak',(s*.988,0,.056),(.053,.958,.046),.007)
    printwork('board',(0,0,.045),1.936,.962)
    box('walnut',(0,-.505,.092),(1.87,.025,.113),.002)
    for x in [-.431,-.398,.549]:
        rod('linen',(x,-.485,.112),(x+.055,-.485,.112),.007,8)
    group('wall_clock')
    lathe('oxide',(0,0,0),Z,[(0,.232),(.043,.244),(.052,.241),(.059,.224),(.059,.215),(.04,.214)],44)
    ring('turned',(0,0,.057),Z,.221,.004,44)
    circle=[(cos(i*pi/22),sin(i*pi/22)) for i in range(44)]
    part('imprint',[(x*.215,y*.215,.042) for x,y in circle],[list(range(44))],
         [[ink('clock',.5+x*.5,.5+y*.5) for x,y in circle]])
    for a,length,y in [(1.72,.158,.049),(-.77,.121,.054)]:
        R=rz(-a)
        box('rubber',R@V((0,length*.36,y)),(.012,length,.009),.003,R)
    rod('turned',(0,0,.047),(0,0,.065),.016)
    for key in ['home','away','hills']:
        group(key)
        w,h = (1.936,.484) if key=='hills' else (.59,.443)
        box('walnut',(0,0,.023),(w+.082,h+.083,.046),.005)
        box('kraft',(0,0,.041),(w+.04,h+.041,.015),.002)
        printwork(key,(0,0,.049),w,h)
    group('shade')
    # Scalloped short cafe curtain with the rod and sill still visible.
    rod('brass',(-1.127,.029,0),(1.127,.029,0),.011)
    for s in SIDES:
        rod('brass',(s*1.104,.029,-.147),(s*1.104,.029,.013),.018)
    for i in range(14):
        ring('brass',((i-6.5)*.151,.012,0),X,.024,.003,12)
    ys=[0,-.056,-.064,-.416,-.445,-.453,-.489]
    loops=[]
    for y in ys:
        row=[]
        for i in range(113):
            a=i*pi/4
            x=(i-56)*.01846+.008*sin(a*.3+y*3)
            drop=.012*cos(a)+.015*sin(2*x)+.019*cos(x*4)
            row.append((x,y*(1+drop),.039*sin(a+.27*cos(4*x))+.014*cos(2*x+y*5)))
        loops.append(row)
    for j,tone in enumerate(['linen','oxide','linen','oxide','linen','oxide']):
        faces=[(i,i+113,i+114,i+1) for i in range(112)]
        part(tone,loops[j]+loops[j+1],faces)
        part(tone,loops[j]+loops[j+1],[f[::-1] for f in faces])
    group('housing')
    box('enamel',(0,.042,0),(1.266,.065,.256),.008)
    for s in SIDES:
        box('turned',(0,.015,s*.132),(1.263,.022,.016),.003)
        box('enamel',(s*.624,.009,0),(.019,.069,.271),.004)


if __name__=='__main__':
    booth()
    furniture()
    rail()
    meal()
    kitchen()
    wall()
    save('lunch_room.glb')

