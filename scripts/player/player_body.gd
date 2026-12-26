class_name PlayerBody
extends Node3D
## The player's visible body. It plays ordinary animation clips for whatever DPM says the player is
## doing, then turns the chest and head to the aim and puts the hands on the weapon.
## It only reads the movement state and never moves the player.

## A foot of the walk, run or crawl clip touched down.
signal stepped

## Parts hidden from the first-person camera but still visible in third person.
const UPPER_LAYER := 1 << 10
## The first-person copy of the torso and legs. The chase camera excludes it.
const FP_ONLY_LAYER := 1 << 11
const ANKLE := 0.11
const A = preload("res://scripts/player/player_animator.gd")
## Where worn gear sits in torso space (origin at the pelvis, +Y up), and the spine
## length its models were authored against.
const TORSO_GEAR_Y := 0.5
const TORSO_GEAR_SPINE := 0.522
## How quickly the drawn facing follows the physics facing, which only changes once per tick.
const FACING_RATE := 35.0
## The legs turn toward sideways travel by up to this much while the chest keeps facing the aim.
const HIP_TURN := 0.95
const MOVE_SPEED := 0.15
## Metres each foot is set out from the step clips' narrow track while moving.
const STANCE_WIDEN := 0.035
## Share of the hips' rise above the middle of each step that is kept.
const BOB_KEEP := 0.45
## Ledges up to this high are stepped onto. Higher ones are hauled up with both hands.
const STEP_UP_MAX := 1.35
## Metres the body rises in one cycle of the ladder clip.
const LADDER_CYCLE := 0.6
## Brief drops, as between stair treads, still count as walking.
const AIR_GRACE := 0.14
## Clips whose time follows the player's progress, so they start where they are told.
const PLACED := ["act_vault", "act_climb", "act_step_up", "ladder", "act_land"]

var player: Player
var anim: PlayerAnimator
## The pose in body space, readable by tests and tools. `turns` and `points` hold every bone
## in PlayerAnimator.BONES order: its rotation from rest and its position.
var joints: Dictionary = {}
var parcel_pose := -1.0
var has_meshes := false
var tissue: MeshInstance3D
var skin: SurvivorModel
var _vest_built_in := false

var upper_arm := 0.27
var forearm := 0.25
var spine := 0.63

var _initialized := false
var _yaw := 0.0
var _base_yaw := 0.0
var _facing_off := 0.0
var _hip_yaw := 0.0
var _backpedal := false
var _feet := preload("res://scripts/player/terrain_feet.gd").new()
var schedule := preload("res://scripts/human/schedule.gd").new()
var seat_pose := preload("res://scripts/human/seated.gd").new()
var _strain := Vector2.ZERO
var _shiver_clock := 0.0
var _near := true
var _glance := 0.0
var _was_moving := false
var _transition := ""
var _transition_t := 0.0
var _last_origin := Vector3.INF
var _swing := Vector2.ZERO
var _pack_uid := 0
var _variant := 0.0
var _sling := 0.0
## Eases the body over stair treads.
var _rise := 0.0
var _last_y := 0.0
var _air := 0.0
var _jumped := false
var _clip := ""
var _clip_t := 0.0
var _clip_from := Vector3.ZERO
var _action_length := 0.0
var _crouch := 0.0
var _prone := 0.0
var _blade := 0.0
var _carry := 0.0
var _hold_w := Vector2.ZERO
var _anchor := Vector3.ZERO
var _turns: Array[Basis] = []
var _points: PackedVector3Array = []
var fitting_stance := false
var _rest_frame := {}
var _rest_hand: Array[Basis] = []
var _parts: Dictionary = {}
var _pack: Node3D
var _armor: Node3D
var _collar: MeshInstance3D
var _helmet: Node3D
var _helmet_id := ""
var _belt: Node3D
var _kit_dirty := true
var _finishes := {}
## Worn gear models by slot: slot -> {id, node}.
var _gear: Dictionary = {}
var _issue_mount: Node3D
var _weapon: Node3D
const WeaponHands := preload("res://scripts/player/weapon_hands.gd")
var _bound_hands: WeaponHands
var _moving_parts := []
var _grip_r := Vector3.ZERO
## The support hand's grip measured from the firing hand's, with the muzzle along -Z.
var _hold := Vector3(0, 0.02, -0.3)
var _weapon_frame := Basis.IDENTITY

func _ready() -> void:
	name = "Body"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	anim = PlayerAnimator.new()
	_variant = float(hash(player.get_meta("pose_seed", Coop.mine)) % 101) / 101.0
	anim._idle_t = _variant * 2.0
	add_child(anim)
	_measure_rig()
	if DisplayServer.get_name() != "headless":
		_build_meshes()
	else:
		set_process(false)

func _measure_rig() -> void:
	var r := anim.rest
	upper_arm = r[A.ARM_R].distance_to(r[A.FORE_R])
	forearm = r[A.FORE_R].distance_to(r[A.HAND_R])
	spine = r[A.NECK].y - anim.hip_mid.y
	_turns.resize(A.BONES.size())
	_points.resize(A.BONES.size())
	for i in 2:
		var arm := A.ARM_L + i * 4
		for b: int in [arm, arm + 1]:
			var along := (r[b + 1] - r[b]).normalized()
			_rest_frame[b] = _frame(along, along.cross(Vector3.FORWARD)).inverse()
		# The resting hand: Y along the palm to the knuckles, X from the little finger to the thumb.
		var k := anim.knuckles(i)
		_rest_hand.append(_frame(k[0], k[1]).inverse())

static func _frame(dir: Vector3, hinge: Vector3) -> Basis:
	var y := dir.normalized()
	var x := hinge - y * hinge.dot(y)
	if x.length_squared() < 0.000001:
		x = y.cross(Vector3.BACK)
	x = x.normalized()
	return Basis(x, y, x.cross(y))

func _process(dt: float) -> void:
	if player == null or player.dead:
		seat_pose.clear()
		if tissue: tissue.hide()
		return
	if player.seated() and not visible:
		_feet.reset()
		seat_pose.update(player,dt)
		return
	if seat_pose.skin:
		seat_pose.clear()
	if player.remote:
		dt = schedule.take(player,dt,player.evacuating!=0 or player.down)
		if dt<0:
			return
		_near = schedule.level<=1
	update_pose(dt, player.get_global_transform_interpolated().origin)

## The same rig settles onto its chest. The head rests on one cheek and
## the forearms settle to either side, without a live aiming or breathing pose.
func settle_body(origin: Vector3, facing: float) -> void:
	set_process(false)
	show()
	global_transform = Transform3D(Basis(Vector3.UP,facing),origin)
	joints.erase("grip")
	var base := _pitch_b(-PI*0.5)
	for b in A.BONES.size():
		_turns[b] = base
	_turns[A.NECK] = base*Basis(Vector3.UP,0.65)
	_turns[A.HEAD] = base*Basis(Vector3.UP,1.34)
	for i in 2:
		var side := 2.0*i-1.0
		var thigh := A.THIGH_L+i*4
		_turns[thigh] = _pitch_b(-1.45)*Basis(Vector3.BACK,side*(0.05 if i==0 else 0.32))
		_turns[thigh+1] = _pitch_b(-1.47)*Basis(Vector3.BACK,side*0.09)
		_turns[thigh+2] = base*Basis(Vector3.UP,-side*0.84)
		_turns[thigh+3] = _turns[thigh+2]
	_points[A.HIPS] = Vector3(0,0.17,0)
	_chain(range(1,A.BONES.size()))
	_solve_arm(0,1.0,Vector3(-0.36,0.065,-0.91),_hand(0,Basis.IDENTITY,Vector3.DOWN,Vector3.RIGHT),Vector3(-1,-0.3,0))
	_solve_arm(1,1.0,Vector3(0.43,0.055,-0.08),_hand(1,Basis.IDENTITY,Vector3.DOWN,Vector3.RIGHT),Vector3(1,-0.25,0))
	joints.curl_l = 0.3
	joints.curl_r = 0.48
	_write_joints()
	if has_meshes:
		_draw()
		if _weapon:
			_weapon.hide()
	for mesh in find_children("*","MeshInstance3D",true,false):
		if mesh.layers==UPPER_LAYER:
			mesh.layers = 1

