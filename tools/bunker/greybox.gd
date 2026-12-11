extends RefCounted
## Bunker-only specification. Existing Arch components supply every structural mesh/collider.

var errors: Array[String] = []
var room_count := 0
var root: Node3D
var markers: Node3D
var grey := _material(Color(0.48, 0.50, 0.51))
var floor_mat := _material(Color(0.32, 0.35, 0.36))
var steel := _material(Color(0.23, 0.28, 0.30))
var placeholder := _material(Color(0.53, 0.56, 0.55))
var reserved := _material(Color(0.43, 0.31, 0.30))
var quarters := _material(Color(0.35, 0.46, 0.44))
var accent := _material(Color(0.65, 0.56, 0.32))

## The garage south of the hall: interior rectangle (wall centrelines), reached through an archway in the
## hall's south wall. GARAGE_ARCH is (x of the arch, length of the wall that holds it); GARAGE_OPENING is
## (clear width, clear height) of the opening. The arch ring (masonry.gd) springs at GARAGE_SPRING.
const GARAGE := Rect2(10, 44, 12, 12)
const GARAGE_ARCH := Vector2(16, 4.6)
const GARAGE_OPENING := Vector2(4.2, 3.7)
const GARAGE_SPRING := 3.0
## Where stored vehicles stand: nose north, towards the archway. Two each side of a 4 m driving aisle.
const GARAGE_BAYS := [Vector2(12, 47.2), Vector2(20, 47.2), Vector2(12, 52.6), Vector2(20, 52.6)]

func build() -> Node3D:
	root = _group(null, "BunkerGreybox")
	root.set_meta("footprint", Rect2(0, 0, 32, 44))
	root.set_meta("floor_levels", PackedFloat32Array([0, 4]))
	markers = _group(root, "Markers")
	_shell()
	_floors()
	_rooms()
	_stairs()
	_balcony()
	_hall()
	_garage()
	_lighting()
	_marker("ArrivalAfterExtraction", Vector3(37, 0.05, 20))
	_marker("SurfaceExitInteraction", Vector3(38.6, 0, 20))
	_marker("ExpeditionSelectionInteraction", Vector3(34.5, 0, 17.8))
	return root

