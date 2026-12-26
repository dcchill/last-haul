extends Control
## Use the real third-person pose solver with detached items in a private world.
## No input, physics ticks, player group membership or gameplay camera.
var vp := SubViewport.new()
var camera := Camera3D.new()
var actor: Player
var yaw := -.48
var motion: Tween
var elevation := 0.02
var zoom := 1.0
var target := 0.90
var shown := {}
var finishes := {}

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	vp.own_world_3d = true
	vp.gui_disable_input = true
	vp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(vp)
	get_viewport().size_changed.connect(frame)
	var lights := preload("res://scripts/art/item_studio.gd").light(vp,true)
	vp.transparent_bg = true
	preload("res://scripts/ui/armory_style.gd").light(lights,true)
	vp.mesh_lod_threshold = 0.0
	vp.msaa_3d = Viewport.MSAA_2X
	# Use a filtered shadow instead of a noisy area-light penumbra on the moving rig.
	var key := lights.get_child(0) as DirectionalLight3D
	key.light_angular_distance = 0.0
	key.shadow_blur = 2.
	lights.get_child(2).light_energy = 1.35
	key.light_energy = 1.12
	lights.get_child(1).light_energy = .44
	lights.environment.ambient_light_energy = .24
	camera.cull_mask = 1
	camera.fov = 26
	vp.add_child(camera)
	resized.connect(frame)
	frame()

func present(slots: Dictionary, dyes: Dictionary) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if actor and slots == shown and dyes == finishes:
		return
	finishes = dyes.duplicate()
	var l := actor.loadout if actor else Loadout.new()
	var weapon_changed := false
	for k in slots:
		var item: ItemStack = slots[k]
		if shown.get(k) != item:
			l.slots[k] = ItemStack.from_dict(item.to_dict()) if item else null
			if k in ["primary","secondary"]:
				weapon_changed = true
	shown = slots.duplicate()
	if not actor:
		actor = Player.new()
		actor.remote = true
		actor.process_mode = Node.PROCESS_MODE_DISABLED
		actor.setup(l)
		vp.add_child(actor)
		actor.remove_from_group("player")
		actor.dpm.state.grounded = true
		actor.body.fitting_stance = true
		camera.make_current()
	elif weapon_changed:
		actor.weapons.equip_initial()
	actor.weapons.state = "idle"
	actor.weapons.state_t = 1.0
	actor.weapons._ready_w = .85
	actor.weapons._lower_w = .98 if l.slots.armor else .78
	actor.dpm.state.camera_yaw = .085
	actor.dpm.state.lean = Vector2(-.044,.038 if l.slots.backpack else .012)
	actor.body.refresh_cloth(dyes)
	actor.body.update_pose(.25,Vector3.ZERO)
	frame()

# Only sample the isolated rig. Movement, weapon logic and input stay off.
var idle_time := 0.
var elapsed := 0.
func _process(dt: float) -> void:
	if not actor or Game.settings.ui_reduce_motion or not is_visible_in_tree():
		return
	idle_time += dt
	if idle_time >= 1./24.:
		elapsed += minf(idle_time,.1)
		actor.dpm.state.camera_yaw = .085 + .11*sin(elapsed*.63)
		actor.dpm.state.lean.x = -.044 + .023*sin(elapsed*.84)
		actor.body.update_pose(minf(idle_time,.1),Vector3.ZERO)
		idle_time = 0.
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func _draw() -> void:
	if not camera.is_inside_tree() or size.y < 1 or vp.size.x == 0:
		return
	var ground := camera.unproject_position(Vector3.ZERO)*size/Vector2(vp.size)
	draw_set_transform(ground,0,Vector2(1,.12))
	for i in range(1,22):
		draw_circle(Vector2.ZERO,zoom*size.y*(.033+.012*i),Color(0,0,0,.055))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(vp.get_texture(),Rect2(Vector2.ZERO,size),false)

func inspect(slot: String) -> void:
	var head := slot in ["head","helmet"]
	var rear := slot == "backpack"
	_animate(Vector3(PI+.37 if rear else -.42,1.58 if head else (1.07 if slot=="gloves" else 1.18),3.12 if head else 1.89))

func _animate(to: Vector3) -> void:
	if motion: motion.kill()
	var start := Vector3(yaw,target,zoom)
	to.x = yaw+wrapf(to.x-yaw,-PI,PI)
	if Game.settings.ui_reduce_motion:
		_move(to)
		return
	motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_method(_move,start,to,.25)

func _move(v: Vector3) -> void:
	yaw = v.x
	target = v.y
	zoom = v.z
	elevation = .02
	frame()

func turn(angle: float) -> void:
	_animate(Vector3(angle,.9,1.))

func face(angle: float) -> void:
	if motion: motion.kill()
	yaw = angle
	elevation = 0.02
	target = .90
	zoom = 1.0
	frame()

func frame() -> void:
	if size.x > 1 and size.y > 1:
		# UI units can be much smaller than screen pixels at high DPI.
		# Supersample the fitting alone and bound its render target on large screens.
		var to_screen := get_viewport().get_final_transform() * get_global_transform_with_canvas()
		var pixels := size * to_screen.get_scale().abs()
		var scale_factor := minf(1.25,1440.0 / maxf(1.0,maxf(pixels.x,pixels.y)))
		var resolution := Vector2i((pixels * scale_factor).round()).maxi(2)
		if vp.size != resolution:
			vp.size = resolution
	var center := Vector3.UP * target
	var distance := 4.105 * maxf(1.0, .59 * size.y / maxf(1,size.x)) / zoom
	var eye := Vector3(0,0,-distance).rotated(Vector3.RIGHT,elevation).rotated(Vector3.UP,yaw)
	camera.look_at_from_position(center + eye,center)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask or event is InputEventMouseButton:
		if motion: motion.kill()
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			yaw -= event.relative.x * .011
			elevation = clampf(elevation + event.relative.y * .008,-.7,.7)
		elif event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			target = clampf(target + event.relative.y * .004,.2,1.7)
		else:
			return
		frame()
	if event is InputEventMouseButton and event.pressed:
		if event.double_click:
			face(0)
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom = clampf(zoom * (1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else .87),.75,3.4)
			frame()
