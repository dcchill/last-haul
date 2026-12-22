class_name BuildState
extends RefCounted
## Everything the bunker construction system persists, separate from any scene: placed and
## unfinished furniture, container inventories, recipes, purchased furniture, unlocked rooms
## and interior finishes. Instances are plain dictionaries keyed by a stable id, so scenes can
## be unloaded and rebuilt freely. Saved inside the profile; see Profile.to_dict().

const VERSION := 2
const Case := preload("res://scripts/build/field_case.gd")

## Lifecycle of a placed object. PREVIEW exists only while the player is aiming; it is never saved.
enum Phase { PREVIEW, UNDER_CONSTRUCTION, READY_TO_FINALIZE, COMPLETED, CANCELLED }
const PHASE_NAMES := ["preview", "under_construction", "ready_to_finalize", "completed", "cancelled"]
## Legal transitions. Completion of the timer and finalization are separate steps by design.
const TRANSITIONS := {
	Phase.PREVIEW: [Phase.UNDER_CONSTRUCTION, Phase.COMPLETED, Phase.CANCELLED],
	Phase.UNDER_CONSTRUCTION: [Phase.READY_TO_FINALIZE, Phase.CANCELLED],
	Phase.READY_TO_FINALIZE: [Phase.COMPLETED, Phase.CANCELLED],
	Phase.COMPLETED: [],
	Phase.CANCELLED: [],
}

static func can_transition(from: Phase, to: Phase) -> bool:
	return to in TRANSITIONS.get(from, [])

static func phase_of(name: String) -> int:
	return PHASE_NAMES.find(name)

## id -> instance. {id, def, variant, room, pos:[x,y,z], yaw, parent, lpos:[x,y,z], lyaw, phase, start, done,
## duration, consumed:[...], provenance:{...}, history:[...], upgrade:{}, data:{}, container}
var instances: Dictionary = {}
## container id -> InvGrid. Physical storage; the aggregate view in BuildInventory only reads these.
var containers: Dictionary = {}
## Furniture ID -> socket -> owned ItemStack. Never an automatic storage destination.
var displays: Dictionary = {}
## Catalogued types stay known after a sale. No saved item or ownership rights here.
var catalogued: Dictionary = {}
## A guest sees models only. Excluded from saves and every transfer path.
var guest_models: Dictionary = {}
## recipe id -> {"source", "at"}. Basic recipes are never listed here.
var recipes: Dictionary = {}
## definition id -> count of packed furniture the player owns but has not placed.
var owned: Dictionary = {}
## room id -> unlocked
var rooms: Dictionary = {}
## surface id -> {"finish", "variant"}
var finishes: Dictionary = {}
## job id -> {id, surface, finish, variant, phase, start, done, duration, consumed}
var surface_jobs: Dictionary = {}
var seq := 0
var last_seen := 0.0
## Problems found while loading, for the development tools. Nothing is ever dropped silently.
var diagnostics: Array = []
## Raw records that could not be restored (unreadable). Written back on save so they are not lost.
var quarantine: Array = []

func reset() -> void:
	instances = {}
	containers = {}
	displays = {}
	catalogued = {}
	guest_models = {}
	recipes = {}
	owned = {}
	rooms = {}
	finishes = {}
	surface_jobs = {}
	seq = 0
	last_seen = 0.0
	diagnostics = []
	quarantine = []
	for id in BuildDefs.room_ids():
		rooms[id] = bool(BuildDefs.room(id).unlocked)

func _init() -> void:
	reset()

## A new stable id such as "inst_000012_a3f9". The counter keeps ids ordered and unique; the
## suffix keeps them unique even if a save is restored over a newer one.
func new_id(prefix: String) -> String:
	seq += 1
	return "%s_%06d_%04x" % [prefix, seq, randi() & 0xffff]

func room_unlocked(id: String) -> bool:
	return bool(rooms.get(id, false))

func recipe_unlocked(id: String) -> bool:
	return recipes.has(id)

## Direct children of an instance.
func children_of(iid: String) -> Array:
	var out := []
	for id in instances:
		if instances[id].parent == iid:
			out.append(id)
	out.sort()
	return out

## The instance and everything it supports, parents before children.
func subtree(iid: String) -> Array:
	var out := []
	var queue := [iid]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		if cur in out:
			continue
		out.append(cur)
		queue.append_array(children_of(cur))
	return out

