extends RefCounted
## The AI core hall of the substructure: the geometry no floor plan describes. The
## compute column in the middle, glazed cold-aisle pods in the west, the tape library
## and its retrieval robot in the east, a raised floor and the overhead cable trays.
## Racks, cover walls and loose furniture are in specs.gd and must stay clear of what
## is built here. World metres.

const L := preload("res://tools/maps/eidolon/layout.gd")
const Gen := preload("res://tools/maps/everglades/gen.gd")
const Structures := preload("res://tools/maps/eidolon/structures.gd")

const F := 0.06
const ROOM := Rect2(123.0, 117.6, 149.1, 79.2)
const CEIL := 6.2
const CORE := Vector2(203.0, 163.0)
## First rack x and aisle centre z of each containment pod, and whether it still runs.
## specs.gd stands the two rack rows POD_HALF either side of z.
const PODS := [
	[129.0, 126.0, true], [141.5, 126.0, false], [155.0, 126.0, true], [129.0, 137.0, false], [155.0, 137.0, true],
	[129.0, 180.0, true], [141.5, 180.0, true], [155.0, 180.0, false], [141.5, 190.5, false], [155.0, 190.5, true],
]
const POD_HALF := 1.6
const POD_RACKS := 12
## Tape stacks, running along Z: [x, z0, z1].
const STACKS := [
	[241.0, 123.0, 156.0], [241.0, 169.0, 193.0],
	[247.0, 121.0, 136.0], [247.0, 139.5, 158.0], [247.0, 167.0, 190.0],
	[253.0, 124.0, 155.0], [253.0, 171.0, 193.5],
	[259.0, 121.0, 134.0], [259.0, 137.5, 157.0], [259.0, 168.0, 184.0],
	[265.0, 124.0, 155.0], [265.0, 172.0, 189.0],
]
const STACK_H := 4.8

const CYAN := Color(0.6, 1.0, 0.88)
const PALE := Color(0.75, 0.95, 0.85)
const RED := Color(1.0, 0.3, 0.18)
const WARM := Color(1.0, 0.85, 0.65)

static func build(b: RefCounted) -> void:
	var s: RefCounted = Gen.Shell.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	s.push(Transform3D(Basis.IDENTITY, Vector3(0, L.SUB, 0)))
	_floor(s)
	_column(s)
	for p: Array in PODS:
		_pod(s, rng, p[0], p[1], p[2])
	for st: Array in STACKS:
		_stack(s, rng, st[0], st[1], st[2])
	_robot(s)
	_spilled_tapes(s, rng)
	_gutted(s, rng)
	_trays(s)
	_beacons(s)
	s.pop()
	s.finish(b.root, b.out_root + "meshes/eidolon_core_hall.res", "CoreHall", false)
	_lights(b.root)

## Raised floor tiles, and a grated cable trench with live edges from each entrance to
## the column.
static func _floor(s: RefCounted) -> void:
	var x := ROOM.position.x + 2.4
	while x < ROOM.end.x - 0.5:
		s.box("metal_black", Vector3(x, F + 0.003, ROOM.get_center().y), Vector3(0.03, 0.004, ROOM.size.y - 0.3))
		x += 2.4
	var z := ROOM.position.y + 2.4
	while z < ROOM.end.y - 0.5:
		s.box("metal_black", Vector3(ROOM.get_center().x, F + 0.0035, z), Vector3(ROOM.size.x - 0.3, 0.004, 0.03))
		z += 2.4
	_trench(s, Vector2(ROOM.position.x + 0.3, 162.75), Vector2(CORE.x - 3.7, 162.75))
	_trench(s, Vector2(CORE.x + 3.7, 162.75), Vector2(ROOM.end.x - 0.3, 162.75))
	_trench(s, Vector2(CORE.x, CORE.y + 3.7), Vector2(CORE.x, ROOM.end.y - 0.3))

static func _trench(s: RefCounted, a: Vector2, b: Vector2) -> void:
	var along_x := absf(b.x - a.x) > absf(b.y - a.y)
	var length := a.distance_to(b)
	var mid := (a + b) * 0.5
	var size := func(l: float, h: float, w: float) -> Vector3: return Vector3(l, h, w) if along_x else Vector3(w, h, l)
	var side := Vector2(0, 1) if along_x else Vector2(1, 0)
	s.box("metal_black", Vector3(mid.x, F + 0.008, mid.y), size.call(length, 0.004, 1.7))
	var n := int(length / 0.3)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		s.box("metal_galv", Vector3(p.x, F + 0.013, p.y), size.call(0.07, 0.006, 1.64))
	for k: float in [-0.9, 0.9]:
		var p := mid + side * k
		s.box("screen", Vector3(p.x, F + 0.012, p.y), size.call(length, 0.008, 0.05))

