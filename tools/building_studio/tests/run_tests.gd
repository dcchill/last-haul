extends SceneTree

const Blueprint := preload("res://core/blueprint.gd")
const Assets := preload("res://integration/last_haul/game_assets.gd")
const App := preload("res://app/main.tscn")
const EXAMPLE := "res://library/blueprints/foundation_example.json"

var store := Blueprint.new()
var checks := 0
var failures: Array = []
var current := ""
var scratch := "user://phase01_%d" % OS.get_process_id()
var report_path := ""
var game_root := ""
var integration: Dictionary = {}

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--report="):
			report_path = arg.trim_prefix("--report=")
		if arg.begins_with("--game-root="):
			game_root = arg.trim_prefix("--game-root=")
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(scratch))
	var tests := 0
	for method in get_method_list():
		if String(method.name).begins_with("test_"):
			current = method.name
			var before := checks
			var completed: Variant = await call(method.name)
			check(completed is bool and completed, "Test reached completion without a runtime error")
			tests += 1
			print("TEST ", current, " ", checks - before, " checks")
	for file in ["roundtrip.json", "bad.json", "future.json", "gui.json", "roundtrip.json.tmp"]:
		var path := scratch.path_join(file)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
	var report := {"tests": tests, "checks": checks, "failures": failures,
		"engine": Engine.get_version_info().string, "asset_integration": integration,
		"scope": "Phases 01-02 documents, shared graph editor, UI handlers, persistence/recovery and source asset contract; no generated architecture/gameplay claims"}
	if report_path != "":
		var file := FileAccess.open(report_path, FileAccess.WRITE)
		if file == null:
			check(false, "Cannot write test evidence")
		else:
			file.store_string(JSON.stringify(report, "\t") + "\n")
	print("RESULT ", JSON.stringify(report))
	quit(0 if failures.is_empty() else 1)

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(current + ": " + message)
		printerr("FAIL ", failures[-1])

func example() -> Dictionary:
	var result := store.load_file(EXAMPLE)
	check(result.ok, "Bundled graph fixture validates")
	return result.get("document", {})

func semantic(value: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(value)), "", true, true)

func test_schema_keywords() -> bool:
	_check_keywords(store.schema)
	return true

func test_v1_migration_and_original_retention() -> bool:
	var text := FileAccess.get_file_as_string("res://tests/fixtures/v1_blueprint.json")
	var original: Dictionary = JSON.parse_string(text)
	var before := semantic(original)
	var result := store.migrate(original)
	check(result.ok and result.document.schema_version==2 and result.migrated_from==1,"Explicit v1 to v2 migration")
	check(semantic(original)==before,"Migration does not mutate old source")
	var expected := original.duplicate(true)
	expected.schema_version = 2
	check(semantic(result.document)==semantic(expected),"Migration changes only version, preserves IDs/source")
	var path := scratch.path_join("historical.json")
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var app := App.instantiate()
	root.add_child(app)
	await process_frame
	check(app.load_document(path),"UI opens/migrates old source")
	check(app.model.dirty() and not app.migrated_path.is_empty(),"Migrated source requires save copy")
	check(not app.save_document(path),"Migrated original cannot be replaced")
	check(FileAccess.get_file_as_string(path)==text,"Original v1 bytes retained")
	var copy := scratch.path_join("migrated.json")
	check(app.save_document(copy),"Migrated document saves to a new path")
	check(store.load_file(copy).document.schema_version==2,"New source has v2 schema")
	app.free()
	await process_frame
	for name in ["historical.json","migrated.json"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch.path_join(name)))
	return true

func _check_keywords(rule: Dictionary) -> void:
	for keyword in rule:
		check(keyword in ["$schema", "$id", "title", "$defs", "$ref", "type", "required", "properties",
			"additionalProperties", "items", "minItems", "maxItems", "minLength", "pattern", "minimum",
			"maximum", "exclusiveMinimum", "enum", "x-reference"], "Runtime supports schema keyword " + keyword)
	for key in ["$defs", "properties"]:
		for child in rule.get(key, {}).values():
			_check_keywords(child)
	for key in ["items", "additionalProperties"]:
		if rule.get(key) is Dictionary:
			_check_keywords(rule[key])

