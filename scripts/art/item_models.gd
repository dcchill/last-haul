class_name ItemModels
extends RefCounted
## World models for loot. Each item reads as the real object it was before the
## outbreak, at the scale and light where the player decides to take it.

static var _mesh_cache: Dictionary = {}
static var _finishes: Dictionary = {}
const PRODUCT_CACHE_LIMIT := 24
static var _products: Dictionary = {}
const LOOT := "res://assets/loot/"
const FINISH := preload("res://shaders/loot.gdshader")
const EQUIPMENT_SURFACE := preload("res://scripts/art/equipment_surface.gd")

static func _finish(key: String) -> ShaderMaterial:
	if not _finishes.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = FINISH
		mat.resource_name = key
		mat.set_shader_parameter("grain",load(LOOT+"grain.png"))
		mat.set_shader_parameter("patina",preload("res://assets/loot/wear/patina.png"))
		mat.set_shader_parameter("fibre",preload("res://assets/loot/wear/fibre.png"))
		var sewing := LOOT+"wear/"+key+".png"
		if ResourceLoader.exists(sewing):
			mat.set_shader_parameter("sewing",load(sewing))
			mat.set_shader_parameter("tailored",true)
			mat.set_shader_parameter("cut_panels",key.begins_with("armor_") or key.begins_with("rig_"))
		# Stable offsets separate related products without changing their underlying dyes.
		var seed := key.hash()
		mat.set_shader_parameter("drift", Vector3(seed&255,(seed>>8)&255,(seed>>16)&255)/256.0)
		mat.set_shader_parameter("helmet",2 if key=="helmet_steel" else (1 if key=="helmet_ballistic" else 0))
		mat.set_shader_parameter("coated",key in ["cloth_hazmat","cloth_rainshell"])
		mat.set_shader_parameter("leather",key=="cloth_gloves" or key.begins_with("armor_leather"))
		if is_issue_item(key) or has_worn_gear(key) or key.begins_with("helmet_"):
			var sheet := "jcc_issue.png" if is_issue_item(key) else "field_stamps.png"
			if key == "helmet_haha":
				sheet = "helmet_haha.png"
			mat.set_shader_parameter("artwork",load(LOOT+sheet))
			mat.set_shader_parameter("issued",true)
			mat.set_shader_parameter("chemlight",key.begins_with("jcc_chem_"))
		elif ResourceLoader.exists(LOOT+key+".png"):
			mat.set_shader_parameter("artwork",load(LOOT+key+".png"))
		_finishes[key] = mat
	return _finishes[key]

static func _product(id: String) -> Node3D:
	var holder := Node3D.new()
	# The guide can visit every object in a session. Keep recent resources warm,
	# with live instances retaining their own references across eviction.
	var mesh: Mesh = _products.get(id)
	if mesh:
		_products.erase(id)
	else:
		if _products.size() >= PRODUCT_CACHE_LIMIT:
			var evict = _products.keys()[0]
			_products.erase(evict)
			_finishes.erase(evict)
		mesh = load(LOOT+id+".res")
	_products[id] = mesh
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = _finish(id)
	holder.add_child(piece)
	return holder

## Lower edge in head coordinates before the studio grounds the mesh.
const OPEN_HELMETS := {"helmet_steel": .05635, "helmet_ballistic": .005, "helmet_haha": .005}
## Bottom height and distance from spine in metres. Include the lumbar pad
## and lashings, not the farthest point of a pocket or roll.
const PACK_MOUNTS := {
	"bag_jcc_bp1": Vector2(-.098,.208), "bag_jcc_bp2": Vector2(-.156,.221),
	"bag_jcc_bp3": Vector2(-.211,.23), "bag_jcc_bp4": Vector2(-.286,.242),
	"jcc_h2": Vector2(-.055,.172),
	"bag_sling": Vector2(-.055,.192), "bag_hiker": Vector2(-.165,.214),
	"bag_frame": Vector2(-.222,.231), "bag_trader": Vector2(-.192,.227),
	"bag_militia": Vector2(-.11,.212), "bag_survivalist": Vector2(-.228,.224),
	"bag_scavenger": Vector2(-.151,.223), "bag_collector": Vector2(-.21,.233),
	"bag_redline": Vector2(-.134,.204)
}

static func build(id: String) -> Node3D:
	return build_stack(ItemStack.create(id))

## Works before entering the tree. Include nested transforms and the model root.
static func visual_bounds(model: Node3D) -> AABB:
	var box := AABB()
	for mi: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not mi.mesh or not mi.visible:
			continue
		var local := mi.transform
		var parent := mi.get_parent() as Node3D
		while parent != model:
			local = parent.transform * local
			parent = parent.get_parent() as Node3D
		var b := model.transform * local * mi.get_aabb()
		box = box.merge(b) if box.has_surface() else b
	return box

## This particular item, with the parts it carries.
static func build_stack(s: ItemStack) -> Node3D:
	var id := s.id
	var d := s.def()
	if id.begins_with("cloth_redline_"):
		return _redline_clothing(id)
	if d.has("part"):
		var loose := _loose_part(d.part,s.finish)
		if d.part.has("durability"):
			WeaponModels.update_condition(loose, s)
		return loose
	if d.has("weapon"):
		var w := WeaponModels.build_stack(s)
		w.rotation_degrees = Vector3(0, 90, 90)
		var holder := Node3D.new()
		holder.add_child(w)
		w.position.y -= visual_bounds(w).position.y
		return holder
	if ResourceLoader.exists(LOOT+id+".res") or id == "armor_jcc_pc4r":
		var piece := _mounted_piece(id)
		if d.has("mounts") or id.begins_with("armor_jcc_pc") or id.begins_with("helmet_jcc_h"):
			var worn := Profile.loadout != null and s in Profile.loadout.slots.values()
			configure(piece,s,preload("res://scripts/inventory/outfit.gd").colors() if worn else {})
			if piece.get_child_count()>1:
				piece.position.y -= visual_bounds(piece).position.y
		return piece
	var root := Node3D.new()
	if not _mesh_cache.has(id):
		var mk := MeshKit.new()
		_draw(mk, id, d)
		_mesh_cache[id] = mk.build()
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh_cache[id]
	root.add_child(mi)
	return root

## The cap, wrap and gloves retain the outfit artist's lined PBR copies.
static var _redline_meshes := {}