## Poses the body for this frame around the given feet position.
func update_pose(dt: float, origin: Vector3) -> void:
	var s := player.dpm.state
	if origin.distance_squared_to(_last_origin) > 2.25:
		_swing = Vector2.ZERO
		_anchor = Vector3.ZERO
		_sling = 0.0
		_feet.reset()
		_transition = ""
		_initialized = false
	_last_origin = origin
	if not _initialized:
		_initialized = true
		_base_yaw = s.body_yaw
		_last_y = origin.y
	_air = 0.0 if s.grounded else _air + dt
	_update_facing(s, origin, dt)
	_update_rise(s, origin, dt)
	global_transform = Transform3D(Basis(Vector3.UP, _yaw), origin + Vector3.UP * _rise)
	_choose_pose(s, origin, dt)
	anim.use_travel_gaits(player.orbiting())
	var before := anim.phase
	anim.sample(dt)
	if anim.velocity != Vector2.ZERO and (anim.phase < before or (before < 0.5 and anim.phase >= 0.5 and _prone < 0.5)):
		stepped.emit()
	_solve(s, dt)
	if has_meshes:
		var pack: ItemStack = player.loadout.slots.get("backpack") if player.loadout else null
		var uid := pack.uid if pack else 0
		if uid != _pack_uid or not _near:
			_swing = Vector2.ZERO
			_pack_uid = uid
		elif pack and player.orbiting():
			var sway := Vector2(s.lean.x * 0.14, -anim.bob * 0.45).limit_length(0.018)
			_swing = _swing.lerp(sway, 1.0 - exp(-12.0 * dt))
		else:
			_swing = Vector2.ZERO
		_draw()

## The step cycle, 0 to 1. The left foot lands at 0 and the right at 0.5.
func phase() -> float:
	return anim.phase

static func _follow(v: float, target: float, rate: float, dt: float) -> float:
	return lerpf(v, target, 1.0 - exp(-rate * dt))

# ------------------------------------------------------------------ choosing the clip

func _walking(s: DPMState) -> bool:
	return s.grounded or (_air < AIR_GRACE and s.velocity.y < 0.5 and not s.swimming and s.action == DPMState.Action.NONE)

func _update_facing(s: DPMState, origin: Vector3, dt: float) -> void:
	var toward := s.body_yaw
	match s.action:
		DPMState.Action.VAULT, DPMState.Action.MANTLE:
			var to := player.dpm.env.ledge_land - origin
			if not _on_ladder() and Vector2(to.x, to.z).length() > 0.1:
				toward = atan2(-to.x, -to.z)
		DPMState.Action.DIVE, DPMState.Action.SLIDE:
			# The body lies along its travel while the view stays free.
			if s.horizontal_speed() > 1.0:
				toward = atan2(-s.velocity.x, -s.velocity.z)
	_facing_off = _follow(_facing_off, clampf(wrapf(toward - s.body_yaw, -PI, PI), -1.4, 1.4), 11.0, dt)
	_base_yaw = wrapf(_base_yaw + wrapf(s.body_yaw - _base_yaw, -PI, PI) * (1.0 - exp(-FACING_RATE * dt)), -PI, PI)
	_yaw = wrapf(_base_yaw + _facing_off, -PI, PI)
	# Backward travel turns the legs the opposite way, so they backpedal.
	var want := 0.0
	if not s.travel_facing and _walking(s) and s.action != DPMState.Action.SLIDE and s.stance != DPMState.Stance.PRONE and s.horizontal_speed() > 0.3:
		var v := s.velocity.rotated(Vector3.UP, -_yaw)
		var angle := atan2(-v.x, -v.z)
		# Two thresholds, so travel near sideways does not flip between them.
		if absf(angle) > deg_to_rad(112.0):
			_backpedal = true
		elif absf(angle) < deg_to_rad(98.0):
			_backpedal = false
		want = clampf(wrapf(angle + PI, -PI, PI) if _backpedal else angle, -HIP_TURN, HIP_TURN)
	_hip_yaw = _follow(_hip_yaw, want, 9.0, dt)

func _update_rise(s: DPMState, origin: Vector3, dt: float) -> void:
	var hop := origin.y - _last_y
	_last_y = origin.y
	if _walking(s) and s.action == DPMState.Action.NONE and absf(hop) < 0.6:
		var n := s.ground_normal
		var slope := -(n.x * s.velocity.x + n.z * s.velocity.z) / n.y * dt if n.y > 0.5 else 0.0
		_rise = clampf(_rise - (hop - clampf(slope, minf(hop, 0.0), maxf(hop, 0.0))), -0.3, 0.3)
	_rise = _follow(_rise, 0.0, 14.0, dt)

func _on_ladder() -> bool:
	return not player.dpm._ladder_route.is_empty()

## Progress over a ledge: rising to its height is the first half, crossing onto it the second.
func _route_progress(origin: Vector3) -> float:
	var env := player.dpm.env
	if origin.y < env.ledge_top - 0.02:
		return 0.5 * clampf(inverse_lerp(_clip_from.y, env.ledge_top, origin.y), 0.0, 1.0)
	var land := Vector2(env.ledge_land.x, env.ledge_land.z)
	var gap := land.distance_to(Vector2(_clip_from.x, _clip_from.z))
	return 1.0 - 0.5 * clampf(land.distance_to(Vector2(origin.x, origin.z)) / maxf(gap, 0.01), 0.0, 1.0)

