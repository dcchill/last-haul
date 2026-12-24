class_name ScavModel
extends Node3D
## A skinned scav from assets/scavs. Poses are procedural and all pose math is in body space
## (forward is -Z).

const PATH := "res://assets/scavs/%s.glb"
## Temporary test: every look in KINDS draws this one model (tools/scavs/rig_new_scav.py). The look
## names stay, because helmet and gear rolls are keyed by them.
const TEST_MODEL := "new_scav_1"
const KINDS: Array[String] = ["outlaw", "trader", "hunter", "militia", "bandit", "survivalist", "scavenger", "drunk"]
## Wrist to the middle of the palm, as a fraction of the forearm.
const PALM := 0.2
## Grips closer together than this are held two-handed like a pistol.
const SHORT_GUN := 0.16
## Where the trigger hand holds a long gun and a pistol, for a 1.8 m body.
const LONG_HOLD := Vector3(0.13, 1.40, -0.15)
const SHORT_HOLD := Vector3(0.05, 1.40, -0.36)
## How far the hips drop at full crouch, and the head height that drop is scaled against.
const CROUCH_DROP := 0.45
const CROUCH_HEAD := 1.55

var rig := preload("res://scripts/human/rig.gd").new()
var motion := preload("res://scripts/human/locomotion.gd").new()
var expression := preload("res://scripts/human/expression.gd").new()
var schedule := preload("res://scripts/human/schedule.gd").new()
var interaction := preload("res://scripts/human/interaction.gd").new()
var _grip_frame := Basis.IDENTITY
var focus := Vector3.ZERO
var _live := false
var _look_basis := Basis.IDENTITY
var _external_arms := false
var kind: String
var skeleton: Skeleton3D

var _to_body := Transform3D()
var _to_skel := Transform3D()
## Side ("L" or "R") to [wrist target, hand direction, elbow pole].
var _arms := {}
var _crouch := 0.0
## The held weapon (a sibling in body space) and its carry pose.
var _weapon: Node3D
var _weapon_stand := Transform3D()
var _weapon_pose := Transform3D()
var _mesh: Node3D
var _mesh_rest := Transform3D.IDENTITY
var _armed_pose := false
var _grip_r := Vector3.ZERO
var _grip_l := Vector3.ZERO
var _hold_at := Vector3.ZERO
var _short_weapon := false
var _lean := Transform3D()
var _speed := 0.0
var _phase := 0.0
var _aim_direction := Vector3.ZERO
var _aim_blend := 0.0
var _reload_progress := -1.0
var _recoil := 0.0
## Optional action layer in body space, evaluated before shared IK.
var action_lean := 0.0
var action_hand := Vector3.ZERO
var action_support := Vector3.ZERO
var action_lift := 0.0
## [node, standing position] for the helmet and worn gear, which ride the body down.
var _worn: Array = []

static func kind_for(seed_value: int) -> String:
	return KINDS[posmod(seed_value, KINDS.size())]

## Builds a model, or returns null when the asset is missing or has no skeleton.
static func create(wanted: String) -> ScavModel:
	var tested := KINDS.has(wanted)
	var path := PATH % (TEST_MODEL if tested else wanted)
	if not ResourceLoader.exists(path):
		return null
	var scene := load(path) as PackedScene
	if scene == null:
		return null
	var model := scene.instantiate() as Node3D
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		model.free()
		return null
	var m := ScavModel.new()
	m.name = "Scav"
	m.kind = wanted
	m.skeleton = skeletons[0]
	# glTF models face +Z and the body faces -Z.
	model.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	m._mesh = model
	m._mesh_rest = model.transform
	m.add_child(model)
	m._to_body = model.transform * InfectedSkin._relative(m.skeleton, model)
	m._to_skel = m._to_body.affine_inverse()
	if not m.rig.bind(m.skeleton,m._to_body):
		push_warning("Incompatible human rig "+path)
		m.free()
		return null
	m.expression.configure(wanted,hash(wanted))
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.extra_cull_margin = 1.0
		# The test model brings its own PBR maps, which the matte pass would strip.
		if Redline.OUTFITS.has(wanted):
			if mi.name.begins_with("Item_"):
				mi.free()
				continue
			if mi.name.begins_with("Under_"):
				mi.hide()
		elif not tested and wanted != "overseer":
			InfectedModels._matte(mi, "survivor")
	m._relax_targets()
	return m

