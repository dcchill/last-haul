class_name Zone
extends Node3D
## Base for handcrafted raid zones. A zone builds stable geography in code and
## exposes what the raid needs: the player spawn, infected spawn points,
## extractions, searchable containers and map data. Raids vary conditions, loot
## and encounters, never the architecture.
## Coordinates: x = east, -z = north, meters. Ground at y = 0.

## Bump when geometry changes so cached navigation is rebuilt.
const GEOMETRY_VERSION := 3
## Draw range for containers inside buildings.
const INDOOR_RANGE := 60.0

var rng: RandomNumberGenerator
var conditions: Dictionary
var display_name := "Zone"
var bounds := Rect2(-100, -100, 200, 200)
## Height of the navigation bake volume (covers roofs).
var nav_height := 16.0
var player_spawn := Transform3D.IDENTITY
var insertion_id := ""
## {id, name, pos: Vector3, yaw: float (degrees, 0 = facing north)}
var insertions: Array = []
var extractions: Array = []
var enemy_spawns: Array = []   # {pos, kinds, area, patrol, rest, territory, chance}
var containers: Array = []
var switchgear: Switchgear
## Named positions for tests, review captures and debugging.
var landmarks: Dictionary = {}
var map_data := {"buildings": [], "roads": [], "pois": [], "extracts": [], "areas": []}
## Buildings (map_data index) entered this raid, and the one the player is in, or -1.
var visited_buildings: Dictionary = {}
var current_building := -1
## Discovery id -> note printed on the raid map once that record is extracted.
var discovery_notes: Dictionary = {}
## Indoor air spaces for the thermal simulation: {aabb, kind, building, ruin}.
var thermal_rooms: Array = []
## Machines at fixed places outside rooms: {type, pos, building}.
var machine_sites: Array = []
var batch: PropBatch
var _marks: MeshKit
var _mark_rng := RandomNumberGenerator.new()
var _layer := 0.0

func build(rng_: RandomNumberGenerator, conditions_: Dictionary) -> void:
	rng = rng_
	conditions = conditions_

## Called by subclasses once all content is placed.
func finish_build() -> void:
	if batch:
		batch.flush()
	if _marks and not _marks.is_empty():
		var mi := _marks.build_instance(false)
		mi.name = "GroundMarks"
		add_child(mi)
	_marks = null

## Records a furnished room as an indoor air space. `rect` is in the kit's local space.
func add_thermal_room(kit: BuildingKit, rect: Rect2, floor_y: float, kind: String) -> void:
	var h := ThermalDB.num("room_height_m", 3.4)
	var local := AABB(Vector3(rect.position.x, floor_y, rect.position.y), Vector3(rect.size.x, h, rect.size.y))
	var xf: Transform3D = kit.root.global_transform if kit.root.is_inside_tree() else kit.root.transform
	thermal_rooms.append({"aabb": xf * local, "kind": kind, "building": String(kit.root.name), "ruin": kit.root.has_meta("thermal_ruin")})

## Marks a spot for a thermal machine, such as an existing campfire or generator prop.
func add_machine_site(parent: Node3D, type_id: String, pos: Vector3, building := "") -> void:
	machine_sites.append({"type": type_id, "pos": _rel_xform(parent) * pos, "building": building})

func nav_aabb() -> AABB:
	return AABB(Vector3(bounds.position.x - 4.0, -2.0, bounds.position.y - 4.0), Vector3(bounds.size.x + 8.0, nav_height + 2.0, bounds.size.y + 8.0))

## Identifies the navigation geometry for caching. Conditions must never change
## navigable geometry, so the script and version are enough.
func nav_key() -> String:
	return "%s#%d" % [get_script().resource_path, GEOMETRY_VERSION]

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

func static_box(center: Vector3, size: Vector3, mat: String, surface: String, pen := 9999.0, rot := Vector3.ZERO, mesh := true) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.set_meta("surface", surface)
	sb.set_meta("pen_resist", pen)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	sb.position = center
	sb.rotation_degrees = rot
	add_child(sb)
	if mesh:
		var mk := MeshKit.new()
		mk.box(mat, Vector3.ZERO, size)
		var mi := mk.build_instance()
		sb.add_child(mi)

