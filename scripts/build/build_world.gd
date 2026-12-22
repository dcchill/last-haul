class_name BuildWorld
extends Node3D
## The bunker's furniture in the scene. It mirrors the BuildState: one BuildPiece per instance,
## finish skins for refinished surfaces, interaction points for finish jobs, and the opened
## expansion doorways. It also answers physics questions for the validator. A single one-second
## timer drives the scheduler and the ghost labels; nothing here runs per frame.

signal message(text: String)
signal computer_requested(iid: String)
signal open_storage_requested(iid: String)
signal panel_requested(title: String, text: String)
signal station_requested(iid: String, capability: String)

const FINISH_OFFSET := 0.003

var service: BuildService
var bunker: Node3D
var player: Player
var pieces: Dictionary = {}
var _skins: Dictionary = {}
var _targets: Dictionary = {}
var _dirty := false
var _timer: Timer
var _sealed: Dictionary = {}

func setup(svc: BuildService, bunker_node: Node3D, p: Player) -> void:
	service = svc
	bunker = bunker_node
	player = p
	name = "BuildWorld"
	service.arch_check = arch_overlap
	service.changed.connect(_on_changed)
	_timer = Timer.new()
	_timer.wait_time = 1.0
	_timer.one_shot = false
	_timer.timeout.connect(_on_second)
	add_child(_timer)
	_timer.start()
	service.tick()
	sync()

func _exit_tree() -> void:
	if service != null and service.changed.is_connected(_on_changed):
		service.changed.disconnect(_on_changed)
	if service != null and service.arch_check == arch_overlap:
		service.arch_check = Callable()

func _on_changed(_kind: String, _id: String) -> void:
	if not _dirty:
		_dirty = true
		call_deferred("sync")

func _on_second() -> void:
	service.tick()
	for iid in pieces:
		var piece: BuildPiece = pieces[iid]
		if is_instance_valid(piece):
			piece.update_label()

# ------------------------------------------------------------------ synchronisation

## Makes the scene match the saved state. Idempotent.
func sync() -> void:
	_dirty = false
	var st := service.st()
	for iid in pieces.keys():
		if not st.instances.has(iid):
			if is_instance_valid(pieces[iid]):
				(pieces[iid] as Node).queue_free()
			pieces.erase(iid)
	for iid in st.instances:
		var piece: BuildPiece = pieces.get(iid)
		if piece == null or not is_instance_valid(piece):
			piece = BuildPiece.new()
			piece.world = self
			piece.iid = iid
			piece.name = iid
			add_child(piece)
			pieces[iid] = piece
		piece.refresh()
	_sync_finishes()
	_sync_rooms()

func piece_for(collider: Object) -> BuildPiece:
	var n := collider as Node
	while n != null:
		if n is BuildPiece:
			return n
		if n.has_meta("interactable") and n.get_meta("interactable") is BuildPiece:
			return n.get_meta("interactable")
		n = n.get_parent()
	return null

# ------------------------------------------------------------------ materials

## Per-surface materials for a variant. Shared by every piece with that look, so a furnished
## bunker holds one material set per look, not one per object.
func variant_materials(def_id: String, variant: String) -> Array:
	return BuildModels.variant_materials(def_id, variant)

## Shared translucent look for unfinished furniture: amber while building, green when ready.
func ghost_material(ready: bool) -> Material:
	return BuildVis.state_material("ready" if ready else "building", Color(0.55, 0.55, 0.52))

# ------------------------------------------------------------------ interior finishes

