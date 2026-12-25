extends RefCounted
## Cosmetic state of one assembled first-person weapon. The weapon controller
## supplies the clock, event queue and actual magazine/action nodes.
const Hands := preload("res://scripts/player/weapon_hands.gd")
const Carry := preload("res://scripts/player/weapon_carry.gd")
const OUT := 0.18
const SEAT := 0.62
const CLOSE := 0.86
const SLIDE_TRAVEL := 0.035
const RETURN_TIME := 0.14
var hands: Hands
var carry: Carry
var id: String
var reload_pose: String
var mag: Node3D
var action: Node3D
var trigger: Node3D
var rest: Transform3D
var closed: Transform3D
var shell: bool
var pistol: bool
var palm_seat: bool
var _stack: ItemStack
var ak: bool
var rock: bool
var bolt: bool
var _closing_loaded := false
var _mode := ""
var _return_t := 0.0
var _last_left: Transform3D
var _last_right: Transform3D
var _last_weights: Vector4
var _last_hook := 0.0
var _last_seating := 0.0
var _left_velocity := Vector3.ZERO
var _right_velocity := Vector3.ZERO
var _exit_left := Vector3.ZERO
var _exit_right := Vector3.ZERO
var _pull := 0.0
var _stock_joint: Node3D
var _grip_joint: Node3D
var _fold := 0.0
var _holster_from := 0.0
var _travel := 0.0

func _init(stack: ItemStack, model: Node3D, motion_rig: Skeleton3D = null) -> void:
	id = stack.id
	reload_pose = stack.def().weapon.get("reload_pose", id)
	_stack = stack
	hands = Hands.new(stack, model, motion_rig)
	carry = Carry.new(id)
	pistol = id == "pistol_p9"
	palm_seat = stack.def().weapon.caliber in ["9mm", "45"]
	var pose: String = stack.def().weapon.get("pose", id)
	ak = pose == "rifle_ak47"
	rock = ak or pose == "rifle_galil"
	shell = stack.def().weapon.reload_style == "shell"
	bolt = stack.def().weapon.get("cycle_sfx", "") == "bolt" or id == "rifle_parallax"
	mag = model.get_node("Mag")
	action = model.get_node("Action")
	trigger = model.get_node_or_null("Trigger")
	rest = mag.transform
	closed = action.transform
	_travel = float(stack.def().weapon.get("action_travel", 0.0))
	if id == "smg_fmg9" and stack.parts.has("optic") and stack.parts.optic.id == "part_fmg_handle":
		_stock_joint = model.get_node("FoldingStock")
		_grip_joint = model.get_node("FoldingGrip")
		hands.profile.moving["FoldingStock"] = _stock_joint
		hands.profile.moving["FoldingGrip"] = _grip_joint
		hands.top_grip = Hands.Resolver.Pose.new()
		hands.top_grip.configure(FMG_HANDLE, 1)
		hands.top_grip.wrist = model.get_node("Optic").transform * hands.top_grip.wrist
	if pistol:
		_rest_slide()
	if id == "launcher_rook":
		# The Rook has an empty Mag socket. The sealed round is already a
		# game item. Attach its visual sleeve only to this camera model.
		var sleeve := ItemModels.build("ammo_rook")
		sleeve.rotation.y = PI * 0.5
		sleeve.position.y = -0.067
		mag.add_child(sleeve)
		mag.hide()

func _window(f: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, f) * (1.0 - smoothstep(c, d, f))

## Guide the top in, check the upward stroke briefly, then drive the base
## home. Both the animated P9 and the procedural exchanges land on SEAT.
static func palm_stroke(f: float) -> float:
	return 0.32 * smoothstep(0.55, 0.584, f) + 0.68 * smoothstep(0.586, SEAT, f)

static func palm_impact(f: float) -> float:
	return smoothstep(0.609, 0.628, f) * (1.0 - smoothstep(0.628, 0.675, f))

## The glove springs off the plate while the seated magazine stays put.
func release_palm(target: Transform3D, f: float) -> Transform3D:
	var bounce := _window(f, SEAT, 0.656, 0.658, 0.732)
	target.origin += rest.basis * Vector3(-0.018, -0.042, 0.009) * bounce
	target.basis = Basis(Vector3.RIGHT, -0.14 * bounce) * target.basis
	return target

func _arc(a: Transform3D, b: Transform3D, k: float, via: Vector3) -> Transform3D:
	var tr := a.interpolate_with(b, k)
	tr.origin += via * (4.0 * k * (1.0 - k))
	return tr

