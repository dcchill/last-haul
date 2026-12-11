extends "res://tools/bunker/dressing.gd"
## Brick arches, vaults and wall fittings over the dressed bunker, after the reference
## photographs: arcades on brick piers, vaulted bays, black services and caged lamps.
## Everything here is visual (no collision): the walking shell and its tests stand.

const BRICK := "pbr_brick_red@aged"
const DARK := "pbr_brick_dark@aged"
const DAMP := "pbr_brick_damp@aged"
const STONE := "pbr_concrete_grey@aged"
const LAMP := Color(1.0, 0.77, 0.52)
## Lower-wall paint per shop, so each reads as its own place.
const SHOP_PAINT := {
	"Materials": "paint_grey", "ArmsDealer": "paint_olive", "RandomGoods": "painted",
	"FoodWest": "paint_ochre", "Gunsmith": "paint_blue", "FoodEast": "paint_ochre",
	"ApparelArmor": "paint_teal", "Medical": "paint_white",
}
const DADO := 1.3

## Openings in the hall frontages, [z0, z1]. The west one at 16 to 24 is the stairwell.
const DOORS_WEST := [[0.8, 3.2], [10.8, 13.2], [16.0, 24.0], [25.3, 27.7], [30.3, 32.7], [37.8, 40.2]]
const DOORS_EAST := [[2.8, 5.2], [10.8, 13.2], [17.0, 23.0], [32.8, 35.2]]

func dress(bunker: Node3D) -> void:
	super.dress(bunker)
	_open("ArcadeNorth", 0)
	_arcade([[0.15, 4.0], [4.0, 12.0], [12.0, 16.0], [16.0, 24.0]], [4.0, 12.0, 16.0])
	_close()
	_open("ArcadeSouth", 0)
	_arcade([[24.0, 28.0], [28.0, 36.0], [36.0, 40.0], [40.0, 43.85]], [24.0, 28.0, 36.0, 40.0])
	_close()
	_open("HallVault", 4)
	_hall_roof()
	_close()
	root.get_node("HallVault").set_meta("floor", 2)
	_open("Doorways", 0)
	_shop_arches()
	_close()
	_open("UpperDoorways", 4)
	_upper_arches()
	_close()
	_open("HallBrickwork", 0)
	_hall_brickwork()
	_hall_fittings()
	_close()
	_open("UpperBrickwork", 4)
	_upper_brickwork()
	_close()
	_open("CorridorVault", 0)
	_corridor()
	_close()
	_open("StairBrickwork", 0)
	_blind_arch(Vector3(0.15, 0, 20.0), Vector3.RIGHT, 2.9, 4.9, 1.5)
	_close()
	_shop_vaults()
	_open("QuartersVault", 4)
	_quarters()
	_close()
	_wall_stains()
	_warm_lamps()
	_save_materials()

# ------------------------------------------------------------------- masonry

## Heights of a segmental arc above its springing line, `u` metres from the centre.
func _rise_at(u: float, half: float, rise: float) -> float:
	var radius := (half * half + rise * rise) / (2.0 * rise)
	return sqrt(maxf(radius * radius - u * u, 0.0)) - (radius - rise)

func _quad(st: SurfaceTool, corners: Array, normal: Vector3) -> void:
	var order := [0, 1, 2, 0, 2, 3]
	# Godot's front faces wind clockwise: the cross product points away from the viewer.
	if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) > 0:
		order = [0, 2, 1, 0, 3, 2]
	for i: int in order:
		var p: Vector3 = corners[i]
		st.set_normal(normal)
		st.set_uv(Vector2(p.x + p.z, p.y))
		st.add_vertex(p)

func _commit(st: SurfaceTool, key: String) -> void:
	# Indexed like the box meshes it is merged with, or the merge drops it.
	st.index()
	st.generate_tangents()
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.material_override = _mat(key)
	group.add_child(mesh)

