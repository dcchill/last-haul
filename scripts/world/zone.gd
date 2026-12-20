class_name Zone
extends Node3D
## Base for raid zones. A zone loads its geography from a scene of map pieces
## (scripts/world/map) and exposes what the raid needs: the player spawn, infected spawn points,
## extractions, searchable containers and map data. Raids vary conditions, loot
## and encounters, never the architecture.
## Coordinates: x = east, -z = north, meters. Ground at y = 0.

## Bump when geometry changes so cached navigation is rebuilt.
const GEOMETRY_VERSION := 31
## Draw range for containers inside buildings.
const INDOOR_RANGE := 60.0
## Render layer (bit) infected meshes are moved to so story decals leave them alone.
const CHARACTER_LAYER := 1 << 12  # 10 and 11 belong to PlayerBody (first-person body layers)

var rng: RandomNumberGenerator
var conditions: Dictionary
## Set by Raid when this deployment uses area-selected ambience instead of the shared wind bed.
var area_ambience_enabled := false
var rare_loot_mult := 1.0
var display_name := "Zone"
var play_limit: Node
var bounds := Rect2(-100, -100, 200, 200)
## Height of the navigation bake volume (covers roofs).
var nav_height := 16.0
var player_spawn := Transform3D.IDENTITY
## Extra places a found vehicle may stand: [{"id", "at": [x, z], "yaw"}], from MapVehicleSpawn pieces.
var vehicle_sites: Array = []
var insertion_id := ""
## {id, name, pos: Vector3, yaw: float (degrees, 0 = facing north)}
var insertions: Array = []
var extractions: Array = []
var enemy_spawns: Array = []   # {pos, kinds, area, patrol, rest, territory, chance}
var containers: Array = []
var switchgear: Switchgear
## Named positions for tests, review captures and debugging.
var landmarks: Dictionary = {}
## "shapes" are curved features: {points, width, color, filled}.
var map_data := {"buildings": [], "roads": [], "shapes": [], "pois": [], "extracts": [], "areas": []}
## Buildings (map_data index) entered this raid, and the one the player is in, or -1.
var visited_buildings: Dictionary = {}
var current_building := -1
## Discovery id -> note printed on the raid map once that record is extracted.
var discovery_notes: Dictionary = {}
## Indoor air spaces for the thermal simulation: {aabb, kind, building, ruin}.
var thermal_rooms: Array = []
## Machines at fixed places outside rooms: {type, pos, building}.
var machine_sites: Array = []
## Every room: {xform, rect, recipe, building}. `rect` is in the room's own space.
var interior_rooms: Array = []
## Extractions that unlock when campus power is restored.
var powered_extracts: Array = []
var batch: PropBatch
var _marks: MeshKit
var _mark_rng := RandomNumberGenerator.new()

func build(rng_: RandomNumberGenerator, conditions_: Dictionary) -> void:
	rng = rng_
	conditions = conditions_

func ambience_track_at(_world_position: Vector3, _previous_track: String = "") -> String:
	return ""

## Called by subclasses once all content is placed.
func finish_build() -> void:
	if batch:
		batch.flush()
	if _marks and not _marks.is_empty():
		var mi := _marks.build_instance(false)
		mi.name = "GroundMarks"
		# Marks lie millimetres above paving, which does not wobble.
		Mats.make_still(mi.mesh)
		add_child(mi)
	_marks = null

## Records an indoor air space. `rect` lies on the floor plane of `xf` (zone space).
func add_thermal_room(xf: Transform3D, rect: Rect2, kind: String, building: String, ruin: bool) -> void:
	var h := ThermalDB.num("room_height_m", 3.4)
	var local := AABB(Vector3(rect.position.x, 0, rect.position.y), Vector3(rect.size.x, h, rect.size.y))
	thermal_rooms.append({"aabb": xf * local, "kind": kind, "building": building, "ruin": ruin})

## Emits every map piece under `n`, children first inside buildings, then drops the
## pieces, which are only needed while building.
func emit_pieces(n: Node) -> void:
	for c in n.get_children():
		if c is MapPiece:
			(c as MapPiece).emit(self)
		emit_pieces(c)
		if c is MapBuilding:
			preload("res://scripts/world/map/property_fit.gd").new().install(self,c)
			(c as MapBuilding).finish()

func drop_pieces(n: Node) -> void:
	for c in n.get_children():
		drop_pieces(c)
		if c is MapPiece and not c is MapBuilding and c.get_child_count() == 0:
			c.free()