func _sync_finishes() -> void:
	var st := service.st()
	for sid in _skins.keys():
		if not st.finishes.has(sid):
			(_skins[sid] as Node).queue_free()
			_skins.erase(sid)
	for sid in st.finishes:
		var rec: Dictionary = st.finishes[sid]
		var s := BuildDefs.surface(sid)
		if s.is_empty():
			continue
		var mat_key := BuildDefs.finish_material(String(rec.finish), String(rec.variant))
		var tag := "%s|%s" % [rec.finish, rec.variant]
		var skin: MeshInstance3D = _skins.get(sid)
		if skin != null and skin.get_meta("tag") == tag:
			continue
		if skin != null:
			skin.queue_free()
		skin = MeshInstance3D.new()
		skin.name = "Finish_" + sid.replace("/", "_")
		skin.mesh = skin_mesh(s)
		skin.material_override = Mats.still(mat_key) if mat_key != "" else null
		skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		skin.set_meta("tag", tag)
		add_child(skin)
		_skins[sid] = skin
	# Job interaction points
	for jid in _targets.keys():
		if not st.surface_jobs.has(jid):
			(_targets[jid] as Node).queue_free()
			_targets.erase(jid)
	for jid in st.surface_jobs:
		if _targets.has(jid):
			continue
		var j: Dictionary = st.surface_jobs[jid]
		var s := BuildDefs.surface(String(j.surface))
		if s.is_empty():
			continue
		var t := BuildSurfaceTarget.new()
		t.world = self
		t.job_id = jid
		t.name = "Job_" + jid
		var centre := _surface_centre(s)
		t.position = centre
		var body := StaticBody3D.new()
		body.collision_layer = 1 << 4
		body.collision_mask = 0
		body.set_meta("interactable", t)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.5, 0.5, 0.5)
		cs.shape = box
		body.add_child(cs)
		t.add_child(body)
		var label := Label3D.new()
		label.text = "WORK"
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size = 0.004
		label.font_size = 36
		label.position.y = 0.4
		t.add_child(label)
		add_child(t)
		_targets[jid] = t

## The skin of a surface: its quads, nudged 3 mm into the room so it never shares a plane with the
## baked architecture (two faces in different materials must stay at least 2 mm apart).
static func skin_mesh(surface: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in surface.quads:
		var n: Vector3 = q.n
		var p: Array = q.p
		var v: Array = []
		for pt in p:
			v.append((pt as Vector3) + n * FINISH_OFFSET)
		var uv_scale := 1.0
		for tri in [[0, 1, 2], [0, 2, 3]]:
			var a: Vector3 = v[tri[0]]
			var b: Vector3 = v[tri[1]]
			var c: Vector3 = v[tri[2]]
			var order: Array = tri
			# Godot's front faces wind clockwise, so the face seen from the room needs cross . n < 0.
			if (b - a).cross(c - a).dot(n) > 0.0:
				order = [tri[0], tri[2], tri[1]]
			for idx in order:
				var pt: Vector3 = v[idx]
				st.set_normal(n)
				st.set_uv(_uv(pt, n) * uv_scale)
				st.add_vertex(pt)
	return st.commit()

static func _uv(p: Vector3, n: Vector3) -> Vector2:
	if absf(n.y) > 0.5:
		return Vector2(p.x, p.z)
	if absf(n.x) > 0.5:
		return Vector2(p.z, -p.y)
	return Vector2(p.x, -p.y)

func _surface_centre(s: Dictionary) -> Vector3:
	var sum := Vector3.ZERO
	var biggest := 0.0
	var best: Dictionary = s.quads[0]
	for q in s.quads:
		if float(q.area) > biggest:
			biggest = float(q.area)
			best = q
	for pt in best.p:
		sum += pt
	var c: Vector3 = sum / 4.0 + (best.n as Vector3) * 0.4
	if s.category == "ceiling":
		c.y -= 0.6
	elif s.category == "wall":
		c.y = clampf(c.y, float(BuildDefs.room(String(s.room)).floor_y) + 1.2, float(BuildDefs.room(String(s.room)).floor_y) + 1.6)
	return c

# ------------------------------------------------------------------ rooms

## An unlocked expansion room has its sealed doorway opened and its RESERVED sign taken down. The
## baked scene is untouched: the seal is removed at runtime, exactly as the greybox marked it.
func _sync_rooms() -> void:
	if bunker == null:
		return
	var quarters := bunker.get_node_or_null("PersonalQuarters")
	if quarters == null:
		return
	for rid in BuildDefs.room_ids():
		var room: Dictionary = BuildDefs.room(rid)
		if String(room.seal) == "" or not service.st().room_unlocked(rid) or _sealed.has(rid):
			continue
		var seal := quarters.get_node_or_null(String(room.seal))
		if seal != null:
			seal.queue_free()
		var parent_path := String(room.seal).get_base_dir()
		var level := quarters.get_node_or_null(parent_path)
		if level != null:
			for c in level.get_children():
				if String(c.name).begins_with("Sign_RESERVED"):
					c.queue_free()
		_sealed[rid] = true

# ------------------------------------------------------------------ physics questions

## Whether a footprint volume clips fixed architecture. Returns what it hits, or "". Used by the validator.
func arch_overlap(obb: Dictionary, y0: float, y1: float, shrink: float) -> String:
	if not is_inside_tree():
		return ""
	var size := Vector3(maxf(0.01, obb.s.x - shrink * 2.0), maxf(0.01, y1 - y0 - shrink), maxf(0.01, obb.s.y - shrink * 2.0))
	var shape := BoxShape3D.new()
	shape.size = size
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis(Vector3.UP, float(obb.a)), Vector3(obb.c.x, (y0 + y1) * 0.5 + shrink * 0.5, obb.c.y))
	q.collision_mask = 1
	q.collide_with_areas = false
	var space := get_world_3d().direct_space_state
	for hit in space.intersect_shape(q, 8):
		var c := hit.collider as Node
		if c == null or c.has_meta("build_piece") or c.has_meta("interactable") and c.get_meta("interactable") is BuildPiece:
			continue
		if c is CharacterBody3D:
			continue
		return "a wall or fixture"
	return ""

