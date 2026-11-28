class_name PerimeterStreets
extends RefCounted
## Road network for the Outbreak Perimeter: asphalt, curbs and sidewalks, markings,
## street furniture, parked and wrecked vehicles, the Avenue/Boulevard pileup and
## the two Avenue checkpoints (north and south extracts).
## East-west roads run continuously; north-south roads are cut where an east-west
## road crosses them, so asphalt never overlaps.

const SW := 3.0          # sidewalk width
const ROAD_TOP := 0.012
const WALK_TOP := 0.08   # low enough for the player capsule to step onto

## name, axis (0 = runs east-west, 1 = runs north-south), center line, from, to, width, major, sidewalks
const DEFS := [
	["North Road", 0, -172.0, -352.0, 333.0, 14.0, true, true],
	["Central Avenue", 1, 148.0, -212.0, 212.0, 18.0, true, true],
	["Boulevard", 0, 31.0, -352.0, 333.0, 16.0, true, true],
	["East Ring Road", 1, 327.0, -179.0, 182.0, 12.0, true, true],
	["Office Lane", 0, -82.0, 148.0, 327.0, 9.0, false, true],
	["City Street", 0, 140.0, 148.0, 327.0, 10.0, false, true],
	["Old County Road", 1, -328.0, -179.0, 31.0, 9.0, false, false],
	["West Lane", 0, -48.0, -328.0, -205.0, 8.0, false, false],
	["Elm Street", 0, 100.0, -331.0, 148.0, 8.0, false, true],
	["Birch Court", 0, 150.0, -331.0, 0.0, 8.0, false, true],
	["Maple Avenue", 1, -240.0, 31.0, 194.0, 8.0, false, true],
	["Oak Street", 1, -110.0, 31.0, 194.0, 8.0, false, true],
	["Cedar Loop", 1, 0.0, 100.0, 169.0, 8.0, false, true],
	["Cedar Loop", 1, 58.0, 100.0, 169.0, 8.0, false, true],
	["Cedar Loop", 0, 165.0, -4.0, 62.0, 8.0, false, true],
	["Campus Drive", 1, -40.0, 10.0, 31.0, 10.0, false, true],
	["Service Drive", 1, 70.0, -172.0, -146.0, 8.0, false, false],
]

var z: ZonePerimeter
var mk := MeshKit.new()
var body: StaticBody3D
var roads: Array = []
var junctions: Array = []
var root: Node3D

func _init(zone: ZonePerimeter) -> void:
	z = zone

func build() -> void:
	root = Node3D.new()
	root.name = "Streets"
	z.add_child(root)
	body = StaticBody3D.new()
	body.name = "StreetBody"
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta("surface", "concrete")
	body.set_meta("pen_resist", 9999.0)
	root.add_child(body)
	_layout()
	for r in roads:
		_asphalt(r)
		if r.walks:
			_sidewalks(r)
	for j in junctions:
		_junction_dressing(j)
	var mi := mk.build_instance(false)
	mi.name = "StreetMesh"
	root.add_child(mi)
	_street_furniture()
	_vehicles()
	_pileup()
	_north_checkpoint()
	_south_barricade()
	_edge_barricades()

# ------------------------------------------------------------------ layout

func _layout() -> void:
	for d in DEFS:
		var r := {"name": d[0], "axis": d[1], "c": d[2], "a0": d[3], "a1": d[4], "w": d[5], "major": d[6], "walks": d[7]}
		r.lo = r.c - r.w * 0.5
		r.hi = r.c + r.w * 0.5
		r.cuts = []
		roads.append(r)
	# Clip east-west roads that end inside a north-south road (T junctions).
	for x in roads:
		if x.axis != 0:
			continue
		for n in roads:
			if n.axis != 1 or not _spans(n, x.c):
				continue
			if x.a0 > n.lo and x.a0 < n.hi:
				x.a0 = n.hi
			if x.a1 > n.lo and x.a1 < n.hi:
				x.a1 = n.lo
	# Junctions and cuts in north-south roads.
	for x in roads:
		if x.axis != 0:
			continue
		for n in roads:
			if n.axis != 1:
				continue
			var x_over: bool = x.a0 <= n.hi + 0.01 and x.a1 >= n.lo - 0.01
			var z_over: bool = n.a0 <= x.hi and n.a1 >= x.lo
			if not (x_over and z_over):
				continue
			var full: bool = x.a0 <= n.lo + 0.01 and x.a1 >= n.hi - 0.01
			if full:
				n.cuts.append(Vector2(x.lo, x.hi))
			var j := {"rect": Rect2(n.lo, x.lo, n.w, x.w), "x": x, "n": n, "full": full}
			j.w = x.a0 < n.lo - 1.0
			j.e = x.a1 > n.hi + 1.0
			j.n_arm = n.a0 < x.lo - 1.0
			j.s_arm = n.a1 > x.hi + 1.0
			junctions.append(j)
	for r in roads:
		r.segments = _subtract(Vector2(r.a0, r.a1), r.cuts) if r.axis == 1 else [Vector2(r.a0, r.a1)]
		for s in r.segments:
			var rect := _rect(r, s.x, s.y, r.lo, r.hi)
			z.map_data.roads.append(rect)
			z.keep_clear(rect.grow(SW + 0.5) if r.walks else rect.grow(1.0))

