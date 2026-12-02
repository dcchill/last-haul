class_name DPMBody
extends Node3D
## Full-body player pose. It only reads DPMState and never moves the character.
## Joints are solved each frame with foot planting and two-bone IK. SurvivorModel draws them;
## the rigid segments remain as a fallback when its assets are missing.

## Parts hidden from the first-person camera but still visible in third person.
const UPPER_LAYER := 1 << 10
## The first-person copy of the shins and boots. The chase camera excludes it.
const FP_ONLY_LAYER := 1 << 11
const THIGH := 0.36
const SHIN := 0.28
const ANKLE := 0.11
const UPPER_ARM := 0.22
const FOREARM := 0.21
const SPINE := 0.77
## Where worn gear sits in torso space (origin at the pelvis, +Y up), and the spine
## length its models were authored against.
const TORSO_GEAR_Y := 0.5
const TORSO_GEAR_SPINE := 0.522
const NECK := 0.09
const HIP_W := 0.12
const SHOULDER_W := 0.2
## How quickly the hips sink and rise to keep the planted foot in reach.
const PELVIS_DROP_RATE := 16.0
## Standing hip height the crouch, vault and dive heights were authored against.
const DEFAULT_STAND := 0.76
## Where the foot pivots while rolling, measured from the point under the ankle.
const TOE_PIVOT := -0.14
const HEEL_PIVOT := 0.05
## How quickly the drawn facing follows the physics facing, which only changes once per tick.
const FACING_RATE := 35.0
## Slowest gait, in cycles per second. Creeping takes short steps instead of slow long ones.
const MIN_CADENCE := 0.8
## How near the centre line a foot may land.
const MIDLINE := 0.03
## How far below the body a foot still looks for ground.
const FOOT_DROP := 0.75

class Foot:
	var plant := Vector3.ZERO
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var normal := Vector3.UP
	var to_normal := Vector3.UP
	var swinging := false
	## Cleared by a step and set again when the gait leaves this foot's swing window.
	var armed := true
	## A gait step follows the cycle from this phase. Other steps run on `duration`.
	var phased := false
	var phase_start := 0.0
	## Foot pitch: positive lifts the heel (toe-off), negative lifts the toe (heel strike).
	var roll := 0.0
	var roll_from := 0.0
	## Where the toes point in the world. Held while planted, so a turning body does not spin the boot.
	var yaw := 0.0
	var yaw_from := 0.0
	var t := 0.0
	var duration := 0.25

var player: Player
var feet: Array[Foot] = [Foot.new(), Foot.new()]
## Solved joints in body space, readable by tests and tools.
var joints: Dictionary = {}
var has_meshes := false
## The chosen skinned survivor, or null when the generated segments are in use.
var skin: SurvivorModel
var _vest_built_in := false

# Proportions of the body being driven. SurvivorModel replaces them with its own.
var thigh := THIGH
var shin := SHIN
var ankle_h := ANKLE
var upper_arm := UPPER_ARM
var forearm := FOREARM
var spine := SPINE
var neck_len := NECK
var hip_w := HIP_W
var shoulder_w := SHOULDER_W
var shoulder_drop := 0.1

var _phase := 0.0
var _stand := DEFAULT_STAND
var _pelvis := DEFAULT_STAND
var _drop := 0.0
var _duty := 0.62
var _rate := 0.0
var _stance_len := 0.0
var _pitch := 0.04
var _plant_w := 1.0
var _tuck := 0.0
var _arm_up := 0.0
var _initialized := false
## Facing as drawn, and the pelvis turn relative to it.
var _yaw := 0.0
var _hip_yaw := 0.0
var _hip := Basis.IDENTITY
var _backpedal := false
## 1 stepping forward, -1 stepping backward. Arms and hips counter-swing with it.
var _gait_sign := 1.0
var _moving := false
## Keeps the pelvis level while the capsule hops onto a stair.
var _rise := 0.0
var _last_y := 0.0
## Smoothed climbing speed (m/s), up or down.
var _climb := 0.0
## Grounded as drawn. It ignores the brief drops between treads when walking down stairs.
var _ground := true
var _air := 0.0
## Height above the floor during such a drop.
var _gap := 0.0
var _ray := PhysicsRayQueryParameters3D.new()
var _parts: Dictionary = {}
var _pack: Node3D
var _armor: Node3D
var _helmet: Node3D
var _helmet_id := ""
## Worn gear models by slot: slot -> {id, node}.
var _gear: Dictionary = {}
var _weapon: Node3D
var _weapon_id := ""
var _grip_r := Vector3.ZERO
var _grip_l := Vector3.ZERO
var _weapon_axis := Vector3.FORWARD

func _ready() -> void:
	name = "Body"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ray.collision_mask = 1
	_ray.exclude = [player.get_rid()]
	if DisplayServer.get_name() != "headless":
		_build_meshes()
	else:
		set_process(false)

func _process(dt: float) -> void:
	if player == null or player.dead:
		return
	update_pose(dt, player.get_global_transform_interpolated().origin)

## Solves the whole pose for this frame around the given feet position.
func update_pose(dt: float, origin: Vector3) -> void:
	var s := player.dpm.state
	if not _initialized:
		_yaw = s.body_yaw
		_last_y = origin.y
	_yaw = wrapf(_yaw + wrapf(s.body_yaw - _yaw, -PI, PI) * (1.0 - exp(-FACING_RATE * dt)), -PI, PI)
	global_transform = Transform3D(Basis(Vector3.UP, _yaw), origin)
	if not _initialized:
		_initialized = true
		for i in 2:
			feet[i].plant = global_transform * _rest_foot(i)
			feet[i].yaw = _yaw
	_update_ground(s, dt)
	_update_posture(s, dt)
	_update_hips(s, dt)
	_update_rise(s, dt)
	_update_feet(s, dt)
	_solve(s, dt)
	if has_meshes:
		_apply_meshes(s)

