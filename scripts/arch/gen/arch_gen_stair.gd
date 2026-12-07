@tool
class_name ArchGenStair
extends RefCounted
## A straight flight. Local frame: it starts with its bottom nosing line at x = 0, y = 0 and
## climbs along +x to x = run, y = rise, centred on z = 0. Parameters: rise (total), tread
## (depth of one step), width, style (concrete | standard | industrial | metal). The riser
## height is rise divided into whole steps and must be between 0.12 and 0.22 m. The `bottom`
## and `top` sockets are floor edges, so a flight snaps to a floor, a landing or a slab edge.
## Collision is one box per step.

static func steps_of(p: Dictionary) -> int:
	return maxi(2, roundi(float(p.rise) / 0.18))

static func resolve(part: ArchPart) -> void:
	var p := part.params
	var rise: float = p.rise
	var tread: float = p.tread
	var W: float = p.width
	var n := steps_of(p)
	var rh := rise / n
	if rh < 0.12 - 1e-6 or rh > 0.22 + 1e-6:
		part.fail("riser %.3f m is outside 0.12-0.22 m" % rh)
	var run := tread * n
	part.size = Vector3(run, rise, W)
	for i in range(1, n + 1):
		var x0 := (i - 1) * tread
		var top := i * rh
		var bot := maxf(0.0, top - 0.3)
		part.prisms.append(ArchPrism.from_box(Vector3(x0 + tread * 0.5, (top + bot) * 0.5, 0), Vector3(tread, top - bot, W)))
	part.sockets["bottom"] = ArchSocket.make("bottom", "floor_edge", Vector3(0, 0, 0), Vector3.LEFT, W)
	part.sockets["top"] = ArchSocket.make("top", "floor_edge", Vector3(run, rise, 0), Vector3.RIGHT, W)

static func build_mesh(part: ArchPart, buf: ArchMeshBuf) -> void:
	var p := part.params
	var rise: float = p.rise
	var tread: float = p.tread
	var W: float = p.width
	var n := steps_of(p)
	var rh := rise / n
	var run := tread * n
	match str(p.style):
		"concrete":
			var slab := 0.25
			var pts := PackedVector2Array([Vector2(0, 0)])
			for i in range(1, n + 1):
				pts.append(Vector2((i - 1) * tread, i * rh))
				pts.append(Vector2(i * tread, i * rh))
			pts.append(Vector2(run, maxf(0.0, rise - slab)))
			buf.extrude_z("surface", pts, -W * 0.5, W * 0.5)
		"standard":
			for i in range(1, n + 1):
				buf.box("tread", Vector3((i - 0.5) * tread + 0.015, i * rh - 0.02, 0), Vector3(tread + 0.03, 0.04, W - 0.1))
				buf.box("surface", Vector3((i - 1) * tread + 0.01, (i - 0.5) * rh - 0.02, 0), Vector3(0.02, rh - 0.04, W - 0.1), false)
			_stringers(buf, p, run, rise, rh, W, 0.28, "trim")
		"industrial":
			for i in range(1, n + 1):
				buf.box("trim", Vector3((i - 0.5) * tread, i * rh - 0.025, 0), Vector3(tread - 0.02, 0.05, W - 0.1))
				buf.box("detail", Vector3((i - 0.5) * tread, i * rh + 0.002, 0), Vector3(tread - 0.06, 0.004, W - 0.14), false)
			_stringers(buf, p, run, rise, rh, W, 0.3, "accent")
		_:
			for i in range(1, n + 1):
				buf.box("trim", Vector3((i - 0.5) * tread, i * rh - 0.02, 0), Vector3(tread, 0.04, W - 0.1))
				buf.box("trim", Vector3((i - 1) * tread + 0.01, (i - 0.5) * rh - 0.02, 0), Vector3(0.02, rh - 0.04, W - 0.1), false)
			_stringers(buf, p, run, rise, rh, W, 0.3, "trim")

## The two sloping side beams, each a parallelogram clipped at the floor.
static func _stringers(buf: ArchMeshBuf, _p: Dictionary, run: float, rise: float, rh: float, W: float, depth: float, slot: String) -> void:
	var top0 := rh
	var pts := PackedVector2Array([Vector2(0, top0), Vector2(run, rise)])
	var b_run := maxf(0.0, rise - depth)
	pts.append(Vector2(run, b_run))
	var slope := (rise - top0) / run
	var xc := (depth - top0) / slope if slope > 1e-6 else -1.0
	if xc > 0.0 and xc < run:
		pts.append(Vector2(xc, 0.0))
	pts.append(Vector2(0, maxf(0.0, top0 - depth)))
	for sgn in [1.0, -1.0]:
		var zc: float = sgn * (W * 0.5 - 0.03)
		buf.extrude_z(slot, pts, zc - 0.03, zc + 0.03)
