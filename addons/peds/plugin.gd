@tool
extends EditorPlugin
const Compiler = preload("compiler.gd")
const Bundle = preload("bundle.gd")
const Runtime = preload("runtime.gd")
const Profiles = preload("profiles.gd")
const STAGE := "res://temp/peds/editor/"
const DEST := "res://addons/peds/published/"
var panel: VBoxContainer
var map: OptionButton
var climate: OptionButton
var condition: OptionButton
var usage: OptionButton
var faction: OptionButton
var layer: OptionButton
var mask: OptionButton
var brush: OptionButton
var level: SpinBox
var seed_input: SpinBox
var radius: SpinBox
var target: LineEdit
var config: CodeEdit
var status: Label
var binder
var last: Resource
var editor_root: Node
var map_id := ""
var channel_controls := {}

func row() -> HBoxContainer:
	var line := HBoxContainer.new()
	panel.add_child(line)
	return line

func button(line: Control, title: String, action: Callable) -> void:
	var b := Button.new()
	b.text = title
	b.pressed.connect(action)
	line.add_child(b)

func select(line: Control, title: String, choices: Array) -> OptionButton:
	var field := OptionButton.new()
	field.tooltip_text = title
	for value in choices:
		field.add_item(value)
	line.add_child(field)
	return field

func number(line: Control, title: String, maximum: float, value: float, step: float=1.) -> SpinBox:
	var field := SpinBox.new()
	field.max_value = maximum
	field.step = step
	field.value = value
	field.prefix = title
	field.custom_minimum_size.x = 123
	line.add_child(field)
	return field

func choice(field: OptionButton) -> String:
	return field.get_item_text(field.selected)

func _enter_tree() -> void:
	panel = VBoxContainer.new()
	panel.name = "Environmental Detail Generator"
	panel.custom_minimum_size.y = 275
	var line := row()
	map = select(line,"Source",["edited scene","woodlands","everglades","whiteout","terminal","perimeter","eidolon"])
	climate = select(line,"Climate",Profiles.CLIMATES.keys())
	condition = select(line,"Condition",Profiles.CONDITIONS.keys())
	condition.select(4)
	usage = select(line,"Usage",["auto"]+Profiles.USAGE.keys())
	faction = select(line,"Occupation",Profiles.DATA.data.maintenance.keys())
	faction.select(Profiles.DATA.data.maintenance.keys().find("neutral"))
	seed_input = number(line,"Seed",2147483647,3117)
	button(line,"Discover",discover)
	line = row()
	target = LineEdit.new()
	target.placeholder_text = "Building or POI path wildcard, * for all"
	target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(target)
	button(line,"Selection",picked)
	for key in Profiles.CHANNELS:
		channel_controls[key] = number(line,key.capitalize(),100.,0.)
	condition.item_selected.connect(preset)
	map.item_selected.connect(map_changed)
	preset(0)
	line = row()
	layer = select(line,"Layer",Profiles.LAYERS)
	level = number(line,"Gain",2.,1.,.05)
	button(line,"Set layer",set_layer)
	button(line,"Lock / unlock",lock_layer)
	button(line,"Regenerate layer",bake.bind(true))
	mask = select(line,"Preview mask",["Finish","Convex","Concave","Sky","Water","Contact","Cavity","Loss"])
	mask.item_selected.connect(func(i): if binder: show_preview(last,i))
	line = row()
	brush = select(line,"Click a surface in the 3D view",["Brush off"]+Compiler.MASK_TYPES)
	radius = number(line,"Radius m",5.,.32,.01)
	button(line,"Before",clear_preview)
	button(line,"After",func(): show_preview(last,mask.selected))
	button(line,"Bake preview",bake.bind(false))
	button(line,"Compare raid",compare)
	button(line,"Publish",publish.bind(false))
	button(line,"Rollback",publish.bind(true))
	button(line,"Copy recipe",copy_recipe)
	config = CodeEdit.new()
	config.text = JSON.stringify({"layers":{},"masks":[],"exclude":[],"locked_layers":[],"overrides":{}},"  ")
	config.size_flags_vertical = Control.SIZE_EXPAND_FILL
	config.custom_minimum_size.y = 100
	panel.add_child(config)
	status = Label.new()
	status.text = "Edit overrides as JSON. Bake writes a separate preview resource."
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	panel.add_child(status)
	add_control_to_bottom_panel(panel,"Environmental detail")
	scene_changed.connect(scene_switched)
	editor_root = EditorInterface.get_edited_scene_root()
	if DisplayServer.get_name()=="headless" and "--peds-editor-test" in OS.get_cmdline_user_args():
		load("res://tools/peds/editor_check.gd").run.call_deferred(self)

func map_changed(_i: int) -> void:
	clear_preview()
	last = null
	climate.select(maxi(0,Profiles.CLIMATES.keys().find(choice(map))))

func preset(_i: int) -> void:
	for i in Profiles.CHANNELS.size():
		channel_controls[Profiles.CHANNELS[i]].value = Profiles.CONDITIONS[choice(condition)][i]

