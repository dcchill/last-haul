extends "res://tools/bunker/greybox.gd"
## Permanent finishes on the approved shell. No raid systems or shared lighting changes.

const LIBRARY := "res://assets/materials/bunker/"
var brick := PbrLib.get_mat("pbr_brick_red@aged")
var concrete := PbrLib.get_mat("pbr_concrete_grey@aged")
var dark_steel := PbrLib.get_mat("pbr_metal_painted_black@aged")
var zinc := PbrLib.get_mat("pbr_steel_galvanised@aged")

func apply(bunker: Node3D, benchmark := false) -> void:
	root = bunker
	root.set_meta("art_pass", "brick_industrial")
	_surface(root.get_node("Structure"), brick)
	_surface(root.get_node("Structure/SurfaceCorridor"), concrete)
	_surface(root.get_node("Structure/SurfaceBlastDoor"), PbrLib.get_mat("pbr_metal_painted_olive@aged"))
	_surface(root.get_node("Floors"), concrete)
	_surface(root.get_node("Shops"), brick)
	_surface(root.get_node("ReservedRooms"), PbrLib.get_mat("pbr_brick_dark@aged"))
	_surface(root.get_node("PersonalQuarters"), PbrLib.get_mat("pbr_brick_painted@aged"))
	_surface(root.get_node("Garage"), brick)
	_surface(root.get_node("Garage/GarageFloor"), concrete)
	_surface(root.get_node("Garage/GarageCeiling"), concrete)
	_surface(root.get_node("Garage/RollerDoor"), zinc)
	_surface(root.get_node("Garage/DispatchDesk"), dark_steel)
	_surface(root.get_node("Stairs"), dark_steel)
	_surface(root.get_node("Balcony"), dark_steel)
	# Worn grey decks under dark rails: black plate swallowed the lamps.
	for walk in ["WestWalk", "EastWalk", "NorthCrossing", "SouthCrossing"]:
		_surface(root.get_node("Balcony/" + walk), PbrLib.get_mat("pbr_metal_painted_grey@aged"))
	_surface(root.get_node("TradingHall"), dark_steel)
	_surface(root.get_node("TradingHall/Columns"), concrete)
	# Keep the tested footprint geometry as planning markers, not finished furniture.
	for shop in root.get_node("Shops").get_children():
		if shop.get_meta("kind", "") != "shop":
			continue
		for child in shop.get_children():
			if child is MeshInstance3D and child.name != "Frontage":
				shop.remove_child(child)
				child.free()
		if not benchmark or shop.name == "Materials":
			_shopfront(shop)
			_furnish_shop(shop)
	_doors()
	_services(8 if benchmark else 44)
	_lights()
	_signs()
	_wear()
	for group in ["Infrastructure", "ServiceRun_L0", "ServiceRun_L1"]:
		_batch(root.get_node(group))
	_save_materials()

