extends Node3D
## Development-only turntable and static host configurations.

const CATALOG := "res://assets/weapons/attachments/manifest.json"
const AK_HOST := "res://tools/weapons/attachments/hosts/ak47.glb"
const VEKTOR_HOST := "res://tools/weapons/attachments/hosts/vektor_m45.glb"
const MODEL_700_HOST := "res://tools/weapons/attachments/hosts/rem700.glb"
const WEAPON_ROOT := "res://assets/weapons/"
const FINISH_ROOT := "res://assets/weapons/attachments/shared_materials/"
const FINISHES := ["", "black", "tan", "olive", "worn"]
const GROUP_LABELS := {
	"ak47": "AK-47", "optics": "Universal optics", "muzzle": "Muzzle attachments",
	"rail": "Rail accessories", "ar_platform": "M4 / M16", "vektor_m45": "Vektor M45",
	"smg": "SMG", "galil": "Galil", "bolt_action": "Model 700", "parallax": "Parallax",
}
const REFERENCES := {
	"mount": "ar15/carry_handle",
	"guard": "ar15/handguard_slim",
	"stock": "ar15/stock_m4",
	"grip": "ar15/receiver",
	"foregrip": "ar15/grip_vertical",
	"muzzle": "ar15/suppressor",
	"compact_optic": "attachments/optics/vzor_collimator",
	"scope": "ar15/scope_1_4x",
	"experimental_optic": "parallax/scope_thermal",
	"electronics": "ar15/weapon_light",
	"chassis": "ar15/stock_m16",
	"rail_cover": "ar15/handguard_ris",
}
const HOSTS := {
	"AK-47": [AK_HOST],
	"M4": ["ar15/receiver", "ar15/barrel_145", "ar15/handguard_m4", "ar15/stock_m4"],
	"M16": ["ar15/receiver", "ar15/barrel_20", "ar15/handguard_m16", "ar15/stock_m16"],
	"Vektor M45": [VEKTOR_HOST],
	"SMG": ["smg/smg"],
	"Galil": ["galil/receiver", "galil/barrel_long", "galil/handguard_classic", "galil/stock_folding"],
	"Model 700": [MODEL_700_HOST],
	"Parallax": ["parallax/receiver", "parallax/scope_thermal"],
}
const AK_REMOVALS := {
	"guard": ["LowerHandguard", "UpperHandguard", "Upper_handguard_rear_trim", "Front_furniture_band"],
	"stock": ["Stock", "Buttplate"],
	"grip": ["PistolGrip", "Grip_collar"],
}
const REPLACEMENTS := {
	"E": {
		"guard": ["DeltaRing", "Handguard", "HandguardCap"],
		"stock": ["BufferTube", "Stock", "StockLever", "SlingLoopRear", "ButtPlate"],
		"grip": ["PistolGrip"],
	},
	"F": {
		"stock": ["Stock_hinge", "One-piece_skeletal_stock", "Stock_molding_pin*",
			"Rubber_shoulder_pad", "Shoulder_pad_tread*"],
		"guard": ["Handguard_rail_*", "Rail_rivet*"],
	},
	"G": {"stock": ["Stock", "SlingLoopRear"], "guard": ["Handguard", "SlingLoopFront"]},
	"H": {
		"guard": ["Handguard", "HandguardCap", "HandguardRing", "CarryHandle"],
		"stock": ["ButtPlate", "Hinge", "StockFrame"],
		"grip": ["PistolGrip"],
	},
	"I": {"chassis": ["Original_hunting_furniture"], "stock": ["Original_hunting_furniture"]},
	"J": {
		"experimental_optic": ["ScopeMount", "ScopeBody", "ScopeFrontLens", "ScopeWindow", "ScopeKnob", "ScopeEyepiece"],
		"electronics": ["ElectronicsHousing"],
		"stock": ["StockLower", "ButtPad", "CheekPad"],
	},
}

var rows: Array = []
var stage: Node3D
var camera: Camera3D
var world_light: WorldEnvironment
var key: DirectionalLight3D
var fill: DirectionalLight3D
var panel: VBoxContainer
var family: OptionButton
var items: OptionButton
var hosts: OptionButton
var views: OptionButton
var lighting: OptionButton
var finishes: OptionButton
var info: Label
var visible_rows: Array[Dictionary] = []


func _ready() -> void:
	var catalog: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
	if not catalog is Array:
		push_error("Attachment production manifest is invalid.")
		get_tree().quit(1)
		return
	rows = catalog
	var args := OS.get_cmdline_user_args()
	if args.has("validate"):
		_validate()
		return
	_setup_stage()
	if args.has("capture"):
		var index := args.find("capture")
		await _capture(args[index + 1])
		return
	_setup_controls()
	_populate_items()


