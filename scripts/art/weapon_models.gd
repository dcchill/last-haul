class_name WeaponModels
extends RefCounted
## Low-poly weapon models in a side-view frame (x = forward, y = up, z = width),
## rotated so the muzzle points along -Z.
## Child nodes: Body, Mag (removable), Action (pump/slide/charging handle),
## and markers Muzzle, Sight, GripR, GripL. Models that have one also get a Trigger.
##
## Each weapon is a bare (no attachments) faceted cmodel remake of a CC0 low-poly gun
## (assets/weapons/<model>/<model>.glb + .json, see assets/weapons/README.md). The
## procedural builders below are the fallback when an asset is missing, and the layout
## guide the pipeline starts from.

const ASSET_DIR := "res://assets/weapons/%s/%s"
## Experimental high-detail set from the Hunyuan3D pipeline (tools/weapons/hy_weapons.py): same parts and
## markers, PBR materials (albedo / metallic-roughness / baked normal) kept as authored.
const HD_DIR := "res://assets/weapons_hd/%s/%s"

## Set from Game.settings.hd_weapons; weapons without an HD asset keep the low-poly one.
static var hd := false
static var _matted: Dictionary = {}

static func build(model: String, procedural := false) -> Node3D:
	var root := Node3D.new()
	root.name = "Weapon_" + model
	if not procedural and hd and _from_asset(root, model, HD_DIR, false):
		root.set_meta("hd", true)
		return root
	if not procedural and _from_asset(root, model):
		return root
	match model:
		"rifle": _rifle(root)
		"smg": _smg(root)
		"shotgun": _shotgun(root)
		"pistol": _pistol(root)
		_: _smg(root)
	return root

const MODULE_DIR := "res://assets/weapons/%s/%s"
static var _module_meta: Dictionary = {}

## The weapon as this stack is built: its receiver plus a module for each fitted part.
static func build_stack(s: ItemStack) -> Node3D:
	var w: Dictionary = s.def().get("weapon", {})
	if not w.has("slots"):
		return build(String(w.get("model", "")))
	var set_name := String(w.model)
	var base := _module(set_name, "receiver")
	if base.is_empty():
		return _build_with_add_ons(s, set_name)
	var root := Node3D.new()
	root.name = "Weapon_" + set_name
	var use := [[base, "receiver", Vector3.ZERO, set_name]]
	var mounts: Dictionary = (base.mounts as Dictionary).duplicate()
	# Modules built into the receiver (the M-77's thermal scope): always fitted, at their mount.
	var integrated: Dictionary = base.get("integrated", {})
	for model in integrated:
		var meta := _module(set_name, String(model))
		if not meta.is_empty():
			use.append([meta, String(model), _side_to_weapon(mounts[integrated[model]]) if mounts.has(integrated[model]) else Vector3.ZERO, set_name])
	for slot in WeaponParts.ORDER:
		if not s.parts.has(slot):
			continue
		var fitted := WeaponParts.part_of(s.parts[slot])
		var part: String = fitted.model
		# A part borrowed from another family (AR-15 optics on a Galil) keeps its own model.
		var folder := set_name
		if _module(folder, part).is_empty():
			folder = String(fitted.platform)
		var meta := _module(folder, part)
		if meta.is_empty():
			continue
		use.append([meta, part, _side_to_weapon(mounts[slot]) if mounts.has(slot) else Vector3.ZERO, folder])
		mounts.merge(meta.mounts, true)
		var extra: Dictionary = meta.get("companion", {})
		if not extra.is_empty() and mounts.has(extra.mount):
			use.append([_module(folder, extra.model), extra.model, _side_to_weapon(mounts[extra.mount]), folder])
	var hidden := []
	for u in use:
		hidden.append_array(u[0].get("hides", []))
	for fitted in s.parts.values():
		hidden.append_array(WeaponParts.part_of(fitted).get("hides", []))
	# Fixed sights that a borrowed optic would have to look straight through.
	if s.parts.has("optic") and String(WeaponParts.part_of(s.parts.optic).platform) != set_name:
		hidden.append_array(base.get("optic_hides", []))
	var holders := {}
	for part in ["Body", "Mag", "Action", "Trigger"]:
		holders[part] = Node3D.new()
		holders[part].name = part
		root.add_child(holders[part])
	var moving := {"Magazine": "Mag", "ChargingHandle": "Action", "Trigger": "Trigger"}
	var marks := {}
	for u in use:
		var ps := load(MODULE_DIR % [u[3], u[1]] + ".glb") as PackedScene
		var scene := ps.instantiate()
		var at: Vector3 = u[2] + _side_to_weapon(u[0].origin)
		if String(u[1]).begins_with("scope_") and not holders.has("Optic"):
			holders["Optic"] = Node3D.new()
			holders["Optic"].name = "Optic"
			holders["Optic"].position = at
			if u[0].has("lens_radius"):
				holders["Optic"].set_meta("lens_radius", float(u[0].lens_radius))
			root.add_child(holders["Optic"])
		for node_name in u[0].nodes:
			var src := scene.find_child(node_name, true, false) as MeshInstance3D
			if src == null or node_name in hidden:
				continue
			var xf := _relative_xf(src, scene)
			var holder: Node3D = holders[moving.get(node_name, "Optic" if String(u[1]).begins_with("scope_") else "Body")]
			if moving.has(node_name):
				holder.position = at + xf.origin
			var m := MeshInstance3D.new()
			m.name = "Mesh"
			m.mesh = src.mesh
			m.transform = Transform3D(xf.basis, at + xf.origin - holder.position)
			_matte(m)
			holder.add_child(m)
		scene.free()
		for k in u[0].markers:
			if k == "ScopeLens" and holders.has("Optic"):
				var lens := Marker3D.new()
				lens.name = k
				lens.position = _side_to_weapon(u[0].markers[k])
				holders["Optic"].add_child(lens)
			else:
				marks[k] = _side_to_weapon(u[0].markers[k]) + u[2]
	for k in marks:
		var mk := Marker3D.new()
		mk.name = k
		mk.position = marks[k]
		root.add_child(mk)
	root.set_meta("sight_kind", WeaponParts.sight_kind(s))
	root.set_meta("real", String(base.real))
	return root

