class_name BuildValidator
extends RefCounted
## Decides whether a piece of furniture may stand where it is aimed. Pure: it reads the
## BuildState, the definitions and, optionally, a callback that asks the physics world about
## architecture. It uses footprints and support metadata, never the visual mesh.
##
## Overlap is tolerated per category pair (see tolerance()) instead of by one rule, so a rug
## can lie under a bed and a poster can touch a shelf while two cabinets cannot share floor.

const FLOOR_EPS := 0.01
const DOOR_EPS := 0.01

## How far two footprints of these categories may overlap, in metres. -1 means they never conflict.
static func tolerance(a: String, b: String) -> float:
	if a == "floor_covering" or b == "floor_covering":
		return 0.3 if a == b else -1.0
	if a == "surface_mounted" or b == "surface_mounted":
		return 0.005 if a == b else 0.03
	if a == "functional" and b == "functional":
		return 0.02
	if a == "decorative" and b == "decorative":
		return 0.08
	return 0.05

## How far an object may sink into walls and floors before it counts as inside the architecture.
static func arch_tolerance(category: String) -> float:
	return {"functional": 0.02, "decorative": 0.05, "surface_mounted": 0.03, "floor_covering": 0.01}.get(category, 0.02)

## The object's pose and extents as one dictionary, used for every geometric test.
static func pose(def: Dictionary, pos: Vector3, yaw: float) -> Dictionary:
	var p := BuildDefs.placement(def)
	var fp := BuildDefs.footprint(def)
	var h := float(p.height)
	var y0 := pos.y
	var y1 := pos.y + h
	if p.surface == "ceiling":
		y0 = pos.y - h
		y1 = pos.y
	return {"obb": BuildGeo.object_obb(pos, yaw, fp, BuildDefs.centre_offset(def)), "y0": y0, "y1": y1, "cat": String(p.category), "pos": pos, "yaw": yaw}

## Support surface of an instance in world space: {"obb", "top"} for each of its supports of `type`.
static func support_of(def: Dictionary, pos: Vector3, yaw: float, type: String) -> Array:
	var out: Array = []
	for s in BuildDefs.placement(def).supports:
		if s.type != type:
			continue
		var c := Vector2(float(s.center[0]), float(s.center[1])) if s.has("center") else Vector2.ZERO
		var sz := Vector2(float(s.size[0]), float(s.size[1]))
		out.append({"obb": BuildGeo.object_obb(pos, yaw, sz, c), "top": pos.y + float(s.top)})
	return out

