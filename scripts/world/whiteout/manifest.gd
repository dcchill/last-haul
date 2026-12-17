extends RefCounted

const SCENE := "res://scenes/maps/whiteout/whiteout.tscn"
const TITLE := "Whiteout"
const BRIEF := "Borealis Complex · Eidolon’s alpine headquarters. West wants the adaptation files. Follow the freight road down to the valley or climb to the northern ridge. Extreme cold."
const FILE := "res://data/terrain/whiteout.json"

static var _ids: Array = []

static func insertion_ids() -> Array:
	if _ids.is_empty():
		var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		_ids = plan.insertions.keys().map(func(title: String): return title.to_snake_case())
	return _ids.duplicate()

const SYSTEMS := "res://data/terrain/whiteout_facility.json"

static func exit_lines(_conditions: Dictionary) -> Array:
	return ["Northern Ridge Trail", "Lower Mountain Road", "Eastern Maintenance Road",
		"The G04 cable may run. Check the terminal.", "Very high difficulty. Leave within 50 minutes. No vehicles."]

static func prepare(cond: Dictionary) -> void:
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SYSTEMS))
	var r := RandomNumberGenerator.new()
	r.seed = hash("borealis-%s" % cond.seed)
	var chance := r.randi_range(1,100)
	for id in cfg.profiles:
		var p: Dictionary = cfg.profiles[id]
		chance -= int(p.weight)
		if chance<=0:
			cond["profile"] = id
			cond["facility"] = p.duplicate()
			cond["cable"] = r.randf() < p.cable
			break
	cond["deadline"] = cfg.duration
	cond["population"] = "medium" if cond.population=="low" else "high"
	cond["heat"] = cfg.heat
	# A multi-front forecast. The fourth band is a whiteout. Wind builds
	# before the cloud descends. The hub sees the risk, never the itinerary.
	var risk := r.randf_range(.34,.85)
	var bands: Array = [[0,r.randi_range(0,2)]]
	var t := 0
	while t<3000:
		t += r.randi_range(280,520)
		var next := r.randi_range(0,3)
		if t>500 and r.randf()<risk*.65:
			next = 4
		if next==bands[-1][1]:
			next = (next+1)%4
		bands.append([t,next])
	cond["weather"] = "clear"
	cond["climate"] = {"id":"borealis","name":"Borealis • "+str(cfg.weather[bands[0][1]]),
		"base_c":r.randf_range(-16,-13),"swing_c":1.8,"trend_c_h":-.15,"wind":4.4,
		"precip":"snow","precip_rate":float(bands[0][1])*.25,"humidity":.64,
		"start_hour":r.randf_range(16.4,18.2) if cond.time=="dusk" else r.randf_range(7.3,13.8),
		"interior_offset":10.0,"ground_offset":-1.8,"clock_rate":6.0,
		"bands":bands,"storm_risk":risk,"lapse":.071}
	# Bias the most exposed ridge insertions down in poor visibility. All
	# candidates have independently checked paths to the three fixed exits.
	if bands[0][1]>=2 and cond.insertion in ["north_col","relay_saddle","western_firs","survey_bench"]:
		cond.insertion = ["freight_verge","moraine","east_landing","penstock"][r.randi_range(0,3)]
