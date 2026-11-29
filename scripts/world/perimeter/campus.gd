class_name MedtacCampus
extends RefCounted
## The walled MedTac campus (x -205..110, z -146..10): perimeter wall and four ways
## in, drop-off loop and visitor lots, the west parking lot, the overgrown triage
## and decon camp, the loading dock and the utility yard whose switchgear powers
## the helipad beacon. Builds the hospital.

const WX0 := -205.0
const WX1 := 110.0
const WZ0 := -146.0
const WZ1 := 10.0
const WALL_H := 3.2

var z: ZonePerimeter
var pv: Paver
var root: Node3D

func _init(zone: ZonePerimeter) -> void:
	z = zone

func build() -> void:
	root = Node3D.new()
	root.name = "Campus"
	z.add_child(root)
	pv = Paver.new(root, "CampusPaving")
	z.poi("MedTac Campus", Vector2(-140, -10))
	_wall()
	_gates()
	_grounds()
	_west_lot()
	_triage_camp()
	_dock()
	_utility_yard()
	Hospital.new(z).build()
	_lawns()
	pv.finish()

# ------------------------------------------------------------------ wall and gates

func _wall() -> void:
	var b := BuildingKit.new(root, "CampusWall", Vector3.ZERO)
	var m := "concrete_panel"
	var t := 0.4
	# [axis, fixed, from, to]
	var segs := [
		[0, WZ1, WX0, -46.0], [0, WZ1, -34.0, WX1],
		[0, WZ0, WX0, 65.0], [0, WZ0, 75.0, WX1],
		[1, WX0, WZ0, -53.0], [1, WX0, -43.0, WZ1],
		[1, WX1, WZ0, -66.0], [1, WX1, -54.0, WZ1],
	]
	for sg in segs:
		var fixed: float = sg[1]
		var a: float = sg[2]
		var c: float = sg[3]
		if sg[0] == 0:
			b.wall_x(fixed, a, c, 0, WALL_H, t, m, m)
			b.mk.box("concrete", Vector3((a + c) * 0.5, WALL_H + 0.06, fixed), Vector3(c - a, 0.12, t + 0.1))
			for k in 3:
				b.mk.tube("steel", Vector3(a, WALL_H + 0.25 + k * 0.12, fixed), Vector3(c, WALL_H + 0.25 + k * 0.12, fixed), 0.008, 0.008, 3)
			var x := a + 2.0
			while x < c:
				b.mk.tube("steel_dark", Vector3(x, WALL_H, fixed), Vector3(x, WALL_H + 0.55, fixed), 0.02, 0.02, 4)
				x += 4.0
		else:
			b.wall_z(fixed, a, c, 0, WALL_H, t, m, m)
			b.mk.box("concrete", Vector3(fixed, WALL_H + 0.06, (a + c) * 0.5), Vector3(t + 0.1, 0.12, c - a))
			for k in 3:
				b.mk.tube("steel", Vector3(fixed, WALL_H + 0.25 + k * 0.12, a), Vector3(fixed, WALL_H + 0.25 + k * 0.12, c), 0.008, 0.008, 3)
			var zz := a + 2.0
			while zz < c:
				b.mk.tube("steel_dark", Vector3(fixed, WALL_H, zz), Vector3(fixed, WALL_H + 0.55, zz), 0.02, 0.02, 4)
				zz += 4.0
	# Warning stencils along the south face.
	for x in [-150.0, -90.0, 20.0, 80.0]:
		b.sign("MEDTAC — RESTRICTED", Vector3(x, 1.8, WZ1 + 0.22), 0, 0.3, Color(0.75, 0.1, 0.08))
	b.finish()
	z.keep_clear(Rect2(WX0 - 2, WZ0 - 2, WX1 - WX0 + 4, 4))
	z.keep_clear(Rect2(WX0 - 2, WZ1 - 2, WX1 - WX0 + 4, 4))
	z.keep_clear(Rect2(WX0 - 2, WZ0, 4, WZ1 - WZ0))
	z.keep_clear(Rect2(WX1 - 2, WZ0, 4, WZ1 - WZ0))
	z.bld("Campus Wall", Rect2(WX0, WZ1 - 0.2, WX1 - WX0, 0.4))

