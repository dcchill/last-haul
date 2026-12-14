"""Borealis civil schedule. East, south, finished apron above the local datum (m).
Width follows the front. Room group strings run from public to service, one per storey.
"""
from dataclasses import dataclass


@dataclass(frozen=True)
class Site:
    code: str
    name: str
    x: float
    z: float
    y: float
    width: float
    depth: float
    front: str
    pitch: float
    programme: tuple

    @property
    def size(self):
        return (self.depth, self.width) if self.front in ("W", "E") else (self.width, self.depth)


SITES = {s.code: s for s in [
    Site("A01", "Executive headquarters", -242,-318,194,65,40,"E",4,(
        "Reception, visitor screening, checkpoint, personnel, HR, interview rooms",
        "Administration, employee offices, legal, meeting suite, records",
        "Executive offices, boardroom, private lounge, strategy operations",
        "Director east overlook, secure communications, conference, classified archives")),
    Site("A02", "Visitor reception", -288,-264,198,25,18,"W",4,(
        "Shuttle desk, waiting, cloakroom, baggage, escort office",)),
    Site("A03", "Executive shelter", -272,-318,187,30,20,"E",4,(
        "Shelter, medical alcove, air filters, emergency stores",)),
    Site("B01", "Communications center", -384,-68,207,35,25,"E",4,(
        "Network interchange, maintenance, calibration, test store",
        "Radio watch, satellite control, shift lead, recording archive")),
    Site("B02", "Satellite array", -349,4,214,70,45,"N",0,()),
    Site("B03", "Weather observatory", -298,-84,210,15,12,"W",4,(
        "Forecast desk, instrument calibration, chart store",)),
    Site("B04", "Equipment shelter", -412,-22,208,12,10,"E",4,(
        "Tool issue, spare drives, cable winders",)),
    Site("C01", "Computational research", -71,-182,153,55,35,"W",4,(
        "Research administration, electronics workshop, prototype issue, repair",
        "Hardware lab, simulation lab, observation, engineering office",
        "AI development, software bullpen, secure archives, design review")),
    Site("C02", "HELIX research", -68,-267,151,60,40,"W",4,(
        "Sample intake, examination, decontamination, cold store, restricted descent",
        "Tissue analysis, research suites, observation, treatment, cryogenics")),
    Site("C03", "Materials engineering", 2,-311,135,40,30,"E",5,(
        "Receiving, fabrication, assembly, prototype store, mechanical tests",
        "Observation galleries, thermal tests, environmental tests, protective materials")),
    Site("C04", "Decontamination annex", -55,-325,147,20,15,"S",4,(
        "Dirty change, showers, clean change, disposal",)),
    Site("D01", "Thermal exchange hall", 0,184,88,65,35,"E",7,(
        "Shift desk, exchanger nave, pump line, filters, service descent",
        "North manifold, inspection gallery, return catwalk, south platform")),
    Site("D02", "Cooling array", 71,181,72,45,35,"W",0,()),
    Site("D03", "Coolant distribution", -45,112,102,30,20,"W",6,(
        "Pressure room, distribution headers, testing and spares",)),
    Site("D04", "Mechanical control", -42,222,96,20,15,"E",4,(
        "Mechanical workshop, plant records, changing",
        "Control gallery, watch desk, incident room")),
    Site("E01", "Security headquarters", 7,-16,105,40,25,"E",4,(
        "Security reception, detention, medical, lockers, controlled store",
        "Briefing, surveillance, operations, administration")),
    Site("E02", "Response garage", -5,46,107,30,20,"E",6,(
        "Empty response bays, inspection trench, parts cage, dirty lockers",)),
    Site("E03", "Main checkpoint", 236,484,16,12,10,"W",4,(
        "Gate desk, document pass, inspection store",)),
    Site("E04", "Research checkpoint", -97,-91,146,10,8,"W",4,(
        "Identity desk, waiting bench, seal store",)),
    Site("E05", "Summit checkpoint", -308,-184,202,10,8,"W",4,(
        "Ridge dispatch, access desk, emergency kit",)),
    Site("F01", "Employee dormitory", 269,97,13,45,18,"E",3.6,(
        "Residents' lobby, communal kitchen, laundry chute, twin rooms, bathrooms",
        "Twin rooms, washrooms, employee storage, television lounge",
        "Single rooms, family suite, drying room, shared kitchen")),
    Site("F02", "Senior staff apartments", 339,132,10,35,18,"W",3.6,(
        "Common lounge, two family flats, parcel shelf",
        "Senior apartments, bathrooms, galley kitchens",
        "Director accommodation, guest bedrooms, living room")),
    Site("F03", "Cafeteria", 271,160,11,35,25,"E",4,(
        "Dining, serving line, commercial kitchen, wash-up, cold pantry",)),
    Site("F04", "Medical clinic", 335,87,9.5,25,20,"W",4,(
        "Triage, treatment, pharmacy, consulting",
        "Recovery ward, isolation, nurse base, linens")),
    Site("F05", "Recreation center", 264,32,13,30,20,"E",4,(
        "Gym, games room, changing, reading lounge",)),
    Site("F06", "Laundry and utilities", 338,183,10,18,12,"W",4,(
        "Soiled intake, laundry, pressing, clean issue",)),
    Site("F07", "Warming shelter", 210,80,19,12,10,"E",4,(
        "Draft lobby, drying bench, heated refuge",)),
    Site("G01", "Main warehouse", 259,326,13,60,35,"W",7,(
        "Dock, high bay storage, bonded cage, inventory office, returns",)),
    Site("G02", "Maintenance workshop", 259,392,15,35,25,"W",6,(
        "Service bay, bench room, tool issue, spare parts",)),
    Site("G03", "Freight terminal", 254,254,12,40,25,"W",5,(
        "Freight screening, dispatch, transfer, lift, bonded store",
        "Customs files, receiving control, shift office, overlook")),
    Site("G04", "Cable car terminal", -7,321,98,30,20,"E",5,(
        "Boarding lobby, platform, service shop, control",
        "Traction machinery, brake room, guide sheaves")),
    Site("G05", "Waste processing", 323,267,14,20,15,"W",5,(
        "Sorting, decon waste, compactor, transfer",)),
    Site("H01", "Hydroelectric powerhouse", 418,-248,5,55,30,"W",6,(
        "Turbine gallery, governor room, tailrace, maintenance",
        "Inspection deck, water monitoring, control console")),
    Site("H02", "Backup generator hall", 393,-331,9,35,25,"W",7,(
        "Backup sets, exhaust duct, filters, inspection aisle",)),
    Site("H03", "Electrical substation", 298,-248,21,40,30,"E",0,()),
    Site("H04", "Fuel storage", 454,-339,5,30,25,"S",0,()),
    Site("H05", "Power control center", 381,-420,16,20,15,"W",4,(
        "Dispatch, service entry, switch room",
        "Grid monitors, dam telemetry, supervisor")),
]}