func state_pose(w) -> Array:
	if folding(w.state):
		return _fmg_pose(w)
	if w.state == "inspecting":
		return carry.inspect(clampf(w.state_t / w.INSPECT_TIME, 0.0, 1.0))
	if w.state == "clearing":
		var progress: float = w.state_t / maxf(0.05, w._clear_time)
		var reach := _window(progress, 0.0, 0.15, 0.79, 0.96)
		var pull := _window(progress,.16,.26,.275,.38) + _window(progress,.51,.68,.70,.79)
		var release := _window(progress,.28,.36,.375,.48) + _window(progress,.7,.77,.79,.88)
		var pos := Vector3(-.042,.084,.054)*reach + Vector3(-.012,-.021,.032)*(pull-.64*release)
		var rot := Vector3(.28,.39,.58 if rock else -.5)*reach + Vector3(-.09,-.045,.11)*(pull-release)
		return [pos,rot]
	if w.state == "pumping":
		var cycle := _window(w.state_t, 0.0, 0.11, 0.29, 0.52)
		var pull := _window(w.state_t,.06,.18,.215,.346)
		var close := _window(w.state_t,.24,.365,.39,.51)
		var travel := pull - .61*close
		return [Vector3(-.013,.023,.016)*cycle + Vector3(.009,-.014,.032)*travel,
			Vector3(.12,.12,.32 if bolt else -.14)*cycle + Vector3(-.078,.034,.058)*travel]
	if shell:
		return _loading_pose(w)
	var f := clampf(w.state_t / w.reload_total(), 0.0, 1.0)
	if pistol:
		return _mag_pose(f,w)
	var result := _ak_pose(f,w._reload_empty,w._ak != null and w._ak.alternate) if ak else _mag_pose(f,w)
	# Roll out to break the support grip, come back under the receiver
	# for extraction, then bring the well towards the returning hand.
	# Retain the AK and Galil lip pivots and each assembly's reach.
	var lead := _window(f,0,.063,.087 if w._reload_empty else .071,.166)
	var clear := _window(f,.083,.185,.385 if w._reload_empty else .347,.482 if w._reload_empty else .434)
	var hang := _window(f,.218,.327,.37,.464)
	var meet := _window(f,.429,.504,.537,.61)
	var hit := _window(f,.591,.621,.628,.695)
	var recover := _window(f,.653,.748,.764,.864)
	var settle := _window(f,.834,.905,.927,1.0)
	var leverage := .64 if rock or id.begins_with("lmg_") else 1.0
	if bolt or id == "launcher_rook":
		leverage = .39
	# Keep the receiver out at working distance. Rocking boxes need more
	# clearance on the first turn, and a loaded drum limits wrist rotation.
	var extend := _window(f,0,.15,.65,.83)
	result[0] += (Vector3(.028,-.066,-.063)*extend + Vector3(-.054,-.009,-.029)*lead
		+ Vector3(.002,-.045,-.035)*clear + Vector3(.027,-.046,.023)*hang
		+ Vector3(.016,-.024,.012)*meet + Vector3(-.016,-.042,-.024)*recover
		+ Vector3(.011,-.023,-.029)*settle)*leverage
	result[1] += (Vector3(-.134,-.232,.056)*extend + Vector3(.152,-.093,1.22)*lead
		+ Vector3(-.18,-.127,.58)*clear + Vector3(-.122,-.103,.303)*hang
		+ Vector3(.039,-.068,-.211)*meet + Vector3(-.02,.025,.102)*hit
		+ Vector3(-.143,-.11,.326)*recover + Vector3(-.109,.014,.13)*settle)*leverage
	return result

func _mag_pose(f: float, w) -> Array:
	var up := _window(f, 0.0, 0.165, 0.805 if w._reload_empty else 0.72, 0.98)
	var dip := _window(f, OUT, 0.342, 0.413, 0.563)
	var push := _window(f, 0.574, SEAT, SEAT, 0.687)
	var rack := _window(f, 0.638, 0.762, 0.83, 0.95) if w._reload_empty else 0.0
	var pos := Vector3(-0.015, 0.126, 0.111)
	var rot := Vector3(0.52, 0.354, -0.89)
	var turn := Vector3(-0.25, -0.23, 0.73)
	var shift := Vector3(0.022, -0.02, -0.092)
	match reload_pose:
		"pistol_p9":
			pos = Vector3(-0.049, 0.159, 0.104)
			rot = Vector3(0.42, 0.39, -0.76)
			# Keep the left-side release in view as the support hand returns.
			if w._reload_empty:
				up = _window(f, 0.0, 0.165, 0.868, 0.992)
			turn = Vector3(-0.21, 0.31, 0.35)
			shift = Vector3(-0.016, -0.012, -0.044)
		"rifle_mcx":
			pos = Vector3(-0.023, 0.136, 0.098)
			rot = Vector3(0.47, 0.49, -1.035)
			turn = Vector3(-0.27, -0.34, 0.79)
		"rifle_galil":
			pos = Vector3(-0.009, 0.137, 0.083)
			rot = Vector3(0.57, 0.28, -0.82)
			turn = Vector3(-0.29, -0.08, 0.91)
			shift = Vector3(-0.028, -0.019, -0.038)
		"smg_hornet":
			pos = Vector3(-0.026, 0.128, 0.116)
			rot = Vector3(0.47, 0.31, -0.79)
			turn = Vector3(-0.21, -0.14, 0.79)
			shift = Vector3(-0.018, -0.012, -0.022)
		"smg_vektor_m45":
			pos = Vector3(-0.011, 0.15, 0.094)
			rot = Vector3(0.54, 0.41, -1.045)
			turn = Vector3(-0.31, -0.23, 0.94)
			shift = Vector3(-0.036, -0.015, -0.039)
		"rifle_parallax":
			pos = Vector3(-0.092, 0.139, -0.104)
			rot = Vector3(0.31, 0.31, -1.035)
			turn = Vector3(-0.14, -0.22, 1.13)
			shift = Vector3(-0.037, -0.019, -0.045)
		"launcher_rook":
			var lift := _window(f, 0.0, 0.22, 0.683, 0.978)
			var swing := _window(f, 0.093, 0.401, 0.579, 0.842)
			return [Vector3(-0.09, 0.142, -0.052)*lift + Vector3(0.025,-0.018,-0.027)*swing + Vector3(-0.012,0,-0.019)*push,
				Vector3(0.18, 0.87, -0.38)*lift + Vector3(-0.096,0.265,-0.122)*swing + Vector3(0.015,0.046,0)*push]
	# Separate the shift under the magazine's weight from the seating impulse.
	pos = pos*up + Vector3(0.014,-0.02,-0.012)*dip + Vector3(0.004,0.014,-0.009)*push
	rot = rot*up + Vector3(-0.048,-0.07,-0.083)*dip + Vector3(0.034,0.006,0.029)*push
	if palm_seat:
		# The grip-fed FMG-9 brings the hand much closer to the lens.
		# Lift its long magazine into view for the catch and the return.
		if id == "smg_fmg9":
			pos += Vector3(-0.012, 0.086, -0.035) * _window(f, 0.025, 0.16, 0.68, 0.83)
		var impact := palm_impact(f)
		pos += Basis.from_euler(rot).y * (0.017 * impact)
		rot += Vector3(0.037, -0.009, 0.042) * impact
	return [pos + shift*rack, rot + turn*rack]