## A single-piece gun with attachments bolted to the "mounts" in its asset JSON. Each part
## keeps its own platform's model.
static func _build_with_add_ons(s: ItemStack, set_name: String) -> Node3D:
	var root := build(set_name)
	var mounts: Dictionary = root.get_meta("mounts", _module(set_name, set_name).get("mounts", {}))
	for slot in WeaponParts.ORDER:
		if not s.parts.has(slot) or not mounts.has(slot):
			continue
		var part := WeaponParts.part_of(s.parts[slot])
		var at := _side_to_weapon(mounts[slot])
		var node := build_part(String(part.platform), String(part.model), part.get("hides", []))
		node.name = "Optic" if slot == "optic" else "Part_" + String(slot)
		node.position = at
		root.add_child(node)
		var marks: Dictionary = _module(String(part.platform), String(part.model)).get("markers", {})
		for k in marks:
			# The scope's lens travels with the optic; everything else is the weapon's.
			var parent: Node3D = node if k == "ScopeLens" else root
			var mk := parent.get_node_or_null(String(k)) as Marker3D
			if mk == null:
				mk = Marker3D.new()
				mk.name = k
				parent.add_child(mk)
			mk.position = _side_to_weapon(marks[k]) + (Vector3.ZERO if parent == node else at)
	# Without an optic the gun keeps its own sights (a bead stays a bead).
	if s.parts.has("optic"):
		root.set_meta("sight_kind", WeaponParts.sight_kind(s))
	return root

static func _module(set_name: String, part: String) -> Dictionary:
	var path := MODULE_DIR % [set_name, part]
	if not _module_meta.has(path):
		var ok := ResourceLoader.exists(path + ".glb") and FileAccess.file_exists(path + ".json")
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path + ".json")) if ok else null
		_module_meta[path] = parsed if parsed is Dictionary else {}
	return _module_meta[path]

## One loose part, for its item model and icon.
static func build_part(set_name: String, part: String, hides := []) -> Node3D:
	var root := Node3D.new()
	var meta := _module(set_name, part)
	if meta.is_empty():
		return root
	var scene := (load(MODULE_DIR % [set_name, part] + ".glb") as PackedScene).instantiate()
	for node_name in meta.nodes:
		if node_name in hides:
			continue
		var src := scene.find_child(node_name, true, false) as MeshInstance3D
		if src == null:
			continue
		var m := MeshInstance3D.new()
		m.mesh = src.mesh
		m.transform = _relative_xf(src, scene)
		_matte(m)
		root.add_child(m)
	scene.free()
	return root

