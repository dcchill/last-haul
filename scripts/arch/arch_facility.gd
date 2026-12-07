@tool
class_name ArchFacility
extends RefCounted
## The production demonstration: a two-storey MedTac research facility built only from the
## component catalog, the layout engine and the assembly engine. No furniture, no props.
##
## Ground floor (x east, z south, metres), 40 x 17 on centrelines:
##
##   z= 0   +-----+====+--------+-------+---------+
##          | lab | contain-    | plant | office  |   north block
##          | A   | ment (0.3 m | room  |         |   (door, window, security, roller
##   z=6.8  +--D--+===D=+-------+---D---+---D-----+    and double doors on the corridor)
##          |            corridor  2.4 m                |
##   z=9.2  +--D--+---D---+---D---+-------D---------+
##          |recep|office | server |  stair hall      |   south block
##   z=17   +-----+-------+--------+------------------+
##
## Level 1 (y = 3.54) stands on one concrete slab, with a different plan: a tall laboratory,
## offices with thin partitions, a conference room with a chamfered corner, a long corridor and
## a hall around the stair void, which is railed. A concrete stair climbs the hall.
##
## What it exercises: 0.15, 0.3 and 0.1 m walls with transitions, wall tees, corners at 135
## degrees, several ceiling heights and types, raised and plated floors, every door and window
## kind, glass partitions, a containment airlock, a frame bay, stairs and railings, trim and
## infrastructure mounted on wall faces, and seeded finishes on everything.

const H := 3.34
const LAB_H := 4.24
const FLOOR_Y := 3.54
const SLAB := 0.2

var asm := ArchAssembly.new()
var errors := PackedStringArray()
var ground := ArchLayout.new()
var upper := ArchLayout.new()
## Counts of what was built, for the report and the tests.
var info := {}
var _stair_ids := {}
## Milliseconds per build step.
var timings := {}

const P := {"colour": "auto", "variant": "auto", "finish": "auto"}

func build(seed := 11) -> ArchAssembly:
	asm.seed = seed
	var steps := [["ground walls", _ground_walls], ["upper slab", _upper_slab], ["upper walls", _upper_walls], ["floors", _floors], ["ceilings", _ceilings],
		["stairs", _stairs], ["prefabs", _prefabs], ["slab joints", _connect_slabs], ["seats", _connect_seats], ["trim and services", _trim_and_services], ["lights", _lights]]
	for st in steps:
		var t0 := Time.get_ticks_msec()
		(st[1] as Callable).call()
		timings[st[0]] = Time.get_ticks_msec() - t0
		if OS.get_environment("LH_ARCH_TRACE") != "":
			print("  [%s] %d ms, %d placements" % [st[0], timings[st[0]], asm.placements.size()])
	info["errors"] = errors.size()
	return asm

func _fill(l: ArchLayout, a: String, b: String, fill: Array, height := -1.0) -> void:
	var opts := {"params": P}
	if height > 0.0:
		opts["height"] = height
	l.add_edge(a, b, fill, opts)

# ---------------------------------------------------------------- ground walls

