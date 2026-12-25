class_name WeaponModels
extends RefCounted
## Weapon models in a side-view frame (x = forward, y = up, z = width),
## rotated so the muzzle points along -Z.
## Child nodes: Body, Mag (removable), Action (pump/slide/charging handle),
## and markers Muzzle, Sight, GripR, GripL. Models that have one also get a Trigger.
##
## For individual sources and licences see assets/weapons/README.md.
## The procedural builders below are the fallback when an asset is missing.

const ASSET_DIR := "res://assets/weapons/%s/%s"
## Experimental high-detail set from the Hunyuan3D pipeline (tools/weapons/hy_weapons.py): same parts and
## markers, PBR materials (albedo / metallic-roughness / baked normal) kept as authored.
const HD_DIR := "res://assets/weapons_hd/%s/%s"

## Set from Game.settings.hd_weapons; weapons without an HD asset keep the low-poly one.
static var hd := false
const EquipmentSurface := preload("res://scripts/art/equipment_surface.gd")

static func build(model: String, procedural := false, allow_hd := true, scoped := false) -> Node3D:
	if model == "ar15_local" and ItemDB.AR15.installed():
		return ItemDB.AR15.build()
	var root := Node3D.new()
	root.name = "Weapon_" + model
	if not procedural and allow_hd and hd and _from_asset(root, model, HD_DIR):
		root.set_meta("hd", true)
		return root
	if not procedural and _from_asset(root, model, ASSET_DIR, scoped):
		return root
	match model:
		"rifle": _rifle(root)
		"smg": _smg(root)
		"shotgun": _shotgun(root)
		"pistol": _pistol(root)
		_: _smg(root)
	return root

const MODULE_DIR := "res://assets/weapons/%s/%s"
const CHECKPOINT_ART := "res://assets/weapons/ar15/checkpoint.glb"
static var _module_meta: Dictionary = {}

## Loose parts and the M16 retain their existing artwork.
static func _m4_furniture(folder: String, part: String) -> bool:
	return folder == "ar15" and part in ["stock_m4", "handguard_m4"]

## The weapon as this stack is built: its receiver plus a module for each fitted part.
static func build_stack(s: ItemStack, allow_hd := true) -> Node3D:
	var model := _unpainted_stack(s, allow_hd)
	if s.finish != "":
		preload("res://scripts/gunsmith/paint.gd").apply(model,s.finish)
	update_condition(model, s)
	return model

## Only state already carried by the save. Factory builds share the baked icon.
static func _stage(used: float) -> int:
	return clampi(floori(snappedf(used, 0.001) * 4.0), 0, 3)

static func _part_stage(part: ItemStack) -> int:
	var capacity := float(WeaponParts.part_of(part).get("durability", 0.0))
	return _stage(1.0 - part.durability / capacity) if capacity > 0 else 0

static func condition_key(s: ItemStack) -> String:
	if s == null:
		return ""
	var carbon := _stage(s.fouling) if s.def().has("weapon") else 0
	var glass := _stage(1.0 - s.optic) if ThermalOptic.fitted(s) else 0
	var can := _part_stage(s.parts.get("muzzle", s))
	return "" if not (carbon or glass or can) else "%d%d%d" % [carbon, glass, can]

static func update_condition(model: Node3D, s: ItemStack) -> void:
	var key := condition_key(s)
	if not model or key == model.get_meta("finish_condition", ""):
		return
	model.set_meta("finish_condition", key)
	var stages := key if key != "" else "000"
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var holder := mi.get_parent().name
		var slot := String(mi.get_meta("slot", ""))
		var stage := 0
		if holder == &"Optic" or slot == "sensor":
			stage = int(stages[1])
		elif s.def().has("part") or holder == &"Part_muzzle" or slot == "muzzle":
			stage = maxi(int(stages[0]), int(stages[2]))
		elif holder in [&"Body", &"Action"] and slot in ["", "barrel"]:
			stage = int(stages[0])
		EquipmentSurface.condition(mi, stage)

