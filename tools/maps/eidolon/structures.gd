extends RefCounted
## One-off baked geometry that no floor plan describes: the underground switchback
## stair, the vehicle ramp trench, the skybridge, the parking deck and the company
## mark on the headquarters. All positions are world metres.

const L := preload("res://tools/maps/eidolon/layout.gd")
const Gen := preload("res://tools/maps/everglades/gen.gd")
const Mk := preload("res://tools/maps/eidolon/meshes.gd")
const ROOT := "res://scenes/maps/eidolon/"
const F := 0.06

## A practical: its fitting as furniture of `building`, and the light under it.
static func lamp(building: Node3D, node_name: String, at: Vector3, color: Color, energy: float, reach: float, fitting := "light_ceiling", flicker := false) -> void:
	var holder := Gen.group(building, "Fittings")
	if fitting != "":
		Gen.piece(holder, "map_furniture", node_name + "Fitting", Gen.at(at), {"kind": fitting, "solid": false})
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.light_indirect_energy = 8.0
	l.distance_fade_enabled = true
	l.distance_fade_begin = 55.0
	l.distance_fade_length = 15.0
	l.distance_fade_shadow = 25.0
	l.shadow_enabled = false
	l.position = at + Vector3(0, -0.4, 0)
	Gen.node(Gen.group(building, "Lights"), l, node_name)
	if flicker:
		var f := Node.new()
		f.set_script(load("res://scripts/world/flicker.gd"))
		Gen.node(l, f, "Flicker")

## A walkable ramp along X from `a` to `b` (surface points on its centre line):
## smooth collision, drawn as treads or as one slab.
static func ramp(shell: RefCounted, a: Vector3, b: Vector3, width: float, mat: String, preset: String, treads: bool, thick := 0.26) -> void:
	if a.x > b.x:
		var t := a
		a = b
		b = t
	var run := b.x - a.x
	var rise := b.y - a.y
	var length := Vector2(run, rise).length()
	var angle := rad_to_deg(atan2(rise, run))
	var normal := Basis.from_euler(Vector3(0, 0, deg_to_rad(angle))).y
	var mid := (a + b) * 0.5
	shell.collide(preset, mid - normal * thick * 0.5, Vector3(length + 0.03, thick, width), Vector3(0, 0, angle))
	if not treads:
		shell.box(mat, mid - normal * thick * 0.5, Vector3(length, thick, width), Vector3(0, 0, angle))
		return
	shell.box(mat, mid - normal * (thick * 0.5 + 0.1), Vector3(length, thick - 0.1, width - 0.05), Vector3(0, 0, angle))
	var steps := int(ceil(absf(rise) / 0.18))
	for i in steps:
		var x := a.x + (i + 0.5) * run / steps
		var y := a.y + (i + 0.5) * rise / steps
		shell.box(mat, Vector3(x, y - 0.045, mid.z), Vector3(run / steps + 0.02, 0.09, width - 0.1))

## A guard rail between two points, level or sloping along X or Z.
static func rail(shell: RefCounted, a: Vector3, b: Vector3, mat := "metal_black") -> void:
	var along_x := absf(b.x - a.x) > absf(b.z - a.z)
	var run := absf(b.x - a.x) if along_x else absf(b.z - a.z)
	var rise := b.y - a.y
	var length := Vector2(run, rise).length()
	var sign_ := signf(b.x - a.x) if along_x else signf(b.z - a.z)
	var angle := rad_to_deg(atan2(rise, run)) * sign_
	var rot := Vector3(0, 0, angle) if along_x else Vector3(-angle, 0, 0)
	var mid := (a + b) * 0.5
	var size := func(h: float, t: float) -> Vector3: return Vector3(length, h, t) if along_x else Vector3(t, h, length)
	shell.collide("metal", mid + Vector3(0, 0.55, 0), size.call(1.1, 0.08), rot)
	shell.box(mat, mid + Vector3(0, 1.08, 0), size.call(0.07, 0.07), rot)
	shell.box(mat, mid + Vector3(0, 0.58, 0), size.call(0.045, 0.045), rot)
	var n := maxi(1, int(run / 1.2))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		shell.box(mat, p + Vector3(0, 0.55, 0), Vector3(0.055, 1.1, 0.055))