func _ground_walls() -> void:
	var L := ground
	L.asm = asm
	L.thickness = 0.15
	L.height = H
	L.label = "G:"
	var xn := [0, 11, 22, 30, 40]
	var xs := [0, 8, 18, 28, 40]
	for i in 5:
		var thick := {"thickness": 0.3} if i in [1, 2] else {}
		L.add_node("N%d" % i, xn[i], 0.0, {} if i not in [1, 2] else thick)
		L.add_node("C%d" % i, xn[i], 6.8, {} if i not in [1, 2] else thick)
		L.add_node("D%d" % i, xs[i], 9.2)
		L.add_node("S%d" % i, xs[i], 17.0)
	var thin := {"transition": 0.8, "to": 0.15}
	var thick_to := {"transition": 0.8, "to": 0.3}
	# North outer wall
	_fill(L, "N0", "N1", [{"comp": "wall_lab_panel"}, thick_to])
	_fill(L, "N1", "N2", [{"comp": "wall_reinforced"}])
	_fill(L, "N2", "N3", [thin, {"comp": "wall_industrial_metal"}])
	_fill(L, "N3", "N4", [{"comp": "wall_concrete_variable", "openings": [
		{"kind": "window", "x": 2.4, "width": 1.6, "height": 1.2, "sill": 0.95}, {"kind": "window", "x": 6.4, "width": 1.6, "height": 1.2, "sill": 0.95}]}])
	# Corridor north wall: one door of each kind
	_fill(L, "C0", "C1", [{"comp": "door_interior"}, thick_to])
	_fill(L, "C1", "C2", [{"comp": "door_containment"}])
	_fill(L, "C2", "C3", [thin, {"comp": "door_industrial"}])
	_fill(L, "C3", "C4", [{"comp": "door_double"}])
	# North block dividers
	_fill(L, "N1", "C1", [{"comp": "window_observation"}])
	_fill(L, "N2", "C2", [{"comp": "wall_reinforced"}])
	_fill(L, "N3", "C3", [{"comp": "partition_glass"}])
	# Corridor south wall
	_fill(L, "D0", "D1", [{"comp": "door_sliding"}])
	_fill(L, "D1", "D2", [{"comp": "door_interior"}])
	_fill(L, "D2", "D3", [{"comp": "door_security"}])
	_fill(L, "D3", "D4", [{"comp": "door_double"}, {"comp": "wall_concrete_variable"}])
	# South block dividers and outer wall
	_fill(L, "D1", "S1", [{"comp": "partition_glass"}])
	_fill(L, "D2", "S2", [{"comp": "wall_lab_panel"}])
	_fill(L, "D3", "S3", [{"comp": "wall_concrete_variable", "params": {"joint_spacing": 1.1}}])
	_fill(L, "S0", "S1", [{"comp": "wall_curtain_glass"}])
	_fill(L, "S1", "S2", [{"comp": "wall_window_opening"}])
	_fill(L, "S2", "S3", [{"comp": "wall_industrial_metal"}])
	_fill(L, "S3", "S4", [{"comp": "wall_reinforced"}, {"comp": "wall_reinforced"}])
	# West and east outer walls
	_fill(L, "N0", "C0", [{"comp": "wall_concrete_variable"}])
	_fill(L, "C0", "D0", [{"comp": "wall_concrete_variable"}])
	_fill(L, "D0", "S0", [{"comp": "wall_concrete_variable"}])
	_fill(L, "N4", "C4", [{"comp": "wall_concrete_variable"}])
	_fill(L, "C4", "D4", [{"comp": "wall_concrete_variable"}])
	_fill(L, "D4", "S4", [{"comp": "wall_concrete_variable"}])
	var r := L.build()
	for e in r.errors:
		errors.append("ground: " + e)

# ---------------------------------------------------------------- upper slab, walls

## The level-1 slab is four pieces around the stair void, so the void is a true hole.
func _upper_slab() -> void:
	var pieces := {
		"A": [[0.0, 0.0], [31.65, 0.0], [31.65, 17.0], [0.0, 17.0]],
		"B": [[31.65, 0.0], [40.0, 0.0], [40.0, 13.25], [31.65, 13.25]],
		"C": [[31.65, 14.75], [40.0, 14.75], [40.0, 17.0], [31.65, 17.0]],
		"D": [[39.0, 13.25], [40.0, 13.25], [40.0, 14.75], [39.0, 14.75]],
	}
	for k: String in pieces:
		var part := ArchCatalog.make_part("floor_concrete", {"outline": pieces[k], "thickness": SLAB, "elevation": FLOOR_Y, "finish": "auto"})
		_stair_ids["slab_" + k] = asm.place(part, Transform3D.IDENTITY, "L1:slab_" + k)

