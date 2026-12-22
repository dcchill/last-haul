class_name VehicleSpawner
extends RefCounted
## Which vehicles stand on a map at the start of a raid, and where. The roll is pure data
## (same raid number, same vehicles) so it can be tested without a scene; `populate` then
## puts the vehicles in the raid wherever the ground and the clearance allow. The sites are
## in data/vehicles.json under "spawns", by zone, and MapVehicleSpawn pieces add more.

const VEHICLE_ID := "suv_utility"
## Where, behind the player's insertion point, their own vehicle waits.
const OWN_OFFSET := Vector3(0.0, 0.0, -5.0)

static func config(zone_id: String) -> Dictionary:
	return (VehicleDB.data().get("spawns", {}) as Dictionary).get(zone_id, {})

static func supported(zone_id: String) -> bool:
	return not config(zone_id).is_empty()

## What would stand where. Each entry: {site, type, fuel (litres), parts {slot: condition or -1
## for missing}, locked, key_tag, key (whether a key lies nearby), can (litres of fuel in the
## cargo, 0 for none)}. Uses its own generator so it never shifts the other raid rolls.
static func roll(zone_id: String, raid_no: int, extra_sites: Array = []) -> Array:
	var c := config(zone_id)
	if c.is_empty():
		return []
	var r := RandomNumberGenerator.new()
	r.seed = hash("vehicles-%s-%d" % [zone_id, raid_no])
	var sites: Array = (c.sites as Array).duplicate(true)
	sites.append_array(extra_sites)
	# Shuffle deterministically.
	for i in range(sites.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = sites[i]
		sites[i] = sites[j]
		sites[j] = tmp
	var n := mini(sites.size(), r.randi_range(int(c.count[0]), int(c.count[1])))
	var out: Array = []
	for i in n:
		var def := VehicleDB.get_def(VEHICLE_ID)
		var wreck := r.randf() < float(c.wreck_chance)
		var cond_lo := float(c.condition[0]) * (0.4 if wreck else 1.0)
		var cond_hi := float(c.condition[1]) * (0.6 if wreck else 1.0)
		var parts := {}
		for slot: Dictionary in def.slots:
			if String(slot.item) == "":
				# Chassis: its own condition is what a wreck is.
				parts[slot.id] = r.randf_range(cond_lo, cond_hi)
				continue
			if r.randf() < float((c.missing as Dictionary).get(slot.id, 0.0)):
				parts[slot.id] = -1.0
			else:
				parts[slot.id] = r.randf_range(cond_lo, cond_hi)
		var fuel := 0.0 if wreck else r.randf_range(float(c.fuel[0]), float(c.fuel[1])) * float(def.fuel.capacity_l)
		var locked := r.randf() < float(c.lock_chance)
		out.append({
			"site": sites[i], "type": VEHICLE_ID, "fuel": fuel, "parts": parts, "locked": locked,
			"key_tag": "found-%s-%d-%d" % [zone_id, raid_no, i] if locked else "",
			"key": locked and r.randf() < float(c.get("key_chance", 0.35)),
			"can": r.randf_range(3.0, 8.0) if r.randf() < float(c.get("can_chance", 0.4)) else 0.0,
		})
	return out

## A vehicle as rolled. Not yet in any scene.
static func build(entry: Dictionary) -> Vehicle:
	var v := Vehicle.create(String(entry.type))
	if v == null:
		return null
	for id: String in entry.parts:
		var cond: float = entry.parts[id]
		if cond < 0.0:
			v.state.parts[id] = {"item": "", "condition": 0.0, "charge": 0.0}
		else:
			v.state.parts[id].condition = cond
			v.state.parts[id].charge = clampf(cond, 0.2, 1.0)
	v.state.fuel_l = minf(float(entry.fuel), v.state.fuel_capacity())
	if bool(entry.locked):
		v.access.lock_up(String(entry.key_tag))
	if float(entry.can) > 0.0:
		var can := ItemStack.create(VehicleGarage.FUEL_ITEM)
		can.durability = float(entry.can)
		v.cargo.add_auto(can)
	v.refresh()
	return v

## Where a vehicle can stand at `site` ({at: [x, z], yaw}): on ground, level enough, clear of
## solid things. Null when it cannot.
static func place(world: World3D, v: Vehicle, site: Dictionary) -> Variant:
	var at := Vector3(float(site.at[0]), float(site.get("y",0.0)), float(site.at[1]))
	var space := world.direct_space_state
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 40.0, at + Vector3.DOWN * 40.0, Vehicle.WORLD_MASK)
	var hit := space.intersect_ray(q)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.93:
		return null
	var surface := String((hit.collider as Object).get_meta("surface", "")) if hit.collider != null else ""
	# Water and thick vegetation are no place to park.
	if surface in ["water", "mud", "sand"] or WaterBody.submersion(Engine.get_main_loop() as SceneTree, hit.position) > 0.0:
		return null
	var pose := Transform3D(Basis(Vector3.UP, deg_to_rad(float(site.get("yaw", 0.0)))), hit.position + Vector3.UP * 0.1)
	return pose if _clear(space, v, pose) else null

