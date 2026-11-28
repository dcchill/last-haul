class_name ThermalVolume
extends RefCounted
## One lumped body of indoor air. Its temperature lags the outside and its sources,
## so walking through a doorway never changes conditions in a single step.

var aabb: AABB
var kind := "room"
var label := ""
var priority := 2
var leak := 0.18
var tau := 300.0
var shelter := 0.96
var humidity := 0.5
var air_c := 20.0
var open_doors := 0
## Active climate control: blends the air toward `setpoint_c` by `control` (0..1).
var setpoint_c := 20.0
var control := 0.0
## Steady degrees added by running machinery inside this volume.
var heat_bias := 0.0

func _init(box: AABB, profile_kind: String, name_ := "") -> void:
	aabb = box
	kind = profile_kind
	label = name_
	var p := ThermalDB.volume_profile(profile_kind)
	priority = int(p.get("priority", 1))
	leak = float(p.get("leak", 0.2))
	tau = float(p.get("tau_s", 300.0))
	shelter = float(p.get("shelter", 0.9))
	humidity = float(p.get("humidity", 0.5))

## The air temperature this volume is heading toward right now.
func target_c(st: Climate.State) -> float:
	var l := clampf(leak + open_doors * ThermalDB.num("door_leak", 0.07), 0.0, 1.0)
	l = clampf(l * (1.0 + st.wind * ThermalDB.num("wind_leak", 0.012)), 0.0, 1.0)
	var passive := lerpf(st.mass_c, st.ambient_c, l) + heat_bias
	return lerpf(passive, setpoint_c, clampf(control, 0.0, 1.0))

func settle(st: Climate.State) -> void:
	air_c = target_c(st)

func step(st: Climate.State, dt: float) -> void:
	air_c = Thermal.relax(air_c, target_c(st), tau, dt)

## 0 outside, rising smoothly to 1 past the blend edge. Vertical bounds are hard
## because floors separate storeys.
func weight(p: Vector3, edge: float) -> float:
	var lo := aabb.position
	var hi := aabb.end
	if p.y < lo.y - 0.3 or p.y >= hi.y:
		return 0.0
	var d := minf(minf(p.x - lo.x, hi.x - p.x), minf(p.z - lo.z, hi.z - p.z))
	if d <= 0.0:
		return 0.0
	# A narrow room still reaches full weight at its center line.
	var e := minf(edge, minf(aabb.size.x, aabb.size.z) * 0.5)
	return Thermal.ramp(d, e)