## Solid brickwork between an arc and a flat head: two faces and the soffit.
## `centre` is the middle of the springing line (y above the area floor).
func _spandrel(centre: Vector3, along: Vector3, half: float, rise: float, top: float, thickness: float, key := BRICK) -> void:
	var normal := along.cross(Vector3.UP).normalized()
	var base := centre + Vector3(0, at_y, 0)
	var lift := Vector3(0, top - centre.y, 0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 16
	for i in steps:
		var u0 := -half + 2.0 * half * i / steps
		var u1 := -half + 2.0 * half * (i + 1) / steps
		var a := base + along * u0 + Vector3(0, _rise_at(u0, half, rise), 0)
		var b := base + along * u1 + Vector3(0, _rise_at(u1, half, rise), 0)
		for side: float in [-1.0, 1.0]:
			var off := normal * side * thickness * 0.5
			var head_a := Vector3(a.x, base.y + lift.y, a.z)
			var head_b := Vector3(b.x, base.y + lift.y, b.z)
			_quad(st, [a + off, b + off, head_b + off, head_a + off], normal * side)
		var depth := normal * thickness * 0.5
		var down := (b - a).cross(normal).normalized()
		if down.y > 0:
			down = -down
		_quad(st, [a - depth, a + depth, b + depth, b - depth], down)
	_commit(st, key)

## A ring of individual bricks following the arc, standing `depth` deep through a wall.
func _voussoirs(centre: Vector3, along: Vector3, half: float, rise: float, ring: float, depth: float) -> void:
	var normal := along.cross(Vector3.UP).normalized()
	var radius := (half * half + rise * rise) / (2.0 * rise)
	var middle := centre + Vector3(0, rise - radius, 0)
	var sweep := asin(clampf(half / radius, -1.0, 1.0))
	var count := maxi(7, int(radius * sweep * 2.0 / 0.14)) | 1
	for i in count:
		var angle := -sweep + sweep * 2.0 * (i + 0.5) / count
		var out := along * sin(angle) + Vector3.UP * cos(angle)
		var tangent := out.cross(normal).normalized()
		var proud := 0.008 if i % 2 == 0 else 0.0
		var shade := DARK if i % 4 == 1 else BRICK
		var brick := _box(group, "Brick", Vector3.ZERO, Vector3((radius * sweep * 2.0 / count) - 0.012, ring + proud, depth + proud), _mat(shade), false)
		brick.transform = Transform3D(Basis(tangent, out, tangent.cross(out)), middle + out * (radius + ring * 0.5 - 0.02) + Vector3(0, at_y, 0))

## A whole arch: spandrel up to `top` with its brick ring on both faces.
func _arch(centre: Vector3, along: Vector3, half: float, rise: float, top: float, thickness: float, ring := 0.26) -> void:
	_spandrel(centre, along, half, rise, top, thickness)
	_voussoirs(centre, along, half, rise, ring, thickness + 0.06)

## A bricked-up arch on a solid wall: ring, darker infill and two brick jambs.
func _blind_arch(foot: Vector3, n: Vector3, half: float, spring: float, rise: float) -> void:
	var along := Vector3.UP.cross(n).normalized()
	var centre := foot + Vector3(0, spring, 0)
	_voussoirs(centre + n * 0.03, along, half, rise, 0.28, 0.07)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face := n * 0.012 + Vector3(0, at_y, 0)
	for i in 16:
		var u0 := -half + 2.0 * half * i / 16
		var u1 := -half + 2.0 * half * (i + 1) / 16
		_quad(st, [foot + along * u0 + face, foot + along * u1 + face,
				centre + along * u1 + Vector3(0, _rise_at(u1, half, rise), 0) + face,
				centre + along * u0 + Vector3(0, _rise_at(u0, half, rise), 0) + face], n)
	_commit(st, DARK)
	for side: float in [-1.0, 1.0]:
		_quoins(foot + along * side * (half + 0.13) + n * 0.03, along, spring, 0.07)

## Alternating long and short bricks up a jamb.
func _quoins(foot: Vector3, along: Vector3, height: float, depth: float) -> void:
	var normal := along.cross(Vector3.UP).normalized()
	var yaw := rad_to_deg(atan2(normal.x, normal.z))
	var courses := int(ceil(height / 0.225))
	var tall := height / courses
	for i in courses:
		var wide := 0.34 if i % 2 == 0 else 0.26
		_b(DARK if i % 4 == 1 else BRICK, foot.x, foot.y + tall * (i + 0.5), foot.z, Vector3(wide, tall - 0.014, depth), Vector3(0, yaw, 0))

## A barrel vault seen from below: springs from two walls and runs along `run`.
func _vault(centre: Vector3, across: Vector3, run: Vector3, half: float, rise: float, length: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := centre + Vector3(0, at_y, 0)
	var end := run * length * 0.5
	for i in 18:
		var u0 := -half + 2.0 * half * i / 18
		var u1 := -half + 2.0 * half * (i + 1) / 18
		var a := base + across * u0 + Vector3(0, _rise_at(u0, half, rise), 0)
		var b := base + across * u1 + Vector3(0, _rise_at(u1, half, rise), 0)
		var down := (b - a).cross(run).normalized()
		if down.y > 0:
			down = -down
		_quad(st, [a - end, b - end, b + end, a + end], down)
	_commit(st, BRICK)

## Flat brick soffit facing down.
func _ceiling(rect: Rect2, y: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := y + at_y
	_quad(st, [Vector3(rect.position.x, h, rect.position.y), Vector3(rect.end.x, h, rect.position.y),
			Vector3(rect.end.x, h, rect.end.y), Vector3(rect.position.x, h, rect.end.y)], Vector3.DOWN)
	_commit(st, BRICK)

# ---------------------------------------------------------------------- hall

## Brick jackets on the hall columns and arches between them, on both storeys.
func _arcade(spans: Array, piers: Array) -> void:
	for x: float in [11.0, 21.0]:
		for z: float in piers:
			_b(STONE, x, 0.28, z, Vector3(0.74, 0.56, 0.74))
			_b(BRICK, x, 2.15, z, Vector3(0.66, 3.2, 0.66))
			_b(STONE, x, 2.55, z, Vector3(0.76, 0.14, 0.76))
			_b(BRICK, x, 5.98, z, Vector3(0.66, 3.96, 0.66))
			_b(STONE, x, 6.4, z, Vector3(0.76, 0.14, 0.76))
		for span: Array in spans:
			var a: float = span[0] + (0.0 if span[0] < 0.2 else 0.32)
			var b: float = span[1] - (0.0 if span[1] > 43.8 else 0.32)
			var half := (b - a) * 0.5
			var mid := (a + b) * 0.5
			var rise := minf(0.78, half * 0.55)
			_arch(Vector3(x, 3.32 - rise, mid), Vector3.BACK, half, rise, 3.74, 0.56)
			rise = minf(0.95, half * 0.7)
			_arch(Vector3(x, 7.35 - rise, mid), Vector3.BACK, half, rise, 7.99, 0.56)

## Ribs across the hall under each beam, a brick barrel over the atrium, flat brick
## over the balconies and under them, and three ringed air shafts.
func _hall_roof() -> void:
	for z: float in [4.0, 12.0, 16.0, 24.0, 28.0, 36.0, 40.0]:
		_arch(Vector3(16, 2.4, z), Vector3.RIGHT, 4.72, 1.04, 3.98, 0.66, 0.3)
	_vault(Vector3(16, 3.4, 22), Vector3.RIGHT, Vector3.BACK, 4.72, 0.58, 43.7)
	for x: float in [8.15, 21.0]:
		_ceiling(Rect2(x, 0.15, 2.85, 43.7), 3.992)
		_ceiling(Rect2(x, 0.15, 2.85, 43.7), -0.258)
	_ceiling(Rect2(11.0, 0.15, 10.0, 2.85), -0.258)
	_ceiling(Rect2(11.0, 41.0, 10.0, 2.85), -0.258)
	for z: float in [8.0, 20.0, 32.0]:
		for i in 18:
			var angle := TAU * i / 18.0
			var out := Vector3(cos(angle), 0, sin(angle))
			var brick := _box(group, "Brick", Vector3.ZERO, Vector3(0.28, 0.12, 0.17), _mat(DARK if i % 2 == 0 else BRICK), false)
			brick.transform = Transform3D(Basis(out, Vector3.UP, out.cross(Vector3.UP)), Vector3(16, at_y + 3.9, z) + out * 0.72)
		_pipe(Vector3(16, 3.9, z), Vector3(16, 3.97, z), 0.6, "pbr_rubber_black")
		for dx: float in [-0.35, 0.0, 0.35]:
			_pipe(Vector3(16 + dx, 3.88, z - 0.55), Vector3(16 + dx, 3.88, z + 0.55), 0.014)

func _shop_arches() -> void:
	for shop: Node3D in root.get_node("Shops").get_children():
		if shop.get_meta("kind", "") != "shop":
			continue
		var rect: Rect2 = shop.get_meta("footprint")
		var west := rect.position.x < 8
		var x := 8.0 if west else 24.0
		if shop.name in ["ArmsDealer", "Gunsmith", "Medical"]:
			x += -0.4 if west else 0.4
		var z := rect.get_center().y
		_arch(Vector3(x, 1.95, z), Vector3.BACK, 1.2, 0.45, 2.4, 0.28, 0.28)
		for side: float in [-1.0, 1.0]:
			_quoins(Vector3(x, 0, z + side * 1.34), Vector3.BACK, 1.95, 0.38)
	# The wide way through to the surface.
	_arch(Vector3(24, 1.9, 20), Vector3.BACK, 3.0, 0.5, 2.4, 0.28, 0.34)
	for side: float in [-1.0, 1.0]:
		_quoins(Vector3(24, 0, 20 + side * 3.14), Vector3.BACK, 1.9, 0.38)
	var door: MeshInstance3D = root.get_node("ReservedRooms/TapedOff/SealedDoor")
	_voussoirs(Vector3(door.position.x, 2.55, door.position.z), Vector3.BACK, 0.84, 0.22, 0.2, 0.36)

func _upper_arches() -> void:
	for room: Node3D in root.get_node("ReservedRooms").get_children():
		if not room.has_node("SealedDoor") or room.name == "TapedOff":
			continue
		var door: MeshInstance3D = room.get_node("SealedDoor")
		_voussoirs(Vector3(door.position.x, 2.55, door.position.z), Vector3.BACK, 0.84, 0.22, 0.2, 0.36)
		for side: float in [-1.0, 1.0]:
			_quoins(Vector3(door.position.x, 0, door.position.z + side * 0.98), Vector3.BACK, 2.52, 0.34)
	_arch(Vector3(8, 2.15, 26.5), Vector3.BACK, 0.7, 0.25, 2.4, 0.28, 0.24)
	for side: float in [-1.0, 1.0]:
		_quoins(Vector3(8, 0, 26.5 + side * 0.84), Vector3.BACK, 2.15, 0.38)

## The frontage face at z, without the poster stand-off of _front().
func _face(west: bool, z: float) -> float:
	return _front(west, z) + (-0.01 if west else 0.01)

## Damp base course between openings, pilasters between bays, blind arches on the ends.
func _hall_brickwork() -> void:
	for west: bool in [true, false]:
		var out := 1.0 if west else -1.0
		var from := 0.15
		var cuts: Array = (DOORS_WEST if west else DOORS_EAST).duplicate()
		cuts.append([43.85, 43.85])
		for cut: Array in cuts:
			var stops := [from]
			for step: float in [8.0, 16.0, 24.0, 34.0]:
				if step > from and step < cut[0]:
					stops.append(step)
			stops.append(cut[0])
			for i in stops.size() - 1:
				var a: float = stops[i] + (0.34 if i == 0 and from > 0.2 else 0.0)
				var b: float = stops[i + 1] - (0.34 if i == stops.size() - 2 and cut[0] < 43.8 else 0.0)
				if b - a > 0.2:
					var x := _face(west, (a + b) * 0.5)
					_b(DAMP, x + out * 0.016, 0.27, (a + b) * 0.5, Vector3(0.032, 0.54, b - a))
					_b(STONE, x + out * 0.024, 0.57, (a + b) * 0.5, Vector3(0.048, 0.06, b - a))
			from = cut[1]
		for z: float in ([4.0, 8.0, 16.0, 24.0, 29.0, 34.0] if west else [8.0, 16.0, 24.0, 30.5, 37.5, 43.5]):
			var x := _face(west, z + (0.05 if z == 8.0 else -0.05))
			_b(BRICK, x + out * 0.09, 1.72, z, Vector3(0.18, 3.44, 0.46))
			_b(STONE, x + out * 0.11, 0.3, z, Vector3(0.22, 0.6, 0.54))
			_b(STONE, x + out * 0.11, 2.62, z, Vector3(0.22, 0.12, 0.54))
	for end: Array in [[0.15, Vector3.BACK], [43.85, Vector3.FORWARD]]:
		for x: float in [10.2, 21.8]:
			_blind_arch(Vector3(x, 0, end[0]), end[1], 1.25, 2.75, 0.7)
		# The south end's middle arch is a real one: it opens into the garage (see _garage_arch).
		if end[0] < 40.0:
			_blind_arch(Vector3(16, 0, end[0]), end[1], 2.1, 3.2, 1.1)
	_garage_arch()

## The archway from the hall into the garage, ringed and quoined like the shop doorways.
func _garage_arch() -> void:
	var half := GARAGE_OPENING.x * 0.5
	var rise := GARAGE_OPENING.y - GARAGE_SPRING
	_arch(Vector3(GARAGE_ARCH.x, GARAGE_SPRING, GARAGE.position.y), Vector3.RIGHT, half, rise, GARAGE_OPENING.y, 0.28, 0.3)
	for side: float in [-1.0, 1.0]:
		_quoins(Vector3(GARAGE_ARCH.x + side * (half + 0.14), 0, GARAGE.position.y), Vector3.RIGHT, GARAGE_SPRING, 0.38)

## A red extinguisher on a bracket.
func _extinguisher(at: Vector3, n: Vector3) -> void:
	var p := at + n * 0.11
	_pipe(p + Vector3(0, -0.26, 0), p + Vector3(0, 0.2, 0), 0.08, "pbr_metal_painted_red@aged")
	_pipe(p + Vector3(0, 0.2, 0), p + Vector3(0, 0.28, 0), 0.035)
	_pipe(p + Vector3(0, 0.27, 0), p + Vector3(0, 0.27, 0) + n * 0.12, 0.012)
	var plate := at + n * 0.012
	_b("pbr_metal_painted_black@aged", plate.x, plate.y, plate.z, Vector3(0.02, 0.5, 0.14) if absf(n.x) > 0.5 else Vector3(0.14, 0.5, 0.02))

## A coil of cable or hose hung over a peg.
func _coil(at: Vector3, n: Vector3, key := "pbr_rubber_black") -> void:
	var along := Vector3.UP.cross(n).normalized()
	for ring in 3:
		var radius := 0.2 - ring * 0.014
		var centre := at + n * (0.04 + ring * 0.028) + Vector3(0, -radius, 0)
		for i in 12:
			var a := TAU * i / 12.0
			var b := TAU * (i + 1) / 12.0
			_pipe(centre + along * sin(a) * radius + Vector3(0, cos(a) * radius, 0), centre + along * sin(b) * radius + Vector3(0, cos(b) * radius, 0), 0.014, key)
	_pipe(at + n * 0.01, at + n * 0.13, 0.018)

## Junction box with conduit running down to a socket and up to the service run.
func _wiring(at: Vector3, n: Vector3, up: float) -> void:
	var yaw := rad_to_deg(atan2(n.x, n.z))
	_k("kit_inst_junctionbox_015", at.x, at.z, yaw, at.y, false)
	_k("kit_inst_switch_009", at.x, at.z, yaw, at.y - 0.55, false)
	var wall := at + n * 0.03
	_pipe(wall + Vector3(0, -0.5, 0), wall + Vector3(0, 0.02, 0), 0.014, "pbr_steel_galvanised@aged")
	_pipe(wall + Vector3(0, 0.12, 0), wall + Vector3(0, up, 0), 0.014, "pbr_steel_galvanised@aged")

## Painted notices, lettered straight onto the brick.
func _stencil(text: String, at: Vector3, n: Vector3, size := 0.006) -> void:
	var label := Label3D.new()
	label.name = "Stencil"
	label.text = text
	label.font_size = 24
	label.pixel_size = size
	label.position = at + Vector3(0, at_y, 0)
	label.rotation_degrees.y = rad_to_deg(atan2(n.x, n.z))
	label.modulate = Color(0.86, 0.80, 0.62)
	label.outline_size = 1
	label.shaded = true
	label.double_sided = false
	root.get_node("PermanentWayfinding").add_child(label)

func _hall_fittings() -> void:
	var west := Vector3.RIGHT
	var east := Vector3.LEFT
	for spot: Array in [[true, 4.0, "S-01"], [true, 16.0, "S-02"], [true, 29.0, "S-04"], [false, 8.0, "S-05"], [false, 30.5, "S-07"]]:
		var n: Vector3 = west if spot[0] else east
		var x := _face(spot[0], spot[1] - 0.05) + n.x * 0.19
		_stencil(spot[2], Vector3(x, 1.75, spot[1]), n, 0.005)
	_extinguisher(Vector3(_face(true, 8.0) + 0.18, 1.1, 8.0), west)
	_extinguisher(Vector3(_face(true, 34.0) + 0.18, 1.1, 34.0), west)
	_extinguisher(Vector3(_face(false, 16.0) - 0.18, 1.1, 16.0), east)
	_extinguisher(Vector3(_face(false, 37.5) - 0.18, 1.1, 37.5), east)
	for spot: Array in [[true, 9.0], [true, 33.4], [true, 35.6], [true, 41.8], [false, 6.8], [false, 14.4], [false, 27.0], [false, 41.8]]:
		var n: Vector3 = west if spot[0] else east
		_wiring(Vector3(_face(spot[0], spot[1]), 1.9, spot[1]), n, 1.2)
	for spot: Array in [[true, 15.5], [true, 28.4], [true, 43.0], [false, 7.2], [false, 28.2], [false, 39.0]]:
		var n: Vector3 = west if spot[0] else east
		_coil(Vector3(_face(spot[0], spot[1]), 2.25, spot[1]), n, "pbr_rubber_black" if spot[1] < 20.0 else "pbr_fabric_tan@dirty")
	for spot: Array in [[true, 14.9], [true, 34.9], [false, 1.4], [false, 15.0], [false, 36.4]]:
		var n: Vector3 = west if spot[0] else east
		_k("kit_ind_duct_grille_060", _face(spot[0], spot[1]) + n.x * 0.01, spot[1], rad_to_deg(atan2(n.x, 0.0)), 2.75, false)
	# End walls: tie plates, signs and a muster board.
	for end: Array in [[0.16, Vector3.BACK], [43.84, Vector3.FORWARD]]:
		var n: Vector3 = end[1]
		for x: float in [8.7, 12.4, 19.6, 23.3]:
			for turn: float in [45.0, -45.0]:
				_b("pbr_steel_dark@rusted", x, 3.35 + (0.0 if turn > 0 else 0.004), end[0] + n.z * (0.02 if turn > 0 else 0.026), Vector3(0.36, 0.055, 0.02), Vector3(0, 0, turn))
		# Clear of the garage archway (x 13.9 to 18.1) on the south wall.
		_extinguisher(Vector3(14.9 if n.z > 0 else 9.5, 1.1, end[0]), n)
		_wiring(Vector3(17.7 if n.z > 0 else 10.2, 1.6, end[0]), n, 0.45)
	_stencil("MUSTER POINT", Vector3(12.9, 1.55, 0.17), Vector3.BACK)
	_stencil("NO NAKED FLAME", Vector3(20.6, 1.2, 43.83), Vector3.FORWARD)

func _upper_brickwork() -> void:
	for west: bool in [true, false]:
		var n := Vector3.RIGHT if west else Vector3.LEFT
		var face := 8.15 if west else 23.85
		for z: float in [4.0, 8.0, 12.0, 16.0, 24.0, 29.0, 34.0, 39.0]:
			_b(BRICK, face + n.x * 0.07, 1.6, z, Vector3(0.14, 3.2, 0.42))
			_b(STONE, face + n.x * 0.085, 2.62, z, Vector3(0.17, 0.12, 0.5))
			_b(STONE, face + n.x * 0.085, 0.16, z, Vector3(0.17, 0.32, 0.5))
		# Between the upper doors; no wall at 16-24 (stairwell and the gap facing it).
		for z: float in ([4.5, 30.4, 40.6, 43.0] if west else [4.5, 15.5, 24.7, 40.0]):
			_wiring(Vector3(face, 1.8, z), n, 1.3)
		for z: float in ([32.0, 37.2] if west else [8.5, 33.0]):
			_coil(Vector3(face, 2.1, z), n)
		_extinguisher(Vector3(face, 1.1, 28.3 if west else 12.5), n)
	for end: Array in [[0.15, Vector3.BACK], [43.85, Vector3.FORWARD]]:
		for x: float in [10.2, 21.8]:
			_blind_arch(Vector3(x, 0, end[0]), end[1], 1.25, 2.0, 0.75)
		_blind_arch(Vector3(16, 0, end[0]), end[1], 2.1, 2.5, 0.9)

# ------------------------------------------------------------- vaulted rooms

func _corridor() -> void:
	_vault(Vector3(36, 3.02, 20), Vector3.BACK, Vector3.RIGHT, 2.85, 0.71, 7.7)
	for x: float in [32.4, 34.5, 36.6, 38.7]:
		_voussoirs(Vector3(x, 2.8, 20), Vector3.BACK, 2.85, 0.7, 0.22, 0.3)
		for z: float in [17.21, 22.79]:
			_b(STONE, x, 2.72, z, Vector3(0.36, 0.16, 0.12))
	_extinguisher(Vector3(32.9, 1.1, 17.15), Vector3.BACK)
	_wiring(Vector3(37.4, 1.9, 22.85), Vector3.FORWARD, 0.75)
	_coil(Vector3(33.9, 2.2, 22.85), Vector3.FORWARD)
	_k("kit_ind_duct_grille_060", 35.6, 22.84, 180, 2.1, false)
	_stencil("SURFACE AIRLOCK\nCHECK SEALS", Vector3(36.0, 2.2, 22.84), Vector3.FORWARD, 0.005)

## Brick vaults over each bay; the 20 m medical bay takes four with ribs between.
func _shop_vaults() -> void:
	for shop: Node3D in root.get_node("Shops").get_children():
		if shop.get_meta("kind", "") != "shop":
			continue
		var rect: Rect2 = shop.get_meta("footprint")
		_open("Vault", 0, shop)
		var west := rect.position.x < 8
		var front := 8.0 if west else 24.0
		if shop.name in ["ArmsDealer", "Gunsmith", "Medical"]:
			front += -0.4 if west else 0.4
		var a := 0.15 if west else front + 0.15
		var b := front - 0.15 if west else 31.85
		var mid := (a + b) * 0.5
		var bays := 4 if rect.size.y > 10.0 else 1
		var width := (rect.size.y - 0.3) / bays
		for i in bays:
			var z := rect.position.y + 0.15 + width * (i + 0.5)
			_vault(Vector3(mid, 2.9, z), Vector3.BACK, Vector3.RIGHT, width * 0.5, 0.83, b - a)
			if i > 0:
				_voussoirs(Vector3(mid, 2.68, z - width * 0.5), Vector3.RIGHT, (b - a) * 0.5, 0.2, 0.2, 0.34)
		_dado(rect, west, front, "pbr_brick_%s@aged" % SHOP_PAINT[String(shop.name)])
		# Fittings by the door and on the back wall.
		var inside := Vector3.LEFT if west else Vector3.RIGHT
		var back := Vector3.RIGHT if west else Vector3.LEFT
		var door_z := rect.get_center().y
		var door_face := front + (-0.15 if west else 0.15)
		_wiring(Vector3(door_face, 1.7, door_z + 1.62), inside, 1.0)
		var wall := 0.15 if west else 31.85
		_k("kit_ind_duct_grille_060", wall + back.x * 0.01, rect.position.y + 0.75, rad_to_deg(atan2(back.x, 0.0)), 2.05, false)
		_coil(Vector3(wall, 2.3, rect.end.y - 0.55), back, "pbr_fabric_tan@dirty")
		_extinguisher(Vector3(door_face, 1.1, door_z - 1.62 if rect.size.y > 4.5 else door_z + 1.8), inside)
		_close()
		shop.get_node("Vault").set_meta("floor", 0)

## Painted lower walls with a steel rail along the top, broken at the doorway.
func _dado(rect: Rect2, west: bool, front: float, paint: String) -> void:
	var back := 0.15 if west else 31.85
	var door := front + (-0.15 if west else 0.15)
	var z0 := rect.position.y + 0.15
	var z1 := rect.end.y - 0.15
	var mid := rect.get_center().y
	# [start, end, direction into the room]; 1.54 clears the doorway's brick quoins.
	var runs := [
		[Vector2(back, z0), Vector2(back, z1), Vector2(1 if west else -1, 0)],
		[Vector2(back, z0), Vector2(door, z0), Vector2(0, 1)],
		[Vector2(back, z1), Vector2(door, z1), Vector2(0, -1)],
		[Vector2(door, z0), Vector2(door, mid - 1.54), Vector2(-1 if west else 1, 0)],
		[Vector2(door, mid + 1.54), Vector2(door, z1), Vector2(-1 if west else 1, 0)],
	]
	for run: Array in runs:
		var a: Vector2 = run[0]
		var b: Vector2 = run[1]
		var n: Vector2 = run[2]
		var c := (a + b) * 0.5
		var length := a.distance_to(b)
		var flat := absf(n.x) > 0.5
		for part: Array in [[paint, DADO * 0.5, DADO, 0.012], ["pbr_metal_painted_black@aged", DADO + 0.025, 0.05, 0.022]]:
			var deep: float = part[3]
			var at := c + n * (0.002 + deep * 0.5)
			_b(part[0], at.x, part[1], at.y, Vector3(deep, part[2], length) if flat else Vector3(length, part[2], deep))

func _quarters() -> void:
	_vault(Vector3(4, 2.9, 26.5), Vector3.BACK, Vector3.RIGHT, 2.35, 0.95, 7.7)
	for x: float in [2.7, 5.4]:
		_voussoirs(Vector3(x, 2.78, 26.5), Vector3.BACK, 2.35, 0.9, 0.18, 0.26)
	_blind_arch(Vector3(7.85, 0, 28.0), Vector3.LEFT, 0.42, 2.0, 0.22)
	_k("kit_ind_duct_grille_060", 0.16, 25.0, 90, 2.35, false)
	_wiring(Vector3(7.0, 1.6, 24.15), Vector3.BACK, 1.1)
	_wiring(Vector3(0.15, 1.45, 28.0), Vector3.RIGHT, 1.2)
	_coil(Vector3(7.85, 2.2, 24.9), Vector3.LEFT, "pbr_fabric_tan@dirty")
	_wall_shelf(Vector3(0.15, 1.75, 24.85), Vector3.RIGHT, 1.1, ["portable_radio", "photo_frame"])
	_wall_shelf(Vector3(0.15, 1.75, 28.15), Vector3.RIGHT, 1.1, ["food_box", "electric_kettle"])
	# A string of small bulbs over the bed.
	var previous := Vector3(0.22, 3.0, 24.7)
	for i in 8:
		var next := Vector3(0.22, 3.0 - sin(PI * (i + 1) / 9.0) * 0.12, 24.7 + 3.6 * (i + 1) / 8.0)
		_pipe(previous, next, 0.006, "pbr_rubber_black")
		_b("light_warm", next.x, next.y - 0.035, next.z, Vector3(0.028, 0.045, 0.028))
		previous = next

# ------------------------------------------------------------ wear and light

## Water down the brick under the services.
func _wall_stains() -> void:
	at_y = 0.0
	var spots := [
		["leak_stain", Vector3(13.5, 2.6, 0.15), Vector3.BACK, 1.6], ["drips", Vector3(18.6, 2.2, 43.85), Vector3.FORWARD, 1.8],
		["streaks", Vector3(8.15, 1.9, 6.4), Vector3.RIGHT, 1.5], ["drips_b", Vector3(8.15, 2.0, 41.8), Vector3.RIGHT, 1.4],
		["streaks", Vector3(23.85, 2.0, 7.0), Vector3.LEFT, 1.6], ["leak_stain", Vector3(24.25, 2.1, 29.0), Vector3.LEFT, 1.5],
		["drips", Vector3(0.15, 3.0, 18.4), Vector3.RIGHT, 2.2], ["leak_stain", Vector3(8.15, 6.2, 31.0), Vector3.RIGHT, 1.4],
		["drips_b", Vector3(23.85, 6.0, 31.0), Vector3.LEFT, 1.4], ["streaks", Vector3(35.5, 2.0, 22.85), Vector3.FORWARD, 1.5],
	]
	for spot: Array in spots:
		var n: Vector3 = spot[2]
		var size: float = spot[3]
		var decal := Decal.new()
		decal.name = "Seep"
		decal.texture_albedo = load("res://assets/textures/decals/%s.png" % spot[0])
		decal.transform = Transform3D(Basis(n.cross(Vector3.DOWN), n, Vector3.DOWN), spot[1])
		decal.size = Vector3(size, 0.16, size)
		decal.modulate.a = 0.8
		decal.normal_fade = 0.35
		decal.upper_fade = 0.15
		decal.lower_fade = 0.15
		decal.cull_mask = 1044479
		decal.distance_fade_enabled = true
		decal.distance_fade_begin = 32
		root.get_node("MaintenanceHistory").add_child(decal)

## Caged lamps on the pilasters under the balcony, and a soft lamp up into the vault.
func _warm_lamps() -> void:
	var parent: Node3D = root.get_node("Lighting")
	for spot: Array in [[true, 4.0], [true, 16.0], [true, 24.0], [true, 34.0], [false, 8.0], [false, 16.0], [false, 30.5], [false, 37.5]]:
		var west: bool = spot[0]
		var z: float = spot[1]
		var x := _face(west, z - 0.05) + (0.2 if west else -0.2)
		_practical(parent, "Pier_%d_%d" % [int(west), int(z)], Vector3(x, 2.15, z), LAMP, 0.9, 5.5, true, 90 if west else -90)
	# Upper walk beside the stairwell and the gap facing it: no wall, so the piers carry these.
	for x: float in [10.62, 21.38]:
		for z: float in [16.0, 24.0]:
			_practical(parent, "UpperPier_%d_%d" % [int(x), int(z)], Vector3(x, 6.05, z), LAMP, 1.6, 6.5, true, -90 if x < 16 else 90)
	for z: int in [5, 14, 23, 32, 40]:
		var up := OmniLight3D.new()
		up.name = "Uplight"
		up.position = Vector3(0, 0.55, 0)
		up.light_color = LAMP
		up.light_energy = 0.7
		up.omni_range = 7.0
		up.omni_attenuation = 1.2
		up.distance_fade_enabled = true
		up.distance_fade_begin = 35
		up.distance_fade_length = 10
		parent.get_node("Hall_%d" % z).add_child(up)
