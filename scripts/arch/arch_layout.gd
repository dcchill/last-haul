@tool
class_name ArchLayout
extends RefCounted
## Builds the wall skeleton of a plan through the assembly engine. A plan is a graph:
## nodes are points on the wall centrelines (x, z), edges are wall runs between them, each
## filled with a list of components. A node with one wall needs nothing, two collinear
## walls meet directly, two walls at an angle get a corner wall of exactly that angle, three
## walls with two in line and one square to them get a wall tee, other junctions get a post.
## Every piece is snapped to its neighbour through sockets, so a plan that does not close,
## or whose fixed pieces do not fit an edge, shows up as a failed connection rather than a
## silent gap.
##
## Fill items of an edge: "wall"; {"wall": metres | "auto", "openings": [...], "comp": id,
## "params": {...}}; {"part": component id, "params": {...}}; {"taper": metres, "h0", "h1"};
## {"transition": metres, "to": thickness}. "auto" walls share what is left of the edge.
## A node's `thickness` (option, default the layout's) is the wall thickness at that node;
## a transition item changes it along an edge.
##
## Several layouts may build into one shared assembly (set `asm` before build): a building
## of several storeys is one layout per storey at its own `base_y`.

var asm := ArchAssembly.new()
var nodes := {}
var edges: Array = []
var errors := PackedStringArray()
var thickness := 0.15
var height := 3.34
var arm := 0.6
var post_size := 0.3
## Elevation of this plan's floor line: every piece stands on y = base_y.
var base_y := 0.0
## Prefix for placement labels, so the pieces of several layouts can be told apart.
var label := ""

func add_node(name: String, x: float, z: float, opts := {}) -> void:
	nodes[name] = {"name": name, "pos": Vector2(x, z), "opts": opts, "pid": -1, "kind": "", "socks": {}, "through": {}}

## `opts`: height (of this run), params (extra parameters for every generated wall in it).
func add_edge(a: String, b: String, fill := ["wall"], opts := {}) -> void:
	edges.append({"a": a, "b": b, "fill": fill, "opts": opts, "done": false})

func build(seed := -1) -> Dictionary:
	if seed >= 0:
		asm.seed = seed
	var incident := {}
	for n in nodes:
		incident[n] = []
	for i in edges.size():
		for end in ["a", "b"]:
			if not nodes.has(edges[i][end]):
				errors.append("edge %d names unknown node %s" % [i, edges[i][end]])
				return {"ok": false, "errors": errors}
			incident[edges[i][end]].append(i)
	for n in nodes:
		_classify(nodes[n], incident[n])
	var root := ""
	for n in nodes:
		if nodes[n].kind != "none" and not incident[n].is_empty():
			root = n
			break
	if root == "":
		for n in nodes:
			if not incident[n].is_empty():
				root = n
				break
	if root == "":
		errors.append("plan has no walls")
		return {"ok": false, "errors": errors}
	_place_piece(nodes[root], incident[root], null)
	_walk(root, incident)
	for i in edges.size():
		if not edges[i].done:
			errors.append("edge %s-%s was not reached from the first node: the plan is not connected" % [edges[i].a, edges[i].b])
	return {"ok": errors.is_empty(), "errors": errors}

func _dir(edge_index: int, from: String) -> Vector2:
	var e: Dictionary = edges[edge_index]
	var other: String = e.b if e.a == from else e.a
	return (nodes[other].pos - nodes[from].pos).normalized()

func _edge_height(e: Dictionary) -> float:
	return float(e.opts.get("height", height))

func _world(p: Vector2) -> Vector3:
	return Vector3(p.x, base_y, p.y)

func _classify(n: Dictionary, inc: Array) -> void:
	var piece: String = n.opts.get("piece", "auto")
	n["thickness"] = float(n.opts.get("thickness", thickness))
	if piece == "auto":
		if inc.size() <= 1:
			piece = "none"
		elif inc.size() == 2:
			piece = "none" if _dir(inc[0], n.name).dot(_dir(inc[1], n.name)) < -0.999 else "corner"
		elif inc.size() == 3 and _tee_arrangement(n, inc).size() > 0:
			piece = "tee"
		else:
			piece = "post"
	n.kind = piece
	var h := 0.0
	for i in inc:
		h = maxf(h, _edge_height(edges[i]))
	n.height = float(n.opts.get("height", h if h > 0.0 else height))