## An upright octagonal prism with its faces on the compass points and diagonals.
static func _prism(s: RefCounted, mat: String, radius: float, y0: float, y1: float) -> void:
	var top := []
	var base := []
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var p := Vector3(CORE.x + cos(a) * radius, 0, CORE.y + sin(a) * radius)
		base.append(p + Vector3(0, y0, 0))
		top.append(p + Vector3(0, y1, 0))
	for i in 8:
		var j := (i + 1) % 8
		var a := TAU * (i + 1) / 8.0
		s.mk.quad(mat, base[i], base[j], top[j], top[i], Vector3(cos(a), 0, sin(a)))
	s.mk.poly(mat, top, Vector3.UP)
	s.mk.poly(mat, base, Vector3.DOWN)

## The landmark: the column the whole hall is wired to.
static func _column(s: RefCounted) -> void:
	_prism(s, "metal_black", 3.4, F, F + 1.1)
	_prism(s, "metal_galv", 3.5, F + 1.1, F + 1.18)
	_prism(s, "screen", 3.43, F + 0.86, F + 0.91)
	_prism(s, "metal_black", 1.8, F + 1.18, CEIL)
	for y: float in [2.1, 3.6, 5.1]:
		_prism(s, "metal_galv", 1.98, y, y + 0.14)
		_prism(s, "steel_dark", 2.1, y + 0.14, y + 0.22)
	var apothem := 1.8 * cos(PI / 8.0)
	for i in 8:
		var a := TAU * i / 8.0
		var n := Vector3(cos(a), 0, sin(a))
		var yaw := rad_to_deg(atan2(n.x, n.z))
		var at := Vector3(CORE.x, 0, CORE.y) + n * (apothem + 0.012)
		var side := n.cross(Vector3.UP)
		for k: float in [-0.34, 0.34]:
			for span: Array in [[1.34, 2.0], [2.44, 3.5], [3.94, 5.0], [5.44, 6.05]]:
				# one face in three has lost a segment
				if (i * 3 + int(span[0])) % 7 == 0:
					continue
				s.box("screen", at + side * k + Vector3(0, (span[0] + span[1]) * 0.5, 0), Vector3(0.11, span[1] - span[0], 0.02), Vector3(0, yaw, 0))
		for j in 5:
			s.box("light_green" if (i + j) % 4 else "light_amber", at + side * ((j - 2) * 0.09) + Vector3(0, 1.62 + (j % 2) * 0.12, 0), Vector3(0.035, 0.025, 0.02), Vector3(0, yaw, 0))
		# conduits from the plinth shoulder up into the ring
		var foot := Vector3(CORE.x, F + 1.18, CORE.y) + n * 2.75
		s.mk.tube("rubber", foot, Vector3(CORE.x, 2.15, CORE.y) + n * 1.9, 0.09, 0.09, 5, false)
	for rot: float in [0.0, 45.0]:
		s.collide("metal", Vector3(CORE.x, F + 0.59, CORE.y), Vector3(4.9, 1.18, 4.9), Vector3(0, rot, 0))
		s.collide("metal", Vector3(CORE.x, (F + 1.18 + CEIL) * 0.5, CORE.y), Vector3(2.7, CEIL - F - 1.18, 2.7), Vector3(0, rot, 0))

## A cold aisle: two rack rows under a framed glass lid. The racks are furniture.
static func _pod(s: RefCounted, rng: RandomNumberGenerator, x0: float, z: float, live: bool) -> void:
	var lo := x0 - 0.45
	var hi := x0 + (POD_RACKS - 1) * 0.66 + 0.45
	var half := POD_HALF + 0.56
	for x: float in [lo, hi]:
		for side: float in [-1.0, 1.0]:
			s.solid("metal_grey", Vector3(x, F + 1.2, z + side * half), Vector3(0.1, 2.4, 0.1), "metal")
		s.box("metal_grey", Vector3(x, F + 2.45, z), Vector3(0.12, 0.1, half * 2.0 + 0.14))
		# the end frame of the aisle, open since the doors were taken off
		s.box("warning_stripe", Vector3(x, F + 2.32, z), Vector3(0.07, 0.14, POD_HALF * 2.0 - 1.1))
	for side: float in [-1.0, 1.0]:
		s.box("metal_grey", Vector3((lo + hi) * 0.5, F + 2.44, z + side * half), Vector3(hi - lo - 0.13, 0.08, 0.1))
	var panes := 6
	var w := (hi - lo) / panes
	for i in panes:
		var cx := lo + w * (i + 0.5)
		s.box("metal_black", Vector3(lo + w * i + 0.04, F + 2.43, z), Vector3(0.05, 0.04, half * 2.0 - 0.1))
		if rng.randf() < (0.18 if live else 0.5):
			# a fallen pane, hung from one edge
			if not live and i % 2 == 0:
				s.box("glass_dirty", Vector3(cx, F + 2.05, z + 0.35), Vector3(w - 0.12, 0.012, 1.0), Vector3(48, 0, 0))
			continue
		s.box("glass_dirty", Vector3(cx, F + 2.47, z), Vector3(w - 0.1, 0.012, half * 2.0 - 0.14))
	s.box("metal_black", Vector3((lo + hi) * 0.5, F + 2.395, z), Vector3(hi - lo - 0.3, 0.05, 0.2))
	if live:
		# short tubes under the pane frames, about one in four burnt out
		for i in panes:
			if rng.randf() > 0.24:
				s.box("screen", Vector3(lo + w * (i + 0.5), F + 2.362, z), Vector3(0.5, 0.014, 0.07))