func _loading_pose(w) -> Array:
	var ev: Dictionary = w._reload_events[0] if not w._reload_events.is_empty() else {}
	var into := smoothstep(0.0, 0.247, w.state_t)
	var press := 0.0
	if ev.get("ev") == "shells_done":
		into *= smoothstep(0.042, 0.294, ev.t - w.state_t)
		press = smoothstep(0.19, 0.3, ev.t - w.state_t)
	elif not ev.is_empty():
		press = 1.0 - smoothstep(0.014, 0.145, ev.t - w.state_t)
		if w._shells_in > 0:
			press += 1.0 - smoothstep(0, 0.11, w.wdef.reload*w._reload_scale - (ev.t - w.state_t))
	var pos := Vector3(-0.057,0.083,0.05) if bolt else Vector3(-0.022,0.105,0.086)
	var rot := Vector3(0.295,0.272,0.78) if bolt else Vector3(0.47,0.298,-0.944)
	var load := -1.0 if bolt else 1.0
	var cast := _window(w.state_t,0,.092,.098,.234)
	var turn := _window(w.state_t,.06,.209,.216,.33)
	pos += Vector3(-.011,-.016,.022)*turn
	rot.z += .15*load*turn
	return [pos*into + Vector3(0,.017*load,-.013)*press + Vector3(.019,-.02,-.03)*cast,
		rot*into + Vector3(.043*load,-.026,.06*load)*press + Vector3(.076,-.078,-.3*load)*cast]

func _rest_slide() -> void:
	action.position.z = closed.origin.z + (SLIDE_TRAVEL if _stack.rounds == 0 else 0.0)

func reset() -> void:
	if _fold > 0.0:
		_fmg_fold(0.0)
	mag.transform = rest
	mag.visible = not shell and id != "launcher_rook"
	action.transform = closed
	if pistol:
		_rest_slide()
	hands.reset()
	_closing_loaded = false
	_mode = ""
	_return_t = 0.0
	_left_velocity = Vector3.ZERO
	_right_velocity = Vector3.ZERO

func cancel() -> void:
	if _mode.is_empty():
		return
	hands.resume_action()
	var free_left := not hands.left.is_equal_approx(hands.support)
	var free_right := not hands.right.is_equal_approx(hands.firing)
	var released := free_left or free_right
	if released:
		_last_left = hands.left
		_last_right = hands.right
		_last_weights = Vector4(hands.hold, hands.grasp, hands.pinch, hands.lift)
		_last_hook = hands.hook
		_last_seating = hands.seating
		# One wrist can already be planted while the other is returning.
		# Its last approach velocity must not push it through the grip.
		_exit_left = _left_velocity if free_left else Vector3.ZERO
		_exit_right = _right_velocity if free_right else Vector3.ZERO
	reset()
	if released:
		_return_t = RETURN_TIME

