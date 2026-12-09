class_name KitRooms
extends RefCounted
## The four acceptance rooms of the architecture kit (ARCHITECTURE_KIT.md section 8):
## laboratory, corridor with corners and junctions, office with windows, plant room. Each
## is laid out from a plan polygon and a list of openings, at either storey height. Used by
## the review harness and by tests/test_kit.gd; not part of any map.

const HEIGHTS := {"h334": 3.34, "h424": 4.24}
const ROOMS := ["lab", "corridor", "office", "plant"]
const LEG := 0.6

## Default height and where each room stands in the shared review scene (position, yaw).
const LAYOUT := {
	"lab": ["h334", Vector3(0, 0, 0), 0.0],
	"corridor": ["h424", Vector3(12, 0, 0), 0.0],
	"office": ["h334", Vector3(26, 0, 0), 0.0],
	"plant": ["h424", Vector3(42, 0, 2), 30.0],
}

## Builds one room. merged = false places every module as its own node, for comparison.
## The result has meta "doors" (points either side of each doorway), "inside" and "spec".
##
## dressed = true drops the hand-placed props and has KitDresser dress the first floor
## rectangle instead, from the room data (kind, doorway points).
##
## Every module takes the `wear` level (KitLib's option) and, at "abandoned", the room gets
## KitGrunge's decals; "" keeps each module's own wear, as in the Phase 2 renders.
static func build(room: String, height := "", merged := true, dressed := false, wear := "abandoned") -> Node3D:
	if height == "":
		height = LAYOUT[room][0]
	var spec: Dictionary = _spec(room, height)
	var kit: Array = []          # [name, transform, options] of architecture
	var props: Array = []
	var doors: Array = []
	_walls(spec, height, kit, doors)
	_floor(spec, kit)
	_ceiling(spec, height, kit)
	for e in spec.get("extra", []):
		_put(kit, e, height)
	if dressed:
		var kinds := {"lab": "lab", "corridor": "hall", "office": "office", "plant": "utility"}
		var flat: Array[Vector2] = []
		for d: Array in doors:
			flat.append_array([d[0], d[1]])
		var res := KitDresser.dress({"rect": spec.floor_rects[0], "kind": kinds[room], "seed": room,
			"doors": flat, "options": {"wear": wear}})
		for item in res.items:
			props.append(item)
	else:
		for e in spec.props:
			_put(props, e, height)
	if wear != "":
		for list: Array in [kit, props]:
			for item: Array in list:
				var options: Dictionary = (item[2] as Dictionary).duplicate()
				options["wear"] = wear
				item[2] = options
	var root := Node3D.new()
	root.name = room
	if wear == "abandoned":
		var mids: Array = []
		for d: Array in doors:
			mids.append(Vector2((d[0].x + d[1].x) * 0.5, (d[0].z + d[1].z) * 0.5))
		var grime := Node3D.new()
		grime.name = "Grime"
		for r: Rect2 in spec.floor_rects:
			for decal in KitGrunge.dress({"rect": r, "h": spec.get("ceiling_y", HEIGHTS[height]), "doors": mids, "seed": room}):
				grime.add_child(decal, true)
		root.add_child(grime)
	if merged:
		root.add_child(KitLib.merge(kit))
	else:
		for item in kit:
			var n := KitLib.instance(item[0], item[2])
			n.transform = item[1]
			root.add_child(n, true)
	for item in props:
		var n := KitLib.instance(item[0], item[2])
		n.transform = item[1]
		root.add_child(n, true)
	root.set_meta("doors", doors)
	root.set_meta("inside", spec.inside)
	root.set_meta("spec", spec)
	root.set_meta("modules", kit.size() + props.size())
	return root

## Module names, with the height suffix where a module comes in both heights.
static func resolve(name: String, height: String) -> String:
	return name if KitLib.index().has(name) else "%s_%s" % [name, height]

static func _put(list: Array, e: Array, height: String) -> void:
	# [name, position, yaw degrees, options?, x scale?]
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(e[2]), 0))
	if e.size() > 4:
		basis = basis * Basis.from_scale(Vector3(e[4], 1, 1))
	list.append([resolve(e[0], height), Transform3D(basis, e[1]), e[3] if e.size() > 3 else {}])

