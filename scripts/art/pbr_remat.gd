class_name PbrRemat
extends RefCounted
## Rematerials code-built props and shells onto the PBR library by material key
## (data/pbr_remat.json), with one wear level for the whole area. Geometry, collision and
## gameplay setup are untouched; keys with no PBR equivalent (screens, lights, labels,
## paper, glass) keep their own material. This is the "rework before replace" step of the
## transition plan for props that are low-poly already but carry PSX colour textures.

const DATA := "res://data/pbr_remat.json"

static var _keys: Dictionary = {}

# Additional matches only for props. Architecture and animated foliage retain
# their existing shaders. Keep names intact for variant operations and tests.
const PROP_KEYS := {
	"palette": "pbr_plastic_white", "paper": "pbr_paper_offwhite",
	"cardboard": "pbr_paper_kraft", "canvas": "pbr_fabric_tan",
	"fabric_olive": "pbr_fabric_olive", "mattress": "pbr_fabric_white",
	"tarp_olive": "pbr_fabric_olive", "sandbag": "pbr_fabric_tan",
	"polymer_tan": "pbr_plastic_beige", "police_blue": "pbr_metal_painted_blue",
	"paint_white": "pbr_metal_painted_white", "medical_red": "pbr_plastic_red",
	"concrete_white": "pbr_concrete_light", "sidewalk": "pbr_concrete",
	"brick": "pbr_brick", "gravel": "pbr_gravel", "asphalt": "pbr_asphalt",
	"dirt": "pbr_soil", "char": "pbr_wood_char",
	"glass": "pbr_glass_clear", "glass_blue": "pbr_glass_smoked",
	"glass_dirty": "pbr_glass_clear@dirty",
}

static var _prop_tables: Dictionary = {}

static func prop_table(wear := "") -> Dictionary:
	if not _prop_tables.has(wear):
		var mapped := table(wear)
		for k: String in PROP_KEYS:
			mapped[k] = KitLib.worn(PROP_KEYS[k], wear)
		_prop_tables[wear] = mapped
	return _prop_tables[wear]

static func prop_wear(kind: String) -> String:
	var ops := kind.get_slice("#", 1).split(",")
	if "abandoned" in ops:
		return "abandoned"
	if "damaged" in ops or "crush" in ops or "break" in ops:
		return "damaged"
	if "rust" in ops:
		return "weathered"
	if "worn" in ops:
		return "aged"
	return ""

static func dress_prop(mesh: ArrayMesh, kind: String) -> void:
	var mapped := prop_table(prop_wear(kind))
	for i in mesh.get_surface_count():
		var k := mesh.surface_get_name(i)
		if mapped.has(k):
			mesh.surface_set_material(i, PbrLib.get_mat(mapped[k], PbrLib.Mapping.OBJECT))


static func keys() -> Dictionary:
	if _keys.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if parsed is Dictionary:
			_keys = parsed.keys
		else:
			push_error("PbrRemat: cannot read " + DATA)
	return _keys

## The key a legacy material takes at `wear`; unmapped keys come back unchanged.
static func key(legacy: String, wear := "") -> String:
	if PbrLib.is_key(legacy):
		return KitLib.worn(legacy, wear)
	var mapped: String = keys().get(legacy, "")
	if mapped == "":
		return legacy
	return KitLib.worn(mapped, wear)

## {legacy: pbr} for every mapped key at `wear`, for MeshKit.add_mesh's rename.
static func table(wear := "") -> Dictionary:
	var out := {}
	for k: String in keys():
		out[k] = key(k, wear)
	return out

## Overrides the materials of every mesh under `node` whose surfaces are named by key.
## Overrides already set are cleared first, so a mesh swapped since (a looted model) is
## matched again.
static func apply(node: Node, wear := "") -> void:
	var found: Array = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		found.append(node)
	for mi: MeshInstance3D in found:
		var m := mi.mesh as ArrayMesh
		if m == null:
			continue
		for i in m.get_surface_count():
			var k := key(m.surface_get_name(i), wear)
			mi.set_surface_override_material(i, Mats.still(k) if k != m.surface_get_name(i) else null)
