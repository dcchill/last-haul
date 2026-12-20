class_name BuildMode
extends Node
## First-person build mode for the bunker. While active the player keeps walking and the
## world keeps its collision; weapons are already holstered in the safe bunker. A preview ghost
## follows the aim, snaps to the floor, walls, ceiling or a supporting surface, and is checked
## by BuildValidator on every change. Confirming sends one request to BuildService.
##
## Controls (Game.ACTIONS): U toggle, Tab catalog, E manage the aimed piece, R move it, Delete
## remove it, Y grid snapping, K surface snapping, G show/hide the grid, ] grid spacing, mouse wheel
## rotate (Shift: fine; in finish mode it cycles colours), arrows and PgUp/PgDn nudge (Shift: fine),
## Backspace reset nudges, LMB confirm, RMB cancel, Esc back out. BuildHud shows all of it.

signal toggled(on: bool)
signal catalog_requested
signal message(text: String, kind: String)
signal cue(name: String)

const SPACINGS := [0.0, 0.1, 0.25, 0.5, 1.0]   # 0 = the furniture's own step
const WALL_STEP := 0.1   # vertical snap on walls
const REACH := 7.0
const NUDGE := 0.1
const NUDGE_FINE := 0.02

var player: Player
var world: BuildWorld
var service: BuildService

var active := false
var mode := "idle"   # idle | place | relocate | finish
var def_id := ""
var variant := ""
var use_owned := false
var finish_id := ""
var finish_variant := ""
var reloc_id := ""
var yaw_user := 0.0
var nudge := Vector3.ZERO
var grid_snap := true
var surface_snap := true
var cur: Dictionary = {}
var target: BuildPiece = null
var ui_open := false

var vis: BuildVis
var spacing_idx := 0
var _preview: Node3D
var _nodes: Array = []
var _skin: MeshInstance3D
var _request := ""
var _hidden: Array = []
var _ghost_state := ""
var _bracket_key := ""
var _msg := ""
var _msg_until := 0.0

func setup(p: Player, w: BuildWorld, s: BuildService) -> void:
	player = p
	world = w
	service = s
	set_physics_process(false)
	vis = BuildVis.new()
	world.add_child(vis)
	_preview = Node3D.new()
	_preview.name = "BuildPreview"
	world.add_child(_preview)
	_preview.visible = false

## Whether the grid is drawn. A player setting, separate from whether placement snaps to it.
func grid_visible() -> bool:
	return bool(Game.settings.get("build_grid_visible", true))

func grid_spacing(d: Dictionary) -> float:
	var own := float(BuildDefs.placement(d).grid) if not d.is_empty() else 0.25
	var chosen := float(SPACINGS[spacing_idx])
	return chosen if chosen > 0.0 else (own if own > 0.0 else 0.25)

## Spacing placement actually snaps to: none while snapping is off.
func snap_step(d: Dictionary) -> float:
	return grid_spacing(d) if grid_snap else 0.0

func flash(text: String, seconds := 3.0, kind := "info") -> void:
	_msg = text
	_msg_until = Time.get_ticks_msec() / 1000.0 + seconds
	message.emit(text, kind)

# ------------------------------------------------------------------ entering and leaving

## Build mode works anywhere inside an unlocked personal room.
func enter() -> bool:
	if active:
		return true
	var rid := BuildDefs.room_at(player.global_position)
	if rid == "" or not service.st().room_unlocked(rid):
		flash("Build mode works inside your quarters.", 3.0, "warn")
		return false
	active = true
	mode = "idle"
	service.tick()
	set_physics_process(true)
	cue.emit("enter")
	toggled.emit(true)
	return true

func exit() -> void:
	if not active:
		return
	_stop_tool()
	active = false
	target = null
	set_physics_process(false)
	vis.hide_all()
	_bracket_key = ""
	cue.emit("exit")
	toggled.emit(false)

func toggle() -> void:
	if active:
		exit()
	else:
		enter()

# ------------------------------------------------------------------ choosing what to do