func _surface(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		node.mesh = node.mesh.duplicate()
		node.material_override = null
		for i in node.mesh.get_surface_count():
			node.mesh.surface_set_material(i, mat)
			node.set_surface_override_material(i, null)
		node.set_instance_shader_parameter("floor_y", 4.0 if _upper(node) else 0.0)
	for child in node.get_children():
		_surface(child, mat)

func _upper(node: Node) -> bool:
	while node != root:
		if node.has_meta("floor"):
			return int(node.get_meta("floor")) == 1
		node = node.get_parent()
	return false

func _detail(parent: Node3D, title: String, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := _box(parent, title, pos, size, mat, false)
	_surface(mesh, mat)
	return mesh

func _kit(parent: Node3D, key: String, pos: Vector3, yaw := 0.0) -> Node3D:
	var node := KitLib.instance(key, {"solid": false, "lights": false, "wear": "aged"})
	node.position = pos
	node.rotation_degrees.y = yaw
	parent.add_child(node)
	return node

func _furnish_shop(shop: Node3D) -> void:
	var rect: Rect2 = shop.get_meta("footprint")
	var west := rect.position.x < 8
	var counter_x := 5.4 if west else 26.6
	var back_x := 0.75 if west else 31.25
	var goods_x := 2.0 if west else 30.0
	var centre_z := rect.get_center().y
	var counter_z := centre_z + 0.4
	var items: Array = []
	var choices := {
		"Materials": ["industrial_workbench", "tool_box"],
		"ArmsDealer": ["steel_locker", "ammo_box"],
		"RandomGoods": ["metal_shelving", "crate"],
		"FoodWest": ["metal_shelving", "food_box"],
		"Gunsmith": ["industrial_workbench", "weapon_case"],
		"FoodEast": ["metal_shelving", "food_cooler"],
		"ApparelArmor": ["steel_locker", "metal_crate"],
		"Medical": ["medical_cabinet", "medical_case"],
	}
	var selected: Array = choices[String(shop.name)]
	# Counter ends leave the existing staff route open, including in the narrowest bay.
	items.append(["office_desk", Transform3D(Basis(Vector3.UP, PI / 2), Vector3(counter_x, 0, counter_z)), {"wear": "aged", "lights": false}])
	items.append([selected[0], Transform3D(Basis(Vector3.UP, PI / 2 if west else -PI / 2), Vector3(back_x, 0, centre_z)), {"wear": "aged", "lights": false}])
	if rect.size.y >= 8.0:
		items.append(["medical_cart" if shop.name == "Medical" else "metal_shelving", Transform3D(Basis(Vector3.UP, PI / 2 if west else -PI / 2), Vector3(back_x, 0, rect.end.y - 1.3)), {"wear": "aged", "lights": false}])
	var furniture := KitLib.merge(items)
	furniture.name = "Furnishings"
	shop.add_child(furniture)
	var goods := Props.place(furniture, selected[1], Vector3(goods_x, 0, rect.end.y - 1.0), 0, true)
	goods.name = "Merchandise"
	PbrRemat.apply(goods, "aged")
	var counter_stock := {"Materials": "tool_box", "ArmsDealer": "ammo_box", "RandomGoods": "tool_box", "FoodWest": "food_box", "Gunsmith": "tool_box", "FoodEast": "food_box", "ApparelArmor": "backpack", "Medical": "medical_case"}
	var display := Props.place(furniture, counter_stock[String(shop.name)], Vector3(counter_x, 0.79, counter_z + 0.45), 90, false)
	display.name = "CounterStock"
	PbrRemat.apply(display, "aged")

func _shopfront(shop: Node3D) -> void:
	var rect: Rect2 = shop.get_meta("footprint")
	var west := rect.position.x < 8
	var x := 8.0 if west else 24.0
	if shop.name in ["ArmsDealer", "Gunsmith", "Medical"]:
		x += -0.4 if west else 0.4
	var face := x + (0.21 if west else -0.21)
	var z := rect.get_center().y
	var parent := _group(shop, "ArchitecturalFront")
	var finishes := {"Materials": "grey", "ArmsDealer": "olive", "Gunsmith": "blue", "Medical": "white", "FoodWest": "green", "FoodEast": "beige", "ApparelArmor": "grey", "RandomGoods": "red"}
	var trim := PbrLib.get_mat("pbr_metal_painted_%s@aged" % finishes[String(shop.name)])
	_detail(parent, "Signboard", Vector3(face, 3.03, z), Vector3(0.10, 0.50, minf(4.6, rect.size.y - 0.6)), trim)
	var label: Label3D = shop.find_children("*", "Label3D", true, false)[0]
	label.position.x = face + (0.065 if west else -0.065)
	label.position.y = 3.03
	label.font_size = 38
	label.pixel_size = 0.007
	label.outline_size = 1
	label.no_depth_test = false
	label.shaded = true
	label.modulate = Color(0.88, 0.83, 0.69)
	if shop.name in ["ArmsDealer", "Gunsmith"]:
		for side in [-1, 1]:
			for bar in 4:
				_detail(parent, "SecurityBar", Vector3(face, 0.5 + bar * 0.4, z + side * 1.65), Vector3(0.06, 0.035, 0.5), zinc)
	elif shop.name == "Medical":
		_detail(parent, "CrossVertical", Vector3(face - 0.065, 2.95, z - 2), Vector3(0.025, 0.38, 0.12), PbrLib.get_mat("pbr_metal_painted_green"))
		_detail(parent, "CrossHorizontal", Vector3(face - 0.08, 2.95, z - 2), Vector3(0.025, 0.12, 0.38), PbrLib.get_mat("pbr_metal_painted_green"))
	elif shop.name in ["FoodEast", "FoodWest"]:
		_detail(parent, "Canopy", Vector3(face + (0.2 if west else -0.2), 3.34, z), Vector3(0.65, 0.08, 3.1), trim)
	elif shop.name == "ApparelArmor":
		_detail(parent, "WideHeader", Vector3(face, 3.37, z), Vector3(0.16, 0.10, 4.1), zinc)
	_kit(parent, "kit_ind_duct_grille_060", Vector3(face, 3.43, z + 0.75), 90 if west else -90)

func _doors() -> void:
	for room in root.get_node("ReservedRooms").get_children():
		if not room.has_node("SealedDoor"):
			continue
		var door: MeshInstance3D = room.get_node("SealedDoor")
		_surface(door, PbrLib.get_mat("pbr_metal_painted_olive@aged"))
		var upper := _upper(room)
		var y := 4.0 if upper else 0.0
		var west := door.position.x < 16
		var x := door.position.x + (0.2 if west else -0.2)
		for side in [-1, 1]:
			_detail(room, "DoorFrame", Vector3(x, y + 1.23, door.position.z + side * 0.76), Vector3(0.18, 2.46, 0.12), dark_steel)
		_detail(room, "DoorHead", Vector3(x, y + 2.47, door.position.z), Vector3(0.18, 0.12, 1.64), dark_steel)
		_detail(room, "Handle", Vector3(x + (0.07 if west else -0.07), y + 1.05, door.position.z + 0.46), Vector3(0.08, 0.08, 0.25), zinc)
		if room.name == "TapedOff":
			for h in [0.9, 1.35]:
				var tape := _detail(room, "MaintenanceBarrier", Vector3(x + 0.08, h, door.position.z), Vector3(0.02, 0.10, 1.6), PbrLib.get_mat("pbr_metal_painted_yellow@aged"))
				tape.rotation_degrees.x = 13 if h < 1 else -13
	# Expansion apertures stay in the shell; reversible sealed leaves close them for this phase.
	for level in range(2, 5):
		var room: Node3D = root.get_node("PersonalQuarters/PlayerRoomLevel%d" % level)
		room.set_meta("accessible", false)
		root.get_node("Markers/PlayerRoomLevel%d" % level).set_meta("accessible", false)
		var z := 24.0 + (level - 1) * 5.0
		var leaf := _box(room, "ExpansionSeal", Vector3(4, 5.2, z), Vector3(1.8, 2.4, 0.18), dark_steel)
		_surface(leaf, dark_steel)
		_label(room, "RESERVED / %02d" % level, Vector3(4, 5.65, z - 0.12), 180)
	var entry := _group(root.get_node("Structure"), "BlastDoorHardware")
	for z in [17.2, 22.8]:
		_detail(entry, "ReinforcedJamb", Vector3(39.72, 1.87, z), Vector3(0.45, 3.74, 0.26), concrete)
	for z in [18.5, 20, 21.5]:
		_detail(entry, "DoorStiffener", Vector3(39.8, 1.6, z), Vector3(0.13, 2.8, 0.12), dark_steel)
	_detail(entry, "DoorSeal", Vector3(39.82, 1.85, 20), Vector3(0.05, 3.7, 0.06), PbrLib.get_mat("pbr_rubber_black"))
	_kit(entry, "electrical_panel", Vector3(36.8, 1.15, 17.17))
	for z in [17.2, 22.8]:
		_detail(entry, "SafetySill", Vector3(35.7, 0.012, z), Vector3(7.8, 0.024, 0.10), PbrLib.get_mat("pbr_metal_painted_yellow@aged"))

func _services(end_z: int) -> void:
	var parent := _group(root, "Infrastructure")
	parent.set_meta("floor", 2)
	# Mains enter the end walls; branches feed the shop and residential grilles.
	for x in [9.0, 23.0]:
		for z in range(0, end_z, 2):
			var duct := _kit(parent, "kit_ind_duct_straight_240", Vector3(x, 7.18, z), -90)
			duct.scale = Vector3(2.0 / 2.4, 1.6, 1.6)
			if z % 4 == 0:
				for dx in [-0.32, 0.32]:
					_detail(parent, "DuctHanger", Vector3(x + dx, 7.62, z + 0.6), Vector3(0.025, 0.75, 0.025), zinc)
				_detail(parent, "DuctSaddle", Vector3(x, 6.88, z + 0.6), Vector3(0.72, 0.045, 0.06), dark_steel)
		for z in range(2, end_z, 8):
			var west: bool = x < 16
			var branch := _kit(parent, "kit_ind_duct_straight_240", Vector3(7.82 if west else 23, 7.18, z))
			branch.scale.x = 1.18 / 2.4
			_kit(parent, "kit_ind_duct_grille_060", Vector3(8.18 if west else 23.82, 6.92, z), 90 if west else -90)
	# Low service runs sit above storefronts, against the wall and clear of doors.
	for level in 2:
		var run := _group(root, "ServiceRun_L%d" % level)
		run.set_meta("floor", level)
		for x in [8.24, 23.76]:
			for z in range(0, end_z, 2):
				for h in [3.48, 3.66]:
					var pipe := _kit(run, "kit_ind_pipe_straight_240", Vector3(x, level * 4 + h, z), -90)
					pipe.scale.x = 2.0 / 2.4
				_detail(run, "CableTray", Vector3(x + (0.08 if x < 16 else -0.08), level * 4 + 3.15, z + 1), Vector3(0.13, 0.08, 2), dark_steel)
				if z % 4 == 0:
					_detail(run, "ServiceBracket", Vector3(x, level * 4 + 3.45, z + 0.25), Vector3(0.24, 0.65, 0.045), zinc)
			for z in [12, 34]:
				if z < end_z:
					_kit(run, "kit_ind_pipe_valve_030", Vector3(x, level * 4 + 3.48, z), 90)

func _practical(parent: Node3D, title: String, pos: Vector3, colour: Color, energy: float, reach: float, wall := false, yaw := 0.0, shadow := false) -> void:
	var fitting := _group(parent, title)
	fitting.position = pos
	fitting.rotation_degrees.y = yaw
	_kit(fitting, "kit_ind_light_caged_025" if wall else "kit_ind_light_batten_120", Vector3.ZERO)
	var lamp: Light3D
	if title.begins_with("Hall_"):
		var spot := SpotLight3D.new()
		spot.rotation_degrees.x = -90
		spot.spot_range = reach
		spot.spot_angle = 65
		spot.spot_attenuation = 0.85
		lamp = spot
	else:
		var omni := OmniLight3D.new()
		omni.omni_range = reach
		omni.omni_attenuation = 1.2
		lamp = omni
	lamp.name = "Light"
	lamp.position = Vector3(0, 0.12, 0.21) if wall else Vector3(0, -0.22, 0)
	lamp.light_color = colour
	lamp.light_energy = energy
	lamp.shadow_enabled = shadow
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 35
	lamp.distance_fade_length = 10
	lamp.distance_fade_shadow = 25
	fitting.add_child(lamp)

func _lights() -> void:
	var parent: Node3D = root.get_node("Lighting")
	for child in parent.get_children():
		parent.remove_child(child)
		child.free()
	var world := WorldEnvironment.new()
	world.name = "GreyboxEnvironment" # Existing review harness path.
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.04, 0.045)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.88, 0.77, 0.66)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	env.ssao_radius = 0.65
	env.ssao_intensity = 1.3
	world.environment = env
	parent.add_child(world)
	for z in [5, 14, 23, 32, 40]:
		_practical(parent, "Hall_%d" % z, Vector3(16, 6.7, z), Color(1, 0.79, 0.54), 3.5, 12, false, 0, z in [14, 32])
		_detail(parent, "PendantRod", Vector3(16, 7.42, z), Vector3(0.03, 1.44, 0.03), dark_steel)
	for x in [8.2, 23.8]:
		for z in [3, 11, 27, 35, 42]:
			_practical(parent, "Balcony_%d_%d" % [x, z], Vector3(x, 6.3, z), Color(1, 0.77, 0.52), 2.0, 7.5, true, 90 if x < 16 else -90)
	for shop in root.get_node("Shops").get_children():
		if shop.get_meta("kind", "") != "shop":
			continue
		var rect: Rect2 = shop.get_meta("footprint")
		var c := rect.get_center()
		var medical := shop.name == "Medical"
		var recess := 0.4 if shop.name in ["ArmsDealer", "Gunsmith", "Medical"] else 0.0
		var face_x := 8.16 - recess if c.x < 16 else 23.84 + recess
		var colour := Color(1, 0.9, 0.74) if medical else Color(1, 0.81, 0.59)
		_practical(parent, String(shop.name) + "_Threshold", Vector3(face_x, 2.2, c.y + (1.7 if rect.size.y > 4.5 else 1.6)), colour, 1.3, 5, true, 90 if c.x < 16 else -90)
		# Medical's four vaults (masonry.gd) each take a lamp at the crown.
		_practical(parent, String(shop.name) + "_Interior", Vector3(c.x, 3.66, 31.54 if medical else c.y), colour, 1.5, 7)
		if medical:
			_practical(parent, "Medical_North", Vector3(c.x, 3.66, 26.6), colour, 1.2, 6)
			_practical(parent, "Treatment", Vector3(28, 3.68, 41), colour, 1.3, 5)
	for level in range(1, 5):
		_practical(parent, "Quarters_%d" % level, Vector3(4, 7.75, 26.5 + (level - 1) * 5), Color(1, 0.78, 0.52), 1.1 if level == 1 else 0.3, 5)
	for bay: Vector2 in GARAGE_BAYS:
		_practical(parent, "Garage_%d_%d" % [bay.x, bay.y], Vector3(bay.x, 3.7, bay.y), Color(1, 0.84, 0.62), 2.2, 8)
	for x in [34, 38]:
		_practical(parent, "Access_%d" % x, Vector3(x, 3.7, 20), Color(1, 0.84, 0.62), 1.6, 5)
	for y in [3.2, 6.6]:
		_practical(parent, "Stairs_%d" % y, Vector3(0.97, y, 20), Color(1, 0.79, 0.54), 1.6, 6, true, 90)
	for z in [10, 33]:
		var probe := ReflectionProbe.new()
		probe.name = "HallReflection_%d" % z
		probe.position = Vector3(16, 3.8, z)
		probe.size = Vector3(16, 7.5, 21)
		probe.interior = true
		probe.box_projection = true
		probe.enable_shadows = true
		probe.max_distance = 24
		parent.add_child(probe)