func parts(w, dt: float, pulled: bool) -> void:
	hands.resume_action()
	if _fold > 0.0 and w.state not in ["drawing", "holstering"]:
		_fmg_fold(0.0)
	# The slot change has already cancelled all gameplay events. Keep
	# the current contacts while the holster spring takes the gun away.
	if _mode == "reloading" and w.state == "holstering" and not ak:
		return
	var previous_left := hands.left.origin
	var previous_right := hands.right.origin
	var continuing: bool = _mode == w.state
	if bolt and shell and _mode == "reloading" and w.state == "pumping":
		# An empty top-load runs straight into the controller's cycle.
		# Keep the open bolt and right-hand contact across that boundary.
		_closing_loaded = true
		mag.hide()
	elif not _mode.is_empty() and _mode != w.state:
		cancel()
	# Let the shot tween finish its rearward stroke. Idle, inspection and
	# inventory changes use the actual magazine once that stroke is over.
	if pistol and w.state not in ["reloading", "clearing"] and (w._cycle_tween == null or not w._cycle_tween.is_valid()):
		_rest_slide()
	hands.reset()
	var frame: Transform3D = w.model.transform
	if w.player and w.player.remote:
		# No camera spring runs on a replica. Its hidden model stays lowered.
		frame = Transform3D(Basis.IDENTITY, w.HIP_POS)
	if w.state in ["reloading", "clearing", "inspecting", "pumping"]:
		_mode = w.state
		if w.state_t >= RETURN_TIME:
			_return_t = 0.0
		match w.state:
			"reloading":
				if shell:
					_feed(w, frame)
				else:
					var f := clampf(w.state_t / w.reload_total(), 0.0, 1.0)
					if id == "launcher_rook":
						_sleeve(frame, f)
					elif ak:
						_ak_exchange(frame, f, w._reload_empty)
					else:
						_exchange(frame, f, w._reload_empty)
			"pumping":
				if bolt:
					_cycle_bolt(w.state_t)
				else:
					var pump := _window(w.state_t, 0.026, 0.2, 0.237, 0.38)
					action.position.z = closed.origin.z + 0.09 * pump
					hands.left.origin += action.position - closed.origin
			"clearing":
				var t: float = w.state_t / maxf(w._clear_time, 0.05)
				var contact := _window(t, 0.02, 0.17, 0.77, 0.96)
				var back := _window(t, 0.19, 0.28, 0.29, 0.36) + _window(t, 0.53, 0.7, 0.71, 0.77)
				if id == "launcher_rook":
					hands.hold = 1.0 - contact
					hands.left.origin += Vector3(-0.06, -0.04, 0.1) * contact
				elif shell and not bolt:
					action.position.z = closed.origin.z + 0.065 * back
					hands.left.origin += action.position - closed.origin
				elif pistol:
					# Clear in two distinct strokes, letting go between them.
					var phase := t if t < 0.45 else t - 0.45
					_pistol_rack(smoothstep(0.01, 0.16, phase), smoothstep(0.17, 0.26, phase),
						clampf(inverse_lerp(0.26, 0.304, phase), 0.0, 1.0), smoothstep(0.277, 0.31, phase))
					_recover_support(smoothstep(0.302, 0.45, phase))
				elif bolt:
					var lift := _window(t, 0.17, 0.19, 0.36, 0.405) + _window(t, 0.48, 0.53, 0.77, 0.81)
					_bolt_stroke(_window(t, 0.02, 0.17, 0.81, 0.96), lift, back)
				else:
					_handle(contact, back)
			"inspecting":
				if pistol:
					var release := _window(w.state_t / w.INSPECT_TIME, 0.01, 0.165, 0.73, 0.96)
					hands.hold = 1.0 - smoothstep(0.0, 0.55, release)
					# A released wrist rests below the camera independently of
					# the inspection roll. Do not drag it around with the pistol.
					var free := hands.support
					free.origin += w.HIP_POS + Vector3(-0.21, -0.27, 0)
					hands.left = _arc(hands.support, frame.affine_inverse() * free,
						release, Vector3(-0.06, -0.035, 0))
	# Inspect can go straight into a reload, without a single idle frame.
	# Blend toward the incoming wrist targets, including their finger poses.
	if _return_t > 0.0:
		_return_t = maxf(0.0, _return_t - dt)
		var k := smoothstep(0.0, RETURN_TIME, _return_t)
		# The Hermite tangent retains incoming velocity on the first frame
		# of a cancel and dies out before the next constrained contact.
		var tangent := (RETURN_TIME - _return_t) * pow(_return_t / RETURN_TIME, 2)
		hands.left = hands.left.interpolate_with(_last_left, k)
		hands.right = hands.right.interpolate_with(_last_right, k)
		hands.left.origin += _exit_left * tangent
		hands.right.origin += _exit_right * tangent
		hands.hold = lerpf(hands.hold, _last_weights.x, k)
		hands.grasp = lerpf(hands.grasp, _last_weights.y, k)
		hands.pinch = lerpf(hands.pinch, _last_weights.z, k)
		hands.lift = lerpf(hands.lift, _last_weights.w, k)
		hands.hook = lerpf(hands.hook, _last_hook, k)
		hands.seating = lerpf(hands.seating, _last_seating, k)
	if continuing and dt > 0.0:
		_left_velocity = ((hands.left.origin - previous_left) / dt).limit_length(4.0)
		_right_velocity = ((hands.right.origin - previous_right) / dt).limit_length(4.0)
	_pull = move_toward(_pull, 1.0 if pulled and w.state == "idle" else 0.0, 16.0 * dt)
	hands.trigger = _pull
	if trigger:
		trigger.rotation.x = deg_to_rad(-18.0) * smoothstep(0.55, 1.0, _pull)

	if folding(w.state):
		_fmg_fold(fold_progress(w), w.state == "holstering")
		_fmg_hands(1.0 - _fold, frame)

# Right wrist relative to the fitted sight handle, then thumb through pinky.
# The four fingers curl through the opening with the thumb on the right wall.
const FMG_HANDLE := [
	Vector3(0.0558055, 0.097, 0.0430013), Quaternion(0.525107, -0.361824, 0.6493019, 0.4144311),
	Quaternion(0.5032304, -0.1506022, 0.4170594, 0.7417139), Quaternion(-0.0544182, -0.2068751, 0.1323347, 0.9678476), Quaternion(0.3737274, -0.0786861, 0.0097137, 0.9241439),
	Quaternion(0.5312529, 0.2599464, 0.282023, 0.7554212), Quaternion(0.4368097, 0.015498, 0.4128989, 0.7990442), Quaternion(0.2696538, -0.0648288, 0.1937011, 0.9410441),
	Quaternion(0.5640792, -0.2540736, -0.0524001, 0.7839104), Quaternion(0.4887147, -0.0226679, -0.3093908, 0.8154271), Quaternion(0.2874147, 0.0432439, -0.1658101, 0.9423533),
	Quaternion(-0.1154172, 0.8850406, 0.4508725, 0.0097982), Quaternion(-0.5369343, 0.0960155, -0.2415337, 0.8025858), Quaternion(-0.3712407, -0.0508108, -0.1787973, 0.9097418),
	Quaternion(0.1777755, 0.4418616, 0.1934613, 0.8577453), Quaternion(0.179902, 0.0696006, 0.5193376, 0.832514), Quaternion(0.0601359, 0.0210071, 0.4179823, 0.9062192),
]

func folding(state: String) -> bool:
	return _stock_joint != null and (state == "drawing" or (state == "holstering" and _mode != "reloading"))

