@tool
class_name ArchPart
extends RefCounted
## A component definition resolved to real dimensions: the sockets, collision volumes and
## kit inserts of one particular wall length, height, opening set and so on. Parts are
## cheap logical objects; geometry is built on demand (mesh()) and cached per definition
## and parameter set, so a hundred identical walls share one buffer.

var def: ArchComponent
var params := {}
## Seeds the choice of material variant and colour. 0 until an assembly places the part.
var seed := 0
var size := Vector3.ZERO
var sockets := {}
## ArchPrism in part space. Empty for decorative parts.
var prisms: Array = []
## [kit module name, Transform3D in part space] for handcrafted pieces inside a hybrid.
var inserts: Array = []
var errors := PackedStringArray()

static var _mesh_cache := {}

func id() -> String:
	return def.id

func category() -> String:
	return def.category

func has_socket(sid: String) -> bool:
	return sockets.has(sid)

func socket(sid: String) -> ArchSocket:
	return sockets.get(sid)

func fail(msg: String) -> void:
	errors.append("%s: %s" % [def.id, msg])

func is_valid() -> bool:
	return errors.is_empty()

func yaw_allowed(yaw_deg: float) -> bool:
	if def.free_rotation:
		return true
	var m := fposmod(yaw_deg, def.snap_deg)
	return minf(m, def.snap_deg - m) < 0.5

## The generated geometry (empty for handcrafted parts, which come from the kit).
func mesh() -> ArchMeshBuf:
	var key := def.id + str(params)
	if is_seeded():
		key += "#" + str(seed)
	if not _mesh_cache.has(key):
		var buf := ArchMeshBuf.new()
		if def.generator != "kit":
			ArchGeom.build_mesh(self, buf)
		_mesh_cache[key] = buf
	return _mesh_cache[key]

## True when the generated faces depend on the part's seed (overlays, damage): such parts
## cannot share a mesh buffer with parts of another seed.
func is_seeded() -> bool:
	return str(params.get("finish", "")) not in ["", "clean"] or float(params.get("damage", 0.0)) > 0.0

## The finish row (family, colour, variant, overlays) this part uses, {} for none. "auto"
## draws a row from the pool of the definition's finish set with the part's seed.
func finish_row() -> Dictionary:
	var set_name: String = def.materials.get("finish_set", "")
	var want: String = str(params.get("finish", ""))
	if set_name == "" or want == "" or want == "clean":
		return {}
	var rows := ArchCatalog.finishes_of(set_name)
	if want == "auto":
		var pool: Array = def.materials.get("finish_pool", rows.keys())
		if pool.is_empty():
			return {}
		want = pool[_pick(pool.size(), "finish")]
	return rows.get(want, {})

## The PBR key for a material slot. `variant` and `colour` in the parameters, or "auto"
## to draw from the definition's pools with this part's seed, give variation without a
## new mesh: the materials are shared across every part that draws the same key.
func material_key(slot: String) -> String:
	var mats: Dictionary = def.materials
	var override: Dictionary = params.get("materials", {})
	var key: String = override.get(slot, mats.get(slot, mats.get("surface", "pbr_concrete_grey")))
	if slot.begins_with("overlay_"):
		for ov: Dictionary in finish_row().get("overlays", []):
			if "overlay_" + String(ov.kind) == slot:
				return String(ov.mat)
	var spec := PbrLib.parse(key)
	if spec.is_empty() or not slot in mats.get("varies", ["surface", "floor"]):
		return key
	var colour: String = spec.colour
	var variant: String = spec.variant
	var want_c: String = params.get("colour", "")
	var want_v: String = params.get("variant", "")
	var colours: Array = mats.get("colours", [])
	var variants: Array = mats.get("variants", [])
	if want_c == "auto" and not colours.is_empty():
		colour = colours[_pick(colours.size(), "colour")]
	elif want_c != "" and want_c != "auto":
		colour = want_c
	if want_v == "auto" and not variants.is_empty():
		variant = variants[_pick(variants.size(), "variant")]
	elif want_v != "" and want_v != "auto":
		variant = want_v
	var family: String = spec.family
	var row := finish_row()
	if not row.is_empty() and slot in mats.get("varies", ["surface", "floor"]):
		family = String(row.get("family", family))
		colour = String(row.get("colour", colour if PbrLib.data().families[family].colours.has(colour) else ""))
		variant = String(row.get("variant", variant))
	if not PbrLib.data().families[family].colours.has(colour):
		colour = PbrLib.data().families[family].colours.keys()[0] if family != spec.family else spec.colour
	return PbrLib.key_of(family, colour, variant)

func _pick(n: int, salt: String) -> int:
	return posmod(hash([seed, salt, def.id]), n)