static func _redline_clothing(id: String) -> Node3D:
	var root := Node3D.new()
	if not _redline_meshes.has(id):
		var scene := load(ScavModel.PATH % Redline.outfit_for(id)) as PackedScene
		var outfit := scene.instantiate()
		var piece := outfit.find_child("Item_" + id, true, false) as MeshInstance3D
		_redline_meshes[id] = piece.mesh
		outfit.free()
	var model := MeshInstance3D.new()
	model.mesh = _redline_meshes[id]
	root.add_child(model)
	var box := visual_bounds(root)
	model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
	return root

## The loose shell rests on its rim. On the head the split cup and shell
## have independent origins, so swapping helmets never stretches the harness.
static func worn_helmet(id: String) -> Node3D:
	var holder := Node3D.new()
	if id == "cloth_redline_wrap":
		holder.add_child(preload("res://scripts/art/neckwear.gd").fitted("wrap",Color("74584b")))
		return holder
	var gear := build(id) if id.begins_with("cloth_") else _product(id)
	gear.rotation.y = PI
	if id in ["cloth_beanie","cloth_redline_cap","cloth_sunhat","jcc_g2","jcc_r4"]:
		preload("res://scripts/art/head_fit.gd").mount(id,gear)
		holder.add_child(gear)
		return holder
	var height: float = OPEN_HELMETS.get(id, {"helmet_overseer": -.055}.get(id, -.054))
	gear.position = Vector3(0, height, -.022)
	holder.add_child(gear)
	if OPEN_HELMETS.has(id):
		var strap := _product(id+"_strap")
		strap.name = "Strap"
		strap.rotation.y = PI
		strap.position = Vector3(0,-.054,-.022)
		holder.add_child(strap)
	return holder

static func has_worn_gear(id: String) -> bool:
	return PACK_MOUNTS.has(id) or id.begins_with("armor_") or id.begins_with("rig_")

static func is_issue_gear(id: String) -> bool:
	return id.begins_with("armor_jcc_") or id.begins_with("rig_jcc_") or id.begins_with("bag_jcc_") or id=="jcc_h2"

static func is_issue_item(id: String) -> bool:
	return id.begins_with("jcc_") or id.begins_with("helmet_jcc_") or id.begins_with("med_jcc_") or is_issue_gear(id)

## Keep the inspection pose separate. Helmets rest on a rail or ear cup,
## flat hardware lands face up and tall packs stand on their reinforced base.
static func place_issue_drop(model: Node3D, id: String) -> Vector3:
	if id.begins_with("helmet_") and not OPEN_HELMETS.has(id):
		model.rotation.z = -PI * .5
	elif id in ["jcc_a3","jcc_s2","jcc_tablet","jcc_r7","jcc_pouches","med_jcc_tq1","med_jcc_mk3"] or id.begins_with("jcc_chem_"):
		model.rotation.x = -PI * .5
	var box := visual_bounds(model)
	model.position -= box.get_center()
	model.position.y += box.size.y * .5
	return box.size * .5

## Standalone rigs have a full harness. Layered rigs clip to the bare
## carrier, while a backpack shares the existing shoulder straps.
static func worn_gear(id: String, layered := false, clearance := .0) -> Node3D:
	var holder := Node3D.new()
	var pack := PACK_MOUNTS.has(id)
	var piece := _mounted_piece(id,not pack and layered)
	piece.scale = Vector3.ONE / 1.15
	if pack:
		var mount: Vector2 = PACK_MOUNTS[id]
		piece.position = Vector3(0,mount.x,mount.y + (.033 if layered else 0.0) + clearance*1.15) / 1.15
		if not layered:
			var straps := _product("bag_sling_harness" if id=="bag_sling" else "jcc_harness")
			straps.scale = piece.scale
			straps.position.y = -.025 / 1.15
			holder.add_child(straps)
	else:
		piece.rotation.y = PI
		piece.position.y = -.123 if id == "armor_redline_field" else -.103
		if layered and id.begins_with("rig_"):
			piece.position.y += .02
			piece.scale *= Vector3(1.06, 1, 1.17)
	holder.add_child(piece)
	if clearance > 0.:
		# The pack shell translates intact. Harness bridges stretch across
		# the shoulder while the plate and pouch islands move as units.
		for mi: MeshInstance3D in holder.find_children("*","MeshInstance3D",true,false):
			if not pack or not piece.is_ancestor_of(mi):
				mi.set_instance_shader_parameter("layer_depth",clearance*1.15)
	return holder

## A weapon part lying on its side, centred over the spot.
static func _loose_part(part: Dictionary, finish: String) -> Node3D:
	var m := WeaponModels.build_part(String(part.get("set", part.platform)), String(part.model), part.get("hides", []),finish)
	var box := AABB()
	var first := true
	for mi in m.get_children():
		var b: AABB = mi.transform * (mi as MeshInstance3D).mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var turn := Basis.from_euler(Vector3(0, PI * 0.5, 0))
	m.transform = Transform3D(turn, turn * -box.get_center() + Vector3(0, box.size.y * 0.5, 0))
	var holder := Node3D.new()
	holder.add_child(m)
	return holder

## Approximate half-extents for collision.
static func bounds(id: String) -> Vector3:
	var d := ItemDB.get_def(id)
	if d.has("weapon"):
		return Vector3(0.05, 0.06, 0.4) if d.weapon.slot != "secondary" else Vector3(0.1, 0.05, 0.1)
	var w := float(d.get("w", 1))
	var h := float(d.get("h", 1))
	return Vector3(0.05 + 0.06 * w, 0.04 + 0.03 * maxf(w, h), 0.05 + 0.06 * h)

