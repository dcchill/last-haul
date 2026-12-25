@tool
extends Node
## One binder per zone. No process loop or physics objects. All transforms and
## shell attributes were built offline. Preserve the original material bindings.
const Profiles = preload("profiles.gd")
const FINISH = preload("weather.gdshaderinc")
const RELIEF = preload("library/relief.png")
const NORMALS = preload("library/relief_n.png")
const ALLOWED := ["surface.gdshader","pbr.gdshader","flat.gdshader","whiteout_skin.gdshader","whiteout_precast.gdshader","standard.gdshader","cove_weathered_surface.gdshader"]
const DECALS := {"soot":"scorch","water":"streaks","runoff":"drips","repairs":"grime_patch"}
const CHANNELS := ["ped_a","ped_b","ped_c","ped_d","ped_e","ped_f"]
var changes := []
var extras := []
var shaders := {}
var materials := {}
var quality := 0
var thermal
var weather := Vector3.ZERO
var warnings := []
var library: Resource
var mask_table: Texture2D
var debug_mask := 0
var receivers := {}
var sectors := {}

func install(zone: Node, bundle: Resource, tier: int, climate=null) -> bool:
	if not bundle or bundle.get_meta("version",0)!=2 or tier<=0 or not changes.is_empty() or not sectors.is_empty():
		return false
	warnings.clear()
	mask_table = bundle.get_meta("atlas") if bundle.has_meta("atlas") else null
	quality = tier
	var items: Dictionary = bundle.get_meta("items")
	for path in items:
		var host := zone.get_node_or_null(NodePath(path)) as Node3D
		if not host:
			warnings.append("Missing "+path)
			continue
		var item: Dictionary = items[path]
		if item.get("streamed",false) and host.has_signal("sector_loaded"):
			var listener := attach.bind(item)
			sectors[host] = listener
			host.sector_loaded.connect(listener)
			host.sector_unloading.connect(unload)
			if host.scenery:
				attach(host.scenery,item)
		else:
			attach(host,item)
	thermal = climate
	if changes.is_empty() and sectors.is_empty():
		rollback()
		return false
	if thermal:
		thermal.ticked.connect(advance)
	return true

func attach(host: Node3D, item: Dictionary) -> void:
	var targets := []
	for part in item.surfaces:
		var mi: MeshInstance3D
		if part.path.begins_with(":"):
			for node in host.get_children():
				if node.get_meta("peds_slot","")==part.path.substr(1):
					mi = node
					break
		else:
			mi = host.get_node_or_null(NodePath(part.path)) as MeshInstance3D
		if not mi or not mi.mesh or mi.mesh.get_surface_count()!=part.families.size() or not mi.mesh.get_aabb().is_equal_approx(part.bounds):
			warnings.append("Stale shell "+str(host.name)+"/"+part.path)
			return
		if mi.mesh is ArrayMesh:
			for surface in part.families.size():
				var live: String = mi.mesh.surface_get_name(surface)
				var baked: String = part.mesh.surface_get_name(surface)
				# Whiteout room lights change color with facility state. Keep
				# their live material without invalidating the unchanged shell.
				var lights := ["light_cool","light_warm"]
				if live!=baked and not (live in lights and baked in lights and part.families[surface]<0):
					warnings.append("Changed material slot "+str(host.name)+"/"+part.path)
					return
		targets.append(mi)
	for i in targets.size():
		bind(targets[i],item.surfaces[i],item)
	receivers[host] = targets
	dress(host,item.details,item.decal_limit)

func unload(host: Node3D) -> void:
	# The owning sector frees its shell and all visual children together.
	changes = changes.filter(func(record): return not host.is_ancestor_of(record.node))
	extras = extras.filter(func(node): return not host.is_ancestor_of(node))
	receivers.erase(host)

