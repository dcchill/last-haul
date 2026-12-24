"""Foil and cloth sachets, rolled tin, reusable flasks and sealed supplies."""
from form import *
import press as art

def sachet(key):
    w,h,t,base,heading,name,sub,color={
        'med_bandage':(156,92,32,'ivory','MEDTAC   /   FIELD CARE','PRESSURE','BANDAGE',art.RED),
        'food_ration':(159,211,50,'nylon','PROVISIONS','FIELD','RATION','#52573d'),
        'maint_desiccant':(91,61,15,'linen','DRY STORAGE','DESICCANT','',art.BLUE),
        'maint_warmer':(150,111,31,'rescue','INSULATED','WARMER','POUCH','#b9602a'),
        'mat_cement':(319,492,126,'kraft','WORKS    /    DRY MIX','CEMENT','SAND BLEND','#864c2f')
    }[key]
    art.tag(key,heading,name,sub,color,art.KRAFT if base=='kraft' else art.CREAM)
    # A press-sealed margin with varying crease tension around a gently packed centre.
    u,v=np.meshgrid(np.linspace(-1,1,35),np.linspace(-1,1,29))
    width=np.clip((1-abs(u))*5,0,1)
    height=np.clip((1-abs(v))*5,0,1)
    envelope=width*height
    fold=.024*t*np.sin(28*u+3*v)*np.cos(v*10)*(.9-.7*envelope)
    roll=t*.46*envelope*(1-.14*u*u-.12*v*v)
    x=u*w*.5*(1-.028*np.cos(v*5))
    y=v*h*.5+.011*h*np.sin(5*u+1)
    for side in [-1,1]:
        z=fold+side*(.7+roll+.15*np.cos(u*96))
        pts=np.stack([x,y,z],axis=-1)
        surface(base,pts,back=side<0)
        if side>0:
            a,b=(9,20) if h>w else (5,24)
            patch=pts[a:b,5:-5]+[0,0,.32]
            surface('patch' if base=='linen' else 'print',patch,uv_grid(patch.shape[1],len(patch)))
        else:
            spine=pts[:,16:19]-[0,0,.65]
            surface(base,spine,back=True)
    for edge in [pts[0],pts[-1],pts[:,0],pts[:,-1]]:
        sweep(base,edge+[0,0,.75],1.1,6)

def ribbed(x,y,z,r,h,body,n=30):
    with at((x,y,z)):
        cyl(body,(0,0,0),r,h,44)
        for i in range(n):
            a=i*tau/n
            cyl(body,(r*sin(a),0,r*cos(a)),min(1,r*.04),h*.74,5,edge=0)

def bottle(key):
    flask=key=='drink_thermos'
    chem=key.startswith('maint_lube')
    water=key=='drink_water'
    ink='blue' if water else 'red'
    if flask:
        turn('steel',[(0,32),(3,36),(17,36),(18,35),(182,35),(193,31),(196,26)],52)
        cyl('pine',(0,110,0),35.4,144,52)
        cyl('rubber',(0,8,0),36.5,15,52)
        cyl('rubber',(0,197,0),31,12)
        turn('steel',[(200,33),(203,34),(244,34),(249,32),(250,28)],48)
        ring('iron',(0,204,0),34,.9)
        sweep('graphite',[(29,168,0),(48,162,0),(55,150,0),(55,73,0),(47,61,0),(30,56,0)],7,12,1.45,[0,0,1])
        art.tag(key,'PROVISIONS','BROTH','INSULATED',art.SEA)
        wrap(35.9,98,138)
    elif chem:
        cold=key.endswith('cold')
        turn('blue' if cold else 'gold',[(0,23),(2,25),(89,25),(94,23),(99,14),(101,10)],36,shape=(1,.76))
        ribbed(0,105,0,12,14,'charcoal',18)
        turn('ivory' if cold else 'red',[(112,8),(119,8),(148,3),(150,2)],28)
        art.tag(key,'NORTHLINE','ARCTIC' if cold else 'GUN OIL','LUBE' if cold else '',art.BLUE if cold else art.RED)
        wrap(25.4,22,78,1.45,.76)
    else:
        body=stock('bottle','90b6be' if water else 'e2902f',.18,.1)
        r=33 if water else 37
        h=201 if water else 176
        profile=[(0,r-7),(2,r-3),(8,r),(11,r),(14,r-1)]
        for y in [18,27,36,127,136,145]:
            profile.extend([(y,r),(y+2,r-1.7),(y+4,r)])
        profile.extend([(154,r),(h*.82,r*.96),(h*.88,r*.8),(h*.93,16),(h,13)])
        if not water:
            profile=profile[:-5]+[(151,r*.95),(157,30),(166,19),(171,17),(h,17)]
        turn(body,profile,52)
        for i in range(5):
            bead(body,(sin(tau*i/5)*18,5,cos(tau*i/5)*18),(13,6,13),12)
        radius=15 if water else 19
        cyl(ink,(0,h-1,0),radius,4)
        ring('ivory',(0,h+1,0),radius,.8)
        ribbed(0,h+9,0,radius,14,ink)
        p=art.Plate(key,art.CREAM,1024,354)
        color=art.BLUE if water else '#aa461a'
        p.band(0,19,color)
        p.band(332,22,color)
        for x in [0,512]:
            art.ridge(p,x+94,45,345,101,color)
            p.text(x+12,152,479,97,'SPRING' if water else 'ION',color)
            p.text(x+12,266,478,47,'WATER' if water else 'ELECTROLYTE MIX',art.INK,True)
        p.image=art.Image.fromarray(np.roll(np.asarray(p.image),256,axis=1))
        p.write()
        turn('film',[(44,r+.4),(122,r+.4)],56,False,print_uv=(0,0,1,1))