func _signs() -> void:
	for label: Label3D in root.find_children("*", "Label3D", true, false):
		label.shaded = true
		label.outline_size = 1
		label.modulate = Color(0.83, 0.80, 0.69)
		# Offset the clinic stencil beyond the pipe risers. Dark ink on pale enamel.
		if label.name == "Sign_MEDICAL":
			label.position.z = label.get_parent().get_meta("footprint").get_center().y + 0.96
			label.modulate = Color(0.08,0.16,0.12)
		elif label.name == "Sign_FOOD___PROVISIONS":
			label.modulate = Color(0.12,0.10,0.07)
		if label.name == "Sign_SURFACE_ACCESS":
			label.position = Vector3(39.68, 3.3, 20)
			label.pixel_size = 0.006
		if label.get_parent().get_meta("kind", "") in ["reserved", "locked", "quarters"]:
			label.font_size = 22
			label.pixel_size = 0.006
			if label.get_parent().has_node("SealedDoor"):
				var door: MeshInstance3D = label.get_parent().get_node("SealedDoor")
				var x := door.position.x + (0.22 if door.position.x < 16 else -0.22)
				_detail(label.get_parent(), "NumberPlate", Vector3(x, label.position.y, door.position.z), Vector3(0.04, 0.38, 2.4), dark_steel)
				label.position.x = x + (0.025 if x < 16 else -0.025)
	var parent := _group(root, "PermanentWayfinding")
	_label(parent, "SECTOR 04 / CIVILIAN REFUGE", Vector3(16, 6.5, 0.18), 180)
	_label(parent, "KEEP ACCESS CLEAR", Vector3(32.5, 2.6, 17.18))
	# A plate fixed to the taped-off door, above the tape.
	var door: MeshInstance3D = root.get_node("ReservedRooms/TapedOff/SealedDoor")
	var out := 1.0 if door.position.x < 16 else -1.0
	var face := door.position.x + out * (door.mesh as BoxMesh).size.x * 0.5
	_detail(parent, "HoldPlate", Vector3(face + out * 0.01, 1.8, door.position.z), Vector3(0.02, 0.22, 1.2), dark_steel)
	_label(parent, "MAINTENANCE HOLD", Vector3(face + out * 0.025, 1.8, door.position.z), 90 * out)
	var hold: Label3D = parent.get_child(-1)
	hold.font_size = 22
	hold.pixel_size = 0.005
	hold.outline_size = 1
	hold.shaded = true
	hold.modulate = Color(0.83, 0.80, 0.69)

