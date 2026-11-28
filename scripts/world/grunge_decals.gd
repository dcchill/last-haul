class_name GrungeDecals
extends RefCounted
## Story decals for the Outbreak Perimeter (Art Direction Bible: "Use decals for
## storytelling: blood trails, leaks, scorch marks"). Placed once per build with a
## fixed seed per room, so every raid shows the same history:
##   rooms     - grime on the floor, leaks and drips running down solid wall
##               (never across doors or windows), blood in clinical and
##               contamination rooms, the odd scorch mark
##   buildings - leak streaks and grime down exterior facades
## Textures come from tools/textures/prep_textures.gd (DECALS). Decals skip the
## CHARACTER_LAYER so they never paint onto infected.

## Render layer (bit) infected meshes are moved to so story decals leave them alone.
const CHARACTER_LAYER := 1 << 12  # 10 and 11 belong to DPMBody (first-person body layers)
## Total budget. Distance fade keeps the number drawn at once to a few dozen.
const MAX_DECALS := 2600
const FADE_BEGIN := 32.0
const CLINICAL := ["ward", "icu", "nurse", "er", "radiology", "pharmacy"]
const CONTAMINATED := ["biolab", "isolation", "cold", "lab"]

var zone: ZonePerimeter
var root: Node3D
var count := 0
var _tex: Dictionary = {}

func _init(zone_: ZonePerimeter) -> void:
	zone = zone_

func build() -> void:
	root = Node3D.new()
	root.name = "GrungeDecals"
	zone.add_child(root)
	# Facades first: there are few of them and they are seen from far off.
	for b in zone.map_data.get("buildings", []):
		_facade(b.rect, hash(String(b.name)))
	for room in zone.interior_rooms:
		if count >= MAX_DECALS:
			break
		_room(room)

func _room(f: Interiors) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(Vector3(f.world(Vector3(f.rect.position.x, f.y, f.rect.position.y))).round()))
	var r := f.rect
	var bloody := f.recipe in CLINICAL or f.recipe in CONTAMINATED
	# Floor grime gathers toward the walls and corners rather than mid-floor.
	if rng.randf() < 0.65:
		var p := Vector2(rng.randf_range(r.position.x + 0.4, r.end.x - 0.4), rng.randf_range(r.position.y + 0.4, r.end.y - 0.4))
		var s := minf(rng.randf_range(1.2, 2.6), minf(r.size.x, r.size.y))
		_floor(f, p, s, "grime_patch", 0.75, rng.randf() * TAU)
	if bloody and rng.randf() < (0.7 if f.recipe in CONTAMINATED else 0.4):
		var p := r.get_center() + Vector2(rng.randf_range(-0.3, 0.3) * r.size.x, rng.randf_range(-0.3, 0.3) * r.size.y)
		if rng.randf() < 0.5:
			_floor(f, p, rng.randf_range(0.9, 1.6), "blood_pool", 0.9, rng.randf() * TAU)
		else:
			# A drag trail: long and narrow, pointing at the door.
			var door := f._wall_point(f.door_wall, f.door_at + f.door_w * 0.5)
			var ang := atan2(door.x - p.x, door.y - p.y)
			_floor(f, p, 1.0, "blood_smear", 0.9, ang, Vector2(0.9, minf(3.2, p.distance_to(door))))
	elif rng.randf() < 0.05:
		_floor(f, r.get_center(), rng.randf_range(1.2, 2.2), "scorch", 0.85, rng.randf() * TAU)
	# Water finds its way down the walls.
	var walls := ["n", "e", "s", "w"]
	var n_leaks := 2 if rng.randf() < 0.3 else (1 if rng.randf() < 0.7 else 0)
	for i in n_leaks:
		var w: String = walls[rng.randi() % 4]
		var spans: Array = f._solid_spans(w)
		if spans.is_empty():
			continue
		var sp: Vector2 = spans[rng.randi() % spans.size()]
		var width := minf(rng.randf_range(0.9, 2.0), sp.y - sp.x - 0.2)
		if width < 0.6:
			continue
		var t := rng.randf_range(sp.x + width * 0.5 + 0.1, sp.y - width * 0.5 - 0.1)
		var kind: String = ["leak_stain", "drips", "drips_b", "streaks"][rng.randi() % 4]
		if bloody and rng.randf() < 0.25:
			kind = "blood_smear"
		_wall(f, w, t, width, kind)

