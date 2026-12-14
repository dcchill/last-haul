extends Node3D
## Draws clips on the survivor as a strip of moments.
##   godot --path . --position -4000,-4000 res://tools/survivor/anim/strip.tscn -- <folder> <clip|all> [side|front|both]
const CLIPS := "res://assets/survivor/anim/survivor_clips.glb"
const COUNT := 8
const GAP := 1.5

var _cam := Camera3D.new()
var _models: Array[SurvivorModel] = []
var _marks: Array[MeshInstance3D] = []

## Seconds before the tool gives up, so a failed run never leaves a window open.
const LIMIT := 120.0

func _ready() -> void:
	# Both exits are armed first. A script error below stops _ready before its own quit().
	get_tree().create_timer(LIMIT).timeout.connect(_fail.bind("timed out after %d s" % LIMIT))
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		return _fail("usage: -- <folder> <clip|all> [side|front|both]")
	var packed := load(CLIPS) as PackedScene
	if packed == null:
		return _fail("cannot load %s; run --import first" % CLIPS)
	get_window().size = Vector2i(1680, 330)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("5c6064")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dfe4ec")
	env.ambient_light_energy = 1.1
	_cam.environment = env
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 2.35
	add_child(_cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 50, 0)
	sun.light_energy = 1.6
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = BoxMesh.new()
	floor_mesh.mesh.size = Vector3(40, 0.02, 40)
	floor_mesh.position.y = -0.01
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("3d4043")
	floor_mesh.material_override = mat
	add_child(floor_mesh)
	for i in COUNT:
		var m := SurvivorModel.create({})
		add_child(m)
		_models.append(m)
	var source := packed.instantiate()
	add_child(source)
	source.visible = false
	var player := source.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var from := source.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var wanted := player.get_animation_list() if args[1] == "all" else PackedStringArray(args[1].split(","))
	var views := ["side", "front"] if args.size() < 3 or args[2] == "both" else [args[2]]
	for clip in wanted:
		if not player.has_animation(clip):
			return _fail("no clip named " + clip)
		var length := player.get_animation(clip).length
		player.play(clip)
		for i in COUNT:
			player.seek(length * i / (COUNT if length <= 1.01 and not clip.begins_with("act_") else COUNT - 1), true)
			_copy(from, _models[i])
		for view in views:
			for i in COUNT:
				var side: bool = view == "side"
				_models[i].rotation.y = -PI / 2 if side else PI
				_models[i].position = Vector3((i - (COUNT - 1) * 0.5) * GAP, 0, 0)
			_cam.position = Vector3(0, 0.95, 8)
			for n in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [args[0], clip, view])
	get_tree().quit()

func _fail(why: String) -> void:
	printerr("STRIP FAILED: ", why)
	get_tree().quit(1)

func _copy(from: Skeleton3D, to: SurvivorModel) -> void:
	for b in from.get_bone_count():
		var t := to.skeleton.find_bone(from.get_bone_name(b))
		if t >= 0:
			to.skeleton.set_bone_pose_rotation(t, from.get_bone_pose_rotation(b))
			if from.get_bone_name(b) == "Hips":
				to.skeleton.set_bone_pose_position(t, from.get_bone_pose_position(b))
