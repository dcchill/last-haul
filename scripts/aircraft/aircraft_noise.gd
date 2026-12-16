class_name AircraftNoise
extends RefCounted
## Every sound an aircraft makes that the world can hear, worked out in one place and published
## through Stimuli. Not an acoustic model: the radii in data/aircraft.json `noise` are gameplay
## values, adjusted for how long a noise has gone on, height over the ground, the weather and
## damage. Listeners (Drifter hordes, the scav simulation, faction disturbance) apply their own
## distance and occlusion; nothing here keeps a threat meter.
##
## The kind sent is "aircraft_<state>", so a listener can tell a helicopter settling into a
## clearing from one passing over. States: startup, spool, ground_idle, takeoff, flight, hover,
## landing, shutdown, crash. Weapons are sent as gunshots.

const PREFIX := "aircraft_"
const TAKEOFF_S := 6.0

var a: Aircraft
## The state being heard now ("" when silent) and its audible radius in metres.
var state := ""
var radius := 0.0
## Seconds spent in the current state, for sustained noise.
var held_s := 0.0
## Multiplier from rain, snow and wind masking the sound, set from the weather each second.
var weather_mult := 1.0
## Every event sent, for tests and the developer console: [{"kind", "radius", "pos"}], newest last.
var history: Array = []

var _t := 0.0
var _takeoff_t := 0.0
var _was_grounded := true

func _init(owner: Aircraft) -> void:
	a = owner

func cfg() -> Dictionary:
	return a.def.get("noise", {})

## The state the aircraft is in, as far as anyone listening could tell.
func classify() -> String:
	var f := a.flight
	if a.wrecked or (f.rpm < 0.03 and not f.engine_on):
		return ""
	if not f.engine_on:
		return "shutdown"
	if a.state.lifecycle == AircraftState.STARTUP:
		return "startup" if f.rpm < 0.45 else "spool"
	if f.grounded:
		return "ground_idle"
	if _takeoff_t > 0.0:
		return "takeoff"
	if is_finite(f.agl) and f.agl < 20.0 and f.vertical_speed() < -0.4:
		return "landing"
	if f.ground_speed() < 6.0:
		return "hover"
	return "flight"

## Radius for `kind` under the current conditions.
func radius_for(kind: String) -> float:
	var c := cfg()
	var base := float((c.get("states", {}) as Dictionary).get(kind, 0.0))
	if base <= 0.0:
		return 0.0
	var r := base
	var sus: Dictionary = c.get("sustained", {})
	if kind in (sus.get("states", []) as Array) and kind == state:
		var after := float(sus.get("after_s", 15.0))
		var full := maxf(float(sus.get("full_s", 60.0)), after + 0.1)
		r *= lerpf(1.0, float(sus.get("mult", 1.2)), clampf((held_s - after) / (full - after), 0.0, 1.0))
	var alt: Dictionary = c.get("altitude", {})
	var agl := a.flight.agl
	if not alt.is_empty() and is_finite(agl):
		var t := clampf((agl - float(alt.from_agl)) / maxf(float(alt.to_agl) - float(alt.from_agl), 1.0), 0.0, 1.0)
		r *= lerpf(1.0, float(alt.mult), t)
	if a.state.stage() >= 2:
		r *= float(c.get("damaged_mult", 1.0))
	return r * weather_mult

## Sets how much the weather masks the aircraft: rain and snow hiss, wind carries it off.
func set_weather(rain: float, snow: float, wind: float) -> void:
	var w: Dictionary = cfg().get("weather", {})
	var m := 1.0 - rain * float(w.get("rain", 0.0)) - snow * float(w.get("snow", 0.0)) - wind * float(w.get("wind_per_mps", 0.0))
	weather_mult = clampf(m, float(w.get("floor", 0.6)), 1.0)

## Called every physics tick the aircraft is awake.
func tick(dt: float) -> void:
	var f := a.flight
	if _was_grounded and not f.grounded and f.rpm > 0.5:
		_takeoff_t = TAKEOFF_S
	elif not _was_grounded and f.grounded:
		# The touchdown itself is heard at once, then the idle carries on.
		event("landing")
	_was_grounded = f.grounded
	_takeoff_t = maxf(0.0, _takeoff_t - dt)
	var now := classify()
	if now != state:
		state = now
		held_s = 0.0
		if now in ["startup", "takeoff"]:
			_t = 0.0
	else:
		held_s += dt
	radius = radius_for(state)
	_t -= dt
	if _t <= 0.0 and state != "":
		_t = float(cfg().get("interval", 1.0))
		_send(state, radius)

## A one-off noise, heard at once whatever the interval: the engine catching, a touchdown, a crash.
func event(kind: String) -> void:
	var r := radius_for(kind)
	if kind == "startup":
		state = "startup"
		held_s = 0.0
		_t = float(cfg().get("interval", 1.0))
	_send(kind, r)

## A gun burst or rocket from the pods, heard as gunfire.
func weapon(kind: String, at: Vector3, shooter: Node) -> void:
	var r := float(cfg().get(kind, 0.0)) * weather_mult
	if r <= 0.0:
		return
	_log("gunshot", r, at)
	Stimuli.emit(at, r, "gunshot", shooter)

func _send(kind: String, r: float) -> void:
	if r <= 0.0 or not a.is_inside_tree():
		return
	var at := a.global_position + Vector3.UP * 2.0
	_log(PREFIX + kind, r, at)
	Stimuli.emit(at, r, PREFIX + kind, a.noise_source())
	_lure(kind, at)

## Settling, idling and hovering low leave a place Drifters keep coming back to after the noise
## stops. The horde controller owns what that means; here it is only reported.
func _lure(kind: String, at: Vector3) -> void:
	var l: Dictionary = cfg().get("lure", {})
	if l.is_empty() or not kind in (l.get("states", []) as Array):
		return
	if is_finite(a.flight.agl) and a.flight.agl > float(l.get("max_agl", 25.0)):
		return
	var raid = Game.raid
	if raid == null or not is_instance_valid(raid) or raid.get("drifters") == null or not is_instance_valid(raid.drifters):
		return
	if raid.drifters.has_method("lure"):
		raid.drifters.lure(Vector3(at.x, a.flight.ground_point.y if is_finite(a.flight.agl) else at.y, at.z), float(l.get("seconds", 240.0)), float(l.get("radius", 30.0)), radius_for(kind))

func _log(kind: String, r: float, at: Vector3) -> void:
	history.append({"kind": kind, "radius": r, "pos": at})
	if history.size() > 48:
		history.pop_front()

static func is_aircraft(kind: String) -> bool:
	return kind.begins_with(PREFIX)