# ------------------------------------------------------------------ posture

func _update_posture(s: DPMState, dt: float) -> void:
	var k := _stand / DEFAULT_STAND
	var run := clampf(s.horizontal_speed() / player.dpm.cfg.sprint_speed, 0.0, 1.0)
	# Faster movement sits slightly lower and leans into the direction of travel.
	var want_pelvis := _stand - 0.035 * run
	var ahead := clampf(-(global_transform.basis.inverse() * s.velocity).z / maxf(s.horizontal_speed(), 0.1), 0.0, 1.0)
	var want_pitch := 0.05 + 0.1 * run * ahead
	var plant := 1.0
	var tuck := 0.0
	var arm_up := 0.0
	match s.action:
		DPMState.Action.SLIDE:
			var belly := s.stance == DPMState.Stance.PRONE
			want_pelvis = 0.17 if belly else 0.25
			want_pitch = 1.42 if belly else -0.62
			plant = 0.0
		DPMState.Action.DIVE:
			want_pelvis = 0.46 * k
			want_pitch = 1.3
			plant = 0.0
			arm_up = 1.0
		DPMState.Action.VAULT, DPMState.Action.MANTLE:
			want_pelvis = 0.5 * k
			want_pitch = 0.72
			plant = 0.0
			tuck = 1.0
			arm_up = 0.6
		DPMState.Action.RECOVER, DPMState.Action.STAGGER:
			want_pelvis = 0.58 * k
			want_pitch = 0.55
		_:
			match s.stance:
				DPMState.Stance.PRONE:
					want_pelvis = 0.17
					want_pitch = 1.46
					plant = 0.0
				DPMState.Stance.CROUCH:
					want_pelvis = 0.46 * k
					want_pitch = 0.48
			if not _ground:
				want_pelvis = 0.72 * k
				want_pitch = 0.12
				plant = 0.0
				tuck = clampf(0.35 + s.velocity.y * 0.08, 0.0, 0.7)
	var cfg := player.dpm.cfg
	_pelvis = _follow(_pelvis, want_pelvis, cfg.body_posture_rate, dt)
	_pitch = _follow(_pitch, want_pitch + s.lean.y, cfg.body_posture_rate, dt)
	_tuck = _follow(_tuck, tuck, cfg.body_posture_rate, dt)
	_arm_up = _follow(_arm_up, arm_up, cfg.body_posture_rate, dt)
	var was := _plant_w
	_plant_w = _follow(_plant_w, plant, cfg.body_plant_rate, dt)
	# Coming back to the ground: each foot plants where it is now, then steps normally.
	if plant > 0.5 and was < 0.5 and _plant_w >= 0.5:
		for i in 2:
			feet[i].swinging = false
			feet[i].plant = _ground_at(global_transform * _rest_foot(i), feet[i])
			feet[i].yaw = _yaw + _hip_yaw

func _update_ground(s: DPMState, dt: float) -> void:
	_air = 0.0 if s.grounded else _air + dt
	_gap = 0.0
	if s.grounded:
		_ground = true
		return
	# Once the body is really in the air it stays there until it lands.
	if not _ground:
		return
	_ground = false
	if _air > 0.5 or s.action != DPMState.Action.NONE or s.velocity.y > 0.5 or not is_inside_tree():
		return
	_ray.from = global_position + Vector3.UP * 0.1
	_ray.to = global_position + Vector3.DOWN * FOOT_DROP
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if not hit.is_empty():
		_ground = true
		_gap = maxf(global_position.y - hit.position.y, 0.0)

## The pelvis and legs turn toward travel while the chest keeps facing the aim. Backward travel
## turns them the opposite way, so the legs backpedal.
func _update_hips(s: DPMState, dt: float) -> void:
	var cfg := player.dpm.cfg
	var want := 0.0
	if _ground and _plant_w > 0.5 and s.horizontal_speed() > 0.3:
		var v := global_transform.basis.inverse() * s.velocity
		var angle := atan2(-v.x, -v.z)
		# Two thresholds, so travel near sideways does not flip between them.
		if absf(angle) > deg_to_rad(112.0):
			_backpedal = true
		elif absf(angle) < deg_to_rad(98.0):
			_backpedal = false
		if _backpedal:
			angle = wrapf(angle + PI, -PI, PI)
		want = clampf(angle, -cfg.hip_turn_max, cfg.hip_turn_max) * smoothstep(0.3, 1.2, s.horizontal_speed())
	else:
		_backpedal = false
	_hip_yaw = _follow(_hip_yaw, want, cfg.hip_turn_rate, dt)
	_gait_sign = _follow(_gait_sign, -1.0 if _backpedal else 1.0, cfg.hip_turn_rate, dt)
	_hip = Basis(Vector3.UP, _hip_yaw)

## Absorbs sudden changes in floor height. The height a slope explains passes straight through.
func _update_rise(s: DPMState, dt: float) -> void:
	var y := global_position.y
	var hop := y - _last_y
	_last_y = y
	var climbing := clampf(hop / maxf(dt, 0.001), -4.0, 4.0) if _ground and absf(hop) < 0.6 else 0.0
	_climb = _follow(_climb, climbing, 6.0, dt)
	if _ground and _plant_w > 0.5 and absf(hop) < 0.6:
		var n := s.ground_normal
		var slope := 0.0
		if n.y > 0.5:
			slope = -(n.x * s.velocity.x + n.z * s.velocity.z) / n.y * dt
		# On a stair edge the normal tilts but the body moves level, so cap it at the real change.
		slope = clampf(slope, minf(hop, 0.0), maxf(hop, 0.0))
		_rise = clampf(_rise - (hop - slope), -0.3, 0.3)
	_rise = _follow(_rise, 0.0, 14.0, dt)