func _spans(n: Dictionary, zc: float) -> bool:
	return n.a0 <= zc and n.a1 >= zc

## Rect (x, z) for a road-relative span: along [a0, a1], across [c0, c1].
func _rect(r: Dictionary, a0: float, a1: float, c0: float, c1: float) -> Rect2:
	if r.axis == 0:
		return Rect2(a0, c0, a1 - a0, c1 - c0)
	return Rect2(c0, a0, c1 - c0, a1 - a0)

func _subtract(span: Vector2, cuts: Array) -> Array:
	var out := [span]
	for c in cuts:
		var nxt := []
		for s in out:
			if c.y <= s.x or c.x >= s.y:
				nxt.append(s)
				continue
			if c.x > s.x + 0.01:
				nxt.append(Vector2(s.x, c.x))
			if c.y < s.y - 0.01:
				nxt.append(Vector2(c.y, s.y))
		out = nxt
	return out

func _slab(mat: String, rect: Rect2, y0: float, y1: float, collide := true) -> void:
	var c := Vector3(rect.get_center().x, (y0 + y1) * 0.5, rect.get_center().y)
	var s := Vector3(rect.size.x, y1 - y0, rect.size.y)
	mk.box(mat, c, s)
	if collide:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = s
		cs.shape = bs
		cs.position = c
		body.add_child(cs)

# ------------------------------------------------------------------ surfaces

func _asphalt(r: Dictionary) -> void:
	for s in r.segments:
		_slab("asphalt", _rect(r, s.x, s.y, r.lo, r.hi), -0.012, ROAD_TOP)
		# Markings, kept out of junction boxes.
		var marks := _subtract(s, _junction_spans(r))
		for m in marks:
			if m.y - m.x < 4.0:
				continue
			if r.name == "Central Avenue":
				# Planted median with curbs.
				_slab("concrete", _rect(r, m.x + 1.0, m.y - 1.0, r.c - 1.1, r.c + 1.1), ROAD_TOP, WALK_TOP)
				_slab("grass_dry", _rect(r, m.x + 1.2, m.y - 1.2, r.c - 0.9, r.c + 0.9), WALK_TOP, WALK_TOP + 0.004, false)
				for side in [-1.0, 1.0]:
					var e: float = r.c + side * (r.w * 0.5 - 0.6)
					_slab("road_line", _rect(r, m.x + 1.0, m.y - 1.0, e - 0.07, e + 0.07), ROAD_TOP, ROAD_TOP + 0.003, false)
			else:
				var n := int((m.y - m.x - 2.0) / 6.0)
				for i in n:
					var a: float = m.x + 1.0 + i * 6.0 + 1.8
					_slab("road_line", _rect(r, a, a + 2.4, r.c - 0.07, r.c + 0.07), ROAD_TOP, ROAD_TOP + 0.003, false)
				if r.major:
					for side in [-1.0, 1.0]:
						var e: float = r.c + side * (r.w * 0.5 - 0.5)
						_slab("road_line", _rect(r, m.x + 0.5, m.y - 0.5, e - 0.06, e + 0.06), ROAD_TOP, ROAD_TOP + 0.003, false)

## Spans along road `r` occupied by junction boxes.
func _junction_spans(r: Dictionary) -> Array:
	var out := []
	for j in junctions:
		var jr: Rect2 = j.rect
		if is_same(j.x, r):
			out.append(Vector2(jr.position.x - 0.5, jr.end.x + 0.5))
		elif is_same(j.n, r):
			out.append(Vector2(jr.position.y - 0.5, jr.end.y + 0.5))
	return out

