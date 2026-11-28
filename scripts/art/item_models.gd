class_name ItemModels
extends RefCounted
## World models for loot. Each item reads as the real object it was before the
## outbreak, at the scale and light where the player decides to take it.

static var _mesh_cache: Dictionary = {}

static func build(id: String) -> Node3D:
	var d := ItemDB.get_def(id)
	if d.has("weapon"):
		var w := WeaponModels.build(d.weapon.model)
		w.rotation_degrees = Vector3(0, 90, 90) if d.weapon.slot != "secondary" else Vector3(0, 90, 0)
		var holder := Node3D.new()
		holder.add_child(w)
		w.position.y = 0.03
		return holder
	var root := Node3D.new()
	if not _mesh_cache.has(id):
		var mk := MeshKit.new()
		_draw(mk, id, d)
		_mesh_cache[id] = mk.build()
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh_cache[id]
	root.add_child(mi)
	return root

## Approximate half-extents for collision.
static func bounds(id: String) -> Vector3:
	var d := ItemDB.get_def(id)
	if d.has("weapon"):
		return Vector3(0.05, 0.06, 0.4) if d.weapon.slot != "secondary" else Vector3(0.1, 0.05, 0.1)
	var w := float(d.get("w", 1))
	var h := float(d.get("h", 1))
	return Vector3(0.05 + 0.06 * w, 0.04 + 0.03 * maxf(w, h), 0.05 + 0.06 * h)

