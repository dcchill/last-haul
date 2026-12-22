class_name BuildDefs
extends RefCounted
## Immutable bunker-construction definitions: buildables, interior finishes and rooms,
## loaded from data/build/*.json plus any drop-in file in data/build/authored/.
## Definitions know nothing about placed instances. See Documentation/development/Bunker Construction.

const DIR := "res://data/build/"
const AUTHORED_DIR := "res://data/build/authored/"
const METHODS := ["raw", "components", "blueprint", "restoration", "purchase_only", "upgrade_only"]
const PLACE_CATEGORIES := ["functional", "decorative", "surface_mounted", "floor_covering"]
const SURFACES := ["floor", "wall", "ceiling", "support"]
const SURFACE_CATEGORIES := ["wall", "floor", "ceiling"]
const DOOR_HEIGHT := 2.4
const DEFAULT_FINISH := "bare_concrete"

static var _loaded := false
static var _buildables: Dictionary = {}
static var _categories: Array = []
static var _finishes: Dictionary = {}
static var _rooms: Dictionary = {}
static var _surfaces: Dictionary = {}
static var _errors: Array = []

static func refresh() -> void:
	_loaded = false
	_ensure()

static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	_buildables = {}
	_finishes = {}
	_rooms = {}
	_surfaces = {}
	_errors = []
	var main := _read(DIR + "buildables.json", 4)
	_categories = main.get("categories", [])
	_merge(_buildables, main.get("buildables", {}), "buildables.json")
	var dir := DirAccess.open(AUTHORED_DIR)
	if dir != null:
		var files := Array(dir.get_files()).filter(func(f): return f.ends_with(".json"))
		files.sort()
		for f in files:
			var extra := _read(AUTHORED_DIR + f, 4)
			_merge(_buildables, extra.get("buildables", {}), f)
	_merge(_finishes, _read(DIR + "finishes.json", 4).get("finishes", {}), "finishes.json")
	var rooms := _read(DIR + "rooms.json", 4)
	_build_rooms(rooms)

static func _merge(into: Dictionary, add: Dictionary, source: String) -> void:
	for id in add:
		if into.has(id):
			_errors.append("%s: duplicate id '%s'" % [source, id])
			continue
		var d: Dictionary = add[id]
		d["id"] = id
		into[id] = d

## Reads a JSON file and reports duplicate keys at `key_indent` spaces, which JSON parsing hides.
static func _read(path: String, key_indent: int) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_errors.append("%s: missing or invalid JSON" % path)
		return {}
	var re := RegEx.create_from_string("(?m)^" + " ".repeat(key_indent) + "\"([A-Za-z0-9_]+)\": \\{")
	var seen := {}
	for m in re.search_all(text):
		var k := m.get_string(1)
		if seen.has(k):
			_errors.append("%s: duplicate key '%s'" % [path.get_file(), k])
		seen[k] = true
	return parsed

# ------------------------------------------------------------------ lookups

static func errors() -> Array:
	_ensure()
	return _errors

static func categories() -> Array:
	_ensure()
	return _categories

static func buildable_ids() -> Array:
	_ensure()
	var ids := _buildables.keys()
	ids.sort()
	return ids

static func has_buildable(id: String) -> bool:
	_ensure()
	return _buildables.has(id)

static func buildable(id: String) -> Dictionary:
	_ensure()
	return _buildables.get(id, {})

static func finish_ids() -> Array:
	_ensure()
	var ids := _finishes.keys()
	ids.sort()
	return ids

static func finish(id: String) -> Dictionary:
	_ensure()
	return _finishes.get(id, {})

static func room_ids() -> Array:
	_ensure()
	return _rooms.keys()

static func room(id: String) -> Dictionary:
	_ensure()
	return _rooms.get(id, {})

static func surface(id: String) -> Dictionary:
	_ensure()
	return _surfaces.get(id, {})

static func surface_ids() -> Array:
	_ensure()
	return _surfaces.keys()

