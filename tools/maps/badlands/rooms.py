"""Ellis ground-floor plans. Local +Z is the public entrance.

Use the same measured placements to build the interior and cut navigation.
Furniture bounds include the colliders. The service spine through both doors
is reserved for traversal. No random decisions at raid time.
"""
from collections import Counter
import json
import math
from functools import lru_cache

from layout import design, offset, rect
from grounds import approach
from survey import ROOT

KIT = json.loads((ROOT/'data/kit.json').read_text())
PROPS = json.loads((ROOT/'tools/props/baseline.json').read_text())
EVIDENCE = {0, 1, 4, 5, 8, 9, 12, 13}
# Role, layout, dominant object, encounter brief. Repeated shells share a
# construction standard, but change tenant, working side and circulation.
BRIEFS = """
Headquarters|watch|surveillance_station|Read the general's outgoing orders from the radio desk under the open sightline to the parade court.
Records|archive|copier|Trace the missing flight sheets through a filing aisle with a gap behind the copier.
Briefing|watch|conference_table|Check which seats were left empty while crossing between the two rows of duty consoles.
Field hospital|ward|surgical_table|Recover trauma supplies from a lit theatre with a screened approach from triage.
Triage|screen|gurney|Follow the last stretcher past the intake screens before crossing the ambulance road.
Exchange|store|checkout|Search the ration counter from the protected side of the last stocked shelf.
Mess|diner|kitchen_counter|Use the breakfast booths to skirt the exposed path to the serving hatch.
Laundry|plant|washer|Search the stalled linen run from behind the wash machines.
Transport|motor|military_truck|Check the relief truck between the chassis line and the open motor court.
Barracks|quarters|military_locker|Check the night shift bunks with the locker ends screening the route back to muster.
Supply|depot|forklift|Intercept diverted stores at the pallet break before the freight doors expose you.
Motor pool|motor|vehicle_chassis|Work around the vehicle stripped for spares to reach the mechanic's case.
Dispatch|watch|radio_cabinet|Check the last convoy call where the route desks face the east gate.
Gatehouse|watch|metal_detector|Cover the approach to the civil gate from the inspection console.
Hangar|apron|military_truck|Search the aircraft service lane under a long sightline from the apron.
Maintenance|motor|engine_hoist|Use the empty lift to find the cannibalized engine line behind the flight sheds.
Control tower|watch|control_console|Recover tower traffic at the ground dispatch desk while watching both exits.
Cottage|home|dining_table|Read a family's abandoned meal from the kitchen side before crossing the front room.
Duplex|home|sofa|Search a shared sitting room where two households gathered to wait for buses.
Home|home|armchair|Check the packed bedroom by circling the lounge chair away from the commons.
Trailer|quarters|makeshift_stove|Use the narrow bunk aisle to reach a worker's abandoned cooking station.
Chapel|refuge|improvised_heater|Search the makeshift night shelter along the pews away from the central aisle.
Day care|refuge|bookshelf|Look for missing family records beside the shelves that screen the sleeping mats.
Community hall|refuge|reception_desk|Check the family register at the hall converted to overflow shelter.
Bakery|diner|stove|Look behind the cold ovens where the food queue leaves the roadway exposed.
Clinic|ward|xray_unit|Recover the last radiographs behind a mobile screen beside the treatment line.
Post|archive|luggage_cart|Search undelivered mail between the parcel shelves and the outgoing cart.
Market|store|checkout|Follow the abandoned queue to the till without exposing both aisles.
Cafe|diner|vending|Check the counter where the last diners left facing the street.
Office|archive|computer_workstation|Search the utility ledger while shelves screen the office from the main road.
Shops|store|display_case|Search behind the stripped display cases at the end of a broken shopping aisle.
Motel|quarters|luggage_cart|Follow the unpacked luggage past beds commandeered by the aid convoy.
Supermarket|store|shopping_cart|Use the loading crossover to search the abandoned checkout lane.
Freight|depot|forklift|Intercept a grounded shipment around the stranded forklift in the sorting aisle.
Cold store|cold|pharma_fridge|Search the interrupted cold chain between insulated cabinets and sealed loads.
Weigh office|watch|computer_workstation|Compare departing weights from the clerk's side of the weigh station.
Stripping bay|motor|engine_hoist|Search the stripped assemblies across a gap left by the missing airframe.
Salvage|depot|hydraulic_press|Recover the uncrushed batch behind the salvage press.
Parts|work|industrial_workbench|Search the tagged repair stock on the sheltered side of the parts counter.
Inverter|power|switchgear_cab|Trace the isolated string from the dead switchboard to a technician's tools.
Substation|power|transformer|Salvage control electronics between transformer rows with exposed crossings.
Metering|watch|control_console|Check the meter that kept recording after the operators left.
Filter hall|plant|water_filtration|Search the rejected filter bank between paired treatment lines.
Testing lab|lab|lab_fume_hood|Recover test results at the hood before the open sample aisle gives you away.
Pumps|plant|water_pump|Reach the remaining repair stock around the pump that never restarted.
Fuel|store|checkout|Check the forecourt till behind the last line of supplies.
Diner|diner|diner_booth|Search a booth abandoned mid-service while watching the pump island.
Tow|motor|pickup_truck|Use the disabled recovery vehicle as cover on the way to the tool cache.
Lodge|quarters|dresser|Search the overflow crew beds from the lee of a dragged dresser.
Wash|plant|compressor_unit|Check the drained wash plant from the dry side of the compressor.
Tires|motor|tire_stack|Scavenge wheels where a jack still waits in the tire lane.
Crusher|plant|conveyor_section|Follow the stopped feed line to the operator's last service case.
Scale|watch|control_console|Read the short loads at the quarry scale while covering the haul road.
Tool crib|work|drill_press|Salvage cutters between tool banks at a stalled drilling job.
Kiln|plant|pressure_vessel|Search a cold kiln control line while staying behind the receiver.
Intake|screen|decon_shower|Recover the restricted arrival log between the wash stall and isolation screens.
Lab|lab|lab_fume_hood_damaged|Recover sealed HELIX evidence at the failed hood across the exposed transfer aisle.
Isolation|ward|biohazard_bin|Search the last occupied bed from the clean side of the screens.
Guard|watch|gun_safe|Check who was cleared by the sentry between the safe and observation console.
Exhaust|plant|industrial_fan|Trace the stopped extraction plant through alternating service aisles.
Radio shack|watch|radio_cabinet|Recover a relay log behind the repeater facing the exposed mast yard.
Generators|power|generator|Search the unstarted standby unit using its control bank for cover.
Battery|power|battery_bank|Check the bypassed reserve bank before crossing the cable run.
Screening|screen|decon_shower|Check the diverted arrival queue through the last standing wash stalls.
Holding|refuge|water_cooler|Search the dry water point among improvised beds left by detainees.
Admissions|archive|reception_desk|Follow the unprocessed cases into the filing bays behind reception.
Range control|watch|surveillance_station|Read stopped trials at the observation station facing the live lanes.
Diagnostics|lab|lab_bench|Salvage telemetry between the instrument bench and failed test rack.
Firing line|armory|weapon_rack|Check the surrendered weapons at the open end of the target lane.
Prototypes|armory|hydraulic_press|Recover trial components from the unfinished assembly behind the press.
Evacuation ward|ward|gurney_tipped|Search the overturned stretcher lane where the last evacuation failed.
Dispensary|cold|pharma_fridge|Reach the failed vaccine fridge behind the last stacked medical deliveries.
Ambulance bay|motor|ambulance|Search the ambulance that missed departure while covering the convoy exit.
Screening tent|screen|field_wash_station|Follow the abandoned wash queue between screens to the evacuation register.
"""
BRIEF = {r: (a, landmark, text) for r, a, landmark, text in
         (line.split('|') for line in BRIEFS.strip().splitlines())}

