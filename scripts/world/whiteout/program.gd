extends RefCounted
## The floor register provides room names and wall coordinates. These fit
## schedules specify what belonged to each department on the last shift.
## First entry is the searchable piece, then the pool and the wall sequence.
const ROOMS := {
	"records":["filing_cabinet","filing_drawer","filing_cabinet","copier","desk","chair","filing_cabinet","bookshelf","computer_workstation"],
	"office":["filing_cabinet","office_desk","desk","chair","computer_workstation","bookshelf","trash_can","copier","water_cooler"],
	"executive":["high_security_container","safe_valuables","desk","chair","armchair","bookshelf","sofa","coffee_table","armchair","dresser"],
	"conference":["electronics_case","office_desk","conference_table","chair","chair","chair","television","bookshelf","water_cooler"],
	"lounge":["duffel_bag","quick_bag","sofa_red","coffee_table","armchair","television","bookshelf","sofa","water_cooler"],
	"reception":["filing_cabinet","filing_drawer","reception_desk","chair","bench","water_cooler","bench","vending","trash_can"],
	"control":["electronics_case","electronics_case","control_console","chair","control_console","radio_cabinet","computer_workstation","shelf_metal","chair"],
	"watch":["military_locker","high_security","surveillance_station","chair","guard_desk","locker","radio_cabinet","bench","metal_crate"],
	"custody":["filing_cabinet","filing_drawer","bench","guard_desk","chair","metal_detector","locker","bench","water_cooler"],
	"staff":["locker","locker","locker","locker","bench","drying_rack","locker","duffel_bag","bench"],
	"bedroom":["duffel_bag","house_bedroom","bed_single","nightstand","wardrobe","desk","chair","suitcase","dresser"],
	"twin":["locker","house_bedroom","bed_single","bed_single","nightstand","wardrobe","suitcase","chair","desk"],
	"suite":["suitcase","house_bedroom","bed_double","nightstand","nightstand","wardrobe","sofa","dresser","armchair"],
	"refuge":["duffel_bag","survivor_stash","cot","cot","bedroll","food_box","bench","water_cooler","drying_rack"],
	"wash":["bathroom_cabinet","bathroom_cabinet","bathroom_sink","toilet","privacy_curtain","bathroom_sink","toilet","trash_can"],
	"laundry":["duffel_bag","quick_bag","washer","washer","drying_rack","shelf_metal","drying_rack","washer","bench"],
	"canteen":["food_box","food_supply","dining_table","dining_chair","dining_chair","booth","dining_table","vending","water_cooler","trash_can"],
	"kitchen":["food_cooler","house_kitchen","kitchen_counter","stove","fridge","kitchen_counter","pantry_cabinet","trash_can","shelf_metal"],
	"pantry":["food_box","food_supply","pantry_cabinet","shelf_metal","food_cooler","fridge","food_box","shelf_metal","pallet"],
	"clinic":["medical_case","medical_case","hospital_bed","patient_monitor","iv_stand","medical_cart","privacy_curtain","gurney","med_cabinet"],
	"ward":["medical_case","medical_cabinet","hospital_bed","privacy_curtain","hospital_bed","iv_stand","hospital_bed","medical_cart","wheelchair","oxygen_rack"],
	"theatre":["medical_case","medical_case","surgical_table","patient_monitor","oxygen_rack","medical_cart","iv_stand","xray_unit","med_cabinet"],
	"dispensary":["pharma_case","pharmacy_shelf","pharma_fridge","med_cabinet","shelf_metal","med_cabinet","medical_cart","pharma_fridge"],
	"triage":["medical_case","loose_med","nurse_station","chair","wheelchair","bench","med_cabinet","gurney","oxygen_rack"],
	"lab":["research_case","lab_bench","lab_bench","sample_rack","lab_bench","pharma_fridge","medical_cart","computer_workstation","chair"],
	"cold":["research_case","research_case","pharma_fridge","pharma_fridge","sample_rack","medical_cart","pharma_fridge","compressor_unit","shelf_metal"],
	"isolation":["medical_case","medical_case","gurney_tipped","hospital_bed","iv_stand","body_bag","biohazard_bin","privacy_curtain","medical_cart"],
	"decon":["locker","medical_cabinet","decon_shower","locker","decon_shower","bench","biohazard_bin","locker","trash_can"],
	"waste":["tool_chest","scrap_bin","biohazard_bin","plastic_chemical_barrel","pallet_stack","barrel","trash_bags","metal_crate"],
	"freight":["metal_crate","crate","rack_pallet","pallet_stack","crate","rack_pallet","pallet","metal_crate","boxes","rack_pallet"],
	"truck":["tool_chest","tool_cabinet","workbench","tool_trolley","compressor_unit","welding_station","tool_chest","shelf_metal","cable_spool"],
	"tool":["tool_chest","tool_cabinet","workbench","shelf_metal","tool_trolley","drill_press","workbench","tool_box","locker"],
	"fabrication":["metal_crate","tool_kit","hydraulic_press","workbench","tool_trolley","drill_press","welding_station","compressor_unit","shelf_metal"],
	"power":["electronics_case","electronics_case","switchgear_cab","switchgear_cab","battery_bank","cable_spool","control_console","switchgear_cab","tool_trolley"],
	"water":["tool_chest","tool_cabinet","water_pump","water_filtration","water_pump","pressure_vessel","valve_assembly","compressor_unit","shelf_metal"],
	"thermal":["tool_chest","tool_kit","pressure_vessel","valve_assembly","water_pump","pressure_vessel","compressor_unit","control_console","tool_trolley"],
	"cooling":["tool_chest","tool_cabinet","compressor_unit","industrial_fan","water_pump","pressure_vessel","valve_assembly","compressor_unit","cable_spool"],
	"compute":["electronics_case","wo_compute","server_rack","server_rack","control_console","server_rack","battery_bank","switchgear_cab","tool_trolley"],
	"hardware":["electronics_case","server_rack","workbench","computer_workstation","server_rack","chair","shelf_metal","cable_spool","tool_trolley"],
	"links":["electronics_case","loose_tech","radio_cabinet","control_console","chair","cable_spool","radio_cabinet","workbench","shelf_metal"],
	"transit":["duffel_bag","quick_bag","bench","bench","suitcase","bench","vending","trash_can","water_cooler"],
	"store":["metal_crate","crate","shelf_metal","boxes","shelf_metal","crate","pallet","locker","shelf_metal"],
	"riser":["tool_box","tool_kit","shelf_metal","tool_chest","cable_spool"]
}

