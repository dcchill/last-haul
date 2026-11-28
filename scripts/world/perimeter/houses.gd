class_name HouseBuilder
extends RefCounted
## Suburban houses from four floor plans, built in house-local space (front wall at
## z = depth, facing +z) and rotated onto their lot.
##   bungalow  10 x 12, one storey: living, kitchen, two bedrooms, bath.
##   twostorey  9 x 11: stair along the west wall, three bedrooms upstairs.
##   ranch     16 x 10, L-shaped with an attached garage and a den (gun safe).
##   cape      12 x 12, two storeys with a front porch.
## Variants: normal, boarded (ground windows boarded), survivor (barricaded, stash,
## diary), burned (charred shell, no roof).

const WH := 2.8
const PLANS := {"bungalow": Vector2(10, 12), "twostorey": Vector2(9, 11), "ranch": Vector2(16, 10), "cape": Vector2(12, 12)}

var z: ZonePerimeter
var b: BuildingKit
var plan := "bungalow"
var variant := "normal"
var siding := "siding_white"
var roof := "shingle"
var inn := "plaster"
var W := 10.0
var D := 12.0
var rng := RandomNumberGenerator.new()
var rooms: Array = []
var floors := 1
## Kit-local points of interest.
var front_door := Vector3.ZERO
var living := Vector3.ZERO
## The first closed interior door (used by AI tests): {door: Door, inside: local, outside: local}
var test_door := {}

## center: footprint center (x, z). facing: direction the front door faces (n, s, e, w).
static func build(zone: ZonePerimeter, name: String, center: Vector2, facing: String, plan_: String, variant_ := "normal", siding_ := "siding_white", roof_ := "shingle", seed_ := 1) -> HouseBuilder:
	var h := HouseBuilder.new()
	h.z = zone
	h.plan = plan_
	h.variant = variant_
	h.siding = siding_ if variant_ != "burned" else "char"
	h.roof = roof_
	h.rng.seed = seed_
	var dims: Vector2 = PLANS[plan_]
	h.W = dims.x
	h.D = dims.y
	var rot := 0.0
	var pos := Vector2.ZERO
	match facing:
		"s":
			rot = 0.0
			pos = center - Vector2(h.W, h.D) * 0.5
		"n":
			rot = 180.0
			pos = center + Vector2(h.W, h.D) * 0.5
		"e":
			rot = 90.0
			pos = Vector2(center.x - h.D * 0.5, center.y + h.W * 0.5)
		_:
			rot = -90.0
			pos = Vector2(center.x + h.D * 0.5, center.y - h.W * 0.5)
	h.b = BuildingKit.new(zone, name, Vector3(pos.x, 0, pos.y), rot)
	h.b.frame_mat = "wood_dark" if variant_ != "burned" else "char"
	if variant_ == "burned":
		h.inn = "char"
		h.b.root.set_meta("thermal_ruin", true)  # roofless: no real shelter
	match plan_:
		"bungalow": h._bungalow()
		"twostorey": h._twostorey()
		"ranch": h._ranch()
		_: h._cape()
	h._dress()
	h.b.finish()
	var fp := Vector2(h.W if facing in ["n", "s"] else h.D, h.D if facing in ["n", "s"] else h.W)
	zone.bld(name, Rect2(center - fp * 0.5, fp))
	zone.keep_clear(Rect2(center - fp * 0.5, fp).grow(1.5))
	return h

func world(p: Vector3) -> Vector3:
	return b.root.transform * p

# ------------------------------------------------------------------ helpers

func _win_kind(f: int) -> int:
	# Boarded windows every n-th opening (0 = none).
	if variant in ["boarded", "survivor"] and f == 0:
		return 1
	if variant == "burned":
		return 0
	return 4 if rng.randf() < 0.4 else 0

func _ext_walls(y: float, f: int, front_ops: Array, back_ops: Array, west_ops: Array, east_ops: Array, avoid_x: Array, avoid_z: Array, x0 := 0.0, x1 := -1.0, z0 := 0.0, z1 := -1.0) -> void:
	if x1 < 0.0:
		x1 = W
	if z1 < 0.0:
		z1 = D
	var bk := _win_kind(f)
	Arch.facade_x(b, z1, x0, x1, y, WH, siding, inn, false, front_ops, avoid_x, 3.0, bk, 1.2)
	Arch.facade_x(b, z0, x0, x1, y, WH, siding, inn, true, back_ops, avoid_x, 3.0, bk, 1.2)
	Arch.facade_z(b, x0, z0, z1, y, WH, siding, inn, true, west_ops, avoid_z, 3.0, bk, 1.2)
	Arch.facade_z(b, x1, z0, z1, y, WH, siding, inn, false, east_ops, avoid_z, 3.0, bk, 1.2)

