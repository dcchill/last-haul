extends RefCounted
## One independent lottery per fixed site. No draws from loot or AI streams.
static var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/wildlife.json"))

static func eligible(c: Dictionary) -> bool:
	return cfg.regions.has(c.get("zone","")) and c.get("population","medium") != "none" and not c.get("whiteout_clear",false)

static func roll(c: Dictionary, site: Array, exposure: float) -> Dictionary:
	var group := "%s/%s/%s" % [c.zone,c.seed,site[0]]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(group)
	var habitat: String = site[1]
	var weights: Dictionary = cfg.habitats[habitat]
	var key: String = weights.keys()[rng.rand_weighted(PackedFloat32Array(weights.values()))]
	var species: Dictionary = cfg.species[key]
	var climate: Dictionary = c.get("climate",{})
	var activity: float = cfg.regions[c.zone].activity
	if c.get("time") == "dusk":
		activity += species.crepuscular
	if float(climate.get("base_c",20)) >= 26 and habitat != "wash":
		activity *= .72
	if habitat != "den":
		activity *= 1. - .35*float(climate.get("precip_rate",0))
	var apex: bool = habitat == "den" and rng.randf() < cfg.limits.apex
	if not apex and rng.randf() >= activity:
		return {}
	var stage := 0
	if apex:
		stage = 3
	elif rng.randf() < cfg.limits.altered + exposure * cfg.limits.exposure_bonus:
		stage = rng.rand_weighted(PackedFloat32Array(cfg.stages.map(func(s): return s.weight)))
	var count := int(species.sizes[rng.randi_range(0,species.sizes.size()-1)])
	var point := Vector3(site[2],0,site[3])
	var members := []
	for i in count:
		# One lingering deer among ordinary herdmates. In a pack, a second
		# dog can be affected, but need not share the leader's severity.
		var level := stage if i==0 else 0
		if key == "dog" and i==1 and stage>0 and rng.randf()<.48:
			level = 1
		members.append({"id":group+"/%d"%i,"group":group,"species":key,"stage":level,"apex":apex})
	return {"group":group,"center":point,"members":members,"stage":stage,"habitat":habitat,"exposure":exposure}

static func sources(raid: Raid) -> PackedVector3Array:
	var result := PackedVector3Array()
	for c: Contamination in raid.get_tree().get_nodes_in_group(Contamination.GROUP):
		if c.rate > 0 and raid.zone.is_ancestor_of(c):
			result.append(c.global_position)
	return result

static func exposure_at(point: Vector3, sources_: PackedVector3Array) -> float:
	var best := 0.
	for p in sources_:
		best = maxf(best,1.-point.distance_to(p)/cfg.limits.source_m)
	return best

static func plan(raid: Raid) -> Array:
	var c := raid.conditions
	if not eligible(c):
		return []
	var region: Dictionary = cfg.regions[c.zone]
	var sites: Array = region.sites.duplicate()
	if region.has("grid_m"):
		# The DEM is nearly 60 km². Fixed survey cells span remote routes.
		# Do not query their streamed solids until within the solid ring.
		var bounds := raid.zone.bounds.grow(-100)
		var stride := int(region.grid_m)
		for x in range(int(bounds.position.x),int(bounds.end.x),stride):
			for z in range(int(bounds.position.y),int(bounds.end.y),stride):
				if raid.zone.terrain.slope_at(x,z) < .4 and raid.zone.terrain.feature_at(x,z).length() < .35:
					sites.append(["glade_%s_%s"%[x,z],"clearing",x,z])
	var local := sources(raid)
	var groups := []
	for site in sites:
		var center := Vector3(site[2],0,site[3])
		var pack := roll(c,site,exposure_at(center,local))
		if not pack.is_empty():
			groups.append(pack)
	return groups
