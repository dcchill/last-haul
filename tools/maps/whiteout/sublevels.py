"""Authored buried stations and riser register. Stair mouths face local north
unless they extend an existing headquarters or research stair. Codes name the
level and a fixed, human-readable station number.
"""
from dataclasses import replace
from plan import Site, SITES
from rooms import WINGS

# Each station fits between a pair of permanent bulkheads. Rows run from
# transfer north toward the cooling and maintenance approach in the south.
# A public stair and freight cross the technical levels at opposite ends.
PROGRAM = {
    "B1": [
        ("Transfer", "Freight check, Freight store / Gear, Delivery, Receipts / Shift lockers, Foreman / Truck manifest, Sorting"),
        ("Emergency shelter", "Bunks, Quiet / Kitchen, Dry food / Sanitation, Wash / Clinic, Pharmacy / "
                              "Family beds, Staff / Missing persons, Registry / Water, Laundry / Assembly, Seating"),
        ("Cable distribution", "Relays, Test rig / Feeder boards, Spares / Conduits, Parts / Break room, WC / "
                               "Technician, Drafting / Instruments, Inspection / Switches, Metering / Repair, Cable store"),
        ("Air return", "Fan chamber / Filtration / Air monitoring, Isolation / Change, WC / "
                       "Heat recovery / Control, Watch / Extractors / Filters, Seal store"),
        ("Cold stores", "Cool store, Inventory / Refrigeration / Unloading, Cold change / Overflow, Ice making / "
                        "Rations, Issue / Kitchen supplies / Emergency stores / Stock rotation, Office"),
        ("Machine shop", "Tool issue, Measuring / Workbench, Fitting / Milling / Heavy repair / "
                         "Foreman, Records / Lubricants, PPE / Part racks, Freight / Service bay"),
        ("Plant maintenance", "Pipe stock, Swing shift / Cart service, Repair / Intake, Laundry / Distribution, Workbench"),
        ("Heating", "Water heaters / Heat distribution / Plumbing, Stores / Control, Logs / "
                    "District header / Pressure vessels / Bypass service, Tools / Relief pumps, Inspection")
    ],
    "B2": [
        ("Intake isolation", "Medical screening, Custody / Reception, Patient kit / Medical transfer, Intake / Laundry, Dirty change"),
        ("Treatment", "Emergency ward, Nurse / Triage, Charts / Treatment 1, Consult / Treatment 2, Family / "
                      "Scrub, Monitoring / Dispensary, Pharmacy / Isolation 1, Visitor / Isolation 2, Recovery"),
        ("Containment", "Decon, Observation / Isolation ward, Control / Waste, Service / Interviews, WC / "
                        "Clean change, Dirty change / Lost property, Registry / Ward, Ante room / Evacuation, Check"),
        ("Cold archive", "Cryogenic storage / Freezer hall / Observation, Frost kit / Sample log, Return / "
                         "Cold records, Guard / Cabinets, Technician / Release, Receiving / Inspection, Secure intake"),
        ("Robotics", "Mobile platforms / Actuators / Robotics, Review / Calibration, Checking / "
                     "Test hall / Assembly / Inspection, Lockers / Equipment, Diagnostics"),
        ("Research archives", "Index, Release / Archive A / Reading room, Desk / Classification, WC / "
                              "Records B, Evidence / Intake, Screening / Photography, Copies / Staff, Storage"),
        ("Clinical observation", "Observation 3, Watch / Recovery, Nurse / Treatment 3, Office / Treatment 4, Reports / "
                                 "Night watch, Rest / Records, Consult / Patient dayroom, Dining / Ward, Discharge"),
        ("HELIX annex", "Abandoned laboratory / Returns, Holding / Clean entry, Briefing / Containment, Interlock / "
                        "Damaged isolation, Observation / Sample transit, Office / Evacuation, Gear / Incident command, Triage"),
        ("Prototype vaults", "Restricted vault / Secure inventory / Analysis, Records / Hardware issue, Sign out / "
                             "Engineering, Prototype / Fabrication / Test bay, Archive / Review room, Recovery"),
        ("Researcher refuge", "Bunks, Cots / Showers, Toilets / Lockers, Change / Clean stores, Water / "
                              "Emergency clinic / Radio, Roll call / Mess, Food / Waiting, Evacuation")
    ],
    "B3": [
        ("Maintenance automation", "Service dispatch, Control / Robot stores, Dock / Mechanisms, Calibration / Secure hardware, Spares"),
        ("Core Hall Alpha", "Compute A01 / Compute A02 / Network trays / Memory, Service / "
                            "Liquid cooling / Diagnostics, Records / Core A03 / Core A04"),
        ("Network nexus", "Main distribution / Fiber vault / Network watch*1.8, Console / Links, Index*.6 / "
                          "Clock, Timing*1.65 / Relay*.7, Switches*1.7 / Patch field / Transfer, Equipment"),
        ("Core Hall Beta", "Compute B01 / Compute B02 / Cooling / Memory, Inspection / "
                           "Pilot racks, Service / Redundancy / Core B03 / Core B04"),
        ("Memory vaults", "Memory 1 / Memory 2 / Inventory, Guard / Media, Recovery / "
                          "Secure storage / Spare units / Checksums, Control / Exchange, Handler"),
        ("Core Hall Gamma", "Compute G01 / Compute G02 / Transfer, Staging / Cooling / "
                            "Redundancy / Hardware service, Tools / Core G03 / Core G04"),
        ("Cooling distribution", "Liquid return, Sensors / Supply, Balancing / Thermal control, Operations / Observation, Maintenance")
    ]
}

