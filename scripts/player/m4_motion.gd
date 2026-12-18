extends RefCounted
## Cransh's 25 Hz shot and walk tracks, plus camera-space reloads.
const TAKE := preload("res://assets/weapons/m4/cransh.res")
var shot_time := 1.0
var shot_weight := 0.0
var wrist := Transform3D.IDENTITY
var mag: Node3D
var spare: Node3D
var rest: Transform3D
var support: Vector3
var contact_weight := 0.0
const FingerPose := preload("res://scripts/player/view_fingers.gd")
const FingerProfile := preload("res://scripts/player/m4_finger_poses.gd")
var fingers := FingerPose.new(FingerProfile.POSES)
var action: Node3D
var action_rest: Vector3
var _reloading := false
var _last_reload := Transform3D.IDENTITY

# Front sight tracked at 5% intervals in the two reference takes (640 x 360).
# Only the unobstructed middle of each lift is used. Entry and exit follow hip pose.
const TACTICAL := [Vector2(340,116),Vector2(344,113),Vector2(344,110),Vector2(338,108),
	Vector2(341,104),Vector2(349,100),Vector2(341,103),Vector2(334,105),Vector2(331,106),
	Vector2(332,110),Vector2(347,110),Vector2(358,122),Vector2(356,128),Vector2(351,128),Vector2(347,129)]
const EMPTY := [Vector2(338,107),Vector2(337,92),Vector2(342,80),Vector2(341,80),
	Vector2(335,87),Vector2(329,95),Vector2(330,103),Vector2(330,108),Vector2(329,112),
	Vector2(331,115),Vector2(335,119),Vector2(340,114),Vector2(330,120)]

func _init(model: Node3D) -> void:
	action = model.get_node("Action")
	action_rest = action.position
	mag = model.get_node("Mag")
	rest = mag.transform
	support = model.get_node("GripL").position if model.has_node("GripL") else Vector3(0, -0.0324, -0.2683)
	spare = mag.duplicate(0)
	spare.name = "ReloadSpare"
	spare.hide()
	model.add_child(spare)

func _sample(track: int, frame: float) -> Transform3D:
	var t := (frame - 1.0) / 25.0
	return Transform3D(Basis(TAKE.rotation_track_interpolate(track + 1, t)),
		TAKE.position_track_interpolate(track, t))

func movement(time: float, hip: float, holster := -1.0) -> Transform3D:
	if _reloading:
		if holster >= 0.0:
			# Keep the partly exchanged magazine with the hand on the way
			# down. The player's holster spring supplies the rest of the turn.
			var down := Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, -0.18, 0))
			return _last_reload.interpolate_with(down, smoothstep(0.0, 0.96, holster))
		reset_reload()
	var frame := 146.0 + fposmod(time * 25.0, 33.0)
	return Transform3D.IDENTITY.interpolate_with(_sample(0, frame), hip)

func shot(dt: float) -> Transform3D:
	shot_time += dt
	if shot_time >= 0.48:
		return Transform3D.IDENTITY
	return Transform3D.IDENTITY.interpolate_with(_sample(0, 1.0 + shot_time * 25.0), shot_weight)

func _sight_turn(f: float, empty: bool, pose: Transform3D) -> Basis:
	var samples := EMPTY if empty else TACTICAL
	var last := samples.size()-1
	var k := clampf(f*20.0-(2 if empty else 3),0,last)
	var i := mini(int(k),last-1)
	var pixel: Vector2 = samples[i].cubic_interpolate(samples[i+1],samples[maxi(i-1,0)],
		samples[mini(i+2,last)],k-i)
	if not empty:
		# Short dip at 10.85 s, between the regular samples.
		pixel += Vector2(-8,3)*smoothstep(0.55,0.578,f)*(1.0-smoothstep(0.578,0.60,f))
	# Intersect the camera ray with the sphere swept by the front sight.
	var ray := Vector3(pixel.x-320,180-pixel.y,-180/tan(deg_to_rad(40))).normalized()
	var pivot := PlayerWeapons.HIP_POS + pose.origin
	var sight := pose.basis*Vector3(0,0.085,-0.43)
	var along := ray.dot(pivot)
	var depth := along+sqrt(maxf(0,sight.length_squared()-pivot.length_squared()+along*along))
	var correction := Quaternion(sight.normalized(),(ray*depth-pivot).normalized())
	var amount := smoothstep(0.035,0.10 if empty else 0.15,f)*(1.0-smoothstep(0.70 if empty else 0.85,0.81 if empty else 0.94,f))
	return Basis(Quaternion.IDENTITY.slerp(correction,amount))*pose.basis

func reset_reload() -> void:
	contact_weight = 0.0
	_reloading = false
	_last_reload = Transform3D.IDENTITY
	wrist = Transform3D.IDENTITY
	fingers.reset()
	spare.hide()
	spare.transform = rest
	mag.show()
	mag.transform = rest
	action.position = action_rest