# ------------------------------------------------------------------ underground stair

## Two flights in the shaft under the stair house: up east along the north side to a
## landing, then back west along the south side to the surface.
static func sub_stair(b: RefCounted) -> void:
	var s: RefCounted = b.shell
	var r: Rect2 = L.STAIR_HOUSE
	var west := 294.2
	var east := 306.0
	var low := L.SUB + F
	var half := L.SUB * 0.5 + F
	var north := Vector2(r.position.y + 0.15, 104.4)
	var south := Vector2(104.8, r.end.y - 0.15)
	ramp(s, Vector3(west, low, (north.x + north.y) * 0.5), Vector3(east, half, (north.x + north.y) * 0.5), north.y - north.x, "concrete", "floor", true)
	ramp(s, Vector3(east, half, (south.x + south.y) * 0.5), Vector3(west, F, (south.x + south.y) * 0.5), south.y - south.x, "concrete", "floor", true)
	s.solid("concrete", Vector3((east + r.end.x - 0.15) * 0.5, half - 0.13, r.get_center().y), Vector3(r.end.x - 0.15 - east, 0.26, r.size.y - 0.3), "floor")
	s.solid("concrete_panel", Vector3((west + east) * 0.5, L.SUB * 0.5 - 0.03, 104.6), Vector3(east - west, -L.SUB - 0.06, 0.38), "partition")
	rail(s, Vector3(east, half, 104.9), Vector3(west, F, 104.9))
	# the drop beside the head of the stair
	rail(s, Vector3(west - 0.08, F, r.position.y + 0.2), Vector3(west - 0.08, F, 104.75))
	lamp(b.root, "StairLow", Vector3(297.0, L.SUB + 3.4, 101.5), Color(1.0, 0.3, 0.18), 0.8, 10.0, "light_emergency", true)
	lamp(b.root, "StairMid", Vector3(309.5, -0.7, 104.6), Color(0.908, 0.938, 0.808), 0.7, 10.0, "", true)

# ------------------------------------------------------------------ the company mark

## The Eidolon mark (eidolon_logo_plain, 1200 px drawing) flat in the x/y plane.
static func mark(s: RefCounted, centre: Vector3, width: float, mat := "paint_white") -> void:
	var k := width / 1021.0
	var shapes := [
		[68, 1051, 470, 354, 510, 421, 548, 491, 385, 774, 224, 1053, 145, 1053],
		[284, 1050, 578, 540, 874, 1051, 578, 1051],
		[932, 1051, 608, 489, 686, 353, 886, 699, 1089, 1053, 1010, 1053],
		[578, 437, 501, 303, 579, 167, 645, 280, 658, 302, 620, 369, 581, 437],
	]
	for q: Array in shapes:
		var plan := PackedVector2Array()
		for i in range(0, q.size(), 2):
			plan.append(Vector2((q[i] - 578.0) * k, (610.0 - q[i + 1]) * k))
		var tris := Geometry2D.triangulate_polygon(plan)
		assert(not tris.is_empty())
		for i in range(0, tris.size(), 3):
			var pts := []
			for j in 3:
				pts.append(centre + Vector3(plan[tris[i + j]].x, plan[tris[i + j]].y, 0))
			s.mk.poly(mat, pts, Vector3(0, 0, 1))