func _sidewalks(r: Dictionary) -> void:
	for side in [-1, 1]:
		var c0: float = r.lo - SW if side < 0 else r.hi
		var c1: float = c0 + SW
		var cuts := []
		for o in roads:
			if o.axis == r.axis:
				continue
			if r.axis == 0:
				# Cut where a north-south road passes through this sidewalk strip.
				if o.a0 < c1 - 0.01 and o.a1 > c0 + 0.01 and o.lo < r.a1 and o.hi > r.a0:
					cuts.append(Vector2(o.lo, o.hi))
			else:
				# Cut around east-west roads (their sidewalks cover the corners).
				if o.a0 < c1 - 0.01 and o.a1 > c0 + 0.01 and o.lo < r.a1 and o.hi > r.a0:
					var ext: float = SW if o.walks else 0.0
					cuts.append(Vector2(o.lo - ext, o.hi + ext))
		var span := Vector2(r.a0, r.a1)
		for s in _subtract(span, cuts):
			if s.y - s.x < 0.6:
				continue
			_slab("sidewalk", _rect(r, s.x, s.y, c0, c1), 0.0, WALK_TOP)
			# Curb edge line toward the road.
			var ce: float = c1 - 0.15 if side < 0 else c0 + 0.15
			_slab("concrete", _rect(r, s.x, s.y, ce - 0.15, ce + 0.15), WALK_TOP - 0.002, WALK_TOP + 0.002, false)

func _junction_dressing(j: Dictionary) -> void:
	var jr: Rect2 = j.rect
	var x: Dictionary = j.x
	var n: Dictionary = j.n
	# Zebra crossings on each arm.
	var arms := []
	if j.w: arms.append(["w", x])
	if j.e: arms.append(["e", x])
	if j.n_arm: arms.append(["n", n])
	if j.s_arm: arms.append(["s", n])
	for a in arms:
		var r: Dictionary = a[1]
		var a0: float
		match a[0]:
			"w": a0 = jr.position.x - 3.6
			"e": a0 = jr.end.x + 0.6
			"n": a0 = jr.position.y - 3.6
			"s": a0 = jr.end.y + 0.6
		var k := 0.6
		while k < r.w - 0.6:
			_slab("paint_white", _rect(r, a0, a0 + 3.0, r.lo + k, r.lo + k + 0.5), ROAD_TOP, ROAD_TOP + 0.003, false)
			k += 1.0
	var both_major: bool = x.major and n.major
	if both_major:
		for corner in [Vector2(jr.position.x - 1.4, jr.position.y - 1.4), Vector2(jr.end.x + 1.4, jr.end.y + 1.4)]:
			z.prop(root, "traffic_light", Vector3(corner.x, WALK_TOP, corner.y), 45.0 if corner.x < jr.get_center().x else -135.0)
		for corner in [Vector2(jr.end.x + 1.4, jr.position.y - 1.4), Vector2(jr.position.x - 1.4, jr.end.y + 1.4)]:
			z.prop(root, "traffic_light", Vector3(corner.x, WALK_TOP, corner.y), -45.0 if corner.x > jr.get_center().x else 135.0)
	elif x.walks or n.walks:
		# Stop signs on the minor road's arms.
		var minor: Dictionary = n if x.major else x
		if is_same(minor, x):
			if j.w: z.prop(root, "stop_sign", Vector3(jr.position.x - 1.6, WALK_TOP, x.hi + 1.2), -90)
			if j.e: z.prop(root, "stop_sign", Vector3(jr.end.x + 1.6, WALK_TOP, x.lo - 1.2), 90)
		else:
			if j.n_arm: z.prop(root, "stop_sign", Vector3(n.lo - 1.2, WALK_TOP, jr.position.y - 1.6), 180)
			if j.s_arm: z.prop(root, "stop_sign", Vector3(n.hi + 1.2, WALK_TOP, jr.end.y + 1.6), 0)

## True when p (x, z) is within `m` meters of any junction box.
func near_junction(p: Vector2, m: float) -> bool:
	for j in junctions:
		if (j.rect as Rect2).grow(m).has_point(p):
			return true
	return false

# ------------------------------------------------------------------ furniture

