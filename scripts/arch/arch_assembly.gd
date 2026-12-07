@tool
class_name ArchAssembly
extends RefCounted
## Placed components and the connections between them: the logical building. It owns no
## nodes. Parts are placed by transform or snapped socket to socket; validate() reports
## incompatible connections, gaps, off-grid rotations, parameter errors and intersecting
## collision. ArchBuilder turns a validated assembly into nodes.
##
## Beyond placing: remove and replace parts (connections are kept where they still hold),
## instantiate multi-part prefabs from the catalog, find the snaps available to a part near
## a point (the editor's snap tool), and serialise to and from a plain dictionary.

class Placement extends RefCounted:
	var id := 0
	var part: ArchPart
	var xform := Transform3D.IDENTITY
	var label := ""
	var _world: Array = []
	var _bounds := AABB()

	func yaw_deg() -> float:
		return rad_to_deg(xform.basis.get_euler().y)

	func world_prisms() -> Array:
		if _world.is_empty() and not part.prisms.is_empty():
			var lo := Vector3(INF, INF, INF)
			var hi := Vector3(-INF, -INF, -INF)
			for p: ArchPrism in part.prisms:
				var w := p.placed(xform)
				_world.append(w)
				var b := w.bounds()
				lo = lo.min(b.position)
				hi = hi.max(b.end)
			_bounds = AABB(lo, hi - lo)
		return _world

	func world_bounds() -> AABB:
		world_prisms()
		return _bounds

	## Forget cached world geometry after the transform or the part changed.
	func invalidate() -> void:
		_world = []
		_bounds = AABB()

var seed := 0
var placements: Array = []
## [id_a, socket_a, id_b, socket_b]
var connections: Array = []
## Sockets that are meant to stay open (a wall end at a dead end), "id:socket".
var open_ok := {}

func get_placement(pid: int) -> Placement:
	return placements[pid]

func place(part: ArchPart, xf := Transform3D.IDENTITY, label := "") -> int:
	var pl := Placement.new()
	pl.id = placements.size()
	pl.part = part
	pl.xform = xf
	pl.label = label
	if part.seed == 0:
		part.seed = absi(hash([seed, pl.id])) + 1
	placements.append(pl)
	return pl.id

func place_at(part: ArchPart, pos := Vector3.ZERO, yaw_deg := 0.0, label := "") -> int:
	return place(part, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), pos), label)

func world_socket(pid: int, sid: String) -> ArchSocket:
	var pl: Placement = placements[pid]
	return pl.part.socket(sid).placed(pl.xform)

# ---------------------------------------------------------------- snapping

## Where `part` would stand if its socket `sid` met socket `to_sid` of placement `to_pid`, with
## every check of a real snap and nothing placed. Returns {ok, xform, code, msg}.
## `opts`: yaw_deg (for vertical sockets, whose orientation is otherwise free), slide (metres
## along the target's edge or face) and up (metres above the host's base, for sockets that
## mount anywhere on a face).
func solve_snap(part: ArchPart, sid: String, to_pid: int, to_sid: String, opts := {}) -> Dictionary:
	if not part.has_socket(sid):
		return _fail("no_socket", "%s has no socket '%s'" % [part.id(), sid])
	var target: Placement = placements[to_pid]
	if not target.part.has_socket(to_sid):
		return _fail("no_socket", "%s has no socket '%s'" % [target.part.id(), to_sid])
	var mine := part.socket(sid)
	var theirs := world_socket(to_pid, to_sid)
	var c := ArchRules.compatible(theirs, target.part, mine, part)
	if not c.ok:
		return _fail(c.code, c.msg)
	var yaw: float
	if mine.is_vertical() or theirs.is_vertical():
		if absf(mine.normal.y + theirs.normal.y) > 0.01 or not (mine.is_vertical() and theirs.is_vertical()):
			return _fail("normals", "a vertical socket only meets a vertical socket facing it")
		yaw = deg_to_rad(float(opts.get("yaw_deg", 0.0)))
	else:
		yaw = mine.normal.signed_angle_to(-theirs.normal, Vector3.UP)
	var basis := Basis(Vector3.UP, yaw)
	var origin := theirs.position - basis * mine.position + theirs.tangent() * float(opts.get("slide", 0.0))
	if String(ArchRules.kind_info(mine.kind).get("match", "")) == "face":
		origin.y += float(opts.get("up", 0.0))
	var xf := Transform3D(basis, origin)
	var yaw_deg := rad_to_deg(basis.get_euler().y)
	if not part.yaw_allowed(yaw_deg):
		return _fail("rotation", "%s may only sit at multiples of %.0f degrees, this joint needs %.1f" % [part.id(), part.def.snap_deg, yaw_deg])
	var g := ArchRules.coincident(theirs, mine.placed(xf))
	if not g.ok:
		return _fail(g.code, g.msg)
	return {"ok": true, "xform": xf, "code": "", "msg": ""}