## Top-down bounds in zone space of a rect on the floor plane of `xf`.
static func flat_rect(xf: Transform3D, r: Rect2) -> Rect2:
	var a: AABB = xf * AABB(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, 0, r.size.y))
	return Rect2(a.position.x, a.position.z, a.size.x, a.size.z)

func nav_aabb() -> AABB:
	return AABB(Vector3(bounds.position.x - 4.0, -2.0, bounds.position.y - 4.0), Vector3(bounds.size.x + 8.0, nav_height + 2.0, bounds.size.y + 8.0))

## Identifies the navigation geometry for caching. Conditions must never change
## navigable geometry, so the scene and version are enough.
func nav_key() -> String:
	return "%s#%d" % [scene_file_path if scene_file_path != "" else get_script().resource_path, GEOMETRY_VERSION]

## Picks the insertion and sets player_spawn. Falls back to the first entry.
func choose_insertion(id: String) -> void:
	if insertions.is_empty():
		return
	var pick: Dictionary = insertions[0]
	for ins in insertions:
		if ins.id == id:
			pick = ins
	insertion_id = pick.id
	var yaw := deg_to_rad(float(pick.get("yaw", 0.0)))
	player_spawn = Transform3D(Basis.from_euler(Vector3(0, yaw, 0)), pick.pos + Vector3(0, 0.1, 0))

func insertion_name(id: String) -> String:
	for ins in insertions:
		if ins.id == id:
			return ins.name
	return ""

# ================================================================== geometry helpers

## Adds prop collision boxes ([center, size, rotation?]) to a body under `t`.
static func add_boxes(body: Node3D, cols: Array, t: Transform3D) -> void:
	var scl := t.basis.get_scale()
	var rot := t.basis.orthonormalized()
	for c in cols:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = (c[1] as Vector3) * scl
		cs.shape = bs
		var lb := Basis.from_euler((c[2] as Vector3) * (PI / 180.0)) if c.size() > 2 else Basis.IDENTITY
		cs.transform = Transform3D(rot * lb, t * (c[0] as Vector3))
		body.add_child(cs)

## Chainlink fence with barbed wire, running from the origin along +X.
static func fence_mesh(length: float, h: float) -> MeshInstance3D:
	var mk := MeshKit.new()
	var n := maxi(1, int(length / 3.0))
	for i in n + 1:
		var x := length * float(i) / n
		mk.tube("metal_galv", Vector3(x, 0, 0), Vector3(x, h, 0), 0.035, 0.035, 6)
	var end := Vector3(length, 0, 0)
	mk.tube("metal_galv", Vector3.UP * (h - 0.15), end + Vector3.UP * (h - 0.15), 0.022, 0.022, 5)
	for k in 3:
		mk.tube("steel", Vector3.UP * (h + 0.05 + k * 0.1), end + Vector3.UP * (h + 0.05 + k * 0.1), 0.006, 0.006, 3)
	mk.box("chainlink", Vector3(length * 0.5, (h - 0.2) * 0.5, 0), Vector3(length, h - 0.2, 0.01))
	var mi := mk.build_instance(false)
	mi.visibility_range_end = 220.0
	return mi

## Fence visual plus one penetrable collision box.
func fence_at(xf: Transform3D, length: float, h := 2.5) -> void:
	var mi := fence_mesh(length, h)
	mi.transform = xf
	add_child(mi)
	var sb := StaticBody3D.new()
	sb.set_meta("surface", "metal")
	sb.set_meta("pen_resist", 0.0)
	sb.transform = xf
	add_boxes(sb, [[Vector3(length * 0.5, 2.0, 0), Vector3(length, 4.0, 0.2)]], Transform3D.IDENTITY)
	add_child(sb)

# ================================================================== props

## Decorative prop: collision per instance, visuals batched into MultiMeshes.
## `xf` is in zone space.
func prop_at(kind: String, xf: Transform3D, solid := true) -> void:
	if batch == null:
		batch = PropBatch.new(self)
	if TreeModels.FAMILIES.has(kind):
		kind = TreeModels.pick(kind, xf.origin)
	batch.add(kind, xf, solid)