# Centreline vertices are x, z, target grade. Shared junctions are explicit.
ROADS = {
    "Freight road": [(210,600,20),(210,490,18),(216,395,16),(215,310,13),
                     (211,229,13),(218,194,14),(230,137,14),(232,80,15),
                     (243,8,14),(270,-67,13),(304,-117,16),(336,-177,16),
                     (347,-253,14),(353,-303,11),(362,-350,18),(358,-413,24)],
    "Dam road": [(347,-253,14),(361,-275,11),(387,-282,8),(434,-290,5),(488,-303,4)],
    "Staff loop": [(211,229,13),(270,207,11),(303,196,11),(305,142,10),
                   (303,70,10),(300,20,10),(287,-3,11),(243,8,14)],
    "East switchback": [(216,395,16),(182,400,20),(150,372,25),(144,311,28),
                        (139,239,32),(140,151,37),(135,66,44),(133,-10,53),
                        (134,-85,63),(148,-161,73),(156,-237,79),(203,-303,86),
                        (187,-362,93),(143,-382,99),(114,-363,103),(89,-333,108)],
    "Plant road": [(89,-333,108),(75,-253,114),(65,-170,116),(53,-96,107),
                   (44,-22,101),(41,49,95),(37,115,88),(36,184,85),(38,257,86),
                   (30,337,88),(14,373,92),(-9,387,96),(-43,370,101),(-67,316,108)],
    "Research climb": [(-67,316,108),(-83,244,113),(-96,185,117),(-111,109,124),
                       (-120,51,130),(-124,-26,140),(-126,-90,149),(-127,-176,156),
                       (-132,-267,162),(-147,-332,170),(-141,-396,179),(-151,-459,188),(-209,-484,192),
                       (-250,-438,189),(-275,-419,191),(-291,-372,193),(-296,-320,195),
                       (-322,-265,199),(-340,-196,204),(-344,-139,208),(-345,-71,209),
                       (-345,-40,211)],
}

# Only these points are insertion candidates. The final yaw faces the nearest route.
INSERTIONS = {
    "North col": (-456,-532), "Relay saddle": (-239,-528), "Snow gauge": (-100,-538),
    "Intake trail": (136,-478), "North cut": (262,-528), "Penstock": (491,-527),
    "Western firs": (-537,-376), "Old trace": (-534,-164), "Timber spur": (-522,29),
    "Survey bench": (-548,201), "Rock shelter": (-524,405), "South ridge": (-450,500),
    "Service cairn": (-198,536), "Tree line": (-34,540), "Freight verge": (161,534),
    "Moraine": (298,526), "East pass": (516,478), "Reservoir overlook": (540,206),
    "East landing": (540,-82), "Dam shoulder": (521,-303)
}

EXITS = {
    "Northern Ridge Trail": (-316,-503), "Eastern Maintenance Road": (476,-302),
    "Lower Mountain Road": (211,514), "Cable Car": (-7,321)
}
