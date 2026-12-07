@tool
class_name ArchGenBoxes
extends RefCounted
## The data-only generator: a component made entirely of a list of primitives in its
## parameters, so a new decorative or infrastructure piece is a JSON row and no code.
##
## params.boxes   [{slot, c: [x, y, z], s: [x, y, z], yaw, bottom, solid, repeat: {axis, count,
##                 step}}, {slot, shape: "cyl", c, r, h, sides, solid}]
## params.sockets [{id, kind, pos, normal, width, height, tags}]
## params.size    [x, y, z] extent for the library
## Any number may be an expression over the numeric parameters ("length * 0.5"), so a piece
## can still be resized: `ranges` bound the numeric parameters as for any component.

static func _env(part: ArchPart) -> Dictionary:
	var names := PackedStringArray()
	var vals: Array = []
	for k: String in part.params:
		if part.params[k] is float or part.params[k] is int:
			names.append(k)
			vals.append(float(part.params[k]))
	return {"names": names, "vals": vals}

static func _ev(v, env: Dictionary, part: ArchPart) -> float:
	if v is float or v is int:
		return float(v)
	var ex := Expression.new()
	if ex.parse(String(v), env.names) != OK:
		part.fail("expression '%s' does not parse" % String(v))
		return 0.0
	var r = ex.execute(env.vals)
	if ex.has_execute_failed():
		part.fail("expression '%s' failed" % String(v))
		return 0.0
	return float(r)

static func _v3(a: Array, env: Dictionary, part: ArchPart) -> Vector3:
	return Vector3(_ev(a[0], env, part), _ev(a[1], env, part), _ev(a[2], env, part))

## Each spec expanded by its `repeat` into concrete {spec, offset} items.
static func _expand(part: ArchPart, env: Dictionary) -> Array:
	var out: Array = []
	for b: Dictionary in part.params.get("boxes", []):
		var n := 1
		var step := Vector3.ZERO
		if b.has("repeat"):
			n = maxi(1, int(_ev(b.repeat.get("count", 1), env, part)))
			var ax := int(b.repeat.get("axis", 0))
			step[ax] = _ev(b.repeat.get("step", 0.1), env, part)
		for i in n:
			out.append([b, step * i])
	return out

static func resolve(part: ArchPart) -> void:
	var env := _env(part)
	var sz: Array = part.params.get("size_box", [1, 1, 1])
	part.size = _v3(sz, env, part)
	for item in _expand(part, env):
		var b: Dictionary = item[0]
		if not bool(b.get("solid", false)):
			continue
		var c: Vector3 = _v3(b.c, env, part) + (item[1] as Vector3)
		if str(b.get("shape", "box")) == "cyl":
			var n := int(b.get("sides", 8))
			var poly := ArchMeshBuf.ngon(Vector2(c.x, c.z), _ev(b.r, env, part), n)
			var hh := _ev(b.h, env, part)
			part.prisms.append(ArchPrism.from_poly(poly, c.y - hh * 0.5, c.y + hh * 0.5))
		else:
			part.prisms.append(ArchPrism.from_box(c, _v3(b.s, env, part), float(b.get("yaw", 0.0))))
	for s: Dictionary in part.params.get("sockets", []):
		var sk := ArchSocket.make(String(s.id), String(s.kind), _v3(s.pos, env, part), _v3(s.normal, env, part), _ev(s.get("width", 0.0), env, part), _ev(s.get("height", 0.0), env, part))
		for tg in s.get("tags", []):
			sk.tags.append(String(tg))
		part.sockets[sk.id] = sk

static func build_mesh(part: ArchPart, buf: ArchMeshBuf) -> void:
	var env := _env(part)
	for item in _expand(part, env):
		var b: Dictionary = item[0]
		var slot := String(b.get("slot", "surface"))
		var c: Vector3 = _v3(b.c, env, part) + (item[1] as Vector3)
		if str(b.get("shape", "box")) == "cyl":
			var n := int(b.get("sides", 8))
			var hh := _ev(b.h, env, part)
			buf.prism(slot, slot, ArchMeshBuf.ngon(Vector2(c.x, c.z), _ev(b.r, env, part), n), c.y - hh * 0.5, c.y + hh * 0.5, bool(b.get("bottom", true)))
		elif absf(float(b.get("yaw", 0.0))) > 1e-6:
			buf.box_yaw(slot, c, _v3(b.s, env, part), float(b.yaw), bool(b.get("bottom", true)))
		else:
			buf.box(slot, c, _v3(b.s, env, part), bool(b.get("bottom", true)))