## The player as something finished furniture must not trap.
func blockers() -> Array:
	if player == null or not is_instance_valid(player):
		return []
	return [{"pos": player.global_position, "radius": 0.35, "height": 1.8}]

# ------------------------------------------------------------------ player-facing actions

func say(text: String) -> void:
	message.emit(text)

func finalize(iid: String) -> void:
	var r := service.finalize(iid, blockers())
	var name := String(BuildDefs.buildable(String(service.st().instances.get(iid, {}).get("def", ""))).get("name", "furniture"))
	say(("Finished: %s." % name) if r.ok else String(r.reason))

func finalize_upgrade(iid: String) -> void:
	var r := service.finalize_upgrade(iid, blockers())
	say("Upgrade finished." if r.ok else String(r.reason))

func finalize_finish(jid: String) -> void:
	var r := service.finalize_finish(jid)
	say("Finish applied." if r.ok else String(r.reason))

func inspect(iid: String) -> void:
	var i := service.st().instances.get(iid, {})
	if i.is_empty():
		return
	var def := BuildDefs.buildable(i.def)
	var bits := [String(def.name), String(BuildDefs.variants(def).get(i.variant, {}).get("name", ""))]
	bits.append("built from raw materials" if i.provenance.get("method", "") == "constructed" else "bought packed")
	var kids := service.st().children_of(iid)
	if not kids.is_empty():
		bits.append("%d item(s) resting on it" % kids.size())
	say(", ".join(PackedStringArray(bits.filter(func(b): return b != ""))))

func activate(iid: String, action: Dictionary) -> void:
	match String(action.action):
		"station":
			if Coop.authority() and service.profile == Profile and not Profile.coop_pending and pieces.has(iid):
				station_requested.emit(iid, action.type)
		"storage":
			open_storage_requested.emit(iid)
		"toggle_light":
			var on := service.toggle_light(iid)
			say("Light on." if on else "Light off.")
		"panel":
			if action.type == "gunsmith":
				if service.profile == Profile and Coop.authority() and not Profile.coop_pending and pieces.has(iid):
					panel_requested.emit("Gunsmith", iid)
				return
			if action.type == "computer":
				computer_requested.emit(iid)
				return
			var def := BuildDefs.buildable(String(service.st().instances[iid].def))
			panel_requested.emit(String(def.name), BuildCaps.panel_text(def, String(action.type)))
