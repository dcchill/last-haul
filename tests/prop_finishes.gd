extends RefCounted
## Follow the material on the built mesh. Small luminous details and labels may
## keep their own shader, but a solid prop needs a physical surface somewhere.
static func check(t, kind: String, entry: Dictionary) -> void:
	var mesh: ArrayMesh = entry.mesh
	var base := kind.get_slice("#", 0)
	# Check the dedicated vegetation and overlay shaders separately. Their
	# material keys can overlap with furniture (for example, charred wood).
	var natural := TreeModels.is_tree(base) or base in Props.GROUND_PLANTS or base in ["climbing_vines", "contaminated_vegetation", "puddle_overlay"]
	var bindings := PbrRemat.prop_table(PbrRemat.prop_wear(kind))
	var finished := false
	for i in mesh.get_surface_count():
		var key := mesh.surface_get_name(i)
		var mat := mesh.surface_get_material(i)
		if not natural and not entry.has("textured") and bindings.has(key):
			var expected := PbrLib.get_mat(bindings[key],PbrLib.Mapping.OBJECT)
			t.check(mat == expected, "%s lost its %s finish on %s" % [kind,bindings[key],key])
		if mat is ShaderMaterial:
			if mat.shader == Props.Revamp.SHADER:
				for channel in ["albedo_map", "normal_map", "orm_map"]:
					t.check(mat.get_shader_parameter(channel) is Texture2D, "%s missing %s on %s" % [kind, channel, key])
				finished = true
			elif mat.shader in [PbrLib.SHADER,PbrLib.GLASS_SHADER]:
				finished = true
			elif natural:
				if mat.shader == Mats.SURFACE_SHADER:
					t.check(mat.get_shader_parameter("grime_tex") is Texture2D, kind + " needs its grime texture")
					finished = true
				elif mat.shader == Mats.FOLIAGE_SHADER:
					finished = true
				elif base == "puddle_overlay" and mat.shader in [Mats.WATER_SHADER, Mats.FLAT_SHADER]:
					finished = true
		elif entry.has("textured") and mat is BaseMaterial3D and mat.albedo_texture:
			finished = true
	t.check(finished, kind+" needs a mapped physical finish or authored surface detail")