func _choose_pose(s: DPMState, origin: Vector3, dt: float) -> void:
	var cfg := player.dpm.cfg
	var speed := s.horizontal_speed()
	_clip_t += dt
	var clip := ""
	var weight := 1.0
	var fade := 0.22
	var at := -1.0
	var stagger := -1.0
	var recovering := s.action == DPMState.Action.RECOVER or s.action == DPMState.Action.STAGGER
	_action_length = maxf(_action_length, s.action_t) if recovering else 0.0
	var done := 1.0 - clampf(s.action_t / maxf(_action_length, 0.01), 0.0, 1.0)
	if s.swimming:
		clip = "swim" if speed > 0.5 else "swim_idle"
		fade = 0.4
		at = fmod(_clip_t, anim.length(clip))
	elif s.action == DPMState.Action.SLIDE:
		if s.stance == DPMState.Stance.PRONE:
			clip = "belly"
		elif _clip != "slide" and (_clip != "act_slide" or _clip_t < anim.length("act_slide")):
			clip = "act_slide"
			fade = 0.12
		else:
			clip = "slide"
			fade = 0.08
			at = fmod(_clip_t, anim.length(clip))
	elif s.action == DPMState.Action.DIVE:
		clip = "act_dive"
		fade = 0.15
	elif s.action == DPMState.Action.VAULT or s.action == DPMState.Action.MANTLE:
		fade = 0.15
		if _on_ladder():
			clip = "ladder"
		elif _clip in PLACED and _clip != "ladder" and _clip != "act_land":
			clip = _clip
		elif s.action == DPMState.Action.VAULT:
			clip = "act_vault"
		else:
			clip = "act_step_up" if player.dpm.env.ledge_top - origin.y <= STEP_UP_MAX else "act_climb"
	elif not _walking(s):
		if _clip != "act_jump" and _clip != "fall":
			_jumped = s.velocity.y > 0.5
		if _jumped and _clip != "fall" and (_clip != "act_jump" or _clip_t < anim.length("act_jump")):
			clip = "act_jump"
			fade = 0.1
		else:
			clip = "fall"
			at = fmod(_clip_t, anim.length(clip))
	elif s.action == DPMState.Action.RECOVER:
		clip = "act_land"
		fade = 0.1
		at = lerpf(0.06, 1.0, done)
		weight = 1.0 - 0.75 * smoothstep(0.4, 1.4, speed)
	elif s.action == DPMState.Action.STAGGER:
		stagger = done
	var stepping := speed > MOVE_SPEED
	if player.search_posture and _walking(s) and s.action == DPMState.Action.NONE and s.stance != DPMState.Stance.PRONE:
		clip = "travel/search_low" if player.search_posture == 2 else "travel/search_high"
		fade = 0.32
		at = fmod(_clip_t * (0.88 + _variant * 0.18), anim.length(clip))
	if not s.travel_facing or clip != "" or s.action != DPMState.Action.NONE or s.stance != DPMState.Stance.STAND:
		_transition = ""
	elif absf(s.pivot) > 0.06 and not _transition.begins_with("travel/pivot"):
		var size := 180 if absf(s.pivot) > 0.84 else 90 if absf(s.pivot) > 0.28 else 45
		_transition = "travel/pivot_%s%d" % ["l" if s.pivot > 0.0 else "r", size]
		_transition_t = 0.0
	elif stepping != _was_moving and not _transition.begins_with("travel/pivot"):
		_transition = "travel/start" if stepping else "travel/stop"
		_transition_t = 0.0
	_was_moving = stepping
	if _transition != "":
		_transition_t += dt
		var u := _transition_t / anim.length(_transition)
		if u >= 1.0 or (_transition.begins_with("travel/pivot") and s.pivot == 0.0 and not stepping):
			_transition = ""
		else:
			clip = _transition
			at = _transition_t
			weight = (1.0 - smoothstep(.42, 1.0, u)) * (0.88 if "pivot" in clip else 0.45)
			fade = .06
	if clip != _clip:
		anim.ease_from_here(fade)
		_clip = clip
		_clip_t = 0.0
		_clip_from = origin
		if not clip in PLACED:
			at = minf(at, 0.0)
	if clip == "ladder":
		at = fposmod((origin.y - _clip_from.y) / LADDER_CYCLE, 1.0)
	elif clip in ["act_vault", "act_climb", "act_step_up"]:
		at = _route_progress(origin)
	anim.action = clip
	anim.action_time = at if at >= 0.0 else minf(_clip_t, anim.length(clip))
	anim.action_weight = weight
	anim.stagger = stagger
	_crouch = _follow(_crouch, clampf(inverse_lerp(cfg.stand_height, cfg.crouch_height, s.height), 0.0, 1.0), 14.0, dt)
	_prone = _follow(_prone, clampf(inverse_lerp(cfg.crouch_height, cfg.prone_height, s.height), 0.0, 1.0), 12.0, dt)
	anim.crouch = maxf(_crouch,0.58) if player.evacuating==1 else _crouch
	anim.prone = _prone
	var moving := _walking(s) and stepping and (clip == "" or clip == "act_land" or _transition != "")
	anim.moving = _follow(anim.moving, 1.0 if moving else 0.0, 10.0, dt)
	var v := s.velocity.rotated(Vector3.UP, -_yaw - _hip_yaw)
	anim.velocity = Vector2(v.x, -v.z) if moving else Vector2.ZERO
	anim.limp = Vector2(LimbInjuries.sev(player.survivor.injuries, "leg_l"), LimbInjuries.sev(player.survivor.injuries, "leg_r"))
	anim.breath = lerpf(2.4, 1.0, clampf(player.stamina / maxf(player.max_stamina, 1.0) * 1.4, 0.0, 1.0))

# ------------------------------------------------------------------ aim and weapon

func _armed() -> bool:
	return parcel_pose<0 and player.weapons != null and player.weapons.grip_hands != null and not player.carrying_bulky() and not player.down and not player.evacuating

## Both hands are on the ledge, the rungs or the water, so the weapon rides on the back.
func _slung() -> bool:
	return _clip in ["act_climb", "ladder", "swim", "swim_idle"] or _clip.begins_with("travel/search")

static func _pitch_b(a: float) -> Basis:
	return Basis(Vector3.RIGHT, a)

func _solve(s: DPMState, dt: float) -> void:
	var w := player.weapons
	if w and w.grip_hands:
		var profile := w.grip_hands.profile
		_grip_r = profile.receiver
		_weapon_frame = profile.forward_frame
		_hold = _weapon_frame * (profile.anchors[0].origin - _grip_r)
		if player.remote:
			w.sample_remote_grip(dt)
	if player.evacuated:
		_rescue_pose(player.evacuated == 2)
		return
	var offset := wrapf(s.camera_yaw - _yaw, -PI, PI)
	var twist := clampf(offset, -1.3, 1.3)
	if player.orbiting():
		var look := clampf(offset, -.85, .85) * (1.0 - smoothstep(1.55, 2.8, absf(offset)))
		_glance = _follow(_glance, look if s.travel_facing else twist, 10.0, dt)
		twist = _glance
	var upright := 1.0 - _prone
	if _clip != "" and _clip != "act_land" and _transition == "":
		upright = 1.0 if _clip in ["slide", "act_slide", "fall", "act_jump"] else 0.0
	var aims := _armed() and not _slung()
	# A long gun is shouldered with the support side leading.
	_blade = _follow(_blade, -0.2 if aims and _hold.length() > 0.12 and not s.sprinting else 0.0, 8.0, dt)
	var hips := Basis(Vector3.UP, _hip_yaw)
	for b: int in [A.HIPS, A.THIGH_L, A.SHIN_L, A.FOOT_L, A.TOE_L, A.THIGH_R, A.SHIN_R, A.FOOT_R, A.TOE_R]:
		_turns[b] = hips * Basis(anim.turn[b])
		if player.condition and (player.condition.treating or player.condition.accepts_aid) and s.grounded and s.stance==DPMState.Stance.STAND:
			var brace := (1.0-anim.moving)*(1.0-_crouch)
			_turns[b] = _turns[b].slerp(hips,brace)
	# Only thermal physiology and actual limb state drive this addition.
	var cold := player.thermal.body.shiver if player.thermal else 0.0
	var heat := player.thermal.body.sweat if player.thermal else 0.0
	var guard := LimbInjuries.sev(player.survivor.injuries,"torso")
	_shiver_clock = fposmod(_shiver_clock+dt*45,TAU)
	_strain = _strain.lerp(Vector2(cold,heat*.035+guard*.07+cold*.06),1-exp(-dt*6))
	_turn_spine(s, twist, upright, aims)
	var mid := hips * Vector3(anim.hip.x, 0.0, anim.hip.z)
	mid.y = anim.hip.y
	_points[A.HIPS] = mid + _turns[A.HIPS] * (anim.rest[A.HIPS] - anim.hip_mid)
	_chain(range(1, A.BONES.size()))
	_fit_legs(hips)
	if fitting_stance:
		_present_kit(hips)
	if _near:
		_feet.fit(self, dt)
	else:
		_feet.reset()
	_solve_arms(s, dt, twist)
	_write_joints()

