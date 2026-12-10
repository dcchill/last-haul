extends Control

const Blueprint := preload("res://core/blueprint.gd")
const EditorModel := preload("res://core/editor_model.gd")
const Plan := preload("res://app/plan_view.gd")
const Preview := preload("res://app/preview_view.gd")
const Geometry := preload("res://core/geometry.gd")
const EXAMPLE := "res://library/blueprints/foundation_example.json"

var store := Blueprint.new()
var model := EditorModel.new()
var document: Dictionary:
	get: return model.document
var document_path := ""
var recovery_path := "user://layout_recovery.json"
var status: Label
var plan: Control
var preview: SubViewportContainer
var inspector: VBoxContainer
var floors: OptionButton
var open_dialog: FileDialog
var save_dialog: FileDialog
var confirm: ConfirmationDialog
var pending: Callable
var recovering := false
var game_root := ""
var last_export := ""
var elements: OptionButton
var migrated_path := ""

func _ready() -> void:
	get_tree().auto_accept_quit = false
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	add_child(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)
	var heading := Label.new()
	heading.text = "LAST HAUL  /  BUILDING STUDIO   •   Architecture"
	heading.add_theme_font_size_override("font_size", 22)
	column.add_child(heading)
	var actions := HBoxContainer.new()
	column.add_child(actions)
	_button(actions, "New", func(): guard(_new_document))
	_button(actions, "Open…", func(): guard(func(): open_dialog.popup_centered(Vector2i(800,500))))
	_button(actions, "Save", _save)
	_button(actions, "Save as…", func(): save_dialog.popup_centered(Vector2i(800,500)))
	_button(actions, "Undo", func(): model.undo())
	_button(actions, "Redo", func(): model.redo())
	_button(actions, "Recover autosave", func(): guard(_recover))
	var tools := HFlowContainer.new()
	column.add_child(tools)
	var mode := OptionButton.new()
	for text in ["Select", "Room", "Wall", "Door", "Window", "Opening", "Plate opening"]:
		mode.add_item(text)
	mode.item_selected.connect(func(i): plan.mode = mode.get_item_text(i); plan.dragging = false; plan.queue_redraw())
	tools.add_child(mode)
	var snapping := CheckButton.new()
	snapping.text = "Snap"
	snapping.button_pressed = true
	snapping.toggled.connect(func(on): model.snap_enabled = on; plan.queue_redraw())
	tools.add_child(snapping)
	var grid := SpinBox.new()
	grid.min_value = 0.01
	grid.max_value = 10
	grid.step = 0.01
	grid.value = model.grid
	grid.suffix = "m"
	grid.tooltip_text = "Grid spacing; disable Snap for free placement"
	grid.value_changed.connect(func(value): model.grid = value; plan.queue_redraw())
	tools.add_child(grid)
	floors = OptionButton.new()
	floors.item_selected.connect(func(i):
		model.level_id = document.levels[i].id
		model.select([])
		plan.fit()
		preview.pivot.y = document.levels[i].elevation + 1
		preview._update_camera())
	tools.add_child(floors)
	_button(tools,"Add level",_level_dialog)
	_button(tools,"Level properties",func(): _level_dialog(true))
	_button(tools,"Add stairs",_stair_dialog)
	_button(tools,"Add shaft",func(): _stair_dialog(true))
	_button(tools, "Fit views", _fit_views)
	_button(tools, "Perspective / ortho", func():
		preview.camera.projection = Camera3D.PROJECTION_ORTHOGONAL if preview.camera.projection == Camera3D.PROJECTION_PERSPECTIVE else Camera3D.PROJECTION_PERSPECTIVE)
	elements = OptionButton.new()
	elements.custom_minimum_size.x = 180
	elements.item_selected.connect(func(i):
		if i>0: model.select([elements.get_item_metadata(i)]))
	tools.add_child(elements)
	var shell := HFlowContainer.new()
	column.add_child(shell)
	_button(shell,"Room floor",func(): _add_plate(false))
	_button(shell,"Room ceiling",func(): _add_plate(true))
	_button(shell,"Foundation",func(): _result(model.add_envelope("foundation")))
	var roof_kind := OptionButton.new()
	for kind in ["gable","hip","flat","shed","gambrel","butterfly"]: roof_kind.add_item(kind)
	shell.add_child(roof_kind)
	_button(shell,"Add roof",func(): _result(model.add_envelope(roof_kind.get_item_text(roof_kind.selected))))
	_button(shell,"Roof on/off",func(): preview.show_roof = not preview.show_roof; preview.rebuild())
	_button(shell,"Ceiling on/off",func(): preview.show_ceiling = not preview.show_ceiling; preview.rebuild())
	_button(shell,"Export prototype",export_prototype)
	_button(shell,"Florida profile",apply_profile)
	_button(shell,"Add structure",_structure_dialog)
	var split := HSplitContainer.new()
	split.size_flags_vertical = SIZE_EXPAND_FILL
	column.add_child(split)
	var views := VSplitContainer.new()
	views.size_flags_horizontal = SIZE_EXPAND_FILL
	split.add_child(views)
	plan = Plan.new()
	plan.model = model
	plan.custom_minimum_size = Vector2(350,250)
	plan.size_flags_vertical = SIZE_EXPAND_FILL
	plan.message.connect(func(text): status.text = text)
	views.add_child(plan)
	preview = Preview.new()
	preview.model = model
	preview.custom_minimum_size = Vector2(350,180)
	preview.size_flags_vertical = SIZE_EXPAND_FILL
	preview.picked.connect(func(id, additive):
		var ids: Array = model.selection.duplicate() if additive else []
		if id != "":
			if id in ids: ids.erase(id)
			else: ids.append(id)
		model.select(ids))
	views.add_child(preview)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = 285
	split.add_child(scroll)
	inspector = VBoxContainer.new()
	inspector.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(inspector)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y = 48
	column.add_child(status)
	open_dialog = _dialog(FileDialog.FILE_MODE_OPEN_FILE)
	open_dialog.file_selected.connect(load_document)
	save_dialog = _dialog(FileDialog.FILE_MODE_SAVE_FILE)
	save_dialog.current_file = "building.json"
	save_dialog.file_selected.connect(save_document)
	confirm = ConfirmationDialog.new()
	confirm.title = "Unsaved layout"
	confirm.dialog_text = "Discard unsaved changes? Save first to keep them."
	confirm.ok_button_text = "Discard changes"
	confirm.confirmed.connect(func():
		if recovering:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(recovery_path))
			recovering = false
		pending.call())
	add_child(confirm)
	model.changed.connect(_refresh)
	model.selection_changed.connect(_refresh)
	game_root = ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	load_document(EXAMPLE)
	_fit_views.call_deferred()
	var timer := Timer.new()
	timer.wait_time = 30
	timer.timeout.connect(autosave)
	add_child(timer)
	timer.start()
	if FileAccess.file_exists(recovery_path):
		status.text = "A recovery snapshot is available. Use Recover autosave to inspect it; Save as preserves the original."
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_capture(arg.trim_prefix("--capture="))