func _part_x(zc: float, a: float, c: float, y: float, ops: Array = []) -> void:
	b.wall_x(zc, a, c, y, WH, 0.12, inn, inn, ops, true)

func _part_z(xc: float, a: float, c: float, y: float, ops: Array = []) -> void:
	b.wall_z(xc, a, c, y, WH, 0.12, inn, inn, ops, true)

func _door(at: float, open := false) -> Dictionary:
	return Zone.door(at, 1.25, "wood", open)

func _rand_open() -> bool:
	return rng.randf() < 0.45

## Room record: walls on the rect edges; door positions are given in plan coordinates
## along the door wall (x for n/s walls, z for e/w walls).
func _room(x0: float, z0: float, x1: float, z1: float, recipe: String, y: float, door_wall: String, door_pos: float, door_w := 1.25, extra := [], keep := []) -> void:
	var r := Rect2(x0 + 0.17, z0 + 0.17, x1 - x0 - 0.34, z1 - z0 - 0.34)
	var ex := []
	for e in extra:
		var w: String = e[0]
		ex.append([w, float(e[1]) - (r.position.x if w in ["n", "s"] else r.position.y), e[2]])
	var at := door_pos - (r.position.x if door_wall in ["n", "s"] else r.position.y)
	rooms.append({"rect": r, "recipe": recipe, "y": y, "door_wall": door_wall, "door_at": at, "door_w": door_w, "extra_doors": ex, "keep": keep, "wall_h": WH})

func _roof(x0: float, z0: float, x1: float, z1: float, y: float, ridge_x: bool) -> void:
	if variant == "burned":
		# Collapsed roof: charred rafters and a few fallen boards.
		for i in 5:
			var t := (i + 0.5) / 5.0
			if ridge_x:
				b.mk.box("char", Vector3(lerpf(x0, x1, t), y + 0.6, (z0 + z1) * 0.5), Vector3(0.18, 0.18, (z1 - z0) * 0.9), 0.0, Vector3(0, 0, rng.randf_range(-20, 20)))
			else:
				b.mk.box("char", Vector3((x0 + x1) * 0.5, y + 0.6, lerpf(z0, z1, t)), Vector3((x1 - x0) * 0.9, 0.18, 0.18), 0.0, Vector3(rng.randf_range(-20, 20), 0, 0))
		return
	b.gable_roof(x0, z0, x1, z1, y, roof, siding, ridge_x)

# ------------------------------------------------------------------ plans

func _bungalow() -> void:
	b.slab(0, 0, W, D, 0.06, 0.1, "wood_floor" if variant != "burned" else "char")
	b.interior(true)
	# A short hall behind the living room serves both bedrooms and the bath.
	_part_x(4.5, 0, 6.5, 0, [_door(1.6, false), _door(4.6, _rand_open())])
	_part_x(6, 0, 6.5, 0, [Zone.gap(1.0, 2.6, 2.3)])
	_part_x(6, 6.5, W, 0)
	_part_z(4.0, 0, 4.5, 0)
	_part_z(6.5, 0, 6, 0, [_door(4.62, _rand_open())])
	_part_z(6.2, 6, D, 0, [Zone.gap(1.0, 2.2, 2.3)])
	b.interior(false)
	_ext_walls(0, 0, [_door(2.0, variant == "burned")], [], [], [Zone.door(8.6, 1.25, "wood", _rand_open())], [4.0, 6.2, 6.5], [4.5, 6.0])
	_roof(0, 0, W, D, WH, false)
	_room(0, 6, 6.2, D, "living", 0, "s", 2.0, 1.25, [["n", 1.0, 2.6], ["e", 7.0, 2.2]])
	_room(6.2, 6, W, D, "kitchen", 0, "w", 7.0, 2.2, [["e", 8.6, 1.25]])
	_room(0, 4.5, 6.5, 6, "hall", 0, "s", 1.0, 2.6)
	_room(0, 0, 4.0, 4.5, "bedroom", 0, "s", 1.6)
	_room(4.0, 0, 6.5, 4.5, "bath", 0, "s", 4.6)
	_room(6.5, 0, W, 6, "kids", 0, "w", 4.62)
	front_door = Vector3(2.6, 0, D + 1.2)
	living = Vector3(3.2, 0, 9.0)
	# Bedroom door is closed: AI door test.
	var bd: Door = b.doors[0]
	test_door = {"door": bd, "inside": Vector3(2.2, 0, 3.0), "outside": Vector3(2.2, 0, 8.0)}

