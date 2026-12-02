extends RefCounted
## Draws the derailed freight train of the Shipping Terminal: a locomotive, freight cars
## on their bogies, the wreckage jammed between them and the track under them. It only
## draws: the solid blocks that make the train a barrier are laid in build.gd _train.
##
## Car frame: x along the car, y up from the ground, z across. +x points down the train
## (south). The locomotive's cab is at its -x end, so build.gd turns it round.

## Cars ahead of the locomotive's place in the list take these in turn, north to south.
const KINDS := ["boxcar", "tank", "containers", "hopper", "boxcar", "containers", "tank"]
const BOX_PAINT := ["rust", "metal_olive", "metal_blue", "metal_red"]
const RAIL_Z := 0.74
## The underside of every body.
const DECK := 1.32

static func car(mk: MeshKit, kind: String, length: float, n: int, wheels := true) -> void:
	_underframe(mk, length, wheels)
	match kind:
		"locomotive": _locomotive(mk, length)
		"tank": _tank(mk, length)
		"containers": _containers(mk, length, n)
		"hopper": _hopper(mk, length)
		_: _boxcar(mk, length, BOX_PAINT[n % BOX_PAINT.size()])

static func _underframe(mk: MeshKit, length: float, wheels: bool) -> void:
	mk.box("steel_dark", Vector3(0, 1.17, 0), Vector3(length - 0.12, 0.28, 2.76))
	# Deep centre sill, so the car does not float over its trucks.
	mk.box("steel_dark", Vector3(0, 0.92, 0), Vector3(length - 6.4, 0.24, 0.7))
	for e: float in [-1.0, 1.0]:
		mk.box("steel_dark", Vector3(e * (length * 0.5 + 0.18), 1.02, 0), Vector3(0.5, 0.2, 0.34))
		mk.box("rust", Vector3(e * (length * 0.5 - 0.02), 1.15, 0), Vector3(0.12, 0.42, 2.9))
		if not wheels:
			continue
		var x := e * (length * 0.5 - 2.3)
		mk.box("steel_dark", Vector3(x, 0.84, 0), Vector3(0.7, 0.4, 2.3))
		for s: float in [-1.0, 1.0]:
			mk.box("rust", Vector3(x, 0.6, s * 1.13), Vector3(2.7, 0.26, 0.16), 0.04)
			mk.box("steel_dark", Vector3(x, 0.8, s * 1.13), Vector3(0.9, 0.2, 0.2), 0.03)
		for dx: float in [-0.92, 0.92]:
			mk.tube("steel_dark", Vector3(x + dx, 0.5, -1.0), Vector3(x + dx, 0.5, 1.0), 0.09, 0.09, 6, false)
			for s: float in [-1.0, 1.0]:
				mk.tube("steel_dark", Vector3(x + dx, 0.5, s * 0.68), Vector3(x + dx, 0.5, s * 0.86), 0.47, 0.47, 12)
				mk.tube("rust", Vector3(x + dx, 0.5, s * 1.2), Vector3(x + dx, 0.5, s * 1.27), 0.13, 0.11, 8)

