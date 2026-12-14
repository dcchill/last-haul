@tool
class_name Props
extends RefCounted
## Prop catalog. Each prop draws into a MeshKit and declares its collision boxes.
## Meshes are cached per kind; collision boxes carry surface/penetration metadata.

const GROUND_PLANTS := ["grass_tuft", "bush", "sawgrass_clump", "cattail_reeds", "palmetto", "grass_raft"]
const Revamp := preload("res://scripts/art/revamp_props.gd")

static var _cache: Dictionary = {}
## Kinds that were requested but have no model. Read by PropRegistry.check.
static var unknown: Dictionary = {}

## Places a prop. Returns the root Node3D.
static func place(parent: Node3D, kind: String, pos: Vector3, rot_y := 0.0, solid := true) -> Node3D:
	var c := entry(kind)
	var root := Node3D.new()
	root.name = kind.get_slice("#", 0)
	parent.add_child(root)
	root.position = pos
	root.rotation.y = deg_to_rad(rot_y)
	var mi := MeshInstance3D.new()
	mi.mesh = c.mesh
	if not c.info.shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	if solid and not c.cols.is_empty():
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		sb.set_meta("surface", c.info.surface)
		sb.set_meta("pen_resist", c.info.pen)
		sb.set_meta("thickness", 0.1)
		for b in c.cols:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = b[1]
			cs.shape = bs
			cs.position = b[0]
			if b.size() > 2:
				cs.rotation_degrees = b[2]
			sb.add_child(cs)
		root.add_child(sb)
	return root

## Cached mesh, collision boxes and surface info for a prop kind.
static func entry(kind: String) -> Dictionary:
	if not _cache.has(kind):
		var mk := MeshKit.new()
		var cols: Array = []
		var info := {"surface": "metal", "pen": 25.0, "shadow": true}
		# "base#op,op" is a variant of a base prop; see PropVariants.
		var base := kind.get_slice("#", 0)
		var ops := kind.get_slice("#", 1).split(",") if kind.contains("#") else PackedStringArray()
		var revamped := Revamp.shows(base, ops)
		if revamped or TexturedModels.shows(base, ops):
			_draw(base, MeshKit.new(), cols, info)
			var mesh := Revamp.mesh(base, "open" in ops) if revamped else TexturedModels.mesh(base)
			var s := TexturedModels.scale_of(ops)
			if s != Vector3.ONE:
				mesh = TexturedModels.scaled(mesh, s)
				for c in cols:
					c[0] = (c[0] as Vector3) * s
					c[1] = (c[1] as Vector3) * s
			_cache[kind] = {"mesh": mesh, "cols": cols, "info": info, "textured": true}
			return _cache[kind]
		if ModularProps.has(base):
			# Families handle their own condition and open ops.
			ops = ModularProps.draw(base, ops, mk, cols, info)
		elif PropModels.has(base):
			# The model replaces the drawn mesh; collision and surface info still come from here.
			_draw(base, MeshKit.new(), cols, info)
			PropModels.draw(base, "open" in ops, mk)
		else:
			mk.prop_detail = not TreeModels.is_tree(base) and base not in GROUND_PLANTS
			_draw(base, mk, cols, info)
		if not ops.is_empty():
			PropVariants.apply(ops, kind, mk, cols, info)
		var mesh := mk.build()
		if not TreeModels.is_tree(base) and base not in GROUND_PLANTS:
			PbrRemat.dress_prop(mesh, kind)
		_cache[kind] = {"mesh": mesh, "cols": cols, "info": info}
		if base in GROUND_PLANTS:
			var height := mesh.get_aabb().end.y
			for i in mesh.get_surface_count():
				var key := mesh.surface_get_name(i)
				if base == "grass_raft" and not key.begins_with("sawgrass"):
					continue
				mesh.surface_set_material(i, Mats.ground_plant(mesh.surface_get_material(i), height))
		if TreeModels.is_tree(base):
			_cache[kind].merge(TreeModels.finish(kind, _cache[kind].mesh), true)
	return _cache[kind]

