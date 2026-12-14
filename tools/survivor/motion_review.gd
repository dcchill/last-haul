extends Node
## Films the player body through scripted movement on the DPM range, and measures it.
##   godot --path . --position -4000,-4000 --fixed-fps 60 res://tools/survivor/motion_review.tscn -- <folder> [scenes|all] [item|none] [flags]
## Each scene saves <name>.png: one row per view (side, chase, first person looking down), one
## column per moment. Flags: pack, limp, arm, frames (also saves every second frame for a video).

const COUNT := 9
## A layer of its own for the first-person weapon.
const VIEWMODEL := 1 << 17
const CELL := Vector2i(230, 300)
## Seconds before the tool gives up, so a failed run never leaves a window open.
const LIMIT := 400.0
const SAVE := "user://motion_review_profile.json"

## name -> [station, settle ticks, recorded ticks, {tick: changes}]. Changes set DPMIntent fields,
## or yaw/pitch. `up` moves forward.
const SCENES := {
	"idle": ["flat", 60, 240, {}],
	"walk": ["flat", 60, 54, {-50: {"move": Vector2(0, -1)}}],
	"start_stop": ["flat", 30, 90, {0: {"move": Vector2(0, -1)}, 50: {"move": Vector2.ZERO}}],
	"sprint": ["flat", 90, 40, {-80: {"move": Vector2(0, -1), "sprint": true}}],
	"sprint_stop": ["flat", 90, 60, {-80: {"move": Vector2(0, -1), "sprint": true}, 8: {"move": Vector2.ZERO, "sprint": false}}],
	"strafe": ["flat", 60, 54, {-50: {"move": Vector2(1, 0)}}],
	"back": ["flat", 60, 54, {-50: {"move": Vector2(0, 1)}}],
	"reverse": ["flat", 60, 60, {-50: {"move": Vector2(1, 0)}, 10: {"move": Vector2(-1, 0)}}],
	"turn": ["flat", 30, 60, {4: {"yaw": 1.4}}],
	"look_up": ["flat", 40, 40, {-30: {"pitch": 0.7}}],
	"look_down": ["flat", 40, 40, {-30: {"pitch": -0.7}}],
	"crouch": ["flat", 40, 60, {6: {"crouch": true}}],
	"crouch_walk": ["flat", 80, 60, {-70: {"crouch": true, "move": Vector2(0, -1)}}],
	"prone": ["flat", 40, 70, {4: {"prone_pressed": true}}],
	"crawl": ["flat", 120, 90, {-110: {"prone_pressed": true}, -60: {"move": Vector2(0, -1)}}],
	"jump": ["flat", 60, 60, {-40: {"move": Vector2(0, -1)}, 4: {"jump_pressed": true}}],
	"jump_still": ["flat", 40, 66, {4: {"jump_pressed": true}}],
	"slide": ["flat", 80, 90, {-70: {"move": Vector2(0, -1), "sprint": true}, 4: {"crouch": true, "crouch_pressed": true}}],
	"dive": ["flat", 80, 90, {-70: {"move": Vector2(0, -1), "sprint": true}, 4: {"dive_pressed": true}, 30: {"move": Vector2.ZERO, "sprint": false}}],
	"vault": ["low_barrier", 70, 66, {-60: {"move": Vector2(0, -1)}, -25: {"jump_pressed": true}, 0: {"jump_pressed": true}}],
	"step_up": ["no_room", 20, 60, {-10: {"move": Vector2(0, -1)}, 8: {"jump_pressed": true}}],
	"climb": ["high_ledge", 60, 70, {-50: {"move": Vector2(0, -1)}, 4: {"jump_pressed": true}}],
	"ladder": ["flat", 30, 110, {4: {"ladder": 2.8}}],
	"stairs": ["stairs", 40, 90, {-30: {"move": Vector2(0, -1)}}],
	"ramp": ["ramp", 40, 90, {-30: {"move": Vector2(0, -1)}}],
	"stagger": ["flat", 40, 60, {6: {"shove": Vector3(0, 0, 4.5)}}],
	"fall": ["gap", 20, 80, {-10: {"move": Vector2(0, -1)}}],
	"swim_idle": ["pool", 60, 120, {}],
	"swim": ["pool", 60, 60, {-30: {"move": Vector2(0, 1)}}],
}

