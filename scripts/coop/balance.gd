extends RefCounted
## Upper bounds on additions to each map's existing drifter population.
## No extra loot rolls, boss health, or changes to director simulation limits.
const EXTRA := {"everglades":0.18,"woodlands":0.12,"whiteout":0.09,
	"badlands":0.07,"perimeter":0.10,"terminal":0.08,"eidolon":0.07}
const PRESSURE_WINDOW := 60.0
const MAX_REDUCTION := 0.18
const SITE_RADIUS := 240.0

static func population(zone: String, count: int) -> float:
	var guests := clampi(count-1,0,5)
	return 1.0+float(EXTRA.get(zone,0.0))*float(guests)*1.4/(2.0+guests)

static func pacing(incidents: Array, now: float, overloaded: bool) -> float:
	if overloaded:
		return 1.5
	var pressure := 0.0
	for incident in incidents:
		if incident.kind=="noise":
			pressure += clampf(1.0-(now-incident.at)/PRESSURE_WINDOW,0,1)
	return 1.0-MAX_REDUCTION*pressure/(pressure+4.0)
