extends Node3D
## Films the real player body moving in the DPM arena, front and side, one step cycle per strip,
## and prints how far the head, chest, hips and weapon wander over the cycle.
##   godot --path . --position -4000,-4000 res://tools/survivor/anim/walk_film.tscn -- <folder> [slow,brisk,walk,sprint,aim,strafe,back,bare]

const COUNT := 8
const LIMIT := 120.0
const SAVE := "user://walk_film_profile.save"

var _arena: DPMArena
var _cam := Camera3D.new()

func _ready() -> void:
	get_tree().create_timer(LIMIT).timeout.connect(_fail.bind("timed out"))
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		return _fail("usage: -- <folder> [modes]")
	var modes := (args[1] if args.size() > 1 else "walk,sprint").split(",")
	Profile.save_path = SAVE
	Profile.new_profile()
	get_window().size = Vector2i(1680, 360)
	_arena = DPMArena.new()
	add_child(_arena)
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 2.4
	_cam.cull_mask = 0xFFFFF & ~PlayerBody.FP_ONLY_LAYER
	add_child(_cam)
	for n in 3:
		await get_tree().physics_frame
	var p := _arena.player
	_cam.make_current()
	p.intent_override = DPMIntent.new()
	p.global_position = Vector3(0, 0.02, 40)
	get_tree().physics_frame.connect(func():
		p.intent_override.yaw = p._yaw
		p.stamina = p.max_stamina)
	for mode in modes:
		await _film(mode, args[0])
	get_tree().quit()

func _film(mode: String, folder: String) -> void:
	var p := _arena.player
	var i := p.intent_override
	# Full walk input reaches the jog clip. Sample both walking speeds with analog input.
	i.move = {"slow": Vector2.UP * 0.95 / p.dpm.cfg.walk_speed, "brisk": Vector2.UP * 2.0 / p.dpm.cfg.walk_speed,
		"walk": Vector2(0, -1), "sprint": Vector2(0, -1), "aim": Vector2(0, -1), "strafe": Vector2(1, 0),
		"back": Vector2(0, 1), "bare": Vector2(0, -1)}[mode]
	if mode == "bare":
		p.weapons._set_weapon("")
	i.sprint = mode == "sprint"
	i.aiming = mode == "aim"
	if mode == "aim":
		Input.action_press("aim")
	else:
		Input.action_release("aim")
	p.global_position = Vector3(0, 0.02, 40)
	await get_tree().create_timer(1.6).timeout
	var b := p.body
	var shots := {"front": [], "side": []}
	var stats := {}
	for view in ["front", "side"]:
		var target := 0
		var last := b.phase()
		var started := false
		while target < COUNT:
			_aim_camera(p, view)
			await get_tree().process_frame
			var ph := b.phase()
			var at := float(target) / COUNT
			var crossed := (ph >= at and last < at) or (target == 0 and ph < last)
			last = ph
			if not started:
				if target == 0 and crossed:
					started = true
				else:
					continue
			elif not crossed:
				_sample(b, stats)
				continue
			_sample(b, stats)
			await RenderingServer.frame_post_draw
			shots[view].append(get_viewport().get_texture().get_image())
			target += 1
	for view: String in shots:
		var row: Array = shots[view]
		var w := 210
		var strip := Image.create(w * COUNT, row[0].get_height(), false, row[0].get_format())
		for k in row.size():
			var img: Image = row[k]
			strip.blit_rect(img, Rect2i((img.get_width() - w) / 2, 0, w, img.get_height()), Vector2i(k * w, 0))
		strip.save_png("%s/%s_%s.png" % [folder, mode, view])
	var v := p.dpm.state.horizontal_speed()
	var line := "%-7s %.2f m/s %.1f steps/s" % [mode, v, 2.0 * v / b.anim.stride(b.anim.velocity)]
	for key: String in stats:
		var r: Vector2 = stats[key]
		line += "  %s %.1f" % [key, r.y - r.x]
	print(line)

func _aim_camera(p: Player, view: String) -> void:
	var o := p.global_position
	var eye := o + Vector3.UP * 1.0 + (-p.global_basis.z * 5.0 if view == "front" else p.global_basis.x * 5.0)
	_cam.look_at_from_position(eye, o + Vector3.UP * 1.0)

## Peak-to-peak wander, in body space: centimetres for positions, degrees for turns.
func _sample(b: PlayerBody, stats: Dictionary) -> void:
	var j := b.joints
	var inv := b.global_basis.inverse()
	var chest: Basis = j.torso
	var head: Vector3 = j.head
	var grip: Vector3 = j.get("grip", Vector3.ZERO)
	var vals := {
		"head_x": head.x * 100, "head_y": head.y * 100, "pelvis_x": (j.pelvis as Vector3).x * 100,
		"pelvis_y": (j.pelvis as Vector3).y * 100, "grip_x": grip.x * 100, "grip_y": grip.y * 100,
		"chest_roll": rad_to_deg(chest.get_euler().z), "chest_yaw": rad_to_deg(chest.get_euler().y),
		"head_roll": rad_to_deg((j.head_basis as Basis).get_euler().z),
	}
	for k: String in vals:
		var v: float = vals[k]
		var r: Vector2 = stats.get(k, Vector2(v, v))
		stats[k] = Vector2(minf(r.x, v), maxf(r.y, v))

func _fail(why: String) -> void:
	printerr("WALK FILM FAILED: ", why)
	get_tree().quit(1)
