extends RefCounted
## Authored first-person P9 motion. The weapon controller owns all event times,
## ammo changes, aim, recoil and the selected assembly, including its side mount.
const VIEW := "res://assets/weapons/pistol/p9_view.glb"
const Handling := preload("res://scripts/player/weapon_handling.gd")
const FPS := 24.0
const SHOT_TIME := 0.15
const HIP := Vector3(0.115, -0.133, -0.395)
var view: Node3D
var player: AnimationPlayer
var rig: Skeleton3D
var _bones := {}
var _rest: Transform3D
var _locked: Transform3D
var _barrel: Node3D
var _round: Node3D
var _shot := SHOT_TIME
var _idle_time := 0.0
var _stride := 0.0

func _init(model: Node3D) -> void:
	# Load only on a local P9 equip. World, inventory and remote guns stay rigid.
	view = (load(VIEW) as PackedScene).instantiate()
	# Use this rig for motion only. ViewHands renders the survivor's arms.
	for mesh in view.find_children("*", "MeshInstance3D", true, false):
		mesh.free()
	model.add_child(view)
	rig = view.get_node("Skeleton3D")
	player = view.get_node("AnimationPlayer")
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for key in ["Motion", "Action", "Barrel", "Trigger", "Mag", "Round"]:
		_bones[key] = rig.find_bone(key)
	_barrel = model.get_node("Body/Barrel")
	_round = model.get_node("Mag/Round")
	_sample(&"Reload_Empty", 0.0, 0.0, 0.0)
	_locked = _bone("Action")
	_sample(&"Idle", 0.0, 0.0, 0.0)
	_rest = _bone("Motion")

func _bone(key: String) -> Transform3D:
	return rig.get_bone_global_pose(_bones[key]).orthonormalized()

func _sample(clip: StringName, time: float, dt: float, fade := 0.1) -> void:
	if player.current_animation != clip:
		player.play(clip, fade, 0.0)
	player.seek(time, false)
	player.advance(dt)

func fire() -> void:
	_shot = 0.0

## Zero-based frames measured in the source. Both magazines start moving
## after frame 7 and seat on frame 35. The empty slide returns on frame 69.
static func reload_frame(f: float, empty: bool) -> float:
	if f < Handling.OUT:
		return remap(f, 0.0, Handling.OUT, 0.0, 7.0)
	if f < Handling.SEAT:
		if f >= 0.55:
			# Guide, catch briefly at the well, then drive the last two frames.
			var guide := 0.55 + 0.042 * smoothstep(0.55, 0.593, f)
			f = guide + 0.028 * pow(clampf(inverse_lerp(0.596, Handling.SEAT, f), 0, 1), 1.45)
		return remap(f, Handling.OUT, Handling.SEAT, 7.0, 35.0)
	if not empty:
		return remap(f, Handling.SEAT, 1.0, 35.0, 74.0)
	if f < Handling.CLOSE:
		return remap(f, Handling.SEAT, Handling.CLOSE, 35.0, 69.0)
	return remap(f, Handling.CLOSE, 1.0, 69.0, 93.0)

