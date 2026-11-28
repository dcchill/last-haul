class_name Neighborhood
extends RefCounted
## The quarantined neighborhood (x -331..118, z 47..196): 24 houses on Elm Street,
## Birch Court and the Cedar Loop, the quarantine fence with checkpoints at Maple
## and Oak, the central green, and the storm-drain culvert outside the west fence.
## Also the west rural strip: three farmhouses and the old ballfield.

const FX0 := -331.0
const FX1 := 118.0
const FZ0 := 47.0
const FZ1 := 196.0

## name, center x, center z, facing, plan, variant, siding, roof, front yard, back yard, lot width
const LOTS := [
	["12 Elm St", -312.0, 81.0, "s", "ranch", "normal", "siding_white", "shingle", 7.0, 24.0, 22.0],
	["18 Elm St", -275.0, 80.0, "s", "bungalow", "normal", "siding_blue", "shingle_brown", 7.0, 24.0, 18.0],
	["40 Elm St", -212.0, 80.5, "s", "twostorey", "normal", "siding_yellow", "shingle", 7.0, 24.0, 18.0],
	["44 Elm St", -172.0, 80.0, "s", "cape", "normal", "siding_grey", "shingle_red", 7.0, 24.0, 20.0],
	["48 Elm St", -135.0, 80.0, "s", "bungalow", "boarded", "siding_green", "shingle", 7.0, 24.0, 18.0],
	["70 Elm St", -78.0, 81.0, "s", "ranch", "normal", "siding_white", "shingle_brown", 7.0, 24.0, 22.0],
	["76 Elm St", -30.0, 80.5, "s", "twostorey", "burned", "siding_blue", "shingle", 7.0, 24.0, 18.0],
	["90 Elm St", 30.0, 80.0, "s", "bungalow", "normal", "siding_yellow", "shingle_red", 7.0, 24.0, 18.0],
	["96 Elm St", 80.0, 80.0, "s", "cape", "normal", "siding_white", "shingle", 7.0, 24.0, 20.0],
	["13 Elm St", -300.0, 117.5, "n", "twostorey", "normal", "siding_grey", "shingle_brown", 5.0, 3.0, 18.0],
	["41 Elm St", -200.0, 118.0, "n", "bungalow", "boarded", "siding_white", "shingle", 5.0, 3.0, 18.0],
	["45 Elm St", -150.0, 117.0, "n", "ranch", "normal", "siding_yellow", "shingle", 5.0, 3.0, 22.0],
	["71 Elm St", -60.0, 118.0, "n", "cape", "normal", "siding_blue", "shingle_red", 5.0, 3.0, 20.0],
	["2 Birch Ct", -290.0, 134.0, "s", "bungalow", "normal", "siding_green", "shingle_brown", 3.0, 3.0, 16.0],
	["6 Birch Ct", -175.0, 134.5, "s", "twostorey", "normal", "siding_white", "shingle", 3.0, 3.0, 16.0],
	["10 Birch Ct", -75.0, 134.0, "s", "bungalow", "normal", "siding_grey", "shingle_red", 3.0, 3.0, 16.0],
	["1 Birch Ct", -315.0, 166.0, "n", "cape", "normal", "siding_yellow", "shingle", 3.0, 22.0, 20.0],
	["3 Birch Ct", -275.0, 165.5, "n", "twostorey", "survivor", "siding_blue", "shingle_brown", 3.0, 22.0, 18.0],
	["5 Birch Ct", -200.0, 165.0, "n", "ranch", "normal", "siding_white", "shingle", 3.0, 22.0, 22.0],
	["7 Birch Ct", -160.0, 166.0, "n", "bungalow", "normal", "siding_green", "shingle_red", 3.0, 22.0, 18.0],
	["9 Birch Ct", -85.0, 165.5, "n", "twostorey", "normal", "siding_grey", "shingle", 3.0, 22.0, 18.0],
	["11 Birch Ct", -40.0, 165.0, "n", "ranch", "normal", "siding_yellow", "shingle_brown", 3.0, 22.0, 22.0],
	["2 Cedar Loop", 76.0, 120.0, "w", "bungalow", "normal", "siding_white", "shingle", 5.0, 30.0, 16.0],
	["4 Cedar Loop", 75.5, 145.0, "w", "twostorey", "boarded", "siding_blue", "shingle_red", 5.0, 30.0, 16.0],
]

