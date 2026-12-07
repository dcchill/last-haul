@tool
class_name ArchCatalog
extends RefCounted
## Loads data/arch/catalog.json into ArchComponent resources and turns a definition plus
## parameters into an ArchPart. The JSON is the discovery format for people and tools;
## ArchComponent is the in-engine resource; ArchPart is a resolved instance.

const PATH := "res://data/arch/catalog.json"
const CATEGORIES := ["wall", "corner", "junction", "tee", "partition", "floor", "ceiling", "column", "beam", "door", "window", "trim", "light",
		"foundation", "support", "stair", "landing", "railing", "detail", "duct", "cable", "panel", "hvac", "pipe"]
const GROUPS := ["structural", "wall", "opening", "floor_ceiling", "stair", "detail", "infrastructure"]
const AUTHORED := "res://data/arch/authored/"
const CREATIONS := ["handcrafted", "procedural", "hybrid"]

static var _doc: Dictionary = {}
static var _defs: Dictionary = {}
static var _authored: Dictionary = {}

static func document() -> Dictionary:
	if _doc.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_doc = parsed
			_merge_authored()
			for c: Dictionary in _doc.components:
				var def := from_dict(c)
				_defs[def.id] = def
		else:
			push_error("ArchCatalog: cannot read " + PATH)
	return _doc

static func reload() -> void:
	_doc = {}
	_authored = {}
	_defs = {}
	ArchGeom.clear_registry()

## Drop-in files: every *.json in data/arch/authored/ may add `components`, `assemblies`,
## `socket_kinds`, `finishes` and `generators`. This is how a
## component is authored without touching the engine or the Python catalog.
static func _merge_authored() -> void:
	var dir := DirAccess.open(AUTHORED)
	if dir == null:
		return
	var files := Array(dir.get_files()).filter(func(f: String): return f.ends_with(".json"))
	files.sort()
	for f: String in files:
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(AUTHORED + f))
		if not parsed is Dictionary:
			push_error("ArchCatalog: cannot read " + AUTHORED + f)
			continue
		for c: Dictionary in parsed.get("components", []):
			c["_authored"] = f
			_authored[String(c.id)] = f
			_doc.components.append(c)
		for a: Dictionary in parsed.get("assemblies", []):
			a["_authored"] = f
			_doc.assemblies.append(a)
		for key in ["socket_kinds", "finishes", "generators"]:
			var src: Dictionary = parsed.get(key, {})
			if not _doc.has(key):
				_doc[key] = {}
			for k in src:
				if key == "finishes":
					_doc.finishes[k] = _doc.finishes.get(k, {})
					_doc.finishes[k].merge(src[k], true)
				else:
					_doc[key][k] = src[k]

static func ids() -> Array:
	document()
	return _defs.keys()

## Components that came from drop-in files in data/arch/authored/: id -> file name. They have
## no exported .tres unless their author runs tools/arch/export_resources.tscn.
static func authored_ids() -> Dictionary:
	document()
	return _authored

static func has(id: String) -> bool:
	document()
	return _defs.has(id)

static func get_def(id: String) -> ArchComponent:
	document()
	if not _defs.has(id):
		push_error("ArchCatalog: unknown component " + id)
		return null
	return _defs[id]

## Components offered by an architectural kit; every kit includes the shared one.
static func by_kit(kit: String) -> Array:
	document()
	return _defs.values().filter(func(d: ArchComponent): return d.kits.has(kit) or (kit != "shared" and d.kits.has("shared")))

static func by_group(group: String) -> Array:
	document()
	return _defs.values().filter(func(d: ArchComponent): return d.group == group)

static func kit_names() -> Array:
	return document().get("kits", {}).keys()

static func assemblies() -> Array:
	return document().get("assemblies", [])

static func assembly_def(id: String) -> Dictionary:
	for a: Dictionary in assemblies():
		if a.id == id:
			return a
	return {}

static func finishes_of(set_name: String) -> Dictionary:
	return document().get("finishes", {}).get(set_name, {})

static func by_category(category: String) -> Array:
	document()
	return _defs.values().filter(func(d: ArchComponent): return d.category == category)