const FMG_CARRY_ROT := Vector3(-0.46, -1.23, -0.43)

func _fmg_pose(w) -> Array:
	# Raise the folded case, flick it forward about the handle, then draw
	# the stock in as the right hand drops to the firing grip.
	var f := 1.0 - fold_progress(w)
	var low := 1.0 - smoothstep(0.0, 0.105 if w.state == "drawing" else 0.37, f)
	var flick := smoothstep(0.16, 0.32, f)
	var catch := smoothstep(0.33, 0.56, f)
	var out := 1.0 - smoothstep(0.51, 0.86, f)
	var turn := FMG_CARRY_ROT + Vector3(0.64, -0.09, 0.19) * flick
	turn += Vector3(-0.33, 0.97, -0.30) * catch
	var pivot := Vector3(0, 0.075, -0.038)
	var hand := Vector3(0.09, -0.078, -0.27) + Vector3(-0.015, 0.099, -0.107) * flick
	hand += Vector3(0.050, -0.118, -0.017) * catch
	var offset: Vector3 = hand - Basis.from_euler(turn) * pivot - w.HIP_POS
	return [offset * out + w._LOWERED_POS * low, turn * out]

func fold_progress(w) -> float:
	if w.state == "drawing":
		return 1.0 - clampf(w.state_t / w.draw_time(), 0.0, 1.0)
	if w.state == "holstering":
		# Reverse immediately from the last draw sample. A second slot
		# request can restart the swap clock while already holstering.
		var stow := lerpf(_holster_from, 1.0, clampf(w.state_t / w.SWAP_TIME, 0.0, 1.0))
		return maxf(_fold, stow)
	return 0.0

func _fmg_fold(amount: float, holstering := false) -> void:
	_fold = amount
	if not holstering:
		_holster_from = amount
	# Stow the magazine in the lower shell before the butt closes over it.
	# Both transforms are absolute so a reversed draw cannot accumulate drift.
	_stock_joint.rotation.x = PI * smoothstep(0.50, 0.78, amount)
	var angle := 1.84 * smoothstep(0.45, 0.67, amount)
	_grip_joint.rotation.x = angle
	var hinge := _grip_joint.position
	var turn := _grip_joint.basis
	mag.transform = Transform3D(turn, hinge - turn * hinge) * rest

func _fmg_hands(f: float, frame: Transform3D) -> void:
	# Let the stock swing past before the support palm catches the front.
	var reach := smoothstep(0.33, 0.57, f)
	var free := Transform3D(hands.support.basis, Vector3(-0.135, -0.438, -0.323))
	hands.left = _arc(frame.affine_inverse() * free, hands.support, reach, Vector3(-0.136, -0.01, -0.081))
	hands.hold = smoothstep(0.45, 0.57, f)
	# Unhook the fingers, clear the posts and come down outside the receiver.
	var release := smoothstep(0.56, 0.69, f)
	var transfer := smoothstep(0.62, 0.98, f)
	var high := hands.top_grip.wrist.translated(Vector3.UP * (0.057 * release))
	hands.right = _arc(high, hands.firing, transfer, Vector3(0.146, 0.085 - 0.18 * transfer, 0.075))
	hands.handle_phase = f
	hands.lift = 1.0 - smoothstep(0.82, 0.98, f)

func _ak_pose(f: float, empty: bool, alternate: bool) -> Array:
	# Lead with the muzzle, then let the stock sink as the weight comes off.
	var present := _window(f, 0.0, 0.174, 0.638, 0.818 if empty else 0.94)
	var roll := _window(f, 0.026, 0.19, 0.615, 0.787 if empty else 0.879)
	var settle := _window(f, 0.181, 0.34, 0.43, 0.566)
	var seat := _window(f, 0.57, SEAT, SEAT, 0.683)
	var pos := Vector3(-0.006, 0.118, 0.121) * present
	var rot := Vector3(0.585 * present, 0.169 * present, -0.89 * roll)
	# Stand the rifle up while the hand is below frame. Turn the opening
	# back toward the viewer just ahead of the returning magazine.
	pos += Vector3(0.031, -0.03, -0.021) * settle + Vector3(0.002, 0.011, -0.012) * seat
	rot += Vector3(0.004, -0.22, -0.164) * settle + Vector3(0.044, 0, 0.038) * seat
	if empty:
		# Give the right wrist room after the support hand takes the weight.
		var turn := _window(f, 0.659, 0.782, 0.865, 0.974)
		pos += Vector3(-0.095, 0.094, 0.046) * turn
		rot += Vector3(0.195, -0.068, 0.74) * turn
	elif alternate:
		pos += Vector3(-0.027, 0.014, -0.02) * settle
		rot += Vector3(-0.12, 0.11, -0.23) * settle
	return [pos, rot]

# Front lip measured in the assembled magazine mesh, relative to Mag.
const AK_LIP := Vector3(0, 0.011, -0.0385)