func scene_switched(root: Node) -> void:
	clear_preview()
	last = null
	editor_root = root

func _exit_tree() -> void:
	clear_preview()
	remove_control_from_bottom_panel(panel)
	panel.queue_free()

func _apply_changes() -> void:
	clear_preview()

func message(s: String) -> void:
	status.text = s
	status.tooltip_text = s

func discover() -> void:
	if map.selected:
		var cfg := recipe()
		if cfg:
			cfg.action = "discover"
			run_builder(cfg)
		return
	if not editor_root:
		return
	var paths := []
	for host in Compiler.discover(editor_root):
		paths.append(str(editor_root.get_path_to(host)))
	message("%d roots   %s" % [paths.size(),"   ".join(paths)])

func picked() -> void:
	if not editor_root:
		return
	var nodes := EditorInterface.get_selection().get_selected_nodes()
	if nodes:
		var node: Node = nodes[0]
		while node!=editor_root and not node is MapBuilding and not node.has_meta("peds_building"):
			node = node.get_parent()
		target.text = str(editor_root.get_path_to(node))

func recipe() -> Dictionary:
	var cfg = JSON.parse_string(config.text)
	if not cfg is Dictionary or cfg.has("action") or cfg.has("output"):
		message("Use a JSON object without CLI action or output fields.")
		return {}
	var channels := {}
	for name_ in channel_controls:
		channels[name_] = channel_controls[name_].value
	var id := choice(map)
	if map.selected==0:
		if not editor_root or editor_root.scene_file_path.is_empty():
			message("Open a saved building or map first.")
			return {}
		cfg.scene = editor_root.scene_file_path
		id = cfg.scene.get_file().get_basename()
		id = {"shipping_terminal":"terminal","outbreak_perimeter":"perimeter"}.get(id,id)
	if not id.is_valid_filename():
		return {}
	cfg.merge({"map":id,"climate":choice(climate),"condition":choice(condition),"usage":choice(usage),
		"faction":choice(faction),"select":target.text if not target.text.is_empty() else "*",
		"channels":channels,"seed":int(seed_input.value)},true)
	return cfg

func copy_recipe() -> void:
	var cfg := recipe()
	if cfg:
		DisplayServer.clipboard_set(JSON.stringify(cfg,"  "))

func change_json(cfg: Dictionary) -> void:
	var undo := get_undo_redo()
	undo.create_action("Change environmental masks",UndoRedo.MERGE_DISABLE,self)
	undo.add_do_property(config,"text",JSON.stringify(cfg,"  "))
	undo.add_undo_property(config,"text",config.text)
	undo.commit_action()

func set_layer() -> void:
	var cfg = JSON.parse_string(config.text)
	if cfg is Dictionary:
		cfg.get_or_add("layers",{})[choice(layer)] = level.value
		change_json(cfg)

func lock_layer() -> void:
	var cfg = JSON.parse_string(config.text)
	if cfg is Dictionary:
		var locked: Array = cfg.get_or_add("locked_layers",[])
		if choice(layer) in locked:
			locked.erase(choice(layer))
		else:
			locked.append(choice(layer))
		change_json(cfg)

func _handles(object: Object) -> bool:
	return object is Node3D

func _forward_3d_gui_input(camera: Camera3D, event: InputEvent) -> int:
	if not panel.is_visible_in_tree() or brush.selected==0 or not editor_root or not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT or not event.pressed:
		return AFTER_GUI_INPUT_PASS
	var origin := camera.project_ray_origin(event.position)
	var direction := camera.project_ray_normal(event.position)
	var nearest := INF
	var hit_host: Node3D
	var point := Vector3.ZERO
	for host in Compiler.discover(editor_root):
		for mi in [host]+host.find_children("*","MeshInstance3D",true,false):
			if not mi is MeshInstance3D or not mi.mesh or not mi.is_visible_in_tree():
				continue
			var inv: Transform3D = mi.global_transform.affine_inverse()
			var local_origin := inv*origin
			var ray := inv.basis*direction
			if mi.get_aabb().intersects_ray(local_origin,ray)==null:
				continue
			var p: PackedVector3Array = mi.mesh.get_faces()
			for i in range(0,p.size(),3):
				var hit = Geometry3D.ray_intersects_triangle(local_origin,ray,p[i],p[i+1],p[i+2])
				if hit!=null:
					var world: Vector3 = mi.global_transform*hit
					if origin.distance_to(world)<nearest:
						nearest = origin.distance_to(world)
						hit_host = host
						point = host.to_local(world)
	if hit_host:
		var cfg = JSON.parse_string(config.text)
		if cfg is Dictionary:
			var r := radius.value
			var opt: Dictionary = cfg.get_or_add("overrides",{}).get_or_add(str(editor_root.get_path_to(hit_host)),{})
			opt.get_or_add("masks",[]).append({"type":choice(brush),"value":minf(1.,level.value),"box":[point.x-r,point.y-r,point.z-r,2*r,2*r,2*r]})
			change_json(cfg)
			message("Added %s on %s. Bake to preview." % [choice(brush),hit_host.name])
	return AFTER_GUI_INPUT_STOP