## Places `part` so its socket `sid` meets socket `to_sid` of placement `to_pid`. Returns
## {ok, id, code, msg}; on failure nothing is placed.
func snap(part: ArchPart, sid: String, to_pid: int, to_sid: String, opts := {}) -> Dictionary:
	var r := solve_snap(part, sid, to_pid, to_sid, opts)
	if not r.ok:
		return _fail(r.code, r.msg)
	var pid := place(part, r.xform)
	connections.append([to_pid, to_sid, pid, sid])
	return {"ok": true, "id": pid, "code": "", "msg": ""}

## Every snap that would work for `part` within `radius` of `point`, nearest first:
## [{sid, to_pid, to_sid, xform, dist}]. Sockets already connected are skipped.
func find_snaps(part: ArchPart, point: Vector3, radius := 1.5, limit := 8) -> Array:
	var out: Array = []
	for tp: Placement in placements:
		var tb := tp.world_bounds().grow(radius) if not tp.part.prisms.is_empty() else AABB(tp.xform.origin, Vector3.ZERO).grow(radius + 2.0)
		if not tb.has_point(point):
			continue
		for to_sid: String in tp.part.sockets:
			if socket_connected(tp.id, to_sid) and ArchRules.layer_of(tp.part.socket(to_sid).kind) == "structural":
				continue
			var ws := world_socket(tp.id, to_sid)
			var d := ws.position.distance_to(point)
			if d > radius:
				continue
			for sid: String in part.sockets:
				var r := solve_snap(part, sid, tp.id, to_sid)
				if r.ok:
					out.append({"sid": sid, "to_pid": tp.id, "to_sid": to_sid, "xform": r.xform, "dist": d})
	out.sort_custom(func(a, b): return a.dist < b.dist)
	return out.slice(0, limit)

## Records a connection between two placed sockets after checking it holds.
func connect_existing(pa: int, sa: String, pb: int, sb: String) -> Dictionary:
	var a: Placement = placements[pa]
	var b: Placement = placements[pb]
	if not a.part.has_socket(sa) or not b.part.has_socket(sb):
		return _fail("no_socket", "missing socket %s:%s or %s:%s" % [a.part.id(), sa, b.part.id(), sb])
	var wa := world_socket(pa, sa)
	var wb := world_socket(pb, sb)
	var r := ArchRules.compatible(wa, a.part, wb, b.part)
	if r.ok:
		r = ArchRules.coincident(wa, wb)
	if r.ok:
		connections.append([pa, sa, pb, sb])
	return {"ok": r.ok, "id": -1, "code": r.code, "msg": r.msg}

func socket_connected(pid: int, sid: String) -> bool:
	for c in connections:
		if (c[0] == pid and c[1] == sid) or (c[2] == pid and c[3] == sid):
			return true
	return false

# ---------------------------------------------------------------- editing