static func _draw(mk: MeshKit, id: String, d: Dictionary) -> void:
	match id:
		"ammo_762", "ammo_45", "ammo_9mm":
			var band: String = {"ammo_762": "metal_olive", "ammo_45": "medical_red", "ammo_9mm": "plastic_blue"}[id]
			mk.box("cardboard", Vector3(0, 0.035, 0), Vector3(0.13, 0.07, 0.085), 0.004)
			mk.box(band, Vector3(0, 0.035, 0.0), Vector3(0.132, 0.025, 0.087))
			for i in 3:
				mk.tube("brass", Vector3(-0.03 + i * 0.03, 0.0, 0.07), Vector3(-0.03 + i * 0.03, 0.0, 0.11), 0.006, 0.004, 6)
		"ammo_12buck", "ammo_12slug":
			mk.box("cardboard", Vector3(0, 0.04, 0), Vector3(0.12, 0.08, 0.07), 0.004)
			for i in 2:
				mk.push_at(Vector3(-0.03 + i * 0.05, 0.011, 0.07), Vector3(0, 0, 90))
				mk.tube("medical_red" if id == "ammo_12buck" else "metal_olive", Vector3(0, -0.035, 0), Vector3(0, 0.025, 0), 0.011, 0.011, 8)
				mk.tube("brass", Vector3(0, -0.045, 0), Vector3(0, -0.035, 0), 0.012, 0.012, 8)
				mk.pop()
		"med_bandage":
			mk.cyl("fabric_tan", Vector3(0, 0.035, 0), 0.035, 0.07, 10, Vector3.RIGHT)
			mk.box("plastic_white", Vector3(0.0, 0.035, 0.03), Vector3(0.075, 0.05, 0.004))
		"med_kit":
			mk.box("fabric_olive", Vector3(0, 0.05, 0), Vector3(0.22, 0.1, 0.13), 0.02)
			mk.box("rubber", Vector3(0, 0.1, 0), Vector3(0.2, 0.006, 0.02))
			mk.box("medical_red", Vector3(0, 0.06, 0.066), Vector3(0.05, 0.016, 0.003))
			mk.box("medical_red", Vector3(0, 0.06, 0.066), Vector3(0.016, 0.05, 0.003))
		"treat_suppressant":
			mk.tube("plastic_white", Vector3(-0.07, 0.018, 0), Vector3(0.06, 0.018, 0), 0.016, 0.016, 8)
			mk.tube("warning_yellow", Vector3(0.06, 0.018, 0), Vector3(0.085, 0.018, 0), 0.014, 0.01, 8)
			mk.box("plastic_blue", Vector3(-0.02, 0.018, 0.0), Vector3(0.05, 0.034, 0.034))
		"treat_stabilizer":
			mk.box("metal_white", Vector3(0, 0.03, 0), Vector3(0.12, 0.06, 0.2), 0.01)
			mk.box("medical_red", Vector3(0, 0.061, 0), Vector3(0.1, 0.002, 0.03))
			for i in 2:
				mk.tube("glass", Vector3(-0.025 + i * 0.05, 0.065, -0.06), Vector3(-0.025 + i * 0.05, 0.065, 0.06), 0.012, 0.012, 6)
		"treat_serum":
			mk.tube("glass", Vector3(0, 0.0, 0), Vector3(0, 0.09, 0), 0.02, 0.02, 8)
			mk.tube("bio_glow", Vector3(0, 0.005, 0), Vector3(0, 0.06, 0), 0.016, 0.016, 8)
			mk.tube("rubber", Vector3(0, 0.09, 0), Vector3(0, 0.11, 0), 0.021, 0.018, 8)
		"armor_soft", "armor_plate":
			var m := "fabric_olive" if id == "armor_plate" else "fabric_grey"
			mk.box(m, Vector3(0, 0.03, 0), Vector3(0.42, 0.06, 0.5), 0.02)
			mk.box(m, Vector3(-0.13, 0.04, 0.28), Vector3(0.1, 0.05, 0.12), 0.015)
			mk.box(m, Vector3(0.13, 0.04, 0.28), Vector3(0.1, 0.05, 0.12), 0.015)
			if id == "armor_plate":
				mk.box("steel_dark", Vector3(0, 0.065, -0.02), Vector3(0.3, 0.02, 0.36), 0.01)
				for i in 3:
					mk.box("fabric_olive", Vector3(0, 0.08, -0.12 + i * 0.1), Vector3(0.32, 0.012, 0.03))
		"rig_chest":
			mk.box("fabric_olive", Vector3(0, 0.02, 0), Vector3(0.38, 0.04, 0.26), 0.01)
			for i in 3:
				mk.box("fabric_olive", Vector3(-0.12 + i * 0.12, 0.06, 0.02), Vector3(0.1, 0.06, 0.16), 0.015)
		"bag_sling", "bag_hiker", "bag_frame":
			var s: float = {"bag_sling": 0.7, "bag_hiker": 1.0, "bag_frame": 1.25}[id]
			var m2: String = {"bag_sling": "fabric_grey", "bag_hiker": "fabric_blue", "bag_frame": "fabric_tan"}[id]
			mk.box(m2, Vector3(0, 0.12 * s, 0), Vector3(0.32, 0.24, 0.2) * s, 0.04 * s)
			mk.box(m2, Vector3(0, 0.27 * s, 0), Vector3(0.28, 0.08, 0.18) * s, 0.03 * s)
			mk.box(m2, Vector3(0, 0.08 * s, 0.12 * s), Vector3(0.22, 0.12, 0.06) * s, 0.02 * s)
			if id == "bag_frame":
				mk.tube("metal_grey", Vector3(-0.2, 0, -0.14), Vector3(-0.2, 0.45, -0.14), 0.012, 0.012, 6)
				mk.tube("metal_grey", Vector3(0.2, 0, -0.14), Vector3(0.2, 0.45, -0.14), 0.012, 0.012, 6)
				mk.tube("metal_grey", Vector3(-0.2, 0.45, -0.14), Vector3(0.2, 0.45, -0.14), 0.012, 0.012, 6)
		"elec_board":
			mk.box("plastic_blue", Vector3(0, 0.005, 0), Vector3(0.12, 0.008, 0.09))
			mk.box("polymer", Vector3(-0.02, 0.014, 0.0), Vector3(0.03, 0.01, 0.03))
			mk.box("polymer", Vector3(0.03, 0.013, 0.02), Vector3(0.02, 0.008, 0.02))
			mk.box("brass", Vector3(0.0, 0.01, -0.04), Vector3(0.08, 0.004, 0.006))
		"elec_drive":
			mk.box("steel", Vector3(0, 0.012, 0), Vector3(0.1, 0.024, 0.14), 0.003)
			mk.box("polymer", Vector3(0, 0.025, 0.0), Vector3(0.06, 0.002, 0.07))
		"elec_radio":
			mk.box("polymer", Vector3(0, 0.08, 0), Vector3(0.06, 0.16, 0.035), 0.008)
			mk.box("screen", Vector3(0, 0.12, 0.018), Vector3(0.04, 0.025, 0.002))
			mk.tube("rubber", Vector3(0.018, 0.16, 0), Vector3(0.018, 0.27, 0), 0.006, 0.004, 6)
		"elec_scanner":
			mk.box("plastic_white", Vector3(0, 0.04, 0), Vector3(0.24, 0.08, 0.18), 0.02)
			mk.box("screen", Vector3(0, 0.081, -0.02), Vector3(0.14, 0.002, 0.09))
			mk.box("medical_red", Vector3(0.09, 0.081, 0.06), Vector3(0.02, 0.004, 0.02))
		"ind_wire":
			mk.cyl("wood", Vector3(0, 0.1, 0), 0.12, 0.02, 10, Vector3.FORWARD)
			mk.push_at(Vector3(0, 0, 0.12))
			mk.cyl("wood", Vector3(0, 0.1, 0), 0.12, 0.02, 10, Vector3.FORWARD)
			mk.pop()
			mk.tube("brass", Vector3(0, 0.1, 0.01), Vector3(0, 0.1, 0.11), 0.09, 0.09, 10)
		"ind_cell":
			mk.box("metal_yellow", Vector3(0, 0.07, 0), Vector3(0.08, 0.14, 0.08), 0.008)
			mk.box("polymer", Vector3(0, 0.145, 0), Vector3(0.07, 0.01, 0.07))
			mk.cyl("steel", Vector3(0.018, 0.156, 0), 0.008, 0.012, 6)
			mk.cyl("medical_red", Vector3(-0.018, 0.156, 0), 0.008, 0.012, 6)
		"ind_gears":
			mk.cyl("steel_dark", Vector3(0, 0.02, 0), 0.1, 0.04, 14)
			mk.cyl("steel", Vector3(0.09, 0.06, 0.05), 0.06, 0.035, 10)
			mk.cyl("rust", Vector3(0, 0.05, 0), 0.025, 0.08, 8)
		"ind_fuse":
			mk.tube("plastic_white", Vector3(-0.05, 0.02, 0), Vector3(0.05, 0.02, 0), 0.018, 0.018, 8)
			mk.box("steel", Vector3(-0.06, 0.02, 0), Vector3(0.02, 0.03, 0.04))
			mk.box("steel", Vector3(0.06, 0.02, 0), Vector3(0.02, 0.03, 0.04))
			mk.box("warning_yellow", Vector3(0, 0.02, 0), Vector3(0.03, 0.038, 0.038))
		"bio_gland":
			mk.tube("glass", Vector3(0, 0, 0), Vector3(0, 0.12, 0), 0.04, 0.04, 8)
			mk.sphere("sinew", Vector3(0, 0.05, 0), Vector3(0.03, 0.035, 0.025), 1)
			mk.tube("metal_grey", Vector3(0, 0.12, 0), Vector3(0, 0.14, 0), 0.042, 0.042, 8)
		"bio_adrenal":
			mk.tube("glass", Vector3(0, 0, 0), Vector3(0, 0.1, 0), 0.035, 0.035, 8)
			mk.sphere("growth", Vector3(0, 0.045, 0), Vector3(0.028, 0.03, 0.025), 1)
			mk.tube("metal_grey", Vector3(0, 0.1, 0), Vector3(0, 0.115, 0), 0.037, 0.037, 8)
		"bio_plate":
			mk.box("keratin", Vector3(0, 0.03, 0), Vector3(0.26, 0.06, 0.22), 0.025)
			mk.box("flesh", Vector3(0, 0.002, 0), Vector3(0.22, 0.01, 0.18))
		"bio_samples":
			mk.box("plastic_white", Vector3(0, 0.05, 0), Vector3(0.1, 0.1, 0.2), 0.012)
			mk.box("warning_yellow", Vector3(0, 0.101, 0), Vector3(0.08, 0.003, 0.05))
			mk.box("medical_red", Vector3(0.051, 0.05, 0), Vector3(0.002, 0.04, 0.12))
		"val_watch":
			mk.cyl("brass", Vector3(0, 0.01, 0), 0.022, 0.012, 10)
			mk.cyl("glass", Vector3(0, 0.017, 0), 0.019, 0.002, 10)
			mk.box("fabric_tan", Vector3(0, 0.004, 0.0), Vector3(0.02, 0.006, 0.12))
		"val_shard":
			mk.box("metal_white", Vector3(0, 0.008, 0), Vector3(0.03, 0.016, 0.07), 0.004)
			mk.box("light_green", Vector3(0, 0.017, 0.02), Vector3(0.01, 0.002, 0.01))
		"val_centrifuge":
			mk.box("plastic_white", Vector3(0, 0.15, 0), Vector3(0.5, 0.3, 0.45), 0.04)
			mk.cyl("plastic_grey", Vector3(0, 0.31, -0.03), 0.17, 0.03, 14)
			mk.box("screen", Vector3(0, 0.2, 0.226), Vector3(0.14, 0.06, 0.004))
			mk.box("polymer", Vector3(0.15, 0.2, 0.226), Vector3(0.05, 0.05, 0.006))
			for x in [-0.2, 0.2]:
				for z in [-0.18, 0.18]:
					mk.box("rubber", Vector3(x, 0.01, z), Vector3(0.05, 0.02, 0.05))
		"val_antibiotics":
			mk.box("plastic_white", Vector3(0, 0.18, 0), Vector3(0.55, 0.36, 0.42), 0.03)
			mk.box("medical_red", Vector3(0, 0.25, 0.212), Vector3(0.5, 0.05, 0.004))
			mk.box("plastic_grey", Vector3(0, 0.365, 0), Vector3(0.5, 0.02, 0.38), 0.01)
			mk.box("polymer", Vector3(0, 0.39, 0), Vector3(0.18, 0.03, 0.03), 0.01)
			for x in [-0.25, 0.25]:
				mk.box("steel", Vector3(x, 0.28, 0), Vector3(0.03, 0.06, 0.1))
		_:
			mk.box("cardboard", Vector3(0, 0.05, 0), Vector3(0.1, 0.1, 0.1), 0.01)