func _material(colour: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.95
	return mat

func _group(parent: Node, title: String) -> Node3D:
	var node := Node3D.new()
	node.name = title
	if parent != null:
		parent.add_child(node)
	return node

func _built(parent: Node3D, title: String, asm: ArchAssembly, mat: Material, level := -1) -> Node3D:
	for issue in asm.validate(false):
		if issue.severity == "error":
			errors.append(title + ": " + String(issue.msg))
	var node := ArchBuilder.build(asm, {"occluders": false, "detail_range": 0, "lights": false})
	node.name = title
	for child in node.get_children():
		if child is MeshInstance3D:
			for surface in child.mesh.get_surface_count():
				child.mesh.surface_set_material(surface, null)
			child.material_override = mat
		if child is StaticBody3D and mat == steel:
			child.set_meta("surface", "metal")
	parent.add_child(node)
	if level >= 0:
		node.set_meta("floor", level)
	return node

func _place(asm: ArchAssembly, id: String, params: Dictionary, pos: Vector3, yaw := 0.0, title := "") -> void:
	asm.place_at(ArchCatalog.make_part(id, params), pos, yaw, title)

func _wall(asm: ArchAssembly, a: Vector2, b: Vector2, y: float, height: float, opening := 0.0) -> void:
	var length := a.distance_to(b)
	if length > 12.0:
		if opening > 0:
			var half := (length - opening - 1.2) * 0.5 / length
			_wall(asm, a, a.lerp(b, half), y, height)
			_wall(asm, a.lerp(b, half), a.lerp(b, 1.0 - half), y, height, opening)
			_wall(asm, a.lerp(b, 1.0 - half), b, y, height)
		else:
			_wall(asm, a, a.lerp(b, 0.5), y, height)
			_wall(asm, a.lerp(b, 0.5), b, y, height)
		return
	var params := {"length": length, "height": height, "thickness": 0.3}
	if opening > 0:
		params["openings"] = [{"kind": "door", "x": "c", "width": opening, "height": 2.4, "frame": false}]
	_place(asm, "wall_concrete_variable", params, Vector3(a.x, y, a.y), rad_to_deg(atan2(a.y - b.y, b.x - a.x)))

func _slab(parent: Node3D, title: String, rect: Rect2, y: float, level: int) -> void:
	var asm := ArchAssembly.new()
	if y > 0:
		# Arch floors omit underside faces; the closed ceiling slab supplies both faces and collision.
		_place(asm, "ceiling_concrete", {"size": [rect.size.x, rect.size.y], "height": 3.75, "thickness": 0.25}, Vector3(rect.get_center().x, y - 4, rect.get_center().y))
	else:
		_place(asm, "floor_concrete", {"size": [rect.size.x, rect.size.y], "elevation": y, "thickness": 0.25, "pattern": "none", "finish": "clean"}, Vector3(rect.get_center().x, 0, rect.get_center().y))
	_built(parent, title, asm, steel if parent.name == "Stairs" else floor_mat, level)

func _box(parent: Node3D, title: String, pos: Vector3, size: Vector3, mat: Material, solid := true) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = title
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.material_override = mat
	mesh.position = pos
	parent.add_child(mesh)
	if solid:
		var body := StaticBody3D.new()
		body.name = "Collision"
		body.collision_layer = 1
		body.collision_mask = 0
		body.set_meta("surface", "concrete")
		var collision := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		collision.shape = box
		body.add_child(collision)
		mesh.add_child(body)
	return mesh

func _label(parent: Node3D, text: String, pos: Vector3, yaw := 0.0, colour := Color(0.88, 0.91, 0.90)) -> void:
	var label := Label3D.new()
	label.name = "Sign_" + text.replace(" ", "_").replace("\n", "_").replace("/", "_")
	label.text = text
	label.font_size = 32
	label.pixel_size = 0.008
	label.position = pos
	label.rotation_degrees.y = yaw
	label.modulate = colour
	label.outline_size = 6
	label.double_sided = false
	parent.add_child(label)

func _marker(title: String, pos: Vector3, data := {}) -> Marker3D:
	var marker := Marker3D.new()
	marker.name = title
	marker.position = pos
	for key in data:
		marker.set_meta(key, data[key])
	markers.add_child(marker)
	return marker

func _shell() -> void:
	var parent := _group(root, "Structure")
	for level in 2:
		var layout := ArchLayout.new()
		layout.thickness = 0.3
		layout.height = 4.0
		layout.base_y = level * 4.0
		var points: Array[Vector2] = []
		for x in [0, 8, 16, 24, 32]:
			points.append(Vector2(x, 0))
		for z in [8, 16, 24, 34, 44]:
			points.append(Vector2(32, z))
		for x in [24, 16, 8, 0]:
			# On the ground floor the hall's south wall opens into the garage: 16 is replaced by the two
			# ends of a short wall that holds the archway.
			if level == 0 and x == 16:
				points.append(Vector2(GARAGE_ARCH.x + GARAGE_ARCH.y * 0.5, 44))
				points.append(Vector2(GARAGE_ARCH.x - GARAGE_ARCH.y * 0.5, 44))
			else:
				points.append(Vector2(x, 44))
		for z in [34, 24, 16, 8]:
			points.append(Vector2(0, z))
		for i in points.size():
			layout.add_node(str(i), points[i].x, points[i].y)
		for i in points.size():
			var fill: Dictionary = {"comp": "wall_concrete_variable"}
			if points[i] == Vector2(32, 16):
				fill["openings"] = [{"kind": "door", "x": "c", "width": 6.0, "height": 3.75, "frame": false}]
			elif level == 0 and points[i] == Vector2(GARAGE_ARCH.x + GARAGE_ARCH.y * 0.5, 44):
				fill["openings"] = [{"kind": "door", "x": "c", "width": GARAGE_OPENING.x, "height": GARAGE_OPENING.y, "frame": false}]
			layout.add_edge(str(i), str((i + 1) % points.size()), [fill])
		var result := layout.build()
		for error in result.errors:
			errors.append("shell: " + String(error))
		_built(parent, "Perimeter_L%d" % level, layout.asm, grey, level)
	var corridor := ArchAssembly.new()
	_wall(corridor, Vector2(32, 17), Vector2(40, 17), 0, 3.75)
	_wall(corridor, Vector2(32, 23), Vector2(40, 23), 0, 3.75)
	_built(parent, "SurfaceCorridor", corridor, grey, 0)
	_box(parent, "SurfaceBlastDoor", Vector3(40, 1.875, 20), Vector3(0.3, 3.75, 6.3), steel)
	_label(parent, "SURFACE ACCESS", Vector3(39.8, 2.8, 20), -90)
	parent.get_node("SurfaceBlastDoor").set_meta("floor", 0)
	parent.get_node("Sign_SURFACE_ACCESS").set_meta("floor", 0)

func _floors() -> void:
	var parent := _group(root, "Floors")
	_slab(parent, "Ground", Rect2(0, 0, 32, 44), 0, 0)
	_slab(parent, "AccessGround", Rect2(32, 17, 8, 6), 0, 0)
	_slab(parent, "WestUpperNorth", Rect2(0, 0, 8, 16), 4, 1)
	_slab(parent, "WestUpperSouth", Rect2(0, 24, 8, 20), 4, 1)
	_slab(parent, "EastUpperNorth", Rect2(24, 0, 8, 16), 4, 1)
	_slab(parent, "EastUpperSouth", Rect2(24, 24, 8, 20), 4, 1)
	_slab(parent, "SurfaceCeiling", Rect2(24, 17, 16, 6), 4, 1)
	_slab(parent, "Roof", Rect2(0, 0, 32, 44), 8.25, 2)

func _room(parent: Node3D, id: String, title: String, rect: Rect2, level: int, kind: String, accessible: bool) -> Node3D:
	room_count += 1
	var node := _group(parent, id)
	node.set_meta("floor", level)
	node.set_meta("footprint", rect)
	node.set_meta("accessible", accessible)
	node.set_meta("kind", kind)
	var c := rect.get_center()
	_marker(id, Vector3(c.x, level * 4, c.y), {"footprint": rect, "floor": level, "kind": kind, "accessible": accessible})
	var west := rect.position.x < 8
	var front := 8.0 if west else 24.0
	if id in ["ArmsDealer", "Gunsmith", "Medical"]:
		front += -0.4 if west else 0.4
	var asm := ArchAssembly.new()
	var doorway := 2.4 if kind == "shop" else 1.4
	if kind == "quarters" and id != "PlayerRoomLevel1":
		doorway = 0.0
	_wall(asm, Vector2(front, rect.position.y), Vector2(front, rect.end.y), level * 4, 4.0 if level == 1 else 3.75, doorway)
	_built(node, "Frontage", asm, grey)
	if not accessible:
		_box(node, "SealedDoor", Vector3(front, level * 4 + 1.2, c.y), Vector3(0.3, 2.4, 1.4), reserved)
	var sign_x := front + (0.18 if west else -0.18)
	_label(node, title, Vector3(sign_x, level * 4 + 2.95, c.y), 90 if west else -90)
	return node

func _dividers(parent: Node3D, title: String, x: float, zs: Array, y: float, expansion := false) -> void:
	var asm := ArchAssembly.new()
	for z in zs:
		_wall(asm, Vector2(x, z), Vector2(x + 8, z), y, 4.0 if y > 0 else 3.75, 1.8 if expansion else 0.0)
	_built(parent, title, asm, grey, 1 if y > 0 else 0)

func _rooms() -> void:
	var shops := _group(root, "Shops")
	var reserved_parent := _group(root, "ReservedRooms")
	var definitions := [
		["Materials", "MATERIALS", Rect2(0, 0, 8, 4)],
		["ArmsDealer", "ARMS DEALER", Rect2(0, 8, 8, 8)],
		["RandomGoods", "RANDOM GOODS", Rect2(0, 24, 8, 5)],
		["FoodWest", "FOOD / SUPPLIES", Rect2(0, 29, 8, 5)],
		["Gunsmith", "GUNSMITH", Rect2(0, 34, 8, 10)],
		["FoodEast", "FOOD / PROVISIONS", Rect2(24, 0, 8, 8)],
		["ApparelArmor", "APPAREL / ARMOR", Rect2(24, 8, 8, 8)],
		["Medical", "MEDICAL", Rect2(24, 24, 8, 20)]]
	for i in definitions.size():
		var d: Array = definitions[i]
		var rect: Rect2 = d[2]
		var node := _room(shops, d[0], d[1], rect, 0, "shop", true)
		_shop_placeholders(node, rect, i)
	_room(reserved_parent, "TapedOff", "TAPED OFF / NO ACCESS", Rect2(0, 4, 8, 4), 0, "reserved", false)
	_dividers(shops, "WestDividers", 0, [4, 8, 16, 24, 29, 34], 0)
	_dividers(shops, "EastDividers", 24, [8, 16, 24], 0)
	# The entrance narrows inside its existing 8 m bay; no new rooms occupy its margins.
	var entry := ArchAssembly.new()
	_wall(entry, Vector2(24, 16), Vector2(24, 24), 0, 3.75, 6)
	_built(shops, "EntrancePortal", entry, grey, 0)
	var n := 0
	for side in [0, 24]:
		var bays := [[0, 4, "reserved"], [4, 8, "reserved"], [8, 12, "locked"], [12, 16, "reserved"]] if side == 0 else [[0, 4, "reserved"], [4, 8, "reserved"], [8, 12, "reserved"], [12, 16, "locked"], [24, 29, "reserved"], [29, 34, "locked"], [34, 39, "reserved"], [39, 44, "locked"]]
		for bay in bays:
			n += 1
			var kind: String = bay[2]
			_room(reserved_parent, "Upper_%s_%02d" % [kind, n], "%s %02d" % [kind.to_upper(), n], Rect2(side, bay[0], 8, bay[1] - bay[0]), 1, kind, false)
	_dividers(reserved_parent, "WestUpperDividers", 0, [4, 8, 12, 16], 4)
	_dividers(reserved_parent, "EastUpperDividers", 24, [4, 8, 12, 16, 24, 29, 34, 39], 4)
	var personal := _group(root, "PersonalQuarters")
	personal.set_meta("floor", 1)
	for level in range(1, 5):
		var z := 24.0 + (level - 1) * 5.0
		var node := _room(personal, "PlayerRoomLevel%d" % level, "QUARTERS / LEVEL %d" % level, Rect2(0, z, 8, 5), 1, "quarters", true)
		_marker("ConstructionZoneLevel%d" % level, Vector3(4, 4, z + 2.5), {"footprint": Rect2(0.3, z + 0.15, 7.55, 4.7), "floor": 1})
		if level > 1:
			_marker("ExpansionBoundaryLevel%d" % level, Vector3(4, 4, z), {"opening_width": 1.8, "floor": 1})
	_dividers(personal, "QuartersNorthWall", 0, [24], 4)
	_dividers(personal, "FutureExpansionWalls", 0, [29, 34, 39], 4, true)
	_marker("StartingPlayerRoom", Vector3(4, 4, 26.5))

func _shop_placeholders(node: Node3D, rect: Rect2, index: int) -> void:
	var c := rect.get_center()
	var west := c.x < 16
	var staff_x := 4.1 if west else 27.9
	var counter_x := 5.4 if west else 26.6
	var approach_x := 6.9 if west else 25.1
	var length := minf(rect.size.y - 3.0, [3.0, 4.8, 2.6, 2.4, 5.2, 3.4, 4.2, 5.0][index])
	_box(node, "Counter", Vector3(counter_x, 0.5, c.y), Vector3(0.75, 1, length), placeholder)
	_box(node, "StorageEquipment", Vector3(rect.position.x + (1.0 if west else 7.0), 0.8, c.y), Vector3(1.2, 1.6, maxf(1.0, length - 0.5)), floor_mat)
	var display_z := rect.position.y + 0.7
	_box(node, "MerchandiseDisplay", Vector3(2.7 if west else 29.3, 0.55, display_z), Vector3(2.2, 1.1, 0.7), placeholder)
	if index in [1, 4]:
		_box(node, "WorkBench", Vector3(c.x, 0.45, rect.end.y - 1.1), Vector3(3.6, 0.9, 0.8), steel)
	if index == 6:
		_box(node, "ArmorDisplayFootprint", Vector3(28.8, 0.6, rect.end.y - 1.3), Vector3(2.2, 1.2, 1.2), placeholder)
	if index == 7:
		_box(node, "TreatmentEquipmentFootprint", Vector3(28.5, 0.4, 40), Vector3(2.5, 0.8, 4), placeholder)
		_box(node, "FutureTreatmentApproach", Vector3(25.6, 0.008, 40), Vector3(1.6, 0.016, 4), accent, false)
	_marker(String(node.name) + "_Shopkeeper", Vector3(staff_x, 0, c.y))
	_marker(String(node.name) + "_Interaction", Vector3(approach_x, 0, c.y))
	_box(node, "InteractionFootprint", Vector3(approach_x, 0.008, c.y), Vector3(1.2, 0.016, 1.2), accent, false)

func _rail(asm: ArchAssembly, a: Vector2, b: Vector2, y: float, rise := 0.0) -> void:
	var length := a.distance_to(b)
	var n := ceili(length / 7.5)
	for i in n:
		var start := a.lerp(b, float(i) / n)
		_place(asm, "railing_standard", {"length": length / n, "height": 1.2, "rise": rise / n, "spacing": 1.2}, Vector3(start.x, y + rise * i / n, start.y), rad_to_deg(atan2(a.y - b.y, b.x - a.x)))

func _stairs() -> void:
	var parent := _group(root, "Stairs")
	var asm := ArchAssembly.new()
	_place(asm, "stair_metal", {"rise": 2.0, "tread": 0.3, "width": 3.0}, Vector3(7.2, 0, 18.3), 180, "LowerFlight")
	_place(asm, "stair_metal", {"rise": 2.0, "tread": 0.3, "width": 3.0}, Vector3(3.9, 2, 21.7), 0, "UpperFlight")
	_built(parent, "Flights", asm, steel)
	_slab(parent, "ReturnLanding", Rect2(0.8, 16.8, 3.1, 6.4), 2, 0)
	_slab(parent, "UpperApron", Rect2(7.2, 20.2, 0.8, 3), 4, 1)
	var rails := ArchAssembly.new()
	_rail(rails, Vector2(7.2, 16.8), Vector2(3.9, 16.8), 0, 2)
	_rail(rails, Vector2(3.9, 19.8), Vector2(7.2, 19.8), 2, -2)
	_rail(rails, Vector2(7.2, 20.2), Vector2(3.9, 20.2), 4, -2)
	_rail(rails, Vector2(3.9, 23.2), Vector2(7.2, 23.2), 2, 2)
	_rail(rails, Vector2(3.9, 16.8), Vector2(0.8, 16.8), 2)
	_rail(rails, Vector2(0.8, 16.8), Vector2(0.8, 23.2), 2)
	_rail(rails, Vector2(0.8, 23.2), Vector2(3.9, 23.2), 2)
	_rail(rails, Vector2(3.9, 20.2), Vector2(3.9, 19.8), 2)
	_rail(rails, Vector2(8, 20.2), Vector2(7.2, 20.2), 4)
	_rail(rails, Vector2(7.2, 23.2), Vector2(8, 23.2), 4)
	# No upper slab over the lower flight: the full stair bay remains an open stairwell.
	_rail(rails, Vector2(8, 16), Vector2(8, 20.2), 4)
	_rail(rails, Vector2(8, 23.2), Vector2(8, 24), 4)
	_built(parent, "StairGuardrails", rails, steel)
	_label(parent, "QUARTERS / BALCONY", Vector3(2.4, 3.4, 16.18))
	_label(parent, "TRADING HALL / DOWN", Vector3(4.2, 6.7, 23.8), 180)
	_label(parent, "UP / QUARTERS", Vector3(7.7, 2.7, 18.3), 90)
	_marker("StairBottom", Vector3(7.6, 0, 18.3))
	_marker("StairLanding", Vector3(2.3, 2, 20))
	_marker("StairTop", Vector3(7.6, 4, 21.7))

func _balcony() -> void:
	var parent := _group(root, "Balcony")
	parent.set_meta("floor", 1)
	_slab(parent, "WestWalk", Rect2(8, 0, 3, 44), 4, 1)
	_slab(parent, "EastWalk", Rect2(21, 0, 3, 44), 4, 1)
	_slab(parent, "NorthCrossing", Rect2(11, 0, 10, 3), 4, 1)
	_slab(parent, "SouthCrossing", Rect2(11, 41, 10, 3), 4, 1)
	var rails := ArchAssembly.new()
	_rail(rails, Vector2(11, 41), Vector2(11, 3), 4)
	_rail(rails, Vector2(21, 3), Vector2(21, 41), 4)
	_rail(rails, Vector2(11, 3), Vector2(21, 3), 4)
	_rail(rails, Vector2(21, 41), Vector2(11, 41), 4)
	_rail(rails, Vector2(24, 24), Vector2(24, 16), 4)
	_built(parent, "ContinuousGuardrails", rails, steel, 1)

func _hall() -> void:
	var parent := _group(root, "TradingHall")
	var asm := ArchAssembly.new()
	for x in [11.0, 21.0]:
		for z in [4, 12, 16, 24, 28, 36, 40]:
			_place(asm, "column_concrete", {"size": 0.6, "height": 8.0}, Vector3(x, 0, z), 0, "HallColumn")
	_built(parent, "Columns", asm, grey)
	asm = ArchAssembly.new()
	for z in [4, 12, 28, 36, 40]:
		_place(asm, "beam_structural", {"length": 10.0, "width": 0.6, "depth": 0.5, "section": "box"}, Vector3(11, 7.5, z))
	_built(parent, "RoofBeams", asm, grey, 2)
	asm = ArchAssembly.new()
	for x in [11.0, 21.0]:
		for z in [4, 12, 20, 28, 36]:
			_place(asm, "beam_structural", {"length": 8.0 if z < 36 else 4.0, "width": 0.5, "depth": 0.4, "section": "box"}, Vector3(x, 3.35, z), -90)
	_built(parent, "BalconyBearers", asm, grey, 1)
	for z in [3, 41]:
		_box(parent, "UtilityVolume_%d" % z, Vector3(16, 7.3, z), Vector3(8, 0.5, 0.6), steel).set_meta("floor", 2)
	_label(parent, "TRADING HALL", Vector3(16, 5.7, 0.2), 180)
	_label(parent, "SURFACE / ARRIVAL", Vector3(23.8, 3.05, 20), -90)
	_marker("TradingHall", Vector3(16, 0, 20), {"footprint": Rect2(8, 0, 16, 44), "kind": "hall", "floor": 0, "accessible": true})

## The garage: three walls (the fourth is the hall's south wall), floor, ceiling, a roller door and
## a dispatch desk, with markers for the bays, the desk and the way in.
func _garage() -> void:
	var parent := _group(root, "Garage")
	parent.set_meta("floor", 0)
	var asm := ArchAssembly.new()
	var r := GARAGE
	_wall(asm, Vector2(r.position.x, r.position.y), Vector2(r.position.x, r.end.y), 0, 3.75)
	_wall(asm, Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y), 0, 3.75)
	_wall(asm, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), 0, 3.75)
	_built(parent, "Walls", asm, grey, 0)
	var slab := Rect2(r.position.x - 0.15, r.position.y, r.size.x + 0.3, r.size.y + 0.15)
	_slab(parent, "GarageFloor", slab, 0, 0)
	_slab(parent, "GarageCeiling", slab, 4, 0)
	var cx := r.get_center().x
	_box(parent, "RollerDoor", Vector3(cx, 1.7, r.end.y - 0.2), Vector3(4.4, 3.4, 0.06), steel, false)
	_box(parent, "DispatchDesk", Vector3(cx, 0.5, r.end.y - 0.7), Vector3(3.0, 1.0, 0.7), steel)
	_label(parent, "GARAGE", Vector3(cx + 3.2, 2.6, r.position.y - 0.18), 180)
	for i in GARAGE_BAYS.size():
		var bay: Vector2 = GARAGE_BAYS[i]
		_marker("GarageBay%d" % (i + 1), Vector3(bay.x, 0, bay.y), {"size": Vector3(1.9, 1.6, 4.5)})
		# A painted outline, not a slab: two long and two short lines.
		for edge: Vector2 in [Vector2(-1.2, 0), Vector2(1.2, 0), Vector2(0, -2.5), Vector2(0, 2.5)]:
			var long := edge.x == 0.0
			_box(parent, "BayLine%d" % (i + 1), Vector3(bay.x + edge.x, 0.008, bay.y + edge.y), Vector3(2.4 if long else 0.08, 0.016, 0.08 if long else 5.0), accent, false)
	_marker("GarageDesk", Vector3(cx, 0, r.end.y - 2.0))
	_marker("GarageEntry", Vector3(cx, 0, r.position.y + 1.5))
	_marker("Garage", Vector3(cx, 0, r.get_center().y), {"footprint": r, "kind": "garage", "floor": 0, "accessible": true})

func _lighting() -> void:
	var parent := _group(root, "Lighting")
	var world := WorldEnvironment.new()
	world.name = "GreyboxEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.09, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.85, 0.9)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	parent.add_child(world)
	for z in [5, 13, 22, 31, 39]:
		_lamp(parent, Vector3(16, 7.6, z), 13, 2.0)
	for x in [4, 28]:
		for z in [2, 6, 12, 26.5, 31.5, 36.5, 41.5]:
			for y in [3.5, 7.5]:
				_lamp(parent, Vector3(x, y, z), 6.5, 1.0)
	_lamp(parent, Vector3(35, 3.5, 20), 9, 1.4)
	_lamp(parent, Vector3(4, 7.3, 20), 9, 1.2)

func _lamp(parent: Node3D, pos: Vector3, distance: float, energy: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.name = "WorkLight_%d_%d_%d" % [pos.x, pos.y, pos.z]
	lamp.position = pos
	lamp.omni_range = distance
	lamp.light_energy = energy
	lamp.shadow_enabled = false
	parent.add_child(lamp)
	_box(parent, String(lamp.name) + "_Volume", pos + Vector3(0, 0.12, 0), Vector3(0.8, 0.1, 0.3), placeholder, false)
