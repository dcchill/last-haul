extends Node3D
## Detached inspection lot. No raid registry, shared scene, save or kit edits.
const Deployment := preload("runtime.gd")
const Fittings := preload("furnish.gd")
const Canopy := preload("res://scripts/world/terrain/cove_canopy.gd")
const House := preload("res://assets/puas/wharf.glb")
const Program := preload("res://assets/puas/wharf.json")
const PAVEMENT := "res://assets/puas/wharf_grade.res"
const Assembly := preload("res://assets/puas/assembly.json")
const MARKET := "res://assets/terrain/cove/market/"
const SHARED := "res://assets/materials/"
# Shared or market PBR family, tint, metres per tile, relief, exposed metal.
const FINISH := {
	"brick":["brick_wall_001","fff4e6",1.19,1.05,0.],
	"wash":["painted_worn_brick","f8f1e1",1.47,.76,0.],
	"wood":["wood_floor_worn","eae4dd",1.62,.74,0.],
	"paving":["cracked_concrete_02","ebebed",2.23,1.,0.],
	"asphalt":["asphalt_02","e8e3d9",3.,.9,0.],
	"plaster":["drywall","fff5de",1.96,.5,0.],
	"paver":["concrete","b77a5e",.81,.63,0.],
	"umber_stone":["concrete","846557",.87,.64,0.],
	"terra":["concrete","bd9278",.81,.7,0.],
	"redstone":["concrete","bd745d",.97,.84,0.],
	"granite":["concrete","dfcfb6",1.24,.61,0.],
	"walnut":["wood","78492e",1.37,.39,0.],
	"wine":["wood","873632",1.44,.28,0.],
	"umber":["wood","542426",1.15,.36,0.],
	"cast":["metal_painted","303938",.85,.34,0.],
	"pine":["metal_painted","415953",.85,.39,0.],
	"ochre":["metal_painted","c08a38",.67,.46,0.],
	"steel":["steel","a6a89c",.73,.5,.63],
	"gilt":["stainless","e4b363",.57,.3,.6],
	"cream":["metal_painted","f5e6c5",.89,.34,0.],
	"opal":["metal_painted","fff0cf",.61,.19,0.],
	"linen":["fabric_canvas","bbab88",1.06,.54,0.],
	"mat":["fabric_canvas","604839",.61,.87,0.],
	"lot_grit":["leaf_scattered_gravel","cabcac",1.85,.96,0.],
	"soot":["rubber","302a29",.62,.49,0.],
	"roof":["rubber","595857",1.11,.73,0.],
	"soil":["soil","725134",.55,.88,0.],
	"ghost":["drywall","d7c8ab",2.,.73,0.],
}
var _palette := {}
const Library := preload("res://scripts/world/terrain/cove_fittings.gd")
const STREET := [
	["gas_service", -4.502, .964, -11.07, -90.],
	["pipe_switch", -4.502, 1.482, -1.46, -90.],
	["vent", -4.502, 2.74, -8.122, -90.],
	["vent", 4.502, 2.712, -12.73, 90.],
	["service_cooler", -4.659, 4.157, -8.04, -90.],
	["service_cooler", 1.022, 3.36, -14.159, 180.],
	["service_bell", -2.436, 1.311, -14.002, 180.],
	["hours", -1.571, 1.626, -.181, 0.],
]



