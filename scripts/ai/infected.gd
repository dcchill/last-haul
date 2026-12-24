class_name Infected
extends CharacterBody3D
## Base infected actor. Owns sensing (vision + hearing -> awareness), navigation,
## doors, damage, death/harvest and procedural animation. Archetype subclasses
## implement `_think` (decisions) and tune stats. Every state change records a
## reason that the F3 debug overlay shows.

signal died(actor)

enum S { REST, IDLE, PATROL, INVESTIGATE, SEARCH, STALK, CHASE, ATTACK, RETREAT, RETURN, STAGGER, CHARGE, STUNNED, DEAD, FLEE }
const STATE_NAMES := ["REST", "IDLE", "PATROL", "INVESTIGATE", "SEARCH", "STALK", "CHASE", "ATTACK", "RETREAT", "RETURN", "STAGGER", "CHARGE", "STUNNED", "DEAD", "FLEE"]

var kind := "infected"
var max_hp := 100.0
var hp := 100.0
var walk_speed := 1.4
var run_speed := 5.0
var vision_range := 25.0
var vision_fov := 110.0
var hearing := 1.0
var awareness_rate := 1.2
var radius := 0.35
var height := 1.75
var attack_range := 1.6
var stagger_threshold := 25.0
var harvest_item := ""
var harvest_chance := 1.0

var state: int = S.IDLE
var state_t := 0.0
var reason := "spawned"
var awareness := 0.0
var target: Node3D = null
var last_known := Vector3.ZERO
var last_seen_t := 999.0
var investigate_pos := Vector3.ZERO
var home := Vector3.ZERO
var territory := 0.0
var patrol: Array = []
var patrol_i := 0
var resting := false
var sees_target := false
## How often a hunter checks whether water has put its prey out of reach, and how long
## a sound from the player keeps it interested enough to care.
const CUTOFF_CHECK_S := 0.5
const PLAYER_CUE_S := 6.0
const FLEE_DIST := 35.0
const FLEE_MAX_S := 10.0
var _cutoff_t := 0.0
var _player_cue_t := 0.0
var _flee_goal := Vector3.INF

var rig: Node3D
var joints: Dictionary = {}
var meshes: Array = []
var hitboxes: Array = []
var debug_label: Label3D
var _echo := 0.0
var _vocal_t := 0.0
var _last_vocal := -10.0

const Routes := preload("res://scripts/raid/raid_routes.gd")
var routes: Routes
var _path: PackedVector3Array = PackedVector3Array()
var _path_i := 0
var _path_goal := Vector3.INF
var _repath_t := 0.0
var _stuck_t := 0.0
var _door_t := 0.0
var _door_pause := 0.0
var _anim_attack := 0.0
var _anim_stagger := 0.0
var _move_speed := 0.0
var _facing := 0.0
var _dmg_window := 0.0
var _sense_t := 0.0
var _visible_hostile: Node3D
var harvested := false
var ragdoll: PhysicalBoneSimulator3D = null
var _last_hit_joint := ""
var _harvest_box: StaticBody3D = null
var raid_ref: Node = null

## Body temperature and its effect on speed and senses.
var heat := InfectedThermal.new()
## What a thermal optic sees of this body, alive and as a cooling corpse.
var thermal_signature: ThermalSignature
## Air at this body when its temperature last stepped.
var _air_c := 20.0
var _refuge_active := false
var _refuge_pos := Vector3.ZERO
var _refuge_t := 0.0
var _refuge_held := false
var _refuge_cd := 20.0

func _init() -> void:
	collision_layer = 1 << 2
	collision_mask = 1 | (1 << 1) | (1 << 2) | (1 << 6)
	floor_max_angle = deg_to_rad(46)
	floor_snap_length = 0.4

func _ready() -> void:
	add_to_group("infected")
	_configure()
	heat.setup(kind)
	hp = max_hp
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = height
	var cs := CollisionShape3D.new()
	cs.shape = cap
	cs.position.y = height * 0.5
	add_child(cs)
	rig = InfectedModels.build(kind)
	add_child(rig)
	routes = raid_ref.routes if raid_ref is Raid else Routes.new()
	if raid_ref is Raid and raid_ref.zone is ZoneEverglades:
		_sleep_driver = rig.get_node_or_null("SkinDriver") as InfectedSkin
	joints = rig.get_meta("j")
	meshes = rig.get_meta("meshes")
	for mi in meshes:
		mi.material_overlay = Mats.echo_overlay()
		# Off the default layer so story and bullet-hole decals never paint onto them.
		mi.layers = Zone.CHARACTER_LAYER
	_build_hitboxes()
	thermal_signature = ThermalSignature.attach(self, kind, rig, func(): return heat.temp_c)
	debug_label = Label3D.new()
	debug_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	debug_label.no_depth_test = true
	debug_label.font_size = 28
	debug_label.pixel_size = 0.005
	debug_label.position.y = height + 0.5
	debug_label.visible = false
	add_child(debug_label)
	Stimuli.register(self)
	home = global_position
	_facing = rotation.y
	rotation = Vector3.ZERO
	if resting:
		set_state(S.REST, "resting at spawn")
	elif not patrol.is_empty():
		set_state(S.PATROL, "patrol route")
	else:
		set_state(S.IDLE, "idle at spawn")

## Stable across a pooled representation change for Drifters.
func contact_id() -> int:
	return get_instance_id()

func _exit_tree() -> void:
	Stimuli.unregister(self)

# ------------------------------------------------------------------ overridable

func _configure() -> void:
	pass

func _build_hitboxes() -> void:
	_add_hitbox("head", 3.0, "head", _sphere(0.13), Vector3(0, 0.1, 0.02))
	_add_hitbox("torso", 1.0, "chest", _box(Vector3(0.38, 0.42, 0.26)), Vector3(0, 0.15, 0))
	_add_hitbox("torso", 1.0, "spine", _box(Vector3(0.32, 0.44, 0.22)), Vector3(0, 0.08, 0))
	for s in ["l", "r"]:
		_add_hitbox("limb", 0.7, "hip_" + s, _box(Vector3(0.16, 0.96, 0.16)), Vector3(0, -0.42, 0))
		_add_hitbox("limb", 0.6, "shoulder_" + s, _box(Vector3(0.12, 0.6, 0.12)), Vector3(0, -0.3, 0))

func _think(_dt: float) -> void:
	pass

func on_alerted_by_damage(_info: DamageInfo) -> void:
	pass

# ------------------------------------------------------------------ helpers

func _sphere(r: float) -> SphereShape3D:
	var s := SphereShape3D.new()
	s.radius = r
	return s

