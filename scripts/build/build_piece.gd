class_name BuildPiece
extends Node3D
## The scene representation of one placed object: model, collision, light and ghost state.
## It owns no data. Everything it shows comes from the BuildState instance with its id, and it
## is rebuilt from that whenever the instance changes, so unloading the bunker never loses anything.
## Implements the player's interaction contract (get_prompt / interact).

var world: BuildWorld
var iid := ""
var _key := ""
var _mesh: MeshInstance3D
var _body: StaticBody3D
var _light: OmniLight3D
var _label: Label3D

func inst() -> Dictionary:
	return world.service.st().instances.get(iid, {})

## Brings the node in line with its instance. Cheap when nothing visible changed.
func refresh() -> void:
	var i := inst()
	if i.is_empty():
		return
	var def := BuildDefs.buildable(i.def)
	var up_state := String(i.upgrade.get("state", ""))
	var key := "%s|%s|%s|%s|%s" % [i.def, i.variant, i.phase, up_state, str(i.yaw)]
	if i.def == "field_case":
		var state := world.service.st()
		key += "|%d|%d" % [hash(state.displays.get(iid, {})), hash(state.guest_models.get(iid, {}))]
	position = world.service.st().world_pos(i)
	rotation = Vector3(0, float(i.yaw), 0)
	if key != _key:
		_key = key
		_rebuild(i, def)
	if _light != null:
		_light.visible = bool(i.data.get("light", false)) and i.phase == "completed"
	update_label()

func _rebuild(i: Dictionary, def: Dictionary) -> void:
	for c in get_children():
		c.queue_free()
	_mesh = null
	_body = null
	_light = null
	_label = null
	if def.is_empty():
		_missing_marker(i)
		return
	var model := BuildModels.for_def(def)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = model.mesh
	var done: bool = i.phase == "completed"
	if done:
		var mats := world.variant_materials(String(i.def), String(i.variant))
		for s in mats.size():
			_mesh.set_surface_override_material(s, mats[s])
	else:
		var gm := BuildVis.ghost_mats(String(i.def), String(i.variant), "ready" if i.phase == "ready_to_finalize" else "building")
		for gs in gm.size():
			_mesh.set_surface_override_material(gs, gm[gs])
		_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	if done and i.def == "field_case":
		var state := world.service.st()
		preload("res://scripts/build/field_case_art.gd").index_card(_mesh)
		preload("res://scripts/build/field_case.gd").install(_mesh, state.displays.get(iid, {}), state.guest_models.get(iid, {}))
	var smith := BuildDefs.capability(def, "gunsmith")
	if done and not smith.is_empty():
		preload("res://scripts/gunsmith/dressing.gd").install(_mesh, int(smith.tier))
	_body = StaticBody3D.new()
	_body.collision_mask = 0
	_body.set_meta("interactable", self)
	_body.set_meta("build_piece", iid)
	var p := BuildDefs.placement(def)
	var solid := done and bool(p.get("solid", p.category == "functional"))
	_body.collision_layer = (1 | (1 << 4)) if solid else (1 << 4)
	if solid:
		_body.set_meta("surface", "wood" if "wood" in str(model.mesh.surface_get_name(0)) else "metal")
		for c in model.cols:
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = c[1]
			cs.shape = box
			cs.position = c[0]
			_body.add_child(cs)
	else:
		var fp := BuildDefs.footprint(def)
		var h := maxf(float(p.height), 0.12)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(fp.x, h, maxf(fp.y, 0.1))
		cs.shape = box
		var off := BuildDefs.centre_offset(def)
		var y := h * 0.5 if p.surface != "ceiling" else -h * 0.5
		cs.position = Vector3(off.x, y, off.y)
		_body.add_child(cs)
	add_child(_body)
	var light_cap := BuildDefs.capability(def, "light")
	if not light_cap.is_empty() and done:
		_light = OmniLight3D.new()
		var v: Dictionary = BuildDefs.variants(def).get(i.variant, {})
		_light.light_color = Color(String(v.get("light_color", light_cap.get("color", "#ffd9a0"))))
		_light.light_energy = float(light_cap.get("energy", 2.0))
		_light.omni_range = float(light_cap.get("range", 6.0))
		_light.shadow_enabled = false
		var o: Array = light_cap.get("offset", [0, 0.3, 0])
		_light.position = Vector3(float(o[0]), float(o[1]), float(o[2]))
		add_child(_light)
	var timed: bool = i.phase != "completed" or not (i.upgrade as Dictionary).is_empty()
	if timed:
		_label = Label3D.new()
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.pixel_size = 0.004
		_label.font_size = 40
		_label.no_depth_test = true
		_label.outline_size = 6
		_label.position = Vector3(BuildDefs.centre_offset(def).x, (float(p.height) if p.surface != "ceiling" else -float(p.height)) + 0.35, BuildDefs.centre_offset(def).y)
		add_child(_label)