## Retain the skinned clothing and the closed layers used when looting.
## Equipment shares the same removable strap and panel variants as the player.
func outfit_piece(id: String) -> Node3D:
	if not Redline.OUTFITS.has(kind):
		return null
	var piece := find_child(id, true, false) as Node3D
	var under := find_child("Under_" + id, true, false) as Node3D
	if piece is MeshInstance3D and (id == "helmet_redline" or ItemModels.has_worn_gear(id)):
		piece.free()
		if id == "helmet_redline":
			piece = ItemModels.worn_helmet(id)
			wear(piece)
		else:
			piece = ItemModels.worn_gear(id, kind != "redline_recon")
			# The utility belt rides below the last abdominal scale.
			if id == "rig_redline_heavy":
				piece.get_child(0).position.y -= .089
			wear_gear(piece)
		piece.name = id
	if piece and under:
		if ItemModels.has_worn_gear(id):
			# The GLB cuts away the torso beneath its skinned equipment. The
			# fitted pieces need that same closed shirt even before looting.
			under.show()
		else:
			piece.visibility_changed.connect(func(): under.visible = not piece.visible)
	return piece

## Bone poses set before entering the tree are not drawn, so they are applied here too.
func _ready() -> void:
	set_process(is_instance_valid(_weapon))
	var owner_node := get_parent()
	if owner_node and owner_node.has_meta("duty"):
		_external_arms = true
		expression.configure("jcc",hash(owner_node.name))
	_pose()

## Places `weapon` (a sibling in body space, muzzle along -Z) and puts both hands on it.
func hold(weapon: Node3D, stack: ItemStack = null) -> void:
	var right := weapon.get_node_or_null("GripR") as Node3D
	var left := weapon.get_node_or_null("GripL") as Node3D
	var grip_r := right.position if right != null else Vector3.ZERO
	var grip_l := left.position if left != null else grip_r
	_grip_frame = Basis.IDENTITY
	if stack:
		var profile := preload("res://scripts/player/grip_resolver.gd").new(stack,weapon)
		grip_l = profile.anchors[0].origin
		grip_r = profile.anchors[1].origin
		_grip_frame = profile.forward_frame
	_short_weapon = grip_r.distance_to(grip_l) < SHORT_GUN
	var carry := Basis.IDENTITY if _short_weapon else Basis(Vector3.UP, deg_to_rad(24.0))
	carry = carry * Basis(Vector3.RIGHT, deg_to_rad(-8.0 if _short_weapon else -20.0))
	_hold_at = (SHORT_HOLD if _short_weapon else LONG_HOLD) * (_rest_pos("Head").y / 1.55)
	_grip_r = grip_r
	_grip_l = grip_l
	carry *= _grip_frame
	weapon.transform = Transform3D(carry, _hold_at - carry * grip_r)
	_weapon = weapon
	_weapon_stand = weapon.transform
	_weapon_pose = _weapon_stand
	weapon.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mesh.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_process(true)
	_armed_pose = true
	_pose()
	_place_worn(_crouch_drop())