static func access(code: String, title: String) -> String:
	var t := title.to_lower()
	if t.contains("descent") or t in ["inspection","shift desk","entry","platform","service entry","riser service","lobby","freight lift","reception","gallery","evacuation"]:
		return ""
	if code.begins_with("B3-") and t not in ["observation","maintenance","operations","service dispatch","supply"]:
		return "technical"
	if code=="A03" or (code=="A01" and _has(t,["director","confidential","executive suite","boardroom","strategy","private meeting","classified"])):
		return "executive"
	if code in ["C00","C01","C02","C03","B2-04","B2-06","B2-07","B2-08","B2-09"] and _has(t,["research","laboratory","sample","freezer","prototype","cryogenic","treatment","vault","archive","secure","classified","quarantine","lab","cell imaging","restricted"]):
		return "research"
	if _has(t,["key store","classified store","security desk","incident command","surveillance","duty officer","evidence","bonded store","secure comms","interview"]):
		return "security"
	if _has(t,["water treatment","supply riser","switch room","turbine","distribution","transmitter","mechanisms","filter shop","burn-in","cable shop","test rig","brake service","drive machinery","mechanical room"]):
		return "technical"
	if _has(t,["personnel","payroll","clerks","lost property","pantry","staff lounge","private lounge","staff kitchen","hr files","linen"]):
		return "employee"
	return ""

static func _has(text: String, choices: Array) -> bool:
	for key in choices:
		if text.contains(key):
			return true
	return false

# Resolve ambiguous names against their department before matching keywords.
# For example, only the hydro/plant intakes belong on a water circuit.
const DEPARTMENTS := {
	"A00":{"Shower":"wash","Bunker reception":"reception"},
	"A01":{"Legal intake":"records","Employee services":"reception","Staff break":"lounge","Copy room":"records","Debrief":"conference","Deposition":"conference"},
	"B01":{"Network interchange":"compute","Metrology":"hardware"},
	"C00":{"Intake":"triage"},
	"C01":{"Returns":"store","Intake":"reception","SMT":"hardware"},
	"C02":{"Lab manager":"office"},
	"C03":{"Protective materials":"lab"},
	"D01":{"Filter shop":"tool","South platform":"thermal"},
	"E01":{"Controlled store":"store","Intake":"custody"},
	"F02":{"Family 4":"lounge"},
	"F04":{"Intake":"triage"},
	"F06":{"Clean issue":"laundry","Sorting":"laundry"},
	"G01":{"Returns":"freight"},
	"B1-01":{"Truck manifest":"records"},
	"B1-02":{"Assembly":"transit"},
	"B1-04":{"Heat recovery":"cooling","Isolation":"cooling","Filtration":"cooling"},
	"B1-06":{"Fitting":"tool"},
	"B1-08":{"Water heaters":"thermal"},
	"B2-01":{"Intake":"triage"},
	"B2-02":{"Family":"lounge"},
	"B2-04":{"Secure intake":"cold","Return":"cold"},
	"B2-05":{"Mobile platforms":"truck"},
	"B2-06":{"Intake":"records"},
	"B2-08":{"Returns":"lab"},
	"B2-09":{"Recovery":"hardware"},
	"B2-10":{"Clean stores":"store"},
	"B3-03":{"Fiber vault":"compute"},
	"B3-05":{"Recovery":"hardware","Exchange":"compute"}
}