## Two-storey plan, parametric in W and D (also used by the cape).
func _two_storey_core(cape: bool) -> void:
	var xp := snappedf(W * 0.55, 0.5)
	var zk := 4.0 if D < 11.5 else 4.5
	b.slab(0, 0, W, D, 0.06, 0.1, "wood_floor" if variant != "burned" else "char")
	# Stair along the west wall: bottom at z 6.0 (ground), top at z 1.6 (upper floor).
	b.interior(true)
	b.stairs(0.85, 6.0, 0.0, Vector3(0, 0, -1), 1.3, WH, 4.4, "wood", true)
	b.block("wood_dark", Vector3(0.85, 0.7, 2.7), Vector3(1.3, 1.4, 2.2))
	_part_z(xp, zk, D, 0, [Zone.gap(2.0, 2.0, 2.3)])
	# Behind the kitchen: a powder room off the living room, and a utility room
	# between the kitchen and the back door.
	var xu := xp + 1.7
	_part_z(xp, 0, zk, 0, [_door(1.4, _rand_open())])
	_part_z(xu, 0, zk, 0)
	_part_x(zk, xp, W, 0, [_door(2.2, _rand_open())])
	b.interior(false)
	_ext_walls(0, 0, [_door(2.6, variant == "burned")], [_door(W - 2.2, false)], [{"at": 1.4, "w": 4.8, "kind": "skip"}], [], [xp, xu], [zk])
	_room(0, 0, xp, D, "living", 0, "s", 2.6, 1.25, [["e", zk + 2.0, 2.0], ["e", 1.4, 1.25]], [Rect2(0.0, 1.4, 1.75, 6.0)])
	_room(xp, zk, W, D, "kitchen", 0, "w", zk + 2.0, 2.0, [["n", xp + 2.2, 1.25]])
	_room(xp, 0, xu, zk, "powder", 0, "w", 1.4, 1.25)
	_room(xu, 0, W, zk, "laundry", 0, "s", xp + 2.2, 1.25, [["n", W - 2.2, 1.25]])
	# Upper floor
	var y := WH
	Arch.slab_holes(b, Rect2(0, 0, W, D), [Rect2(0.15, 1.6, 1.45, 4.4)], y, 0.2, "wood_floor" if variant != "burned" else "char", inn)
	b.block("steel", Vector3(1.6, y + 0.5, 3.8), Vector3(0.05, 1.0, 4.4))
	b.block("steel", Vector3(0.88, y + 0.5, 6.0), Vector3(1.45, 1.0, 0.05))
	var zb1 := 4.0
	var zb2 := 6.5
	b.interior(true)
	_part_z(3.0, 0, D, y, [_door(2.0, _rand_open()), _door(4.6, _rand_open()), _door(6.7, _rand_open())])
	_part_x(zb1, 3.0, W, y)
	_part_x(zb2, 3.0, W, y)
	_part_x(8.0, 0, 3.0, y, [_door(0.8, _rand_open())])
	b.interior(false)
	_ext_walls(y, 1, [], [], [], [], [3.0], [zb1, zb2, 8.0])
	_room(3.0, 0, W, zb1, "bedroom", y, "w", 2.0)
	_room(3.0, zb1, W, zb2, "bath", y, "w", 4.6)
	_room(3.0, zb2, W, D, "den" if cape else "bedroom", y, "w", 6.7)
	_room(0, 8.0, 3.0, D, "kids", y, "n", 0.8)
	_roof(0, 0, W, D, 2 * WH, cape)
	front_door = Vector3(3.2, 0, D + 1.2)
	living = Vector3(xp * 0.6, 0, D - 2.5)
	floors = 2

func _twostorey() -> void:
	_two_storey_core(false)

func _cape() -> void:
	_two_storey_core(true)
	# Front porch with columns and a shallow roof.
	var pv := BuildingKit.new(b.root, "Porch", Vector3.ZERO)
	pv.slab(0.5, D, W - 0.5, D + 2.2, 0.06, 0.1, "wood")
	for x in [0.7, W * 0.5 - 1.5, W * 0.5 + 1.5, W - 0.7]:
		pv.column(x, D + 2.0, 0.06, 2.5, 0.16, "paint_white")
	pv.block(roof, Vector3(W * 0.5, 2.62, D + 1.1), Vector3(W - 0.6, 0.12, 2.5))
	pv.finish()