func start_placing(id: String, var_id: String, owned := false) -> void:
	_stop_tool()
	var d := BuildDefs.buildable(id)
	if d.is_empty():
		return
	def_id = id
	variant = var_id if BuildDefs.variants(d).has(var_id) else BuildDefs.default_variant(d)
	use_owned = owned
	mode = "place"
	yaw_user = BuildGeo.snap_angle(player.rotation.y, float(BuildDefs.placement(d).rot_step))
	nudge = Vector3.ZERO
	_request = _new_request()
	_build_preview_nodes([{"def": id, "variant": variant}])
	cue.emit("select")

func start_relocating(iid: String) -> void:
	var inst: Dictionary = service.st().instances.get(iid, {})
	if inst.is_empty():
		return
	_stop_tool()
	if inst.phase != "completed":
		flash("Only finished furniture can be moved. Cancel it to start over.", 3.0, "warn")
		return
	reloc_id = iid
	mode = "relocate"
	def_id = inst.def
	yaw_user = 0.0
	nudge = Vector3.ZERO
	var members: Array = []
	for gid in service.st().subtree(iid):
		var g: Dictionary = service.st().instances[gid]
		members.append({"def": g.def, "variant": g.variant, "id": gid})
		var piece: BuildPiece = world.pieces.get(gid)
		if piece != null:
			piece.visible = false
			_hidden.append(piece)
	_build_preview_nodes(members)
	cue.emit("select")

func start_finishing(fid: String, var_id := "") -> void:
	_stop_tool()
	finish_id = fid
	finish_variant = var_id
	mode = "finish"
	cue.emit("select")

## Drops whatever tool is active, restoring any hidden furniture. Nothing was ever changed.
func _stop_tool() -> void:
	for piece in _hidden:
		if is_instance_valid(piece):
			piece.visible = true
	_hidden.clear()
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	if _skin != null:
		_skin.queue_free()
		_skin = null
	_preview.visible = false
	vis.hide_footprint()
	vis.hide_brackets()
	_bracket_key = ""
	_ghost_state = ""
	mode = "idle"
	def_id = ""
	reloc_id = ""
	finish_id = ""
	cur = {}

func cancel_tool() -> void:
	if mode != "idle":
		_stop_tool()
		cue.emit("cancel")

func _new_request() -> String:
	return "%d_%d" % [Time.get_ticks_usec(), randi()]

func _build_preview_nodes(members: Array) -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	_ghost_state = ""
	for m in members:
		var d := BuildDefs.buildable(String(m.def))
		var mi := MeshInstance3D.new()
		mi.mesh = BuildModels.for_def(d).mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("member", m)
		_preview.add_child(mi)
		_nodes.append(mi)
	_set_ghost_state("valid")
	_preview.visible = true

## Swaps the shared ghost materials when validity changes; nothing is created per frame.
func _set_ghost_state(state: String) -> void:
	if state == _ghost_state:
		return
	_ghost_state = state
	for n in _nodes:
		var m: Dictionary = n.get_meta("member")
		var mats := BuildVis.ghost_mats(String(m.def), String(m.variant), state)
		for si in mats.size():
			(n as MeshInstance3D).set_surface_override_material(si, mats[si])

# ------------------------------------------------------------------ input