static func _draw(kind: String, mk: MeshKit, cols: Array, info: Dictionary) -> void:
	match kind:
		# ---------------------------------------------------------- office / clinic
		"desk":
			mk.box("metal_grey", Vector3(0, 0.74, 0), Vector3(1.4, 0.04, 0.7), 0.01)
			mk.box("metal_grey", Vector3(0.5, 0.36, 0), Vector3(0.4, 0.72, 0.66), 0.01)
			for i in 3:
				mk.box("steel", Vector3(0.5, 0.6 - i * 0.22, 0.335), Vector3(0.12, 0.02, 0.02))
			mk.box("metal_grey", Vector3(-0.68, 0.36, 0), Vector3(0.03, 0.72, 0.66))
			mk.box("metal_grey", Vector3(-0.1, 0.4, -0.32), Vector3(1.1, 0.5, 0.02))
			mk.box("paper", Vector3(-0.2, 0.765, 0.05), Vector3(0.3, 0.01, 0.22), 0.0, Vector3(0, 12, 0))
			cols.append([Vector3(0, 0.38, 0), Vector3(1.4, 0.76, 0.7)])
			info.surface = "metal"
			info.pen = 12.0
		"chair":
			mk.box("fabric_grey", Vector3(0, 0.46, 0), Vector3(0.46, 0.07, 0.44), 0.02)
			mk.box("fabric_grey", Vector3(0, 0.78, -0.2), Vector3(0.44, 0.5, 0.06), 0.02, Vector3(-8, 0, 0))
			mk.tube("steel_dark", Vector3(0, 0.08, 0), Vector3(0, 0.44, 0), 0.025, 0.025, 6)
			for i in 5:
				var a := TAU * i / 5.0
				mk.tube("polymer", Vector3(0, 0.08, 0), Vector3(cos(a) * 0.28, 0.04, sin(a) * 0.28), 0.018, 0.015, 5)
			cols.append([Vector3(0, 0.45, 0), Vector3(0.45, 0.9, 0.45)])
		"filing_cabinet":
			mk.box("metal_olive", Vector3(0, 0.66, 0), Vector3(0.47, 1.32, 0.62), 0.01)
			for i in 4:
				mk.box("steel_dark", Vector3(0, 0.18 + i * 0.32, 0.312), Vector3(0.42, 0.28, 0.006))
				mk.box("steel", Vector3(0, 0.26 + i * 0.32, 0.32), Vector3(0.12, 0.02, 0.02))
			cols.append([Vector3(0, 0.66, 0), Vector3(0.47, 1.32, 0.62)])
		"locker":
			for i in 3:
				var x := -0.42 + i * 0.42
				mk.box("metal_blue", Vector3(x, 0.92, 0), Vector3(0.4, 1.84, 0.5), 0.008)
				for v in 4:
					mk.box("steel_dark", Vector3(x, 1.6 - v * 0.04, 0.252), Vector3(0.22, 0.012, 0.004))
				mk.box("steel", Vector3(x + 0.14, 1.0, 0.255), Vector3(0.02, 0.1, 0.02))
			mk.box("steel_dark", Vector3(0, 0.03, 0), Vector3(1.28, 0.06, 0.48))
			cols.append([Vector3(0, 0.92, 0), Vector3(1.26, 1.84, 0.5)])
		"med_cabinet":
			mk.box("metal_white", Vector3(0, 1.0, 0), Vector3(0.9, 2.0, 0.45), 0.01)
			mk.box("glass_dirty", Vector3(0, 1.45, 0.226), Vector3(0.8, 0.9, 0.01))
			for s in 3:
				mk.box("metal_white", Vector3(0, 1.1 + s * 0.3, 0.0), Vector3(0.84, 0.02, 0.4))
				for k in 4:
					mk.box("plastic_white" if (k + s) % 2 == 0 else "plastic_blue", Vector3(-0.3 + k * 0.18, 1.17 + s * 0.3, 0.05), Vector3(0.08, 0.12, 0.08))
			mk.box("medical_red", Vector3(0, 0.62, 0.228), Vector3(0.18, 0.05, 0.004))
			mk.box("medical_red", Vector3(0, 0.62, 0.228), Vector3(0.05, 0.18, 0.004))
			cols.append([Vector3(0, 1.0, 0), Vector3(0.9, 2.0, 0.45)])
		"hospital_bed":
			mk.box("metal_white", Vector3(0, 0.5, 0), Vector3(0.95, 0.08, 2.0), 0.02)
			mk.box("mattress", Vector3(0, 0.6, 0.02), Vector3(0.88, 0.14, 1.9), 0.04)
			mk.box("canvas", Vector3(0.05, 0.69, 0.4), Vector3(0.8, 0.04, 1.1), 0.02, Vector3(0, 4, 0))
			mk.box("metal_white", Vector3(0, 0.85, -1.0), Vector3(0.95, 0.6, 0.04), 0.02)
			for x in [-0.42, 0.42]:
				for z in [-0.92, 0.92]:
					mk.tube("steel", Vector3(x, 0.08, z), Vector3(x, 0.5, z), 0.02, 0.02, 6)
					mk.cyl("rubber", Vector3(x, 0.05, z), 0.05, 0.04, 8, Vector3.RIGHT)
			mk.tube("steel", Vector3(0.48, 0.75, -0.6), Vector3(0.48, 0.75, 0.6), 0.015, 0.015, 6)
			cols.append([Vector3(0, 0.45, 0), Vector3(0.95, 0.9, 2.0)])
			info.pen = 10.0
		"gurney":
			mk.box("metal_grey", Vector3(0, 0.78, 0), Vector3(0.62, 0.05, 1.9), 0.01)
			mk.box("mattress", Vector3(0, 0.84, 0), Vector3(0.58, 0.07, 1.82), 0.02)
			for x in [-0.27, 0.27]:
				for z in [-0.85, 0.85]:
					mk.tube("steel", Vector3(x, 0.08, z), Vector3(x, 0.76, z), 0.018, 0.018, 6)
			cols.append([Vector3(0, 0.45, 0), Vector3(0.62, 0.9, 1.9)])
			info.pen = 8.0
		"lab_bench":
			mk.box("plastic_grey", Vector3(0, 0.92, 0), Vector3(2.4, 0.05, 0.8), 0.01)
			mk.box("metal_white", Vector3(0, 0.45, 0), Vector3(2.3, 0.86, 0.74), 0.01)
			for i in 4:
				mk.box("steel_dark", Vector3(-0.85 + i * 0.57, 0.45, 0.372), Vector3(0.5, 0.78, 0.004))
				mk.box("steel", Vector3(-0.85 + i * 0.57, 0.8, 0.38), Vector3(0.14, 0.02, 0.02))
			# microscope + sample rack + flasks
			mk.box("metal_white", Vector3(-0.7, 0.97, 0), Vector3(0.22, 0.05, 0.28), 0.01)
			mk.tube("metal_white", Vector3(-0.7, 0.98, -0.1), Vector3(-0.7, 1.3, -0.05), 0.03, 0.03, 6)
			mk.tube("polymer", Vector3(-0.7, 1.3, -0.05), Vector3(-0.7, 1.2, 0.08), 0.022, 0.018, 6)
			mk.box("plastic_blue", Vector3(0.3, 0.99, 0.05), Vector3(0.36, 0.08, 0.14), 0.01)
			for k in 5:
				mk.tube("glass", Vector3(0.18 + k * 0.06, 0.99, 0.05), Vector3(0.18 + k * 0.06, 1.1, 0.05), 0.014, 0.014, 6)
			mk.tube("glass", Vector3(0.8, 0.95, -0.1), Vector3(0.8, 1.15, -0.1), 0.07, 0.02, 8)
			mk.box("metal_white", Vector3(0, 1.6, -0.35), Vector3(2.4, 0.04, 0.3))
			cols.append([Vector3(0, 0.48, 0), Vector3(2.4, 0.96, 0.8)])
			info.pen = 14.0
		"terminal":
			mk.box("plastic_grey", Vector3(0, 0.02, 0), Vector3(0.22, 0.03, 0.18), 0.01)
			mk.box("plastic_grey", Vector3(0, 0.12, 0), Vector3(0.05, 0.2, 0.04))
			mk.box("plastic_grey", Vector3(0, 0.32, 0.02), Vector3(0.52, 0.34, 0.06), 0.01)
			mk.box("screen", Vector3(0, 0.33, 0.053), Vector3(0.46, 0.28, 0.004))
			mk.box("plastic_grey", Vector3(0, 0.015, 0.25), Vector3(0.44, 0.02, 0.15), 0.004)
			info.shadow = true
		"shelf_metal":
			for x in [-0.95, 0.95]:
				for z in [-0.28, 0.28]:
					mk.box("metal_galv", Vector3(x, 1.0, z), Vector3(0.04, 2.0, 0.04))
			for i in 4:
				var y := 0.12 + i * 0.6
				mk.box("metal_galv", Vector3(0, y, 0), Vector3(1.94, 0.03, 0.6))
				if i < 3:
					for k in 3:
						if (i + k) % 3 != 1:
							mk.box("cardboard", Vector3(-0.6 + k * 0.6, y + 0.17, 0.02), Vector3(0.5, 0.32, 0.45), 0.01)
			cols.append([Vector3(0, 1.0, 0), Vector3(1.98, 2.0, 0.62)])
			info.pen = 15.0
		"rack_pallet":
			for x in [-1.4, 1.4]:
				for z in [-0.5, 0.5]:
					mk.box("metal_blue", Vector3(x, 2.25, z), Vector3(0.1, 4.5, 0.1))
				mk.tube("metal_blue", Vector3(x, 0.3, -0.5), Vector3(x, 2.0, 0.5), 0.02, 0.02, 4)
				mk.tube("metal_blue", Vector3(x, 2.2, -0.5), Vector3(x, 4.0, 0.5), 0.02, 0.02, 4)
			for y in [0.0, 1.5, 3.0]:
				for z in [-0.5, 0.5]:
					mk.box("metal_yellow", Vector3(0, y + 0.12, z), Vector3(2.9, 0.1, 0.06))
				for k in 2:
					var px := -0.7 + k * 1.4
					mk.box("wood", Vector3(px, y + 0.24, 0), Vector3(1.2, 0.12, 1.0), 0.01)
					if not (y == 3.0 and k == 1):
						mk.box("cardboard" if k == 0 else "tarp_olive", Vector3(px, y + 0.75, 0), Vector3(1.1, 0.9, 0.95), 0.02)
			cols.append([Vector3(0, 2.25, 0), Vector3(2.95, 4.5, 1.1)])
			info.pen = 9999.0
		"pallet":
			for k in 3:
				mk.box("wood", Vector3(-0.5 + k * 0.5, 0.05, 0), Vector3(0.1, 0.1, 1.0))
			for k in 5:
				mk.box("plywood", Vector3(0, 0.12, -0.42 + k * 0.21), Vector3(1.2, 0.025, 0.14))
			cols.append([Vector3(0, 0.07, 0), Vector3(1.2, 0.14, 1.0)])
			info.surface = "wood"
		"pallet_stack":
			for i in 5:
				for k in 3:
					mk.box("wood", Vector3(-0.5 + k * 0.5, 0.05 + i * 0.145, 0), Vector3(0.1, 0.1, 1.0))
				mk.box("plywood", Vector3(0, 0.12 + i * 0.145, 0), Vector3(1.2, 0.025, 1.0), 0.0, Vector3(0, randf_range(-2, 2), 0))
			cols.append([Vector3(0, 0.37, 0), Vector3(1.2, 0.74, 1.0)])
			info.surface = "wood"
			info.pen = 30.0
		"crate":
			mk.box("wood", Vector3(0, 0.6, 0), Vector3(1.2, 1.2, 1.0), 0.02)
			for y in [0.08, 1.12]:
				mk.box("wood_dark", Vector3(0, y, 0.505), Vector3(1.22, 0.12, 0.02))
				mk.box("wood_dark", Vector3(0, y, -0.505), Vector3(1.22, 0.12, 0.02))
			mk.box("wood_dark", Vector3(0, 0.6, 0.505), Vector3(0.12, 1.1, 0.02))
			mk.box("wood_dark", Vector3(0, 0.6, 0.505), Vector3(1.4, 0.1, 0.02), 0.0, Vector3(0, 0, 40))
			cols.append([Vector3(0, 0.6, 0), Vector3(1.2, 1.2, 1.0)])
			info.surface = "wood"
			info.pen = 22.0
		"crate_mil":
			mk.box("metal_olive", Vector3(0, 0.25, 0), Vector3(1.1, 0.5, 0.55), 0.03)
			mk.box("metal_olive", Vector3(0, 0.52, 0), Vector3(1.14, 0.06, 0.58), 0.01)
			for x in [-0.4, 0.4]:
				mk.box("steel_dark", Vector3(x, 0.3, 0.28), Vector3(0.12, 0.08, 0.03))
			mk.box("warning_yellow", Vector3(0, 0.3, 0.278), Vector3(0.3, 0.06, 0.004))
			cols.append([Vector3(0, 0.27, 0), Vector3(1.14, 0.55, 0.58)])
		"barrel":
			mk.cyl("rust", Vector3(0, 0.45, 0), 0.29, 0.9, 12)
			for y in [0.2, 0.7]:
				mk.cyl("metal_red", Vector3(0, y, 0), 0.3, 0.04, 12)
			cols.append([Vector3(0, 0.45, 0), Vector3(0.58, 0.9, 0.58)])
			info.pen = 20.0
		"boxes":
			mk.box("cardboard", Vector3(0, 0.25, 0), Vector3(0.6, 0.5, 0.5), 0.01)
			mk.box("cardboard", Vector3(0.05, 0.68, 0.02), Vector3(0.5, 0.36, 0.42), 0.01, Vector3(0, 14, 0))
			mk.box("cardboard", Vector3(0.6, 0.2, 0.1), Vector3(0.45, 0.4, 0.45), 0.01, Vector3(0, -8, 0))
			mk.box("paper", Vector3(0, 0.505, 0.0), Vector3(0.3, 0.002, 0.08))
			cols.append([Vector3(0.25, 0.4, 0.05), Vector3(1.0, 0.8, 0.55)])
			info.surface = "wood"
			info.pen = 4.0
		"dumpster":
			mk.box("metal_olive", Vector3(0, 0.65, 0), Vector3(1.9, 1.1, 1.1), 0.03)
			mk.box("polymer", Vector3(0, 1.24, -0.1), Vector3(1.92, 0.06, 0.95), 0.01, Vector3(12, 0, 0))
			for x in [-0.8, 0.8]:
				mk.cyl("rubber", Vector3(x, 0.08, 0.4), 0.08, 0.06, 8, Vector3.RIGHT)
			cols.append([Vector3(0, 0.65, 0), Vector3(1.9, 1.3, 1.1)])
		"forklift":
			mk.box("metal_yellow", Vector3(0, 0.75, 0.2), Vector3(1.1, 0.9, 1.8), 0.06)
			mk.box("polymer", Vector3(0, 1.25, 0.55), Vector3(0.9, 0.12, 0.7), 0.04)
			for x in [-0.5, 0.5]:
				mk.tube("steel_dark", Vector3(x, 0.3, -0.3), Vector3(x, 2.2, -0.3), 0.04, 0.04, 6)
				mk.tube("steel_dark", Vector3(x, 2.2, -0.3), Vector3(x, 2.2, 0.9), 0.03, 0.03, 6)
				mk.tube("steel_dark", Vector3(x, 1.2, 0.9), Vector3(x, 2.2, 0.9), 0.03, 0.03, 6)
				mk.box("steel_dark", Vector3(x * 0.6, 0.1, -1.0), Vector3(0.12, 0.05, 1.1))
			mk.box("steel_dark", Vector3(0, 0.6, -0.42), Vector3(1.0, 1.0, 0.08))
			for x in [-0.55, 0.55]:
				for z in [-0.3, 0.8]:
					mk.cyl("rubber", Vector3(x, 0.25, z), 0.25, 0.2, 10, Vector3.RIGHT)
			cols.append([Vector3(0, 0.7, 0.1), Vector3(1.2, 1.4, 2.4)])
		"generator":
			mk.box("metal_olive", Vector3(0, 0.6, 0), Vector3(2.2, 1.1, 1.0), 0.04)
			mk.box("steel_dark", Vector3(0, 0.05, 0), Vector3(2.3, 0.1, 1.1))
			for i in 8:
				mk.box("polymer", Vector3(-0.8 + i * 0.12, 0.7, 0.505), Vector3(0.06, 0.5, 0.01))
			mk.tube("rust", Vector3(0.8, 1.15, 0.2), Vector3(0.8, 1.7, 0.2), 0.06, 0.06, 8)
			mk.box("warning_yellow", Vector3(0.6, 0.85, 0.506), Vector3(0.3, 0.1, 0.004))
			cols.append([Vector3(0, 0.6, 0), Vector3(2.3, 1.2, 1.1)])
		"transformer":
			mk.box("metal_grey", Vector3(0, 1.0, 0), Vector3(1.8, 2.0, 1.4), 0.04)
			for i in 6:
				mk.box("metal_grey", Vector3(-0.75 + i * 0.3, 1.0, 0.76), Vector3(0.06, 1.6, 0.14))
			for x in [-0.5, 0.0, 0.5]:
				mk.tube("plastic_white", Vector3(x, 2.0, 0), Vector3(x, 2.5, 0), 0.06, 0.04, 8)
			mk.box("warning_yellow", Vector3(0, 1.4, 0.71), Vector3(0.4, 0.3, 0.004))
			cols.append([Vector3(0, 1.0, 0), Vector3(1.9, 2.0, 1.6)])
			info.pen = 9999.0
		"switchgear_cab":
			mk.box("metal_grey", Vector3(0, 1.0, 0), Vector3(2.4, 2.0, 0.6), 0.02)
			for i in 4:
				mk.box("steel_dark", Vector3(-0.9 + i * 0.6, 1.0, 0.302), Vector3(0.54, 1.9, 0.004))
				mk.box("light_red", Vector3(-0.9 + i * 0.6, 1.7, 0.31), Vector3(0.04, 0.04, 0.01))
			mk.box("warning_yellow", Vector3(0.3, 1.2, 0.31), Vector3(0.3, 0.3, 0.004))
			cols.append([Vector3(0, 1.0, 0), Vector3(2.4, 2.0, 0.6)])
		"vending":
			mk.box("metal_red", Vector3(0, 0.95, 0), Vector3(0.9, 1.9, 0.75), 0.02)
			mk.box("glass_dirty", Vector3(-0.1, 1.1, 0.376), Vector3(0.6, 1.3, 0.01))
			mk.box("screen_off", Vector3(0.33, 1.3, 0.376), Vector3(0.16, 0.2, 0.01))
			cols.append([Vector3(0, 0.95, 0), Vector3(0.9, 1.9, 0.75)])
		"light_ceiling":
			mk.box("metal_white", Vector3(0, 0, 0), Vector3(1.2, 0.06, 0.25), 0.01)
			mk.box("light_panel", Vector3(0, -0.032, 0), Vector3(1.1, 0.01, 0.18))
			info.shadow = false
		"light_ceiling_off":
			mk.box("metal_white", Vector3(0, 0, 0), Vector3(1.2, 0.06, 0.25), 0.01)
			mk.box("screen_off", Vector3(0, -0.032, 0), Vector3(1.1, 0.01, 0.18))
			info.shadow = false
		"light_emergency":
			mk.box("plastic_white", Vector3(0, 0, 0), Vector3(0.3, 0.12, 0.08), 0.01)
			mk.box("light_red", Vector3(0, 0, 0.045), Vector3(0.22, 0.06, 0.01))
			info.shadow = false
		"floodlight":
			mk.tube("metal_grey", Vector3(0, 0, 0), Vector3(0, 4.2, 0), 0.06, 0.05, 6)
			for x in [-0.25, 0.25]:
				mk.box("metal_grey", Vector3(x, 4.25, 0.1), Vector3(0.4, 0.3, 0.12), 0.02, Vector3(-25, 0, 0))
			for x in [-1, 1]:
				mk.tube("metal_grey", Vector3(0, 0.0, 0), Vector3(x * 0.6, 0.0, 0.6), 0.03, 0.03, 4)
			cols.append([Vector3(0, 2.0, 0), Vector3(0.2, 4.0, 0.2)])
		# ---------------------------------------------------------- vehicles
		"car":
			_car(mk, "metal_blue")
			cols.append([Vector3(0, 0.7, 0), Vector3(1.8, 1.4, 4.3)])
			info.pen = 30.0
		"car_rust":
			_car(mk, "rust")
			cols.append([Vector3(0, 0.7, 0), Vector3(1.8, 1.4, 4.3)])
			info.pen = 30.0
		"ambulance":
			mk.box("metal_white", Vector3(0, 1.45, 0.6), Vector3(2.1, 2.1, 3.6), 0.06)
			mk.box("metal_white", Vector3(0, 1.0, -1.85), Vector3(2.0, 1.3, 1.4), 0.08)
			mk.box("glass_dirty", Vector3(0, 1.5, -2.35), Vector3(1.8, 0.6, 0.4), 0.0, Vector3(-30, 0, 0))
			mk.box("medical_red", Vector3(0, 1.6, 0.6), Vector3(2.12, 0.18, 3.0))
			mk.box("medical_red", Vector3(1.06, 2.0, 0.6), Vector3(0.01, 0.4, 0.12))
			mk.box("medical_red", Vector3(1.06, 2.0, 0.6), Vector3(0.01, 0.12, 0.4))
			mk.box("light_red", Vector3(0.6, 2.53, -0.9), Vector3(0.3, 0.08, 0.18))
			mk.box("light_amber", Vector3(-0.6, 2.53, -0.9), Vector3(0.3, 0.08, 0.18))
			mk.box("steel_dark", Vector3(0, 0.35, 0), Vector3(1.9, 0.3, 5.2))
			# open rear doors
			mk.box("metal_white", Vector3(1.3, 1.45, 2.55), Vector3(0.06, 1.9, 0.95), 0.01, Vector3(0, -70, 0))
			mk.box("polymer", Vector3(0, 1.45, 2.38), Vector3(1.9, 1.9, 0.02))
			for x in [-0.95, 0.95]:
				for z in [-1.7, 1.6]:
					mk.cyl("rubber", Vector3(x, 0.38, z), 0.38, 0.28, 10, Vector3.RIGHT)
			cols.append([Vector3(0, 1.3, 0.1), Vector3(2.1, 2.6, 5.4)])
			info.pen = 30.0
		"truck_box":
			mk.box("metal_white", Vector3(0, 2.0, 1.0), Vector3(2.4, 2.8, 5.5), 0.04)
			mk.box("metal_olive", Vector3(0, 1.4, -2.6), Vector3(2.3, 1.9, 1.8), 0.08)
			mk.box("glass_dirty", Vector3(0, 1.9, -3.5), Vector3(2.0, 0.7, 0.1))
			mk.box("steel_dark", Vector3(0, 0.55, -0.3), Vector3(2.0, 0.3, 7.6))
			for x in [-1.05, 1.05]:
				for z in [-2.6, 2.0, 3.0]:
					mk.cyl("rubber", Vector3(x, 0.5, z), 0.5, 0.35, 10, Vector3.RIGHT)
			mk.box("rust", Vector3(1.21, 2.0, 1.0), Vector3(0.01, 1.2, 3.0))
			cols.append([Vector3(0, 1.7, 0.2), Vector3(2.4, 3.4, 7.6)])
			info.pen = 9999.0
		# ---------------------------------------------------------- quarantine and military
		"jersey":
			mk.extrude("concrete", PackedVector2Array([Vector2(-0.3, 0), Vector2(0.3, 0), Vector2(0.28, 0.1), Vector2(0.12, 0.35), Vector2(0.1, 0.82), Vector2(-0.1, 0.82), Vector2(-0.12, 0.35), Vector2(-0.28, 0.1)]), 3.0)
			mk.box("warning_yellow", Vector3(0, 0.6, 0), Vector3(0.21, 0.08, 1.0))
			cols.append([Vector3(0, 0.41, 0), Vector3(0.6, 0.82, 3.0)])
			info.surface = "concrete"
			info.pen = 9999.0
		"twall":
			mk.box("concrete", Vector3(0, 1.85, 0), Vector3(0.3, 3.7, 1.5), 0.02)
			mk.box("concrete", Vector3(0, 0.2, 0), Vector3(1.2, 0.4, 1.5), 0.02)
			mk.box("concrete_dark", Vector3(0.16, 3.3, 0), Vector3(0.01, 0.35, 1.5))
			cols.append([Vector3(0, 1.85, 0), Vector3(0.3, 3.7, 1.5)])
			cols.append([Vector3(0, 0.2, 0), Vector3(1.2, 0.4, 1.5)])
			info.surface = "concrete"
			info.pen = 9999.0
		"sandbags":
			for row in 3:
				for k in 5 - (row % 2):
					var x := -1.0 + k * 0.5 + (0.25 if row % 2 == 1 else 0.0)
					mk.box("sandbag", Vector3(x, 0.13 + row * 0.24, 0), Vector3(0.5, 0.24, 0.42), 0.08, Vector3(0, randf_range(-6, 6), 0))
			cols.append([Vector3(0, 0.38, 0), Vector3(2.4, 0.76, 0.45)])
			info.surface = "grass"
			info.pen = 9999.0
		"tent_mil":
			mk.box("canvas", Vector3(0, 2.2, 0), Vector3(0.1, 0.1, 5.0))
			for side in [-1, 1]:
				mk.box("tarp_olive", Vector3(side * 1.05, 1.25, 0), Vector3(0.05, 2.25, 5.0), 0.0, Vector3(0, 0, side * 26))
			mk.extrude("tarp_olive", PackedVector2Array([Vector2(-2.1, 0.0), Vector2(2.1, 0.0), Vector2(0, 2.25)]), 0.05)
			for z in [-2.45, 2.45]:
				mk.tube("metal_grey", Vector3(0, 0, z), Vector3(0, 2.25, z), 0.03, 0.03, 5)
			cols.append([Vector3(0, 1.0, -2.47), Vector3(4.0, 2.0, 0.1)])
			cols.append([Vector3(-1.6, 0.9, 0), Vector3(0.6, 1.8, 5.0)])
			cols.append([Vector3(1.6, 0.9, 0), Vector3(0.6, 1.8, 5.0)])
			info.surface = "grass"
			info.pen = 1.0
		"boom_gate":
			mk.box("metal_white", Vector3(0, 0.55, 0), Vector3(0.4, 1.1, 0.4), 0.02)
			mk.box("metal_red", Vector3(2.6, 1.0, 0), Vector3(5.0, 0.1, 0.1))
			for i in 5:
				mk.box("metal_white", Vector3(0.6 + i * 1.0, 1.0, 0), Vector3(0.45, 0.105, 0.105))
			cols.append([Vector3(0, 0.55, 0), Vector3(0.4, 1.1, 0.4)])
		"fence":
			for x in [-1.5, 1.5]:
				mk.tube("metal_galv", Vector3(x, 0, 0), Vector3(x, 2.4, 0), 0.03, 0.03, 6)
			mk.tube("metal_galv", Vector3(-1.5, 2.3, 0), Vector3(1.5, 2.3, 0), 0.02, 0.02, 5)
			mk.box("chainlink", Vector3(0, 1.2, 0), Vector3(3.0, 2.3, 0.01))
			for k in 3:
				mk.tube("steel", Vector3(-1.5, 2.45 + k * 0.08, 0.08), Vector3(1.5, 2.45 + k * 0.08, 0.08), 0.006, 0.006, 4)
			cols.append([Vector3(0, 1.3, 0), Vector3(3.0, 2.6, 0.1)])
			info.surface = "metal"
			info.pen = 0.0
			info.shadow = false
		"fence_cut":
			mk.tube("metal_galv", Vector3(-1.5, 0, 0), Vector3(-1.5, 2.4, 0), 0.03, 0.03, 6)
			mk.tube("metal_galv", Vector3(1.5, 0, 0), Vector3(1.5, 2.4, 0), 0.03, 0.03, 6)
			mk.tube("metal_galv", Vector3(-1.5, 2.3, 0), Vector3(1.5, 2.3, 0), 0.02, 0.02, 5)
			mk.box("chainlink", Vector3(-1.05, 1.2, 0.15), Vector3(0.9, 2.3, 0.01), 0.0, Vector3(0, 25, 0))
			mk.box("chainlink", Vector3(0.9, 1.6, 0.0), Vector3(1.2, 1.5, 0.01))
			mk.box("tarp", Vector3(0.6, 0.5, 0.25), Vector3(1.6, 1.0, 0.02), 0.0, Vector3(30, 10, 0))
			info.shadow = false
		"booth":
			mk.box("metal_white", Vector3(0, 0.05, 0), Vector3(2.2, 0.1, 2.2))
			for s in [[Vector3(0, 0.55, -1.05), Vector3(2.2, 1.0, 0.1)], [Vector3(-1.05, 0.55, 0), Vector3(0.1, 1.0, 2.2)], [Vector3(1.05, 0.55, 0), Vector3(0.1, 1.0, 2.2)], [Vector3(-0.6, 0.55, 1.05), Vector3(1.0, 1.0, 0.1)]]:
				mk.box("metal_white", s[0], s[1])
			for c in [Vector3(-1.05, 1.6, -1.05), Vector3(1.05, 1.6, -1.05), Vector3(-1.05, 1.6, 1.05), Vector3(1.05, 1.6, 1.05)]:
				mk.box("metal_white", c, Vector3(0.12, 1.1, 0.12))
			mk.box("glass_dirty", Vector3(0, 1.6, -1.05), Vector3(2.0, 1.0, 0.03))
			mk.box("glass_dirty", Vector3(-1.05, 1.6, 0), Vector3(0.03, 1.0, 2.0))
			mk.box("metal_white", Vector3(0, 2.2, 0), Vector3(2.5, 0.12, 2.5), 0.02)
			mk.box("metal_red", Vector3(0, 2.3, 0), Vector3(2.0, 0.08, 2.0))
			cols.append([Vector3(0, 1.1, -1.05), Vector3(2.2, 2.2, 0.12)])
			cols.append([Vector3(-1.05, 1.1, 0), Vector3(0.12, 2.2, 2.2)])
			cols.append([Vector3(1.05, 1.1, 0), Vector3(0.12, 2.2, 2.2)])
			cols.append([Vector3(-0.6, 0.55, 1.05), Vector3(1.0, 1.1, 0.12)])
			cols.append([Vector3(0, 2.2, 0), Vector3(2.5, 0.15, 2.5)])
		# ---------------------------------------------------------- camp
		"campfire":
			for i in 7:
				var a := TAU * i / 7.0
				mk.sphere("concrete_dark", Vector3(cos(a) * 0.45, 0.08, sin(a) * 0.45), Vector3(0.14, 0.1, 0.12), 0)
			for i in 4:
				var a := TAU * i / 4.0 + 0.3
				mk.tube("bark", Vector3(cos(a) * 0.35, 0.02, sin(a) * 0.35), Vector3(0, 0.3, 0), 0.05, 0.04, 5)
			mk.sphere("fire", Vector3(0, 0.12, 0), Vector3(0.18, 0.12, 0.18), 0)
			info.shadow = false
		"tarp_shelter":
			for p in [Vector3(-1.8, 0, -1.3), Vector3(1.8, 0, -1.3)]:
				mk.tube("bark", p, p + Vector3(0, 2.3, 0), 0.06, 0.05, 5)
			for p in [Vector3(-1.8, 0, 1.3), Vector3(1.8, 0, 1.3)]:
				mk.tube("bark", p, p + Vector3(0, 1.4, 0), 0.06, 0.05, 5)
			mk.box("tarp", Vector3(0, 1.88, 0), Vector3(3.9, 0.03, 2.9), 0.0, Vector3(-18, 0, 0))
			cols.append([Vector3(-1.8, 1.1, -1.3), Vector3(0.15, 2.2, 0.15)])
			cols.append([Vector3(1.8, 1.1, -1.3), Vector3(0.15, 2.2, 0.15)])
			info.surface = "wood"
		"cot":
			mk.box("canvas", Vector3(0, 0.42, 0), Vector3(0.7, 0.04, 1.9), 0.01)
			for x in [-0.33, 0.33]:
				mk.tube("metal_olive", Vector3(x, 0.42, -0.95), Vector3(x, 0.42, 0.95), 0.02, 0.02, 5)
			for z in [-0.8, 0.8]:
				mk.tube("metal_olive", Vector3(-0.33, 0.0, z), Vector3(0.33, 0.42, z), 0.015, 0.015, 4)
				mk.tube("metal_olive", Vector3(0.33, 0.0, z), Vector3(-0.33, 0.42, z), 0.015, 0.015, 4)
			mk.box("fabric_grey", Vector3(0.05, 0.48, 0.3), Vector3(0.6, 0.08, 1.0), 0.03)
			cols.append([Vector3(0, 0.22, 0), Vector3(0.7, 0.45, 1.9)])
			info.surface = "wood"
		"mattress":
			mk.box("mattress", Vector3(0, 0.1, 0), Vector3(0.9, 0.2, 1.9), 0.05)
			mk.box("blood", Vector3(0.1, 0.202, 0.2), Vector3(0.4, 0.002, 0.5))
			info.shadow = true
		"body_bag":
			mk.box("polymer", Vector3(0, 0.13, 0), Vector3(0.6, 0.24, 1.85), 0.1)
			mk.sphere("polymer", Vector3(0, 0.15, -0.75), Vector3(0.22, 0.13, 0.2), 0)
			mk.box("warning_yellow", Vector3(0, 0.255, 0.3), Vector3(0.12, 0.004, 0.2))
		"debris":
			for i in 9:
				mk.box("concrete" if i % 3 else "brick", Vector3(randf_range(-0.8, 0.8), randf_range(0.05, 0.3), randf_range(-0.6, 0.6)), Vector3(randf_range(0.2, 0.6), randf_range(0.1, 0.3), randf_range(0.2, 0.5)), 0.03, Vector3(randf_range(-30, 30), randf_range(0, 180), randf_range(-30, 30)))
			mk.tube("rust", Vector3(-0.7, 0.2, 0.3), Vector3(0.9, 0.45, -0.2), 0.02, 0.02, 4)
			cols.append([Vector3(0, 0.2, 0), Vector3(1.6, 0.4, 1.2)])
			info.surface = "concrete"
		"barricade":
			for i in 4:
				mk.box("plywood", Vector3(0, 0.35 + i * 0.32, 0), Vector3(2.4, 0.28, 0.04), 0.0, Vector3(0, 0, randf_range(-6, 6)))
			for x in [-0.9, 0.9]:
				mk.box("wood", Vector3(x, 0.8, -0.06), Vector3(0.1, 1.6, 0.08))
			cols.append([Vector3(0, 0.8, 0), Vector3(2.4, 1.6, 0.1)])
			info.surface = "wood"
			info.pen = 12.0
		# ---------------------------------------------------------- vegetation
		"bush":
			mk.sphere("vegetation", Vector3(0, 0.45, 0), Vector3(0.9, 0.55, 0.8), 1)
			mk.sphere("vegetation_dark", Vector3(0.5, 0.35, 0.3), Vector3(0.55, 0.4, 0.5), 0)
			info.shadow = true
		"rock":
			mk.sphere("concrete_dark", Vector3(0, 0.3, 0), Vector3(1.1, 0.6, 0.9), 0)
			mk.sphere("concrete", Vector3(0.6, 0.2, 0.4), Vector3(0.5, 0.35, 0.45), 0)
			cols.append([Vector3(0, 0.35, 0), Vector3(1.8, 0.7, 1.5)])
			info.surface = "concrete"
			info.pen = 9999.0
		"grass_tuft":
			for i in 5:
				var a := TAU * i / 5.0
				mk.tube("grass_dry" if i % 2 else "grass", Vector3(cos(a) * 0.1, 0, sin(a) * 0.1), Vector3(cos(a) * 0.3, 0.45, sin(a) * 0.3), 0.06, 0.0, 3)
			info.shadow = false
		_:
			if TreeModels.is_tree(kind):
				TreeModels.draw(kind, mk, cols, info)
			elif not PropsUrban.draw(kind, mk, cols, info) and not PropsSwamp.draw(kind, mk, cols, info) and not PropsCatalog.draw(kind, mk, cols, info):
				push_warning("Props: unknown prop %s" % kind)
				unknown[kind] = true
				mk.box("cardboard", Vector3(0, 0.25, 0), Vector3(0.5, 0.5, 0.5))

