extends "res://tools/animation_review/review.gd"
## Play the unmodified private glTF, bypassing the survivor retarget and game layers.
const SOURCE_HASH := "6e0923cd1c861e7649b0f44c5a29784c27581320066a057c71e455f6be3a386e"
const BIN_HASH := "739c778446c13b3e364a7babd3db67b2c65a62130568e0018d211e78411d67d5"
var player: AnimationPlayer

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or FileAccess.get_sha256(args[0]) != SOURCE_HASH or FileAccess.get_sha256(args[0].get_basename()+".bin") != BIN_HASH:
		push_error("Expected calibrated original .gltf path and action")
		get_tree().quit(1)
		return
	setup_stage([])
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(args[0], state) != OK:
		get_tree().quit(1)
		return
	var source := document.generate_scene(state, 60.0, false, false)
	add_child(source)
	player = source.find_children("*","AnimationPlayer",true,false)[0]
	var camera := source.find_child("InitialViewCamera", true, false) as Camera3D
	camera.make_current()
	camera.environment = get_child(0).environment
	print(player.get_animation_list(), " FOV ",camera.fov)
	if not player.has_animation(args[1]):
		get_tree().quit(1)
		return
	player.play(args[1])
	if args.size() < 3:
		return
	player.pause()
	var rig := source.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var dir := args[2]
	DirAccess.make_dir_recursive_absolute(dir)
	var trace := FileAccess.open(dir+"/source.csv",FileAccess.WRITE)
	for i in range(roundi(player.current_animation_length*60)+1):
		player.seek(i/60.0,true)
		var row := PackedStringArray([str(i)])
		for bone in ["body_0193","mag_0198","Bip001 L Hand_010","Bip001 R Hand_093"]:
			var index := rig.find_bone(bone)
			if index < 0:
				push_error("Unrecognized joint "+bone)
				get_tree().quit(1)
				return
			var v := rig.global_transform * rig.get_bone_global_pose(index).origin
			row.append_array([str(v.x),str(v.y),str(v.z)])
		trace.store_csv_line(row)
		if args.has("film") or i%10 == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(dir+"/%04d.jpg"%i,.96)
	get_tree().quit()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or not player:
		return
	match event.keycode:
		KEY_SPACE:
			if player.is_playing():
				player.pause()
			else:
				player.play()
		KEY_LEFT, KEY_RIGHT:
			player.pause()
			var step := 1 if event.keycode == KEY_RIGHT else -1
			player.seek(clampf(player.current_animation_position+step/60.0,0,player.current_animation_length),true)
		KEY_1: player.speed_scale = 1
		KEY_2: player.speed_scale = .25