var z: ZonePerimeter
var pv: Paver
var root: Node3D
var houses: Array = []

func _init(zone: ZonePerimeter) -> void:
	z = zone

func build() -> void:
	root = Node3D.new()
	root.name = "Neighborhood"
	z.add_child(root)
	pv = Paver.new(root, "NeighborhoodPaving")
	z.poi("Quarantined Neighborhood", Vector2(-150, 60))
	for i in LOTS.size():
		_lot(LOTS[i], i)
	_fence()
	_checkpoint(-240.0, "MAPLE")
	_checkpoint(-110.0, "OAK")
	_east_gap()
	_green()
	_drain()
	_ballfield()
	_farms()
	_spawns()
	NeighborhoodDressing.new(z, root).build(houses)
	pv.finish()

# ------------------------------------------------------------------ lots

static func _axes(facing: String) -> Array:
	# [right (house local +x), front]
	match facing:
		"s": return [Vector2(1, 0), Vector2(0, 1)]
		"n": return [Vector2(-1, 0), Vector2(0, -1)]
		"e": return [Vector2(0, -1), Vector2(1, 0)]
		_: return [Vector2(0, 1), Vector2(-1, 0)]

static func _facing_rot(facing: String) -> float:
	match facing:
		"s": return 0.0
		"n": return 180.0
		"e": return 90.0
		_: return -90.0

