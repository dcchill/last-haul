class_name Forecast
extends RefCounted
## The pre-raid weather briefing. It's deliberately imprecise: ranges rather than exact
## values, and general advice about buildings rather than per-room temperatures.

const FREEZING := 0.0
const HOT := 30.0

## {headline, lines, low_c, high_c, freezing, hot, wet}. The same raid always reads the same.
static func build(c: Dictionary) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash("forecast-%s-%.3f" % [String(c.get("id", "")), float(c.get("base_c", 0.0))])
	var base := float(c.get("base_c", 20.0))
	var swing := float(c.get("swing_c", 0.0))
	var trend := float(c.get("trend_c_h", 0.0))
	var error := r.randf_range(-1.5, 1.5)
	var low := int(round((base - swing + minf(trend, 0.0) * 3.0 + error - 1.0) / 2.0)) * 2
	var high := int(round((base + swing + maxf(trend, 0.0) * 3.0 + error + 1.0) / 2.0)) * 2
	var precip := String(c.get("precip", ""))
	var wind := float(c.get("wind", 0.0))
	var hum := float(c.get("humidity", 0.5))
	if c.get("id","") == "borealis":
		var risk := "high" if float(c.storm_risk)>.6 else "moderate"
		return {"headline":c.name,"low_c":-42,"high_c":-12,"freezing":true,"hot":false,"wet":true,
			"precip":"snow","wind":wind,"lines":["Valley around −15°C. Exposed ridges near −30°C.",
				"Strong winds, heavy snowfall possible. Whiteout risk is "+risk+".",
				"Watch for gusts before visibility drops. Find shelter and carry heat packs."]}
	var lines: Array = []
	lines.append("Temperature: around %d to %d°C." % [low, high])
	lines.append("Wind: %s. Humidity: %s." % [_wind_word(wind), _humidity_word(hum)])
	lines.append("Precipitation: %s. Visibility: %s." % [_precip_word(precip, float(c.get("precip_rate", 0.0))), _visibility(precip, float(c.get("precip_rate", 0.0)))])
	lines.append("Expected: %s" % _change(c, trend, precip))
	lines.append("Buildings: %s" % _indoors(base, float(c.get("interior_offset", 0.0))))
	return {
		"headline": String(c.get("name", "Unknown")), "lines": lines, "low_c": low, "high_c": high,
		"freezing": low <= FREEZING, "hot": high >= HOT, "wet": precip != "", "precip": precip, "wind": wind,
	}

static func _wind_word(w: float) -> String:
	if w < 2.0:
		return "calm"
	if w < 5.0:
		return "light"
	if w < 9.0:
		return "strong"
	return "severe"

static func _humidity_word(h: float) -> String:
	if h < 0.4:
		return "dry"
	if h < 0.7:
		return "moderate"
	if h < 0.88:
		return "damp"
	return "saturated"

static func _precip_word(kind: String, rate: float) -> String:
	if kind == "":
		return "none expected"
	return "%s %s" % ["heavy" if rate >= 0.85 else "steady", kind]

static func _visibility(kind: String, rate: float) -> String:
	if kind == "snow" and rate >= 0.6:
		return "poor"
	if kind != "":
		return "reduced"
	return "good"

static func _change(c: Dictionary, trend: float, precip: String) -> String:
	var bits: Array = []
	if trend <= -0.6:
		bits.append("temperature falling through the raid")
	elif trend >= 0.4:
		bits.append("temperature climbing through the raid")
	else:
		bits.append("temperature holding fairly steady")
	if precip != "":
		bits.append("%s moving in early and easing later" % precip)
	if String(c.get("id", "")).begins_with("humid"):
		bits.append("sweat won't evaporate well")
	return ", ".join(bits) + "."

static func _indoors(base: float, offset: float) -> String:
	if base <= 2.0:
		return "unheated interiors will be cold but out of the wind. Running machinery may offer warmth."
	if base >= 28.0:
		return "deep interiors should be cooler, but sealed rooms and machine spaces can get dangerously hot."
	if offset >= 3.0:
		return "interiors should be a little warmer than outside."
	return "interiors should be close to outside conditions."

## Kit advice for this forecast as [{text, severe}], based on what's actually carried.
static func kit_warnings(f: Dictionary, l: Loadout) -> Array:
	var out: Array = []
	var worn: Array = []
	for slot in ThermalBody.WORN_SLOTS:
		var s: ItemStack = l.worn_layer(slot)
		if s != null and s.def().has("clothing"):
			worn.append(s)
	var cl := ThermalBody.Clothing.new()
	ThermalBody.combine(worn, cl)
	var water_block := 0.0
	for s: ItemStack in worn:
		water_block = maxf(water_block, float(s.def().clothing.get("water_resistance", 0.0)))
	if bool(f.freezing) and cl.clo < 1.0:
		out.append({"text": "Your clothing is too light for freezing conditions.", "severe": cl.clo < 0.5})
	if bool(f.freezing) and float(f.wind) >= 5.0 and cl.wind_block < 0.5:
		out.append({"text": "Nothing you're wearing stops the wind.", "severe": false})
	if bool(f.wet) and water_block < 0.5:
		out.append({"text": "You have no waterproof layer, and wet clothes lose most of their warmth.", "severe": bool(f.freezing)})
	if bool(f.hot) and cl.clo > 1.2:
		out.append({"text": "You're dressed heavily for this heat. Expect to overheat under effort.", "severe": cl.clo > 1.8})
	if bool(f.hot) and l.count_item("drink_water") + l.count_item("drink_electrolyte") <= 0:
		out.append({"text": "You're carrying no water into the heat.", "severe": false})
	if bool(f.freezing):
		for slot in ["primary", "secondary"]:
			var w: ItemStack = l.slots.get(slot)
			if w != null and not String(w.lube).contains("cold"):
				out.append({"text": "%s has no cold-weather lubricant and may run sluggish." % ItemDB.display_name(w.id), "severe": false})
	return out
