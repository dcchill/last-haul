extends RefCounted
## All eight outfits share a skin and rest skeleton. Keep only the selected
## MeshInstance in each proxy. Imported meshes, LOD indices and PBR finishes
## remain shared across all members.
const FINISH := preload("res://shaders/drifter.gdshader")
static var library := {}
static var finishes := {}

static func prepare(model: Node3D) -> void:
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var key := String(mesh.name)
		if not library.has(key):
			library[key] = mesh.mesh
			for s in mesh.mesh.get_surface_count():
				var mat := mesh.mesh.surface_get_material(s) as StandardMaterial3D
				if mat==null:
					continue
				if not finishes.has(mat.resource_name):
					var finish := ShaderMaterial.new()
					finish.shader = FINISH
					finish.set_shader_parameter("skin",mat.resource_name=="Skin")
					if mat.albedo_texture:
						finish.set_shader_parameter("painted",true)
						finish.set_shader_parameter("fabric",mat.albedo_texture)
					finishes[mat.resource_name] = finish
				mesh.mesh.surface_set_material(s,finishes[mat.resource_name])
		if key!="D0":
			mesh.free()

static func dress(mesh: MeshInstance3D, job: int, seed_value: int) -> void:
	mesh.mesh = library["D%d"%(job*2+(seed_value&1))]
	mesh.set_instance_shader_parameter("wear",Vector4((seed_value%41)/40.0,((seed_value>>4)%59)/58.0,.25+.36*((seed_value>>3)%3),-1 if seed_value&16 else 1))
	mesh.set_instance_shader_parameter("impact",Vector3(0,-3,0))
	mesh.set_instance_shader_parameter("trauma",Vector4.ZERO)