static func _unpainted_stack(s: ItemStack, allow_hd := true) -> Node3D:
	var w: Dictionary = s.def().get("weapon", {})
	if not w.has("slots"):
		return build(String(w.get("model", "")), false, allow_hd)
	var set_name := String(w.model)
	var base := _module(set_name, "receiver")
	if base.is_empty():
		return _build_with_add_ons(s, set_name, allow_hd)
	var root := Node3D.new()
	root.name = "Weapon_" + set_name
	var sockets := {}
	for key in ["GripL","GripR"]:
		if base.markers.has(key):
			sockets[key] = Transform3D(Basis.IDENTITY,_side_to_weapon(base.markers[key]))
	root.set_meta("grip_defaults",sockets)
	var use := [[base, "receiver", Vector3.ZERO, set_name]]
	var hidden := []
	var mounts: Dictionary = (base.mounts as Dictionary).duplicate()
	var layout := _stack_layout(s, mounts)
	# Modules built into the receiver (the M-77's thermal scope): always fitted, at their mount.
	var integrated: Dictionary = base.get("integrated", {})
	for model in base.get("fixed", {}):
		var fixed := _module(set_name, model)
		if not fixed.is_empty():
			use.append([fixed, model, Vector3.ZERO, set_name, "", base.fixed[model]])
	for model in integrated:
		# A fitted sensor module is the scope, so the built-in one comes off.
		if s.parts.has("sensor"):
			break
		var meta := _module(set_name, String(model))
		if not meta.is_empty():
			use.append([meta, String(model), _side_to_weapon(mounts[integrated[model]]) if mounts.has(integrated[model]) else Vector3.ZERO, set_name])
	for slot in WeaponParts.ORDER:
		if slot == "magnifier" or not s.parts.has(slot):
			continue
		# Keep the saved rear item, but omit its visual, companion and markers.
		if slot == "rear" and s.parts.has("optic") and not WeaponParts.part_of(s.parts[slot]).get("folded_backup", false):
			continue
		var fitted := WeaponParts.part_of(s.parts[slot])
		var part: String = fitted.model
		# A part borrowed from another family (AR-15 optics on a Galil) keeps its own model.
		var family := set_name if set_name == w.platform else String(fitted.platform)
		var folder := String(fitted.get("set", family))
		if folder == "ar15" and part == "muzzle_factory" and s.parts.has("barrel") and s.parts.barrel.id == "part_barrel_20":
			part = "muzzle_factory_long"
		if _module(folder, part).is_empty():
			folder = String(fitted.platform)
		var meta := _module(folder, part)
		if meta.is_empty():
			continue
		if slot in layout.missing:
			continue
		var seat := _placed(root,slot,layout,meta,mounts)
		# These shared pieces use the AK-47's absolute frame. Match the
		# AK-105's grip face and front handguard collar on this host only.
		if set_name == "ak105":
			if part == "ak47/zenit_rk3a":
				seat += Vector3(0, 0.004, -0.041)
			elif part == "ak47/short_tactical_handguard":
				seat.z -= 0.005
		var rotation := _turn(meta,seat,slot)
		_record_mount(root, slot, meta, seat, Transform3D(rotation.basis, seat + rotation.basis * _side_to_weapon(meta.origin)))
		use.append([meta, part, seat, folder, s.parts[slot].finish, slot])
		mounts.merge(meta.mounts, true)
		var extra: Dictionary = meta.get("companion", {})
		if not extra.is_empty() and mounts.has(extra.mount):
			use.append([_module(folder, extra.model), extra.model, _side_to_weapon(mounts[extra.mount]), folder, "", slot])
			# The front leaf replaces the fixed post only when its rail exists.
			if fitted.get("own_front",false) and extra.mount == "front":
				hidden.append("FrontSight")
	for u in use:
		hidden.append_array(u[0].get("hides", []))
	for fitted in s.parts.values():
		hidden.append_array(WeaponParts.part_of(fitted).get("hides", []))
	if w.get("no_irons", false):
		hidden.append_array(["FrontSight", "RearSight"])
	if s.parts.has("optic"):
		hidden.append_array(["FrontSight", "RearSight"])
		hidden.append_array(base.get("optic_hides", []))
	var holders := {}
	for part in ["Body", "Mag", "Action", "Trigger"]:
		holders[part] = Node3D.new()
		holders[part].name = part
		root.add_child(holders[part])
	var moving := {"Magazine": "Mag", "ChargingHandle": "Action", "Trigger": "Trigger"}
	if set_name == "fmg9":
		for joint in ["FoldingStock", "FoldingGrip"]:
			var pivot := Node3D.new()
			pivot.name = joint
			root.add_child(pivot)
			holders[joint] = pivot
			moving[joint] = joint
	var marks := {}
	# The imported scene uses the same module origins and node names as the shared kit.
	var m4_art: Node
	# Only the paired Collector cosmetics change the underlying Galil artwork.
	# Keep the normal module metadata, pivots and loose item previews in either case.
	var ace: bool = s.id == "rifle_galil" and s.parts.has("handguard") and s.parts.has("stock") \
			and s.parts.handguard.id == "part_galil_handguard_modern" and s.parts.stock.id == "part_galil_stock_modern"
	for u in use:
		var scene: Node
		if _m4_furniture(u[3], u[1]):
			if not m4_art:
				m4_art = _scene(CHECKPOINT_ART).instantiate()
			scene = m4_art
		elif ace and u[3] == "galil" and u[1] in ["receiver", "barrel_long", "grip_factory", "muzzle_factory"]:
			scene = _scene(MODULE_DIR % [u[3], u[1]] + "_ace.glb").instantiate()
		else:
			scene = _scene(MODULE_DIR % [u[3], u[1]] + ".glb").instantiate()
		var slot_key := String(u[5]) if u.size()>5 else ""
		var turn := _turn(u[0],u[2],slot_key)
		var at: Vector3 = u[2] + turn.basis * _side_to_weapon(u[0].origin)
		# Only the rendered shell moves. Preserve animation, hand and effect
		# markers, including the absolute factory pieces. The ACE barrel ends
		# earlier than the standard one, even with the same nominal socket.
		if slot_key == "muzzle" and s.parts.has(slot_key) and not u[0].get("absolute",false):
			if ace:
				at.z += 0.0047 if u[0].get("seat","") == "muzzle_base" else 0.0038
			elif set_name == "fmg9" and s.parts[slot_key].id == "part_flash_hider":
				at.z += 0.0004
		var is_optic: bool = String(u[1]).begins_with("scope_") or bool(u[0].get("optic", false)) \
				or (s.parts.has("optic") and u[1] == WeaponParts.part_of(s.parts.optic).model)
		if is_optic and not holders.has("Optic"):
			holders["Optic"] = Node3D.new()
			holders["Optic"].name = "Optic"
			holders["Optic"].position = at
			if u[0].has("lens_radius"):
				holders["Optic"].set_meta("lens_radius", float(u[0].lens_radius))
			root.add_child(holders["Optic"])
		var part_holder: Node3D
		if is_optic:
			part_holder = holders.Optic
		elif slot_key == "riser":
			part_holder = Node3D.new()
			part_holder.name = "Part_riser"
			part_holder.position = at
			root.add_child(part_holder)
		var whole: bool = u[0].nodes is String
		for src in _sources(scene, u[0].nodes):
			var node_name := String(src.name)
			if not whole and node_name in hidden:
				continue
			var xf := turn * _relative_xf(src, scene)
			var holder: Node3D = part_holder if part_holder else holders["Body" if whole else moving.get(node_name, "Body")]
			if not whole and moving.has(node_name):
				holder.position = at + xf.origin
			var m := MeshInstance3D.new()
			m.name = "Mesh"
			if set_name == "fmg9" and u[1] == "receiver":
				m.set_meta("finish_region", node_name)
			if u.size() > 5:
				m.set_meta("slot",u[5])
			m.mesh = src.mesh
			m.transform = Transform3D(xf.basis, at + xf.origin - holder.position)
			_finish(m, String(u[4]) if u.size() > 4 else "", u[1])
			_clear_glass(m, String(u[0].get("see_through", "")))
			_open_tube(m, u[0].get("open_tube", []))
			EquipmentSurface.apply(m)
			holder.add_child(m)
		if scene != m4_art:
			scene.free()
		for k in u[0].markers:
			if k == "ScopeLens" and holders.has("Optic"):
				var lens := Marker3D.new()
				lens.name = k
				lens.position = _side_to_weapon(u[0].markers[k])
				holders["Optic"].add_child(lens)
			else:
				marks[k] = turn.basis * _side_to_weapon(u[0].markers[k]) + u[2]
	if m4_art:
		m4_art.free()
	if ace and s.parts.has("barrel") and not s.parts.has("muzzle"):
		marks.Muzzle = Vector3(0, 0, -0.4587)
	for k in marks:
		var mk := Marker3D.new()
		mk.name = k
		mk.position = marks[k]
		root.add_child(mk)
	root.set_meta("sight_kind", WeaponParts.sight_kind(s))
	_add_magnifier(root, s)
	root.set_meta("real", String(base.real))
	return root