func _upper_walls() -> void:
	var L := upper
	L.asm = asm
	L.thickness = 0.15
	L.height = H
	L.base_y = FLOOR_Y
	L.label = "U:"
	var pts := {"A0": [0, 0], "A1": [14, 0], "E0": [20, 0], "A2": [26, 0], "A3": [37, 0], "A4": [40, 3], "A5": [40, 7], "A6": [40, 9.4], "A7": [40, 17],
		"A9": [24, 17], "A10": [12, 17], "A11": [3, 17], "A12": [0, 14], "A13": [0, 9.4], "A14": [0, 7],
		"B1": [14, 7], "E1": [20, 7], "B2": [26, 7], "C1": [12, 9.4], "C2": [24, 9.4]}
	for k: String in pts:
		L.add_node(k, pts[k][0], pts[k][1])
	var lab := LAB_H
	# North outer, east outer, south outer, west outer
	_fill(L, "A0", "A1", [{"comp": "wall_lab_panel"}, {"comp": "wall_lab_panel"}], lab)
	_fill(L, "A1", "E0", [{"comp": "wall_concrete_variable", "openings": [{"kind": "window", "x": 2.6, "width": 1.6, "height": 1.2, "sill": 0.95}]}])
	_fill(L, "E0", "A2", [{"comp": "wall_concrete_variable", "openings": [{"kind": "window", "x": 2.0, "width": 1.6, "height": 1.2, "sill": 0.95}]}])
	_fill(L, "A2", "A3", [{"comp": "wall_industrial_metal"}])
	_fill(L, "A3", "A4", [{"comp": "wall_curtain_glass"}])
	_fill(L, "A4", "A5", [{"comp": "wall_concrete_variable"}])
	_fill(L, "A5", "A6", [{"comp": "wall_concrete_variable"}])
	_fill(L, "A6", "A7", [{"comp": "wall_concrete_variable"}])
	_fill(L, "A7", "A9", [{"comp": "wall_industrial_metal"}, {"comp": "wall_industrial_metal"}])
	_fill(L, "A9", "A10", [{"comp": "wall_window_opening"}])
	_fill(L, "A10", "A11", [{"comp": "wall_concrete_variable"}])
	_fill(L, "A11", "A12", [{"comp": "wall_window_opening"}])
	_fill(L, "A12", "A13", [{"comp": "wall_concrete_variable"}])
	_fill(L, "A13", "A14", [{"comp": "wall_concrete_variable"}])
	_fill(L, "A14", "A0", [{"comp": "wall_concrete_variable"}], lab)
	# Corridor walls
	_fill(L, "A14", "B1", [{"comp": "door_interior"}, {"comp": "wall_lab_panel"}], lab)
	_fill(L, "B1", "E1", [{"comp": "door_double"}])
	_fill(L, "E1", "B2", [{"comp": "door_interior"}])
	_fill(L, "B2", "A5", [{"comp": "door_sliding"}, {"comp": "wall_concrete_variable"}])
	_fill(L, "A13", "C1", [{"comp": "door_double"}])
	_fill(L, "C1", "C2", [{"comp": "door_interior"}])
	_fill(L, "C2", "A6", [{"comp": "wall_concrete_variable", "openings": [{"kind": "door", "x": "c", "width": 3.0, "height": 2.4}]}, {"comp": "wall_concrete_variable"}])
	# Dividers: glass between the laboratory and the offices, a thin partition between two offices
	_fill(L, "A1", "B1", [{"comp": "partition_glass"}], lab)
	_fill(L, "E0", "E1", [{"comp": "partition_interior", "params": {"thickness": 0.10}}])
	_fill(L, "A2", "B2", [{"comp": "wall_reinforced"}])
	_fill(L, "C1", "A10", [{"comp": "partition_glass"}])
	_fill(L, "C2", "A9", [{"comp": "wall_lab_panel"}])
	var r := L.build()
	for e in r.errors:
		errors.append("upper: " + e)

# ---------------------------------------------------------------- floors and ceilings

