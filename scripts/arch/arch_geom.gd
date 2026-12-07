@tool
class_name ArchGeom
extends RefCounted
## The procedural generators. Each category has two halves: resolve() fixes a part's real
## size, sockets and collision from its parameters (cheap, no meshes), and build_mesh()
## writes the faces into an ArchMeshBuf. Local frame: walls run along +x from 0 with their
## centreline on z = 0 and stand on y = 0; floors have their top at y = 0.

## The height at the far end: `height_end`, where 0 means the same as `height`.
static func end_height(p: Dictionary, start: float) -> float:
	var e: float = p.get("height_end", 0.0)
	return e if e > 0.0 else start

static func resolve(part: ArchPart) -> void:
	match part.def.generator:
		"wall": ArchWall.resolve(part)
		"corner": _corner_resolve(part)
		"junction": _junction_resolve(part)
		"floor": ArchSlab.resolve(part, false)
		"ceiling": ArchSlab.resolve(part, true)
		"beam": _beam_resolve(part)
		"trim": _trim_resolve(part)
		"kit": _kit_resolve(part)
		_:
			var g = _custom(part.def.generator)
			if g == null:
				part.fail("unknown generator '%s'" % part.def.generator)
			else:
				g.resolve(part)

static func build_mesh(part: ArchPart, buf: ArchMeshBuf) -> void:
	match part.def.generator:
		"wall": ArchWall.build_mesh(part, buf)
		"corner": _corner_mesh(part, buf)
		"junction": _junction_mesh(part, buf)
		"floor": ArchSlab.build_mesh(part, buf, false)
		"ceiling": ArchSlab.build_mesh(part, buf, true)
		"beam": _beam_mesh(part, buf)
		"trim": _trim_mesh(part, buf)
		"kit": pass
		_:
			var g = _custom(part.def.generator)
			if g != null:
				g.build_mesh(part, buf)

static var _registry := {}

static func clear_registry() -> void:
	_registry = {}

## A generator registered in the catalog (`generators`: name to script path). Each is a
## script with static resolve(part) and build_mesh(part, buf), so a new family of geometry is
## a new file and a catalog row, not a change to this one.
static func _custom(name: String) -> Object:
	if not _registry.has(name):
		var path: String = ArchCatalog.document().get("generators", {}).get(name, "")
		_registry[name] = load(path) if path != "" else null
	return _registry[name]

# ---------------------------------------------------------------- corners and posts

## Outline (x, z) of a mitred two-arm wall around the vertex at the origin.
static func corner_outline(angle_deg: float, arm: float, t: float) -> PackedVector2Array:
	var a := Vector2(-1, 0)
	var th := deg_to_rad(angle_deg)
	var b := Vector2(-cos(th), sin(th))
	var pa := a.orthogonal()
	if pa.dot(b) < 0.0:
		pa = -pa
	var pb := b.orthogonal()
	if pb.dot(a) < 0.0:
		pb = -pb
	var h := t * 0.5
	var inner := _isect(pa * h, a, pb * h, b)
	var outer := _isect(-pa * h, a, -pb * h, b)
	return PackedVector2Array([a * arm - pa * h, outer, b * arm - pb * h, b * arm + pb * h, inner, a * arm + pa * h])

static func _isect(p: Vector2, d: Vector2, q: Vector2, e: Vector2) -> Vector2:
	var den := d.cross(e)
	if absf(den) < 1e-6:
		return p
	return p + d * ((q - p).cross(e) / den)

static func _corner_resolve(part: ArchPart) -> void:
	var p := part.params
	var arm: float = p.arm
	var t: float = p.thickness
	var H: float = p.height
	var ang: float = p.angle
	var th := deg_to_rad(ang)
	var a_dir := Vector3(-1, 0, 0)
	var b_dir := Vector3(-cos(th), 0, sin(th))
	part.sockets["a"] = ArchSocket.make("a", "wall_end", a_dir * arm, a_dir, t, H)
	part.sockets["b"] = ArchSocket.make("b", "wall_end", b_dir * arm, b_dir, t, H)
	part.prisms.append(ArchPrism.from_box(Vector3(-arm * 0.5 + t * 0.25, H * 0.5, 0), Vector3(arm + t * 0.5, H, t)))
	part.prisms.append(ArchPrism.from_box(b_dir * arm * 0.5 + Vector3(0, H * 0.5, 0), Vector3(arm, H, t), rad_to_deg(atan2(-b_dir.z, b_dir.x))))
	part.size = Vector3(arm * 2.0, H, arm * 2.0)

static func _corner_mesh(part: ArchPart, buf: ArchMeshBuf) -> void:
	var p := part.params
	buf.prism("surface", "surface", corner_outline(p.angle, p.arm, p.thickness), 0.0, p.height, false)