## At kilometre-scale map coordinates, separately rounded world positions can
## move a sight several pixels relative to the receiver. Put the translation
## into each held mesh once so the resting pieces share one render origin.
## Keep the original sockets and animated pivots, including their scales.
static func align_held_meshes(root: Node3D, cache: Dictionary) -> void:
	var magnifier := root.get_node_or_null("Part_magnifier") as Node3D
	if magnifier and not root.has_node("MagnifierMount"):
		_rig_magnifier(root, magnifier)
	# The saddle stays on the rail when the lens swings aside.
	var carrier := root.get_node_or_null("Part_magnifier/Carrier") as Node3D
	if carrier:
		var seat := _relative_xf(carrier, root)
		carrier.reparent(root, false)
		carrier.transform = seat
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var source := mi.mesh as ArrayMesh
		if not source or mi.skin or source.get_blend_shape_count() > 0:
			continue
		var frame := _relative_xf(mi, root)
		if frame.origin.is_zero_approx() or frame.basis.determinant() == 0.0:
			continue
		var shift := frame.basis.inverse() * frame.origin
		# Loose rounds are generated anew for each view. Their shape only
		# depends on the cartridge type, so both rigs can use one copy.
		var key := [mi.get_meta("round_kind", source), shift]
		if not cache.has(key):
			cache[key] = _shift_mesh(source, shift)
		if not cache[key]:
			continue
		# A directly animated submesh needs its original transform as a
		# parent. The clip can then keep writing to the same path.
		if mi.has_meta("animated_mesh"):
			var pivot := Node3D.new()
			pivot.transform = mi.transform
			var parent := mi.get_parent()
			parent.remove_child(mi)
			pivot.name = mi.name
			parent.add_child(pivot)
			mi.name = "Mesh"
			mi.transform = Transform3D.IDENTITY
			pivot.add_child(mi)
		mi.mesh = cache[key]
		mi.position -= mi.basis * shift
		for i in source.get_surface_count():
			var material := mi.get_active_material(i) as ShaderMaterial
			if material and material.shader == EquipmentSurface.SURFACE:
				mi.set_instance_shader_parameter(&"held_mesh_shift", shift)
				break

static var _hinges := {}

static func _rig_magnifier(root: Node3D, part: Node3D) -> void:
	var tube := part.get_node("Mesh") as MeshInstance3D
	var source := tube.mesh as ArrayMesh
	# Reuse the split across both rigs and subsequent weapon swaps.
	if not _hinges.has(source):
		_hinges[source] = _split_magnifier(source)
	var pieces: Array = _hinges[source]
	var overrides := []
	for i in source.get_surface_count():
		overrides.append(tube.get_surface_override_material(i))
	var mount := MeshInstance3D.new()
	mount.name = "MagnifierMount"
	mount.mesh = pieces[0]
	tube.mesh = pieces[1]
	# Empty sections disappear in a split. Keep each original override
	# (including instance paint and wear) on the corresponding new surface.
	for mesh: MeshInstance3D in [mount,tube]:
		for i in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(i,overrides[mesh.mesh.get_meta("source_surfaces")[i]])
	root.add_child(mount)
	mount.transform = part.transform
	var pin := Vector3(-0.01445, 0.0192, 0)
	match part.get_meta("model_set"):
		"m249_para":
			pin = Vector3(0.0177, 0.0531, 0)
		"m249":
			# Field art is folded. Open it around its pin, then seat
			# both pieces so the eyepiece stays on the sight axis.
			pin = Vector3(0.01735, 0.05465, 0)
			var lens := (part.get_node("ScopeLens") as Node3D).position
			var turn := Basis(Vector3.FORWARD, PI / 2)
			tube.transform = Transform3D(turn, lens - turn * lens)
			mount.translate_object_local(tube.transform * pin - pin)
			pin = tube.transform * pin
	part.set_meta("hinge", pin)

## The imported meshes combine the shoe and barrel. Follow connected
## triangles from the rail contact area to keep the whole bracket fixed.
static func _split_magnifier(source: ArrayMesh) -> Array:
	var pieces := [ArrayMesh.new(), ArrayMesh.new()]
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var links := {}
		var pending := []
		for i in range(0, indices.size(), 3):
			var a := points[indices[i]]
			var b := points[indices[i+1]]
			var c := points[indices[i+2]]
			links.get_or_add(a, []).append(b)
			links.get_or_add(b, []).append(c)
			links.get_or_add(c, []).append(a)
		for v: Vector3 in links:
			if v.y < 0.0125:
				pending.append(v)
		var fixed := {}
		while not pending.is_empty():
			var point: Vector3 = pending.pop_back()
			if not fixed.has(point):
				fixed[point] = true
				pending.append_array(links[point])
		var groups := [PackedInt32Array(), PackedInt32Array()]
		for index in indices:
			groups[0 if fixed.has(points[index]) else 1].append(index)
		for i in 2:
			if groups[i].is_empty():
				continue
			var piece: ArrayMesh = pieces[i]
			arrays[Mesh.ARRAY_INDEX] = groups[i]
			piece.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			piece.surface_set_material(piece.get_surface_count()-1, source.surface_get_material(surface))
			var slots: Array = piece.get_meta("source_surfaces",[])
			slots.append(surface)
			piece.set_meta("source_surfaces",slots)
	return pieces

## Godot 4 stores compressed positions relative to the surface AABB. For
## uncompressed 3D surfaces the leading stream is tightly packed float3.
## Retain all other streams, material references and LOD index buffers.
static func _shift_mesh(source: ArrayMesh, shift: Vector3) -> ArrayMesh:
	var surfaces: Array = source.get("_surfaces")
	for info: Dictionary in surfaces:
		if info.format & (Mesh.ARRAY_FLAG_USE_2D_VERTICES | Mesh.ARRAY_FORMAT_BONES):
			return null
		var bounds: AABB = info.aabb
		bounds.position += shift
		info.aabb = bounds
		if not (info.format & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES):
			var data: PackedByteArray = info.vertex_data
			var end := int(info.vertex_count) * 12
			if data.size() < end:
				return null
			var points := data.slice(0, end).to_vector3_array()
			var translated := (Transform3D(Basis.IDENTITY, shift) * points).to_byte_array()
			translated.append_array(data.slice(end))
			info.vertex_data = translated
	var result := ArrayMesh.new()
	result.set("_surfaces", surfaces)
	return result