static func _car(mk: MeshKit, paint: String) -> void:
	mk.extrude(paint, PackedVector2Array([Vector2(-2.15, 0.3), Vector2(2.15, 0.3), Vector2(2.2, 0.75), Vector2(1.3, 0.9), Vector2(0.65, 1.38), Vector2(-0.9, 1.38), Vector2(-1.55, 0.92), Vector2(-2.2, 0.85)]), 1.72)
	mk.push_at(Vector3.ZERO, Vector3.ZERO)
	mk.pop()
	# glass band
	mk.extrude("glass_dirty", PackedVector2Array([Vector2(1.2, 0.93), Vector2(0.62, 1.33), Vector2(-0.86, 1.33), Vector2(-1.45, 0.95)]), 1.74)
	mk.box("chrome", Vector3(2.2, 0.5, 0), Vector3(0.08, 0.14, 1.6))
	mk.box("chrome", Vector3(-2.2, 0.5, 0), Vector3(0.08, 0.14, 1.6))
	# Windscreen and rear window lie just proud of the sloped body panels.
	for pane in [[Vector2(1.25, 0.94), Vector2(0.69, 1.35), 0.78], [Vector2(-0.94, 1.355), Vector2(-1.5, 0.96), 0.76]]:
		var lo: Vector2 = pane[0]
		var hi: Vector2 = pane[1]
		var out := Vector2(hi.y - lo.y, lo.x - hi.x).normalized()
		var off := out * 0.012
		var hw: float = pane[2]
		mk.quad("glass_dirty", Vector3(lo.x + off.x, lo.y + off.y, -hw), Vector3(lo.x + off.x, lo.y + off.y, hw), Vector3(hi.x + off.x, hi.y + off.y, hw * 0.94), Vector3(hi.x + off.x, hi.y + off.y, -hw * 0.94), Vector3(out.x, out.y, 0))
	# A burnt-out wreck has dead lamps; every other car has a matching pair.
	var lamp := "screen_off" if paint == "char" else "light_amber"
	for s in [-1.0, 1.0]:
		mk.box(lamp, Vector3(2.2, 0.68, s * 0.62), Vector3(0.04, 0.1, 0.25))
	for x in [-1.35, 1.35]:
		for z in [-0.78, 0.78]:
			mk.cyl("rubber", Vector3(x, 0.32, z), 0.32, 0.22, 10, Vector3.BACK)
			mk.cyl("steel", Vector3(x, 0.32, z * 1.14), 0.18, 0.02, 8, Vector3.BACK)
	mk.box("rust", Vector3(0.3, 0.6, 0.87), Vector3(0.8, 0.3, 0.01))
	# Rotate whole car so its length runs along Z.
	var v: Dictionary = mk._surfaces
	for key in v:
		var s: Dictionary = v[key]
		var nv := PackedVector3Array()
		var nn := PackedVector3Array()
		var src_v: PackedVector3Array = s.v
		var src_n: PackedVector3Array = s.n
		for i in src_v.size():
			var p: Vector3 = src_v[i]
			nv.append(Vector3(p.z, p.y, -p.x))
			var n: Vector3 = src_n[i]
			nn.append(Vector3(n.z, n.y, -n.x))
		s.v = nv
		s.n = nn