## Removes a placement. Later ids shift down by one; connections to it are dropped.
func remove(pid: int) -> void:
	placements.remove_at(pid)
	for i in placements.size():
		placements[i].id = i
	var kept: Array = []
	for c in connections:
		if c[0] == pid or c[2] == pid:
			continue
		kept.append([c[0] - (1 if c[0] > pid else 0), c[1], c[2] - (1 if c[2] > pid else 0), c[3]])
	connections = kept
	var open := {}
	for k: String in open_ok:
		var parts := k.split(":")
		var id := int(parts[0])
		if id == pid:
			continue
		open["%d:%s" % [id - (1 if id > pid else 0), parts[1]]] = true
	open_ok = open

## Swaps the part of a placement for another (a different component or other parameters) in
## place. Connections whose sockets still exist and still hold are kept; the others are
## dropped and returned so the caller can report them.
func replace(pid: int, part: ArchPart) -> Array:
	var pl: Placement = placements[pid]
	part.seed = part.seed if part.seed != 0 else pl.part.seed
	pl.part = part
	pl.invalidate()
	return _prune_connections(pid)

## Moves a placement; connections that no longer hold are dropped and returned.
func move(pid: int, xf: Transform3D) -> Array:
	var pl: Placement = placements[pid]
	pl.xform = xf
	pl.invalidate()
	return _prune_connections(pid)

func _prune_connections(pid: int) -> Array:
	var kept: Array = []
	var dropped: Array = []
	for c in connections:
		if c[0] != pid and c[2] != pid:
			kept.append(c)
			continue
		var a: Placement = placements[c[0]]
		var b: Placement = placements[c[2]]
		if not a.part.has_socket(c[1]) or not b.part.has_socket(c[3]):
			dropped.append(c)
			continue
		var wa := world_socket(c[0], c[1])
		var wb := world_socket(c[2], c[3])
		var r := ArchRules.compatible(wa, a.part, wb, b.part)
		if r.ok:
			r = ArchRules.coincident(wa, wb)
		(kept if r.ok else dropped).append(c)
	connections = kept
	return dropped

# ---------------------------------------------------------------- prefabs

## Places every part of a catalog assembly (ArchCatalog.assembly_def) with `xf` as its
## origin. `overrides` replaces the assembly's own parameters. Returns {ok, ids: {key: pid},
## errors}. Parts are either placed relative to the origin (`at`) or snapped to an earlier
## part (`snap`); `connect` lists extra connections that close a ring.
func add_prefab(prefab_id: String, xf := Transform3D.IDENTITY, overrides := {}) -> Dictionary:
	var def := ArchCatalog.assembly_def(prefab_id)
	var res := {"ok": false, "ids": {}, "errors": PackedStringArray()}
	if def.is_empty():
		res.errors.append("unknown assembly '%s'" % prefab_id)
		return res
	var env: Dictionary = def.get("params", {}).duplicate()
	env.merge(overrides, true)
	for p: Dictionary in def.parts:
		var params := {}
		for k: String in p.get("params", {}):
			params[k] = _prefab_value(p.params[k], env)
		var part := ArchCatalog.make_part(p.comp, params)
		var pid := -1
		if p.has("at"):
			var pos: Array = p.at.get("pos", [0, 0, 0])
			var local := Vector3(_prefab_value(pos[0], env), _prefab_value(pos[1], env), _prefab_value(pos[2], env))
			pid = place(part, xf * Transform3D(Basis(Vector3.UP, deg_to_rad(float(p.at.get("yaw", 0.0)))), local), prefab_id + ":" + p.key)
		else:
			var s: Dictionary = p.snap
			if not res.ids.has(s.to):
				res.errors.append("%s snaps to %s, which is not placed yet" % [p.key, s.to])
				continue
			var r := snap(part, s.socket, res.ids[s.to], s.to_socket, s.get("opts", {}))
			if not r.ok:
				res.errors.append("%s: %s" % [p.key, r.msg])
				continue
			pid = r.id
			placements[pid].label = prefab_id + ":" + p.key
		res.ids[p.key] = pid
	for c: Array in def.get("connect", []):
		if res.ids.has(c[0]) and res.ids.has(c[2]):
			var r := connect_existing(res.ids[c[0]], c[1], res.ids[c[2]], c[3])
			if not r.ok:
				res.errors.append("closing %s: %s" % [c, r.msg])
	res.ok = res.errors.is_empty()
	return res