## A single-piece gun with attachments bolted to its mounts. Each part keeps its own model, hides
## the furniture it replaces and may offer mounts to the parts after it (a handguard's rails).
static func _build_with_add_ons(s: ItemStack, set_name: String, allow_hd: bool) -> Node3D:
	# The experimental AK scene bakes in the factory appearance. Never layer
	# the modular meshes over it or use it for a stripped or customized item.
	if set_name == "ak47" and allow_hd and hd:
		var factory: Dictionary = s.def().weapon.factory
		allow_hd = s.parts.size() == factory.size()
		for slot in factory:
			if not s.parts.has(slot) or s.parts[slot].id != factory[slot] or s.parts[slot].finish != "":
				allow_hd = false
				break
	# The matching set uses the supplied exterior in the same coordinate frame
	# as its seven independent modules. Mixed builds retain the modular host.
	var root: Node3D
	if set_name == "ak47" and (not s.parts.has("muzzle") or s.parts.muzzle.id == "part_ak_muzzle_factory") \
			and ["handguard", "stock", "grip", "mount"].all(
			func(k): return s.parts.has(k) and s.parts[k].id.begins_with("part_ak_zenit_")):
		root = Node3D.new()
		root.name = "Weapon_ak47"
		if not _from_asset(root, set_name, "res://assets/weapons/attachments/%s/zenit_%s", s.parts.has("optic")):
			root.free()
			root = null
	var host_art := "zenit_ak47" if root != null else set_name
	if root == null:
		root = build(set_name, false, allow_hd, s.parts.has("optic"))
	if root.get_meta("hd", false) and set_name == "ak47":
		return root
	var sockets := {}
	for key in ["GripL","GripR"]:
		var marker := root.get_node_or_null(key) as Node3D
		if marker:
			sockets[key] = marker.transform
	root.set_meta("grip_defaults",sockets)
	var mounts: Dictionary = (root.get_meta("mounts", {}) as Dictionary).duplicate()
	var layout := _stack_layout(s, mounts)
	var groups: Dictionary = WeaponStats.host("%s/%s" % [set_name, set_name]).get("groups", {})
	var hidden := {}
	# Factory furniture is a part of its own: an empty slot shows nothing, not the host's mesh.
	for slot in s.def().weapon.get("factory", {}):
		hidden[slot] = true
	for slot in WeaponParts.ORDER:
		if slot == "magnifier" or not s.parts.has(slot):
			continue
		var part := WeaponParts.part_of(s.parts[slot])
		var folder := String(part.get("set", part.platform))
		var model := String(part.model)
		if host_art == "zenit_ak47" and s.parts[slot].id == "part_ak_muzzle_factory":
			folder = "attachments"
			model = "ak47/zenit_muzzle_factory"
		var meta := _module(folder, model)
		# A cheek rest or rail cover sits on top of furniture, it does not replace it.
		if slot in ["handguard", "stock", "grip"]:
			hidden[slot] = true
		for group in meta.get("hides", []) + part.get("hides", []):
			hidden[group] = true
		if slot in layout.missing:
			continue
		if slot != "magazine" and not meta.get("absolute", false) and not mounts.has(slot) and not layout.seats.has(slot):
			continue
		if slot == "muzzle" and meta.get("seat", "") != "" and mounts.has(meta.seat):
			hidden["muzzle"] = true
		var at := _placed(root,slot,layout,meta,mounts)
		# The long Vektor shell wraps down at its front edge. Move the
		# asymmetric grip's visual frame and hand together to clear it.
		if slot == "under" and s.id == "smg_vektor_m45" and s.parts[slot].id == "part_afg_jrc3":
			at.z += .012
		var node := build_part(folder, model, part.get("hides", []), s.parts[slot].finish)
		if slot == "magazine":
			# The AK carries its standard magazine in the host scene. Reuse
			# the animated socket for the replacement in both AK exteriors.
			var mag := root.get_node("Mag") as Node3D
			for child in mag.get_children():
				child.free()
			mag.add_child(node)
			continue
		node.name = "Optic" if slot == "optic" else "Part_" + String(slot)
		# Some supplied meshes use a different pivot on the narrower modular body.
		# Keep the loose preview and the cached mesh shared between both builds.
		var placement: Dictionary = meta.get("placements", {}).get(host_art, meta)
		var rotation := _turn(meta,at,slot).basis
		if s.id == "smg_vektor_m45" and slot == "cover" and s.parts[slot].id == "part_rail_covers":
			# Seat the full ladder behind the raised sight on the sloping shell.
			at.z += .0235
			at.y += .0003 + (-at.z - .1915) * .07
			rotation = Basis(Vector3.RIGHT, .07)
		node.transform = Transform3D(rotation, at + rotation * _side_to_weapon(placement.get("origin", [0, 0, 0])))
		_record_mount(root, slot, meta, at, node.transform)
		if meta.has("lens_radius"):
			node.set_meta("lens_radius", float(meta.lens_radius))
		root.add_child(node)
		mounts.merge(meta.get("mounts", {}), true)
		var marks: Dictionary = meta.get("markers", {})
		for k in marks:
			# The scope's lens travels with the optic; everything else is the weapon's.
			var parent: Node3D = node if k == "ScopeLens" else root
			var mk := parent.get_node_or_null(String(k)) as Marker3D
			if mk == null:
				mk = Marker3D.new()
				mk.name = k
				parent.add_child(mk)
			mk.position = _side_to_weapon(marks[k]) if parent == node else at + rotation * _side_to_weapon(marks[k])
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var group = mi.get_meta("group", "")
		if group == "hornet_sleeve" and not s.parts.has("handguard"):
			mi.mesh = _exposed_hornet_sleeve(mi.mesh)
		elif group == "lodge_body" and not s.parts.has("stock"):
			mi.mesh = _without_lodge_guard(mi.mesh)
		if (hidden.has(group) and groups.has(group)) or (s.parts.has("optic") and group == "iron_sight"):
			mi.get_parent().remove_child(mi)
			mi.free()
	if hidden.has("muzzle") and not s.parts.has("muzzle") and mounts.has("muzzle_base"):
		root.get_node("Muzzle").position = _side_to_weapon(mounts.get("bare_muzzle", mounts.muzzle_base))
	# Without an optic the gun keeps its own sights (a bead stays a bead).
	if s.parts.has("optic"):
		root.set_meta("sight_kind", WeaponParts.sight_kind(s))
		_add_magnifier(root, s)
	return root

static var _hornet_sleeve: ArrayMesh