## Called by the bunker before its own input handling. True when the event was used.
func handle_input(event: InputEvent) -> bool:
	if event.is_action_pressed("build_toggle") and not event.is_echo():
		if ui_open:
			return false
		toggle()
		return true
	if not active or ui_open:
		return false
	if mode == "idle" and event.is_action_pressed("interact") and is_instance_valid(target) and not player.weapons.busy_with_item():
		var inst := target.inst()
		if inst.get("phase") == "ready_to_finalize" or inst.get("upgrade", {}).get("state") == "ready":
			player.interact_consumed = true
			target.interact(player)
			return true
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				confirm()
				return true
			MOUSE_BUTTON_RIGHT:
				cancel_tool()
				return true
			MOUSE_BUTTON_WHEEL_UP:
				_wheel(1.0)
				return true
			MOUSE_BUTTON_WHEEL_DOWN:
				_wheel(-1.0)
				return true
		return false
	if event is InputEventKey and event.pressed:
		var key := event as InputEventKey
		var fine := key.shift_pressed
		if event.is_action("pause") and not event.is_echo():
			if mode != "idle":
				cancel_tool()
			else:
				exit()
			return true
		if event.is_action("build_catalog") and not event.is_echo():
			catalog_requested.emit()
			return true
		if event.is_action("build_grid") and not event.is_echo():
			grid_snap = not grid_snap
			cue.emit("snap")
			return true
		if event.is_action("build_surface_snap") and not event.is_echo():
			surface_snap = not surface_snap
			cue.emit("snap")
			return true
		if event.is_action("build_grid_show") and not event.is_echo():
			Game.settings["build_grid_visible"] = not grid_visible()
			Game.save_settings()
			cue.emit("snap")
			return true
		if event.is_action("build_grid_size") and not event.is_echo():
			spacing_idx = (spacing_idx + 1) % SPACINGS.size()
			cue.emit("snap")
			return true
		if event.is_action("build_reset") and not event.is_echo():
			nudge = Vector3.ZERO
			yaw_user = 0.0
			cue.emit("snap")
			return true
		if event.is_action("build_relocate") and not event.is_echo() and mode == "idle" and target != null:
			start_relocating(target.iid)
			return true
		if event.is_action("build_dismantle") and not event.is_echo() and mode == "idle" and target != null:
			remove_target()
			return true
		if event.is_action("build_manage") and not event.is_echo() and mode == "idle" and target != null:
			manage_requested.emit(target.iid)
			return true
		var step := NUDGE_FINE if fine else NUDGE
		match key.physical_keycode:
			KEY_LEFT: nudge.x -= step
			KEY_RIGHT: nudge.x += step
			KEY_UP: nudge.z -= step
			KEY_DOWN: nudge.z += step
			KEY_PAGEUP: nudge.y += step
			KEY_PAGEDOWN: nudge.y -= step
			KEY_COMMA: rotate_by(-1.0, true)
			KEY_PERIOD: rotate_by(1.0, true)
			_: return false
		return true
	return false

signal manage_requested(iid: String)

func _wheel(direction: float) -> void:
	if mode == "finish":
		cycle_finish_variant(int(direction))
	else:
		rotate_by(direction, Input.is_key_pressed(KEY_SHIFT))

func cycle_finish_variant(step: int) -> void:
	var fv: Dictionary = BuildDefs.finish(finish_id).get("variants", {})
	if fv.size() < 2:
		return
	var keys: Array = fv.keys()
	var i := keys.find(finish_variant)
	finish_variant = String(keys[posmod(i + step, keys.size())])
	cue.emit("snap")

func rotate_by(direction: float, fine: bool) -> void:
	if mode == "idle":
		return
	var step := 1.0 if fine else float(BuildDefs.placement(BuildDefs.buildable(def_id)).rot_step)
	if step <= 0.0:
		step = 15.0
	yaw_user = wrapf(yaw_user + deg_to_rad(step) * direction, -PI, PI)
	cue.emit("rotate")

## Removes the aimed piece: cancels construction, or dismantles finished furniture.
func remove_target() -> void:
	if target == null:
		return
	var iid := target.iid
	var inst: Dictionary = service.st().instances.get(iid, {})
	if inst.is_empty():
		return
	var r: Dictionary
	if not (inst.upgrade as Dictionary).is_empty():
		r = service.cancel_upgrade(iid)
	elif inst.phase == "completed":
		r = service.dismantle(iid)
	else:
		r = service.cancel(iid)
	if r.ok:
		cue.emit("cancel")
		flash("Done: materials returned.", 3.0, "good")
	else:
		flash(String(r.reason), 3.0, "bad")

# ------------------------------------------------------------------ per frame

func _physics_process(_dt: float) -> void:
	if not active:
		return
	_update_target()
	match mode:
		"place", "relocate":
			_update_preview()
		"finish":
			vis.hide_grid()
			vis.hide_footprint()
			_update_finish()
		_:
			_update_idle()

