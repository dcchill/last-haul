"""Occupied zones for Ellis care, retail, shelter and research buildings.

The room planner owns every floor contact and the navigation cutouts. The
Godot fitter adds only trim, counter contents and suspended equipment.
"""


def fit(role, style, u, v, place, wall, reserve, variant, taken, fit):
    def glass(x, z, bays, yaw=0):
        # Nominal butt joints with a 1 mm tolerance for the exported mullion.
        for j in range(bays):
            step = j * 2.4
            place('kit_inst_partition_glazed_240_h334',
                  x if yaw else x + step, z + step if yaw else z,
                  yaw, clearance=-.001)

    def station(x, z):
        if place('office_desk', x, z):
            place('chair', x + .1, z + 1.03, 188)

    def waiting(x, z, count):
        for row in range(count):
            place('bench', x, z + 1.33 * row, 180)
        place('water_cooler', x + 1.48, z, -90)

    def linen(x, z):
        for n in range(3):
            place('metal_shelving', x + n * 1.19, z)

    if style == 'lab':
        # An observation gallery overlooks a failed hood and has an offset
        # entrance at either end. The far side remains a through service lane.
        focus = -.52 * u
        glass(focus + 3.1, -3.2, 3, 90)
        glass(focus - 2.9, 2.85, 2)
        station(focus + 4.45, -.9)
        place('medical_cart', focus + 1.1, 1.3, -8)
        place('biohazard_bin', focus - .3, -1.23)
        place('scrub_sink', focus - 3.7, -v * .36 + .5)
        place('spill_kit', focus + .77, -1.41)
        # The two work benches are an inspection island on the public side
        # of the observation room. A transfer cart waits between its ends.
        for side in (-1, 1):
            for j in range(2):
                x = side * (5.45 + j * 2.11)
                if place('office_desk', x, -.44):
                    place('chair', x + .28, .61, 166 if j == 0 else 191)
            place('medical_cart', side * 3.29, .24, -side * 32)
            place('metal_shelving', side * 8.98, -.47, -side * 90)
            place('biohazard_bin', side * 9.01, .72)
            place('scrub_sink', side * 5.22, -v + .53)
        # The document office looks into the east bank. Keep the opening
        # beside the original return wall free for the staff entrance.
        glass(u * .34 + 1.28, 1.8, int((u * .66 - 3.4) / 2.4))
        for j in range(int((u * .66 - 2) / 3.45)):
            station(u * .34 + 1.87 + j * 3.45, v * .36 + .75)
        for j in range(4):
            place('filing_cabinet', u - 2.7 - j * .8, v - .45, 180)
        for j in range(3):
            place('server_rack', u - .83, .27 - j * .94, -90)
        for j, (name, x, z, yaw) in enumerate(fit[:]):
            if name == 'lab_bench':
                place('chair', x - .3, z + (1.0 if yaw == 0 else -1.0), yaw + (165 if j%3 else 188))
        return

    if role == 'Intake':
        # Lobby on the right, glazed waiting area and changing booths on
        # the left. The covered entrance opens onto an eight metre spine.
        place('reception_desk', 8, 17.3)
        place('chair', 7.42, 16.2)
        glass(6.35, 14, 6)
        glass(4.99, 9.48, 2, 90)
        for x in (7, 10.6, 14.2):
            station(x, 10.24)
        for k in range(2):
            waiting(13.3 + k * 3.24, 16.53, 3)
        for side in (-1, 1):
            for k in range(5):
                place('steel_locker', side * (17.5 + .96 * k), -side * 21, 180 if side < 0 else 0)
            glass(7 if side > 0 else -14.2, -side * 15.9, 4)
            place('bench', side * 18.9, -side * 19.12)
            place('bench', side * 21.1, -side * 19.12)
            place('biohazard_bin', side * 14.6, -side * 18.7)
            place('medical_cart', side * 8, -side * 13.19)
            for k in range(4):
                place('pharma_fridge', side * (u - .58), side * (1.8 + .94 * k), -90 * side)
        glass(-15.2, -4.32, 4)
        glass(6.3, 4.32, 5)
        for x in (-12.4, -8.71, 8.7, 12.4):
            place('lab_bench', x, 2.92 if x > 0 else -2.92, 180 if x > 0 else 0)
        return

    if role in ('Screening tent', 'Screening'):
        # First station records the family, adjacent desk issues wristbands.
        # One contiguous queuing lane and a way out to the right of the seats.
        z = v * .55
        for x in (2.68, 3.96, 5.24):
            place('camp_table', x, z)
        for x in (2.63, 4.96):
            place('chair', x, z - .86, -5)
        waiting(4.5, z + 2.36, 3)
        place('luggage_cart', 7.81, z + 2, -70)
        place('suitcase', 5.86, z + 3.7, 30)
        place('work_light_tripod', 6.69, z - .49, -32)
        place('wheelchair', 2.79, z + 4.93, 198)
        for j in range(4):
            place('privacy_screen', 6.74, z - 2.15 - j * 1.94, 90)
        place('field_wash_station', 3.24, z - 5.8)
        place('gurney', 4.6, z - 5.58)
        place('iv_stand', 5.6, z - 6.15)
        place('medical_cart', 5.5, z - 4.47)
        water = z - (3.57 if role == 'Screening tent' else 7.34)
        place('camp_table', -3.17, water)
        place('camp_table', -4.47, water)
        place('water_cooler', -5.62, water)
        place('luggage_cart', -7.09, water - .59, 24)
        place('suitcase', -7.81, water + .36, -7)
        # Baggage at the end of the queue spans the edge of the aisle,
        # with a seated attendant and dry-goods storage behind the table.
        place('luggage_cart', -1.89, z - .53, -29)
        place('suitcase', -1.73, z + .57, 17)
        place('bench', -2.21, z + 2.78, 180)
        place(('pet_carrier','wheelchair','suitcase')[variant%3], -3.99, z + 2.67, -11)
        place('chair', -3.19, water - .82, 12)
        place('metal_shelving', -5.08, water - 1.86, 0)
        place('metal_shelving', -6.28, water - 1.86, 0)
        place('privacy_screen', -2.1, water - 2.32, 90)
        place('work_light_tripod', -2.29, water + 1.17, -22)
        place('privacy_screen', 2.17, z - 5.45, 90)
        place('cot', 3.33, -1.18, -8)
        place('privacy_screen', 4.37, -1.3, 90)
        place('luggage_cart', 2.27, -1.29, 90)
        for row in range(2 if role == 'Screening tent' else 3):
            for x in (-8.61, -6.42, -4.23, -2.04):
                place('cot', x, -5.16 - row * 3.65)
                if row == 0:
                    place('privacy_screen', x, -3.94)
        place('pet_carrier', -3.42, -5.59)
        place('suitcase', -7.69, -5.67, -9)
        linen(-8.9, -v + .46)
        place('camp_table', -4.72, -v + 1.68)
        place('water_cooler', -3.67, -v + 1.6)
        if variant % 3 == 1:
            place('gurney_tipped', -2, -1.37, 22)
        else:
            place('luggage_cart', -2.67, -.93, 90)
        if role == 'Screening':
            for j in range(2 + variant%2):
                place('bench', -7.05, z + 2.7 + j*1.47, 180)
                place('privacy_screen', -8.55, z + 2.73 + j*1.93, 90)
            place('wheelchair', -5.17, z + 3.74, 145)
            linen(-11.8, z - 1.3)
            place('medical_cart', -9.78, z + .33, 18)
            place('work_light_tripod', -6.96, z + .29, 26)
            place('medical_cabinet', -10.91, z - .29)
            place('water_cooler', -7.67, z - 2)
        elif variant%3 == 1:
            place('medical_cart', -2.98, z+1, -12)
            place('iv_stand', -5.4, z+2.48)
        elif variant%3 == 2:
            place('luggage_cart', -5.51, z+2, -32)
            place('suitcase', -5.56, z+2.98, -29)
        return

    if style in ('ward', 'screen'):
        theater = -.52 * u
        if role != 'Triage':
            # Equipment, access from the east and a glass observation wall.
            glass(theater - 2.32, -.96, 2, 90)
            glass(theater - .89, 2.95, 2)
            place('instrument_tray', theater - .86, 1.45, 8)
            place('oxygen_rack', theater - .28, -v * .36 + .52)
            place('biohazard_bin', theater - 1.54, -1.18)
            place('work_light_tripod' if role == 'Evacuation ward' else 'medical_cart',
                  theater + 1.61, -1.76, -31)
        for n, (name, x, z, yaw) in enumerate(fit[:]):
            if name == 'hospital_bed':
                s = 1 if yaw == 0 else -1
                place('patient_monitor' if n % 3 == 0 else 'iv_stand',
                      x + s * .88, z - s * .53, yaw)
        # An enclosed records bay and a waiting room face opposite aisles.
        glass(2.5, v * .33, max(1, int((u * .34 - 1.33) / 2.4)))
        waiting(3.47, v * .58, 2)
        place('wheelchair', 5.73, v * .54, 169)
        station(-u * .68, -v * .36 - 2.34)
        linen(-u * .79, -v + .45)
        place('scrub_sink', u * .62, v * .36 - .52, 180)
        place('oxygen_rack', u * .76, v * .36 - .41, 180)
        if role == 'Field hospital':
            # Staff can transfer a patient from the ward behind the desk
            # to theatre without passing through the public waiting area.
            place('chair', -5.27, 5.67, 157)
            place('gurney', -6.09, 2.56, -8)
            place('iv_stand', -6.89, 2.16)
            place('privacy_screen', -5.47, .97, 8)
            place('medical_cabinet', -3.08, 1.43, -90)
            place('medical_cabinet', -3.08, 2.56, -90)
            place('wheelchair', -7.56, 8.27, 151)
            waiting(-10.67, 9.85, 2)
            place('bench', -8.34, 11.18, 180)
            place('metal_shelving', -20.88, 4.21, 0)
            place('metal_shelving', -19.67, 4.21, 0)
        if role == 'Evacuation ward':
            place('suitcase', theater + 1.67, 1.67, 14)
            place('camp_table', 5.83, 1.87)
            place('luggage_cart', 7.51, 1.73, -18)
            place('wheelchair', -3.21, 2.31, 134)
            place('luggage_cart', -2.41, 3.65, -19)
            place('suitcase', -2.41, 4.32, 13)
            place('gurney', -5.73, 1.39, 13)
            place('iv_stand', -6.71, 1.15)
            place('privacy_screen', -6.14, -.17, -11)
            place('bench', -2.41, -1.36, 90)
            place('metal_shelving', -7.39, -2.84, 90)
            place('metal_shelving', -7.39, -1.66, 90)
            place('medical_cart', -6.06, -2.78, 24)
            place('work_light_tripod', -5.36, 3.21, -28)
        return

    if style == 'diner':
        # Galley line facing the dining area with a separate heated pass.
        x = -.51 * u
        for dx in (-2.85, -1.58, 1.58, 2.85):
            place('camp_table', x + dx, .28)
        wall(x - 4.6, -2.65, x + 2.3, -2.65)
        place('stove', x - 1.15, -2.16)
        place('fridge', x + 1.4, -2.16)
        place('kitchen_counter', x - 3.12, -2.17)
        place('display_case', x + 2.86, -1.06, 90)
        # The pastry and coffee shelves face the wait for takeaway food.
        place('display_case', x + 3.51, 1.72, -90)
        place('dining_table', x - 1.05, 4.57)
        place('dining_table', x + 1.74, 5.89)
        place('bench', x - 1.2, -3.38, 180)
        place('metal_shelving', x + 1.11, -3.1, 180)
        for n in range(max(1, int((u - 4) / 3.9))):
            place('dining_table', 3.52 + n * 3.9, -.04)
        place('vending', u - 1.12, -v + 1.24, -90)
        place('trash_can', u - 1.21, -v + 2.73)
        return

    if style == 'store':
        # Checkout at the cross-aisle. Back of house has a sorting lane,
        # a receiving desk and a caged stock area behind the existing wall.
        if role == 'Shops':
            # Hardware, dry goods, liquor and the repair desk have different
            # counter lengths and front-of-house functions.
            x = (-7.78, -5.61, -3.57, -8.11)[variant%4]
            place('checkout', x, .59*v+1.7)
            if variant%4 == 0:
                place('industrial_workbench', -3.16, .59*v+2.9)
                place('tool_trolley', -4.96, .59*v+2.84, -13)
            elif variant%4 == 1:
                place('store_shelf', -8.27, .59*v+1.84)
                place('store_shelf', -8.27, .59*v+3.37)
            elif variant%4 == 2:
                place('display_case', -5.47, .59*v+1.76)
                place('display_case', -6.79, .59*v+2.51, 90)
            else:
                place('bench', -3.54, .59*v+2.65, 180)
                place('bench', -3.54, .59*v+4.02, 180)
                place('office_desk', -10.89, .59*v+1.74)
        elif not any(item[0] == 'checkout' for item in fit):
            place('checkout', -3.66, .59 * v + 1.7)
        place('display_case', -5.63, .59 * v)
        place('shopping_cart', -2.13, .59 * v - 1.2, 14)
        place('shopping_cart', -4.88, .59 * v - 1.66, -23)
        place('metal_shelving', -6.72, .59 * v + .05, 90)
        place('metal_shelving', -6.72, .59 * v - 1.14, 90)
        place('store_shelf', -10.81, .59 * v - 1.28)
        place('store_shelf', -10.81, .59 * v - 3.59)
        place('display_case', -6.78, .33 * v, 0)
        place('shopping_cart', 2.49, 3.88, -32)
        place('metal_shelving', 3.44, .34 * v)
        place('newspaper_dispenser', -2.27, v - 1.11, -17)
        place('trash_can', -6.73, .59 * v)
        place('shopping_cart', 3.38, v * .65 + .89, 24)
        place('shopping_cart', 3.41, v * .65 + 2.26, -6)
        for j in range(int((u - 4) / 4.1)):
            place('display_case' if role == 'Shops' else 'store_shelf', 3.4 + j * 4.1, -v + .96)
        if u > 20:
            for j in range(2, int((u - 3) / 4.1)):
                place('checkout', -3.7 - j * 4.1, .69 * v)
                place('pallet', 3.7 + j * 4.1, .79 * v)
        station(u - 3.7, .36 * v + .83)
        place('metal_shelving', u - 1.29, .36 * v + 1.17, -90)
        return

    if style == 'refuge':
        if role != 'Chapel':
            x = -7.7 if role == 'Holding' else -6.5
            z = 11.04 if role == 'Holding' else .32
            place('reception_desk', x, z)
            place('chair', x+.13, z-1.17, 15)
            place('work_light_tripod', x-2.28, z+.22, 27)
            place('luggage_cart', x+2.51, z+.51, 16)
            place('suitcase', x+2.23, z+1.52, 18)
            place('medical_cart', x-3.69, z+1.1, -33)
            if role == 'Holding':
                waiting(-5.54, z+3.32, 3)
                place('wheelchair', -3.11, z+4.02, 181)
                for j in range(4):
                    place('privacy_screen', -10.78, z-2.67+j*1.95, 90)
                    place('cot', -8.93 + j*1.72, 3.07)
                place('bench', -8.69, z+4, 180)
                linen(-9.63, z-3.87)
            else:
                for j in range(3):
                    place('bookshelf', -13.92-j*1.54, -2.73)
                    place('bench', -11.47-j*2.57, 2.86, 180)
                place('dining_table', -15.34, .29)
                place('luggage_cart', -12.19, 5.38, 24)
                place('pet_carrier', -11.68, 6.33)
                place('wheelchair', -8.88, 3.67, 153)
                place('suitcase', -10.45, 5.15, -18)
                place('work_light_tripod', -14.07, 1.87, 119)
        for n in range(3):
            place('camp_table', 3.17 + n * 1.27, v - 4.91)
        place('water_cooler', 7.1, v - 4.91)
        place('luggage_cart', 6.7, v - 2.35)
        place('pet_carrier' if role == 'Day care' else 'suitcase', 5.61, v - 2.39, 17)
        linen(-u + 1.34, v - .49)
        if role != 'Chapel':
            waiting(-4.2, v * .28, 2)
        return

    if style == 'cold':
        if role == 'Dispensary':
            place('office_desk', -4.49, 2.29)
            place('chair', -4.47, 1.35, -5)
            place('medical_cart', -2.42, 2.29, -35)
            place('work_light_tripod', -6.18, 2.76, 26)
            place('medical_cabinet', -8.46, 2.38)
            place('metal_shelving', -8.74, 4.34)
            place('scrub_sink', -8.76, -2.39)
            place('biohazard_bin', -7.42, -2.37)
        else:
            place('chair', -4.76, v*.51-1)
            place('work_light_tripod', -6.11, v*.51+1.01, 34)
            for j in range(3):
                linen(-13.88, 5.91-j*3.04)
                place('pallet', -9.66, 5.93-j*3.04)
            place('industrial_workbench', -7.54, 6.17)
            place('tool_trolley', -5.67, 6.22, 23)
        place('camp_table' if role == 'Dispensary' else 'industrial_workbench', 4.4, v * .57)
        place('medical_cart' if role == 'Dispensary' else 'forklift', 7.2, v * .65, -13)
        for side in (-1, 1):
            linen(side * (u - 4.8), v - .44)
            place('pallet', side * 3.32, -.26)
        return

    if role == 'Ambulance bay':
        place('gurney', -5.21, 4.56, 28)
        place('wheelchair', -3.29, 5.33, 177)
        place('privacy_screen', -6.19, 3.02)
        place('medical_cart', -4.41, 3.11, -19)
        place('work_light_tripod', -6.93, 5.53, 38)
        linen(-10.47, 2.88)
        place('gurney', -u * .53, 4.3, -11)
        place('wheelchair', -u * .53 - 1.91, 3.87, 165)
        place('medical_cart', -u * .53 + 1.64, 4.3)
        place('work_light_tripod', -u * .53 - 2.22, 5.21, 137)
        place('luggage_cart', -u * .53 + 2.57, 5.74, 12)