func bind(mi: MeshInstance3D, part: Dictionary, item: Dictionary) -> void:
	var overrides := []
	var replacements := []
	for i in part.families.size():
		var src := mi.get_active_material(i)
		overrides.append(mi.get_surface_override_material(i))
		var mat: Material = src
		if src and part.families[i]>=0:
			mat = variant(src,part.families[i])
		replacements.append(mat)
	var saved := {}
	for k in CHANNELS+["ped_state","ped_region","ped_hit"]:
		saved[k] = mi.get_instance_shader_parameter(k)
	if Engine.is_editor_hint():
		# Never edit a property that the scene serializer can persist. Only the
		# rendering server hides the source for the lifetime of this preview.
		var preview := MeshInstance3D.new()
		preview.gi_mode = mi.gi_mode
		preview.layers = mi.layers
		preview.cast_shadow = mi.cast_shadow
		mi.add_child(preview)
		RenderingServer.instance_set_visible(mi.get_instance(),false)
		changes.append({"node":mi,"preview":preview})
		mi = preview
	else:
		changes.append({"node":mi,"original":mi.mesh,"overrides":overrides,"params":saved,"global":mi.material_override})
	mi.material_override = null
	mi.mesh = part.mesh
	for i in replacements.size():
		mi.set_surface_override_material(i,replacements[i])
	for i in CHANNELS.size():
		var v := Vector4.ZERO
		for j in 4:
			v[j] = item.weights[Profiles.LAYERS[i*4+j]]
		mi.set_instance_shader_parameter(CHANNELS[i],v)
	mi.set_instance_shader_parameter("ped_state",Vector4((item.salt%10000)*.001,item.usage,item.climate,item.wind))
	mi.set_instance_shader_parameter("ped_region",Vector4(item.get("offset",0),item.masks.size(),0,0))

func variant(src: Material, family: int) -> Material:
	var key := [src,family]
	if materials.has(key):
		return materials[key]
	var mat: ShaderMaterial
	if src is ShaderMaterial:
		mat = src.duplicate()
	elif src is StandardMaterial3D and src.transparency==0 and not src.emission_enabled:
		mat = ShaderMaterial.new()
		mat.shader = preload("standard.gdshader")
		var values := {"base_tex":src.albedo_texture,"base_color":src.albedo_color,"base_normal":src.normal_texture,
			"base_orm":src.roughness_texture,"base_depth":src.normal_scale if src.normal_enabled else 0.0,
			"base_rough":src.roughness,"base_metal":src.metallic,"base_scale":src.uv1_scale,
			"base_tri":src.uv1_triplanar,"base_ao":src.ao_enabled,"base_colors":src.vertex_color_use_as_albedo,
			"base_detail":src.detail_enabled,"base_stain":src.detail_albedo,"base_mix":src.detail_mask}
		for k in values:
			mat.set_shader_parameter(k,values[k])
	else:
		return src
	var shader := mat.shader
	if shader and shader.resource_path=="res://shaders/whiteout_ledge.gdshader":
		# Already controlled by Terrain.accumulate(), including during snowstorms.
		return src
	if not shader or not shader.resource_path.get_file() in ALLOWED:
		warnings.append("Unsupported material "+src.resource_name)
		return src
	if not shaders.has(shader):
		# The supported project shaders each end with fragment(). Share their
		# source exactly up to the final PBR outputs and preserve existing maps.
		var code := shader.code
		var start := code.find("void vertex()")
		var tail := code.rfind("}")
		if start<0 or tail<code.find("void fragment()"):
			return src
		var hook := """
	ped_p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	ped_n = MODEL_NORMAL_MATRIX*NORMAL;
	ped_edges = CUSTOM0;
	ped_context = CUSTOM1;
	ped_local = CUSTOM2;
	ped_source = CUSTOM3;
"""
		var call := """
	ped_finish(VERTEX,mat3(INV_VIEW_MATRIX),ALBEDO,ROUGHNESS,METALLIC,AO,NORMAL);
"""
		if not "AO =" in code:
			call = "\n AO = 1.;\n"+call
		if not "METALLIC =" in code:
			call = "\n METALLIC = 0.;\n"+call
		var combined := Shader.new()
		var header := ("\n#define PEDS_LOW\n" if quality==1 else "\n")+FINISH.code+"\n"
		combined.code = code.insert(tail,call).insert(code.find("{",start)+1,hook).insert(start,header)
		shaders[shader] = combined
	mat.shader = shaders[shader]
	mat.set_shader_parameter("ped_relief",RELIEF)
	mat.set_shader_parameter("ped_normal",NORMALS)
	mat.set_shader_parameter("ped_family",family)
	var wet := weather
	wet.x = pow(wet.x,1.75 if family==2 else .72)
	mat.set_shader_parameter("ped_weather",wet)
	mat.set_shader_parameter("ped_shapes",mask_table)
	mat.set_shader_parameter("ped_debug",debug_mask)
	materials[key] = mat
	return mat