func _update_target() -> void:
	target = null
	var q := PhysicsRayQueryParameters3D.create(player.eye_pos(), player.eye_pos() + player.look_dir() * 6.0, 1 | (1 << 4))
	q.collide_with_areas = false
	q.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		target = world.piece_for(hit.collider)

func _room() -> Dictionary:
	return BuildDefs.room(BuildDefs.room_at(player.global_position))

## Where the aim lands for the active definition, as {pos, yaw, parent, valid_target, why}.
func aim_candidate(d: Dictionary, room: Dictionary) -> Dictionary:
	var p := BuildDefs.placement(d)
	var o := player.eye_pos()
	var dir := player.look_dir()
	var grid := snap_step(d)
	var origin: Vector2 = room.bounds.position
	var cam := Basis(Vector3.UP, player.rotation.y)
	var out := {"pos": Vector3.ZERO, "yaw": yaw_user, "parent": "", "ok": false, "why": "", "normal": Vector3.UP, "surface": String(p.surface)}
	match String(p.surface):
		"floor", "ceiling":
			var y := float(room.floor_y) if p.surface == "floor" else float(room.ceiling_y)
			var hit = _plane_hit(o, dir, y)
			if hit == null:
				out.why = "Aim at the %s." % p.surface
				return out
			var pos: Vector3 = hit
			pos.x = BuildGeo.snap(pos.x, grid, origin.x)
			pos.z = BuildGeo.snap(pos.z, grid, origin.y)
			pos += cam * Vector3(nudge.x, 0, nudge.z)
			pos.y = y
			var yaw := yaw_user
			if p.surface == "floor" and surface_snap and float(p.wall_snap) > 0.0:
				var snapped := _wall_snap(d, room, pos, yaw)
				pos = snapped.pos
				yaw = snapped.yaw
			out.pos = pos
			out.yaw = yaw
			out.normal = Vector3.UP if p.surface == "floor" else Vector3.DOWN
			out.ok = true
		"wall":
			var best := {}
			var shell: Rect2 = room.shell
			var planes := [
				{"axis": "x", "v": shell.position.x, "n": Vector3(1, 0, 0)}, {"axis": "x", "v": shell.end.x, "n": Vector3(-1, 0, 0)},
				{"axis": "z", "v": shell.position.y, "n": Vector3(0, 0, 1)}, {"axis": "z", "v": shell.end.y, "n": Vector3(0, 0, -1)}]
			var best_t := INF
			for pl in planes:
				var denom: float = dir.x * pl.n.x + dir.z * pl.n.z
				if denom >= -0.0001:
					continue
				var t: float = ((float(pl.v) - (o.x if pl.axis == "x" else o.z)) / (dir.x if pl.axis == "x" else dir.z))
				if t <= 0.0 or t > REACH or t >= best_t:
					continue
				var h := o + dir * t
				if h.x < shell.position.x - 0.01 or h.x > shell.end.x + 0.01 or h.z < shell.position.y - 0.01 or h.z > shell.end.y + 0.01:
					continue
				best_t = t
				best = {"hit": h, "n": pl.n}
			if best.is_empty():
				out.why = "Aim at a wall."
				return out
			var n: Vector3 = best.n
			var h: Vector3 = best.hit
			var tangent := Vector3(0, 0, 1) if absf(n.x) > 0.5 else Vector3(1, 0, 0)
			var along := h.dot(tangent)
			along = BuildGeo.snap(along, grid, origin.y if absf(n.x) > 0.5 else origin.x)
			var elev := BuildGeo.snap(h.y - float(room.floor_y), WALL_STEP if grid_snap else 0.0)
			var e: Array = p.elevation
			elev = clampf(elev + nudge.y, float(e[0]), float(e[1]))
			along += (cam * Vector3(nudge.x, 0, nudge.z)).dot(tangent)
			var pos := h
			if absf(n.x) > 0.5:
				pos.z = along
			else:
				pos.x = along
			pos.y = float(room.floor_y) + elev
			out.pos = pos
			out.yaw = atan2(n.x, n.z)
			out.normal = n
			out.ok = true
		"support":
			var best_t := INF
			var mounts: Array = p.mounts
			for iid in service.st().instances:
				if mode == "relocate" and iid in service.st().subtree(reloc_id):
					continue
				var inst: Dictionary = service.st().instances[iid]
				if inst.phase != "completed":
					continue
				var pdef := BuildDefs.buildable(inst.def)
				if pdef.is_empty():
					continue
				for type in mounts:
					for s in BuildValidator.support_of(pdef, service.st().world_pos(inst), float(inst.yaw), String(type)):
						var hit = _plane_hit(o, dir, float(s.top))
						if hit == null:
							continue
						var h: Vector3 = hit
						var t := o.distance_to(h)
						if t >= best_t:
							continue
						var local := BuildGeo.rot(Vector2(h.x, h.z) - s.obb.c, -float(s.obb.a))
						if absf(local.x) > s.obb.s.x * 0.5 + 0.03 or absf(local.y) > s.obb.s.y * 0.5 + 0.03:
							continue
						best_t = t
						out.parent = iid
						out.pos = Vector3(h.x, float(s.top), h.z)
						var lo := Vector2(INF, INF)
						var hi := -lo
						for cpt in BuildGeo.corners(s.obb):
							lo = lo.min(cpt)
							hi = hi.max(cpt)
						out.support_rect = Rect2(lo, hi - lo)
						out.ok = true
			if not out.ok:
				out.why = "Aim at a table, bench or shelf."
				return out
			var g := snap_step(d)
			var pp: Vector3 = out.pos
			pp.x = BuildGeo.snap(pp.x, g)
			pp.z = BuildGeo.snap(pp.z, g)
			pp += cam * Vector3(nudge.x, 0, nudge.z)
			out.pos = pp
	return out