## The room that contains a world position, or "".
static func room_at(p: Vector3) -> String:
	for id in room_ids():
		var r: Dictionary = room(id)
		if r.bounds.has_point(Vector2(p.x, p.z)) and p.y >= r.floor_y - 0.1 and p.y <= r.ceiling_y + 0.1:
			return id
	return ""

# ------------------------------------------------------------------ buildable accessors

## Placement settings with defaults filled in.
static func placement(def: Dictionary) -> Dictionary:
	var p: Dictionary = def.get("placement", {})
	var out := {
		"category": "functional", "surface": "floor", "footprint": [1.0, 1.0], "center": [0.0, 0.0], "height": 1.0,
		"rot_step": 15.0, "grid": 0.25, "fine": 0.02, "fine_rot": 1.0, "wall_snap": 0.0, "clearance": {}, "supports": [],
		"mounts": [], "elevation": [0.0, 0.0], "default_elevation": 0.0,
	}
	out.merge(p, true)
	return out

static func footprint(def: Dictionary) -> Vector2:
	var f: Array = placement(def).footprint
	return Vector2(float(f[0]), float(f[1]))

static func centre_offset(def: Dictionary) -> Vector2:
	var c: Array = placement(def).center
	return Vector2(float(c[0]), float(c[1]))

static func height(def: Dictionary) -> float:
	return float(placement(def).height)

static func variants(def: Dictionary) -> Dictionary:
	return def.get("variants", {})

static func default_variant(def: Dictionary) -> String:
	var v := variants(def)
	return String(v.keys()[0]) if not v.is_empty() else ""

static func capability(def: Dictionary, type: String) -> Dictionary:
	for c in def.get("capabilities", []):
		if c.get("type", "") == type:
			return c
	return {}

static func is_storage(def: Dictionary) -> bool:
	return not capability(def, "storage").is_empty()

## What building this costs, with the variant's extras. Upgrades use upgrade_cost().
static func cost(def: Dictionary, variant := "") -> Dictionary:
	var out: Dictionary = (def.get("cost", {}) as Dictionary).duplicate()
	var v: Dictionary = variants(def).get(variant, {})
	for k in v.get("cost", {}):
		out[k] = int(out.get(k, 0)) + int(v.cost[k])
	return out

static func upgrade_def(id: String) -> Dictionary:
	_ensure()
	for bid in _buildables:
		for u in _buildables[bid].get("upgrades", []):
			if u.id == id:
				var r: Dictionary = u.duplicate()
				r["source"] = bid
				return r
	return {}

## The recipe id that must be unlocked to build this, or "" when it is basic.
static func recipe_lock(def: Dictionary) -> String:
	var r: Dictionary = def.get("recipe", {})
	if bool(r.get("basic", true)):
		return ""
	return String(r.get("blueprint", def.id))

static func method_label(method: String) -> String:
	return {"raw": "Raw materials", "components": "Component assembly", "blueprint": "Blueprint", "restoration": "Restoration",
		"purchase_only": "Purchased", "upgrade_only": "Upgrade"}.get(method, method)

static func cost_text(c: Dictionary) -> String:
	var bits := []
	for id in c:
		bits.append("%d× %s" % [int(c[id]), ItemDB.display_name(id)])
	return ", ".join(PackedStringArray(bits)) if not bits.is_empty() else "none"

static func duration_text(seconds: float) -> String:
	var s := int(ceil(seconds))
	if s >= 60:
		return "%dm %02ds" % [s / 60, s % 60] if s % 60 != 0 else "%d min" % (s / 60)
	return "%d s" % s

# ------------------------------------------------------------------ rooms and surfaces