func _fit_views() -> void:
	plan.fit()
	var bounds := Rect2(Vector2.ZERO, Vector2.ONE * 4)
	for v: Dictionary in document.vertices:
		if v.level_id == model.level_id:
			bounds = bounds.expand(model.point(v.id))
	var center := bounds.get_center()
	preview.pivot = Vector3(center.x, model.item(model.level_id).elevation + 1, center.y)
	preview.distance = maxf(8, bounds.size.length() * 1.25)
	preview._update_camera()

func guard(action: Callable) -> void:
	if model.dirty():
		pending = action
		confirm.popup_centered()
	else:
		action.call()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		guard(func(): get_tree().quit())

func _new_document() -> void:
	var next: Dictionary = store.load_file(EXAMPLE).document
	next.id = "building_" + str(Time.get_unix_time_from_system()).replace(".", "_")
	next.name = "Untitled building"
	for group in Blueprint.COLLECTIONS:
		if group != "levels": next[group] = []
	document_path = ""
	migrated_path = ""
	model.reset(next)
	model.saved = ""
	status.text = "New layout. Draw rooms or walls."

func _refresh() -> void:
	plan.refresh_circulation()
	plan.queue_redraw()
	preview.rebuild()
	elements.clear()
	elements.add_item("Select element...")
	for group in ["rooms","walls","vertices","openings","slabs","ceilings","roofs","foundations","circulation","structures"]:
		for element: Dictionary in document[group]:
			var level: String = model.item(element.wall_id).level_id if element.has("wall_id") else element.get("level_id",element.get("from_level_id",""))
			if level!=model.level_id:
				if element.get("kind")!="elevator_shaft": continue
				var elevation: float = model.item(model.level_id).elevation
				if elevation < model.item(level).elevation or elevation > model.item(element.to_level_id).elevation: continue
			elements.add_item(element.id+" / "+group)
			elements.set_item_metadata(elements.item_count-1,element.id)
			if model.selection==[element.id]: elements.select(elements.item_count-1)
	floors.clear()
	for level: Dictionary in document.levels:
		floors.add_item("%s (%.2f m)" % [level.name, level.elevation])
		if level.id == model.level_id: floors.select(floors.item_count - 1)
	for child in inspector.get_children():
		inspector.remove_child(child)
		child.queue_free()
	_label("INSPECTOR")
	_label(document.name + (" • Unsaved" if model.dirty() else " • Saved"))
	_label("%d rooms • %d walls\nArchitectural preview" % [document.rooms.size(), document.walls.size()])
	_label("Game PBR connected" if not preview.materials.is_empty() else "Export prototype to connect game PBR.")
	if not preview.geometry_errors.is_empty(): _label("Generation refused: "+JSON.stringify(preview.geometry_errors))
	var name_field := LineEdit.new()
	name_field.text = document.name
	name_field.tooltip_text = "Building name; press Enter to apply"
	name_field.text_submitted.connect(func(value):
		var next := document.duplicate(true)
		next.name = value
		_result(model.commit(next)))
	inspector.add_child(name_field)
	_label("Selection: " + ", ".join(model.selection))
	if model.selection.size() == 1:
		var e: Dictionary = model.item(model.selection[0])
		var fields := {}
		if e.has("point"):
			_number("X (m)", e.point[0], "x", fields)
			_number("Z (m)", e.point[1], "z", fields)
		elif e.has("a"):
			_number("Height (m)", e.height, "height", fields)
			_number("Thickness (m)", e.thickness, "thickness", fields)
		elif e.has("wall_id"):
			for key in ["offset","width","height","sill"]: _number(key.capitalize()+" (m)",e[key],key,fields)
		elif e.has("from_level_id"):
			_label("%s: %s to %s" % [e.kind,e.from_level_id,e.to_level_id])
			var dimensions := {"width":1.4,"tread":0.3,"riser":0.18}
			match e.kind:
				"ladder": dimensions = {"width":1.4}
				"elevator_shaft": dimensions = {"width":2.0,"depth":2.0}
			for key in dimensions:
				var value: Variant = e.parameters.get(key,dimensions[key])
				_number(key.capitalize()+" (m)",value if value is int or value is float else dimensions[key],key,fields)
			_number("X (m)",e.transform.position[0],"x",fields)
			_number("Z (m)",e.transform.position[2],"z",fields)
			_number("Yaw (degrees)",e.transform.rotation_degrees[1],"yaw",fields)
		elif e.has("holes"):
			_number("Thickness (m)",e.thickness,"thickness",fields)
			_label("Manual openings: %d. Select Plate opening and drag on the plan." % e.holes.size())
			_button(inspector,"Remove last manual opening",func(): _result(model.remove_last_plate_hole(e.id)))
		elif e.id in document.foundations.map(func(element): return element.id):
			var kind := OptionButton.new()
			for text in ["slab","raised_slab","pier","stilt","basement"]:
				kind.add_item(text)
				if text==e.kind: kind.select(kind.item_count-1)
			kind.item_selected.connect(func(i): _result(model.update(e.id,{"kind":kind.get_item_text(i)})))
			inspector.add_child(kind)
			_label("Basement uses the level's elevation; author its walls in the shared wall graph. Excavation needs map integration.")
			for key in ["depth","support_height","spacing","support_width"]:
				_number(key+" (m)",e.parameters.get(key,{"depth":0.3,"support_height":2,"spacing":2.5,"support_width":0.3}[key]),key,fields)
		elif e.id in document.structures.map(func(element): return element.id):
			_label(e.kind+" / absolute world position")
			for key in ["width","height","length","member","spacing"]:
				_number(key+" (m)",e.parameters.get(key,{"width":0.3,"height":2.8,"length":3,"member":0.08,"spacing":0.18}[key]),key,fields)
			for i in 3: _number(["X (m)","Y (m)","Z (m)"][i],e.transform.position[i],["x","y","z"][i],fields)
			for i in 3: _number(["Pitch","Yaw","Roll"][i],e.transform.rotation_degrees[i],["pitch","yaw","roll"][i],fields)
		elif e.get("kind","") in ["gable","hip","flat","shed","gambrel","butterfly"]:
			_number("Pitch (degrees)",e.parameters.get("pitch",18),"pitch",fields)
			_number("Overhang (m)",e.parameters.get("overhang",0.35),"overhang",fields)
			_number("Ridge fraction",e.parameters.get("ridge_fraction",0.5),"ridge_fraction",fields)
			if e.kind=="gambrel": _number("Lower pitch (degrees)",e.parameters.get("lower_pitch",60),"lower_pitch",fields)
			_label("Manual roof: world vertices and indexed planar faces. Empty object restores the generated roof.")
			var manual := TextEdit.new()
			manual.custom_minimum_size.y=140
			manual.text=JSON.stringify(e.get("overrides",{}),"\t")
			inspector.add_child(manual)
			_button(inspector,"Apply roof vertices / ridges / valleys",func():
				var parsed: Variant = JSON.parse_string(manual.text)
				if not parsed is Dictionary: status.text="Manual roof must be a JSON object."
				else: _result(model.update(e.id,{"overrides":parsed})))
		elif e.has("boundary"):
			var purpose := LineEdit.new()
			purpose.text = e.purpose
			purpose.tooltip_text = "Room purpose; press Enter to apply"
			purpose.text_submitted.connect(func(value): _result(model.update(e.id, {"purpose": value})))
			inspector.add_child(purpose)
		if not fields.is_empty():
			_button(inspector, "Apply properties", func():
				var values := {}
				for key in fields: values[key] = fields[key].value
				if e.has("point"): values = {"point": [values.x, values.z]}
				if e.has("from_level_id"):
					var params: Dictionary = e.parameters.duplicate(true)
					for key in values:
						if key not in ["x","z","yaw"]: params[key]=values[key]
					values = {"parameters":params,
						"transform":{"position":[values.x,model.item(e.from_level_id).elevation,values.z],"rotation_degrees":[0,values.yaw,0]}}
				if e.id in document.structures.map(func(element): return element.id):
					var params: Dictionary = e.parameters.duplicate(true)
					for key in ["width","height","length","member","spacing"]: params[key]=values[key]
					values={"parameters":params,"transform":{"position":[values.x,values.y,values.z],"rotation_degrees":[values.pitch,values.yaw,values.roll]}}
				if e.id in document.foundations.map(func(element): return element.id):
					var params: Dictionary = e.parameters.duplicate(true)
					params.merge(values,true)
					values={"parameters":params}
				if e.get("kind","") in ["gable","hip","flat","shed","gambrel","butterfly"]:
					var params: Dictionary = e.parameters.duplicate(true)
					params.merge(values,true)
					values = {"parameters":params}
				_result(model.update(e.id, values)))
	if not model.selected_vertices().is_empty():
		_label("Shared vertices move connected walls.\nSlabs and other source stay independent.")
		var transform := {}
		_number("Move X (m)", 0, "x", transform)
		_number("Move Z (m)", 0, "z", transform)
		_number("Rotate (degrees)", 0, "angle", transform)
		_button(inspector, "Apply transform", func(): _result(model.transform_selection(model.snap(Vector2(transform.x.value, transform.z.value)), deg_to_rad(transform.angle.value))))
		_button(inspector, "Duplicate (+1 m X/Z)", func(): _result(model.duplicate_selection()))
		_button(inspector, "Delete selection", func(): _result(model.delete_selection()))
	elif not model.selection.is_empty():
		_button(inspector,"Delete selection",func(): _result(model.delete_selection()))
	_label("Drag in plan to move or draw.\nShift-click: multiple selection\nMiddle mouse: pan • Wheel: zoom\nRight mouse in 3D: orbit\nCtrl+S / Shift+Ctrl+S: save / save as\nCtrl+Z / Ctrl+Y: undo / redo\nCtrl+D: duplicate • Delete: remove\nEscape: cancel drawing")
	status.text = "Document valid • %d walls • %s" % [document.walls.size(), "Unsaved changes" if model.dirty() else "Saved source"]
	if not preview.geometry_errors.is_empty(): status.text = "Generation refused: "+JSON.stringify(preview.geometry_errors)