func _setup_stage() -> void:
	stage = Node3D.new()
	add_child(stage)
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.near = 0.004
	camera.far = 10
	world_light = WorldEnvironment.new()
	add_child(world_light)
	world_light.environment = Environment.new()
	world_light.environment.background_mode = Environment.BG_COLOR
	world_light.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	key = DirectionalLight3D.new()
	add_child(key)
	key.rotation_degrees = Vector3(-45, -35, 0)
	fill = DirectionalLight3D.new()
	add_child(fill)
	fill.rotation_degrees = Vector3(-21, 130, 0)
	_light(false)


func _setup_controls() -> void:
	panel = VBoxContainer.new()
	family = OptionButton.new()
	items = OptionButton.new()
	hosts = OptionButton.new()
	views = OptionButton.new()
	lighting = OptionButton.new()
	finishes = OptionButton.new()
	info = Label.new()
	var canvas := CanvasLayer.new()
	add_child(canvas)
	canvas.add_child(panel)
	panel.position = Vector2(18, 18)
	var groups: Array[String] = []
	for row: Dictionary in rows:
		var folder: String = row.id.get_slice("/", 0)
		if not groups.has(folder):
			groups.append(folder)
			family.add_item(GROUP_LABELS[folder])
			family.set_item_metadata(family.item_count - 1, folder)
	for host: String in HOSTS:
		hosts.add_item(host)
	for title in ["Isolated • three-quarter", "Isolated • left", "Isolated • right", "Isolated • front",
			"Isolated • rear", "Isolated • top", "Host • third-person", "Host • first-person",
			"Host • existing configuration", "Existing attachment • side by side"]:
		views.add_item(title)
	lighting.add_item("Neutral studio")
	lighting.add_item("Last Haul industrial")
	for finish: String in ["Authored finish", "Black finish", "Tan finish", "Olive finish", "Worn finish"]:
		finishes.add_item(finish)
	for control: Control in [family, items, hosts, views, lighting, finishes, info]:
		panel.add_child(control)
	family.item_selected.connect(func(_index: int) -> void: _populate_items())
	for option: OptionButton in [items, hosts, views, lighting, finishes]:
		option.item_selected.connect(func(_index: int) -> void: _refresh())


func _populate_items() -> void:
	items.clear()
	visible_rows.clear()
	var group: String = family.get_selected_metadata()
	for row: Dictionary in rows:
		if row.id.get_slice("/", 0) == group:
			visible_rows.append(row)
			items.add_item(row.name)
	items.select(0)
	_refresh()


func _refresh() -> void:
	var row: Dictionary = visible_rows[items.selected]
	var host := hosts.get_item_text(hosts.selected)
	var supported: Array = row.get("review_host_platforms", row.platforms)
	if supported.has("Universal"):
		supported = ["SMG"] if row.id.ends_with("/compact_smg_suppressor") else ["M4"]
	if views.selected in [6, 7] and not supported.has(host):
		host = supported[0]
		hosts.select(HOSTS.keys().find(host))
	_light(lighting.selected == 1)
	_present(row, host, views.selected)
	var count: Variant = row.triangles
	info.text = "%s  ·  %s" % [row.name, "%d triangles" % int(count) if count != null else "Planned"]


func _light(industrial: bool) -> void:
	var environment := world_light.environment
	environment.background_color = Color("#252a2c") if industrial else Color("#4e5357")
	environment.ambient_light_color = Color("#a8bbc1") if industrial else Color("#e7edf2")
	environment.ambient_light_energy = 0.48 if industrial else 0.72
	key.light_color = Color("#ffd5a0") if industrial else Color("#fff7ec")
	key.light_energy = 1.25 if industrial else 1.5
	fill.light_color = Color("#84afbd") if industrial else Color("#d8eaff")
	fill.light_energy = 0.85 if industrial else 0.95


func _load_model(path: String, parent: Node3D) -> Node3D:
	if not ResourceLoader.exists(path, "PackedScene"):
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var model := packed.instantiate() as Node3D
	parent.add_child(model)
	return model


func _attach_host(name: String, use_rail: bool) -> Node3D:
	var assembly := Node3D.new()
	stage.add_child(assembly)
	for path: String in HOSTS[name]:
		if use_rail and path in ["ar15/handguard_m4", "ar15/handguard_m16"]:
			path = "ar15/handguard_ris"
		var full := path if path.begins_with("res://") else WEAPON_ROOT + path + ".glb"
		var model := _load_model(full, assembly)
		if model != null and path == "parallax/scope_thermal":
			model.position = Vector3(0, .14528, -.09179)
	return assembly