static func from_dict(c: Dictionary) -> ArchComponent:
	var def := ArchComponent.new()
	def.id = c.id
	def.display_name = c.get("name", c.id)
	def.description = c.get("description", "")
	def.category = c.category
	def.creation = c.creation
	def.generator = c.get("generator", "")
	def.kit = c.get("kit", "")
	def.params = c.get("params", {}).duplicate(true)
	def.ranges = c.get("ranges", {}).duplicate(true)
	def.materials = c.get("materials", {}).duplicate(true)
	def.snap_deg = float(c.get("rotation", {}).get("snap_deg", 90.0))
	def.free_rotation = bool(c.get("rotation", {}).get("free", false))
	def.tags = PackedStringArray(c.get("tags", []))
	def.only_categories = PackedStringArray(c.get("only_categories", []))
	def.inserts = c.get("inserts", [])
	def.group = c.get("group", "")
	def.kits = PackedStringArray(c.get("kits", []))
	def.source = c.get("source", "")
	for s in c.get("sockets", []):
		def.sockets.append(ArchSocket.from_dict(s))
	if def.kit != "" and KitLib.has(def.kit):
		def.size = KitLib.size_of(def.kit)
		for b in KitLib.entry(def.kit).get("boxes", []):
			def.boxes.append([ArchSocket._v3(b[0]), ArchSocket._v3(b[1])])
	return def

## A resolved part. `overrides` replaces parameters of the definition; an unknown name or
## a value outside its range is recorded in part.errors rather than raised.
static func make_part(id: String, overrides := {}, seed := 0) -> ArchPart:
	var part := ArchPart.new()
	part.def = get_def(id)
	part.seed = seed
	if part.def == null:
		part.def = ArchComponent.new()
		part.def.id = id
		part.fail("unknown component")
		return part
	part.params = part.def.params.duplicate(true)
	for k: String in overrides:
		if not part.def.params.has(k):
			part.fail("unknown parameter '%s'" % k)
			continue
		part.params[k] = overrides[k]
	for k: String in part.def.ranges:
		if not part.params.has(k):
			continue
		var v = part.params[k]
		var r: Array = part.def.ranges[k]
		if v is float or v is int:
			if v < float(r[0]) - 1e-6 or v > float(r[1]) + 1e-6:
				part.fail("%s = %s outside [%s, %s]" % [k, v, r[0], r[1]])
	if part.def.creation == "hybrid":
		pass
	ArchGeom.resolve(part)
	return part

## Consistency problems of the catalog itself, empty when it is sound.
static func check() -> PackedStringArray:
	var errs := PackedStringArray()
	document()
	var seen := {}
	for c: Dictionary in _doc.components:
		var id: String = c.get("id", "")
		if id == "" or seen.has(id):
			errs.append("duplicate or empty id '%s'" % id)
		seen[id] = true
		if not c.get("category", "") in CATEGORIES:
			errs.append("%s: unknown category '%s'" % [id, c.get("category", "")])
		if not c.get("creation", "") in CREATIONS:
			errs.append("%s: unknown creation type" % id)
		if not c.get("generator", "") in _doc.generators:
			errs.append("%s: unknown generator" % id)
		if c.get("creation") == "handcrafted":
			if not KitLib.has(c.get("kit", "")):
				errs.append("%s: kit module '%s' is not in data/kit.json" % [id, c.get("kit", "")])
			for s: Dictionary in c.get("sockets", []):
				if not ArchRules.has_kind(s.kind):
					errs.append("%s: socket %s has unknown kind %s" % [id, s.id, s.kind])
				if absf(ArchSocket._v3(s.normal).length() - 1.0) > 1e-3:
					errs.append("%s: socket %s normal is not a unit vector" % [id, s.id])
		else:
			for k: String in c.get("ranges", {}):
				var d = c.params.get(k)
				if d is float and (d < c.ranges[k][0] - 1e-6 or d > c.ranges[k][1] + 1e-6):
					errs.append("%s: default %s outside its range" % [id, k])
		for slot: String in c.get("materials", {}):
			var m = c.materials[slot]
			if m is String and m.begins_with("pbr_") and PbrLib.parse(m).is_empty():
				errs.append("%s: material '%s' is not in the library" % [id, m])
	errs.append_array(ArchRules.check_table())
	for a: Dictionary in _doc.get("assemblies", []):
		var keys := {}
		for p: Dictionary in a.parts:
			if not seen.has(p.comp):
				errs.append("assembly %s uses unknown component %s" % [a.id, p.comp])
			keys[p.key] = true
		for p: Dictionary in a.parts:
			if p.has("snap") and not keys.has(p.snap.to):
				errs.append("assembly %s: %s snaps to unknown part %s" % [a.id, p.key, p.snap.to])
	return errs