## A supine drag supports the upper back. On the shoulder the torso
## crosses the rescuer's neck, with the knees and arms hanging down.
## Solve in avatar space so all limb lengths stay those of the rig.
func _rescue_pose(shoulder: bool) -> void:
	global_transform = Transform3D(Basis(Vector3.UP,player.rotation.y),player.global_position)
	joints.erase("grip")
	var bob := 0.018*sin(Time.get_ticks_msec()*0.009)
	var hip := Vector3(0.31,1.59+bob,0.0) if shoulder else Vector3(0,0.41,0.05)
	var base := Basis(Vector3.BACK,PI*0.5)*Basis(Vector3.UP,PI*0.5) if shoulder else _pitch_b(0.49)
	for b in A.BONES.size():
		_turns[b] = base
	for i in 2:
		var side := 2.0*i-1.0
		var arm := A.ARM_L + i*4
		var thigh := A.THIGH_L + i*4
		_turns[arm] = _pitch_b(0.66 if not shoulder else 0.25)*Basis(Vector3.BACK,-side*1.36)
		_turns[arm+1] = _pitch_b(-0.28)*_turns[arm]
		_turns[arm+2] = _turns[arm+1]
		_turns[thigh] = Basis(Vector3.BACK,0.80)*_pitch_b(side*0.18) if shoulder else _pitch_b(1.34+side*0.05)
		_turns[thigh+1] = Basis(Vector3.BACK,0.06)*_pitch_b(side*0.15) if shoulder else _pitch_b(1.04)
		_turns[thigh+2] = _turns[thigh+1]
		_turns[thigh+3] = _turns[thigh+1]
	if shoulder:
		for b in [A.SPINE2,A.NECK,A.HEAD]:
			_turns[b] = Basis(Vector3.BACK,0.42)*base
	_points[A.HIPS] = hip
	_chain(range(1,A.BONES.size()))
	joints.curl_l = 0.28
	joints.curl_r = 0.28
	_write_joints()

## Adds the aim and the lean to the clip's spine, a share at each bone.
func _turn_spine(s: DPMState, twist: float, upright: float, aims: bool) -> void:
	var chest_yaw := (twist * 0.6 + _blade) * maxf(upright, 0.35)
	var pitch := clampf(s.camera_pitch, -1.2, 1.2)
	var aim_pitch := pitch * 0.22 * upright if aims else 0.0
	var lean := s.lean * upright
	if _near and not s.swimming:
		lean.x += sin(_shiver_clock)*_strain.x*.005*upright
		lean.y += _strain.y*upright
	if player.orbiting():
		var grade := -s.ground_normal.dot(s.move_dir)
		var load_w := clampf(player.burden() / player.carry_limit(), 0.0, 1.0)
		lean.y += upright * (load_w * .105 + (anim.breath-1.0)*.035 + clampf(grade, -.6, .6)*.16)
		lean.x -= clampf(s.angular_velocity * .024, -.14, .14) * float(s.sprinting)
	var share := {A.SPINE: 0.35, A.SPINE1: 0.7, A.SPINE2: 1.0}
	for b: int in share:
		var k: float = share[b]
		var fix := Basis(Vector3.UP, lerpf(_hip_yaw, chest_yaw, k)) * _pitch_b(aim_pitch * k - lean.y * k) \
			* Basis(Vector3.BACK, -lean.x * k)
		_turns[b] = fix * Basis(anim.turn[b])
	var chest_fix := _turns[A.SPINE2] * Basis(anim.turn[A.SPINE2]).inverse()
	for b: int in [A.CLAV_L, A.ARM_L, A.FORE_L, A.HAND_L, A.CLAV_R, A.ARM_R, A.FORE_R, A.HAND_R]:
		_turns[b] = chest_fix * Basis(anim.turn[b])
	# The head looks where the camera looks. The clip only adds a little life to it.
	var look := clampf(pitch, lerpf(-0.2, -1.0, upright), 0.85)
	if _clip.begins_with("travel/search"):
		look = -0.48
	elif s.travel_facing:
		look *= 0.55
	var alive := Basis(Quaternion.IDENTITY.slerp(anim.turn[A.HEAD], 0.5))
	var cheek := -0.1 * _ads() if aims and _hold.length() > 0.12 else 0.0
	_turns[A.HEAD] = Basis(Vector3.UP, twist) * _pitch_b(look) * Basis(Vector3.BACK, cheek) * alive
	_turns[A.NECK] = _turns[A.SPINE2].slerp(_turns[A.HEAD], 0.45)

## Firms up the step clips' legs. They put each foot almost on the centre line, so the legs cross
## like a catwalk, and the faster ones bounce the body on every step. A loaded carrier walks on a
## wider base and keeps the body down: each foot is moved out by the same amount for the whole
## cycle, so a planted foot stays planted, and the tops of the bounce are lowered while the knees
## bend in the clip's own plane to keep the feet where they were.
func _fit_legs(hips: Basis) -> void:
	var k := anim.moving * (1.0 - _prone) * (1.0 - (anim.action_weight if _clip != "" else 0.0))
	if k < 0.01:
		return
	var drop := Vector3.UP * maxf(anim.bob, 0.0) * (1.0 - BOB_KEEP)
	var thigh := anim.rest[A.THIGH_L].distance_to(anim.rest[A.SHIN_L])
	var shin := anim.rest[A.SHIN_L].distance_to(anim.rest[A.FOOT_L])
	var legs := [A.SHIN_L, A.FOOT_L, A.TOE_L, A.SHIN_R, A.FOOT_R, A.TOE_R]
	var knees := [_points[A.SHIN_L], _points[A.SHIN_R]]
	for b in A.BONES.size():
		if not b in legs:
			_points[b] -= drop
	for i in 2:
		var up := A.THIGH_L + i * 4
		var root := _points[up]
		var knee: Vector3 = knees[i] - drop
		var ankle := _points[up + 2]
		var out := hips * Vector3((-1.0 if i == 0 else 1.0) * STANCE_WIDEN * k, 0.0, 0.0)
		var goal := DPMIK.reach_point(root, ankle + out, thigh, shin)
		# A straight leg has no bend of its own, so it keeps the knee facing forward.
		var pole := knee - (root + ankle) * 0.5 + hips * Vector3.FORWARD * 0.002
		var new_knee := DPMIK.solve(root, goal, thigh, shin, pole)
		_turns[up] = Basis(Quaternion((knee - root).normalized(), (new_knee - root).normalized())) * _turns[up]
		var shin_was: Vector3 = ankle - knees[i]
		_turns[up + 1] = Basis(Quaternion(shin_was.normalized(), (goal - new_knee).normalized())) * _turns[up + 1]
		_points[up + 1] = new_knee
		_points[up + 2] = goal
		_chain([up + 3])