static func _follow(v: float, target: float, rate: float, dt: float) -> float:
	return lerpf(v, target, 1.0 - exp(-rate * dt))

# ------------------------------------------------------------------ foot placement

func _rest_foot(i: int) -> Vector3:
	return _hip * Vector3(-hip_w if i == 0 else hip_w, 0.0, 0.0)

## Step length, cadence and ground contact for the current speed. Steps lengthen with speed,
## and contact is limited to what the leg can reach, so fast gaits gain a flight phase.
func _update_gait(s: DPMState, cfg: DPMConfig, speed: float) -> void:
	var stride := clampf(cfg.stride_base + speed * cfg.stride_per_speed + speed * speed * cfg.stride_per_speed_sq,
		cfg.stride_base, cfg.stride_max)
	if s.stance == DPMState.Stance.CROUCH:
		stride *= 0.8
	# Stairs and steep ground take shorter, quicker steps.
	stride *= 1.0 - 0.35 * clampf((absf(_climb) - 0.3) / 1.5, 0.0, 1.0)
	# Sideways and backward steps are shorter than forward ones.
	var v := _hip.inverse() * (global_transform.basis.inverse() * s.velocity)
	var side := clampf(absf(v.x) / maxf(speed, 0.1), 0.0, 1.0)
	var back := clampf(v.z / maxf(speed, 0.1), 0.0, 1.0)
	stride *= (1.0 - 0.08 * side) * (1.0 - 0.08 * back)
	var leg_ratio := (thigh + shin) / (THIGH + SHIN)
	var reach := lerpf(cfg.stance_walk, cfg.stance_run, smoothstep(2.0, 3.4, speed)) * (1.0 - 0.12 * back)
	reach = lerpf(reach, cfg.stance_side, side) * leg_ratio
	_duty = clampf(reach / (2.0 * stride), 0.2, 0.62)
	_rate = speed / (2.0 * stride)
	if speed > 0.15:
		_rate = maxf(_rate, MIN_CADENCE)
	_stance_len = _duty * speed / maxf(_rate, 0.01)

static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()

func _update_feet(s: DPMState, dt: float) -> void:
	var cfg := player.dpm.cfg
	var speed := s.horizontal_speed()
	var inj: Dictionary = Profile.injuries
	var limp: Array[float] = [LimbInjuries.sev(inj, "leg_l"), LimbInjuries.sev(inj, "leg_r")]
	_update_gait(s, cfg, speed)
	var duty := _duty
	var cycle_rate := _rate
	var moving := speed > 0.15 and _ground
	var dir := Vector3(s.velocity.x, 0.0, s.velocity.z).normalized() if speed > 0.01 else Vector3.ZERO
	if moving and not _moving:
		_start_gait(dir)
	_moving = moving
	# A hurt leg bears weight for less of the cycle, so the gait visibly limps.
	var warp := 1.0 + 0.55 * limp[0 if fmod(_phase, 1.0) < 0.5 else 1]
	_phase = fmod(_phase + cycle_rate * warp * dt, 1.0)
	var limit := maxf(_stance_len * 0.5, 0.14) + cfg.foot_overdue_slack
	var legs_yaw := _yaw + _hip_yaw
	for i in 2:
		var f := feet[i]
		var foot_phase := fmod(_phase + i * 0.5, 1.0)
		var in_swing := foot_phase > duty
		if not in_swing:
			f.armed = true
		# A respawn or teleport leaves the foot out of reach: plant it under the body.
		var home := global_transform * _rest_foot(i)
		if _plant_w <= 0.5:
			# Off the ground the feet belong to the pose, so nothing is left behind to snap back to.
			f.swinging = false
			f.plant = global_transform * _posed_foot(i, s)
			f.yaw = legs_yaw
			continue
		if _flat(f.plant - home) > cfg.foot_max_stretch or absf(f.plant.y - home.y) > cfg.foot_max_stretch:
			f.swinging = false
			f.plant = _ground_at(home, f)
			f.normal = f.to_normal
			f.yaw = legs_yaw
			_moving = false
		if f.swinging:
			_swing(f, i, home, s, dt, moving, foot_phase, in_swing, limp[i], limit)
			continue
		f.yaw = legs_yaw + clampf(wrapf(f.yaw - legs_yaw, -PI, PI), -cfg.foot_yaw_limit, cfg.foot_yaw_limit)
		var other := feet[1 - i]
		var off := home - f.plant
		# Speeding up or turning can leave a planted foot behind before its turn comes.
		var overdue := _flat(off) > limit and (off.dot(dir) > -0.05 or _flat(off) > limit + 0.1)
		# So can a stair: the foot is still on a tread well below.
		overdue = overdue or (off.y > 0.26 and off.dot(dir) > 0.0)
		# Keep one foot down unless this one is far out of reach.
		overdue = overdue and (not other.swinging or other.t > 0.4 or _flat(off) > limit + 0.15)
		if moving and ((in_swing and f.armed and foot_phase < 0.92 and (duty < 0.5 or not other.swinging)) or overdue):
			# One step per gait cycle. A foot that lands early waits for its next window.
			f.armed = false
			f.phased = in_swing and foot_phase < 0.8
			f.phase_start = foot_phase
			var dur := clampf((1.0 - foot_phase if f.phased else 1.0 - duty) / maxf(cycle_rate, 0.5), 0.12, 0.45)
			if not f.phased:
				dur = minf(dur, 0.24)
			_begin_step(f, _landing(i, home, s, dur), dur)
		elif not moving:
			var turned := absf(wrapf(f.yaw - legs_yaw, -PI, PI)) > cfg.foot_yaw_limit * 0.7
			var far := _flat(off) > cfg.foot_reset_distance
			if (far or turned) and (not other.swinging or _flat(off) > limit + 0.2):
				_begin_step(f, _landing(i, home, s, 0.0), 0.22)
				f.phased = false

