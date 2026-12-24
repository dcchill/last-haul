extends Node3D
## Surveyed buildings in the standalone downtown deployment.
const Streets := preload("streets.gd")
const Layout := preload("runtime.gd")
const Palette := preload("wharf.gd")
const Interior := preload("city_furnish.gd")
const Kits := preload("res://scripts/world/terrain/cove_fittings.gd")
const PATH := "res://assets/puas/downtown/"
const REGISTER := preload("res://data/puas/richmond/stage.json")
var buildings := {}
var _lod: Node
var _cells: Node
var _cache := "city-cache" in OS.get_cmdline_user_args()
var _finishes := {}


func _surface(key: String, library: Node3D) -> Material:
	if key in _finishes:
		return _finishes[key]
	var material: Material
	match key:
		"stucco":
			var coat := ShaderMaterial.new()
			coat.shader = preload("render.gdshader")
			coat.set_shader_parameter("wear",preload("res://assets/materials/shared/wear_mask.jpg"))
			for layer: String in ["brick","wash"]:
				var source: StandardMaterial3D = library._surface(layer)
				coat.set_shader_parameter(layer,source.albedo_texture)
				coat.set_shader_parameter(layer+"_normal",source.normal_texture)
				coat.set_shader_parameter(layer+"_arm",source.roughness_texture)
			material = coat
		"tile","checkers":
			var tile := ShaderMaterial.new()
			tile.shader = preload("market_floor.gdshader")
			tile.set_shader_parameter("checker",key=="checkers")
			tile.set_shader_parameter("tile",preload("res://assets/materials/tile/tile_albedo.jpg"))
			tile.set_shader_parameter("relief",preload("res://assets/materials/tile/tile_normal.jpg"))
			tile.set_shader_parameter("arm",preload("res://assets/materials/tile/tile_orm.jpg"))
			tile.set_shader_parameter("wear",preload("res://assets/materials/shared/wear_mask.jpg"))
			material = tile
		"awning","linen":
			var sail: StandardMaterial3D = library._surface("linen").duplicate()
			sail.cull_mode = BaseMaterial3D.CULL_DISABLED
			sail.albedo_color = Color("914133") if key == "awning" else Color("eadcbf")
			material = sail
		_:
			material = library._surface(key)
	if material:
		material.resource_name = key
		_finishes[key] = material
	return material


func _skin(geo: Node3D, host: Node3D, spec: Dictionary, library: Node3D, brick: Material = null) -> bool:
	var shell := Node3D.new()
	shell.name = "Shell"
	host.add_child(shell)
	var expected: Array = spec.groups.duplicate()
	for part: MeshInstance3D in geo.find_children("*","MeshInstance3D",true,false):
		if str(part.name) not in expected:
			return false
		expected.erase(str(part.name))
		var child := MeshInstance3D.new()
		child.name = part.name
		child.mesh = part.mesh.duplicate()
		child.transform = part.transform
		(shell if part.name == &"Shell" else host).add_child(child)
		for i in child.mesh.get_surface_count():
			var key := child.mesh.surface_get_material(i).resource_name
			var mat := brick if key == "brick" and brick else _surface(key,library)
			if not mat:
				return false
			child.mesh.surface_set_material(i,mat)
		if part.name in [&"Glazing",&"Letterpress"]:
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif part.name == &"Shade":
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	return expected.is_empty()


func _physics(host: Node3D, spec: Dictionary) -> void:
	var bodies := {}
	for row: Array in spec.solids:
		if row[0] not in bodies:
			var body := StaticBody3D.new()
			body.name = "Solid_" + row[0]
			body.set_meta("surface",row[0])
			bodies[row[0]] = body
			host.add_child(body)
		var shape := CollisionShape3D.new()
		var block := BoxShape3D.new()
		block.size = Layout.point(row[2])
		shape.shape = block
		var axes: Array = row[3]
		shape.transform = Transform3D(Basis(Layout.point(axes[0]),Layout.point(axes[1]),
			Layout.point(axes[2])),Layout.point(row[1]))
		bodies[row[0]].add_child(shape)


func _frontage(host: Node3D, items: Array) -> bool:
	var forest := {"trees":[], "meshes":{}, "palette":{}}
	preload("res://scripts/world/terrain/cove_canopy.gd").install(forest,132.,280.)
	var plants = preload("city_finish.gd").valley()
	var fleet = Kits.acquire("fleet")
	for row: Dictionary in items:
		var p := Layout.point(row.at)
		var axes := Basis(Vector3.UP,deg_to_rad(row.yaw))
		var models := []
		var scale: float = row.scale
		match row.kind:
			"forked_maple","pasture_maple":
				models.append(forest.meshes[row.kind])
				models.append(forest.meshes[row.kind+"_far"])
				p.y -= .046
			"car_rust","delivery_van":
				models.append(fleet.meshes[row.kind])
				axes *= Basis(Vector3.BACK,atan(row.slopes[0])) * Basis(Vector3.RIGHT,-atan(row.slopes[1]))
			"weeds","grass":
				models.append(plants.meshes["dry_grass_tufts" if row.kind == "grass" else "foundation_broadleaf_weeds"])
				p.y -= .028
			"lamp":
				var light := OmniLight3D.new()
				light.position = p + Vector3.UP*4.491
				light.light_color = Color("ffdfac")
				light.light_energy = 2.3
				light.light_size = .276
				light.omni_range = 7.9
				light.omni_attenuation = .78
				light.distance_fade_enabled = true
				light.distance_fade_begin = 76
				host.add_child(light)
			"hoop","bin","hydrant":
				continue
			_:
				return false
		for mesh: Mesh in models:
			if not mesh:
				return false
			var part := MeshInstance3D.new()
			part.mesh = mesh
			part.transform = Transform3D(axes.scaled(Vector3.ONE*scale),p)
			host.add_child(part)
	return true


