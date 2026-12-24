extends Node
## Run with python -m tools.architecture.puas.lifecycle. The launcher puts a
## unique sentinel in a fresh data root. Never create or replace it from Godot.
const Runtime := preload("res://scripts/world/puas/runtime.gd")
const Program := preload("res://assets/puas/wharf.json")
const Wharf := preload("res://scenes/puas/wharf.tscn")

var mode := ""
var scratch := ""
var previous: Raid
var detached: WeakRef
var complete := false
var failures: PackedStringArray


func _check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var prefix := ProjectSettings.globalize_path("res://.godot/puas-lifecycle-")
	if args.size() != 2 or not OS.get_user_data_dir().begins_with(prefix) \
			or Profile.save_path != Profile.DEFAULT_PATH or not Profile.has_save() \
			or FileAccess.get_file_as_string(Profile.DEFAULT_PATH) != args[1]:
		push_error("Missing isolated test profile. Run python -m tools.architecture.puas.lifecycle")
		get_tree().quit(2)
		return
	mode = args[0]
	Profile.currency = 3741
	Profile.flags["prior"] = mode
	if mode in ["nested", "bounds", "bindings"]:
		_reject()
	else:
		_play()


func _check_admission() -> void:
	scratch = Profile.save_path
	_check(scratch.begins_with("user://puas_") and scratch.ends_with(".json"), "scratch destination")
	_check(Profile.raid_in_progress and Profile.has_save(), "disposable deployment")
	_check(DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(scratch) + ".playing"), "writer")
	_check(not Profile.flags.has("prior"), "clean in-memory profile")


func _reject() -> void:
	var building := Node3D.new()
	var raid := Runtime.new()
	var manifest: Dictionary = Program.data.duplicate(true)
	if mode != "bindings":
		detached = weakref(building)
	if mode == "nested":
		previous = Raid.new()
		Game.raid = previous
		Sfx.world_root = previous
	elif mode == "bounds":
		manifest.walk_bounds = [0, 0, 1, 1]
	# A bare parcel with valid bounds gets as far as admission but lacks fittings.
	raid.prepare(building, manifest)
	add_child(raid)
	if mode == "bindings":
		_check_admission()
		_check(not raid.started, "invalid parcel started")
	else:
		_check(Profile.save_path == Profile.DEFAULT_PATH and not Profile.raid_in_progress, "early rejection")
		_check(not raid.started, "unexpected insertion")
	if mode == "nested":
		await get_tree().process_frame
		await get_tree().process_frame
		_check(not is_instance_valid(raid), "rejected session retained")
		get_tree().quit()
	complete = true


func _play() -> void:
	var scene := Wharf.instantiate()
	add_child(scene)
	var raid := Game.raid as Runtime
	if not raid:
		get_tree().quit(2)
		return
	_check_admission()
	await raid.ready_to_play
	_check(raid.started and not raid.testing, "manual launch mode")
	_check(raid.zone.containers.size() == 3 and raid.zone.extractions.is_empty() and raid.infected.is_empty(),
		"manual roster")
	match mode:
		"abandon":
			raid.hud._toggle_pause()
			_check(get_tree().paused, "pause menu")
			raid.hud._abandon_btn.pressed.emit()
			_check(not raid.finished and get_tree().paused, "abandon confirmation")
			raid.hud._abandon_btn.pressed.emit()
			_check(raid.finished and not get_tree().paused, "abandon")
		"close":
			Profile.notification(NOTIFICATION_WM_CLOSE_REQUEST)
			_check(Profile.save_path == scratch and Profile.has_save(), "close checkpoint")
			get_tree().quit()
		"unload", "hinge":
			if mode == "hinge":
				await _swing(raid)
			elif failures.is_empty():
				# Simulate an interrupted write alongside the admitted save.
				var partial := FileAccess.open(scratch + ".tmp", FileAccess.WRITE)
				_check(partial != null, "stage interrupted write")
				if partial:
					partial.store_string("{")
					partial.close()
			var parcel := weakref(raid.site)
			scene.queue_free()
			await get_tree().process_frame
			await get_tree().process_frame
			_check(parcel.get_ref() == null, "unloaded parcel retained")
			get_tree().quit()
		_:
			failures.append("unknown mode")
			get_tree().quit(2)
	complete = true


func _swing(raid: Runtime) -> void:
	var door: Door = raid.site.get_node("Door_staff")
	var link: NavigationLink3D = door.get_node("Threshold")
	door.force_open(raid.player.global_position)
	for i in 5:
		await get_tree().process_frame
	raid.hud._toggle_pause()
	var angle := absf(door.panel.rotation_degrees.y)
	_check(angle > 0 and angle < 85 and not link.enabled, "door in transit")
	for i in 45:
		await get_tree().process_frame
	_check(get_tree().paused and not link.enabled and is_equal_approx(angle, absf(door.panel.rotation_degrees.y)),
		"paused door or threshold changed")
	raid.hud._toggle_pause()
	for i in 45:
		await get_tree().process_frame
	_check(link.enabled and absf(door.panel.rotation_degrees.y) >= 85, "threshold after resume")


func _exit_tree() -> void:
	if mode.is_empty():
		return
	_check(complete, "case did not finish")
	_check(not detached or detached.get_ref() == null, "detached parcel retained")
	_check(Game.raid == previous and Sfx.world_root == previous, "raid or audio owner")
	_check(Profile.save_path == Profile.DEFAULT_PATH and not Profile.raid_in_progress, "profile destination")
	_check(Profile.currency == 3741 and Profile.flags.get("prior") == mode, "prior profile state")
	if not scratch.is_empty():
		_check(not FileAccess.file_exists(scratch) and not FileAccess.file_exists(scratch + ".tmp"), "save residue")
		_check(not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(scratch) + ".playing"), "writer residue")
	if previous:
		Game.raid = null
		Sfx.world_root = null
		previous.free()
	if failures.is_empty():
		print("PUAS LIFECYCLE PASS ", mode)
	else:
		push_error("Lifecycle %s failed on %s" % [mode, ", ".join(failures)])