static func _draw(mk: MeshKit, id: String, d: Dictionary) -> void:
	if id in ["eframe_mobility","eframe_stabilizer"]:
		var leg := id=="eframe_mobility"
		var span := .32 if leg else .152
		for side in [-1,1]:
			var p := Vector3(side*.055,.044,-span*.5)
			mk.tube("metal_galv",p,p+Vector3.BACK*span,.014,.014,12)
			mk.tube("steel_dark",p+Vector3.BACK*.032,p+Vector3.BACK*span*.8,.029,.029,16)
			mk.tube("metal_white",p+Vector3.BACK*.045,p+Vector3.BACK*span*.69,.031,.031,16)
			for z in [0,span]:
				var centre: Vector3 = p+Vector3.BACK*z
				mk.cyl("rubber",centre,.043,.056,16,Vector3.RIGHT)
				mk.cyl("metal_galv",centre,.035,.061,16,Vector3.RIGHT)
				mk.cyl("steel_dark",centre,.017,.067,6,Vector3.RIGHT)
			for i in 4:
				mk.cyl("rubber",p+Vector3.BACK*(span*.76+i*.006),.028,.003,12,Vector3.BACK)
			mk.box("paint_orange",p+Vector3(0,.031,span*.5),Vector3(.023,.004,.017))
		if leg:
			mk.box("rubber",Vector3(0,.044,-.21),Vector3(.218,.07,.063),.013)
			mk.box("metal_grey",Vector3(0,.071,-.21),Vector3(.097,.033,.088),.006)
		return
	if id in ["overseer_key","overseer_orders"]:
		var key := id=="overseer_key"
		mk.box("steel_dark",Vector3(0,.008,0),Vector3(.057,.016,.094),.004)
		mk.box("metal_white" if key else "metal_galv",Vector3(0,.017,-.008),Vector3(.05,.004,.066),.002)
		mk.box("paint_orange" if key else "medical_red",Vector3(0,.02,-.029),Vector3(.05,.002,.012))
		for i in 6:
			mk.box("brass",Vector3(-.017+.0068*i,.017,.035),Vector3(.004,.002,.014))
			mk.box("steel_dark",Vector3(-.004,.02,-.018+i*.004),Vector3(.032 if i%3 else .02,.002,.001))
		if key:
			mk.cyl("brass",Vector3(.017,.009,-.04),.007,.026,16)
		return
	if d.has("field_module"):
		id = "elec_board"
	match id:
		"ammo_rook":
			# Sealed shipping sleeve with worn end caps and Redline inventory bands.
			var center := Vector3.UP * 0.067
			mk.cyl("metal_olive", center, 0.06, 0.49, 40, Vector3.RIGHT)
			for side in [-1, 1]:
				var axis: Vector3 = Vector3.RIGHT * side
				mk.cyl("rubber", center + axis * 0.23, 0.067, 0.045, 40, axis)
				mk.tube("steel_dark", center + axis * 0.252, center + axis * 0.258, 0.066, 0.059, 40)
				mk.cyl("medical_red", center + axis * 0.178, 0.061, 0.029, 40, axis)
				mk.cyl("plastic_white", center + axis * 0.153, 0.061, 0.006, 40, axis)
			mk.box("steel_dark", center + Vector3.UP * 0.057, Vector3(0.18, 0.016, 0.063), 0.005)
			mk.box("cardboard", center + Vector3.UP * 0.066, Vector3(0.145, 0.003, 0.046), 0.001)
			for i in 9:
				mk.box("rubber", center + Vector3(-0.055 + i * 0.006, 0.068, 0), Vector3(0.002 if i % 3 else 0.004, 0.001, 0.03))
		"ammo_762", "ammo_45", "ammo_9mm", "ammo_556_nato", "ammo_556_nato_ap", "ammo_556_nato_sp":
			var band: String = {"ammo_762": "metal_olive", "ammo_45": "medical_red", "ammo_9mm": "plastic_blue", "ammo_556_nato": "metal_olive", "ammo_556_nato_ap": "metal_olive", "ammo_556_nato_sp": "metal_olive"}[id]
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
		"elec_board":
			mk.box("plastic_blue", Vector3(0, 0.005, 0), Vector3(0.12, 0.008, 0.09))
			mk.box("polymer", Vector3(-0.02, 0.014, 0.0), Vector3(0.03, 0.01, 0.03))
			mk.box("polymer", Vector3(0.03, 0.013, 0.02), Vector3(0.02, 0.008, 0.02))
			mk.box("brass", Vector3(0.0, 0.01, -0.04), Vector3(0.08, 0.004, 0.006))
		"elec_drive":
			mk.box("steel", Vector3(0, 0.012, 0), Vector3(0.1, 0.024, 0.14), 0.003)
			mk.box("polymer", Vector3(0, 0.025, 0.0), Vector3(0.06, 0.002, 0.07))
		"elec_radio_encrypted":
			mk.box("steel_dark", Vector3(0, 0.09, 0), Vector3(0.07, 0.18, 0.045), 0.008)
			mk.box("screen", Vector3(0, 0.13, 0.0235), Vector3(0.044, 0.028, 0.002))
			mk.box("polymer", Vector3(0, 0.07, 0.0235), Vector3(0.05, 0.05, 0.003))
			mk.box("fabric_olive", Vector3(0, 0.02, 0.0), Vector3(0.074, 0.028, 0.049), 0.004)
			mk.tube("rubber", Vector3(0.022, 0.18, 0), Vector3(0.022, 0.30, 0), 0.006, 0.004, 6)
			mk.tube("brass", Vector3(-0.022, 0.18, 0), Vector3(-0.022, 0.21, 0), 0.007, 0.007, 6)
		"veh_key":
			mk.tube("steel_dark", Vector3(-0.06, 0.008, 0), Vector3(-0.03, 0.008, 0), 0.022, 0.022, 8)
			mk.box("metal_galv", Vector3(0.025, 0.008, 0), Vector3(0.11, 0.008, 0.012), 0.002)
			mk.box("metal_galv", Vector3(0.062, 0.008, 0.01), Vector3(0.014, 0.008, 0.012))
			mk.tube("metal_galv", Vector3(-0.095, 0.008, 0), Vector3(-0.06, 0.008, 0), 0.006, 0.006, 6)
		"tool_lockpick":
			mk.box("fabric_olive", Vector3(0, 0.008, 0), Vector3(0.18, 0.016, 0.11), 0.004)
			for k in 5:
				mk.box("metal_galv", Vector3(-0.056 + k * 0.028, 0.022, -0.012), Vector3(0.006, 0.006, 0.12))
				mk.box("rubber", Vector3(-0.056 + k * 0.028, 0.024, 0.038), Vector3(0.012, 0.01, 0.036), 0.002)
		"tool_bypass":
			mk.box("polymer", Vector3(0, 0.035, 0), Vector3(0.2, 0.07, 0.1), 0.01)
			mk.box("medical_red", Vector3(-0.05, 0.074, 0), Vector3(0.025, 0.01, 0.025), 0.002)
			mk.tube("rubber", Vector3(0.06, 0.07, -0.02), Vector3(0.13, 0.02, -0.04), 0.006, 0.006, 6)
			mk.tube("rubber", Vector3(0.06, 0.07, 0.02), Vector3(0.13, 0.02, 0.04), 0.006, 0.006, 6)
			mk.box("brass", Vector3(0.14, 0.016, -0.043), Vector3(0.025, 0.014, 0.014))
			mk.box("brass", Vector3(0.14, 0.016, 0.043), Vector3(0.025, 0.014, 0.014))
		"veh_tire":
			mk.tube("rubber", Vector3(0, 0.0, 0), Vector3(0, 0.22, 0), 0.34, 0.34, 14)
			mk.tube("metal_galv", Vector3(0, 0.22, 0), Vector3(0, 0.235, 0), 0.2, 0.18, 12)
			mk.tube("steel_dark", Vector3(0, 0.235, 0), Vector3(0, 0.25, 0), 0.06, 0.05, 8)
		"veh_battery":
			mk.box("polymer", Vector3(0, 0.11, 0), Vector3(0.34, 0.22, 0.2), 0.012)
			mk.box("medical_red", Vector3(-0.1, 0.235, 0), Vector3(0.05, 0.03, 0.05), 0.004)
			mk.box("steel_dark", Vector3(0.1, 0.235, 0), Vector3(0.05, 0.03, 0.05), 0.004)
			mk.box("warning_yellow", Vector3(0, 0.11, 0.101), Vector3(0.2, 0.08, 0.002))
		"veh_engine":
			mk.box("steel_dark", Vector3(0, 0.2, 0), Vector3(0.62, 0.34, 0.4), 0.03)
			mk.box("metal_grey", Vector3(0, 0.42, 0), Vector3(0.52, 0.12, 0.24), 0.03)
			for k in 4:
				mk.tube("metal_galv", Vector3(-0.2 + k * 0.133, 0.3, 0.2), Vector3(-0.2 + k * 0.133, 0.18, 0.3), 0.032, 0.032, 6)
			mk.tube("rubber", Vector3(0.31, 0.2, 0), Vector3(0.37, 0.2, 0), 0.12, 0.12, 10)
		"veh_transmission":
			mk.box("metal_grey", Vector3(0, 0.17, 0), Vector3(0.36, 0.3, 0.3), 0.06)
			mk.tube("metal_grey", Vector3(0.18, 0.16, 0), Vector3(0.52, 0.13, 0), 0.12, 0.08, 10)
			mk.tube("steel_dark", Vector3(0.52, 0.13, 0), Vector3(0.62, 0.13, 0), 0.03, 0.03, 8)
		"veh_radiator":
			mk.box("steel_dark", Vector3(0, 0.25, 0), Vector3(0.66, 0.46, 0.05), 0.006)
			for k in 11:
				mk.box("metal_galv", Vector3(-0.28 + k * 0.056, 0.25, 0.028), Vector3(0.008, 0.38, 0.004))
			mk.tube("rubber", Vector3(-0.2, 0.48, 0), Vector3(-0.2, 0.56, 0.04), 0.03, 0.03, 8)
		"veh_fuel_tank":
			mk.box("steel_dark", Vector3(0, 0.12, 0), Vector3(0.74, 0.22, 0.4), 0.05)
			mk.box("metal_galv", Vector3(-0.2, 0.12, 0), Vector3(0.05, 0.232, 0.41))
			mk.box("metal_galv", Vector3(0.2, 0.12, 0), Vector3(0.05, 0.232, 0.41))
			mk.tube("metal_grey", Vector3(0.28, 0.23, 0.1), Vector3(0.34, 0.34, 0.1), 0.03, 0.03, 8)
		"veh_suspension":
			mk.tube("steel_dark", Vector3(0, 0.0, 0), Vector3(0, 0.3, 0), 0.04, 0.04, 8)
			mk.tube("metal_galv", Vector3(0, 0.3, 0), Vector3(0, 0.56, 0), 0.02, 0.02, 8)
			for k in 6:
				mk.tube("medical_red", Vector3(0, 0.22 + k * 0.05, 0), Vector3(0, 0.24 + k * 0.05, 0), 0.08, 0.08, 10)
		"veh_brakes":
			mk.tube("metal_galv", Vector3(0, 0.0, 0), Vector3(0, 0.035, 0), 0.19, 0.19, 14)
			mk.tube("steel_dark", Vector3(0, 0.035, 0), Vector3(0, 0.07, 0), 0.08, 0.08, 10)
			mk.box("medical_red", Vector3(0.15, 0.05, 0), Vector3(0.09, 0.08, 0.17), 0.015)
		"veh_door":
			mk.box("metal_olive", Vector3(0, 0.035, 0), Vector3(0.95, 0.07, 0.62), 0.015)
			mk.box("metal_olive", Vector3(0, 0.035, -0.52), Vector3(0.82, 0.03, 0.04))
			mk.box("metal_olive", Vector3(-0.4, 0.035, -0.42), Vector3(0.04, 0.03, 0.22))
			mk.box("metal_olive", Vector3(0.4, 0.035, -0.42), Vector3(0.04, 0.03, 0.22))
			mk.box("steel_dark", Vector3(0.3, 0.075, -0.18), Vector3(0.12, 0.012, 0.03))
		"veh_window":
			mk.box("fabric_tan", Vector3(0, 0.012, 0), Vector3(0.5, 0.024, 0.46), 0.006)
			mk.box("glass", Vector3(0.05, 0.03, 0), Vector3(0.52, 0.008, 0.36))
		"veh_headlight":
			mk.tube("steel_dark", Vector3(0, 0.07, -0.05), Vector3(0, 0.07, 0.03), 0.045, 0.075, 12)
			mk.tube("metal_galv", Vector3(0, 0.07, 0.03), Vector3(0, 0.07, 0.04), 0.082, 0.082, 12)
			mk.tube("glass", Vector3(0, 0.07, 0.04), Vector3(0, 0.07, 0.05), 0.07, 0.06, 12)
		"fuel_gasoline", "fuel_diesel":
			var can: String = "medical_red" if id == "fuel_gasoline" else "metal_olive"
			mk.box(can, Vector3(0, 0.2, 0), Vector3(0.32, 0.4, 0.16), 0.025)
			mk.box(can, Vector3(-0.04, 0.43, 0), Vector3(0.18, 0.03, 0.04), 0.008)
			mk.box(can, Vector3(-0.12, 0.41, 0), Vector3(0.025, 0.04, 0.04))
			mk.box(can, Vector3(0.04, 0.41, 0), Vector3(0.025, 0.04, 0.04))
			mk.tube("steel_dark", Vector3(0.11, 0.4, 0), Vector3(0.14, 0.45, 0), 0.025, 0.025, 8)
			mk.box("steel_dark", Vector3(0, 0.2, 0.081), Vector3(0.2, 0.02, 0.003))
		"tool_vehicle":
			mk.box("fabric_olive", Vector3(0, 0.02, 0), Vector3(0.46, 0.04, 0.17), 0.012)
			for k in 6:
				mk.box("metal_galv", Vector3(-0.17 + k * 0.068, 0.048, -0.01), Vector3(0.02, 0.014, 0.14), 0.004)
			mk.box("medical_red", Vector3(0.19, 0.06, 0.03), Vector3(0.06, 0.07, 0.07), 0.008)
		"tool_recovery":
			mk.tube("steel_dark", Vector3(-0.11, 0.09, 0), Vector3(0.11, 0.09, 0), 0.075, 0.075, 12)
			mk.box("warning_yellow", Vector3(-0.13, 0.09, 0), Vector3(0.03, 0.18, 0.18), 0.008)
			mk.box("warning_yellow", Vector3(0.13, 0.09, 0), Vector3(0.03, 0.18, 0.18), 0.008)
			mk.tube("metal_galv", Vector3(0.145, 0.09, 0), Vector3(0.2, 0.18, 0), 0.012, 0.012, 6)
			mk.box("fabric_tan", Vector3(0, 0.012, 0.15), Vector3(0.28, 0.024, 0.09), 0.008)
		"key_collector_armory":
			mk.tube("brass", Vector3(-0.07, 0.01, 0), Vector3(-0.055, 0.01, 0), 0.026, 0.026, 8)
			mk.box("brass", Vector3(0.015, 0.01, 0), Vector3(0.14, 0.014, 0.012), 0.002)
			mk.box("brass", Vector3(0.062, 0.0, 0), Vector3(0.016, 0.03, 0.012))
			mk.box("brass", Vector3(0.03, 0.0, 0), Vector3(0.016, 0.022, 0.012))
		"elec_radio":
			mk.box("polymer", Vector3(0, 0.08, 0), Vector3(0.06, 0.16, 0.035), 0.008)
			mk.box("screen", Vector3(0, 0.12, 0.018), Vector3(0.04, 0.025, 0.002))
			mk.tube("rubber", Vector3(0.018, 0.16, 0), Vector3(0.018, 0.27, 0), 0.006, 0.004, 6)
		"elec_scanner":
			mk.box("plastic_white", Vector3(0, 0.04, 0), Vector3(0.24, 0.08, 0.18), 0.02)
			mk.box("screen", Vector3(0, 0.081, -0.02), Vector3(0.14, 0.002, 0.09))
			mk.box("medical_red", Vector3(0.09, 0.081, 0.06), Vector3(0.02, 0.004, 0.02))
		"mat_lumber":
			mk.box("wood", Vector3(0, 0.02, 0), Vector3(0.34, 0.04, 0.09), 0.004)
			mk.box("wood", Vector3(0.01, 0.06, 0.01), Vector3(0.32, 0.04, 0.09), 0.004)
			mk.box("wood", Vector3(-0.01, 0.1, -0.005), Vector3(0.34, 0.04, 0.09), 0.004)
		"mat_scrap_metal":
			mk.box("steel", Vector3(0, 0.01, 0), Vector3(0.26, 0.02, 0.18), 0.002)
			mk.box("rust", Vector3(0.02, 0.03, 0.01), Vector3(0.22, 0.02, 0.15), 0.002)
			mk.box("steel_dark", Vector3(-0.01, 0.05, -0.01), Vector3(0.18, 0.02, 0.12), 0.002)
		"mat_hardware":
			mk.box("cardboard", Vector3(0, 0.03, 0), Vector3(0.16, 0.06, 0.1), 0.005)
			mk.cyl("steel", Vector3(-0.03, 0.065, 0), 0.012, 0.01, 6)
			mk.cyl("brass", Vector3(0.03, 0.065, 0.01), 0.012, 0.01, 6)
		"mat_fabric":
			mk.cyl("fabric_tan", Vector3(0, 0.06, 0), 0.06, 0.28, 12, Vector3.RIGHT)
		"mat_paint":
			mk.cyl("metal_grey", Vector3(0, 0.07, 0), 0.075, 0.14, 12)
			mk.cyl("steel", Vector3(0, 0.145, 0), 0.078, 0.01, 12)
			mk.cyl("medical_red", Vector3(0, 0.07, 0), 0.077, 0.04, 12)
		"mat_cement":
			mk.box("fabric_tan", Vector3(0, 0.05, 0), Vector3(0.3, 0.1, 0.2), 0.03)
			mk.box("rubber", Vector3(0, 0.085, 0), Vector3(0.2, 0.004, 0.1))
		"mat_panel":
			mk.box("metal_grey", Vector3(0, 0.01, 0), Vector3(0.34, 0.02, 0.24), 0.002)
			mk.box("steel", Vector3(0.01, 0.03, 0.01), Vector3(0.3, 0.02, 0.2), 0.002)
		"eq_damaged_terminal":
			mk.box("plastic_white", Vector3(0, 0.09, 0), Vector3(0.24, 0.18, 0.2), 0.02)
			mk.box("screen", Vector3(0, 0.1, 0.101), Vector3(0.17, 0.1, 0.004))
			mk.box("rust", Vector3(0.09, 0.03, 0.101), Vector3(0.05, 0.05, 0.004))
		"bp_radio_set":
			mk.box("plastic_blue", Vector3(0, 0.004, 0), Vector3(0.12, 0.008, 0.16), 0.002)
			mk.box("plastic_white", Vector3(0, 0.009, 0), Vector3(0.09, 0.002, 0.12))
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
		"ammo_762x39", "ammo_762x39_ap", "ammo_762x39_sp":
			var band2: String = "fabric_red"
			mk.box("cardboard", Vector3(0, 0.035, 0), Vector3(0.12, 0.07, 0.075), 0.004)
			mk.box(band2, Vector3(0, 0.035, 0), Vector3(0.122, 0.03, 0.077))
			for i in 3:
				var bx := -0.03 + i * 0.03
				mk.tube("brass", Vector3(bx, 0.007, 0.06), Vector3(bx, 0.007, 0.1), 0.007, 0.007, 6)
				mk.tube("rust", Vector3(bx, 0.007, 0.1), Vector3(bx, 0.007, 0.125), 0.005, 0.001, 6)
		"treat_catalyst":
			mk.tube("metal_grey", Vector3(-0.08, 0.02, 0), Vector3(0.0, 0.02, 0), 0.02, 0.02, 8)
			mk.tube("bio_glow", Vector3(0.0, 0.02, 0), Vector3(0.05, 0.02, 0), 0.016, 0.016, 8)
			mk.tube("steel", Vector3(0.05, 0.02, 0), Vector3(0.07, 0.02, 0), 0.02, 0.012, 8)
			mk.tube("steel", Vector3(0.07, 0.02, 0), Vector3(0.12, 0.02, 0), 0.004, 0.002, 6)
			mk.box("medical_red", Vector3(-0.09, 0.02, 0), Vector3(0.02, 0.03, 0.03), 0.004)
		"case_improvised":
			mk.box("cardboard", Vector3(0, 0.1, 0), Vector3(0.28, 0.2, 0.24), 0.008)
			mk.box("plastic_grey", Vector3(0, 0.21, 0), Vector3(0.29, 0.03, 0.25), 0.006)
			mk.box("fabric_tan", Vector3(0, 0.113, 0), Vector3(0.04, 0.232, 0.256))
			mk.box("fabric_tan", Vector3(0, 0.1, 0), Vector3(0.286, 0.04, 0.246))
		"case_med":
			_case(mk, Vector3(0.34, 0.22, 0.16), "plastic_white")
			mk.box("medical_red", Vector3(0, 0.08, 0.082), Vector3(0.11, 0.032, 0.006))
			mk.box("medical_red", Vector3(0, 0.08, 0.082), Vector3(0.032, 0.11, 0.006))
		"case_weapon":
			_case(mk, Vector3(0.86, 0.3, 0.12), "polymer")
			for x in [-0.36, -0.18, 0.0, 0.18, 0.36]:
				mk.box("plastic_grey", Vector3(x, 0.15, 0.062), Vector3(0.025, 0.26, 0.012))
		"case_cooler":
			_case(mk, Vector3(0.36, 0.24, 0.2), "plastic_blue")
			mk.box("plastic_white", Vector3(0, 0.215, 0), Vector3(0.37, 0.05, 0.21), 0.01)
			mk.box("screen", Vector3(-0.09, 0.1, 0.102), Vector3(0.09, 0.05, 0.006))
			mk.box("light_green", Vector3(0.1, 0.1, 0.102), Vector3(0.02, 0.02, 0.006))
		"maint_lube_general", "maint_lube_cold":
			var body: String = "metal_yellow" if id == "maint_lube_general" else "plastic_blue"
			mk.tube(body, Vector3(0, 0, 0), Vector3(0, 0.1, 0), 0.03, 0.03, 10)
			mk.tube(body, Vector3(0, 0.1, 0), Vector3(0, 0.12, 0), 0.03, 0.01, 10)
			mk.tube("metal_red" if id == "maint_lube_general" else "plastic_white", Vector3(0, 0.12, 0), Vector3(0, 0.16, 0), 0.01, 0.003, 6)
			mk.tube("paper", Vector3(0, 0.03, 0), Vector3(0, 0.07, 0), 0.031, 0.031, 10)
		"maint_clean":
			mk.box("fabric_olive", Vector3(0, 0.02, 0), Vector3(0.24, 0.03, 0.18), 0.008)
			for i in 3:
				mk.tube("brass", Vector3(-0.09, 0.042, -0.05 + i * 0.03), Vector3(0.09, 0.042, -0.05 + i * 0.03), 0.006, 0.006, 6)
				mk.tube("rubber", Vector3(0.05, 0.042, -0.05 + i * 0.03), Vector3(0.09, 0.042, -0.05 + i * 0.03), 0.011, 0.011, 6)
			mk.box("paper", Vector3(-0.05, 0.045, 0.05), Vector3(0.07, 0.02, 0.05))
			mk.tube("plastic_white", Vector3(0.05, 0.03, 0.05), Vector3(0.05, 0.09, 0.05), 0.02, 0.016, 8)
		"maint_desiccant":
			mk.box("paper", Vector3(0, 0.07, 0), Vector3(0.11, 0.14, 0.035), 0.014)
			mk.box("plastic_blue", Vector3(0, 0.09, 0.016), Vector3(0.09, 0.03, 0.006))
			mk.box("paper", Vector3(0, 0.145, 0), Vector3(0.115, 0.015, 0.008))
		"maint_warmer":
			mk.box("fabric_red", Vector3(0, 0.06, 0), Vector3(0.14, 0.12, 0.04), 0.016)
			mk.box("warning_yellow", Vector3(0, 0.06, 0.019), Vector3(0.1, 0.05, 0.006))
			mk.box("metal_red", Vector3(0, 0.06, 0.023), Vector3(0.03, 0.07, 0.004))
		"maint_battery":
			mk.tube("steel_dark", Vector3(0, 0, 0), Vector3(0, 0.065, 0), 0.024, 0.024, 10)
			mk.tube("brass", Vector3(0, 0.065, 0), Vector3(0, 0.1, 0), 0.0245, 0.0245, 10)
			mk.tube("steel", Vector3(0, 0.1, 0), Vector3(0, 0.11, 0), 0.01, 0.01, 8)
		"cloth_issue_shirt":
			_top(mk, "fabric_tan", 0.05, false)
			mk.box("canvas", Vector3(0.09, 0.26, 0.026), Vector3(0.1, 0.09, 0.01))
		"cloth_issue_jacket":
			_top(mk, "fabric_olive", 0.08, true)
			_front(mk, "wood_dark", 0.08)
			for x in [-0.1, 0.1]:
				mk.box("canvas", Vector3(x, 0.14, 0.042), Vector3(0.1, 0.1, 0.012), 0.004)
		"cloth_thermal":
			_top(mk, "fabric_grey", 0.05, true)
			for y in [0.1, 0.18, 0.26]:
				mk.box("fabric_blue", Vector3(0, y, 0.0), Vector3(0.355, 0.014, 0.056))
		"cloth_vent_shirt":
			_top(mk, "canvas", 0.04, false)
			for y in [0.12, 0.17, 0.22, 0.27]:
				mk.box("fabric_grey", Vector3(0, y, 0.0), Vector3(0.25, 0.014, 0.046))
		"cloth_parka":
			_top(mk, "fabric_blue", 0.14, true)
			_front(mk, "steel", 0.14)
			for y in [0.1, 0.21, 0.32]:
				mk.box("fabric_grey", Vector3(0, y, 0), Vector3(0.356, 0.012, 0.146))
			mk.box("fabric_tan", Vector3(0, 0.47, 0), Vector3(0.24, 0.1, 0.16), 0.04)
		"cloth_fleece":
			_top(mk, "fabric_green", 0.08, true)
			mk.box("fabric_green", Vector3(0, 0.46, 0), Vector3(0.13, 0.06, 0.08), 0.012)
			mk.box("polymer", Vector3(0, 0.36, 0.042), Vector3(0.018, 0.2, 0.008))
		"cloth_rainshell":
			_top(mk, "metal_yellow", 0.07, true)
			_front(mk, "polymer", 0.07)
			mk.box("metal_yellow", Vector3(0, 0.49, -0.01), Vector3(0.18, 0.12, 0.08), 0.035)
		"cloth_hazmat":
			_top(mk, "warning_yellow", 0.09, true)
			mk.sphere("warning_yellow", Vector3(0, 0.53, 0), Vector3(0.11, 0.12, 0.09))
			mk.box("polymer", Vector3(0, 0.54, 0.076), Vector3(0.15, 0.09, 0.03), 0.006)
			_front(mk, "polymer", 0.09)
			mk.box("medical_red", Vector3(0.09, 0.3, 0.048), Vector3(0.06, 0.06, 0.008))
		"cloth_beanie":
			mk.sphere("fabric_grey", Vector3(0, 0.07, 0), Vector3(0.1, 0.11, 0.1))
			mk.tube("fabric_blue", Vector3(0, 0.0, 0), Vector3(0, 0.06, 0), 0.112, 0.112, 12)
		"cloth_sunhat":
			mk.tube("fabric_tan", Vector3(0, 0.0, 0), Vector3(0, 0.015, 0), 0.2, 0.17, 14)
			mk.tube("fabric_tan", Vector3(0, 0.01, 0), Vector3(0, 0.11, 0), 0.1, 0.085, 12)
			mk.tube("leather", Vector3(0, 0.02, 0), Vector3(0, 0.04, 0), 0.103, 0.1, 12)
		"cloth_gloves":
			for sx in [-1.0, 1.0]:
				var gx: float = sx * 0.07
				mk.box("leather", Vector3(gx, 0.07, 0), Vector3(0.09, 0.1, 0.035), 0.01)
				mk.box("fabric_grey", Vector3(gx, 0.01, 0), Vector3(0.1, 0.05, 0.045), 0.008)
				for i in 4:
					mk.box("leather", Vector3(gx - 0.034 + i * 0.023, 0.145 + (0.012 if i in [1, 2] else 0.0), 0), Vector3(0.019, 0.07, 0.028), 0.006)
				mk.box("leather", Vector3(gx - sx * 0.055, 0.08, 0), Vector3(0.022, 0.06, 0.028), 0.006, Vector3(0, 0, sx * 25))
		"food_ration":
			mk.box("fabric_olive", Vector3(0, 0.09, 0), Vector3(0.14, 0.18, 0.045), 0.016)
			mk.box("fabric_tan", Vector3(0, 0.1, 0.022), Vector3(0.1, 0.07, 0.006))
			mk.box("polymer", Vector3(0, 0.11, 0.026), Vector3(0.07, 0.015, 0.004))
			mk.box("fabric_olive", Vector3(0, 0.185, 0), Vector3(0.145, 0.016, 0.01))
		"food_canned":
			mk.tube("steel", Vector3(0, 0, 0), Vector3(0, 0.11, 0), 0.042, 0.042, 12)
			mk.tube("medical_red", Vector3(0, 0.015, 0), Vector3(0, 0.095, 0), 0.043, 0.043, 12)
			mk.tube("paper", Vector3(0, 0.04, 0), Vector3(0, 0.07, 0), 0.044, 0.044, 12)
		"drink_water", "drink_electrolyte":
			var liquid: String = "plastic_blue" if id == "drink_water" else "paint_orange"
			mk.tube(liquid, Vector3(0, 0, 0), Vector3(0, 0.15, 0), 0.036, 0.036, 10)
			mk.tube(liquid, Vector3(0, 0.15, 0), Vector3(0, 0.19, 0), 0.036, 0.014, 10)
			mk.tube("plastic_white", Vector3(0, 0.19, 0), Vector3(0, 0.21, 0), 0.017, 0.017, 8)
			mk.tube("plastic_white" if id == "drink_water" else "plastic_blue", Vector3(0, 0.06, 0), Vector3(0, 0.11, 0), 0.037, 0.037, 10)
		"drink_thermos":
			mk.tube("metal_olive", Vector3(0, 0, 0), Vector3(0, 0.2, 0), 0.04, 0.04, 10)
			mk.tube("steel", Vector3(0, 0.2, 0), Vector3(0, 0.215, 0), 0.041, 0.041, 10)
			mk.tube("metal_grey", Vector3(0, 0.215, 0), Vector3(0, 0.27, 0), 0.036, 0.03, 10)
			mk.box("polymer", Vector3(0.058, 0.11, 0), Vector3(0.014, 0.1, 0.02))
			for y in [0.065, 0.155]:
				mk.box("polymer", Vector3(0.046, y, 0), Vector3(0.03, 0.014, 0.02))
		_ when d.has("book"):
			_book(mk, String(d.book.skill))
		_:
			mk.box("cardboard", Vector3(0, 0.05, 0), Vector3(0.1, 0.1, 0.1), 0.01)