func _add_plate(ceiling: bool) -> void:
	if model.selection.size()!=1:
		status.text = "Select one room first."
		return
	_result(model.add_plate(model.selection[0],ceiling))

func _dialog_number(parent: VBoxContainer, title: String, value: float) -> SpinBox:
	var label := Label.new()
	label.text = title
	parent.add_child(label)
	var field := SpinBox.new()
	field.min_value = -10000
	field.max_value = 10000
	field.step = 0.01
	field.value = value
	parent.add_child(field)
	return field

func _level_dialog(edit := false) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Level properties (absolute elevations in metres)" if edit else "Add level (absolute elevations in metres)"
	var box := VBoxContainer.new()
	dialog.add_child(box)
	var name_input := LineEdit.new()
	name_input.text = model.item(model.level_id).name if edit else "New level"
	box.add_child(name_input)
	var active := model.item(model.level_id)
	var elevation := _dialog_number(box,"Elevation; negative values allow basements",active.elevation if edit else active.elevation+active.height)
	var height := _dialog_number(box,"Wall height",active.height)
	dialog.confirmed.connect(func():
		_result(model.set_level_properties(active.id,name_input.text,elevation.value,height.value) if edit else model.add_level(name_input.text,elevation.value,height.value))
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(430,240))

func _stair_dialog(shaft := false) -> void:
	var targets: Array = document.levels.filter(func(level): return level.elevation>model.item(model.level_id).elevation)
	if targets.is_empty():
		status.text = "Add a higher level with a floor slab first."
		return
	var dialog := ConfirmationDialog.new()
	dialog.title = ("Shaft from " if shaft else "Stairs from ")+model.item(model.level_id).name
	var box := VBoxContainer.new()
	dialog.add_child(box)
	var kind := OptionButton.new()
	for text in ["straight_stair","l_stair","u_stair","ladder"]: kind.add_item(text)
	box.add_child(kind)
	kind.visible = not shaft
	var destination := OptionButton.new()
	for level: Dictionary in targets: destination.add_item(level.name+" / "+str(level.elevation)+" m")
	box.add_child(destination)
	var x := _dialog_number(box,"Centre X (m)" if shaft else "Base X (m)",0)
	var z := _dialog_number(box,"Centre Z (m)" if shaft else "Base Z (m)",0)
	var yaw := _dialog_number(box,"Yaw (degrees)" if shaft else "Yaw; 0 ascends toward +X",0)
	dialog.confirmed.connect(func():
		var target: String = targets[destination.selected].id
		var ids: Array = []
		for slab: Dictionary in document.slabs:
			if slab.level_id==target: ids.append(slab.id)
		if ids.is_empty(): status.text = "Destination needs a floor slab; add a room floor there first."
		elif shaft: _result(model.add_shaft(target,Vector2(x.value,z.value),yaw.value))
		else: _result(model.add_stair(kind.get_item_text(kind.selected),target,Vector2(x.value,z.value),yaw.value,ids))
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(430,380))