static func _stack(s: RefCounted, rng: RandomNumberGenerator, x: float, z0: float, z1: float) -> void:
	var length := z1 - z0
	var mid := (z0 + z1) * 0.5
	s.collide("metal", Vector3(x, F + STACK_H * 0.5, mid), Vector3(0.84, STACK_H, length))
	s.box("metal_black", Vector3(x, F + STACK_H * 0.5, mid), Vector3(0.08, STACK_H - 0.06, length - 0.08))
	var bays := maxi(1, roundi(length / 2.0))
	var bay := length / bays
	for i in bays + 1:
		var z := clampf(z0 + bay * i, z0 + 0.035, z1 - 0.035)
		for side: float in [-0.38, 0.38]:
			s.box("metal_galv", Vector3(x + side, F + STACK_H * 0.5 + 0.03, z), Vector3(0.07, STACK_H, 0.07))
		s.box("metal_galv", Vector3(x, F + STACK_H + 0.07, z), Vector3(0.86, 0.06, 0.08))
	var shelves := 10
	for j in shelves:
		var y := F + 0.14 + j * 0.46
		s.box("metal_grey", Vector3(x, y, mid), Vector3(0.8, 0.035, length - 0.1))
		for i in bays:
			for side: float in [-0.22, 0.22]:
				var z := z0 + bay * i + 0.08
				var end := z0 + bay * (i + 1) - 0.08
				while z < end - 0.12:
					var w := minf(rng.randf_range(0.22, 0.85), end - z)
					if rng.randf() > 0.12:
						var mat: String = ["plastic_grey", "metal_black", "plastic_white", "plastic_grey", "metal_black"][rng.randi() % 5]
						var h := rng.randf_range(0.28, 0.34)
						s.box(mat, Vector3(x + side + signf(side) * rng.randf_range(0.0, 0.06), y + 0.019 + h * 0.5, z + w * 0.5), Vector3(0.3, h, w - 0.03))
						if rng.randf() < 0.07:
							s.box("light_green", Vector3(x + signf(side) * 0.405, y, z + 0.06), Vector3(0.012, 0.022, 0.035))
					z += w

## The retrieval robot, stopped halfway down its aisle with a cartridge in its grip.
static func _robot(s: RefCounted) -> void:
	var x := 254.35
	for rx: float in [x - 0.32, x + 0.32]:
		s.box("steel_dark", Vector3(rx, F + 0.13, 139.5), Vector3(0.09, 0.1, 30.4))
	var z := 124.6
	while z < 154.7:
		s.box("metal_grey", Vector3(x, F + 0.045, z), Vector3(0.86, 0.07, 0.16))
		z += 1.2
	s.solid("metal_white", Vector3(x, F + 0.44, 146.0), Vector3(0.9, 0.5, 1.3), "metal", Vector3.ZERO, 0.04)
	s.box("warning_stripe", Vector3(x, F + 0.3, 146.0), Vector3(0.93, 0.12, 1.2))
	s.solid("metal_white", Vector3(x - 0.1, F + 2.7, 146.4), Vector3(0.24, 4.0, 0.24), "metal")
	s.box("metal_black", Vector3(x - 0.1, F + 4.82, 146.4), Vector3(0.42, 0.3, 0.42))
	var shoulder := Vector3(x, F + 0.85, 145.7)
	var elbow := Vector3(x + 0.85, F + 2.0, 145.4)
	var wrist := Vector3(x + 0.05, F + 1.75, 144.4)
	s.mk.tube("metal_white", shoulder, elbow, 0.17, 0.13, 7)
	s.mk.tube("metal_white", elbow, wrist, 0.13, 0.09, 7)
	for p: Vector3 in [shoulder, elbow, wrist]:
		s.mk.sphere("steel_dark", p, Vector3.ONE * 0.18, 0)
	s.box("metal_black", wrist + Vector3(-0.2, -0.06, 0), Vector3(0.34, 0.22, 0.3))
	s.box("plastic_grey", wrist + Vector3(-0.45, -0.06, 0), Vector3(0.16, 0.28, 0.2))
	s.box("light_amber", Vector3(x - 0.1, F + 5.0, 146.4), Vector3(0.1, 0.07, 0.1))

