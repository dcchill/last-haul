class_name ThermalSample
extends RefCounted
## Reusable result of ThermalWorld.sample(), so per-tick queries allocate nothing.

var air_c := 20.0
var ground_c := 20.0
var wind := 0.0
var humidity := 0.5
var rain := 0.0
var snow := 0.0
var shelter := 0.0
## Degrees added at this point by nearby sources (negative for cooling).
var source_c := 0.0
var volume: ThermalVolume = null
## 0..1 how submerged this point is in standing water.
var immersion := 0.0
## Temperature of that water. NAN means use the air temperature.
var water_c := NAN

## Air plus local sources: what objects at this point exchange heat with.
func effective_c() -> float:
	return air_c + source_c