## The Hornet export ends the sleeve inside the solid handguard. With the
## guard off, shift only the rear rim back into the receiver. Keep the front
## collar, material, wear masks and fitted weapon's shared mesh untouched.
static func _exposed_hornet_sleeve(source: ArrayMesh) -> ArrayMesh:
	if _hornet_sleeve:
		return _hornet_sleeve
	var result := ArrayMesh.new()
	var surfaces: Array = source.get("_surfaces")
	for i in source.get_surface_count():
		var arrays := source.surface_get_arrays(i)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for j in points.size():
			if points[j].z > -0.395:
				points[j].z += 0.126
		arrays[Mesh.ARRAY_VERTEX] = points
		var lods := _merged_lods([{"info": surfaces[i], "scale": 3.0}], arrays)
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
		result.surface_set_material(i, source.surface_get_material(i))
	_hornet_sleeve = result
	return result

static var _lodge_bodies := {}

## The Model 700 export joins the two stock-mounted guard shells to Body.
## There is a clear gap in local Y between those shells and the receiver on
## both sight variants. Omit the shells at every LOD while the stock is off.
static func _without_lodge_guard(source: ArrayMesh) -> ArrayMesh:
	if _lodge_bodies.has(source):
		return _lodge_bodies[source]
	var result := ArrayMesh.new()
	var surfaces: Array = source.get("_surfaces")
	for i in source.get_surface_count():
		var arrays := source.surface_get_arrays(i)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var lods := _merged_lods([{"info": surfaces[i], "scale": 1.0}], arrays)
		arrays[Mesh.ARRAY_INDEX] = _lodge_body_indices(points, arrays[Mesh.ARRAY_INDEX])
		for error in lods:
			lods[error] = _lodge_body_indices(points, lods[error])
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
		result.surface_set_material(i, source.surface_get_material(i))
	_lodge_bodies[source] = result
	return result

static func _lodge_body_indices(points: PackedVector3Array, indices: PackedInt32Array) -> PackedInt32Array:
	var kept := PackedInt32Array()
	for j in range(0, indices.size(), 3):
		if points[indices[j]].y >= -0.03385:
			kept.append(indices[j])
			kept.append(indices[j + 1])
			kept.append(indices[j + 2])
	return kept

## Preserve the actual part frame even when its meshes are flattened into Body.
## Marker metadata is seat-relative. Mesh vertices are relative to the part pivot.
static func _record_mount(root: Node3D, slot: String, meta: Dictionary, seat: Vector3, frame: Transform3D) -> void:
	var marks: Dictionary = meta.get("markers", {})
	var mounted: Dictionary = root.get_meta("grip_mounts", {})
	var entry := {"frame": frame}
	for key in ["GripL", "GripR"]:
		if marks.has(key):
			var turn := frame.basis.orthonormalized()
			entry[key] = Transform3D(turn, seat + turn * _side_to_weapon(marks[key]))
	mounted[slot] = entry
	root.set_meta("grip_mounts", mounted)

## Keep the same paired preview on both modular and single-scene hosts.
static func _add_magnifier(root: Node3D, s: ItemStack) -> void:
	if not s.parts.has("magnifier") or not s.parts.has("optic"):
		return
	var optic := root.get_node_or_null("Optic") as Node3D
	var sight := root.get_node_or_null("Sight") as Marker3D
	if not optic or not sight:
		return
	var item: ItemStack = s.parts.magnifier
	var part := WeaponParts.part_of(item)
	var meta := _module(part["set"], part.model)
	var extra := build_part(part["set"], part.model, [], item.finish)
	extra.name = "Part_magnifier"
	extra.set_meta("model_set", part["set"])
	var pair: Array = WeaponParts.Rails.pairing(s.parts)
	if pair.is_empty():
		extra.free()
		return
	var lens := Marker3D.new()
	lens.name = "ScopeLens"
	lens.position = _side_to_weapon(meta.markers.ScopeLens)
	extra.add_child(lens)
	extra.set_meta("lens_radius", float(meta.lens_radius))
	# Pairing also carries legacy editor clearance weights. Those belong to
	# saved stop selection only. Both meshes retain their loose-item basis.
	var spacing := float(pair[0]) * .001
	var tall: bool = part["set"] == "m249_para"
	var forward_foot: bool = s.parts.optic.id in ["part_m249_optic","part_m249_para_optic"]
	if s.parts.optic.id in ["part_red_dot_micro", "part_vzor4"]:
		spacing = .088
	elif tall and forward_foot:
		spacing = .085
	extra.position = optic.position + Vector3.BACK * spacing
	root.add_child(extra)
	var front := WeaponParts.part_of(s.parts.optic)
	var front_meta := _module(front.get("set",front.platform),front.model)
	var foot_y := optic.position.y - float(front_meta.origin[1])
	var rail_y := foot_y - WeaponParts.Rails.optic_lift(s.parts)
	# A short front housing needs a separate plinth when paired with the
	# tall hinge. Move the sight marker with its housing for flip-out ADS.
	var lift := rail_y + lens.position.y - sight.position.y
	if lift > .002:
		optic.position.y += lift
		sight.position.y += lift
		_pair_support(optic,foot_y,lift,-26 if forward_foot else 6)
	extra.position.y = sight.position.y - lens.position.y
	var field: bool = tall and s.parts.has("riser") and s.parts.optic.id == "part_m249_optic"
	if field:
		# The factory Field camera is slightly above and behind the Para
		# eyepiece. Preserve the old camera point without enlarging the art.
		extra.position.y = rail_y
	if item.id == "part_magnifier_3x" and s.parts.has("riser"):
		_m249_magnifier_carrier(extra, s, rail_y)
	elif extra.position.y - rail_y > .002:
		_pair_support(extra,rail_y,extra.position.y - rail_y,-36 if tall else 25)
	root.set_meta("front_sight", sight.position)
	# A separate marker preserves the Para's authored sight axis and hinge.
	# Only the player camera needs to frame its off-centre eyepiece.
	if meta.markers.has("Sight"):
		sight.position = extra.transform * _side_to_weapon(meta.markers.Sight)
		if field:
			sight.position += Vector3(0,.0015,.00121277)
		root.set_meta("eyepiece_offset", extra.transform * lens.position - sight.position - Vector3.FORWARD * 0.010)
	else:
		sight.position = extra.transform * lens.position + Vector3.BACK * 0.011

static var _m249_carriers := {}