func test_roundtrip_and_atomic_replacement() -> bool:
	var document := example()
	var original := semantic(document)
	var path := scratch.path_join("roundtrip.json")
	check(store.save_file(path, document).ok, "First save succeeds")
	var loaded := store.load_file(path)
	check(loaded.ok and semantic(loaded.document) == original, "Save/reopen semantic equality")
	document.name = "Updated name"
	check(store.save_file(path, document).ok, "Same-path atomic replacement succeeds on Windows")
	check(store.load_file(path).document.name == document.name, "Replacement committed")
	check(not FileAccess.file_exists(path + ".tmp"), "No partial temporary after commit")
	var committed := FileAccess.get_file_as_string(path)
	document.walls[0].a = "missing"
	check(not store.save_file(path, document).ok, "Invalid save refused")
	check(FileAccess.get_file_as_string(path) == committed, "Invalid save preserves original bytes")
	var held := FileAccess.open(path, FileAccess.READ)
	document = example()
	document.name = "Cannot replace open file"
	var blocked := store.save_file(path, document)
	check(not blocked.ok, "Windows sharing violation reports failed atomic commit")
	held.close()
	check(FileAccess.get_file_as_string(path) == committed, "Failed commit retains original bytes")
	check(FileAccess.file_exists(path + ".tmp"), "Failed commit retains recoverable temporary")
	check(not store.save_file(scratch.path_join("missing/child.json"), example()).ok, "I/O failure reported")
	return true

func test_reject_invalid_inputs() -> bool:
	for text in ["{", "[]", "null", "true", "5", "{}"]:
		check(not store.decode(text).ok, "Malformed/wrong-root document refused: " + text)
	var document := example()
	for key in document:
		var bad := document.duplicate(true)
		bad.erase(key)
		check(not store.validate(bad).is_empty(), "Required field: " + key)
	for key in ["levels", "vertices", "walls", "rooms", "openings", "metadata"]:
		var bad := document.duplicate(true)
		bad[key] = "wrong type"
		check(not store.validate(bad).is_empty(), "Wrong field type: " + key)
	for value in [0, 3, "2", null]:
		var bad := document.duplicate(true)
		bad.schema_version = value
		var before := semantic(bad)
		check(not store.migrate(bad).ok, "Unregistered schema version refused")
		check(semantic(bad) == before, "Migration failure leaves source intact")
	var unknown := document.duplicate(true)
	unknown.mesh = "derived data"
	check(not store.validate(unknown).is_empty(), "Unknown top-level/derived fields rejected")
	for value in [NAN, INF, -INF]:
		var bad := document.duplicate(true)
		bad.vertices[0].point[0] = value
		check(not store.validate(bad).is_empty(), "Nonfinite coordinates refused")
	var bad := document.duplicate(true)
	bad.seed = 9007199254740992
	check(not store.validate(bad).is_empty(), "Unsafe integer precision refused")
	bad = document.duplicate(true)
	bad.metadata.invalid = Vector3.ZERO
	check(not store.validate(bad).is_empty(), "Non-JSON overrides refused")
	bad = document.duplicate(true)
	bad.levels[0].height = -1
	check(not store.validate(bad).is_empty(), "Negative height refused")
	bad = document.duplicate(true)
	bad.vertices[0].point = [0]
	check(not store.validate(bad).is_empty(), "Wrong coordinate dimensions refused")
	bad = document.duplicate(true)
	bad.seed = 1.5
	check(not store.validate(bad).is_empty(), "Fractional seed refused")
	bad = document.duplicate(true)
	bad.levels[0].id = "../unsafe"
	check(not store.validate(bad).is_empty(), "Malformed stable ID refused")
	check(store.decode(JSON.stringify(document)).ok, "Validation recovers after invalid inputs")
	return true