## Lifts whichever foot trails most as movement begins. From a square stance that is the foot
## on the side being moved toward.
func _start_gait(dir: Vector3) -> void:
	var score := [0.0, 0.0]
	for i in 2:
		var rest := global_transform.basis * _rest_foot(i)
		score[i] = (global_position + rest - feet[i].plant).dot(dir) + rest.dot(dir) * 0.4
		feet[i].armed = true
	var first := 0 if score[0] > score[1] else 1
	_phase = fposmod(_duty + 0.01 - first * 0.5, 1.0)

## Where a foot that lands in `left` seconds should touch down: ahead of the hip by half the
## distance the body covers during stance, on its own side of the centre line.
func _landing(i: int, home: Vector3, s: DPMState, left: float) -> Vector3:
	var hips := global_transform.basis * _hip
	var lead := hips.inverse() * (s.velocity * (0.5 * _duty / maxf(_rate, 0.5)))
	var side := -1.0 if i == 0 else 1.0
	lead.x = side * maxf(side * lead.x + hip_w, MIDLINE) - side * hip_w
	lead.y = 0.0
	var travel := Vector3(s.velocity.x, 0.0, s.velocity.z) * left
	return _before_wall(home, home + travel + hips * lead)

func _swing(f: Foot, i: int, home: Vector3, s: DPMState, dt: float, moving: bool, foot_phase: float,
		in_swing: bool, limp: float, limit: float) -> void:
	# Gait steps stay locked to the cycle, so ground contact lasts exactly its share.
	var left := (1.0 - f.t) * f.duration
	if f.phased and moving:
		var progress := (foot_phase - f.phase_start) / maxf(1.0 - f.phase_start, 0.01)
		f.t = maxf(f.t, clampf(progress, 0.0, 1.0)) if in_swing else 1.0
		left = (1.0 - foot_phase) / maxf(_rate, 0.5) if in_swing else 0.0
	else:
		f.t = minf(f.t + dt / f.duration, 1.0)
	# The landing spot keeps up with the body, so speeding up, turning and stopping mid-step work.
	if f.t < 0.9:
		var want := _landing(i, home, s, minf(left, 0.45))
		var k := 1.0 - exp(-30.0 * dt)
		var xz := f.to.lerp(want, k)
		var ground := _ground_at(Vector3(xz.x, 0.0, xz.z), f)
		f.to = Vector3(ground.x, lerpf(f.to.y, ground.y, k), ground.z)
	# Mostly even travel. A strong ease would carry the foot far past the hip mid-swing.
	var e := lerpf(f.t, f.t * f.t * (3.0 - 2.0 * f.t), 0.35)
	# The foot peaks early in the swing, then travels low into the next contact.
	var lift := sin(pow(f.t, 0.72) * PI) * (player.dpm.cfg.foot_lift + s.horizontal_speed() * 0.02) * (1.0 - limp * 0.6)
	# Clear a tread edge on the way up, and come down only once past it.
	var climb := f.to.y - f.from.y
	lift *= 1.0 - 0.5 * clampf(climb / 0.3, 0.0, 1.0)
	lift += sin(f.t * PI) * clampf(absf(climb), 0.0, 0.25) * 0.3
	var ey := smoothstep(0.0, 0.8, f.t) if climb > 0.0 else smoothstep(0.4, 1.0, f.t)
	var at := f.from.lerp(f.to, e)
	# Never trail or lead further than the leg could follow.
	var off := at - home
	var far := _flat(off)
	if far > limit + 0.06:
		at.x = home.x + off.x / far * (limit + 0.06)
		at.z = home.z + off.z / far * (limit + 0.06)
	at.y = lerpf(f.from.y, f.to.y, ey) + lift
	f.plant = at
	f.normal = f.normal.lerp(f.to_normal, e).normalized()
	f.yaw = lerp_angle(f.yaw_from, _yaw + _hip_yaw, smoothstep(0.0, 0.8, f.t))
	if f.t >= 1.0:
		f.swinging = false
		f.plant = _ground_at(f.plant, f)
		f.normal = f.to_normal

func _begin_step(f: Foot, target: Vector3, dur: float) -> void:
	f.from = f.plant
	f.to = _ground_at(target, f)
	f.t = 0.0
	f.duration = dur
	f.roll_from = f.roll
	f.yaw_from = f.yaw
	f.swinging = true

## Pulls a landing spot back in front of a wall between it and the hip.
func _before_wall(home: Vector3, target: Vector3) -> Vector3:
	var way := Vector3(target.x - home.x, 0.0, target.z - home.z)
	if not is_inside_tree() or way.length_squared() < 0.0025:
		return target
	var dir := way.normalized()
	_ray.from = Vector3(home.x, global_position.y + player.dpm.cfg.step_height + 0.06, home.z)
	_ray.to = _ray.from + way + dir * 0.12
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit.is_empty() or hit.normal.y > 0.5:
		return target
	var room := maxf((hit.position - _ray.from).dot(dir) - 0.12, 0.0)
	return home + dir * minf(room, way.length())

## The real ground under a point. Keeps the body's height if nothing is in reach.
func _ground_at(p: Vector3, f: Foot) -> Vector3:
	var o := global_position
	if not is_inside_tree():
		return p
	# As high as a step, plus what a steep slope can gain over that distance. No table tops.
	var up := player.dpm.cfg.step_height + 0.06 + Vector2(p.x - o.x, p.z - o.z).length() * 0.6
	_ray.from = Vector3(p.x, o.y + minf(up, 0.75), p.z)
	_ray.to = Vector3(p.x, o.y - FOOT_DROP, p.z)
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit.is_empty():
		f.to_normal = Vector3.UP
		return Vector3(p.x, o.y, p.z)
	f.to_normal = hit.normal if hit.normal.y > 0.5 else Vector3.UP
	return hit.position