## Side frame (x forward, y up, z right) to the weapon frame (-z forward).
static func _side_to_weapon(p: Array) -> Vector3:
	return Vector3(float(p[2]), float(p[1]), -float(p[0]))

## Loads the cmodel weapon: Body / Mag / Action meshes keep their own nodes so the
## reload, pump and slide animations work unchanged. Returns false if the asset is missing.
static func _from_asset(root: Node3D, model: String, dir := ASSET_DIR, matte := true) -> bool:
	var base := dir % [model, model]
	if not ResourceLoader.exists(base + ".glb") or not FileAccess.file_exists(base + ".json"):
		return false
	var ps := load(base + ".glb") as PackedScene
	var meta = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	if ps == null or typeof(meta) != TYPE_DICTIONARY:
		return false
	var use_palette_materials := matte and bool(meta.get("matte", true))
	if meta.has("mounts"):
		root.set_meta("mounts", meta.mounts)
	var scene := ps.instantiate()
	# glTF from Blender arrives as x forward, y up, z = the weapon's right: the side frame.
	# "forward": "-z" marks a model that already points down -Z (tools/weapons/ak47).
	var to_weapon := Basis.IDENTITY if meta.get("forward", "x") == "-z" else Basis(Vector3.UP, deg_to_rad(90.0))
	# Where the GLB's own origin sits relative to the trigger / bore, in the side frame.
	var origin: Array = meta.get("origin", [0.0, 0.0, 0.0])
	var offset := Vector3(float(origin[2]), float(origin[1]), -float(origin[0]))
	# Optional: the GLB nodes that make up each part, for models with a node per component.
	var parts: Dictionary = meta.get("parts", {})
	for part in ["Body", "Mag", "Action", "Trigger"]:
		if part == "Trigger" and not parts.has(part):
			continue
		var holder := Node3D.new()
		holder.name = part
		root.add_child(holder)
		var anchor := Vector3.ZERO
		var first := true
		for node_name in parts.get(part, [part]):
			var src := scene.find_child(node_name, true, false) as Node3D
			if src == null:
				continue
			var xf := _relative_xf(src, scene)
			if first:
				# The first node is the part's pivot.
				first = false
				anchor = xf.origin
				holder.position = offset + to_weapon * anchor
			for mi in [src] + src.find_children("*", "MeshInstance3D", true, false):
				if mi is MeshInstance3D and (mi as MeshInstance3D).mesh != null:
					var m := MeshInstance3D.new()
					m.name = "Mesh"
					m.mesh = (mi as MeshInstance3D).mesh
					var local := _relative_xf(mi, src) if mi != src else Transform3D.IDENTITY
					m.transform = Transform3D(to_weapon * xf.basis, to_weapon * (xf.origin - anchor)) * local
					if use_palette_materials:
						_matte(m)
					holder.add_child(m)
	scene.free()
	for k in meta.get("markers", {}):
		var p: Array = meta.markers[k]
		_marker(root, k, Vector3(float(p[0]), float(p[1]), float(p[2])))
	root.set_meta("sight_kind", String(meta.get("sight_kind", "iron")))
	root.set_meta("real", String(meta.get("real", "")))
	# Weapons loaded one round at a time show a procedural round in "Mag" during reloads.
	var round_kind := String(meta.get("round", "shell" if model == "shotgun" else ""))
	if round_kind != "":
		var placeholder := root.get_node("Mag")
		root.remove_child(placeholder)
		placeholder.free()
		_shotgun_shell(root, round_kind)
	return true