## Evaluates one placement. `req`: {def: id, room, pos: Vector3, yaw, parent: id, ignore: [ids], extra: [{id, def, pos, yaw, parent}]}.
## `ctx`: {state: BuildState, arch_check: Callable(obb, y0, y1, shrink) -> String}.
## Returns {"ok", "reasons": [text], "codes": [code]}.
static func evaluate(req: Dictionary, ctx: Dictionary) -> Dictionary:
	var out := {"ok": true, "reasons": [], "codes": []}
	var state: BuildState = ctx.state
	var def := BuildDefs.buildable(String(req.def))
	if def.is_empty():
		return _fail(out, "no_definition", "That furniture is not defined.")
	var room := BuildDefs.room(String(req.room))
	if room.is_empty():
		return _fail(out, "no_room", "That is not a room you can build in.")
	if not state.room_unlocked(room.id):
		return _fail(out, "room_locked", "%s is not unlocked." % room.name)
	var p := BuildDefs.placement(def)
	var pos: Vector3 = req.pos
	var yaw: float = req.yaw
	var me := pose(def, pos, yaw)
	var ignore: Array = req.get("ignore", [])
	var parent_id := String(req.get("parent", ""))
	var self_id := String(req.get("id", ""))

	# Surface rules
	match String(p.surface):
		"floor":
			if absf(pos.y - float(room.floor_y)) > FLOOR_EPS:
				_fail(out, "not_on_floor", "It has to stand on the floor.")
			if parent_id != "":
				_fail(out, "bad_parent", "Floor furniture cannot sit on other furniture.")
		"ceiling":
			if absf(pos.y - float(room.ceiling_y)) > FLOOR_EPS:
				_fail(out, "not_on_ceiling", "It has to be fixed to the ceiling.")
		"wall":
			_check_wall(out, def, room, pos, yaw, p)
		"support":
			_check_support(out, def, req, ctx, pos, yaw, me)
	if (p.surface != "support") and parent_id != "":
		_fail(out, "bad_parent", "This cannot be supported by other furniture.")
	if self_id != "" and parent_id != "" and (parent_id == self_id or parent_id in state.subtree(self_id)):
		_fail(out, "cycle", "That would make furniture support itself.")

	# Authorized volume
	var bounds: Rect2 = room.bounds
	var slack := float(room.mount_slack) if p.category == "surface_mounted" or p.surface == "wall" else 0.0
	if not BuildGeo.inside(me.obb, bounds, slack):
		_fail(out, "outside_zone", "That is outside the part of the room you may build in.")
	if me.y1 > float(room.ceiling_y) + 0.005 or me.y0 < float(room.floor_y) - 0.005:
		_fail(out, "outside_zone", "It does not fit between the floor and ceiling.")

	# Protected areas (doorways, openings and reserved walkways)
	var fp := BuildDefs.footprint(def)
	if minf(fp.x, fp.y) >= 0.1 and p.category != "floor_covering":
		for pr in room.protected:
			var w := String(pr.when_room)
			if w != "" and not state.room_unlocked(w):
				continue
			if BuildGeo.penetration(me.obb, BuildGeo.rect_obb(pr.rect)) > DOOR_EPS \
					and BuildGeo.y_overlap(me.y0, me.y1, float(room.floor_y), float(room.floor_y) + BuildDefs.DOOR_HEIGHT):
				_fail(out, "protected_" + String(pr.id), "That would block a doorway or walkway.")
				break

	# Other furniture
	var others := _obstacles(state, ignore, req.get("extra", []), self_id)
	var anc: Array = state.ancestors_of(self_id) if self_id != "" else []
	if parent_id != "":
		anc = [parent_id] + state.ancestors_of(parent_id)
	for o in others:
		if o.id in anc or o.parent == (self_id if self_id != "" else "\u0000"):
			continue
		var odef := BuildDefs.buildable(o.def)
		if odef.is_empty():
			continue
		var op := pose(odef, o.pos, o.yaw)
		if not BuildGeo.y_overlap(me.y0, me.y1, op.y0, op.y1):
			continue
		var tol := tolerance(String(me.cat), String(op.cat))
		if tol < 0.0:
			continue
		if BuildGeo.penetration(me.obb, op.obb) > tol:
			_fail(out, "overlap", "That overlaps %s." % String(odef.name).to_lower())
			break

	# Interaction clearance, both ways
	_check_clearance(out, def, me, others, anc, p)

	# Architecture
	var arch: Callable = ctx.get("arch_check", Callable())
	if arch.is_valid() and "overlap" not in out.codes:
		var why: String = arch.call(me.obb, me.y0 + 0.02, me.y1, arch_tolerance(String(me.cat)))
		if why != "":
			_fail(out, "architecture", "That would clip into %s." % why)
	return out

static func _fail(out: Dictionary, code: String, text: String) -> Dictionary:
	out.ok = false
	if code not in out.codes:
		out.codes.append(code)
		out.reasons.append(text)
	return out

## Real instances (minus ignored) plus hypothetical ones, as {id, def, pos, yaw, parent}.
static func _obstacles(state: BuildState, ignore: Array, extra: Array, self_id: String) -> Array:
	var out: Array = []
	var extra_ids := {}
	for e in extra:
		extra_ids[String(e.id)] = true
	for iid in state.instances:
		if iid in ignore or iid == self_id or extra_ids.has(iid):
			continue
		var inst: Dictionary = state.instances[iid]
		out.append({"id": iid, "def": inst.def, "pos": state.world_pos(inst), "yaw": float(inst.yaw), "parent": inst.parent})
	for e in extra:
		if String(e.id) == self_id:
			continue
		out.append({"id": e.id, "def": e.def, "pos": e.pos, "yaw": e.yaw, "parent": e.get("parent", "")})
	return out

static func _check_wall(out: Dictionary, def: Dictionary, room: Dictionary, pos: Vector3, yaw: float, p: Dictionary) -> void:
	var rel := pos.y - float(room.floor_y)
	var e: Array = p.elevation
	if rel < float(e[0]) - 0.005 or rel > float(e[1]) + 0.005:
		_fail(out, "bad_elevation", "It has to be hung between %.1f and %.1f m up the wall." % [float(e[0]), float(e[1])])
	# The back of the object must lie flat on a wall section, facing into the room.
	var front := BuildGeo.rot(Vector2(0, 1), yaw)
	var fp := BuildDefs.footprint(def)
	var h := float(p.height)
	var along := BuildGeo.rot(Vector2(1, 0), yaw)
	var ok := false
	for sid in room.surfaces:
		var s: Dictionary = BuildDefs.surface(sid)
		if s.category != "wall":
			continue
		for q in s.quads:
			var n: Vector3 = q.n
			if absf(front.x - n.x) > 0.02 or absf(front.y - n.z) > 0.02:
				continue
			var pts: Array = q.p
			var plane_d := (pts[0] as Vector3).x * n.x + (pts[0] as Vector3).z * n.z
			if absf(pos.x * n.x + pos.z * n.z - plane_d) > 0.012:
				continue
			# Within the quad along the wall and up it.
			var lo := Vector3(INF, INF, INF)
			var hi := -lo
			for v in pts:
				lo = lo.min(v)
				hi = hi.max(v)
			var u0 := pos.x - along.x * fp.x * 0.5
			var u1 := pos.x + along.x * fp.x * 0.5
			var w0 := pos.z - along.y * fp.x * 0.5
			var w1 := pos.z + along.y * fp.x * 0.5
			var tol := 0.005
			if minf(u0, u1) >= lo.x - tol and maxf(u0, u1) <= hi.x + tol and minf(w0, w1) >= lo.z - tol and maxf(w0, w1) <= hi.z + tol \
					and pos.y >= lo.y - tol and pos.y + h <= hi.y + tol:
				ok = true
	if not ok:
		_fail(out, "not_on_wall", "It has to hang flat on a solid stretch of wall.")