## Heel strike ahead of the hip, flat at mid-stance, heel rising behind it. Only forward travel
## rolls the foot. Strafing and walking backward stay flat.
func _update_roll(f: Foot, foot: Vector3, over: float, s: DPMState, dt: float) -> float:
	foot = _hip.inverse() * foot
	var v := _hip.inverse() * (global_transform.basis.inverse() * s.velocity)
	var forward := clampf(-v.z / 1.2, 0.0, 1.0)
	var run := clampf((0.5 - _duty) / 0.2, 0.0, 1.0)
	var strike := lerpf(0.32, 0.06, run) * forward
	if f.swinging:
		f.roll = lerpf(f.roll_from, -strike, smoothstep(0.4, 0.95, f.t))
	else:
		var half := maxf(_stance_len * 0.5, 0.12)
		var want := 0.0
		if foot.z > 0.0:
			want = 0.75 * forward * smoothstep(0.06, half + 0.04, foot.z)
		else:
			want = -strike * smoothstep(0.08, half, -foot.z)
		# A leg at full length peels its heel off instead of dragging the hips down.
		want = maxf(want, clampf(over * 5.0, 0.0, 0.8)) if foot.z > -0.02 else want
		f.roll = _follow(f.roll, want, 28.0, dt)
	return f.roll * _plant_w

## The ankle for a foot at `foot`, rolled about its toe or heel so that point stays down.
func _rolled_ankle(foot: Vector3, roll: float, yaw: float) -> Vector3:
	if absf(roll) < 0.001:
		return foot + Vector3.UP * ankle_h
	var pivot := TOE_PIVOT if roll > 0.0 else HEEL_PIVOT
	return foot + Basis(Vector3.UP, yaw) * (Vector3(0, 0, pivot) + Basis(Vector3.RIGHT, -roll) * Vector3(0, ankle_h, -pivot))

## Foot yaw in body space. Posed feet point straight ahead.
func _foot_yaw(i: int) -> float:
	return wrapf(feet[i].yaw - _yaw, -PI, PI) * _plant_w

## How far past full leg length this foot is, as a share of the leg.
func _overreach(i: int, foot: Vector3) -> float:
	var hip := _rest_foot(i) + Vector3.UP * (_pelvis + _rise - _drop)
	return hip.distance_to(foot + Vector3.UP * ankle_h) / (thigh + shin) - 1.0

# ------------------------------------------------------------------ solving

func _posed_foot(i: int, s: DPMState) -> Vector3:
	var side := -1.0 if i == 0 else 1.0
	var lead := -1.0 if i == 1 else 0.0
	var leg := thigh + shin + 0.02
	if s.action == DPMState.Action.SLIDE and s.stance != DPMState.Stance.PRONE:
		return Vector3(side * 0.13, 0.09, -0.5 if i == 1 else -0.08)
	if s.stance == DPMState.Stance.PRONE or s.action == DPMState.Action.DIVE:
		var crawl := sin(_phase * TAU + i * PI) * 0.1 * clampf(s.horizontal_speed(), 0.0, 1.0)
		return Vector3(side * 0.16, _pelvis - 0.08, leg + crawl)
	var hang := Vector3(side * hip_w, _pelvis - leg + _tuck * leg * 0.5, 0.04 + lead * _tuck * 0.2)
	return hang

## The highest the pelvis can sit with this planted ankle still in reach.
func _leg_reach(ankle: Vector3, i: int) -> float:
	if feet[i].swinging:
		return INF
	var leg := thigh + shin - 0.006
	var dx := _flat(ankle - _rest_foot(i))
	return ankle.y + sqrt(maxf(leg * leg - dx * dx, 0.04))

## Knees point between the hips and the toes.
func _knee_yaw(i: int) -> float:
	return lerpf(_hip_yaw, _foot_yaw(i), 0.5)

func _armed() -> bool:
	return player.weapons != null and player.weapons.stack != null and not player.carrying_bulky()

