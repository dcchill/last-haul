@tool
class_name BuildModels
extends RefCounted
## Models for buildables. Most reuse catalog props (Props.entry); a few small pieces that
## have no prop are drawn here with MeshKit and the shared materials. Surfaces are named by
## material key, which is how a variant swaps one material for another without copying a mesh.
## Objects face +Z. Wall objects have their origin on the wall plane, ceiling objects on the ceiling.

const CUSTOM := ["gunsmith_1", "gunsmith_2", "gunsmith_3", "work_table", "field_case", "desk_lamp", "wall_shelf", "wall_poster", "rug", "personal_computer", "ceiling_light"]

static var _cache: Dictionary = {}
static var _mats: Dictionary = {}

## Per-surface materials for a variant, shared by every piece, ghost and preview with that look.
static func variant_materials(def_id: String, variant: String) -> Array:
	var key := def_id + "|" + variant
	if _mats.has(key):
		return _mats[key]
	var def := BuildDefs.buildable(def_id)
	var mesh: ArrayMesh = for_def(def).mesh
	var over: Dictionary = BuildDefs.variants(def).get(variant, {}).get("overrides", {})
	var out: Array = []
	for s in mesh.get_surface_count():
		var surf := mesh.surface_get_name(s)
		out.append(Mats.get_mat(String(over[surf])) if over.has(surf) else mesh.surface_get_material(s))
	_mats[key] = out
	return out

static func has(name: String) -> bool:
	return name in CUSTOM

## The catalog prop kind a model entry uses, with its variant ops, e.g. "scavenger_workbench".
static func prop_kind(model: Dictionary) -> String:
	if model.has("kind"):
		return String(model.kind)
	var d := PropRegistry.def(String(model.prop))
	return PropRegistry.variant_kind(d, 0) if not d.is_empty() else ""

## {"mesh": ArrayMesh, "cols": [[centre, size], ...]} for a buildable's model.
static func for_def(def: Dictionary) -> Dictionary:
	var m: Dictionary = def.model
	if m.has("custom"):
		return entry(String(m.custom))
	var key := "prop:" + prop_kind(m)
	if not _cache.has(key):
		var e := Props.entry(prop_kind(m))
		var cols: Array = []
		for c in e.cols:
			cols.append([c[0], c[1]])
		if cols.is_empty():
			var a: AABB = e.mesh.get_aabb()
			cols.append([a.get_center(), a.size])
		_cache[key] = {"mesh": e.mesh, "cols": cols}
	return _cache[key]

static func entry(name: String) -> Dictionary:
	if not _cache.has(name):
		var mk := MeshKit.new()
		var cols: Array = []
		match name:
			"gunsmith_1", "gunsmith_2", "gunsmith_3":
				preload("res://scripts/gunsmith/dressing.gd").kit(mk, int(name.right(1)))
				cols.append([Vector3(0,.42,0), Vector3(2,.84,.87)])
				cols.append([Vector3(0,1.24,-.402), Vector3(2,.8,.06)])
			"work_table", "field_case":
				mk.box("wood", Vector3(0, 0.74, 0), Vector3(1.6, 0.05, 0.9), 0.01)
				for x in [-0.72, 0.72]:
					for z in [-0.38, 0.38]:
						mk.box("wood_dark", Vector3(x, 0.36, z), Vector3(0.06, 0.72, 0.06))
				mk.box("wood_dark", Vector3(0, 0.16, 0.38), Vector3(1.38, 0.05, 0.04))
				mk.box("wood_dark", Vector3(0, 0.16, -0.38), Vector3(1.38, 0.05, 0.04))
				cols.append([Vector3(0, 0.38, 0), Vector3(1.6, 0.76, 0.9)])
				if name == "field_case":
					preload("res://scripts/build/field_case_art.gd").assemble(mk, cols)
			"desk_lamp":
				mk.cyl("metal_olive", Vector3(0, 0.015, 0), 0.09, 0.03, 12)
				mk.tube("steel_dark", Vector3(0, 0.03, 0), Vector3(0.03, 0.30, 0), 0.012, 0.012, 6)
				mk.cyl("metal_olive", Vector3(0.03, 0.34, 0.03), 0.075, 0.07, 12)
				mk.sphere("light_warm", Vector3(0.03, 0.31, 0.03), Vector3(0.035, 0.035, 0.035))
				cols.append([Vector3(0, 0.21, 0), Vector3(0.2, 0.42, 0.2)])
			"wall_shelf":
				mk.box("wood", Vector3(0, 0.04, 0.13), Vector3(1.2, 0.04, 0.26), 0.005)
				for x in [-0.45, 0.45]:
					mk.box("steel_dark", Vector3(x, 0.01, 0.11), Vector3(0.03, 0.02, 0.22))
					mk.box("steel_dark", Vector3(x, 0.03, 0.006), Vector3(0.03, 0.06, 0.012))
				cols.append([Vector3(0, 0.04, 0.13), Vector3(1.2, 0.08, 0.26)])
			"wall_poster":
				mk.box("paper", Vector3(0, 0.425, 0.01), Vector3(0.6, 0.85, 0.01))
				for p in [Vector3(-0.28, 0.82, 0.016), Vector3(0.28, 0.82, 0.016), Vector3(-0.28, 0.03, 0.016), Vector3(0.28, 0.03, 0.016)]:
					mk.box("steel", p, Vector3(0.025, 0.025, 0.008))
			"rug":
				mk.box("fabric_olive", Vector3(0, 0.0075, 0), Vector3(2.0, 0.015, 1.4))
				mk.box("fabric_tan", Vector3(0, 0.0085, 0), Vector3(1.7, 0.015, 1.1))
			"personal_computer":
				mk.box("steel_dark", Vector3(-0.05, 0.015, -0.08), Vector3(0.2, 0.03, 0.16))
				mk.box("steel_dark", Vector3(-0.05, 0.12, -0.1), Vector3(0.05, 0.2, 0.04))
				mk.box("polymer_tan", Vector3(-0.05, 0.31, -0.1), Vector3(0.4, 0.28, 0.07), 0.01)
				mk.box("screen", Vector3(-0.05, 0.31, -0.062), Vector3(0.35, 0.23, 0.006))
				mk.box("plastic_grey", Vector3(-0.05, 0.012, 0.12), Vector3(0.38, 0.024, 0.13), 0.004)
				mk.box("polymer_tan", Vector3(0.18, 0.15, 0.0), Vector3(0.14, 0.30, 0.34), 0.008)
				mk.box("light_green", Vector3(0.18, 0.27, 0.172), Vector3(0.02, 0.012, 0.004))
				cols.append([Vector3(0, 0.22, 0), Vector3(0.5, 0.44, 0.4)])
			"ceiling_light":
				mk.box("steel_dark", Vector3(0, -0.012, 0), Vector3(0.4, 0.024, 0.4), 0.004)
				mk.cyl("steel_dark", Vector3(0, -0.07, 0), 0.07, 0.09, 10)
				mk.sphere("light_warm", Vector3(0, -0.13, 0), Vector3(0.075, 0.075, 0.075))
				for a in 4:
					var ang := TAU * a / 4.0 + PI * 0.25
					mk.tube("steel", Vector3(cos(ang) * 0.12, -0.03, sin(ang) * 0.12), Vector3(cos(ang) * 0.08, -0.2, sin(ang) * 0.08), 0.006, 0.006, 5)
			_:
				push_warning("BuildModels: unknown model %s" % name)
		_cache[name] = {"mesh": mk.build(), "cols": cols}
	return _cache[name]
