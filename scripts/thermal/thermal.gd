class_name Thermal
extends RefCounted
## Pure heat-exchange math. No scene access and no global state, so results depend
## only on inputs and an authoritative host can run them unchanged.

## Exact solution of Newtonian exchange over dt. Stable for any step, so a dormant
## object can catch up in one call and the result doesn't depend on tick size.
static func relax(current: float, target: float, tau: float, dt: float) -> float:
	if tau <= 0.0:
		return target
	return target + (current - target) * exp(-dt / tau)

## Time constant in seconds for an object profile. Wind strips the boundary layer
## and speeds exchange; insulation slows it.
static func object_tau(profile: Dictionary, wind := 0.0, insulation := 0.0) -> float:
	var capacity_j := float(profile.get("mass_kg", 1.0)) * float(profile.get("capacity_kj", 1.0)) * 1000.0
	var conductance := maxf(0.001, float(profile.get("conductance_w", 1.0)))
	conductance *= 1.0 + maxf(0.0, wind) * float(profile.get("wind_coupling", 0.0))
	return capacity_j / conductance * (1.0 + maxf(0.0, insulation))

## Air temperature an exposed body effectively feels. Wind only matters when the
## air is colder than skin, and never makes air feel warmer than it is.
static func wind_chill(air_c: float, wind: float) -> float:
	if wind <= 0.0 or air_c >= 33.0:
		return air_c
	return air_c - (33.0 - air_c) * (1.0 - exp(-wind * 0.09)) * 0.45

## Smooth 0..1 ramp used for zone edges and source falloff.
static func ramp(x: float, edge: float) -> float:
	if edge <= 0.0:
		return 1.0 if x > 0.0 else 0.0
	var t := clampf(x / edge, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