func _solve(s: DPMState, dt: float) -> void:
	var inv := global_transform.affine_inverse()
	var foot_l: Vector3 = inv * feet[0].plant
	var foot_r: Vector3 = inv * feet[1].plant
	foot_l = _posed_foot(0, s).lerp(foot_l, _plant_w)
	foot_r = _posed_foot(1, s).lerp(foot_r, _plant_w)
	var roll_l := _update_roll(feet[0], foot_l, _overreach(0, foot_l), s, dt)
	var roll_r := _update_roll(feet[1], foot_r, _overreach(1, foot_r), s, dt)
	var ankle_target_l := _rolled_ankle(foot_l, roll_l, _foot_yaw(0))
	var ankle_target_r := _rolled_ankle(foot_r, roll_r, _foot_yaw(1))
	# Drop the pelvis so the planted feet stay reachable on uneven ground and at full stride.
	var reach_h := minf(_leg_reach(ankle_target_l, 0), _leg_reach(ankle_target_r, 1))
	var sink := clampf(_pelvis + _rise - reach_h, 0.0, player.dpm.cfg.pelvis_drop_max + minf(_gap, 0.3))
	_drop = _follow(_drop, sink, PELVIS_DROP_RATE, dt)
	# Gait motion: the hips shift over the stance foot, drop on the swing side and turn with
	# the leading leg, while the shoulders turn against them. Walking rises at mid-stance and
	# running sinks there.
	var gait := clampf(s.horizontal_speed() / 1.4, 0.0, 1.0) * _plant_w
	var run := clampf((0.5 - _duty) / 0.2, 0.0, 1.0)
	var phi := _phase * TAU
	var over_left := cos(phi - _duty * PI)
	var bob := cos(2.0 * (phi - _duty * PI)) * lerpf(0.016, -0.022, run) * gait
	var pelvis_y := _pelvis + (_rise - _drop) * _plant_w + bob
	var side_shift := -over_left * lerpf(0.028, 0.012, run) * gait
	var pelvis := Vector3(s.com.x * 0.3 - s.lean.x * 0.25, pelvis_y, s.com.z * 0.3) + _hip * Vector3(side_shift, 0, 0)
	# Prone and diving lay the body along its length.
	var prone_k := clampf((_pitch - 0.9) / 0.5, 0.0, 1.0)
	var twist := clampf(wrapf(s.camera_yaw - _yaw, -PI, PI), -1.0, 1.0)
	var hip_turn := -cos(phi) * lerpf(0.1, 0.16, run) * gait * _gait_sign
	var shoulder_turn := cos(phi) * (0.06 if _armed() else 0.14) * gait * _gait_sign
	var steady := Basis(Vector3.UP, twist * 0.6) * Basis(Vector3.RIGHT, -_pitch) * Basis(Vector3.BACK, -s.lean.x)
	var torso := Basis(Vector3.UP, twist * 0.6 + shoulder_turn) * Basis(Vector3.RIGHT, -_pitch) \
		* Basis(Vector3.BACK, -s.lean.x + over_left * 0.025 * gait)
	var pelvis_b := Basis(Vector3.UP, twist * 0.15) * Basis(Vector3.RIGHT, -_pitch * 0.5) * _hip * Basis(Vector3.UP, hip_turn) \
		* Basis(Vector3.BACK, -over_left * 0.05 * gait)
	var neck: Vector3 = pelvis + torso * Vector3(0, spine, 0)
	var head_b := Basis(Vector3.UP, twist) * Basis(Vector3.RIGHT, clampf(s.camera_pitch - _pitch * (1.0 - prone_k) * 0.0, -1.1, 0.9))
	if prone_k > 0.0:
		head_b = head_b.slerp(Basis(Vector3.UP, twist) * Basis(Vector3.RIGHT, clampf(s.camera_pitch, -0.2, 0.8)), prone_k)
	var head: Vector3 = neck + (torso * Vector3(0, neck_len, 0)).lerp(Vector3(0, 0.05, -0.1), prone_k)
	var hip_l := pelvis - pelvis_b.x * hip_w
	var hip_r := pelvis + pelvis_b.x * hip_w
	var pole := Vector3.FORWARD.lerp(Vector3.DOWN, prone_k).normalized()
	var ankle_l := DPMIK.reach_point(hip_l, ankle_target_l, thigh, shin)
	var ankle_r := DPMIK.reach_point(hip_r, ankle_target_r, thigh, shin)
	joints.pelvis = pelvis
	joints.pelvis_basis = pelvis_b
	joints.neck = neck
	joints.head = head
	joints.hip_l = hip_l
	joints.hip_r = hip_r
	joints.knee_l = DPMIK.solve(hip_l, ankle_l, thigh, shin, Basis(Vector3.UP, _knee_yaw(0)) * (pole + Vector3(-0.15, 0, 0)))
	joints.knee_r = DPMIK.solve(hip_r, ankle_r, thigh, shin, Basis(Vector3.UP, _knee_yaw(1)) * (pole + Vector3(0.15, 0, 0)))
	joints.ankle_l = ankle_l
	joints.ankle_r = ankle_r
	joints.foot_roll_l = roll_l
	joints.foot_roll_r = roll_r
	joints.torso = torso
	joints.head_basis = head_b
	_solve_arms(s, torso, steady, neck, twist)

func _solve_arms(s: DPMState, torso: Basis, steady: Basis, neck: Vector3, _twist: float) -> void:
	var sh_l: Vector3 = neck + torso * Vector3(-shoulder_w, -shoulder_drop, 0)
	var sh_r: Vector3 = neck + torso * Vector3(shoulder_w, -shoulder_drop, 0)
	var aim_b := Basis(Vector3.UP, wrapf(s.camera_yaw - _yaw, -PI, PI)) * Basis(Vector3.RIGHT, clampf(s.camera_pitch, -1.2, 1.2))
	var aim: Vector3 = aim_b * Vector3.FORWARD
	var has_gun := _armed()
	var arm := upper_arm + forearm
	var speed := s.horizontal_speed()
	var run := clampf(speed / player.dpm.cfg.sprint_speed, 0.0, 1.0)
	# Each arm swings with the opposite leg, and bends more at speed.
	var swing := cos(_phase * TAU) * _gait_sign * clampf(speed * 0.075, 0.0, 0.3) * (arm / (UPPER_ARM + FOREARM))
	var hang := -arm * lerpf(0.96, 0.72, run)
	var hand_l: Vector3 = sh_l + torso * Vector3(-0.03, hang, swing - 0.05)
	var hand_r: Vector3 = sh_r + torso * Vector3(0.03, hang, -swing - 0.05)
	if player.carrying_bulky():
		hand_l = neck + torso * Vector3(-0.2, -0.4, -0.28)
		hand_r = neck + torso * Vector3(0.2, -0.4, -0.28)
	elif has_gun:
		# The weapon follows the steady chest, so it does not twist with every step.
		var droop := LimbInjuries.shoulder_droop(Profile.injuries)
		var mount: Vector3 = neck + steady * Vector3(shoulder_w, -shoulder_drop, 0)
		var grip: Vector3 = mount + aim * 0.2 + aim_b * Vector3(-0.1, -0.1 - droop * 0.07, 0)
		hand_r = grip
		hand_l = grip + aim * 0.15 + aim_b * Vector3(-0.03, 0.01, 0)
		joints.grip = grip
		joints.aim_basis = aim_b
	# Reach ahead for a dive or a ledge.
	if _arm_up > 0.0:
		var reach_l: Vector3 = sh_l + aim_b * Vector3(-0.04, 0.05, -arm * 0.97)
		var reach_r: Vector3 = sh_r + aim_b * Vector3(0.04, 0.05, -arm * 0.97)
		hand_l = hand_l.lerp(reach_l, _arm_up)
		if not has_gun:
			hand_r = hand_r.lerp(reach_r, _arm_up)
	# A crippled arm hangs instead of supporting the weapon.
	var inj: Dictionary = Profile.injuries
	if LimbInjuries.sev(inj, "arm_l") >= LimbInjuries.CRIPPLED:
		hand_l = sh_l + torso * Vector3(-0.04, -arm * 0.97, 0.02)
	var wrist_l := DPMIK.reach_point(sh_l, hand_l, upper_arm, forearm)
	var wrist_r := DPMIK.reach_point(sh_r, hand_r, upper_arm, forearm)
	var elbow_pole := torso * Vector3(0, -0.6, 0.8)
	joints.shoulder_l = sh_l
	joints.shoulder_r = sh_r
	joints.elbow_l = DPMIK.solve(sh_l, wrist_l, upper_arm, forearm, elbow_pole + torso * Vector3(-0.5, 0, 0))
	joints.elbow_r = DPMIK.solve(sh_r, wrist_r, upper_arm, forearm, elbow_pole + torso * Vector3(0.5, 0, 0))
	joints.wrist_l = wrist_l
	joints.wrist_r = wrist_r
	if not has_gun:
		joints.erase("grip")