func pose(w, dt: float, walking: float, sprint: float, hip: float) -> Transform3D:
	var t: float = w.state_t
	var lower := 0.0
	var frame := 0.0
	var firing: bool = w.state == "idle" and _shot < SHOT_TIME
	if not firing:
		_shot = SHOT_TIME
	match w.state:
		"drawing":
			var f := clampf(t / w.draw_time(), 0.0, 1.0)
			# Bring the grip up quickly and leave room for the second hand.
			frame = (f + .103 * sin(PI*f)) * 29.0
			_sample(&"Equip", frame / FPS, dt, 0.0)
			lower = 1.0 - smoothstep(0.0, 0.48, f)
		"holstering":
			var f := clampf(t / w.SWAP_TIME, 0.0, 1.0)
			_sample(&"Unequip", f * 19.0 / FPS, dt)
			lower = smoothstep(0.42, 1.0, f)
		"reloading":
			frame = reload_frame(clampf(t / w.reload_total(), 0.0, 1.0), w._reload_empty)
			_sample(&"Reload_Empty" if w._reload_empty else &"Reload", frame / FPS, dt)
		"inspecting":
			frame = clampf(t / w.INSPECT_TIME, 0.0, 1.0) * 124.0
			_sample(&"Inspect", frame / FPS, dt)
		"clearing":
			# Return along the slide check while the fingers are still on
			# the serrations. The second stroke releases at the audio cue.
			var f := clampf(t / w._clear_time, 0.0, 1.0)
			if f < 0.30:
				frame = remap(f, 0.0, 0.30, 55.0, 78.0)
			elif f < 0.45:
				frame = remap(f, 0.30, 0.45, 78.0, 74.0)
			elif f < 0.75:
				frame = remap(f, 0.45, 0.75, 74.0, 97.0)
			else:
				frame = remap(f, 0.75, 1.0, 97.0, 124.0)
			_sample(&"Inspect", frame / FPS, dt)
		_:
			if firing:
				_shot = minf(SHOT_TIME, _shot + dt)
				_sample(&"Fire", _shot / SHOT_TIME * 9.0 / FPS, dt, 0.018)
			elif sprint > 0.25 or walking > 0.15:
				var running := sprint > 0.25
				var length := (14.0 if running else 29.0) / FPS
				_stride = fposmod(_stride + dt / length, 1.0)
				_sample(&"Run" if running else &"Walk", _stride * length, dt, 0.16)
			else:
				var length := 99.0 / FPS
				_idle_time = fposmod(_idle_time + dt, length * 2.0)
				_sample(&"Idle" if _idle_time < length else &"Idle_2", fposmod(_idle_time, length), dt)

	var handling: Handling = w._handling
	handling.action.transform = _bone("Action")
	handling.trigger.transform = _bone("Trigger")
	handling.mag.transform = _bone("Mag")
	_barrel.transform = _bone("Barrel")
	_round.transform = handling.mag.transform.inverse() * _bone("Round")
	var empty_reload: bool = w.state == "reloading" and w._reload_empty
	_round.visible = frame >= 28.0 if empty_reload else w.stack.rounds > 0
	# Keep the follower engaged across blends and cancelled reloads. Let
	# the animated slide move farther back before returning to the catch.
	if empty_reload and frame < 35.0:
		handling.action.transform = _locked
	elif w.stack.rounds == 0 and not empty_reload and w.state != "clearing":
		if not firing or (_shot >= SHOT_TIME / 3.0 and handling.action.position.z < _locked.origin.z):
			handling.action.transform = _locked
	var hands := handling.hands
	hands.reset()
	if hands.clip:
		hands.clip.read(hands)
		_contacts(w, frame)
	hands.trigger = clampf((handling.trigger.position.z - rig.get_bone_rest(_bones.Trigger).origin.z) / 0.0045, 0.0, 1.0)

	# Keep the full authored orientation at hip. Remove the resting cant at
	# full aim so the iron sights stay on the game's aim axis.
	var motion := _bone("Motion")
	motion.origin -= _rest.origin
	motion.basis = motion.basis * _rest.basis.inverse()
	if w.state == "idle":
		motion = Transform3D.IDENTITY.interpolate_with(motion, lerpf(0.44 if firing else 0.06, 1.0, hip))
	motion.basis *= Basis.IDENTITY.slerp(_rest.basis, hip)
	motion.origin += (HIP - w.HIP_POS) * hip
	motion.origin.y -= lower * 0.22
	# Move the complete rig so the slide, fingers and feed stay registered.
	return _follow_through(w, walking, sprint, hip) * motion

