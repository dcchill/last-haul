extends Node3D
## Hands-on greybox driving test. Open tools/vehicles/test_drive.tscn and run it (F6).
## `-- --shot <out.png> [spot]` renders one frame and quits; add `--open`, `--seat` (a real
## seated player's view) or `--seat --chase`.

const Course = preload("res://tools/vehicles/course.gd")

var car: Vehicle
var input := VehicleInput.new()
var spots: Array = []
var camera := Camera3D.new()
var hud := Label.new()
var distance := 7.5
var _yaw := 0.0
var _spot := 0
## Turns the camera off the tail, for renders of the front.
var _yaw_offset := 0.0

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.62, 0.68)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.72, 0.75)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	spots = Course.build(self)
	car = Vehicle.create("suv_utility")
	car.input = input
	add_child(car)
	camera.top_level = true
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.far = 900.0
	add_child(camera)
	camera.current = true
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.position = Vector2(16, 12)
	hud.add_theme_font_size_override("font_size", 18)
	hud.add_theme_constant_override("outline_size", 5)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	layer.add_child(hud)
	var args := OS.get_cmdline_user_args()
	var shot := args.find("--shot")
	_go(int(args[shot + 2]) if shot >= 0 and args.size() > shot + 2 else 0)
	if "--open" in args:
		for id: String in car.def.model.openings:
			car.set_open(id, true)
	if shot >= 0:
		_yaw_offset = deg_to_rad(145.0)
		if "--seat" in args:
			_seat("--chase" in args)
		_shoot(args[shot + 1])

func _shoot(path: String) -> void:
	car.drive.engine_running = true
	for i in 90:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()

## Boards a real player, for renders of what the driver sees.
func _seat(chase: bool) -> void:
	Profile.save_path = "user://vehicle_shot_profile.json"
	var player := Player.new()
	player.setup(Profile.loadout, Profile.character)
	add_child(player)
	player.global_position = car.global_position + Vector3(-3, 0, 0)
	car.input = null
	player.board(car, "driver")
	player.vehicle_view.third_person = chase
	hud.visible = false

func _go(i: int) -> void:
	_spot = clampi(i, 0, spots.size() - 1)
	_place(spots[_spot][1])

func _place(xf: Transform3D) -> void:
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.global_transform = xf
	car.reset_physics_interpolation()
	car.wake()
	_yaw = xf.basis.get_euler().y

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(4.5, distance - 0.8)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(18.0, distance + 0.8)
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.is_action("vehicle_ignition"):
		if car.drive.engine_running or car.drive.cranking > 0.0:
			car.drive.stop_engine()
		else:
			car.drive.start_engine()
		return
	match event.physical_keycode:
		KEY_R:
			# Set it back on its wheels where it is.
			_place(Transform3D(Basis(Vector3.UP, car.global_rotation.y), car.global_position + Vector3.UP * 0.6))
		KEY_BRACKETLEFT:
			car.set_cargo_mass(car.cargo_mass - 50.0)
		KEY_BRACKETRIGHT:
			car.set_cargo_mass(minf(car.cargo_mass + 50.0, float(car.def.cargo.max_kg)))
		KEY_L:
			car.lights_on = not car.lights_on
		KEY_O:
			# Swing every door, the hood and the tailgate.
			for id: String in car.def.model.openings:
				car.set_open(id, not car.is_open(id))
		KEY_ESCAPE:
			get_tree().quit()
		_:
			if event.physical_keycode >= KEY_1 and event.physical_keycode < KEY_1 + spots.size():
				_go(event.physical_keycode - KEY_1)

func _physics_process(_dt: float) -> void:
	input.read_local()
	if car.global_position.y < -20.0:
		_go(_spot)

func _process(dt: float) -> void:
	var xf := car.get_global_transform_interpolated()
	var fwd := -xf.basis.z
	if Vector2(fwd.x, fwd.z).length() > 0.3:
		_yaw = lerp_angle(_yaw, atan2(-fwd.x, -fwd.z), 1.0 - exp(-4.0 * dt))
	var look := xf.origin + Vector3.UP * 1.3
	var at := look + Basis(Vector3.UP, _yaw + _yaw_offset) * Vector3(0, 1.3 + distance * 0.12, distance)
	var q := PhysicsRayQueryParameters3D.create(look, at, 1, [car.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		at = look.lerp(hit.position, 0.9)
	camera.global_position = at
	camera.look_at(look)
	_write_hud()

func _write_hud() -> void:
	var d := car.drive
	var engine := "RUNNING" if d.engine_running else ("starting..." if d.cranking > 0.0 else ("FLOODED" if d.flooded else "OFF - press K"))
	var grounds: Array[String] = []
	var sliding := 0
	for w in d.wheels:
		grounds.append(w.surface if w.grounded else "-")
		sliding += int(w.sliding)
	hud.text = "%s  |  engine %s\n%3.0f km/h   gear %s   %4.0f rpm\nwheels: %s%s\ncargo %d kg\n\nW/S drive, brake, reverse   A/D steer   Space handbrake   K ignition\nR right the car   1-%d jump to area (%s)   [ ] cargo   wheel zoom   L lights   O open all   Esc quit" % [
		car.def.name, engine, car.speed_kmh(), "R" if d.gear < 0 else str(d.gear + 1), d.rpm,
		" / ".join(grounds), "   SLIDING" if sliding > 0 else "", int(car.cargo_mass),
		spots.size(), ", ".join(spots.map(func(s): return s[0]))]