## Walls run round the polygon with the inside on their front. Convex plan corners take the
## inside-corner piece, reflex ones the outside-corner piece; openings are placed by their
## distance along an edge and the rest of each edge is filled with wall bays.
static func _walls(spec: Dictionary, height: String, kit: Array, doors: Array) -> void:
	var pts: Array = spec.outline
	var n := pts.size()
	var convex: Array = []
	for i in n:
		var a: Vector2 = (pts[i] - pts[(i + n - 1) % n]).normalized()
		var b: Vector2 = (pts[(i + 1) % n] - pts[i]).normalized()
		convex.append(a.cross(b) > 0.0)
	for i in n:
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[(i + 1) % n]
		var d := (q - p).normalized()
		var yaw := atan2(-d.y, d.x)
		var length := p.distance_to(q)
		var next := (i + 1) % n
		var corner: String = spec.corner_in if convex[next] else spec.corner_out
		kit.append([resolve(corner, height), _at(q, yaw), spec.wall_options])
		var cursor := LEG
		var openings: Array = spec.openings.filter(func(o): return o.edge == i)
		openings.sort_custom(func(x, y): return x.at < y.at)
		for o in openings:
			var half: float = o.width / 2.0
			_fill(spec, height, kit, p, d, yaw, cursor, o.at - half)
			var at: Vector2 = p + d * o.at
			var turn := yaw + (PI if o.get("flip", false) else 0.0)
			kit.append([resolve(o.module, height), _at(at, turn), spec.wall_options])
			if o.module.contains("doorway"):
				var inward := Vector2(-d.y, d.x)
				doors.append([_v(at - inward * 0.9), _v(at + inward * 0.9)])
			cursor = o.at + half
		_fill(spec, height, kit, p, d, yaw, cursor, length - LEG)
	for run in spec.get("partitions", []):
		var p: Vector2 = run.from
		var d: Vector2 = (run.to - run.from).normalized()
		var yaw := atan2(-d.y, d.x)
		var s := 0.0
		for module in run.modules:
			var w: float = module[1]
			kit.append([resolve(module[0], height), _at(p + d * (s + w / 2.0), yaw), spec.wall_options])
			if String(module[0]).contains("doorway"):
				var side := Vector2(-d.y, d.x)
				doors.append([_v(p + d * (s + w / 2.0) - side * 0.9), _v(p + d * (s + w / 2.0) + side * 0.9)])
			s += w

## The span filler: 2.4 m bays, then 1.2 m, then one stretched piece for the remainder.
static func _fill(spec: Dictionary, height: String, kit: Array, p: Vector2, d: Vector2, yaw: float, from: float, to: float) -> void:
	var s := from
	while to - s > 0.001:
		var left := to - s
		var module: String
		var w: float
		if left >= 2.4 - 0.001:
			module = spec.wall + "_240"
			w = 2.4
		elif left >= 1.2 - 0.001:
			module = spec.wall + "_120"
			w = 1.2
		else:
			module = "kit_inst_wall_plain_fill"
			w = left
		var xf := _at(p + d * s, yaw)
		if module.ends_with("fill"):
			xf.basis = xf.basis * Basis.from_scale(Vector3(w, 1, 1))
		kit.append([resolve(module, height), xf, spec.wall_options])
		s += w

static func _floor(spec: Dictionary, kit: Array) -> void:
	for r: Rect2 in spec.floor_rects:
		var x := r.position.x
		while x < r.end.x - 0.01:
			var z := r.position.y
			while z < r.end.y - 0.01:
				var cell := Vector2(x + 0.6, z + 0.6)
				var module: String = spec.floor + "_120"
				for o in spec.get("floor_swaps", []):
					if o[0].has_point(cell):
						module = o[1]
				if module != "":
					kit.append([module, Transform3D(Basis.IDENTITY, Vector3(x, 0, z)), spec.get("floor_options", {})])
				z += 1.2
			x += 1.2

static func _ceiling(spec: Dictionary, height: String, kit: Array) -> void:
	var y: float = spec.get("ceiling_y", HEIGHTS[height])
	for r: Rect2 in spec.floor_rects:
		var x := r.position.x
		while x < r.end.x - 0.01:
			var z := r.position.y
			while z < r.end.y - 0.01:
				var module: String = spec.ceiling
				if module == "kit_inst_ceiling_grid_240" and spec.get("broken", Vector2(-1, -1)) == Vector2(x, z):
					module = "kit_inst_ceiling_broken_240"
				kit.append([module, Transform3D(Basis.IDENTITY, Vector3(x, y, z)), {}])
				z += 2.4
			x += 2.4

static func _at(p: Vector2, yaw: float) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(0, yaw, 0)), Vector3(p.x, 0, p.y))