func _street_furniture() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5150
	for rd in roads:
		if not rd.walks:
			continue
		var step := 34.0 if rd.major else 40.0
		var a: float = rd.a0 + step * 0.5
		var flip := false
		while a < rd.a1 - 4.0:
			flip = not flip
			var off: float = rd.lo - 0.5 if flip else rd.hi + 0.5
			var p := Vector2(a, off) if rd.axis == 0 else Vector2(off, a)
			if not near_junction(p, 6.0) and _on_walk(p):
				var rot: float
				if rd.axis == 0:
					rot = 0.0 if flip else 180.0
				else:
					rot = 90.0 if flip else -90.0
				z.prop(root, "streetlight" if rd.major else "utility_pole", Vector3(p.x, WALK_TOP, p.y), rot)
			# Hydrants, bins and manholes between the lamps.
			var q := Vector2(a + step * 0.5, rd.hi + 1.6) if rd.axis == 0 else Vector2(rd.lo - 1.6, a + step * 0.5)
			if not near_junction(q, 4.0) and _on_walk(q):
				var k := r.randf()
				if k < 0.3:
					z.prop(root, "hydrant", Vector3(q.x, WALK_TOP, q.y), r.randf_range(0, 360))
				elif k < 0.55:
					z.prop(root, "trash_can", Vector3(q.x, WALK_TOP, q.y), r.randf_range(0, 360))
				elif k < 0.7:
					z.prop(root, "trash_bags", Vector3(q.x, WALK_TOP, q.y), r.randf_range(0, 360), false)
			var mh := Vector2(a, rd.c + 2.0) if rd.axis == 0 else Vector2(rd.c + 2.5, a)
			if r.randf() < 0.4 and not near_junction(mh, 1.0) and rd.name != "Central Avenue":
				z.prop(root, "manhole", Vector3(mh.x, ROAD_TOP, mh.y), 0, false)
			a += step
	# Bus stops on the Avenue and Boulevard.
	for bs in [[Vector3(159.0, WALK_TOP, -120), -90], [Vector3(137.0, WALK_TOP, 80), 90], [Vector3(-150, WALK_TOP, 21.0), 0], [Vector3(60, WALK_TOP, 41.0), 180], [Vector3(250, WALK_TOP, 21.0), 0]]:
		z.prop(root, "bus_shelter", bs[0], bs[1])
		var bp: Vector3 = bs[0]
		var bn := Basis.from_euler(Vector3(0, deg_to_rad(float(bs[1])), 0))
		z.prop(root, "trash_can", bp + bn * Vector3(2.4, 0, 0.3), 0)
		z.loose(root, bp + bn * Vector3(0.6, 0.45, -0.2), "loose_valuable", 0.35)

func _on_walk(p: Vector2) -> bool:
	# Keeps street furniture off the asphalt.
	for r in roads:
		for s in r.segments:
			if _rect(r, s.x, s.y, r.lo, r.hi).grow(0.3).has_point(p):
				return false
	return true

# ------------------------------------------------------------------ vehicles

func _vehicles() -> void:
	# x, z, rot, kind, searchable
	var cars := [
		[-300, -168.5, 90, "car", true], [-222, -175.5, -95, "car_rust", false], [-150, -169, 80, "car_white", true],
		[-62, -176, -90, "car_burnt", false], [18, -168.5, 95, "car_red", true], [96, -175.5, -80, "car", true],
		[205, -169, 90, "car_green", true], [262, -176, -100, "car_rust", false], [300, -168.8, 92, "police_car", true],
		[143.5, -140, 180, "car_white", true], [152.5, -112, 5, "car_rust", false], [144, -60, 170, "car_red", true],
		[152, -20, 10, "car", true], [144, 8, 175, "car_burnt", false], [152.5, 70, 0, "car_green", true],
		[143.5, 118, 190, "car", true], [152, 165, 0, "car_rust", false],
		[-318, 35, 90, "car_rust", false], [-262, 27, -90, "car_white", true], [-175, 35.5, 85, "car", true],
		[-92, 26.5, -92, "car_red", true], [-12, 35, 95, "car_burnt", false], [64, 27, -88, "car_green", true],
		[222, 35, 90, "car", true], [288, 27, -90, "police_car", true],
		[180, -84.5, 90, "car", true], [240, -79.5, -90, "car_white", true], [300, -84.5, 90, "car_rust", false],
		[185, 137.5, 90, "car_red", true], [255, 142.5, -90, "car_green", true], [305, 137.5, 90, "car", false],
		[324, -120, 180, "car_white", true], [330, 20, 0, "car_rust", false], [324, 110, 175, "car", true],
		[-326, -120, 175, "car_rust", false], [-330, -70, 0, "car", true],
	]
	for c in cars:
		var pos := Vector3(c[0], ROAD_TOP, c[1])
		var kind: String = c[3]
		if c[4]:
			var label := "Police Cruiser" if kind == "police_car" else "Abandoned Car"
			z.container(root, kind, pos, c[2], label, "vehicle")
		else:
			z.prop(root, kind, pos, c[2])
		if kind == "car_burnt":
			z.ground_mark(pos, "scorch", 3.2)
		elif int(absf(c[0] * 7.0 + c[1] * 13.0)) % 3 == 0:
			z.ground_mark(pos + Vector3(0.6, 0, 1.0), "oil", 0.8)

