extends SceneTree
## Package only standalone source resources and the local Godot binary for internal use.
func _initialize() -> void:
	var code := _pack()
	if code!=OK: printerr("Windows packaging failed: ",error_string(code))
	quit(0 if code==OK else 1)

func _pack() -> Error:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].is_absolute_path(): return ERR_INVALID_PARAMETER
	var folder := args[0].replace("\\","/").simplify_path()
	if DirAccess.dir_exists_absolute(folder): return ERR_ALREADY_EXISTS
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error!=OK: return error
	var pack := PCKPacker.new()
	var stem := folder.path_join("BuildingStudio")
	error = pack.pck_start(stem+".pck")
	if error!=OK: return error
	var paths := ["project.godot","core/blueprint.schema.json","library/blueprints/foundation_example.json"]
	for dir in ["app","core"]:
		for file in DirAccess.get_files_at("res://"+dir):
			if file.get_extension() in ["gd","tscn"]: paths.append(dir.path_join(file))
	for file in paths:
		error = pack.add_file("res://"+file,ProjectSettings.globalize_path("res://"+file))
		if error!=OK: return error
	error = pack.flush()
	if error!=OK: return error
	error = DirAccess.copy_absolute(OS.get_executable_path(),stem+".exe")
	if error!=OK: return error
	print("WINDOWS_PACKAGE ",stem+".exe")
	return OK