static func _build_rooms(src: Dictionary) -> void:
	var wx: Array = src.get("wall_x", [0.15, 7.85])
	var mx: Array = src.get("marker_x", [0.3, 7.85])
	var door_x := float(src.get("door_x", 7.85))
	var ids: Array = (src.get("rooms", {}) as Dictionary).keys()
	for i in ids.size():
		var id: String = ids[i]
		var s: Dictionary = src.rooms[id]
		var z: Array = s.z
		var fy := float(s.floor_y)
		var cy := float(s.ceiling_y)
		var bounds := Rect2(float(mx[0]), float(z[0]), float(mx[1]) - float(mx[0]), float(z[1]) - float(z[0]))
		var shell := Rect2(float(wx[0]), float(z[0]), float(wx[1]) - float(wx[0]), float(z[1]) - float(z[0]))
		var room := {
			"id": id, "name": s.name, "bounds": bounds, "shell": shell, "floor_y": fy, "ceiling_y": cy,
			"mount_slack": maxf(0.0, float(mx[0]) - float(wx[0])), "unlocked": bool(s.get("unlocked", false)),
			"requires": s.get("requires", {}), "marker": s.get("marker", ""), "seal": s.get("seal", ""),
			"protected": [], "surfaces": [],
		}
		var prot: Array = room.protected
		var next_id: String = String(ids[i + 1]) if i + 1 < ids.size() else ""
		if s.has("entry_door"):
			var d: Array = s.entry_door
			prot.append({"id": "entry_door", "rect": Rect2(door_x - 1.6, float(d[0]) - 0.2, 1.6, float(d[1]) - float(d[0]) + 0.4), "when_room": ""})
		if s.has("opening_north"):
			var o: Array = s.opening_north
			prot.append({"id": "opening_north", "rect": Rect2(float(o[0]) - 0.1, float(z[0]), float(o[1]) - float(o[0]) + 0.2, 1.25), "when_room": ""})
		if s.has("opening_south"):
			var o: Array = s.opening_south
			prot.append({"id": "opening_south", "rect": Rect2(float(o[0]) - 0.1, float(z[1]) - 1.25, float(o[1]) - float(o[0]) + 0.2, 1.25), "when_room": ""})
		# Walking lane through the room, reserved once the next room is open.
		if next_id != "" and s.has("opening_south"):
			var o: Array = s.opening_south
			var cx := (float(o[0]) + float(o[1])) * 0.5
			var lane_z0 := float(z[0])
			if s.has("entry_door"):
				var d: Array = s.entry_door
				var dz := (float(d[0]) + float(d[1])) * 0.5
				prot.append({"id": "lane_door", "rect": Rect2(cx - 0.45, dz - 0.45, door_x - cx + 0.45, 0.9), "when_room": next_id})
				lane_z0 = dz
			prot.append({"id": "lane_through", "rect": Rect2(cx - 0.45, lane_z0, 0.9, float(z[1]) - lane_z0), "when_room": next_id})
		_rooms[id] = room
		_make_surfaces(id, room, s, wx, door_x)

static func _make_surfaces(room_id: String, room: Dictionary, s: Dictionary, wx: Array, door_x: float) -> void:
	var z0 := float(s.z[0])
	var z1 := float(s.z[1])
	var x0 := float(wx[0])
	var x1 := float(wx[1])
	var fy: float = room.floor_y
	var cy: float = room.ceiling_y
	var head := fy + DOOR_HEIGHT
	var defs: Array = []
	defs.append(["floor", "Floor", "floor", [_quad_y(x0, z0, x1, z1, fy, 1.0)]])
	defs.append(["ceiling", "Ceiling", "ceiling", [_quad_y(x0, z0, x1, z1, cy, -1.0)]])
	defs.append(["wall_west", "West wall", "wall", [_quad_x(x0, z0, z1, fy, cy, 1.0)]])
	var east: Array = []
	if s.has("entry_door"):
		var d: Array = s.entry_door
		east = [_quad_x(door_x, z0, float(d[0]), fy, cy, -1.0), _quad_x(door_x, float(d[1]), z1, fy, cy, -1.0), _quad_x(door_x, float(d[0]), float(d[1]), head, cy, -1.0)]
	else:
		east = [_quad_x(door_x, z0, z1, fy, cy, -1.0)]
	defs.append(["wall_east", "East wall", "wall", east])
	for side in ["north", "south"]:
		var zz := z0 if side == "north" else z1
		var nrm := 1.0 if side == "north" else -1.0
		var key: String = "opening_" + str(side)
		var quads: Array = []
		if s.has(key):
			var o: Array = s[key]
			quads = [_quad_z(x0, float(o[0]), zz, fy, cy, nrm), _quad_z(float(o[1]), x1, zz, fy, cy, nrm), _quad_z(float(o[0]), float(o[1]), zz, head, cy, nrm)]
		else:
			quads = [_quad_z(x0, x1, zz, fy, cy, nrm)]
		defs.append(["wall_" + side, side.capitalize() + " wall", "wall", quads])
	for d in defs:
		var area := 0.0
		for q in d[3]:
			area += float(q.area)
		var sid := "%s/%s" % [room_id, d[0]]
		_surfaces[sid] = {"id": sid, "room": room_id, "name": d[1], "category": d[2], "quads": d[3], "area": area,
			"default_finish": DEFAULT_FINISH, "allowed": [d[2]]}
		room.surfaces.append(sid)