static func _relative_xf(n: Node, ancestor: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur := n
	while cur != null and cur != ancestor:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf

## Palette-coloured faceted models: swatches sampled at their centres (linear, no mipmaps),
## the palette aged toward the restrained palette, grime from Mats.grime_pass, low specular.
static func _matte(mi: MeshInstance3D) -> void:
	for s in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(s) as StandardMaterial3D
		if m == null or _matted.has(m):
			continue
		_matted[m] = true
		m.next_pass = Mats.grime_pass("weapon")
		if m.albedo_texture != null:
			m.albedo_texture = Mats.weathered_palette(m.albedo_texture, 0.3)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		m.normal_enabled = false
		m.roughness_texture = null
		m.metallic_texture = null
		m.roughness = 0.72
		m.metallic = 0.0
		m.metallic_specular = 0.3
		mi.mesh.surface_set_material(s, Mats.psx_model(m))

static func _side(mk: MeshKit) -> void:
	# x forward -> -Z
	mk.push_at(Vector3.ZERO, Vector3(0, 90, 0))

static func _part(root: Node3D, part_name: String, mk: MeshKit, pos := Vector3.ZERO) -> Node3D:
	var holder := Node3D.new()
	holder.name = part_name
	holder.position = pos
	var mi := mk.build_instance()
	mi.name = "Mesh"
	holder.add_child(mi)
	root.add_child(holder)
	return holder

static func _marker(root: Node3D, marker_name: String, side_pos: Vector3) -> void:
	var m := Marker3D.new()
	m.name = marker_name
	# side frame (x fwd, y up, z width) -> weapon frame (x width, y up, -z fwd)
	m.position = Vector3(side_pos.z, side_pos.y, -side_pos.x)
	root.add_child(m)

static func _pts(arr: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for v in arr:
		p.append(Vector2(v[0], v[1]))
	return p

static func _rifle(root: Node3D) -> void:
	var mk := MeshKit.new()
	_side(mk)
	# Stock: thumbhole-free sporter profile with a cheek riser
	mk.extrude("polymer_tan", _pts([[-0.44, -0.075], [-0.44, 0.055], [-0.30, 0.06], [-0.22, 0.05], [-0.12, 0.035], [-0.09, 0.0], [-0.10, -0.03], [-0.20, -0.035], [-0.33, -0.06]]), 0.042)
	mk.push_at(Vector3(-0.30, 0.066, 0))
	mk.box("polymer", Vector3.ZERO, Vector3(0.14, 0.02, 0.034), 0.006)
	mk.pop()
	mk.box("rubber", Vector3(-0.452, -0.01, 0), Vector3(0.024, 0.135, 0.046), 0.006)
	# Receiver
	mk.box("steel_dark", Vector3(0.08, 0.012, 0), Vector3(0.36, 0.06, 0.05), 0.008)
	mk.box("steel", Vector3(0.05, 0.03, 0.026), Vector3(0.09, 0.022, 0.004), 0.0)  # ejection port
	mk.box("steel_dark", Vector3(0.12, 0.047, 0), Vector3(0.26, 0.012, 0.03), 0.003) # rail
	for i in 7:
		mk.box("steel_dark", Vector3(0.0 + i * 0.035, 0.056, 0), Vector3(0.012, 0.006, 0.032))
	# Grip
	mk.extrude("polymer", _pts([[-0.06, -0.015], [-0.005, -0.015], [-0.03, -0.125], [-0.075, -0.12], [-0.068, -0.06]]), 0.034)
	mk.extrude("steel_dark", _pts([[-0.005, -0.03], [0.07, -0.03], [0.07, -0.038], [0.035, -0.06], [-0.005, -0.06], [-0.012, -0.05]]), 0.012)
	mk.box("steel", Vector3(0.02, -0.042, 0), Vector3(0.006, 0.026, 0.006))
	# Handguard with vent slots
	mk.box("polymer_tan", Vector3(0.41, 0.006, 0), Vector3(0.30, 0.062, 0.056), 0.012)
	for i in 5:
		mk.box("polymer", Vector3(0.32 + i * 0.045, 0.012, 0.0285), Vector3(0.025, 0.014, 0.002))
		mk.box("polymer", Vector3(0.32 + i * 0.045, 0.012, -0.0285), Vector3(0.025, 0.014, 0.002))
	mk.box("steel_dark", Vector3(0.56, 0.006, 0), Vector3(0.02, 0.05, 0.048), 0.004)
	# Barrel + brake
	mk.tube("steel_dark", Vector3(0.56, 0.012, 0), Vector3(0.80, 0.012, 0), 0.011, 0.01, 8)
	mk.tube("steel_dark", Vector3(0.80, 0.012, 0), Vector3(0.86, 0.012, 0), 0.017, 0.017, 8)
	for i in 3:
		mk.box("polymer", Vector3(0.815 + i * 0.016, 0.012, 0), Vector3(0.006, 0.012, 0.036))
	# Scope: tube, bells, rings, turrets, lens
	var sy := 0.098
	mk.tube("steel_dark", Vector3(-0.02, sy, 0), Vector3(0.22, sy, 0), 0.016, 0.016, 10)
	mk.tube("steel_dark", Vector3(0.22, sy, 0), Vector3(0.29, sy, 0), 0.017, 0.026, 10)
	mk.tube("steel_dark", Vector3(-0.07, sy, 0), Vector3(-0.02, sy, 0), 0.021, 0.017, 10)
	mk.tube("glass", Vector3(0.289, sy, 0), Vector3(0.291, sy, 0), 0.023, 0.023, 10)
	for rx in [0.03, 0.16]:
		mk.box("steel_dark", Vector3(rx, 0.074, 0), Vector3(0.026, 0.03, 0.03), 0.004)
		mk.tube("steel_dark", Vector3(rx - 0.012, sy, 0), Vector3(rx + 0.012, sy, 0), 0.019, 0.019, 10)
	mk.tube("steel", Vector3(0.09, sy + 0.012, 0), Vector3(0.09, sy + 0.03, 0), 0.01, 0.01, 8)
	mk.tube("steel", Vector3(0.09, sy, 0.012), Vector3(0.09, sy, 0.03), 0.01, 0.01, 8)
	_part(root, "Body", mk)
	# Detachable box magazine
	var mag := MeshKit.new()
	_side(mag)
	mag.push_at(Vector3(0.0, 0.0, 0), Vector3(0, 0, -6))
	mag.box("steel_dark", Vector3(0, -0.055, 0), Vector3(0.075, 0.11, 0.036), 0.006)
	mag.box("polymer", Vector3(0, -0.114, 0), Vector3(0.082, 0.012, 0.04), 0.003)
	mag.box("brass", Vector3(0.0, 0.002, 0), Vector3(0.05, 0.008, 0.012))
	mag.pop()
	_part(root, "Mag", mag, Vector3(0, -0.02, -0.08))
	var act := MeshKit.new()
	_side(act)
	act.box("steel", Vector3(0, 0, 0.0), Vector3(0.02, 0.01, 0.02))
	act.tube("steel", Vector3(0, 0, 0.01), Vector3(0, 0, 0.04), 0.006, 0.008, 6)
	_part(root, "Action", act, Vector3(0.028, 0.028, -0.02))
	_marker(root, "Muzzle", Vector3(0.87, 0.012, 0))
	_marker(root, "Sight", Vector3(-0.12, sy, 0))
	_marker(root, "GripR", Vector3(-0.04, -0.07, 0))
	_marker(root, "GripL", Vector3(0.40, -0.03, 0))
	root.set_meta("sight_kind", "scope")

static func _smg(root: Node3D) -> void:
	var mk := MeshKit.new()
	_side(mk)
	# Boxy polymer receiver with an upper steel rail
	mk.extrude("polymer", _pts([[-0.06, -0.03], [-0.06, 0.04], [0.20, 0.04], [0.24, 0.02], [0.24, -0.03], [0.12, -0.045], [0.02, -0.045]]), 0.052)
	mk.box("steel_dark", Vector3(0.08, 0.05, 0), Vector3(0.26, 0.018, 0.034), 0.004)
	for i in 8:
		mk.box("steel_dark", Vector3(-0.03 + i * 0.03, 0.061, 0), Vector3(0.01, 0.006, 0.036))
	mk.box("steel", Vector3(0.0, 0.02, 0.0275), Vector3(0.07, 0.016, 0.003))
	# Shroud + barrel
	mk.tube("steel_dark", Vector3(0.24, 0.008, 0), Vector3(0.33, 0.008, 0), 0.02, 0.02, 10)
	for i in 3:
		mk.box("polymer", Vector3(0.26 + i * 0.025, 0.008, 0.0), Vector3(0.012, 0.03, 0.042))
	mk.tube("steel_dark", Vector3(0.33, 0.008, 0), Vector3(0.36, 0.008, 0), 0.012, 0.012, 8)
	# Grip, trigger guard, vertical foregrip
	mk.extrude("polymer", _pts([[-0.035, -0.03], [0.015, -0.03], [-0.005, -0.13], [-0.05, -0.125]]), 0.036)
	mk.extrude("polymer", _pts([[0.015, -0.035], [0.09, -0.04], [0.085, -0.06], [0.015, -0.065]]), 0.012)
	mk.box("steel", Vector3(0.035, -0.045, 0), Vector3(0.006, 0.022, 0.006))
	mk.extrude("polymer", _pts([[0.17, -0.04], [0.21, -0.04], [0.205, -0.13], [0.175, -0.13]]), 0.032)
	# Folding wire stock
	mk.tube("steel_dark", Vector3(-0.06, 0.02, 0.018), Vector3(-0.30, 0.0, 0.018), 0.006, 0.006, 6)
	mk.tube("steel_dark", Vector3(-0.06, 0.02, -0.018), Vector3(-0.30, 0.0, -0.018), 0.006, 0.006, 6)
	mk.tube("steel_dark", Vector3(-0.06, -0.02, 0), Vector3(-0.30, -0.04, 0), 0.006, 0.006, 6)
	mk.box("rubber", Vector3(-0.305, -0.02, 0), Vector3(0.018, 0.1, 0.05), 0.006)
	# Red-dot sight
	mk.box("steel_dark", Vector3(0.05, 0.072, 0), Vector3(0.06, 0.012, 0.03), 0.003)
	mk.extrude("steel_dark", _pts([[0.02, 0.078], [0.08, 0.078], [0.075, 0.115], [0.025, 0.115]]), 0.034)
	mk.box("glass", Vector3(0.05, 0.1, 0), Vector3(0.004, 0.028, 0.026))
	_part(root, "Body", mk)
	var mag := MeshKit.new()
	_side(mag)
	mag.box("steel_dark", Vector3(0, -0.075, 0), Vector3(0.04, 0.15, 0.028), 0.005)
	mag.box("polymer", Vector3(0, -0.153, 0), Vector3(0.046, 0.01, 0.032), 0.003)
	_part(root, "Mag", mag, Vector3(0, -0.04, -0.1))
	var act := MeshKit.new()
	_side(act)
	act.box("steel", Vector3.ZERO, Vector3(0.024, 0.012, 0.02))
	_part(root, "Action", act, Vector3(-0.03, 0.03, -0.18))
	_marker(root, "Muzzle", Vector3(0.37, 0.008, 0))
	_marker(root, "Sight", Vector3(-0.05, 0.1, 0))
	_marker(root, "GripR", Vector3(-0.02, -0.08, 0))
	_marker(root, "GripL", Vector3(0.19, -0.09, 0))
	root.set_meta("sight_kind", "dot")

static func _shotgun(root: Node3D) -> void:
	var mk := MeshKit.new()
	_side(mk)
	# Walnut stock with pistol-grip wrist
	mk.extrude("wood", _pts([[-0.50, -0.09], [-0.50, 0.04], [-0.40, 0.035], [-0.16, 0.02], [-0.06, 0.02], [-0.05, -0.02], [-0.09, -0.05], [-0.13, -0.075], [-0.20, -0.06], [-0.36, -0.075]]), 0.044)
	mk.box("rubber", Vector3(-0.51, -0.025, 0), Vector3(0.022, 0.13, 0.046), 0.006)
	# Receiver
	mk.extrude("steel_dark", _pts([[-0.06, -0.035], [-0.06, 0.03], [0.14, 0.03], [0.16, 0.018], [0.16, -0.035]]), 0.046)
	mk.box("steel", Vector3(0.06, 0.004, 0.0235), Vector3(0.08, 0.026, 0.002))
	mk.extrude("steel_dark", _pts([[-0.02, -0.035], [0.05, -0.035], [0.04, -0.06], [-0.02, -0.06], [-0.03, -0.05]]), 0.012)
	mk.box("steel", Vector3(0.01, -0.045, 0), Vector3(0.006, 0.022, 0.006))
	# Barrel and magazine tube
	mk.tube("steel_dark", Vector3(0.16, 0.012, 0), Vector3(0.82, 0.012, 0), 0.014, 0.013, 10)
	mk.tube("steel_dark", Vector3(0.16, -0.022, 0), Vector3(0.70, -0.022, 0), 0.013, 0.013, 10)
	mk.box("steel_dark", Vector3(0.69, -0.005, 0), Vector3(0.03, 0.045, 0.024), 0.004)
	mk.tube("brass", Vector3(0.815, 0.028, 0), Vector3(0.815, 0.034, 0), 0.003, 0.003, 6)
	mk.box("steel_dark", Vector3(0.0, 0.034, 0), Vector3(0.05, 0.008, 0.012))
	_part(root, "Body", mk)
	var pump := MeshKit.new()
	_side(pump)
	pump.extrude("wood_dark", _pts([[-0.09, -0.045], [0.09, -0.045], [0.095, -0.03], [0.09, 0.0], [-0.09, 0.0], [-0.095, -0.03]]), 0.05)
	for i in 6:
		pump.box("wood", Vector3(-0.065 + i * 0.026, -0.022, 0.0255), Vector3(0.012, 0.03, 0.002))
		pump.box("wood", Vector3(-0.065 + i * 0.026, -0.022, -0.0255), Vector3(0.012, 0.03, 0.002))
	_part(root, "Action", pump, Vector3(0, 0, -0.38))
	_shotgun_shell(root)
	_marker(root, "Muzzle", Vector3(0.83, 0.012, 0))
	_marker(root, "Sight", Vector3(-0.14, 0.05, 0))
	_marker(root, "GripR", Vector3(-0.09, -0.07, 0))
	_marker(root, "GripL", Vector3(0.38, -0.04, 0))
	root.set_meta("sight_kind", "bead")

static func _pistol(root: Node3D) -> void:
	var mk := MeshKit.new()
	_side(mk)
	mk.extrude("polymer", _pts([[-0.035, -0.012], [0.12, -0.012], [0.12, -0.03], [0.04, -0.035], [0.03, -0.04], [-0.01, -0.04], [-0.02, -0.03]]), 0.03)
	mk.extrude("polymer", _pts([[-0.04, -0.012], [0.005, -0.015], [-0.012, -0.12], [-0.055, -0.115], [-0.05, -0.04]]), 0.032)
	mk.box("rubber", Vector3(-0.03, -0.07, 0), Vector3(0.03, 0.06, 0.033), 0.002)
	mk.box("steel", Vector3(0.012, -0.028, 0), Vector3(0.005, 0.016, 0.005))
	_part(root, "Body", mk)
	var slide := MeshKit.new()
	_side(slide)
	slide.box("steel_dark", Vector3(0.04, 0.012, 0), Vector3(0.18, 0.03, 0.028), 0.004)
	for i in 5:
		slide.box("polymer", Vector3(-0.035 + i * 0.008, 0.012, 0.0142), Vector3(0.003, 0.022, 0.002))
	slide.box("steel", Vector3(0.12, 0.03, 0), Vector3(0.008, 0.008, 0.006))
	slide.box("steel", Vector3(-0.04, 0.03, 0), Vector3(0.008, 0.008, 0.016))
	slide.tube("steel_dark", Vector3(0.13, 0.012, 0), Vector3(0.135, 0.012, 0), 0.006, 0.006, 8)
	_part(root, "Action", slide)
	var mag := MeshKit.new()
	_side(mag)
	mag.push_at(Vector3.ZERO, Vector3(0, 0, 12))
	mag.box("steel_dark", Vector3(0, -0.05, 0), Vector3(0.03, 0.1, 0.022), 0.003)
	mag.pop()
	_part(root, "Mag", mag, Vector3(0, -0.02, 0.03))
	_marker(root, "Muzzle", Vector3(0.14, 0.012, 0))
	_marker(root, "Sight", Vector3(-0.15, 0.034, 0))
	_marker(root, "GripR", Vector3(-0.03, -0.07, 0))
	_marker(root, "GripL", Vector3(-0.03, -0.08, 0.02))
	root.set_meta("sight_kind", "iron")

## The single round fed in during a per-round reload (hidden at rest): a 12 gauge shell
## or a rifle cartridge.
static func _shotgun_shell(root: Node3D, kind := "shell") -> void:
	var mag := MeshKit.new()
	_side(mag)
	if kind == "cartridge":
		mag.tube("brass", Vector3(-0.01, 0, 0), Vector3(0.045, 0, 0), 0.006, 0.006, 6)
		mag.tube("brass", Vector3(0.045, 0, 0), Vector3(0.055, 0, 0), 0.006, 0.0035, 6)
		mag.tube("steel_dark", Vector3(0.055, 0, 0), Vector3(0.072, 0, 0), 0.0038, 0.001, 6)
	else:
		mag.tube("medical_red", Vector3(0, 0, 0), Vector3(0.06, 0, 0), 0.0105, 0.0105, 8)
		mag.tube("brass", Vector3(-0.012, 0, 0), Vector3(0.0, 0, 0), 0.0115, 0.0115, 8)
	var shell := _part(root, "Mag", mag, Vector3(0, -0.05, -0.05))
	shell.visible = false