static func _boxcar(mk: MeshKit, length: float, paint: String) -> void:
	var l := length - 0.5
	mk.box(paint, Vector3(0, DECK + 1.43, 0), Vector3(l, 2.86, 2.9), 0.03)
	# Shallow pitched roof with a running board.
	mk.extrude("metal_grey", PackedVector2Array([Vector2(-l * 0.5 - 0.06, 4.15), Vector2(l * 0.5 + 0.06, 4.15), Vector2(l * 0.5, 4.3), Vector2(-l * 0.5, 4.3)]), 3.0)
	mk.box("rust", Vector3(0, 4.35, 0), Vector3(l - 0.4, 0.1, 0.7))
	for s: float in [-1.0, 1.0]:
		var x := -l * 0.5 + 0.12
		while x <= l * 0.5 - 0.1:
			if absf(x) > 2.0:
				mk.box(paint, Vector3(x, DECK + 1.42, s * 1.49), Vector3(0.14, 2.8, 0.09))
			x += 1.15
		# Sliding door, its rails and latch bar.
		mk.box("metal_grey" if paint != "metal_grey" else "rust", Vector3(0.1 * s, DECK + 1.3, s * 1.51), Vector3(3.3, 2.5, 0.08))
		for dx: float in [-1.1, 0.0, 1.1]:
			mk.box("rust", Vector3(0.1 * s + dx, DECK + 1.3, s * 1.565), Vector3(0.09, 2.34, 0.04))
		mk.box("steel_dark", Vector3(0.4, DECK + 2.64, s * 1.55), Vector3(6.4, 0.1, 0.1))
		mk.box("steel_dark", Vector3(0.4, DECK + 0.04, s * 1.55), Vector3(6.4, 0.1, 0.1))
	_ladders(mk, l, 1.5, 4.15)

static func _tank(mk: MeshKit, length: float) -> void:
	var half := length * 0.5 - 0.9
	var y := 2.86
	mk.tube("metal_black", Vector3(-half, y, 0), Vector3(half, y, 0), 1.45, 1.45, 14, false)
	for e: float in [-1.0, 1.0]:
		mk.tube("metal_black", Vector3(e * half, y, 0), Vector3(e * (half + 0.3), y, 0), 1.45, 1.08, 14, false)
		mk.tube("metal_black", Vector3(e * (half + 0.3), y, 0), Vector3(e * (half + 0.42), y, 0), 1.08, 0.3, 14)
		mk.box("steel_dark", Vector3(e * (half - 1.3), 1.55, 0), Vector3(0.5, 0.6, 2.2), 0.05)
	for x: float in [-half * 0.55, 0.0, half * 0.55]:
		mk.tube("rust", Vector3(x - 0.09, y, 0), Vector3(x + 0.09, y, 0), 1.49, 1.49, 14, false)
	mk.tube("rust", Vector3(0, y + 1.3, 0), Vector3(0, y + 1.66, 0), 0.62, 0.58, 10)
	for s: float in [-1.0, 1.0]:
		mk.box("metal_yellow", Vector3(0, y, s * 1.48), Vector3(2.4, 0.22, 0.05))
		mk.box("steel_dark", Vector3(0, y + 1.42, s * 0.82), Vector3(3.6, 0.06, 0.36))
		for x: float in [-1.7, 0.0, 1.7]:
			mk.box("steel_dark", Vector3(x, y + 1.2, s * 0.82), Vector3(0.07, 0.42, 0.07))
		for x: float in [-0.28, 0.28]:
			mk.box("steel_dark", Vector3(x, 2.75, s * 1.54), Vector3(0.07, 2.9, 0.07))
		for k in 8:
			mk.box("steel_dark", Vector3(0, 1.45 + k * 0.36, s * 1.54), Vector3(0.56, 0.05, 0.06))

static func _containers(mk: MeshKit, length: float, n: int) -> void:
	var each := (length - 1.0) * 0.5
	for i in 2:
		var x := (i - 0.5) * (each + 0.24)
		var paint: String = BOX_PAINT[(n + i * 3) % BOX_PAINT.size()]
		# The rear box has shifted on its pins.
		mk.push_at(Vector3(x, DECK + 0.01, 0.07 * i), Vector3(0, 2.2 * i, 0))
		mk.box(paint, Vector3(0, 1.45, 0), Vector3(each - 0.1, 2.9, 2.62), 0.02)
		for s: float in [-1.0, 1.0]:
			var rx := -each * 0.5 + 0.4
			while rx < each * 0.5 - 0.35:
				mk.box(paint, Vector3(rx, 1.45, s * 1.34), Vector3(0.18, 2.62, 0.07))
				rx += 0.42
			for rail_y: float in [0.09, 2.81]:
				mk.box("steel_dark", Vector3(0, rail_y, s * 1.34), Vector3(each - 0.06, 0.17, 0.1))
			for e: float in [-1.0, 1.0]:
				mk.box("steel_dark", Vector3(e * (each * 0.5 - 0.1), 1.45, s * 1.35), Vector3(0.18, 2.92, 0.12))
		mk.pop()

