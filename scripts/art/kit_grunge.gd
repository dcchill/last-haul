class_name KitGrunge
extends RefCounted
## Grime for an abandoned interior, placed by rule instead of scattered: dirt collects
## along wall feet and in corners, water leaks down from the ceiling line, and the middle
## of a floor stays the cleanest because that is where people walked. The PBR "abandoned"
## variant gives every surface its own wear; these decals add what a material can't know
## about: where the walls, corners and ceiling are. Deterministic per room and seed.
##
## room: {rect: Rect2 (world x, z), y: floor height, h: ceiling height above the floor,
##        doors: [Vector2] doorway points (kept free of wall decals),
##        level: 0..1 how neglected (1 is the "abandoned" target), seed}
## Returns Decal nodes in world space; the caller adds them under one parent.
##
## Decals are budgeted: Forward+ clusters at most 512 lights, decals and probes in view,
## and the maps share a decal budget (check_look.py). The counts below give a 29 x 27 m
## lab about 40; the material's own wear carries the rest. Alpha keeps to the maps'
## 0.7-0.95 convention; `level` thins the count instead.

const DIR := "res://assets/textures/decals/%s.png"
## Wall decals keep this far from a doorway's centre.
const DOOR_CLEAR := 1.1
## Shorter walls get no patch of their own, and a room narrower than this keeps two corners.
const SHORT_WALL := 4.0

static func dress(room: Dictionary) -> Array[Decal]:
	var out: Array[Decal] = []
	var r: Rect2 = room.rect
	var y: float = room.get("y", 0.0)
	var h: float = room.get("h", 3.0)
	var level: float = room.get("level", 1.0)
	var doors: Array = room.get("doors", [])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("grunge|" + str(room.get("seed", 0)) + "|" + str(r))
	if level <= 0.0 or r.size.x < 1.0 or r.size.y < 1.0:
		return out
	# Each wall as [start, end, inward normal].
	var a := r.position
	var b := r.end
	var walls := [
		[Vector2(a.x, a.y), Vector2(b.x, a.y), Vector2(0, 1)],
		[Vector2(b.x, a.y), Vector2(b.x, b.y), Vector2(-1, 0)],
		[Vector2(b.x, b.y), Vector2(a.x, b.y), Vector2(0, -1)],
		[Vector2(a.x, b.y), Vector2(a.x, a.y), Vector2(1, 0)],
	]
	for w: Array in walls:
		var p0: Vector2 = w[0]
		var p1: Vector2 = w[1]
		var n: Vector2 = w[2]
		var length := p0.distance_to(p1)
		var along := (p1 - p0) / length
		# Dirt drifts against the wall foot, a long patch every several metres.
		# Walls under SHORT_WALL are too short to hold a patch of their own (a closet, a stair
		# landing): their dirt comes from the corners and the material.
		var count := (int(length / 8.0 * level) + 1) if length >= SHORT_WALL else 0
		for i in count:
			var u := (i + rng.randf_range(0.3, 0.7)) / count * length
			var size := rng.randf_range(1.6, 2.8) * minf(1.0, minf(r.size.x, r.size.y) / 3.6)
			var c := p0 + along * u + n * (size * 0.3)
			out.append(_floor_decal("grime_patch", c, y, size, rng.randf_range(0, 360), rng.randf_range(0.72, 0.85)))
		# Leaks from the ceiling line and splash at the foot, kept off doorways.
		var leaks := int(length / 12.0 * level + rng.randf())
		for i in leaks:
			var u := rng.randf_range(0.8, length - 0.8)
			var at := p0 + along * u
			if doors.any(func(d): return (d as Vector2).distance_to(at) < DOOR_CLEAR):
				continue
			var tall := minf(rng.randf_range(1.2, 2.4), h - 0.3)
			var width := rng.randf_range(0.9, 1.8)
			var tex: String = ["leak_stain", "streaks", "leak_stain", "drips"][rng.randi() % 4]
			out.append(_wall_decal(tex, at, n, y + h - tall * 0.5, width, tall, rng.randf_range(0.75, 0.9)))
		var splashes := int(length / 16.0 * level)
		for i in splashes:
			var u := rng.randf_range(0.5, length - 0.5)
			var at := p0 + along * u
			if doors.any(func(d): return (d as Vector2).distance_to(at) < DOOR_CLEAR):
				continue
			out.append(_wall_decal("grime_patch", at, n, y + 0.3, rng.randf_range(1.4, 2.6), 0.6, rng.randf_range(0.72, 0.85)))
	# Corners hold the darkest dirt.
	var corners: Array = [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]
	if minf(r.size.x, r.size.y) < SHORT_WALL:
		corners = [a, b]       # a narrow room keeps two diagonal corners
	for corner: Vector2 in corners:
		var inward := (r.get_center() - corner).normalized()
		out.append(_floor_decal("grime_patch", corner + inward * 0.5, y, rng.randf_range(1.0, 1.6), rng.randf_range(0, 360), 0.9))
	# A few stains out on the floor: spills and where rain came through.
	var open := int(r.get_area() / 150.0 * level)
	for i in open:
		var p := Vector2(rng.randf_range(a.x + 1.0, b.x - 1.0), rng.randf_range(a.y + 1.0, b.y - 1.0))
		var tex := "leak_stain" if rng.randf() < 0.35 else "grime_patch"
		out.append(_floor_decal(tex, p, y, rng.randf_range(1.4, 2.6), rng.randf_range(0, 360), rng.randf_range(0.72, 0.85)))
	return out

static func _decal(tex: String, xf: Transform3D, size: Vector3, alpha: float) -> Decal:
	var d := Decal.new()
	d.name = tex.to_pascal_case()
	d.texture_albedo = load(DIR % tex)
	d.transform = xf
	d.size = size
	d.modulate = Color(1, 1, 1, clampf(alpha, 0.0, 1.0))
	d.normal_fade = 0.35
	d.upper_fade = 0.15
	d.lower_fade = 0.15
	d.distance_fade_enabled = true
	d.distance_fade_begin = 32.0
	# Not on the player's view model or characters (render layers 11 and 20).
	d.cull_mask = 1044479
	return d

static func _floor_decal(tex: String, p: Vector2, y: float, size: float, yaw: float, alpha: float) -> Decal:
	var xf := Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0)), Vector3(p.x, y + 0.04, p.y))
	return _decal(tex, xf, Vector3(size, 0.3, size), alpha)

## Projects into the wall whose inward normal is `n`; image up is world up.
static func _wall_decal(tex: String, at: Vector2, n: Vector2, centre_y: float, width: float, tall: float, alpha: float) -> Decal:
	var normal := Vector3(n.x, 0, n.y)
	var down := Vector3.DOWN
	var basis := Basis(normal.cross(down), normal, down)
	# The rectangle may be a wall's centre line or its face: reach both.
	var pos := Vector3(at.x, centre_y, at.y) + normal * 0.1
	return _decal(tex, Transform3D(basis, pos), Vector3(width, 0.5, tall), alpha)