func test_stable_ids_and_shared_graph() -> bool:
	var document := example()
	var bad := document.duplicate(true)
	bad.rooms[0].id = bad.walls[0].id
	check(not store.validate(bad).is_empty(), "IDs unique across collections")
	bad = document.duplicate(true)
	bad.openings[0].wall_id = "unknown"
	check(not store.validate(bad).is_empty(), "Dangling references refused")
	bad = document.duplicate(true)
	bad.openings[0].wall_id = "ground"
	check(not store.validate(bad).is_empty(), "Wrong-kind reference refused")
	bad = document.duplicate(true)
	bad.walls[0].b = bad.walls[0].a
	check(not store.validate(bad).is_empty(), "Zero-length wall refused")
	bad = document.duplicate(true)
	bad.vertices[0].level_id = "upstairs"
	bad.levels.append({"id": "upstairs", "name": "Upper", "elevation": 3, "height": 3})
	check(not store.validate(bad).is_empty(), "Cross-level wall refused")
	bad = document.duplicate(true)
	var duplicate: Dictionary = bad.walls[0].duplicate(true)
	duplicate.id = "duplicate"
	duplicate.a = bad.walls[0].b
	duplicate.b = bad.walls[0].a
	bad.walls.append(duplicate)
	check(not store.validate(bad).is_empty(), "Reversed duplicate edge refused")
	bad = document.duplicate(true)
	bad.rooms[0].boundary[0].reversed = true
	check(not store.validate(bad).is_empty(), "Unordered/disconnected room boundary refused")
	document.vertices.append_array([
		{"id": "v4", "level_id": "ground", "point": [12, 0]},
		{"id": "v5", "level_id": "ground", "point": [12, 4]}])
	for edge in [["w4", "v1", "v4"], ["w5", "v4", "v5"], ["w6", "v5", "v2"]]:
		document.walls.append({"id": edge[0], "level_id": "ground", "a": edge[1], "b": edge[2], "height": 2.8, "thickness": 0.3})
	document.rooms.append({"id": "other_side", "level_id": "ground", "purpose": "graph_test", "boundary": [
		{"wall_id": "w4", "reversed": false}, {"wall_id": "w5", "reversed": false},
		{"wall_id": "w6", "reversed": false}, {"wall_id": "w1", "reversed": true}]})
	check(store.validate(document).is_empty(), "Adjacent rooms share an authoritative boundary wall")
	check(document.walls.size() == 7, "Two rectangular rooms use seven source walls")
	return true

func test_full_scope_source_preservation() -> bool:
	var document := example()
	var transform := {"position": [0, 0, 0], "rotation_degrees": [0, 0, 0]}
	document.levels.append({"id": "basement", "name": "Basement", "elevation": -3, "height": 2.8})
	document.material_profiles.append({"id": "residential", "name": "Unapproved test profile",
		"roles": {"interior": "pbr_drywall_white"}, "parameters": {"approval": "pending"}})
	document.walls[0].profile_id = "residential"
	document.walls[0].overrides = {"manual_top": [[0, 2.8], [6, 2.4]]}
	document.ceilings = [{"id": "ceiling", "level_id": "ground", "polygon": [[0,0],[6,0],[6,4],[0,4]], "holes": [], "thickness": 0.1}]
	document.slabs[0].holes = [[[1,1],[2,1],[2,2],[1,2]]]
	document.foundations = [{"id": "supports", "level_id": "basement", "kind": "basement", "polygon": [[0,0],[6,0],[6,4]], "parameters": {"excavation": "map_integration"}}]
	document.circulation = [{"id": "stairs", "from_level_id": "basement", "to_level_id": "ground", "kind": "u_stair", "slab_ids": ["ground_slab"], "transform": transform, "parameters": {"landings": 1}}]
	for kind in ["gable", "hip", "flat", "shed", "gambrel", "butterfly"]:
		document.roofs.append({"id": "roof_" + kind, "level_id": "ground", "kind": kind, "polygon": [[0,0],[6,0],[6,4]], "parameters": {"pitch": 20}, "overrides": {"ridge": [1,2,3]}})
	document.structures = [{"id": "column", "level_id": "ground", "kind": "column", "transform": transform, "parameters": {"width": 0.3}}]
	document.conditions = [{"id": "wear", "element_id": "w0", "state": "structurally_damaged", "parameters": {"mask": [0,0.5,1]}}]
	document.furniture = [{"id": "cabinet", "level_id": "ground", "asset_id": "filing_cabinet", "room_id": "living", "transform": transform, "locked": true, "parameters": {"variant": "damaged"}}]
	document.locks = [{"id": "manual_lock", "element_id": "cabinet", "aspects": ["transform", "asset"]}]
	document.anchors = [{"id": "entry_anchor", "level_id": "ground", "kind": "entrance", "transform": transform, "element_id": "entry", "parameters": {"road_access": true}}]
	var before := semantic(document)
	var result := store.decode(JSON.stringify(document))
	check(result.ok, "All scope source collections accepted")
	check(result.ok and semantic(result.document) == before, "Source, seeds, overrides, locks, holes and negative elevations preserved")
	check(semantic(document) == before, "Validation/decoding never mutate caller source")
	if result.ok:
		result.document.furniture[0].locked = false
		check(document.furniture[0].locked, "Decoded document is isolated from caller")
	return true