func _plane_hit(o: Vector3, dir: Vector3, y: float) -> Variant:
	if absf(dir.y) < 0.0001:
		return null
	var t := (y - o.y) / dir.y
	if t <= 0.0 or t > REACH:
		return null
	return o + dir * t

## Snaps floor furniture flush to a nearby wall and turns its back to it.
func _wall_snap(d: Dictionary, room: Dictionary, pos: Vector3, yaw: float) -> Dictionary:
	var p := BuildDefs.placement(d)
	var fp := BuildDefs.footprint(d)
	var best_gap := float(p.wall_snap)
	var best_n := Vector3.ZERO
	var best_pos := pos
	var shell: Rect2 = room.bounds
	for pl in [[shell.position.x, Vector3(1, 0, 0)], [shell.end.x, Vector3(-1, 0, 0)], [shell.position.y, Vector3(0, 0, 1)], [shell.end.y, Vector3(0, 0, -1)]]:
		var n: Vector3 = pl[1]
		var wall: float = pl[0]
		var back_yaw := atan2(n.x, n.z)
		# How far the footprint reaches toward the wall when its back is turned to it.
		var rotated := BuildGeo.obb(Vector2.ZERO, fp, back_yaw)
		var ext := 0.0
		for c in BuildGeo.corners(rotated):
			ext = maxf(ext, -(c.x * n.x + c.y * n.z))
		var d_pos: float = (pos.x - wall) * n.x if absf(n.x) > 0.5 else (pos.z - wall) * n.z
		var gap := d_pos - ext
		if gap < best_gap and gap > -0.4:
			best_gap = gap
			best_n = n
			best_pos = pos + n * (ext - d_pos)
	if best_n == Vector3.ZERO:
		return {"pos": pos, "yaw": yaw}
	var base_yaw := atan2(best_n.x, best_n.z)
	return {"pos": best_pos, "yaw": base_yaw + _quarter(yaw_user)}

func _quarter(a: float) -> float:
	return roundf(a / (PI * 0.5)) * (PI * 0.5) if absf(a) > 0.0 else 0.0