static func _v(p: Vector2) -> Vector3:
	return Vector3(p.x, 0, p.y)

static func _spec(room: String, height: String) -> Dictionary:
	var top: float = HEIGHTS[height]
	var base := {"corner_in": "kit_inst_corner_inside_060", "corner_out": "kit_inst_corner_outside_060",
		"wall": "kit_inst_wall_plain", "wall_options": {}, "floor": "kit_inst_floor_tile", "ceiling": "kit_inst_ceiling_grid_240",
		"openings": [], "props": [], "extra": []}
	match room:
		"lab":
			# 7.2 x 4.8, clinical wainscot, suspended ceiling
			base.merge({
				"outline": [Vector2(0, 0), Vector2(7.2, 0), Vector2(7.2, 4.8), Vector2(0, 4.8)],
				"floor_rects": [Rect2(0, 0, 7.2, 4.8)], "inside": Vector3(3.6, 0, 3.4), "ceiling_y": 2.9,
				"wall": "kit_med_wall_wainscot", "corner_in": "kit_med_corner_inside_060", "corner_out": "kit_med_corner_outside_060",
				"floor_swaps": [[Rect2(3.6, 1.2, 1.2, 1.2), ""]], "broken": Vector2(4.8, 0),
				"openings": [{"edge": 2, "at": 3.6, "width": 2.4, "module": "kit_inst_doorway_single_240"},
					{"edge": 1, "at": 2.4, "width": 2.4, "module": "kit_inst_window_intact_240"}],
			}, true)
			# a drain and three 0.6 tiles fill the 1.2 m cell left out of the floor
			base.extra = [
				["kit_med_floor_drain_060", Vector3(3.6, 0, 1.2), 0.0],
				["kit_inst_floor_tile_060", Vector3(3.6, 0, 1.8), 0.0],
				["kit_inst_floor_tile_060", Vector3(4.2, 0, 1.2), 0.0],
				["kit_inst_floor_tile_060", Vector3(4.2, 0, 1.8), 0.0],
				["kit_med_trim_crashrail_240", Vector3(0.0605, 0, 3.6), 90.0],
				["kit_inst_doorleaf_airlock_155", Vector3(4.375, 0, 4.8), 100.0],
				["kit_inst_light_panel_060", Vector3(1.8, 2.9, 1.5), 0.0, {"shadows": true}],
				["kit_inst_light_panel_060", Vector3(5.4, 2.9, 1.5), 0.0],
				["kit_inst_light_panel_060", Vector3(1.8, 2.9, 3.3), 0.0],
				["kit_inst_light_panel_060", Vector3(5.4, 2.9, 3.3), 0.0],
				["kit_ind_duct_diffuser_060", Vector3(3.6, 2.9, 2.4), 0.0],
				["kit_inst_switch_009", Vector3(2.55, 1.15, 4.7395), 180.0],
				["kit_inst_socket_009", Vector3(1.4, 1.65, 0.068), 0.0],
			]
			base.props = [
				["medical_cabinet", Vector3(0.7, 0, 0.29), 0.0],
				["medical_cabinet", Vector3(1.65, 0, 0.29), 0.0, {"variant": "dirty"}],
				["industrial_workbench", Vector3(5.2, 0, 0.46), 0.0],
				["microscope", Vector3(5.45, 0.91, 0.45), -15.0],
				["medical_cart", Vector3(2.6, 0, 2.2), 35.0],
				["electrical_panel", Vector3(0.0605, 1.2, 1.7), 90.0],
				["storage_container", Vector3(6.75, 0, 4.3), 8.0],
			]
		"corridor":
			# a T-shaped corridor 2.4 wide: two reflex corners and exposed services
			base.merge({
				"outline": [Vector2(0, 0), Vector2(9.6, 0), Vector2(9.6, 2.4), Vector2(6.0, 2.4), Vector2(6.0, 7.2),
					Vector2(3.6, 7.2), Vector2(3.6, 2.4), Vector2(0, 2.4)],
				"floor_rects": [Rect2(0, 0, 9.6, 2.4), Rect2(3.6, 2.4, 2.4, 4.8)], "inside": Vector3(4.8, 0, 1.2),
				"floor": "kit_inst_floor_vinyl", "ceiling": "kit_ind_ceiling_slab_240",
			}, true)
			base.openings = [{"edge": 0, "at": 4.8, "width": 2.4, "module": "kit_inst_doorway_single_240"}]
			var pipe_y := top - 0.15
			for i in 4:
				base.extra.append(["kit_ind_pipe_straight_240", Vector3(i * 2.4, pipe_y, 0.21), 0.0])
				base.extra.append(["kit_inst_cabletray_240", Vector3(i * 2.4, top - 0.75, 2.19), 0.0, {"solid": false}])
			for x in [0.6, 3.0, 5.4, 7.8]:
				base.extra.append(["kit_ind_pipe_hanger_015", Vector3(x, pipe_y, 0.21), 0.0])
			base.extra.append_array([
				["kit_ind_duct_straight_240", Vector3(4.8, top - 0.52, 2.4), -90.0],
				["kit_ind_duct_straight_240", Vector3(4.8, top - 0.52, 4.8), -90.0],
				["kit_ind_light_batten_120", Vector3(2.0, top - 0.34, 1.2), 0.0, {"shadows": true}],
				["kit_ind_light_batten_120", Vector3(7.6, top - 0.34, 1.2), 0.0],
				["kit_ind_light_batten_120", Vector3(4.2, top - 0.34, 5.4), 90.0],
				["kit_inst_light_emergency_030", Vector3(4.8, 2.6, 7.1395), 180.0],
				["kit_inst_conduit_240", Vector3(3.0, 1.9, 2.3395), 180.0],
				["kit_inst_junctionbox_015", Vector3(3.15, 1.86, 2.3395), 180.0],
				["kit_med_trim_cornerguard_120", Vector3(3.6605, 0, 2.3395), -90.0],
				["kit_med_trim_kickplate_155", Vector3(0.7, 0, 0.0745), 0.0],
				["kit_inst_trim_chairrail_240", Vector3(7.0, 0, 0.0605), 0.0],
			])
			base.props = [
				["metal_shelving", Vector3(8.95, 0, 0.35), 0.0],
				["storage_container", Vector3(7.95, 0, 0.4), 4.0, {"variant": "dirty"}],
				["industrial_wall_lamp", Vector3(0.0605, 2.2, 1.2), 90.0],
			]
		"office":
			# 7.2 x 7.2: a partitioned side room and a window in each state
			base.merge({
				"outline": [Vector2(0, 0), Vector2(7.2, 0), Vector2(7.2, 7.2), Vector2(0, 7.2)],
				"floor_rects": [Rect2(0, 0, 7.2, 7.2)], "inside": Vector3(2.4, 0, 3.6), "ceiling_y": 2.9,
				"floor": "kit_inst_floor_vinyl", "wall": "kit_inst_wall_panelled",
			}, true)
			base.openings = [
				{"edge": 0, "at": 2.4, "width": 2.4, "module": "kit_inst_window_intact_240"},
				{"edge": 0, "at": 4.8, "width": 1.2, "module": "kit_inst_junction_tee_120", "flip": true},
				{"edge": 1, "at": 3.6, "width": 2.4, "module": "kit_inst_window_broken_240"},
				{"edge": 2, "at": 2.4, "width": 1.2, "module": "kit_inst_junction_tee_120", "flip": true},
				{"edge": 2, "at": 4.8, "width": 2.4, "module": "kit_inst_doorway_single_240"},
				{"edge": 3, "at": 1.8, "width": 2.4, "module": "kit_inst_window_cracked_240"},
				{"edge": 3, "at": 4.8, "width": 2.4, "module": "kit_inst_window_boarded_240"},
			]
			base.partitions = [{"from": Vector2(4.8, 0.6), "to": Vector2(4.8, 6.6), "modules": [
				["kit_inst_partition_glazed_240", 2.4], ["kit_inst_doorway_single_240", 2.4], ["kit_inst_wall_plain_120", 1.2]]}]
			base.extra = [
				["kit_inst_light_panel_060", Vector3(2.1, 2.9, 2.1), 0.0, {"shadows": true}],
				["kit_inst_light_panel_060", Vector3(2.1, 2.9, 5.1), 0.0],
				["kit_inst_light_panel_060", Vector3(6.0, 2.9, 3.6), 0.0],
				["kit_inst_doorleaf_glazed_155", Vector3(1.625, 0, 7.2), 75.0],
				["kit_inst_trim_cornice_240", Vector3(1.2, 2.9, 0.0605), 0.0],
				["kit_inst_switch_009", Vector3(3.45, 1.15, 7.1395), 180.0],
			]
			base.props = [
				["office_desk", Vector3(2.4, 0, 1.4), 0.0],
				["office_desk", Vector3(2.2, 0, 4.6), 180.0, {"variant": "dirty"}],
				["filing_cabinet", Vector3(0.4, 0, 3.8), 90.0],
				["filing_cabinet", Vector3(0.4, 0, 3.32), 90.0, {"variant": "dirty"}],
				["metal_shelving", Vector3(6.85, 0, 6.0), -90.0],
				["storage_container", Vector3(5.5, 0, 0.5), 80.0],
				["electrical_panel", Vector3(7.1395, 1.25, 1.2), -90.0],
			]
		"plant":
			# 9.6 x 7.2 concrete hall: double doors, columns, beams, pipes, duct, grating
			base.merge({
				"outline": [Vector2(0, 0), Vector2(9.6, 0), Vector2(9.6, 7.2), Vector2(0, 7.2)],
				"floor_rects": [Rect2(0, 0, 9.6, 7.2)], "inside": Vector3(4.8, 0, 5.4),
				"floor": "kit_inst_floor_concrete", "ceiling": "kit_ind_ceiling_slab_240",
				"floor_swaps": [[Rect2(1.2, 1.2, 7.2, 1.2), "kit_ind_floor_grating_120"]],
				"wall_options": {"swap": {"pbr_drywall_white": "pbr_concrete_light"}, "variant": "aged"},
				"openings": [{"edge": 2, "at": 4.8, "width": 3.6, "module": "kit_inst_doorway_double_360"}],
			}, true)
			for x in [2.4, 7.2]:
				base.extra.append(["kit_ind_column_steel_025", Vector3(x, 0, 3.6), 0.0])
				for i in 3:
					base.extra.append(["kit_ind_beam_steel_240", Vector3(x, top - 0.34, i * 2.4), -90.0])
			for i in 3:
				base.extra.append(["kit_ind_pipe_straight_240", Vector3(0.6 + i * 2.4, 3.1, 0.21), 0.0])
				base.extra.append(["kit_ind_pipe_straight_240", Vector3(0.6 + i * 2.4, 2.8, 0.21), 0.0, {"variant": "rusted"}])
			for x in [1.8, 4.2, 6.6]:
				base.extra.append(["kit_ind_bracket_030", Vector3(x, 2.45, 0.0605), 0.0])
				base.extra.append(["kit_ind_bracket_030", Vector3(x + 0.12, 2.75, 0.0605), 0.0])
			base.extra.append_array([
				["kit_ind_pipe_valve_030", Vector3(7.8, 3.1, 0.21), 0.0],
				["kit_ind_pipe_elbow_030", Vector3(8.1, 3.1, 0.21), 0.0],
				["kit_ind_pipe_tee_030", Vector3(7.8, 2.8, 0.21), 0.0],
				["kit_ind_pipe_sleeve_000", Vector3(0.06, 3.1, 0.21), 0.0],
				["kit_ind_duct_straight_240", Vector3(1.2, top - 0.75, 5.6), 0.0],
				["kit_ind_duct_straight_240", Vector3(3.6, top - 0.75, 5.6), 0.0],
				["kit_ind_duct_elbow_060", Vector3(6.0, top - 0.75, 5.6), 0.0],
				["kit_ind_duct_grille_060", Vector3(9.5395, 2.4, 5.4), -90.0],
				["kit_ind_light_batten_120", Vector3(4.8, top - 0.34, 2.4), 0.0, {"shadows": true}],
				["kit_ind_light_batten_120", Vector3(4.8, top - 0.34, 4.8), 0.0],
				["kit_ind_light_caged_025", Vector3(0.0605, 2.2, 3.0), 90.0],
				["kit_ind_light_caged_025", Vector3(9.5395, 2.2, 3.0), -90.0],
				["kit_ind_bracket_030", Vector3(9.5395, 1.8, 1.4), -90.0],
			])
			base.props = [
				["industrial_workbench", Vector3(2.0, 0, 6.68), 180.0, {"variant": "dirty"}],
				["metal_shelving", Vector3(0.35, 0, 1.3), 90.0],
				["metal_shelving", Vector3(0.35, 0, 4.6), 90.0],
				["electrical_panel", Vector3(9.5395, 1.2, 4.2), -90.0],
				["electrical_panel", Vector3(9.5395, 1.2, 3.75), -90.0],
				["storage_container", Vector3(8.8, 0, 0.8), 25.0],
				["storage_container", Vector3(8.7, 0, 1.55), -10.0, {}],
			]
	return base
