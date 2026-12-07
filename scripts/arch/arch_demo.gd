@tool
class_name ArchDemo
extends RefCounted
## The demonstration building: four rooms of different shape and ceiling height (a plain
## rectangle with a window assembly, an L-shaped room behind double doors, a five-sided
## room with two angled walls, a tall hall carrying columns and beams), a main corridor
## with a four-way crossing and two tees, and a ramped transition from the low corridor
## into the hall. Every piece comes out of ArchCatalog and is joined by the assembly engine.
##
## Plan (x east, z south, metres):
##
##   z=-14   +--+
##           |  |  N branch
##   z=-13 +-+  |                 hall  x 24..36, z -8..4, ceiling 4.24
##   z= -9 | +--+                +----------+
##         |R2  |  (L room)      |  columns |
##   z=-2.4+----+==+=============+  + beams |
##         |   corridor  (ramp x 20..24)   |
##   z=  0 +----+==+=====+------+          |
##         |R1  |  |  R3 (angled)          |
##   z=  7 +----+--+------+                +----------+

const THICK := 0.15
const H := 3.34
const HALL_H := 4.24

var layout := ArchLayout.new()
var asm: ArchAssembly
var errors := PackedStringArray()
## Placement ids of the lights, for tests and screenshots.
var lights: Array = []

func build(seed := 7) -> ArchAssembly:
	asm = layout.asm
	layout.thickness = THICK
	layout.height = H
	var L := layout
	var P := {"colour": "auto", "variant": "auto"}
	# --- nodes
	var pts := {"S0": [0, 0], "S1": [10, 0], "S2": [12.4, 0], "S3": [20, 0], "S4": [24, 0],
			"N0": [0, -2.4], "N1": [10, -2.4], "N2": [12.4, -2.4], "N3": [20, -2.4], "N4": [24, -2.4],
			"R1SW": [0, 7], "R1SE": [10, 7], "R3SW": [12.4, 7], "R3A": [17, 7], "R3E": [20, 3],
			"R2E": [10, -9], "R2F": [6, -9], "R2G": [6, -13], "R2H": [0, -13], "R2I": [10, -14], "R2J": [12.4, -14],
			"H1": [24, -8], "H2": [36, -8], "H3": [36, 4], "H4": [24, 4]}
	for k: String in pts:
		L.add_node(k, pts[k][0], pts[k][1])
	var hall := {"height": HALL_H}
	# --- corridor and rooms
	L.add_edge("S0", "S1", ["wall", {"part": "door_single_kit"}, "wall"], {"params": P})
	L.add_edge("N0", "N1", ["wall", {"part": "door_double_kit"}, "wall"], {"params": P})
	L.add_edge("S0", "N0", ["wall"], {"params": P})
	L.add_edge("N2", "N3", [{"wall": "auto", "params": {"joint_spacing": 1.1}}], {"params": P})
	L.add_edge("N3", "N4", [{"wall": "auto", "comp": "wall_concrete_taper", "params": {"height_end": HALL_H}}], {"params": P})
	L.add_edge("S3", "S4", [{"wall": "auto", "comp": "wall_concrete_taper", "params": {"height_end": HALL_H}}], {"params": P})
	L.add_edge("S2", "S3", ["wall", {"wall": 3.0, "comp": "wall_door_opening"}, "wall"], {"params": P})
	# R1
	L.add_edge("S1", "R1SE", ["wall"], {"params": P})
	L.add_edge("R1SE", "R1SW", ["wall", {"part": "window_kit"}, "wall"], {"params": P})
	L.add_edge("R1SW", "S0", ["wall"], {"params": P})
	# south branch and R3
	L.add_edge("R1SE", "R3SW", ["wall"], {"params": P})
	L.add_edge("S2", "R3SW", ["wall"], {"params": P})
	L.add_edge("R3SW", "R3A", [{"wall": "auto", "comp": "wall_window_opening", "params": {"joint_spacing": 0.0}}], {"params": P})
	L.add_edge("R3A", "R3E", ["wall"], {"params": P})
	L.add_edge("R3E", "S3", ["wall"], {"params": P})
	# R2 (L shaped) and the north branch
	L.add_edge("N1", "R2E", ["wall"], {"params": P})
	L.add_edge("R2E", "R2F", ["wall"], {"params": P})
	L.add_edge("R2F", "R2G", ["wall"], {"params": P})
	L.add_edge("R2G", "R2H", ["wall"], {"params": P})
	L.add_edge("R2H", "N0", [{"wall": "auto", "params": {"joint_spacing": 1.1}}], {"params": P})
	L.add_edge("R2E", "R2I", ["wall"], {"params": P})
	L.add_edge("R2I", "R2J", ["wall"], {"params": P})
	L.add_edge("R2J", "N2", ["wall"], {"params": P})
	# hall
	L.add_edge("N4", "H1", ["wall"], {"height": HALL_H, "params": P})
	L.add_edge("H1", "H2", ["wall"], {"height": HALL_H, "params": P})
	L.add_edge("H2", "H3", ["wall"], {"height": HALL_H, "params": P})
	L.add_edge("H3", "H4", ["wall"], {"height": HALL_H, "params": P})
	L.add_edge("H4", "S4", ["wall"], {"height": HALL_H, "params": P})
	var res := L.build(seed)
	errors.append_array(res.errors)
	_slabs()
	_hall_frame()
	_partition()
	_lights()
	_trim()
	return asm

