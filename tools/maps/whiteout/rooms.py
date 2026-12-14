"""Author the room sequence of each wing, viewed from the working entrance.
Slash separates room groups, comma separates rooms. Relative frontage may be
specified as a suffix. Halls, open work floors and stair runs come from floors.py.
"""
WINGS = {
    "A01": [
        "Payroll, Personnel, Interview 1, Interview 2 / HR files, Personnel office, Staff break / "
        "Contractors, Induction, Washrooms / HR director, Interview 3, Legal intake / "
        "Badge print, Security desk, Lockers / Escort control, Luggage, First aid, WC / "
        "Reception*2, Switchboard, Waiting / Screening, Visitor permits, Interview 4",
        "Post room, Clerks*2, Registry / Administration*2, Payroll, Manager / "
        "Legal library, Deposition, Evidence / Compliance*2, Contracts, Confidential / "
        "Records*2, Copy room, WC / Employee services, Staff kitchen, WC / "
        "Meeting 1, General office*2, Quiet room / Legal director, Meeting 2, Counsel",
        "Duty officer, Continuity, Dispatch / Operations*2, Monitoring, Debrief / "
        "Strategy*2, Maps, Classified store / Security liaison, Planning, Washrooms / "
        "Private lounge*2, Kitchen, Dining / Executive assistants*2, Copy room, WC / "
        "Boardroom*3, Translation / Chief engineer, Operations director, Finance director",
        "Air handler, Building services, Washrooms / Secure comms, Relay, Key store / "
        "Classified archive*2, Reading, Clerk / Analysis, Shift supervisor, Records / "
        "Secretary, Waiting, Pantry / Conference*2, Counsel, Private WC / "
        "Executive suite*2, Quiet room / Director's office*3, Private meeting"],
    "A02": ["Baggage, Escort office / Screeners, Permits / Shuttle desk / Visitor waiting"],
    "A03": ["Air filters, Cistern*1.8 / Stores, Medical / Bunks*2.4, Sanitation / Muster*2, Relief desk"],
    "B01": [
        "Cable shop, Spares / Network interchange*2, Backup / Metrology, Calibration, WC / Service workshop, Test rack",
        "Recording archive, Shift logs / Monitoring*2, Analyst / Radio watch*2, Briefing, WC / Satellite control*2, Shift lead"],
    "B03": ["Calibration / Weather watch, Charts"],
    "B04": ["Tool issue / Cable drums"],
    "C01": [
        "Returns, Consumables / Test bench, Repair, Spares / Electronics lab*2, SMT / Prototype issue, Archive / "
        "Intake, Lockers, WC / Administration, Director, Office / Waiting, Reception / Review, Visitors",
        "Hardware lab, Burn-in / Prototypes, Test cell / Assembly, Component store / Simulators, Observer / "
        "Engineer office, Conference / Simulation lab*2, Compute / Validation, WC / Project room, QA",
        "AI development, Training / Backup, Secure files / Archives, Review / Software*2, Lead / "
        "Architecture, Workroom / Design review, Quiet, WC / Lounge, Kitchen / Engineering, Briefing"],
    "C02": [
        "Cold store, Freezer / Sample intake, Logging, Handoff / Waste transfer, Dirty change / Clean change, Decon / "
        "Restricted descent, Receiving / Patient prep, Examination, WC / Records, Nurse / Triage, Observation",
        "Cryogenic storage*2, Inventory / Cell imaging, Analysis / Research lab, Control / Lab manager, Reports / "
        "Observation, Treatment / Monitoring, Recovery, Wash / Isolation, Disposal / Review suite, Staff"],
    "C03": [
        "Workshop, Equipment / Assembly, QA / Parts, Tool issue / Fabrication / "
        "Materials, Loading / Mechanical tests / Receiving, WC / Prototype cage",
        "Control, Reports / Observation / Thermal test / Test prep, Store / "
        "Ceramics, Study / Environment / Protective materials / Gallery, WC"],
    "C04": ["Dirty change / Showers / Disposal / Clean change"],
    "D01": ["Service descent / Water treatment / Shift desk / Filter shop",
            "North manifold / Supply riser / Instrument watch / South platform"],
    "D03": ["Pressure, Spare seals / Return headers / Distribution / Test room, WC"],
    "D04": ["Repair / Records / Foreman / Change, WC","Watch / Control / Incident room / Telemetry"],
    "E01": ["Holding, Interview / Medical, Property, Intake / Lockers, Briefing, WC / Reception, Controlled store",
            "Briefing, Shift lead / Operations, Archive, Supply / Surveillance*2, Review, WC / Administration, Director"],
    "E02": ["Inspection / Lockers, Tool store, Response bays"],
    "E03": ["Gate desk / Document control"],
    "E04": ["Identity / Seals"],
    "E05": ["Dispatch / Ridge kit"],
    "F01": [
        "Twin 01, Twin 02, Twin 03 / Twin 04, Twin 05, Showers, WC / Lounge, Kitchen, Dining / Lobby, Linen, Mail",
        "Twin 11, Twin 12, Twin 13 / Twin 14, Twin 15, Twin 16, WC / Twin 17, Lockers, Laundry, Showers / Television, Study, Kitchen",
        "Single 21, Single 22, Single 23, WC / Single 24, Single 25, Bath, Drying / Kitchen, Dining, Lounge / Family suite, Bath"],
    "F02": [
        "Bedroom 1, Bath 1 / Living 1, Galley 1, Mail / Lounge*2, Parcel / Bedroom 2, Bath 2, Living 2",
        "Bedroom 3, Bath 3 / Kitchen 3, Dining 3, Living 3 / Family 4, Living 4, Kitchen 4 / Bedroom 4, Bath 4, Linen",
        "Guest suite, Bath / Kitchen, Dining, Stores / Guest room, Study, Washroom / Director residence, Living"],
    "F03": ["Cold pantry, Stores / Kitchen*2, Wash up / Dining west / Serving, Dining east"],
    "F04": ["Pharmacy / Treatment, WC / Triage, Consult / Waiting, Intake",
            "Isolation / Nurse, Linen / Ward 1, Bathroom / Ward 2, Observation"],
    "F05": ["Changing, Showers / Reading, Books / Games, Lounge / Gym"],
    "F06": ["Soiled intake, Sorting / Laundry, Clean issue"],
    "F07": ["Drying / Heated refuge"],
    "G01": ["Bonded store, Returns / Inventory, Dispatch / Loading / Receiving"],
    "G02": ["Parts, Cage / Service bay / Workbenches, WC / Tool issue, Inspection"],
    "G03": ["Bonded stores, Transfer / Dispatch, Scale, Freight lift / Screening, Inspection, WC / Incoming, Outgoing",
            "Records, Seal store / Customs, Staff lounge, WC / Dispatch control, Briefing / Supervisors, Overlook"],
    "G04": ["Platform / Control, Repair / Waiting, WC / Ticketing, Loading",
            "Guides / Drive machinery / Brake service, Store / Watch, Controls"],
    "G05": ["Sorting / Compactor / Waste, WC / Transfer"],
    "H01": ["Turbine governor / Tailrace / Maintenance / Turbine control",
            "Water monitoring / Inspection / Dispatch / Control console"],
    "H02": ["Intake, Filters / Backup hall / Exhaust, Valves / Inspection, Panel"],
    "H05": ["Dispatch / Switch room / Changing / Service entry",
            "Supervisor / Operations / Monitoring / Dam telemetry"],
}