func _slab(comp: String, x0: float, z0: float, x1: float, z1: float, extra := {}, y := 0.0) -> int:
	var params := {"size": [x1 - x0, z1 - z0], "finish": "auto"}
	params.merge(extra, true)
	var part := ArchCatalog.make_part(comp, params)
	return asm.place_at(part, Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5), 0.0, "floor:" + comp)

func _floors() -> void:
	_slab("floor_concrete", 0, 0, 11, 6.8, {"pattern": "tiles"})
	_slab("floor_industrial", 11, 0, 22, 6.8)
	_slab("floor_industrial", 22, 0, 30, 6.8, {"pattern": "grating"})
	_slab("floor_concrete", 30, 0, 40, 6.8)
	_slab("floor_concrete", 0, 6.8, 40, 9.2, {"pattern": "plate"})
	_slab("floor_concrete", 0, 9.2, 8, 17, {"pattern": "tiles"})
	_slab("floor_concrete", 8, 9.2, 18, 17)
	_slab("floor_concrete", 18, 9.2, 28, 17)
	# The foundation is cut around the stair's bottom landing (x 37.25 to 38.75, z 13.25 to 14.75).
	_slab("floor_foundation", 28, 9.2, 37.25, 17)
	_slab("floor_foundation", 37.25, 9.2, 38.75, 13.25)
	_slab("floor_foundation", 37.25, 14.75, 38.75, 17)
	_slab("floor_foundation", 38.75, 9.2, 40, 17)
	# Raised access floors inside the offices and the server room, clear of the walls
	_slab("floor_raised", 30, 0, 40, 6.8)
	_slab("floor_raised", 18, 9.2, 28, 17)
	# Level 1: a raised floor in the conference room
	var conf := ArchCatalog.make_part("floor_raised", {"outline": [[0, 9.4], [12, 9.4], [12, 17], [3, 17], [0, 14]], "finish": "auto"})
	asm.place(conf, Transform3D(Basis.IDENTITY, Vector3(0, FLOOR_Y, 0)), "floor:conference")

func _ceil_place(comp: String, outline: Array, height: float, y: float, extra := {}) -> int:
	var params := {"outline": outline, "height": height, "inset": 0.155, "finish": "auto"}
	params.merge(extra, true)
	return asm.place(ArchCatalog.make_part(comp, params), Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), "ceiling:" + comp)

static func rect(x0: float, z0: float, x1: float, z1: float) -> Array:
	return [[x0, z0], [x1, z0], [x1, z1], [x0, z1]]

func _ceilings() -> void:
	# Ground floor: suspended ceilings in the labs and offices, a plated deck over the plant room
	_ceil_place("ceiling_suspended", rect(0, 0, 11, 6.8), 2.7, 0.0)
	_ceil_place("ceiling_suspended", rect(30, 0, 40, 6.8), 2.7, 0.0)
	_ceil_place("ceiling_suspended", rect(0, 9.2, 8, 17), 2.7, 0.0)
	_ceil_place("ceiling_suspended", rect(8, 9.2, 18, 17), 2.7, 0.0)
	_ceil_place("ceiling_suspended", rect(18, 9.2, 28, 17), 2.7, 0.0)
	_ceil_place("ceiling_industrial", rect(22, 0, 30, 6.8), 3.2, 0.0, {"thickness": 0.1})
	# Level 1: a high concrete ceiling over the laboratory, suspended over the rest
	_ceil_place("ceiling_concrete", rect(0, 0, 14, 7), LAB_H, FLOOR_Y)
	_ceil_place("ceiling_suspended", rect(14, 0, 20, 7), 2.7, FLOOR_Y)
	_ceil_place("ceiling_suspended", rect(20, 0, 26, 7), 2.7, FLOOR_Y)
	_ceil_place("ceiling_concrete", [[26, 0], [37, 0], [40, 3], [40, 7], [26, 7]], H, FLOOR_Y)
	_ceil_place("ceiling_concrete", rect(0, 7, 40, 9.4), H, FLOOR_Y)
	_ceil_place("ceiling_suspended", [[0, 9.4], [12, 9.4], [12, 17], [3, 17], [0, 14]], 2.7, FLOOR_Y)
	_ceil_place("ceiling_suspended", rect(12, 9.4, 24, 17), 2.7, FLOOR_Y)
	_ceil_place("ceiling_industrial", rect(24, 9.4, 40, 17), H, FLOOR_Y, {"thickness": 0.1})

