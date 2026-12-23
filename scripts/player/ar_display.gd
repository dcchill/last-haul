extends RefCounted
## One live display per local weapon. No UI layer, secondary world or per-target nodes.
## The optic mesh supplies the direct aperture. A raised magnifier samples the
## existing scope viewport in its own projection and suppresses the front display.

const LENS := preload("res://scripts/player/ar_lens.gdshader")
const ACTIONS := {
	"optic_power":"power", "optic_mode":"mode", "ar_reticle":"reticle",
	"ar_color":"color", "ar_auto":"auto", "ar_labels":"labels",
	"magnify_in":"brighter", "magnify_out":"dimmer",
}
const HALF := Vector2(.01644, .01133)
const LEGENDS := ["HUMAN", "INFECTED", "MACHINE", "UNKNOWN", "UNVERIFIED", "NORTHLINE", "EIDOLON", "VIS", "SCAN", "DOT"]
const HandPose := preload("res://scripts/player/hand_pose.gd")
const CHAINS := preload("res://scripts/player/grip_chains.gd").SIDES
static var _atlas: ImageTexture
static var _press_pose: HandPose
var part: ItemStack
var sensor := ARSensor.new()
var _glass: ShaderMaterial
var _zoom: ShaderMaterial
var _housing: Node3D
var _led: StandardMaterial3D
var _plane: Vector3
var _current: ShaderMaterial
var _marks := PackedVector4Array()
var _samples := PackedVector4Array()
var _touch := 0.0
var _button := 0.0
var _light := 0.5

func _init(item: ItemStack, model: Node3D, glass: ShaderMaterial) -> void:
	part = item
	_glass = glass
	_housing = model.get_node("Optic")
	_plane = _housing.get_node("ScopeLens").position
	_marks.resize(ARSensor.MAX_CONTACTS)
	_samples.resize(ARSensor.MAX_CONTACTS)
	if not _atlas:
		_atlas = _lettering()
	_configure(_glass)
	for mesh: MeshInstance3D in _housing.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.get_active_material(i)
			if mat and mat.resource_name == "Eidolon indicator | AR":
				_led = StandardMaterial3D.new()
				_led.albedo_color = Color("20342e")
				_led.emission = Color("569882")
				_led.emission_energy_multiplier = 0.55
				mesh.set_surface_override_material(i, _led)

func _configure(material: ShaderMaterial) -> void:
	material.shader = LENS
	material.set_shader_parameter("legends", _atlas)
	material.set_shader_parameter("spectre", part.id == AROptic.SPECTRE)

func pair(material: ShaderMaterial) -> void:
	_zoom = material
	_configure(_zoom)
	_zoom.set_shader_parameter("magnified", true)

func blank() -> void:
	if _current:
		_current.set_shader_parameter("dot_active", false)
		_current.set_shader_parameter("count", 0)
		_current = null
		sensor.clear()

func controls(weapons: PlayerWeapons, dt: float, enabled: bool) -> void:
	AROptic.tick(part, dt)
	_touch = maxf(0.0, _touch - dt)
	if enabled and weapons.state == "idle" and not weapons.player.helix.hands_busy() \
			and not weapons.player.traversing() and not weapons.player.sprinting:
		for action in ACTIONS:
			if Input.is_action_just_pressed(action):
				AROptic.press(part, ACTIONS[action])
				if action in ["optic_power","optic_mode"]:
					_button = .0084 if action == "optic_power" else -.0021
					_touch = .24
	else:
		_touch = 0.0
	weapons.optic_powered = AROptic.powered(part)
	if _led:
		_led.emission_enabled = weapons.optic_powered
		_led.emission = Color("df8e38") if AROptic.low_battery(part) else Color("569882")

## Temporarily own only the support wrist. The shared IK channel blends in,
## handles interruption and recovers the actual fitted foregrip.
func reach(hands) -> void:
	var channel = hands.channels[0]
	if _touch <= 0.0:
		channel.release(&"ar_button")
		return
	if not _press_pose:
		_press_pose = HandPose.new()
		_press_pose.transition_seconds = .17
		# Extend the index finger along the pad normal. Curl the other digits.
		for digit in 5:
			var chain: Array = CHAINS[0][digit]
			var turn: Quaternion = chain[1]
			for i in 3:
				var aim := Vector3(0,.8,-.6) if digit == 1 and i > 0 else Vector3.UP
				if digit > 1:
					aim = Vector3(0,cos(.45+.63*i),-sin(.45+.63*i))
				if digit == 0:
					aim = Vector3(.57,.8,-.12).normalized()
				var q := Quaternion(Vector3.UP, turn.inverse() * aim)
				_press_pose.fingers.append(q.normalized())
				turn *= q
		_press_pose.retarget(0)
	var frame := Basis(Vector3.UP, Vector3.FORWARD, Vector3.LEFT)
	var pad := Vector3(-.0402 if part.id == AROptic.SPECTRE else -.0337, .026, _button)
	var index: Array = CHAINS[0][1]
	var tip: Vector3 = index[0]
	var turn: Quaternion = index[1]
	for i in 3:
		turn *= _press_pose.fingers[3+i]
		tip += turn * index[3+i*3]
	var target := _housing.transform * Transform3D(frame, pad - frame * tip)
	target.origin.x -= .001 + .039 * smoothstep(.07,.21,_touch)
	channel.track(&"ar_button", target, _press_pose)