func _ak_exchange(weapon: Transform3D, f: float, empty: bool) -> void:
	var unlock := smoothstep(OUT, 0.241, f)
	var lock := smoothstep(0.556, SEAT, f)
	var angle := (0.35 * unlock + 0.06 * smoothstep(0.236, 0.298, f)) * (1.0 - lock)
	var away := _window(f, 0.234, 0.315, 0.463, 0.556)
	var low := _window(f, 0.26, 0.372, 0.39, 0.521)
	var pivot := Basis(Vector3.RIGHT, angle)
	# Rotate about the front lip while it is touching the receiver. The
	# departing magazine rolls outward and the fresh one approaches lower.
	var held := Transform3D(pivot * rest.basis, rest * AK_LIP - pivot * rest.basis * AK_LIP)
	held.origin += Vector3(-0.006, -0.094, 0.025) * away
	var pouch := Transform3D(Basis.from_euler(Vector3(0.27, -0.28, -0.25)) * rest.basis,
		weapon.affine_inverse() * Vector3(-0.183, -0.463, -0.274))
	var arc := Vector3(-0.088, -0.022, -0.035) if f < 0.38 else Vector3(-0.05, 0.0, 0.041)
	mag.transform = _arc(held, pouch, low, arc)
	mag.visible = true
	var grab := smoothstep(0.012, 0.154, f)
	var back := smoothstep(0.64, 0.746 if empty else 0.889, f)
	var carry := mag.transform * hands.carry
	hands.left = _arc(hands.support, carry, grab * (1.0 - back), Vector3(-0.066, -0.025, -0.042))
	hands.hold = 1.0 - smoothstep(0.0, 0.51, grab) * (1.0 - smoothstep(0.48, 1.0, back))
	hands.grasp = _window(f, 0.086, 0.165, 0.638, 0.713)
	hands.grasp *= 1.0 - _window(f, 0.332, 0.375, 0.39, 0.445)
	if empty:
		var reach := _window(f, 0.746, 0.807, 0.833, 0.972)
		var pulled := closed
		pulled.origin += Vector3.BACK * (0.075 * smoothstep(0.807, 0.833, f))
		# Let go at the back of the stroke. The spring closes the action
		# while the hand peels away from the side and returns to the grip.
		action.position = pulled.origin.lerp(closed.origin, smoothstep(0.837, CLOSE, f))
		hands.right = _arc(hands.firing, pulled * hands.reload_handle, reach, Vector3(0.049, 0.021, 0.008))
		hands.lift = reach * (1.0 - 0.43 * smoothstep(0.833, 0.86, f))

# Front edge of the Galil box in Mag space. Its socket sits lower than
# the AK socket, so the two rotations have different centres.
const GALIL_LIP := Vector3(0, 0.047, -0.042)

func _exchange(weapon: Transform3D, f: float, empty: bool) -> void:
	var drop := empty and (pistol or reload_pose in ["rifle_m16_service", "rifle_mcx"])
	# The retained magazine follows the third-person wrist at the pouch.
	# The discarded one continues on its own fall trajectory.
	hands.pouch_exchange = reload_pose == "rifle_mcx"
	hands.pouch_magazine = hands.pouch_exchange and (not drop or f >= 0.38)
	var long_mag := id == "smg_vektor_m45"
	var take := smoothstep(0.014, 0.331 if drop else 0.153, f)
	var dip := _window(f, .241, .348, .398, .535 if rock else .55)
	var clear := _window(f, OUT, .252, .559, SEAT)
	if palm_seat and f >= 0.55:
		clear = 1.0 - palm_stroke(f)
	var path := Vector3(0, -0.092, -0.008)
	if pistol:
		path = Vector3(0,-0.094,0.035)
	elif long_mag:
		path = Vector3(0,-0.107,-0.018)
	elif bolt:
		path = Vector3(0,-0.09,0.019)
	elif id == "smg_hornet":
		path = Vector3(0,-0.079,0.002)
	var carried := rest
	carried.origin += path * clear
	if rock:
		var tilt := Basis(Vector3.RIGHT, 0.367 * _window(f, OUT, 0.234, 0.551, SEAT))
		carried.basis = tilt * rest.basis
		carried.origin = rest * GALIL_LIP - carried.basis * GALIL_LIP
		carried.origin += Vector3(-0.004,-0.087,0.019) * _window(f, 0.234, 0.29, 0.462, 0.551)
	var low := weapon.affine_inverse() * Vector3(-0.157, -0.414 if not bolt else -0.481, -0.226)
	var pouch := Transform3D(Basis.from_euler(Vector3(0.152,-0.19,-0.24)) * rest.basis, low)
	# The incoming stroke takes a shorter inside line than extraction.
	var arc := Vector3(-0.074,-0.011,-0.025) if f < 0.373 else Vector3(-0.041,0.009,0.026)
	# Lead the palm with the top of the box on the way up. The twist
	# clears before contact, so the magazine still seats on its own axis.
	var turn := _window(f,.396,.444,.464,.539)
	arc.x -= .026 * turn
	carried = _arc(carried, pouch, dip, arc)
	carried.basis = Basis.from_euler(Vector3(-.23,.16,.32)*turn) * carried.basis
	mag.transform = carried
	mag.visible = true
	if drop and f < 0.38:
		# The old magazine follows the well until free. In camera space it
		# then falls down, even with the receiver canted across the screen.
		var fall := smoothstep(OUT, 0.252, f)
		var free := clampf((f - 0.224) / 0.143, 0.0, 1.0)
		mag.transform = rest
		mag.position += path * fall + weapon.basis.inverse() * Vector3(-0.093*free,-0.6*free*free,0.025*free)
		mag.basis = Basis(Vector3.RIGHT, 0.67*free*free) * rest.basis
		mag.visible = free < 1.0
		carried = pouch

	# Short magazines run out of exposed sidewall. Let the fingers roll
	# under the base only as the well closes over their carry contacts.
	if hands.seat_grip:
		hands.seating = 1.0 - smoothstep(0.005, 0.085, carried.origin.distance_to(rest.origin))
	var fresh := carried * hands.carry
	hands.grasp = _window(f, 0.291 if drop else 0.098, 0.378 if drop else 0.168, 0.646, 0.716)
	if not drop:
		hands.grasp *= 1.0 - _window(f, 0.314, 0.362, 0.384, 0.44)
	if palm_seat and f >= SEAT:
		fresh = release_palm(fresh, f)
		hands.grasp = 1.0 - smoothstep(SEAT, 0.688, f)
	hands.left = _arc(hands.support, fresh, take, Vector3(-0.072,-0.041,0.0))
	hands.hold = 1.0 - smoothstep(0, 0.51, take)
	var recover := smoothstep(0.661, 0.92, f)
	if empty and bolt:
		recover = smoothstep(0.65, 0.757, f)
		var lever := _window(f, 0.757, 0.799, 0.864, 0.984)
		_bolt_stroke(lever, _window(f, 0.799, 0.812, 0.848, CLOSE),
			_window(f, 0.81, 0.83, 0.834, 0.852))
	elif pistol:
		action.transform = closed
		if empty:
			# Hold open through seating. Only the thumb moves once the palm
			# returns to the grip. Close on the existing bolt sound cue.
			recover = smoothstep(0.646, 0.789, f)
			var loaded := _stack.rounds > 0
			var release := smoothstep(0.835, CLOSE, f) if loaded else 0.0
			action.position.z += SLIDE_TRAVEL * (1.0 - release)
			hands.slide_ready = _window(f, 0.736, 0.79, 0.91, 0.966)
			if loaded:
				hands.slide_press = _window(f, 0.791, 0.835, 0.86, 0.91)
	elif empty:
		_reload_action(f)
		recover = smoothstep(0.842, 0.991, f)
	_recover_support(recover)