static func sign_text(parent: Node3D, node_name: String, at: Vector3, text: String, height: float, color := Color(0.82, 0.84, 0.84), range_ := 160.0) -> void:
	var s: Label3D = (load(Gen.MAP + "map_sign.gd") as GDScript).new()
	s.text = text
	s.font_size = 64
	s.pixel_size = height / 64.0
	s.modulate = color
	s.outline_size = 0
	s.plate_size = Vector2.ZERO
	s.visibility_range_end = range_
	s.position = at
	Gen.node(parent, s, node_name)

## The fascia over the headquarters entrance, and the mark behind reception.
static func hq_sign(b: RefCounted) -> void:
	var s: RefCounted = b.shell
	s.box("metal_black", Vector3(140.0, 9.9, 171.34), Vector3(17.0, 3.3, 0.14))
	s.box("metal_galv", Vector3(140.0, 8.2, 171.36), Vector3(17.2, 0.1, 0.22))
	mark(s, Vector3(134.2, 9.9, 171.425), 3.1)
	sign_text(b.root, "Name", Vector3(142.4, 10.3, 171.43), "EIDOLON", 1.5)
	sign_text(b.root, "Line", Vector3(142.4, 9.0, 171.43), "SYSTEMS  REGIONAL HQ", 0.55)
	s.box("metal_black", Vector3(140.0, 2.45, 151.13), Vector3(5.4, 2.2, 0.05))
	mark(s, Vector3(138.2, 2.45, 151.17), 1.4)
	sign_text(b.root, "Inner", Vector3(141.1, 2.45, 151.18), "EIDOLON", 0.55, Color(0.82, 0.84, 0.84), 40.0)

# ------------------------------------------------------------------ vehicle ramp trench

static func trench(parent: Node3D) -> void:
	var s := Gen.Shell.new()
	var r: Rect2 = L.TRENCH
	var c := r.get_center()
	ramp(s, Vector3(r.position.x, L.SUB + F, c.y), Vector3(r.end.x, 0.006, c.y), r.size.y, "asphalt", "floor", false, 0.4)
	for k: float in [-1.0, 1.0]:
		var z := c.y + k * (r.size.y * 0.5 + 0.16)
		s.solid("concrete_panel", Vector3(c.x, (L.SUB - 0.4) * 0.5, z), Vector3(r.size.x, -L.SUB + 0.4, 0.3), "masonry")
		s.solid("concrete_dark", Vector3(c.x, 0.45, z + k * 0.006), Vector3(r.size.x, 0.9, 0.32), "masonry")
		# a yellow kerb at the foot of each wall
		ramp(s, Vector3(r.position.x, L.SUB + F + 0.14, c.y + k * (r.size.y * 0.5 - 0.2)), Vector3(r.end.x, 0.146, c.y + k * (r.size.y * 0.5 - 0.2)), 0.34, "warning_yellow", "floor", false, 0.14)
	# the headwall over the portal
	s.solid("concrete_panel", Vector3(r.position.x, -1.0, c.y), Vector3(0.34, 3.86, r.size.y), "masonry")
	s.box("warning_stripe", Vector3(r.position.x + 0.19, -2.72, c.y), Vector3(0.04, 0.4, r.size.y - 0.4))
	s.finish(parent, Mk.DIR + "eidolon_trench.res", "Trench")

# ------------------------------------------------------------------ skybridge and garage

static func _building(node_name: String, title: String, foot: Rect2) -> Node3D:
	var root: Node3D = (load(Gen.MAP + "map_building.gd") as GDScript).new()
	root.name = node_name
	root.map_title = title
	root.footprint = foot
	return root

static func _close(parent: Node3D, root: Node3D, s: RefCounted, key: String) -> void:
	s.finish(root, Mk.DIR + "eidolon_%s_mesh.res" % key)
	Gen.save_scene(root, ROOT + "buildings/%s.tscn" % key)
	root.free()
	parent.add_child((load(ROOT + "buildings/%s.tscn" % key) as PackedScene).instantiate())