# ------------------------------------------------------------------ set pieces

## Avenue x Boulevard: police roadblock overrun mid-evacuation. Brute territory.
func _pileup() -> void:
	var n := Node3D.new()
	n.name = "Pileup"
	root.add_child(n)
	z.prop(n, "bus", Vector3(149, ROAD_TOP, 30), 62)
	z.container(n, "police_car", Vector3(142, ROAD_TOP, 36.5), 22, "Police Cruiser", "vehicle")
	z.container(n, "police_car", Vector3(155.5, ROAD_TOP, 25), -35, "Police Cruiser", "weapon_crate")
	z.container(n, "ambulance", Vector3(142.5, ROAD_TOP, 24.5), 152, "Wrecked Ambulance", "ambulance")
	z.prop(n, "car_burnt", Vector3(153, ROAD_TOP, 37), 100)
	z.prop(n, "car_burnt", Vector3(162, ROAD_TOP, 28.5), 75)
	z.ground_mark(Vector3(153, 0, 37), "scorch", 3.5)
	z.ground_mark(Vector3(162, 0, 28.5), "scorch", 3.0)
	for jp in [[136.5, 44.5, 25], [139, 46, 25], [160, 18, 25], [157.5, 16.5, 25], [134, 26, 90], [134, 29, 90]]:
		z.prop(n, "jersey", Vector3(jp[0], WALK_TOP if absf(jp[0] - 148) > 9 else ROAD_TOP, jp[1]), jp[2])
	for cp in [Vector3(140, 0, 30), Vector3(141.5, 0, 31), Vector3(156, 0, 33), Vector3(150, 0, 21), Vector3(147, 0, 41)]:
		z.prop(n, "traffic_cone", cp + Vector3(0, ROAD_TOP, 0), z.rng.randf_range(0, 360), false)
	z.prop(n, "road_barrier", Vector3(147, ROAD_TOP, 43), 0)
	z.prop(n, "road_barrier", Vector3(150, ROAD_TOP, 19), 0)
	for bp in [Vector3(145, 0, 33), Vector3(146.2, 0, 34), Vector3(158, 0, 22)]:
		z.prop(n, "body_bag", bp + Vector3(0, ROAD_TOP, 0), z.rng.randf_range(0, 360), false)
	z.prop(n, "debris", Vector3(151, ROAD_TOP, 35), 30, false)
	z.prop(n, "debris", Vector3(138, ROAD_TOP, 22), 0, false)
	for bm in [Vector3(146, 0, 27), Vector3(152, 0, 33), Vector3(144, 0, 39)]:
		z.ground_mark(bm, "blood", 1.1)
	z.ground_mark(Vector3(150, 0, 38), "drag", 1.0, 80)
	z.loose(n, Vector3(146.5, ROAD_TOP + 0.05, 31.5), "loose_ammo", 0.7)
	z.loose(n, Vector3(157, ROAD_TOP + 0.05, 27), "loose_med", 0.5)
	z.poi("Avenue Pileup", Vector2(148, 31))
	z.landmarks["pileup"] = Vector3(148, 0, 41.5)
	z.landmarks["brute_street"] = Vector3(148, 0, 31)
	z.spawn(Vector3(148, 0, 31), ["brute"], "pileup", [], false, 22.0, 0.75)
	z.spawn(Vector3(140, 0, 50), ["runner"], "pileup", [], true, 0.0, 0.6)
	z.spawn(Vector3(158, 0, 12), ["runner"], "pileup", [], true, 0.0, 0.6)

