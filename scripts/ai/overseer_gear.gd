extends RefCounted
## Secondary motion is applied in the shared rig's body space. No animation
## player writes bones behind the scav pose solver.
const SERVO := preload("res://assets/audio/field/servo.wav")
const FAULT := preload("res://assets/audio/field/slip.wav")
var drive: AudioStreamPlayer3D
var _step := .0
var _flinch := .0
var _parts := []
var _hold := Vector3.ZERO
var _action: Node3D
var _rest := Vector3.ZERO
var shawl := preload("res://scripts/ai/overseer_shawl.gd").new()

func attach(u: Scavenger) -> void:
	drive = AudioStreamPlayer3D.new()
	drive.bus = "SFX"
	drive.max_distance = 32
	drive.position.y = 1
	u.add_child(drive)
	var m := u._model
	if not m:
		return
	shawl.attach(m)
	_hold = m._hold_at
	_action = u._held_weapon.get_node_or_null("Action")
	if _action:
		_rest = _action.position
	for side in ["Left","Right"]:
		for finger in ["Middle","Index","Pinky","Ring"]:
			for n in range(1,4):
				var b := m.skeleton.find_bone(side+"Hand"+finger+str(n))
				if b>=0:
					var q := m.skeleton.get_bone_pose_rotation(b)
					m.skeleton.set_bone_pose_rotation(b,q*Quaternion(Vector3.RIGHT, .62 if finger=="Index" else .93))
	for s in [-1,1]:
		var side := ".L" if s<0 else ".R"
		var leg := "left" if s<0 else "right"
		_mount(m,"UpperLeg"+side,"LowerLeg"+side,leg,Vector3(.088*s,0,0),.34)
		_mount(m,"LowerLeg"+side,"Foot"+side,"mobility",Vector3(.076*s,0,0),.29)
		_mount(m,"LowerArm"+side,"Hand"+side,"arms",Vector3(.064*s,0,0),.18)
	# The right strut sits beneath the draped panel.
	_mount(m,"Chest","Hips","load",Vector3(.15,0,.105),.27)
	_mount(m,"Chest","Hips","power",Vector3(-.15,0,.17),.24)
	_mount(m,"Head","","sensors",Vector3(-.082,.053,-.092),.067)

func _mount(m: ScavModel, bone: String, end: String, key: String, offset: Vector3, length: float) -> void:
	var k := MeshKit.new()
	var lamp := MeshKit.new()
	var tip := Vector3.DOWN*length
	if end=="":
		k.box("rubber",Vector3.ZERO,Vector3(.044,.043,.052),.008)
		k.cyl("steel_dark",Vector3.FORWARD*.028,.017,.014,12,Vector3.FORWARD)
		lamp.cyl("light_red",Vector3.FORWARD*.037,.011,.006,12,Vector3.FORWARD)
	else:
		k.tube("metal_galv",Vector3.ZERO,tip,.017,.014,12)
		k.tube("steel_dark",tip*.31,tip*.91,.027,.027,12)
		k.tube("metal_white",tip*.34,tip*.74,.029,.029,12)
		for f in [0.0,.94]:
			k.cyl("rubber",tip*f,.038,.046,16,Vector3.RIGHT)
			k.cyl("metal_galv",tip*f,.031,.052,16,Vector3.RIGHT)
			k.cyl("steel_dark",tip*f,.019,.057,6,Vector3.RIGHT)
		for f in [.22,.3,.82]:
			k.cyl("rubber",tip*f,.03,.012,12)
		lamp.tube("light_amber",tip*.73,tip*.78,.032,.032,12)
	var mount := k.build_instance()
	mount.visibility_range_end = 75
	m.add_child(mount)
	var light := lamp.build_instance(false)
	mount.add_child(light)
	_parts.append([mount,light,key,m.skeleton.find_bone(bone),m.skeleton.find_bone(end) if end!="" else -1,offset])
	light.visible = key=="sensors"