def wrap(r,y0,y1,arc=1.25,depth=1):
    a=np.linspace(-arc,arc,33)
    points=radial(a,r,np.array([[y0],[y1]]))*[1,1,depth]
    surface('print',points,uv_grid(33,2))

def field_specimen(key):
    # Long field vial, squat tissue jar, and an insulated steel return canister.
    # Keep an uninterrupted cylindrical seat for the adhesive label.
    r,h,shell,lid,ink,title,sub={
        'bio_wildlife':(16,62,'glass','ivory',art.SEA,'TISSUE','FIELD SURVEY'),
        'bio_wildlife_advanced':(29,60,'glass','signal',art.RED,'TISSUE','LAB RETURN'),
        'bio_wildlife_apex':(32,86,'steel','navy',art.BLUE,'WOLF','WHITEOUT')
    }[key]
    turn(shell,[(0,r-3),(.6,r-1.4),(2,r-.35),(4,r),(h-9,r),
                (h-6,r-.4),(h-4,r-1.5),(h-3,r-3),(h,r-3)],48)
    ring('rubber',(0,h-2,0),r-2,1.2)
    ribbed(0,h+6,0,r+1,14,lid,36)
    cyl('ivory',(0,h+13,0),r-3,.5,40)
    ring(lid,(0,h+13,0),r-2,.6)
    if shell=='steel':
        cyl('rubber',(0,6,0),r+1,12,48)
        for y in [14, h-10]:
            ring('steel',(0,y,0),r,1.1)
    else:
        ring('ivory',(0,5,0),r,.8)
    art.tag(key,'WILDLIFE',title,sub,ink)
    with at(angles=(0,16,0)):
        wrap(r+.28,h*.48-r*.58,h*.48+r*.58,1.16)
    for i in range(5):
        arc=(4 if i%2 else 7)/r
        y=h*.35+i*4
        surface('ivory',radial(np.linspace(pi-arc,pi+arc,12),r+.16,np.array([[y],[y+.7]])))

def sterile(key,d):
    if key in ['treat_catalyst','treat_suppressant']:
        special=key=='treat_catalyst'
        with at(angles=(0,0,90)):
            turn('steel' if special else 'ivory',[(-87,7),(-81,12),(-70,13),(28,13),(31,11),(52,11),(55,8),(66,7)],36)
            ribbed(0,-73,0,14,19,'red' if special else 'yellow',16)
            cyl('cyan' if special else 'blue',(0,40,0),11.6,20)
            cyl('ink',(0,51,0),12,4)
            turn('putty',[(53,10),(66,9),(77,5),(79,3)],28)
            a=np.linspace(-1.14,1.14,22)
            coords=radial(a,13.3,np.array([[-59],[25]]))
            surface('print',coords,uv_grid(22,2,(1,0,0,1))[:,:,::-1])
        art.tag(key,'MEDTAC','HX-2' if special else 'VIREX','CATALYST' if special else 'SUPPRESSANT',art.RED if special else art.BLUE)
    elif key=='treat_stabilizer':
        cushion('ivory',(0,22,0),(127,44,89),10,5)
        cushion('cyan',(0,35,0),(129,5,91),10)
        for i in [-1,1]:
            x=38*i
            cushion('ink',(x,46,0),(33,6,74),8)
            for z in [-19,19]:
                cyl('steel',(x,52,z),11,11,24)
                cyl('red',(x,59,z),9,4,24)
                cyl('ivory',(x,61,z),5,1,20)
            cushion('iron',(x,25,46),(15,23,6),2)
        art.tag(key,'MEDTAC','STABILIZER','',art.RED)
        label((0,17,45),60,29)
    elif key=='bio_plate':
        stock('keratin','67473b',.66,0,3)
        for i in range(6):
            with at((6*sin(i),12+i*6,35*i-90),(0,8*sin(i),0)):
                theta=np.linspace(-1.5,1.5,24)
                profile=np.array([[-16],[0],[18],[34]])
                q=np.stack(np.broadcast_arrays(93*np.cos(i*.13)*np.sin(theta),30*np.cos(theta)-.009*profile**2,profile+10*np.cos(3*theta+i)),axis=-1)
                surface('keratin',q,back=True)
                surface('skin',q-[0,10,0])
                sweep('skin',q[0]-[0,5,0],5,7)
                sweep('skin',q[-1]-[0,5,0],5,7)
                for edge in [q[:,0],q[:,-1]]:
                    sweep('skin',edge-[0,5,0],5,7)
    else:
        serum=key=='treat_serum'
        gland=key=='bio_gland'
        with at(scale=.54 if serum else (1 if gland else .87)):
            turn('glass',[(0,33),(4,37),(101,37),(108,34),(111,31),(123,31)],48)
            ring('steel',(0,6,0),37,1.6)
            cyl('cyan' if serum else 'plum',(0,19,0),37.25,16,48)
            ribbed(0,122,0,39,23,'ivory' if serum else 'iron')
            ring('red' if gland else 'gold',(0,109,0),36,2)
            art.tag(key,'MEDTAC' if serum else 'SPECIMEN','EX-7' if serum else d['name'].split()[0].upper(),
                'SERUM' if serum else ('AUDITORY GLAND' if gland else 'ADRENAL SAC'),art.SEA if serum else art.RED)
            wrap(37.55,38,90)
            for i in range(6):
                cushion('ivory',(0,34+10*i,-37),(10 if i%2 else 17,1,1),.4,steps=1)