## North end of the Avenue: the military checkpoint out of the perimeter.
func _north_checkpoint() -> void:
	var n := Node3D.new()
	n.name = "NorthCheckpoint"
	root.add_child(n)
	z.keep_clear(Rect2(118, -210, 60, 31))
	z.poi("North Avenue Checkpoint", Vector2(148, -198))
	# Jersey line across the road with a gated gap at x 144..152.
	var x := 125.0
	while x < 172.0:
		if x < 143.0 or x > 153.0:
			var top := WALK_TOP if (x > 136.0 and x < 139.0) or (x > 157.0 and x < 160.0) else (ROAD_TOP if x >= 139.0 and x <= 157.0 else 0.0)
			z.prop(n, "jersey", Vector3(x, top, -188), 90)
		x += 3.0
	z.prop(n, "boom_gate", Vector3(144.2, ROAD_TOP, -188.5), 0)
	z.prop(n, "booth", Vector3(161.5, 0, -192), -90)
	z.prop(n, "tent_mil", Vector3(129, 0, -199), 90)
	z.prop(n, "tent_mil", Vector3(167.5, 0, -200), -90)
	z.prop(n, "truck_box", Vector3(131, 0, -186.5), 95)
	for sp in [Vector3(140, ROAD_TOP, -194), Vector3(156, ROAD_TOP, -194), Vector3(134, 0, -205), Vector3(164, 0, -206)]:
		z.prop(n, "sandbags", sp, 0)
	z.prop(n, "floodlight", Vector3(137, WALK_TOP, -191), 200)
	z.prop(n, "floodlight", Vector3(159, WALK_TOP, -191), 160)
	var x2 := 120.0
	while x2 < 177.0:
		z.prop(n, "twall", Vector3(x2, 0, -208.6), 90)
		x2 += 1.5
	z.container(n, "crate_mil", Vector3(130, 0, -195.5), 0, "Military Crate", "weapon_crate")
	z.container(n, "crate_mil", Vector3(166, 0, -196.5), 90, "Supply Crate", "survivor_stash")
	z.prop(n, "cot", Vector3(127.5, 0, -200), 0)
	z.prop(n, "body_bag", Vector3(163, 0, -186), 80, false)
	var s := BuildingKit.new(n, "CheckpointSigns", Vector3.ZERO)
	s.sign("PERIMETER CHECKPOINT N-1\nMEDTAC CLEARANCE REQUIRED", Vector3(148, 2.6, -187.6), 0, 0.3, Color(0.9, 0.86, 0.78), "metal_red", Vector2(6.0, 1.0))
	s.finish()
	z.spawn(Vector3(148, 0, -183), ["runner"], "checkpoint", [Vector3(130, 0, -183), Vector3(166, 0, -183)], false, 0.0, 0.5)

## South end of the Avenue: two buses parked nose-to-tail across the road.
func _south_barricade() -> void:
	var n := Node3D.new()
	n.name = "SouthBarricade"
	root.add_child(n)
	z.keep_clear(Rect2(118, 180, 60, 30))
	z.poi("South Avenue Barricade", Vector2(148, 195))
	z.prop(n, "bus", Vector3(140.5, ROAD_TOP, 189.5), 86)
	z.prop(n, "bus", Vector3(156.5, ROAD_TOP, 190.5), 94)
	for jp in [Vector3(127, 0, 190), Vector3(130, 0, 190), Vector3(166, 0, 191), Vector3(169, 0, 191)]:
		z.prop(n, "jersey", jp, 90)
	z.prop(n, "sandbags", Vector3(147, ROAD_TOP, 185), 0)
	z.prop(n, "barricade", Vector3(135, 0, 186), 10)
	z.prop(n, "floodlight", Vector3(162, WALK_TOP, 186), 20)
	var x := 120.0
	while x < 177.0:
		z.prop(n, "twall", Vector3(x, 0, 208.6), 90)
		x += 1.5
	z.container(n, "crate_mil", Vector3(163, 0, 198), 0, "Abandoned Supplies", "survivor_stash")
	z.prop(n, "tent_mil", Vector3(132, 0, 200), 90)
	z.spawn(Vector3(148, 0, 176), ["runner"], "south barricade", [Vector3(140, 0, 176), Vector3(156, 0, 160)], false, 0.0, 0.5)

## Roads leaving the map west are walled off.
func _edge_barricades() -> void:
	for zc in [-172.0, 31.0]:
		var w: float = 14.0 if zc < 0 else 16.0
		var t := -w * 0.5 - SW
		while t <= w * 0.5 + SW:
			z.prop(root, "twall", Vector3(-346, 0, zc + t), 0)
			t += 1.5
		z.prop(root, "car_rust", Vector3(-341, ROAD_TOP, zc - 2), 70)
	# East Ring dead end at the south.
	for t in [-6.0, -3.0, 0.0, 3.0, 6.0]:
		z.prop(root, "jersey", Vector3(327 + t, ROAD_TOP, 181), 90)