## A horizontal quad at height y; `up` is +1 facing up, -1 facing down.
static func _quad_y(x0: float, z0: float, x1: float, z1: float, y: float, up: float) -> Dictionary:
	return {"p": [Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)], "n": Vector3(0, up, 0), "area": (x1 - x0) * (z1 - z0)}

## A vertical quad on the plane x = x, facing `nx`.
static func _quad_x(x: float, z0: float, z1: float, y0: float, y1: float, nx: float) -> Dictionary:
	return {"p": [Vector3(x, y0, z0), Vector3(x, y0, z1), Vector3(x, y1, z1), Vector3(x, y1, z0)], "n": Vector3(nx, 0, 0), "area": (z1 - z0) * (y1 - y0)}

## A vertical quad on the plane z = z, facing `nz`.
static func _quad_z(x0: float, x1: float, z: float, y0: float, y1: float, nz: float) -> Dictionary:
	return {"p": [Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z)], "n": Vector3(0, 0, nz), "area": (x1 - x0) * (y1 - y0)}

## Resource cost of finishing a surface: the finish's per-m² rates times authored area, rounded up.
static func finish_cost(finish_id: String, surface_id: String) -> Dictionary:
	var f := finish(finish_id)
	var s := surface(surface_id)
	var out := {}
	for item in f.get("cost_per_m2", {}):
		out[item] = maxi(1, int(ceil(float(f.cost_per_m2[item]) * float(s.get("area", 0.0)) - 0.0001)))
	return out

static func finish_material(finish_id: String, variant := "") -> String:
	var f := finish(finish_id)
	var v: Dictionary = f.get("variants", {}).get(variant, {})
	return String(v.get("material", f.get("material", "")))

# ------------------------------------------------------------------ validation

static func _mat_ok(key: String) -> bool:
	return Mats.DEFS.has(key) or Mats.EMISSIVE.has(key) or PbrLib.is_key(key)

static func _cost_errors(where: String, c: Dictionary, out: Array) -> void:
	for id in c:
		if not ItemDB.has(id):
			out.append("%s: cost item '%s' does not exist" % [where, id])
		elif int(c[id]) <= 0:
			out.append("%s: cost of '%s' must be positive" % [where, id])