func _gates() -> void:
	var n := Node3D.new()
	n.name = "Gates"
	root.add_child(n)
	# South Main Gate (x -46..-34)
	z.prop(n, "boom_gate", Vector3(-45.2, 0, 10.6), 0)
	z.prop(n, "booth", Vector3(-50.5, 0, 6.0), 90)
	z.prop(n, "jersey", Vector3(-37.5, 0, 4), 70)
	z.prop(n, "jersey", Vector3(-42.5, 0, -2), 110)
	z.prop(n, "sandbags", Vector3(-31, 0, 6), 0)
	z.prop(n, "floodlight", Vector3(-48, 0, 8.5), 160)
	z.container(n, "crate_mil", Vector3(-30.5, 0, 3.0), 0, "Gate Guard Crate", "weapon_crate")
	var s := BuildingKit.new(n, "GateSigns", Vector3.ZERO)
	s.sign("MEDTAC CENTRAL\nMAIN GATE", Vector3(-52.4, 3.2, WZ1 + 0.25), 0, 0.42, Color(0.92, 0.92, 0.88), "metal_blue", Vector2(4.2, 1.2))
	s.sign("ALL VEHICLES STOP — QUARANTINE SCREENING", Vector3(-27.6, 2.2, WZ1 + 0.25), 0, 0.22, Color(0.1, 0.1, 0.1), "warning_yellow", Vector2(5.4, 0.45))
	s.sign("LOADING DOCK →", Vector3(70, 2.6, WZ0 - 0.25), 180, 0.3, Color(0.9, 0.88, 0.8), "metal_grey", Vector2(3.0, 0.5))
	s.finish()
	z.landmarks["main_gate"] = Vector3(-40, 0, 4)
	z.poi("South Main Gate", Vector2(-40, 10))
	# North Service Gate (x 65..75)
	z.prop(n, "boom_gate", Vector3(65.8, 0, WZ0 - 0.6), 0)
	z.prop(n, "booth", Vector3(79.5, 0, WZ0 + 4.0), -90)
	z.prop(n, "car_burnt", Vector3(71, 0, WZ0 - 6), 15)
	z.ground_mark(Vector3(71, 0, WZ0 - 6), "scorch", 3.0)
	z.poi("North Service Gate", Vector2(70, WZ0))
	# West Gate (z -53..-43)
	z.prop(n, "boom_gate", Vector3(WX0 + 0.6, 0, -52.2), 90)
	z.prop(n, "booth", Vector3(WX0 + 4.0, 0, -57.5), 0)
	z.prop(n, "sandbags", Vector3(WX0 + 5, 0, -40), 90)
	z.container(n, "crate", Vector3(WX0 + 6, 0, -58), 0, "Checkpoint Supplies", "crate")
	z.poi("West Gate", Vector2(WX0, -48))
	z.landmarks["west_gate"] = Vector3(WX0 + 6, 0, -48)
	# East rubble breach (z -66..-54): a truck went through the wall.
	z.prop(n, "truck_box", Vector3(WX1 + 6, 0, -57), 75)
	for p in [Vector3(WX1 - 1.5, 0, -65), Vector3(WX1 + 1.5, 0, -55), Vector3(WX1 - 3, 0, -63), Vector3(WX1 + 2, 0, -64.5)]:
		z.prop(n, "debris", p, p.z * 37.0, false)
	var rb := BuildingKit.new(n, "BreachRubble", Vector3.ZERO)
	rb.block("concrete_panel", Vector3(WX1, 0.5, -65.2), Vector3(1.4, 1.0, 1.6))
	rb.block("concrete_panel", Vector3(WX1 + 0.6, 0.35, -54.8), Vector3(1.2, 0.7, 1.4))
	rb.mk.box("concrete_panel", Vector3(WX1 - 1.0, 0.2, -62.0), Vector3(1.6, 0.4, 0.9), 0.0, Vector3(12, 30, 8))
	rb.mk.box("concrete_panel", Vector3(WX1 + 1.4, 0.25, -58.5), Vector3(1.2, 0.5, 1.0), 0.0, Vector3(-10, 60, 5))
	rb.finish()
	z.poi("East Wall Breach", Vector2(WX1, -60))
	z.landmarks["east_breach"] = Vector3(WX1, 0, -60)