## Unbatched prop (needed when the node is a parent for interaction or lights).
func place(parent: Node3D, kind: String, pos: Vector3, rot := 0.0, solid := true) -> Node3D:
	var p := Props.place(parent, kind, pos, rot, solid)
	var mi := p.get_child(0) as MeshInstance3D
	if mi:
		var e := Props.entry(kind)
		mi.visibility_range_end = PropBatch.vis_range(e.mesh.get_aabb())
		mi.visibility_range_end_margin = 6.0 if mi.visibility_range_end > 0.0 else 0.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	return p

func _rel_xform(parent: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = parent
	while n != null and n != self:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t

# ================================================================== loot, records, encounters

func container(parent: Node3D, kind: String, pos: Vector3, rot: float, label: String, table: String) -> LootContainer:
	var p := place(parent, kind, pos, rot)
	if parent.has_meta("building"):
		# Inside a building: the shell shadows it and walls hide it from afar.
		var mi := p.get_child(0) as MeshInstance3D
		mi.visibility_range_end = INDOOR_RANGE if mi.visibility_range_end <= 0.0 else minf(mi.visibility_range_end, INDOOR_RANGE)
		mi.visibility_range_end_margin = 5.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lc := LootContainer.new()
	lc.setup(label, table, rng, rare_loot_mult)
	if PropModels.opens(kind.get_slice("#", 0)) or ModularProps.opens(kind):
		lc.prop_mesh = p.get_child(0) as MeshInstance3D
		lc.looted_kind = PropRegistry._looted_kind(kind)
	p.add_child(lc)
	var aabb: AABB = (p.get_child(0) as MeshInstance3D).mesh.get_aabb()
	Interactables.add_trigger_box(lc, aabb.size + Vector3(0.1, 0.1, 0.1), aabb.get_center())
	containers.append(lc)
	return lc

## Places a catalog prop by id or key. Searchable props join this zone's containers.
## Plain props are batched and return null.
func catalog_prop(parent: Node3D, id_or_key, pos: Vector3, rot := 0.0, variant := -1) -> Node3D:
	var d := PropRegistry.def(id_or_key)
	if d.is_empty():
		push_warning("Zone: unknown catalog prop %s" % str(id_or_key))
		return null
	var index := variant if variant >= 0 else PropRegistry.pick_variant(d, int(pos.x * 10.0) * 7919 + int(pos.z * 10.0))
	if not d.has("loot"):
		prop_at(PropRegistry.variant_kind(d, index), _rel_xform(parent) * Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(rot), 0)), pos), true)
		return null
	var p := PropRegistry.spawn(parent, id_or_key, pos, rot, index, rng, containers, rare_loot_mult)
	var mi := p.get_child(0) as MeshInstance3D
	mi.visibility_range_end = PropBatch.vis_range(mi.mesh.get_aabb())
	mi.visibility_range_end_margin = 6.0 if mi.visibility_range_end > 0.0 else 0.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	return p

## Searching something that is already drawn: an interaction box and its loot, no model.
func search_at(parent: Node3D, xf: Transform3D, size: Vector3, label: String, table: String, locked := false) -> LootContainer:
	var lc := LootContainer.new()
	lc.setup(label, table, rng, rare_loot_mult)
	lc.locked = locked
	parent.add_child(lc)
	lc.transform = xf.orthonormalized()
	Interactables.add_trigger_box(lc, size, Vector3(0, size.y * 0.5, 0))
	containers.append(lc)
	return lc

## container() and catalog_prop() for any transform, including tilted and scaled ones.
func container_at(parent: Node3D, kind: String, xf: Transform3D, label: String, table: String) -> LootContainer:
	var lc := container(parent, kind, Vector3.ZERO, 0.0, label, table)
	_set_xform(lc.get_parent(), xf)
	return lc

func catalog_at(parent: Node3D, key: String, xf: Transform3D, variant: int) -> Node3D:
	var p := catalog_prop(parent, key, Vector3.ZERO, 0.0, variant)
	if p != null:
		_set_xform(p, xf)
	return p

## Physics bodies must not be scaled, so scale goes to the mesh and the box shapes.
func _set_xform(p: Node3D, xf: Transform3D) -> void:
	p.transform = xf.orthonormalized()
	var scl := xf.basis.get_scale()
	if scl.is_equal_approx(Vector3.ONE):
		return
	for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		mi.scale = scl
	for cs: CollisionShape3D in p.find_children("*", "CollisionShape3D", true, false):
		cs.position *= scl
		(cs.shape as BoxShape3D).size *= scl

