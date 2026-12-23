extends StaticBody3D
## DC-4. Dimensions in metres. The winch and parcel share a socket after latch.
signal ended(success: bool)
var raid: Raid
var rotors := []
var hook := Node3D.new()
var cable: MeshInstance3D
var jaws := []
var case_mesh: MeshInstance3D
var sound := AudioStreamPlayer3D.new()
var phase := "Inbound"
var clock := 0.0
var hold := 0.0
var noise := 0.0
var health := 85.0
var anchor := Vector3.ZERO
var origin := Vector3.ZERO
var ambient := false
var carrying := false
var incident := false
var damage_start := 0.0
var servicing := false
var cleared := false

func _ready() -> void:
	add_to_group("autonomous_machine")
	set_meta("surface","metal")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.86,0.32,0.72)
	add_child(shape)
	var m := MeshKit.new()
	m.box("steel_dark",Vector3.ZERO,Vector3(0.46,0.145,0.61),0.034)
	m.box("warning_yellow",Vector3(0,0.074,0),Vector3(0.416,0.095,0.54),0.026)
	m.box("rubber",Vector3(0,0.13,0),Vector3(0.29,0.035,0.44),0.008)
	for i in 10:
		m.box("steel",Vector3(0,0.15,i*0.036-0.16),Vector3(0.24,0.009,0.012),0.002)
	for x in [-1,1]:
		m.tube("steel_dark",Vector3(x*0.29,-0.28,-0.35),Vector3(x*0.29,-0.28,0.35),0.018,0.018,16)
		for z in [-1,1]:
			var hub := Vector3(x*0.615,0.065,z*0.53)
			m.tube("steel_dark",Vector3(0,0,0),hub,0.05,0.033,16)
			m.tube("steel",Vector3(x*0.16,-0.03,z*0.17),Vector3(x*0.29,-0.28,z*0.23),0.016,0.013,12)
			m.cyl("rubber",hub,0.076,0.14,24)
			m.cyl("steel",hub+Vector3.UP*0.047,0.079,0.021,24)
			m.cyl("warning_yellow",hub-Vector3.UP*0.054,0.077,0.018,24)
			var blade := MeshKit.new()
			blade.cyl("steel",Vector3.ZERO,0.032,0.051,20)
			for side in [-1,1]:
				blade.tube("polymer",Vector3.ZERO,Vector3(side*0.37,0,side*0.036),0.026,0.011,10)
				blade.box("warning_yellow",Vector3(side*0.36,0,side*0.035),Vector3(0.023,0.014,0.03),0.004)
			var rotor := blade.build_instance(false)
			add_child(rotor)
			rotor.position = hub+Vector3.UP*0.094
			rotors.append(rotor)
			m.cyl("steel",Vector3(x*0.175,0.126,z*0.226),0.009,0.013,8)
		m.cyl("steel",Vector3(x*0.083,0,-0.31),0.043,0.06,24,Vector3.FORWARD)
		m.cyl("rubber",Vector3(x*0.083,0,-0.344),0.031,0.015,24,Vector3.FORWARD)
		m.cyl("glass_blue",Vector3(x*0.083,0,-0.354),0.024,0.01,24,Vector3.FORWARD)
		m.box("light_warm",Vector3(x*0.19,-0.07,0.23),Vector3(0.046,0.015,0.044),0.004)
		for z in [-1,1]:
			var socket := Vector3(x*0.615,0.065,z*0.53)
			m.cyl("light_cool" if z<0 else "light_warm",socket-Vector3.UP*0.071,0.046,0.01,16)
			m.tube("rubber",Vector3(x*0.2,0,z*0.08),socket-Vector3.UP*0.03,0.009)
			for offset in [-1,1]:
				m.tube("steel",socket*0.5+Vector3(0,offset*0.029,0),socket*0.54+Vector3(0,offset*0.029,0),0.017)
	m.cyl("steel",Vector3(0,-0.092,0),0.108,0.092,32)
	add_child(m.build_instance())
	var stencil := Label3D.new()
	stencil.text = "deCay  /  DC-4"
	stencil.pixel_size = 0.001
	stencil.position = Vector3(0,0,0.307)
	add_child(stencil)
	add_child(hook)
	m = MeshKit.new()
	m.cyl("steel_dark",Vector3.ZERO,0.007,1,10)
	cable = m.build_instance()
	add_child(cable)
	m = MeshKit.new()
	m.box("warning_yellow",Vector3.ZERO,Vector3(0.245,0.058,0.12),0.009)
	for side in [-1,1]:
		m.box("steel_dark",Vector3(side*0.084,-0.022,0),Vector3(0.058,0.019,0.112),0.003)
		for z in [-1,1]:
			m.cyl("steel",Vector3(side*0.092,0,z*0.061),0.009,0.006,8,Vector3.FORWARD)
	m.box("light_warm",Vector3(0,-0.003,0.061),Vector3(0.044,0.008,0.006),0.002)
	hook.add_child(m.build_instance())
	for side in [-1,1]:
		m = MeshKit.new()
		m.box("steel",Vector3.ZERO,Vector3(0.018,0.08,0.088),0.004)
		m.box("steel",Vector3(-side*0.01,-0.04,0),Vector3(0.038,0.012,0.084),0.002)
		var jaw := m.build_instance()
		hook.add_child(jaw)
		jaws.append(jaw)
	m = MeshKit.new()
	m.push_at(Vector3(0,-0.11,0))
	PropsCatalogLoot._hard_case(m,"polymer",Vector3(0.35,0.22,0.28),2)
	m.pop()
	for side in [-1,1]:
		m.box("warning_yellow",Vector3(side*0.11,0,0),Vector3(0.024,0.228,0.286),0.004)
	m.box("steel",Vector3(0,0.136,0),Vector3(0.156,0.023,0.074),0.004)
	m.box("steel_dark",Vector3(0,0.119,0),Vector3(0.106,0.021,0.055),0.003)
	for x in [-1,1]:
		for z in [-1,1]:
			m.box("rubber",Vector3(x*0.157,-0.091,z*0.123),Vector3(0.045,0.045,0.044),0.006)
			m.box("steel_dark",Vector3(x*0.166,0,z*0.076),Vector3(0.027,0.21,0.026),0.005)
		m.box("steel",Vector3(x*0.111,0.113,0.091),Vector3(0.028,0.008,0.036),0.003)
	m.box("steel",Vector3(0,0.111,-0.089),Vector3(0.126,0.003,0.059),0.001)
	for i in 19:
		m.box("rubber",Vector3(i*0.005-0.045,0.113,-0.089),Vector3(0.001*(1+i%3),0.001,0.041))
	case_mesh = m.build_instance()
	add_child(case_mesh)
	case_mesh.hide()
	var wave := AudioStreamWAV.new()
	var data := PackedByteArray()
	data.resize(44100)
	for i in 22050:
		var t := TAU*i/22050.0
		var v := 0.32*sin(t*96+0.7*sin(t*3))+0.21*sin(t*193)+0.09*sin(t*388)+0.05*sin(t*581)
		data.encode_s16(i*2,int(v*29000))
	wave.mix_rate = 22050
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.data = data
	wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wave.loop_end = 22050
	sound.stream = wave
	sound.max_distance = 140
	add_child(sound)
	sound.play()
	extend(0.22,0)