func _hide_named(assembly: Node3D, names: Array) -> void:
	for node: Node in assembly.find_children("*", "MeshInstance3D", true, false):
		var part_name := String(node.name).replace(" ", "_")
		for pattern: String in names:
			if part_name.match(pattern):
				(node as MeshInstance3D).hide()
				break


func _present(row: Dictionary, host: String, view: int) -> void:
	for child: Node in stage.get_children():
		stage.remove_child(child)
		child.queue_free()
	var assembly: Node3D
	if view >= 6 and view <= 8:
		assembly = _attach_host(host, row.batch == "D")
		if view != 8 and row.model != null:
			var hides: Array = REPLACEMENTS.get(row.batch, {}).get(row.category, [])
			if row.batch == "A":
				hides = AK_REMOVALS.get(row.category, [])
				if row.id.ends_with("railed_dust_cover"):
					hides = ["DustCover"]
			elif row.batch == "C":
				hides = ["FlashHider", "Muzzle"] if host != "AK-47" else ["Muzzle", "Muzzle_end_face"]
			elif row.id.ends_with("/adjustable_cheek_rest"):
				hides = []
			_hide_named(assembly, hides)
	if view != 8 and row.model != null:
		var model := _load_model("res://" + str(row.model), stage)
		if model != null and is_instance_valid(finishes) and finishes.selected > 0:
			_variant(model, FINISHES[finishes.selected])
		if model != null and view in [6, 7]:
			var pivot: Array = row.get("godot_visual_origin", [0, 0, 0])
			model.position = Vector3(pivot[0], pivot[1], pivot[2])
			if row.batch == "C" and host == "SMG":
				model.position = Vector3(0, .086, -.439)
			elif row.batch == "C" and host == "M16":
				model.position.z -= .14
		elif model != null and view == 9:
			var reference := str(REFERENCES.get(row.category, ""))
			var only := "PistolGrip" if row.category == "grip" else ""
			if row.batch == "C" and not str(row.id).contains("suppressor"):
				reference = "ar15/barrel_145"
				only = "FlashHider"
			elif row.id == "parallax/electronic_stabilization_module":
				reference = "parallax/receiver"
				only = "ElectronicsHousing"
			var original := _load_model(WEAPON_ROOT + reference + ".glb", stage)
			if original != null:
				if not only.is_empty():
					for node: Node in original.find_children("*", "MeshInstance3D", true, false):
						if String(node.name) != only:
							(node as MeshInstance3D).hide()
				var model_box := _bounds(model)
				var reference_box := _bounds(original)
				var separation := (model_box.size.y + reference_box.size.y) * .32 + .045
				model.position = Vector3.UP * separation - model_box.get_center()
				original.position = Vector3.DOWN * separation - reference_box.get_center()
	for instance: MeshInstance3D in stage.find_children("*", "MeshInstance3D", true, false):
		WeaponModels.EquipmentSurface.apply(instance)
	var bounds := _bounds(stage)
	var span := maxf(0.025, bounds.size[bounds.size.max_axis_index()])
	var target := bounds.get_center()
	if view == 7:
		var eye := Vector3(0.18, maxf(bounds.end.y + 0.08, 0.19), bounds.end.z - span * .20)
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 52
		camera.position = eye
		camera.look_at(Vector3(0, bounds.end.y * 0.58, bounds.position.z + span * .38))
		return
	var directions := [Vector3(1.6, 1.2, -1.8), Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD,
		Vector3.BACK, Vector3(0, 1, .001), Vector3(-1.1, .37, -.48), Vector3.ONE,
		Vector3(-1.1, .37, -.48), Vector3(-1, .16, -.62)]
	if view == 6 and row.batch == "D" and row.category == "electronics":
		directions[view].x *= -1
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = span * (1.10 if view >= 6 else 1.25)
	camera.position = target + directions[view].normalized()
	camera.look_at(target)


func _variant(model: Node3D, finish: String) -> void:
	var override := load(FINISH_ROOT + finish + ".tres") as StandardMaterial3D
	if override == null:
		return
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		for surface in range(part.mesh.get_surface_count()):
			var source := part.mesh.surface_get_material(surface)
			if source == null or not source.resource_name.begins_with("Attachment"):
				continue
			for key in ["Polymer", "Anodized", "Olive", "Tan", "Worn", "Composite"]:
				if source.resource_name.ends_with(key):
					part.set_surface_override_material(surface, override)
					break