func _structure_dialog() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title="Add architectural structure"
	var box := VBoxContainer.new()
	dialog.add_child(box)
	var kind := OptionButton.new()
	for text in ["column","beam","truss","support","deck","porch","balcony","landing","railing","awning","parapet","trim","baseboard","sill","fascia","soffit","gutter","downspout","vent","pipe","conduit"]: kind.add_item(text)
	box.add_child(kind)
	var x := _dialog_number(box,"Base X (m)",0)
	var y := _dialog_number(box,"Base Y (absolute m)",model.item(model.level_id).elevation)
	var z := _dialog_number(box,"Base Z (m)",0)
	var length := _dialog_number(box,"Length along local X (m)",3)
	var height := _dialog_number(box,"Height; deck thickness (m)",0.2)
	var width := _dialog_number(box,"Width across local Z (m)",0.3)
	var yaw := _dialog_number(box,"Yaw (degrees)",0)
	dialog.confirmed.connect(func():
		_result(model.add_structure(kind.get_item_text(kind.selected),Vector3(x.value,y.value,z.value),Vector3(length.value,height.value,width.value),yaw.value))
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(440,570))

func apply_profile() -> void:
	var next := document.duplicate(true)
	var id := "florida_masonry_candidate"
	if model.item(id).is_empty():
		next.material_profiles.append({"id":id,"name":"Florida masonry - pending visual review",
			"roles":Geometry.ROLES.duplicate(),"parameters":{"construction":"concrete_masonry_plaster","roof_types":["gable","flat"],"approval":"pending_developer_review"}})
	for wall: Dictionary in next.walls:
		if wall.level_id==model.level_id: wall.profile_id = id
	_result(model.commit(next))