func clear_preview() -> void:
	if is_instance_valid(binder):
		binder.rollback()
		binder.free()
	binder = null

func show_preview(bundle: Resource, mode: int=0) -> void:
	clear_preview()
	last = bundle
	if not bundle:
		return
	var cfg: Dictionary = bundle.get_meta("config")
	map_id = cfg.map
	if not editor_root or not cfg.has("scene") or editor_root.scene_file_path!=cfg.scene:
		message("Staged %d buildings for %s. Compare raid or publish." % [bundle.get_meta("items").size(),map_id])
		return
	binder = Runtime.new()
	binder.debug_mask = mode
	add_child(binder)
	if not binder.install(editor_root,bundle,2):
		message("No matching visible shell. For runtime-built maps use the raid comparison.")
		clear_preview()
	else:
		message("Previewing %d shell meshes. %s" % [binder.changes.size(),str(binder.warnings)])

func bake(single: bool) -> void:
	var cfg := recipe()
	if not cfg:
		return
	if not Compiler.valid(cfg):
		message("Check the profile, masks and overrides.")
		return
	if single:
		if not last or choice(layer) in cfg.get("locked_layers",[]) or choice(layer) in last.get_meta("config").get("locked_layers",[]):
			message("Bake the building and unlock the layer first.")
			return
		cfg = last.get_meta("config").duplicate(true)
		cfg.only_layer = choice(layer)
		cfg.get_or_add("layers",{})[choice(layer)] = level.value
	clear_preview()
	map_id = cfg.map
	var next: Resource
	if map.selected==0 and map_id not in ["woodlands","whiteout"]:
		var compiler := Compiler.new()
		next = compiler.bake(editor_root,cfg,last)
		if compiler.report.errors:
			message(str(compiler.report.errors))
			return
	else:
		cfg.output = STAGE+map_id+".res"
		if single and not Bundle.save(cfg.output,last,{}):
			message("Cannot stage previous generation")
			return
		if not run_builder(cfg):
			return
		next = Bundle.read(cfg.output)
	if not next:
		message("No bundle was generated")
		return
	var undo := get_undo_redo()
	undo.create_action("Preview environmental detail",UndoRedo.MERGE_DISABLE,self)
	undo.add_do_method(self,"show_preview",next,mask.selected)
	undo.add_undo_method(self,"show_preview",last,mask.selected)
	undo.commit_action()

func run_builder(cfg: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(STAGE)
	var path: String = STAGE+cfg.map+".json"
	var file := FileAccess.open(path,FileAccess.WRITE)
	if not file:
		message("Cannot write "+path)
		return false
	file.store_string(JSON.stringify(cfg))
	file.close()
	var log := []
	var result := OS.execute(OS.get_executable_path(),["--headless","--path",ProjectSettings.globalize_path("res://"),"res://tools/peds/generate.tscn","--",path],log,true)
	message(str(log))
	return result==0 and "PEDS completed" in str(log) and not "SCRIPT ERROR" in str(log)

func compare() -> void:
	if not last or map_id not in ["woodlands","whiteout","everglades","terminal","perimeter","eidolon"]:
		message("Bake a raid map first. For standalone meshes use Before and After.")
		return
	var path := STAGE+map_id+".res"
	if not Bundle.save(path,last,{}):
		message("Cannot stage "+path)
		return
	var pid := OS.create_process(OS.get_executable_path(),["--path",ProjectSettings.globalize_path("res://"),"--position","-5000,-5000","res://tools/peds/review.tscn","--",map_id,STAGE.trim_suffix("/"),path])
	message("Capturing comparison and timing in "+STAGE+map_id if pid>0 else "Capture failed to start")

func publish(remove: bool) -> void:
	var cfg := recipe()
	if not cfg or (not remove and (not last or map_id!=cfg.map)):
		message("Bake this target before publishing")
		return
	var path: String = DEST+cfg.map+".res"
	var old := Bundle.read(path)
	if remove and not old:
		message("No publication for "+cfg.map)
		return
	var undo := get_undo_redo()
	undo.create_action("Change published environmental detail",UndoRedo.MERGE_DISABLE,self)
	undo.add_do_method(self,"write_bundle",path,null if remove else last)
	undo.add_undo_method(self,"write_bundle",path,old)
	undo.commit_action()

func write_bundle(path: String, bundle: Resource) -> void:
	clear_preview()
	var ok := false
	if bundle:
		if not FileAccess.file_exists(path) and FileAccess.file_exists(Bundle.disabled(path)):
			if not Bundle.toggle(path,true):
				message("Cannot restore previous publication")
				return
		ok = Bundle.save(path,bundle,{})
	else:
		ok = Bundle.toggle(path,false)
	if not ok:
		message("Could not update "+path+". Check the validation log and any disabled bundle.")
		return
	EditorInterface.get_resource_filesystem().scan()
	message("Updated "+path)