func ancestors_of(iid: String) -> Array:
	var out := []
	var cur: String = instances.get(iid, {}).get("parent", "")
	while cur != "" and instances.has(cur) and not cur in out:
		out.append(cur)
		cur = instances[cur].parent
	return out

func world_pos(inst: Dictionary) -> Vector3:
	var p: Array = inst.pos
	return Vector3(float(p[0]), float(p[1]), float(p[2]))

static func vec(v: Vector3) -> Array:
	return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)]

func container_of(iid: String) -> InvGrid:
	return containers.get(instances.get(iid, {}).get("container", ""))

# ------------------------------------------------------------------ persistence

func to_dict() -> Dictionary:
	var grids := {}
	for cid in containers:
		grids[cid] = (containers[cid] as InvGrid).to_dict()
	var cases := {}
	for iid in displays:
		for slot in displays[iid]:
			cases.get_or_add(iid, {})[slot] = displays[iid][slot].to_dict()
	return {
		"version": VERSION, "seq": seq, "last_seen": last_seen,
		"instances": instances.duplicate(true), "containers": grids,
		"displays": cases, "catalogued": catalogued.duplicate(),
		"recipes": recipes.duplicate(true), "owned": owned.duplicate(), "rooms": rooms.duplicate(),
		"finishes": finishes.duplicate(true), "surface_jobs": surface_jobs.duplicate(true),
		"quarantine": quarantine.duplicate(true),
	}

## Restores from a saved dictionary. Missing definitions, rooms and surfaces are kept and
## reported in `diagnostics`; unreadable records are quarantined rather than discarded.
func from_dict(d: Dictionary) -> void:
	reset()
	if d.get("quarantine") is Array:
		quarantine = d.quarantine.duplicate(true)
	var version := int(d.get("version", 0))
	if version > VERSION:
		diagnostics.append("bunker data is version %d, newer than this game (%d); loading what is understood" % [version, VERSION])
	seq = int(d.get("seq", 0))
	last_seen = float(d.get("last_seen", 0.0))
	for id in d.get("rooms", {}):
		if BuildDefs.room(id).is_empty():
			diagnostics.append("room '%s' no longer exists" % id)
		rooms[id] = bool(d.rooms[id])
	for id in BuildDefs.room_ids():
		if not rooms.has(id):
			rooms[id] = bool(BuildDefs.room(id).unlocked)
	for id in d.get("recipes", {}):
		recipes[id] = d.recipes[id]
	for id in d.get("owned", {}):
		if int(d.owned[id]) > 0:
			owned[id] = int(d.owned[id])
	for id in d.get("finishes", {}):
		finishes[id] = d.finishes[id]
		if BuildDefs.surface(id).is_empty():
			diagnostics.append("surface '%s' is no longer defined" % id)
	var grids: Dictionary = d.get("containers", {})
	for cid in grids:
		var g := InvGrid.from_dict(grids[cid])
		g.allow_bulky = true
		var before := (grids[cid].get("entries", []) as Array).size()
		if g.entries.size() < before:
			diagnostics.append("container '%s' lost %d unreadable item(s)" % [cid, before - g.entries.size()])
		containers[cid] = g
	for id in d.get("instances", {}):
		var inst = d.instances[id]
		if typeof(inst) != TYPE_DICTIONARY or not _sane(inst):
			quarantine.append({"id": id, "raw": inst})
			diagnostics.append("instance '%s' is unreadable and was set aside" % id)
			continue
		inst = _normalise(id, inst)
		if not BuildDefs.has_buildable(inst.def):
			diagnostics.append("instance '%s' uses missing definition '%s'; kept but not shown" % [id, inst.def])
		elif not BuildDefs.variants(BuildDefs.buildable(inst.def)).has(inst.variant):
			diagnostics.append("instance '%s' variant '%s' no longer exists; using the default" % [id, inst.variant])
			inst.variant = BuildDefs.default_variant(BuildDefs.buildable(inst.def))
		if BuildDefs.room(inst.room).is_empty():
			diagnostics.append("instance '%s' is in unknown room '%s'" % [id, inst.room])
		instances[id] = inst
	for id in instances:
		var inst: Dictionary = instances[id]
		if inst.parent != "" and not instances.has(inst.parent):
			diagnostics.append("instance '%s' lost its parent '%s'; it now stands on its own" % [id, inst.parent])
			inst.parent = ""
		if inst.container != "" and not containers.has(inst.container):
			diagnostics.append("instance '%s' lost its container; an empty one was made" % id)
			containers[inst.container] = _make_grid(inst.def)
	# A cycle can only come from a damaged file. Cut it at the first repeated link.
	for id in instances:
		if id in ancestors_of(id):
			diagnostics.append("instance '%s' was in a support cycle; it now stands on its own" % id)
			instances[id].parent = ""
	for jid in d.get("surface_jobs", {}):
		var j = d.surface_jobs[jid]
		if typeof(j) == TYPE_DICTIONARY and j.has("surface") and j.has("finish"):
			j["consumed"] = _records(j.get("consumed", []))
			surface_jobs[jid] = j
		else:
			quarantine.append({"id": jid, "raw": j})
	if d.get("catalogued") is Dictionary:
		for item in d.catalogued:
			if item is String and d.catalogued[item] == true and Case.known_type(item):
				catalogued[item] = true
	if d.get("displays") is Dictionary:
		var seen := {}
		for iid in d.displays:
			var sockets = d.displays[iid]
			if not (sockets is Dictionary and instances.get(iid, {}).get("def") == "field_case"):
				quarantine.append({"display": iid, "raw": sockets})
				diagnostics.append("Unknown display '%s' set aside" % iid)
				continue
			for slot in sockets:
				var raw = sockets[slot]
				if not (slot in Case.SLOTS and raw is Dictionary and raw.get("id") is String \
						and Case.known_type(raw.id) and raw.get("count",1) == 1 \
						and raw.get("market_id") is String and not raw.market_id.is_empty() and not seen.has(raw.market_id)):
					quarantine.append({"display": iid, "slot": slot, "raw": raw})
					diagnostics.append("Unreadable display '%s' slot '%s' set aside" % [iid, slot])
					continue
				seen[raw.market_id] = true
				displays.get_or_add(iid, {})[slot] = ItemStack.from_dict(raw)