const BOOK_COVERS := {"firearms": "metal_olive", "close_quarters": "fabric_red", "fieldcraft": "fabric_green", "scavenging": "cardboard", "survival": "paint_orange",
	"mobility": "fabric_tan", "maintenance": "metal_grey", "engineering": "plastic_blue", "medicine": "medical_red", "biology": "leather"}

## A worn manual lying on its back cover, spine to the left, title plate up.
static func _book(mk: MeshKit, skill: String) -> void:
	var cover: String = BOOK_COVERS.get(skill, "leather")
	mk.box("paper", Vector3(0.004, 0.02, 0), Vector3(0.14, 0.03, 0.2))
	mk.box(cover, Vector3(0, 0.003, 0), Vector3(0.155, 0.006, 0.215))
	mk.box(cover, Vector3(0, 0.038, 0), Vector3(0.155, 0.006, 0.215))
	mk.box(cover, Vector3(-0.074, 0.02, 0), Vector3(0.008, 0.04, 0.215))
	mk.box("paper", Vector3(0.006, 0.0415, -0.035), Vector3(0.1, 0.002, 0.07))
	mk.box("polymer", Vector3(0.006, 0.0428, -0.045), Vector3(0.074, 0.001, 0.012))
	mk.box("polymer", Vector3(0.006, 0.0428, -0.02), Vector3(0.05, 0.001, 0.008))