func export_prototype() -> Dictionary:
	var source_path := "user://export_source_%d.json" % OS.get_process_id()
	var source := store.save_file(source_path,document)
	if not source.ok:
		status.text = "Export refused: "+JSON.stringify(source.errors)
		return source
	var output := game_root.path_join("tools/building_studio/builds/%s_%d" % [document.id,Time.get_ticks_usec()])
	var log: Array = []
	var code := OS.execute(OS.get_executable_path(),PackedStringArray(["--headless","--path",game_root,"--quit-after","300",
		"--script","res://tools/building_studio/integration/last_haul/export_building.gd","--",ProjectSettings.globalize_path(source_path),output]),log,true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(source_path))
	if code!=0 or not FileAccess.file_exists(output.path_join("building.tscn")):
		status.text = "Export failed; source retained. "+"\n".join(log)
		return {"ok":false,"errors":log}
	last_export = output
	var connected: bool = preview.mount_materials(output.path_join("preview_materials.pck"))
	_refresh()
	status.text = "Prototype exported (approval pending): "+output+("" if connected else " • PBR preview could not connect.")
	return {"ok":true,"output":output,"materials_connected":connected}

func _number(label: String, value: float, key: String, fields: Dictionary) -> void:
	_label(label)
	var field := SpinBox.new()
	field.min_value = -100000
	field.max_value = 100000
	field.step = 0.001
	field.value = value
	inspector.add_child(field)
	fields[key] = field