# ---------------------------------------------------------------- stairs

func _stairs() -> void:
	var lo := asm.place_at(ArchCatalog.make_part("landing_slab", {"elevation": 0.0, "pattern": "none"}), Vector3(38.0, 0, 14.0), 0.0, "stair:landing")
	var west := ""
	for sid: String in asm.get_placement(lo).part.sockets:
		var s := asm.world_socket(lo, sid)
		if s.kind == "floor_edge" and s.normal.dot(Vector3.LEFT) > 0.99:
			west = sid
	var flight := ArchCatalog.make_part("stair_concrete", {"rise": FLOOR_Y, "width": 1.2})
	var r := asm.snap(flight, "bottom", lo, west)
	if not r.ok:
		errors.append("stair flight: " + r.msg)
		return
	_stair_ids["flight"] = r.id
	# Its top edge meets slab A's east edge at the same level.
	for sid: String in asm.get_placement(_stair_ids.slab_A).part.sockets:
		var c := asm.connect_existing(_stair_ids.flight, "top", _stair_ids.slab_A, sid)
		if c.ok:
			break
	var zc := 14.0
	for zr in [zc + 0.66, zc - 0.66]:
		var rail := ArchCatalog.make_part("railing_standard", {"length": 0.28 * 20.0, "rise": FLOOR_Y, "height": 1.0})
		asm.place_at(rail, Vector3(37.25, 0, zr), 180.0, "stair:rail")
	_rail_edges()

## Railings of glass along the slab edges that face the stair void: the south edge of piece B,
## the north edge of piece C and the west edge of piece D. B and C are cut into three runs.
func _rail_edges() -> void:
	var jobs := [["B", Vector3(0, 0, 1), 3, 7.35], ["C", Vector3(0, 0, -1), 3, 7.35], ["D", Vector3(-1, 0, 0), 1, 1.5]]
	for job in jobs:
		var pid: int = _stair_ids["slab_" + job[0]]
		var out_dir: Vector3 = job[1]
		for sid: String in asm.get_placement(pid).part.sockets:
			var seat := asm.world_socket(pid, sid)
			# The seat's normal points inward, so the edge facing the void has an outward
			# normal along `out_dir`.
			if seat.kind != "rail_seat" or seat.normal.dot(-out_dir) < 0.99:
				continue
			var run: float = job[3] / job[2]
			for i in int(job[2]):
				var want_x := 31.65 + run * (i + 0.5) if job[0] != "D" else seat.position.x
				var rp := ArchCatalog.make_part("railing_glass", {"length": run, "spacing": 1.2})
				var done := false
				for d in [0.0, 1.0, -1.0]:
					var dist := absf(want_x - seat.position.x) if d != 0.0 else 0.0
					var r := asm.solve_snap(rp, "rail_base", pid, sid, {"slide": d * dist})
					if r.ok and absf((r.xform * Vector3(run * 0.5, 0, 0)).x - want_x) < 0.05:
						asm.snap(rp, "rail_base", pid, sid, {"slide": d * dist})
						done = true
						break
				if not done:
					errors.append("rail %s #%d does not fit" % [job[0], i])
			break

# ---------------------------------------------------------------- prefabs

