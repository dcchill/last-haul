"""Build all or a space-separated selection of keys, then run pack.gd and import."""
import sys
from form import *
import press as art
import publishing
import provisions
import electrics
import gear
import stores
import workshop

def zipline(x,y,z,w):
    cushion('rubber',(x,y,z),(w,7,3),1)
    for i in range(int(w/3)-1):
        cushion('cast',(x-w/2+3+i*3,y+(-1)**i*.5,z+1.2),(1.7,3.3,1.2),.5,steps=1)
    with at((x+w*.31,y,z+3),(0,0,15)):
        cushion('gunmetal',(0,0,0),(8,10,4),1)
        ring('steel',(0,-6,2),3,.8,(90,0,0),1.8,18)
        sweep('web',[(-2,-9,2),(-3,-30,3),(0,-33,4),(3,-30,4),(2,-9,2)],1.4)

def buckle(x,y,z,w=24):
    cushion('rubber',(x,y,z),(w+5,w*.91,6),2)
    cushion('charcoal',(x,y-1,z+2),(w+2,w*.48,5),2)
    for s in [-1,1]:
        cushion('graphite',(x+s*(w/2-1),y,z+3),(4,9,4),1)
        for i in range(2):
            sweep('thread',[(x+s*(w/2-2),y+16+i*4,z-1),(x,y+16+i*4,z-1)],.43,5)

def pack(key):
    w,h,d,body,trim={
        'med_kit':(211,120,81,'olive','web'),'bag_hiker':(284,453,168,'denim','petrol'),
        'bag_sling':(216,315,121,'charcoal_f','black'),'bag_frame':(322,554,204,'sand','olive')
    }[key]
    medic=key=='med_kit'
    x=w/2
    z=d/2
    # Bound gusset, raised front pocket and reinforced base.
    cushion(body,(0,h*.5,0),(w,h,d),d*.36,15 if medic else 34,soft=2.4 if medic else 6,taper=-.032)
    # Storm flap, main opening and a piping bead around each side of the zipper.
    for shift,mat,width in [(0,'black',4),(-5,trim,2),(5,trim,2)]:
        a=x*.97
        sweep(mat,[(-x,h*.17,shift),(-x,h*.6,shift),(-a,h*.87,shift),(-a+5,h*.94,shift),
                   (-a+13,h*.98,shift),(-a+30,h,shift),(a-30,h,shift),
                   (a-13,h*.98,shift),(a-5,h*.94,shift),(a,h*.87,shift),(x,h*.6,shift),(x,h*.17,shift)],width)
    cushion(trim,(0,h*.09,0),(w*1.045,h*.18,d*1.09),d*.33,9,soft=1)
    for f in [.31,.68]:
        cushion(trim,(0,h*f,-z),(w*.67,22,6),3)
    for i in [-1,1]:
        a=i*(x-32)
        cushion(trim,(a,h*.48,-z-4),(26,h*.82,9),4,soft=.6)
        cushion('web',(a,h*.58,-z-10),(18,h*.51,6),2)
        buckle(a,h*.42,-z-12,18)
        if not medic:
            cushion(trim,(i*x,h*.3,0),(41,144,d*.72),19,9,soft=2)
            cushion('web',(i*x,h*.44,0),(43,15,d*.74),20,4)
            sweep(trim,[(a,h*.86,-z+10),(a,h*.81,-z-52),(a*.9,h*.55,-z-58),(a,h*.14,-z)],10,10,1.55,[1,0,0])
            if key=='bag_frame':
                sweep('iron',[(a,0,-z-12),(a,h+24,-z-12),(a,h+24,-z+32),(a,h*.92,-z+32)],8)
    sweep('web',[(-45,h-5,0),(-41,h+11,1),(-31,h+19,2),(30,h+20,2),(41,h+12,2),(45,h-6,0)],3.7,12,2.6,[0,0,1])
    ph=h*(.76 if medic else .51)
    y=ph*.5+9
    extra=18 if medic else 44
    cushion(trim,(0,y,z+extra*.42),(w*.84,ph,extra+5),extra*.43,7,soft=2.1)
    front=z+extra
    for side in [-1,1]:
        a=w*.38*side
        sweep('nylon' if medic else 'web',[(a*.73,y-ph*.49,front-1),(a*.96,y-ph*.47,front-1),
            (a,y-ph*.39,front-1),(a*1.01,y,front-1),(a,y+ph*.42,front-1),
            (a*.94,y+ph*.46,front-1),(0,y+ph*.46,front-1)],1.6 if medic else 2.8)
    zipline(0,y+ph*.33,front,w*.68)
    if medic:
        for i in [-1,1]:
            cushion('skin',(i*70,52,front),(16,60,4),2)
            for j in range(5):
                sweep('sand',[(i*70-6,32+10*j,front+2),(i*70+6,32+10*j,front+2)],.65,6)
        cushion('black',(0,46,front+1),(110,54,3),1)
        label((0,46,front+3),104,48,mat='patch')
        p=art.Plate(key,'#902c20')
        p.d.rectangle((27,110,166,155),art.CREAM)
        p.d.rectangle((75,63,118,204),art.CREAM)
        p.text(183,48,306,57,'TRAUMA',art.CREAM)
        p.text(185,132,301,51,'FIELD KIT',art.CREAM,True)
        p.d.rectangle((9,9,503,247),outline='#e3ba8e',width=4)
        p.write()
    else:
        for i in [-1,1]:
            a=i*w*.26
            cushion('web',(a,y-17,front),(22,ph*.67,5),2)
            buckle(a,y+ph*.07,front+4,22)
            for j in range(3):
                cushion(body,(a,y-47+17*j,front+3),(25,10,4),1.7)
        cushion(body,(0,h*.836,z*.8),(w*.95,h*.31,d*.59),d*.24,18,soft=3,taper=-.045)
        for side in [-1,1]:
            for j in [0,1]:
                y0=h*(.29+j*.29)
                sweep('web',[(side*(x-27),y0,-z*.77),(side*(x+15-j*14),y0,-z*.62),
                    (side*(x+23-j*21),y0,-z*.33),(side*(x+23-j*21),y0,z*.32),
                    (side*(x+16-j*15),y0,z*.63),(side*(x-28),y0+21,z+14),
                    (side*(w*.34),y0+22,z+11)],3,10,3.5,[0,1,0])
        cushion('web',(0,h*.11,front),(w*.72,23,6),2)
        zipline(0,h*.89,z*1.4,w*.65)
        p=art.Plate(key,art.INK)
        art.ridge(p,135,19,267,108,art.GOLD)
        p.text(26,140,459,78,{'bag_hiker':'RIDGELINE','bag_frame':'HAULER','bag_sling':'TRANSIT'}[key],art.CREAM)
        p.write()
        cushion('web',(0,h*.792,z*1.397),(94,45,7),3)
        label((0,h*.792,z*1.397+3.7),90,42,mat='patch')
        sweep('rubber',[(-w*.31,y-ph*.33,front),(0,y+.13*ph,front+5),(w*.31,y-.33*ph,front)],2)
        for i in [-1,1]:
            cushion('web',(i*w*.34,h*.61,z+7),(25,95,15),6)
            buckle(i*w*.34,h*.63,z+17)

