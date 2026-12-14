class_name Climate
extends RefCounted
## Seeded raid climate and its evolution over the raid clock. A climate is a plain
## dictionary so it travels inside the raid conditions; State is the sampled value.

class State:
	var ambient_c := 20.0
	var ground_c := 20.0
	var mass_c := 20.0
	var wind := 0.0
	var humidity := 0.5
	var rain := 0.0
	var snow := 0.0
	var hour := 12.0
	var cloud := 0.0
	var severity := 0.0

## Uses its own RNG so adding climate never shifts the other raid rolls.
## `banned` lists climate ids a zone can't have.
static func roll(raid_no: int, time: String, banned: Array = []) -> Dictionary:
	var defs := ThermalDB.climates().duplicate()
	for id in banned:
		defs.erase(id)
	if defs.is_empty():
		return ThermalDB.neutral_climate()
	var r := RandomNumberGenerator.new()
	r.seed = hash("climate-%d" % raid_no)
	var ids: Array = defs.keys()
	ids.sort()
	var total := 0.0
	for id in ids:
		total += float(defs[id].get("weight", 0.0))
	var pick: float = r.randf() * total
	var chosen: String = ids[ids.size() - 1]
	for id in ids:
		pick -= float(defs[id].get("weight", 0.0))
		if pick <= 0.0:
			chosen = id
			break
	var d: Dictionary = defs[chosen]
	var wet := String(d.get("precip", "")) != ""
	return {
		"id": chosen,
		"name": String(d.get("name", chosen)),
		"base_c": _range(r, d.base_c),
		"swing_c": float(d.get("swing_c", 0.0)),
		"trend_c_h": _range(r, d.trend_c_h),
		"wind": _range(r, d.wind),
		"humidity": _range(r, d.humidity),
		"precip": String(d.get("precip", "")),
		"precip_rate": float(d.get("precip_rate", 0.0)),
		"front_start": r.randf_range(0.0, 240.0) if wet else 0.0,
		"front_len": r.randf_range(900.0, 2400.0) if wet else 0.0,
		"start_hour": r.randf_range(17.0, 18.5) if time == "dusk" else r.randf_range(9.0, 14.0),
		"interior_offset": float(d.get("interior_offset", 0.0)),
		"ground_offset": float(d.get("ground_offset", 0.0)),
	}

static func _range(r: RandomNumberGenerator, v: Array) -> float:
	return r.randf_range(float(v[0]), float(v[1]))

## Fills `s` for `t` seconds into the raid. Allocates nothing.
static func sample(c: Dictionary, t: float, s: State) -> void:
	var clock := float(c.get("clock_rate", ThermalDB.num("clock_rate", 12.0)))
	var hours := t * clock / 3600.0
	var hour := fposmod(float(c.get("start_hour", 12.0)) + hours, 24.0)
	var base := float(c.get("base_c", 20.0))
	var day := cos(TAU * (hour - 15.0) / 24.0) * float(c.get("swing_c", 0.0))
	s.hour = hour
	s.ambient_c = base + day + float(c.get("trend_c_h", 0.0)) * hours
	s.mass_c = base + float(c.get("interior_offset", 0.0))
	s.ground_c = s.ambient_c * 0.35 + base * 0.65 + float(c.get("ground_offset", 0.0))
	var w := float(c.get("wind", 0.0))
	# Gusts are a fixed function of time so replays match.
	s.wind = maxf(0.0, w * (1.0 + 0.22 * sin(t * 0.37) + 0.11 * sin(t * 1.13)))
	var p := _front(c, t) * float(c.get("precip_rate", 0.0))
	s.cloud = 0.0
	s.severity = 0.0
	if c.has("bands"):
		var bands: Array = c.bands
		var level := float(bands[0][1])
		var wind_level := level
		for i in range(1,bands.size()):
			var until := float(bands[i][0])-t
			if until>165.0:
				break
			level = lerpf(level,float(bands[i][1]),smoothstep(0.0,120.0,120.0-until))
			wind_level = lerpf(wind_level,float(bands[i][1]),smoothstep(0.0,125.0,165.0-until))
		s.severity = level
		s.cloud = smoothstep(0,1,level)
		p = clampf((level-1.0)/3.0,0,1)
		s.ambient_c -= 14.0*p*p
		s.ground_c -= 8.0*p*p
		s.wind *= 1.0 + wind_level*wind_level*.16
	var kind := String(c.get("precip", ""))
	# Precipitation falls as snow below freezing, with a mixed band around it.
	var snow_frac := 1.0 - clampf((s.ambient_c + 0.5) / 2.0, 0.0, 1.0) if kind != "" else 0.0
	s.snow = p * snow_frac
	s.rain = p * (1.0 - snow_frac)
	s.humidity = clampf(float(c.get("humidity", 0.5)) + p * 0.08, 0.0, 1.0)

## 0..1 intensity of the weather front, with soft onset and clearing.
static func _front(c: Dictionary, t: float) -> float:
	var length := float(c.get("front_len", 0.0))
	if length <= 0.0:
		return 0.0
	var x := t - float(c.get("front_start", 0.0))
	return Thermal.ramp(x, 120.0) * Thermal.ramp(length - x, 180.0)