## Cartridges swept off the shelves where someone searched the library.
static func _spilled_tapes(s: RefCounted, rng: RandomNumberGenerator) -> void:
	for heap: Vector2 in [Vector2(244.2, 147.0), Vector2(249.8, 176.0), Vector2(262.0, 130.0), Vector2(256.5, 160.5)]:
		for i in 70:
			var p := heap + Vector2(rng.randfn(0.0, 0.55), rng.randfn(0.0, 0.9))
			s.box(["plastic_grey", "metal_black", "plastic_white"][i % 3], Vector3(p.x, F + 0.04 + rng.randf() * 0.05, p.y), Vector3(0.26, 0.05, 0.17), Vector3(rng.randf_range(-12, 12), rng.randf_range(0, 360), rng.randf_range(-12, 12)))

## The west band, where someone tore the trunks out of the floor to cut the core off:
## pulled racks on their backs and coils across the aisle.
static func _gutted(s: RefCounted, rng: RandomNumberGenerator) -> void:
	for r: Array in [[146.5, 157.6, 24.0], [150.8, 167.4, -52.0], [165.0, 156.4, 74.0], [137.2, 158.2, -8.0]]:
		var rot := Vector3(0, r[2], 0)
		var at := Vector3(r[0], F + 0.32, r[1])
		s.solid("metal_black", at, Vector3(2.0, 0.62, 1.0), "metal", rot)
		var basis := Basis.from_euler(Vector3(0, deg_to_rad(r[2]), 0))
		for i in 11:
			s.box("steel_dark", at + basis * Vector3(-0.78 + i * 0.155, 0.317, 0), Vector3(0.11, 0.01, 0.86), rot)
	for heap: Vector2 in [Vector2(145.0, 161.0), Vector2(152.5, 159.8), Vector2(139.5, 163.6), Vector2(160.5, 161.0), Vector2(129.5, 160.0), Vector2(167.0, 165.5)]:
		for k in 7:
			var c := heap + Vector2(rng.randfn(0.0, 1.1), rng.randfn(0.0, 0.8))
			var radius := rng.randf_range(0.35, 0.8)
			var y := F + 0.035 + k * 0.009
			var turn := rng.randf_range(0.0, TAU)
			for i in 11:
				var a := turn + TAU * i / 12.0
				var b := turn + TAU * (i + 1) / 12.0
				s.mk.tube("rubber", Vector3(c.x + cos(a) * radius, y, c.y + sin(a) * radius * 0.75), Vector3(c.x + cos(b) * radius, y, c.y + sin(b) * radius * 0.75), 0.032, 0.032, 4, false)
		# a torn trunk still hanging from the tray above
		var top := Vector3(heap.x, 4.9, 162.75)
		var knee := Vector3(heap.x + rng.randf_range(-0.6, 0.6), 2.4, lerpf(162.75, heap.y, 0.6))
		s.mk.tube("rubber", top, knee, 0.07, 0.06, 5, false)
		s.mk.tube("rubber", knee, Vector3(heap.x, F + 0.07, heap.y), 0.06, 0.05, 5, false)

## Cable ladders running from the column out over the entrances, and the chilled mains.
static func _trays(s: RefCounted) -> void:
	_tray(s, Vector2(ROOM.position.x + 0.2, 162.75), Vector2(CORE.x - 1.7, 162.75), 4.9)
	_tray(s, Vector2(CORE.x + 1.7, 162.75), Vector2(ROOM.end.x - 0.2, 162.75), 4.9)
	_tray(s, Vector2(CORE.x, ROOM.position.y + 0.2), Vector2(CORE.x, CORE.y - 1.7), 5.25)
	_tray(s, Vector2(CORE.x, CORE.y + 1.7), Vector2(CORE.x, ROOM.end.y - 0.2), 5.25)
	for z: float in [133.0, 185.0]:
		_tray(s, Vector2(ROOM.position.x + 0.2, z), Vector2(ROOM.end.x - 0.2, z), 5.55)
	for z: float in [119.4, 120.1, 194.4]:
		s.mk.tube("metal_blue" if z == 120.1 else "metal_galv", Vector3(ROOM.position.x + 0.2, 5.75, z), Vector3(ROOM.end.x - 0.2, 5.75, z), 0.22, 0.22, 7)