## For three walls, two in line and the third square to them: {through_b, through_a, branch}
## as edge indices, with `through_b` the one the tee's local +x arm must point along. Empty
## when the junction is not a tee.
func _tee_arrangement(n: Dictionary, inc: Array) -> Dictionary:
	for k in 3:
		var e3: int = inc[k]
		var e1: int = inc[(k + 1) % 3]
		var e2: int = inc[(k + 2) % 3]
		var d1 := _dir(e1, n.name)
		var d2 := _dir(e2, n.name)
		var d3 := _dir(e3, n.name)
		if d1.dot(d2) < -0.999 and absf(d3.dot(d1)) < 0.001:
			# Local +z maps to the vector (-bz, bx) of the +x arm's direction b.
			if (Vector2(-d1.y, d1.x) - d3).length() < 0.001:
				return {"b": e1, "a": e2, "branch": e3}
			return {"b": e2, "a": e1, "branch": e3}
	return {}

## How far from the node a wall on edge `ei` starts.
func _reserve(n: Dictionary, ei: int) -> float:
	match n.kind:
		"corner", "kit_corner":
			return arm
		"post":
			return post_size * 0.5
		"column":
			return 0.25
		"tee":
			var tee := _tee_arrangement(n, _incident_of(n.name))
			return n.thickness * 0.5 + arm if tee.branch == ei else arm
	return 0.0

func _incident_of(name: String) -> Array:
	var out: Array = []
	for i in edges.size():
		if edges[i].a == name or edges[i].b == name:
			out.append(i)
	return out

func _angle_between(n: Dictionary, inc: Array) -> float:
	return rad_to_deg(acos(clampf(_dir(inc[0], n.name).dot(_dir(inc[1], n.name)), -1.0, 1.0)))

## Places a node's own piece (corner, post, tee, column) so that its socket for `via_edge`
## meets `anchor` ([pid, socket]) or, with no anchor, stands at the node.
func _place_piece(n: Dictionary, inc: Array, anchor, via_edge := -1) -> void:
	var pos := _world(n.pos)
	match n.kind:
		"none":
			return
		"post", "column":
			var part := ArchCatalog.make_part("junction_post", {"size": post_size, "height": n.height, "thickness": n.thickness}) if n.kind == "post" else ArchCatalog.make_part("column_concrete_kit")
			if anchor != null:
				var d := _dir(via_edge, n.name)
				var sid := _post_socket(d)
				var r := asm.snap(part, sid, anchor[0], anchor[1])
				if not r.ok:
					errors.append("%s at %s: %s" % [n.kind, n.name, r.msg])
					return
				n.pid = r.id
			else:
				n.pid = asm.place_at(part, pos, 0.0, label + n.name)
			for i in inc:
				n.socks[i] = _socket_facing(n.pid, _dir(i, n.name))
				if not _axis_aligned(_dir(i, n.name)):
					errors.append("%s: a post only takes walls along its faces, edge %s-%s is not axis aligned" % [n.name, edges[i].a, edges[i].b])
		"tee":
			var tee := _tee_arrangement(n, inc)
			var part := ArchCatalog.make_part("wall_tee_concrete", {"arm": arm, "height": n.height, "thickness": n.thickness})
			var arms := {tee.a: "a", tee.b: "b", tee.branch: "c"}
			if anchor != null:
				var r := asm.snap(part, arms[via_edge], anchor[0], anchor[1])
				if not r.ok:
					errors.append("tee at %s: %s" % [n.name, r.msg])
					return
				n.pid = r.id
			else:
				var b := _dir(tee.b, n.name)
				n.pid = asm.place(part, Transform3D(Basis(Vector3.UP, atan2(-b.y, b.x)), pos), label + n.name)
			for i in inc:
				n.socks[i] = arms[i]
		"corner", "kit_corner":
			if inc.size() != 2:
				errors.append("%s: a corner needs exactly two walls" % n.name)
				return
			var ang := _angle_between(n, inc)
			var part := ArchCatalog.make_part("wall_corner_concrete", {"angle": ang, "arm": arm, "height": n.height, "thickness": n.thickness}) if n.kind == "corner" else ArchCatalog.make_part("wall_corner_kit")
			var d1 := _dir(inc[0], n.name)
			var d2 := _dir(inc[1], n.name)
			var forward := d1.y * d2.x - d1.x * d2.y > 0.0
			# Local arms: a along -x, b turned by the angle; a x b has a positive y.
			var arms := {inc[0]: "a", inc[1]: "b"} if forward else {inc[0]: "b", inc[1]: "a"}
			if anchor != null:
				var r := asm.snap(part, arms[via_edge], anchor[0], anchor[1])
				if not r.ok:
					errors.append("corner at %s: %s" % [n.name, r.msg])
					return
				n.pid = r.id
			else:
				var local_n: Vector3 = part.socket(arms[inc[0]]).normal
				var yaw := local_n.signed_angle_to(Vector3(d1.x, 0, d1.y), Vector3.UP)
				n.pid = asm.place(part, Transform3D(Basis(Vector3.UP, yaw), pos), label + n.name)
			for i in inc:
				n.socks[i] = arms[i]