func _recover_support(recover: float) -> void:
	hands.left = _arc(hands.left, hands.support, recover, Vector3(-0.047,-0.036,0))
	hands.hold += (1.0 - hands.hold) * smoothstep(0.43, 1.0, recover)

func _pistol_rack(reach: float, pull: float, release: float, close: float) -> void:
	# The hand continues back and out from the rear serrations while the
	# spring returns the slide. Only the slide follows the closing track.
	var drawn := closed
	drawn.origin.z += SLIDE_TRAVEL * pull
	action.position = drawn.origin.lerp(closed.origin, close)
	hands.left = _arc(hands.left, drawn * hands.handle, reach, Vector3(-0.069, 0.012, 0.018))
	# Ease the wrist here. Each finger already eases its own release in WeaponHands.
	hands.left.origin += Vector3(-0.029, 0.012, 0.024) * smoothstep(0.0, 1.0, release)
	hands.hold *= 1.0 - reach
	hands.hook = reach * (1.0 - release)

func _reload_action(f: float) -> void:
	# Keep the fingers on the moving control through the pull. Let them
	# open and travel outside the receiver while the mechanism closes.
	var reach := smoothstep(0.646, 0.79, f)
	var travel := _travel if _travel > 0.0 else (0.072 if rock else 0.055)
	var pull := smoothstep(0.79, 0.831, f)
	var pulled := closed
	pulled.origin.z += travel * pull
	action.position = pulled.origin.lerp(closed.origin, smoothstep(0.838, CLOSE, f))
	var via := Vector3(-0.071,0.006,0.013)
	if id.begins_with("smg") or rock:
		via = Vector3(-0.059,0.012,-0.046)
	hands.left = _arc(hands.left, pulled * hands.handle, reach, via)
	hands.left.origin.x -= 0.036 * smoothstep(0.831, 0.873, f)
	hands.hook = reach * (1.0 - smoothstep(0.831, 0.883, f))

func _over_receiver(a: Basis, b: Basis, k: float) -> Basis:
	# The two short rotations through a palm-in posture unwind the wrist
	# on the same side of the receiver in both directions.
	var mid := hands.carry.basis
	return a.slerp(mid, k).slerp(mid.slerp(b, k), k)

func _handle(k: float, back: float) -> void:
	action.transform = closed
	action.position.z += (_travel if _travel > 0.0 else 0.055) * back
	var grab := action.transform * hands.handle
	var via := Vector3(-0.075, 0.0, 0.0)
	if ak:
		via = Vector3(-0.072, 0.119, -0.048)
	var start := hands.left
	hands.left = _arc(start, grab, k, via)
	if ak and start.is_equal_approx(hands.support):
		hands.left.basis = _over_receiver(start.basis, grab.basis, k)
	hands.hold *= 1.0 - k
	hands.hook = k

func _cycle_bolt(t: float) -> void:
	# Keep the back stop and forward impact on the existing 0.20/0.38 s cues.
	var take := 1.0 - smoothstep(0.47, 0.702, t)
	var lift := 1.0 - smoothstep(0.38, 0.465, t)
	var draw := 1.0 - smoothstep(0.249, 0.38, t)
	if not _closing_loaded:
		take *= smoothstep(0.0, 0.098, t)
		lift *= smoothstep(0.098, 0.148, t)
		draw *= smoothstep(0.148, 0.2, t)
	_bolt_stroke(take, lift, draw)

func _bolt_stroke(take: float, lift: float, draw: float) -> void:
	action.transform = closed
	if id in ["rifle_m200", "rifle_l115a3"]:
		# Imported origins are at the lever centre. Roll around the shaft.
		var shaft := Vector3(0, 0, closed.origin.z)
		action.basis = Basis(Vector3.BACK, lift * 0.88)
		action.position = shaft + action.basis * (closed.origin - shaft)
	elif id == "rifle_rem700":
		# The original Action socket sits above the centre of the shaft.
		# Turn about the shaft so it stays concentric with the fixed bridge.
		var axis := Vector3.DOWN * closed.origin.y
		action.rotate_z(lift * 0.77)
		action.position += axis - action.basis * axis
	else:
		action.rotate_z(lift * 0.42)
	action.position.z += draw * (0.061 if id == "rifle_parallax" else 0.086)
	var grasp := action.transform * hands.handle
	hands.right = _arc(hands.firing, grasp, take, Vector3(0.048, 0.0, 0.0))
	hands.lift = take