## Folded-out garment, front towards +Z, hem on the ground.
static func _top(mk: MeshKit, mat: String, depth: float, long: bool) -> void:
	mk.box(mat, Vector3(0, 0.22, 0), Vector3(0.35, 0.44, depth), depth * 0.2)
	for sx in [-1.0, 1.0]:
		var tip := Vector3(sx * 0.3, 0.06, 0) if long else Vector3(sx * 0.27, 0.27, 0)
		mk.tube(mat, Vector3(sx * 0.15, 0.39, 0), tip, maxf(depth * 0.55, 0.05), maxf(depth * 0.4, 0.04), 8)
	mk.tube("polymer", Vector3(0, 0.435, 0), Vector3(0, 0.445, 0), 0.05, 0.05, 8)

static func _front(mk: MeshKit, mat: String, depth: float) -> void:
	mk.box(mat, Vector3(0, 0.22, depth * 0.5), Vector3(0.014, 0.42, 0.012))

## Upright hard case with a handle and latches, front towards +Z.
static func _case(mk: MeshKit, size: Vector3, mat: String) -> void:
	mk.box(mat, Vector3(0, size.y * 0.5, 0), size, 0.015)
	mk.box("rubber", Vector3(0, size.y * 0.72, 0), Vector3(size.x + 0.004, 0.008, size.z + 0.004))
	for sx in [-1.0, 1.0]:
		mk.box("steel", Vector3(sx * size.x * 0.32, size.y * 0.72, size.z * 0.5 + 0.004), Vector3(0.03, 0.05, 0.012))
		mk.box("rubber", Vector3(sx * 0.05, size.y + 0.015, 0), Vector3(0.014, 0.03, 0.025))
	mk.box("rubber", Vector3(0, size.y + 0.035, 0), Vector3(0.12, 0.016, 0.028))

