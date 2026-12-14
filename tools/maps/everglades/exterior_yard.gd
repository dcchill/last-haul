extends RefCounted
## Fittings and free-standing objects for the outside of the camp buildings, called by name
## from a spec's exterior "yard" list. Anything a player can walk into gets collision
## through the kit's `solids`; wall fittings are close detail only.
##
## `at` is the middle of the object's foot in the building's space, `yaw` in degrees, with
## the object's front towards +Z before turning.

const Gen := preload("res://tools/maps/everglades/gen.gd")
const Boards := preload("res://tools/maps/everglades/boards.gd")
const Metalwork := preload("res://tools/maps/everglades/metalwork.gd")
const GALV := "pbr_steel_galvanised@weathered"
const IRON := "pbr_steel_dark@rusted"

var kit: RefCounted
var mk: MeshKit
var wood: Boards
var metal: Metalwork

func _init(owner: RefCounted) -> void:
	kit = owner
	mk = kit.solids.mk
	wood = kit.yard_wood
	metal = kit.yard_metal

func _frame(at: Vector3, yaw: float) -> void:
	mk.push(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at))

func _ring(radius: float, height: float, tube: float, steps := 24, turn := Basis.IDENTITY) -> Array:
	var out := []
	for k in steps + 1:
		out.append(turn * Vector3(cos(TAU * k / steps) * radius, 0, sin(TAU * k / steps) * radius) + Vector3(0, height, 0))
	return out

# ------------------------------------------------------------------ free-standing

## A bagged-ice merchandiser: insulated cabinet, two lift doors on a sloping front, a
## compressor grille and a pile of unpaid notices.
func ice_chest(at: Vector3, yaw := 0.0) -> void:
	_frame(at, yaw)
	var white := "pbr_metal_painted_white@weathered"
	var w := 1.86
	var d := 0.8
	# The carcass is one folded profile, its front leaning back above the grille.
	var side := PackedVector2Array([Vector2(-d * 0.5, 0.1), Vector2(d * 0.5, 0.1), Vector2(d * 0.5, 0.62), Vector2(d * 0.5 - 0.14, 1.66), Vector2(d * 0.5 - 0.2, 1.78), Vector2(d * 0.5 - 0.27, 1.82), Vector2(-d * 0.5, 1.82)])
	mk.push(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO))
	mk.extrude(white, side, w)
	mk.pop()
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			mk.cyl(IRON, Vector3(x * (w * 0.5 - 0.12), 0.05, z * (d * 0.5 - 0.12)), 0.035, 0.1, 10)
	# Grille over the compressor.
	mk.box("pbr_metal_painted_black@weathered", Vector3(0, 0.34, d * 0.5 + 0.003), Vector3(w - 0.16, 0.36, 0.006))
	for k in 9:
		mk.box(GALV, Vector3(0, 0.19 + k * 0.038, d * 0.5 + 0.012), Vector3(w - 0.18, 0.02, 0.005), 0.0, Vector3(-28, 0, 0))
	for s: float in [-1.0, 0.0, 1.0]:
		mk.box(white, Vector3(s * (w * 0.5 - 0.06), 0.34, d * 0.5 + 0.014), Vector3(0.05, 0.4, 0.022), 0.004)
	# Doors lie on the sloping front.
	var lean := atan2(0.14, 1.04)
	mk.push(Transform3D(Basis(Vector3.RIGHT, -lean), Vector3(0, 0.62, d * 0.5)))
	for s: float in [-1.0, 1.0]:
		var gape := 4.0 if s > 0.0 else 0.0
		mk.push(Transform3D(Basis(Vector3.UP, deg_to_rad(gape)), Vector3(s * (w * 0.5 - 0.06), 0, 0.016)))
		var c := Vector3(-s * 0.425, 0.52, 0.026)
		mk.box("pbr_rubber_grey@weathered", c - Vector3(0, 0, 0.027), Vector3(0.82, 0.92, 0.018), 0.004)
		mk.box(white, c, Vector3(0.84, 0.94, 0.05), 0.016)
		mk.box(white, c + Vector3(0, 0, 0.027), Vector3(0.68, 0.74, 0.012), 0.005)
		# Latch, pull and hinges.
		metal.sweep("pbr_steel_chrome@weathered", Metalwork.bend([c + Vector3(-s * 0.36, 0.11, 0.025), c + Vector3(-s * 0.36, 0.1, 0.075), c + Vector3(-s * 0.36, -0.1, 0.075), c + Vector3(-s * 0.36, -0.11, 0.025)], 0.03), 0.009, 10)
		for y: float in [0.15, 0.9]:
			mk.cyl(GALV, Vector3(0, y, 0.03), 0.012, 0.08, 12)
			mk.box(GALV, Vector3(-s * 0.05, y, 0.054), Vector3(0.1, 0.04, 0.005), 0.002)
		mk.pop()
	metal.letters("pbr_metal_painted_red@weathered", Transform3D(Basis.IDENTITY, Vector3(-0.43, 0.6, 0.078)), "ICE", 0.3, 0.006, {}, 0.025)
	mk.pop()
	# Price card wired to the top.
	mk.box("pbr_paper@weathered", Vector3(0.45, 1.35, d * 0.5 - 0.025), Vector3(0.3, 0.2, 0.003), 0.0, Vector3(-8, 0, 4))
	mk.box(IRON, Vector3(0, 1.826, -0.1), Vector3(w + 0.02, 0.012, 0.5), 0.003)
	kit.solids.collide("sheet", Vector3(0, 0.92, 0), Vector3(w, 1.84, d))
	mk.pop()