# ------------------------------------------------------------------ meshes

func _build_meshes() -> void:
	has_meshes = true
	var trousers := "fabric_grey"
	var jacket := "fabric_olive"
	_part("pelvis", true, func(m: MeshKit):
		m.sphere(trousers, Vector3(0, 0.02, 0), Vector3(0.17, 0.12, 0.12), 2)
		m.box("leather", Vector3(0, 0.1, 0), Vector3(0.31, 0.04, 0.2), 0.012))
	_part("torso", true, func(m: MeshKit):
		m.tube(jacket, Vector3(0, 0.06, 0), Vector3(0, 0.47, 0), 0.145, 0.175, 10)
		m.tube(jacket, Vector3(0, 0.47, 0), Vector3(0, 0.72, 0), 0.175, 0.1, 10)
		m.sphere(jacket, Vector3(-0.15, 0.66, 0), Vector3(0.075, 0.07, 0.075), 1)
		m.sphere(jacket, Vector3(0.15, 0.66, 0), Vector3(0.075, 0.07, 0.075), 1)
		m.box("polymer", Vector3(0, 0.44, -0.17), Vector3(0.012, 0.46, 0.012)))
	_part("head", true, func(m: MeshKit):
		m.tube("skin_pale", Vector3(0, -0.1, 0), Vector3(0, 0.02, 0), 0.05, 0.05, 8)
		m.sphere("skin_pale", Vector3(0, 0.09, -0.01), Vector3(0.09, 0.115, 0.105), 2)
		m.sphere("fabric_grey", Vector3(0, 0.135, 0.01), Vector3(0.096, 0.085, 0.105), 2)
		m.box("skin_dark", Vector3(0, 0.1, -0.103), Vector3(0.1, 0.014, 0.012)))
	for side in ["l", "r"]:
		# Thighs sit right under the eye, so first person shows the legs from the knee down.
		_limb("thigh_" + side, true, trousers, THIGH, 0.082, 0.06)
		_limb("shin_" + side, false, trousers, SHIN, 0.058, 0.045)
		_part("foot_" + side, false, func(m: MeshKit):
			m.box("leather", Vector3(0, 0.045, -0.055), Vector3(0.1, 0.09, 0.26), 0.025)
			m.box("rubber", Vector3(0, 0.01, -0.055), Vector3(0.105, 0.022, 0.27), 0.006)
			m.tube("leather", Vector3(0, 0.05, 0.02), Vector3(0, 0.15, 0.02), 0.052, 0.05, 8))
		_limb("upper_arm_" + side, true, jacket, UPPER_ARM, 0.056, 0.046)
		_limb("forearm_" + side, true, "fabric_tan" if side == "l" else jacket, FOREARM, 0.044, 0.036)
		_part("hand_" + side, true, func(m: MeshKit):
			m.box("rubber", Vector3(0, -0.05, 0), Vector3(0.05, 0.1, 0.085), 0.015))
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
	_apply_look()

## Swaps the generated segments for the chosen survivor. They stay as the fallback if its
## assets are missing. The torso node remains because the backpack and armor hang from it.
func _apply_look() -> void:
	skin = SurvivorModel.create(Profile.look)
	if skin == null:
		return
	add_child(skin)
	skin.set_view_layers(UPPER_LAYER)
	_fit(skin.proportions())
	for id in _parts:
		(_parts[id] as MeshInstance3D).mesh = null
	_vest_built_in = bool(SurvivorLook.entry(SurvivorLook.OUTFITS, skin.look.outfit).get("vest", false))

## Adopts the skinned model's bone lengths, so its legs straighten fully when standing.
func _fit(p: Dictionary) -> void:
	thigh = p.thigh
	shin = p.shin
	ankle_h = p.ankle
	upper_arm = p.upper_arm
	forearm = p.forearm
	spine = p.spine
	neck_len = p.neck
	hip_w = p.hip_w
	shoulder_w = p.shoulder_w
	shoulder_drop = p.shoulder_drop
	_stand = ankle_h + (thigh + shin) * 0.99 + 0.02
	_pelvis = _stand
	_initialized = false

func _limb(id: String, upper: bool, mat: String, length: float, r0: float, r1: float) -> void:
	_part(id, upper, func(m: MeshKit):
		m.tube(mat, Vector3.ZERO, Vector3(0, -length, 0), r0, r1, 8)
		m.sphere(mat, Vector3.ZERO, Vector3.ONE * r0, 1)
		m.sphere(mat, Vector3(0, -length, 0), Vector3.ONE * r1, 1))