## Updates locomotion and action poses from the scav's current AI state.
func animate(dt: float, speed: float, aim_direction: Vector3, reload_progress := -1.0) -> void:
	interaction.tick(dt,not aim_direction.is_zero_approx() or reload_progress>=0 or _recoil>.1 or speed>.6)
	var active := interaction.weight>0 or not aim_direction.is_zero_approx() or reload_progress>=0 or _recoil>.01 or action_lift>0
	# The response clock runs even when the skeleton is skipped. A remote
	# scav returning to view never resumes a kick from a historical shot.
	_recoil = maxf(0.0, _recoil - dt * 4.5)
	var was_hidden := schedule.level==4
	dt = schedule.take(self,dt,active or _external_arms or kind=="overseer")
	if dt<0:
		return
	if was_hidden:
		motion.reset()
	_live = true
	_speed = speed
	motion.advance(self,rig,dt,speed,_crouch,expression.tempo*(1.0-.055*expression.fatigue),schedule.level,action_lift>0)
	_phase = motion.phase*TAU
	if motion.strike>=0 and schedule.level<=1 and speed>.3 and get_parent() is Scavenger and kind!="overseer":
		var foot := motion.strike
		if motion.surface[foot]!="":
			var surface := DPMSurfaceLibrary.shared().lookup(motion.surface[foot])
			Sfx.play_at("step_"+surface.sound,to_global(motion.ankle[foot]),-19.0-_crouch*6,16.0)
	if not aim_direction.is_zero_approx():
		var dir := aim_direction.normalized()
		if absf(dir.y)>.995:
			dir = Vector3(0,signf(dir.y)*.995,-.1).normalized()
		_aim_direction = dir
	_aim_blend = move_toward(_aim_blend,1.0 if not aim_direction.is_zero_approx() and reload_progress<0 else 0.0,dt*5.0)
	if _aim_blend==0:
		_aim_direction = Vector3.ZERO
	_reload_progress = reload_progress
	var attention := aim_direction if active else focus
	if interaction.weight>0:
		attention = interaction.target-Vector3.UP*(1.48-_crouch_drop())
	expression.update(dt,self,active or speed>.12 or _external_arms,attention,schedule.level<2)
	_pose()
	_place_worn(_crouch_drop())

## Briefly kicks the weapon back after a shot.
func recoil() -> void:
	_recoil = 1.0

## Lowers the body into a crouch (0 standing, 1 fully crouched), keeping the feet planted.
func set_crouch(amount: float, immediate := true) -> void:
	_crouch = clampf(amount, 0.0, 1.0)
	# Live actors supply this before their single scheduled pose update.
	# Inspection, setup and corpse callers can still evaluate immediately.
	if immediate:
		_pose()
		_place_worn(_crouch_drop())

## Lets the arms fall to the sides, for a body on the ground.
func _exit_tree() -> void:
	interaction.cancel()

func relax() -> void:
	release_interpolation()
	interaction.cancel()
	interaction.weight = 0
	_live = false
	motion.reset()
	_look_basis = Basis.IDENTITY
	action_lean = 0.0
	action_lift = 0.0
	_crouch = 0.0
	_speed = 0.0
	_phase = 0.0
	_armed_pose = false
	_aim_direction = Vector3.ZERO
	_aim_blend = 0.0
	_reload_progress = -1.0
	_recoil = 0.0
	if is_instance_valid(_weapon):
		_weapon.transform = _weapon_stand
	_relax_targets()
	_pose()
	_place_worn(0.0)

## Puts a helmet on the head in place of whatever hat or hood the look wears.
func wear(helmet: Node3D) -> void:
	var headgear := find_child("Headgear", true, false)
	if headgear is MeshInstance3D:
		(headgear as MeshInstance3D).visible = false
	add_child(helmet)
	helmet.position = _rest_pos("Head")
	# The helmets were authored on a head bone 1.549 m high.
	helmet.scale = Vector3.ONE * (_rest_pos("Head").y / 1.549)
	_worn.append([helmet, helmet.position, true,helmet.transform])
	_place_worn(_crouch_drop())

## Puts a piece of scav gear on the chest in body space (forward is -Z).
func wear_gear(gear: Node3D) -> void:
	add_child(gear)
	gear.position = _rest_pos("Chest")
	gear.scale = Vector3.ONE * (gear.position.y / ScavGear.AUTHORED_CHEST)
	# Span the longer torso between the Redline shoulder and belt datums.
	if kind == "redline_heavy" or kind == "redline_field":
		var heavy := kind == "redline_heavy"
		gear.position.y -= .084 if heavy else .039
		gear.scale.y *= 1.24 if heavy else 1.12
	_worn.append([gear, gear.position, false,gear.transform])
	_place_worn(_crouch_drop())