func _follow_through(w, walking: float, sprint: float, hip: float) -> Transform3D:
	var shift := Vector3.ZERO
	var turn := Vector3.ZERO
	match w.state:
		"idle":
			var phase := _stride * TAU
			var reach := sin(phase-.21)
			var foot := cos(phase*2.0-.5)
			var step := walking*hip
			var run := smoothstep(.0,1.0,sprint)*hip
			shift = Vector3(.007*reach,-.004*foot,-.006*reach)*step
			shift += Vector3(.022*reach,-.012*foot,.012*reach)*run
			turn = Vector3(-.02*foot,.035*reach,.074+.029*reach)*step
			turn += Vector3(.125-.04*foot,.09*cos(phase),.18+.084*reach)*run
		"drawing", "holstering":
			var draw: bool = w.state == "drawing"
			var f := clampf(w.state_t / (w.draw_time() if draw else w.SWAP_TIME),0,1)
			var sweep := sin(PI*f) * (1.0 if draw else -1.0)
			shift = Vector3(-.038,.018,-.027)*sweep
			turn = Vector3(.078,-.067,.23)*sweep
		"reloading":
			var f := clampf(w.state_t/w.reload_total(),0,1)
			var open := smoothstep(0,.085,f)*(1.0-smoothstep(.085,.214,f))
			var meet := smoothstep(.44,.56,f)*(1.0-smoothstep(.56,Handling.SEAT,f))
			var seat := smoothstep(.617,.64,f)*(1.0-smoothstep(.64,.68,f))
			seat -= .14*smoothstep(.66,.68,f)*(1.0-smoothstep(.68,.72,f))
			turn = Vector3(.084,-.13,.31)*open + Vector3(.056,.075,-.14)*meet + Vector3(.052,.016,.078)*seat
			shift = Vector3(-.026,-.018,-.029)*open + Vector3(-.014,.01,.016)*meet + Vector3(.009,.014,-.01)*seat
		"inspecting":
			var f := clampf(w.state_t/w.INSPECT_TIME,0,1)
			var present := smoothstep(.015,.19,f)*(1.0-smoothstep(.38,.56,f))
			var roll := smoothstep(.4,.64,f)*(1.0-smoothstep(.81,.994,f))
			turn = Vector3(.064,.087,-.22)*present + Vector3(.037,-.08,.265)*roll
			shift = Vector3(-.015,.009,.021)*present + Vector3(.017,.007,-.012)*roll
	return Transform3D(Basis.from_euler(turn),shift)

## The survivor's palm is shorter than the source glove. Follow the original
## wrist between contacts, then seat the fitted fingers on each moving part.
func _contacts(w, frame: float) -> void:
	var m: Handling = w._handling
	var h := m.hands
	var magazine := 0.0
	var slide := 0.0
	match player.current_animation:
		"Equip":
			slide = 1.0 - smoothstep(12.0, 18.0, frame)
		"Reload", "Reload_Empty":
			magazine = smoothstep(15.0, 23.0, frame) * (1.0 - smoothstep(40.0, 49.0, frame))
			if player.current_animation == "Reload_Empty":
				slide = smoothstep(51.0, 59.0, frame) * (1.0 - smoothstep(67.0, 74.0, frame))
		"Inspect":
			magazine = smoothstep(3.0, 10.0, frame) * (1.0 - smoothstep(55.0, 62.0, frame))
			slide = smoothstep(65.0, 73.0, frame) * (1.0 - smoothstep(95.0, 104.0, frame))
	h.grasp = 0.0
	if magazine > 0.0:
		var inspecting := player.current_animation == "Inspect"
		h.load_grip = Handling.Hands.Resolver.load_pose(w.stack, "inspect_mag" if inspecting else "mag")
		var target := m.mag.transform * h.carry
		h.grasp = magazine
		if inspecting:
			var press := 1.0 - smoothstep(0.0, 0.075, m.mag.position.distance_to(m.rest.origin))
			target.origin += Vector3(-0.009, -0.044, 0.008) * press
			h.grasp *= 1.0 - press
			h.pinch = magazine * press
		else:
			var f: float = w.state_t / w.reload_total()
			var release := remap(f, .634, .656, Handling.SEAT, .656) if f < .656 else f
			target = m.release_palm(target, release)
			h.grasp *= 1.0 - smoothstep(.634, 0.688, f)
		h.left = h.left.interpolate_with(target, magazine)
	if slide > 0.0:
		# Seat the thumb and index finger on the rear serrations.
		var rack := m.action.transform * h.handle
		rack.origin.z -= 0.032
		h.left = h.left.interpolate_with(rack, slide)
		h.hook = slide
	h.hold *= 1.0 - maxf(slide, magazine)