static func _sane(inst: Dictionary) -> bool:
	return inst.has("def") and inst.get("pos") is Array and (inst.pos as Array).size() == 3

static func _normalise(id: String, src: Dictionary) -> Dictionary:
	var phase := String(src.get("phase", "completed"))
	if phase_of(phase) < 0:
		phase = "completed"
	var inst := {
		"id": id, "def": String(src.def), "variant": String(src.get("variant", "")), "room": String(src.get("room", "")),
		"pos": src.pos, "yaw": float(src.get("yaw", 0.0)), "parent": String(src.get("parent", "")),
		"lpos": src.get("lpos", [0.0, 0.0, 0.0]), "lyaw": float(src.get("lyaw", 0.0)),
		"phase": phase, "start": float(src.get("start", 0.0)), "done": float(src.get("done", 0.0)),
		"duration": float(src.get("duration", 0.0)), "consumed": _records(src.get("consumed", [])),
		"provenance": src.get("provenance", {"method": "constructed"}), "history": src.get("history", []),
		"upgrade": src.get("upgrade", {}), "data": src.get("data", {}), "container": String(src.get("container", "")),
	}
	for h in inst.history:
		h["consumed"] = _records(h.get("consumed", []))
	if not (inst.upgrade as Dictionary).is_empty():
		inst.upgrade["consumed"] = _records(inst.upgrade.get("consumed", []))
	return inst

## JSON turns integers into floats. Item counts in consumption records are whole numbers.
static func _records(arr: Array) -> Array:
	var out: Array = []
	for r in arr:
		if typeof(r) != TYPE_DICTIONARY:
			continue
		var c: Dictionary = r.duplicate(true)
		c["count"] = int(c.get("count", 1))
		if c.get("item") is Dictionary:
			c.item["count"] = int(c.item.get("count", c.count))
		out.append(c)
	return out

static func _make_grid(def_id: String) -> InvGrid:
	var cap := BuildDefs.capability(BuildDefs.buildable(def_id), "storage")
	var g := InvGrid.new(maxi(1, int(cap.get("w", 1))), maxi(1, int(cap.get("h", 1))))
	g.allow_bulky = true
	return g

static func make_grid(def_id: String) -> InvGrid:
	return _make_grid(def_id)