static func _check_support(out: Dictionary, def: Dictionary, req: Dictionary, ctx: Dictionary, pos: Vector3, yaw: float, me: Dictionary) -> void:
	var state: BuildState = ctx.state
	var pid := String(req.get("parent", ""))
	if pid == "":
		_fail(out, "no_support", "It has to sit on a table, bench or shelf.")
		return
	var parent_def: Dictionary
	var parent_pos: Vector3
	var parent_yaw: float
	var hypo := _find_extra(req.get("extra", []), pid)
	if not hypo.is_empty():
		parent_def = BuildDefs.buildable(String(hypo.def))
		parent_pos = hypo.pos
		parent_yaw = hypo.yaw
		if not hypo.get("completed", true):
			_fail(out, "parent_unbuilt", "The furniture under it is not finished.")
			return
	else:
		if not state.instances.has(pid):
			_fail(out, "no_support", "The furniture under it is gone.")
			return
		var pi: Dictionary = state.instances[pid]
		if pi.phase != "completed":
			_fail(out, "parent_unbuilt", "The furniture under it is not finished.")
			return
		parent_def = BuildDefs.buildable(pi.def)
		parent_pos = state.world_pos(pi)
		parent_yaw = float(pi.yaw)
	var mounts: Array = BuildDefs.placement(def).mounts
	var found := false
	for type in mounts:
		for s in support_of(parent_def, parent_pos, parent_yaw, String(type)):
			if absf(pos.y - float(s.top)) > FLOOR_EPS:
				continue
			var inside := true
			for c in BuildGeo.corners(me.obb):
				var local := BuildGeo.rot(c - s.obb.c, -float(s.obb.a))
				if absf(local.x) > s.obb.s.x * 0.5 + 0.01 or absf(local.y) > s.obb.s.y * 0.5 + 0.01:
					inside = false
			if inside:
				found = true
	if not found:
		_fail(out, "off_support", "It has to rest wholly on a surface that can carry it.")

static func _find_extra(extra: Array, id: String) -> Dictionary:
	for e in extra:
		if String(e.id) == id:
			return e
	return {}

static func _check_clearance(out: Dictionary, def: Dictionary, me: Dictionary, others: Array, anc: Array, p: Dictionary) -> void:
	var mine := _clearance_obb(def, me)
	for o in others:
		if o.id in anc:
			continue
		var odef := BuildDefs.buildable(o.def)
		if odef.is_empty() or BuildDefs.placement(odef).category != "functional" or BuildDefs.placement(odef).surface != "floor":
			continue
		var op := pose(odef, o.pos, o.yaw)
		if p.category == "functional" and p.surface == "floor" and not mine.is_empty():
			if BuildGeo.y_overlap(me.y0, me.y1, op.y0, op.y1) and BuildGeo.penetration(mine, op.obb) > 0.02:
				_fail(out, "clearance", "That blocks the front of %s." % String(def.name).to_lower())
				return
		var theirs := _clearance_obb(odef, op)
		if not theirs.is_empty() and p.category == "functional" and BuildGeo.y_overlap(me.y0, me.y1, op.y0, op.y1) \
				and BuildGeo.penetration(me.obb, theirs) > 0.02:
			_fail(out, "clearance", "That would block the front of %s." % String(odef.name).to_lower())
			return

## The strip in front of a piece that must stay open, or {} when it has none.
static func _clearance_obb(def: Dictionary, me: Dictionary) -> Dictionary:
	var p := BuildDefs.placement(def)
	var depth := float((p.clearance as Dictionary).get("depth", 0.0))
	if depth <= 0.0 or p.category != "functional":
		return {}
	var fp := BuildDefs.footprint(def)
	var off := BuildDefs.centre_offset(def)
	var front_z := off.y + fp.y * 0.5
	var pos: Vector3 = me.pos
	var yaw: float = me.yaw
	return BuildGeo.object_obb(pos, yaw, Vector2(fp.x, depth), Vector2(off.x, front_z + depth * 0.5))