func _surface(key: String) -> Material:
	if key in _palette:
		return _palette[key]
	var m := StandardMaterial3D.new()
	m.resource_name = key
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_palette[key] = m
	if key == "glass":
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		m.albedo_color = Color(.46,.58,.57,.14)
		m.roughness_texture = preload("res://assets/materials/shared/wear_mask.jpg")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		m.roughness = .49
		return m
	if key not in FINISH:
		push_error("Unresolved PUAS surface " + key)
		return null
	var spec: Array = FINISH[key]
	var local := key in ["brick","wash","wood","paving","asphalt","lot_grit"]
	var stem: String = MARKET+spec[0] if local else SHARED+spec[0]+"/"+spec[0]
	m.albedo_texture = load(stem+("_diffuse.jpg" if local else "_albedo.jpg"))
	m.normal_texture = load(stem+("_nor_gl.jpg" if local else "_normal.jpg"))
	m.roughness_texture = load(stem+("_arm.jpg" if local else "_orm.jpg"))
	if not m.albedo_texture or not m.normal_texture or not m.roughness_texture:
		push_error("Incomplete PUAS PBR family " + stem)
		return null
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.ao_texture = m.roughness_texture
	m.ao_enabled = true
	m.normal_enabled = true
	m.normal_scale = spec[3]
	m.metallic = spec[4]
	m.uv1_scale = Vector3.ONE / float(spec[2])
	m.albedo_color = Color(spec[1])
	if key == "opal":
		m.emission_enabled = true
		m.emission = Color("fff2ca")
		m.emission_energy_multiplier = 2.1
	if key in ["wine", "umber", "cast", "pine", "steel", "gilt", "paver", "terra", "umber_stone", "asphalt", "granite", "paving", "ghost"]:
		var paint := ShaderMaterial.new()
		paint.shader = preload("coating.gdshader")
		paint.resource_name = key
		paint.set_shader_parameter("base",m.albedo_texture)
		paint.set_shader_parameter("relief",m.normal_texture)
		paint.set_shader_parameter("arm",m.roughness_texture)
		paint.set_shader_parameter("tone",m.albedo_color)
		paint.set_shader_parameter("span",spec[2])
		paint.set_shader_parameter("depth",spec[3])
		paint.set_shader_parameter("metal",spec[4])
		paint.set_shader_parameter("iron",key in ["wine","cast","pine"])
		paint.set_shader_parameter("street",key=="asphalt")
		paint.set_shader_parameter("sidewalk",key=="paving")
		paint.set_shader_parameter("painted_sign",key=="ghost")
		paint.set_shader_parameter("wear",preload("res://assets/materials/shared/wear_mask.jpg"))
		_palette[key] = paint
		return paint
	return m


func _assemble(site: Node3D, assembly: Dictionary) -> bool:
	var shell := Node3D.new()
	shell.name = "Shell"
	site.add_child(shell)
	var geo := House.instantiate()
	var expected: Array = assembly.groups.duplicate()
	for part: MeshInstance3D in geo.find_children("*","MeshInstance3D",true,false):
		if str(part.name) not in expected:
			geo.free()
			return false
		expected.erase(str(part.name))
		var instance := MeshInstance3D.new()
		instance.name = part.name
		instance.mesh = part.mesh.duplicate()
		instance.transform = part.transform
		if part.name == &"Shell":
			shell.add_child(instance)
		else:
			site.add_child(instance)
		for i in instance.mesh.get_surface_count():
			var surface := _surface(instance.mesh.surface_get_material(i).resource_name)
			if not surface:
				geo.free()
				return false
			instance.mesh.surface_set_material(i, surface)
		if part.name in [&"Glazing", &"Letterpress"]:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	geo.free()
	if expected:
		push_error("Missing assemblies " + str(expected))
		return false
	var bodies := {}
	for row: Array in assembly.solids:
		if row[0] not in bodies:
			var body := StaticBody3D.new()
			body.name = "Solid_" + row[0]
			body.set_meta("surface",row[0])
			bodies[row[0]] = body
			site.add_child(body)
		var shape := CollisionShape3D.new()
		var block := BoxShape3D.new()
		block.size = Deployment.point(row[2])
		shape.shape = block
		var axes: Array = row[3]
		shape.transform = Transform3D(Basis(Deployment.point(axes[0]),Deployment.point(axes[1]),
			Deployment.point(axes[2])),Deployment.point(row[1]))
		bodies[row[0]].add_child(shape)
	var merchants = Library.acquire("merchants")
	for row: Array in STREET:
		var module := MeshInstance3D.new()
		module.mesh = merchants.meshes.get(row[0])
		if not module.mesh:
			module.free()
			return false
		module.position = Vector3(row[1],row[2],row[3])
		module.rotation.y = deg_to_rad(row[4])
		site.add_child(module)
	var plants = Library.acquire("valley_props")
	for point in [Vector3(-5.83,-.02,2.74),Vector3(5.62,-.02,2.19),Vector3(5.78,-.02,2.87),
			Vector3(-4.67,-.035,-10.7), Vector3(-4.6,-.03,-5.32), Vector3(3.75,-.04,-14.26),
			Vector3(4.59,-.03,-.84),Vector3(-4.58,-.035,-5.69),Vector3(-4.742,-.038,-11.19)]:
		var weeds := MeshInstance3D.new()
		weeds.mesh = plants.meshes["foundation_broadleaf_weeds" if point.x<5.7 else "dry_grass_tufts"]
		weeds.position = point
		weeds.scale = Vector3.ONE*(.52+.29*absf(sin(point.z*3.9)))
		weeds.rotation.y = point.z*3.6
		site.add_child(weeds)
	# Established street trees and the slower-growing pair by receiving.
	var bank := {"trees":[], "meshes":{}, "palette":{}}
	Canopy.install(bank, 125, 200)
	for side in [-1,1]:
		var tree := MeshInstance3D.new()
		tree.mesh = bank.meshes["pasture_maple" if side<0 else "forked_maple"]
		tree.position = Vector3(5.47*side,-.051,2.566)
		tree.rotation.y = side*1.61
		tree.scale = Vector3.ONE*(.59 if side<0 else .63)
		site.add_child(tree)
	for pos in [Vector3(-5.26,.281,-17.82),Vector3(5.617,.281,-14.82)]:
		var young := MeshInstance3D.new()
		young.mesh = bank.meshes["forked_maple"]
		young.position = pos
		young.scale = Vector3.ONE*(.416 if pos.x<0 else .323)
		young.rotation.y = signf(pos.x)*1.86
		site.add_child(young)
		for i in 3:
			var herb := MeshInstance3D.new()
			herb.mesh = plants.meshes["foundation_broadleaf_weeds"]
			herb.position = pos+Vector3(sin(i*2.32)*.35,.029,cos(i*2.32)*.33)
			herb.rotation.y = pos.x+2.32*i
			herb.scale = Vector3.ONE*(.83-.16*i)
			site.add_child(herb)
	for place in [Vector3(0,2.83,-.634), Vector3(-1.55,2.53,-14.57)]:
		var lamp := OmniLight3D.new()
		lamp.position = place
		lamp.light_color = Color("ffe7c1")
		lamp.light_energy = .97
		lamp.light_size = .17
		lamp.omni_range = 4.3
		lamp.omni_attenuation = .89
		lamp.shadow_enabled = true
		site.add_child(lamp)
	var vehicle := MeshInstance3D.new()
	vehicle.mesh = Library.acquire("fleet").meshes.get("delivery_van")
	if not vehicle.mesh:
		vehicle.free()
		return false
	vehicle.name = "RearDispatch"
	vehicle.position = Vector3(2.88,-.03,-17.47)
	site.add_child(vehicle)
	return _install_grade(site, assembly.geometry_sha256)