func _label(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inspector.add_child(label)

func _result(ok: bool) -> void:
	status.text = "Layout updated." if ok else "Edit refused: " + model.error
	if ok and not preview.geometry_errors.is_empty(): status.text = "Generation refused: "+JSON.stringify(preview.geometry_errors)

func load_document(path: String) -> bool:
	var result := store.load_file(path)
	if not result.ok:
		status.text = "Open failed; current document retained. " + JSON.stringify(result.errors)
		return false
	# Validate topology on an isolated copy as well as the document schema.
	var next: Dictionary = result.document.duplicate(true)
	if not model.normalize(next):
		status.text = "Open failed; current document retained. " + model.error
		return false
	var issues := store.validate(next)
	if not issues.is_empty():
		status.text = "Open failed; current document retained. " + JSON.stringify(issues)
		return false
	model.reset(next)
	if next != result.document:
		model.saved = model.signature(result.document)
		_refresh()
	document_path = path
	migrated_path = ProjectSettings.globalize_path(path) if result.has("migrated_from") else ""
	if not migrated_path.is_empty():
		model.saved = ""
		_refresh()
		status.text = "Migrated blueprint v1 to v2 in memory. Save a new copy to preserve the original."
	_fit_views.call_deferred()
	return true

func save_document(path: String) -> bool:
	var absolute := ProjectSettings.globalize_path(path).replace("\\", "/").simplify_path().to_lower()
	var bundled := ProjectSettings.globalize_path("res://").replace("\\", "/").simplify_path().to_lower().trim_suffix("/")
	if not migrated_path.is_empty() and absolute==migrated_path.replace("\\","/").simplify_path().to_lower():
		status.text = "Save the migrated blueprint as a new copy; original v1 source is protected."
		return false
	if absolute.begins_with(bundled + "/") or path.get_extension().to_lower() != "json":
		status.text = "Save a .json copy outside the application's bundled resources."
		return false
	var result := store.save_file(path, document)
	if result.ok:
		document_path = path
		migrated_path = ""
		if recovering:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(recovery_path))
		model.saved = model.signature(document)
		recovering = false
		_refresh()
	status.text = "Saved " + path if result.ok else "Save failed. " + JSON.stringify(result.errors)
	return result.ok