func _lot(l: Array, idx: int) -> void:
	var c := Vector2(l[1], l[2])
	var facing: String = l[3]
	var plan: String = l[4]
	var variant: String = l[5]
	var h := HouseBuilder.build(z, String(l[0]), c, facing, plan, variant, l[6], l[7], 4100 + idx * 17)
	houses.append(h)
	var ax := _axes(facing)
	var r: Vector2 = ax[0]
	var f: Vector2 = ax[1]
	var W := h.W
	var D := h.D
	var yf: float = l[8]
	var yb: float = l[9]
	var lw: float = l[10]
	var rot := _facing_rot(facing)
	var at := func(u: float, v: float) -> Vector3:
		var p := c + r * u + f * v
		return Vector3(p.x, 0, p.y)
	var rr := RandomNumberGenerator.new()
	rr.seed = 9300 + idx
	# Driveway beside the house (in front of the ranch garage).
	var du0 := W * 0.5 + 0.6
	var du1 := du0 + 3.0
	if plan == "ranch":
		du0 = 3.5
		du1 = 7.5
	_rect_slab("concrete", at.call(du0, D * 0.5), at.call(du1, D * 0.5 + yf))
	# Front walk
	var fu := h.front_door.x - W * 0.5
	_rect_slab("concrete", at.call(fu - 0.6, D * 0.5), at.call(fu + 0.6, D * 0.5 + yf))
	# Car on the driveway, or along the side of the house when the yard is shallow.
	if variant != "burned" and rr.randf() < 0.7:
		var kinds := ["car", "car_white", "car_red", "car_green", "car_rust"]
		var kind: String = kinds[rr.randi() % kinds.size()]
		var cp: Vector3
		if plan == "ranch":
			cp = at.call((du0 + du1) * 0.5, D * 0.5 + yf * 0.5 + 0.4) if yf >= 5.0 else Vector3.INF
		elif yf >= 5.0:
			cp = at.call((du0 + du1) * 0.5, D * 0.5 + yf * 0.5)
		else:
			cp = at.call((du0 + du1) * 0.5, D * 0.5 - 2.6)
		var crot := rot + (180.0 if rr.randf() < 0.5 else 0.0)
		if cp == Vector3.INF:
			pass
		elif idx % 3 == 0:
			z.container(root, kind, cp + Vector3(0, Paver.TOP, 0), crot, "Family Car", "vehicle")
		else:
			z.prop(root, kind, cp + Vector3(0, Paver.TOP, 0), crot)
	elif variant == "burned":
		z.prop(root, "car_burnt", at.call((du0 + du1) * 0.5, D * 0.5 + minf(yf, 5.0) * 0.5), rot + 10)
	# Mailbox and picket fence on the front line, with gaps for the walk and driveway.
	z.prop(root, "mailbox", at.call(du0 - 0.7, D * 0.5 + yf - 0.5), rot)
	if yf >= 4.0:
		var u := -lw * 0.5 + 1.5
		while u < lw * 0.5 - 1.4:
			var clear_walk := absf(u - fu) < 2.4
			var clear_drive := u > du0 - 1.6 and u < du1 + 1.6
			if not clear_walk and not clear_drive:
				z.prop(root, "picket_fence", at.call(u, D * 0.5 + yf - 0.35), rot)
			u += 3.0
	# Side hedge and front bushes.
	if rr.randf() < 0.6:
		var side := -1.0 if rr.randf() < 0.5 else 1.0
		var hu := side * (lw * 0.5 - 0.6)
		if hu < du1 + 1.0 and hu > du0 - 1.0:
			hu = -lw * 0.5 + 0.6
		for k in 3:
			var hv := D * 0.5 - 1.5 - k * 3.0
			z.prop(root, "hedge", at.call(hu, hv), rot + 90.0)
	for k in 2:
		z.prop(root, "bush", at.call(-W * 0.5 + 1.0 + k * 2.2, D * 0.5 + 0.8), rr.randf_range(0, 360), false, 0.8)
	# Back yard
	if yb > 8.0:
		var shed_p: Vector3 = at.call(-W * 0.5 + 1.8, -D * 0.5 - yb + 3.0)
		if rr.randf() < 0.6:
			if idx % 2 == 0:
				z.container(root, "shed", shed_p, rot + 180.0, "Garden Shed", "tool_cabinet")
			else:
				z.prop(root, "shed", shed_p, rot + 180.0)
		if rr.randf() < 0.35:
			z.prop(root, "swing_set", at.call(W * 0.5 - 1.5, -D * 0.5 - yb * 0.45), rot)
		if rr.randf() < 0.5:
			z.prop(root, "lawn_chair", at.call(0.5, -D * 0.5 - 3.0), rot + 160.0)
			z.prop(root, "lawn_chair", at.call(1.6, -D * 0.5 - 3.2), rot + 200.0)
		for k in 2 + rr.randi() % 2:
			var tp: Vector3 = at.call(rr.randf_range(-lw * 0.5 + 2, lw * 0.5 - 2), -D * 0.5 - rr.randf_range(6.0, yb - 2.0))
			z.prop(root, "tree_oak", tp, rr.randf_range(0, 360), true, rr.randf_range(0.8, 1.1))
	z.prop(root, "trash_bags", at.call(du1 + 0.6, D * 0.5 - 0.5), rr.randf_range(0, 360), false)
	if rr.randf() < 0.3:
		z.ground_mark(at.call(fu, D * 0.5 + 1.5), "blood", 0.9)
	var lot_rect := _rect_of(at.call(-lw * 0.5, -D * 0.5 - yb), at.call(lw * 0.5, D * 0.5 + yf))
	z.keep_clear(lot_rect)
	if idx == 1:
		z.landmarks["ai_door"] = h.world(h.test_door.door.position + Vector3(0.62, 0, 0))
		z.landmarks["ai_door_inside"] = h.world(h.test_door.inside)
		z.landmarks["ai_door_outside"] = h.world(h.test_door.outside)
	z.landmarks["house_%d" % idx] = h.world(h.living)
	if h.floors > 1:
		z.landmarks["house_%d_up" % idx] = h.world(Vector3(2.3, HouseBuilder.WH, 1.0))