func _part(id: String, upper: bool, build: Callable) -> void:
	var m := MeshKit.new()
	build.call(m)
	var mi := m.build_instance()
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mi)
	if upper:
		mi.layers = UPPER_LAYER
	_parts[id] = mi

func _set_layer(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		mi.layers = UPPER_LAYER

## Points a segment built along -Y from a to b.
func _bone(id: String, a: Vector3, b: Vector3, pole: Vector3) -> void:
	var y := a - b
	if y.length_squared() < 0.000001:
		return
	y = y.normalized()
	var z := pole - y * pole.dot(y)
	if z.length_squared() < 0.0001:
		z = y.cross(Vector3.RIGHT)
	z = z.normalized()
	_parts[id].transform = Transform3D(Basis(y.cross(z), y, z), a)

func _apply_meshes(s: DPMState) -> void:
	var j := joints
	var torso: Basis = j.torso
	_parts.pelvis.transform = Transform3D(j.pelvis_basis, j.pelvis)
	_parts.torso.transform = Transform3D(torso, j.pelvis)
	_parts.head.transform = Transform3D(j.head_basis, j.head)
	for side in ["l", "r"]:
		var foot := feet[0 if side == "l" else 1]
		_bone("thigh_" + side, j["hip_" + side], j["knee_" + side], Vector3.BACK)
		_bone("shin_" + side, j["knee_" + side], j["ankle_" + side], Vector3.BACK)
		_bone("upper_arm_" + side, j["shoulder_" + side], j["elbow_" + side], torso * Vector3.BACK)
		_bone("forearm_" + side, j["elbow_" + side], j["wrist_" + side], torso * Vector3.BACK)
		var wrist: Vector3 = j["wrist_" + side]
		var fore: Vector3 = (wrist - (j["elbow_" + side] as Vector3)).normalized()
		_bone("hand_" + side, wrist, wrist + fore * 0.1, torso * Vector3.BACK)
		var ankle: Vector3 = j["ankle_" + side]
		var up: Vector3 = (global_transform.basis.inverse() * foot.normal).lerp(Vector3.UP, 1.0 - _plant_w).normalized()
		if _plant_w < 0.5:
			up = up.lerp(torso * Vector3.UP, 0.7).normalized()
		var heel := Basis(Vector3.UP, _foot_yaw(0 if side == "l" else 1)) * Vector3.BACK
		var back := (heel - up * heel.dot(up)).normalized()
		var foot_b := Basis(up.cross(back), up, back) * Basis(Vector3.RIGHT, -float(j["foot_roll_" + side]))
		_parts["foot_" + side].transform = Transform3D(foot_b, ankle - foot_b.y * ankle_h)
		j["foot_basis_" + side] = foot_b
	if skin != null:
		skin.apply(j)
	var lo := player.loadout
	var back: ItemStack = lo.slots.get("backpack") if lo != null else null
	var body_armor: ItemStack = lo.slots.get("armor") if lo != null else null
	_pack.visible = back != null and not ItemModels.has_worn_gear(back.id)
	_armor.visible = body_armor != null and not _vest_built_in and not ItemModels.has_worn_gear(body_armor.id)
	_update_helmet(lo)
	_update_gear(lo)
	_update_weapon(j)

## Shows the real worn model for the armor, rig and backpack slots, or nothing for a
## slot whose item has no gear model (a plain rig, say).
func _update_gear(lo: Loadout) -> void:
	for slot in ["armor", "rig", "backpack"]:
		var worn: ItemStack = lo.slots.get(slot) if lo != null else null
		var id: String = worn.id if worn != null else ""
		var entry: Dictionary = _gear.get(slot, {})
		if String(entry.get("id", "")) == id:
			continue
		var old: Node3D = entry.get("node")
		if old != null:
			old.queue_free()
		var node: Node3D = null
		if ItemModels.has_worn_gear(id):
			node = ItemModels.worn_gear(id)
			node.position = Vector3(0, spine * TORSO_GEAR_Y, 0)
			node.scale = Vector3.ONE * clampf(spine / TORSO_GEAR_SPINE, 0.9, 1.15)
			_parts.torso.add_child(node)
			_set_layer(node)
		_gear[slot] = {"id": id, "node": node}

func _update_helmet(lo: Loadout) -> void:
	var worn: ItemStack = lo.slots.get("helmet") if lo != null else null
	var id: String = worn.id if worn != null else ""
	if id == _helmet_id:
		return
	_helmet_id = id
	if _helmet != null:
		_helmet.queue_free()
		_helmet = null
	if id != "":
		_helmet = ItemModels.worn_helmet(id)
		_parts.head.add_child(_helmet)
		_set_layer(_helmet)

func _update_weapon(j: Dictionary) -> void:
	var w := player.weapons
	var id: String = WeaponParts.signature(w.stack) if w != null and w.stack != null and not player.carrying_bulky() else ""
	if id != _weapon_id:
		_weapon_id = id
		if _weapon != null:
			_weapon.queue_free()
			_weapon = null
		if id != "":
			_weapon = WeaponModels.build_stack(w.stack)
			add_child(_weapon)
			_set_layer(_weapon)
			var gr := _weapon.get_node_or_null("GripR") as Node3D
			var mz := _weapon.get_node_or_null("Muzzle") as Node3D
			_grip_r = gr.position if gr != null else Vector3.ZERO
			var muzzle := mz.position if mz != null else _grip_r + Vector3.FORWARD
			_weapon_axis = (muzzle - _grip_r).normalized()
	if _weapon == null or not j.has("grip"):
		if _weapon != null:
			_weapon.visible = false
		return
	_weapon.visible = true
	var aim: Basis = j.aim_basis
	var model_frame := Basis.looking_at(_weapon_axis, Vector3.UP if absf(_weapon_axis.y) < 0.9 else Vector3.BACK)
	var b := aim * model_frame.inverse()
	_weapon.transform = Transform3D(b, (j.grip as Vector3) - b * _grip_r)
