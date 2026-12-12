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
const ReviewBuild := preload("res://app/review_build.gd")
var build_job: ReviewBuild
var diagnostics: Array = []
var build_status: Label
var build_button: Button
var cancel_button: Button
var folder_button: Button
var walk_button: Button
var review_folder := ""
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
	var actions := HFlowContainer.new()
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
	_button(actions,"Validate",_validate_layout)
	build_button = _button(actions,"Build for review",export_prototype)
	cancel_button = _button(actions,"Cancel build",func(): build_job.cancel())
	cancel_button.visible = false
	folder_button = _button(actions,"Open build folder",func(): OS.shell_open(review_folder))
	folder_button.disabled = true
	walk_button = _button(actions,"Walk last build",_walkthrough)
	walk_button.disabled = true
	build_status = Label.new()
	build_status.visible = false
	build_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	build_status.max_lines_visible = 3
	column.add_child(build_status)
	var profiles := OptionButton.new()
	for title in PROFILES: profiles.add_item(title)
	shell.add_child(profiles)
	_button(shell,"Apply finishes",func(): apply_profile(profiles.get_item_text(profiles.selected)))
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
	if OS.has_environment("LAST_HAUL_ROOT"):
		game_root = OS.get_environment("LAST_HAUL_ROOT")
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
	for group in ["rooms","walls","vertices","openings","slabs","ceilings","roofs","foundations","circulation","structures","furniture"]:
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
	_label("Game PBR connected" if not preview.materials.is_empty() else "Build for review to connect game PBR.")
	_show_diagnostics()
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
		if e in document.walls or e in document.slabs or e in document.ceilings or e in document.roofs or e in document.structures:
			_condition_controls(e)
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
		elif e.has("asset_id"):
			_label(e.asset_id.capitalize()+" / floor centre")
			_button(inspector,"Unlock prop" if e.locked else "Lock prop",func(): _result(model.update(e.id,{"locked":not e.locked})))
			if not e.locked:
				_number("X (m)",e.transform.position[0],"x",fields)
				_number("Z (m)",e.transform.position[2],"z",fields)
				_number("Yaw (degrees)",e.transform.rotation_degrees[1],"yaw",fields)
				_button(inspector,"Duplicate prop",func(): _result(model.duplicate_selection()))
				_button(inspector,"Remove prop",func(): _result(model.delete_selection()))
		elif e.has("boundary"):
			var purpose := LineEdit.new()
			purpose.text = e.purpose
			purpose.tooltip_text = "Room purpose; press Enter to apply"
			purpose.text_submitted.connect(func(value): _result(model.update(e.id, {"purpose": value})))
			inspector.add_child(purpose)
			_furnishing_controls(e)
		if not fields.is_empty():
			_button(inspector, "Apply properties", func():
				var values := {}
				for key in fields: values[key] = fields[key].value
				if e.has("asset_id"):
					values = {"transform":{"position":[values.x,e.transform.position[1],values.z],"rotation_degrees":[0,values.yaw,0]}}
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

const PROFILES := {
	"Florida residential":{},
	"Swamp cabin":{"exterior":"pbr_planks_blue","interior":"pbr_planks_bare","floor":"pbr_planks_grey","trim":"pbr_planks_dark"},
	"Roadside store":{"exterior":"pbr_brick_paint_teal","interior":"pbr_drywall_white","floor":"pbr_tile_grey","trim":"pbr_metal_painted_white"},
	"Industrial":{"exterior":"pbr_metal_painted_grey","interior":"pbr_concrete_light","floor":"pbr_concrete_grey","structure":"pbr_metal_painted_black"},
	"Corporate":{"exterior":"pbr_concrete_light","interior":"pbr_drywall_grey","floor":"pbr_tile_white","trim":"pbr_metal_painted_black"},
	"Underground utility":{"exterior":"pbr_concrete_dark","interior":"pbr_concrete_grey","floor":"pbr_concrete_dark","ceiling":"pbr_concrete_light","trim":"pbr_metal_painted_olive"}
}

func apply_profile(title := "Florida residential") -> void:
	var next := document.duplicate(true)
	var id := "florida_masonry_candidate" if title=="Florida residential" else title.to_lower().replace(" ","_")+"_candidate"
	if model.item(id).is_empty():
		var roles := Geometry.ROLES.duplicate()
		roles.merge(PROFILES[title],true)
		next.material_profiles.append({"id":id,"name":title+" - pending visual review",
			"roles":roles,"parameters":{"approval":"pending_developer_review"}})
	elif model.item(id) not in document.material_profiles:
		status.text = "Profile ID already used by another element."
		return
	# Explicit element overrides take precedence over the building palette.
	var profile := model.item(id,next)
	next.material_profiles.erase(profile)
	next.material_profiles.push_front(profile)
	for wall: Dictionary in next.walls: wall["profile_id"] = id
	_result(model.commit(next))

func _condition_controls(element: Dictionary) -> void:
	var menu := OptionButton.new()
	menu.add_item("Original finish")
	for state in Geometry.FINISHES: menu.add_item(state.capitalize())
	if element in document.roofs or element in document.structures:
		menu.add_item("Structural damage / remove")
	var states := ["","maintained","worn","abandoned","structurally_damaged"]
	for layer in document.conditions:
		if layer.element_id == element.id:
			if not layer.parameters.is_empty() or not layer.get("overrides",{}).is_empty():
				_label("Custom condition retained. Editing unavailable.")
				return
			if states.find(layer.state)<menu.item_count: menu.select(states.find(layer.state))
	menu.item_selected.connect(func(index):
		var next := document.duplicate(true)
		var id := model.uid(next,"condition_")
		for layer in next.conditions:
			if layer.element_id==element.id:
				id = layer.id
				next.conditions.erase(layer)
				break
		if index>0:
			next.conditions.append({"id":id,"element_id":element.id,"state":states[index],"parameters":{}})
		_result(model.commit(next)))
	inspector.add_child(menu)

func _furnishing_controls(room: Dictionary) -> void:
	var settings: Dictionary = room.get("overrides",{}).duplicate(true)
	var off: bool = settings.get("disable_auto_furniture",false) == true
	_button(inspector,"Enable automatic props" if off else "Disable automatic props",func():
		settings["disable_auto_furniture"] = not off
		_result(model.update(room.id,{"overrides":settings})))
	if not off:
		_button(inspector,"Vary room furnishing",func():
			var variation = settings.get("furnishing_variation",0)
			settings["furnishing_variation"] = int(variation)+1 if variation is float or variation is int else 1
			_result(model.update(room.id,{"overrides":settings})))
	var choices := OptionButton.new()
	for kind in preload("res://core/furnishing_recipes.gd").floor_props():
		choices.add_item(kind.capitalize())
		choices.set_item_metadata(choices.item_count-1,kind)
	inspector.add_child(choices)
	_button(inspector,"Place at room centre",func():
		var points := model.polygon(room)
		var center := Vector2.ZERO
		for p in points: center += p
		_result(model.add_prop(room,choices.get_selected_metadata(),model.snap(center/points.size()))))
	_label("Select a prop to adjust its position. Build for review checks actual sizes and clearance.")

func _show_diagnostics() -> void:
	# Offline estimates mirror DPM and the current raid navigation grid.
	# The game recomputes these from live configuration during export.
	diagnostics = preload("res://core/layout_validation.gd").new().check(document,0.32,1.75,1.25)
	for issue in preview.geometry_errors:
		if issue not in diagnostics: diagnostics.append(issue)
	for prop: Dictionary in document.furniture:
		var room := model.item(prop.get("room_id",""))
		var p: Array = prop.transform.position
		if room.is_empty() or prop.level_id != room.level_id or not Geometry2D.is_point_in_polygon(Vector2(p[0],p[2]),model.polygon(room)):
			diagnostics.append({"path":prop.id,"message":"Place this prop inside its assigned room."})
	if document.rooms.is_empty():
		diagnostics.append({"message":"Draw a room before building for review."})
	_label("LAYOUT  /  %d issues" % diagnostics.size())
	for issue in diagnostics:
		var data: Dictionary = issue if issue is Dictionary else {"message":str(issue)}
		var id := str(data.get("path",""))
		if not model.item(id).is_empty():
			_button(inspector,"Locate "+id,_locate.bind(id))
		_label(str(data.get("message",data)))
	if document.roofs.is_empty(): _label("Review: no roof is defined.")
	if document.foundations.is_empty(): _label("Review: no foundation is defined.")

func _locate(id: String) -> void:
	var element := model.item(id)
	if element.is_empty(): return
	var wall := model.item(element.get("wall_id",""))
	model.level_id = wall.get("level_id",element.get("level_id",element.get("from_level_id",model.level_id)))
	model.select([id])
	_fit_views()
	var center := Vector2.ZERO
	if not wall.is_empty():
		center = model.point(wall.a)+model.point(wall.a).direction_to(model.point(wall.b))*(element.offset+element.width/2)
	elif element.has("transform"):
		center = Vector2(element.transform.position[0],element.transform.position[2])
	else:
		var ids := model.selected_vertices()
		if ids.is_empty(): return
		for vertex in ids: center += model.point(vertex)
		center /= ids.size()
	plan.pan = plan.size/2-center*plan.zoom
	plan.queue_redraw()
	preview.pivot = Vector3(center.x,preview.pivot.y,center.y)
	preview._update_camera()

func _validate_layout() -> void:
	_refresh()
	status.text = "Layout clear. Build for review to test gameplay." if diagnostics.is_empty() else "%d issues in the inspector." % diagnostics.size()

func _build_message(message: String) -> void:
	build_status.visible = true
	build_status.text = message
	build_status.tooltip_text = message

func _engine() -> String:
	var engine := OS.get_environment("GODOT")
	if engine.is_empty() and OS.has_feature("editor"): engine = OS.get_executable_path()
	return engine

func _walkthrough() -> void:
	var pid := OS.create_process(_engine(),["--path",game_root,"res://.claude/skills/last-haul-buildings/scripts/check.tscn",
		"--","--walkthrough","--package="+last_export])
	if pid<=0: _build_message("Could not start walkthrough.")

func export_prototype() -> Dictionary:
	if build_job != null: return {"ok":false,"message":"Build already running."}
	if document.rooms.is_empty():
		_validate_layout()
		return {"ok":false,"message":"No rooms."}
	var snapshot := document.duplicate(true)
	build_job = ReviewBuild.new()
	add_child(build_job)
	build_job.progress.connect(_build_message)
	build_button.disabled = true
	cancel_button.visible = true
	var result := await build_job.run(snapshot,game_root,_engine(),DisplayServer.get_name()!="headless")
	review_folder = result.output if result.ok else build_job.attempt
	folder_button.disabled = not DirAccess.dir_exists_absolute(review_folder)
	build_job.queue_free()
	build_job = null
	build_button.disabled = false
	cancel_button.visible = false
	if not result.ok:
		_build_message(result.message+"  "+review_folder)
		return result
	last_export = result.output
	walk_button.disabled = false
	walk_button.tooltip_text = last_export
	result.materials_connected = false
	if snapshot == document:
		result.materials_connected = preview.mount_materials(last_export.path_join("preview_materials.pck"))
		_refresh()
	_build_message("Isolated checks passed. Developer review pending. "+last_export+
		(" (earlier snapshot)" if snapshot != document else "" if result.materials_connected else " (preview unavailable)"))
	return result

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

func _button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)
	return button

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