## The detached wardrobe rig rests on the rear foot. Offset the pelvis before
## solving the arms so the grip and worn pieces follow the chest together.
func _present_kit(hips: Basis) -> void:
	var shift := hips * Vector3(.032,-.027,.018)
	for b in A.BONES.size():
		_points[b] += shift
	for i in 2:
		var thigh := A.THIGH_L + 4*i
		var root := _points[thigh]
		var knee := _points[thigh+1]
		var foot := _points[thigh+2]
		var delta := Vector3(-.064,0,-.105) if i==0 else Vector3(.038,0,.065)
		var length_a := root.distance_to(knee)
		var length_b := knee.distance_to(foot)
		var goal := DPMIK.reach_point(root,foot-shift+hips*delta,length_a,length_b)
		var bend := DPMIK.solve(root,goal,length_a,length_b,hips*(Vector3.FORWARD+Vector3.RIGHT*delta.x*3.))
		_turns[thigh] = Basis(Quaternion((knee-root).normalized(),(bend-root).normalized())) * _turns[thigh]
		_turns[thigh+1] = Basis(Quaternion((foot-knee).normalized(),(goal-bend).normalized())) * _turns[thigh+1]
		_points[thigh+1] = bend
		_points[thigh+2] = goal
		_chain([thigh+3])

## Places each bone's joint from its parent.
func _chain(bones: Array) -> void:
	for b: int in bones:
		var p: int = A.PARENT[b]
		_points[b] = _points[p] + _turns[p] * (anim.rest[b] - anim.rest[p])

func _ads() -> float:
	var k := player.weapons.ads_t if player.weapons != null else 0.0
	return k * k * (3.0 - 2.0 * k)

func _solve_arms(s: DPMState, dt: float, twist: float) -> void:
	var chest := _turns[A.SPINE2]
	var inj: Dictionary = player.survivor.injuries
	var facing := Basis(Vector3.UP, twist)
	var goals: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var hands: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]
	var poles: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var weight := Vector2.ZERO
	joints.curl_l = 0.22
	joints.curl_r = 0.22
	joints.erase("grip")
	if parcel_pose>=0:
		weight = Vector2.ONE * smoothstep(0.0,0.8,parcel_pose) * (1.0-smoothstep(4.5,6.0,parcel_pose))
		var reach := smoothstep(0.9,3.2,parcel_pose)
		for i in 2:
			var side := -1.0 if i==0 else 1.0
			goals[i] = _points[A.SPINE2]+facing*Vector3(side*(0.19+0.09*smoothstep(4.3,5.1,parcel_pose)),-0.36+0.29*reach,-0.29-0.21*reach)
			hands[i] = _hand(i,facing,Vector3(-side,0.2,-0.3),Vector3(0,1,0))
			poles[i] = facing*Vector3(side*0.5,-1,0.3)
		joints.curl_l = 0.52
		joints.curl_r = 0.52
	elif player.condition and player.condition.treating:
		weight = Vector2.ONE
		var wrap := sin(Time.get_ticks_msec()*0.009)
		for i in 2:
			var side := -1.0 if i==0 else 1.0
			goals[i] = _points[A.SPINE2]+facing*Vector3(side*0.105,-0.15+side*wrap*0.06,-0.54)
			hands[i] = _hand(i,facing,Vector3(-side*0.6,0,-1),Vector3(side,0.2,0))
			poles[i] = facing*Vector3(side*0.65,-1,0.1)
		joints.curl_l = 0.48
		joints.curl_r = 0.56
	elif player.evacuating:
		weight = Vector2.ONE
		for i in 2:
			var side := -1.0 if i==0 else 1.0
			var grip := Vector3(side*0.19,-0.51,-0.43)
			if player.evacuating==2:
				grip = Vector3(side*0.53,-0.03,0.07)
			goals[i] = _points[A.SPINE2]+facing*grip
			hands[i] = _hand(i,facing,Vector3(-side*0.4,0.45,-1),Vector3(side,0.3,0))
			poles[i] = facing*Vector3(side*0.7,-1,0.18)
		joints.curl_l = 0.7
		joints.curl_r = 0.7
	elif player.helix and player.helix.hands_busy():
		weight = Vector2.ONE
		var aim := global_basis.inverse()*player.look_dir()
		var swing := 0.0
		var drop := 0.0
		for slot in player.helix.slots:
			if slot.active_t<=0:
				continue
			var elapsed: float = slot.duration-slot.active_t
			if slot.family=="tendril_lash":
				swing = (smoothstep(.29,.55,elapsed)-.5)*1.5
			elif slot.family=="seismic_slam":
				drop = smoothstep(.18,.45,elapsed)*smoothstep(.0,.45,slot.active_t)
		for i in 2:
			var side := -1.0 if i==0 else 1.0
			var shoulder := _points[A.ARM_L+i*4]
			var dir := aim.rotated(Vector3.UP,swing if i==1 else 0.0)
			var reach := .43 if i==1 or player.helix.is_active("bulwark") else .29
			var guard := player.helix.is_active("bone_spikes") or player.helix.is_active("predator_form") or player.helix.is_active("bio_spike")
			var lift := .046 if guard and (i==1 or player.helix.is_active("predator_form")) else -.09
			goals[i] = shoulder + dir*reach + facing*Vector3(-side*.07,lift-drop*.41,0)
			hands[i] = _hand(i,facing,Vector3(0,-.35,-1),Vector3(-side,.2,0))
			poles[i] = facing*Vector3(side*.45,-.55,.08)
		joints.curl_l = .83
		joints.curl_r = .92
	elif _armed():
		_hold_weapon(s, dt, facing, chest, goals, hands, poles)
		if not _slung():
			weight = Vector2.ONE
			joints.curl_l = 0.62
			joints.curl_r = 0.86
			# The clip has the support hand out for these.
			if _clip in ["act_dive", "act_vault", "act_step_up"]:
				weight.x = 0.0
	elif player.carrying_bulky():
		weight = Vector2.ONE
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			goals[i] = _points[A.SPINE2] + facing * Vector3(side * 0.2, -0.3, -0.36)
			hands[i] = _hand(i, facing, Vector3(-side * 0.35, 0.1, -1), Vector3(side, 0.35, 0))
			poles[i] = facing * Vector3(side * 0.5, -1, 0.4)
		joints.curl_l = 0.4
		joints.curl_r = 0.4
	elif _clip == "" and not player.down:
		# Relax beside the thighs. Keep a little of the gait's counter-swing,
		# and release the arms for crawling and authored actions.
		weight = Vector2.ONE * (1.0 - _prone)
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			var up := A.ARM_L + i * 4
			var shoulder := _points[up]
			var swing := clampf((_points[up + 2] - shoulder).dot(facing.z) * 0.3, -0.11, 0.11)
			var reach := (upper_arm + forearm) * 0.965
			var width := 0.065 + 0.055 * _crouch
			goals[i] = shoulder + facing * Vector3(side * width, -reach, swing * anim.moving - 0.025)
			hands[i] = _hand(i, facing, Vector3(0, -1, -0.12), Vector3.FORWARD)
			poles[i] = facing * Vector3(side * 0.35, 0, 1)
	# Hands settle onto a grip instead of snapping to it.
	for i in 2:
		_hold_w[i] = move_toward(_hold_w[i], weight[i], dt * 7.0)
	# A crippled arm hangs instead of supporting the weapon.
	if LimbInjuries.sev(inj, "arm_l") >= LimbInjuries.CRIPPLED:
		var sh := _points[A.ARM_L]
		goals[0] = sh + chest * Vector3(-0.05, -(upper_arm + forearm) * 0.97, 0.02)
		hands[0] = chest
		poles[0] = chest * Vector3(-0.4, 0, 1)
		_hold_w.x = 1.0
		joints.curl_l = 0.3
	for i in 2:
		_solve_arm(i, _hold_w[i], goals[i], hands[i], poles[i])
	joints.finger_weight = _hold_w
	if LimbInjuries.sev(inj, "arm_l") >= LimbInjuries.CRIPPLED:
		joints.finger_weight.x = 0.0