func _update_preview() -> void:
	var room := _room()
	if room.is_empty():
		cur = {"valid": false, "reasons": ["Stand inside your quarters to build."]}
		_preview.visible = false
		_hide_aids()
		return
	var d := BuildDefs.buildable(def_id)
	var cand := aim_candidate(d, room)
	if not cand.ok:
		cur = {"valid": false, "reasons": [cand.why]}
		_preview.visible = false
		_hide_aids()
		return
	_preview.visible = true
	var pos: Vector3 = cand.pos
	var yaw: float = cand.yaw
	var ev: Dictionary
	if mode == "relocate":
		var parent: String = cand.parent if String(BuildDefs.placement(d).surface) == "support" else BuildService.KEEP
		ev = service.plan_relocation(reloc_id, pos, yaw, parent, room.id)
		var plan: Array = ev.get("plan", [])
		for n in _nodes:
			var m: Dictionary = n.get_meta("member")
			for pm in plan:
				if pm.id == m.id:
					n.position = pm.pos
					n.rotation = Vector3(0, pm.yaw, 0)
		cur = {"valid": ev.ok, "reasons": [] if ev.ok else [ev.reason], "pos": pos, "yaw": yaw, "parent": parent, "room": room.id}
	else:
		ev = service.evaluate({"def": def_id, "room": room.id, "pos": pos, "yaw": yaw, "parent": cand.parent})
		for n in _nodes:
			n.position = pos
			n.rotation = Vector3(0, yaw, 0)
		cur = {"valid": ev.ok, "reasons": ev.reasons, "pos": pos, "yaw": yaw, "parent": cand.parent, "room": room.id}
	_set_ghost_state("valid" if cur.valid else "invalid")
	_draw_aids(d, room, cand, pos, yaw, bool(cur.valid))

func _hide_aids() -> void:
	vis.hide_footprint()
	vis.hide_brackets()
	_bracket_key = ""

## Grid, footprint, contact marker and outline for the current candidate.
func _draw_aids(d: Dictionary, room: Dictionary, cand: Dictionary, pos: Vector3, yaw: float, valid: bool) -> void:
	var state := "valid" if valid else "invalid"
	var col := BuildVis.state_color(state)
	var p := BuildDefs.placement(d)
	var fp := BuildDefs.footprint(d)
	var off := BuildDefs.centre_offset(d)
	var surface := String(p.surface)
	var normal: Vector3 = cand.normal
	var pose := {"pos": pos, "yaw": yaw, "normal": normal, "size": fp, "centre": off, "arrow": surface in ["floor", "support"]}
	if surface == "wall":
		var h := maxf(float(p.height), 0.1)
		pose.size = Vector2(fp.x, h)
		pose.centre = Vector2(off.x, -h * 0.5)
	elif surface in ["floor", "support"]:
		var depth := float((p.clearance as Dictionary).get("depth", 0.0))
		if depth > 0.0 and p.category == "functional":
			pose.clear = depth
	vis.show_footprint(pose, col)
	if grid_visible():
		vis.show_grid(_grid_info(d, room, cand, pos))
	else:
		vis.hide_grid()
	var key := "%s|%s|%s" % [def_id, str(pos), str(valid)]
	if key != _bracket_key:
		_bracket_key = key
		var box: AABB = BuildModels.for_def(d).mesh.get_aabb()
		vis.show_brackets(box, Transform3D(Basis(Vector3.UP, yaw), pos), col)

