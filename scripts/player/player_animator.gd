class_name PlayerAnimator
extends Node3D
## Plays the survivor's animation clips and reports one blended pose per frame.
##
## The clips run on their own hidden copy of the skeleton, so the pose is the same with or without
## a drawn body. Step clips run at the pace the body is really moving, so the feet do not skate.
##
## Poses are in body space: -Z forward, the left side at -X, the floor at y = 0.

const CLIPS := "res://assets/survivor/anim/survivor_clips.glb"
## Speed and stride of each step clip, written with the clips by tools/survivor/anim/build_clips.py.
const TABLE := "res://data/player_clips.json"
const BONES := ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head",
	"LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand",
	"RightShoulder", "RightArm", "RightForeArm", "RightHand",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase",
	"RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]
enum { HIPS, SPINE, SPINE1, SPINE2, NECK, HEAD, CLAV_L, ARM_L, FORE_L, HAND_L, CLAV_R, ARM_R, FORE_R, HAND_R,
	THIGH_L, SHIN_L, FOOT_L, TOE_L, THIGH_R, SHIN_R, FOOT_R, TOE_R }
const PARENT := [-1, HIPS, SPINE, SPINE1, SPINE2, NECK, SPINE2, CLAV_L, ARM_L, FORE_L, SPINE2, CLAV_R, ARM_R, FORE_R,
	HIPS, THIGH_L, SHIN_L, FOOT_L, HIPS, THIGH_R, SHIN_R, FOOT_R]
## A stagger only moves these. The legs keep stepping under it.
const UPPER := ["Spine", "Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand",
	"RightShoulder", "RightArm", "RightForeArm", "RightHand"]
## The step clips of each stance, placed at the velocity they were made for (right, forward).
const STAND := {"stand_walk": Vector2(0, 0.95), "stand_brisk": Vector2(0, 2.0), "stand_run": Vector2(0, 3.4),
	"stand_sprint": Vector2(0, 5.6), "stand_back_walk": Vector2(0, -0.85), "stand_back_run": Vector2(0, -2.9),
	"stand_left_walk": Vector2(-0.65, 0), "stand_right_walk": Vector2(0.65, 0),
	"stand_left_run": Vector2(-1.7, 0), "stand_right_run": Vector2(1.7, 0)}
const CROUCH := {"crouch_fwd": Vector2(0, 1.7), "crouch_back": Vector2(0, -1.45),
	"crouch_left": Vector2(-1.5, 0), "crouch_right": Vector2(1.5, 0)}
const LIMP := {"limp_%s_walk": Vector2(0, 0.95), "limp_%s_run": Vector2(0, 1.9)}
const IDLES := ["stand_idle", "crouch_idle", "prone_idle"]
## How much of the step clips' side-to-side roll and twist each trunk bone keeps. The recordings are
## of a hurried, unloaded actor; a carrier holding a weapon keeps the chest and head quiet. The hips
## are left as recorded, because the legs hang from them and the feet would slide.
const STEADY := {SPINE: 0.55, SPINE1: 0.4, SPINE2: 0.3, NECK: 0.3, HEAD: 0.3}
## Share of the hips' side-to-side shift that the chest leans back against.
const SWAY_HOLD := 0.6

## The step cycle, 0 to 1 over two steps. The left foot lands at 0 and the right at 0.5.
var phase := 0.0
## What to play, set by PlayerBody before each `sample`. Velocity is (right, forward) of the legs.
var velocity := Vector2.ZERO
var moving := 0.0
var crouch := 0.0
var prone := 0.0
var limp := Vector2.ZERO
var breath := 1.0
## A whole-body clip that replaces the steps, its time, and how much of it shows.
var action := ""
var action_time := 0.0
var action_weight := 1.0
## Progress through a stagger, or -1.
var stagger := -1.0

## The pose: how far each bone has turned from rest, and the middle of the hip joints.
var turn: Array[Quaternion] = []
var hip := Vector3.ZERO
## How far the hips are above the middle of their rise and fall while stepping.
var bob := 0.0

## Bone positions at rest, in body space.
var rest: PackedVector3Array = []
var hip_mid := Vector3.ZERO