## Static, rounded shoe between the rail and a lifted visual. Independent
## of the glass and animated hinge, like the existing Field saddle.
static func _pair_support(holder: Node3D, bottom: float, height: float, z: int) -> void:
	var key := [z,roundi(height*100000)]
	if not _m249_carriers.has(key):
		var mk := MeshKit.new()
		mk.push_at(Vector3.ZERO,Vector3.ZERO,Vector3.ONE*.001)
		var h := height*1000
		# The two rear housings have their feet on opposite ends.
		var depth := 29.0 if z in [-36,25] else 38.0
		mk.box("steel_dark",Vector3(0,0,z),Vector3(28,3,depth+3),.7)
		mk.box("metal_black",Vector3(0,h*.5,z),Vector3(19,h+1,depth),1)
		mk.box("steel_dark",Vector3(0,h,z),Vector3(24,3,depth+1),.5)
		for side in [-1,1]:
			for offset in [-1,1]:
				var at := Vector3(side*9,h*.5,z+offset*depth*.31)
				mk.tube("steel_dark",at,at+Vector3.RIGHT*side*1.6,2.5,2.2,16)
		mk.pop()
		_m249_carriers[key] = mk.build()
	var shoe := MeshInstance3D.new()
	shoe.name = "Carrier"
	shoe.mesh = _m249_carriers[key]
	shoe.position.y = bottom - holder.position.y
	EquipmentSurface.apply(shoe,true)
	holder.add_child(shoe)

## Raising the optic leaves the generic magnifier above the rail.
## Its sculpted saddle follows the part, leaving loose and factory art alone.
## The optional folded sight already fills the lower portion of the casting.
static func _m249_magnifier_carrier(extra: Node3D, s: ItemStack, rail_y: float) -> void:
	var folded := s.parts.has("rear") and s.id in ["lmg_m249_field", "lmg_m249_para"] and not s.rail_positions.has("optic")
	var key: String = "folded" if folded else s.parts.optic.id
	if not _m249_carriers.has(key):
		var mk := MeshKit.new()
		mk.push_at(Vector3(0, 0, 0.027), Vector3.ZERO, Vector3.ONE * 0.001)
		# Narrow crown inside the shoe, with a rolled edge below its side plates.
		mk.box("steel_dark", Vector3(0, 4.25, 0), Vector3(15.5, 10, 32), 1.1)
		mk.box("steel_dark", Vector3(0, -0.45, 0), Vector3(33, 2, 35), 0.5)
		if not folded:
			# Flare the lower edge onto the sloped cover. The recessed web
			# and two raised bosses break up the broad faces in inspection.
			var floor_y := rail_y - 0.0013 - extra.position.y
			floor_y *= 1000.0
			var mid := floor_y * 0.5
			mk.box("steel_dark", Vector3(0, floor_y + 2.8, -3), Vector3(32, 5.6, 42), 1)
			mk.box("metal_black", Vector3(0, mid, -2), Vector3(22, -floor_y - 3, 33), 2)
			for sign: float in [-1.0, 1.0]:
				var z := -2.0 + sign * 10.5
				mk.box("steel_dark", Vector3(0, mid, z), Vector3(27, -floor_y - 1, 11), 1.25,
						Vector3(-sign * 10, 0, 0))
				for side: float in [-1.0, 1.0]:
					var center := Vector3(13.3 * side, mid, z)
					var axis := Vector3.RIGHT * side
					mk.tube("metal_black", center, center + axis * 0.8, 4.2, 4.0, 20)
					mk.tube("steel_dark", center + axis * 0.7, center + axis * 1.55, 3.2, 2.8, 16)
					mk.tube("metal_black", center + axis * 1.5, center + axis * 1.6, 1.65, 1.65, 6)
		mk.pop()
		_m249_carriers[key] = mk.build()
	var carrier := MeshInstance3D.new()
	carrier.name = "Carrier"
	carrier.mesh = _m249_carriers[key]
	EquipmentSurface.apply(carrier, true)
	extra.add_child(carrier)

static func _stack_layout(s: ItemStack, mounts: Dictionary) -> Dictionary:
	var rails := WeaponParts.Rails
	var layout := rails.resolve(s.id, s.parts, s.rail_positions)
	# Fixed scopes share their authored socket with the riser underneath.
	if s.parts.has("riser") and mounts.has("optic") and not rails.movable(s.parts, "optic"):
		var seat := _side_to_weapon(mounts.optic)
		layout.seats.riser = {"seat": seat}
		layout.seats.optic = {"seat": seat + Vector3.UP * rails.optic_lift(s.parts), "key": ["top", 0]}
	return layout

static func _placed(root: Node3D, slot: String, layout: Dictionary, meta: Dictionary, mounts: Dictionary) -> Vector3:
	if not layout.seats.has(slot):
		return _seat(meta,mounts,slot)
	var row: Dictionary = layout.seats[slot]
	if slot == "optic":
		# Keep the shoulder at its default depth while the glass travels.
		root.set_meta("sight_travel",float(row.key[1])*WeaponParts.Rails.STEP*0.001)
	return row.seat

## Where a module goes: at its own place on the host, or on the mount for its slot. A muzzle device
## screws on where the host's own one starts, if the host says where that is.
static func _seat(meta: Dictionary, mounts: Dictionary, slot: String) -> Vector3:
	if meta.get("absolute", false):
		return Vector3.ZERO
	var key := String(meta.get("seat", ""))
	if key == "" or not mounts.has(key):
		key = slot
	return _side_to_weapon(mounts[key]) if mounts.has(key) else Vector3.ZERO

## Positive and negative lateral sockets face opposite ways. The P9
## accessory socket is below the barrel and faces down.
static func _turn(meta: Dictionary, at: Vector3, slot := "") -> Transform3D:
	if slot != "side" or meta.get("absolute",false):
		return Transform3D.IDENTITY
	var from_right := bool(meta.get("mirror_side",false))
	if is_zero_approx(at.x):
		return Transform3D(Basis(Vector3.BACK,-PI*0.5 if from_right else PI*0.5),Vector3.ZERO)
	if (at.x < 0) == from_right:
		return Transform3D(Basis(Vector3.BACK, PI), Vector3.ZERO)
	return Transform3D.IDENTITY

## The meshes of a module: the named ones, or all of them for "*".
static func _sources(scene: Node, nodes) -> Array:
	if nodes is String:
		return scene.find_children("*", "MeshInstance3D", true, false)
	var out := []
	for n in nodes:
		var src := scene.find_child(n, true, false) as MeshInstance3D
		if src != null:
			out.append(src)
	return out

const FINISH_PATH := "res://assets/weapons/attachments/shared_materials/%s.tres"
## Material names that take a finish; rubber, optics, steel and wood keep their own.
const COATED := ["Polymer", "Anodized", "Olive", "Tan", "Worn", "Composite"]

## A finish recolors an atlas. Keep the normal and packed response maps so
## custom colors retain the same surface relief as the original game art.
static var _painted_materials := {}