func _batch(parent: Node3D) -> void:
	var tools := {}
	_collect(parent, Transform3D.IDENTITY, tools)
	for child in parent.get_children():
		parent.remove_child(child)
		child.free()
	var combined := ArrayMesh.new()
	for mat: Material in tools:
		(tools[mat] as SurfaceTool).commit(combined)
		combined.surface_set_material(combined.get_surface_count() - 1, mat)
	var mesh := MeshInstance3D.new()
	mesh.name = "BatchedServices"
	mesh.mesh = combined
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.set_instance_shader_parameter("floor_y", 4.0 if _upper(parent) else 0.0)
	parent.add_child(mesh)

func _collect(node: Node3D, xf: Transform3D, tools: Dictionary) -> void:
	if node is MeshInstance3D:
		for i in node.mesh.get_surface_count():
			var mat: Material = node.get_surface_override_material(i)
			if mat == null:
				mat = node.mesh.surface_get_material(i)
			if not tools.has(mat):
				tools[mat] = SurfaceTool.new()
			_append(tools[mat], node.mesh, i, xf)
	for child in node.get_children():
		_collect(child, xf * child.transform, tools)

## Appends a surface to a merge, indexed first: SurfaceTool never draws the vertices of an
## unindexed surface that is appended to an indexed one.
func _append(tool: SurfaceTool, mesh: Mesh, surface: int, xf: Transform3D) -> void:
	var source := SurfaceTool.new()
	source.create_from(mesh, surface)
	source.index()
	tool.append_from(source.commit(), 0, xf)