## The enclosed glazed bridge between the first floors of the headquarters and R&D.
static func skybridge(parent: Node3D) -> void:
	var r: Rect2 = L.BRIDGE
	var root := _building("Skybridge", "", r)
	var s := Gen.Shell.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	var x0 := 199.001
	var x1 := 233.999
	var y := L.BRIDGE_Y + F
	var mid := (x0 + x1) * 0.5
	var c := r.get_center()
	s.solid("concrete_panel", Vector3(mid, y - 0.15, c.y), Vector3(x1 - x0, 0.3, r.size.y), "floor")
	s.box("lino", Vector3(mid, y + 0.004, c.y), Vector3(x1 - x0 - 0.1, 0.006, r.size.y - 0.4))
	s.solid("roof_felt", Vector3(mid, y + 2.95, c.y), Vector3(x1 - x0 - 0.32, 0.2, r.size.y + 0.2), "floor")
	for k: float in [-1.0, 1.0]:
		var z := c.y + k * (r.size.y * 0.5 - 0.1)
		s.solid("metal_galv", Vector3(mid, y + 0.5, z), Vector3(x1 - x0 - 0.3, 1.0, 0.18), "sheet")
		var bays := 14
		var w := (x1 - x0 - 0.3) / bays
		for i in bays + 1:
			s.box("metal_black", Vector3(x0 + 0.15 + i * w, y + 1.93, z), Vector3(0.1, 1.86, 0.2))
		for i in bays:
			var u := x0 + 0.15 + (i + 0.5) * w
			var roll := rng.randf()
			if roll < 0.55:
				s.solid("glass_dirty" if roll < 0.3 else "glass_blue", Vector3(u, y + 1.93, z), Vector3(w - 0.1, 1.84, 0.03), "sheet")
			elif roll < 0.75:
				s.box("glass_dirty", Vector3(u - w * 0.2, y + 1.15, z), Vector3(w * 0.4, 0.28, 0.025))
		# the truss under the deck
		s.box("rust", Vector3(mid, y - 0.85, z), Vector3(x1 - x0 - 0.2, 0.14, 0.14))
		for i in 10:
			var u := x0 + 0.2 + (i + 0.5) * (x1 - x0 - 0.4) / 10.0
			s.box("rust", Vector3(u, y - 0.575, z + k * 0.004), Vector3(3.5, 0.09, 0.09), Vector3(0, 0, 9.0 * (1 if i % 2 == 0 else -1)))
		for x: float in [204.6, 227.4]:
			s.solid("concrete_panel", Vector3(x, (y - 0.92) * 0.5 - 0.02, z), Vector3(0.55, y - 0.92 + 0.04, 0.55), "masonry")
	var room := Gen.piece(Gen.group(root, "Rooms"), "map_room", "Bridge", Gen.at(Vector3(mid, y, c.y)), {"size": Vector2(x1 - x0, r.size.y - 0.4), "recipe": "hall"})
	var n := 0
	for item: Array in [["sandbags", 214.0, 161.5, 0.0], ["sandbags", 219.5, 165.5, 0.0], ["chair", 216.6, 162.4, 40.0], ["boxes", 207.0, 165.2, 12.0], ["trash_bags", 228.0, 161.7, 0.0], ["cot", 222.5, 161.6, 90.0]]:
		n += 1
		Gen.piece(room, "map_furniture", "Item%d" % n, Gen.at(Vector3(item[1] - mid, 0, item[2] - c.y), item[3]), {"kind": item[0]})
	Gen.piece(room, "map_container", "Nest", Gen.at(Vector3(216.8 - mid, 0, 161.6 - c.y), 0.0), {"kind": "weapon_case", "label": "Sniper's Case", "table": "weapon_crate"})
	Gen.piece(room, "map_loose", "Rounds", Gen.at(Vector3(218.0 - mid, 0.05, 162.0 - c.y)), {"item": "loose_ammo", "chance": 0.7})
	Gen.piece(Gen.group(root, "Spawns"), "map_spawn", "Sniper", Gen.at(Vector3(215.2, y, 163.2)), {"kinds": PackedStringArray(["scavenger"]), "chance": 0.55, "area": "bridge"})
	lamp(root, "Emergency", Vector3(210.0, y + 2.8, 163.5), Color(1.0, 0.3, 0.18), 0.75, 9.0, "light_emergency", true)
	Gen.piece(Gen.group(root, "Landmarks"), "map_landmark", "Mid", Gen.at(Vector3(216.5, y, c.y)), {"id": "lm_bridge"})
	_close(parent, root, s, "bridge")

