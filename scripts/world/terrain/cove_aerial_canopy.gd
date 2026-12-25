extends RefCounted
## A cheap overhead tier for pilots and elevated survey views. The source
## textures are bakes of the five actual regional trees, not new placements.
const ROOT := "res://assets/terrain/cove/canopy/"
const SIZES := preload(ROOT+"aerial_sizes.json")
const SHADER := preload("res://shaders/cove_aerial_canopy.gdshader")


static func mesh_for(species: String) -> Mesh:
	var size: Array = SIZES.data[species]
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE*size[0]
	plane.center_offset = Vector3(0,size[1],0)
	var finish := ShaderMaterial.new()
	finish.shader = SHADER
	finish.set_shader_parameter("crown",load(ROOT+species+"_top.png"))
	finish.set_shader_parameter("cloud_field",ZoneOutdoor._clouds())
	plane.material = finish
	return plane
