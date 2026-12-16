class_name AircraftWeather
extends RefCounted
## What the raid's weather does to an aircraft: extra turbulence from rain, snow, storms and
## strong wind (worse near the ground, see AircraftFlight._gusts), rotor icing in freezing
## moisture, how much the weather masks the engine noise, and the warnings a pilot sees. Every
## effect is bounded and announced: weather makes flying and landing harder, it never damages a
## sound aircraft by itself. Numbers are in data/aircraft.json `weather`.

var gust := 0.0
## Fraction of rotor thrust lost to ice, 0 .. weather.cold.icing_max.
var icing := 0.0
var rain := 0.0
var snow := 0.0
var wind := 0.0
var ambient_c := 15.0
var fog := false
var night := false
var storm := false
## Conditions worth telling the pilot, most important first.
var warnings: Array[String] = []

static func cfg() -> Dictionary:
	return AircraftDB.section("weather")

## Samples the raid once a second. `flying` is whether the rotor is turning in the air, the
## only time ice builds.
func update(raid: Node, flying: bool, agl: float, dt: float) -> void:
	var c := cfg()
	var cond: Dictionary = raid.get("conditions") if raid != null and raid.get("conditions") is Dictionary else {}
	var th = raid.get("thermal") if raid != null else null
	if th != null:
		rain = float(th.state.rain)
		snow = float(th.state.snow)
		wind = float(th.state.wind)
		ambient_c = float(th.state.ambient_c)
		var hour := float(th.state.hour)
		night = hour >= 19.5 or hour < 5.5
	fog = String(cond.get("weather", "clear")) == "fog"
	if String(cond.get("time", "day")) == "dusk" and th == null:
		night = true
	var s: Dictionary = c.get("storm", {})
	storm = wind >= float(s.get("from_wind_mps", 9.0)) and rain >= float(s.get("from_rain", 0.55))
	gust = rain * float(c.get("rain", {}).get("gust_per_rain", 0.0)) + snow * float(c.get("snow", {}).get("gust_per_snow", 0.0))
	if storm:
		gust += float(s.get("gust", 0.0))
	if fog:
		gust += float(c.get("fog", {}).get("gust", 0.0))
	_ice(c.get("cold", {}), flying, dt, raid)
	warnings.clear()
	if icing > 0.02:
		warnings.append(String(c.cold.get("warning", "ICING")))
	if storm:
		warnings.append(String(s.get("warning", "")))
	elif snow >= float(c.get("snow", {}).get("heavy_from", 0.5)):
		warnings.append(String(c.snow.get("warning", "")))
	elif rain >= float(c.get("rain", {}).get("heavy_from", 0.6)):
		warnings.append(String(c.rain.get("warning", "")))
	# Landing-only advice, so it does not nag a pilot in cruise.
	var low := is_finite(agl) and agl < 40.0
	if low and wind >= float(c.get("wind", {}).get("strong_from_mps", 8.0)) and not storm:
		warnings.append(String(c.wind.get("warning", "")))
	if low and fog:
		warnings.append(String(c.get("fog", {}).get("warning", "")))
	if low and night:
		warnings.append(String(c.get("night", {}).get("warning", "")))
	warnings = warnings.filter(func(w): return w != "")

## Ice builds only below the freezing threshold, in falling precipitation, fog or saturated air,
## while the rotor turns in flight, and only slowly; it melts off in warmer air or on the ground.
func _ice(cold: Dictionary, flying: bool, dt: float, raid: Node) -> void:
	if cold.is_empty():
		icing = 0.0
		return
	var humid := 0.0
	var th = raid.get("thermal") if raid != null else null
	if th != null:
		humid = float(th.state.humidity)
	var moisture := rain + snow > 0.05 or fog or humid >= float(cold.get("needs_moisture", 0.75))
	if flying and ambient_c <= float(cold.get("icing_below_c", -6.0)) and moisture:
		var severity := clampf((float(cold.icing_below_c) - ambient_c) / 10.0 + 0.5, 0.5, 1.5)
		icing = minf(float(cold.get("icing_max", 0.14)), icing + float(cold.get("icing_per_s", 0.0006)) * severity * dt)
	else:
		icing = maxf(0.0, icing - float(cold.get("clear_per_s", 0.002)) * dt)