func _prefabs() -> void:
	var r := asm.add_prefab("containment_airlock", Transform3D(Basis.IDENTITY, Vector3(13.2, 0, 2.2)))
	if not r.ok:
		errors.append_array(r.errors)
	r = asm.add_prefab("frame_bay", Transform3D(Basis.IDENTITY, Vector3(24.0, 0, 3.4)), {"span": 4.0, "height": 2.5})
	if not r.ok:
		errors.append_array(r.errors)
	r = asm.add_prefab("glass_corner", Transform3D(Basis.IDENTITY, Vector3(1.6, FLOOR_Y, 1.2)), {"length_a": 4.4, "length_b": 4.4})
	if not r.ok:
		errors.append_array(r.errors)

# ---------------------------------------------------------------- connections

func _connect_slabs() -> void:
	var slabs: Array = []
	for pl: ArchAssembly.Placement in asm.placements:
		if pl.part.def.category in ["floor", "landing", "foundation"]:
			slabs.append(pl.id)
	for i in slabs.size():
		for j in range(i + 1, slabs.size()):
			_first_edge(slabs[i], slabs[j], "floor_edge")

func _first_edge(pa: int, pb: int, kind: String) -> void:
	var a: ArchAssembly.Placement = asm.get_placement(pa)
	var b: ArchAssembly.Placement = asm.get_placement(pb)
	if not a.world_bounds().grow(0.2).intersects(b.world_bounds().grow(0.2)) and not a.part.prisms.is_empty() and not b.part.prisms.is_empty():
		return
	for sa: String in a.part.sockets:
		if a.part.socket(sa).kind != kind or asm.socket_connected(pa, sa):
			continue
		for sb: String in b.part.sockets:
			if b.part.socket(sb).kind != kind or asm.socket_connected(pb, sb):
				continue
			var wa := asm.world_socket(pa, sa)
			var wb := asm.world_socket(pb, sb)
			if wa.normal.dot(wb.normal) > -0.99 or absf(wa.position.y - wb.position.y) > 0.02:
				continue
			if ArchRules.coincident(wa, wb).ok:
				asm.connections.append([pa, sa, pb, sb])
				return

## Floors under walls (wall_base to floor_edge) and ceilings over them (wall_top to a ceiling).
func _connect_seats() -> void:
	var walls: Array = []
	var slabs: Array = []
	for pl: ArchAssembly.Placement in asm.placements:
		if pl.part.def.category in ["wall", "door", "window", "partition", "corner", "tee"] and pl.part.def.generator in ["wall", "kit"]:
			walls.append(pl.id)
		elif pl.part.def.category in ["floor", "ceiling", "landing", "foundation"]:
			slabs.append(pl.id)
	var count := 0
	for s in slabs:
		var sb: AABB = asm.get_placement(s).world_bounds().grow(0.3)
		for w in walls:
			var wp: ArchAssembly.Placement = asm.get_placement(w)
			if not sb.intersects(wp.world_bounds().grow(0.05)):
				continue
			for ws: String in wp.part.sockets:
				if not (ws.begins_with("base_") or ws.begins_with("top_")):
					continue
				for ss: String in asm.get_placement(s).part.sockets:
					var a := asm.world_socket(s, ss)
					var b := asm.world_socket(w, ws)
					if ArchRules.pairs_with(a.kind, b.kind) and a.normal.dot(b.normal) < -0.99 and ArchRules.coincident(a, b).ok:
						asm.connections.append([s, ss, w, ws])
						count += 1
	info["seat_connections"] = count

# ---------------------------------------------------------------- trim and services

func _wall_face(pid: int, kind: String, toward: Vector3) -> String:
	var pl: ArchAssembly.Placement = asm.get_placement(pid)
	for sid: String in pl.part.sockets:
		if pl.part.socket(sid).kind == kind and asm.world_socket(pid, sid).normal.dot(toward) > 0.99:
			return sid
	return ""