func _bounds(root: Node3D) -> AABB:
	var merged := AABB()
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if not part.is_visible_in_tree() or part.mesh == null:
			continue
		var box: AABB = part.global_transform * part.get_aabb()
		merged = box if not merged.has_volume() else merged.merge(box)
	return merged


func _mesh_content(model: Node3D) -> Dictionary:
	var count := 0
	var sizes: Array[Vector2i] = []
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		var mesh := part.mesh as ArrayMesh
		assert(mesh != null)
		for surface in range(mesh.get_surface_count()):
			assert(mesh.surface_get_primitive_type(surface) == Mesh.PRIMITIVE_TRIANGLES)
			var material := mesh.surface_get_material(surface) as BaseMaterial3D
			assert(material != null)
			var texture := material.albedo_texture
			if texture != null:
				var size := Vector2i(texture.get_size())
				if not sizes.has(size):
					sizes.append(size)
			var indices := mesh.surface_get_array_index_len(surface)
			var vertices := mesh.surface_get_array_len(surface)
			count += (indices if indices > 0 else vertices) / 3
	return {"triangles": count, "texture_sizes": sizes}


func _validate() -> void:
	stage = Node3D.new()
	add_child(stage)
	var checked := 0
	var failed := 0
	for finish: String in FINISHES.slice(1):
		var material := load(FINISH_ROOT + finish + ".tres") as StandardMaterial3D
		var texture: Texture2D = material.albedo_texture if material != null else null
		if texture == null or Vector2i(texture.get_size()) != Vector2i(128, 128):
			push_error("Missing or invalid attachment finish: " + finish)
			failed += 1
	for host: String in HOSTS:
		var assembled := _attach_host(host, false)
		if assembled.get_child_count() != HOSTS[host].size() or not _bounds(assembled).has_volume():
			push_error("Missing showroom host geometry: " + host)
			failed += 1
		assembled.free()
	for row: Dictionary in rows:
		if row.model == null:
			continue
		var model := _load_model("res://" + str(row.model), stage)
		if model == null:
			push_error("Missing imported attachment " + str(row.id))
			failed += 1
			continue
		var content := _mesh_content(model)
		var count: int = content.triangles
		var bounds := _bounds(model)
		var texture_sizes: Array = content.texture_sizes
		var textures_valid := true
		for size: Array in row.textures.values():
			textures_valid = textures_valid and texture_sizes.has(Vector2i(size[0], size[1]))
		if count != int(row.triangles) or not bounds.has_volume() or bounds.size.length() > 2 or not textures_valid:
			push_error("Attachment import mismatch: %s (%d triangles, %s, textures %s)"
				% [row.id, count, bounds, texture_sizes])
			failed += 1
		else:
			print("%s: %d triangles, materials valid" % [row.id, count])
			checked += 1
		model.free()
	print("Checked %d attachment imports, %d failed" % [checked, failed])
	get_tree().quit(0 if failed == 0 and checked > 0 else 1)


func _capture(batch: String) -> void:
	DisplayServer.window_set_size(Vector2i(512, 384))
	for row: Dictionary in rows:
		if (batch != "all" and row.batch != batch) or row.model == null:
			continue
		var host: String = "M4" if row.platforms[0] == "Universal" else row.platforms[0]
		if row.id.ends_with("/compact_smg_suppressor"):
			host = "SMG"
		var path := "res://tools/weapons/attachments/previews/%s/%s/" % [row.batch, row.id.get_slice("/", 1)]
		DirAccess.make_dir_recursive_absolute(path)
		var sheet := Image.create(1024, 768, false, Image.FORMAT_RGB8)
		for i in 4:
			_light(i == 3)
			_present(row, host, [0, 1, 5, 2][i])
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var shot := get_viewport().get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			shot.resize(512, 384, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(shot, Rect2i(0, 0, 512, 384), Vector2i(i % 2 * 512, i / 2 * 384))
		if sheet.save_jpg(path + "views.jpg", 0.94) != OK:
			push_error("Could not save preview for " + row.id)
			get_tree().quit(1)
			return
		var weapons := [host, "M16"] if row.batch == "E" else [host]
		for weapon: String in weapons:
			var suffix := "_m16" if row.batch == "E" and weapon == "M16" else ""
			for shot in [[6, false, "third"], [7, true, "first"]]:
				_light(shot[1])
				_present(row, weapon, shot[0])
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var image := get_viewport().get_texture().get_image()
				if image == null or image.save_png(path + str(shot[2]) + suffix + ".png") != OK:
					push_error("Could not capture %s / %s" % [row.id, shot[2]])
					get_tree().quit(1)
					return
	get_tree().quit()

