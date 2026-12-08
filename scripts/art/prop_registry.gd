@tool
class_name PropRegistry
extends RefCounted
## All 200 catalog props, addressable by id or key. Data comes from data/props.json,
## which tools/props/build_registry.py generates. See docs/props.md.

const PATH := "res://data/props.json"
const GAMEPLAY := ["decorative", "soft_cover", "hard_cover", "partial_cover", "searchable", "interactive", "obstacle", "hazard", "traversable", "destructible"]
const SURFACES := ["floor", "wall", "ceiling", "roof"]
const ENVIRONMENTS := ["interior", "exterior", "both"]
## Allowed difference between a model's height and its catalog height, as a fraction.
const HEIGHT_TOLERANCE := 0.45

static var _defs: Array = []
static var _index: Dictionary = {}

static func _ensure() -> void:
	if not _defs.is_empty():
		return
	var text := FileAccess.get_file_as_string(PATH)
	var data = JSON.parse_string(text)
	if not data is Dictionary:
		push_error("PropRegistry: could not read %s" % PATH)
		return
	_defs = data.props
	for d in _defs:
		_index[d.key] = d
		_index[int(d.id)] = d

static func all() -> Array:
	_ensure()
	return _defs

static func categories() -> Array:
	var out: Array = []
	for d in all():
		if not d.category in out:
			out.append(d.category)
	return out

## Definition by numeric id or key. Empty when unknown.
static func def(id_or_key) -> Dictionary:
	_ensure()
	var k = int(id_or_key) if id_or_key is float else id_or_key
	return _index.get(k, {})

## Props kind for a variant index. Index 0 is the base model.
static func variant_kind(d: Dictionary, index: int) -> String:
	var v: Array = d.variants
	var ops: Array = v[clampi(index, 0, v.size() - 1)].ops
	return d.kind if ops.is_empty() else "%s#%s" % [d.kind, ",".join(PackedStringArray(ops))]

## Same key and seed always give the same variant.
static func pick_variant(d: Dictionary, seed_value: int) -> int:
	return absi(hash("%s:%d" % [d.key, seed_value])) % d.variants.size()

## Spawns a prop. variant -1 picks one from the position, so a map always rebuilds the same.
## Searchable props get LootContainers, which are appended to out_containers when given.
static func spawn(parent: Node3D, id_or_key, pos: Vector3, rot_y := 0.0, variant := -1, rng: RandomNumberGenerator = null, out_containers: Array = [], rare_mult := 1.0) -> Node3D:
	var d := def(id_or_key)
	if d.is_empty():
		push_warning("PropRegistry: unknown prop %s" % str(id_or_key))
		return null
	var index := variant
	if index < 0:
		index = pick_variant(d, int(pos.x * 10.0) * 7919 + int(pos.z * 10.0))
	var kind := variant_kind(d, index)
	var root := Props.place(parent, kind, pos, rot_y)
	root.set_meta("prop_id", int(d.id))
	root.set_meta("prop_key", d.key)
	root.set_meta("variant", index)
	if d.has("loot") and rng != null:
		_add_loot(root, d, kind, rng, out_containers, rare_mult)
	return root

static func _add_loot(root: Node3D, d: Dictionary, kind: String, rng: RandomNumberGenerator, out: Array, rare_mult: float) -> void:
	var mi := root.get_child(0) as MeshInstance3D
	var box: AABB = mi.mesh.get_aabb()
	var n := int(d.loot.compartments)
	for i in n:
		var lc := LootContainer.new()
		var label: String = d.loot.label if n == 1 else "%s %d" % [d.loot.label, n - i]
		lc.setup(label, d.loot.table, rng, rare_mult)
		lc.locked = bool(d.loot.locked)
		lc.hidden = bool(d.loot.hidden)
		if n == 1:
			lc.prop_mesh = mi
			lc.looted_kind = _looted_kind(kind)
		root.add_child(lc)
		var slice := box.size.y / n
		var size := Vector3(box.size.x + 0.1, slice, box.size.z + 0.1)
		var center := box.get_center()
		center.y = box.position.y + slice * (i + 0.5)
		Interactables.add_trigger_box(lc, size, center)
		out.append(lc)

static func _looted_kind(kind: String) -> String:
	if kind.contains("open") or kind.contains("break"):
		return ""
	return kind + ("," if kind.contains("#") else "#") + "open"

## Problems with one variant, as readable strings. Used by the tests and the prop browser.
static func check(d: Dictionary, index: int) -> Array:
	var issues: Array = []
	var kind := variant_kind(d, index)
	var e := Props.entry(kind)
	if Props.unknown.has(kind.get_slice("#", 0)):
		issues.append("no model")
		return issues
	var mesh: ArrayMesh = e.mesh
	if mesh.get_surface_count() == 0:
		issues.append("empty mesh")
		return issues
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_name(i)
		# A textured model brings its own material; its surfaces are not Mats keys.
		if not e.has("textured") and not Mats.DEFS.has(m) and not Mats.EMISSIVE.has(m):
			issues.append("unknown material %s" % m)
	var box := mesh.get_aabb()
	if box.size.x > 40.0 or box.size.y > 40.0 or box.size.z > 40.0:
		issues.append("oversized bounds %s" % box.size)
	if box.get_longest_axis_size() < 0.05:
		issues.append("tiny bounds %s" % box.size)
	# Measured from the floor: mounds and caches are partly sunk below it on purpose.
	var h := float(d.height)
	var top := box.position.y + box.size.y
	if index == 0 and h > 0.0 and absf(top - h) / h > HEIGHT_TOLERANCE:
		issues.append("height %.2f m, catalog says %.2f m" % [top, h])
	for c in e.cols:
		var s: Vector3 = c[1]
		if s.x <= 0.0 or s.y <= 0.0 or s.z <= 0.0:
			issues.append("invalid collision box %s" % s)
	if e.cols.is_empty() and d.gameplay in ["hard_cover", "partial_cover", "soft_cover", "obstacle", "destructible"]:
		issues.append("%s prop has no collision" % d.gameplay)
	return issues
