"""West JCC ground floors, in metres. Local +Z faces the parade court.

Existing stores and evidence have already been reserved. Keep fixed props in
the same list used by the terrain bake and the district renderer.
"""


def fit(role, style, u, v, place, wall, reserve, variant, taken, fit, index):
    details = []

    def fixture(kind, x, z, width, depth, yaw=0):
        # Reserve the same bounding rectangle that the renderer receives.
        w, d = (depth, width) if yaw % 180 else (width, depth)
        if (abs(x)+w/2 > u or abs(z)+d/2 > v or
                abs(x)-w/2 < (5 if role in ('Hangar', 'Maintenance') else 1) or
                any(abs(x-a) < w/2+c+.025 and abs(z-b) < d/2+e+.025 for a,b,c,e in taken)):
            return False
        reserve(x,z,w,d)
        details.append([kind,round(x,3),round(z,3),yaw,width,depth])
        return True

    def flight_kit(kind, x, z, width, depth):
        if not fixture(kind,x,z,width,depth):
            raise ValueError(f"Occupied {kind} position in B{index:03}")

    def station(x, z, yaw=0):
        if place('office_desk',x,z,yaw):
            place('chair',x,z+(1.05 if not yaw else -1.05),(yaw+180)%360)

    def file_bank(x,z,n,angle=0):
        for j in range(n):
            place('filing_cabinet',x+.54*j,z,angle)

    def waiting(x,z):
        for j in range(3):
            place('bench',x+2.04*j,z,180)

    if role == 'Headquarters':
        # The watch has two shifts of consoles and a wall shared with IT.
        # A glazed return screens the handover station from the front desk.
        for x in (-6,-8.32,-10.64):
            station(x,-1.93)
        for x in (-13.8,-16.2,-18.6):
            place('kit_inst_partition_glazed_240_h424',x,4.97,clearance=-.001)
        for x in (-19.1,-16.6):
            station(x,-1.44)
        station(-20.3,7.25)
        place('chair',-12,7.14,1)
        place('chair',-6.1,7.14)
        place('chair',-12.35,3.24,-90)
        place('water_cooler',-23.98,6.8,90)
        place('copier',-22.81,7.9,90)
        file_bank(-23,10.96,8,180)
        for j in range(4):
            place('server_rack',-17-j*.9,-10.65)
            place('server_rack',-13.44+j*.9,-4.96,180)
        place('switchgear_cab',-19.6,-4.99,180)
        # Meeting room, personnel offices, registry counter, waiting and
        # recovered flights archive. The east return admits the evidence desk.
        wall(12.05,-v,12.05,-4)
        wall(12.05,-2.23,12.05,-1.1)
        place('reception_desk',6.08,1.59)
        place('chair',5.34,.18)
        waiting(10,4.64)
        waiting(10,6.47)
        for x in (15.1,17.7,20.3):
            station(x,2.6,180)
        place('vending',23.88,2.28,-90)
        place('water_cooler',24.1,.75,-90)
        file_bank(13,-10.96,9)
        place('copier',21.75,-10.56)
        for j in range(4):
            place('metal_shelving',23.89,5.54+j*1.24,-90)
            place('metal_shelving',20.35,5.54+j*1.24,90)
    elif role == 'Records':
        wall(-u,4.96,-3.82,4.96)
        wall(-u,-4.8,-3.82,-4.8)
        wall(2.4,4.96,u,4.96)
        wall(2.4,-4.8,u,-4.8)
        wall(-7.4,10.14,-u,10.14)
        wall(-7.4,10.14,-7.4,7.35)
        for x in (-3.64,-5.23):
            place('chair',x,8.78)
        place('office_desk',-8.97,8.52,90)
        place('chair',-7.96,8.38,-90)
        file_bank(-6.1,5.46,7)
        file_bank(-9.5,-4.27,8)
        file_bank(-9.5,-5.33,10,180)
        place('metal_shelving',-9.95,.88,90)
        place('metal_shelving',-9.95,-.35,90)
        for j in range(6):
            place('metal_shelving',-7.1,-16.6+j*1.23,90)
            place('metal_shelving',-3.4,-16.6+j*1.23,-90)
        place('conference_table',6,-15.53)
        place('whiteboard',5.92,-v+.51)
        waiting(3.6,9.5)
        waiting(3.6,11)
        place('vending',9.77,14.25,-90)
        place('bench',-4.35,15.12,180)
        place('bench',-6.47,15.12,180)
    elif role == 'Barracks':
        # Bed pairs share a writing surface and an open doorway into the
        # common gallery. Retain the private supply case in the missing berth.
        for side in (-1,1):
            for x in (7.17,12.87,18.57):
                wall(side*x,-v,side*x,-4.08)
                wall(side*x,-4.08,side*(x-1.3),-4.08)
            for x in (4.41,10.11,15.81):
                place('nightstand',side*x,-8.57)
            for x in (6.66,12.36,18.06):
                place('dresser',side*x,-6.11,-side*90)
        for x in (7.17,16,18.57):
            wall(-x,4.34,-x,v)
        for x in (4,9.52,17.83):
            place('military_locker',-x,8.55,180)
        for name,x,z,yaw in fit:
            if name == 'bed_single':
                fixture('trunk',x,z+(1.47 if not yaw else -1.47),.94,.54,yaw)
        place('sofa',-5.64,1.08,-90)
        place('coffee_table',-6.95,1.12,90)
        place('armchair',-7.07,2.66,157)
        place('tv_stand',-8.24,1.89,90)
        wall(-15.431,-1.63,-15.431,2.31)
        place('kitchen_counter',-14.95,-.2,90)
        place('fridge',-14.85,1.63,90)
        place('dining_table',-11.75,-.63,90)
        place('dining_table',-17.68,1)
        place('vending',-21.85,2.68,90)
        place('water_cooler',-22,-2.51,90)
        # Ablutions, locker court and separate cleaners' bay. Leave a
        # through route in front of the basins and behind the long bench.
        wall(2.22,3.17,7.23,3.17)
        wall(9.38,3.17,16.4,3.17)
        wall(18.32,3.17,u,3.17)
        wall(9.38,3.17,9.38,v)
        wall(16.4,3.17,16.4,v)
        for x in (2.64,4.06,5.48,6.9):
            wall(x,6.98,x,v)
        for x in (3.35,4.77,6.19):
            place('toilet',x,v-.48,180)
        for x in (3.16,4.32,5.48):
            place('bathroom_sink',x,3.6)
        for x in (10.38,12.03,13.68,15.33):
            fixture('shower',x,v-.77,1.57,1.38,180)
        place('bench',12.75,4.25)
        place('laundry_basket',15.71,4.45)
        for x in (17.3,18.16,19.02):
            place('washer',x,v-.55,180)
            place('laundry_basket',x,v-1.47,180)
        place('scrub_sink',20.72,v-.63,180)
        place('ironing_board',20.02,3.93)
        place('mop_bucket',21.8,5)
        place('bench',11.1,2.44,180)
        place('bench',13.18,2.44,180)
        for x in (2.94,4.01,5.08,6.15):
            place('steel_locker',x,2.76,180)
        place('dining_table',4.41,-.14)
        place('sofa',18.42,.4,90)
        place('coffee_table',19.73,.4,90)
    elif role in ('Hangar','Maintenance'):
        if role == 'Hangar':
            # High wing, short field courier. Leave both doors, tow line,
            # control aisle and the neighbouring truck free. The wing clears
            # pedestrians, only gear, nacelles and hull occlude navigation.
            x,z = -12.6, (.55,-4.2,4.75,1.93)[variant]
            flight_kit('courier',x,z,2.44,14.3)
            for side in (-1,1):
                flight_kit('engine',x+side*3.42,z,1.76,4.1)
            flight_kit('stairs',x+2.16,z+3.87,1.48,3.15)
            flight_kit('power',x+4.82,z+5.32,1.57,2.67)
            place('tool_trolley',x-2.62,z+4.76,17)
            place('work_light_tripod',x-4.77,z+5.98,154)
            place('oil_drain_pan',x+3.32,z-3.24)
            place('work_light_tripod',x+4.87,z-5.12,-22)
            place('metal_shelving',x-4.78,z-7.62)
        # Work back from the parts window to the trolley. Crated engines and
        # static stands go on the closed sides of the building, off the apron.
        for side in (-1,1):
            for k in range(int((u-18)/3.48)):
                place('rack_pallet',side*(18.2+k*3.48),v-.82,180)
            for j in range(3):
                place('industrial_workbench',side*(u-4.42),-v*.43-2+j*1.94,side*90)
            place('air_hose_reel',side*(u-2.42),-v*.43+4)
            place('compressor_unit',side*(u-3.5),-v*.43+5.52)
            place('spill_pallet',side*(u-3.3),v*.51,90)
            place('welding_station',side*(u-6.72),v*.31,90)
            place('tool_trolley',side*(u-5.96),v*.24,14)
            place('tool_chest',side*(u-3.82),v*.29)
            fixture('engine_stand',side*(u-8),-.55,1.82,3.25)
            fixture('power',side*(u-8),4.02,1.57,2.67,180)
        place('tool_trolley',-u*.53-3.6,4.08)
        place('jack_stands',-u*.53-2.14,2.15)
        place('work_light_tripod',-u*.53-2.5,-4.2,35)
        place('pallet_stack',u*.53-1.5,v*.48)
        place('industrial_workbench',u*.53,-v*.28-5)
    elif role in ('Motor pool','Transport'):
        # Diagnostic strip next to the service vehicle, a return cart,
        # tire fitting and a distinct supervised parts issue counter.
        x = -u*.53
        # Separate the battery work station from the transport inspection lane.
        for j in range(3):
            place('industrial_workbench',-7.1-j*1.935,v-.72,180)
            place('metal_shelving',-2.11,-3.2-j*1.24,90)
        place('spill_pallet',-11.72,7.11)
        place('tool_chest',-8.88,5.48,19)
        place('engine_hoist',-9.25,3.52,149)
        place('tool_trolley',-12.55,5.42,-19)
        if role == 'Transport':
            place('pallet_stack',-4.4,8.75)
            place('metal_shelving',-5.4,6.1,90)
            place('metal_shelving',-5.4,4.88,90)
            place('tire_stack',-6.7,7.61)
            place('tire_stack',-6.7,6.74)
            place('tire_stack',-6.7,5.87)
        if role == 'Motor pool':
            # The drop-down arms meet the frame rails. Keep the driver
            # aisle, parts bins and the recovery path between lifts clear.
            for side in (-1,1):
                flight_kit('lift',x+side*3.12,.12,.57,.85)
            for j in range(4):
                place('kit_inst_partition_glazed_240_h424',x-3.6+j*2.4,-6.21,clearance=-.001)
            place('office_desk',x-2.45,-8.15,180)
            place('chair',x-2.45,-9.32)
            place('whiteboard',x+1,-6.98,180)
            place('copier',x-4.91,-8.21,90)
            place('compressor_unit',x+6.91,-7.81,90)
            place('pickup_truck',x-10.12,1.14,90)
            for j in range(4):
                place('tire_stack',x-12.52,-7.7+.87*j)
            place('engine_hoist',x-9.76,4.86,147)
            place('work_light_tripod',x-8.95,-3.72,32)
            place('tool_trolley',x-8.27,2.86,-55)
            place('forklift',-6.82,7.74,38)
            place('pallet_stack',-4.12,8.76)
            place('metal_shelving',-4.41,4.83,90)
            place('metal_shelving',-4.41,3.59,90)
            place('tool_chest',-14.67,4.25,58)
            place('industrial_workbench',-25.1,11.88,180)
            place('industrial_workbench',-23.22,11.88,180)
            place('air_hose_reel',-22.03,11.84,180)
            for j in range(3):
                place('rack_pallet',x-10.6+j*3.42,-v+.8)
        for j in range(3):
            place('industrial_workbench',x-1.92+j*1.92,-5.44)
            place('metal_shelving',x-6.63,2.8-j*1.24,90)
            place('metal_shelving',u-5.82,-3.72+j*1.24,90)
        place('drill_press',x-4.67,-4.88)
        place('air_hose_reel',x-3.76,1.06)
        place('work_light_tripod',x+3.96,-1.82,-55)
        place('welding_station',x+6.15,1.37,18)
        place('jack_stands',x-2.8,2.8,50)
        place('oil_drain_pan',x-.21,4.74)
        place('wheel_chocks',x+1.76,2.79)
        place('tool_chest',x+5.17,-4.97,22)
        fixture('engine_stand',-5.1,-4.75,1.82,3.25)
        place('reception_desk',4.07,5.42)
        place('chair',3.37,4.04)
        place('compressor_unit',u*.48+4.22,1.39)
        for j in range(int((u-4)/3.4)):
            place('rack_pallet',3.15+3.4*j,v-.82,180)
    elif role == 'Supply':
        place('reception_desk',4.18,v-4)
        place('chair',3.4,v-5.5)
        for side in (-1,1):
            for j in range(4):
                place('pallet_stack',side*(u-2.2),v*.48-j*3.8)
            place('industrial_workbench',side*6.2,-v+1)
            place('luggage_cart',side*7.4,v-2.54)
    elif role == 'Laundry':
        for x in (-4.76,-6.52,-8.33,-6.46,-4.43,4.37,5.37,6.37,8.36):
            place('washer',x,0 if x in (-4.76,-6.52) else -v*.59)
        for x in (-6.1,-8.3,4.38,6.45,8.77):
            place('laundry_basket',x,-v*.59+1.21)
        place('drying_stand',-7.65,2.56)
        place('ironing_board',-6.11,2.63)
        for j in range(3):
            place('laundry_basket',3.4+j*4,-v*.59+1.18)
            place('washer',-3.4-j*2.11,-v*.59)
        place('scrub_sink',-8,-v+.42)
        place('mop_bucket',-7.1,-v+2.23)
        place('ironing_board',5.69,.4)
        place('drying_stand',-4.2,2.56)
    elif style == 'watch':
        if role == 'Briefing':
            for x in (-8.36,-5.84):
                station(x,-11.5)
                station(x,-14.2)
            place('whiteboard',-7.66,-4.95)
            waiting(5.72,10.82)
            place('reception_desk',7.62,6.9,180)
            place('conference_table',6.52,1.28)
        if role == 'Control tower':
            place('surveillance_station',3.73,1.15,180)
            place('chair',3.1,.12)
        if role == 'Dispatch':
            place('office_desk',-4.16,3.38)
            station(-4.8,-5.89)
            place('bench',4.85,6,180)
            place('bench',4.85,8,180)
        file_bank(3,-v+.52,int((u-3)/.54))
        place('chair',-4.28,v*.54-1.18,180 if role=='Dispatch' else 0)
        place('copier',u-1.18,1.1,-90)
    return details
