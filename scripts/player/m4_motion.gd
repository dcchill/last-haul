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
const FingerPose := preload("res://scripts/player/view_fingers.gd")
const FingerProfile := preload("res://scripts/player/m4_finger_poses.gd")
var fingers := FingerPose.new(FingerProfile.POSES)
var action: Node3D
var action_rest: Vector3
var _reloading := false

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
	support = model.get_node("GripL").position
	spare = mag.duplicate(0)
	spare.name = "ReloadSpare"
	spare.hide()
	model.add_child(spare)

func _sample(track: int, frame: float) -> Transform3D:
	var t := (frame - 1.0) / 25.0
	return Transform3D(Basis(TAKE.rotation_track_interpolate(track + 1, t)),
		TAKE.position_track_interpolate(track, t))

func movement(time: float, hip: float) -> Transform3D:
	if _reloading:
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
	_reloading = false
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
	var p := Vector3(0.013,0.083,0.26) if empty else Vector3(-0.018,0.071,0.236)
	var rot := Vector3(0.465,0.498,-0.84) if empty else Vector3(0.51,0.32,-0.77)
	var draw := smoothstep(0.23,0.39,f) * (1.0-smoothstep(0.55,0.69,f))
	var push := smoothstep(0.55,0.615,f) * (1.0-smoothstep(0.615,0.69,f))
	var roll := smoothstep(0.7,0.82,f) * (1.0-smoothstep(0.82,0.965,f))
	p = p*weight + Vector3(0.008,0.009,0.009)*draw + Vector3(0,0.011,-0.009)*push
	rot = rot*turn + Vector3(0.025,0.02,-0.048)*draw + Vector3(0.038,0.0,-0.025)*push
	if empty:
		p += Vector3(-0.036,-0.018,-0.038)*roll
		rot += Vector3(-0.105,-0.21,0.19)*roll
	_exchange(f,empty)
	var pose := Transform3D(Basis.from_euler(rot),p)
	pose.basis = _sight_turn(f,empty,pose)
	return pose

func _exchange(f: float, empty: bool) -> void:
	# The action clock still owns sound, ammo transfer and the empty bolt cue.
	var arrive := smoothstep(0.39 if empty else 0.19,0.51 if empty else 0.345,f)
	var align := smoothstep(0.43,0.505,f)
	var seat := smoothstep(0.51,0.62,f)
	var strip := smoothstep(0.345,0.43,f)
	var stow := smoothstep(0.645,0.79,f)
	var pouch := Vector3(0.105,-0.59,0.048)
	# Both magazines share the same palm until the fresh one locks in.
	var separation := Vector3(0.048,-0.009,0.012)
	var below := Vector3(0,-0.125,-0.018)
	var fresh := pouch.lerp(below,arrive)
	var tilt := 0.28*smoothstep(0.25,0.355,f)*(1.0-arrive)
	var outgoing := rest
	var carry := fresh*(1.0-seat)
	if empty:
		# Pull clear of the well before sweeping down to the pouch.
		var pull := smoothstep(0.18,0.285,f)
		var sweep := smoothstep(0.275,0.365,f)
		outgoing.origin += (below*pull).lerp(pouch,sweep)
		outgoing.basis = Basis(Vector3.BACK,tilt)*rest.basis
	else:
		var release := Vector3(0,-0.009,0)*smoothstep(0.18,0.22,f)
		var beside := release-separation
		tilt = 0.78*(1.0-smoothstep(0.30,0.345,f))
		var pivot := Vector3(0,-0.11,0)
		carry = pouch.lerp(beside,arrive) + pivot - Basis(Vector3.BACK,tilt)*pivot
		if f >= 0.345:
			carry = beside.lerp(below-Vector3(separation.x,0,0),strip)
			carry = carry.lerp(below,align)*(1.0-seat)
			carry = carry.lerp(pouch,stow)
		outgoing.origin += release if f < 0.345 else carry+separation
	# Exchange identical meshes at the seat without changing either visible transform.
	var incoming := Transform3D(Basis(Vector3.BACK,tilt)*rest.basis,rest.origin+carry)
	mag.transform = outgoing if f < 0.62 else rest
	spare.transform = incoming if f < 0.62 else outgoing
	mag.visible = not empty or f < 0.39 or f >= 0.62
	spare.visible = f >= (0.39 if empty else 0.19) and f < (0.62 if empty else 0.79)
	# Wrist follows the magazine through insertion, then returns independently.
	var leave := smoothstep(0.012,0.135 if empty else 0.165,f)
	var recover := smoothstep(0.87 if empty else 0.795,0.985,f)
	var grip := Vector3(-0.033,-0.134,0.056)
	var contact := incoming*grip
	if empty:
		if f < 0.39:
			var strip_grip := Vector3(-0.035,-0.151,0.031)
			contact = outgoing*strip_grip.lerp(grip,smoothstep(0.355,0.39,f))
		var catch := smoothstep(0.66,0.79,f)
		contact = contact.lerp(Vector3(-0.067,-0.079,-0.062),catch)
		action.position.z += 0.028*smoothstep(0.16,0.24,f)*(1.0-smoothstep(0.84,0.86,f))
	else:
		# Close the palm around the remaining magazine as it clears the seated one.
		contact += separation*smoothstep(0.05,0.29,stow)
	var strength := leave*(1.0-recover)
	wrist.origin = (contact-support)*strength
	# Clear the seated magazine on the way back to the handguard.
	wrist.origin.x -= 0.11*sin(PI*recover) + 0.04*sin(PI*leave)
	wrist.basis = Basis.from_euler(Vector3(0.61,0.52,-1.16)*strength)
	if empty:
		var wrap := strength*(1.0-smoothstep(0.355,0.39,f))
		# Roll the knuckles toward the receiver around the canted view axis.
		wrist.basis = Basis(Vector3(0.61,0.09,-0.79).normalized(),0.77*wrap)*wrist.basis
	# Rotate the complete grip with the magazine during extraction.
	wrist.basis = Basis(Vector3.BACK,tilt*strength)*wrist.basis
	wrist.origin += (Vector3(-0.045,-0.045,0.06)*(1.0-strength) - wrist.basis*Vector3(-0.045,-0.045,0.06))
	fingers.support = 1.0-strength
	fingers.press = smoothstep(0.69,0.8,f)*(1.0-smoothstep(0.86,0.92,f)) if empty else 0.0
	fingers.strip = 1.0-smoothstep(0.355,0.39,f) if empty else 0.0
	var grasp := smoothstep(0.12,0.19,f)*(1.0-smoothstep(0.79,0.84,f))
	if empty:
		grasp = smoothstep(0.115,0.165,f)*(1.0-smoothstep(0.64,0.72,f))
		# Relax and regrip below the camera between magazines.
		grasp *= 1.0-smoothstep(0.355,0.375,f)*(1.0-smoothstep(0.375,0.395,f))
	fingers.grasp = grasp