static func _prefab_value(v, env: Dictionary) -> Variant:
	if v is String and (v as String).begins_with("="):
		var names := PackedStringArray(env.keys())
		var ex := Expression.new()
		if ex.parse((v as String).substr(1), names) != OK:
			return 0.0
		var vals: Array = []
		for k in names:
			vals.append(env[k])
		return ex.execute(vals)
	if v is String and (v as String).begins_with("$"):
		return env.get((v as String).substr(1), 0.0)
	return v

# ---------------------------------------------------------------- validation

## Every defect of the assembly as {code, severity, layer, msg, a, b}. Severity "error" fails
## a build; "warning" is worth a look; open wall ends are "info" unless marked open_ok. The
## layer is the connection layer involved (structural, architectural, decorative), or "".
func validate(check_intersections := true) -> Array:
	var out: Array = []
	for pl: Placement in placements:
		for e in pl.part.errors:
			out.append(_issue("part", "error", e, pl.id))
		if not pl.part.yaw_allowed(pl.yaw_deg()):
			out.append(_issue("rotation", "error", "%s #%d at %.1f degrees is off its %.0f degree snap" % [pl.part.id(), pl.id, pl.yaw_deg(), pl.part.def.snap_deg], pl.id))
	for c in connections:
		var a: Placement = placements[c[0]]
		var b: Placement = placements[c[2]]
		var wa := world_socket(c[0], c[1])
		var wb := world_socket(c[2], c[3])
		var r := ArchRules.compatible(wa, a.part, wb, b.part)
		if r.ok:
			r = ArchRules.coincident(wa, wb)
		if not r.ok:
			var iss := _issue("connection_" + r.code, "error", "%s #%d:%s to %s #%d:%s: %s" % [a.part.id(), a.id, c[1], b.part.id(), b.id, c[3], r.msg], c[0], c[2])
			iss["layer"] = ArchRules.layer_of(wa.kind)
			out.append(iss)
	if check_intersections:
		out.append_array(intersections())
	for pl: Placement in placements:
		for sid: String in pl.part.sockets:
			if pl.part.socket(sid).kind == "wall_end" and not socket_connected(pl.id, sid) and not open_ok.has("%d:%s" % [pl.id, sid]):
				out.append(_issue("open_end", "info", "%s #%d socket %s is open" % [pl.part.id(), pl.id, sid], pl.id))
	return out

func errors_only(issues: Array) -> Array:
	return issues.filter(func(i): return i.severity == "error")

## Connections per layer, and how many sockets of each layer stand unconnected.
func layer_stats() -> Dictionary:
	var out := {}
	for l: String in ArchRules.LAYERS:
		out[l] = {"connections": 0, "open_sockets": 0}
	for c in connections:
		out[ArchRules.layer_of(placements[c[0]].part.socket(c[1]).kind)].connections += 1
	for pl: Placement in placements:
		for sid: String in pl.part.sockets:
			if not socket_connected(pl.id, sid):
				out[ArchRules.layer_of(pl.part.socket(sid).kind)].open_sockets += 1
	return out

const CELL := 4.0