func road(x0: float, z0: float, x1: float, z1: float, lines := true) -> void:
	_layer += 0.003
	var c := Vector3((x0 + x1) * 0.5, _layer, (z0 + z1) * 0.5)
	var s := Vector3(absf(x1 - x0), 0.04, absf(z1 - z0))
	static_box(c, s, "asphalt", "concrete")
	map_data.roads.append(Rect2(minf(x0, x1), minf(z0, z1), s.x, s.z))
	if lines:
		var mk := MeshKit.new()
		var along_x := s.x > s.z
		var n := int((s.x if along_x else s.z) / 6.0)
		for i in n:
			var t := (i + 0.5) / n
			var p := Vector3(lerpf(x0, x1, t), 0.021 + _layer, c.z) if along_x else Vector3(c.x, 0.021 + _layer, lerpf(z0, z1, t))
			mk.box("road_line", p, Vector3(2.4, 0.004, 0.14) if along_x else Vector3(0.14, 0.004, 2.4))
		add_child(mk.build_instance(false))

## Chainlink fence with barbed wire. Collision is one penetrable box.
func fence_line(a: Vector2, b: Vector2, h := 2.5) -> void:
	var mk := MeshKit.new()
	var len := a.distance_to(b)
	var n := maxi(1, int(len / 3.0))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		mk.tube("metal_galv", Vector3(p.x, 0, p.y), Vector3(p.x, h, p.y), 0.035, 0.035, 6)
	var a3 := Vector3(a.x, 0, a.y)
	var b3 := Vector3(b.x, 0, b.y)
	mk.tube("metal_galv", a3 + Vector3.UP * (h - 0.15), b3 + Vector3.UP * (h - 0.15), 0.022, 0.022, 5)
	for k in 3:
		mk.tube("steel", a3 + Vector3.UP * (h + 0.05 + k * 0.1), b3 + Vector3.UP * (h + 0.05 + k * 0.1), 0.006, 0.006, 3)
	var c := (a3 + b3) * 0.5
	var along_x := absf(b.x - a.x) > absf(b.y - a.y)
	mk.box("chainlink", c + Vector3.UP * (h - 0.2) * 0.5, Vector3(len, h - 0.2, 0.01) if along_x else Vector3(0.01, h - 0.2, len))
	var mi := mk.build_instance()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 220.0
	add_child(mi)
	var sb := StaticBody3D.new()
	sb.set_meta("surface", "metal")
	sb.set_meta("pen_resist", 0.0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(len, 4.0, 0.2) if along_x else Vector3(0.2, 4.0, len)
	cs.shape = bs
	cs.position = c + Vector3.UP * 2.0
	sb.add_child(cs)
	add_child(sb)

static func win(at: float, w := 1.4, kind := "window") -> Dictionary:
	return {"at": at, "w": w, "h": 1.3, "sill": 1.0, "kind": kind}

static func door(at: float, w := 1.25, door_mat := "wood", open := false) -> Dictionary:
	return {"at": at, "w": w, "h": 2.1, "kind": "door", "door": door_mat, "open": open}

static func gap(at: float, w := 1.6, h := 2.4) -> Dictionary:
	return {"at": at, "w": w, "h": h, "kind": "gap"}

# ================================================================== props

## Decorative prop: collision per instance, visuals batched into MultiMeshes.
func prop(parent: Node3D, kind: String, pos: Vector3, rot := 0.0, solid := true, scl := 1.0) -> void:
	if batch == null:
		batch = PropBatch.new(self)
	var local := Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(rot), 0)).scaled(Vector3.ONE * scl), pos)
	var xf := _rel_xform(parent) * local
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
	lc.setup(label, table, rng)
	if PropModels.opens(kind.get_slice("#", 0)):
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
		prop(parent, PropRegistry.variant_kind(d, index), pos, rot)
		return null
	var p := PropRegistry.spawn(parent, id_or_key, pos, rot, index, rng, containers)
	var mi := p.get_child(0) as MeshInstance3D
	mi.visibility_range_end = PropBatch.vis_range(mi.mesh.get_aabb())
	mi.visibility_range_end_margin = 6.0 if mi.visibility_range_end > 0.0 else 0.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	return p

