extends Node
## Run game-side stages against a snapshot. Only publish after the isolated game exits.
signal progress(message: String)
var pid := -1
var cancelled := false
var attempt := ""
var engine := ""
var game_root := ""

func cancel() -> void:
	cancelled = true
	if pid > 0 and OS.is_process_running(pid):
		OS.kill(pid)

func _exit_tree() -> void:
	cancel()

func _failure(message: String) -> Dictionary:
	return {"ok":false, "message":message, "staging":attempt}

func _stage(label: String, marker: String, args: Array) -> Dictionary:
	progress.emit(label)
	var log_path := attempt.path_join(marker+".log")
	var flags := PackedStringArray(["--path",game_root,"--log-file",log_path])
	flags.append_array(PackedStringArray(args))
	pid = OS.create_process(engine,flags)
	if pid <= 0: return _failure("Could not start the Godot game executable.")
	var deadline := Time.get_ticks_msec()+600000
	while OS.is_process_running(pid):
		if Time.get_ticks_msec()>deadline:
			cancel()
			return _failure(label+" timed out.")
		await get_tree().create_timer(0.15).timeout
	var code := OS.get_process_exit_code(pid)
	pid = -1
	if cancelled: return _failure("Build cancelled.")
	if not FileAccess.file_exists(log_path): return _failure("Missing "+marker+" log.")
	var result := {}
	for line in FileAccess.get_file_as_string(log_path).split("\n"):
		for token in ["ERROR:", "Parse Error", "Unicode parsing error","instances were leaked"]:
			if token in line: return _failure(line.left(240))
		if line.begins_with(marker+" "):
			var data = JSON.parse_string(line.trim_prefix(marker+" "))
			if data is Dictionary: result = data
	if result.get("ok") == false:
		result.message = JSON.stringify(result.get("failures",result.get("errors",[]))).left(260)
		return result
	if code != 0 or result.get("ok") != true:
		return _failure("Incomplete %s (exit %d)." % [marker,code])
	return result

func run(document: Dictionary, root: String, executable: String, renders: bool) -> Dictionary:
	game_root = root.replace("\\","/").simplify_path()
	engine = executable
	if not FileAccess.file_exists(engine) or not FileAccess.file_exists(game_root.path_join("tools/building_studio/integration/last_haul/export_building.gd")):
		return _failure("Set LAST_HAUL_ROOT and GODOT to the game project and Godot 4.7.2 executable.")
	var builds := game_root.path_join("tools/building_studio/builds")
	var name_tag := "review_%d_%d_%d" % [int(Time.get_unix_time_from_system()),OS.get_process_id(),Time.get_ticks_usec()]
	attempt = builds.path_join(".staging").path_join(name_tag)
	if DirAccess.dir_exists_absolute(attempt) or DirAccess.make_dir_recursive_absolute(attempt)!=OK:
		return _failure("Could not create fresh staging directory.")
	var snapshot := attempt.path_join("source.json")
	var saved := preload("../core/blueprint.gd").new().save_file(snapshot,document)
	if not saved.ok: return _failure(JSON.stringify(saved.errors))
	var pending := attempt.path_join("package")
	var exported := await _stage("Exporting snapshot…","BUILDING_EXPORT",["--headless","--script",
		"res://tools/building_studio/integration/last_haul/export_building.gd","--",snapshot,pending])
	if not exported.ok: return exported
	var flags := ["--position","-4000,-4000"] if renders else ["--headless"]
	flags.append_array(["res://.claude/skills/last-haul-buildings/scripts/check.tscn","--","--review","--package="+pending])
	var check := await _stage("Checking gameplay and navigation…","BUILDING_CHECK",flags)
	var path := pending.path_join("validation.json")
	var validation = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not validation is Dictionary: return _failure("Invalid validation report.")
	validation.gameplay = "isolated_checks_passed" if check.ok else "isolated_checks_failed"
	validation.isolated_check = check
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file == null: return _failure("Cannot update validation report.")
	file.store_string(JSON.stringify(validation,"\t",true,true)+"\n")
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK: return _failure("Failed to save validation report.")
	if not check.ok: return check
	var output := builds.path_join(name_tag)
	if cancelled or DirAccess.dir_exists_absolute(output) or DirAccess.rename_absolute(pending,output)!=OK:
		return _failure("Package retained in staging.")
	DirAccess.remove_absolute(snapshot)
	for marker in ["BUILDING_EXPORT","BUILDING_CHECK"]:
		DirAccess.rename_absolute(attempt.path_join(marker+".log"),output.path_join(marker+".log"))
	DirAccess.remove_absolute(attempt)
	return {"ok":true,"output":output}