## Carries the weapon: shouldered along the aim, lowered across the body at a sprint, or slung.
## Fills in where each hand has to be.
func _hold_weapon(s: DPMState, dt: float, facing: Basis, chest: Basis, goals: Array[Vector3], hands: Array[Basis],
		poles: Array[Vector3]) -> void:
	var w := player.weapons
	var yaw := wrapf(s.camera_yaw - _yaw, -PI, PI)
	if player.orbiting():
		yaw = clampf(yaw, -.95, .95) if not s.travel_facing else _glance * .35
	var aim := Basis(Vector3.UP, yaw) * _pitch_b(clampf(s.camera_pitch, -1.2, 1.2))
	var long := w.grip_hands.profile.long_gun
	var ads := _ads()
	var droop := LimbInjuries.shoulder_droop(player.survivor.injuries)
	# The weapon rides on the chest but does not copy every jolt of it.
	var pocket := _points[A.SPINE2] + chest * Vector3(0.15, 0.06, -0.1)
	_anchor = pocket if _anchor == Vector3.ZERO else _anchor.lerp(pocket, 1.0 - exp(-16.0 * dt))
	_anchor = pocket + (_anchor - pocket).limit_length(0.06)
	var grip := _anchor + aim * (Vector3(-0.03, -0.09, -0.25).lerp(Vector3(-0.07, 0.0, -0.25), ads) if long \
		else Vector3(-0.12, -0.04, -0.36).lerp(Vector3(-0.14, 0.06, -0.4), ads))
	grip.y -= droop * 0.07
	var hold := aim
	_carry = _follow(_carry, 1.0 if s.sprinting else 0.0, 9.0, dt)
	var level := Basis(Vector3.UP, _turns[A.SPINE2].get_euler().y)
	var down := maxf(_smooth(w._lower_w), _smooth(w._ready_w) * 0.7)
	if s.travel_facing:
		down = maxf(down, .65 * (1.0 - ads))
	if down > 0.0:
		hold = hold.slerp(facing * Basis.from_euler(Vector3(-0.75, 0.35, 0.1)), down)
		grip = grip.lerp(_anchor + facing * Vector3(-0.04, -0.18, -0.22), down)
	if _carry > 0.001:
		hold = hold.slerp(level * Basis.from_euler(Vector3(-0.5, 0.85, 0.2)), _carry)
		grip = grip.lerp(_anchor + level * Vector3(0.0, -0.2, -0.17), _carry)
	# Seat the butt at the shoulder on this short-armed body. This is a
	# constant carry calibration, independent of attachments or IK error.
	# Keep the placement independent of the first-person weapon pose.
	if long:
		grip += hold.z * 0.080
	# Give the FMG room to swing open ahead of the chest, including on
	# replicas that sample the hands without the first-person camera.
	if w.grip_hands.top_grip and w.grip_hands.lift > 0.0:
		var f := w.grip_hands.handle_phase
		var out := 1.0 - smoothstep(0.46, 0.84, f)
		var flick := smoothstep(0.18, 0.36, f)
		grip += aim * Vector3(-0.07, -0.16 + 0.14 * flick, -0.05 - 0.10 * flick) * out
		hold = hold.slerp(aim * Basis.from_euler(Vector3(-0.5 + 0.65 * flick, -0.67, -0.58)), out)
	# Route the sling around the outside of the shoulder as the hands release.
	# Keep the original instant placement on ledge and ladder contacts.
	var stow := float(_slung())
	if player.orbiting() and (_clip.begins_with("travel/search") or (_sling > 0.0 and not _slung())) and not player.down and not w.aim_held:
		_sling = move_toward(_sling,stow,dt * 4.5)
	else:
		_sling = stow
	if _sling > 0.0:
		var out := 0.36 if player.loadout != null and player.loadout.slots.get("backpack") != null else 0.17
		var behind := chest * _frame(Vector3(0.5, 0.86, 0.0), Vector3.BACK) * Basis(Vector3.RIGHT, PI * 0.5)
		var mix := smoothstep(0.0,1.0,_sling)
		hold = hold.slerp(behind, mix)
		grip = grip.lerp(_points[A.SPINE2] + chest * Vector3(0.06, -0.05, out),mix)
		grip += chest * Vector3(.31,.09,0) * sin(PI*mix)
	joints.grip = grip
	joints.aim_basis = hold
	# Keep the receiver on the existing carry/aim track. Neither IK nor a
	# different pistol grip may feed back into its transform.
	var rig := w.grip_hands
	var weapon := _weapon_pose(joints)
	joints.support = _hold
	joints.grip_hands = rig if _near and not _slung() else null
	for i in 2:
		var target := weapon * rig.body_target(i)
		hands[i] = target.basis * _rest_hand[i]
		goals[i] = target.origin
	poles[1] = facing * Vector3(0.55, -1.0, 0.35)
	poles[0] = facing * Vector3(-0.45, -1.0, 0.1)
	if _prone > 0.5 and _clip == "":
		poles[0] = facing * Vector3(-1.0, -0.4, 0.1)
		poles[1] = facing * Vector3(1.0, -0.4, 0.2)

static func _smooth(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)

## A hand's turn from rest, given where its palm and its thumb side should point in `b`.
func _hand(i: int, b: Basis, palm: Vector3, thumb: Vector3) -> Basis:
	return b * _frame(palm, thumb) * _rest_hand[i]