# ---------------------------------------------------------------- floors and ceilings

func _slabs() -> void:
	var rooms := {
		"corridor": [[[0, -2.4], [24, -2.4], [24, 0], [0, 0]], 0],
		"r1": [[[0, 0], [10, 0], [10, 7], [0, 7]], 0],
		"r2": [[[0, -2.4], [10, -2.4], [10, -9], [6, -9], [6, -13], [0, -13]], 0],
		"north": [[[10, -14], [12.4, -14], [12.4, -2.4], [10, -2.4]], 0],
		"south": [[[10, 0], [12.4, 0], [12.4, 7], [10, 7]], 0],
		"r3": [[[12.4, 0], [20, 0], [20, 3], [17, 7], [12.4, 7]], 0],
		"hall": [[[24, -8], [36, -8], [36, 4], [24, 4]], 0],
	}
	var floors: Array = []
	for k: String in rooms:
		floors.append(asm.place(ArchCatalog.make_part("floor_concrete", {"outline": rooms[k][0]}), Transform3D.IDENTITY, "floor_" + k))
	# Ceilings: the corridor is two sections, flat then ramped into the hall.
	var ceil_defs := [
		["c_corridor", [[0, -2.4], [20, -2.4], [20, 0], [0, 0]], H, H],
		["c_ramp", [[20, -2.4], [24, -2.4], [24, 0], [20, 0]], H, HALL_H],
		["c_r1", rooms["r1"][0], H, H], ["c_r2", rooms["r2"][0], H, H], ["c_north", rooms["north"][0], H, H],
		["c_south", rooms["south"][0], H, H], ["c_r3", rooms["r3"][0], H, H], ["c_hall", rooms["hall"][0], HALL_H, HALL_H],
	]
	var ceilings: Array = []
	for c in ceil_defs:
		ceilings.append(asm.place(ArchCatalog.make_part("ceiling_concrete", {"outline": c[1], "height": c[2], "height_end": c[3]}), Transform3D.IDENTITY, c[0]))
	_join_slabs(floors)
	_join_slabs(ceilings)
	# Slabs onto the wall feet and heads they cover.
	for slab in floors + ceilings:
		_seat_slab_on_walls(slab)

## Connects every pair of slabs that share an edge.
func _join_slabs(slabs: Array) -> void:
	for i in slabs.size():
		for j in range(i + 1, slabs.size()):
			_first_connection(slabs[i], slabs[j])

func _first_connection(pa: int, pb: int) -> void:
	var a: ArchAssembly.Placement = asm.get_placement(pa)
	var b: ArchAssembly.Placement = asm.get_placement(pb)
	for sa: String in a.part.sockets:
		for sb: String in b.part.sockets:
			var wa := asm.world_socket(pa, sa)
			var wb := asm.world_socket(pb, sb)
			if wa.kind != wb.kind or ArchRules.layer_of(wa.kind) == "decorative" or wa.normal.dot(wb.normal) > -0.99:
				continue
			if ArchRules.coincident(wa, wb).ok:
				asm.connections.append([pa, sa, pb, sb])
				return