var arena: DPMArena
var folder := ""
var flags: PackedStringArray = []
var views: Array[SubViewport] = []
var cams: Array[Camera3D] = []
var _failed := false

func _ready() -> void:
	# Both exits are armed first. A script error below stops _ready before its own quit().
	get_tree().create_timer(LIMIT, true, false, true).timeout.connect(_fail.bind("timed out after %d s" % LIMIT))
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		return _fail("usage: -- <folder> [scenes|all] [item|none] [flags]")
	folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	var wanted := SCENES.keys() if args.size() < 2 or args[1] == "all" else Array(args[1].split(","))
	var item := args[2] if args.size() > 2 else "rifle_ak47"
	if args.size() > 3:
		flags = args[3].split(",")
	for n in wanted:
		if not SCENES.has(n):
			return _fail("no scene named %s" % n)
	_dress(item)
	for v in 3:
		var vp := SubViewport.new()
		vp.size = CELL
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.msaa_3d = Viewport.MSAA_4X
		add_child(vp)
		var cam := Camera3D.new()
		cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		cam.far = 60.0
		vp.add_child(cam)
		views.append(vp)
		cams.append(cam)
	cams[0].projection = Camera3D.PROJECTION_ORTHOGONAL
	cams[0].size = 2.3
	cams[0].cull_mask &= ~(PlayerBody.FP_ONLY_LAYER | VIEWMODEL)
	cams[1].fov = 48.0
	cams[1].cull_mask &= ~(PlayerBody.FP_ONLY_LAYER | VIEWMODEL)
	cams[2].fov = 85.0
	cams[2].near = 0.03
	cams[2].cull_mask &= ~PlayerBody.UPPER_LAYER
	for n: String in wanted:
		await _film(n)
	get_tree().quit()

func _fail(why: String) -> void:
	if not _failed:
		_failed = true
		printerr("REVIEW FAILED: ", why)
		get_tree().quit(1)

func _dress(item: String) -> void:
	Profile.save_path = SAVE
	Profile.new_profile()
	Profile.loadout.unequip("primary")
	if item != "none":
		var gun := ItemStack.create(item, 1)
		gun.rounds = int(gun.def().weapon.mag)
		Profile.loadout.equip("primary", gun)
	if "pack" in flags:
		for slot_item: Array in [["backpack", "backpack_medium"], ["armor", "armor_medium"], ["helmet", "helmet_basic"]]:
			if ItemDB.has_item(slot_item[1]) if ItemDB.has_method("has_item") else true:
				Profile.loadout.equip(slot_item[0], ItemStack.create(slot_item[1], 1))
	else:
		Profile.loadout.unequip("backpack")
	if "limp" in flags:
		Profile.injuries.leg_l = 0.8
	if "arm" in flags:
		Profile.injuries.arm_l = 0.9

