extends RefCounted
## One set per deposit. The washed stone at a shoulder continues onto the
## embankment, including on unsealed streets and the Ellis service apron.
const BASIN := "res://assets/terrain/bend/"
const STOCK := "res://assets/terrain/cove/woodlot/recovery/"
const ROCK := {
	"bed": BASIN+"sandstone_cracks", "split": STOCK+"rock_face_03",
	"earth": BASIN+"sandy_gravel_02", "bar": BASIN+"red_sand", "grit": STOCK+"stony_dirt_path"
}
const ROAD := {"pavement": STOCK+"worn_asphalt", "earth": ROCK.earth, "grit": ROCK.grit}

static func apply(mat: ShaderMaterial, layers: Dictionary) -> void:
	for key: String in layers:
		var path: String = layers[key]
		mat.set_shader_parameter(key, load(path+"_diffuse.jpg"))
		mat.set_shader_parameter(key+"_n", load(path+"_nor_gl.jpg"))
		mat.set_shader_parameter(key+"_orm", load(path+"_arm.jpg"))