func _ranch() -> void:
	var MW := 11.0
	b.slab(0, 0, MW, D, 0.06, 0.1, "wood_floor" if variant != "burned" else "char")
	b.slab(MW, 1, W, D, 0.04, 0.08, "concrete")
	b.interior(true)
	# Bedroom hall between the living room and the sleeping wing.
	_part_x(3.9, 0, 6.5, 0, [_door(1.2, false), _door(4.7, _rand_open())])
	_part_x(5.1, 0, 6.5, 0, [Zone.gap(1.0, 2.6, 2.3)])
	_part_x(5.1, 6.5, MW, 0)
	_part_z(4.2, 0, 3.9, 0)
	_part_z(6.5, 0, 5.1, 0, [Zone.door(3.95, 1.1, "wood", _rand_open())])
	_part_z(6.5, 5.1, D, 0, [Zone.gap(1.0, 2.2, 2.3)])
	b.interior(false)
	var bk := _win_kind(0)
	# Main block exterior
	Arch.facade_x(b, D, 0, MW, 0, WH, siding, inn, false, [_door(2.5, variant == "burned")], [6.5], 3.0, bk, 1.2)
	Arch.facade_x(b, 0, 0, MW, 0, WH, siding, inn, true, [], [4.2, 6.5], 3.0, bk, 1.2)
	Arch.facade_z(b, 0, 0, D, 0, WH, siding, inn, true, [], [3.9, 5.1], 3.0, bk, 1.2)
	b.wall_z(MW, 0, D, 0, WH, 0.2, inn, siding, [_door(7.0, _rand_open())])
	# Garage
	b.wall_x(D, MW, W, 0, WH, 0.2, inn, siding, [Zone.gap(0.5, 4.0, 2.3)])
	b.wall_x(1, MW, W, 0, WH, 0.2, siding, inn, [])
	b.wall_z(W, 1, D, 0, WH, 0.2, inn, siding, [{"at": 3.0, "w": 1.2, "h": 1.2, "sill": 1.0, "kind": "window"}])
	_roof(0, 0, MW, D, WH, true)
	if variant != "burned":
		b.gable_roof(MW, 1, W, D, WH, roof, siding, false)
	_room(0, 5.1, 6.5, D, "living", 0, "s", 2.5, 1.25, [["n", 1.0, 2.6], ["e", 6.1, 2.2]])
	_room(6.5, 5.1, MW, D, "kitchen", 0, "w", 6.1, 2.2, [["e", 7.0, 1.25]])
	_room(0, 3.9, 6.5, 5.1, "hall", 0, "s", 1.0, 2.6)
	_room(0, 0, 4.2, 3.9, "bedroom", 0, "s", 1.2)
	_room(4.2, 0, 6.5, 3.9, "bath", 0, "s", 4.7)
	_room(6.5, 0, MW, 5.1, "den", 0, "w", 3.95, 1.1)
	_room(MW, 1, W, D, "garage", 0, "s", MW + 0.5, 4.0, [["w", 7.0, 1.25]])
	front_door = Vector3(3.1, 0, D + 1.2)
	living = Vector3(3.2, 0, 7.6)
	var bd: Door = b.doors[0]
	test_door = {"door": bd, "inside": Vector3(2.2, 0, 2.5), "outside": Vector3(2.2, 0, 7.5)}

# ------------------------------------------------------------------ dressing

func _dress() -> void:
	b.interior(true)
	var seed_base := rng.randi()
	for i in rooms.size():
		var rec: Dictionary = rooms[i]
		var recipe: String = rec.recipe
		if variant == "burned":
			recipe = "empty"
		if variant == "survivor" and recipe in ["living"]:
			recipe = "empty"
		var fl := Interiors.make(z, b, rec, float(rec.y), seed_base + i)
		fl.fill(recipe)
		if variant == "burned":
			fl.mark("scorch", 0.5, 0.5, 2.0)
			fl.deco_at("debris", 0.4, 0.6, 30.0, false)
		elif rng.randf() < 0.25:
			fl.mark(["blood", "stain", "drag"][rng.randi() % 3], 0.5, 0.5, 1.0)
	b.interior(false)
	# Search-and-rescue spray mark beside the front door.
	if variant != "burned":
		var marks := ["X\n9/14  0  2", "X\n9/15  1 DOA", "X\nNO ENTRY", "X\n9/14  0  0", "X\n9/16  INFECTED"]
		b.sign(marks[rng.randi() % marks.size()], Vector3(front_door.x + 1.3, 1.6, D + 0.16), 0, 0.3, Color(0.75, 0.12, 0.06))
	match variant:
		"survivor":
			var lv := Interiors.make(z, b, rooms[0], 0.0, seed_base + 99)
			lv.deco("mattress")
			lv.deco("cot")
			lv.loot("crate_mil", "Survivor Stash", "survivor_stash")
			lv.loot("crate", "Supply Boxes", "survivor_stash")
			lv.deco("boxes")
			z.record(b.root, living + Vector3(0.5, 0.03, 0.4), 30, "survivor_diary", "paper")
			b.furnish("barricade", Vector3(front_door.x, 0, D - 1.3), 0.0)
			var l := b.light(living + Vector3(0, 1.0, 0), Color(1.0, 0.7, 0.4), 0.9, 6.0, false, "")
			l.distance_fade_begin = 40.0
		"burned":
			z.ground_mark(world(Vector3(W * 0.5, 0.0, D * 0.5)), "scorch", 4.0)
			for i in 3:
				b.furnish("debris", Vector3(rng.randf_range(1, W - 1), 0.06, rng.randf_range(1, D - 1)), rng.randf_range(0, 360), false)
		_:
			pass