static func purpose(code: String, title: String) -> String:
	if DEPARTMENTS.has(code) and DEPARTMENTS[code].has(title):
		return DEPARTMENTS[code][title]
	return stock_role(code,title)

# Keep the original cabinet, loot pool and terminal selection independent
# of changes to the room's visible programme.
static func stock_role(code: String, title: String) -> String:
	var t := title.to_lower()
	if t=="riser service": return "riser"
	if _has(t,["visitor waiting","seating","waiting","platform","luggage","baggage","ticketing","shuttle","muster"]): return "transit"
	if _has(t,["living","games","break room","lounge","reading","television","quiet","recreation","family room"]): return "lounge"
	if _has(t,["bath","toilet","washroom","wc","showers","wash up"]) or t=="wash": return "wash"
	if _has(t,["laundry","soiled","drying","linen"]): return "laundry"
	if _has(t,["twin","family beds","bunks"]): return "twin"
	if _has(t,["family suite","guest suite","director residence"]): return "suite"
	if _has(t,["bedroom","guest room","single"]): return "bedroom"
	if _has(t,["shelter","bunk","cots","heated refuge","evacuation"]): return "refuge"
	if _has(t,["canteen","dining","mess","serving"]): return "canteen"
	if t=="rations" or _has(t,["pantry","food","kitchen supplies","ice making"]): return "pantry"
	if _has(t,["kitchen","galley"]): return "kitchen"
	if _has(t,["staff","locker","change","changing","gear","ppe","kit","gym","roll call"]): return "staff"
	if _has(t,["pharmacy","dispensary","medication"]): return "dispensary"
	if _has(t,["decon","clean entry","scrub","sanitation","clean issue","clean stores"]): return "decon"
	if _has(t,["damaged","isolation","quarantine","containment"]): return "isolation"
	if _has(t,["cryogenic","freezer","cold store","sample transit"]): return "cold"
	if _has(t,["ward","recovery","patient"]): return "ward"
	if _has(t,["triage","nurse","medical screening","medical transfer"]): return "triage"
	if _has(t,["treatment","examination"]) and not t.contains("water"): return "theatre"
	if _has(t,["first aid","medical","clinic","consult"]) or t=="aid": return "clinic"
	if _has(t,["archive","log","file","record","evidence","document","library","registry","index","confidential","mail","copies","post room"]): return "records"
	if _has(t,["meeting","boardroom","conference","briefing","training","review","strategy","induction","project room"]): return "conference"
	if _has(t,["director","executive suite","continuity"]): return "executive"
	if _has(t,["reception","visitors","lobby","gate desk","check out","visitor","relief desk","checking"]): return "reception"
	if _has(t,["holding","interview","custody","screening","screeners","identity","inspection"]): return "custody"
	if _has(t,["monitoring","control","telemetry","watch","operations","observation","dispatch","balancing","sensors","validation","console"]): return "control"
	if _has(t,["security","duty officer","incident","protective","surveillance","guard","response","escort"]): return "watch"
	if _has(t,["waste","disposal","compactor"]): return "waste"
	if _has(t,["thermal test","materials","analysis","lab","sample","research","microscopy","ceramics","cell imaging","test prep","test cell","metrology","deposition","prototype","vault"]): return "lab"
	if _has(t,["service bay","heavy repair","brake","cart service","drive machinery","truck","robotics","mechanical test"]): return "truck"
	if _has(t,["milling","assembly","fabrication","actuators","test rig","test hall","mechanisms","workshop","test bay"]): return "fabrication"
	if _has(t,["hardware","component","software","engineering","test bench","ai development","checksums","calibration","simulator"]): return "hardware"
	if _has(t,["compute","core ","memory","network","backup racks","burn-in","pilot racks","fiber","patch field","test rack"]): return "compute"
	if _has(t,["relay","radio","communications","cable","links","secure comms","timing"]): return "links"
	if _has(t,["water","valves","plumbing","intake","pumps","cistern","tailrace","filtration"]): return "water"
	if _has(t,["cooling","fan","air handler","air filter","exhaust","extractors","filters","refrigeration"]): return "cooling"
	if _has(t,["thermal","heat","pressure","header","manifold","liquid","return","riser","mechanical","distribution","turbine","conduit","pipe stock"]): return "thermal"
	if _has(t,["feeder","switch","panel","backup","backup hall","battery","utility","metering","redundancy"]): return "power"
	if _has(t,["tools","work","repair","maintenance","technician","parts","spare","service","tool","lubricant","seal","measuring","machinery"]): return "tool"
	if _has(t,["freight","loading","delivery","dock","receiving","bonded","incoming","outgoing","staging","parcel","cargo","transfer","sorting","overflow"]): return "freight"
	if _has(t,["stores","store","cage","supply","stock","inventory","storage","equipment","materials","controlled","property","racks","consumables","cabinet"]): return "store"
	if code.begins_with("B3-") and t!="office": return "hardware"
	return "office"