## All offsets are relative to the authored product, before its player mount.
## Keep the original meshes, channel packing and reduced index buffers shared.
const TABS := {"Rook 07":"rook","Switchback":"ridge","Night Watch":"watch"}
const PACK_TABS := {"bag_jcc_bp1":Vector3(0,.141,.125),"bag_jcc_bp2":Vector3(0,.326,.144),
	"bag_jcc_bp3":Vector3(0,.334,.156),"bag_jcc_bp4":Vector3(0,.299,.187)}

static func _mounted_piece(id: String, bare := false) -> Node3D:
	var product := "armor_jcc_pc4" if id == "armor_jcc_pc4r" else id
	var piece := _product(product+("_bare" if bare else ""))
	if id == "armor_jcc_pc4r":
		var guard := _product("jcc_apron")
		guard.position = Vector3(0,-.152,.154)
		guard.rotation.x = .16
		piece.add_child(guard)
	return piece

static func _attachment(parent: String, id: String) -> Node3D:
	if id in ["jcc_g2","jcc_r4"]:
		var mask := _product(id)
		preload("res://scripts/art/head_fit.gd").mount(id,mask)
		mask.position = Vector3(0,.054,-.022)
		return mask
	var child := _product(id)
	if id == "jcc_visor":
		child.position.y = .0651
	elif id == "jcc_comms":
		child.position.y = .0443
	else:
		var radio := id == "jcc_r7"
		var side := -1. if radio else 1.
		if parent == "jcc_belt":
			child.position = Vector3(side*(.18 if radio else .195),-.048 if radio else -.055,-.037)
			child.rotation.y = side*1.87
		else:
			var width: float = {"bag_jcc_bp1":.167,"bag_jcc_bp2":.18,"bag_jcc_bp3":.194,"bag_jcc_bp4":.206}[parent]
			child.position = Vector3(side*(width+(.002 if radio else .022)),.181 if radio else .143,0)
			child.rotation.y = side*PI*.5
	return child