func _feed(w, frame: Transform3D) -> void:
	if w._reload_events.is_empty():
		return
	var ev: Dictionary = w._reload_events[0]
	var done: bool = ev.ev == "shells_done"
	var first: bool = w._shells_in == 0
	var duration: float = (w.wdef.reload_start if first else w.wdef.reload) * w._reload_scale
	var f := 1.0 if done else clampf(1.0 - (ev.t-w.state_t)/duration, 0.0, 1.0)
	var out := smoothstep(0.014, 0.29, 0.3 - (ev.t-w.state_t)) if done else 0.0
	var reach := smoothstep(0.0, 0.47, f) if first else 1.0
	var dip := _window(f, 0.0, 0.382, 0.397, 0.866)
	if first:
		dip = 1.0 - smoothstep(0.437, 0.89, f)
	var press := smoothstep(0.764, 1.0, f)
	var port := Vector3(-0.017,0.058,-0.009) if bolt else Vector3(-0.011,-0.099,-0.033)
	var end := Vector3(0,0.007,-0.033) if bolt else Vector3(0,-0.054,-0.115)
	var bearing := port.lerp(end, press)
	if f < 0.39 and not first:
		bearing = end
	# Each trip starts at the previous round's last contact. Open the hand
	# on withdrawal and close around the next round below the lower edge.
	var pocket := Vector3(-0.024,-0.411,-0.37) if first else Vector3(-0.066,-0.344,-0.29)
	var low: Vector3 = frame.affine_inverse() * pocket
	var via := Vector3(-0.078,0.031,0.008) if bolt else Vector3(-0.048,-0.023,0.012)
	var turn := Basis(Vector3.FORWARD, 1.44 if bolt else 0.0)
	var target := Transform3D(turn * rest.basis, bearing)
	var pouch := Transform3D(Basis.from_euler(Vector3(-0.167,0.11,-0.31))*target.basis, low)
	mag.transform = _arc(target, pouch, dip, via)
	mag.visible = not done and f >= (0.47 if first else 0.391)
	if bolt:
		# Open once, then keep the rifle supported between rounds. On a
		# top-up the final withdrawal also has to close and lower the handle.
		var start := f if first else 1.0
		var finish: float = 0.3 - (ev.t - w.state_t) if done else 0.0
		var take := _window(start, 0.0, 0.22, 0.51, 0.84) + smoothstep(0.0, 0.095, finish)
		var lift := smoothstep(0.22, 0.335, start)
		var draw := smoothstep(0.335, 0.505, start)
		if not w._reload_empty:
			draw *= 1.0 - smoothstep(0.095, 0.166, finish)
			lift *= 1.0 - smoothstep(0.166, 0.21, finish)
			take *= 1.0 - smoothstep(0.21, 0.265, finish)
		_bolt_stroke(take, lift, draw)
	var grip := mag.transform
	if bolt:
		# Roll the thumb over the round as the fingers let go. Keep the
		# other four fingers outside the wood on the left of the port.
		var roll := smoothstep(0.796, 0.94, f)
		if not first and f < 0.39:
			roll = 1.0 - smoothstep(0.0, 0.19, f)
		grip.basis = Basis(Vector3.FORWARD, 0.96 * roll) * grip.basis
		grip.origin += Vector3(-0.029, 0.007, 0.022) * roll
	var carry := grip * hands.carry
	hands.left = _arc(hands.support, carry, reach * (1.0-out), Vector3(-0.068,-0.015,-0.02))
	hands.hold = 1.0 - reach * (1.0 - out)
	hands.grasp = _window(f, 0.149, 0.47 if first else 0.391, 0.796, 1.0)
	hands.pinch = maxf(press, 0.0 if first else 1.0 - smoothstep(0.0,0.235,f)) * (1.0 - out)

func _sleeve(weapon: Transform3D, f: float) -> void:
	var take := smoothstep(0.015, 0.194, f)
	var rise := smoothstep(0.204, 0.487, f)
	var seat := smoothstep(0.447, SEAT, f)
	var back := smoothstep(0.656, 0.948, f)
	var start := weapon.affine_inverse() * Vector3(-0.167,-0.667,-0.35)
	# Lift the sleeve under the receiver, then take it past the right
	# edge of the player camera before the part changes visibility.
	var ready := Vector3(-0.049,-0.16,0.014)
	var rear := Vector3(-0.082,-0.102,0.716)
	var tilt := 1.0 - smoothstep(0.344, 0.551, f)
	mag.basis = Basis.from_euler(Vector3(0.178, -0.202, -0.134)*tilt) * Basis(Vector3.FORWARD, 0.77) * rest.basis
	mag.position = start.lerp(ready, rise).lerp(rear, seat)
	mag.position.x -= 0.057 * sin(PI*rise)
	mag.visible = f >= 0.19 and f < SEAT
	hands.left = _arc(hands.support, mag.transform * hands.carry, take * (1.0-back), Vector3(-0.104,-0.075,0))
	hands.hold = 1.0 - smoothstep(0.0,0.57,take) * (1.0-smoothstep(0.49,1.0,back))
	hands.grasp = _window(f, 0.116, 0.191, SEAT, 0.705)