## Everything wrong with the definitions, as readable lines. Empty means valid.
static func validate() -> Array:
	_ensure()
	var out: Array = _errors.duplicate()
	var cat_ids: Array = _categories.map(func(c): return c.id)
	var upgrade_ids := {}
	for id in _buildables:
		var d: Dictionary = _buildables[id]
		var w := "buildable '%s'" % id
		for k in ["name", "desc", "category", "model", "method", "placement"]:
			if not d.has(k):
				out.append("%s: missing '%s'" % [w, k])
		if not d.get("category", "") in cat_ids:
			out.append("%s: unknown category '%s'" % [w, d.get("category", "")])
		if not d.get("method", "") in METHODS:
			out.append("%s: unknown method '%s'" % [w, d.get("method", "")])
		var method: String = d.get("method", "")
		if float(d.get("duration", 0)) < 0.0 or (float(d.get("duration", 0)) <= 0.0 and method not in ["purchase_only", "upgrade_only"]):
			out.append("%s: duration must be positive" % w)
		_cost_errors(w, d.get("cost", {}), out)
		if method in ["raw", "components", "blueprint", "restoration"] and (d.get("cost", {}) as Dictionary).is_empty():
			out.append("%s: constructed furniture needs a cost" % w)
		if method == "blueprint":
			var bp: String = String(d.get("recipe", {}).get("blueprint", ""))
			if bool(d.get("recipe", {}).get("basic", true)) or bp == "":
				out.append("%s: blueprint method needs recipe.basic=false and recipe.blueprint" % w)
			elif not ItemDB.has(bp) or String(ItemDB.get_def(bp).get("blueprint", {}).get("recipe", "")) != id:
				out.append("%s: blueprint item '%s' missing or does not unlock this recipe" % [w, bp])
		if method == "restoration" and not (d.get("cost", {}) as Dictionary).keys().any(func(k): return ItemDB.has_tag(k, "restorable")):
			out.append("%s: restoration needs a restorable item in its cost" % w)
		if method == "purchase_only":
			var t: Dictionary = d.get("trader", {})
			if int(t.get("price", 0)) <= 0 or not Trading.SHOPS.has(String(t.get("shop", ""))):
				out.append("%s: purchase_only needs trader.price and a known shop" % w)
		if d.has("trader") and int(d.trader.get("price", 0)) <= 0:
			out.append("%s: trader price must be positive" % w)
		var vs := variants(d)
		if vs.is_empty():
			out.append("%s: needs at least one variant" % w)
		for vid in vs:
			for from_key in vs[vid].get("overrides", {}):
				if not _mat_ok(String(vs[vid].overrides[from_key])):
					out.append("%s variant '%s': unknown material '%s'" % [w, vid, vs[vid].overrides[from_key]])
			_cost_errors("%s variant '%s'" % [w, vid], vs[vid].get("cost", {}), out)
		_validate_placement(id, d, out)
		_validate_model(id, d, out)
		for c in d.get("capabilities", []):
			if not BuildCaps.TYPES.has(c.get("type", "")):
				out.append("%s: unknown capability '%s'" % [w, c.get("type", "")])
			elif c.type == "storage" and (int(c.get("w", 0)) <= 0 or int(c.get("h", 0)) <= 0):
				out.append("%s: storage needs positive w and h" % w)
		for u in d.get("upgrades", []):
			var uw := "%s upgrade '%s'" % [w, u.get("id", "")]
			if upgrade_ids.has(u.get("id", "")) or String(u.get("id", "")) == "":
				out.append("%s: duplicate or empty upgrade id" % uw)
			upgrade_ids[u.get("id", "")] = true
			if not _buildables.has(u.get("target", "")) or u.get("target", "") == id:
				out.append("%s: invalid target '%s'" % [uw, u.get("target", "")])
			if float(u.get("duration", -1)) < 0.0:
				out.append("%s: duration must be zero or longer" % uw)
			_cost_errors(uw, u.get("cost", {}), out)
			if (u.get("cost", {}) as Dictionary).is_empty():
				out.append("%s: needs a cost" % uw)
	for id in _finishes:
		var f: Dictionary = _finishes[id]
		var w := "finish '%s'" % id
		if (f.get("categories", []) as Array).is_empty() or not (f.categories as Array).all(func(c): return c in SURFACE_CATEGORIES):
			out.append("%s: invalid categories" % w)
		var m := String(f.get("material", ""))
		if m != "" and not _mat_ok(m):
			out.append("%s: unknown material '%s'" % [w, m])
		for vid in f.get("variants", {}):
			if not _mat_ok(String(f.variants[vid].get("material", ""))):
				out.append("%s variant '%s': unknown material" % [w, vid])
		for item in f.get("cost_per_m2", {}):
			if not ItemDB.has(item):
				out.append("%s: cost item '%s' does not exist" % [w, item])
			elif float(f.cost_per_m2[item]) <= 0.0:
				out.append("%s: rate for '%s' must be positive" % [w, item])
		if float(f.get("duration", 0)) < 0.0:
			out.append("%s: negative duration" % w)
	if not _finishes.has(DEFAULT_FINISH):
		out.append("finishes: default finish '%s' missing" % DEFAULT_FINISH)
	for id in _rooms:
		var r: Dictionary = _rooms[id]
		var req: Dictionary = r.requires
		if req.has("room") and not _rooms.has(req.room):
			out.append("room '%s': requires unknown room '%s'" % [id, req.room])
		if r.bounds.size.x <= 0.0 or r.bounds.size.y <= 0.0 or r.ceiling_y <= r.floor_y:
			out.append("room '%s': empty bounds" % id)
	return out