static func _fabric(mesh: MeshInstance3D, tone: String, cover: bool) -> void:
	const Cloth := preload("res://scripts/art/field_cloth.gd")
	var base := mesh.material_override as ShaderMaterial
	if not base or mesh.get_meta("finish","Issue") == tone:
		return
	if not mesh.has_meta("source"):
		mesh.set_meta("source",base)
		mesh.material_override = base.duplicate()
	mesh.set_meta("finish",tone)
	if not Cloth.TONES.has(tone):
		mesh.material_override = mesh.get_meta("source")
		mesh.remove_meta("source")
		return
	var mat := mesh.material_override as ShaderMaterial
	mat.set_shader_parameter("kit_color",Color(Cloth.TONES[tone]))
	mat.set_shader_parameter("print_index",maxi(0,Cloth._pattern(tone)))
	mat.set_shader_parameter("cover",cover)

static func configure(piece: Node3D, item: ItemStack, dyes: Dictionary) -> void:
	var id := item.id
	var carrier := id.begins_with("armor_jcc_pc")
	var pack := PACK_TABS.has(id)
	var helmet := id.begins_with("helmet_jcc_h")
	if not (carrier or pack or helmet or id == "jcc_belt"):
		return
	var region := "Carrier" if carrier else ("Cover" if helmet else "Pack")
	var tone: String = dyes.get(region,"Issue") if id != "jcc_belt" else "Issue"
	var patch: String = dyes.get(region+" patch","Issue") if carrier or pack else "Issue"
	var mi := piece.get_child(0) as MeshInstance3D
	_fabric(mi,tone,helmet)
	if id == "armor_jcc_pc4r":
		_fabric(piece.get_child(1).get_child(0),tone,false)
	var mounts: Dictionary = item.def().get("mounts",{})
	for mount in mounts.keys()+["tab"]:
		var child_id: String = patch if mount == "tab" else (item.parts[mount].id if item.parts.has(mount) else "")
		var previous := piece.get_node_or_null(NodePath(mount))
		if previous:
			if previous.get_meta("model") == child_id:
				continue
			piece.remove_child(previous)
			previous.queue_free()
		var child: Node3D
		if mount == "tab" and TABS.has(patch):
			child = _product("operator_tab")
			child.position = PACK_TABS[id] if pack else Vector3(0,.230 if id.ends_with("pc2") else .255,.184)
			if carrier:
				child.rotation.x = -.09
			var tab := child.get_child(0) as MeshInstance3D
			var mat := tab.material_override.duplicate() as ShaderMaterial
			mat.set_shader_parameter("artwork",load(LOOT+"tab_"+TABS[patch]+".png"))
			mat.set_shader_parameter("issued",true)
			tab.material_override = mat
		elif mount != "tab" and ItemStack.accepts_module(id,mount,child_id):
			child = _attachment(id,child_id)
		else:
			continue
		child.name = mount
		child.set_meta("model",child_id)
		piece.add_child(child)