# ------------------------------------------------------------------ paving and front of house

func _grounds() -> void:
	# Main drive from the gate to the drop-off loop.
	pv.slab("asphalt", Rect2(-45, -30, 10, 40.4))
	# Drop-off loop around a planted island.
	pv.slab("asphalt", Rect2(-72, -56, 64, 6))
	pv.slab("asphalt", Rect2(-72, -36, 64, 6))
	pv.slab("asphalt", Rect2(-72, -50, 10, 14))
	pv.slab("asphalt", Rect2(-18, -50, 10, 14))
	pv.slab("concrete", Rect2(-72, -58, 64, 2))
	pv.paint("paint_white", Rect2(-46, -56, 12, 0.3))
	for i in 6:
		pv.paint("paint_white", Rect2(-45 + i * 1.8, -54.5, 0.9, 3.0))
	z.keep_clear(Rect2(-74, -60, 68, 32))
	# Island: flag poles, memorial sign, a few trees.
	for x in [-50.0, -45.0, -40.0]:
		z.prop(root, "flag_pole", Vector3(x, 0, -45), 0)
	z.prop(root, "sign_board", Vector3(-30, 0, -43), 180)
	for p in [Vector3(-58, 0, -39), Vector3(-22, 0, -47), Vector3(-56, 0, -47)]:
		z.prop(root, "tree_fir", p, p.x * 13.0, true, 0.9)
	z.prop(root, "bush", Vector3(-26, 0, -38), 0, false)
	z.prop(root, "ambulance", Vector3(-66, 0, -53), 90)
	z.container(root, "ambulance", Vector3(-12, 0, -44), 0, "Abandoned Ambulance", "ambulance")
	z.container(root, "police_car", Vector3(-30, 0, -33), 95, "Police Cruiser", "vehicle")
	z.prop(root, "gurney_tipped", Vector3(-36, 0, -57), 20, false)
	z.prop(root, "body_bag", Vector3(-48, 0, -57.2), 85, false)
	z.ground_mark(Vector3(-41, 0, -56.5), "blood", 1.3)
	z.ground_mark(Vector3(-41, 0, -53), "drag", 1.0, 270)
	# Visitor lots either side of the drive, joined by aisles.
	pv.slab("asphalt", Rect2(-110, -25, 35, 27))
	pv.slab("asphalt", Rect2(-5, -25, 35, 27))
	pv.slab("asphalt", Rect2(-75, -14, 30, 6))
	pv.slab("asphalt", Rect2(-35, -14, 30, 6))
	pv.bays_x(-108, -25, 12, 1.0)
	pv.bays_x(-108, 2, 12, -1.0)
	pv.bays_x(-3, -25, 12, 1.0)
	pv.bays_x(-3, 2, 12, -1.0)
	z.keep_clear(Rect2(-112, -27, 144, 31))
	var cars := [[-104.6, -22.5, 0, "car"], [-96.5, -22.5, 0, "car_white"], [-88.4, -22.0, 180, "car_rust"], [-80.3, -0.5, 180, "car_red"],
		[-101.9, -0.5, 180, "car_green"], [1.0, -22.5, 0, "car_white"], [9.1, -22.5, 0, "car"], [22.6, -0.5, 180, "car_rust"],
		[3.7, -0.5, 180, "car_red"], [27.9, -22.5, 10, "car_burnt"]]
	for i in cars.size():
		var c: Array = cars[i]
		var p := Vector3(c[0], Paver.TOP, c[1])
		if i % 3 == 0:
			z.container(root, c[3], p, c[2], "Visitor's Car", "vehicle")
		else:
			z.prop(root, c[3], p, c[2])
	z.ground_mark(Vector3(27.9, 0, -22.5), "scorch", 3.0)
	z.keep_clear(Rect2(-47, -30, 14, 41))
	# Campus west road: West Gate through the west lot to the drop-off loop.
	pv.slab("asphalt", Rect2(WX0, -52, 10, 8))
	pv.slab("asphalt", Rect2(-125, -52, 53, 8))
	z.keep_clear(Rect2(WX0, -54, -72 - WX0, 12))
	# Ambulance bay at the ER and its link to the loop.
	pv.slab("concrete", Rect2(-76, -88, 13.8, 14))
	pv.slab("asphalt", Rect2(-76, -74, 6, 18))
	z.container(root, "ambulance", Vector3(-69, Paver.TOP, -80), 90, "ER Ambulance", "ambulance")
	z.prop(root, "gurney", Vector3(-64.5, Paver.TOP, -85), 10)
	z.ground_mark(Vector3(-66, 0, -78), "blood", 1.0)
	z.keep_clear(Rect2(-78, -90, 18, 36))
	z.spawn(Vector3(-40, 0, -40), ["runner"], "campus", [Vector3(-60, 0, -33), Vector3(-15, 0, -33), Vector3(-40, 0, -5)], false, 0.0, 0.55)
	z.spawn(Vector3(-66, 0, -82), ["runner"], "campus", [], true, 0.0, 0.5)
	z.spawn(Vector3(-40, 0, 5), ["runner"], "campus", [], true, 0.0, 0.4)