func extend(length: float,closed: float) -> void:
	hook.position.y = -length
	cable.scale.y = length
	cable.position.y = -length/2
	for i in 2:
		jaws[i].position = Vector3((2*i-1)*lerpf(0.119,0.072,closed),-0.044,0)

func apply_ballistic(info: DamageInfo) -> void:
	health -= info.amount
	if health <= 0 and is_in_group("autonomous_machine"):
		remove_from_group("autonomous_machine")
	rotation.z = 0.24

func clear_path(a: Vector3,b: Vector3) -> bool:
	for offset in [Vector3.ZERO,Vector3.RIGHT*0.85,Vector3.LEFT*0.85,Vector3.FORWARD*0.85,Vector3.BACK*0.85]:
		var ray := PhysicsRayQueryParameters3D.create(a+offset,b+offset,1,[get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			return false
	return true

# Pick a clear corridor before crossing the ridgeline. Test the rotor tips too.
func corridor(at: Vector3) -> Vector3:
	for rise in [0.0,60.0,135.0]:
		for i in 12:
			var end := at+Vector3(390,rise,0).rotated(Vector3.UP,i*TAU/12)
			if clear_path(at,end) and clear_path(end,at):
				return end
	return Vector3.INF

func release_pose() -> void:
	if servicing and is_instance_valid(raid) and is_instance_valid(raid.player) and raid.player.body:
		servicing = false
		raid.player.body.parcel_pose = -1
		raid.player.weapons.raise_after_item()

func finish(ok: bool) -> void:
	if incident:
		return
	incident = true
	if not ambient:
		release_pose()
		ended.emit(ok)
	queue_free()

func _physics_process(dt: float) -> void:
	if incident or not raid:
		return
	var p := raid.player
	if raid.finished or not is_instance_valid(p) or p.dead:
		finish(false)
		return
	clock += dt
	noise -= dt
	if noise<0:
		noise = 3
		Stimuli.emit(global_position,65,"impact",self)
	for i in rotors.size():
		rotors[i].rotate_y((1 if i%2 else -1)*dt*127*minf(clock,1.0))
	rotation.z = lerpf(rotation.z,0.022*sin(clock*2),dt*4)
	sound.pitch_scale = 0.93+0.035*sin(clock*3)+(0.22 if phase=="Outbound" else 0.0)
	if health<=0:
		rotation.x += dt*4
		var below := global_position-Vector3.UP*dt*14
		if not clear_path(global_position,below) or below.y<p.global_position.y-50:
			finish(false)
		else:
			global_position = below
		return
	var dest := p.global_position-p.global_basis.z*0.51+Vector3.UP*2.86
	var goal := dest+Vector3.UP*65
	var wind: float = raid.thermal.state.wind if raid.thermal else 0.0
	var speed := clampf(7.0-wind*0.12,4.0,7.0)
	if ambient:
		goal = origin+Vector3.RIGHT*800
		case_mesh.show()
		case_mesh.position.y = -0.414
		if clock>110:
			finish(true)
			return
	elif phase=="Inbound":
		if clock>200:
			finish(false)
			return
		if global_position.distance_to(goal)<3 and clear_path(dest,goal) and not p.seated() and not p.swimming():
			phase = "Descending"
	elif phase=="Descending":
		if not clear_path(dest,goal) or clock>220 or raid.redline_alert or wind>19.0:
			phase = "Inbound"
			return
		goal = dest
		speed = 3.0
		if global_position.distance_to(dest)<0.1 and not p.ui_open and p.velocity.length()<0.25 and not p.condition.using_item() and not p.carrying_bulky() and not p.traversing():
			anchor = dest
			servicing = true
			damage_start = p.condition.health()
			rotation.y = p.rotation.y
			phase = "Handoff"
			p.weapons.lower_for_item()
	elif phase=="Handoff":
		hold += dt
		if not carrying and (p.condition.health()<damage_start or dest.distance_to(anchor)>0.22 or p.ui_open or p.condition.using_item() or p.down or p.traversing()):
			finish(false)
			return
		p.body.parcel_pose = hold
		if hold>=0.8 and not carrying and p.body.joints.has("wrist_l"):
			case_mesh.show()
			case_mesh.global_position = p.body.to_global((p.body.joints.wrist_l+p.body.joints.wrist_r)*0.5+Vector3(0,0,-0.045))
			case_mesh.global_basis = p.body.global_basis
			var grip := case_mesh.global_transform
			var center := Vector3(grip.origin.x,global_position.y,grip.origin.z)
			global_position = global_position.lerp(center,smoothstep(1.5,3.6,hold))
			case_mesh.global_transform = grip
			var reach := global_position.y-case_mesh.global_position.y-0.194
			extend(lerpf(0.22,reach,smoothstep(2,4,hold)),smoothstep(4,4.35,hold))
			if hold>=4.35:
				if not DeCay.take_cargo():
					finish(false)
					return
				carrying = true
				case_mesh.reparent(hook)
				case_mesh.position = Vector3.DOWN*0.194
				Sfx.play_at("mag_in",global_position,-8,18)
		if carrying:
			extend(move_toward(-hook.position.y,0.22,dt*1.15),1)
		if hold>=6:
			if not carrying:
				finish(false)
				return
			release_pose()
			phase = "Outbound"
		return
	else:
		goal = anchor+Vector3.UP*65
		if not cleared and global_position.y>=goal.y-0.1:
			if not clear_path(global_position,origin):
				origin = corridor(global_position)
				if not origin.is_finite():
					origin = global_position+Vector3.UP*160
			cleared = true
		if cleared:
			goal = origin
			if global_position.distance_to(origin)<3:
				finish(carrying)
				return
		if clock>350:
			finish(false)
			return
	if not ambient and phase=="Inbound" and clock<=dt:
		var start := corridor(goal)
		if not start.is_finite():
			finish(false)
			return
		origin = start
		global_position = start
		reset_physics_interpolation()
	var next := global_position.move_toward(goal,speed*dt)
	if clear_path(global_position,next):
		global_position = next
	elif phase in ["Inbound","Outbound"] and clear_path(global_position,global_position+Vector3.UP):
		global_position.y += dt*4
	else:
		finish(false)