func _seat_slab_on_walls(slab: int) -> void:
	var s: ArchAssembly.Placement = asm.get_placement(slab)
	for w: ArchAssembly.Placement in asm.placements:
		if not (w.part.def.category in ["wall", "door", "window", "partition"]):
			continue
		for ws: String in w.part.sockets:
			if not ws.begins_with("base_") and not ws.begins_with("top_"):
				continue
			for ss: String in s.part.sockets:
				var a := asm.world_socket(slab, ss)
				var b := asm.world_socket(w.id, ws)
				if ArchRules.pairs_with(a.kind, b.kind) and a.normal.dot(b.normal) < -0.99 and ArchRules.coincident(a, b).ok and absf(a.position.y - b.position.y) < 0.05:
					asm.connections.append([slab, ss, w.id, ws])

# ---------------------------------------------------------------- hall frame, partition, lights, trim

func _hall_frame() -> void:
	var cols := {}
	for x in [27.0, 31.0, 35.0]:
		for z in [-4.0, 0.0]:
			cols[[x, z]] = asm.place_at(ArchCatalog.make_part("column_concrete_kit"), Vector3(x, 0, z), 0.0, "column")
	for z in [-4.0, 0.0]:
		for x in [27.0, 31.0]:
			var c0: int = cols[[x, z]]
			var beam := ArchCatalog.make_part("beam_structural", {"length": 4.0, "width": 0.3, "depth": 0.4})
			var r := asm.snap(beam, "seat_start", c0, "top")
			if not r.ok:
				errors.append("beam: " + r.msg)
				continue
			var c1: int = cols[[x + 4.0, z]]
			var k := asm.connect_existing(r.id, "seat_end", c1, "top")
			if not k.ok:
				errors.append("beam end: " + k.msg)

## A free-standing screen in room R1: a handcrafted wall section continued by a
## procedural partition of matching height.
func _partition() -> void:
	var w := asm.place_at(ArchCatalog.make_part("wall_concrete_kit", {}, 0), Vector3(2.0, 0, 4.5), 0.0, "screen")
	var part := ArchCatalog.make_part("partition_interior", {"length": 3.2, "height": H})
	var r := asm.snap(part, "start", w, "end")
	if not r.ok:
		errors.append("partition: " + r.msg)
	asm.open_ok["%d:start" % w] = true
	if r.ok:
		asm.open_ok["%d:end" % r.id] = true

func _lights() -> void:
	var spots := [[3, -1.2, H], [8, -1.2, H], [13, -1.2, H], [18, -1.2, H], [22, -1.2, 3.8], [5, 3.5, H], [5, -7, H], [3, -10.5, H],
			[11.2, -8, H], [16, 3.5, H], [11.2, 3.5, H], [28, -2, HALL_H], [33, -2, HALL_H], [30, -6, HALL_H], [30, 2, HALL_H]]
	for s in spots:
		lights.append(asm.place_at(ArchCatalog.make_part("light_panel_kit"), Vector3(s[0], s[2], s[1]), 0.0, "light"))

## Skirting and cornice on both faces of the plain walls of the main corridor.
func _trim() -> void:
	var targets: Array = []
	for pl: ArchAssembly.Placement in asm.placements:
		if pl.part.def.id == "wall_concrete_variable" and pl.part.params.length >= 2.0 and absf(pl.xform.origin.z + 1.2) < 1.3 and pl.xform.origin.x < 21.0:
			targets.append(pl)
	for pl: ArchAssembly.Placement in targets:
		for side in ["a", "b"]:
			var skirt := ArchCatalog.make_part("trim_skirting", {"length": pl.part.params.length - 0.1})
			var r := asm.snap(skirt, "mount", pl.id, "face_base_" + side)
			if not r.ok:
				errors.append("skirting: " + r.msg)
			var corn := ArchCatalog.make_part("trim_cornice", {"length": pl.part.params.length - 0.1})
			var r2 := asm.snap(corn, "mount", pl.id, "face_top_" + side)
			if not r2.ok:
				errors.append("cornice: " + r2.msg)