def tin(key):
    paint=key=='mat_paint'
    with at(scale=1.53 if paint else 1):
        turn('steel',[(0,40),(1,42),(3,42),(4,40.5),(8,40.5),(10,41),(98,41),(100,40),(105,40),(106,42),(108,42),(109,40),(109,39),(105,38)],56)
        for y in (1.6,107.5):
            ring('tin',(0,y,0),41,1.55,n=56)
        for r in (35,32,22):
            ring('tin',(0,105,0),r,.75,n=48)
        turn('print',[(7,41.25),(101,41.25)],64,False,print_uv=(0,0,1,1))
        if paint:
            art.tag(key,'MILLWORK','ENAMEL','INDUSTRIAL',art.BLUE)
            for i in [-1,1]:
                cyl('steel',(i*42,84,0),5,5,18,(0,0,90))
            sweep('iron',[(45*cos(t),84-45*sin(t),42*sin(t)) for t in np.linspace(0,pi,40)],1.4)
        else:
            ring('iron',(0,105.6,2),28,.65,n=48)
            ring('tin',(0,107,-7),7,1.85,ratio=1.65)
            cyl('steel',(0,106,7),4,3)
            cushion('tin',(0,106.5,9),(13,2,13),4)
            art.can(key)

def carton(key,d):
    w,h,depth=(126,62,82)
    cushion('kraft',(0,h/2,0),(w,h,depth),1.9,.9)
    for side in [-1,1]:
        with at(angles=(0,90*side,0)):
            cushion('kraft',(0,h*.69,w/2),(depth-2,h*.61,1.5),.65)
            cushion('skin',(0,h*.4,w/2+.45),(depth-5,1,1.1),.3)
            cushion('paper',(0,h*.39,w/2+1),(19,42,1),.4)
    art.ammo(key,d)
    label((0,h+.2,0),122,78,angles=(-90,0,0))
    for i in [0,180]:
        label((0,h/2,(depth/2+.2)*(1 if i==0 else -1)),123,58,angles=(0,i,0))
    # Existing stack accent, purely external game geometry.
    with at((0,6,61),(-90,0,0)):
        for i in [-1,1]:
            cyl('brass',(i*11,0,0),6,30,24)
            cyl('copper',(i*11,16,0),5.3,5,24)