func _rect_of(a: Vector3, b: Vector3) -> Rect2:
	return Rect2(minf(a.x, b.x), minf(a.z, b.z), absf(b.x - a.x), absf(b.z - a.z))

func _rect_slab(mat: String, a: Vector3, b: Vector3) -> void:
	var r := _rect_of(a, b)
	if r.size.x > 0.05 and r.size.y > 0.05:
		pv.slab(mat, r, 0.03)

# ------------------------------------------------------------------ fence and checkpoints

func _fence() -> void:
	var segs := [
		[Vector2(FX0, FZ0), Vector2(-247, FZ0)], [Vector2(-233, FZ0), Vector2(-117, FZ0)], [Vector2(-103, FZ0), Vector2(FX1, FZ0)],
		[Vector2(FX1, FZ0), Vector2(FX1, 93)], [Vector2(FX1, 107), Vector2(FX1, FZ1)],
		[Vector2(FX0, FZ1), Vector2(-61.5, FZ1)], [Vector2(-58.5, FZ1), Vector2(FX1, FZ1)],
		[Vector2(FX0, FZ0), Vector2(FX0, 178)], [Vector2(FX0, 181), Vector2(FX0, FZ1)],
	]
	for s in segs:
		z.fence_line(s[0], s[1])
	z.prop(root, "fence_cut", Vector3(FX0, 0, 179.5), 90, false)
	for x in [-300.0, -180.0, -60.0, 60.0]:
		var s := BuildingKit.new(root, "FenceSign", Vector3.ZERO)
		s.sign("QUARANTINE ZONE 3\nRESIDENTS MAY NOT LEAVE", Vector3(x, 1.6, FZ0 - 0.12), 180, 0.22, Color(0.1, 0.1, 0.1), "warning_yellow", Vector2(2.6, 0.6))
		s.finish()
	z.keep_clear(Rect2(FX0 - 1, FZ0 - 1, FX1 - FX0 + 2, 2))
	z.keep_clear(Rect2(FX0 - 1, FZ1 - 1, FX1 - FX0 + 2, 2))
	z.keep_clear(Rect2(FX0 - 1, FZ0, 2, FZ1 - FZ0))
	z.keep_clear(Rect2(FX1 - 1, FZ0, 2, FZ1 - FZ0))

func _checkpoint(x: float, label: String) -> void:
	var n := Node3D.new()
	n.name = "Checkpoint" + label.capitalize()
	root.add_child(n)
	var top := PerimeterStreets.ROAD_TOP
	z.prop(n, "boom_gate", Vector3(x - 3.8, top, FZ0 + 0.4), 0)
	z.prop(n, "booth", Vector3(x + 9.5, 0, FZ0 + 4.0), -90)
	z.prop(n, "jersey", Vector3(x - 2.0, top, FZ0 - 4.0), 90)
	z.prop(n, "jersey", Vector3(x + 2.0, top, FZ0 + 6.0), 90)
	for t in [-10.0, -11.5, -13.0, 10.0, 11.5, 13.0]:
		z.prop(n, "twall", Vector3(x + t, 0, FZ0), 90)
	z.prop(n, "sandbags", Vector3(x + 8.0, 0, FZ0 - 3.0), 0)
	z.prop(n, "floodlight", Vector3(x - 8.5, 0, FZ0 + 2.0), 150)
	z.prop(n, "tent_mil", Vector3(x - 14.0, 0, FZ0 + 8.0), 0)
	z.container(n, "crate_mil", Vector3(x - 11.5, 0, FZ0 + 5.0), 0, "Checkpoint Crate", "weapon_crate" if label == "OAK" else "survivor_stash")
	z.prop(n, "body_bag", Vector3(x + 6.0, 0, FZ0 + 7.0), 80, false)
	z.ground_mark(Vector3(x + 1.0, 0, FZ0 + 2.0), "blood", 1.2)
	var s := BuildingKit.new(n, "CheckpointSign", Vector3.ZERO)
	s.sign("CHECKPOINT %s — QUARANTINE ZONE 3" % label, Vector3(x + 9.0, 2.8, FZ0 - 0.3), 180, 0.3, Color(0.9, 0.86, 0.78), "metal_red", Vector2(5.4, 0.6))
	s.finish()
	if label == "MAPLE":
		# Pinned to the booth's south wall, facing into the neighborhood.
		z.record(n, Vector3(x + 9.5, 0.65, FZ0 + 5.14), 0, "quarantine_notice", "board")
	z.poi("%s Checkpoint" % label.capitalize(), Vector2(x, FZ0))
	z.landmarks["checkpoint_" + label.to_lower()] = Vector3(x, 0, FZ0 + 3.0)