func reload_pose(progress: float, empty: bool) -> Transform3D:
	var f := clampf(progress, 0.0, 1.0)
	_reloading = true
	action.position = action_rest
	var raised := smoothstep(0.0, 0.15 if empty else 0.17, f)
	var lower := smoothstep(0.81 if empty else 0.83, 0.995, f)
	var weight := raised * (1.0 - lower)
	var turn := smoothstep(0.015, 0.155, f) * (1.0 - smoothstep(0.79 if empty else 0.82, 0.965, f))
	var p := Vector3(-0.009,0.123,0.159) if empty else Vector3(-0.028,0.11,0.14)
	var rot := Vector3(0.465,0.498,-0.84) if empty else Vector3(0.51,0.32,-0.77)
	var draw := smoothstep(0.18,0.343,f) * (1.0-smoothstep(0.42,0.551,f))
	var push := smoothstep(0.584,SEAT,f) * (1.0-smoothstep(SEAT,0.691,f))
	var roll := smoothstep(0.7,0.82,f) * (1.0-smoothstep(0.82,0.965,f))
	p = p*weight + Vector3(0.016,-0.017,-0.009)*draw + Vector3(0.007,0.013,-0.005)*push
	rot = rot*turn + Vector3(-0.043,0.027,-0.073)*draw + Vector3(0.027,0.0,-0.019)*push
	if empty:
		p += Vector3(-0.036,-0.018,-0.038)*roll
		rot += Vector3(-0.105,-0.21,0.19)*roll
	var pose := Transform3D(Basis.from_euler(rot),p)
	pose.basis = _sight_turn(f,empty,pose)
	_exchange(f, empty, Transform3D(pose.basis, PlayerWeapons.HIP_POS + p))
	_last_reload = pose
	return pose

const OUT := 0.18
const SEAT := 0.62
const STRIP_GRIP := Vector3(-0.035, -0.151, 0.031)
const INSERT_GRIP := Vector3(-0.033, -0.134, 0.056)
# Wrist with the thumb pad on the receiver's ribbed catch and the other
# fingers curled outside the magazine well.
const CATCH_GRIP := Vector3(-0.074, -0.0445, 0.0335)
const WRIST_OFFSET := Vector3(-0.045, -0.045, 0.06)

func _exchange(f: float, empty: bool, weapon: Transform3D) -> void:
	# A single hand owns one magazine at a time. The change of grip happens
	# below the camera, with the receiver still free to move above it.
	var pull := smoothstep(OUT, 0.269, f)
	var lower := smoothstep(0.235, 0.352, f)
	var rise := smoothstep(0.39, 0.568, f)
	var align := smoothstep(0.459, 0.548, f)
	var drive := smoothstep(0.538, SEAT, f)
	var low := weapon.affine_inverse() * Vector3(-0.138, -0.39, -0.245)
	var outgoing := rest
	outgoing.origin += Vector3(0, -0.114, -0.014) * pull
	outgoing.origin = outgoing.origin.lerp(low, lower)
	outgoing.origin += Vector3(-0.058, 0.0, -0.04) * (4.0 * lower * (1.0-lower))
	outgoing.origin += weapon.basis.inverse() * Vector3(-0.059, -0.117, 0) * smoothstep(0.342, 0.411, f)
	var tilt := Basis.from_euler(Vector3(0.11, 0.15, -0.21) * lower)
	outgoing.basis = tilt * rest.basis

	# Bring the top edge into line before the short final push. Overlap the
	# two movements so the hand never comes to a stop in midair.
	var incoming := rest
	incoming.origin += Vector3(0, -0.084, -0.011) * (1.0 - drive)
	incoming.origin = low.lerp(incoming.origin, rise)
	var angle := Basis.from_euler(Vector3(0.11, 0.15, -0.21) * (1.0 - align))
	incoming.basis = angle * rest.basis
	incoming.origin += Vector3(-0.049, 0.0, 0.039) * (4.0 * rise * (1.0-rise))
	# Switch meshes only at the shared, fully seated transform.
	mag.transform = outgoing if f < SEAT else rest
	mag.visible = f < (0.365 if empty else 0.425) or f >= SEAT
	spare.transform = incoming
	spare.visible = f >= 0.39 and f < SEAT

	var leave := smoothstep(0.012, 0.146, f)
	var recover := smoothstep(0.852 if empty else 0.685, 0.984 if empty else 0.92, f)
	var transfer := smoothstep(0.346, 0.405, f)
	var grip := outgoing.interpolate_with(incoming, transfer)
	var contact := grip * STRIP_GRIP.lerp(INSERT_GRIP, transfer)
	var catch := 0.0
	if empty:
		# The thumb presses the bolt catch. Action is the latched T-handle.
		catch = smoothstep(0.676, 0.823, f)
		contact = contact.lerp(CATCH_GRIP, catch)
		contact += Vector3(-0.032, 0, 0.007) * (4.0 * catch * (1.0-catch))
	var strength := leave * (1.0 - recover)
	contact_weight = strength
	var turn := Basis(Vector3.FORWARD, 0.36 * catch * strength) * Basis.from_euler(Vector3(0.61, 0.52, -1.16) * strength)
	var wrap := strength * (1.0-transfer)
	turn = Basis(Vector3(0.61,0.09,-0.79).normalized(), 0.77*wrap) * turn
	wrist.basis = grip.basis * rest.basis.inverse() * turn
	# Express the fitted palm in the legacy hold() socket. Rotate the offset
	# along with it so the pads keep the same place on the moving mesh.
	wrist.origin = (contact-support) * strength
	wrist.origin.x -= 0.096*sin(PI*recover) + 0.049*sin(PI*leave)
	wrist.origin += WRIST_OFFSET * (1.0-strength) - wrist.basis * WRIST_OFFSET
	fingers.support = 1.0 - smoothstep(0.0, 0.6, leave) * (1.0 - smoothstep(0.48, 1.0, recover))
	fingers.press = smoothstep(0.711,0.807,f) * (1.0-smoothstep(0.86,0.92,f)) if empty else 0.0
	fingers.strip = 1.0 - transfer
	var grasp := smoothstep(0.101,0.167,f) * (1.0-smoothstep(0.655,0.73,f))
	fingers.grasp = grasp * (1.0 - smoothstep(0.324,0.369,f) * (1.0-smoothstep(0.378,0.435,f)))