## Where the palm of "L" or "R" is in body space, as posed.
func palm_position(side: String) -> Vector3:
	var wrist := _to_body * skeleton.get_bone_global_pose(skeleton.find_bone("Hand." + side))
	return wrist.origin + wrist.basis.y.normalized() * (_forearm(side) * PALM)

func _relax_targets() -> void:
	for side in ["L", "R"]:
		var out := 1.0 if side == "R" else -1.0
		var shoulder := _rest_pos("UpperArm." + side)
		var length := _rest_pos("LowerArm." + side).distance_to(shoulder) + _forearm(side)
		var wrist := shoulder + Vector3(out * 0.16, -1.0, -0.06).normalized() * length * 0.98
		_arms[side] = [wrist, Vector3(out * 0.05, -1.0, -0.05), Vector3(out * 0.3, 0.0, 1.0)]

func _reach(side: String, palm: Vector3, hand_dir: Vector3, pole: Vector3) -> void:
	var dir := hand_dir.normalized()
	_arms[side] = [palm - dir * (_forearm(side) * PALM), dir, pole]

func contact_reachable(at: Vector3) -> bool:
	if _external_arms or action_lift>0 or at.y<.36:
		return false
	var shoulder := _rest_pos("UpperArm.L")-Vector3.UP*_crouch_drop()
	var length: Vector2 = rig.lengths.LeftArm
	# A supported bend is limited by the two feet and the actual upper arm span.
	var bend := minf(.15,maxf(0,shoulder.y-at.y)*.45)
	shoulder += Vector3(0,-bend,-bend*.74)
	return shoulder.distance_to(at)<length.x+length.y*(1+PALM)-.018

func _bend() -> float:
	if interaction.weight<=0:
		return 0.0
	var dy := _rest_pos("UpperArm.L").y-_crouch_drop()-interaction.target.y
	return clampf(dy*.45,0,.15)*smoothstep(0,1,interaction.weight)

func _pose() -> void:
	var down := _shift(_crouch_drop())
	var upper_offset := down + Vector3(0, _breath(), 0)
	var kick := _recoil * _recoil
	var lean_basis := Basis(Vector3.RIGHT, -0.16 * _aim_blend + 0.08 * kick - action_lean - _bend()*1.75)
	if _live:
		lean_basis = Basis(Vector3.BACK,-expression.recoil.x)*Basis(Vector3.RIGHT,expression.recoil.y-expression.lean)*lean_basis*motion.chest
	var pivot := _rest_pos("Hips")
	_lean = Transform3D(lean_basis, pivot - lean_basis * pivot)
	# Drop the hips; the spine, head and arms follow, the legs are re-solved to stay planted.
	var hips: int = rig.index.Hips
	var hips_rest := skeleton.get_bone_global_rest(hips)
	var hip_basis := _to_skel.basis*motion.hips*_to_body.basis*hips_rest.basis
	skeleton.set_bone_global_pose(hips, Transform3D(hip_basis, hips_rest.origin + _to_skel.basis * down))
	var chest: int = rig.index.Chest
	var chest_rest: Transform3D = rig.rest.Chest
	var chest_pose := _lean * chest_rest
	chest_pose.origin += upper_offset
	skeleton.set_bone_global_pose(chest, _to_skel * chest_pose)
	if kind!="overseer":
		var head: int = rig.index.Head
		skeleton.reset_bone_pose(head)
		var pose := _to_body*skeleton.get_bone_global_pose(head)
		if _live:
			var pitch := expression.gaze.y-lean_basis.get_euler().x*.64
			_look_basis = Basis(Vector3.UP,expression.gaze.x)*Basis(Vector3.RIGHT,pitch)
			pose.basis = _look_basis*pose.basis
			skeleton.set_bone_global_pose(head,_to_skel*pose)
	_pose_weapon(upper_offset, kick)
	_pose_legs(down)
	for side: String in _arms:
		var target: Array = _arms[side]
		var shoulder := _lean * _rest_pos("UpperArm." + side) + upper_offset
		var lengths: Vector2 = rig.lengths.LeftArm if side=="L" else rig.lengths.RightArm
		var upper := lengths.x
		var fore := lengths.y
		var goal: Vector3 = target[0]+upper_offset
		if _live and not _armed_pose and not _external_arms:
			var sign_side := 1 if side=="R" else -1
			goal.z += sign_side*.17*cos(_phase)*motion.weight
			goal.y += .075*motion.weight
			if side=="L" and interaction.weight>0:
				var dir := (interaction.target-shoulder).normalized()
				goal = goal.lerp(interaction.target-dir*fore*PALM,smoothstep(0,1,interaction.weight))
			elif side=="L" and expression.gesture==3:
				goal = goal.lerp(upper_offset+Vector3(-.15,1.14,-.26),expression.weight)
		var wrist := DPMIK.reach_point(shoulder, goal, upper, fore)
		var elbow := DPMIK.solve(shoulder, wrist, upper, fore, target[2])
		_aim_bone("UpperArm." + side, "LowerArm." + side, shoulder, elbow - shoulder)
		_aim_bone("LowerArm." + side, "Hand." + side, elbow, wrist - elbow)
		var pointing: Vector3 = target[1]
		if side=="L" and not _armed_pose and interaction.weight>0:
			pointing = pointing.lerp((interaction.target-shoulder).normalized(),smoothstep(0,1,interaction.weight))
		_aim_bone("Hand." + side, "", wrist, pointing)