## What the grid has to show so its lines sit exactly on the positions placement snaps to.
func _grid_info(d: Dictionary, room: Dictionary, cand: Dictionary, pos: Vector3) -> Dictionary:
	var sp := grid_spacing(d)
	var origin: Vector2 = room.bounds.position
	var b: Rect2 = room.bounds
	var info := {"snapping": grid_snap, "marker": true, "spacing": Vector2(sp, sp), "major": Vector2.ONE}
	var normal: Vector3 = cand.normal
	match String(cand.surface):
		"wall":
			var shell: Rect2 = room.shell
			var along_z := absf(normal.x) > 0.5
			var lo := shell.position.y if along_z else shell.position.x
			var hi := shell.end.y if along_z else shell.end.x
			info.normal = normal
			info.axis_u = Vector3(0, 0, 1) if along_z else Vector3(1, 0, 0)
			info.axis_v = Vector3.UP
			info.spacing = Vector2(sp, WALL_STEP)
			info.origin = Vector2(origin.y if along_z else origin.x, float(room.floor_y))
			info.rect = Rect2(Vector2(lo, float(room.floor_y)), Vector2(hi - lo, float(room.ceiling_y) - float(room.floor_y)))
			info.point = pos
			info.cursor = Vector2(pos.z if along_z else pos.x, pos.y)
			info.reach = 2.4
		"support":
			info.normal = Vector3.UP
			info.axis_u = Vector3.RIGHT
			info.axis_v = Vector3.BACK
			info.origin = Vector2.ZERO
			info.rect = (cand.get("support_rect", b) as Rect2).grow(0.0)
			info.point = pos
			info.cursor = Vector2(pos.x, pos.z)
			info.reach = 1.4
		_:
			info.normal = normal
			info.axis_u = Vector3.RIGHT
			info.axis_v = Vector3.BACK
			info.origin = origin
			info.rect = b
			info.point = Vector3(pos.x, pos.y, pos.z)
			info.cursor = Vector2(pos.x, pos.z)
	return info

## Browsing: the floor grid under the aim, and a bracket outline on the aimed piece.
func _update_idle() -> void:
	vis.hide_footprint()
	var room := _room()
	if not room.is_empty() and grid_visible():
		var hit = _plane_hit(player.eye_pos(), player.look_dir(), float(room.floor_y))
		if hit != null:
			var h: Vector3 = hit
			vis.show_grid({"snapping": grid_snap, "marker": false, "normal": Vector3.UP, "axis_u": Vector3.RIGHT, "axis_v": Vector3.BACK,
				"point": h, "spacing": Vector2.ONE * grid_spacing({}), "major": Vector2.ONE, "origin": room.bounds.position,
				"rect": room.bounds, "cursor": Vector2(h.x, h.z), "reach": 3.0})
		else:
			vis.hide_grid()
	else:
		vis.hide_grid()
	if target == null or not is_instance_valid(target):
		vis.hide_brackets()
		_bracket_key = ""
		return
	var inst: Dictionary = target.inst()
	var key := "t|%s|%s|%s" % [target.iid, inst.get("phase", ""), str(target.global_position)]
	if key == _bracket_key:
		return
	_bracket_key = key
	var def := BuildDefs.buildable(String(inst.get("def", "")))
	if def.is_empty():
		vis.hide_brackets()
		return
	var col := BuildVis.BONE
	match String(inst.get("phase", "")):
		"under_construction": col = BuildVis.AMBER
		"ready_to_finalize": col = BuildVis.OLIVE
	vis.show_brackets(BuildModels.for_def(def).mesh.get_aabb(), target.global_transform, col)

# ------------------------------------------------------------------ finishes

func _update_finish() -> void:
	var room := _room()
	var hit := _aim_surface(room)
	if hit.is_empty():
		cur = {"valid": false, "reasons": ["Aim at a wall, floor or ceiling."]}
		if _skin != null:
			_skin.visible = false
		return
	var s: Dictionary = hit.surface
	var f := BuildDefs.finish(finish_id)
	var cost := BuildDefs.finish_cost(finish_id, String(s.id))
	var reasons: Array = []
	if not s.category in f.categories:
		reasons.append("That finish does not suit a %s." % s.category)
	var st := service.surface_finish(String(s.id))
	if service.surface_job(String(s.id)) != "":
		reasons.append("Work is already under way there.")
	elif st.finish == finish_id and String(st.variant) == finish_variant:
		reasons.append("It already has that finish.")
	var plan := service.inv.plan_take(cost)
	if not plan.ok and reasons.is_empty():
		var bits := []
		for id in plan.missing:
			bits.append("%d more %s" % [int(plan.missing[id]), ItemDB.display_name(id)])
		reasons.append("Needs " + ", ".join(PackedStringArray(bits)) + ".")
	cur = {"valid": reasons.is_empty(), "reasons": reasons, "surface": s.id, "cost": cost}
	var mat_key := BuildDefs.finish_material(finish_id, finish_variant)
	if _skin == null or _skin.get_meta("sid", "") != s.id or _skin.get_meta("tag", "") != finish_id + finish_variant:
		if _skin != null:
			_skin.queue_free()
		_skin = MeshInstance3D.new()
		_skin.mesh = BuildWorld.skin_mesh(s)
		_skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_skin.set_meta("sid", s.id)
		_skin.set_meta("tag", finish_id + finish_variant)
		_skin.position = (hit.normal as Vector3) * 0.002
		_preview.add_child(_skin)
		_skin.material_override = Mats.still(mat_key) if mat_key != "" else null
	_skin.visible = true
	_preview.visible = true

