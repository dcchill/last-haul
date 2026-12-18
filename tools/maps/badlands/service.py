"""Service and industrial tenants outside Ellis. All positions in floor metres."""


def fit(role, style, u, v, place, against, fit, variant):
    def desk(x, z):
        if place('office_desk', x, z):
            place('chair', x+.03, z+1.04, 169 if variant % 2 else 182)
            place('filing_cabinet', x+1.42, z)
            place('tool_box', x-1.49, z+.03, 7)

    def foreman(x, z):
        # Two glazed panels screen a pass-through office. The short return
        # shields the clerk. There is no door across a forklift route.
        for dx in (-1.2, 1.2):
            place('kit_inst_partition_glazed_240_h334', x+dx, z-1.08, clearance=-.001)
        place('kit_inst_partition_glazed_240_h334', x+2.48, z+.12, 90, clearance=-.001)
        desk(x, z)

    if style == 'depot':
        foreman(u-4.53, v*.55)
        against('steel_locker', 1, v*.55)
        against('water_cooler', 1, v*.55+1.15)
        place('luggage_cart', u-9.3, v*.56, -12)
        for s in (-1, 1):
            for n in range(int((u-3)/3.15)):
                x = s*(4.52+3.15*n)
                place('pallet_stack' if (n+variant)%3==0 else 'boxes', x, v-1.2, 0)
                place('boxes' if n%2 else 'pallet', x, v*.39, 90)
            for j in range(int(v/4.25)):
                against('metal_shelving', s, -.83*v+3.5*j)
        for k in range(3):
            for j in range(2):
                x = -u + 2.7 + 3*k
                z = v*.46 + 3.64*j
                if variant==1:
                    place('plastic_chemical_barrel', x, z)
                    place('compressor_unit', x+1.24, z, 90)
                elif variant==2:
                    place('luggage_cart' if k==2 else 'metal_shelving', x, z, 90)
                    place('pallet_stack', x+1.28, z)
                else:
                    place('rack_pallet', x, z, 90)
        place('forklift', 7, v*.29, 13+5*variant)
        place('work_light_tripod', 4.2, v*.3, 35)
        place('tool_trolley', -u*.55+2.75, 1.83, -10)
        place('industrial_workbench', -u+1.4, v*.36, 90)
    elif style in ('power', 'plant'):
        if u>12 and v>8:
            foreman(u-5.1, v*.48)
        else:
            desk(u*.56, -.5)
        for s in (-1, 1):
            for n in range(max(1, int((u-2)/3.45))):
                x=s*(3.41+3.45*n)
                place('switchgear_cab', x, -v+.56)
                if v>10:
                    equipment = {'Filter hall':'water_pump','Pumps':'water_filtration',
                                 'Crusher':'conveyor_section','Kiln':'compressor_unit',
                                 'Substation':'battery_bank','Exhaust':'generator'}
                    place(equipment.get(role,'generator' if style=='power' else 'pressure_vessel'),
                          x, v*.09, 0 if s>0 else 180)
                    if v>21:
                        place('water_filtration' if role=='Filter hall' else 'conveyor_section',x,v*.36)
            place('chair', s*3.1, v*.61-1.22, s*6)
            place('tool_chest', s*5.2, v*.67, 180)
            against('steel_locker', s, v*.76)
            against('metal_shelving', s, -v*.26)
        place('work_light_tripod', -3.7, -v*.22, -21)
        place('tool_trolley', -5.3, -v*.22, 8)
        place('loose_hose_with_fittings', -5.5, -v*.22+1.3, 19)
    elif style in ('motor', 'work', 'armory'):
        foreman(u-4.98, v*.53)
        for side in (-1, 1):
            for k in range(max(1, int((u-3)/4.4))):
                x = side*(3.55+4.4*k)
                place('industrial_lathe' if style!='motor' else 'vehicle_chassis',x,-v*.48)
                place('drill_press' if style!='motor' else 'tire_stack',x+side*1.24,v*.36)
                if k%2==variant%2:
                    place('tool_trolley',x,-v*.48+2.74,11)
                else:
                    place('tool_chest',x,-v*.48+2.74)
            for k in range(int(v/3)):
                against('metal_shelving', side, v*.5-k*2.81)
            place('work_light_tripod', side*3.3, v*.48, side*9)
            place('compressor_unit', side*4, v-.78, 180)
        for s in (-1,1):
            if role!='Firing line':
                place('metal_shelving',s*(u-2.18),v-1.46,180)
                place('tool_chest',s*(u-3.54),v-1.46,180)
                place('boxes', s*(u-2.13),v-3.1,0)
        if role=='Stripping bay':
            if variant==1:
                place('pickup_truck',-u*.42,v*.53,176)
            elif variant==2:
                place('industrial_lathe',-u*.44,v*.6,90)
                place('drill_press',-u*.25,v*.48)
            else:
                place('vehicle_chassis',-u*.46,v*.54,variant*17)
                place('engine_hoist',-u*.56,v*.68,143)
            place('forklift',5.7,1.6,-8)
            place('engine_hoist',u*.48,3.7,93)
            place('tool_chest',-u*.46,3)
        if role=='Prototypes':
            for k in range(4):
                place('kit_inst_partition_glazed_240_h334',-5-2.4*k,4.01,clearance=-.001)
                place('industrial_workbench',-5-2.4*k,4.7)
                place('chair',-5-2.4*k,5.63,177)
    elif style in ('watch', 'archive'):
        for s in (-1,1):
            against('bookshelf',s,v*.29)
            against('radio_cabinet',s,-v*.21)
            place('bench',s*3.61,v-.52,180)
            place('filing_cabinet',s*1.89,v-.51,180)
        for k in range(int((u-2)/3.8)):
            desk(-3.1-3.77*k,-v*.76)
        for key,x,z,_ in list(fit):
            if key=='reception_desk':
                place('chair',x-.92,z+1.01,171)
                place('chair',x+.95,z+1.07,188)
                place('water_cooler',x+2.41,z)
        # Filing bays end at the wall. Listings and scales share the same
        # covered desk group with a verification bench on the customer side.
        if u>=12:
            for j in range(int((u-2)/3.9)):
                x=-(3.61+3.9*j)
                place('desk',x,-v*.14)
                place('metal_shelving',x, v*.15)
                place('filing_cabinet',x-.95,v*.15)
        if role=='Admissions':
            for s in (-1,1):
                for k in range(5):
                    place('bench',s*(6.1+3*k),v*.57,180)
                    place('luggage_cart',s*(6.1+3*k),v*.84,9)
        place('vending',u-1.35,v-.62,180)
    elif style=='quarters':
        # The motel has an open walk along the south face. The lodge has
        # paired sleeping cubicles and a separate communal breakfast row.
        if role=='Lodge':
            for x,z in [(x,z) for name,x,z,_ in fit if name=='bed_single']:
                s = 1 if z>0 else -1
                place('privacy_screen', x, s*(v-3.07), 0)
                place('nightstand', x-.96, s*(v-.43),180 if z>0 else 0)
            for s in (-1,1):
                for j in range(4):
                    place('diner_booth',s*(4+j*7.6),.12,90)
                place('vending',s*(u-4),-.25,-90*s)
        else:
            for x,z in [(x,z) for name,x,z,_ in fit if name=='bed_double']:
                s = 1 if x>0 else -1
                place('suitcase',x-s*1.46,z+1.38,16*s)
                place('tv_stand',x,-.33,180)
                place('armchair',x+s*2.35,-1.31,-145*s)
                place('bench',x,v-.57,180)
                if int(abs(x))%3:
                    place('laundry_basket',x+s*2.2,v-.51)
            desk(-7.44, v*.51)
            place('vending', u-3,v-.61,180)
            place('luggage_cart',-11,v*.52,-10)