func _pose_legs(down: Vector3) -> void:
	for i in 2:
		var side := "L" if i==0 else "R"
		var foot_name := "Foot."+side
		var pivot := _rest_pos("Hips")
		var hip := pivot+motion.hips*(_rest_pos("UpperLeg."+side)-pivot)+down
		var pair: Vector2 = rig.lengths.LeftUpLeg if i==0 else rig.lengths.RightUpLeg
		var goal: Vector3 = motion.ankle[i] if _live else _rest_pos(foot_name)
		goal.y += action_lift
		var ankle := DPMIK.reach_point(hip,goal,pair.x,pair.y)
		var pole := Vector3((-.12 if i==0 else .12)+motion.velocity.x*.07,0,-1)
		var knee := DPMIK.solve(hip,ankle,pair.x,pair.y,pole)
		_aim_bone("UpperLeg."+side,"LowerLeg."+side,hip,knee-hip)
		_aim_bone("LowerLeg."+side,foot_name,knee,ankle-knee)
		var pose: Transform3D = rig.rest[foot_name]
		pose.origin = ankle
		pose.basis = motion.boot[i]*pose.basis
		skeleton.set_bone_global_pose(rig.index[foot_name],_to_skel*pose)

func _pose_weapon(upper_offset: Vector3, kick: float) -> void:
	if not is_instance_valid(_weapon) or not _armed_pose:
		return
	var direction := _aim_direction if not _aim_direction.is_zero_approx() else -_weapon_stand.basis.z
	var aimed := Basis.looking_at(direction, Vector3.UP)*_grip_frame
	var basis := _weapon_stand.basis.slerp(aimed, _aim_blend)
	var reload := sin(PI * clampf(_reload_progress, 0.0, 1.0)) if _reload_progress >= 0.0 else 0.0
	basis = Basis(Vector3.RIGHT,.13*kick-.28*interaction.weight)*basis
	var grip_basis := basis*_grip_frame.inverse()
	var weapon_at := _lean * _hold_at + upper_offset + Vector3(0, -0.10 * reload, 0.08 * reload + 0.12 * kick)
	# Fit the rigid receiver to both reachable wrist spheres, without moving the
	# grip markers or changing the ballistics transform. Action hands can release.
	var left_dir := grip_basis * (Vector3(.35,.35,-.85) if _short_weapon else Vector3(.65,.2,-.7))
	if not _short_weapon and action_support.is_zero_approx():
		var shoulder := _lean*_rest_pos("UpperArm.L")+upper_offset
		var lengths: Vector2 = rig.lengths.LeftArm
		var wrist := weapon_at+basis*(_grip_l-_grip_r)-left_dir.normalized()*lengths.y*PALM
		var correction := DPMIK.reach_point(shoulder,wrist,lengths.x,lengths.y)-wrist
		weapon_at += correction.limit_length(.125)
	_weapon_pose = Transform3D(basis, weapon_at - basis * _grip_r)
	_weapon.transform = _weapon_pose
	var support := _weapon.transform * _grip_l + Vector3(0, -0.12 * reload, 0.12 * reload)
	if _short_weapon:
		support += basis * Vector3(-0.028, -0.038, 0.025)
	_reach("R", weapon_at - upper_offset + action_hand, grip_basis * Vector3(-0.35, -0.2, -0.9), Vector3(0.7, -0.8, 0.4))
	if interaction.weight>0:
		var k := smoothstep(0,1,interaction.weight)
		support = support.lerp(interaction.target,k)
		left_dir = left_dir.lerp((interaction.target-upper_offset-_rest_pos("UpperArm.L")).normalized(),k)
	_reach("L", support - upper_offset + action_support, left_dir,
		Vector3(-0.8, -0.8, 0.1))

