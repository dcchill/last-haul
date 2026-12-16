extends Node3D
## Hands-on flight range for the Kestrel. Open tools/aircraft/test_flight.tscn and run it (F6):
## a real player sits in the pilot's seat with the game's own controls and flight HUD.
##
## Range keys (on top of the flying controls): F1 refuel and rearm, F2 next loadout, F3 next
## paint, F4 damage 150, F5 repair, F6 back to the pad, F7 get out / back in, Esc quit.
##
## `-- --shot <out.png> <view>` renders one frame and quits. Views: approach (on foot, beside
## the cabin), nose (on foot, ahead of the nose), cockpit, chase, hover (chase, in a hover),
## open (doors open, on foot), wreck, far (220 m away).

const PAD := Vector3(0, 0, 0)

var heli: Aircraft
var player: Player
var hud := HudCanvas.new()
var _t := 0.0

class HudCanvas extends Control:
	var range_node: Node
	var t := 0.0
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(dt: float) -> void:
		t += dt
		queue_redraw()
	func _draw() -> void:
		var p: Player = range_node.player
		if p != null and p.aircraft != null:
			AircraftHud.draw(self, p, t)

func _ready() -> void:
	Profile.save_path = "user://aircraft_range_profile.json"
	_environment()
	_ground()
	heli = Aircraft.create("kestrel")
	add_child(heli)
	_reset(heli)
	player = Player.new()
	player.setup(Profile.loadout, Profile.character)
	add_child(player)
	player.global_position = PAD + Vector3(3.2, 0.1, -1.0)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.range_node = self
	layer.add_child(hud)
	var tip := Label.new()
	tip.position = Vector2(16, 12)
	tip.add_theme_font_size_override("font_size", 14)
	tip.add_theme_constant_override("outline_size", 4)
	tip.add_theme_color_override("font_outline_color", Color.BLACK)
	tip.text = "F1 refuel+rearm  F2 loadout  F3 paint  F4 damage  F5 repair  F6 reset  F7 out/in  Esc quit"
	layer.add_child(tip)
	var args := OS.get_cmdline_user_args()
	var shot := args.find("--shot")
	if shot >= 0 and args.size() > shot + 2:
		tip.visible = false
		_shot(args[shot + 1], args[shot + 2])
		return
	player.board_aircraft(heli, "pilot")
	Game.set_mouse_captured(true)

func _environment() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.42, 0.52, 0.62)
	mat.sky_horizon_color = Color(0.70, 0.72, 0.72)
	mat.ground_horizon_color = Color(0.45, 0.45, 0.42)
	sky.sky_material = mat
	env.environment.sky = sky
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.fog_enabled = true
	env.environment.fog_density = 0.0012
	env.environment.fog_light_color = Color(0.62, 0.66, 0.68)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 128, 0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 220.0
	add_child(sun)

## A wide field with a pad, a slope too steep to land on, a rooftop and a tree line of posts.
func _ground() -> void:
	var Course = load("res://tools/vehicles/course.gd")
	Course.slab(self, Vector3(3000, 1, 3000), Vector3(0, -0.5, 0), "grass", "pbr_grass" if PbrLib.parse("pbr_grass").size() > 0 else "concrete")
	Course.slab(self, Vector3(16, 0.1, 16), PAD + Vector3(0, 0.0, 0), "concrete", "concrete")
	Course.ramp(self, Vector3(40, 0, -10), 22.0, 30.0, 20.0)
	Course.slab(self, Vector3(18, 9, 18), Vector3(-60, 4.5, -40), "concrete", "concrete")
	for i in 14:
		var p := Vector3(-30 + i * 6.0, 7.0, -120 - (i % 3) * 5.0)
		Course.slab(self, Vector3(0.6, 14, 0.6), p, "wood", "concrete")

func _reset(a: Aircraft) -> void:
	a.linear_velocity = Vector3.ZERO
	a.angular_velocity = Vector3.ZERO
	a.global_transform = Transform3D(Basis.IDENTITY, PAD + Vector3(0, 0.12, 0))
	a.reset_physics_interpolation()
	_rearm(a)
	a.wake()

func _rearm(a: Aircraft) -> void:
	a.state.fuel_l = a.state.fuel_capacity()
	for pylon: String in a.state.stores:
		a.state.load_rounds(pylon, a.state.capacity(pylon))
	a.refresh()

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_F1:
			_rearm(heli)
		KEY_F2:
			var ids := AircraftDB.loadout_ids()
			heli.state.apply_loadout(ids[(ids.find(heli.state.loadout_id) + 1) % ids.size()])
			_rearm(heli)
			player.condition.notice.emit("Loadout: %s" % AircraftDB.loadout(heli.state.loadout_id).name, "info")
		KEY_F3:
			var ps := AircraftDB.paint_ids()
			heli.state.paint_id = ps[(ps.find(heli.state.paint_id) + 1) % ps.size()]
			heli.refresh()
		KEY_F4:
			heli._take(150.0, "test")
		KEY_F5:
			heli.state.repair(heli.state.max_health())
			heli.refresh()
		KEY_F6:
			if player.aircraft != null:
				player.leave_aircraft(true)
			if heli.wrecked:
				heli.queue_free()
				heli = Aircraft.create("kestrel")
				add_child(heli)
			heli.flight.engine_on = false
			heli.flight.rpm = 0.0
			heli.state.force_lifecycle(AircraftState.INACTIVE)
			_reset(heli)
			player.board_aircraft(heli, "pilot")
		KEY_F7:
			if player.aircraft != null:
				player.leave_aircraft()
			elif not heli.wrecked:
				player.board_aircraft(heli, heli.free_seat("pilot"))
		KEY_ESCAPE:
			get_tree().quit()

# ------------------------------------------------------------------ screenshots

func _shot(path: String, view: String) -> void:
	heli.state.apply_loadout("mixed")
	_rearm(heli)
	for i in 30:
		await get_tree().physics_frame
	match view:
		"approach", "nose", "open", "far", "wreck":
			if view == "open":
				heli.open["door_r"] = true
				heli.open["door_l"] = true
			if view == "wreck":
				player.global_position = Vector3(0, 0.1, 200)
				heli.last_impact = 30.0
				heli.destroy("test")
				for i in 240:
					await get_tree().physics_frame
			var stand := {"approach": Vector3(4.6, 0, -3.4), "nose": Vector3(1.2, 0, -7.0), "open": Vector3(4.2, 0, -3.0),
				"far": Vector3(150, 0, -160), "wreck": Vector3(6.0, 0, -5.0)}[view] as Vector3
			_stand_looking(stand, heli.global_position + Vector3(0, 1.4 if view != "far" else 2.0, 0.6 if view != "nose" else -0.4))
		"cockpit", "chase", "hover":
			player.board_aircraft(heli, "pilot")
			player.aircraft_view.third_person = view != "cockpit"
			if view == "hover":
				heli.flight.engine_on = true
				heli.flight.rpm = 1.0
				heli.state.force_lifecycle(AircraftState.READY)
				heli.global_position += Vector3.UP * 6.0
				heli.flight.sync_targets()
				heli.pilot_input.hover = true
	# Settle on simulated time, not frames: an uncapped frame rate draws many frames a tick.
	for i in 150:
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()

func _stand_looking(at: Vector3, target: Vector3) -> void:
	player.global_position = at + Vector3.UP * 0.05
	var d := target - (at + Vector3.UP * 1.65)
	player._yaw = atan2(-d.x, -d.z)
	player._pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player.reset_physics_interpolation()
