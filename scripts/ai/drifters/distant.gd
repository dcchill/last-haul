extends Infected
## No skin, animation driver, navigation agent or per-node callbacks. Ray hits
## share the same damage authority. Promotion is required for complex postures.
const Pop := preload("res://scripts/ai/drifters/population.gd")
const SHADER := preload("res://shaders/drifter_distant.gdshader")
static var silhouettes := {}
static var finish: ShaderMaterial
var manager: Node
var slot := -1
var uid := 0
var visual: MeshInstance3D
var phase := 0.0
var destination := Vector3.ZERO
var remaining := 0.0
var _last_speed := -1.0

func _ready() -> void:
	kind = "drifter"
	max_hp = Scavenger.NORMAL_HEALTH*.5
	collision_layer = 0
	collision_mask = 0
	set_process(false)
	set_physics_process(false)
	add_to_group("infected")
	if silhouettes.is_empty():
		var model: Node = load("res://assets/infected/drifter/distant.glb").instantiate()
		finish = ShaderMaterial.new()
		finish.shader = SHADER
		for child in model.find_children("*","MeshInstance3D",true,false):
			silhouettes[String(child.name)] = child.mesh
		model.free()
	visual = MeshInstance3D.new()
	visual.layers = Zone.CHARACTER_LAYER
	visual.material_override = finish
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
	rig = visual
	meshes = [visual]
	thermal_signature = ThermalSignature.attach(self,kind,visual,func():return 32.0)
	for part in [["head",3.0,.19,1.66,.24],["torso",1.0,.31,1.2,.68],["limb",.7,.24,.45,.89]]:
		var box := Hitbox.make(self,part[0],part[1],_box(Vector3(part[2]*1.7,part[4],part[2]*1.3)),Vector3.UP*part[3])
		visual.add_child(box)
		hitboxes.append(box)

func contact_id() -> int:
	return -uid

func bind(p: Pop, i: int) -> void:
	if has_meta("quest_death_credited"):
		remove_meta("quest_death_credited")
	slot = i
	uid = p.id[i]
	state = S.PATROL
	state_t = 0
	awareness = 0
	last_known = Vector3.INF
	target = null
	harvested = false
	_last_vocal = -10
	thermal_signature._dead_at = -1
	hp = p.hp[i]
	var seed_value := p.variant[i]
	visual.mesh = silhouettes["D%d"%(p.outfit[i]*2+(seed_value&1))]
	visual.scale = Vector3.ONE*(.936+.009*(seed_value%15))
	phase = (seed_value%628)*.01
	_last_speed = -1.0
	global_position = p.pos[i]
	destination = global_position
	remaining = 0
	_facing = p.heading[i]
	visual.rotation.y = _facing
	refresh(p,.01)
	reset_physics_interpolation()

func refresh(p: Pop, dt: float) -> void:
	# The director has swept the full interval already. Interpolate logical
	# position, render transform and query areas together on each physics tick.
	if remaining>0:
		p.pos[slot] = p.pos[slot].lerp(destination,minf(1.0,dt/remaining))
		remaining -= dt
	if global_position!=p.pos[slot]:
		global_position = p.pos[slot]
	if velocity!=p.vel[slot] or _last_speed<0:
		velocity = p.vel[slot]
		_move_speed = velocity.length()
	var turn := angle_difference(_facing,p.heading[slot])
	if absf(turn)>.0001:
		_facing += turn*minf(1,dt*7)
		visual.rotation.y = _facing
	if absf(_move_speed-_last_speed)>.25:
		_last_speed = _move_speed
		visual.set_instance_shader_parameter("gait",Vector4(4.7+phase*.2,phase,minf(1.0,_move_speed),phase))

func apply_hit(info: DamageInfo, hb: Hitbox) -> Dictionary:
	if slot<0:
		return {"killed":false}
	info.zone = hb.zone
	manager.pop.impacts[slot] = visual.to_local(info.point)
	var limb := 0
	if hb.zone=="limb":
		limb = Pop.LEG_L if visual.to_local(info.point).x<0 else Pop.LEG_R
	return {"killed":manager.hurt(slot,info,hb.multiplier,limb)}

func apply_melee(info: DamageInfo) -> void:
	if slot>=0:
		manager.hurt(slot,info)

func die(info: DamageInfo) -> void:
	if slot>=0:
		manager.casualty(slot,info)