## Pairs of placements whose collision volumes interpenetrate beyond the tolerance. A grid of
## CELL-metre cells keeps the broad phase linear in the number of parts.
func intersections() -> Array:
	var out: Array = []
	var grid := {}
	for i in placements.size():
		var a: Placement = placements[i]
		if a.world_prisms().is_empty():
			continue
		var b := a.world_bounds().grow(0.01)
		for cx in range(floori(b.position.x / CELL), floori(b.end.x / CELL) + 1):
			for cz in range(floori(b.position.z / CELL), floori(b.end.z / CELL) + 1):
				var key := Vector2i(cx, cz)
				if not grid.has(key):
					grid[key] = []
				grid[key].append(i)
	var tested := {}
	for key: Vector2i in grid:
		var cell: Array = grid[key]
		for ii in cell.size():
			for jj in range(ii + 1, cell.size()):
				var i: int = mini(cell[ii], cell[jj])
				var j: int = maxi(cell[ii], cell[jj])
				var pair := i * 1000003 + j
				if tested.has(pair):
					continue
				tested[pair] = true
				var a: Placement = placements[i]
				var b: Placement = placements[j]
				if not a.world_bounds().grow(0.01).intersects(b.world_bounds()):
					continue
				var depth := 0.0
				for x: ArchPrism in a.world_prisms():
					for y: ArchPrism in b.world_prisms():
						depth = maxf(depth, x.penetration(y))
				if depth > ArchRules.INTERSECTION_TOL:
					out.append(_issue("intersection", "error", "%s #%d and %s #%d overlap by %.3f m" % [a.part.id(), a.id, b.part.id(), b.id, depth], i, j))
	out.sort_custom(func(p, q): return p.a < q.a or (p.a == q.a and p.b < q.b))
	return out

## Everything placed, in world space.
func bounds() -> AABB:
	var out := AABB()
	var first := true
	for pl: Placement in placements:
		var b := pl.xform * AABB(Vector3.ZERO, Vector3.ZERO)
		for p: ArchPrism in pl.part.prisms:
			b = b.merge(p.placed(pl.xform).bounds())
		out = b if first else out.merge(b)
		first = false
	return out

func count_by_creation() -> Dictionary:
	var out := {"handcrafted": 0, "procedural": 0, "hybrid": 0}
	for pl: Placement in placements:
		out[pl.part.def.creation] += 1
	return out

# ---------------------------------------------------------------- saving

const FORMAT := 1

## The assembly as plain data: component ids, parameters, transforms (a position and a yaw,
## the only rotation the system uses), seeds and connections. Round-trips through JSON.
func to_dict() -> Dictionary:
	var pls: Array = []
	for pl: Placement in placements:
		var p := pl.part
		var overrides := {}
		for k: String in p.params:
			if not p.def.params.has(k) or p.params[k] != p.def.params[k]:
				overrides[k] = p.params[k]
		pls.append({"comp": p.def.id, "params": overrides, "pos": [pl.xform.origin.x, pl.xform.origin.y, pl.xform.origin.z],
			"yaw": pl.yaw_deg(), "seed": p.seed, "label": pl.label})
	return {"format": FORMAT, "seed": seed, "placements": pls, "connections": connections.duplicate(true), "open_ok": open_ok.keys()}

static func from_dict(d: Dictionary) -> ArchAssembly:
	var asm := ArchAssembly.new()
	asm.seed = int(d.get("seed", 0))
	for q: Dictionary in d.get("placements", []):
		var part := ArchCatalog.make_part(q.comp, _restore(q.get("params", {})), int(q.get("seed", 0)))
		var pos: Array = q.pos
		asm.place(part, Transform3D(Basis(Vector3.UP, deg_to_rad(float(q.get("yaw", 0.0)))), Vector3(pos[0], pos[1], pos[2])), String(q.get("label", "")))
	for c in d.get("connections", []):
		asm.connections.append([int(c[0]), String(c[1]), int(c[2]), String(c[3])])
	for k in d.get("open_ok", []):
		asm.open_ok[String(k)] = true
	return asm

## JSON turns integers into floats; parameters that were whole numbers come back as ints
## only when the definition says so.
static func _restore(params: Dictionary) -> Dictionary:
	return params.duplicate(true)

func to_json() -> String:
	return JSON.stringify(to_dict(), "\t")

static func from_json(text: String) -> ArchAssembly:
	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary:
		return null
	return from_dict(parsed)

static func _fail(code: String, msg: String) -> Dictionary:
	return {"ok": false, "id": -1, "code": code, "msg": msg}

static func _issue(code: String, severity: String, msg: String, a := -1, b := -1) -> Dictionary:
	return {"code": code, "severity": severity, "layer": "", "msg": msg, "a": a, "b": b}