## A fuel tank with dished ends on a welded cradle, with its pump, hose and spill tray.
func fuel_tank(at: Vector3, yaw := 0.0) -> void:
	_frame(at, yaw)
	var paint := "pbr_metal_painted_white@rusted"
	var r := 0.48
	var half := 0.86
	var y := 1.02
	var axis := Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0, y, 0))
	var prof := [[0.0, -half - 0.16]]
	for k in 7:
		var a := PI * 0.5 * (k + 1) / 7.0
		prof.append([r * sin(a), -half - 0.16 * cos(a)])
	prof.append([r, half])
	for k in 6:
		var a := PI * 0.5 * (6 - k) / 7.0
		prof.append([r * sin(a), half + 0.16 * cos(a)])
	prof.append([0.0, half + 0.16])
	metal.lathe(paint, axis, prof, 32)
	# Weld beads where the ends join the barrel.
	for e: float in [-half, half]:
		metal.lathe(IRON, axis, [[r, e - 0.008], [r + 0.005, e - 0.004], [r + 0.005, e + 0.004], [r, e + 0.008]], 32)
	# Saddles of bent plate on angle legs, tied along the ground.
	for s: float in [-1.0, 1.0]:
		var x := s * 0.6
		var arc := []
		for k in 13:
			var a := PI * (1.14 + 0.72 * k / 12.0)
			arc.append(Vector3(x, y + sin(a) * (r + 0.012), cos(a) * (r + 0.012)))
		for k in arc.size() - 1:
			var mid: Vector3 = (arc[k] + arc[k + 1]) * 0.5
			var out := (mid - Vector3(x, y, 0)).normalized()
			mk.push(Transform3D(Basis(Vector3.RIGHT, out, Vector3.RIGHT.cross(out)), mid))
			mk.box(IRON, Vector3.ZERO, Vector3(0.12, 0.014, (arc[k + 1] - arc[k]).length() + 0.002))
			mk.pop()
		for z: float in [-1.0, 1.0]:
			angle_leg(Vector3(x, 0.03, z * 0.46), Vector3(x, y - 0.18, z * 0.43))
			mk.box(IRON, Vector3(x, 0.02, z * 0.46), Vector3(0.16, 0.012, 0.16))
		mk.box(IRON, Vector3(x, 0.42, 0), Vector3(0.05, 0.05, 0.9), 0.003)
	for z: float in [-1.0, 1.0]:
		mk.box(IRON, Vector3(0, 0.26, z * 0.455), Vector3(1.25, 0.05, 0.01))
	# Fill cap, vent with a return bend, sight gauge and outlet valve.
	mk.cyl(IRON, Vector3(-0.35, y + r + 0.03, 0), 0.06, 0.08, 16)
	mk.cyl("pbr_metal_painted_red@rusted", Vector3(-0.35, y + r + 0.085, 0), 0.075, 0.035, 8)
	metal.sweep(GALV, Metalwork.bend([Vector3(0.25, y + r - 0.02, 0), Vector3(0.25, y + r + 0.5, 0), Vector3(0.36, y + r + 0.5, 0), Vector3(0.36, y + r + 0.38, 0)], 0.07, 6), 0.022, 12)
	mk.cyl("pbr_glass_clear@dirty", Vector3(0.55, y + r + 0.07, 0), 0.028, 0.14, 12)
	# Transfer pump on the near end with its hose hung in loops.
	mk.push(Transform3D(Basis.IDENTITY, Vector3(half + 0.3, 0.92, 0.1)))
	mk.box("pbr_metal_painted_red@rusted", Vector3(0, 0.02, 0), Vector3(0.16, 0.24, 0.2), 0.02)
	metal.lathe("pbr_metal_painted_black@weathered", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.05, 0.1)), [[0.0, 0.0], [0.07, 0.0], [0.075, 0.01], [0.075, 0.1], [0.06, 0.13], [0.0, 0.135]], 20)
	mk.cyl("pbr_glass_clear@dirty", Vector3(0.083, 0.06, 0), 0.06, 0.006, 20, Vector3.RIGHT)
	mk.pop()
	metal.sweep(IRON, Metalwork.bend([Vector3(half + 0.1, y - 0.16, 0.1), Vector3(half + 0.3, y - 0.16, 0.1), Vector3(half + 0.3, 0.8, 0.1)], 0.06), 0.02, 10)
	var loop := [Vector3(half + 0.3, 0.8, 0.17)]
	for k in 33:
		var a := PI * 0.5 + TAU * 2.0 * k / 32.0
		loop.append(Vector3(half + 0.27 + 0.03 * (k / 32.0), 0.62 + sin(a) * 0.2, 0.3 + cos(a) * 0.17))
	loop.append(Vector3(half + 0.34, 0.95, 0.22))
	metal.sweep("pbr_rubber_black@weathered", loop, 0.015, 8)
	mk.box(GALV, Vector3(half + 0.36, 1.0, 0.22), Vector3(0.035, 0.12, 0.05), 0.008)
	metal.sweep(GALV, Metalwork.bend([Vector3(half + 0.36, 1.04, 0.22), Vector3(half + 0.36, 1.16, 0.22), Vector3(half + 0.36, 1.2, 0.34)], 0.05), 0.012, 8)
	# Stencilled warning, and the stain under the pump.
	metal.letters("pbr_metal_painted_black@aged", Transform3D(Basis.IDENTITY, Vector3(0.12, y + 0.02, r + 0.002)), "GASOLINE", 0.15, 0.004, {}, 0.012)
	mk.box("pbr_metal_painted_yellow@weathered", Vector3(-0.6, y + 0.02, r - 0.03), Vector3(0.2, 0.2, 0.08), 0.0, Vector3(0, 0, 45))
	mk.box("pbr_concrete_dark@abandoned", Vector3(0.1, 0.0, 0), Vector3(2.7, 0.07, 1.35), 0.015)
	kit.solids.collide("sheet", Vector3(0, y, 0), Vector3(half * 2.0 + 0.3, r * 2.0, r * 2.0))
	kit.solids.collide("sheet", Vector3(0, 0.27, 0), Vector3(1.35, 0.54, 1.0))
	kit.solids.collide("sheet", Vector3(half + 0.3, 0.75, 0.15), Vector3(0.26, 0.9, 0.5))
	mk.pop()

