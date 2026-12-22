extends RefCounted
## Shared ground placement for a found Kestrel and the debug console.

const ID := "kestrel"

static func populate(raid: Raid) -> void:
	var zone := String(raid.conditions.get("zone", ""))
	if not AircraftDB.zone_supported(zone):
		return
	var ops := AircraftOps.new()
	raid.add_child(ops)
	ops.begin(raid)
	_owned(raid, zone, ops)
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
	var a := _place(raid, ID, Basis.IDENTITY, [Vector3(site.x, site.get("y",0), site.z)])
	if a == null:
		return
	a.state.health = a.state.max_health() * rng.randf_range(cfg.condition[0], cfg.condition[1])
	a.state.fuel_l = a.state.fuel_capacity() * rng.randf_range(cfg.fuel[0], cfg.fuel[1])
	var paints: Dictionary = cfg.paint_weights
	a.state.paint_id = paints.keys()[rng.rand_weighted(PackedFloat32Array(paints.values()))]
	a.refresh()

## The player's own aircraft: the one deployed with, set down beside the insertion, and any left
## in the field on this map by an earlier raid, where it was left and as it was left.
static func _owned(raid: Raid, zone: String, ops: AircraftOps) -> void:
	for rec: Dictionary in AircraftHangar.in_field(Profile, zone):
		var site: Dictionary = rec.get("site", {})
		var p: Array = site.get("pos", [0, 0, 0])
		var at := Vector3(float(p[0]), float(p[1]), float(p[2]))
		if raid.zone is ZoneWoodlands:
			at.y = maxf(at.y, (raid.zone as ZoneWoodlands).terrain.height_at(at.x, at.z))
		var a := _build(raid, String(rec.type), Basis(Vector3.UP, float(site.get("yaw", 0.0))), at + Vector3.UP * 0.05)
		if a != null:
			_adopt(a, rec)
			# Ground collision streams in around the player; asleep, it waits where it was left
			# instead of falling through the map before the ground under it exists.
			a.sleeping = true
	var uid := String(Profile.deployed_aircraft)
	var rec := AircraftHangar.record(Profile, uid)
	if rec.is_empty() or not AircraftDB.supports(String(rec.type), zone):
		return
	# Ground collision near the insertion only answers queries after a physics step, so the
	# crew sets it down on the first frame of the raid (AircraftOps).
	ops.pending_deploy = rec

static func set_down(raid: Raid, rec: Dictionary) -> Aircraft:
	# It is flown in by the crew and set down: it needs real flat ground, never mid-air with a
	# cold engine. With none in reach it stays home and the fee comes back (AircraftHangar.settle).
	var ins: Dictionary = AircraftDB.section("insertion")
	var a := nearby(raid, String(rec.type), ins.get("rings_m", [8.0, 15.0, 24.0, 36.0, 52.0, 72.0, 96.0, 125.0]))
	var name := AircraftHangar.name_of(rec)
	var note := ""
	if a != null:
		_adopt(a, rec)
		note = "%s set down %d m from the insertion." % [name, roundi(a.global_position.distance_to(raid.player.global_position))]
	elif raid.zone is ZoneWoodlands and float(rec.data.get("state", {}).get("fuel", 0.0)) >= float(ins.get("air_min_fuel_l", 10.0)):
		# Mountain insertions have nowhere to land: the player is inserted by air instead, at
		# the controls, hovering over the trees with the fuel the aircraft was sent out with.
		a = above_woods(raid, String(rec.type))
		if a != null:
			_adopt(a, rec)
			if raid.player.board_aircraft(a, a.seat_ids()[0]):
				start_hover(a)
				a.refresh()
				note = "No level ground at the insertion: inserted by air in %s, hovering above the trees." % name
			else:
				a.queue_free()
				a = null
	if a == null:
		note = "No flat ground near the insertion: %s stayed in the hangar. Crew fee refunded." % name
	if Profile.aircraft_notice == "":
		Profile.aircraft_notice = note
	raid.notify(note)
	return a

static func _adopt(a: Aircraft, rec: Dictionary) -> void:
	a.from_dict(rec.data)
	for item: ItemStack in a.cargo.stacks():
		item.mark_brought_in()
	a.uid = String(rec.uid)
	a.faction = "player"
	a.refresh()

static func nearby(raid: Raid, id: String, rings: Array = [8.0, 15.0, 24.0]) -> Aircraft:
	var p := raid.player
	var basis := Basis(Vector3.UP, p.global_rotation.y)
	var candidates: Array[Vector3] = []
	for distance: float in rings:
		var n := 12 if distance < 30.0 else (20 if distance < 130.0 else 32)
		for i in n:
			candidates.append(p.global_position - basis.z.rotated(Vector3.UP, i * TAU / n) * distance)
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
		if raid.zone.play_limit and raid.zone.play_limit.distance(at)<radius:
			continue
		var unsupported := false
		var y := NAN
		if raid.zone is ZoneWoodlands:
			var terrain := (raid.zone as ZoneWoodlands).terrain
			if terrain.feature_at(at.x, at.z).y >= 0.5:
				continue
			at.y = terrain.height_at(at.x, at.z)
			y = _ground(space, at, basis, def.skids.contacts)
			if y == INF:
				# Beyond the collision streamed around the player: judge the ground from the
				# terrain data itself, and keep clear of the forest, whose trunks are not there yet.
				y = _terrain_ground(terrain, at, basis, def.skids.contacts)
				unsupported = true
		else:
			y = _ground(space, at, basis, def.skids.contacts)
		if is_nan(y) or y == INF:
			continue
		at.y = y
		if WaterBody.submersion(raid.get_tree(), at) > 0.0:
			continue
		clear.transform = Transform3D(basis, at + basis * Vector3(0, 4.3, box.size.z * 0.5 - radius - 0.25))
		if not space.intersect_shape(clear, 1).is_empty():
			continue
		var a := _build(raid, id, basis, at + Vector3.UP * 0.08)
		if a != null and unsupported:
			a.sleeping = true
		return a
	return null

## Level, open ground from the Woodlands height data, or NAN.
static func _terrain_ground(terrain, at: Vector3, basis: Basis, contacts: Array) -> float:
	if terrain.slope_at(at.x, at.z) > 0.18 or terrain.forest_at(at.x, at.z) > 0.3:
		return NAN
	var low := INF
	var high := -INF
	for contact in contacts:
		var foot := at + basis * AircraftDB.vec(contact)
		var h: float = terrain.height_at(foot.x, foot.z)
		low = minf(low, h)
		high = maxf(high, h)
	return high if high - low <= 0.22 else NAN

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

## Reject ledges and uneven ground before constructing the model. INF: no ground found at all.
static func _ground(space: PhysicsDirectSpaceState3D, at: Vector3, basis: Basis, contacts: Array) -> float:
	var low := INF
	var high := -INF
	for contact in contacts:
		var foot := at + basis * AircraftDB.vec(contact)
		var ray := PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 3.0, foot + Vector3.DOWN * 5.0, Aircraft.WORLD_MASK)
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			return INF
		if not hit.collider is StaticBody3D or hit.normal.y < 0.97:
			return NAN
		low = minf(low, hit.position.y)
		high = maxf(high, hit.position.y)
		if high - low > 0.22:
			return NAN
	return high