func _wear() -> void:
	var parent := _group(root, "MaintenanceHistory")
	for x in [8.17, 23.83]:
		for z in [8.7, 16.1, 29.7, 38.8]:
			var patch := _detail(parent, "BrickRepair", Vector3(x, 0.5, z), Vector3(0.018, 0.85, 1.15), PbrLib.get_mat("pbr_brick_repair@aged"))
			patch.set_meta("cause", "former utility penetration infilled")
		for z in [14.8, 36.6]:
			var decal := Decal.new()
			decal.name = "PipeSeep"
			decal.texture_albedo = load("res://assets/textures/decals/drips_b.png")
			decal.position = Vector3(x, 2.9, z)
			decal.rotation_degrees.z = 90 if x < 16 else -90
			decal.size = Vector3(1.1, 0.15, 1.2)
			decal.modulate.a = 0.75
			decal.normal_fade = 0.35
			decal.upper_fade = 0.15
			decal.lower_fade = 0.15
			decal.cull_mask = 1044479
			decal.distance_fade_enabled = true
			decal.distance_fade_begin = 32
			parent.add_child(decal)

func _save_materials() -> void:
	DirAccess.make_dir_recursive_absolute(LIBRARY)
	var saved := {}
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mesh.mesh = mesh.mesh.duplicate()
		for i in mesh.mesh.get_surface_count():
			var mat: Material = mesh.material_override
			if mat == null:
				mat = mesh.get_surface_override_material(i)
			if mat == null:
				mat = mesh.mesh.surface_get_material(i)
			mesh.mesh.surface_set_material(i, mat)
			mesh.set_surface_override_material(i, null)
			mesh.material_override = null
			if mat != null and (mat.resource_path.is_empty() or "::" in mat.resource_path) and not saved.has(mat):
				var title := mat.resource_name.replace("@", "_")
				if title.is_empty():
					title = "fixture_%d" % saved.size()
				var path := LIBRARY + title + ".tres"
				# Kit props and world-mapped shell can share a name but not a projection.
				var copy := 2
				while ResourceLoader.has_cached(path):
					path = LIBRARY + "%s_%d.tres" % [title, copy]
					copy += 1
				assert(ResourceSaver.save(mat, path) == OK, "Cannot save " + path)
				mat.take_over_path(path)
				saved[mat] = path
