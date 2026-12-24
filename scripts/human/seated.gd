extends RefCounted
## The seat owns the root. Follow controls in seat space even when the aircraft banks.
## Keep on-foot IK, weapon, view arms and their visibility contract separate.
static var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/human_seats.json"))
var skin: SurvivorModel
var joints := {}
var _velocity := Vector3.INF
var _load := Vector3.ZERO
var _time := 0.0

func clear() -> void:
	if is_instance_valid(skin):
		skin.hide()
		skin.queue_free()
	skin = null
	_velocity = Vector3.INF
	_load = Vector3.ZERO

func update(player: Player, dt: float) -> void:
	var air := player.aircraft
	var car := player.vehicle
	var carrier: RigidBody3D = air if air else car
	if not is_instance_valid(carrier) or not carrier.is_inside_tree():
		clear()
		return
	var profile: Dictionary = profiles.get(air.type_id if air else car.type_id,{})
	if profile.is_empty():
		clear()
		return
	if not is_instance_valid(skin):
		skin = SurvivorModel.create(null)
		if not skin:
			return
		skin.top_level = true
		skin.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		player.add_child(skin)
		skin.body_mesh.layers = 1 if player.remote else PlayerBody.UPPER_LAYER
		joints = skin.stand_joints()
	var id := player.seat_id
	var yaw := air.seat_yaw(id) if air else 0.0
	var eye := air.seat_eye(id) if air else car.seat_eye(id)
	var frame := Transform3D(Basis(Vector3.UP,yaw),eye)
	skin.global_transform = carrier.get_global_transform_interpolated()*frame
	var seat: Dictionary = profile.bench if yaw!=0 else profile.rear if id.begins_with("rear") else profile.front
	var pelvis := Vehicle._vec(seat.pelvis)
	var offset := Vehicle._vec(seat.ankle)
	_time += dt
	if _velocity.is_finite():
		var dv := skin.global_basis.inverse()*(carrier.linear_velocity-_velocity)
		_load = (_load*exp(-dt*6)+dv*.048).limit_length(.085)
	_velocity = carrier.linear_velocity
	joints.pelvis = pelvis
	joints.torso = Basis.from_euler(Vector3(-.054+_load.z+.006*sin(_time*1.9),0,_load.x))
	joints.head_basis = Basis(Vector3.UP,clampf(player._yaw,-.8,.8))*Basis(Vector3.RIGHT,clampf(player._pitch,-.48,.42))
	for side in ["l","r"]:
		var sign_x := -1 if side=="l" else 1
		var hip := pelvis+Vector3(sign_x*.085,0,0)
		joints["hip_"+side] = hip
		joints["knee_"+side] = hip+Vector3(sign_x*.13,.55,-.6)
		joints["ankle_"+side] = offset*Vector3(sign_x,1,1)
		var wrist := pelvis+Vector3(sign_x*.155,.12,-.24)
		var curl := .21
		if car and id=="driver" and car.model and car.model._steering:
			var wheel := car.model._steering
			var center := frame.affine_inverse()*car.to_local(wheel.global_position)
			var arc := deg_to_rad(profile.grip_arc_degrees)
			var turn := clampf(car.drive.steer_angle*float(car.def.model.steering.ratio),-arc,arc)
			var rim := Basis(Vector3.RIGHT,-deg_to_rad(profile.rake_degrees))*Basis(Vector3.BACK,-turn)
			wrist = center+rim*Vector3(sign_x*float(profile.wheel_radius),0,.062)
			curl = .68
		elif air and id=="pilot" and air.model:
			var lever := air.model.cyclic if side=="r" else air.model.collective_lever
			if lever:
				var point := Vehicle._vec(profile.cyclic if side=="r" else profile.collective)
				wrist = frame.affine_inverse()*air.to_local(lever.to_global(point))+Vector3(sign_x*.047,.004,.068)
				curl = .67
		joints["curl_"+side] = curl
		joints["wrist_"+side] = wrist
		joints["elbow_"+side] = joints["shoulder_"+side]+Vector3(sign_x*.45,-.77,.28)
	skin.apply(joints)