def radio(key):
    secure=key=='elec_radio_encrypted'
    casing='pine' if secure else 'graphite'
    cushion('rubber',(0,64,0),(62,128,41),9,5)
    cushion(casing,(0,65,6),(60,118,36),8,4)
    cushion('ink',(0,65,-21),(47,105,12),6)
    cushion('charcoal',(0,75,-29),(19,73,6),3,angles=(-5,0,0))
    for i in [-1,1]:
        for j in range(5):
            cushion('charcoal',(i*30,22+6*j,0),(5,3,25),2)
        cyl('steel',(i*19,16,-27),2.5,1,14,(90,0,0))
    cushion('rubber',(-31,91,0),(6,35,21),3)
    cushion('signal',(-34,95,0),(3,23,15),1)
    cushion('ink',(0,86,24),(52,31,5),2)
    p=art.Plate(key,'#c6c39c')
    p.text(34,27,437,108,'SECURE' if secure else 'VHF')
    for j in range(10):
        p.d.rectangle((42+j*44,176,73+j*44,211),art.INK)
    p.write()
    label((0,86,26.65),45,22,mat='film')
    for j in range(8):
        cushion('ink',(0,17+j*5,24),(43-abs(j-4)*2,2.8,2.5),1.2)
    for i in range(3):
        cushion('gold' if i==1 else 'rubber',((i-1)*16,61,25),(13,8,6),2)
    for x in [-19,3,20]:
        cyl('ink',(x,129,0),8,9)
        if x<0:
            with at((x,132,0)):
                turn('rubber',[(0,7),(16,6),(25,3.6),(91 if secure else 117,2.3)],20)
        else:
            cyl('rubber',(x,138,0),7,13)
            for j in range(12):
                cyl('charcoal',(x+7*sin(j*tau/12),138,7*cos(j*tau/12)),.72,10,6,edge=0)
            cushion('putty',(x,144.6,3),(1.8,.6,6),.6)
    if secure:
        cushion('pine',(0,110,24),(37,12,3),1)
        for x in [-9,0,9]:
            cyl('brass',(x,110,26),2,2,12,(90,0,0))

def card(key):
    title,band,accent={
        'wo_security':('DUTY','SECURITY',art.RED),
        'wo_technical':('PLANT','TECHNICIAN',art.SEA),
        'wo_research':('LABS','RESEARCH',art.BLUE),
        'wo_employee':('STAFF','RESIDENT','#91612e'),
        'key_eidolon_security':('SECURITY','OPERATIONS',art.RED),
        'key_eidolon_proto':('R & D','PROTOTYPE',art.SEA),
    }[key]
    art.credential(key,'BOREALIS' if key.startswith('wo') else 'HQ',title,band,accent)
    cushion('ivory',(0,1,0),(86,1.35,54),3,.23)
    label((0,1.94,0),84,52,angles=(-90,0,0),mat='print')
    cushion('ink',(0,.25,14),(85,.2,11),.6,.08)
    if key.startswith('wo'):
        cushion('gunmetal',(-44,1,0),(9,4,20),1)
        ring('steel',(-52,1,0),8,1)
        cushion('rubber',(-44,3,0),(4,1,14),.45)