func _east_gap() -> void:
	var top := PerimeterStreets.ROAD_TOP
	z.prop(root, "car_burnt", Vector3(FX1 + 1.0, top, 97.5), 12)
	z.prop(root, "car_rust", Vector3(FX1 - 1.5, top, 104.5), -75)
	z.prop(root, "fence_cut", Vector3(FX1, 0, 92.0), 90, false)
	z.ground_mark(Vector3(FX1 + 1.0, 0, 97.5), "scorch", 2.8)
	z.poi("East Fence Gap", Vector2(FX1, 100))
	z.landmarks["east_gap"] = Vector3(FX1, 0, 101.0)

# ------------------------------------------------------------------ green, drain

func _green() -> void:
	var g := Rect2(7, 107, 44, 51)
	z.keep_clear(g)
	z.poi("Cedar Green", g.get_center())
	z.landmarks["green"] = Vector3(29, 0, 132)
	pv.slab("gravel", Rect2(27.5, 107, 3, 51), 0.02)
	pv.slab("gravel", Rect2(7, 131, 44, 3), 0.02)
	for p in [Vector3(12, 0, 112), Vector3(46, 0, 112), Vector3(12, 0, 153), Vector3(46, 0, 153), Vector3(20, 0, 145), Vector3(40, 0, 120)]:
		z.prop(root, "tree_oak", p, p.x * 11.0, true, 1.2)
	for p in [[Vector3(25, 0, 126), 90], [Vector3(33, 0, 126), -90], [Vector3(25, 0, 138), 90], [Vector3(33, 0, 138), -90]]:
		z.prop(root, "bench", p[0], p[1])
	z.prop(root, "swing_set", Vector3(14, 0, 140), 90)
	z.prop(root, "tent_mil", Vector3(42, 0, 146), 0)
	z.prop(root, "tent_mil", Vector3(42, 0, 136.5), 0)
	z.container(root, "crate_mil", Vector3(46, 0, 141), -90, "Aid Station Crate", "medical_cabinet")
	z.prop(root, "flag_pole", Vector3(29, 0, 129), 0)
	z.prop(root, "trash_can", Vector3(31.5, 0, 129.5), 0)
	for p in [Vector3(22, 0, 133), Vector3(36, 0, 131), Vector3(30, 0, 150)]:
		z.prop(root, "body_bag", p, p.z * 5.0, false)
	z.ground_mark(Vector3(28, 0, 132), "blood", 1.5)
	z.ground_mark(Vector3(29, 0, 140), "drag", 1.2, 90)