## Mounts `comp` on a wall face: the face toward `prefer` first, then any other that works.
func _mount(pid: int, comp: String, params: Dictionary, host_kind: String, opts := {}, prefer := Vector3.ZERO) -> bool:
	var dirs: Array = [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]
	if prefer != Vector3.ZERO:
		dirs = [prefer]
	for d: Vector3 in dirs:
		var sid := _wall_face(pid, host_kind, d)
		if sid == "":
			continue
		var r := asm.snap(ArchCatalog.make_part(comp, params), "mount", pid, sid, opts)
		if OS.get_environment("LH_ARCH_TRACE") == "mount" and not r.ok:
			print("mount ", comp, " on ", pid, " ", sid, ": ", r.msg)
		if r.ok:
			return true
	return false

func _trim_and_services() -> void:
	var n_trim := 0
	var n_service := 0
	var n_detail := 0
	for pl: ArchAssembly.Placement in asm.placements.duplicate():
		var def := pl.part.def
		if def.generator != "wall" or not (pl.label.begins_with("G:") or pl.label.begins_with("U:")):
			continue
		var length: float = pl.part.params.length
		var north_side := pl.label.begins_with("G:C")
		var south_side := pl.label.begins_with("G:D")
		var corridor := Vector3.BACK if north_side else Vector3.FORWARD
		if north_side or south_side:
			if length <= 12.0 and _mount(pl.id, "trim_skirting", {"length": length}, "face_base", {}, corridor):
				n_trim += 1
			if north_side and length >= 4.0 and _mount(pl.id, "duct_vent", {"length": minf(length - 0.4, 6.0)}, "face_top", {}, corridor):
				n_service += 1
			if south_side:
				if _mount(pl.id, "trim_cornice", {"length": length}, "face_top", {}, corridor):
					n_trim += 1
				if length >= 4.0:
					if _mount(pl.id, "cable_tray", {"length": minf(length - 0.4, 6.0)}, "face_top", {}, corridor):
						n_service += 1
					if _mount(pl.id, "conduit_run", {"length": minf(length - 0.4, 4.0), "count": 2}, "face_mid", {"up": 0.4}, corridor):
						n_service += 1
		match def.id:
			"wall_lab_panel":
				n_detail += int(_mount(pl.id, "access_panel", {}, "face_mid", {"up": 0.4, "slide": -1.2}))
				n_detail += int(_mount(pl.id, "utility_panel", {}, "face_mid", {"up": 1.0, "slide": 1.5}))
			"wall_industrial_metal":
				n_detail += int(_mount(pl.id, "pipe_support", {}, "face_mid", {"up": 1.4, "slide": -1.0}))
				n_detail += int(_mount(pl.id, "hvac_housing", {}, "face_top", {"slide": 1.0}))
			"wall_reinforced":
				n_detail += int(_mount(pl.id, "trim_corner", {"height": 1.4}, "face_mid", {"up": 0.3, "slide": -1.0}))
			"wall_window_opening":
				var op: Dictionary = pl.part.params.openings[0]
				var cx: float = pl.part.params.length * 0.5 if str(op.get("x", "c")) == "c" else float(op.x)
				n_detail += int(_mount(pl.id, "window_sill", {"length": float(op.width) + 0.2}, "face_mid", {"up": float(op.sill) - 0.09, "slide": cx - pl.part.params.length * 0.5}))
	info["trim"] = n_trim
	info["services"] = n_service
	info["details"] = n_detail

# ---------------------------------------------------------------- lights

func _lights() -> void:
	var n := 0
	for p in [[5.5, 3.4], [16.5, 8.0], [5.0, 8.0], [28.0, 8.0], [36.0, 8.0], [13.0, 14.0], [34.0, 11.5], [26.0, 3.4], [16.5, 3.4]]:
		asm.place_at(ArchCatalog.make_part("light_panel_kit"), Vector3(p[0], H - 0.03, p[1]), 0.0, "light")
		n += 1
	for p in [[7.0, FLOOR_Y + 3.1, 3.5], [32.0, FLOOR_Y + 3.1, 8.2], [17.0, FLOOR_Y + 3.1, 13.0]]:
		asm.place_at(ArchCatalog.make_part("light_panel_kit"), Vector3(p[0], p[1], p[2]), 0.0, "light")
		n += 1
	info["lights"] = n