## Poses one arm from the clip, pulled toward a held grip by `k`.
func _solve_arm(i: int, k: float, goal: Vector3, hand: Basis, pole: Vector3) -> void:
	var up := A.ARM_L + i * 4
	_chain([up + 1, up + 2])
	if k <= 0.001:
		return
	k = _smooth(k)
	var sh := _points[up]
	if joints.has("grip") and not _slung():
		# Follow a long reach by rotating the clavicle, up to 50 degrees.
		# Keep the shoulder girdle and both arm segments at their rest lengths.
		var span := goal - sh
		var excess := span.length() - (upper_arm + forearm - 0.018)
		if excess > 0.0:
			var clav := _points[up - 1]
			var bone := sh - clav
			var axis := bone.cross(span)
			if axis.length_squared() > 0.000001:
				var turn := minf(bone.angle_to(span), 0.87 * (1.0 - exp(-excess / 0.065)))
				var rotation := Basis(axis.normalized(), k * turn)
				sh = clav + rotation * bone
				# Let the shoulder girdle glide forward on the rib cage for
				# the last few cm of a long reach. Move both clavicle ends.
				var remaining := goal - sh
				var gap := remaining.length() - (upper_arm + forearm - 0.012)
				if gap > 0.0:
					# The longest forward stop can leave the support glove
					# 6 mm short even after the clavicle has fully turned.
					var glide := remaining.normalized() * minf(0.074 if i == 0 else 0.065, gap) * k
					_points[up - 1] += glide
					sh += glide
				_points[up] = sh
				_turns[up - 1] = rotation * _turns[up - 1]
	var clip_pole := (_points[up + 1] - (sh + _points[up + 2]) * 0.5).normalized()
	var wrist := DPMIK.reach_point(sh, _points[up + 2].lerp(goal, k), upper_arm, forearm)
	var elbow := DPMIK.solve(sh, wrist, upper_arm, forearm, clip_pole.lerp(pole.normalized(), k))
	var hinge := (elbow - sh).normalized().cross((wrist - elbow).normalized()) + _turns[A.SPINE2].x * 0.02
	var fore_dir := (wrist - elbow).normalized()
	var upper: Basis = _frame(elbow - sh, hinge) * _rest_frame[up]
	var fore: Basis = _frame(fore_dir, hinge) * _rest_frame[up + 1]
	var turned := _turns[up + 2].slerp(hand, k)
	# The forearm takes half of the hand's roll, as the two bones in it do, so the wrist is not wrung.
	var rel := (turned * fore.inverse()).get_rotation_quaternion()
	var roll := 2.0 * atan2(Vector3(rel.x, rel.y, rel.z).dot(fore_dir), rel.w)
	fore = Basis(fore_dir, clampf(wrapf(roll, -PI, PI), -2.2, 2.2) * 0.5 * k) * fore
	_points[up + 1] = elbow
	_points[up + 2] = wrist
	_turns[up] = _turns[up].slerp(upper, k)
	_turns[up + 1] = _turns[up + 1].slerp(fore, k)
	_turns[up + 2] = turned

func _write_joints() -> void:
	var chest := _turns[A.SPINE2]
	joints.turns = _turns
	joints.points = _points
	joints.pelvis = (_points[A.THIGH_L] + _points[A.THIGH_R]) * 0.5
	joints.pelvis_basis = _turns[A.HIPS]
	joints.torso = chest
	# Worn gear is modelled from the hips up, but hangs from the chest.
	joints.gear = _points[A.SPINE2] - chest * (anim.rest[A.SPINE2] - anim.hip_mid)
	joints.neck = _points[A.NECK]
	joints.head_basis = _turns[A.HEAD]
	joints.head = _points[A.HEAD] - _turns[A.HEAD] * Vector3(0, 0, anim.rest[A.HEAD].z)
	for i in 2:
		var side := "l" if i == 0 else "r"
		joints["wrist_" + side] = _points[A.HAND_L + i * 4]
		joints["elbow_" + side] = _points[A.ARM_L + i * 4 + 1]
		joints["hip_" + side] = _points[A.THIGH_L + i * 4]
		joints["ankle_" + side] = _points[A.FOOT_L + i * 4]

# ------------------------------------------------------------------ drawing

## Builds the survivor and the two nodes that worn gear hangs from.
func _build_meshes() -> void:
	has_meshes = true
	for id in ["torso", "head"]:
		var node := Node3D.new()
		node.name = id.capitalize()
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(node)
		_parts[id] = node
	_pack = Node3D.new()
	var pk := MeshKit.new()
	pk.box("tarp_olive", Vector3(0, 0.47, 0.2), Vector3(0.32, 0.46, 0.2), 0.04)
	pk.box("fabric_olive", Vector3(0, 0.34, 0.31), Vector3(0.24, 0.16, 0.05), 0.015)
	_pack.add_child(pk.build_instance())
	_set_layer(_pack)
	_parts.torso.add_child(_pack)
	_armor = Node3D.new()
	var ar := MeshKit.new()
	ar.box("polymer", Vector3(0, 0.46, -0.14), Vector3(0.29, 0.34, 0.07), 0.02)
	ar.box("polymer", Vector3(0, 0.46, 0.14), Vector3(0.29, 0.34, 0.06), 0.02)
	_armor.add_child(ar.build_instance())
	_set_layer(_armor)
	_parts.torso.add_child(_armor)
	skin = SurvivorModel.create(player.survivor.look)
	if skin == null:
		push_warning("PlayerBody: the survivor model is missing, so only gear is drawn")
		return
	add_child(skin)
	if not player.remote:
		skin.set_view_layers(UPPER_LAYER)
	if player.loadout:
		player.loadout.changed.connect(_dress)
		_dress()
	_vest_built_in = bool(SurvivorLook.entry(SurvivorLook.OUTFITS, skin.look.outfit).get("vest", false))

const Cloth := preload("res://scripts/art/field_cloth.gd")

func refresh_cloth(dyes: Dictionary) -> void:
	_finishes = dyes.duplicate()
	_kit_dirty = true
	if skin:
		Cloth.dress(skin.body_mesh,"body",player.loadout,dyes)
		Cloth.dress(skin.lower_mesh,"lower",player.loadout,dyes)
		if player.loadout and DisplayServer.get_name() != "headless":
			_update_collar(player.loadout.slots.outer,dyes)
	if player.weapons and player.weapons.arms:
		Cloth.dress(player.weapons.arms.rig.get_node("Arms"),"arms",player.loadout,dyes)

func _update_collar(item: ItemStack, dyes: Dictionary) -> void:
	var id := item.id if item else ""
	var tone := Color(Cloth.TONES.get(dyes.get("Jacket","Issue"),Cloth.ISSUE.get(id,"333333")))
	if _collar:
		if _collar.get_meta("fit") == [id,tone]:
			return
		_collar.queue_free()
		_collar = null
	if id in ["cloth_parka","cloth_rainshell","cloth_fleece","cloth_hazmat"]:
		_collar = preload("res://scripts/art/neckwear.gd").fitted(id,tone)
		_collar.set_meta("fit",[id,tone])
		_collar.layers = 1 if player.remote else UPPER_LAYER
		add_child(_collar)

func _dress() -> void:
	var colors := preload("res://scripts/inventory/outfit.gd").colors() if player.loadout == Profile.loadout else {}
	refresh_cloth(colors)