func _drain() -> void:
	var b := BuildingKit.new(root, "DrainCulvert", Vector3(-341, 0, 189))
	b.block("concrete", Vector3(0, 1.1, 0), Vector3(7.0, 2.2, 0.6))
	b.block("concrete", Vector3(-3.2, 0.9, -1.2), Vector3(0.5, 1.8, 2.4))
	b.block("concrete", Vector3(3.2, 0.9, -1.2), Vector3(0.5, 1.8, 2.4))
	b.mk.box("steel_dark", Vector3(0, 0.75, -0.31), Vector3(2.0, 1.5, 0.02))
	for i in 6:
		b.mk.tube("rust", Vector3(-0.85 + i * 0.34, 0.0, -0.33), Vector3(-0.85 + i * 0.34, 1.5, -0.33), 0.025, 0.025, 4)
	b.sign("STORM DRAIN 7 — NO ENTRY", Vector3(0, 1.9, -0.32), 180, 0.22, Color(0.1, 0.1, 0.1), "warning_yellow", Vector2(2.4, 0.4))
	b.finish()
	z.ground_mark(Vector3(-341, 0, 186.5), "puddle", 2.2)
	z.ground_mark(Vector3(-339, 0, 184), "puddle", 1.2)
	z.keep_clear(Rect2(-348, 180, 14, 12))
	z.poi("Storm Drain", Vector2(-341, 188))

# ------------------------------------------------------------------ rural strip

func _ballfield() -> void:
	var f := Rect2(-300, -140, 80, 70)
	z.keep_clear(f)
	z.poi("Old Ballfield", f.get_center())
	z.landmarks["ai_field"] = Vector3(-255, 0, -105)
	z.area("Old Ballfield", f, Color(0.55, 0.75, 0.4, 0.14))
	# Infield diamond in dirt, bases in white (flat, no obstacles).
	var home := Vector2(-291, -105)
	pv.mk.push_at(Vector3(home.x + 13.4, 0, home.y), Vector3(0, 45, 0))
	pv.mk.box("dirt", Vector3(0, 0.008, 0), Vector3(19, 0.006, 19))
	pv.mk.pop()
	for bp in [Vector2(0, 0), Vector2(13.4, 13.4), Vector2(26.9, 0), Vector2(13.4, -13.4)]:
		pv.paint("paint_white", Rect2(home.x + bp.x - 0.3, home.y + bp.y - 0.3, 0.6, 0.6), 0.012)
	z.prop(root, "backstop", Vector3(home.x - 3.0, 0, home.y), 90)
	z.prop(root, "bleachers", Vector3(home.x - 4.0, 0, home.y - 14.0), 90)
	z.prop(root, "bleachers", Vector3(home.x - 4.0, 0, home.y + 14.0), 90)
	z.prop(root, "bench", Vector3(home.x + 2.0, 0, home.y - 9.0), 0)
	z.prop(root, "bench", Vector3(home.x + 2.0, 0, home.y + 9.0), 180)
	for p in [Vector3(-298, 0, -138), Vector3(-298, 0, -72), Vector3(-222, 0, -138), Vector3(-222, 0, -72)]:
		z.prop(root, "streetlight", p, 0)
	z.prop(root, "trash_can", Vector3(home.x - 2.0, 0, home.y - 6.0), 0)