func _west_lot() -> void:
	var r := Rect2(-195, -125, 70, 100)
	pv.slab("asphalt", r)
	z.keep_clear(r.grow(1.0))
	z.poi("West Parking", r.get_center())
	z.landmarks["west_lot"] = Vector3(-160, 0, -60)
	var rr := RandomNumberGenerator.new()
	rr.seed = 6060
	var kinds := ["car", "car_white", "car_rust", "car_red", "car_green", "car_burnt", "car_white", "car_rust"]
	var k := 0
	# Double rows of bays facing aisles; the campus west road runs through z -52..-44.
	for row in [-118.0, -97.0, -76.0, -40.0]:
		pv.bays_x(-192, row, 23, 1.0)
		pv.bays_x(-192, row + 10.0, 23, -1.0)
		for i in 23:
			for side in [0, 1]:
				if rr.randf() > 0.42:
					continue
				var x := -192 + 2.7 * (i + 0.5)
				var zc: float = row + 2.5 if side == 0 else row + 7.5
				var kind: String = kinds[rr.randi() % kinds.size()]
				var rot := (0.0 if side == 0 else 180.0) + rr.randf_range(-6, 6)
				k += 1
				if k % 7 == 0 and kind != "car_burnt":
					z.container(root, kind, Vector3(x, Paver.TOP, zc), rot, "Staff Car", "vehicle")
				else:
					z.prop(root, kind, Vector3(x, Paver.TOP, zc), rot)
				if kind == "car_burnt":
					z.ground_mark(Vector3(x, 0, zc), "scorch", 2.6)
	for p in [Vector3(-188, 0, -40), Vector3(-131, 0, -122)]:
		z.prop(root, "dumpster", p, 90)
	z.prop(root, "tent_mil", Vector3(-150, Paver.TOP, -58), 0)
	z.container(root, "crate_mil", Vector3(-146.5, Paver.TOP, -58), 0, "Overflow Triage Crate", "medical_cabinet")
	z.spawn(Vector3(-160, 0, -86), ["runner"], "west lot", [Vector3(-185, 0, -86), Vector3(-135, 0, -86), Vector3(-135, 0, -64)], false, 0.0, 0.6)
	z.spawn(Vector3(-170, 0, -27.5), ["runner"], "west lot", [Vector3(-185, 0, -27.5), Vector3(-140, 0, -27.5)], false, 0.0, 0.5)
	z.spawn(Vector3(-148, 0, -60), ["runner"], "west lot", [], true, 0.0, 0.5)

# ------------------------------------------------------------------ triage camp