HEIGHT = {"B1":72, "B2":64, "B3":56}
PITCH = {"B1":5, "B2":5, "B3":6}
POSITIONS = [(0,46),(-39,46),(0,92),(-39,92),(0,138),(-39,138),(0,184),(-39,184),(-78,92),(-78,138)]
BANK = {
    "A00": "Mechanical room, Controls / Emergency stores, Dry kit / Classified archive, Check out / "
           "Utility feed, Service / Guard, Muster / Aid, Shower / Bunker reception, Visitors / Shelter, Communications",
    "C00": "Restricted entry, Quarantine / Research archive / Custody, Records / Intake, Security / "
           "Clean observation / Damaged ward, Stores / Emergency clinic / Evacuation, Lockers"
}


def add_workings(entries, plans, floor, row, wall, opening):
    for level,program in PROGRAM.items():
        for j, (title,groups) in enumerate(program):
            x,z = POSITIONS[j]
            code = level+"-"+str(j+1).zfill(2)
            s = Site(code,title,x,z,HEIGHT[level],39,46,"S",PITCH[level],(groups,))
            entries[code] = s
            if j in [0,6]:
                # Open transfer lobby at each landing. The south headwall
                # separates freight from the pair of smaller work wings.
                d = dict(y=0,h=s.pitch,rooms=[],cuts=[],stairs=[],guard=[],walls=[])
                names = groups.split("/")
                for i, (low,high) in enumerate([(-19.25,-2),(2,19.25)]):
                    row(d,names[i], low,high,-22.75,-6,1)
                    row(d,names[2+i], low,high,10,22.75,-1)
                    side = -2 if not i else 2
                    wall(d,1,side,-22.75,-6)
                    wall(d,1,side,10,22.75)
                d["station"] = True
            else:
                d = floor(s,0,groups.split("/"))
                d["walls"] = [w for w in d["walls"] if w[4]<.27]
            for axis,half,len2 in [(0,23,19.5),(1,19.5,23)]:
                for sign in (-1,1):
                    neighbor=(x+sign*39*axis,z+sign*46*(1-axis))
                    passages = [opening(0,2.6,"pass")] if neighbor in POSITIONS[:len(program)] else []
                    wall(d,axis,sign*(half-.14),-len2+.28*axis,len2-.28*axis,passages,.28)
            d["level"] = level
            plans[code] = [d]

    # B1 refuge shared by the executive building and its separately surveyed
    # shelter. The research wing has an isolated restricted B2 receiving suite.
    for code in ("A00","C00"):
        main = code[0]+("01" if code=="A00" else "02")
        s = replace(SITES[main],code=code,name="Executive services" if code=="A00" else "Restricted receiving",
                    y=187 if code=="A00" else 143,pitch=4,programme=(BANK[code], BANK[code]))
        d = floor(s,0,BANK[code].split("/"))
        d["stairs"] = []
        for w in d["walls"]:
            if w[4]>.27:
                w[5] = [opening(0,2.0,"pass")] if code=="A00" and w[0]==0 and w[1]<0 else []
        d["level"] = "B1" if code=="A00" else "B2"
        entries[code] = s
        plans[code] = [d]
    s = SITES["A03"]
    d = floor(s,0,WINGS["A03"][0].split("/"))
    d["level"]="B1"
    for w in d["walls"]:
        if w[4]>.27:
            w[5] = [opening(0,2.0,"pass")] if w[0]==0 and w[1]>0 else []
    entries[s.code] = s
    plans[s.code] = [d]
    shafts(entries,plans,opening)


def shafts(entries,plans,opening):
    # Each rise has space for a level 1.72 m landing. Additional, non-stop
    # landings have no links to rooms. No elevator is required for egress.
    for main,lower in [("A01","A00"),("C02","C00")]:
        surface = plans[main][0]
        d = plans[lower][0]
        for x,z,sign,h,run in surface["stairs"]:
            end=z+sign*(run+1.72)
            hole=[x-2,min(z,end)+.02,x+2,max(z,end)-.02]
            surface["cuts"].append(hole)
            d.setdefault("roof",[]).append([x-2,min(z-sign*2,end),x+2,max(z-sign*2,end)])
            d.setdefault("risers",[]).append([x,z,sign,entries[main].y-entries[lower].y,2,run])
    # E02 and D01 face east. The riser links face south and remain directly
    # beneath the same opening through every level, in survey coordinates.
    for station,main in (("01","E02"), ("07","D01")):
        surface=plans[main][0]
        x = -9-entries[main].x
        surface["cuts"].append([-6.7,x-2,-2.02,x+2])
        surface["landing"] = x
        if main=="E02":
            left = next(w for w in surface["walls"] if w[0]==1 and abs(w[1]+2)<.01)
            left[5].insert(0,opening(x+1,1.9,"stair"))
        for k,level in enumerate(("B1","B2","B3")):
            block = plans[level+"-"+station][0]
            hole = [-11,2.02,-7,6.7]
            block["roof"] = [[-11,0,-7,6.72]]
            if k!=2:
                block["cuts"].append(hole)
            rise = entries[main].y-HEIGHT[level] if k==0 else 8
            steps = 9 if rise==35 else rise//4
            block["risers"] = [[-9,2,1,rise,steps,3]]
            block["landing"] = -9
            if main=="D01":
                shaft = [6,2,10,6]
                block["roof"].append(shaft)
                if k!=2:
                    block["cuts"].append(shaft)
                block["elevator"] = True
        if main=="D01":
            surface["cuts"].append([-6,6,-2,10])
            surface["elevator"] = True
