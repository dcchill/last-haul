class_name DayCycle
extends Node
## Where the sun and moon are at a given hour, and the node that moves an outdoor zone's
## sky and light along with the raid clock. East is +x and south +z (see Zone).
##
## The zone is only re-lit every STEP hours: any change to the sky rebuilds its ambient map.

const SUNRISE := 6.5
const SUNSET := 19.0
## Highest elevations, degrees: the sun at midday, the (always full) moon at midnight.
const SUN_NOON := 58.0
const MOON_PEAK := 45.0
## How far the sun sinks below the horizon in the middle of the night.
const SUN_NADIR := 40.0
## Hours between relights: 6 game minutes, half a real minute at the default clock rate.
const STEP := 0.1

var zone: ZoneOutdoor
var _step := -1
var _next_sample := 0.

## 0..1 through the day, or through the night when `night` is true.
static func _arc(hour: float, night: bool) -> float:
	var day_len := SUNSET - SUNRISE
	return fposmod(hour - (SUNSET if night else SUNRISE), 24.0) / (24.0 - day_len if night else day_len)

static func is_day(hour: float) -> bool:
	var h := fposmod(hour, 24.0)
	return h >= SUNRISE and h < SUNSET

## Degrees above the horizon; negative at night.
static func sun_elevation(hour: float) -> float:
	var night := not is_day(hour)
	return sin(PI * _arc(hour, night)) * (-SUN_NADIR if night else SUN_NOON)

## Unit vector toward whichever body lights the sky: the sun by day, the moon by night.
## Both rise in the east, cross the south and set in the west. `height` flattens the arc.
static func light_direction(hour: float, height := 1.0) -> Vector3:
	var night := not is_day(hour)
	var p := _arc(hour, night)
	var azimuth := PI * p
	# Never quite level, so shadows stay finite at rising and setting.
	var el := deg_to_rad(maxf(2.0, sin(azimuth) * (MOON_PEAK if night else SUN_NOON) * height))
	return Vector3(cos(azimuth) * cos(el), sin(el), sin(azimuth) * cos(el))

## 0 in full daylight, 1 once the sun is low enough for the dusk look.
static func lateness(hour: float) -> float:
	return 1.0 - smoothstep(16.0, 32.0, sun_elevation(hour))

## 0 while the sun is up, 1 once it is well under the horizon.
static func darkness(hour: float) -> float:
	return 1.0 - smoothstep(-9.0, 3.0, sun_elevation(hour))

## The hour a raid starts at. Climates roll it to match the day or dusk deployment.
static func start_hour(conditions: Dictionary) -> float:
	var fallback := 17.75 if conditions.get("time", "day") == "dusk" else 12.0
	var climate: Dictionary = conditions.get("climate", {})
	if climate.is_empty() or climate.get("id", "") == "neutral":
		return fallback
	return float(climate.get("start_hour", fallback))

func _process(_dt: float) -> void:
	var raid: Raid = Game.raid
	# Benchmarks and tools build zones outside a raid and light them themselves.
	if raid == null or raid.zone != zone or raid.thermal == null:
		return
	# The thermal clock where it runs the raid's own climate; test raids sit in a neutral one.
	var hour := raid.thermal.state.hour
	if raid.thermal.climate.get("id", "") == "neutral":
		hour = start_hour(zone.conditions) + raid.thermal.sim_time * ThermalDB.num("clock_rate", 12.0) / 3600.0
	if zone.atmosphere:
		# Small key and sky steps through dawn and fronts. The deck itself
		# tracks the unquantized clock between radiance updates.
		var now := raid.thermal.sim_time
		zone.grade._sky_time = raid.thermal.presentation_seconds() * zone.atmosphere.speed
		if now >= _next_sample:
			_next_sample = now + .5
			zone.atmosphere.sample(raid.thermal.state,now)
			zone.light_for_hour(hour)
		return
	var step := floori(hour / STEP)
	if step != _step:
		_step = step
		zone.light_for_hour(hour)