func test_asset_contract() -> bool:
	var assets := Assets.new()
	check(assets.resolve("C:/game", "res://data/kit.json") == "C:/game/data/kit.json", "Target res paths resolve under target root")
	for path in ["res://../secret", "res://data/../../secret", "user://secret", "C:/secret", "res://data\\..\\secret"]:
		check(assets.resolve("C:/game", path).is_empty(), "Unsafe resource path refused: " + path)
	check(not assets.inspect(scratch).ok, "Relative/invalid target project refused")
	check(not game_root.is_empty(), "Integration test requires explicit --game-root")
	if not game_root.is_empty():
		integration = assets.inspect(game_root)
		check(integration.ok, "Real game source assets satisfy contract: " + JSON.stringify(integration.errors))
		check(integration.counts.get("architecture_base", 0) == 81, "Audited base architecture catalog count")
	return true

func test_ui_document_workflow() -> bool:
	var app := App.instantiate()
	root.add_child(app)
	await process_frame
	check(not app.document.is_empty(), "Standalone main scene loads example")
	var before := semantic(app.document)
	var previous_path: String = app.document_path
	var file := FileAccess.open(scratch.path_join("bad.json"), FileAccess.WRITE)
	file.store_string("{")
	file.close()
	check(not app.load_document(scratch.path_join("bad.json")), "UI rejects malformed open")
	check(semantic(app.document) == before and app.document_path == previous_path, "Failed open preserves UI source/path")
	var future: Dictionary = app.document.duplicate(true)
	future.schema_version = 99
	file = FileAccess.open(scratch.path_join("future.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(future))
	file.close()
	check(not app.load_document(scratch.path_join("future.json")), "UI refuses future version")
	check(semantic(app.document) == before and app.document_path == previous_path, "Future version leaves UI source/path intact")
	check(app.save_document(scratch.path_join("gui.json")), "UI saves copy")
	check(app.load_document(scratch.path_join("gui.json")), "UI reopens copy")
	check(semantic(app.document) == before, "UI save/reopen retains source")
	check(not app.save_document("res://library/blueprints/foundation_example.json"), "Bundled fixture protected")
	check(not app.save_document(ProjectSettings.globalize_path(EXAMPLE)), "Absolute bundled path protected")
	check(not app.save_document(scratch.path_join("wrong.txt")), "UI requires JSON extension")
	app.free()
	await process_frame
	return true

func editor(empty := false) -> RefCounted:
	var model := preload("res://core/editor_model.gd").new()
	var doc := example()
	if empty:
		for group in Blueprint.COLLECTIONS:
			if group != "levels": doc[group] = []
	model.reset(doc)
	return model

func test_editor_shared_graph_and_junctions() -> bool:
	var m := editor(true)
	check(m.add_room(Vector2.ZERO, Vector2(6,4)), "Draw first room")
	check(m.add_room(Vector2(6,0), Vector2(12,4)), "Draw adjacent room")
	check(m.document.walls.size() == 7 and m.document.vertices.size() == 6, "Rooms reuse shared wall and vertices")
	check(store.validate(m.document).is_empty(), "Adjacent graph validates")
	var before := semantic(m.document)
	check(m.add_wall(Vector2(3,0), Vector2(3,-3)), "T-junction splits existing wall")
	check(m.document.walls.size() == 9, "T-junction has split edge and branch")
	check(m.document.rooms[0].boundary.size() == 5, "Room boundary follows wall split")
	check(m.undo() and semantic(m.document) == before, "Undo restores topology and stable IDs")
	check(m.redo() and m.document.walls.size() == 9, "Redo restores junction")
	m = editor(true)
	check(m.add_wall(Vector2.ZERO, Vector2(4,0)), "Initial overlap wall")
	check(m.add_wall(Vector2(2,0), Vector2(6,0)), "Partial collinear overlap reuses spans")
	check(m.document.walls.size() == 3, "Overlap emits only three distinct spans")
	check(m.add_wall(Vector2(3,-2), Vector2(3,2)), "Crossing walls split at shared vertex")
	check(m.document.walls.size() == 6, "Crossing creates four incident edges")
	m = editor(true)
	m.snap_enabled = false
	check(m.add_wall(Vector2.ZERO, Vector2(3,3)), "Angled wall")
	check(m.add_wall(Vector2(0,3), Vector2(3,0)), "Angled crossing")
	check(m.document.walls.size() == 4 and m.document.vertices.size() == 5, "Angled walls share intersection")
	check(m.draw_polygon([Vector2(5,0),Vector2(9,0),Vector2(9,2),Vector2(7,2),Vector2(7,4),Vector2(5,4)],true), "Concave source polygon supported")
	return true

func test_editor_openings_and_overrides() -> bool:
	var m := editor()
	var original_offset: float = m.document.openings[0].offset
	check(m.add_wall(Vector2(4,0), Vector2(4,-2)), "Split after existing door")
	check(m.document.openings[0].wall_id == "w0" and m.document.openings[0].offset == original_offset, "Opening stays on first segment")
	m = editor()
	check(m.add_wall(Vector2(1,0), Vector2(1,-2)), "Split before door")
	var door: Dictionary = m.document.openings[0]
	check(door.wall_id != "w0" and door.offset == original_offset-1, "Opening rebinds to new wall with local offset")
	check(store.validate(m.document).is_empty(), "Remapped opening references valid")
	m = editor()
	var before := semantic(m.document)
	check(not m.add_wall(Vector2(2.5,0), Vector2(2.5,-2)), "Refuse junction crossing door")
	check(semantic(m.document) == before and m.undo_stack.is_empty(), "Failed junction leaves source/history intact")
	m.document.walls[0].overrides = {"manual_top": [[0,2.8],[6,2.4]]}
	before = semantic(m.document)
	check(not m.add_wall(Vector2(1,0), Vector2(1,-2)), "Refuse splitting manual wall geometry")
	check(semantic(m.document) == before, "Manual overrides preserved")
	m = editor()
	m.document.locks.append({"id":"lock_wall", "element_id":"w0", "aspects":["transform"]})
	m.select(["v0"])
	check(not m.transform_selection(Vector2(1,0)), "Moving endpoint of locked wall refused")
	m = editor()
	check(not m.update("w0", {"height": -1}), "Invalid inspector value refused")
	check(not m.update("w0", {"height": 1}), "Wall cannot shrink below existing opening")
	m.select(["w0"])
	check(not m.delete_selection(), "Referenced wall deletion refused")
	check(not m.update("v0", {"point": [6,0]}), "Collapsed wall refused")
	return true

func test_editor_transforms_history_and_levels() -> bool:
	var m := editor(true)
	check(m.add_room(Vector2.ZERO, Vector2(4,4)), "Room for transformations")
	var room_id: String = m.document.rooms[0].id
	m.select([room_id])
	check(m.transform_selection(Vector2(1,2)), "Move room")
	check(m.polygon(m.document.rooms[0])[0] == Vector2(1,2), "Move affects authoritative graph")
	var before := semantic(m.document)
	check(m.transform_selection(Vector2.ZERO, PI/2), "Rotate room")
	check(m.undo() and semantic(m.document) == before, "Transform undo")
	check(m.duplicate_selection(), "Duplicate room and graph")
	check(m.document.rooms.size() == 2, "Duplicate creates new room IDs")
	check(m.redo_stack.is_empty(), "New edit clears redo branch")
	check(m.undo(), "Undo duplication")
	m.select([room_id])
	check(m.delete_selection() and m.document.rooms.is_empty(), "Delete room without deleting shared graph")
	check(m.undo() and m.document.rooms.size() == 1, "Delete is undoable")
	check(m.snap(Vector2(0.36,-0.36)) == Vector2(0.25,-0.25), "Quarter metre snap, including negatives")
	m.snap_enabled = false
	check(m.snap(Vector2(0.36,-0.36)) == Vector2(0.36,-0.36), "Free placement")
	var next: Dictionary = m.document.duplicate(true)
	next.levels.append({"id":"basement", "name":"Basement", "elevation":-3, "height":2.8})
	check(m.commit(next), "Retain independent negative-elevation level")
	m.level_id = "basement"
	check(m.add_room(Vector2.ZERO, Vector2(4,4)), "Edit selected basement level")
	check(m.document.rooms[-1].level_id == "basement", "Active level controls graph ownership")
	return true

func mouse_event(position: Vector2, pressed: bool, shift := false) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.position = position
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.shift_pressed = shift
	return event

func test_editor_ui_draw_save_recovery() -> bool:
	var app := App.instantiate()
	root.add_child(app)
	await process_frame
	app.recovery_path = scratch.path_join("recovery.json")
	app._new_document()
	app.plan.mode = "Room"
	app.plan._gui_input(mouse_event(app.plan.screen(Vector2.ZERO),true))
	app.plan._gui_input(mouse_event(app.plan.screen(Vector2(4,4)),false))
	check(app.document.rooms.size() == 1 and app.document.walls.size() == 4, "GUI drag draws authoritative room")
	check(app.model.add_plate(app.document.rooms[0].id,false), "Create floor for manual opening")
	var floor_id: String = app.document.slabs[0].id
	app.model.select([floor_id])
	app.plan.mode = "Plate opening"
	app.plan._gui_input(mouse_event(app.plan.screen(Vector2(1,1)),true))
	app.plan._gui_input(mouse_event(app.plan.screen(Vector2(2,2)),false))
	check(app.document.slabs[0].holes.size()==1, "GUI drag authors a floor opening")
	check(not app.model.add_plate_hole(floor_id,Vector2(3,3),Vector2(5,5)), "Opening outside floor rejected")
	check(app.document.slabs[0].holes.size()==1, "Rejected opening leaves source unchanged")
	check(app.model.remove_last_plate_hole(floor_id) and app.document.slabs[0].holes.is_empty(), "Remove manual opening")
	check(app.model.undo() and app.document.slabs[0].holes.size()==1, "Opening removal is undoable")
	app.plan.mode = "Select"
	app.plan._gui_input(mouse_event(app.plan.screen(Vector2(2,2)),true))
	app.plan._gui_input(mouse_event(app.plan.screen(Vector2(3,2)),false))
	check(app.model.polygon(app.document.rooms[0])[0] == Vector2(1,0), "GUI drag moves selected room")
	check(app.model.selection.size() == 1, "Plan selection reaches model/inspector")
	app.plan.grab_focus()
	var key := InputEventKey.new()
	key.keycode = KEY_Z
	key.ctrl_pressed = true
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	check(app.model.polygon(app.document.rooms[0])[0] == Vector2.ZERO, "Ctrl+Z dispatches through focused canvas")
	key = InputEventKey.new()
	key.keycode = KEY_Y
	key.ctrl_pressed = true
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	check(app.model.polygon(app.document.rooms[0])[0] == Vector2(1,0), "Ctrl+Y dispatches through focused canvas")
	app.preview.picked.emit(app.document.walls[0].id, false)
	check(app.model.selection == [app.document.walls[0].id], "3D selection signal reaches shared selection")
	check(app.preview.drawing.mesh != null, "Live preview rebuilds from document")
	check(app.autosave(), "Dirty document autosaves through atomic store")
	var before := semantic(app.document)
	check(app.save_document(scratch.path_join("editor_gui.json")), "Edited GUI layout saves")
	check(not app.model.dirty() and not FileAccess.file_exists(app.recovery_path), "Save marks clean and retires owned recovery")
	check(app.model.add_wall(Vector2(10,0),Vector2(10,4)), "Unsaved additional wall")
	check(app.autosave(), "Autosave captures edit")
	var recovered := semantic(app.document)
	check(app.load_document(scratch.path_join("editor_gui.json")), "Reopen saved GUI source")
	check(semantic(app.document) == before, "Reopen preserves saved layout")
	app._recover()
	check(semantic(app.document) == recovered and app.model.dirty() and app.document_path.is_empty(), "Recovery restores work without binding original save")
	check(app.model.undo_stack.is_empty(), "Open/recover resets history")
	check(app.save_document(scratch.path_join("recovered.json")), "Recovered work saves separately")
	app.free()
	await process_frame
	for file in ["editor_gui.json", "recovered.json", "recovery.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch.path_join(file)))
	return true
