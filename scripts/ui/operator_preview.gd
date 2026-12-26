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
	if slot in ["legs","boots","belt"]:
		_animate(Vector3(-.42,{"legs":.56,"boots":.25,"belt":.95}[slot],1.89))
		return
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
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.position if not event.double_click else Vector2.INF
			_dragging = false
		else:
			if not _dragging and event.position.distance_to(_press) <= 5.:
				var k := pick(event.position)
				if k:
					picked.emit(k)
			_press = Vector2.INF
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if not _dragging and event.position.distance_to(_press) <= 5.:
				return
			_dragging = true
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

## Only project the live pose on mouse release. Resolve overlaps by depth so
## sleeves, hands and the pack still win on the far side of a full turn.
signal picked(slot: String)
var _press := Vector2.INF
var _dragging := false

func pick(at: Vector2) -> String:
	if not actor or not Rect2(Vector2.ZERO,size).has_point(at):
		return ""
	var pixel := at*Vector2(vp.size)/size
	var origin := camera.project_ray_origin(pixel)
	var ray := camera.project_ray_normal(pixel)
	var body := actor.body
	var j := body.joints
	var hits := []
	var top := "outer" if shown.outer else "base"
	var chest: Vector3 = j.pelvis.lerp(j.neck,.61)
	var front: Vector3 = -j.torso.z
	var areas := [
		["helmet" if shown.helmet else "head",j.head+Vector3.UP*.035,Vector3(.133,.166,.152)],
		[top,chest,Vector3(.17,.238,.12)],
		["legs",j.pelvis-Vector3.UP*.074,Vector3(.18,.138,.13)]]
	if shown.belt:
		areas.append(["belt",j.pelvis+Vector3.UP*.077,Vector3(.212,.059,.165)])
	if shown.armor:
		areas.append(["armor",chest,Vector3(.21,.219,.172)])
	if shown.rig:
		areas.append(["rig",chest+front*.165-Vector3.UP*.065,Vector3(.195,.115,.086)])
	for side in ["l","r"]:
		var hip: Vector3 = j["hip_"+side]
		var ankle: Vector3 = j["ankle_"+side]
		var elbow: Vector3 = j["elbow_"+side]
		var wrist: Vector3 = j["wrist_"+side]
		areas.append(["legs",hip.lerp(ankle,.46),Vector3(.111,.371,.119)])
		areas.append(["boots",ankle+front*.044,Vector3(.09,.114,.156)])
		areas.append([top,elbow.lerp(wrist,.36),Vector3(.084,.105,.09)])
		areas.append(["gloves",wrist+(wrist-elbow).normalized()*.06,Vector3.ONE*.09])
	for area in areas:
		var center: Vector3 = body.to_global(area[1])
		var radii: Vector3 = area[2]
		var space := Transform3D(body.global_basis.scaled_local(radii),center).affine_inverse()
		var hit := Geometry3D.segment_intersects_sphere(space*origin,space*(origin+ray*20.),Vector3.ZERO,1.)
		if not hit.is_empty():
			hits.append([origin.distance_squared_to(space.affine_inverse()*hit[0]),area[0]])
	# Back plate, external storage and belt use the real mounted bounds.
	for slot in ["backpack","belt","primary"]:
		var root: Node3D = body._gear.get(slot,{}).get("node")
		if slot == "belt": root = body._belt
		if slot == "primary": root = body._weapon
		if not root or not root.is_visible_in_tree():
			continue
		for mesh: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
			if not mesh.is_visible_in_tree() or not mesh.mesh or mesh.mesh.resource_name == "jcc_harness":
				continue
			var local := mesh.global_transform.affine_inverse()
			var point = mesh.get_aabb().intersects_ray(local*origin,local.basis*ray)
			if point != null:
				hits.append([origin.distance_squared_to(mesh.to_global(point)),slot])
	if hits.is_empty():
		return ""
	hits.sort_custom(func(a,b): return a[0]<b[0])
	return hits.front()[1]