func _film(scene: String) -> void:
	var spec: Array = SCENES[scene]
	arena = DPMArena.new()
	add_child(arena)
	for vp in views:
		vp.world_3d = arena.get_world_3d()
	var p := arena.player
	var i := DPMIntent.new()
	p.intent_override = i
	Game.set_mouse_captured(false)
	p.global_position = arena.spots[spec[0]]
	p.velocity = Vector3.ZERO
	p._yaw = 0.0
	p.reset_physics_interpolation()
	if p.weapons.stack == null and Profile.loadout.slots.get("primary") != null:
		p.weapons.request_slot("primary")
	elif Profile.loadout.slots.get("primary") == null:
		p.weapons.request_slot("")
	for n in 50:
		await get_tree().physics_frame
	var settle: int = spec[1]
	var total: int = spec[2]
	var steps: Dictionary = spec[3]
	var sheet := Image.create(CELL.x * COUNT, CELL.y * 3, false, Image.FORMAT_RGB8)
	var shot := 0
	var m := Measure.new()
	var side_from := p.global_position
	for n in range(-settle, total):
		if steps.has(n):
			_apply(i, p, steps[n])
		i.yaw = p._yaw
		p.stamina = p.max_stamina
		_aim_cameras(p)
		_mark_viewmodel(p)
		await get_tree().physics_frame
		await get_tree().process_frame
		if n < 0:
			continue
		m.add(p)
		var due := shot < COUNT and n >= roundi(float(total - 1) * shot / (COUNT - 1))
		if due or ("frames" in flags and n % 2 == 0):
			_aim_cameras(p)
			await RenderingServer.frame_post_draw
			var row := Image.create(CELL.x * 3, CELL.y, false, Image.FORMAT_RGB8)
			for v in 3:
				var img := views[v].get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				row.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(CELL.x * v, 0))
				if due:
					sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(CELL.x * shot, CELL.y * v))
			if "frames" in flags:
				row.save_jpg("%s/%s_%04d.jpg" % [folder, scene, n / 2], 0.9)
			if due:
				shot += 1
	sheet.save_png("%s/%s.png" % [folder, scene])
	print("%-12s %s" % [scene, m.report()])
	arena.queue_free()
	await get_tree().process_frame

## The first-person weapon is only for the first-person view.
func _mark_viewmodel(p: Player) -> void:
	if p.weapons.viewmodel == null:
		return
	for mi: VisualInstance3D in p.weapons.viewmodel.find_children("*", "VisualInstance3D", true, false):
		mi.layers = VIEWMODEL

func _apply(i: DPMIntent, p: Player, changes: Dictionary) -> void:
	for key: String in changes:
		match key:
			"yaw": p._yaw = changes.yaw
			"pitch":
				p._pitch = changes.pitch
				i.pitch = changes.pitch
			"shove": p.dpm.apply_knockback(changes.shove)
			"ladder":
				var route: Array[Vector3] = [p.global_position + Vector3.UP * changes.ladder,
					p.global_position + Vector3.UP * changes.ladder + Vector3.FORWARD * 0.8]
				p.dpm.begin_ladder(route)
			_: i.set(key, changes[key])

func _aim_cameras(p: Player) -> void:
	var at := p.get_global_transform_interpolated().origin
	cams[0].global_position = at + Vector3(6, 0.95, 0)
	cams[0].look_at(at + Vector3(0, 0.95, 0))
	cams[1].global_position = at + Vector3(-1.5, 1.9, -2.6)
	cams[1].look_at(at + Vector3(0, 0.85, 0))
	var eye := p.camera.get_global_transform_interpolated()
	cams[2].global_transform = Transform3D(Basis(Vector3.UP, p._yaw) * Basis(Vector3.RIGHT, -0.95), eye.origin)

## Numbers that show up as sliding, popping or stuttering.
class Measure:
	const WATCH := ["head", "wrist_l", "wrist_r", "ankle_l", "ankle_r", "pelvis"]
	var last := {}
	var speed := {}
	var jolt := 0.0
	var jolt_at := ""
	var tick := 0
	var landings: Array[int] = []
	var clips: Array[String] = []
	var phase := -1.0

	func add(p: Player) -> void:
		var b := p.body
		tick += 1
		for j: String in WATCH:
			if not b.joints.has(j):
				continue
			var at: Vector3 = b.joints[j]
			if last.has(j):
				var v: Vector3 = (at - last[j]) * 60.0
				if speed.has(j) and v.distance_to(speed[j]) > jolt:
					jolt = v.distance_to(speed[j])
					jolt_at = "%s@%d" % [j, tick]
				speed[j] = v
			last[j] = at
		if phase >= 0.0 and (b.phase() < phase or (phase < 0.5 and b.phase() >= 0.5)):
			landings.append(tick)
		phase = b.phase()
		var clip := b._clip if b._clip != "" else "steps"
		if clips.is_empty() or clips[-1] != clip:
			clips.append(clip)

	func report() -> String:
		return "speed change %.1f m/s (%s)  landings %s  clips %s" % [jolt, jolt_at, landings, clips]
