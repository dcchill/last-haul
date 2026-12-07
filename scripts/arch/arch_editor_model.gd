@tool
class_name ArchEditorModel
extends RefCounted
## The editing logic behind the Godot-side block editor, with no nodes or input in it so it
## can be tested and scripted. It works on a plain ArchAssembly with the same catalog, rules
## and builder the runtime uses; the editor UI (ArchEditor) and the @tool ArchBuilding node
## are thin shells over it.
##
## Every change is one undoable step (a snapshot of the assembly's JSON, which is small and
## already round-trips), so undo never depends on what the change was.

signal changed

var asm := ArchAssembly.new()
## Selected placement ids.
var selection: Array = []
var grid := 0.5
var snap_deg := 15.0
var path := ""
var _undo: Array = []
var _redo: Array = []

# ---------------------------------------------------------------- browse

## Components for the browser, filtered by kit, category and a search string; sorted by name.
func browse(kit := "", category := "", query := "") -> Array:
	var out: Array = []
	var q := query.to_lower()
	for id: String in ArchCatalog.ids():
		var d := ArchCatalog.get_def(id)
		if kit != "" and kit not in d.kits:
			continue
		if category != "" and d.category != category and d.group != category:
			continue
		if q != "" and q not in id.to_lower() and q not in d.display_name.to_lower() and q not in d.description.to_lower():
			continue
		out.append(id)
	out.sort()
	return out

## A standalone preview of a component with optional parameter overrides: the same node the
## builder makes for a one-part assembly, centred on its own origin.
static func preview(comp: String, params := {}, seed := 0) -> Node3D:
	var a := ArchAssembly.new()
	a.place(ArchCatalog.make_part(comp, params, seed))
	return ArchBuilder.build(a, {"collision": false})

# ---------------------------------------------------------------- history

func _begin() -> void:
	_undo.append(asm.to_json())
	if _undo.size() > 100:
		_undo.pop_front()
	_redo.clear()

func _done() -> void:
	changed.emit()

func can_undo() -> bool:
	return not _undo.is_empty()

func can_redo() -> bool:
	return not _redo.is_empty()

func undo() -> bool:
	if _undo.is_empty():
		return false
	_redo.append(asm.to_json())
	asm = ArchAssembly.from_json(_undo.pop_back())
	selection = selection.filter(func(i): return i < asm.placements.size())
	_done()
	return true

func redo() -> bool:
	if _redo.is_empty():
		return false
	_undo.append(asm.to_json())
	asm = ArchAssembly.from_json(_redo.pop_back())
	selection = selection.filter(func(i): return i < asm.placements.size())
	_done()
	return true

# ---------------------------------------------------------------- place

func snap_to_grid(v: Vector3) -> Vector3:
	return Vector3(snappedf(v.x, grid), snappedf(v.y, grid * 0.5), snappedf(v.z, grid))

## Places a component at a point (grid-snapped), or onto the nearest compatible socket when
## `snap_radius` > 0 and one exists. Returns the placement id, or -1 with `last_error` set.
var last_error := ""

func place(comp: String, point: Vector3, yaw_deg := 0.0, params := {}, snap_radius := 0.0) -> int:
	last_error = ""
	if not ArchCatalog.has(comp):
		last_error = "unknown component " + comp
		return -1
	var part := ArchCatalog.make_part(comp, params, _next_seed())
	if not part.is_valid():
		last_error = "; ".join(part.errors)
		return -1
	_begin()
	if snap_radius > 0.0:
		var found := asm.find_snaps(part, point, snap_radius, 1)
		if not found.is_empty():
			var f: Dictionary = found[0]
			var r := asm.snap(part, f.sid, f.to_pid, f.to_sid)
			if r.ok:
				selection = [r.id]
				_done()
				return r.id
	var id := asm.place_at(part, snap_to_grid(point), snappedf(yaw_deg, snap_deg))
	selection = [id]
	_done()
	return id

func place_prefab(prefab: String, point: Vector3, yaw_deg := 0.0, overrides := {}) -> Dictionary:
	_begin()
	var r := asm.add_prefab(prefab, Transform3D(Basis(Vector3.UP, deg_to_rad(snappedf(yaw_deg, snap_deg))), snap_to_grid(point)), overrides)
	if not r.ok:
		_undo.pop_back()
		last_error = "; ".join(r.errors)
	else:
		_done()
	return r

func _next_seed() -> int:
	return 1000 + asm.placements.size() * 7919

# ---------------------------------------------------------------- select

func select(ids: Array, additive := false) -> void:
	var valid: Array = ids.filter(func(i): return i >= 0 and i < asm.placements.size())
	if additive:
		for i in valid:
			if i in selection:
				selection.erase(i)
			else:
				selection.append(i)
	else:
		selection = valid
	changed.emit()

