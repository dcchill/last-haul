extends RefCounted
## UV2 carries the baked wear and cavity masks. Keep imported LODs and share
## finish overrides between inventory, world and first-person instances.
const SURFACE := preload("res://shaders/equipment.gdshader")
static var materials := {}

## Preserve native glTF ORM, normal strength, culling and paint interfaces.
## Only the live weapon loader uses this path. Shared atlases can carry several
## finishes, so tune per named material, never by a global texture multiplier.
static func _native(src: StandardMaterial3D, handguard := false) -> StandardMaterial3D:
	var mat := src.duplicate() as StandardMaterial3D
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var label := src.resource_name.get_slice(" | ", src.resource_name.get_slice_count(" | ") - 1)
	match label:
		"Blued steel", "Rubbed blued steel":
			mat.roughness *= 0.96 if label == "Blued steel" else 0.92
			mat.albedo_color *= Color(0.88, 0.94, 1.0)
		"Recessed charcoal steel":
			mat.roughness *= 0.93
		"Reddish lacquered hardwood", "Weathered hardwood", "Wood":
			mat.metallic = 0.0
			mat.roughness *= 0.91
		"Scratched russet Bakelite", "Mottled brown Bakelite":
			mat.metallic = 0.0
			mat.roughness = 1.0
			mat.normal_scale *= 0.72
		"Steel", "Metal", "MetalWorn", "Gunmetal", "Checkpoint trim", "CheckpointHandle":
			mat.roughness *= 0.82 if label in ["Steel","MetalWorn","Gunmetal"] else 0.89
		"Rubber", "Canvas":
			mat.metallic = 0.0
			mat.metallic_specular = 0.29 if label == "Rubber" else 0.2
			mat.roughness = 1.0
		"Polymer", "Composite", "AttachmentCheckpointPolymer":
			mat.metallic = 0.0
			mat.metallic_specular = 0.39
			mat.roughness = minf(1.0, mat.roughness * 1.06)
		"Olive", "Tan", "Worn":
			mat.metallic *= 0.24
		"CranshFurniture":
			if handguard:
				mat.albedo_color *= Color(0.58, 0.62, 0.66)
				mat.metallic *= 0.54
				mat.roughness = 1.0
		"CranshBody":
			mat.albedo_color *= Color(0.71, 0.74, 0.78)
			mat.roughness *= 0.96
			mat.metallic *= 0.72
		"Dispatch", "Kestrel Works / Hornet", "Vektor / Series M":
			mat.roughness *= 0.88
			mat.normal_scale *= 1.06
		"North Ridge / Lodge", "Mason / Farmhand", "P9", "Eidolon Field 07":
			# These bake several finishes and markings into a single sheet.
			mat.roughness *= 0.95
		_:
			if label.ends_with("Anodized"):
				mat.roughness *= 0.88
			elif label.begins_with("Zenit "):
				mat.metallic *= 0.88
				mat.normal_scale *= 0.94
	return mat

## Never write use-dependent state to an imported resource or a shared override.
## A changed stage only allocates on affected native surfaces. Reverting to zero
## restores the exact original, even after several reloads or a repair.
static func condition(mi: MeshInstance3D, stage: int) -> void:
	if not mi.mesh or stage == mi.get_meta("surface_use", 0):
		return
	mi.set_meta("surface_use", stage)
	var clean: Dictionary = mi.get_meta("clean_surfaces", {})
	for i in mi.mesh.get_surface_count():
		var active := mi.get_active_material(i)
		if active is ShaderMaterial and active.shader == SURFACE:
			mi.set_instance_shader_parameter(&"deposits", stage / 3.0)
			continue
		if not active is StandardMaterial3D or active.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		# P9 combines luminous sight dots and solid surfaces on one sheet.
		if active.emission_enabled and active.resource_name != "P9":
			continue
		if not active.ao_enabled or not active.normal_enabled:
			continue
		if not clean.has(i):
			clean[i] = active
		var original: StandardMaterial3D = clean[i]
		if stage == 0:
			mi.set_surface_override_material(i, original)
			continue
		var used := original.duplicate() as StandardMaterial3D
		var soot := stage / 3.0
		used.albedo_color *= Color.WHITE.lerp(Color(0.80,0.77,0.73),soot)
		used.metallic *= 1.0 - 0.30 * soot
		used.roughness = minf(1.0, used.roughness + 0.17 * soot)
		mi.set_surface_override_material(i, used)
	mi.set_meta("clean_surfaces", clean)

static func apply(instance: MeshInstance3D, generated := false) -> void:
	var source := instance.mesh
	for i in source.get_surface_count():
		var mat := instance.get_active_material(i) as StandardMaterial3D
		if generated:
			var key := (source as ArrayMesh).surface_get_name(i)
			if Mats.DEFS.has(key):
				if not materials.has(key):
					var properties: Array = Mats.DEFS[key]
					var plain := StandardMaterial3D.new()
					plain.resource_name = key
					plain.albedo_color = properties[0]
					plain.roughness = properties[1]
					plain.metallic = properties[2]
					materials[key] = _surface(plain)
				instance.set_surface_override_material(i, materials[key])
				continue
		# Preserve glass, luminous elements and non-glTF texture layouts.
		if not mat or (mat.emission_enabled and mat.resource_name != "P9") or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		if mat.roughness_texture != mat.metallic_texture:
			continue
		if mat.resource_name.contains("Optical") or mat.resource_name.contains("indicator"):
			continue
		if mat.ao_enabled:
			if mat.ao_texture == mat.roughness_texture and mat.normal_enabled:
				var guard: bool = mat.resource_name == "CranshFurniture" and instance.get_meta("slot","") == "handguard"
				var native_key = [mat, "guard"] if guard else mat
				if not materials.has(native_key):
					materials[native_key] = _native(mat, guard)
				instance.set_surface_override_material(i, materials[native_key])
			continue
		# The FMG hinge, stock and grip share a single atlas.
		var region := String(instance.get_meta("finish_region", ""))
		var cache_key = mat if region.is_empty() else [mat, region]
		if not materials.has(cache_key):
			materials[cache_key] = _surface(mat, region)
		instance.set_surface_override_material(i, materials[cache_key])