func _box(size: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = size
	return b

func _add_hitbox(zone: String, mult: float, joint: String, shape: Shape3D, offset: Vector3) -> Hitbox:
	var h := Hitbox.make(self, zone, mult, shape, offset)
	# Skinned rigs hang their arms splayed out from the shoulder joint; follow that line.
	if joint.begins_with("shoulder_") and rig.has_meta("arm_splay"):
		var tilt := deg_to_rad(float(rig.get_meta("arm_splay"))) * (-1.0 if joint.ends_with("_l") else 1.0)
		h.rotation.z = tilt
	joints[joint].add_child(h)
	hitboxes.append(h)
	return h

## Raid-level simulation LOD: a sleeping infected skips physics and animation.
var sleeping := false
var _sleep_driver: InfectedSkin

func can_sleep() -> bool:
	return state in [S.REST, S.IDLE, S.PATROL, S.RETURN] and is_physics_processing()

func sleep_ai() -> void:
	sleeping = true
	velocity = Vector3.ZERO
	set_physics_process(false)
	# The child driver processes independently. The proxy pose stays fixed
	# while asleep, so there is nothing to transfer to the skeleton.
	if _sleep_driver:
		_sleep_driver.set_process(false)

func wake_ai() -> void:
	if sleeping:
		sleeping = false
		set_physics_process(true)
		if _sleep_driver:
			_sleep_driver.set_process(true)

func set_state(s: int, why: String) -> void:
	if state == S.DEAD:
		return
	wake_ai()
	if s != state:
		state_t = 0.0
	state = s
	reason = why

func hearing_mult() -> float:
	if state == S.DEAD:
		return 0.0
	return hearing * heat.sense_mult * (0.45 if state == S.REST else 1.0)

func player() -> Player:
	return raid_ref.player if raid_ref and is_instance_valid(raid_ref.player) else null

func valid_target() -> bool:
	return raid_ref != null and raid_ref.is_valid_combatant(target) and raid_ref.are_hostile(self, target)

func eye_pos() -> Vector3:
	return (joints.head as Node3D).global_position if joints.has("head") else global_position + Vector3.UP * height * 0.9

func flat_dist(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()

func line_of_sight(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | (1 << 6))
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func facing_dir() -> Vector3:
	return Vector3(sin(_facing), 0, cos(_facing))

## Whether the player is looking roughly at this actor (and can see it).
func player_is_watching(p: Player, dot_min := 0.86) -> bool:
	var to_me := (global_position + Vector3.UP * height * 0.6 - p.eye_pos())
	if to_me.length() > 40.0:
		return false
	return p.look_dir().dot(to_me.normalized()) > dot_min and line_of_sight(p.eye_pos(), global_position + Vector3.UP * height * 0.6)

func player_busy(p: Player) -> bool:
	return p.weapons.state == "reloading" or p.condition.using_item() or p.ui_open or p.hold_target != null or p.carrying_bulky()

# ------------------------------------------------------------------ perception

func _perceive(dt: float) -> void:
	sees_target = false
	_sense_t -= dt
	if not valid_target():
		target = null
	var visible: Node3D
	if _sense_t <= 0.0:
		_sense_t = 0.15
		_visible_hostile = null
		var best := vision_range
		for candidate in raid_ref.hostile_targets_for(self):
			var delta: Vector3 = candidate.global_position - global_position
			var d: float = delta.length()
			var vr := vision_range
			if candidate is Player:
				if candidate.crouching:
					vr *= 0.65
				if candidate.velocity.length() < 0.3:
					vr *= 0.8
				vr *= candidate.character.mod("visibility_mult")
				vr *= candidate.light_detect_mult()*candidate.helix.recognition(d,kind,target==candidate and awareness>.45)
			if state == S.REST:
				vr *= 0.35
			if d >= minf(vr, best):
				continue
			var ang := rad_to_deg(facing_dir().angle_to(Vector3(delta.x, 0, delta.z).normalized()))
			if ang >= vision_fov * 0.5 and d >= 2.5:
				continue
			if line_of_sight(eye_pos(), raid_ref.actor_eye_pos(candidate)) or line_of_sight(eye_pos(), candidate.global_position + Vector3.UP * 0.9):
				visible = candidate
				_visible_hostile = candidate
				best = d
	else:
		visible = _visible_hostile if raid_ref.is_valid_combatant(_visible_hostile) and raid_ref.are_hostile(self, _visible_hostile) else null
	if visible != null:
		sees_target = true
		var prox := clampf(1.5 - global_position.distance_to(visible.global_position) / vision_range, 0.3, 1.5)
		awareness = minf(1.0, awareness + dt * awareness_rate * heat.sense_mult * prox)
		last_known = visible.global_position
		last_seen_t = 0.0
		if awareness >= 1.0 or target == visible:
			target = visible
			if visible is Scavenger:
				set_state(S.CHASE, "spotted scavenger")
	if not sees_target:
		last_seen_t += dt
		if state not in [S.CHASE, S.ATTACK, S.STALK, S.CHARGE]:
			awareness = maxf(0.0, awareness - dt * 0.12)
	if awareness >= 1.0 and target == null and visible != null:
		target = visible

func on_stimulus(pos: Vector3, rad: float, skind: String, source: Node, d: float) -> void:
	if state == S.DEAD:
		return
	wake_ai()
	var reach := rad * hearing_mult()
	var intensity := 1.0 - d / maxf(reach, 0.01)
	# Walls muffle: occluded sounds carry half as far.
	if intensity < 0.6 and not line_of_sight(eye_pos(), pos + Vector3.UP * 0.5):
		intensity -= 0.5
	if intensity <= 0.0:
		return
	var from_hostile: bool = source != null and raid_ref != null and raid_ref.are_hostile(self, source)
	var from_player := source is Player
	if from_player:
		_player_cue_t = PLAYER_CUE_S
	# Nothing turns a fleeing infected around.
	if state == S.FLEE:
		return
	if from_hostile and intensity > 0.55 and d < 8.0:
		awareness = 1.0
		target = source as Node3D
		last_known = pos
		last_seen_t = 0.0
	_heard(pos, intensity, skind, from_player)

## Archetypes override for custom reactions; default: investigate.
func _heard(pos: Vector3, intensity: float, skind: String, from_player: bool) -> void:
	if state in [S.CHASE, S.ATTACK, S.CHARGE, S.STAGGER, S.STUNNED]:
		if from_player:
			last_known = pos
		return
	if state == S.REST and intensity < 0.25:
		return
	investigate_pos = pos
	awareness = maxf(awareness, 0.35 + intensity * 0.4)
	set_state(S.INVESTIGATE, "heard %s" % skind)

# ------------------------------------------------------------------ frame

func _physics_process(dt: float) -> void:
	if state == S.DEAD:
		velocity.x = 0
		velocity.z = 0
		velocity.y -= 9.8 * dt
		move_and_slide()
		return
	state_t += dt
	_dmg_window = maxf(0.0, _dmg_window - dt * 30.0)
	_perceive(dt)
	_check_cut_off(dt)
	if state == S.FLEE:
		_think_flee(dt)
	elif _refuge_active:
		_think_refuge(dt)
	else:
		_think(dt)
	_stay_out_of_water()
	if not is_on_floor():
		velocity.y -= 9.8 * dt
	else:
		velocity.y = -0.5
	move_and_slide()
	rig.rotation.y = _facing
	_vocal_t -= dt
	if debug_label.visible:
		debug_label.text = "%s %s\n%s\nhp %d  aw %.2f" % [kind, STATE_NAMES[state], reason, int(hp), awareness]

func _process(dt: float) -> void:
	# Posed every rendered frame (not per physics tick) so skinned limbs move smoothly at any
	# refresh rate; the body itself is physics-interpolated.
	if is_physics_processing():
		_animate(dt)
	if raid_ref and raid_ref.debug_ai != debug_label.visible:
		debug_label.visible = raid_ref.debug_ai

# ------------------------------------------------------------------ movement

func stop_moving() -> void:
	velocity.x = move_toward(velocity.x, 0.0, 0.5)
	velocity.z = move_toward(velocity.z, 0.0, 0.5)
	_move_speed = Vector2(velocity.x, velocity.z).length()

## Navigates toward a goal; returns true when arrived.
func move_to(goal: Vector3, base_speed: float, dt: float, arrive := 0.8) -> bool:
	var speed := base_speed * heat.speed_mult
	if flat_dist(goal) <= arrive and absf(goal.y - global_position.y) < 2.0:
		stop_moving()
		return true
	_repath_t -= dt
	if _path_goal.distance_to(goal) > 1.0 or _repath_t <= 0.0 or _path_i >= _path.size():
		_repath(goal)
	var next := goal
	while _path_i < _path.size():
		next = _path[_path_i]
		if flat_dist(next) < 0.6 and absf(next.y - global_position.y) < 1.2:
			_path_i += 1
		else:
			break
	if _path_i >= _path.size():
		next = goal
	if _door_pause > 0.0:
		_door_pause -= dt
		stop_moving()
		return false
	var dir := next - global_position
	dir.y = 0
	if dir.length() > 0.01:
		dir = dir.normalized()
	var v := dir * speed
	velocity.x = lerpf(velocity.x, v.x, clampf(dt * 8.0, 0, 1))
	velocity.z = lerpf(velocity.z, v.z, clampf(dt * 8.0, 0, 1))
	_move_speed = Vector2(velocity.x, velocity.z).length()
	_turn_toward(global_position + dir, dt, 8.0)
	_handle_doors(dt)
	# Stuck detection: if barely moving while trying to, repath.
	if _move_speed < speed * 0.25 and speed > 0.5:
		_stuck_t += dt
		if _stuck_t > 1.2:
			_stuck_t = 0.0
			_repath_t = 0.0
			velocity += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 2.0
	else:
		_stuck_t = 0.0
	return false

func _repath(goal: Vector3) -> void:
	var map := get_world_3d().navigation_map
	_path = routes.path(map, global_position, goal)
	_path_i = 1 if _path.size() > 1 else 0
	_path_goal = goal
	_repath_t = 0.6

func _turn_toward(p: Vector3, dt: float, rate := 6.0) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() < 0.01:
		return
	var want := atan2(d.x, d.z)
	_facing = lerp_angle(_facing, want, clampf(dt * rate, 0, 1))

func _handle_doors(dt: float) -> void:
	_door_t -= dt
	if _door_t > 0.0:
		return
	_door_t = 0.25
	var from := global_position + Vector3.UP * 1.0
	var q := PhysicsRayQueryParameters3D.create(from, from + facing_dir() * (radius + 0.9), 1 << 6)
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var door = hit.collider.get_meta("interactable") if hit.collider.has_meta("interactable") else null
	if door is Door and not door.is_open and not door.locked:
		_open_door(door)

func _open_door(door: Door) -> void:
	_door_pause = 0.7
	door.force_open(global_position)

func random_nav_point_near(center: Vector3, r: float) -> Vector3:
	var map := get_world_3d().navigation_map
	var p := center + Vector3(randf_range(-r, r), 0, randf_range(-r, r))
	return routes.closest(map, p)

# ------------------------------------------------------------------ water

## The last word on movement: lunges, charges and shoves don't follow the navmesh, so
## none of them may carry the body off the bank. One already in the water wades out.
func _stay_out_of_water() -> void:
	var tree := get_tree()
	if tree.get_first_node_in_group(WaterBody.GROUP) == null:
		return
	if WaterBody.submersion(tree, global_position) > WaterBody.WADE_LIMIT:
		var shore := routes.closest(get_world_3d().navigation_map, global_position)
		var out := Vector3(shore.x - global_position.x, 0.0, shore.z - global_position.z)
		if out.length() > 0.1:
			out = out.normalized() * walk_speed
			velocity.x = out.x
			velocity.z = out.z
		return
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if flat.length() < 0.05:
		return
	var ahead := global_position + flat.normalized() * (radius + 0.25)
	if WaterBody.too_deep(get_world_3d(), tree, ahead):
		velocity.x = 0.0
		velocity.z = 0.0
		_move_speed = 0.0

## Whether water is what keeps this actor from the player: the player is in it, or the
## walk stops short and open water lies across the rest of the way.
func cut_off_by_water(p: Player) -> bool:
	var tree := get_tree()
	if tree.get_first_node_in_group(WaterBody.GROUP) == null:
		return false
	var feet := p.global_position
	if p.swimming() or WaterBody.submersion(tree, feet) > WaterBody.WADE_LIMIT:
		return true
	var map := get_world_3d().navigation_map
	var path := routes.path(map, global_position, feet)
	var end := path[path.size() - 1] if not path.is_empty() else global_position
	if Vector2(end.x - feet.x, end.z - feet.z).length() <= attack_range and absf(end.y - feet.y) < 1.6:
		return false
	var steps := ceili(end.distance_to(feet))
	var top := maxf(end.y, feet.y)
	for n in range(1, steps):
		var at := end.lerp(feet, float(n) / steps)
		if WaterBody.too_deep(get_world_3d(), tree, Vector3(at.x, top, at.z)):
			return true
	return false

## Hunters that find their prey across water lose their nerve and run.
func _check_cut_off(dt: float) -> void:
	_player_cue_t = maxf(0.0, _player_cue_t - dt)
	_cutoff_t -= dt
	if _cutoff_t > 0.0 or state in [S.FLEE, S.STAGGER, S.STUNNED]:
		return
	_cutoff_t = CUTOFF_CHECK_S
	if target == null and _player_cue_t <= 0.0:
		return
	if target != null and not target is Player:
		return
	var p := player()
	if p == null or p.dead or not cut_off_by_water(p):
		return
	target = null
	_refuge_active = false
	_flee_goal = Vector3.INF
	_vocal("pain", 1.0)
	set_state(S.FLEE, "prey across water")

func _think_flee(dt: float) -> void:
	var p := player()
	var far := p == null or flat_dist(p.global_position) >= FLEE_DIST
	if far or state_t > FLEE_MAX_S:
		target = null
		awareness = 0.0
		_player_cue_t = 0.0
		_end_flee()
		return
	if _flee_goal == Vector3.INF or move_to(_flee_goal, run_speed, dt, 1.5):
		_flee_goal = _pick_flee_goal(p.global_position)
		_repath(_flee_goal)

## The reachable spot, among a fan of directions away from the threat, that ends up
## farthest from it.
func _pick_flee_goal(threat: Vector3) -> Vector3:
	var map := get_world_3d().navigation_map
	var away := Vector3(global_position.x - threat.x, 0.0, global_position.z - threat.z)
	away = away.normalized() if away.length() > 0.1 else -facing_dir()
	var from := routes.closest(map, global_position)
	var best := global_position
	var best_score := -INF
	for turn: float in [0.0, -0.6, 0.6, -1.3, 1.3, -2.0, 2.0]:
		var to := routes.closest(map, global_position + away.rotated(Vector3.UP, turn) * 15.0)
		var path := routes.path_on_mesh(map, from, to)
		if path.is_empty():
			continue
		var end := path[path.size() - 1]
		var score := end.distance_to(threat) - absf(turn)
		if score > best_score and end.distance_to(from) > 2.0:
			best = end
			best_score = score
	return best

## Settles where it ended up. Territorial kinds go home instead.
func _end_flee() -> void:
	if territory <= 0.0:
		home = global_position
		patrol = []
	set_state(S.RETURN, "got away from the water")

# ------------------------------------------------------------------ temperature

## Called by the raid about once a second, including while this actor is asleep.
func thermal_update(world: ThermalWorld, s: ThermalSample, dt: float) -> void:
	world.sample(global_position + Vector3.UP, s)
	var effort := clampf(_move_speed / maxf(run_speed, 0.1), 0.0, 1.0) if not sleeping else 0.0
	_air_c = s.effective_c()
	heat.step(dt, _air_c, effort)
	_refuge_cd -= dt
	if sleeping or _refuge_active or _refuge_cd > 0.0 or target != null:
		return
	if state not in [S.IDLE, S.PATROL, S.RETURN]:
		return
	var want := heat.wanted_direction()
	if want == 0:
		return
	var r: Dictionary = InfectedThermal.refuge_cfg()
	_refuge_cd = float(r.retry_s)
	var spot := world.find_refuge(global_position, float(r.search_m), want > 0, float(r.min_gain_c))
	if spot == Vector3.INF:
		return
	var reachable := _reachable_point(spot, float(r.reach_m))
	if reachable == Vector3.INF or not accepts_refuge(reachable):
		return
	_refuge_pos = reachable
	_refuge_active = true
	_refuge_held = false
	_refuge_t = float(r.travel_s)
	investigate_pos = reachable
	set_state(S.INVESTIGATE, "seeking warmth" if want > 0 else "seeking somewhere cool")

## Archetypes can refuse a spot, for example outside their territory.
func accepts_refuge(_pos: Vector3) -> bool:
	return true

## The navigable point near `goal`, or Vector3.INF if it can't actually be walked to.
func _reachable_point(goal: Vector3, reach: float) -> Vector3:
	var map := get_world_3d().navigation_map
	var to := routes.closest(map, goal)
	if to.distance_to(goal) > reach:
		return Vector3.INF
	var from := routes.closest(map, global_position)
	var path := routes.path_on_mesh(map, from, to)
	if path.is_empty() or path[path.size() - 1].distance_to(to) > 1.0:
		return Vector3.INF
	return to

## Walks to the refuge and stays a while. Anything that needs attention ends it.
func _think_refuge(dt: float) -> void:
	if target != null or state != S.INVESTIGATE or investigate_pos != _refuge_pos:
		_refuge_active = false
		_think(dt)
		return
	var r: Dictionary = InfectedThermal.refuge_cfg()
	_refuge_t -= dt
	if _refuge_held:
		stop_moving()
		if _refuge_t <= 0.0 or heat.discomfort() <= float(r.satisfied):
			_end_refuge("comfortable again")
	elif move_to(_refuge_pos, walk_speed, dt, 1.5):
		_refuge_held = true
		_refuge_t = float(r.hold_s)
		reason = "sheltering"
	elif _refuge_t <= 0.0:
		_end_refuge("couldn't reach shelter")

func _end_refuge(why: String) -> void:
	_refuge_active = false
	_refuge_cd = float(InfectedThermal.refuge_cfg().cooldown_s)
	set_state(S.RETURN, why)

# ------------------------------------------------------------------ combat

func melee(damage: float, reach: float, bleed: float, exposure: float, knockback := 0.0) -> bool:
	if not valid_target():
		return false
	var p := target
	var to_p := p.global_position - global_position
	if to_p.length() > reach + 0.3 or absf(to_p.y) > 1.6:
		return false
	var ang := rad_to_deg(facing_dir().angle_to(Vector3(to_p.x, 0, to_p.z).normalized()))
	if ang > 70.0:
		return false
	# The blow lands at the attacker's own strike height, so a player above it is hit low.
	var strike := p.global_position + Vector3.UP * clampf(global_position.y + height * 0.72 - p.global_position.y, 0.1, 1.8)
	var info := DamageInfo.melee(damage, strike, to_p.normalized(), self, bleed, exposure)
	info.zone = "torso"
	# Whoever is in a car is behind its shell: the blow lands on the car first.
	if p is Player and (p as Player).seated():
		(p as Player).shell().take_melee(info, self)
		Sfx.play_at("impact_metal", p.global_position + Vector3.UP, -2.0, 25.0)
		return true
	if p.has_method("apply_damage"):
		p.apply_damage(info)
	elif p.has_method("apply_melee"):
		p.apply_melee(info)
	else:
		return false
	if knockback > 0.0 and p is Player:
		p.dpm.apply_knockback(Vector3(to_p.x, 0, to_p.z).normalized() * knockback + Vector3.UP * 2.0)
	Sfx.play_at("impact_flesh", p.global_position + Vector3.UP, 0.0, 20.0)
	return true

func apply_melee(info: DamageInfo) -> void:
	if state == S.DEAD:
		return
	hp -= info.amount
	var src := info.source as Node3D
	if src != null and raid_ref.are_hostile(self, src):
		target = src
		awareness = 1.0
		last_known = src.global_position
		set_state(S.CHASE, "hit by scavenger")
	if hp <= 0.0:
		die(info)

## Ballistic hit from a hitbox. Returns {"killed": bool}.
func apply_hit(info: DamageInfo, hb: Hitbox) -> Dictionary:
	if state == S.DEAD:
		return {"killed": false}
	wake_ai()
	var dmg := info.amount * hb.multiplier
	var armored := hb.armor > 0.0
	if armored and hb.armor_front_only:
		armored = facing_dir().dot(-info.direction) > 0.2
	if armored and info.penetration < hb.armor:
		dmg *= hb.armor_pass
		info.blocked_by_armor = true
	dmg *= damage_taken_mult()
	hp -= dmg
	_dmg_window += dmg
	if raid_ref:
		raid_ref.stats.damage_dealt += dmg
	var src := info.source as Node3D
	if src != null and raid_ref != null and raid_ref.are_hostile(self, src):
		target = src
		awareness = 1.0
		last_known = src.global_position
		last_seen_t = 0.0 if sees_target else last_seen_t
	if hp <= 0.0:
		_last_hit_joint = String(hb.get_parent().name) if hb.get_parent() else ""
		die(info)
		return {"killed": true}
	_flinch_from(info, hb.zone, dmg)
	_vocal("pain", 0.4)
	if _dmg_window >= stagger_threshold and state not in [S.STAGGER, S.CHARGE]:
		_dmg_window = 0.0
		_anim_stagger = 1.0
		set_state(S.STAGGER, "staggered by %d damage" % int(dmg))
		velocity += info.direction * 1.5
	on_alerted_by_damage(info)
	return {"killed": false}

## Throws the actor off balance without hurting it. Heavy bodies shrug it off.
func unbalance(amount: float) -> void:
	if amount <= 0.0 or state in [S.DEAD, S.STAGGER, S.CHARGE, S.STUNNED]:
		return
	_dmg_window += amount
	if _dmg_window >= stagger_threshold:
		_dmg_window = 0.0
		_anim_stagger = 1.0
		set_state(S.STAGGER, "knocked off balance")

## Breaks off an attack in progress. Only light infected can be grappled out of one.
func break_attack() -> void:
	if state == S.ATTACK and not bool(sense_signature().heavy):
		_dmg_window = 0.0
		_anim_stagger = 1.0
		set_state(S.STAGGER, "grappled")

func damage_taken_mult() -> float:
	return 1.0

func die(info: DamageInfo) -> void:
	set_state(S.DEAD, "killed")
	state = S.DEAD
	hp = 0.0
	_vocal("death", 0.0)
	for h in hitboxes:
		h.queue_free()
	hitboxes.clear()
	collision_layer = 0
	collision_mask = 1
	set_echo(0.0)
	if thermal_signature != null:
		thermal_signature.mark_dead(ThermalSignature.now(), _air_c)
	if raid_ref:
		raid_ref.on_infected_killed(self, info)
	if not _start_ragdoll(info):
		_collapse(info)
	Effects.blood_splat(get_parent(), global_position)
	if harvest_item != "":
		_harvest_box = Interactables.add_trigger_box(self, Vector3(1.4, 0.8, 1.8), Vector3(0, 0.3, 0))
		if ragdoll != null and is_inside_tree():
			get_tree().create_timer(1.5).timeout.connect(_follow_corpse)
	died.emit(self)

## Hands the skinned skeleton to a physics ragdoll that keeps the body's momentum and takes the
## killing shot's force at the hit point. Returns false for the procedural part rigs.
func _start_ragdoll(info: DamageInfo) -> bool:
	var driver := rig.get_node_or_null("SkinDriver") as InfectedSkin
	if driver == null or not is_instance_valid(driver.skeleton) or not is_inside_tree():
		return false
	driver.update_pose()
	driver.set_process(false)
	ragdoll = InfectedRagdoll.build(driver.skeleton, kind, rig.global_basis.x)
	if ragdoll == null:
		driver.set_process(true)
		return false
	var dir := -facing_dir()
	var amount := 25.0
	var point := Vector3.INF
	if info != null:
		amount = info.amount
		if info.direction.length_squared() > 0.001:
			dir = info.direction.normalized()
		if info.point != Vector3.ZERO:
			point = info.point
	var bone := driver.ragdoll_bone(_last_hit_joint) if _last_hit_joint != "" else "Spine2"
	var hit := InfectedRagdoll.body(ragdoll, bone)
	if point == Vector3.INF:
		point = hit.global_position if hit else global_position + Vector3.UP
	var flat := Vector3(dir.x, 0.0, dir.z).normalized() if Vector2(dir.x, dir.z).length() > 0.01 else -facing_dir()
	var hit_mass := hit.mass if hit else 10.0
	var impulse := (dir + Vector3.UP * 0.1).normalized() * clampf(amount * 0.5, 12.0, 40.0)
	impulse = impulse.limit_length(hit_mass * 6.0)  # keep light limbs from being launched
	var push := flat * clampf(amount * 0.04, 1.2, 3.0)
	var momentum := Vector3(velocity.x, maxf(velocity.y, 0.0), velocity.z)
	InfectedRagdoll.start(ragdoll, momentum, push, bone, impulse, point)
	return true

## Moves the harvest prompt to wherever the ragdoll came to rest.
func _follow_corpse() -> void:
	if ragdoll == null or _harvest_box == null or not is_instance_valid(_harvest_box):
		return
	var hips := InfectedRagdoll.body(ragdoll, "Hips")
	if hips:
		_harvest_box.global_position = Vector3(hips.global_position.x, global_position.y, hips.global_position.z)

# Corpse harvesting
func get_prompt(_p) -> String:
	if state != S.DEAD or harvest_item == "" or harvested:
		return ""
	var c := CharacterProgression.of(_p)
	if c.flag("specimen_insight") or c.knows("biology"):
		return "Harvest %s (%d%% intact)" % [ItemDB.display_name(harvest_item), int(round(harvest_odds(_p) * 100.0))]
	return "Harvest specimen (%s)" % kind.capitalize()

func get_interact_time(_p) -> float:
	return 3.0 * CharacterProgression.of(_p).mod("harvest_time_mult")

func harvest_odds(p) -> float:
	return minf(1.0, harvest_chance + CharacterProgression.of(p).mod("harvest_chance_add"))

func on_hold_start(_p) -> void:
	Sfx.play_at("rummage", global_position, -4.0, 15.0)

func interact(p) -> void:
	if harvested:
		return
	harvested = true
	CharacterProgression.of(p).award("harvest", {"source": str(get_instance_id())})
	if randf() > harvest_odds(p):
		raid_ref.notify("The specimen was too damaged to recover", "info")
		return
	var s := ItemStack.create(harvest_item)
	s.found_in_raid = true
	if p.loadout.add_auto(s):
		raid_ref.notify("Recovered %s" % ItemDB.display_name(harvest_item), "good")
		raid_ref.on_item_picked(s, p)
	else:
		raid_ref.spawn_loose_item(s, global_position + Vector3.UP * 0.3)
		raid_ref.notify("No room. The %s is on the ground" % ItemDB.display_name(harvest_item), "warn")

# ------------------------------------------------------------------ feedback

func set_echo(s: float) -> void:
	_echo = s
	for mi in meshes:
		if is_instance_valid(mi):
			mi.set_instance_shader_parameter("strength", s)

## What a HELIX-heightened ear can pick out: movement, recent vocalising and weight.
## Holding still and quiet gives nothing away, and that includes a watched Stalker.
func sense_signature() -> Dictionary:
	return {
		"alive": state != S.DEAD,
		"moving": _move_speed > 0.4 or state in [S.ATTACK, S.CHARGE],
		"vocal": Time.get_ticks_msec() / 1000.0 - _last_vocal < 1.5,
		"heavy": max_hp >= 300.0 or stagger_threshold >= 60.0,
	}

func is_perceptible_by_sense() -> bool:
	return state != S.DEAD and (_move_speed > 0.4 or Time.get_ticks_msec() / 1000.0 - _last_vocal < 1.5 or state in [S.ATTACK, S.CHARGE])

func _vocal(kind_: String, cooldown: float) -> void:
	if _vocal_t > 0.0 and kind_ != "death":
		return
	_vocal_t = cooldown
	_last_vocal = Time.get_ticks_msec() / 1000.0
	var cue := _vocal_cue(kind_)
	if cue != "":
		Sfx.play_at(cue, eye_pos(), _vocal_volume(kind_), 45.0, 0.1)

func _vocal_cue(kind_: String) -> String:
	return "infected_death" if kind_ == "death" else ""

func _vocal_volume(_k: String) -> float:
	return 0.0

# ------------------------------------------------------------------ animation
## Procedural animation, evaluated every rendered frame.
## - Locomotion follows a gait cycle driven by distance travelled. Step length grows with speed,
##   so cadence and leg sweep stay plausible from a shuffle to a sprint. The swing knee lifts, the
##   feet stay level in stance and push off with the toes, and the pelvis is lowered so the
##   standing foot stays on the ground.
## - The pelvis bobs, sways, twists and rolls; the chest counter-rotates; the arms swing opposite
##   the legs with a pendulum lag and trailing wrists.
## - The infected are broken: each has a bad leg it limps on and drags (`limp`, `drag`) and a dead
##   arm. The body lurches onto the bad leg and heaves back up off the good one.
## - State postures from `_pose_override` (degrees, metres) are eased in. Attacks use keyframe
##   curves (`_keys`).
## - Hits kick damped springs (torso and head flinch, leg buckle). Each infected has its own
##   breathing, idle weight shift, head tracking and nervous twitches.

## Keys `_pose_override` may set. Missing keys ease back to their defaults (0, except arm_out,
## gait and look). "rate" sets how fast the pose eases in (default 9/s).
##   spine/spine_y/spine_z, neck/neck_y/neck_z  torso and head offsets (deg)
##   hip/knee (+ _l/_r), arm/elbow (+ _l/_r)     limb offsets (deg; arm + = forward, hip - = forward)
##   arm_out  arm splay (deg)    hips_y  extra pelvis height (m)    gait  leg-cycle weight (0..1)
##   look     head tracking weight (0..1)    still  suppresses breathing and twitches (0..1)
const POSE_KEYS := ["spine", "spine_y", "spine_z", "neck", "neck_y", "neck_z", "hip", "hip_l", "hip_r",
	"knee", "knee_l", "knee_r", "hips_y", "arm", "arm_l", "arm_r", "arm_out", "elbow", "elbow_l",
	"elbow_r", "gait", "look", "still"]
## Gait tuning; archetypes override entries in `_gait_params`.
const GAIT_DEFAULTS := {
	"step": 0.85, "run_step": 1.9,          # step length / leg length: walking, full run
	"lean": 8.0, "run_lean": 14.0,          # forward lean (deg)
	"arm": 22.0, "run_arm": 45.0,           # arm swing amplitude (deg)
	"elbow": 15.0, "run_elbow": 70.0,       # elbow bend (deg)
	"knee": 55.0, "run_knee": 100.0,        # peak knee lift in the swing (deg)
	"run_bounce": 0.06,                     # extra pelvis bob when running (m)
	"sway": 0.025, "twist": 6.0, "roll": 4.0,  # pelvis side shift (m), yaw and roll (deg)
	"stance": 0.0, "arm_out": 8.0, "crouch": 6.0,  # leg splay, arm splay, resting knee bend (deg)
	"arm_lag": 0.35,                        # arm swing lag behind the legs (rad)
	"jitter": 0.0, "twitch": 0.0,           # frantic noise on head/arms, nervous twitches (0..1)
	"limp": 0.0, "drag": 0.0,               # bad-leg limp severity, how much its foot scrapes (0..1)
	"limp_run": 0.4,                        # share of the limp kept at a full run
}

# Fixed archetypes share their merged gait parameters. Pooled Drifters
# supply their own profile when the identity is bound.
static var _shared_gaits := {}
var _anim_ready := false
var _seed := 0.0
var _phase := 0.0
var _pose_s := {}
var _move_s := 0.0
var _speed_prev := 0.0
var _accel_lean := 0.0
var _turn_s := 0.0
var _prev_facing := 0.0
var _look := Vector2.ZERO
var _flinch := Vector3.ZERO
var _flinch_v := Vector3.ZERO
var _flinch_head := Vector3.ZERO
var _flinch_head_v := Vector3.ZERO
var _buckle := 0.0
var _buckle_v := 0.0
var _twitch_t := 2.0
var _twitch := Vector3.ZERO
var _twitch_goal := Vector3.ZERO
var _hips_base := Vector3.ZERO
var _leg_len := 0.9
var _thigh := Vector3.DOWN * 0.45
var _shin := Vector3.DOWN * 0.45
var _foot_rest := -0.9
var _bad_leg := "l"        # the injured leg (limp/drag)
var _bad_off := 0.0        # its phase offset
var _bad_sx := -1.0        # its side (-1 = l = -X)
var _limp_arm := "l"       # the arm that hangs dead

func _gait_params() -> Dictionary:
	return {}

func _gait_profile() -> Dictionary:
	var source := get_script()
	if not _shared_gaits.has(source):
		_shared_gaits[source] = GAIT_DEFAULTS.merged(_gait_params(), true)
	return _shared_gaits[source]

func _anim_setup() -> void:
	_anim_ready = true
	_seed = randf() * 1000.0
	_phase = randf() * TAU
	_hips_base = joints.hips.position
	_thigh = (joints.knee_l as Node3D).position
	_shin = (joints.ankle_l as Node3D).position
	_foot_rest = _thigh.y + _shin.y
	_leg_len = maxf(0.4, _hips_base.y + (joints.hip_l as Node3D).position.y)
	_prev_facing = _facing
	_twitch_t = randf_range(1.0, 4.0)
	_bad_leg = "l" if randf() < 0.5 else "r"
	_bad_off = 0.0 if _bad_leg == "l" else PI
	_bad_sx = -1.0 if _bad_leg == "l" else 1.0
	_limp_arm = _bad_leg if randf() < 0.6 else ("r" if _bad_leg == "l" else "l")

func _animate(dt: float) -> void:
	if state == S.DEAD or dt <= 0.0:
		return
	if not _anim_ready:
		_anim_setup()
	dt = minf(dt, 0.1)
	var g := _gait_profile()
	var j := joints
	var t := Time.get_ticks_msec() * 0.001 + _seed
	_ease_pose(_pose_override(dt), g, dt)
	var P := _pose_s
	_update_springs(dt)

	# Locomotion drivers. Turning on the spot shuffles the feet.
	var turn := angle_difference(_prev_facing, _facing) / dt
	_prev_facing = _facing
	_turn_s = lerpf(_turn_s, turn, _k(dt, 8.0))
	var drive := maxf(_move_speed, minf(absf(_turn_s) * _leg_len * 0.3, 0.9))
	_move_s = lerpf(_move_s, drive, _k(dt, 7.0))
	var accel := (_move_s - _speed_prev) / dt
	_speed_prev = _move_s
	_accel_lean = lerpf(_accel_lean, clampf(accel * 2.5, -10.0, 12.0), _k(dt, 4.0))
	var gait_w: float = P.gait
	var moving := smoothstep(0.05, 0.6, _move_s) * gait_w
	var run := smoothstep(0.0, 1.0, clampf((_move_s - walk_speed) / maxf(run_speed - walk_speed, 0.1), 0.0, 1.0))
	var step_len := _leg_len * lerpf(float(g.step), float(g.run_step), run)
	# Limp: the bad leg's stance is cut short (the cycle hurries through it and lingers on the good
	# leg), and the cadence wanders so neighbours never march in step.
	var limp_keep := lerpf(1.0, float(g.limp_run), run)
	var limp := float(g.limp) * limp_keep * moving
	var drag := float(g.drag) * limp_keep * moving
	var ph_bad := _phase + _bad_off
	var warp := (1.0 - 0.45 * limp * cos(ph_bad)) * (1.0 + 0.1 * sin(t * 0.53) * float(g.limp))
	_phase = fmod(_phase + _move_s / step_len * PI * dt * warp, TAU)
	ph_bad = _phase + _bad_off
	var lurch := limp * pow(maxf(0.0, -cos(ph_bad)), 1.5)   # weight dropping onto the bad leg
	var heave := limp * pow(maxf(0.0, cos(ph_bad)), 2.0)    # pushing back up off the good leg
	var leg_scale := _leg_len / 0.9
	var hip_amp := rad_to_deg(asin(clampf(step_len * 0.5 / _leg_len, 0.0, 0.7))) * lerpf(1.0, 0.85, run) * moving
	var knee_amp := lerpf(float(g.knee), float(g.run_knee), run) * moving
	var still := 1.0 - float(P.still)
	var idle := 1.0 - moving
	var breathe := sin(t * lerpf(1.6, 2.8, run)) * still
	var jit := float(g.jitter) * still
	var noise := Vector3(sin(t * 7.1) + 0.5 * sin(t * 11.3 + 1.7), sin(t * 6.3 + 2.1) + 0.4 * sin(t * 13.7),
		sin(t * 8.9 + 0.4)) * jit
	_update_twitch(dt, float(g.twitch) * still)

	# Pelvis.
	var twist := float(g.twist) * sin(_phase) * moving
	var roll := float(g.roll) * cos(_phase) * moving * (1.0 - 0.5 * run)
	var sway := float(g.sway) * cos(_phase) * moving * (1.0 - 0.6 * run) + sin(t * 0.37) * 0.012 * idle * still \
		+ _bad_sx * 0.045 * lurch * leg_scale
	var bob := -float(g.run_bounce) * cos(2.0 * _phase) * run * moving
	j.hips.rotation = Vector3(0.0, deg_to_rad(twist), deg_to_rad(roll))

	# Legs: hip flexion follows the cycle, the knee lifts early in the swing and gives a little
	# through stance, the ankle keeps the foot level and adds toe-off / toe-up for clearance.
	var lowest := 0.0
	for side in [["l", 0.0, -1.0], ["r", PI, 1.0]]:
		var s: String = side[0]
		var ph: float = _phase + float(side[1])
		var sx: float = side[2]
		# The bad leg: shorter, trailing stride, stiff knee, toes dragging through the swing,
		# swung out around the side.
		var bad := s == _bad_leg
		var lk := limp if bad else 0.0
		var dk := drag if bad else 0.0
		var flex := hip_amp * (sin(ph) * (1.0 - 0.4 * lk) - 0.35 * lk + 0.12 * run)
		var swing_k := pow(maxf(0.0, cos(ph + 0.45)), 1.6) * (1.0 - 0.8 * lk)
		var stance_k := maxf(0.0, -cos(ph))
		var hip: float = -flex + float(P.hip) + float(P["hip_" + s])
		var knee: float = knee_amp * swing_k + lerpf(8.0, 30.0, run) * stance_k * moving + float(g.crouch) \
			+ float(P.knee) + float(P["knee_" + s]) + _buckle * 45.0
		var toe := _bump(ph, -PI * 0.5 - 0.25, 0.35) * lerpf(22.0, 35.0, run) \
			- (_bump(ph, 0.25, 0.6) * 12.0 + _bump(ph, PI * 0.5, 0.3) * 8.0) * (1.0 - dk) \
			+ _bump(ph, 0.1, 0.9) * 35.0 * dk
		var ankle := -(hip + knee) * 0.92 + toe * moving
		var abd := float(g.stance) * sx + sx * 14.0 * lk * maxf(0.0, cos(ph))
		j["hip_" + s].rotation = Vector3(deg_to_rad(hip), 0.0, deg_to_rad(abd))
		j["knee_" + s].rotation = Vector3(deg_to_rad(knee), 0.0, 0.0)
		j["ankle_" + s].rotation = Vector3(deg_to_rad(ankle), 0.0, deg_to_rad(-abd - roll))
		var hb := Basis.from_euler(Vector3(deg_to_rad(hip), 0.0, deg_to_rad(abd)))
		var foot := hb * (_thigh + Basis(Vector3.RIGHT, deg_to_rad(knee)) * _shin)
		if not (bad and dk > 0.1 and cos(ph) > 0.2):  # a dragged foot scrapes, it doesn't hold the body up
			lowest = minf(lowest, foot.y)
	# Drop the pelvis so the standing foot stays on the ground (crouches, strides, buckles); while
	# running the feet leave the ground and the bob takes over.
	var ground := (_foot_rest - lowest) * (1.0 - 0.6 * run * moving)
	var limp_y := (-0.06 * lurch + 0.015 * heave) * leg_scale
	j.hips.position = _hips_base + Vector3(sway, ground + bob + limp_y + float(P.hips_y), 0.0)

	# Torso: lean (more when running or accelerating), footfall dip, counter-twist, lead into turns.
	var lean := float(g.lean) + float(g.run_lean) * run * moving
	var dip := 2.5 * cos(2.0 * _phase) * run * moving
	var turn_lead := clampf(rad_to_deg(_turn_s) * 0.1, -15.0, 15.0)
	var bank := -clampf(rad_to_deg(_turn_s) * _move_s * 0.04, -10.0, 10.0)
	j.spine.rotation = Vector3(
		deg_to_rad(lean + _accel_lean + dip + 7.0 * lurch - 3.0 * heave + float(P.spine) + _flinch.x + breathe * 1.2),
		deg_to_rad(-twist * 1.3 + turn_lead * 0.6 + float(P.spine_y) + _flinch.y),
		deg_to_rad(-roll * 0.8 + bank - _bad_sx * 11.0 * lurch + float(P.spine_z) + _flinch.z))
	j.chest.rotation = Vector3(deg_to_rad(breathe * 0.8), deg_to_rad(-twist * 0.5 + turn_lead * 0.4), 0.0)

	# Head: tracks the target, steadies against the footfall dip, twitches.
	var look_goal := Vector2.ZERO
	if target != null and is_instance_valid(target) and awareness > 0.3:
		var d := target.global_position + Vector3.UP * 1.5 - eye_pos()
		look_goal = Vector2(clampf(angle_difference(_facing, atan2(d.x, d.z)), -1.1, 1.1),
			clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.6)) * float(P.look)
	_look = _look.lerp(look_goal, _k(dt, 5.0))
	var look_deg := Vector2(rad_to_deg(_look.x), rad_to_deg(_look.y))
	j.neck.rotation = Vector3(
		deg_to_rad(-lean * 0.6 - dip * 0.8 + 9.0 * lurch + float(P.neck) + look_deg.y * 0.6 + _flinch_head.x + _twitch.x + noise.x * 3.0),
		deg_to_rad(twist * 0.8 - turn_lead * 0.5 + float(P.neck_y) + look_deg.x * 0.6 + _flinch_head.y + _twitch.y + noise.y * 4.0),
		deg_to_rad(_bad_sx * 5.0 * lurch + float(P.neck_z) + _flinch_head.z + _twitch.z + noise.z * 3.0))
	j.head.rotation = Vector3(deg_to_rad(look_deg.y * 0.4 - breathe * 0.5), deg_to_rad(look_deg.x * 0.4), 0.0)

	# Arms swing opposite the legs, lagging the hips; elbows bend more on the forward swing;
	# wrists trail. A torso flinch flings the arms. The dead arm barely swings and just hangs,
	# jolted by each lurch; the other arm reaches out for balance on the bad step.
	var arm_amp := lerpf(float(g.arm), float(g.run_arm), run) * moving
	var elbow_base := lerpf(float(g.elbow), float(g.run_elbow), run * moving)
	for side in [["l", PI, -1.0], ["r", 0.0, 1.0]]:
		var s: String = side[0]
		var ph: float = _phase + float(side[1]) - float(g.arm_lag)
		var sx: float = side[2]
		var la := clampf(float(g.limp) * 1.2, 0.0, 1.0) if s == _limp_arm else 0.0
		var balance := 0.0 if s == _limp_arm else lurch
		var fwd: float = arm_amp * sin(ph) * (1.0 - 0.85 * la) + 12.0 * lurch * la + 8.0 * balance \
			+ float(P.arm) + float(P["arm_" + s]) - _flinch.x * 0.8 \
			+ sin(t * 0.9 + sx) * 2.0 * idle * still + noise.x * 6.0 * sx + breathe * 0.6
		var elbow: float = (elbow_base + maxf(0.0, sin(ph - 0.3)) * arm_amp * 0.5) * (1.0 - 0.7 * la) \
			+ float(P.elbow) + float(P["elbow_" + s]) + noise.y * 5.0
		var out: float = float(P.arm_out) * (1.0 - 0.5 * la) + 14.0 * balance + noise.z * 4.0 - _flinch.z * 0.5 * sx
		j["shoulder_" + s].rotation = Vector3(deg_to_rad(-fwd), 0.0, deg_to_rad(out * sx))
		j["elbow_" + s].rotation = Vector3(deg_to_rad(-elbow), 0.0, 0.0)
		j["wrist_" + s].rotation = Vector3(deg_to_rad(cos(ph) * arm_amp * 0.3 + 6.0 + 12.0 * la), 0.0, 0.0)

	_anim_attack = maxf(0.0, _anim_attack - dt * 2.5)
	_anim_stagger = maxf(0.0, _anim_stagger - dt * 1.6)

## Eases the smoothed posture toward this frame's override targets.
func _ease_pose(p: Dictionary, g: Dictionary, dt: float) -> void:
	var w := _k(dt, float(p.get("rate", 9.0)))
	for key in POSE_KEYS:
		var def := 0.0
		match key:
			"arm_out": def = float(g.arm_out)
			"gait", "look": def = 1.0
		var goal := float(p.get(key, def))
		_pose_s[key] = lerpf(float(_pose_s.get(key, goal)), goal, w)

## Damped springs for hit reactions (semi-implicit Euler, sub-stepped for stability).
func _update_springs(dt: float) -> void:
	# Most of a crowd has no active impact; exact zero is an equilibrium.
	if _flinch == Vector3.ZERO and _flinch_v == Vector3.ZERO and _flinch_head == Vector3.ZERO and _flinch_head_v == Vector3.ZERO and _buckle == 0.0 and _buckle_v == 0.0:
		return
	var n := ceili(dt / 0.012)
	var h := dt / n
	for i in n:
		_flinch_v += (-170.0 * _flinch - 9.0 * _flinch_v) * h
		_flinch += _flinch_v * h
		_flinch_head_v += (-220.0 * _flinch_head - 11.0 * _flinch_head_v) * h
		_flinch_head += _flinch_head_v * h
		_buckle_v += (-120.0 * _buckle - 14.0 * _buckle_v) * h
		_buckle += _buckle_v * h
	_flinch = _flinch.clamp(Vector3.ONE * -40.0, Vector3.ONE * 40.0)
	_flinch_head = _flinch_head.clamp(Vector3.ONE * -50.0, Vector3.ONE * 50.0)
	_buckle = clampf(_buckle, -0.2, 1.0)

## Brief involuntary jerks of the head: snap out quickly, hold, release slowly.
func _update_twitch(dt: float, amount: float) -> void:
	_twitch_t -= dt
	if _twitch_t <= 0.0:
		if _twitch_goal == Vector3.ZERO and amount > 0.0:
			_twitch_goal = Vector3(randf_range(-18, 18), randf_range(-30, 30), randf_range(-25, 25)) * amount
			_twitch_t = randf_range(0.12, 0.35)
		else:
			_twitch_goal = Vector3.ZERO
			_twitch_t = randf_range(1.5, 5.0)
	if amount <= 0.0:
		_twitch_goal = Vector3.ZERO
	_twitch = _twitch.lerp(_twitch_goal, _k(dt, 22.0 if _twitch_goal != Vector3.ZERO else 6.0))

## Kicks the flinch springs away from the shot. Heavier archetypes (higher stagger threshold)
## react less.
func _flinch_from(info: DamageInfo, zone: String, dmg: float) -> void:
	if not _anim_ready:
		return
	var dir := info.direction if info.direction.length_squared() > 0.001 else -facing_dir()
	var local := Basis(Vector3.UP, -_facing) * dir.normalized()
	var amt := clampf(dmg / maxf(max_hp, 1.0) * 220.0, 4.0, 22.0) * clampf(35.0 / maxf(stagger_threshold, 1.0), 0.25, 1.2)
	var kick := Vector3(local.z, randf_range(-0.6, 0.6), -local.x) * amt * 12.0
	match zone:
		"head":
			_flinch_head_v += kick * 2.2
			_flinch_v += kick * 0.4
		"limb":
			_flinch_v += kick * 0.5
			_buckle_v += amt * 0.25
		_:
			_flinch_v += kick
			_flinch_head_v += kick * 0.6

## Death: the legs give out, the torso folds and the head lolls, then the body topples
## (accelerating) away from the shot and settles with a small rebound.
func _collapse(info: DamageInfo) -> void:
	if not _anim_ready:
		_anim_setup()
	var j := joints
	var fwd := facing_dir()
	var dir := -fwd
	if info != null and info.direction.length_squared() > 0.001:
		dir = info.direction
	var fall := 1.0 if dir.dot(fwd) > 0.0 else -1.0  # +1 = forward (shot from behind)
	if randf() < 0.15:
		fall = -fall
	var side := randf_range(-1.0, 1.0)
	var tw := create_tween().set_parallel(true)
	for s in ["l", "r"]:
		var sx := -1.0 if s == "l" else 1.0
		var bend := randf_range(55.0, 85.0)
		tw.tween_property(j["knee_" + s], "rotation", Vector3(deg_to_rad(bend), 0, 0), 0.22) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(j["hip_" + s], "rotation", Vector3(deg_to_rad(-bend * 0.6), 0, deg_to_rad(randf_range(0, 12) * sx)), 0.22) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(j["ankle_" + s], "rotation", Vector3(deg_to_rad(randf_range(20, 50)), 0, 0), 0.5)
		tw.tween_property(j["knee_" + s], "rotation:x", deg_to_rad(randf_range(10, 35)), 0.35).set_delay(0.45)
		tw.tween_property(j["hip_" + s], "rotation:x", deg_to_rad(randf_range(-25, 5)), 0.35).set_delay(0.45)
		var arm_x := randf_range(-120, -40) if fall < 0.0 else randf_range(-90, 20)
		tw.tween_property(j["shoulder_" + s], "rotation", Vector3(deg_to_rad(arm_x), 0,
			deg_to_rad(randf_range(10, 50) * sx)), 0.5).set_delay(0.1).set_trans(Tween.TRANS_SINE)
		tw.tween_property(j["elbow_" + s], "rotation", Vector3(deg_to_rad(-randf_range(10, 70)), 0, 0), 0.5).set_delay(0.1)
		tw.tween_property(j["wrist_" + s], "rotation", Vector3(deg_to_rad(randf_range(-10, 40)), 0, 0), 0.5)
	tw.tween_property(j.spine, "rotation", Vector3(deg_to_rad(fall * 25.0 + randf_range(-5, 5)),
		deg_to_rad(randf_range(-15, 15)), deg_to_rad(side * 10.0)), 0.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(j.chest, "rotation", Vector3(deg_to_rad(fall * 10.0), 0, 0), 0.4)
	tw.tween_property(j.neck, "rotation", Vector3(deg_to_rad(-fall * 25.0), deg_to_rad(randf_range(-50, 50)),
		deg_to_rad(randf_range(-20, 20))), 0.45).set_delay(0.15).set_trans(Tween.TRANS_SINE)
	tw.tween_property(j.hips, "position", _hips_base + Vector3(0, -_leg_len * 0.35, 0), 0.25) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(j.hips, "rotation", Vector3.ZERO, 0.25)
	var lie := deg_to_rad(84.0 * fall)
	var topple := create_tween()
	topple.tween_interval(0.12)
	topple.tween_property(rig, "rotation:x", lie * 1.04, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	topple.parallel().tween_property(rig, "rotation:z", deg_to_rad(side * 12.0), 0.55)
	topple.parallel().tween_property(rig, "position:y", 0.12, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	topple.tween_property(rig, "rotation:x", lie * 0.96, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	topple.tween_property(rig, "rotation:x", lie, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Keyframe curve: [[time, value], ...] with times ascending, eased in-out between keys.
static func _keys(t: float, keys: Array) -> float:
	if t <= float(keys[0][0]):
		return float(keys[0][1])
	for i in range(1, keys.size()):
		if t <= float(keys[i][0]):
			var t0: float = keys[i - 1][0]
			var u := (t - t0) / maxf(float(keys[i][0]) - t0, 0.0001)
			return lerpf(float(keys[i - 1][1]), float(keys[i][1]), u * u * (3.0 - 2.0 * u))
	return float(keys[keys.size() - 1][1])

## Gaussian bump over a wrapped phase.
static func _bump(ph: float, center: float, width: float) -> float:
	var d := wrapf(ph - center, -PI, PI)
	return exp(-d * d / (2.0 * width * width))

## Frame-rate independent smoothing factor.
static func _k(dt: float, rate: float) -> float:
	return 1.0 - exp(-rate * dt)

## Subclasses add posture offsets per state (see POSE_KEYS).
func _pose_override(_dt: float) -> Dictionary:
	var p := {}
	if state == S.FLEE:
		# Hunched, arms in, glancing back over a shoulder.
		p.spine = 14.0
		p.neck_y = 30.0 * sin(state_t * 2.2)
		p.look = 0.0
	if _anim_stagger > 0.0:
		var k := smoothstep(0.0, 1.0, _anim_stagger)
		p.spine = -26.0 * k
		p.arm = 35.0 * k
		p.neck = 14.0 * k
		p.knee = 22.0 * k
		p.rate = 16.0
	return p