def build(key,d):
    if key.startswith(('armor_jcc_', 'rig_jcc_')) or key in ('jcc_a3', 'jcc_s2'):
        import jcc_carriers
        return jcc_carriers.build, (key,)
    if key.startswith('bag_jcc_'):
        import jcc_packs
        return jcc_packs.build, (key,)
    if key.startswith('helmet_jcc_') or key in ('jcc_r4','jcc_g2','jcc_gpn14'):
        import jcc_head
        return jcc_head.build, (key,)
    if key.startswith(('jcc_', 'med_jcc_')):
        import jcc_tools
        return jcc_tools.build, (key,)
    if key.startswith('salvage_'):
        import salvage
        return salvage.build, (key, d['name'])
    # These two fitted models use generated shells. Other imports own their UVs.
    if key in ('helmet_steel','helmet_ballistic'):
        return gear.helmet, (key,)
    elif d.get('model') or key in ('helmet_overseer','helmet_haha') or d['category'] in ('weapon','part'):
        return None, ()
    elif d['category']=='book':
        return publishing.book, (key,d,)
    elif key=='val_centrifuge':
        return workshop.centrifuge, ()
    elif key in ('fuel_diesel','fuel_gasoline'):
        return workshop.jerry, (key,)
    elif key in ('veh_engine','veh_transmission'):
        return workshop.engine, (key,)
    elif key in ('veh_brakes','veh_tire'):
        return workshop.wheel, (key,)
    elif key in ('veh_radiator','veh_suspension','veh_window','veh_headlight','veh_fuel_tank','veh_door'):
        return workshop.vehicle, (key,)
    elif key=='maint_clean' or key.startswith('tool_'):
        return workshop.tools, (key,)
    elif key in ('armor_soft','armor_plate','rig_chest'):
        return gear.carrier, (key,buckle,)
    elif key in ('cloth_gloves','cloth_beanie','cloth_sunhat'):
        return gear.soft, (key,)
    elif key.startswith('cloth_'):
        return gear.garment, (key,zipline,)
    elif key.startswith('eframe_'):
        return gear.brace, (key,)
    elif key.startswith('case_') or key in ('mat_hardware','val_antibiotics','bio_samples'):
        return stores.case, (key,)
    elif key in ('val_watch','val_collector_id','veh_key','key_collector_armory','key_eidolon_cache','wo_executive','overseer_key'):
        return stores.keys, (key,)
    elif key in ('mat_fabric','mat_scrap_metal','mat_lumber','mat_panel'):
        return stores.material, (key,)
    elif key in ('wo_pass','wo_ledger','overseer_orders','bp_radio_set'):
        return publishing.documents, (key,)
    elif key in ('food_ration','med_bandage','maint_warmer','maint_desiccant','mat_cement'):
        return provisions.sachet, (key,)
    elif key.startswith(('drink_','maint_lube')):
        return provisions.bottle, (key,)
    elif key.startswith('treat_') or key in ('bio_adrenal','bio_gland','bio_plate'):
        return provisions.sterile, (key,d,)
    elif key.startswith('fot_') or key in ('val_shard','elec_board','maint_optic_service','wo_memory'):
        return electrics.board, (key,)
    elif key in ('elec_scanner','elec_drive','eq_damaged_terminal','wo_probe'):
        return electrics.device, (key,)
    elif key in ('ind_cell','veh_battery'):
        return electrics.cell, (key,)
    elif key in ('ind_wire','ind_gears','ind_fuse','maint_battery'):
        return electrics.industrial, (key,)
    elif key in ('med_kit','bag_frame','bag_sling','bag_hiker'):
        return pack, (key,)
    elif key in ('food_canned','mat_paint'):
        return tin, (key,)
    elif d['category']=='ammo':
        return carton, (key,d,)
    elif key in ('elec_radio','elec_radio_encrypted'):
        return radio, (key,)
    elif key in ('wo_security','wo_research','wo_employee','wo_technical','key_eidolon_security','key_eidolon_proto'):
        return card, (key,)
    else:
        raise ValueError(f'{key} needs a studio builder or an imported model. Register its material route before baking.')

if __name__=='__main__':
    rows=json.loads(Path('.tmp/loot_audit/inventory.json').read_text(encoding='utf8'))
    art.grain()
    output={}
    selection = sys.argv[1:] or rows
    issue = [k for k in selection if k.startswith(('jcc_', 'helmet_jcc_', 'armor_jcc_', 'bag_jcc_', 'rig_jcc_', 'med_jcc_'))]
    if issue:
        import jcc_common
        jcc_common.artwork()
    if any(k.startswith('bag_jcc_') or k=='jcc_h2' for k in issue):
        import jcc_packs
        start()
        jcc_packs.harness()
        output['jcc_harness']=jcc_common.finish('jcc_harness')
    for key in selection:
        start()
        make,args=build(key,rows[key])
        if make:
            make(*args)
            output[key]=jcc_common.finish(key) if key in issue else finish(key)
            if key.startswith(('armor_jcc_', 'rig_jcc_')):
                # Combined outfit removes the magazine panel and the rig's H-harness.
                start()
                make(key, bare=True)
                output[key+'_bare']=jcc_common.finish(key+'_bare')
    (STAGE/'jobs.json').write_text(json.dumps(output,indent=2))
    library=STAGE/'library.json'
    if sys.argv[1:] and library.exists():
        previous=json.loads(library.read_text())
        previous.update(output)
        library.write_text(json.dumps(previous,indent=2))
    elif not sys.argv[1:]:
        library.write_text(json.dumps(output,indent=2))
    print(len(output),'items;',sum(r['triangles'] for r in output.values()),'triangles')