# Godot interpolates the root in world space but draws the current bone pose.
# Interpolating the receiver separately puts it a whole riser above the hand.
func _process(_dt: float) -> void:
	if not is_instance_valid(_weapon) or not _armed_pose:
		release_interpolation()
		return
	if _live and schedule.level!=4 and is_physics_interpolated_and_enabled():
		var frame := get_global_transform_interpolated()
		# The current leg and pelvis solution already compensates vertical root motion.
		frame.origin.y = global_position.y
		_mesh.global_transform = frame*_mesh_rest
		_weapon.global_transform = frame*_weapon_pose
		for entry in _worn:
			entry[0].global_transform = frame*entry[3]

func release_interpolation() -> void:
	set_process(false)
	_mesh.transform = _mesh_rest
	_mesh.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	for entry in _worn:
		entry[0].transform = entry[3]
		entry[0].physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT

func _shift(drop: float) -> Vector3:
	return Vector3(0,-drop-_bend(),0)+(motion.pelvis+Vector3.RIGHT*expression.sway if _live else Vector3.ZERO)

func _breath() -> float:
	return expression.breath if _live else 0.0

## How far the body has dropped for the current crouch, in body-space metres.
func _crouch_drop() -> float:
	return CROUCH_DROP * _crouch * (_rest_pos("Head").y / CROUCH_HEAD)

## Lowers the held weapon, helmet and gear by `drop`, or restores them at 0.
func _place_worn(drop: float) -> void:
	var down := _shift(drop)+Vector3.UP*_breath()
	for entry in _worn:
		var piece: Node3D = entry[0]
		piece.position = _lean * (entry[1] as Vector3) + down
		piece.quaternion = ((_look_basis if entry[2] else Basis.IDENTITY)*_lean.basis).get_rotation_quaternion()
		entry[3] = piece.transform
		if _armed_pose and piece.physics_interpolation_mode!=Node.PHYSICS_INTERPOLATION_MODE_OFF:
			piece.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

## Swings a bone from its rest direction (towards `child`, or its own Y) onto `want`.
func _aim_bone(bone: String, child: String, at: Vector3, want: Vector3) -> void:
	var index: int = rig.index[bone]
	var rest: Transform3D = rig.rest[bone]
	var from := _rest_pos(child) - rest.origin if child != "" else rest.basis.y
	var swing := Basis(Quaternion(from.normalized(), want.normalized()))
	var posed := _to_skel.basis * swing * rest.basis
	skeleton.set_bone_global_pose(index, Transform3D(posed, _to_skel * at))

func _rest_pos(bone: String) -> Vector3:
	return rig.rest[bone].origin

func _forearm(side: String) -> float:
	return _rest_pos("Hand." + side).distance_to(_rest_pos("LowerArm." + side))