## Furniture whose definition is gone stays in the bunker as a plain marker, never deleted.
func _missing_marker(i: Dictionary) -> void:
	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.4, 0.4, 0.4)
	_mesh.mesh = box
	_mesh.position.y = 0.2
	_mesh.material_override = world.ghost_material(false)
	add_child(_mesh)
	_body = StaticBody3D.new()
	_body.collision_layer = 1 << 4
	_body.collision_mask = 0
	_body.set_meta("interactable", self)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.4, 0.4, 0.4)
	cs.shape = shape
	cs.position.y = 0.2
	_body.add_child(cs)
	add_child(_body)

## Progress text over a ghost; called about once a second by the world, not per frame.
func update_label() -> void:
	if _label == null:
		return
	var i := inst()
	if i.is_empty():
		return
	var rec: Dictionary = i if i.phase != "completed" else i.upgrade
	var pr := world.service.progress(rec)
	var n := 10
	var filled := int(round(float(pr.frac) * n))
	var bar := "#".repeat(filled) + "-".repeat(n - filled)
	if pr.ready:
		_label.text = "READY"
		_label.modulate = Color(0.6, 1.0, 0.6)
	else:
		_label.text = "[%s] %s" % [bar, BuildDefs.duration_text(pr.remaining)]
		_label.modulate = Color(1.0, 0.9, 0.7)

# ------------------------------------------------------------------ interaction

func get_prompt(_player: Player) -> String:
	if not Coop.authority():
		return ""
	var i := inst()
	if i.is_empty():
		return ""
	var def := BuildDefs.buildable(i.def)
	var name := String(def.get("name", i.def))
	match String(i.phase):
		"under_construction":
			return "%s: under construction, %s left" % [name, BuildDefs.duration_text(world.service.progress(i).remaining)]
		"ready_to_finalize":
			return "[F] Construction complete: finalize %s" % name.to_lower()
	var up: Dictionary = i.upgrade
	if not up.is_empty():
		if up.state == "ready":
			return "[F] Upgrade complete: finish improving %s" % name.to_lower()
		return "%s: being improved, %s left" % [name, BuildDefs.duration_text(world.service.progress(up).remaining)]
	var acts := BuildCaps.interactions(def, i)
	if def.is_empty():
		return "Unknown furniture (definition missing)"
	if not acts.is_empty():
		return "[F] " + String(acts[0].label)
	return "[F] Inspect " + name.to_lower()

func interact(player: Player) -> void:
	if not Coop.authority():
		return
	var i := inst()
	if i.is_empty():
		return
	var def := BuildDefs.buildable(i.def)
	match String(i.phase):
		"ready_to_finalize":
			world.finalize(iid)
			return
		"under_construction":
			return
	if not (i.upgrade as Dictionary).is_empty():
		if i.upgrade.state == "ready":
			world.finalize_upgrade(iid)
		return
	if def.is_empty():
		world.say("This furniture's definition is missing. It is kept safe; it just cannot be used.")
		return
	var acts := BuildCaps.interactions(def, i)
	if acts.is_empty():
		world.inspect(iid)
		return
	world.activate(iid, acts[0])
