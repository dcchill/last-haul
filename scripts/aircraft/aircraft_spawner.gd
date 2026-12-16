extends RefCounted
## Shared ground placement for a found Kestrel and the debug console.

const ID := "kestrel"

static func populate(raid: Raid) -> void:
	var zone := String(raid.conditions.get("zone", ""))
	if not AircraftDB.supports(ID, zone):
		return
	var cfg: Dictionary = AircraftDB.section("spawns").get(zone, {})
	if int(cfg.get("max", 0)) < 1:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("aircraft-%s-%d" % [zone, int(raid.conditions.get("raid_no", 1))])
	if rng.randf() >= float(cfg.chance):
		return
	var sites: Array = cfg.sites
	if sites.is_empty():
		return
	var site: Dictionary = sites[rng.randi_range(0, sites.size() - 1)]
	var a := _place(raid, ID, Basis.IDENTITY, [Vector3(site.x, 0, site.z)])
	if a == null:
		return
	a.state.health = a.state.max_health() * rng.randf_range(cfg.condition[0], cfg.condition[1])
	a.state.fuel_l = a.state.fuel_capacity() * rng.randf_range(cfg.fuel[0], cfg.fuel[1])
	var paints: Dictionary = cfg.paint_weights
	a.state.paint_id = paints.keys()[rng.rand_weighted(PackedFloat32Array(paints.values()))]
	a.refresh()

static func nearby(raid: Raid, id: String) -> Aircraft:
	var p := raid.player
	var basis := Basis(Vector3.UP, p.global_rotation.y)
	var candidates: Array[Vector3] = []
	for distance: float in [8.0, 15.0, 24.0]:
		for i in 12:
			candidates.append(p.global_position - basis.z.rotated(Vector3.UP, i * TAU / 12.0) * distance)
	return _place(raid, id, basis, candidates)

static func _place(raid: Raid, id: String, basis: Basis, candidates: Array[Vector3]) -> Aircraft:
	var def := AircraftDB.get_def(id)
	var radius := float(def.body.rotor_radius)
	# Reserve a square around the rotor plus room behind it for the tail and above for lift.
	var box := BoxShape3D.new()
	box.size = Vector3(radius * 2.0 + 0.5, 8.0, float(def.body.length) + 1.5)
	var clear := PhysicsShapeQueryParameters3D.new()
	clear.shape = box
	clear.collision_mask = Aircraft.WORLD_MASK
	var space := raid.get_world_3d().direct_space_state
	for at in candidates:
		if not raid.zone.bounds.grow(-radius).has_point(Vector2(at.x, at.z)):
			continue
		if raid.zone is ZoneWoodlands:
			var terrain := (raid.zone as ZoneWoodlands).terrain
			if terrain.feature_at(at.x, at.z).y >= 0.5:
				continue
			at.y = terrain.height_at(at.x, at.z)
		var y := _ground(space, at, basis, def.skids.contacts)
		if is_nan(y):
			continue
		at.y = y
		if WaterBody.submersion(raid.get_tree(), at) > 0.0:
			continue
		clear.transform = Transform3D(basis, at + basis * Vector3(0, 4.3, box.size.z * 0.5 - radius - 0.25))
		if not space.intersect_shape(clear, 1).is_empty():
			continue
		return _build(raid, id, basis, at + Vector3.UP * 0.08)
	return null

## Steep wooded slopes can have no landing site. Start the pilot above the canopy.
static func above_woods(raid: Raid, id: String) -> Aircraft:
	var at := raid.player.global_position
	if not raid.zone.bounds.grow(-8.0).has_point(Vector2(at.x, at.z)):
		return null
	var terrain := (raid.zone as ZoneWoodlands).terrain
	at.y = terrain.height_at(at.x, at.z) + 45.0
	var basis := Basis(Vector3.UP, raid.player.global_rotation.y)
	var box := BoxShape3D.new()
	box.size = Vector3(12, 10, 14)
	var clear := PhysicsShapeQueryParameters3D.new()
	clear.shape = box
	clear.collision_mask = Aircraft.WORLD_MASK
	clear.transform = Transform3D(basis, at)
	if not raid.get_world_3d().direct_space_state.intersect_shape(clear, 1).is_empty():
		return null
	return _build(raid, id, basis, at)

## A separate Redline airframe for console encounters. Leave the player's seat alone.
static func redline(raid: Raid, forward: Vector3) -> Aircraft:
	var origin := raid.player.global_position
	var box := BoxShape3D.new()
	box.size = Vector3(14, 10, 14)
	var clear := PhysicsShapeQueryParameters3D.new()
	clear.shape = box
	clear.collision_mask = Aircraft.WORLD_MASK
	var space := raid.get_world_3d().direct_space_state
	for distance: float in [85.0, 50.0, 30.0]:
		for i in 8:
			var offset := forward.rotated(Vector3.UP, i * TAU / 8.0) * distance
			var at := origin + offset
			if not raid.zone.bounds.grow(-8.0).has_point(Vector2(at.x, at.z)):
				continue
			if raid.zone is ZoneWoodlands:
				at.y = maxf(at.y, (raid.zone as ZoneWoodlands).terrain.height_at(at.x, at.z))
			at.y += 45.0
			var basis := Basis.looking_at(-offset, Vector3.UP)
			clear.transform = Transform3D(basis, at)
			if not space.intersect_shape(clear, 1).is_empty():
				continue
			var a := _build(raid, ID, basis, at)
			if a == null:
				return null
			a.faction = Redline.FACTION
			a.state.paint_id = "redline"
			a.state.add_fuel(a.state.fuel_capacity())
			a.pilot_input = AircraftInput.new()
			start_hover(a)
			a.refresh()
			return a
	return null

static func start_hover(a: Aircraft) -> void:
	a.flight.engine_on = true
	a.flight.rpm = 1.0
	a.flight.sync_targets()
	a.state.force_lifecycle(AircraftState.AIRBORNE)
	a.pilot_input.stability = true
	a.pilot_input.hover = true

static func _build(raid: Raid, id: String, basis: Basis, at: Vector3) -> Aircraft:
	var a := Aircraft.create(id)
	if a != null:
		a.transform = raid.global_transform.affine_inverse() * Transform3D(basis, at)
		raid.add_child(a)
	return a

## Reject ledges and uneven ground before constructing the model.
static func _ground(space: PhysicsDirectSpaceState3D, at: Vector3, basis: Basis, contacts: Array) -> float:
	var low := INF
	var high := -INF
	for contact in contacts:
		var foot := at + basis * AircraftDB.vec(contact)
		var ray := PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 3.0, foot + Vector3.DOWN * 5.0, Aircraft.WORLD_MASK)
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or not hit.collider is StaticBody3D or hit.normal.y < 0.97:
			return NAN
		low = minf(low, hit.position.y)
		high = maxf(high, hit.position.y)
		if high - low > 0.22:
			return NAN
	return high