## Target metal, roughness, blend weight and handling exposure. A zero weight
## keeps mixed atlases authored per texel. These values never touch glass.
const RESPONSE := {
	"satin": Vector4(0.67,0.39,0.57,0.62),
	"steel": Vector4(0.87,0.33,0.72,0.80),
	"polymer": Vector4(0.0,0.59,0.75,0.84),
	"stipple": Vector4(0.0,0.68,0.80,1.0),
	"rubber": Vector4(0.0,0.81,0.94,0.82),
	"enamel": Vector4(0.04,0.51,0.75,0.52),
	"mixed": Vector4(0,0,0,0.53),
}

## The recovered original SLR source uses specular/glossiness. These sheets
## have no authored AO, so red carries the dielectric specular parameter.
## The newer SLR upgrade atlases continue through their native ORM route.
const SLR_SPEC_GLOSS_SHEETS := ["upper_receiver", "lower_receiver", "hand_guard", "magazine",
	"pistol_grip", "buttstock", "barrel", "bolt", "buffer", "charging_handle", "dust_cover",
	"iron_sight", "lower_2", "magpul", "metal", "picatinny_rail"]

static func _surface(src: StandardMaterial3D, region := "") -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE
	mat.set_shader_parameter("patina",preload("res://assets/loot/wear/patina.png"))
	mat.set_shader_parameter("command_shell",src.resource_name=="Overseer")
	mat.resource_name = src.resource_name
	var label := src.resource_name.to_lower()
	var wood := label.contains("wood")
	var palette := label.begins_with("qt_")
	var path := src.albedo_texture.resource_path if src.albedo_texture else ""
	var source_spec_gloss := path.get_base_dir() == "res://assets/weapons/slr" \
			and path.get_file().trim_suffix("_paint.jpg") in SLR_SPEC_GLOSS_SHEETS
	mat.set_shader_parameter("source_spec_gloss", source_spec_gloss)
	var hd_ak := label == "weapon" and "/weapons_hd/ak47/" in path
	mat.set_shader_parameter("hd_ak", hd_ak)
	var family := "mixed"
	var lift := 0.0
	var tint := Color.WHITE
	if hd_ak:
		lift = 0.014
	elif "/fmg9/" in path:
		family = "polymer"
		lift = 0.012
		match region:
			"FoldingGrip": family = "stipple"
			"ChargingHandle", "Trigger": family = "steel"
			"FoldingStock": family = "enamel"
			"Housing": family = "satin"
	elif "/slr/" in path:
		lift = 0.014
		match label:
			"buttstock", "magpul", "magazine": family = "polymer"
			"pistol_grip": family = "stipple"
			"bolt", "barrel", "iron sight", "quick connect", "charging handle": family = "steel"
			"flashlight glass": lift = 0.0
			_: family = "satin"
	elif "/qbz97/" in path:
		family = "stipple" if label == "grip" else "polymer"
		tint = Color(0.62, 0.66, 0.70)
		if label == "magazine":
			family = "enamel"
			tint = Color(0.78, 0.79, 0.80)
		if label in ["barrel","muzzle"]:
			family = "steel"
			tint = Color(0.87, 0.91, 0.95)
	elif "/pmag/" in path or label == "material.001":
		family = "polymer"
		if label == "white":
			# Leave headroom for the moulded ribs under direct daylight.
			tint = Color(0.78, 0.78, 0.76)
	elif label in ["rubber", "brushed", "field enamel", "bone", "redline", "inset"]:
		family = {"rubber":"rubber", "brushed":"steel", "inset":"stipple"}.get(label,"enamel")
		if path.is_empty():
			mat.set_shader_parameter("tube_enamel", label in ["field enamel", "bone", "redline"])
			if label == "redline":
				tint = Color(0.76, 0.82, 0.78)
			elif label == "rubber":
				tint = Color(0.72, 0.75, 0.78)
	elif label in ["m249_diy_2_1", "l115a3", "scope+bar", "m_externals", "m_stock"]:
		lift = 0.009
	elif label in ["ghm9 4k", "qbz", "main", "vzor4"]:
		lift = 0.004
	mat.set_shader_parameter("response_profile", RESPONSE[family])
	mat.set_shader_parameter("toe", lift)
	mat.set_shader_parameter("has_occlusion", label.begins_with("m_") or label in ["m249_diy_2_1","l115a3","scope+bar","vzor4","td_checker"])
	mat.set_shader_parameter("clear_lens", label == "flashlight glass")
	mat.set_shader_parameter("base", src.albedo_color * tint)
	if src.albedo_texture:
		mat.set_shader_parameter("paint", src.albedo_texture)
	if src.roughness_texture:
		mat.set_shader_parameter("orm", src.roughness_texture)
	if src.normal_enabled and src.normal_texture:
		mat.set_shader_parameter("relief", src.normal_texture)
		mat.set_shader_parameter("depth", src.normal_scale)
	mat.set_shader_parameter("wood", wood)
	mat.set_shader_parameter("palette", palette)
	mat.set_shader_parameter("use_color", src.vertex_color_use_as_albedo)
	mat.set_shader_parameter("metal", src.metallic)
	mat.set_shader_parameter("rough", src.roughness)
	return mat