## An angle-iron leg between two points.
func angle_leg(a: Vector3, c: Vector3) -> void:
	var y := (c - a).normalized()
	var x := y.cross(Vector3.BACK).normalized()
	mk.push(Transform3D(Basis(x, y, x.cross(y)), (a + c) * 0.5))
	mk.box(IRON, Vector3(0.0, 0, 0.022), Vector3(0.05, a.distance_to(c), 0.006))
	mk.box(IRON, Vector3(0.022, 0, 0), Vector3(0.006, a.distance_to(c), 0.05))
	mk.pop()

## A concrete-filled pipe bollard with a domed cap, its paint rubbed off at bumper height.
func bollard(at: Vector3) -> void:
	_frame(at, 0.0)
	metal.lathe("pbr_metal_painted_yellow@rusted", Transform3D.IDENTITY, [[0.082, -0.1], [0.082, 0.9], [0.076, 0.94], [0.055, 0.97], [0.0, 0.985]], 20)
	metal.lathe("pbr_steel_dark@rusted", Transform3D.IDENTITY, [[0.083, 0.42], [0.0845, 0.43], [0.0845, 0.6], [0.083, 0.61]], 20)
	metal.lathe("pbr_concrete@abandoned", Transform3D.IDENTITY, [[0.2, -0.05], [0.19, 0.02], [0.083, 0.045]], 14)
	kit.solids.collide("metal", Vector3(0, 0.49, 0), Vector3(0.165, 0.98, 0.165))
	mk.pop()