## Searchable compartment attached to an existing node (vehicle trunks, ambulances).
func attach_container(node: Node3D, label: String, table: String, size: Vector3, offset: Vector3) -> LootContainer:
	var lc := LootContainer.new()
	lc.setup(label, table, rng)
	node.add_child(lc)
	Interactables.add_trigger_box(lc, size, offset)
	containers.append(lc)
	return lc

func loose(parent: Node3D, pos: Vector3, what: String, chance := 1.0) -> void:
	if rng.randf() > chance:
		return
	var s: ItemStack = null
	if ItemDB.has(what):
		s = ItemStack.create(what)
	else:
		var rolled := ItemDB.roll_table(what, rng)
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
		g.visibility_range_end = 45.0
		g.visibility_range_end_margin = 4.0
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func record(parent: Node3D, pos: Vector3, rot: float, id: String, model := "paper") -> void:
	var rn := RecordNote.new()
	rn.record_id = id
	parent.add_child(rn)
	rn.position = pos
	rn.rotation.y = deg_to_rad(rot)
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

func spawn(pos: Vector3, kinds: Array, area: String, patrol: Array = [], rest := false, territory := 0.0, chance := 1.0) -> void:
	enemy_spawns.append({"pos": pos, "kinds": kinds, "area": area, "patrol": patrol, "rest": rest, "territory": territory, "chance": chance})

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
func ground_mark(pos: Vector3, kind: String, size := 1.0, rot := -1.0) -> void:
	if _marks == null:
		_marks = MeshKit.new()
		_mark_rng.seed = 7171
	var r := _mark_rng
	var a0 := deg_to_rad(rot) if rot >= 0.0 else r.randf_range(0, TAU)
	var y := pos.y + 0.012 + r.randf() * 0.004
	match kind:
		"blood", "oil", "scorch", "puddle", "stain":
			var mat: String = kind
			_blob(mat, Vector3(pos.x, y, pos.z), size, a0, 9)
			var drops := 3 if kind == "blood" else 1
			for i in drops:
				var off := Vector3(cos(a0 + i * 2.1), 0, sin(a0 + i * 2.1)) * size * r.randf_range(0.7, 1.2)
				_blob(mat, Vector3(pos.x, y, pos.z) + off, size * r.randf_range(0.12, 0.3), a0 + i, 6)
		"drag":
			# Blood trail: a line of smears
			var dir := Vector3(cos(a0), 0, sin(a0))
			for i in 6:
				_blob("blood", Vector3(pos.x, y, pos.z) + dir * size * i * 0.45, size * r.randf_range(0.18, 0.3), a0, 6)
		"crack":
			var p := Vector3(pos.x, y, pos.z)
			var dir := Vector3(cos(a0), 0, sin(a0))
			for i in 5:
				var nd := dir.rotated(Vector3.UP, r.randf_range(-0.6, 0.6))
				var q := p + nd * size * r.randf_range(0.3, 0.6)
				_marks.box("crack", (p + q) * 0.5, Vector3(0.06, 0.004, p.distance_to(q)), 0.0, Vector3(0, rad_to_deg(atan2(nd.x, nd.z)), 0))
				p = q
				dir = nd

func _blob(mat: String, c: Vector3, radius: float, a0: float, sides: int) -> void:
	var pts := []
	for i in sides:
		var a := a0 + TAU * i / float(sides)
		var rr := radius * _mark_rng.randf_range(0.65, 1.1)
		pts.append(c + Vector3(cos(a) * rr, 0, sin(a) * rr * _mark_rng.randf_range(0.7, 1.0)))
	_marks.poly(mat, pts, Vector3.UP)