static func _validate_placement(id: String, d: Dictionary, out: Array) -> void:
	var w := "buildable '%s'" % id
	var p := placement(d)
	if not p.category in PLACE_CATEGORIES:
		out.append("%s: unknown placement category '%s'" % [w, p.category])
	if not p.surface in SURFACES:
		out.append("%s: unknown placement surface '%s'" % [w, p.surface])
	var f: Array = p.footprint
	if f.size() != 2 or float(f[0]) <= 0.0 or float(f[1]) <= 0.0 or float(p.height) <= 0.0:
		out.append("%s: malformed footprint or height" % w)
	if float(p.rot_step) < 0.0 or float(p.grid) < 0.0 or float(p.fine) <= 0.0:
		out.append("%s: malformed snapping settings" % w)
	if p.surface == "wall":
		var e: Array = p.elevation
		if e.size() != 2 or float(e[1]) <= float(e[0]) or float(p.default_elevation) < float(e[0]) or float(p.default_elevation) > float(e[1]):
			out.append("%s: wall objects need a valid elevation range" % w)
	if p.surface == "support":
		if (p.mounts as Array).is_empty():
			out.append("%s: support objects need 'mounts'" % w)
		else:
			var found := false
			for oid in _buildables:
				for s in placement(_buildables[oid]).supports:
					if s.get("type", "") in p.mounts:
						found = true
			if not found:
				out.append("%s: nothing in the catalog supports its mounts" % w)
	for s in p.supports:
		var sz: Array = s.get("size", [])
		if sz.size() != 2 or float(sz[0]) <= 0.0 or float(sz[1]) <= 0.0 or not s.has("type") or not s.has("top"):
			out.append("%s: malformed support surface" % w)
	if p.category == "surface_mounted" and p.surface != "wall":
		out.append("%s: surface-mounted objects must be wall objects" % w)
	if p.category == "floor_covering" and p.surface != "floor":
		out.append("%s: floor coverings must be floor objects" % w)

static func _validate_model(id: String, d: Dictionary, out: Array) -> void:
	var w := "buildable '%s'" % id
	var m: Dictionary = d.get("model", {})
	var aabb := AABB()
	if m.has("custom"):
		if not BuildModels.has(String(m.custom)):
			out.append("%s: unknown custom model '%s'" % [w, m.custom])
			return
		aabb = BuildModels.entry(String(m.custom)).mesh.get_aabb()
	elif m.has("prop"):
		var pd := PropRegistry.def(String(m.prop))
		if pd.is_empty():
			out.append("%s: unknown prop '%s'" % [w, m.prop])
			return
		aabb = Props.entry(BuildModels.prop_kind(m)).mesh.get_aabb()
	else:
		out.append("%s: model needs 'prop' or 'custom'" % w)
		return
	# The authored footprint must sit inside the model, so changed art is noticed.
	var p := placement(d)
	var c := centre_offset(d)
	var fp := footprint(d)
	var lo := c - fp * 0.5
	var hi := c + fp * 0.5
	var tol := 0.2
	if lo.x < aabb.position.x - tol or lo.y < aabb.position.z - tol or hi.x > aabb.end.x + tol or hi.y > aabb.end.z + tol:
		out.append("%s: footprint %s lies outside the model bounds %s" % [w, fp, aabb])