var tree := AnimationTree.new()
var _graph := AnimationNodeBlendTree.new()
var _act := AnimationNodeAnimation.new()
var _skel: Skeleton3D
var _player: AnimationPlayer
var _bone: PackedInt32Array = []
var _rest_inv: Array[Quaternion] = []
var _idle_t := 0.0
var _vel := Vector2.ZERO
var _length := {}
var _gait_nodes: Array[AnimationNodeAnimation] = []
var _travel := false
static var _table: Dictionary = {}
# The pose at the last switch of clip, fading out over `_fade` seconds.
var _fade := 0.2
var _fade_t := 1.0
var _turn_off: Array[Quaternion] = []
var _hip_off := Vector3.ZERO
var _fresh := true

func _init() -> void:
	name = "Animator"
	visible = false
	var model := (load(CLIPS) as PackedScene).instantiate() as Node3D
	add_child(model)
	_skel = model.find_children("*", "Skeleton3D", true, false)[0]
	_player = model.find_children("*", "AnimationPlayer", true, false)[0]
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		mi.queue_free()
	_player.active = false
	_player.add_animation_library("travel", preload("res://assets/survivor/anim/travel.res"))
	for clip in _player.get_animation_list():
		_length[clip] = _player.get_animation(clip).length
	for b in BONES:
		var i := _skel.find_bone(b)
		_bone.append(i)
		var r := _skel.get_bone_global_rest(i)
		rest.append(_flip(r.origin))
		_rest_inv.append(r.basis.get_rotation_quaternion().inverse())
		turn.append(Quaternion.IDENTITY)
		_turn_off.append(Quaternion.IDENTITY)
	hip_mid = (rest[THIGH_L] + rest[THIGH_R]) * 0.5
	_build_graph()
	tree.name = "Tree"
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	tree.tree_root = _graph
	model.add_child(tree)
	tree.root_node = NodePath("..")
	tree.anim_player = tree.get_path_to(_player) if tree.is_inside_tree() else NodePath("../" + String(_player.name))
	tree.active = true

static func data() -> Dictionary:
	if _table.is_empty():
		_table = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
	return _table

## Metres the body covers in one step cycle at this velocity, from the clips' own strides.
func stride(v: Vector2) -> float:
	var speed := v.length()
	if speed < 0.01:
		return 1.0
	var stand := _stride_in("stand", v, speed)
	var up := lerpf(stand, _stride_in("limp", v, speed), clampf(maxf(limp.x, limp.y), 0.0, 1.0))
	return lerpf(lerpf(up, _stride_in("crouch", v, speed), crouch), _stride_in("prone", v, speed), prone)

static func _stride_in(stance: String, v: Vector2, speed: float) -> float:
	var set: Dictionary = data().gaits[stance]
	var side := v.x * v.x / (speed * speed)
	return lerpf(_row(set.fwd if v.y >= 0.0 else set.back, speed), _row(set.side, speed), side)

static func _row(rows: Array, speed: float) -> float:
	var low: Array = rows[0]
	if speed <= float(low[0]):
		# The blend with standing still shortens the step in proportion.
		return float(low[1]) * maxf(speed / float(low[0]), 0.1)
	for high: Array in rows:
		if speed <= float(high[0]):
			return remap(speed, low[0], high[0], low[1], high[1])
		low = high
	return float(low[1])

func clips() -> PackedStringArray:
	return _player.get_animation_list()