## A plank bench against a wall, with a gutting board and a hose bib over it.
func fish_table(at: Vector3, yaw := 0.0) -> void:
	_frame(at, yaw)
	for x: float in [-0.72, 0.72]:
		for z: float in [-0.24, 0.24]:
			wood.board("pbr_planks_dark@silvered", Transform3D(Basis.IDENTITY, Vector3(x, 0.4, z)), Vector3(0.085, 0.8, 0.085), 1, 0.9)
		wood.board("pbr_wood_dark@silvered", Transform3D(Basis.IDENTITY, Vector3(x, 0.74, 0)), Vector3(0.04, 0.1, 0.58), 2, 0.85)
		wood.board("pbr_wood_dark@silvered", Transform3D(Basis.IDENTITY, Vector3(x, 0.22, 0)), Vector3(0.035, 0.085, 0.5), 2, 0.8)
	for k in 4:
		wood.board("pbr_planks_grey@silvered", Transform3D(Basis.IDENTITY, Vector3(0, 0.81, -0.232 + k * 0.155)), Vector3(1.72 - 0.02 * (k % 2), 0.036, 0.148), 0, 0.95, 0.006)
	wood.board("pbr_wood_dark@silvered", Transform3D(Basis.IDENTITY, Vector3(0, 0.22, 0)), Vector3(1.42, 0.085, 0.035), 0, 0.8)
	# A scored cutting board, a drain trough and a back splash.
	mk.box("pbr_plastic_beige@dirty", Vector3(-0.28, 0.844, 0.02), Vector3(0.62, 0.03, 0.34), 0.006)
	for k in 5:
		mk.box("pbr_plastic_beige@abandoned", Vector3(-0.4 + k * 0.06, 0.8595, 0.02), Vector3(0.004, 0.001, 0.22), 0.0, Vector3(0, 12 - k * 7, 0))
	metal.gutter(GALV, Vector3(-0.8, 0.81, 0.36), Vector3(0.8, 0.79, 0.36), 0.05)
	metal.sweep(GALV, Metalwork.bend([Vector3(0.45, 0.35, -0.3), Vector3(0.45, 1.06, -0.3), Vector3(0.45, 1.12, -0.14), Vector3(0.45, 1.04, -0.11)], 0.06), 0.011, 10)
	mk.cyl("pbr_metal_painted_red@rusted", Vector3(0.45, 1.0, -0.26), 0.028, 0.012, 8, Vector3.BACK)
	kit.solids.collide("plank", Vector3(0, 0.42, 0.02), Vector3(1.72, 0.84, 0.72))
	mk.pop()