## Floor decal at room-local (x, z), rotated `ang` about Y. `stretch` scales (x, z).
func _floor(f: Interiors, p: Vector2, s: float, kind: String, alpha: float, ang: float, stretch := Vector2.ONE) -> void:
	var at := f.world(Vector3(p.x, f.y + 0.1, p.y))
	var basis := f.b.root.transform.basis * Basis(Vector3.UP, ang)
	_add(kind, Transform3D(basis, at), Vector3(s * stretch.x, 0.5, s * stretch.y), alpha)

## Wall decal on wall `w` of the room at offset `t`, running from near the ceiling down.
func _wall(f: Interiors, w: String, t: float, width: float, kind: String) -> void:
	var p2 := f._wall_point(w, t)
	var n2 := f._normal(w)
	var h := 2.5
	var local := Vector3(p2.x + n2.x * 0.05, f.y + 0.2 + h * 0.5, p2.y + n2.y * 0.05)
	var xf := f.b.root.transform
	var n := (xf.basis * Vector3(n2.x, 0, n2.y)).normalized()
	_add(kind, Transform3D(_facing(n), xf * local), Vector3(width, 0.6, h), 0.85)

## Leak streaks and grime down the outside of a building footprint (zone space).
func _facade(r: Rect2, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var sides := [
		[Vector2(r.position.x, r.end.y), Vector2(1, 0), Vector3(0, 0, 1), r.size.x],
		[Vector2(r.position.x, r.position.y), Vector2(1, 0), Vector3(0, 0, -1), r.size.x],
		[Vector2(r.position.x, r.position.y), Vector2(0, 1), Vector3(-1, 0, 0), r.size.y],
		[Vector2(r.end.x, r.position.y), Vector2(0, 1), Vector3(1, 0, 0), r.size.y],
	]
	for sd in sides:
		var length: float = sd[3]
		var n: Vector3 = sd[2]
		var k := int(length / 9.0)
		for i in k:
			if rng.randf() > 0.55 or count >= MAX_DECALS:
				continue
			var t := (i + rng.randf_range(0.2, 0.8)) * length / float(k)
			var p: Vector2 = (sd[0] as Vector2) + (sd[1] as Vector2) * t
			var h := rng.randf_range(2.5, 4.0)
			var at := Vector3(p.x, 0.2 + h * 0.5, p.y) + n * 0.25
			var kind: String = ["streaks", "leak_stain", "drips"][rng.randi() % 3]
			_add(kind, Transform3D(_facing(n), at), Vector3(rng.randf_range(1.2, 2.6), 1.2, h), 0.8)

## Basis whose -Y projects into a wall with outward normal n, and whose +Z runs
## down the wall, so drips and leaks fall the right way.
static func _facing(n: Vector3) -> Basis:
	var x := n.cross(Vector3.DOWN).normalized()
	return Basis(x, n, x.cross(n))

func _add(kind: String, xf: Transform3D, size: Vector3, alpha: float) -> void:
	if count >= MAX_DECALS:
		return
	count += 1
	var d := Decal.new()
	d.texture_albedo = _texture(kind)
	d.size = size
	d.transform = xf
	d.modulate = Color(1, 1, 1, alpha)
	d.normal_fade = 0.35
	d.upper_fade = 0.15
	d.lower_fade = 0.15
	d.cull_mask = 0xFFFFF & ~CHARACTER_LAYER
	d.distance_fade_enabled = true
	d.distance_fade_begin = FADE_BEGIN
	d.distance_fade_length = 10.0
	root.add_child(d)

func _texture(kind: String) -> Texture2D:
	if not _tex.has(kind):
		_tex[kind] = load("res://assets/textures/decals/%s.png" % kind)
	return _tex[kind]
