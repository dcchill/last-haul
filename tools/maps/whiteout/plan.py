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
    Site("C04", "Decontamination annex", -55,-325,150,20,15,"S",4,(
        "Dirty change, showers, clean change, disposal",)),
    Site("D01", "Thermal exchange hall", 0,184,88,65,35,"E",7,(
        "Shift desk, exchanger nave, pump line, filters, service descent",
        "North manifold, inspection gallery, return catwalk, south platform")),
    Site("D02", "Cooling array", 71,181,84,45,35,"W",0,()),
    Site("D03", "Coolant distribution", -45,112,106,30,20,"W",6,(
        "Pressure room, distribution headers, testing and spares",)),
    Site("D04", "Mechanical control", -42,222,93,20,15,"E",4,(
        "Mechanical workshop, plant records, changing",
        "Control gallery, watch desk, incident room")),
    Site("E01", "Security headquarters", 7,-16,105,40,25,"E",4,(
        "Security reception, detention, medical, lockers, controlled store",
        "Briefing, surveillance, operations, administration")),
    Site("E02", "Response garage", -5,46,107,30,20,"E",6,(
        "Empty response bays, inspection trench, parts cage, dirty lockers",)),
    Site("E03", "Main checkpoint", 236,484,17.5,12,10,"W",4,(
        "Gate desk, document pass, inspection store",)),
    Site("E04", "Research checkpoint", -97,-91,144,10,8,"W",4,(
        "Identity desk, waiting bench, seal store",)),
    Site("E05", "Summit checkpoint", -308,-184,204,10,8,"W",4,(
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
    Site("F04", "Medical clinic", 335,87,10.5,25,20,"W",4,(
        "Triage, treatment, pharmacy, consulting",
        "Recovery ward, isolation, nurse base, linens")),
    Site("F05", "Recreation center", 264,32,13,30,20,"E",4,(
        "Gym, games room, changing, reading lounge",)),
    Site("F06", "Laundry and utilities", 338,183,10,18,12,"W",4,(
        "Soiled intake, laundry, pressing, clean issue",)),
    Site("F07", "Warming shelter", 210,80,17,12,10,"E",4,(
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
    Site("H02", "Backup generator hall", 393,-331,12,35,25,"W",7,(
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
                     (211,229,13),(218,194,14),(230,137,14),(236,80,15.5),
                     (243,8,14),(270,-67,13),(304,-117,16),(336,-177,14),
                     (347,-253,10.5),(353,-303,11),(358,-350,13),(354,-420,16.5)],
    "Dam road": [(347,-253,10.5),(361,-275,10.4),(387,-282,7),(434,-290,5),(488,-303,4)],
    "Staff loop": [(211,229,13),(270,207,11),(303,196,11),(305,142,11),
                   (303,70,11.5),(300,20,11.7),(287,-3,12),(243,8,14)],
    "East switchback": [(216,395,16),(182,400,20),(150,372,25),(144,311,29),
                        (158,239,37),(168,184,43),(158,132,46),(150,82,49),
                        (142,18,54),(136,-85,66),(144,-161,76),(150,-237,85),
                        (178,-303,93),(172,-376,103),(148,-412,109),
                        (120,-388,113),(98,-350,118)],
    "Plant road": [(98,-350,118),(94,-310,121),(80,-253,121),(65,-170,116),
                   (53,-96,109),(48,-16,105),(52,46,104.5),(46,82,99.2),
                   (38,112,94.8),(36,168,86.5),(36,184,86.6),(40,237,90),
                   (36,284,94),(34,322,96),(26,355,97),(14,373,98),(-9,387,99),
                   (-43,370,100),(-76,316,101)],
    "Research climb": [(-76,316,101),(-103,262,105),(-118,193,109),(-126,112,115),
                       (-124,51,123),(-124,-26,134),(-126,-92,143.5),(-127,-182,153),
                       (-137,-268,154),(-149,-332,163),(-141,-396,172),(-151,-459,181),
                       (-209,-484,189),(-250,-438,189),(-275,-419,191),(-291,-372,193),
                       (-296,-320,195),(-322,-265,199),(-340,-196,204),(-344,-139,208),
                       (-345,-71,209),(-345,-40,212.5)],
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

# Swept walks from a road, junction or neighbouring yard, in x, z, y metres.
# Keep a landing at each threshold. The longer cross-slope trails gain
# height on traverses with room to turn at each end of the bench.
WALKS = {
    "A01": [(-145,-422,175.7),(-154,-422,176),(-168,-416,178),(-186,-400,181),
            (-197,-373,185.5),(-202,-346,190),(-206,-327,193),(-208,-318,194),(-220,-318,194)],
    "A02": [(-322,-264,199),(-314,-264,199),(-300,-264,198)],
    "Executive west": [(-296,-318,195),(-286,-318,195),(-266,-318,194)],
    "B01": [(-346,-68,209.3),(-352,-68,209),(-366,-68,207),(-368,-68,207)],
    "B02": [(-346,-40,212.5),(-346,-34,212.5),(-350,-22,214)],
    "B03": [(-344,-84,208.8),(-336,-84,209),(-308,-84,210)],
    "B04": [(-346,-40,212.5),(-356,-39,212),(-384,-36,210),(-400,-24,208),(-404,-22,208)],
    "C01": [(-127,-182,153),(-110,-182,153),(-92,-182,153)],
    "C02": [(-137,-268,154),(-128,-268,154),(-109,-271,152),(-98,-268,151),(-90,-268,151)],
    "C03": [(78,-244,120.5),(69,-246,121),(55,-256,123.5),(46,-275,127),
            (40,-296,131),(34,-306,133),(24,-310,135),(20,-310,135)],
    "C04": [(-55,-300,151),(-55,-314,150)],
    "D01": [(36,184,86.6),(31,184,86.7),(22,184,88),(20,184,88)],
    "D02": [(36,178,86.6),(42,180,86.5),(48,192,84.3),(56,194,84)],
    "D03": [(-126,112,115),(-118,112,115),(-104,117,113),(-90,120,110.5),
            (-75,116,108),(-62,112,106),(-58,112,106)],
    "Plant traverse": [(-32,112,106),(-26,112,106),(-12,108,103.4),(8,105,99.7),
                       (23,108,96.7),(32,112,94.8),(38,112,94.8)],
    "D04": [(-103,262,105),(-95,260,105),(-80,259,102),(-70,250,99.5),
            (-64,237,96.8),(-59,226,94.5),(-52,222,93),(-50,222,93)],
    "Control link": [(-32,222,93),(-30,222,93),(-14,222,88),(-10,222,88),(-10,218,88)],
    "E01": [(48,-16,105),(36,-16,105),(22,-16,105)],
    "E02": [(52,46,104.5),(44,46,104.5),(25,46,106),(12,46,107),(8,46,107)],
    "E03": [(210,484,17.9),(216,484,18),(228,484,17.5)],
    "E04": [(-126,-92,143.5),(-120,-92,143.5),(-104,-92,144)],
    "E05": [(-342,-184,204.8),(-334,-184,204.6),(-316,-184,204)],
    "F01": [(304,97,11.3),(298,97,11.3),(282,97,13)],
    "F02": [(304,132,11.1),(326,132,10)],
    "F03": [(304,160,11),(286,160,11)],
    "F04": [(304,87,11.4),(322,87,10.5)],
    "F05": [(300,32,11.65),(294,32,11.65),(278,32,13)],
    "F06": [(304,182,11),(328,183,10)],
    "F07": [(236,80,15.5),(230,80,15.5),(218,80,17)],
    "G01": [(216,326,13.6),(238,326,13)],
    "G02": [(216,392,15.9),(244,392,15)],
    "G03": [(212,254,13),(238,254,12)],
    "G04": [(34,322,96),(28,322,96),(19,324,97),(10,322,98),(6,322,98)],
    "G05": [(294,200,11),(296,228,12),(302,260,14),(312,267,14)],
    "H01": [(348,-248,10.7),(354,-248,10.7),(375,-250,8),(396,-248,5),(400,-248,5)],
    "H02": [(356,-330,12.15),(364,-330,12.15),(378,-330,12)],
    "H03": [(336,-177,14),(327,-180,14.2),(322,-194,16),(317,-218,20.6),
            (316,-222,21),(316,-248,21)],
    "H04": [(454,-296,4.6),(454,-322,5)],
    "H05": [(354,-420,16.5),(360,-420,16.5),(370,-420,16)],
    "East traverse": [(150,82,49),(156,82,49),(159,71,47),(169,43,41.5),
                      (176,14,36),(181,2,33.5),(189,-2,32),(199,9,29.4),
                      (210,40,23.3),(215,64,18.7),(219,70,17.5),(220,80,16.75)],
    "Switchback cut": [(150,82,49),(142,82,49),(136,72,51),(126,28,59.5),
                       (120,14,62),(113,12,63),(106,24,65.5),(100,84,77),
                       (90,135,87),(83,146,89),(76,144,90),(69,132,92.5),
                       (61,93,98.5),(54,82,99.2),(46,82,99.2)],
    "Garage link": [(46,82,99.2),(37,82,99.2),(15,78,103),(-2,70,106),(-6,66,107)],
    "Research link": [(-126,-92,143.5),(-134,-92,143.5),(-146,-100,146),(-160,-141,154),
                      (-171,-180,161.5),(-180,-190,164),(-189,-188,165.5),
                      (-198,-174,168.5),(-216,-112,180.5),(-234,-54,192),
                      (-244,-42,195),(-255,-41,197.2),(-267,-51,200.3),
                      (-270,-76,205.3),(-276,-90,208.3),(-285,-90,210),(-290,-84,210)],
}

# A single short stair between the control workshop and the exchange yard.
STAIR_START = {"Control link": 1}