func fault(u, part: String) -> void:
	_flinch = .45
	for entry in _parts:
		if entry[2]==part:
			entry[1].visible = u.frame[part]>.45 if part=="sensors" else true
	if drive:
		drive.stream = FAULT
		drive.pitch_scale = .85
		drive.volume_db = -2
		drive.play()

func pose(u, dt: float, point: Vector3) -> void:
	var model: ScavModel = u._model
	var dir := Vector3.ZERO
	if point!=Vector3.INF:
		dir = u.global_basis.inverse()*(point-u.eye_pos()).normalized()
		if dir.z>-.15:
			dir = Vector3.FORWARD
	var speed := Vector2(u.velocity.x,u.velocity.z).length()
	var phase := model._phase
	var limp: float = (u.frame.left-u.frame.right)*sin(phase)*.045
	var flinch := .052*sin(22*_flinch)*_flinch
	var reload_fraction: float = 1.0-u._reload_t/u._reload_duration if u._reload_t>0 else -1.0
	var treatment: float = sin(PI*u.treating/u.tuning.treatment) if u.treating>0 else 0.0
	var bolt: float = sin(PI*u.cycle/u.weapon_def.cycle)
	var tuck: float = .22 if u.route.dropping or u.route.climbing else (.07 if u.action=="withdraw" else 0.0)
	var lean: float = clampf((1.0-u.hp/u.max_hp)*.12+tuck+flinch+absf(limp),0,.4)
	if u.action=="watch" or u.action=="observe":
		lean -= .055
	model._hold_at = _hold+Vector3(limp,-.18*treatment-.09*bolt-.06*(1-u.frame.arms),-.045*treatment)
	model.action_lean = lean
	model.action_hand = Vector3(.035*bolt,.04*bolt,.075*bolt)
	model.action_support = Vector3(-.035,.08,.29)*treatment
	if u.route.climbing:
		model.action_support = Vector3(-.09,.2,-.18)
	model.action_lift = .22 if u.route.dropping or u.route.climbing else 0
	if _action:
		_action.position = _rest+Vector3.BACK*.062*bolt
	model.animate(dt,speed,dir,reload_fraction)
	shawl.simulate(model,dt)
	var sk := model.skeleton
	var head := sk.find_bone("Head")
	# The shared solver moves the torso but leaves the last local head turn intact.
	sk.reset_bone_pose(head)
	var xf := model._to_body*sk.get_bone_global_pose(head)
	var pitch: float = clampf(dir.y,-.42,.42)+lean-.35*treatment
	if u.action=="suspicious":
		pitch -= .11
	xf.basis = Basis(Vector3.UP,-dir.x*.58)*Basis(Vector3.RIGHT,pitch)*xf.basis
	sk.set_bone_global_pose(head,model._to_skel*xf)
	for entry in _parts:
		var start := model._to_body*sk.get_bone_global_pose(entry[3])
		var basis := start.basis*(model._to_body*sk.get_bone_global_rest(entry[3])).basis.inverse()
		var origin: Vector3 = start.origin+basis*entry[5]
		if entry[4]>=0:
			var end := model._to_body*sk.get_bone_global_pose(entry[4])
			basis = Basis(Quaternion(Vector3.DOWN,start.origin.direction_to(end.origin)))
		basis *= Basis(Vector3.RIGHT,.15*(1.0-u.frame[entry[2]]))
		entry[0].transform = Transform3D(basis,origin)
	_flinch = maxf(0,_flinch-dt)
	_step -= dt
	if speed>.48 and _step<=0 and not drive.playing and u.is_on_floor():
		_step = clampf(.92/speed,.31,.62)
		drive.stream = SERVO if u.frame.mobility*u.frame.power>.4 else FAULT
		drive.pitch_scale = .93+speed*.06-.18*(1.0-u.frame.power)
		drive.volume_db = -9+speed
		drive.play()

func stop() -> void:
	if drive:
		drive.stop()
	for entry in _parts:
		entry[1].hide()
		entry[0].hide()