# ------------------------------------------------------------------ on the walls and roof

## A stove flue through the roof at (x, z): collar, storm cap and two stay wires.
func flue(x: float, z: float, roof_y: float, pitch: float, tall := 1.7) -> void:
	var m: Metalwork = kit.metal
	var at := Vector3(x, roof_y, z)
	m.lathe(GALV, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(pitch)), at), [[0.34, 0.035], [0.2, 0.05], [0.17, 0.12], [0.128, 0.26], [0.0, 0.26]], 20)
	m.lathe("pbr_steel_dark@rusted", Transform3D(Basis.IDENTITY, at), [[0.11, -0.1], [0.11, tall * 0.5], [0.116, tall * 0.5 + 0.005], [0.116, tall * 0.5 + 0.05], [0.11, tall * 0.5 + 0.055], [0.11, tall]], 20)
	m.lathe(GALV, Transform3D(Basis.IDENTITY, at), [[0.115, 0.3], [0.2, 0.26], [0.205, 0.265], [0.118, 0.34]], 20)
	# Conical cap on three straps, knocked over to one side.
	var cap := Transform3D(Basis(Vector3(0.6, 0, 0.8), deg_to_rad(9.0)), at + Vector3(0, tall + 0.12, 0))
	m.lathe(GALV, cap, [[0.0, 0.0], [0.205, -0.012], [0.21, 0.0], [0.0, 0.12]], 20)
	for k in 3:
		var a := TAU * k / 3.0
		var d := Vector3(cos(a), 0, sin(a)) * 0.112
		m.sweep(GALV, [at + d + Vector3(0, tall - 0.12, 0), at + d * 1.15 + Vector3(0, tall + 0.13, 0)], 0.006, 6)
	for s: float in [-1.0, 1.0]:
		m.sweep(IRON, [at + Vector3(s * 0.11, tall * 0.8, 0), at + Vector3(s * 1.1, 0.05, 0)], 0.004, 4)

## A life ring on a board by the dock, its rope gone on one side.
func life_ring(u: float, y: float, wall: String) -> void:
	_on_wall(u, y, wall, func(w: Boards, m: Metalwork, k: MeshKit) -> void:
		w.board("pbr_planks_white@silvered", Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.014)), Vector3(0.5, 0.94, 0.02), 1, 0.9)
		var flat := Basis(Vector3.RIGHT, PI * 0.5)
		var ring := []
		for i in 29:
			ring.append(Vector3(cos(TAU * i / 28.0) * 0.29, sin(TAU * i / 28.0) * 0.29 - 0.04, 0.085))
		m.sweep("pbr_metal_painted_white@dirty", ring, 0.058, 14, false)
		for i in 4:
			var a := TAU * (i + 0.5) / 4.0
			var band := []
			for j in 13:
				var b := TAU * j / 12.0
				var out := Vector3(cos(a), sin(a), 0)
				band.append(out * (0.29 + cos(b) * 0.06) + Vector3(0, -0.04, 0.085 + sin(b) * 0.06))
			m.sweep("pbr_metal_painted_red@weathered", band, 0.011, 5, false)
		# Grab rope: three bights still fast, the last hanging.
		for i in 3:
			var a0 := TAU * (i + 0.5) / 4.0
			var rope := []
			for j in 7:
				var t := j / 6.0
				var a := a0 + TAU * 0.25 * t
				rope.append(Vector3(cos(a), sin(a), 0) * (0.355 + 0.035 * sin(PI * t)) + Vector3(0, -0.04, 0.1))
			m.sweep("pbr_fabric_tan@dirty", rope, 0.006, 5)
		var loose := TAU * 3.5 / 4.0
		m.sweep("pbr_fabric_tan@dirty", Metalwork.bend([Vector3(cos(loose) * 0.355, sin(loose) * 0.355 - 0.04, 0.1), Vector3(0.3, -0.5, 0.11), Vector3(0.27, -0.72, 0.08)], 0.15), 0.006, 5)
		k.cyl(IRON, Vector3(0, 0.24, 0.05), 0.009, 0.09, 8, Vector3.BACK))