func dress(host: Node3D, details: Array, budget: int) -> void:
	var batches := {}
	var limit := maxi(1,budget/3) if quality==1 else budget
	for entry in details:
		var kind: String = entry.kind
		var p: Vector3 = entry.point
		var n: Vector3 = entry.normal
		var up := Vector3.UP if absf(n.y)<.92 else Vector3.RIGHT
		var x := up.cross(n).normalized()
		var basis := Basis(x,n.cross(x),n)
		if kind in DECALS:
			if limit<=0:
				continue
			var decal := Decal.new()
			decal.texture_albedo = load("res://assets/textures/decals/"+DECALS[kind]+".png")
			decal.modulate = {"soot":Color(.13,.1,.08,.58),"runoff":Color(.49,.19,.06,.53),
				"water":Color(.32,.27,.21,.46),"repairs":Color(.63,.59,.5,.54)}[kind]
			decal.size = Vector3(.21,.024,.21 if kind=="repairs" else .33)
			decal.transform = Transform3D(Basis(x,n,-basis.y),p)
			decal.normal_fade = .8
			decal.distance_fade_enabled = true
			decal.distance_fade_begin = 13 if quality==1 else 26
			decal.distance_fade_length = 5
			decal.cull_mask = 1
			host.add_child(decal)
			extras.append(decal)
			limit -= 1
			continue
		if quality==1:
			continue
		if not library:
			library = load("res://addons/peds/library/details.res")
		var cell := Vector3i((p/12).floor())
		var key := [kind+str(entry.variant),cell]
		if not batches.has(key):
			batches[key] = []
		batches[key].append(Transform3D(basis,p))
	for key in batches:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = library.get_meta("meshes")[key[0]]
		mm.instance_count = batches[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,batches[key][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.visibility_range_end = 29
		node.visibility_range_end_margin = 6
		node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		host.add_child(node)
		extras.append(node)

func advance(dt: float) -> void:
	weather_step(dt,thermal.state.rain,thermal.state.snow,thermal.state.ambient_c,thermal.state.humidity)

## Cosmetic response only. Existing hit resolution retains ownership of damage.
func impact(body: Node, at: Vector3) -> void:
	while body and not receivers.has(body):
		body = body.get_parent()
	if body:
		for mi in receivers[body]:
			if is_instance_valid(mi):
				mi.set_instance_shader_parameter("ped_hit",Vector4(at.x,at.y,at.z,1))

func weather_step(dt: float, rain: float, snow: float, temp: float, humidity: float) -> void:
	var last := weather
	var dry := dt*(1.3-humidity)*clampf(.5+temp*.03,.12,2.)/85.
	weather.x = clampf(weather.x+rain*dt*.12-dry,0,1)
	weather.y = clampf(weather.y+snow*dt*.014-maxf(temp,0)*dt*.001,0,1)
	weather.z = move_toward(weather.z,humidity if temp<0 else 0.,dt*.012)
	if weather.is_equal_approx(last):
		return
	for key in materials:
		var v := weather
		v.x = pow(v.x,1.75 if key[1]==2 else .72)
		materials[key].set_shader_parameter("ped_weather",v)

func rollback() -> void:
	for sector in sectors:
		if is_instance_valid(sector):
			sector.sector_loaded.disconnect(sectors[sector])
			sector.sector_unloading.disconnect(unload)
	sectors.clear()
	if is_instance_valid(thermal) and thermal.ticked.is_connected(advance):
		thermal.ticked.disconnect(advance)
	for record in changes:
		var mi = record.node
		if is_instance_valid(mi):
			if record.has("preview"):
				if is_instance_valid(record.preview):
					record.preview.free()
				RenderingServer.instance_set_visible(mi.get_instance(),mi.is_visible_in_tree())
				continue
			mi.mesh = record.original
			mi.material_override = record.global
			for i in record.overrides.size():
				mi.set_surface_override_material(i,record.overrides[i])
			for k in record.params:
				mi.set_instance_shader_parameter(k,record.params[k])
	for node in extras:
		if is_instance_valid(node):
			node.free()
	changes.clear()
	extras.clear()
	shaders.clear()
	materials.clear()
	receivers.clear()
	mask_table = null
	thermal = null
	weather = Vector3.ZERO