static func _hopper(mk: MeshKit, length: float) -> void:
	var h := length * 0.5 - 0.3
	mk.extrude("rust", PackedVector2Array([Vector2(-h, 3.0), Vector2(-h + 2.6, 1.55), Vector2(h - 2.6, 1.55), Vector2(h, 3.0), Vector2(h, 4.2), Vector2(-h, 4.2)]), 2.86)
	mk.box("steel_dark", Vector3(0, 4.27, 0), Vector3(h * 2.0 + 0.14, 0.16, 3.02))
	# Heaped load under a torn tarp.
	mk.extrude("tarp", PackedVector2Array([Vector2(-h + 0.5, 4.34), Vector2(h - 0.5, 4.34), Vector2(h * 0.45, 4.56), Vector2(-h * 0.3, 4.62)]), 2.5)
	for s: float in [-1.0, 1.0]:
		var x := -h + 0.4
		while x <= h - 0.3:
			mk.box("steel_dark", Vector3(x, 3.62, s * 1.48), Vector3(0.13, 1.16, 0.1))
			x += 1.35
		for e: float in [-1.0, 1.0]:
			mk.box("steel_dark", Vector3(e * (h - 0.15), 2.12, s * 1.3), Vector3(0.22, 1.66, 0.22))
	for x: float in [-3.0, 0.0, 3.0]:
		mk.box("steel_dark", Vector3(x, 1.42, 0), Vector3(1.7, 0.3, 1.8), 0.08)
	_ladders(mk, h * 2.0, 1.47, 4.15)

static func _locomotive(mk: MeshKit, length: float) -> void:
	var h := length * 0.5
	# Walkway deck, nose, cab, long hood and fuel tank.
	mk.box("metal_black", Vector3(0, DECK + 0.07, 0), Vector3(length - 0.2, 0.14, 3.06))
	mk.box("metal_olive", Vector3(-h + 1.25, 2.2, 0), Vector3(2.0, 1.55, 2.3), 0.18)
	mk.box("metal_olive", Vector3(-h + 3.55, 2.88, 0), Vector3(2.6, 2.9, 3.0), 0.06)
	mk.box("metal_black", Vector3(-h + 3.55, 4.4, 0), Vector3(2.85, 0.18, 3.06), 0.05)
	mk.box("metal_olive", Vector3(2.45, 2.63, 0), Vector3(length - 5.4, 2.4, 2.2), 0.12)
	mk.box("metal_black", Vector3(2.9, 3.93, 0), Vector3(length - 7.6, 0.22, 1.7), 0.06)
	for x: float in [-0.6, 2.0, 4.6]:
		mk.tube("steel_dark", Vector3(x, 4.02, 0), Vector3(x, 4.14, 0), 0.62, 0.62, 12)
	mk.box("steel_dark", Vector3(0, 0.74, 0), Vector3(length - 8.0, 0.72, 2.3), 0.22)
	# Windscreen and side windows.
	for s: float in [-1.0, 1.0]:
		mk.box("screen_off", Vector3(-h + 2.22, 3.56, s * 0.72), Vector3(0.08, 0.72, 1.1))
		for x: float in [-0.62, 0.62]:
			mk.box("screen_off", Vector3(-h + 3.55 + x, 3.56, s * 1.51), Vector3(0.9, 0.74, 0.06))
		mk.box("metal_yellow", Vector3(-h + 3.55, 2.62, s * 1.52), Vector3(2.5, 0.28, 0.04))
		# Engine-room doors and the handrail along the walkway.
		var x := -h + 5.9
		while x < h - 1.0:
			mk.box("metal_olive", Vector3(x, 2.55, s * 1.13), Vector3(0.9, 1.9, 0.07), 0.02)
			mk.box("steel_dark", Vector3(x + 0.55, 1.98, s * 1.47), Vector3(0.06, 1.06, 0.06))
			x += 1.25
		mk.box("metal_yellow", Vector3(2.5, 2.5, s * 1.47), Vector3(length - 5.6, 0.06, 0.06))
		mk.box("metal_white", Vector3(-h + 0.22, 2.7, s * 0.3), Vector3(0.08, 0.2, 0.22))
	mk.box("metal_yellow", Vector3(-h + 0.2, 1.9, 0), Vector3(0.1, 0.5, 2.34))
	# Snow plough.
	mk.extrude("steel_dark", PackedVector2Array([Vector2(-h - 0.35, 0.16), Vector2(-h + 0.35, 0.16), Vector2(-h + 0.35, 0.95), Vector2(-h + 0.05, 0.95)]), 2.9)