func _triage_camp() -> void:
	var n := Node3D.new()
	n.name = "TriageCamp"
	root.add_child(n)
	var c := Rect2(28, -98, 70, 60)
	z.keep_clear(c)
	z.poi("Triage & Decon Camp", c.get_center())
	z.landmarks["triage_camp"] = Vector3(62, 0, -68)
	# Gravel paths
	pv.slab("gravel", Rect2(30, -70, 66, 4))
	pv.slab("gravel", Rect2(60, -96, 4, 56))
	# Two rows of field tents with cots.
	var t := 0
	for row in [-88.0, -50.0]:
		for x in [36.0, 48.0, 74.0, 86.0]:
			z.prop(n, "tent_mil", Vector3(x, 0, row), 0)
			z.prop(n, "cot", Vector3(x - 1.2, 0, row + 0.6), 0)
			z.prop(n, "cot", Vector3(x + 1.2, 0, row - 0.4), 0)
			t += 1
			if t % 3 == 0:
				z.prop(n, "body_bag", Vector3(x + 2.5, 0, row + 3.5), 80, false)
			if t % 2 == 0:
				z.container(n, "crate_mil", Vector3(x + 3.2, 0, row - 1.5), 0, "Triage Supplies", "medical_cabinet")
			else:
				z.loose(n, Vector3(x, 0.45, row), "loose_med", 0.45)
	# Screening lanes: decon showers between jersey runs.
	for i in 3:
		var x := 50.0 + i * 7.0
		z.prop(n, "decon_shower", Vector3(x, 0, -68), 0)
		z.prop(n, "jersey", Vector3(x - 3.5, 0, -72), 0)
		z.prop(n, "jersey", Vector3(x - 3.5, 0, -64), 0)
	z.prop(n, "sign_board", Vector3(40, 0, -66), 0)
	z.prop(n, "generator", Vector3(92, 0, -70), 90)
	z.prop(n, "floodlight", Vector3(34, 0, -60), 120)
	z.prop(n, "floodlight", Vector3(94, 0, -80), -60)
	z.container(n, "ambulance", Vector3(78, Paver.TOP, -63), 90, "Triage Ambulance", "ambulance")
	z.prop(n, "truck_box", Vector3(40, 0, -76), 90)
	z.container(n, "crate_mil", Vector3(37, 0, -73), 90, "Decon Kit Crate", "medical_cabinet")
	for p in [Vector3(55, 0, -60), Vector3(70, 0, -78), Vector3(45, 0, -57)]:
		z.ground_mark(p, "blood", 1.2)
	z.ground_mark(Vector3(64, 0, -69), "puddle", 2.0)
	var s := BuildingKit.new(n, "CampSigns", Vector3.ZERO)
	s.sign("DECON LANES A · B · C\nREMOVE ALL CLOTHING", Vector3(40, 2.2, -65.9), 0, 0.22, Color(0.1, 0.1, 0.1), "warning_yellow", Vector2(2.6, 0.7))
	s.finish()
	z.spawn(Vector3(42, 0, -82), ["runner"], "triage camp", [], true, 0.0, 0.6)
	z.spawn(Vector3(80, 0, -56), ["runner"], "triage camp", [], true, 0.0, 0.6)
	z.spawn(Vector3(62, 0, -86), ["runner", "stalker"], "triage camp", [], true, 0.0, 0.45)
	z.spawn(Vector3(62, 0, -45), ["runner"], "triage camp", [Vector3(35, 0, -45), Vector3(90, 0, -45)], false, 0.0, 0.5)

# ------------------------------------------------------------------ loading dock