func _farms() -> void:
	# name, center x, z, facing, plan, siding, roof, barn (x, z), water tank (x, z), truck (x, z)
	var farms := [
		["Hollis Farm", -282.0, -36.0, "n", "ranch", "siding_white", "shingle_red", Vector2(-276, -20), Vector2(-291, -24), Vector2(-268, -36)],
		["Pruitt Farm", -244.0, -35.0, "n", "cape", "siding_grey", "shingle", Vector2(-238, -18), Vector2(-254, -22), Vector2(-230, -34)],
		["County Rd Farm", -312.5, -125.0, "w", "twostorey", "siding_yellow", "shingle_brown", Vector2(-303, -137), Vector2(-302, -116), Vector2(-312.5, -112)],
	]
	for i in farms.size():
		var f: Array = farms[i]
		var h := HouseBuilder.build(z, f[0], Vector2(f[1], f[2]), f[3], f[4], "normal", f[5], f[6], 7700 + i)
		houses.append(h)
		var c := Vector2(f[1], f[2])
		var back := Vector2(0, 1) if f[3] == "n" else Vector2(1, 0)
		var side := Vector2(1, 0) if f[3] == "n" else Vector2(0, 1)
		var bp: Vector2 = f[7]
		var tp: Vector2 = f[8]
		var kp: Vector2 = f[9]
		z.prop(root, "shed", Vector3(bp.x, 0, bp.y), _facing_rot(f[3]), true, 2.2)
		z.container(root, "crate", Vector3(bp.x + 4.5, 0, bp.y + 1.0), 0, "Feed Bin", "crate")
		z.container(root, "locker", Vector3(bp.x - 4.4, 0, bp.y + 1.0), 90, "Barn Tool Locker", "tool_cabinet")
		z.prop(root, "water_tank", Vector3(tp.x, 0, tp.y), 0)
		z.prop(root, "truck_box" if i == 0 else "car_rust", Vector3(kp.x, 0, kp.y), _facing_rot(f[3]) + 180.0)
		for k in 4:
			var fp := c - back * 7.5 + side * (-9.0 + k * 3.0)
			z.prop(root, "picket_fence", Vector3(fp.x, 0, fp.y), _facing_rot(f[3]))
		z.keep_clear(Rect2(c - Vector2(16, 16), Vector2(32, 32)))
		z.landmarks["farm_%d" % i] = h.world(h.living)
		z.poi(f[0], c)
	# Rural spawns
	z.spawn(Vector3(-282, 0, -20), ["runner"], "farms", [], true, 0.0, 0.5)
	z.spawn(Vector3(-244, 0, -20), ["runner", "stalker"], "farms", [], true, 0.0, 0.45)
	z.spawn(Vector3(-300, 0, -125), ["runner"], "farms", [Vector3(-300, 0, -125), Vector3(-318, 0, -150)], false, 0.0, 0.4)

# ------------------------------------------------------------------ infected

func _spawns() -> void:
	# Resting inside a handful of houses.
	for i in [0, 3, 5, 9, 12, 16, 19, 21]:
		if i >= houses.size():
			continue
		var h: HouseBuilder = houses[i]
		if h.variant == "burned":
			continue
		z.spawn(h.world(h.living), ["runner"], "neighborhood", [], true, 0.0, 0.5)
	# Street patrols
	z.spawn(Vector3(-200, 0, 100), ["runner"], "neighborhood", [Vector3(-230, 0, 100), Vector3(-120, 0, 100)], false, 0.0, 0.6)
	z.spawn(Vector3(-60, 0, 100), ["runner"], "neighborhood", [Vector3(-100, 0, 100), Vector3(0, 0, 100)], false, 0.0, 0.6)
	z.spawn(Vector3(-240, 0, 150), ["runner"], "neighborhood", [Vector3(-240, 0, 120), Vector3(-280, 0, 150)], false, 0.0, 0.5)
	z.spawn(Vector3(-110, 0, 150), ["runner", "stalker"], "neighborhood", [Vector3(-110, 0, 175), Vector3(-160, 0, 150)], false, 0.0, 0.5)
	# The loop: a stalker works the cul-de-sac, a brute owns the green.
	z.spawn(Vector3(58, 0, 160), ["stalker"], "cedar loop", [Vector3(58, 0, 110), Vector3(30, 0, 165), Vector3(0, 0, 140)], false, 0.0, 0.55)
	z.spawn(Vector3(29, 0, 132), ["brute"], "green", [], false, 16.0, 0.7)
	# Checkpoints and the gap
	z.spawn(Vector3(-240, 0, 55), ["runner"], "checkpoint", [], true, 0.0, 0.5)
	z.spawn(Vector3(-110, 0, 55), ["runner"], "checkpoint", [], true, 0.0, 0.5)
	z.spawn(Vector3(105, 0, 100), ["runner"], "east gap", [Vector3(105, 0, 100), Vector3(130, 0, 100)], false, 0.0, 0.45)