static func _painted(source: StandardMaterial3D, paint: StandardMaterial3D) -> StandardMaterial3D:
	if not source.normal_enabled or not source.normal_texture or not source.ao_enabled or not source.ao_texture \
			or source.roughness_texture != source.ao_texture or source.metallic_texture != source.ao_texture:
		return paint
	var key := [paint, source.normal_texture, source.ao_texture, source.cull_mode, source.normal_scale]
	if not _painted_materials.has(key):
		var coated := source.duplicate() as StandardMaterial3D
		coated.resource_name = paint.resource_name
		coated.albedo_texture = paint.albedo_texture
		coated.albedo_color = paint.albedo_color
		coated.metallic = paint.metallic
		# The matte black swatch (0.70) uses the full packed roughness range.
		coated.roughness = minf(1.0, paint.roughness / 0.70)
		_painted_materials[key] = coated
	return _painted_materials[key]

# Older accessory exports omit the "Attachment" prefix. Restrict paint to
# the actual housing so their rubber, bare fasteners and contacts stay intact.
const LEGACY_COATS := {
	"muzzle/flash_hider": ["Metal", "Polymer"],
	"muzzle/heavy_muzzle_brake": ["Attachment | Steel"],
	"smg/skeleton_folding_stock": ["Metal", "Polymer"],
}

static func _finish(m: MeshInstance3D, finish: String, part: String) -> void:
	if finish == "" or not ResourceLoader.exists(FINISH_PATH % finish):
		return
	var mat := load(FINISH_PATH % finish) as StandardMaterial3D
	for surface in m.mesh.get_surface_count():
		var source := m.mesh.surface_get_material(surface)
		if not source is StandardMaterial3D:
			continue
		if source.resource_name in LEGACY_COATS.get(part, []) or (source.resource_name.begins_with("Attachment") and COATED.any(func(k): return source.resource_name.ends_with(k))):
			m.set_surface_override_material(surface, _painted(source, mat))

static var _scenes := {}

## Weapon models are held once loaded. Released, they were read again on every draw, and each
## fresh copy was aged texel by texel on the way in.
static func _scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		_scenes[path] = load(path) as PackedScene
	return _scenes[path]

## Dot and reflex sights are looked through: their glass becomes a faint tint.
static func _clear_glass(m: MeshInstance3D, named: String) -> void:
	if named == "":
		return
	for surface in m.mesh.get_surface_count():
		var source := m.mesh.surface_get_material(surface)
		if source != null and source.resource_name.contains(named):
			m.set_surface_override_material(surface, _glass())

static var _opened := {}

## Removes a sight tube's end caps: faces across the barrel whose corners are all inside the bore.
## `tube` is [axis height, bore radius] in the part's frame. The imported mesh is left as it is.
static func _open_tube(m: MeshInstance3D, tube: Array) -> void:
	if tube.size() < 2:
		return
	var source := m.mesh
	if not _opened.has(source):
		var axis := Vector2(0.0, float(tube[0]))
		var bore := float(tube[1])
		var xf := m.transform
		var out := ArrayMesh.new()
		for surface in source.get_surface_count():
			var arrays := source.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vertices.size()))
			var kept := PackedInt32Array()
			for i in range(0, index.size(), 3):
				var a := xf * vertices[index[i]]
				var b := xf * vertices[index[i + 1]]
				var c := xf * vertices[index[i + 2]]
				var inside := [a, b, c].all(func(v: Vector3): return Vector2(v.x, v.y).distance_to(axis) <= bore)
				if not (inside and absf((b - a).cross(c - a).normalized().z) > 0.9):
					kept.append_array(index.slice(i, i + 3))
			if kept.is_empty():
				continue
			arrays[Mesh.ARRAY_INDEX] = kept
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var at := out.get_surface_count() - 1
			out.surface_set_material(at, source.surface_get_material(surface))
		_opened[source] = out
	# Overrides are by surface, so they have to be carried to the copy by material.
	var overrides := {}
	for surface in source.get_surface_count():
		if m.get_surface_override_material(surface) != null:
			overrides[source.surface_get_material(surface)] = m.get_surface_override_material(surface)
	m.mesh = _opened[source]
	for surface in m.mesh.get_surface_count():
		var material := m.mesh.surface_get_material(surface)
		if overrides.has(material):
			m.set_surface_override_material(surface, overrides[material])

static var _glass_material: StandardMaterial3D

static func _glass() -> StandardMaterial3D:
	if _glass_material == null:
		_glass_material = StandardMaterial3D.new()
		_glass_material.resource_name = "SightGlass"
		_glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_glass_material.albedo_color = Color(0.3, 0.75, 0.7, 0.1)
	return _glass_material

static func _module(set_name: String, part: String) -> Dictionary:
	var path := MODULE_DIR % [set_name, part]
	if not _module_meta.has(path):
		var ok := ResourceLoader.exists(path + ".glb") and FileAccess.file_exists(path + ".json")
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path + ".json")) if ok else null
		var meta: Dictionary = parsed if parsed is Dictionary else {}
		var extra: Dictionary = WeaponStats.host("%s/%s" % [set_name, part]).get("mounts", {})
		if not meta.is_empty() and not extra.is_empty():
			meta.mounts = (meta.get("mounts", {}) as Dictionary).merged(extra)
		_module_meta[path] = meta
	return _module_meta[path]

## One loose part, for its item model and icon.
static func build_part(set_name: String, part: String, hides := [], finish := "") -> Node3D:
	var root := Node3D.new()
	var meta := _module(set_name, part)
	if meta.is_empty():
		return root
	var key := "%s/%s/%s/%s" % [set_name, part, ",".join(PackedStringArray(hides)), finish]
	if _merged.has(key):
		var whole := MeshInstance3D.new()
		whole.name = "Mesh"
		whole.mesh = _merged[key]
		EquipmentSurface.apply(whole)
		root.add_child(whole)
		return root
	var path := CHECKPOINT_ART if _m4_furniture(set_name, part) else MODULE_DIR % [set_name, part] + ".glb"
	var scene := _scene(path).instantiate()
	for src in _sources(scene, meta.nodes):
		if not meta.nodes is String and String(src.name) in hides:
			continue
		var m := MeshInstance3D.new()
		m.mesh = src.mesh
		m.transform = _relative_xf(src, scene)
		_finish(m, finish, part)
		_clear_glass(m, String(meta.get("see_through", "")))
		_open_tube(m, meta.get("open_tube", []))
		root.add_child(m)
	scene.free()
	_merge(root, key)
	return root