func _set_layer(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		mi.layers = 1 if player.remote else UPPER_LAYER

func _draw() -> void:
	var j := joints
	_parts.torso.transform = Transform3D(j.torso, j.gear)
	_parts.head.transform = Transform3D(j.head_basis, j.head)
	if _collar:
		_collar.transform = Transform3D(j.torso,j.neck)
	if skin != null:
		skin.apply(j)
	var lo := player.loadout
	var back: ItemStack = lo.slots.get("backpack") if lo != null else null
	var body_armor: ItemStack = lo.slots.get("armor") if lo != null else null
	_pack.visible = back != null and not ItemModels.has_worn_gear(back.id)
	_armor.visible = body_armor != null and not _vest_built_in and not ItemModels.has_worn_gear(body_armor.id)
	_update_helmet(lo)
	if _helmet_id == "cloth_redline_wrap":
		var neck := (_turns[A.HEAD].inverse()*_turns[A.NECK]).get_rotation_quaternion()
		_helmet.get_child(0).set_instance_shader_parameter("neck_turn",Vector4(neck.x,neck.y,neck.z,neck.w))
	_update_gear(lo)
	if _kit_dirty and lo:
		_kit_dirty = false
		if _helmet and lo.slots.helmet:
			ItemModels.configure(_helmet.get_child(0),lo.slots.helmet,_finishes)
			_set_layer(_helmet)
		for k in ["armor","backpack"]:
			var node: Node3D = _gear.get(k,{}).get("node")
			if node:
				ItemModels.configure(node.get_child(-1),lo.slots[k],_finishes)
				_set_layer(node)
		if lo.slots.belt:
			if not _belt:
				_belt = ItemModels._product(lo.slots.belt.id)
				add_child(_belt)
			ItemModels.configure(_belt,lo.slots.belt,_finishes)
			_set_layer(_belt)
		elif _belt:
			_belt.queue_free()
			_belt = null
	if _belt:
		var waist: Basis = j.pelvis_basis * Basis(Vector3.UP,PI)
		_belt.transform = Transform3D(waist.scaled_local(Vector3(1.075,1.,1.105)),j.pelvis+waist*Vector3(0,.065,0))
	if _issue_mount and _issue_mount.get_child_count() > 0:
		# Span the entire spine. Following only the top vertebra rotates the
		# lower pouches into the abdomen when the player bends forward.
		var rest := anim.rest[A.NECK] - anim.hip_mid
		var chest: Basis = j.torso
		var axis: Vector3 = j.neck - j.pelvis
		var fit := Basis(Quaternion((chest * rest).normalized(), axis.normalized())) * chest
		_issue_mount.transform = Transform3D(fit, j.neck - fit * rest)
	var mount: Node3D = _gear.get("backpack", {}).get("node")
	if mount:
		mount.position = Vector3(_swing.x, spine * TORSO_GEAR_Y + _swing.y, 0)
	_pack.position = Vector3(_swing.x, _swing.y, 0)
	_update_weapon(j)
	if player.helix and (tissue or player.helix.any_active() or not player.survivor.adaptations.is_empty()):
		if not tissue:
			tissue = preload("res://scripts/helix/tissue.gd").new()
			add_child(tissue)
		tissue.pose(self)

## Rebuild only the slots whose item or harness configuration changed.
func _update_gear(lo: Loadout) -> void:
	var outer: ItemStack = lo.slots.outer if lo else null
	# The cloth shader compresses loft to 32 percent under webbing.
	var clearance := float(Cloth.LOFT.get(outer.id,.0)) * .32 if outer else .0
	for slot in ["armor", "rig", "backpack"]:
		var worn: ItemStack = lo.slots.get(slot) if lo != null else null
		var id: String = worn.id if worn != null else ""
		# Preserve the built-in vest exclusion for both generic armor items.
		if _vest_built_in and id in ["armor_soft","armor_plate"]:
			id = ""
		var layered := false
		if ItemModels.has_worn_gear(id):
			var under: ItemStack = lo.slots.rig if slot=="armor" else lo.slots.armor
			layered = under != null and ItemModels.has_worn_gear(under.id)
			if _vest_built_in and under != null and under.id in ["armor_soft","armor_plate"]:
				layered = false
			if slot=="backpack" and not layered and lo.slots.rig != null:
				layered = ItemModels.has_worn_gear(lo.slots.rig.id)
		var entry: Dictionary = _gear.get(slot, {})
		if String(entry.get("id", "")) == id and entry.get("layered", false) == layered and entry.get("clearance",.0) == clearance:
			continue
		_kit_dirty = true
		var old: Node3D = entry.get("node")
		if old != null:
			old.queue_free()
		var node: Node3D = null
		if ItemModels.has_worn_gear(id):
			node = ItemModels.worn_gear(id, layered, clearance)
			node.position = Vector3(0, spine * TORSO_GEAR_Y, 0)
			node.scale = Vector3.ONE * clampf(spine / TORSO_GEAR_SPINE, 0.9, 1.15)
			if _issue_mount == null:
				_issue_mount = Node3D.new()
				add_child(_issue_mount)
			_issue_mount.add_child(node)
			_set_layer(node)
		_gear[slot] = {"id": id, "node": node, "layered": layered, "clearance": clearance}

func _update_helmet(lo: Loadout) -> void:
	var worn: ItemStack = lo.slots.get("helmet") if lo != null else null
	if worn == null and lo != null and lo.slots.head != null and lo.slots.head.id in ["jcc_g2", "jcc_r4","cloth_beanie","cloth_sunhat","cloth_redline_cap","cloth_redline_wrap"]:
		worn = lo.slots.head
	var id: String = worn.id if worn != null else ""
	if id == _helmet_id:
		return
	_kit_dirty = true
	_helmet_id = id
	if _helmet != null:
		_helmet.queue_free()
		_helmet = null
	if id != "":
		_helmet = ItemModels.worn_helmet(id)
		_parts.head.add_child(_helmet)
		_set_layer(_helmet)

func _weapon_pose(j: Dictionary) -> Transform3D:
	var b: Basis = j.aim_basis * _weapon_frame
	return Transform3D(b, (j.grip as Vector3) - b * _grip_r)

func held_weapon_point(point: Vector3, fallback: Vector3) -> Vector3:
	# The authoritative player can fire on a headless host before any body has been drawn.
	if not is_processing() or not joints.has("grip"):
		update_pose(0.0, player.global_position)
	if joints.has("grip"):
		return global_transform * (_weapon_pose(joints) * point)
	return fallback

func _update_weapon(j: Dictionary) -> void:
	var w := player.weapons
	var current := w.grip_hands if w and parcel_pose<0 and not player.carrying_bulky() else null
	if current != _bound_hands:
		_bound_hands = current
		_moving_parts.clear()
		if _weapon != null:
			_weapon.hide()
			_weapon.queue_free()
			_weapon = null
		if current:
			_weapon = WeaponModels.build_stack(w.stack)
			if not player.remote:
				WeaponModels.align_held_meshes(_weapon, w.held_meshes)
			add_child(_weapon)
			if _weapon.has_node("Part_magnifier"):
				_moving_parts.append([w.model.get_node("Part_magnifier"), _weapon.get_node("Part_magnifier"), false])
			for key in current.profile.moving:
				var dest := _weapon.get_node_or_null(key) as Node3D
				if key == "ReloadSpare" and _weapon.has_node("Mag"):
					dest = _weapon.get_node("Mag").duplicate(0)
					dest.name = key
					_weapon.add_child(dest)
				if dest:
					# An independently animated round must travel with the
					# magazine when its camera path is shortened to the waist.
					_moving_parts.append([current.profile.moving[key], dest, key in ["Mag","ReloadSpare","Round"]])
			if w.stack.id == "launcher_rook" and _weapon.has_node("Mag") and w._handling:
				for sleeve in w._handling.mag.get_children():
					_weapon.get_node("Mag").add_child(sleeve.duplicate(0))
			_set_layer(_weapon)
	if _weapon == null or not j.has("grip"):
		if _weapon != null:
			_weapon.visible = false
		return
	_weapon.visible = true
	_weapon.transform = _weapon_pose(j)
	var lift := current.body_mag_lift()
	for pair in _moving_parts:
		var pose: Transform3D = pair[0].transform
		if pair[2]:
			pose.origin.y += lift
		pair[1].transform = pose
		pair[1].visible = pair[0].visible