HOMES = ('Cottage', 'Home', 'Duplex', 'Trailer')


@lru_cache(None)
def envelope(name):
    """Conservative box around the model and its authored collision."""
    spec = KIT.get(name) or PROPS[name]
    lo, hi = spec['min'].copy(), spec['max'].copy()
    for center, size, *_ in spec.get('boxes', spec.get('cols', [])):
        for axis in range(3):
            lo[axis] = min(lo[axis], center[axis]-size[axis]/2)
            hi[axis] = max(hi[axis], center[axis]+size[axis]/2)
    return ([round(hi[i]-lo[i], 3) for i in (0, 2, 1)],
            [(lo[i]+hi[i])/2 for i in (0, 2)])



def plan_room(unit, index, primary, variant, *, revised=True):
    """Fit out the actual workstations first. Leave unused floor space alone."""
    i, role, _, _, w, d, h, _, _ = unit
    style, special, purpose = BRIEF[role]
    air = role in ('Hangar', 'Maintenance')
    house = role in HOMES
    # Clear half-width and depth, measured from inside finish.
    u, v = w/2-.49, d/2-.49
    fit, taken, walls = [], [], []
    ceiling = (2.82 if house else 3.65 if style in
               ('home','quarters','archive','watch','diner','cold','ward','lab','refuge')
               else h-.12)
    if h >= 8 and not air:
        ceiling = 4.9 if style in ('archive','watch','ward','lab','refuge','screen') else h-.12
    ceiling = min(ceiling, h-.1)
    if revised and not house:
        if style in ('watch', 'archive', 'ward', 'screen', 'lab', 'cold', 'store', 'diner', 'quarters', 'refuge'):
            ceiling = min(ceiling, 3.38 if style in ('quarters','diner','archive') else 3.62)
            # Keep the soffit above the existing tall vehicle-height portals.
            if h >= 8:
                ceiling = 4.75

    def reserve(x, z, width, depth):
        taken.append((x, z, width/2, depth/2))

    def wall(x1, z1, x2, z2):
        # A fitted partition with skirting and a cap, separate from the shell.
        width, depth = abs(x2-x1) or .14, abs(z2-z1) or .14
        x, z = (x1+x2)/2, (z1+z2)/2
        walls.append([round(t,3) for t in (x,z,width,depth)])
        reserve(x,z,width,depth)

    def place(name, x, z, yaw=0, clearance=.055):
        (dx, dz, height), centre = envelope(name)
        c, s = abs(math.cos(math.radians(yaw))), abs(math.sin(math.radians(yaw)))
        a, b = (dx*c+dz*s)/2, (dx*s+dz*c)/2
        if (height > ceiling-.07 or abs(x)+a > u or abs(z)+b > v or
                abs(x)-a < (5 if air else .96) or
                any(abs(x-p) < a+r+clearance and abs(z-q) < b+t+clearance for p,q,r,t in taken)):
            return False
        ox, oz = offset(x, z, -centre[0], -centre[1], -yaw)
        fit.append([name, ox, oz, yaw])
        reserve(x,z,2*a,2*b)
        return True

    def against(name, side, z, inset=.06):
        depth = envelope(name)[0][1]
        return place(name, side*(u-depth/2-inset), z, -90*side)

    def bank(name, side, z, count, gap=.12):
        pitch = envelope(name)[0][0]+gap
        for k in range(count):
            against(name,side,z+pitch*(k-(count-1)/2))

    # Reserve access to both crate lids and the front of the evidence station.
    # A household packed by the exit. Put the bus driver's dispatch case
    # between the bed and the wardrobe, on the private side of the hall.
    stores = [1.03-w/2, .32*d, 84] if house else [-.29*w, .32*d, 0]
    courier = [-.39*w,-.32*d,90] if house else [.33*w,-.33*d,0]
    reserve(*stores[:2], 1.1 if house else 2.2, 1.55 if house else 2.1)
    if primary:
        reserve(*courier[:2], 1.6 if house else 2, 1.9 if house else 2.1)
        if i in EVIDENCE:
            reserve(.32*w, d/2-1.75, 1.85, 2.1)

    if house:
        # The private rooms flank a clear through hall. A second door
        # leads to the laundry and repair shop without crossing the bath.
        split = -1.1 if role != 'Trailer' else -2.2
        small = role == 'Trailer'
        for side in (-1,1):
            if revised and not small and side == 1:
                wall(1.19,split,5.12,split)
                wall(6.62,split,u+.04,split)
                wall(4.90,-v-.04,4.90,split-.07)
            else:
                wall(side*1.19,split,side*(u+.04),split)
            wall(side*1.12,-v-.04,side*1.12,split-2.57)
            wall(side*1.12,split-1.03,side*1.12,split+.07)
        bed = 'bed_single' if small or variant%3==1 else 'bed_double'
        bx = -(u+1.19)/2
        place(bed,bx,1.13-v)
        place('nightstand',bx+1.19,.36-v)
        if not small:
            against('wardrobe',-1,split-1.16)
            if role=='Duplex':
                place('bed_single',1.9-u,1.13-v)
        if revised:
            household = index % 4
            place('bathroom_cabinet',2.02,.35-v)
            place('toilet',3.43,.42-v)
            place('bathtub',4.04 if small else 4.29,split-1.03,180)
            place('dresser',bx,split-.46,180)
            if small:
                # A trailer shares the washroom with a narrow laundry.
                against('washer',1,-5.65)
                against('laundry_basket',1,-6.43)
                against('wardrobe',-1,-4.83)
                against('shelf_metal',1,4.4)
                against('bicycle',-1,7.94)
                against('pantry_cabinet',-1,-1.04)
                place('dining_table',-2.31,5.60,90)
            else:
                place('washer',5.43,.42-v)
                place('laundry_basket',6.09,.46-v,1,clearance=.03)
                against('shelf_metal',1,2.39-v)
                if household in (0,1):
                    place('workbench',u-1.05,.41-v)
                    place('bicycle',u-1.03,split-.63,178)
                    place('vacuum_cleaner',5.29,split-1.18,95)
                else:
                    place('drying_stand',u-1.09,.54-v)
                    place('ironing_board',u-.63,split-1.05,90)
                    place('laundry_basket',5.38,split-1.01,90)
                if role == 'Duplex':
                    # A light divider creates a screened recess for the twin
                    # bed without closing off either sleeper's exit.
                    wall(-7.68,-v-.04,-7.68,-v+2.71)
                    place('nightstand',-10.16,.37-v)
                    place('wardrobe',-2.78,-v+.43)
                    place('bench',-7.24,split-.49,180)
                elif household==0:
                    place('cot',-2.14,1.13-v)
                    against('folded_camp_chair',-1,-v+1.2)
                elif household==2:
                    place('military_locker',-2.17,-v+.39)
                    place('military_locker',-2.93,-v+.39)
                elif household==3:
                    place('detached_drawer',bx-1.42,split-.74,154)
                    place('suitcase',-u+.67,-v+2.3,43)
                place('pantry_cabinet',-u+4.89,split+.46)
                place('desk',-u*.56,v-.46,180)
                place('dining_chair',-u*.55,v-(1.93 if household==3 else 1.26),42 if household==3 else -13)
                if household==1:
                    place('child_backpack',-u*.56-.97,v-.56,135)
                if household==2:
                    place('radio_cabinet',-u*.56-1.25,v-.46,180)
                place('bench',-2.14,v-.48,180)
                if household==0:
                    place('pet_carrier',-3.58,v-.46,174)
                    place('food_box',-2.67,split+.46)
                    place('food_box',-2.33,split+1.08,12)
        else:
            place('bathroom_sink',2.04,.36-v)
            place('toilet',3.21,.46-v)
            against('bathtub',1,split-1.32)
            if not small:
                against('bathroom_cabinet',1,1-v)
        if not small:
            place('kitchen_counter',-u+1.36,split+.54)
            place('stove',-u+3.08,split+.54)
            place('fridge',-u+3.95,split+.54)
        if small:
            against('kitchen_counter',-1,1.2)
            against('fridge',-1,3.15)
        else:
            place('dining_table',-u*.52,split+2.76,90 if variant%2 else 0)
        # TV faces the sofa, with clearance on the hall side. The last
        # occupant pulled a chair out toward the open front door.
        seat = u-4.68 if revised else min(3.6,u*.46)
        z = split+3.58
        if small:
            against('sofa',1,z)
            place('coffee_table',u-1.86,z,90)
            against('makeshift_stove',1,v-2)
        elif variant%3 == 1 and not revised:
            place('sofa',u*.54,split+.74)
            place('coffee_table',u*.54,split+2.12)
            place('tv_stand',u*.54,split+4.59,180)
            against('bookshelf',1,split+1.28)
        else:
            against('tv_stand',1,z)
            place('sofa_red' if revised and household==3 else 'sofa',seat,z,90)
            place('coffee_table',seat+1.42,z,90)
            place('armchair',u-1.12 if revised else u-1.55,z-2.12,-42 if revised else 21)
            against('bookshelf',1,z+2.37)
        if revised and not small:
            place('nightstand',seat,z+1.44,90)
            place('bookshelf',2.45,split+.36)
    else:
        # Leave the wide route from apron to service road open. Other ranges
        # are divided by the rooms' actual use, never by a scatter pass.
        if style in ('watch','archive','lab','ward','refuge','store','cold','screen') and w>22:
            for side in (-1,1):
                end = max(3.5, u*.34)
                z = side*v*.36
                wall(side*end,z,side*(u+.04),z)
                if u-end>6 and style in ('watch','archive','ward','lab'):
                    wall(side*end,z+side*.07,side*end,z+side*v*.33)
        if role == 'Hangar':
            special = ['military_truck','forklift','vehicle_chassis','engine_hoist'][variant]
        if role == 'Barracks':
            special = ['military_locker','radio_cabinet','weapon_rack'][variant]
        if role == 'Screening tent':
            special = ['field_wash_station','gurney','nurse_station'][variant]
        if role == 'Stripping bay':
            special = ['vehicle_chassis','engine_hoist','hydraulic_press','forklift'][variant]
        if role == 'Headquarters':
            # Sitrep desks look out from the watch floor. Servers stand
            # behind the back partition, segregated from the public counter.
            place(special,-13.8,3.2,90)
            for x in (-6,-8.32,-10.64):
                place('office_desk' if revised else 'control_console',x,1.0)
                place('chair',x,2.03,184 if x==-6 else 180)
            place('reception_desk',-6.55,8.42)
            place('office_desk',-12,8.2,180)
            place('radio_cabinet',-16.7,5.8,90)
            for n in range(5):
                place('server_rack',-10-n*.86,-v+.82)
            for n in range(3):
                place('kit_inst_partition_glazed_240_h334',5.3+n*2.4,-1.1,clearance=-.001)
            place('conference_table',8.4,-5.3)
            place('whiteboard',8.4,-v+.58)
            for x in (14,17.4,20.8):
                if place('office_desk',x,-6.5):
                    place('chair',x,-5.41,180)
            bank('filing_cabinet',1,-6.1,7)
            bank('steel_locker',-1,2.4,5)
            bank('filing_cabinet',-1,-v*.68,6)
        elif style in ('watch','archive'):
            if special=='computer_workstation':
                # The CRT is a desk accessory. Give its host the reservation.
                if place('office_desk',-u*.55,.25):
                    place('chair',-u*.55,1.34,182)
            else:
                place(special,-u*.55,.25)
            bank('filing_cabinet',1,-v*.48,4)
            bank('steel_locker',-1,v*.21,2)
            if style == 'archive':
                for k in range(int((u-3)/3.6)):
                    for n in range(3):
                        place('metal_shelving',3.1+k*3.6,1.8-n*1.3,-90)
            for k in range(max(1,int((u-1)/3.8))):
                x = 2.82+k*3.35
                if place('office_desk',x,-v*.63):
                    place('chair',x,-v*.63+1.1,185 if k==0 else 180)
            if not place('reception_desk',-4.5,v*.54) and i!=0:
                place('reception_desk',-3.09,v*.29)
            if role in ('Radio shack','Control tower','Range control','Dispatch'):
                for n in range(3):
                    place('server_rack',-2.4-n*.84,-v+.75)
            against('water_cooler',1,v*.65)
        elif style in ('ward','screen','lab','cold'):
            place(special,-u*.52,.2,42 if revised and role=='Evacuation ward' else 90)
            place('office_desk' if role=='Cold store' else 'lab_bench' if style=='lab' else 'nurse_station',-4.8,v*.51)
            for side in (-1,1):
                bank('medical_cabinet',side,-v*.64,3)
                if style in ('ward','screen'):
                    # The cart stays at the foot, a curtain between patients.
                    for j in range(max(1,int((u-2.7)/3.5))):
                        x = side*(3.0+j*3.5)
                        z = -side*(v*.36+1.28)
                        place('hospital_bed' if style=='ward' else 'cot',x,z,180 if side<0 else 0)
                        place('privacy_screen',x+side*1.4,z,90)
                    place('medical_cart',side*4.4,-side*v*.19,side*8)
                    against('scrub_sink',side,v*.57)
                    if role=='Intake':
                        for n in range(4):
                            place('decon_shower',side*(5+n*2.53),-side*v*.76,180 if side<0 else 0)
                else:
                    bank('pharma_fridge',side,v*.71,3)
                    for j in range(max(1,int((u-2.6)/4.1))):
                        x = side*(3.2+j*4.1)
                        place('lab_bench' if style=='lab' else 'metal_shelving',x,-side*v*.51,180 if side<0 else 0)
                        if style=='lab':
                            place('lab_fume_hood',x,.64-v)
            if style=='ward':
                place('exam_lamp',-u*.52,1.85,90)
                place('patient_monitor',-u*.52,-1.4,90)
        elif style in ('quarters','refuge'):
            ablutions = revised and role=='Barracks'
            if ablutions:
                place(special,-20,2.45,90)
            else:
                place(special,3.2,v*.48)
            if role=='Motel':
                for side in (-1,1):
                    for j in range(int((u-2)/6.2)):
                        x = side*(2.4+j*6.2)
                        wall(x,-v-.04,x,1.2)
                        place('bed_double',x+side*2.35,-v+1.25)
                        place('nightstand',x+side*3.75,-v+.48)
                        place('dresser',x+side*5.67,-2.7,-90*side)
            elif role=='Chapel':
                for side in (-1,1):
                    for row in range(6):
                        for j in range(3):
                            place('bench',side*(2.41+2*j),-6.5+2.45*row,180)
                    bank('cot',side,v*.46,4,1.1)
            else:
                for side in (-1,1):
                    bed = 'bed_single' if style=='quarters' else 'cot'
                    for j in range(int((u-1.6)/2.85)):
                        x = side*(2.55+j*2.85)
                        place(bed,x,-v+1.23)
                        if style=='quarters':
                            place('military_locker',x+side*1.02,-v+.48)
                            if not ablutions or side < 0:
                                place(bed,x,v-1.23,180)
                        else:
                            place('privacy_screen',x,-v+3.18)
                    bank('steel_locker' if style=='quarters' else 'bench',side,0,3)
                place('dining_table',-u*.42,0)
                place('bench',u*.48,.4)
        elif style in ('diner','store'):
            if style=='diner':
                against('kitchen_counter',-1,0)
                against('fridge',-1,-2)
                place(special,-u*.56,-v*.42)
                place('checkout',-u*.51,.28)
                for side in (-1,1):
                    for j in range(max(1,int((v-1)/3.5))):
                        place('diner_booth',side*(u-1.35),v-2.1-j*3.3,-90*side)
                for x in (3.4,7.5,11.6):
                    place('dining_table',x,-v*.43)
                    place('dining_table',x,v*.34)
            else:
                place(special,-3.7,v*.59)
                for side in (-1,1):
                    bank('fridge',side,-side*v*.6,4)
                    for col in range(max(1,int((u-2)/4.2))):
                        x = side*(3.29+col*4.2)
                        for row in range(max(1,int(v*.48))):
                            place('store_shelf',x,-v*.52+row*2.28,-90*side)
                place('shopping_cart',4.6,v*.65,13)
        elif style in ('motor','apron','work','depot','armory'):
            # Full scale repair lines, wheel and tool bays and a return aisle
            # behind the pallet racks. Rollers and jacks flank the vehicle.
            x = -u*.53
            place(special,x,0,90 if special=='military_truck' else 0)
            if style in ('motor','apron','work'):
                place('tool_trolley',x+2.65,.88,-11)
                place('floor_jack',x-2.26,-1.35,90)
                if air:
                    place('engine_hoist',x+3.1,5.6,125)
                    place('military_truck',-x,-v*.28,90)
                    place('forklift',-x-3,v*.36,14)
                for side in (-1,1):
                    bank('industrial_workbench',side,-v*.43,3)
                    bank('tool_chest',side,-v*.43+4.7,2)
                    bank('tire_stack' if style!='work' else 'metal_shelving',side,v*.56,4)
                for k in range(max(1,int((u-2)/5))):
                    if revised and air and 3.3+k*4.22 < 17:
                        continue
                    place('rack_pallet' if h>=6 else 'metal_shelving',3.3+k*4.22,.82-v)
                if role in ('Motor pool','Transport','Tow','Tires'):
                    place('car',u*.45,0)
                    place('engine_hoist',u*.45,3.54,180)
            elif style=='depot':
                for side in (-1,1):
                    for col in range(int((u-1)/5.9)):
                        for row in range(int((v-3)/3.5)):
                            place('rack_pallet',side*(4.8+5.9*col),-v+2.71+3.32*row,-90*side)
                    for j in range(4):
                        place('ammo_pallet',side*(4.2+j*1.42),v*.64)
            else:
                for side in (-1,1):
                    bank('military_locker',side,0,6)
                    for n in range(max(1,int((u-1)/3.4))):
                        x = side*(2.8+n*3.4)
                        place('weapon_rack',x,v-.53,180)
                        place('industrial_workbench',x,-v*.54)
                place('ammo_pallet',3,-v*.14,5)
        elif style in ('power','plant'):
            place(special,-u*.49,0)
            for side in (-1,1):
                bank('switchgear_cab' if style=='power' else 'industrial_workbench',side,v*.22,3)
                machines = {'Laundry':'washer','Crusher':'conveyor_section','Filter hall':'water_filtration',
                            'Exhaust':'industrial_fan','Pumps':'water_pump','Wash':'compressor_unit',
                            'Battery':'battery_bank','Kiln':'pressure_vessel','Generators':'generator'}
                for n in range(max(1,int((u-1)/4))):
                    place(machines.get(role,'transformer'),side*(3.4+4*n),-v*.59)
                place('control_console',side*3.1,v*.61,180)
        else:
            raise ValueError(role)
    room = dict(id=f'B{index:03}', style=style, purpose=purpose, ceiling=ceiling,
                fittings=fit, walls=walls, stores=stores, courier=courier)
    if revised:
        room['revised'] = True
        room['approach'] = approach(unit,room,index)
        if i in (9, 13) or style in ('ward','screen','lab','cold','store','diner','refuge'):
            import facility
            facility.fit(role,style,u,v,place,wall,reserve,variant,taken,fit)
        elif i == 0:
            import duty
            extra = duty.fit(role,style,u,v,place,wall,reserve,variant,taken,fit,index)
            if extra:
                room['duty'] = extra
        if (i!=0 and not house and (i not in (9,13) or role in ("Guard","Exhaust"))):
            import service
            service.fit(role,style,u,v,place,against,fit,variant)
    assert fit, role
    return room, taken


def design_rooms():
    seen, variants = set(), Counter()
    for index, unit in enumerate(design()[0]):
        i, role = unit[:2]
        if not unit[-1]:
            continue
        room, boxes = plan_room(unit, index, i not in seen, variants[role])
        variants[role] += 1
        seen.add(i)
        yield unit, room, boxes


def cutouts(unit, boxes):
    _, _, x, z, _, _, _, a, _ = unit
    for u, v, dx, dz in boxes:
        yield rect(*offset(x, z, u, v, a), 2*dx, 2*dz, a)