func _dock() -> void:
	var n := Node3D.new()
	n.name = "DockYard"
	root.add_child(n)
	pv.slab("concrete", Rect2(-76, WZ0 + 0.3, 52, -128.3 - WZ0 - 0.3))
	pv.slab("asphalt", Rect2(-24, -142, 99, 8))
	pv.slab("asphalt", Rect2(66, WZ0, 8, 4))
	pv.paint("warning_yellow", Rect2(-58, -129.6, 8, 0.3))
	z.keep_clear(Rect2(-78, WZ0, 155, 18))
	z.poi("Loading Dock", Vector2(-50, -137))
	z.landmarks["dock"] = Vector3(-50, 0, -136)
	z.container(n, "truck_box", Vector3(-54, Paver.TOP, -136), 0, "Delivery Truck", "crate")
	z.prop(n, "ambulance", Vector3(-38, Paver.TOP, -135), 10)
	z.prop(n, "dumpster", Vector3(-70, 0, -131), 0)
	z.prop(n, "dumpster", Vector3(-66.5, 0, -131), 0)
	z.prop(n, "pallet_stack", Vector3(-45, 0, -131), 0)
	z.prop(n, "pallet_stack", Vector3(-30, 0, -140), 30)
	z.prop(n, "forklift", Vector3(-62, 0, -139), 120)
	z.container(n, "crate", Vector3(-43, 0, -132), 10, "Medical Freight", "medical_cabinet")
	z.container(n, "crate", Vector3(-28, 0, -133), 0, "Parts Crate", "crate")
	z.prop(n, "barrel", Vector3(-73, 0, -136), 0)
	z.prop(n, "barrel", Vector3(-73.5, 0, -137.2), 0)
	z.loose(n, Vector3(-71, 0.05, -139), "loose_tech", 0.4)
	z.ground_mark(Vector3(-50, 0, -140), "oil", 1.4)
	z.ground_mark(Vector3(-58, 0, -133), "blood", 1.2)
	var s := BuildingKit.new(n, "DockSigns", Vector3.ZERO)
	s.sign("LOADING DOCK — RECEIVING", Vector3(-54, 4.3, -128.25), 180, 0.35, Color(0.9, 0.88, 0.8), "metal_blue", Vector2(5.0, 0.6))
	s.finish()
	z.spawn(Vector3(-45, 0, -138), ["brute"], "dock", [], false, 14.0, 0.6)
	z.landmarks["brute_yard"] = Vector3(-45, 0, -138)

# ------------------------------------------------------------------ utility yard (helipad power)