static func _clear(space: PhysicsDirectSpaceState3D, v: Vehicle, pose: Transform3D) -> bool:
	for cs in v.get_children():
		if not cs is CollisionShape3D:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cs.shape
		# A little above the road so the road itself is not touched.
		q.transform = Transform3D(pose.basis, pose.origin + Vector3.UP * 0.25) * cs.transform
		q.collision_mask = Vehicle.WORLD_MASK | (1 << 1) | (1 << 2)
		if not space.intersect_shape(q, 1).is_empty():
			return false
	return true

## Puts the rolled vehicles, and the player's own if they are bringing one, into `raid`.
## Returns the vehicles placed.
static func populate(raid: Node, zone_id: String, raid_no: int) -> Array[Vehicle]:
	var placed: Array[Vehicle] = []
	var extra: Array = []
	if raid.zone != null:
		extra = raid.zone.vehicle_sites.duplicate(true)
	for entry: Dictionary in roll(zone_id, raid_no, extra):
		var v := build(entry)
		if v == null:
			continue
		raid.add_child(v)
		var pose = place(raid.get_world_3d(), v, entry.site)
		if pose == null:
			raid.remove_child(v)
			v.free()
			continue
		v.global_transform = pose
		placed.append(v)
		if bool(entry.key):
			var key := VehicleAccess.make_key(String(entry.key_tag))
			raid.spawn_loose_item(key, pose * Vector3(2.5, 0.0, 0.0) + Vector3.UP * 0.2)
	var own := bring_own(raid)
	if own != null:
		placed.append(own)
	return placed

## The vehicle the player chose to deploy with, set down just ahead of where they come in.
static func bring_own(raid: Node) -> Vehicle:
	var rec := VehicleGarage.record(Profile, Profile.deployed_vehicle)
	if rec.is_empty():
		return null
	var v := VehicleGarage.build(rec)
	if v == null:
		return null
	for item: ItemStack in v.cargo.stacks():
		item.mark_brought_in()
	raid.add_child(v)
	var spawn: Transform3D = raid.zone.player_spawn
	var space: PhysicsDirectSpaceState3D = raid.get_world_3d().direct_space_state
	# Try a few spots around the insertion; stand it beside the player if none is clear.
	for offset: Vector3 in [Vector3(0, 0, -6), Vector3(5, 0, -4), Vector3(-5, 0, -4), Vector3(0, 0, 6), Vector3(7, 0, 0), Vector3(-7, 0, 0)]:
		var at: Vector3 = spawn * offset
		var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 6.0, at + Vector3.DOWN * 10.0, Vehicle.WORLD_MASK)
		var hit := space.intersect_ray(q)
		if hit.is_empty() or (hit.normal as Vector3).y < 0.93:
			continue
		var pose := Transform3D(Basis(spawn.basis.get_rotation_quaternion()), hit.position + Vector3.UP * 0.1)
		if _clear(space, v, pose):
			v.global_transform = pose
			return v
	raid.remove_child(v)
	v.free()
	return null