func _install_grade(site: Node3D, revision: String) -> bool:
	var pavement := site.get_node("Grade") as MeshInstance3D
	var shape: ConcavePolygonShape3D
	if "puas-bake" in OS.get_cmdline_user_args():
		shape = pavement.mesh.create_trimesh_shape()
		shape.set_meta("geometry",revision)
		shape.backface_collision = true
		if ResourceSaver.save(shape,PAVEMENT,ResourceSaver.FLAG_COMPRESS) != OK:
			return false
	else:
		shape = load(PAVEMENT) as ConcavePolygonShape3D
		if not shape or shape.get_meta("geometry","") != revision:
			push_error("Missing or stale pavement. Run -- puas-bake after importing.")
			return false
	var body := StaticBody3D.new()
	body.name = "Pavement"
	body.set_meta("surface","concrete")
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	site.add_child(body)
	return true


func _current() -> bool:
	# Development scene only. Refuse stale plans, source changes or an old mesh.
	var receipt: Dictionary = Assembly.data
	var hashes: Dictionary = receipt.inputs.duplicate()
	hashes["assets/puas/wharf.glb"] = receipt.geometry_sha256
	hashes["assets/puas/wharf.json"] = receipt.manifest_sha256
	for path: String in hashes:
		if FileAccess.get_sha256("res://"+path) != hashes[path]:
			push_error("Recompile the wharf after changing " + path)
			return false
	return true


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var capture := "puas-capture" in args
	if capture:
		Game.settings.merge(Graphics.PRESETS.Low if "low" in args else Graphics.PRESETS.High, true)
		Game.settings.show_fps = false
		ScreenFx.apply()
		get_window().mode = Window.MODE_WINDOWED
		get_window().position = Vector2i(-5000,-5000)
	var site := Node3D.new()
	var plan: Dictionary = Program.data
	site.name = plan.id
	if plan.fixture or not plan.review_only or not _current() or not _assemble(site, Assembly.data) or not Fittings.build(site, plan):
		push_error("Rejected wharf assembly. Inspect the PUAS plan and rebuild.")
		site.free()
		get_tree().quit(1)
		return
	if "puas-bake" in args:
		add_child(site)
		var success := Deployment.bake_detail(site, plan)
		print("PUAS BAKE ", success)
		get_tree().quit(0 if success else 1)
		return
	var raid := Deployment.new()
	raid.prepare(site, plan)
	add_child(raid)
	if capture:
		await raid.ready_to_play
		raid.inspection_mode()
		await load("res://scripts/world/puas/capture.gd").new().run(raid)
		# Dismount this session and let the audio thread retire its weather
		# voices before quitting, including under the dummy capture driver.
		raid.queue_free()
		await get_tree().create_timer(.25).timeout
		get_tree().quit()