static func _junction_resolve(part: ArchPart) -> void:
	var p := part.params
	var s: float = p.size
	var H: float = p.height
	var t: float = p.thickness
	for d in [["px", Vector3.RIGHT], ["nx", Vector3.LEFT], ["pz", Vector3.BACK], ["nz", Vector3.FORWARD]]:
		var sk := ArchSocket.make(d[0], "wall_end", (d[1] as Vector3) * s * 0.5, d[1], t, H)
		sk.tags = PackedStringArray(["accept_lower"])
		part.sockets[d[0]] = sk
	part.prisms.append(ArchPrism.from_box(Vector3(0, H * 0.5, 0), Vector3(s, H, s)))
	part.size = Vector3(s, H, s)

static func _junction_mesh(part: ArchPart, buf: ArchMeshBuf) -> void:
	buf.box("surface", Vector3(0, part.params.height * 0.5, 0), Vector3(part.params.size, part.params.height, part.params.size), false)

# ---------------------------------------------------------------- floors and ceilings

static func outline_of(part: ArchPart) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var o: Array = part.params.get("outline", [])
	if o.size() >= 3:
		for q in o:
			pts.append(Vector2(float(q[0]), float(q[1])))
	else:
		var sz: Array = part.params.get("size", [4.0, 4.0])
		var hx := float(sz[0]) * 0.5
		var hz := float(sz[1]) * 0.5
		pts = PackedVector2Array([Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)])
	return pts

# ---------------------------------------------------------------- beams and trim

static func _beam_resolve(part: ArchPart) -> void:
	var p := part.params
	var L: float = p.length
	var w: float = p.width
	var d: float = p.depth
	part.size = Vector3(L, d, w)
	part.prisms.append(ArchPrism.from_box(Vector3(L * 0.5, d * 0.5, 0), Vector3(L, d, w)))
	part.sockets["seat_start"] = ArchSocket.make("seat_start", "support_seat", Vector3.ZERO, Vector3.DOWN, w)
	part.sockets["seat_end"] = ArchSocket.make("seat_end", "support_seat", Vector3(L, 0, 0), Vector3.DOWN, w)

static func _beam_mesh(part: ArchPart, buf: ArchMeshBuf) -> void:
	var p := part.params
	var web: float = p.width * 0.18
	var d: float = p.depth
	var L: float = p.length
	var w: float = p.width
	var fl := d * 0.14
	match str(p.get("section", "i")):
		"box":
			buf.box("surface", Vector3(L * 0.5, d * 0.5, 0), Vector3(L, d, w))
		"reinforced":
			# A deep concrete beam with steel bearing plates at the ends and stiffener ribs
			# along both faces: the heavy structural member of a containment or plant room.
			buf.box("surface", Vector3(L * 0.5, d * 0.5, 0), Vector3(L, d, w))
			for x in [0.0, L]:
				buf.box("trim", Vector3(clampf(x, 0.06, L - 0.06), d * 0.5, 0), Vector3(0.12, d + 0.06, w + 0.06))
			var n := maxi(1, floori(L / 1.0))
			for i in range(1, n):
				var x := L * i / n
				for sgn in [1.0, -1.0]:
					buf.box("detail", Vector3(x, d * 0.5, sgn * (w * 0.5 + 0.012)), Vector3(0.08, d * 0.9, 0.024), false)
		_:
			# I-section: two flanges and a web, so a beam reads as steel rather than a block.
			buf.box("surface", Vector3(L * 0.5, fl * 0.5, 0), Vector3(L, fl, w))
			buf.box("surface", Vector3(L * 0.5, d - fl * 0.5, 0), Vector3(L, fl, w))
			buf.box("surface", Vector3(L * 0.5, d * 0.5, 0), Vector3(L, d - fl * 2.0 + 0.004, web))

static func _trim_resolve(part: ArchPart) -> void:
	var p := part.params
	var L: float = p.length
	var top: bool = p.mount == "top"
	part.size = Vector3(L, p.height, p.depth)
	part.sockets["mount"] = ArchSocket.make("mount", "trim_top" if top else "trim_base", Vector3(L * 0.5, 0, 0), Vector3.FORWARD, L)

static func _trim_mesh(part: ArchPart, buf: ArchMeshBuf) -> void:
	var p := part.params
	var L: float = p.length
	var h: float = p.height
	var d: float = p.depth
	if p.mount != "top":
		buf.box("trim", Vector3(L * 0.5, h * 0.5, d * 0.5), Vector3(L, h, d), false)
		return
	# Cornice: a fillet between wall and ceiling, profile (z, y) = (0, -h), (d, 0), (0, 0).
	var a := Vector3(0, -h, 0)
	var b := Vector3(L, -h, 0)
	var c := Vector3(L, 0, d)
	var e := Vector3(0, 0, d)
	buf.quad("trim", a, b, c, e, Vector3(0, -d, h).normalized())
	buf.tri("trim", a, Vector3.ZERO, e, Vector3.LEFT)
	buf.tri("trim", b, Vector3(L, 0, 0), c, Vector3.RIGHT)

# ---------------------------------------------------------------- handcrafted

static func _kit_resolve(part: ArchPart) -> void:
	var def := part.def
	part.size = def.size
	for s in def.sockets:
		part.sockets[s.id] = s.duplicate()
	for b in def.boxes:
		part.prisms.append(ArchPrism.from_box(b[0], b[1]))
