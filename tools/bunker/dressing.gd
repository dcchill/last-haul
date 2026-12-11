extends "res://tools/bunker/art.gd"
## Props and clutter on the finished architecture. A military bunker taken over as a
## refuge: army stores stacked where they were left, traders working out of the old
## bays, one survivor's room made liveable. Dressing keeps clear of the walking lines in
## walk_route.gd and of the shopkeeper and expedition interactions.
##
## Yaw: a prop's front is +Z at 0; E faces +X, W faces -X, N faces -Z.

const E := 90.0
const W := -90.0
const N := 180.0
const S := 0.0
## Not the flat "paper" material: its shader draws over anything just in front of it.
const SHEET := "pbr_drywall_cream@aged"

var group: Node3D # the dressing group being filled
var at_y := 0.0
var hall_solid := false

func dress(bunker: Node3D) -> void:
	root = bunker
	_open("HallDressing", 0)
	_hall_islands()
	_hall_walls()
	_hall_pipework()
	_close()
	_open("BalconyDressing", 4)
	_balcony_clutter()
	_close()
	_open("SurfaceDressing", 0)
	_surface_checkpoint()
	_close()
	_open("StairDressing", 0)
	_under_stairs()
	_close()
	_open("GarageDressing", 0)
	_garage_props()
	_close()
	_shops()
	# The player room is left empty on purpose: a blank slate for bunker construction.
	_lanterns()
	_save_materials()

# ------------------------------------------------------------------- helpers

func _open(title: String, y: float, parent: Node3D = null) -> void:
	group = _group(parent if parent != null else root, title)
	group.set_meta("floor", 1 if y > 3.0 else 0)
	at_y = y
	hall_solid = true # separate props: every one collides

## A kit prop (data/kit.json), `lift` above the area's floor.
func _k(key: String, x: float, z: float, yaw := 0.0, lift := 0.0, solid := true) -> void:
	var node := KitLib.instance(key, {"solid": solid or hall_solid, "lights": false, "wear": "aged"})
	node.position = Vector3(x, at_y + lift, z)
	node.rotation_degrees.y = yaw
	group.add_child(node)
	_ensure_body(node)

## A code-built prop (Props / data/props.json), rematerialed onto the PBR library.
func _p(kind: String, x: float, z: float, yaw := 0.0, lift := 0.0, solid := true) -> Node3D:
	var def: Dictionary = PropRegistry.def(kind)
	var built := PropRegistry.variant_kind(def, 0) if not def.is_empty() else kind
	var node := Props.place(group, built, Vector3(x, at_y + lift, z), yaw, solid or hall_solid)
	PbrRemat.apply(node, "aged")
	_ensure_body(node)
	return node

## In the hall every prop owns a collider; one with none gets a box around its mesh.
func _ensure_body(node: Node3D) -> void:
	if not hall_solid or not node.find_children("*", "StaticBody3D", true, false).is_empty():
		return
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var part := (mi.transform * mi.get_aabb()) if mi.get_parent() == node else mi.get_aabb()
		box = part if first else box.merge(part)
		first = false
	if first:
		return
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta("surface", "metal")
	body.set_meta("pen_resist", 25.0)
	body.set_meta("thickness", 0.1)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = box.size
	shape.shape = bs
	shape.position = box.get_center()
	body.add_child(shape)
	node.add_child(body)

func _mat(key: String) -> Material:
	return PbrLib.get_mat(key) if PbrLib.is_key(key) else Mats.still(key)