## The placement nearest to a ray, by its world bounds: for picking in the viewport.
func pick(origin: Vector3, dir: Vector3) -> int:
	var best := -1
	var best_t := INF
	for pl: ArchAssembly.Placement in asm.placements:
		var b := pl.world_bounds() if not pl.part.prisms.is_empty() else AABB(pl.xform.origin, Vector3.ZERO).grow(0.3)
		var hit = b.intersects_ray(origin, dir)
		if hit != null:
			var t := origin.distance_to(hit)
			if t < best_t:
				best_t = t
				best = pl.id
	return best

# ---------------------------------------------------------------- change selected

func rotate_selected(deg: float) -> void:
	_begin()
	for id: int in selection:
		var pl: ArchAssembly.Placement = asm.get_placement(id)
		var x := pl.xform
		x.basis = Basis(Vector3.UP, deg_to_rad(snappedf(deg, snap_deg))) * x.basis
		asm.move(id, x)
	_done()

func move_selected(delta: Vector3) -> void:
	_begin()
	for id: int in selection:
		var pl: ArchAssembly.Placement = asm.get_placement(id)
		var x := pl.xform
		x.origin = snap_to_grid(x.origin + delta)
		asm.move(id, x)
	_done()

func delete_selected() -> void:
	if selection.is_empty():
		return
	_begin()
	var ids := selection.duplicate()
	ids.sort()
	ids.reverse()
	for id: int in ids:
		asm.remove(id)
	selection = []
	_done()

## Changes one parameter of every selected placement, clamped to the component's range. Resize
## is this with "length", "height" or "thickness". Returns the connections that no longer held.
func set_param(key: String, value: Variant) -> Array:
	_begin()
	var dropped: Array = []
	for id: int in selection:
		var pl: ArchAssembly.Placement = asm.get_placement(id)
		var v: Variant = value
		var rng: Array = pl.part.def.ranges.get(key, [])
		if rng.size() == 2 and (v is float or v is int):
			v = clampf(float(v), float(rng[0]), float(rng[1]))
		var params: Dictionary = pl.part.params.duplicate(true)
		params[key] = v
		dropped.append_array(asm.replace(id, ArchCatalog.make_part(pl.part.id(), params, pl.part.seed)))
	_done()
	return dropped

## Material and surface changes: colour, variant, finish ("auto" or a finish row), and the
## variation seed. Geometry is untouched; these are not geometry parameters.
func set_look(colour := "", variant := "", finish := "", seed := -1) -> void:
	_begin()
	for id: int in selection:
		var pl: ArchAssembly.Placement = asm.get_placement(id)
		var params: Dictionary = pl.part.params.duplicate(true)
		if colour != "":
			params["colour"] = colour
		if variant != "":
			params["variant"] = variant
		if finish != "":
			params["finish"] = finish
		asm.replace(id, ArchCatalog.make_part(pl.part.id(), params, pl.part.seed if seed < 0 else seed))
	_done()

func set_material_slot(slot: String, material_key: String) -> void:
	_begin()
	for id: int in selection:
		var pl: ArchAssembly.Placement = asm.get_placement(id)
		var params: Dictionary = pl.part.params.duplicate(true)
		var m: Dictionary = params.get("materials", {}).duplicate()
		m[slot] = material_key
		params["materials"] = m
		asm.replace(id, ArchCatalog.make_part(pl.part.id(), params, pl.part.seed))
	_done()

## Swaps the component of each selected placement, keeping the parameters both share.
## Returns the connections that were dropped.
func replace_selected(comp: String) -> Array:
	var dropped: Array = []
	if not ArchCatalog.has(comp):
		last_error = "unknown component " + comp
		return dropped
	_begin()
	var def := ArchCatalog.get_def(comp)
	for id: int in selection:
		var pl: ArchAssembly.Placement = asm.get_placement(id)
		var params := {}
		for k: String in pl.part.params:
			if def.params.has(k) and k not in ["openings", "materials"]:
				params[k] = pl.part.params[k]
		dropped.append_array(asm.replace(id, ArchCatalog.make_part(comp, params, pl.part.seed)))
	_done()
	return dropped

# ---------------------------------------------------------------- validate, save, load

func validate() -> Dictionary:
	var issues := asm.validate()
	var errs := asm.errors_only(issues)
	return {"issues": issues, "errors": errs, "ok": errs.is_empty(), "layers": asm.layer_stats()}

func save(file: String) -> bool:
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f == null:
		last_error = "cannot write " + file
		return false
	f.store_string(asm.to_json())
	path = file
	return true

func load_file(file: String) -> bool:
	if not FileAccess.file_exists(file):
		last_error = "no file " + file
		return false
	var a := ArchAssembly.from_json(FileAccess.get_file_as_string(file))
	if a == null:
		last_error = "not an assembly: " + file
		return false
	_begin()
	asm = a
	selection = []
	path = file
	_done()
	return true

func new_assembly() -> void:
	_begin()
	asm = ArchAssembly.new()
	selection = []
	path = ""
	_done()

func build(options := {}) -> Node3D:
	return ArchBuilder.build(asm, options)