## An open parking deck: ground floor, one raised floor and the roof, joined by a
## vehicle ramp along the north side.
static func garage(parent: Node3D) -> void:
	var r: Rect2 = L.GARAGE
	var root := _building("Parking", "Parking Garage", r)
	var s := Gen.Shell.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 131
	var up := 3.4
	var ramps := [Rect2(240.0, 28.6, 22.0, 6.0), Rect2(268.0, 28.6, 22.0, 6.0)]
	var c := r.get_center()
	s.solid("concrete", Vector3(c.x, -0.07, c.y), Vector3(r.size.x, 0.26, r.size.y), "floor")
	for i in 2:
		var y := up * (i + 1)
		for p: Rect2 in preload("res://tools/maps/eidolon/shells.gd").minus(r, [ramps[i]]):
			var q := p.get_center()
			s.solid("concrete_panel", Vector3(q.x, y - 0.12, q.y), Vector3(p.size.x, 0.36, p.size.y), "floor")
		var h: Rect2 = ramps[i]
		ramp(s, Vector3(h.position.x, up * i + F, h.get_center().y), Vector3(h.end.x, y + F, h.get_center().y), h.size.y - 0.1, "concrete", "floor", false, 0.3)
		rail(s, Vector3(h.position.x + 5.0, y + F, h.end.y + 0.08), Vector3(h.end.x - 0.2, y + F, h.end.y + 0.08), "metal_yellow")
		rail(s, Vector3(h.position.x - 0.08, y + F, h.position.y + 0.1), Vector3(h.position.x - 0.08, y + F, h.end.y - 0.1), "metal_yellow")
		# spandrel walls round the edge
		for e: Array in [[Vector3(c.x, y + 0.55, r.position.y + 0.13), Vector3(r.size.x - 0.02, 1.0, 0.24)], [Vector3(c.x, y + 0.55, r.end.y - 0.13), Vector3(r.size.x - 0.02, 1.0, 0.24)],
				[Vector3(r.position.x + 0.13, y + 0.55, c.y), Vector3(0.24, 0.996, r.size.y - 0.52)], [Vector3(r.end.x - 0.13, y + 0.55, c.y), Vector3(0.24, 0.996, r.size.y - 0.52)]]:
			s.solid("concrete_panel", e[0], e[1], "masonry")
	for ix in 10:
		var x := r.position.x + 0.5 + ix * (r.size.x - 1.0) / 9.0
		for z: float in [r.position.y + 0.55, 40.5, 54.0, r.end.y - 0.55]:
			if ramps.any(func(h): return (h as Rect2).grow(0.6).has_point(Vector2(x, z))):
				continue
			s.solid("concrete_dark", Vector3(x, up * 0.5 - 0.15, z), Vector3(0.5, up - 0.34, 0.5), "masonry")
			s.solid("concrete_dark", Vector3(x, up * 1.5 - 0.15, z), Vector3(0.5, up - 0.34, 0.5), "masonry")
	# bay lines
	for level in 3:
		for ix in 30:
			var x := r.position.x + 3.0 + ix * 3.1
			if x > r.end.x - 2.0:
				break
			for z: float in [45.0, 63.0]:
				if rng.randf() < 0.85:
					s.box("road_line", Vector3(x, up * level + F + 0.005, z), Vector3(0.12, 0.004, 5.0))
	var rooms := Gen.group(root, "Rooms")
	for level in 2:
		# the parking floor south of the ramp strip
		var deck := Rect2(r.position.x + 0.5, 36.0, r.size.x - 1.0, r.end.y - 36.5)
		var rc := deck.get_center() - c
		var room := Gen.piece(rooms, "map_room", "Deck%d" % level, Gen.at(Vector3(deck.get_center().x, up * level + F, deck.get_center().y)), {"size": deck.size, "recipe": "garage"})
		var n := 0
		for ix in 30:
			var x := r.position.x + 4.55 + ix * 3.1
			if x > r.end.x - 4.0:
				break
			for z: float in [45.2, 63.2]:
				if rng.randf() > 0.34:
					continue
				n += 1
				var kind: String = ["car_rust", "car_rust", "car", "car_burnt"][rng.randi() % 4]
				Gen.piece(room, "map_furniture", "Car%d" % n, Gen.at(Vector3(x - c.x - rc.x, 0, z - c.y - rc.y), (0.0 if rng.randf() < 0.7 else 180.0) + rng.randf_range(-7, 7)), {"kind": kind})
		var loot := [["pickup_truck", 250.0, 53.5, 6.0, "Abandoned Pickup", "vehicle"], ["delivery_van", 306.0, 54.0, -4.0, "Courier Van", "vehicle"]] if level == 0 else [["crate", 322.0, 35.0, 15.0, "Hoarded Crate", "survivor_stash"], ["tool_box", 236.5, 60.0, 90.0, "Attendant's Toolbox", "tool_kit"]]
		for item: Array in loot:
			Gen.piece(room, "map_container", "Loot%s" % item[0], Gen.at(Vector3(item[1] - c.x - rc.x, 0, item[2] - c.y - rc.y), item[3]), {"kind": item[0], "label": item[4], "table": item[5]})
		for item: Array in [["jersey", 264.0, 38.0, 90.0], ["traffic_cone", 238.0, 36.0, 0.0], ["debris", 296.0, 33.0, 30.0], ["trash_bags", 330.0, 66.0, 0.0], ["booth", 328.0, 40.0, 0.0] if level == 0 else ["pallet_stack", 296.0, 55.0, 12.0]]:
			Gen.piece(room, "map_furniture", "Item%s" % item[0], Gen.at(Vector3(item[1] - c.x - rc.x, 0, item[2] - c.y - rc.y), item[3]), {"kind": item[0]})
		for i in 3:
			lamp(root, "Deck%dLamp%d" % [level, i], Vector3(252.0 + i * 31.0, up * (level + 1) - 0.36, 54.0), Color(0.908, 0.938, 0.808), 0.55, 12.0, "light_ceiling" if (i + level) % 3 else "light_ceiling_off", i == 1)
	var spawns := Gen.group(root, "Spawns")
	Gen.piece(spawns, "map_spawn", "Ground", Gen.at(Vector3(296.0, F, 53.0)), {"kinds": PackedStringArray(["drifter"]), "chance": 0.65, "area": "garage"})
	Gen.piece(spawns, "map_spawn", "Upper", Gen.at(Vector3(252.0, up + F, 54.0)), {"kinds": PackedStringArray(["stalker"]), "chance": 0.45, "area": "garage"})
	mark(s, Vector3(274.0, up + 0.55, r.end.y + 0.012), 0.85, "paint_white")
	sign_text(root, "Name", Vector3(280.6, up + 0.56, r.end.y + 0.014), "EIDOLON PARKING", 0.62, Color(0.8, 0.82, 0.8), 90.0)
	var lm := Gen.group(root, "Landmarks")
	Gen.piece(lm, "map_landmark", "Top", Gen.at(Vector3(310.0, up * 2.0 + F, 55.0)), {"id": "lm_garage_roof"})
	_close(parent, root, s, "garage")