## A plain box with no collision: cloth, paper, cables, planks.
func _b(key: String, x: float, y: float, z: float, size: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var mesh := _box(group, "Detail", Vector3(x, at_y + y, z), size, _mat(key), false)
	mesh.rotation_degrees = turn
	return mesh

## A round pipe or cable from a to b (y above the area's floor).
func _pipe(a: Vector3, b: Vector3, radius: float, key := "pbr_steel_dark@aged") -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = a.distance_to(b)
	shape.radial_segments = 8
	shape.rings = 0
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = _mat(key)
	var up := (b - a).normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
	mesh.transform = Transform3D(Basis(side, up, side.cross(up)), (a + b) * 0.5 + Vector3(0, at_y, 0))
	group.add_child(mesh)

## Merges the group into one mesh per material and one body per surface type.
func _close() -> void:
	# Props stay separate nodes so they can be moved or removed in the scene editor.
	for mesh: MeshInstance3D in group.find_children("*", "MeshInstance3D", true, false):
		mesh.set_instance_shader_parameter("floor_y", at_y)
		# Only the hall's spots cast shadows; elsewhere the extra passes buy nothing.
		if group.name != "HallDressing":
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if group.name == "Clutter": # shop stock is not read from across the bunker
			mesh.visibility_range_end = 30.0
			mesh.visibility_range_end_margin = 4.0
	return
	var tools := {}
	var bodies := {}
	_gather(group, Transform3D.IDENTITY, tools, bodies)
	for child in group.get_children():
		group.remove_child(child)
		child.free()
	var combined := ArrayMesh.new()
	for mat: Material in tools:
		(tools[mat] as SurfaceTool).commit(combined)
		combined.surface_set_material(combined.get_surface_count() - 1, mat)
	var mesh := MeshInstance3D.new()
	mesh.name = "Merged"
	mesh.mesh = combined
	mesh.set_instance_shader_parameter("floor_y", at_y)
	# Only the hall's spots cast shadows; elsewhere the extra passes buy nothing.
	if group.name != "HallDressing":
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if group.name == "Clutter": # shop stock is not read from across the bunker
		mesh.visibility_range_end = 30.0
		mesh.visibility_range_end_margin = 4.0
	group.add_child(mesh)
	for body: StaticBody3D in bodies.values():
		group.add_child(body)

func _gather(node: Node, xf: Transform3D, tools: Dictionary, bodies: Dictionary) -> void:
	if node is MeshInstance3D:
		for i in node.mesh.get_surface_count():
			var mat: Material = node.material_override
			if mat == null:
				mat = node.get_surface_override_material(i)
			if mat == null:
				var own: Material = node.mesh.surface_get_material(i)
				var key: String = node.mesh.surface_get_name(i) if node.mesh is ArrayMesh else ""
				mat = Mats.still(key) if Mats.DEFS.has(key) or Mats.EMISSIVE.has(key) else own
			if mat.resource_name.is_empty() and node.mesh is ArrayMesh and mat.resource_path.is_empty():
				mat.resource_name = "mat_" + node.mesh.surface_get_name(i)
			if not tools.has(mat):
				tools[mat] = SurfaceTool.new()
			_append(tools[mat], node.mesh, i, xf)
	elif node is StaticBody3D:
		var surface: String = node.get_meta("surface", "concrete")
		if not bodies.has(surface):
			var body := StaticBody3D.new()
			body.name = "Solid_" + surface
			body.collision_layer = 1
			body.collision_mask = 0
			body.set_meta("surface", surface)
			body.set_meta("pen_resist", node.get_meta("pen_resist", 25.0))
			body.set_meta("thickness", 0.1)
			bodies[surface] = body
		for shape: CollisionShape3D in node.get_children():
			var copy := CollisionShape3D.new()
			copy.shape = shape.shape
			copy.transform = xf * shape.transform
			(bodies[surface] as StaticBody3D).add_child(copy)
		return
	for child in node.get_children():
		_gather(child, xf * (child as Node3D).transform if child is Node3D else xf, tools, bodies)

# ------------------------------------------------------------- reusable sets

## Army crates stacked two or three high, the top one skewed.
func _crates(x: float, z: float, yaw := 0.0, tall := true) -> void:
	var along := Vector3(cos(deg_to_rad(yaw)), 0, -sin(deg_to_rad(yaw)))
	_p("crate_mil", x, z, yaw)
	_p("crate_mil", x + along.x * 1.18, z + along.z * 1.18, yaw + 4)
	if tall:
		_p("crate_mil", x + along.x * 0.5, z + along.z * 0.5, yaw - 7, 0.55)

## A table with stools' worth of mess: where people stop and eat.
func _mess_table(x: float, z: float, yaw: float) -> void:
	_k("camp_table", x, z, yaw)
	_k("camp_lantern", x - 0.3, z + 0.05, yaw, 0.7, false)
	_k("coffee_maker", x + 0.35, z - 0.1, yaw + 20, 0.7, false)
	_b(SHEET, x + 0.05, 0.704, z + 0.12, Vector3(0.28, 0.004, 0.2), Vector3(0, 23, 0))

## A market stall: four posts, a sagging cloth roof and a plank counter of goods.
func _stall(x: float, z: float, yaw: float) -> void:
	# Built inside its own node, pivoting at the stall centre, so it moves as one.
	var parent := group
	var holder := Node3D.new()
	holder.name = "Stall_%d" % int(x)
	parent.add_child(holder)
	group = holder
	_stall_parts(x, z, yaw)
	group = parent
	holder.position = Vector3(x, 0, z)
	for child in holder.get_children():
		child.position -= Vector3(x, 0, z)

func _stall_parts(x: float, z: float, yaw: float) -> void:
	var cloth := "pbr_fabric_olive@dirty" if yaw == 0.0 else "pbr_fabric_tan@dirty"
	var side := -1.0 if yaw == 0.0 else 1.0
	for dx: float in [-1.2, 1.2]:
		for dz: float in [-0.8, 0.8]:
			_pipe(Vector3(x + dx, 0, z + dz), Vector3(x + dx, 2.3 if dx * side > 0 else 2.05, z + dz), 0.03, "pbr_wood_dark@aged")
	_b(cloth, x, 2.2, z, Vector3(2.65, 0.035, 1.85), Vector3(0, 0, side * 6.0))
	_b(cloth, x - side * 1.3, 1.93, z, Vector3(0.025, 0.22, 1.85))
	_k("camp_table", x - side * 0.7, z, 90)
	_p("food_box", x - side * 0.7, z - 0.3, 80, 0.7, false)
	_p("tool_box", x - side * 0.7, z + 0.25, 100, 0.7, false)
	_p("crate_mil", x + side * 0.65, z - 0.2, 90)
	_p("duffel_bag", x + side * 0.65, z - 0.2, 70, 0.55, false)
	var collider := StaticBody3D.new()
	collider.name = "Posts"
	collider.collision_layer = 1
	collider.collision_mask = 0
	collider.set_meta("surface", "wood")
	for dx: float in [-1.2, 1.2]:
		for dz: float in [-0.8, 0.8]:
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(0.08, 2.0, 0.08)
			shape.shape = box
			shape.position = Vector3(x + dx, 1.0, z + dz)
			collider.add_child(shape)
	group.add_child(collider)

## A plank on brackets with a row of small stock. `n` points out of the wall.
func _wall_shelf(at: Vector3, n: Vector3, length: float, stock: Array) -> void:
	var along := Vector3.UP.cross(n).normalized()
	var yaw := rad_to_deg(atan2(n.x, n.z))
	var c := at + n * 0.15
	_b("pbr_planks_bare@aged", c.x, c.y, c.z, Vector3(length, 0.035, 0.28), Vector3(0, yaw, 0))
	for end: float in [-0.4, 0.4]:
		var foot := at + along * length * end + n * 0.012
		_b("pbr_steel_dark@aged", foot.x, foot.y - 0.14, foot.z, Vector3(0.04, 0.26, 0.02), Vector3(0, yaw, 0))
	var count := int(length / 0.55)
	for i in count:
		var p := c + along * ((i - (count - 1) * 0.5) * 0.55)
		var item: String = stock[i % stock.size()]
		if KitLib.has(item):
			_k(item, p.x, p.z, yaw + (i % 3 - 1) * 9.0, p.y + 0.018, false)
		else:
			_p(item, p.x, p.z, yaw + (i % 3 - 1) * 9.0, p.y + 0.018, false)

## Pinned sheets on a wall. `n` points out of the wall.
func _posters(at: Vector3, n: Vector3, count: int, board := true) -> void:
	var along := Vector3.UP.cross(n).normalized()
	var yaw := rad_to_deg(atan2(n.x, n.z))
	var turn := Vector3(0, yaw, 0)
	if board:
		var c := at + n * 0.015
		_b("pbr_planks_dark@aged", c.x, c.y, c.z, Vector3(count * 0.34 + 0.16, 0.66, 0.025), turn)
	for i in count:
		var p := at + along * ((i - (count - 1) * 0.5) * 0.34) + n * (0.032 + 0.003 * (i % 2))
		var lift: float = [0.06, -0.08, 0.02, -0.03][i % 4]
		var tilt: float = [-4.0, 3.0, 6.0, -2.0][i % 4]
		_b(SHEET, p.x, p.y + lift, p.z, Vector3(0.24, 0.32, 0.003), Vector3(0, yaw, tilt))
		# A headline and a few lines of print, 8 mm proud so they never fight the sheet.
		var ink := "pbr_metal_painted_red@aged" if i % 3 == 0 else "pbr_rubber_black"
		var up := Vector3.UP.rotated(n, deg_to_rad(tilt))
		var print_at := p + Vector3(0, lift, 0) + n * 0.008
		for row: Array in [[0.095, 0.18, 0.045], [0.02, 0.17, 0.012], [-0.025, 0.19, 0.012], [-0.07, 0.13, 0.012]]:
			var line := print_at + up * float(row[0])
			_b(ink, line.x, line.y, line.z, Vector3(row[1], row[2], 0.004), Vector3(0, yaw, tilt))

## A long gun resting flat against a rack: stock, receiver, barrel and magazine.
func _rifle(at: Vector3, n: Vector3) -> void:
	var along := Vector3.UP.cross(n).normalized()
	var yaw := rad_to_deg(atan2(n.x, n.z))
	for part: Array in [["pbr_wood_dark@aged", -0.34, -0.02, 0.26, 0.11], ["pbr_steel_dark@aged", -0.08, 0.0, 0.3, 0.085],
			["pbr_steel_dark@aged", 0.28, 0.012, 0.44, 0.028], ["pbr_wood_dark@aged", 0.14, -0.01, 0.18, 0.05],
			["pbr_rubber_black", -0.03, -0.1, 0.06, 0.14]]:
		var c := at + along * float(part[1]) + Vector3(0, part[2], 0)
		_b(part[0], c.x, c.y, c.z, Vector3(part[3], part[4], 0.04), Vector3(0, yaw, 0))

## A plank rack of rifles on a wall.
func _gun_wall(at: Vector3, n: Vector3, columns: int) -> void:
	var yaw := rad_to_deg(atan2(n.x, n.z))
	var along := Vector3.UP.cross(n).normalized()
	var back := at + n * 0.018
	_b("pbr_planks_dark@aged", back.x, back.y, back.z, Vector3(columns * 1.1 + 0.1, 1.05, 0.03), Vector3(0, yaw, 0))
	for column in columns:
		for row in 3:
			_rifle(at + along * ((column - (columns - 1) * 0.5) * 1.1) + Vector3(0, 0.32 - row * 0.32, 0) + n * 0.062, n)

## The refuge's banner: a pale open triangle over a red band, hung from a rod.
func _banner(at: Vector3, n: Vector3, width: float, height: float) -> void:
	var along := Vector3.UP.cross(n).normalized()
	var yaw := rad_to_deg(atan2(n.x, n.z))
	var c := at + n * 0.03
	_b("pbr_fabric_grey@dirty", c.x, c.y, c.z, Vector3(width, height, 0.012), Vector3(0, yaw, 0))
	var band := c + n * 0.01
	_b("pbr_fabric_red@dirty", band.x, band.y - height * 0.3, band.z, Vector3(width + 0.006, height * 0.13, 0.006), Vector3(0, yaw, 0))
	var mark := c + n * 0.016
	var leg := height * 0.5
	for side: float in [-1.0, 1.0]:
		var p := mark + along * side * leg * 0.22
		_b(SHEET, p.x, p.y + height * 0.12, p.z, Vector3(height * 0.09, leg, 0.004), Vector3(0, yaw, side * 25.0))
	_b(SHEET, mark.x + n.x * 0.004, mark.y + height * 0.05, mark.z + n.z * 0.004, Vector3(leg * 0.34, height * 0.07, 0.004), Vector3(0, yaw, 0))
	var rod := at + n * 0.045 + Vector3(0, height * 0.5, 0)
	_pipe(rod - along * (width * 0.54), rod + along * (width * 0.54), 0.018)

## Grime and wet marks on the floor.
func _stain(texture: String, pos: Vector3, size: float, yaw: float, alpha := 0.75) -> void:
	var decal := Decal.new()
	decal.name = "Stain"
	decal.texture_albedo = load("res://assets/textures/decals/%s.png" % texture)
	decal.position = pos
	decal.rotation_degrees.y = yaw
	decal.size = Vector3(size * 0.8, 0.3, size * 0.8)
	decal.modulate.a = minf(alpha, 0.7)
	decal.normal_fade = 0.35
	decal.upper_fade = 0.15
	decal.lower_fade = 0.15
	decal.cull_mask = 1044479
	decal.distance_fade_enabled = true
	decal.distance_fade_begin = 32
	root.get_node("MaintenanceHistory").add_child(decal)

## Hall-side face of the shop frontage at z; Arms, Gunsmith and Medical sit 0.4 m back.
func _front(west: bool, z: float) -> float:
	if west:
		return 7.76 if (z > 8.0 and z < 16.0) or z > 34.0 else 8.16
	return 24.24 if z > 24.0 else 23.84

# ---------------------------------------------------------------------- hall

## Islands either side of the central walkway, between the crossing lines.
func _hall_islands() -> void:
	# North: a delivery that was never put away.
	_p("pallet_stack", 13.0, 9.0, 4)
	_crates(13.2, 10.6, 3)
	_k("spill_pallet", 18.9, 9.4, 8)
	_p("fuel_drum", 18.6, 9.1, 20, 0.31)
	_p("fuel_drum", 19.2, 9.7, 75, 0.31)
	_p("propane_cylinder", 19.9, 8.7, 0)
	_k("cargo_net_bundle", 18.4, 11.2, 30)
	# Traders' overflow: two awning stalls and stores at the column feet.
	_stall(13.2, 4.1, 0.0)
	_stall(18.8, 4.1, 180.0)
	for spot: Array in [[11.65, 12.0], [20.35, 28.0], [11.65, 36.0]]:
		_p("crate_mil", spot[0], spot[1], 90)
		_p("crate_mil", spot[0], spot[1] + 0.05, 83, 0.55)
	_k("tire_stack", 20.4, 12.0, 0)
	_p("fuel_drum", 11.65, 28.0, 0)
	# Middle: where people sit and eat.
	_mess_table(13.2, 22.6, 90)
	_k("folded_camp_chair", 12.5, 22.2, E)
	_k("folded_camp_chair", 13.95, 23.1, W + 12)
	_p("wooden_crate", 14.3, 24.1, 14)
	_p("improvised_heater", 14.2, 21.2, -20)
	_mess_table(18.9, 22.2, 82)
	_p("dining_chair", 18.2, 22.0, E + 8)
	_p("dining_chair", 19.6, 22.7, W - 15)
	_p("notice_board", 18.8, 17.6, W)
	# South: power and repairs. West of x 12 + (z - 24) * 0.43 stays open: the way
	# from the south bays to the stairs.
	_p("industrial_generator", 12.7, 32.9, 0)
	_k("spill_kit", 11.8, 30.4, 30)
	_p("fuel_drum", 11.9, 29.2, 0)
	_p("cable_spool", 19.0, 29.4, 15)
	_k("work_light_tripod", 19.9, 30.4, W - 30)
	_p("tool_trolley", 18.2, 29.0, 70)
	_p("forklift_pallet", 13.1, 35.9, -6)
	_p("wooden_crate", 13.1, 35.9, 12, 0.15)
	_crates(18.5, 36.2, -12, false)
	_k("engine_hoist", 19.4, 39.4, 200)
	# Sandbag post facing the surface entrance.
	_p("sandbags", 18.4, 15.8, 90)
	_p("sandbags", 18.4, 24.6, 90)
	_p("ammo_box", 19.2, 15.4, 25)
	for spot in [[13.0, 10.2, 2.4], [18.9, 9.6, 2.0], [12.8, 32.9, 2.6], [19.2, 39.0, 2.2], [13.4, 22.8, 1.8], [16.6, 18.0, 2.2], [15.4, 33.0, 1.6]]:
		_stain("grime_patch", Vector3(spot[0], 0.0, spot[1]), spot[2], spot[0] * 23.0)

## Stores against the frontages: kept within 0.8 m of the wall, clear of doorways.
func _hall_walls() -> void:
	_p("fuel_drum", 8.5, 9.3, 0)
	_p("fuel_drum", 8.55, 10.0, 40)
	_p("crate_mil", 8.45, 14.9, 90)
	_k("tire_stack", 8.7, 29.7, 0)
	_k("pipe_insulation_offcuts", 8.5, 33.4, 90, 0.0, false)
	_k("wheelbarrow", 8.55, 42.6, 4)
	_p("crate_mil", 23.5, 1.2, 90)
	_p("crate_mil", 23.5, 1.25, 82, 0.55)
	_k("luggage_cart", 23.5, 8.8, 90)
	_p("crate_mil", 23.55, 15.0, 90)
	_p("crate_mil", 23.55, 15.0, 95, 0.55)
	_p("sandbags", 23.6, 24.9, 90)
	_k("extension_ladder", 23.8, 29.6, W, 0.0, false)
	_p("trash_bag_cluster", 23.4, 43.3, 30, 0.0, false)
	for z in [14.9, 25.6]:
		_k("lockout_station", _front(true, z), z, E, 1.2, false)
	_k("electrical_panel", _front(false, 24.9), 24.9, W, 1.3, false)
	_k("portable_radio", 23.55, 15.0, W, 1.1, false)
	_posters(Vector3(23.84, 1.7, 9.0), Vector3.LEFT, 3)
	_posters(Vector3(7.76, 1.7, 42.0), Vector3.RIGHT, 4)
	_posters(Vector3(24.24, 1.7, 40.5), Vector3.LEFT, 2, false)
	# End walls: banner to the north, stores and services to the south.
	_banner(Vector3(16, 3.0, 0.16), Vector3.BACK, 2.6, 2.4)
	_crates(10.2, 0.6, 0)
	_p("military_locker", 19.4, 0.5, S)
	_p("military_locker", 20.5, 0.5, S)
	# The middle of the south wall is the garage archway (x 13.9 to 18.1): stores stand either side of it.
	_k("metal_shelving", 11.3, 43.5, N)
	_k("metal_shelving", 12.5, 43.5, N)
	_k("storage_container", 11.2, 43.5, N + 6, 0.57, false)
	_k("storage_container", 12.6, 43.5, N - 8, 1.09, false)
	_p("compressor_unit", 20.0, 43.45, 0)
	_p("pressure_vessel", 22.2, 43.2, 0) # the 6 m water tank would pierce the balcony

## Workbenches, tool storage and oil stains in the garage. The bays and the driving aisle stay clear.
func _garage_props() -> void:
	for x in [11.3, 20.7]:
		_box(group, "Workbench", Vector3(x, 0.45, 55.35), Vector3(2.0, 0.9, 0.7), _mat("pbr_steel_dark@aged"))
		_b("pbr_planks_dark@aged", x, 0.92, 55.35, Vector3(2.1, 0.05, 0.78))
	_k("metal_shelving", 10.45, 50.0, E)
	_p("fuel_drum", 21.4, 50.0, 0)
	_p("fuel_drum", 21.45, 50.8, 40)
	_k("tire_stack", 10.55, 54.0, 0)
	for spot in [[12.0, 47.2, 2.4], [20.0, 47.2, 2.2], [12.0, 52.6, 2.6], [20.0, 52.6, 2.0], [16.0, 49.5, 2.8]]:
		_stain("grime_patch", Vector3(spot[0], 0.0, spot[1]), spot[2], spot[0] * 17.0)

## Black mains, risers and valve wheels on the brick, as in the reference photograph.
func _hall_pipework() -> void:
	for end in [[0.24, 1.0], [43.76, -1.0]]:
		var z: float = end[0]
		for y in [2.05, 2.45]:
			if z > 40.0:
				# The garage archway interrupts the south run.
				_pipe(Vector3(8.15, y, z), Vector3(13.6, y, z), 0.055)
				_pipe(Vector3(18.4, y, z), Vector3(23.85, y, z), 0.055)
			else:
				_pipe(Vector3(8.15, y, z), Vector3(23.85, y, z), 0.055)
			for x in [9.5, 12.5, 19.5, 22.5]:
				_b("pbr_steel_galvanised@aged", x, y, z - end[1] * 0.04, Vector3(0.06, 0.18, 0.09))
		for x in [9.0, 22.9]:
			_pipe(Vector3(x, 0.0, z), Vector3(x, 7.4, z), 0.08)
			_k("kit_ind_pipe_valve_030", x, z + end[1] * 0.06, 0, 1.2, false)
	# Risers between the shop bays, from floor to the service runs above.
	for side in [[8.24, 1.0], [23.76, -1.0]]:
		var x: float = side[0]
		for z: float in [8.35, 24.35, 33.65]:
			var at: float = _front(x < 16.0, z) + side[1] * 0.22
			for dz in [0.0, 0.17]:
				_pipe(Vector3(at, 0.0, z + dz), Vector3(at, 3.45, z + dz), 0.04 if dz > 0 else 0.06)
			for y in [0.5, 2.0]:
				_b("pbr_steel_galvanised@aged", at - side[1] * 0.04, y, z + 0.08, Vector3(0.06, 0.05, 0.34))
		# A cable slung between brackets along the frontage.
		var z := 0.4
		while z < 43.0:
			var next := minf(z + 3.2, 43.6)
			var mid := (z + next) * 0.5
			var cx: float = x - side[1] * 0.07
			_pipe(Vector3(cx, 3.12, z), Vector3(cx, 2.94, mid), 0.012, "pbr_rubber_black")
			_pipe(Vector3(cx, 2.94, mid), Vector3(cx, 3.12, next), 0.012, "pbr_rubber_black")
			z = next

# ------------------------------------------------------------------- balcony

## Spare stores along the wall side only; the walk at x 9.3 / 22.7 stays clear.
func _balcony_clutter() -> void:
	_p("crate_mil", 8.6, 4.0, 90)
	_k("storage_container", 8.6, 3.8, 80, 0.55, false)
	_k("folded_camp_chair", 8.35, 4.9, E)
	_p("fuel_drum", 8.5, 11.3, 0)
	_k("laundry_basket", 8.5, 15.4, E + 20)
	_k("drying_stand", 8.5, 31.8, E)
	_p("crate_mil", 8.45, 35.0, 90)
	_p("duffel_bag", 8.45, 35.0, 75, 0.55, false)
	_k("mop_bucket", 8.4, 28.2, E, 0.0, false)
	_p("crate_mil", 23.4, 3.8, 90)
	_p("crate_mil", 23.4, 3.8, 84, 0.55)
	_p("crate_mil", 23.4, 11.9, 94)
	_p("food_box", 23.4, 12.1, 80, 0.55, false)
	_p("bedroll", 23.5, 17.4, 90, 0.0, false)
	_p("duffel_bag", 23.5, 18.6, 40, 0.0, false)
	_k("metal_shelving", 23.55, 21.6, W)
	_k("storage_container", 23.55, 21.35, W, 0.57, false)
	_k("dry_bag", 23.55, 21.9, W, 1.09, false)
	_p("fuel_drum", 23.4, 33.9, 30)
	_k("tire_stack", 23.45, 39.0, 0)
	_k("stepladder", 23.4, 43.1, W, 0.0, false)
	_crates(12.4, 0.6, 0, false)
	_k("metal_shelving", 19.2, 0.45, S)
	_p("cable_spool", 13.6, 43.5, 0)
	_crates(18.0, 43.4, 0)
	_posters(Vector3(8.16, 5.6, 7.47), Vector3.RIGHT, 2, false)
	_posters(Vector3(23.84, 5.6, 28.2), Vector3.LEFT, 3)
	_banner(Vector3(16, 5.7, 43.84), Vector3.FORWARD, 1.6, 1.7)

# ------------------------------------------------------------ surface access

## The old checkpoint inside the blast door, now where expeditions are planned.
func _surface_checkpoint() -> void:
	# North wall: the planning board behind the expedition marker, and its table.
	_b("pbr_planks_dark@aged", 34.5, 1.65, 17.18, Vector3(1.9, 1.1, 0.04))
	_b("pbr_fabric_tan@dirty", 34.35, 1.68, 17.205, Vector3(1.15, 0.82, 0.004))
	for i in 5:
		_b("pbr_wood_dark@aged", 33.89 + i * 0.23, 1.68, 17.208, Vector3(0.006, 0.8, 0.002))
	for i in 3:
		_b("pbr_wood_dark@aged", 34.35, 1.47 + i * 0.21, 17.2105, Vector3(1.12, 0.006, 0.002))
	for blob: Array in [[34.05, 1.8, 0.28, 0.18], [34.62, 1.55, 0.34, 0.24]]:
		_b("pbr_fabric_olive@dirty", blob[0], blob[1], 17.213, Vector3(blob[2], blob[3], 0.002))
	for line in [[34.05, 1.85, 24.0, 0.55], [34.4, 1.55, -18.0, 0.7], [34.65, 1.8, 62.0, 0.4]]:
		_b("pbr_metal_painted_red@aged", line[0], line[1], 17.217, Vector3(line[3], 0.014, 0.002), Vector3(0, 0, line[2]))
	_posters(Vector3(35.2, 1.65, 17.19), Vector3.BACK, 2, false)
	_k("camp_table", 35.9, 17.6, 0)
	_k("portable_radio", 35.65, 17.55, 10, 0.7, false)
	_k("camp_lantern", 36.3, 17.6, 0, 0.7, false)
	_k("folded_camp_chair", 33.0, 17.35, S)
	_p("sandbags", 38.55, 17.42, 0)
	# South wall: guard stores.
	_p("weapon_rack", 33.2, 22.5, N)
	_crates(34.6, 22.35, 0)
	_p("ammo_box", 36.75, 22.55, 12)
	_p("ammo_box", 36.75, 22.55, -6, 0.28)
	_p("fuel_drum", 37.4, 22.45, 0)
	_p("fuel_drum", 38.05, 22.5, 50)
	for z in [17.28, 22.72]:
		for y in [2.7, 2.95]:
			_pipe(Vector3(32.2, y, z), Vector3(39.7, y, z), 0.05 if y < 2.8 else 0.03)
	_stain("grime_patch", Vector3(38.2, 0, 20.4), 2.4, 40)
	_stain("grime_patch", Vector3(33.4, 0, 19.2), 1.8, 190)

## Dead space under the flights: maintenance stores and the pumps.
func _under_stairs() -> void:
	_p("water_pump", 1.0, 17.0, 90)
	_p("pressure_vessel", 1.0, 22.9, 0)
	_k("metal_shelving", 0.45, 19.1, E)
	_k("metal_shelving", 0.45, 20.3, E)
	_k("storage_container", 0.45, 19.1, E, 0.57, false)
	_k("sample_bucket", 0.45, 20.4, E, 1.09, false)
	_p("fuel_drum", 2.4, 16.6, 0)
	_p("fuel_drum", 3.1, 16.65, 35)
	_p("crate_mil", 2.6, 23.4, 0)
	_k("air_hose_reel", 0.6, 21.5, E)
	for y in [1.2, 1.55]:
		_pipe(Vector3(0.24, y, 16.2), Vector3(0.24, y, 23.8), 0.06)
	_pipe(Vector3(0.24, 0, 21.0), Vector3(0.24, 7.4, 21.0), 0.09)
	_stain("grime_patch", Vector3(1.6, 0, 20.0), 2.6, 75)

# --------------------------------------------------------------------- shops

## Each bay: stock racked against the side walls and the back, behind the trader. The
## route enters along the north end (z0 + 0.8), so that strip stays empty.
func _shops() -> void:
	for shop: Node3D in root.get_node("Shops").get_children():
		if shop.get_meta("kind", "") != "shop":
			continue
		var rect: Rect2 = shop.get_meta("footprint")
		_open("Clutter", 0, shop)
		var west := rect.position.x < 8
		# d = metres out from the back wall; `face` looks from the back wall to the door.
		var x := func(d: float) -> float: return 0.15 + d if west else 31.85 - d
		var face := E if west else W
		var z0 := rect.position.y + 0.15
		var z1 := rect.end.y - 0.15
		var zc := rect.get_center().y
		var counter: float = x.call(5.25)
		match String(shop.name):
			"Materials":
				_k("metal_shelving", x.call(0.9), z1 - 0.3, N)
				_k("storage_container", x.call(0.9), z1 - 0.3, N, 0.57, false)
				_k("pipe_insulation_offcuts", x.call(2.6), z1 - 0.45, 8)
				_p("pallet_stack", x.call(1.9), z0 + 0.7, 90)
				_p("cable_spool", x.call(6.6), z1 - 0.45, 0)
				_k("air_hose_reel", x.call(3.1), z0 + 0.35, 0)
				_k("belt_pulley_assembly", x.call(1.7), z1 - 0.9, N, 0.0, false)
			"ArmsDealer":
				for i in 3:
					_p("weapon_rack", x.call(1.5 + i * 1.5), z1 - 0.3, N)
				_p("ammo_pallet", x.call(1.4), z0 + 0.9, 0)
				_p("military_chest", x.call(0.45), zc - 1.8, face)
				_p("crate_mil", x.call(0.45), zc - 1.75, face + 6, 0.55)
				_p("ammo_box", counter, zc - 0.3, 70, 0.79, false)
				_gun_wall(Vector3(x.call(0.0), 1.65, zc), Vector3(1 if west else -1, 0, 0), 3)
			"RandomGoods":
				_k("metal_shelving", x.call(0.3), z0 + 0.9, face)
				_k("metal_shelving", x.call(3.4), z1 - 0.3, N)
				_k("metal_shelving", x.call(4.6), z1 - 0.3, N)
				_k("portable_radio", x.call(3.4), z1 - 0.3, N, 1.09, false)
				_k("child_backpack", x.call(4.6), z1 - 0.3, N, 0.57, false)
				_k("photo_frame", x.call(4.3), z1 - 0.35, N, 1.61, false)
				_k("vacuum_cleaner", x.call(5.8), z1 - 0.3, N + 15)
				_p("suitcase", x.call(0.7), zc + 1.4, 20)
				_p("suitcase", x.call(0.75), zc + 1.4, -8, 0.97)
				_k("pet_carrier", x.call(6.6), z1 - 0.4, N - 20)
				_p("crate_mil", x.call(2.4), z0 + 0.4, 0)
				_p("television", x.call(2.4), z0 + 0.4, 0, 0.55, false)
				_k("electric_kettle", counter, zc - 0.35, face, 0.79, false)
			"FoodWest", "FoodEast":
				var long := rect.size.y > 6.0
				_k("metal_shelving", x.call(2.1), z1 - 0.3, N)
				_k("metal_shelving", x.call(3.3), z1 - 0.3, N)
				for i in 3:
					_p("food_box", x.call(1.9 + i * 0.7), z1 - 0.3, 180 + i * 9, 0.57, false)
				_p("food_box", x.call(3.2), z1 - 0.3, 170, 1.09, false)
				_p("pantry_cabinet", x.call(0.35), z0 + (2.2 if long else 1.0), face)
				_p("refrigerator", x.call(0.45), zc + 1.3, face)
				_p("makeshift_stove", x.call(4.4), z1 - 0.45, N)
				_k("dish_rack", counter, zc - 0.3, face, 0.79, false)
				_k("coffee_maker", counter, zc + 0.2, face, 0.79, false)
				_k("fertilizer_sacks", x.call(0.95), z1 - 0.34, 0)
				_p("plastic_chemical_barrel", x.call(5.0), z1 - 0.4, 0)
				_crates(x.call(5.9), z1 - 0.45, 0 if west else 180)
				if long:
					_p("pallet_stack", x.call(0.8), zc - 1.6, 90)
					_mess_table(x.call(1.7), z0 + 0.55, 0)
			"Gunsmith":
				_k("bench_grinder", x.call(0.6), zc - 0.35, face, 0.92, false)
				_p("drill_press", x.call(0.6), zc + 2.0, face)
				_p("scavenger_workbench", x.call(3.5), z1 - 0.5, N)
				_p("tool_chest", x.call(5.15), z1 - 0.4, N)
				_p("weapon_rack", x.call(0.35), zc - 2.2, face)
				_p("compressor_unit", x.call(2.0), z0 + 0.35, 0)
				_p("tool_trolley", x.call(3.4), z0 + 0.35, 0)
				_crates(x.call(5.55), z1 - 1.3, 0 if west else 180, false)
				_k("oil_drain_pan", x.call(1.8), z1 - 1.5, 20, 0.0, false)
				_k("lockout_station", x.call(0.02), zc + 1.4, face, 1.2, false)
				_k("jack_stands", x.call(0.6), z0 + 0.3, 12)
				_p("weapon_case", counter, zc - 0.02, 90, 0.79, false)
			"ApparelArmor":
				for i in 3:
					_p("military_locker", x.call(3.2 + i * 0.75), z1 - 0.35, N)
				_k("metal_shelving", x.call(0.3), zc - 1.9, face)
				_p("duffel_bag", x.call(0.3), zc - 1.9, face, 1.09, false)
				_p("backpack", x.call(0.3), zc - 2.2, face, 0.57, false)
				_k("laundry_basket", x.call(5.7), z1 - 0.45, 10)
				_k("ironing_board", x.call(6.9), z1 - 0.35, 0)
				_p("ballistic_shield", x.call(0.5), zc + 1.3, face, 0.0, false)
				_p("ballistic_shield", x.call(0.6), zc + 1.9, face + 12, 0.0, false)
				_p("crate_mil", x.call(0.45), z0 + 0.75, face)
				_p("crate_mil", x.call(0.45), z0 + 0.8, face + 7, 0.55)
				_p("duffel_bag", counter, zc - 0.15, 60, 0.79, false)
			"Medical":
				for i in 4:
					_k("medical_cabinet", x.call(0.35), zc - 5.6 + i * 0.95, face)
				_p("pharma_fridge", x.call(0.45), zc - 1.3, face)
				_p("first_aid_cabinet", x.call(0.14), zc + 1.0, face, 1.2, false)
				_k("field_wash_station", x.call(0.35), zc - 8.3, face)
				for z: float in [36.2, 38.7, 41.2]:
					_p("hospital_bed", x.call(1.35), z, 90 if west else -90)
					_p("iv_stand", x.call(0.45), z - 0.75, 0, 0.0, false)
				_k("privacy_screen", x.call(1.5), 37.45, 0)
				_k("privacy_screen", x.call(1.5), 39.95, 0)
				_p("patient_monitor", x.call(3.0), 43.1, face + 180)
				_p("surgical_table", x.call(4.8), 42.75, 0)
				_k("exam_lamp", x.call(5.6), 43.1, N + 30)
				_p("oxygen_rack", x.call(6.55), 43.3, N)
				_p("biohazard_bin", x.call(3.9), 43.4, 0)
				_k("glove_dispenser", x.call(0.02), zc + 3.3, face, 1.35, false)
				_p("medical_stretcher", x.call(5.6), 27.5, 0)
				_k("medication_tray", counter, zc - 0.2, face, 0.79, false)
		# Side-wall shelves above head height of the route, and notices.
		var stock: Array = {
			"Materials": ["tool_box", "storage_container", "fuel_line"],
			"ArmsDealer": ["ammo_box", "ammo_box", "tool_box"],
			"RandomGoods": ["portable_radio", "electric_kettle", "photo_frame", "child_backpack", "camp_lantern"],
			"FoodWest": ["food_box", "dish_rack", "coffee_maker"],
			"FoodEast": ["food_box", "food_box", "electric_kettle"],
			"Gunsmith": ["tool_box", "ammo_box", "bench_grinder"],
			"ApparelArmor": ["backpack", "dry_bag"],
			"Medical": ["medical_case", "sharps_container", "medication_tray"],
		}[String(shop.name)]
		var inward := Vector3.RIGHT if west else Vector3.LEFT
		for height: float in [1.5, 2.05]:
			_wall_shelf(Vector3(x.call(2.4), height, z1), Vector3.FORWARD, 2.4, stock)
		if shop.name in ["ArmsDealer", "Gunsmith"]:
			_gun_wall(Vector3(x.call(3.0), 1.65, z0), Vector3.BACK, 2)
		else:
			_wall_shelf(Vector3(x.call(3.0), 1.75, z0), Vector3.BACK, 1.8, stock)
		_posters(Vector3(x.call(5.6), 1.7, z1), Vector3.FORWARD, 3)
		_posters(Vector3(x.call(5.2), 1.75, z0), Vector3.BACK, 2, false)
		if shop.name == "Medical":
			for i in 3:
				_wall_shelf(Vector3(x.call(0.0), 1.6, 25.6 + i * 2.1), inward, 1.7, stock)
		var back := Vector3(x.call(0.0), 0, zc)
		_stain("grime_patch", Vector3(x.call(2.0), 0, z1 - 1.2), 1.8, back.z * 31.0)
		for y in [2.55, 2.75]:
			var wall: float = x.call(0.08)
			_pipe(Vector3(wall, y, z0), Vector3(wall, y, z1), 0.045 if y < 2.7 else 0.025, "pbr_metal_painted_olive@aged" if y < 2.7 else "pbr_steel_galvanised@aged")
		_close()

# --------------------------------------------------------------- player room

## player_room.png, tier 3: bed under the banner, racks of salvage, a desk with
## screens, footlockers by the door and a rug. Room x 0.15..7.85, z 24.15..28.91;
## the entry is on the east wall at z 26.5.
func _player_room() -> void:
	var mattress: MeshInstance3D = root.get_node("PersonalQuarters/PlayerRoomLevel1/Mattress")
	var bed := mattress.position
	var z := bed.z
	# Iron bed frame around the existing mattress, with blanket and pillow.
	for dx in [-0.55, 0.55]:
		for dz in [-1.04, 1.04]:
			_pipe(Vector3(bed.x + dx, 0, z + dz), Vector3(bed.x + dx, 0.95 if dz < 0 else 0.62, z + dz), 0.025)
		_pipe(Vector3(bed.x + dx, 0.26, z - 1.04), Vector3(bed.x + dx, 0.26, z + 1.04), 0.022)
	for end in [[-1.04, 0.92], [-1.04, 0.66], [1.04, 0.58]]:
		_pipe(Vector3(bed.x - 0.55, end[1], z + end[0]), Vector3(bed.x + 0.55, end[1], z + end[0]), 0.022)
	for i in 5:
		_pipe(Vector3(bed.x - 0.36 + i * 0.18, 0.26, z - 1.04), Vector3(bed.x - 0.36 + i * 0.18, 0.92, z - 1.04), 0.012)
	_b("pbr_fabric_olive@dirty", bed.x, 0.335, z + 0.28, Vector3(1.06, 0.05, 1.42))
	_b("pbr_fabric_olive@dirty", bed.x, 0.36, z - 0.38, Vector3(1.07, 0.06, 0.2))
	_b("pbr_fabric_white@dirty", bed.x, 0.375, z - 0.74, Vector3(0.7, 0.11, 0.36), Vector3(0, 6, 0))
	_banner(Vector3(0.16, 2.35, z), Vector3.RIGHT, 1.9, 1.5)
	# Footlocker and nightstand beside the bed.
	_p("military_chest", 0.55, z - 1.55, E)
	_k("camp_lantern", 0.55, z - 1.55, E, 0.5, false)
	_p("military_chest", 0.6, z + 1.65, E)
	_k("electric_kettle", 0.55, z + 1.5, E, 0.5, false)
	_k("photo_frame", 0.55, z + 1.9, E, 0.5, false)
	# North wall: salvage racks, locker and filing.
	for i in 2:
		var x := 1.9 + i * 1.15
		_k("metal_shelving", x, 24.43, S)
		_k("storage_container", x - 0.22, 24.43, S, 0.57, false)
		_p("food_box", x + 0.3, 24.45, 8, 0.57, false)
		_p("tool_box" if i == 0 else "ammo_box", x - 0.2, 24.45, -5, 1.09, false)
		_k("dry_bag", x + 0.3, 24.43, S, 1.09, false)
		if i == 1:
			_k("pet_carrier", x, 24.43, S, 1.61, false)
		else:
			_k("storage_container", x, 24.43, S, 1.61, false)
		_p("ammo_box", x, 24.45, 12, 0.05, false)
	_k("steel_locker", 4.5, 24.43, S)
	_k("filing_cabinet", 5.35, 24.5, S)
	_k("camp_lantern", 5.35, 24.5, S, 1.32, false)
	_k("folded_camp_chair", 6.1, 24.27, S)
	_p("backpack", 6.8, 24.45, 15, 0.0, false)
	_posters(Vector3(6.55, 1.75, 24.16), Vector3.BACK, 3)
	# South wall, right of the sealed expansion door: desk with screens.
	_k("office_desk", 1.95, 28.4, N)
	for i in 3:
		_p("terminal", 1.35 + i * 0.5, 28.55, 180 + (i - 1) * -14, 0.79, false)
	_p("computer_tower", 2.65, 28.55, 180, 0.79, false)
	_p("office_chair", 1.8, 27.7, 15, 0.0, false)
	_k("portable_radio", 0.95, 28.45, 160, 0.79, false)
	_b(SHEET, 2.3, 0.794, 28.2, Vector3(0.22, 0.004, 0.3), Vector3(0, 18, 0))
	_posters(Vector3(2.0, 1.85, 28.84), Vector3.FORWARD, 4)
	# Past the door: workbench and weapon rack.
	_k("industrial_workbench", 6.15, 28.45, N)
	_k("bench_grinder", 5.55, 28.4, N, 0.92, false)
	_p("tool_box", 6.6, 28.45, 170, 0.92, false)
	_p("weapon_rack", 7.65, 28.2, W)
	_gun_wall(Vector3(6.15, 2.33, 28.85), Vector3.FORWARD, 1)
	# Footlockers by the entry, as in the concept.
	_p("military_chest", 7.4, 24.8, W)
	_p("military_chest", 7.4, 24.8, W + 7, 0.46)
	# Rug: red border, worn centre, two stripes.
	_b("pbr_fabric_red@dirty", 3.9, 0.006, 26.55, Vector3(2.9, 0.012, 2.0))
	_b("pbr_fabric_tan@dirty", 3.9, 0.0155, 26.55, Vector3(2.45, 0.005, 1.55))
	_b("pbr_fabric_red@dirty", 3.9, 0.021, 26.55, Vector3(1.9, 0.004, 1.05))
	_b("pbr_fabric_grey@dirty", 3.9, 0.026, 26.55, Vector3(0.8, 0.004, 0.5), Vector3(0, 45, 0))
	# Overhead pipes and a hanging cable.
	for off in [[24.4, 0.07], [24.62, 0.04]]:
		_pipe(Vector3(0.15, 2.78, off[0]), Vector3(7.85, 2.78, off[0]), off[1])
	_pipe(Vector3(0.28, 0, 24.3), Vector3(0.28, 2.78, 24.3), 0.07)
	_pipe(Vector3(4.0, 3.82, 26.5), Vector3(0.2, 2.9, 28.5), 0.012, "pbr_rubber_black")

## Warm pools where the concept has its lanterns; each sits on a visible lantern.
func _lanterns() -> void:
	var parent: Node3D = root.get_node("Lighting")
	var spots := [
		["Lantern_MessWest", Vector3(13.25, 0.7, 22.9)],
		["Lantern_Planning", Vector3(36.3, 0.7, 17.6)],
	]
	for spot in spots:
		var fitting := _group(parent, spot[0])
		fitting.position = spot[1]
		var glow := _detail(fitting, "Wick", Vector3(0, 0.17, 0), Vector3(0.05, 0.08, 0.05), Mats.still("light_warm"))
		glow.mesh.surface_get_material(0).resource_name = "light_warm"
		var lamp := OmniLight3D.new()
		lamp.name = "Light"
		lamp.position = Vector3(0, 0.34, 0)
		lamp.light_color = Color(1, 0.85, 0.65)
		lamp.light_energy = 0.5
		lamp.omni_range = 5.0
		lamp.omni_attenuation = 1.2
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 35
		lamp.distance_fade_length = 10
		fitting.add_child(lamp)