func _save() -> void:
	var absolute := ProjectSettings.globalize_path(document_path)
	if document_path.is_empty() or absolute.begins_with(ProjectSettings.globalize_path("res://")) or recovering or not migrated_path.is_empty():
		save_dialog.popup_centered(Vector2i(800,500))
	else:
		save_document(document_path)

func autosave() -> bool:
	if not model.dirty(): return true
	# Keep an offered recovery snapshot intact until the user explicitly recovers it.
	if FileAccess.file_exists(recovery_path) and not recovering:
		status.text = "Autosave paused: recover the existing snapshot first. Manual saving remains available."
		return false
	var result := store.save_file(recovery_path, document)
	if result.ok: recovering = true
	else: status.text = "Autosave failed: " + JSON.stringify(result.errors)
	return result.ok

func _recover() -> void:
	if load_document(recovery_path):
		recovering = true
		document_path = ""
		model.saved = ""
		_refresh()
		status.text = "Recovered snapshot. Save as a new file to keep it."

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return
	if event.ctrl_pressed:
		match event.keycode:
			KEY_S:
				if event.shift_pressed: save_dialog.popup_centered(Vector2i(800,500))
				else: _save()
			KEY_Z:
				if event.shift_pressed: model.redo()
				else: model.undo()
			KEY_Y: model.redo()
			KEY_D: _result(model.duplicate_selection())
			_: return
	elif event.keycode == KEY_DELETE:
		_result(model.delete_selection())
	else:
		return
	get_viewport().set_input_as_handled()

func _button(parent: Control, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)

func _dialog(mode: FileDialog.FileMode) -> FileDialog:
	var dialog := FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = mode
	dialog.filters = PackedStringArray(["*.json ; Building blueprint"])
	add_child(dialog)
	return dialog

func _capture(path: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var error := get_viewport().get_texture().get_image().save_png(path)
	print("UI_CAPTURE ", error_string(error), " ", path)
	get_tree().quit(0 if error == OK else 1)
