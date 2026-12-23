extends RefCounted
## The original search bodies and batched shapes belong to the encounter.
## Replace only the matching sedan, delivery van and pickup silhouettes.
const Stock := preload("res://scripts/world/terrain/cove_fittings.gd")
const TYPES := {"car_white":"car_green","car_red":"car_green","car_green":"car_green",
	"car_rust":"car_rust","car_burnt":"car_rust","pickup_truck":"pickup_truck","delivery_van":"delivery_van"}
const TINT := {"car_white":"dddaca","car_red":"8c342e","pickup_truck":"386474"}
const SLOT := {"car_green":0,"car_rust":1,"pickup_truck":2,"delivery_van":3}
var stock = Stock.acquire("fleet")
var parked := {}
var frames := {}
var hosts := {}
var count := 0

func _mesh(kind: String) -> ArrayMesh:
	if parked.has(kind):
		return parked[kind]
	var original: ArrayMesh = Props.entry(kind).mesh
	var id: String = TYPES[kind]
	var fit: Array = stock.fit(id,original.get_aabb())
	var src: ArrayMesh = fit[0]
	frames[kind] = fit[1]
	var mesh := src.duplicate() as ArrayMesh
	mesh.resource_name = "Gulf_"+kind
	for i in src.get_surface_count():
		var m := src.surface_get_material(i)
		var slot := m.resource_name
		if slot=="road_ink":
			var plate := m.duplicate() as StandardMaterial3D
			plate.albedo_texture = preload("res://assets/terrain/blackwater/registration.png")
			plate.uv1_scale = Vector3(.5,4./3.,1.)
			plate.uv1_offset = Vector3((TYPES.keys().find(kind)-SLOT[id])*.125,-1./3.,0.)
			m = plate
		elif slot=="road_oxide":
			var shell := ShaderMaterial.new()
			shell.shader = preload("res://shaders/blackwater_salvage.gdshader")
			for layer in ["paint","oxide","relief","pitting","damage"]:
				shell.set_shader_parameter(layer,m.get_shader_parameter(layer))
			shell.set_shader_parameter("burnt",kind=="car_burnt")
			m = shell
		elif slot=="road_glass" and kind=="car_burnt":
			var soot := m.duplicate() as StandardMaterial3D
			soot.albedo_color = Color("282622",.87)
			soot.roughness = .76
			m = soot
		elif slot in ["road_pine","road_red"] and TINT.has(kind):
			var body := m.duplicate() as ShaderMaterial
			body.set_shader_parameter("tint",Color(TINT[kind]))
			m = body
		mesh.surface_set_material(i,m)
	parked[kind] = mesh
	return mesh

func install(zone: Node3D) -> void:
	for body: Node3D in hosts:
		var view := body.get_child(0) as MeshInstance3D
		view.mesh = _mesh(hosts[body])
		view.transform *= frames[hosts[body]]
		count += 1
	hosts.clear()
	for node in zone.get_children():
		if node is MultiMeshInstance3D and String(node.name).begins_with("Batch_"):
			var kind := String(node.name).trim_prefix("Batch_").rsplit("_",true,2)[0]
			if TYPES.has(kind):
				node.multimesh.mesh = _mesh(kind)
				# Preserve the importer's decimated levels and shadow mesh.
				for i in node.multimesh.instance_count:
					node.multimesh.set_instance_transform(i,node.multimesh.get_instance_transform(i)*frames[kind])
				node.visibility_range_end_margin = 16.
				node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
				count += node.multimesh.instance_count