static var _merged := {}

## One mesh per loose part, a surface per material: the models are made of many small pieces,
## and each would be a draw of its own.
static func _merge(root: Node3D, key: String) -> void:
	var tools := {}
	var sources := {}
	for m: MeshInstance3D in root.get_children():
		var surfaces: Array = m.mesh.get("_surfaces") if m.mesh is ArrayMesh else []
		var scale := m.transform.basis.get_scale().abs()
		for surface in m.mesh.get_surface_count():
			var material := m.get_surface_override_material(surface)
			if material == null:
				material = m.mesh.surface_get_material(surface)
			if not tools.has(material):
				tools[material] = SurfaceTool.new()
				sources[material] = []
			var info: Dictionary = surfaces[surface] if surface < surfaces.size() else {}
			sources[material].append({"info":info, "scale":scale[scale.max_axis_index()]})
			(tools[material] as SurfaceTool).append_from(m.mesh, surface, m.transform)
	var mesh := ArrayMesh.new()
	for material: Material in tools:
		var arrays := (tools[material] as SurfaceTool).commit_to_arrays()
		var lods := _merged_lods(sources[material], arrays)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	_merged[key] = mesh
	for child in root.get_children():
		root.remove_child(child)
		child.free()
	var whole := MeshInstance3D.new()
	whole.name = "Mesh"
	whole.mesh = mesh
	EquipmentSurface.apply(whole)
	root.add_child(whole)

## SurfaceTool appends the original vertices in source order, but drops LOD indices.
## Rebase those indices once per cached material. Keep the original full-detail
## range for small pieces without LODs, including surfaces changed at runtime.
static func _merged_lods(sources: Array, arrays: Array) -> Dictionary:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if arrays[Mesh.ARRAY_INDEX] == null:
		return {}
	var base: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var vertex_count := 0
	var index_count := 0
	for source in sources:
		var info: Dictionary = source.info
		var count := int(info.get("index_count", 0))
		if count == 0:
			return {}
		source.offset = vertex_count
		source.cursor = 0
		source.indices = base.slice(index_count, index_count + count)
		vertex_count += int(info.vertex_count)
		index_count += count
	if vertices.size() != vertex_count or base.size() != index_count:
		return {}
	var result := {}
	var previous := index_count
	# Sample a shared error scale so independent source meshes can simplify
	# together without creating a new buffer at every individual breakpoint.
	for error in [0.0005, 0.001, 0.002, 0.004, 0.008, 0.016, 0.032, 0.064]:
		var total := 0
		for part in sources:
			var levels: Array = part.info.get("lods", [])
			var cursor: int = part.cursor
			while cursor + 1 < levels.size() and levels[cursor] * part.scale <= error:
				cursor += 2
			if cursor != part.cursor:
				part.cursor = cursor
				var bytes: PackedByteArray = levels[cursor-1]
				var stride := 2 if int(part.info.vertex_count) <= 65536 else 4
				var indices := PackedInt32Array()
				indices.resize(bytes.size() / stride)
				for i in range(0, bytes.size(), stride):
					var index := bytes.decode_u16(i) if stride == 2 else bytes.decode_u32(i)
					if index >= part.info.vertex_count:
						return {}
					indices[i / stride] = part.offset + index
				part.indices = indices
			total += part.indices.size()
		if total < previous * 0.9:
			var combined := PackedInt32Array()
			for part in sources:
				combined.append_array(part.indices)
			result[error] = combined
			previous = total
	return result

## Side frame (x forward, y up, z right) to the weapon frame (-z forward).
static func _side_to_weapon(p: Array) -> Vector3:
	return Vector3(float(p[2]), float(p[1]), -float(p[0]))

## Loads the cmodel weapon: Body / Mag / Action meshes keep their own nodes so the
## reload, pump and slide animations work unchanged. Returns false if the asset is missing.
static func _from_asset(root: Node3D, model: String, dir := ASSET_DIR, scoped := false) -> bool:
	var base := dir % [model, model]
	if not ResourceLoader.exists(base + ".glb") or not FileAccess.file_exists(base + ".json"):
		return false
	# Hosts that take furniture attachments load a copy with that furniture as separate nodes.
	var host: Dictionary = WeaponStats.host("%s/%s" % [model, model]) if dir == ASSET_DIR else {}
	var glb := dir % [model, String(host.get("glb", model))]
	# Merged hosts have a second index set with the iron sight shells omitted.
	if scoped and ResourceLoader.exists(glb + "_scoped.glb"):
		glb += "_scoped"
	if not ResourceLoader.exists(glb + ".glb"):
		glb = base
	var ps := _scene(glb + ".glb")
	var meta = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	if ps == null or typeof(meta) != TYPE_DICTIONARY:
		return false

	if meta.has("mounts") or host.has("mounts"):
		root.set_meta("mounts", (meta.get("mounts", {}) as Dictionary).merged(host.get("mounts", {}), true))
	var group_of := {}
	for group in host.get("groups", {}):
		for node_name in host.groups[group]:
			group_of[node_name] = group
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
		for node_name in parts.get(part, [part]) + host.get("parts", {}).get(part, []):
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
					# Keep named children for independently animated meshes within a rigid part.
					if node_name in meta.get("animated_meshes", []):
						m.name = node_name
						m.set_meta("animated_mesh", true)
					else:
						m.name = "Mesh"
					if group_of.has(node_name):
						m.set_meta("group", group_of[node_name])
					elif model == "smg" and node_name == "Barrel":
						m.set_meta("group", "hornet_sleeve")
					elif model == "rem700" and node_name == "Body":
						m.set_meta("group", "lodge_body")
					elif node_name in ["FrontSight", "RearSight"]:
						m.set_meta("group", "iron_sight")
					m.mesh = (mi as MeshInstance3D).mesh
					var local := _relative_xf(mi, src) if mi != src else Transform3D.IDENTITY
					m.transform = Transform3D(to_weapon * xf.basis, to_weapon * (xf.origin - anchor)) * local

					EquipmentSurface.apply(m)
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

static func _side(mk: MeshKit) -> void:
	# x forward -> -Z
	mk.push_at(Vector3.ZERO, Vector3(0, 90, 0))

static func _part(root: Node3D, part_name: String, mk: MeshKit, pos := Vector3.ZERO) -> Node3D:
	var holder := Node3D.new()
	holder.name = part_name
	holder.position = pos
	var mi := mk.build_instance()
	EquipmentSurface.apply(mi, true)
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
	shell.get_node("Mesh").set_meta("round_kind", kind)
	shell.visible = false