## The room surface the player is looking at, with its normal.
func _aim_surface(room: Dictionary) -> Dictionary:
	if room.is_empty():
		return {}
	var o := player.eye_pos()
	var dir := player.look_dir()
	var best := {}
	var best_t := REACH
	for sid in room.surfaces:
		var s: Dictionary = BuildDefs.surface(sid)
		for q in s.quads:
			var n: Vector3 = q.n
			var denom := dir.dot(n)
			if denom >= -0.0001:
				continue
			var pts: Array = q.p
			var t := ((pts[0] as Vector3) - o).dot(n) / denom
			if t <= 0.0 or t >= best_t:
				continue
			var h := o + dir * t
			var lo := Vector3(INF, INF, INF)
			var hi := -lo
			for v in pts:
				lo = lo.min(v)
				hi = hi.max(v)
			if h.x < lo.x - 0.01 or h.x > hi.x + 0.01 or h.y < lo.y - 0.01 or h.y > hi.y + 0.01 or h.z < lo.z - 0.01 or h.z > hi.z + 0.01:
				continue
			best_t = t
			best = {"surface": s, "normal": n}
	return best

# ------------------------------------------------------------------ confirming

func confirm() -> void:
	match mode:
		"place":
			_confirm_place()
		"relocate":
			_confirm_relocate()
		"finish":
			_confirm_finish()

func _confirm_place() -> void:
	if not cur.get("valid", false):
		cue.emit("error")
		flash(String((cur.get("reasons", ["Cannot place that here."]) as Array)[0]), 3.0, "bad")
		return
	var r := service.place({"def": def_id, "variant": variant, "room": cur.room, "pos": cur.pos, "yaw": cur.yaw, "parent": cur.parent,
		"from_owned": use_owned, "request_id": _request})
	if not r.ok:
		cue.emit("error")
		flash(String(r.reason), 3.0, "bad")
		return
	_request = _new_request()
	nudge = Vector3.ZERO
	var name := String(BuildDefs.buildable(def_id).name)
	var inst: Dictionary = service.st().instances[r.id]
	cue.emit("place")
	flash("%s placed." % name if inst.phase == "completed" else "%s: construction started." % name, 3.0, "good")
	if use_owned and int(service.st().owned.get(def_id, 0)) <= 0:
		_stop_tool()

func _confirm_relocate() -> void:
	if not cur.get("valid", false):
		cue.emit("error")
		flash(String((cur.get("reasons", ["Cannot move it there."]) as Array)[0]), 3.0, "bad")
		return
	var r := service.relocate(reloc_id, cur.pos, cur.yaw, cur.parent, cur.room)
	if not r.ok:
		cue.emit("error")
		flash(String(r.reason), 3.0, "bad")
		return
	cue.emit("place")
	flash("Moved.", 2.0, "good")
	_stop_tool()

func _confirm_finish() -> void:
	if not cur.get("valid", false):
		cue.emit("error")
		flash(String((cur.get("reasons", ["Cannot do that there."]) as Array)[0]), 3.0, "bad")
		return
	var r := service.begin_finish(String(cur.surface), finish_id, finish_variant)
	if r.ok:
		cue.emit("place")
	else:
		cue.emit("error")
	flash("Work started." if r.ok and not r.get("instant", false) else ("Finish restored." if r.ok else String(r.reason)), 3.0, "good" if r.ok else "bad")
