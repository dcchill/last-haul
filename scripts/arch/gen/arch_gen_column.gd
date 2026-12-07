@tool
class_name ArchGenColumn
extends RefCounted
## Columns: square, round (a regular polygon of `sides`) or steel H-section, with an optional
## plinth and capital. Four wall sockets accept walls up to the column's height; the top
## carries beams. Parameters: shape, size, height, thickness (of the walls it accepts), sides,
## base, capital.

static func resolve(part: ArchPart) -> void:
	var p := part.params
	var s: float = p.size
	var H: float = p.height
	var t: float = p.thickness
	var half := s * 0.5
	if str(p.shape) == "round":
		var poly := ArchMeshBuf.ngon(Vector2.ZERO, half / cos(PI / int(p.sides)), int(p.sides), 180.0 / int(p.sides))
		part.prisms.append(ArchPrism.from_poly(poly, 0.0, H))
	else:
		part.prisms.append(ArchPrism.from_box(Vector3(0, H * 0.5, 0), Vector3(s, H, s)))
	part.size = Vector3(s, H, s)
	for d in [["px", Vector3.RIGHT], ["nx", Vector3.LEFT], ["pz", Vector3.BACK], ["nz", Vector3.FORWARD]]:
		var sk := ArchSocket.make(d[0], "wall_end", (d[1] as Vector3) * half, d[1], t, H)
		sk.tags = PackedStringArray(["accept_lower"])
		part.sockets[d[0]] = sk
	part.sockets["top"] = ArchSocket.make("top", "support_top", Vector3(0, H, 0), Vector3.UP, s)

static func build_mesh(part: ArchPart, buf: ArchMeshBuf) -> void:
	var p := part.params
	var s: float = p.size
	var H: float = p.height
	var half := s * 0.5
	var base_h := 0.25 if bool(p.base) else 0.0
	var cap_h := 0.2 if bool(p.capital) else 0.0
	match str(p.shape):
		"round":
			var n := int(p.sides)
			var r := half / cos(PI / n)
			buf.prism("surface", "surface", ArchMeshBuf.ngon(Vector2.ZERO, r, n, 180.0 / n), base_h, H - cap_h, false)
			if base_h > 0.0:
				buf.prism("trim", "trim", ArchMeshBuf.ngon(Vector2.ZERO, r * 1.28, n, 180.0 / n), 0.0, base_h, true)
			if cap_h > 0.0:
				buf.prism("trim", "trim", ArchMeshBuf.ngon(Vector2.ZERO, r * 1.28, n, 180.0 / n), H - cap_h, H, true)
		"h":
			var fl := s * 0.12
			var web := s * 0.09
			buf.box("surface", Vector3(0, H * 0.5, -half + fl * 0.5), Vector3(s, H, fl))
			buf.box("surface", Vector3(0, H * 0.5, half - fl * 0.5), Vector3(s, H, fl))
			buf.box("surface", Vector3(0, H * 0.5, 0), Vector3(web, H, s - fl * 2.0 + 0.004))
			buf.box("trim", Vector3(0, 0.01, 0), Vector3(s + 0.12, 0.02, s + 0.12))
			buf.box("trim", Vector3(0, H - 0.01, 0), Vector3(s + 0.12, 0.02, s + 0.12), false)
		_:
			buf.box("surface", Vector3(0, (base_h + H - cap_h) * 0.5, 0), Vector3(s, H - cap_h - base_h, s), false)
			if base_h > 0.0:
				buf.box("trim", Vector3(0, base_h * 0.5, 0), Vector3(s + 0.12, base_h, s + 0.12))
			if cap_h > 0.0:
				buf.box("trim", Vector3(0, H - cap_h * 0.5, 0), Vector3(s + 0.12, cap_h, s + 0.12), false)
			if base_h == 0.0:
				buf.quad("surface", Vector3(-half, 0, -half), Vector3(half, 0, -half), Vector3(half, 0, half), Vector3(-half, 0, half), Vector3.DOWN)
			if cap_h == 0.0:
				buf.quad("surface", Vector3(-half, H, -half), Vector3(half, H, -half), Vector3(half, H, half), Vector3(-half, H, half), Vector3.UP)