func _axis_aligned(d: Vector2) -> bool:
	return maxf(absf(d.x), absf(d.y)) > 0.9995

## The post or column socket whose world normal points along `d`.
func _socket_facing(pid: int, d: Vector2) -> String:
	var best := ""
	var score := -2.0
	for sid: String in asm.get_placement(pid).part.sockets:
		var s := asm.world_socket(pid, sid)
		if s.kind != "wall_end":
			continue
		var dot := Vector2(s.normal.x, s.normal.z).dot(d)
		if dot > score:
			score = dot
			best = sid
	return best

func _post_socket(d: Vector2) -> String:
	if absf(d.x) >= absf(d.y):
		return "px" if d.x > 0 else "nx"
	return "pz" if d.y > 0 else "nz"

func _walk(from: String, incident: Dictionary) -> void:
	var n: Dictionary = nodes[from]
	for ei: int in incident[from]:
		if edges[ei].done:
			continue
		edges[ei].done = true
		var e: Dictionary = edges[ei]
		var other: String = e.b if e.a == from else e.a
		var reverse: bool = e.a != from
		var anchor = null
		if n.pid >= 0 and n.socks.has(ei):
			anchor = [n.pid, n.socks[ei]]
		elif n.through.has("anchor"):
			anchor = n.through.anchor
			n.through = {}
		var last := _build_chain(ei, from, other, reverse, anchor)
		if last < 0:
			continue
		var m: Dictionary = nodes[other]
		if m.kind == "none":
			if incident[other].size() == 2:
				m.through = {"anchor": [last, "end"]}
				_walk(other, incident)
			continue
		if m.pid >= 0:
			var r := asm.connect_existing(last, "end", m.pid, m.socks[ei])
			if not r.ok:
				errors.append("closing %s at %s: %s" % [e.a + "-" + e.b, other, r.msg])
		else:
			_place_piece(m, incident[other], [last, "end"], ei)
			if m.pid >= 0:
				_walk(other, incident)