func loose(parent: Node3D, pos: Vector3, what: String, chance := 1.0) -> void:
	if rng.randf() > chance:
		return
	var s: ItemStack = null
	if ItemDB.has(what):
		s = ItemStack.create(what)
	else:
		var rolled := ItemDB.roll_table(what, rng, rare_loot_mult)
		if rolled.is_empty():
			return
		s = rolled[0]
	s.found_in_raid = true
	if s.def().has("weapon"):
		s.rounds = rng.randi_range(0, int(s.def().weapon.mag))
	var li := LooseItem.new()
	parent.add_child(li)
	li.position = pos
	li.rotation.y = rng.randf_range(0, TAU)
	li.setup(s)
	for m in li.find_children("*", "GeometryInstance3D", true, false):
		var g := m as GeometryInstance3D
		DistanceFade.settle(g, 45.0, 5.0)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func record_at(parent: Node3D, xf: Transform3D, id: String, model := "paper") -> void:
	var rn := RecordNote.new()
	rn.record_id = id
	parent.add_child(rn)
	rn.transform = xf.orthonormalized()
	var mk := MeshKit.new()
	match model:
		"terminal":
			var t := Props.place(rn, "terminal", Vector3.ZERO, 0.0, false)
			t.position = Vector3.ZERO
		"board":
			mk.box("cardboard", Vector3(0, 0, 0), Vector3(1.2, 0.8, 0.03), 0.01)
			for i in 6:
				mk.box("paper", Vector3(-0.4 + (i % 3) * 0.4, 0.15 - (i / 3) * 0.32, 0.02), Vector3(0.26, 0.24, 0.005))
		_:
			mk.box("paper", Vector3(0, 0.003, 0), Vector3(0.22, 0.005, 0.3), 0.0, Vector3(0, 8, 0))
			mk.box("paper", Vector3(0.03, 0.007, 0.02), Vector3(0.22, 0.005, 0.3), 0.0, Vector3(0, -6, 0))
	if not mk.is_empty():
		rn.add_child(mk.build_instance())
	var size := Vector3(0.6, 0.5, 0.5) if model != "board" else Vector3(1.3, 0.9, 0.2)
	Interactables.add_trigger_box(rn, size, Vector3(0, 0.2 if model == "terminal" else 0.0, 0))
	if model == "terminal":
		var port := preload("res://scripts/field_os/station.gd").new()
		port.station_id = "Terminal/" + id
		port.sector = id
		port.wired = true
		port.powered = true
		port.catalog["survey/" + str(conditions.get("zone","perimeter"))] = {"type":"map", "title":display_name + " survey", "mb":64, "seconds":6}
		port.catalog["software/plans"] = {"type":"software", "app":"Plan reader", "title":"Plan reader", "mb":9, "seconds":3}
		rn.add_child(port)
		var l := OmniLight3D.new()
		l.light_color = Color(0.4, 0.85, 0.75)
		l.light_energy = 0.4
		l.omni_range = 2.0
		l.position = Vector3(0, 0.35, 0.3)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 40.0
		l.distance_fade_length = 10.0
		rn.add_child(l)

func extraction(id: String, title: String, pos: Vector3, zone_off: Vector3, locked := "", radius := 6.0) -> ExtractionPoint:
	var e := ExtractionPoint.new()
	add_child(e)
	e.position = pos
	e.setup(id, title, zone_off, locked)
	e.radius = radius
	Interactables.add_trigger_box(e, Vector3(0.9, 1.4, 0.9), Vector3(0, 0.7, 0))
	# Beacon prop: field radio case on a stand with antenna
	var mk := MeshKit.new()
	mk.box("metal_olive", Vector3(0, 0.4, 0), Vector3(0.6, 0.8, 0.45), 0.03)
	mk.box("polymer", Vector3(0, 0.82, 0), Vector3(0.5, 0.05, 0.38))
	mk.box("screen", Vector3(0, 0.6, 0.226), Vector3(0.3, 0.12, 0.004))
	mk.tube("rubber", Vector3(0.2, 0.85, 0), Vector3(0.2, 2.2, 0), 0.01, 0.005, 5)
	e.add_child(mk.build_instance())
	# Ground marking for the extraction zone
	var ring := MeshKit.new()
	var zc := zone_off
	var segs := maxi(16, int(radius * 4.0))
	for i in segs:
		var a := TAU * i / float(segs)
		ring.box("warning_yellow", zc + Vector3(cos(a) * radius, 0.03, sin(a) * radius), Vector3(0.9, 0.01, 0.18), 0.0, Vector3(0, -rad_to_deg(a), 0))
	e.add_child(ring.build_instance(false))
	extractions.append(e)
	map_data.extracts.append({"id": id, "name": title, "pos": Vector2(pos.x + zone_off.x, pos.z + zone_off.z), "locked": locked})
	return e

