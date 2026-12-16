extends AnimatableBody3D
## Non-interactive flyby. Godot generates mesh LODs at import.
var hp := 145.0
var falling_since := INF
var sound_check := 0.0
var muffled := false
var wreck := false
var engine: AudioStreamPlayer3D
var lights := []
var tremor := 0.0
var listener: Camera3D
var model: Node3D
var trail: GPUParticles3D

func assemble(fx: RefCounted,state: Climate.State) -> void:
	sync_to_physics = false
	set_meta("event_faction","redline")
	set_meta("surface","metal")
	collision_mask = 0
	model = (load("res://assets/events/redline.glb") as PackedScene).instantiate()
	add_child(model)
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end = 2270
		mesh.visibility_range_end_margin = 340
		mesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	Zone.add_boxes(self,[[Vector3.ZERO,Vector3(1.9,1.8,13)],[Vector3(0,0,1),Vector3(9,.24,2)]],Transform3D.IDENTITY)
	engine = fx.loop(self,"pass",2000,108)
	engine.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	for side in [-1,1]:
		var tip := MeshInstance3D.new()
		var globe := SphereMesh.new()
		globe.radius = .084
		globe.height = .168
		globe.radial_segments = 8
		globe.rings = 4
		var mat := StandardMaterial3D.new()
		mat.emission_enabled = true
		mat.emission = Color.RED if side<0 else Color(.05,1,.2)
		mat.emission_energy_multiplier = 7
		globe.material = mat
		tip.mesh = globe
		tip.position = Vector3(side*4.75,.07,1.8)
		add_child(tip)
		lights.append(tip)
	if state.humidity>.68 or state.ambient_c<2:
		trail = fx.plume(self,true)
		trail.position.z = 6

func apply_ballistic(info: DamageInfo) -> void:
	if wreck:
		return
	hp -= info.amount
	get_parent().raid.provoke_redline(info.source,self)

func present(player: Player,dt: float,t: float,dir: Vector3,speed: float) -> void:
	var dist := global_position.distance_to(player.global_position)
	visible = dist<2300
	for tip in lights:
		tip.visible = fmod(t,1.36)<.27
	if dist<1720 and not engine.playing:
		engine.play()
	# Position sound at the earlier emission point, allowing the roar to
	# lag the silhouette. The audio server follows this moving source.
	engine.global_position = global_position-dir*speed*dist/343.0
	if dist < 1750 and t >= sound_check:
		sound_check = t+.37
		var skip: Array[RID] = [get_rid()]
		muffled = not get_parent().ops.clear(player.eye_pos(),global_position,skip)
	engine.volume_db = lerpf(-38,-2,1.0-smoothstep(900,1750,dist)) - (9 if muffled else 0)
	engine.attenuation_filter_cutoff_hz = 1400 if muffled else 12500
	if dist<156:
		listener = player.camera
		tremor += dt*57
		player.camera.v_offset = sin(tremor)*.014*(1-dist/156)
	elif tremor>0:
		player.camera.v_offset = 0
		tremor = 0

func _exit_tree() -> void:
	if tremor>0 and is_instance_valid(listener):
		listener.v_offset = 0

func crash(p: Vector3) -> void:
	wreck = true
	visible = true
	engine.stop()
	global_position = p-Vector3.UP*.4
	rotation.x = -.13
	rotation.z = .25
	for tip in lights:
		tip.hide()
	if trail:
		trail.emitting = false
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		var soot := StandardMaterial3D.new()
		soot.albedo_color = Color(.075,.054,.04,.59)
		soot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mesh.material_overlay = soot