## Builds the run of pieces of one edge starting at `from`; returns the last piece's
## placement id, or -1 on failure.
func _build_chain(ei: int, from: String, to: String, reverse: bool, anchor) -> int:
	var e: Dictionary = edges[ei]
	var a: Dictionary = nodes[from]
	var b: Dictionary = nodes[to]
	var length: float = (b.pos - a.pos).length()
	var avail := length - _reserve(a, ei) - _reserve(b, ei)
	# Thickness along the edge in the plan's own direction (a to b), then the run reversed.
	var fwd: Array = e.fill.duplicate()
	var cur: float = nodes[e.a].thickness
	var thick_of: Array = []
	for f in fwd:
		if f is Dictionary and (f as Dictionary).has("transition"):
			thick_of.append([cur, float(f.to)])
			cur = float(f.to)
		else:
			thick_of.append([cur, cur])
	if absf(cur - nodes[e.b].thickness) > 0.001 and not e.opts.get("allow_thickness_step", false):
		errors.append("edge %s-%s ends at thickness %.2f but node %s is %.2f" % [e.a, e.b, cur, e.b, nodes[e.b].thickness])
	var fill: Array = fwd
	if reverse:
		fill.reverse()
		thick_of.reverse()
		for k in thick_of.size():
			thick_of[k] = [thick_of[k][1], thick_of[k][0]]
	var items: Array = []
	var fixed := 0.0
	var autos := 0
	for k in fill.size():
		var f = fill[k]
		var item: Dictionary = {"wall": "auto"} if f is String else (f as Dictionary).duplicate(true)
		item["t0"] = thick_of[k][0]
		item["t1"] = thick_of[k][1]
		if item.has("part"):
			item["len"] = ArchCatalog.get_def(item.part).size.x
		elif item.has("taper"):
			item["len"] = float(item.taper)
			if reverse:
				var t: float = item.h0
				item.h0 = item.h1
				item.h1 = t
		elif item.has("transition"):
			item["len"] = float(item.transition)
		elif str(item.get("wall", "auto")) == "auto":
			item["len"] = -1.0
			autos += 1
		else:
			item["len"] = float(item.wall)
		if item.len > 0.0:
			fixed += item.len
		items.append(item)
	if autos > 0:
		var share := (avail - fixed) / autos
		if share < 0.3:
			errors.append("edge %s-%s: %.2f m left for %d wall(s) after fixed pieces" % [e.a, e.b, avail - fixed, autos])
			return -1
		for item in items:
			if item.len < 0.0:
				item.len = share
	elif absf(avail - fixed) > 0.02:
		errors.append("edge %s-%s: pieces total %.2f m but %.2f m is available" % [e.a, e.b, fixed, avail])
	var h := _edge_height(e)
	var d: Vector2 = (b.pos - a.pos).normalized()
	var yaw := atan2(-d.y, d.x)
	var prev := -1
	for k in items.size():
		var item: Dictionary = items[k]
		var part := _make_piece(item, h, e, reverse, ei * 100 + k)
		var r: Dictionary
		if prev < 0 and anchor == null:
			var start := part.socket("start").position
			var basis := Basis(Vector3.UP, yaw)
			var origin := _world(a.pos) + basis * Vector3(_reserve(a, ei), 0, 0) - basis * start
			r = {"ok": true, "id": asm.place(part, Transform3D(basis, origin), label + e.a + "-" + e.b)}
		elif prev < 0:
			r = asm.snap(part, "start", anchor[0], anchor[1])
		else:
			r = asm.snap(part, "start", prev, "end")
		if not r.ok:
			errors.append("edge %s-%s piece %s: %s" % [e.a, e.b, part.id(), r.msg])
			return -1
		asm.get_placement(r.id).label = label + e.a + "-" + e.b
		prev = r.id
	return prev

func _make_piece(item: Dictionary, h: float, e: Dictionary, reverse: bool, salt: int) -> ArchPart:
	if item.has("part"):
		return ArchCatalog.make_part(item.part, item.get("params", {}))
	var params: Dictionary = {"length": item.len, "height": h, "thickness": item.t0}
	var comp: String = item.get("comp", "wall_concrete_variable")
	var def := ArchCatalog.get_def(comp)
	if def == null:
		return ArchCatalog.make_part(comp)
	if item.has("transition"):
		comp = item.get("comp", "wall_thickness_transition")
		params["thickness_end"] = item.t1
	params.merge(e.opts.get("params", {}), true)
	if item.has("taper"):
		params["height"] = item.h0
		params["height_end"] = item.h1
		comp = "wall_concrete_taper"
	if item.has("openings"):
		var ops: Array = []
		for o: Dictionary in item.openings:
			var c := o.duplicate()
			if reverse and c.get("x", "c") is float:
				c["x"] = item.len - c.x
			ops.append(c)
		params["openings"] = ops
	params.merge(item.get("params", {}), true)
	if reverse and float(params.get("height_end", 0.0)) > 0.0:
		var t: float = params.height
		params["height"] = params.height_end
		params["height_end"] = t
	if def.params.has("variation_seed") and not params.has("variation_seed"):
		params["variation_seed"] = posmod(hash([asm.seed, label, salt]), 100000)
	if reverse and params.has("top_profile") and not (params.top_profile as Array).is_empty():
		var flipped: Array = []
		for q in params.top_profile:
			flipped.append([item.len - float(q[0]), q[1]])
		flipped.reverse()
		params["top_profile"] = flipped
	return ArchCatalog.make_part(comp, params)