## A resting hand's two directions in body space: along the palm, and toward the thumb.
func knuckles(i: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for v: Array in data().hands["Left" if i == 0 else "Right"]:
		out.append(_flip(Vector3(v[0], v[1], v[2])))
	return out

func length(clip: String) -> float:
	return _length.get(clip, 1.0)

# ------------------------------------------------------------------ graph

func _build_graph() -> void:
	_graph.add_node("stand", _space(STAND, "stand_still"))
	_graph.add_node("crouch", _space(CROUCH, "crouch_still"))
	for side in ["l", "r"]:
		var set := {}
		for clip: String in LIMP:
			set[clip % side] = LIMP[clip]
		for clip: String in STAND:
			if not clip in ["stand_walk", "stand_brisk", "stand_run", "stand_sprint"]:
				set[clip] = STAND[clip]
		_graph.add_node("limp_" + side, _space(set, "stand_still"))
	var crawl := AnimationNodeBlendSpace1D.new()
	crawl.min_space = 0.0
	crawl.max_space = 0.75
	crawl.add_blend_point(_clip("prone_still"), 0.0, -1, "prone_still")
	crawl.add_blend_point(_clip("prone_crawl"), 0.75, -1, "prone_crawl")
	_graph.add_node("prone", crawl)
	for id in ["stand", "crouch", "limp_l", "limp_r", "prone"]:
		_seek(id)
	for clip in IDLES:
		_graph.add_node(clip, _clip(clip))
		_seek(clip)
	_mix("limp_side", "limp_l_at", "limp_r_at")
	_mix("limping", "stand_at", "limp_side")
	_mix("stand_go", "stand_idle_at", "limping")
	_mix("crouch_go", "crouch_idle_at", "crouch_at")
	_mix("prone_go", "prone_idle_at", "prone_at")
	_mix("low", "stand_go", "crouch_go")
	_mix("lower", "low", "prone_go")
	_graph.add_node("stagger", _clip("act_stagger"))
	_seek("stagger")
	_mix("jolt", "lower", "stagger_at")
	var jolt := _graph.get_node("jolt") as AnimationNodeBlend2
	jolt.filter_enabled = true
	for b in UPPER:
		jolt.set_filter_path(NodePath(_track_root() + ":" + b), true)
	_act.animation = "fall"
	_graph.add_node("act", _act)
	_seek("act")
	_mix("act_mix", "jolt", "act_at")
	_graph.connect_node("output", 0, "act_mix")

func _track_root() -> String:
	var path := _player.get_animation("stand_idle").track_get_path(0)
	return String(path.get_concatenated_names())

func _clip(clip: String) -> AnimationNodeAnimation:
	var n := AnimationNodeAnimation.new()
	n.animation = clip
	if _length.has("travel/" + clip):
		_gait_nodes.append(n)
	return n

func use_travel_gaits(enabled: bool) -> void:
	if enabled == _travel:
		return
	# Both libraries use the same normalized step phase. Blend from the
	# evaluated pose on a camera change, including an interrupted transition.
	if _fade_t >= 0.0:
		ease_from_here(0.18)
	_travel = enabled
	for node in _gait_nodes:
		var name := String(node.animation).get_file()
		node.animation = "travel/" + name if enabled else name

func _space(points: Dictionary, centre: String) -> AnimationNodeBlendSpace2D:
	var n := AnimationNodeBlendSpace2D.new()
	n.min_space = Vector2(-1.7, -2.9)
	n.max_space = Vector2(1.7, 5.6)
	n.add_blend_point(_clip(centre), Vector2.ZERO, -1, centre)
	for clip in points:
		n.add_blend_point(_clip(clip), points[clip], -1, clip)
	return n

func _seek(id: String) -> void:
	_graph.add_node(id + "_at", AnimationNodeTimeSeek.new())
	_graph.connect_node(id + "_at", 0, id)

func _mix(id: String, a: String, b: String) -> void:
	_graph.add_node(id, AnimationNodeBlend2.new())
	_graph.connect_node(id, 0, a)
	_graph.connect_node(id, 1, b)

# ------------------------------------------------------------------ sampling

## Starts easing from the pose as it is now. Call it before changing clips.
func ease_from_here(seconds: float) -> void:
	if _fresh:
		return
	_fade = maxf(seconds, 0.01)
	_fade_t = -1.0

func sample(dt: float) -> void:
	var was_turn: Array[Quaternion] = []
	var was_hip := hip
	if _fade_t < 0.0:
		was_turn = turn.duplicate()
	_idle_t += dt * breath
	if velocity != Vector2.ZERO:
		phase = fposmod(phase + velocity.length() / stride(velocity) * dt, 1.0)
	_vel = velocity if _fresh else _vel.lerp(velocity, 1.0 - exp(-11.0 * dt))
	for id in ["stand", "crouch", "limp_l", "limp_r"]:
		_set_parameter(id + "/blend_position", _vel)
		_set_parameter(id + "_at/seek_request", phase)
	_set_parameter("prone/blend_position", _vel.length())
	# Crawling backward runs the same reach and push in reverse.
	_set_parameter("prone_at/seek_request", 1.0 - phase if _vel.y < -0.1 else phase)
	for clip in IDLES:
		_set_parameter(clip + "_at/seek_request", fmod(_idle_t, length(clip)))
	_set_parameter("limp_side/blend_amount", limp.y / maxf(limp.x + limp.y, 0.001))
	_set_parameter("limping/blend_amount", clampf(maxf(limp.x, limp.y), 0.0, 1.0))
	for id in ["stand_go", "crouch_go", "prone_go"]:
		_set_parameter(id + "/blend_amount", moving)
	_set_parameter("low/blend_amount", crouch)
	_set_parameter("lower/blend_amount", prone)
	_set_parameter("stagger_at/seek_request", maxf(stagger, 0.0) * length("act_stagger"))
	_set_parameter("jolt/blend_amount", 0.0 if stagger < 0.0 else smoothstep(0.0, 0.12, stagger) * (1.0 - smoothstep(0.7, 1.0, stagger)))
	if action != "" and _act.animation != StringName(action):
		_act.animation = action
	_set_parameter("act_at/seek_request", action_time)
	_set_parameter("act_mix/blend_amount", action_weight if action != "" else 0.0)
	tree.advance(0.0)
	_read()
	_steady()
	if _fade_t < 0.0:
		_fade_t = 0.0
		_hip_off = was_hip - hip
		for i in turn.size():
			_turn_off[i] = was_turn[i] * turn[i].inverse()
	if _fade_t < _fade:
		var k := 1.0 - smoothstep(0.0, 1.0, _fade_t / _fade)
		for i in turn.size():
			turn[i] = Quaternion.IDENTITY.slerp(_turn_off[i], k) * turn[i]
		hip += _hip_off * k
		_fade_t += dt
	_fresh = false

## Damps the side-to-side sway of the trunk while stepping. Half a cycle on, each step is the mirror
## of this one, so the average of the two poses keeps the lean and the nod of each step and loses
## the roll and twist from one side to the other. Only that difference is scaled down. Also measures
## `bob` for PlayerBody, which lowers the tops of the bounce.
func _steady() -> void:
	bob = 0.0
	var k := moving * (1.0 - prone) * (1.0 - (action_weight if action != "" else 0.0))
	if k < 0.01 or velocity == Vector2.ZERO:
		return
	var now: Array[Quaternion] = []
	for b: int in STEADY:
		now.append(turn[b])
	_seek_steps(fposmod(phase + 0.5, 1.0))
	tree.advance(0.0)
	var chest_was := turn[SPINE2]
	var n := 0
	for b: int in STEADY:
		var q := _skel.get_bone_global_pose(_bone[b]).basis.get_rotation_quaternion() * _rest_inv[b]
		var mid := now[n].slerp(Quaternion(-q.x, q.y, -q.z, q.w), 0.5)
		turn[b] = mid.slerp(now[n], lerpf(1.0, STEADY[b], k))
		n += 1
	# The hips swing out over each stance foot. The chest leans back over the middle instead of
	# riding out with them.
	var half_hip := _flip(_skel.get_bone_global_pose(_bone[THIGH_L]).origin + _skel.get_bone_global_pose(_bone[THIGH_R]).origin) * 0.5
	var sway := (hip.x - half_hip.x) * 0.5 * SWAY_HOLD * k
	var lean := Quaternion(Vector3.BACK, atan2(sway, rest[NECK].y - hip_mid.y))
	for b: int in STEADY:
		turn[b] = lean * turn[b]
	# Shoulders and arms hang from the chest, so they take its correction too.
	var fix := turn[SPINE2] * chest_was.inverse()
	for b in range(CLAV_L, THIGH_L):
		turn[b] = fix * turn[b]
	# The hips rise and fall once a step, and a gallop adds a rise once a cycle. Their heights at four
	# even points of the cycle average out both, which leaves the middle.
	var level := hip.y + half_hip.y
	for at in [0.25, 0.75]:
		_seek_steps(fposmod(phase + at, 1.0))
		tree.advance(0.0)
		level += _hip_height()
	bob = (hip.y - level * 0.25) * k

func _seek_steps(at: float) -> void:
	for id in ["stand", "crouch", "limp_l", "limp_r"]:
		_set_parameter(id + "_at/seek_request", at)

func _hip_height() -> float:
	return (_skel.get_bone_global_pose(_bone[THIGH_L]).origin.y + _skel.get_bone_global_pose(_bone[THIGH_R]).origin.y) * 0.5

func _set_parameter(path: String, value: Variant) -> void:
	tree.set("parameters/" + path, value)

## The clips face +Z with the left side at +X. Half a turn puts them in body space.
static func _flip(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, -v.z)

func _read() -> void:
	for i in BONES.size():
		var q := _skel.get_bone_global_pose(_bone[i]).basis.get_rotation_quaternion() * _rest_inv[i]
		turn[i] = Quaternion(-q.x, q.y, -q.z, q.w)
	hip = _flip(_skel.get_bone_global_pose(_bone[THIGH_L]).origin + _skel.get_bone_global_pose(_bone[THIGH_R]).origin) * 0.5