## A hand-painted board: `lines` of [text, height], on planks with a batten at each end.
func wall_sign(u: float, y: float, wall: String, size: Vector2, lines: Array, board := "pbr_planks_white@silvered", ink := "pbr_metal_painted_red@aged", tilt := 0.0) -> void:
	_on_wall(u, y, wall, func(w: Boards, m: Metalwork, k: MeshKit) -> void:
		var turn := Basis(Vector3.BACK, deg_to_rad(tilt))
		var rows := maxi(2, roundi(size.y / 0.19))
		var h := size.y / rows
		for i in rows:
			w.board(board, Transform3D(turn, turn * Vector3(0.006 * (i % 2), -size.y * 0.5 + (i + 0.5) * h, 0.042)), Vector3(size.x - 0.012 * (i % 2), h - 0.0004, 0.02), 0, 0.97, 0.0015)
		for s: float in [-1.0, 1.0]:
			w.board("pbr_wood_dark@silvered", Transform3D(turn, turn * Vector3(s * (size.x * 0.5 - 0.12), 0, 0.016)), Vector3(0.06, size.y + 0.04, 0.03), 1, 0.8)
			for t: float in [-0.35, 0.35]:
				k.cyl(IRON, turn * Vector3(s * (size.x * 0.5 - 0.12), size.y * t, 0.053), 0.008, 0.006, 6, Vector3.BACK)
		var total := 0.0
		for l: Array in lines:
			total += float(l[1]) * 1.45
		var top := total * 0.5
		for l: Array in lines:
			m.letters(ink, Transform3D(turn, turn * Vector3(0, top - float(l[1]) * 0.725, 0.0525)), l[0], l[1], 0.0025, {}, float(l[1]) * 0.05)
			top -= float(l[1]) * 1.45)

## Runs `draw` in the close detail of the named side, X to the right as seen from outside,
## Z off the siding.
func _on_wall(u: float, y: float, wall: String, draw: Callable) -> void:
	for e: Dictionary in kit.outside():
		if kit.side_of(e) != wall or e.lo > u or e.hi < u:
			continue
		var part: Dictionary = kit.close_up(kit.cluster_of(e))
		var n: Vector3 = kit.normal(e)
		(part.mk as MeshKit).push(Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), kit.on(e, u, y, 0.032)))
		draw.call(part.wood, part.metal, part.mk)
		(part.mk as MeshKit).pop()
		return
	kit.b.warnings.append("%s: nothing to hang a fitting on at %s %.1f" % [kit.b.name_, wall, u])

## A window air conditioner on angle brackets, dripping down the boards below it.
func air_conditioner(u: float, y: float, wall: String) -> void:
	_on_wall(u, y, wall, func(_w: Boards, _m: Metalwork, k: MeshKit) -> void:
		k.box("pbr_metal_painted_beige@rusted", Vector3(0, 0, 0.18), Vector3(0.66, 0.44, 0.42), 0.018)
		for i in 10:
			k.box("pbr_metal_painted_beige@rusted", Vector3(0, -0.155 + i * 0.034, 0.394), Vector3(0.56, 0.018, 0.006), 0.0, Vector3(-30, 0, 0))
		for s: float in [-1.0, 1.0]:
			for i in 6:
				k.box("pbr_metal_painted_black@weathered", Vector3(s * 0.331, -0.1 + i * 0.04, 0.2), Vector3(0.003, 0.016, 0.22))
			k.box(IRON, Vector3(s * 0.25, -0.235, 0.17), Vector3(0.035, 0.03, 0.38), 0.003)
			k.box(IRON, Vector3(s * 0.25, -0.37, 0.15), Vector3(0.02, 0.42, 0.012), 0.0, Vector3(42, 0, 0)))