static func _ladders(mk: MeshKit, length: float, z: float, top: float) -> void:
	for e: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var x := e * (length * 0.5 - 0.55)
			for dx: float in [-0.24, 0.24]:
				mk.box("steel_dark", Vector3(x + dx, (DECK + top) * 0.5, s * (z + 0.08)), Vector3(0.05, top - DECK, 0.05))
			var y := DECK + 0.2
			while y < top:
				mk.box("steel_dark", Vector3(x, y, s * (z + 0.08)), Vector3(0.46, 0.045, 0.045))
				y += 0.36

## Torn plate, a spilled box and bent frame jammed between two cars, filling the coupler
## block so nothing solid there is invisible. Same frame, centred on the gap.
static func wreckage(mk: MeshKit, gap: float, n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7100 + n
	mk.box("steel_dark", Vector3(0, 1.05, 0), Vector3(gap + 0.9, 0.24, 0.4))
	var y := 0.25
	var k := 0
	while y < 3.7:
		var tall := rng.randf_range(0.55, 0.95)
		var paint: String = ["rust", "metal_olive", "metal_grey", "rust"][rng.randi() % 4]
		mk.box(paint, Vector3(rng.randf_range(-0.12, 0.12), y + tall * 0.45, rng.randf_range(-0.3, 0.3)),
			Vector3(gap * rng.randf_range(0.65, 0.95), tall, rng.randf_range(1.1, 1.9)), 0.07,
			Vector3(rng.randf_range(-12, 12), rng.randf_range(-24, 24), rng.randf_range(-16, 16)))
		y += tall * 0.74
		k += 1
	for i in 4:
		mk.tube("steel_dark", Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(0.2, 1.4), rng.randf_range(-1.3, 1.3)),
			Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(2.4, 4.1), rng.randf_range(-1.3, 1.3)), 0.07, 0.05, 5)

## Ballast, sleepers and rails along `curve` (world x, z) from distance s0 to s1.
static func track(mk: MeshKit, curve: Curve2D, s0: float, s1: float) -> void:
	var s := s0
	while s < s1:
		var end := minf(s + 2.0, s1)
		var a := curve.sample_baked(s)
		var b := curve.sample_baked(end)
		mk.push(frame(a, b, 0.0))
		var l := a.distance_to(b) + 0.06
		mk.box("gravel", Vector3(0, 0.012, 0), Vector3(l, 0.03, 3.9))
		for side: float in [-1.0, 1.0]:
			mk.box("rust", Vector3(0, 0.115, side * RAIL_Z), Vector3(l, 0.11, 0.08))
		for i in 3:
			mk.box("wood_dark", Vector3(-0.66 + i * 0.66, 0.046, 0), Vector3(0.24, 0.05, 2.5))
		mk.pop()
		s = end

## The car frame for a car from `a` to `b` (world x, z), its ground at height y.
static func frame(a: Vector2, b: Vector2, y: float) -> Transform3D:
	var d := (b - a).normalized()
	var m := (a + b) * 0.5
	return Transform3D(Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(-d.y, 0, d.x)), Vector3(m.x, y, m.y))