func update(w: PlayerWeapons, dt: float) -> void:
	var player := w.player
	var zoom := w._scoped()
	var mat := _zoom if zoom else _glass
	if _current != mat:
		blank()
	if not mat or not player.camera.current or not w.aim_held or w.ads_t < .98 \
			or not w.optic_powered or player.remote or player.dead or player.down or player.ui_open \
			or not w.viewmodel.is_visible_in_tree() or not w.model.visible or player.binoculars_active() \
			or (player.view.third_person and player.view.sights < .999) or (w._flip > 0 and w._flip < 1):
		blank()
		return
	var eye := player.camera
	var cam := w._scope_camera if zoom else eye
	var size := cam.get_viewport().get_visible_rect().size
	var area := Rect2(Vector2.ZERO,size)
	# Work in camera space. Subtracting two world positions at long map
	# coordinates makes the submillimetre sight plane jitter.
	var lens := w.viewmodel.transform * w.model.transform * _housing.transform
	lens.origin = lens * _plane
	var pupil := Vector2.ZERO
	if zoom:
		pupil = mat.get_shader_parameter("eye_offset")
	else:
		var p := eye.get_camera_projection()
		var top := _pixel(p, lens * Vector3(-HALF.x, HALF.y,0), size)
		var bottom := _pixel(p, lens * Vector3(HALF.x, -HALF.y,0), size)
		area = Rect2(top,bottom-top).abs()
		if not area.has_area() or lens.origin.z >= -eye.near:
			blank()
			return
	_current = mat
	_light = lerpf(_light, _ambient(player), 1.0-exp(-dt*6.0))
	mat.set_shader_parameter("dot_active", true)
	mat.set_shader_parameter("mode", AROptic.mode(part))
	mat.set_shader_parameter("reticle", part.ar.reticle)
	mat.set_shader_parameter("tint", AROptic.tint(part))
	mat.set_shader_parameter("gain", AROptic.intensity(part,_light))
	mat.set_shader_parameter("charge", part.battery)
	mat.set_shader_parameter("health", part.optic)
	mat.set_shader_parameter("labels", part.ar.labels)
	mat.set_shader_parameter("boot", part.ar_boot)
	var mode := AROptic.mode(part)
	var count := 0
	if mode != AROptic.BASIC:
		var inv := lens.affine_inverse()
		for c in sensor.sample(cam,player,area,part,mode == AROptic.SCAN,dt):
			var uv := c.center / size
			var ray := cam.project_local_ray_normal(c.center)
			if zoom:
				var point := uv*2.0-Vector2.ONE
				if point.length() > .88 or (point+pupil).length() > .9:
					continue
			else:
				var local := inv.basis * ray
				if local.z >= -.001:
					continue
				var at := inv.origin - local * (inv.origin.z / local.z)
				var q := Vector2(at.x,at.y).abs()/HALF
				if maxf(q.x,q.y) > .94 or (q-Vector2(.71,.66)).max(Vector2.ZERO).length() > .26:
					continue
			var dim := c.size / size
			_marks[count] = Vector4(uv.x,uv.y,dim.x,dim.y)
			var main_uv := uv
			if zoom:
				var direct := eye.global_basis.inverse() * (cam.global_basis * ray)
				main_uv = _pixel(eye.get_camera_projection(),direct,Vector2.ONE)
			_samples[count] = Vector4(main_uv.x,main_uv.y,c.depth,LEGENDS.find(c.label))
			count += 1
	else:
		sensor.clear()
	if count:
		mat.set_shader_parameter("contacts",_marks)
		mat.set_shader_parameter("probe",_samples)
	mat.set_shader_parameter("count",count)

static func _pixel(projection: Projection, local: Vector3, size: Vector2) -> Vector2:
	var v := projection * Vector4(local.x,local.y,local.z,1)
	return size * (.5*Vector2(v.x,-v.y) / maxf(v.w,.001) + Vector2(.5,.5))

static func _ambient(player: Player) -> float:
	if player.low_light():
		return .06
	if player.tracker and not player.tracker.outdoors():
		return .45
	if Game.raid and Game.raid.zone is ZoneOutdoor and Game.raid.zone.grade:
		return 1.0 - .88 * Game.raid.zone.grade.night
	return .72

## Small fixed character ROM, uploaded once. One atlas lookup per label,
## including boot and status, without allocating a GUI or rendering text each frame.
static func _lettering() -> ImageTexture:
	var glyphs := {
		"A":[14,17,17,31,17,17,17], "C":[15,16,16,16,16,16,15], "D":[30,17,17,17,17,17,30],
		"E":[31,16,16,30,16,16,31], "F":[31,16,16,30,16,16,16], "H":[17,17,17,31,17,17,17],
		"I":[14,4,4,4,4,4,14], "K":[17,18,20,24,20,18,17], "L":[16,16,16,16,16,16,31],
		"M":[17,27,21,21,17,17,17], "N":[17,25,25,21,19,19,17], "O":[14,17,17,17,17,17,14],
		"R":[30,17,17,30,20,18,17], "S":[15,16,16,14,1,1,30], "T":[31,4,4,4,4,4,4],
		"U":[17,17,17,17,17,17,14], "V":[17,17,17,17,10,10,4], "W":[17,17,17,21,21,27,17]}
	var atlas := Image.create(64, 100, false, Image.FORMAT_R8)
	atlas.fill(Color.BLACK)
	for row in LEGENDS.size():
		var word: String = LEGENDS[row]
		for n in word.length():
			for y in 7:
				for x in 5:
					if glyphs[word[n]][y] & (16 >> x):
						atlas.set_pixel(32-word.length()*3+n*6+x, row*10+y+1, Color.WHITE)
	return ImageTexture.create_from_image(atlas)