## A meter can and weatherhead, with the service drop cut short above it.
func meter(u: float, y: float, wall: String, top: float) -> void:
	_on_wall(u, y, wall, func(_w: Boards, m: Metalwork, k: MeshKit) -> void:
		k.box("pbr_metal_painted_grey@rusted", Vector3(0, 0, 0.065), Vector3(0.24, 0.36, 0.11), 0.012)
		m.lathe(GALV, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.04, 0.12)), [[0.095, 0.0], [0.095, 0.018], [0.08, 0.022]], 24)
		m.lathe("pbr_glass_clear@dirty", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.04, 0.14)), [[0.08, 0.0], [0.08, 0.06], [0.07, 0.08], [0.0, 0.085]], 20)
		k.cyl("pbr_metal_painted_white@weathered", Vector3(0, 0.04, 0.15), 0.07, 0.01, 20, Vector3.BACK)
		k.box("pbr_metal_painted_black", Vector3(0, 0.065, 0.1565), Vector3(0.09, 0.022, 0.002))
		m.sweep(GALV, [Vector3(0, 0.18, 0.06), Vector3(0, top - y, 0.06)], 0.026, 12)
		m.sweep(GALV, [Vector3(0, -0.18, 0.06), Vector3(0, 0.12 - y, 0.06)], 0.02, 12)
		for dy: float in [0.45, 0.95]:
			k.box(IRON, Vector3(0, dy, 0.045), Vector3(0.12, 0.03, 0.09), 0.004)
		m.lathe(GALV, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(40.0)), Vector3(0, top - y, 0.07)), [[0.0, -0.02], [0.05, -0.015], [0.055, 0.05], [0.04, 0.085], [0.0, 0.1]], 16)
		for i in 3:
			m.sweep("pbr_rubber_black@weathered", Metalwork.bend([Vector3((i - 1) * 0.022, top - y - 0.01, 0.11), Vector3((i - 1) * 0.04, top - y - 0.1, 0.2), Vector3((i - 1) * 0.07, top - y - 0.34 - 0.1 * i, 0.17)], 0.08), 0.006, 6))

## Crab floats on their cleats: carved hardwood-shaped foam with a rope bight each.
func float_string(u: float, y: float, wall: String, count := 5) -> void:
	_on_wall(u, y, wall, func(w: Boards, m: Metalwork, k: MeshKit) -> void:
		w.board("pbr_wood_dark@silvered", Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0.018)), Vector3(count * 0.24 + 0.1, 0.09, 0.03), 0, 0.9)
		var paints := ["pbr_metal_painted_red@weathered", "pbr_metal_painted_white@weathered", "pbr_metal_painted_yellow@weathered", "pbr_metal_painted_blue@weathered", "pbr_metal_painted_white@rusted"]
		for i in count:
			var x := (i - (count - 1) * 0.5) * 0.24
			var drop := 0.22 + 0.17 * absf(sin(i * 2.3 + 0.6))
			k.cyl(IRON, Vector3(x, 0.02, 0.055), 0.007, 0.06, 6, Vector3.BACK)
			m.sweep("pbr_fabric_tan@dirty", [Vector3(x, 0.02, 0.075), Vector3(x, -drop, 0.085)], 0.006, 5)
			var xf := Transform3D(Basis(Vector3.BACK, deg_to_rad(sin(i * 5.1) * 4.0)), Vector3(x, -drop - 0.15, 0.085))
			m.lathe(paints[i % paints.size()], xf, [[0.0, -0.145], [0.03, -0.14], [0.058, -0.1], [0.07, -0.04], [0.07, 0.03], [0.06, 0.09], [0.034, 0.135], [0.022, 0.148], [0.0, 0.15]], 16)
			m.lathe(paints[(i + 2) % paints.size()], xf, [[0.0695, -0.03], [0.0715, -0.03], [0.0715, 0.02], [0.0695, 0.02]], 16)
			m.sweep("pbr_fabric_tan@dirty", [xf * Vector3(0, -0.14, 0), xf * Vector3(0.01, -0.24, 0.01)], 0.006, 5))