func _market(host: Node3D) -> bool:
	var kit = Kits.acquire("merchants")
	for row: Array in [["gas_service",7.208,.986,-14.241,90],
			["vent",7.211,2.821,-14.381,90],["service_bell",7.209,1.424,-11.247,90],
			["pipe_switch",7.209,1.547,-9.928,90]]:
		var child := MeshInstance3D.new()
		child.mesh = kit.meshes.get(row[0])
		if not child.mesh:
			child.free()
			return false
		child.position = Vector3(row[1],row[2],row[3])
		child.rotation.y = deg_to_rad(row[4])
		host.add_child(child)
	for p in [Vector3(7.47,2.648,-12.32), Vector3(1.15,2.42,.237)]:
		var lamp := OmniLight3D.new()
		lamp.position = p
		lamp.light_color = Color("ffdbab")
		lamp.light_energy = 1.19
		lamp.light_size = .13
		lamp.omni_range = 4.36
		lamp.shadow_enabled = true
		host.add_child(lamp)
	return true


func _place(id: String, library: Node3D, eastern: bool, placement: Array = [], brick: Material = null) -> bool:
	var model := PATH+id
	var stem := PATH+"east/"+id if id.begins_with("east_") and ResourceLoader.exists(PATH+"east/"+id+".json") else model
	var plan: Dictionary = load(stem+".json").data
	var spec: Dictionary = load(stem+".assembly.json").data
	if id != plan.id or id in buildings or plan.fixture or plan.site.fixture:
		return false
	if OS.has_feature("editor") and (FileAccess.get_sha256(model+".glb") != spec.geometry_sha256 \
			or FileAccess.get_sha256(stem+".json") != spec.manifest_sha256):
		push_error("Stale city asset at " + id)
		return false
	var host := Node3D.new()
	host.name = id
	if eastern:
		preload("city_history.gd").assign(host,plan)
	# Register cells and fittings in their final frame the first time.
	host.position = Layout.point(plan.origin if placement.is_empty() else placement)
	host.rotation.y = deg_to_rad(plan.yaw if placement.is_empty() else placement[3])
	add_child(host)
	var ok: bool
	if _lod:
		ok = _lod.offer(host,plan,spec,library)
	else:
		var geo: Node3D = load(model+".glb").instantiate()
		ok = _skin(geo,host,spec,library,brick)
		geo.free()
	if not ok:
		return false
	_physics(host,spec)
	for socket: Array in plan.get("lamps",[]):
		var light := OmniLight3D.new()
		light.position = Layout.point(socket)
		light.light_color = Color("ffdcad")
		light.light_energy = 1.65
		light.light_size = .123
		light.omni_range = 4.15
		light.shadow_enabled = true
		host.add_child(light)
	if id == "main_1787":
		for p in [Vector3(3.553,2.48,-3.373),Vector3(3.553,3.98,-5.741),
				Vector3(3.553,5.49,-8.119), Vector3(-3.36,2.983,.42)]:
			var lamp := OmniLight3D.new()
			lamp.position = p
			lamp.light_color = Color("ffdcad")
			lamp.light_energy = 1.672
			lamp.light_size = .127
			lamp.omni_range = 4.66
			lamp.shadow_enabled = true
			host.add_child(lamp)
	if id == "main_1785":
		for place in [Vector3(-4.48,2.493,-2.624), Vector3(-4.48,3.883,-4.834),
				Vector3(-4.48,5.273,-7.044), Vector3(.85,2.768,.608)]:
			var light := OmniLight3D.new()
			light.position = place
			light.light_color = Color("fcdcb4")
			light.omni_range = 4.03
			light.light_size = .128
			light.light_energy = 1.72
			light.shadow_enabled = true
			host.add_child(light)
	if id == "main_1801" and not _market(host):
		return false
	if plan.has("streetscape") and not _frontage(host,plan.streetscape):
		return false
	if plan.access != "inaccessible":
		if _cells:
			if not _cells.call("register",host,plan):
				return false
		elif not Interior.build(host,plan):
			return false
		elif _cache and not load("res://scripts/world/puas/city_cells.gd").write(host,plan):
			return false
		if "city-plain-floors" not in OS.get_cmdline_user_args():
			var contacts = preload("city_ground.gd")
			if "city-bake" in OS.get_cmdline_user_args() and "city-routes-only" not in OS.get_cmdline_user_args():
				if not contacts.new().bake(host,plan):
					return false
			elif not contacts.install(host,plan):
				return false
	buildings[id] = {"host":host,"plan":plan}
	return true


func install(properties: Array = REGISTER.data.properties, damaged := false) -> bool:
	if get_child_count() or not is_inside_tree():
		return false
	var args := OS.get_cmdline_user_args()
	if "city-lod" in args and ("city-stream" not in args or "city-bake" in args or not OS.has_feature("editor")):
		push_error("Use city-lod alongside city-stream in a local play or review session")
		return false
	if "city-stream" in args and "city-bake" not in args:
		if _cache:
			return false
		if "city-lod" in args:
			_lod = load("res://scripts/world/puas/city_lod.gd").new()
			_lod.name = "ExteriorCells"
			add_child(_lod)
		_cells = load("res://scripts/world/puas/city_cells.gd").new()
		_cells.name = "ShopCells"
		add_child(_cells)
	var streets := preload("east_streets.gd").new() if damaged else Streets.new()
	streets.name = "Streets"
	add_child(streets)
	if not streets.install():
		return false
	var library := Palette.new()
	for id: String in properties:
		if not _place(id,library,damaged):
			push_error("Failed installation at " + id)
			library.free()
			return false
	library.free()
	return true