func _utility_yard() -> void:
	var o := Rect2(60, -24, 46, 30)
	pv.slab("gravel", o)
	z.keep_clear(o.grow(2.0))
	z.poi("Utility Yard (power)", Vector2(83, -9))
	z.bld("Switchgear House", Rect2(92, -18, 8, 6))
	z.area("Utility Yard", o, Color(0.95, 0.85, 0.2, 0.18))
	# Fence with a gate gap on the west side (z -12..-6).
	z.fence_line(Vector2(o.position.x, o.position.y), Vector2(o.end.x, o.position.y))
	z.fence_line(Vector2(o.end.x, o.position.y), Vector2(o.end.x, o.end.y))
	z.fence_line(Vector2(o.position.x, o.end.y), Vector2(o.end.x, o.end.y))
	z.fence_line(Vector2(o.position.x, o.position.y), Vector2(o.position.x, -12))
	z.fence_line(Vector2(o.position.x, -6), Vector2(o.position.x, o.end.y))
	# Switchgear house (8 x 6), door on the west wall.
	var b := BuildingKit.new(root, "SwitchgearHouse", Vector3(92, 0, -18))
	b.slab(0, 0, 8, 6, 0.03, 0.06, "concrete")
	b.wall_x(0, 0, 8, 0, 3.2, 0.3, "brick", "concrete_panel", [{"at": 5.5, "w": 1.4, "h": 0.8, "sill": 1.8, "kind": "window"}])
	b.wall_x(6, 0, 8, 0, 3.2, 0.3, "concrete_panel", "brick", [])
	b.wall_z(0, 0, 6, 0, 3.2, 0.3, "brick", "concrete_panel", [{"at": 2.4, "w": 1.3, "h": 2.1, "kind": "door", "door": "metal", "open": true}])
	b.wall_z(8, 0, 6, 0, 3.2, 0.3, "concrete_panel", "brick", [])
	b.slab(-0.3, -0.3, 8.3, 6.3, 3.4, 0.2, "roof_felt", "concrete")
	b.sign("DANGER — HIGH VOLTAGE", Vector3(-0.17, 2.6, 1.3), -90, 0.22, Color(0.1, 0.1, 0.1), "warning_yellow", Vector2(2.4, 0.4))
	b.sign("CAMPUS FEED B — HELIPAD / BEACON", Vector3(4.0, 2.4, 5.83), 180, 0.2, Color(0.9, 0.88, 0.8), "metal_grey", Vector2(3.6, 0.4))
	var lamp := b.light(Vector3(4, 3.15, 3), Color(1.0, 0.9, 0.7), 1.0, 7.0, false, "light_ceiling")
	lamp.visible = false
	z.power_lamps.append(lamp)
	b.light(Vector3(4, 2.5, 0.4), Color(1.0, 0.2, 0.12), 0.6, 4.0, false, "light_emergency")
	b.finish()
	var R := b.root
	z.prop(R, "switchgear_cab", Vector3(4.5, 0, 5.4), 180)
	z.switchgear = Switchgear.new()
	R.add_child(z.switchgear)
	z.switchgear.position = Vector3(4.5, 0, 5.0)
	Interactables.add_trigger_box(z.switchgear, Vector3(2.4, 2.0, 0.6), Vector3(0, 1.0, 0.1))
	z.container(R, "locker", Vector3(7.3, 0, 1.0), -90, "Electrician's Locker", "tool_cabinet")
	z.prop(R, "desk", Vector3(1.4, 0, 0.6), 0)
	z.record(R, Vector3(1.4, 0.78, 0.6), 15, "substation_manual", "paper")
	z.loose(R, Vector3(6.5, 0.03, 3.0), "ind_fuse", 0.35)
	z.landmarks["switchgear"] = Vector3(96.5, 0, -14.0)
	# Yard equipment: transformers, generators, fuel tanks.
	for p in [Vector3(66, 0, -18), Vector3(72, 0, -18), Vector3(66, 0, 0)]:
		z.prop(root, "transformer", p, 0)
	z.prop(root, "generator", Vector3(80, 0, 0), 90)
	z.add_machine_site(root, "yard_generator", Vector3(80, 0, 0))
	z.prop(root, "generator", Vector3(86, 0, 0), 90)
	z.prop(root, "fuel_tank", Vector3(100, 0, -2), 0)
	z.prop(root, "barrel", Vector3(96, 0, 2), 0)
	z.container(root, "crate", Vector3(74, 0, 2.5), 0, "Spare Parts", "tool_cabinet")
	for fp in [Vector3(62, 0, -22), Vector3(104, 0, 4)]:
		z.prop(root, "floodlight", fp, 45 if fp.x < 80 else -135)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.95, 0.85)
		l.light_energy = 2.0
		l.omni_range = 18.0
		l.position = fp + Vector3(0, 4.5, 0)
		l.visible = false
		root.add_child(l)
		z.power_lamps.append(l)
	z.spawn(Vector3(83, 0, -8), ["brute"], "utility yard", [], false, 14.0, 0.65)
	z.spawn(Vector3(70, 0, -10), ["runner"], "utility yard", [], true, 0.0, 0.4)

# ------------------------------------------------------------------ lawns

func _lawns() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7731
	# Ornamental trees in the lawns, kept off paving and buildings.
	for i in 140:
		var p := Vector2(r.randf_range(WX0 + 3, WX1 - 3), r.randf_range(WZ0 + 3, WZ1 - 3))
		if not z.is_clear(p, 2.0):
			continue
		var kind := "tree_fir" if r.randf() < 0.7 else "tree_spruce"
		z.prop(root, kind, Vector3(p.x, 0, p.y), r.randf_range(0, 360), true, r.randf_range(0.8, 1.15))
	for i in 120:
		var p := Vector2(r.randf_range(WX0 + 2, WX1 - 2), r.randf_range(WZ0 + 2, WZ1 - 2))
		if z.is_clear(p, 0.5):
			z.prop(root, "bush", Vector3(p.x, 0, p.y), r.randf_range(0, 360), false, r.randf_range(0.7, 1.2))
	z.spawn(Vector3(-160, 0, -138), ["stalker"], "campus", [], false, 0.0, 0.35)
	z.spawn(Vector3(20, 0, -100), ["runner"], "campus", [Vector3(20, 0, -100), Vector3(20, 0, -20)], false, 0.0, 0.45)