func spawn(pos: Vector3, kinds: Array, area: String, patrol: Array = [], rest := false, territory := 0.0, chance := 1.0, squad_id := "") -> void:
	enemy_spawns.append({"pos": pos, "kinds": kinds, "area": area, "patrol": patrol, "rest": rest, "territory": territory, "chance": chance, "squad_id": squad_id})

# ================================================================== map data

func poi(title: String, pos: Vector2) -> void:
	map_data.pois.append({"name": title, "pos": pos})

func bld(title: String, rect: Rect2) -> void:
	map_data.buildings.append({"name": title, "rect": rect})

func area(title: String, rect: Rect2, color: Color) -> void:
	map_data.areas.append({"name": title, "rect": rect, "color": color})

## Tracks which building the player is in and which have been entered this raid.
func update_visited(pos: Vector3) -> void:
	current_building = -1
	for i in map_data.buildings.size():
		var rect: Rect2 = map_data.buildings[i].rect
		if not MapScreen.is_wall(rect) and rect.has_point(Vector2(pos.x, pos.z)):
			current_building = i
			visited_buildings[i] = true

## Map style of a building: the UI kit's room variation.
func map_state(i: int) -> String:
	if i == current_building:
		return "MapRoomCurrent"
	return "MapRoom" if visited_buildings.has(i) else "MapRoomUnknown"

# ================================================================== ground marks

## Permanent flat dressing (blood, oil, scorch, puddles, cracks, paint) merged
## into one mesh. Unlike combat decals these never get recycled.
## `seed_state` picks the shape.
func mark_at(xf: Transform3D, kind: String, size: float, rot: float, seed_state: int) -> void:
	if _marks == null:
		_marks = MeshKit.new()
	_mark_rng.state = seed_state
	_marks.push(xf)
	draw_mark(_marks, _mark_rng, Vector3.ZERO, kind, size, rot)
	_marks.pop()

static func draw_mark(mk: MeshKit, r: RandomNumberGenerator, pos: Vector3, kind: String, size: float, rot: float) -> void:
	var a0 := deg_to_rad(rot) if rot >= 0.0 else r.randf_range(0, TAU)
	var y := pos.y + 0.012 + r.randf() * 0.004
	match kind:
		"blood", "oil", "scorch", "puddle", "stain":
			var mat: String = kind
			_blob(mk, r, mat, Vector3(pos.x, y, pos.z), size, a0, 9)
			var drops := 3 if kind == "blood" else 1
			for i in drops:
				var off := Vector3(cos(a0 + i * 2.1), 0, sin(a0 + i * 2.1)) * size * r.randf_range(0.7, 1.2)
				_blob(mk, r, mat, Vector3(pos.x, y, pos.z) + off, size * r.randf_range(0.12, 0.3), a0 + i, 6)
		"drag":
			# Blood trail: a line of smears
			var dir := Vector3(cos(a0), 0, sin(a0))
			for i in 6:
				_blob(mk, r, "blood", Vector3(pos.x, y, pos.z) + dir * size * i * 0.45, size * r.randf_range(0.18, 0.3), a0, 6)
		"crack":
			var p := Vector3(pos.x, y, pos.z)
			var dir := Vector3(cos(a0), 0, sin(a0))
			for i in 5:
				var nd := dir.rotated(Vector3.UP, r.randf_range(-0.6, 0.6))
				var q := p + nd * size * r.randf_range(0.3, 0.6)
				mk.box("crack", (p + q) * 0.5, Vector3(0.06, 0.004, p.distance_to(q)), 0.0, Vector3(0, rad_to_deg(atan2(nd.x, nd.z)), 0))
				p = q
				dir = nd

static func _blob(mk: MeshKit, r: RandomNumberGenerator, mat: String, c: Vector3, radius: float, a0: float, sides: int) -> void:
	var pts := []
	for i in sides:
		var a := a0 + TAU * i / float(sides)
		var rr := radius * r.randf_range(0.65, 1.1)
		pts.append(c + Vector3(cos(a) * rr, 0, sin(a) * rr * r.randf_range(0.7, 1.0)))
	mk.poly(mat, pts, Vector3.UP)
