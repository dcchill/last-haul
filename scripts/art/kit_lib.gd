@tool
class_name KitLib
extends RefCounted
## Enhanced Stylized Realism architecture modules and props: data/kit.json (written by
## tools/kit/blender) names each GLB, its collision boxes, surface and lamps. Library
## materials are applied by name, so a GLB carries no textures of its own; adapted
## third-party props keep theirs. Nothing here touches existing maps or prop keys.
##
## `options` for instance(), merge() and material_for():
##   variant: wear variant for every library material that doesn't fix one ("dirty")
##   wear:    wear variant that also replaces light wear a module fixes (clean, aged,
##            dirty), for a whole area at one level of neglect ("abandoned")
##   swap:    {key: key} colour or family changes, applied before the variant
##   solid:   false leaves out collision (dressing an existing shell)
##   lights:  false leaves out the fixture's lamp
##   shadows: true lets the fixture's lamp cast shadows

const INDEX := "res://data/kit.json"

static var _index: Dictionary = {}
static var _meshes: Dictionary = {}

static func index() -> Dictionary:
	if _index.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
		if parsed is Dictionary:
			_index = parsed
		else:
			push_error("KitLib: cannot read " + INDEX)
	return _index

static func has(name: String) -> bool:
	return index().has(name)

static func entry(name: String) -> Dictionary:
	if not index().has(name):
		push_error("KitLib: unknown module " + name)
	return index().get(name, {})

static func size_of(name: String) -> Vector3:
	return _v3(entry(name).max) - _v3(entry(name).min)

## The material a surface named `key` takes under `options`; null keeps the imported one.
static func material_for(key: String, projection: int, options: Dictionary) -> Material:
	var resolved: String = options.get("swap", {}).get(key, key)
	if PbrLib.is_key(resolved):
		resolved = worn(resolved, options.get("wear", ""))
		var variant: String = options.get("variant", "")
		if variant != "" and variant != "clean" and not "@" in resolved:
			resolved += "@" + variant
		return PbrLib.get_mat(resolved, projection as PbrLib.Mapping)
	if Mats.EMISSIVE.has(resolved):
		return Mats.still(resolved)
	return null

## Variants a `wear` option may replace: light wear baked into a module. Specific states
## (damaged, rusted, contaminated...) are a choice of the modeller and are kept.
const LIGHT_WEAR := ["clean", "aged", "dirty"]

## `key` with its light wear raised to `wear` ("" leaves it alone).
static func worn(key: String, wear: String) -> String:
	if wear == "" or not PbrLib.is_key(key):
		return key
	var halves := key.split("@")
	if halves.size() > 1 and not halves[1] in LIGHT_WEAR:
		return key
	return halves[0] if wear == "clean" else halves[0] + "@" + wear

static func projection_of(name: String) -> int:
	var e := entry(name)
	if e.group == "prop" or e.get("projection", "") == "uv":
		return PbrLib.Mapping.UV
	return PbrLib.Mapping.WORLD

## [mesh, transform] of every mesh in the module's GLB.
static func meshes(name: String) -> Array:
	if not _meshes.has(name):
		var out: Array = []
		var scene := load(entry(name).path) as PackedScene
		if scene == null:
			push_error("KitLib: no model for " + name)
			return out
		var root := scene.instantiate()
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var t := Transform3D.IDENTITY
			var n: Node = mi
			while n != root and n is Node3D:
				t = (n as Node3D).transform * t
				n = n.get_parent()
			out.append([mi.mesh, t, String(mi.name)])
		root.free()
		_meshes[name] = out
	return _meshes[name]

