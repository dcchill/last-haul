class_name Infected
extends CharacterBody3D
## Base infected actor. Owns sensing (vision + hearing -> awareness), navigation,
## doors, damage, death/harvest and procedural animation. Archetype subclasses
## implement `_think` (decisions) and tune stats. Every state change records a
## reason that the F3 debug overlay shows.

signal died(actor)

enum S { REST, IDLE, PATROL, INVESTIGATE, SEARCH, STALK, CHASE, ATTACK, RETREAT, RETURN, STAGGER, CHARGE, STUNNED, DEAD }
const STATE_NAMES := ["REST", "IDLE", "PATROL", "INVESTIGATE", "SEARCH", "STALK", "CHASE", "ATTACK", "RETREAT", "RETURN", "STAGGER", "CHARGE", "STUNNED", "DEAD"]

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

var rig: Node3D
var joints: Dictionary = {}
var meshes: Array = []
var hitboxes: Array = []
var debug_label: Label3D
var _echo := 0.0
var _vocal_t := 0.0
var _last_vocal := -10.0

var _path: PackedVector3Array = PackedVector3Array()
var _path_i := 0
var _path_goal := Vector3.INF
var _repath_t := 0.0
var _stuck_t := 0.0
var _door_t := 0.0
var _door_pause := 0.0
var _gait := 0.0
var _anim_attack := 0.0
var _anim_stagger := 0.0
var _move_speed := 0.0
var _facing := 0.0
var _dmg_window := 0.0
var _sense_t := 0.0
var harvested := false
var raid_ref: Node = null

func _init() -> void:
	collision_layer = 1 << 2
	collision_mask = 1 | (1 << 1) | (1 << 2) | (1 << 6)
	floor_max_angle = deg_to_rad(46)
	floor_snap_length = 0.4

func _ready() -> void:
	add_to_group("infected")
	_configure()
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
	joints = rig.get_meta("j")
	meshes = rig.get_meta("meshes")
	for mi in meshes:
		mi.material_overlay = Mats.echo_overlay()
	_build_hitboxes()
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

func set_state(s: int, why: String) -> void:
	if state == S.DEAD:
		return
	if s != state:
		state_t = 0.0
	state = s
	reason = why

func hearing_mult() -> float:
	if state == S.DEAD:
		return 0.0
	return hearing * (0.45 if state == S.REST else 1.0)

func player() -> Player:
	return raid_ref.player if raid_ref and is_instance_valid(raid_ref.player) else null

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
	var p := player()
	sees_target = false
	if p == null or p.dead:
		awareness = maxf(0.0, awareness - dt * 0.3)
		return
	_sense_t -= dt
	var to_p := p.global_position - global_position
	var d := to_p.length()
	var vr := vision_range
	if p.crouching:
		vr *= 0.65
	if p.velocity.length() < 0.3:
		vr *= 0.8
	if p.has_method("flashlight_on") and p.flashlight_on():
		vr *= 1.5
	if state == S.REST:
		vr *= 0.35
	var in_cone := false
	if d < vr:
		var ang := rad_to_deg(facing_dir().angle_to(Vector3(to_p.x, 0, to_p.z).normalized()))
		in_cone = ang < vision_fov * 0.5 or d < 2.5
	if in_cone:
		if _sense_t <= 0.0:
			_sense_t = 0.15
			var vis := line_of_sight(eye_pos(), p.eye_pos()) or line_of_sight(eye_pos(), p.global_position + Vector3.UP * 0.9)
			set_meta("_vis", vis)
		if get_meta("_vis", false):
			sees_target = true
			var prox := clampf(1.5 - d / vr, 0.3, 1.5)
			awareness = minf(1.0, awareness + dt * awareness_rate * prox)
			last_known = p.global_position
			last_seen_t = 0.0
	if not sees_target:
		last_seen_t += dt
		if state not in [S.CHASE, S.ATTACK, S.STALK, S.CHARGE]:
			awareness = maxf(0.0, awareness - dt * 0.12)
	if awareness >= 1.0 and target == null:
		target = p