static func _tray(s: RefCounted, a: Vector2, b: Vector2, y: float) -> void:
	var along_x := absf(b.x - a.x) > absf(b.y - a.y)
	var length := a.distance_to(b)
	var mid := (a + b) * 0.5
	var side := Vector2(0, 1) if along_x else Vector2(1, 0)
	var size := func(l: float, h: float, w: float) -> Vector3: return Vector3(l, h, w) if along_x else Vector3(w, h, l)
	for k: float in [-0.42, 0.42]:
		var p := mid + side * k
		s.box("metal_galv", Vector3(p.x, y, p.y), size.call(length, 0.11, 0.045))
	var n := int(length / 0.7)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		s.box("metal_galv", Vector3(p.x, y - 0.035, p.y), size.call(0.05, 0.025, 0.8))
		if i % 6 == 0:
			for k: float in [-0.44, 0.44]:
				var q := p + side * k
				s.mk.tube("steel_dark", Vector3(q.x, y, q.y), Vector3(q.x, CEIL, q.y), 0.014, 0.014, 4, false)
	for k: float in [-0.22, 0.02, 0.24]:
		var from := a + side * k
		var to := b + side * k
		s.mk.tube("rubber", Vector3(from.x, y + 0.03, from.y), Vector3(to.x, y + 0.03, to.y), 0.05, 0.05, 5, false)

## Red beacons over the three entrances, and the lantern in the operator's camp.
static func _beacons(s: RefCounted) -> void:
	for p: Vector3 in [Vector3(123.24, 3.7, 162.75), Vector3(271.86, 3.7, 162.75)]:
		s.box("metal_black", p, Vector3(0.14, 0.3, 0.9))
		s.box("light_red", p + Vector3(0.09 if p.x < 200.0 else -0.09, 0, 0), Vector3(0.05, 0.16, 0.7))
	s.box("metal_black", Vector3(201.4, F + 0.07, 127.2), Vector3(0.22, 0.14, 0.22))
	s.box("light_warm", Vector3(201.4, F + 0.23, 127.2), Vector3(0.14, 0.18, 0.14))

static func _lights(root: Node3D) -> void:
	var y: float = L.SUB
	var n := 0
	for k: Vector2 in [Vector2(0, -4.4), Vector2(0, 4.4), Vector2(-4.4, 0), Vector2(4.4, 0)]:
		Structures.lamp(root, "CoreGlow%d" % n, Vector3(CORE.x + k.x, y + 3.4, CORE.y + k.y), CYAN, 1.1, 12.0, "", n == 2)
		n += 1
	for p: Array in PODS:
		if not p[2]:
			continue
		n += 1
		Structures.lamp(root, "PodGlow%d" % n, Vector3(float(p[0]) + 3.6, y + 2.62, p[1]), CYAN, 0.7, 7.0, "", n % 3 == 0)
	for p: Vector2 in [Vector2(244, 146), Vector2(256, 143), Vector2(262, 178), Vector2(244, 180)]:
		n += 1
		Structures.lamp(root, "StackLight%d" % n, Vector3(p.x, y + 5.9, p.y), PALE, 0.9, 11.0, "light_ceiling", n % 3 == 0)
	Structures.lamp(root, "GutLight", Vector3(148.0, y + 5.9, 160.0), PALE, 0.9, 11.0, "light_ceiling", true)
	Structures.lamp(root, "OpsLight", Vector3(196.5, y + 5.9, 153.0), PALE, 0.7, 10.0, "light_ceiling", false)
	Structures.lamp(root, "RobotLamp", Vector3(254.8, y + 3.4, 145.4), Color(1.0, 0.62, 0.15), 0.6, 6.0, "", true)
	Structures.lamp(root, "WestBeacon", Vector3(124.2, y + 4.0, 162.75), RED, 0.8, 10.0, "", false)
	Structures.lamp(root, "EastBeacon", Vector3(270.9, y + 4.0, 162.75), RED, 0.8, 10.0, "", true)
	Structures.lamp(root, "SouthLamp", Vector3(203.0, y + 5.0, 189.0), CYAN, 0.7, 11.0, "", false)
	Structures.lamp(root, "CampLantern", Vector3(201.4, y + 1.5, 127.4), WARM, 0.9, 8.0, "", false)
