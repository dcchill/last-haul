class_name PbrRemat
extends RefCounted
## Rematerials code-built props and shells onto the PBR library by material key
## (data/pbr_remat.json), with one wear level for the whole area. Geometry, collision and
## gameplay setup are untouched; keys with no PBR equivalent (screens, lights, labels,
## paper, glass) keep their own material. This is the "rework before replace" step of the
## transition plan for props that are low-poly already but carry PSX colour textures.

const DATA := "res://data/pbr_remat.json"

static var _keys: Dictionary = {}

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