## A cast net hung from a porch beam by its horn: gathered at the top, weighted along the
## bottom edge, with the same sag every raid.
func cast_net(at: Vector3, width := 1.9, drop := 1.15) -> void:
	var part: Dictionary = kit.close_up("Gear")
	var m: Metalwork = part.metal
	var key := "pbr_fabric_olive@dirty"
	var cols := 15
	var rows := 8
	var pts := []
	for r in rows + 1:
		var t := r / float(rows)
		var line := []
		for c in cols + 1:
			var s := c / float(cols) * 2.0 - 1.0
			# Three pegs hold the top edge; the cloth gathers between them.
			var sag := 0.16 * absf(sin(s * PI * 1.0)) * (1.0 - t * 0.5)
			line.append(at + Vector3(s * width * 0.5 * (1.0 - 0.2 * t * (1.0 - absf(s))), -sag - drop * t * (1.0 - 0.14 * s * s), 0.06 * sin(s * 9.0 + t * 2.0) * (0.4 + t)))
		pts.append(line)
	# Diamond mesh: each strand steps one column for every row.
	for c in range(-rows, cols + 1):
		for dir: int in [1, -1]:
			var path := []
			for r in rows + 1:
				var k := c + r if dir > 0 else c + rows - r
				if k >= 0 and k <= cols:
					path.append(pts[r][k])
			if path.size() > 1:
				m.sweep(key, path, 0.0035, 3, false)
	m.sweep("pbr_fabric_tan@dirty", pts[0], 0.008, 5)
	m.sweep("pbr_fabric_tan@dirty", pts[rows], 0.007, 5)
	for c in cols + 1:
		(part.mk as MeshKit).cyl("pbr_steel_dark@weathered", pts[rows][c] + Vector3(0, -0.012, 0), 0.014, 0.035, 6)

## Floats hung in a bunch from a porch beam.
func float_bunch(at: Vector3, count := 5) -> void:
	var part: Dictionary = kit.close_up("Gear")
	var m: Metalwork = part.metal
	var paints := ["pbr_metal_painted_red@weathered", "pbr_metal_painted_white@weathered", "pbr_metal_painted_yellow@weathered", "pbr_metal_painted_red@rusted", "pbr_metal_painted_white@rusted"]
	(part.mk as MeshKit).cyl(IRON, at + Vector3(0, 0.01, 0), 0.008, 0.08, 6, Vector3.BACK)
	for i in count:
		var a := TAU * i / count
		var drop := 0.14 + 0.1 * i
		var c := at + Vector3(cos(a) * 0.07, -drop - 0.1, sin(a) * 0.07)
		m.sweep("pbr_fabric_tan@dirty", [at, c + Vector3(0, 0.11, 0)], 0.005, 5)
		var xf := Transform3D(Basis(Vector3(cos(a), 0, sin(a)), deg_to_rad(8.0)), c)
		m.lathe(paints[i % paints.size()], xf, [[0.0, -0.115], [0.028, -0.112], [0.058, -0.08], [0.073, -0.03], [0.073, 0.02], [0.06, 0.07], [0.03, 0.108], [0.02, 0.118], [0.0, 0.12]], 16)
		m.lathe("pbr_metal_painted_blue@weathered", xf, [[0.0725, -0.022], [0.0745, -0.022], [0.0745, 0.016], [0.0725, 0.016]], 16)
