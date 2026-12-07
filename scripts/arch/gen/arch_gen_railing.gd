@tool
class_name ArchGenRailing
extends RefCounted
## Railings and guardrails along local +x, standing on y = 0 with their body on the -z side
## of the mounting line (z in [-0.06, 0]), so a rail seated on a slab edge stands inside it.
## Parameters: length, height, style (standard | guard | glass), spacing (posts), rise (the
## base climbs this much along x: a stair rail). The `rail_base` socket seats on a floor,
## landing or stair-side `rail_seat`; the end sockets chain runs. Collision is a thin wall.

static func resolve(part: ArchPart) -> void:
	var p := part.params
	var L: float = p.length
	var H: float = p.height
	var rise: float = p.rise
	part.size = Vector3(L, H + absf(rise), 0.06)
	var n := 1 if absf(rise) < 1e-4 else 4
	for i in n:
		var xa := L * i / n
		var xb := L * (i + 1) / n
		var y0 := minf(rise * xa / L, rise * xb / L)
		var hh := H + absf(rise) / n
		part.prisms.append(ArchPrism.from_box(Vector3((xa + xb) * 0.5, y0 + hh * 0.5, -0.03), Vector3(xb - xa, hh, 0.06)))
	if absf(rise) < 1e-4:
		part.sockets["rail_base"] = ArchSocket.make("rail_base", "rail_base", Vector3(L * 0.5, 0, 0), Vector3.BACK, L)
	part.sockets["start"] = ArchSocket.make("start", "rail_end", Vector3(0, 0, -0.03), Vector3.LEFT, 0.06, H)
	part.sockets["end"] = ArchSocket.make("end", "rail_end", Vector3(L, rise, -0.03), Vector3.RIGHT, 0.06, H)

static func _bar(buf: ArchMeshBuf, slot: String, L: float, rise: float, y: float, th: float, zc: float, depth: float) -> void:
	var pts := PackedVector2Array([Vector2(0, y), Vector2(L, y + rise), Vector2(L, y + rise + th), Vector2(0, y + th)])
	buf.extrude_z(slot, pts, zc - depth * 0.5, zc + depth * 0.5)

static func build_mesh(part: ArchPart, buf: ArchMeshBuf) -> void:
	var p := part.params
	var L: float = p.length
	var H: float = p.height
	var rise: float = p.rise
	var sp: float = p.spacing
	var posts := maxi(1, ceili(L / sp))
	var zc := -0.03
	var guard := str(p.style) == "guard"
	var pw := 0.05 if guard else 0.04
	for i in range(posts + 1):
		var x := clampf(L * i / posts, pw * 0.5, L - pw * 0.5)
		var yb := rise * x / L
		buf.box("trim", Vector3(x, yb + H * 0.5, zc), Vector3(pw, H, pw), false)
	match str(p.style):
		"glass":
			_bar(buf, "trim", L, rise, H - 0.05, 0.05, zc, 0.06)
			for sgn in [1.0, -1.0]:
				buf.quad("glass", Vector3(0.03, 0.12, zc + sgn * 0.004), Vector3(L - 0.03, 0.12 + rise, zc + sgn * 0.004), Vector3(L - 0.03, H - 0.05 + rise, zc + sgn * 0.004), Vector3(0.03, H - 0.05, zc + sgn * 0.004), Vector3(0, 0, sgn))
		"guard":
			_bar(buf, "trim", L, rise, H - 0.05, 0.05, zc, 0.05)
			_bar(buf, "trim", L, rise, H * 0.55, 0.04, zc, 0.04)
			_bar(buf, "accent", L, rise, 0.0, 0.1, zc, 0.012)
		_:
			_bar(buf, "trim", L, rise, H - 0.05, 0.05, zc, 0.06)
			_bar(buf, "trim", L, rise, H * 0.55, 0.03, zc, 0.03)
			_bar(buf, "trim", L, rise, H * 0.25, 0.03, zc, 0.03)