func on_stimulus(pos: Vector3, rad: float, skind: String, source: Node, d: float) -> void:
	if state == S.DEAD:
		return
	var reach := rad * hearing_mult()
	var intensity := 1.0 - d / maxf(reach, 0.01)
	# Walls muffle: occluded sounds carry half as far.
	if intensity < 0.6 and not line_of_sight(eye_pos(), pos + Vector3.UP * 0.5):
		intensity -= 0.5
	if intensity <= 0.0:
		return
	var from_player := source != null and source is Player
	if from_player and intensity > 0.55 and d < 8.0:
		awareness = 1.0
		target = source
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
	_think(dt)
	if not is_on_floor():
		velocity.y -= 9.8 * dt
	else:
		velocity.y = -0.5
	move_and_slide()
	_animate(dt)
	_vocal_t -= dt
	if debug_label.visible:
		debug_label.text = "%s %s\n%s\nhp %d  aw %.2f" % [kind, STATE_NAMES[state], reason, int(hp), awareness]

func _process(_dt: float) -> void:
	if raid_ref and raid_ref.debug_ai != debug_label.visible:
		debug_label.visible = raid_ref.debug_ai

# ------------------------------------------------------------------ movement

func stop_moving() -> void:
	velocity.x = move_toward(velocity.x, 0.0, 0.5)
	velocity.z = move_toward(velocity.z, 0.0, 0.5)
	_move_speed = Vector2(velocity.x, velocity.z).length()

## Navigates toward a goal; returns true when arrived.
func move_to(goal: Vector3, speed: float, dt: float, arrive := 0.8) -> bool:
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
	var from := NavigationServer3D.map_get_closest_point(map, global_position)
	var to := NavigationServer3D.map_get_closest_point(map, goal)
	_path = NavigationServer3D.map_get_path(map, from, to, true)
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
	if door is Door and not door.is_open:
		_open_door(door)

func _open_door(door: Door) -> void:
	_door_pause = 0.7
	door.force_open(global_position)

func random_nav_point_near(center: Vector3, r: float) -> Vector3:
	var map := get_world_3d().navigation_map
	var p := center + Vector3(randf_range(-r, r), 0, randf_range(-r, r))
	return NavigationServer3D.map_get_closest_point(map, p)

# ------------------------------------------------------------------ combat

func melee(damage: float, reach: float, bleed: float, exposure: float, knockback := 0.0) -> bool:
	var p := player()
	if p == null or p.dead:
		return false
	var to_p := p.global_position - global_position
	if to_p.length() > reach + 0.3 or absf(to_p.y) > 1.6:
		return false
	var ang := rad_to_deg(facing_dir().angle_to(Vector3(to_p.x, 0, to_p.z).normalized()))
	if ang > 70.0:
		return false
	var info := DamageInfo.melee(damage, p.global_position + Vector3.UP, to_p.normalized(), self, bleed, exposure)
	info.zone = "torso"
	p.apply_damage(info)
	if knockback > 0.0:
		p.velocity += Vector3(to_p.x, 0, to_p.z).normalized() * knockback + Vector3.UP * 2.0
	Sfx.play_at("impact_flesh", p.global_position + Vector3.UP, 0.0, 20.0)
	return true