## One module as its own node: meshes (keeping their imported LODs), collision and lamps.
static func instance(name: String, options: Dictionary = {}) -> Node3D:
	var e := entry(name)
	var root := Node3D.new()
	root.name = name
	var projection := projection_of(name)
	var reach := PropBatch.vis_range(AABB(_v3(e.min), size_of(name)))
	for part in meshes(name):
		var mi := MeshInstance3D.new()
		mi.name = part[2]
		mi.mesh = part[0]
		mi.transform = part[1]
		for i in mi.mesh.get_surface_count():
			var src: Material = mi.mesh.surface_get_material(i)
			var m := material_for(src.resource_name if src != null else "", projection, options)
			if m != null:
				mi.set_surface_override_material(i, m)
		if reach > 0.0 and e.group == "prop":
			mi.visibility_range_end = reach
			mi.visibility_range_end_margin = 5.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mi.set_instance_shader_parameter("floor_y", float(options.get("floor_y", 0.0)))
		root.add_child(mi)
	if options.get("solid", true):
		var body := _body(e.surface, float(e.pen))
		_add_boxes(body, e.boxes, Transform3D.IDENTITY)
		if body.get_child_count() > 0:
			root.add_child(body)
		else:
			body.free()
	if options.get("lights", true):
		for l in e.get("lights", []):
			root.add_child(_lamp(l, Transform3D.IDENTITY, options))
	return root

## Many static modules as one node: a mesh surface per material, one body per surface
## type. `items` are [name, transform, options]. This is how a room's kit pieces should
## be placed; separate instances cost a draw call per module and material.
static func merge(items: Array, floor_y := 0.0) -> Node3D:
	var root := Node3D.new()
	var tools := {}      # material -> SurfaceTool
	var bodies := {}     # "surface|pen" -> StaticBody3D
	for item in items:
		var name: String = item[0]
		var xf: Transform3D = item[1]
		var options: Dictionary = item[2] if item.size() > 2 else {}
		var e := entry(name)
		var projection := projection_of(name)
		for part in meshes(name):
			var mesh: Mesh = part[0]
			for i in mesh.get_surface_count():
				var src: Material = mesh.surface_get_material(i)
				var m := material_for(src.resource_name if src != null else "", projection, options)
				if m == null:
					m = src
				if not tools.has(m):
					tools[m] = SurfaceTool.new()
				(tools[m] as SurfaceTool).append_from(mesh, i, xf * (part[1] as Transform3D))
		if options.get("solid", true) and not e.boxes.is_empty():
			var key := "%s|%s" % [e.surface, e.pen]
			if not bodies.has(key):
				bodies[key] = _body(e.surface, float(e.pen))
				root.add_child(bodies[key])
			_add_boxes(bodies[key], e.boxes, xf)
		if options.get("lights", true):
			for l in e.get("lights", []):
				root.add_child(_lamp(l, xf, options))
	var combined := ArrayMesh.new()
	for m: Material in tools:
		(tools[m] as SurfaceTool).commit(combined)
		combined.surface_set_material(combined.get_surface_count() - 1, m)
	var mi := MeshInstance3D.new()
	mi.name = "Merged"
	mi.mesh = combined
	mi.set_instance_shader_parameter("floor_y", floor_y)
	root.add_child(mi)
	return root

static func _body(surface: String, pen: float) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.set_meta("surface", surface)
	sb.set_meta("pen_resist", pen)
	sb.set_meta("thickness", 0.1)
	return sb

## A stretched module (scale in `xf`) gets boxes of the stretched size.
static func _add_boxes(body: StaticBody3D, boxes: Array, xf: Transform3D) -> void:
	var cols: Array = []
	for b in boxes:
		cols.append([_v3(b[0]), _v3(b[1])])
	Zone.add_boxes(body, cols, xf)

static func _lamp(l: Dictionary, xf: Transform3D, options: Dictionary) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = xf * _v3(l.pos)
	light.light_color = Color(String(l.colour))
	light.light_energy = float(l.energy)
	light.omni_range = float(l.range)
	light.shadow_enabled = bool(options.get("shadows", false))
	light.distance_fade_enabled = true
	light.distance_fade_begin = 35.0
	light.distance_fade_length = 10.0
	return light

static func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))