## Ballistic hit from a hitbox. Returns {"killed": bool}.
func apply_hit(info: DamageInfo, hb: Hitbox) -> Dictionary:
	if state == S.DEAD:
		return {"killed": false}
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
	if src != null and src is Player:
		target = src
		awareness = 1.0
		last_known = src.global_position
		last_seen_t = 0.0 if sees_target else last_seen_t
	if hp <= 0.0:
		die(info)
		return {"killed": true}
	_vocal("pain", 0.4)
	if _dmg_window >= stagger_threshold and state not in [S.STAGGER, S.CHARGE]:
		_dmg_window = 0.0
		_anim_stagger = 1.0
		set_state(S.STAGGER, "staggered by %d damage" % int(dmg))
		velocity += info.direction * 1.5
	on_alerted_by_damage(info)
	return {"killed": false}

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
	if raid_ref:
		raid_ref.on_infected_killed(self, info)
	# Collapse
	var tw := create_tween()
	tw.set_parallel(true)
	var fall_dir := 1.0 if randf() < 0.5 else -1.0
	tw.tween_property(rig, "rotation:x", deg_to_rad(-85.0 * fall_dir), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(rig, "position:y", 0.15, 0.7)
	for j in ["shoulder_l", "shoulder_r"]:
		if joints.has(j):
			tw.tween_property(joints[j], "rotation:x", deg_to_rad(randf_range(-120, -40)), 0.6)
	Effects.blood_splat(get_parent(), global_position)
	if harvest_item != "":
		Interactables.add_trigger_box(self, Vector3(1.4, 0.8, 1.8), Vector3(0, 0.3, 0))
	died.emit(self)

# Corpse harvesting
func get_prompt(_p) -> String:
	if state != S.DEAD or harvest_item == "" or harvested:
		return ""
	return "Harvest specimen (%s)" % kind.capitalize()

func get_interact_time(_p) -> float:
	return 3.0

func on_hold_start(_p) -> void:
	Sfx.play_at("rummage", global_position, -4.0, 15.0)

func interact(p) -> void:
	if harvested:
		return
	harvested = true
	if randf() > harvest_chance:
		raid_ref.notify("The specimen was too damaged to recover", "info")
		return
	var s := ItemStack.create(harvest_item)
	s.found_in_raid = true
	if p.loadout.add_auto(s):
		raid_ref.notify("Recovered %s" % ItemDB.display_name(harvest_item), "good")
		raid_ref.on_item_picked(s)
	else:
		raid_ref.spawn_loose_item(s, global_position + Vector3.UP * 0.3)
		raid_ref.notify("No room. The %s is on the ground" % ItemDB.display_name(harvest_item), "warn")

# ------------------------------------------------------------------ feedback

func set_echo(s: float) -> void:
	_echo = s
	for mi in meshes:
		if is_instance_valid(mi):
			mi.set_instance_shader_parameter("strength", s)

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

func _gait_params() -> Dictionary:
	return {"stride": 1.3, "lean": 8.0, "arm": 25.0, "leg": 30.0, "knee": 35.0, "bounce": 0.04}

func _animate(dt: float) -> void:
	rig.rotation.y = _facing
	if state == S.DEAD:
		return
	var g := _gait_params()
	var spd := _move_speed
	_gait += dt * spd / float(g.stride) * PI
	var amt := clampf(spd / maxf(run_speed, 0.1), 0.0, 1.0)
	var walk_amt := clampf(spd / maxf(walk_speed, 0.1), 0.0, 1.0)
	var swing := sin(_gait)
	var j := joints
	var lean: float = g.lean + amt * 14.0
	var pose := _pose_override(dt)
	var t := Time.get_ticks_msec() / 1000.0
	var breathe := sin(t * 1.7) * 2.0
	_set_rot(j.spine, Vector3(deg_to_rad(lean + breathe + pose.get("spine", 0.0)), 0, 0), dt)
	_set_rot(j.neck, Vector3(deg_to_rad(-lean * 0.6 + pose.get("neck", 0.0)), deg_to_rad(pose.get("neck_y", 0.0)), 0), dt)
	var leg: float = g.leg * walk_amt
	var knee: float = g.knee * walk_amt
	var arm: float = g.arm * walk_amt
	for side in [["l", 1.0], ["r", -1.0]]:
		var s: String = side[0]
		var ph: float = side[1]
		var hip_rot: float = -swing * ph * leg + pose.get("hip", 0.0)
		var knee_rot: float = maxf(0.0, swing * ph) * knee + 10.0 + pose.get("knee", 0.0)
		_set_rot(j["hip_" + s], Vector3(deg_to_rad(hip_rot), 0, 0), dt)
		_set_rot(j["knee_" + s], Vector3(deg_to_rad(knee_rot), 0, 0), dt)
		var arm_x: float = swing * ph * arm + pose.get("arm", 0.0) + (pose.get("arm_" + s, 0.0))
		var arm_z: float = pose.get("arm_out", 8.0) * (-1.0 if s == "l" else 1.0)
		_set_rot(j["shoulder_" + s], Vector3(deg_to_rad(-arm_x), 0, deg_to_rad(arm_z)), dt)
		_set_rot(j["elbow_" + s], Vector3(deg_to_rad(-15.0 - pose.get("elbow", 0.0)), 0, 0), dt)
	var bounce := absf(cos(_gait)) * float(g.bounce) * walk_amt
	j.hips.position.y = j.hips.get_meta("base_y", j.hips.position.y)
	if not j.hips.has_meta("base_y"):
		j.hips.set_meta("base_y", j.hips.position.y)
	j.hips.position.y = float(j.hips.get_meta("base_y")) + bounce + pose.get("hips_y", 0.0)
	_anim_attack = maxf(0.0, _anim_attack - dt * 2.5)
	_anim_stagger = maxf(0.0, _anim_stagger - dt * 2.0)

func _set_rot(n: Node3D, r: Vector3, dt: float) -> void:
	n.rotation = n.rotation.lerp(r, clampf(dt * 12.0, 0.0, 1.0))

## Subclasses add posture offsets per state (degrees).
func _pose_override(_dt: float) -> Dictionary:
	var p := {}
	if _anim_stagger > 0.0:
		p.spine = -30.0 * _anim_stagger
		p.arm = 40.0 * _anim_stagger
	return p
