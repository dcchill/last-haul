extends RefCounted
## One measured sheet of each finish, shared by the current and streamed
## building batches. Never write into the stock prop or the shared Mats cache.
const COAT := preload("res://shaders/whiteout_precast.gdshader")
const MARKET := "res://assets/terrain/cove/market/"
const TILE := "res://assets/terrain/cove/lunch/marble_tile"
const RESIDENTIAL := ["F01","F02","F03","F05","A01","A02"]
const MEDICAL := ["C00","C02","C04","F04","F06"]
const PLANT := ["B02","D02","H03","H04"]
# PBR set, coverage in metres, surface tint, assembly, relief
const STOCK := {
	"pad":["cracked_concrete_02",4.1,"a1a8af",1,.78],
	"screed":["concrete",2.35,"777d7e",1,.73],
	"oak":["wood_floor_worn",2.68,"b1a292",2,.69],
	"clapboard":["wood",1.85,"886347",3,.82],
	"pine":["wood",1.85,"c79a6b",3,.84],
	"pinewall":["wood",2.2,"d5b98e",4,.75],
	"office":["drywall",1.87,"c8c3ba",4,.78],
	"cladding":["metal_painted",2.25,"99aebc",4,.67],
	"clean":["tile",1.91,"dae3df",4,.55],
	"linen":["fabric_canvas",.48,"b79774",5,.57],
	"teal":["fabric_canvas",.48,"56727a",5,.57],
	"stone":["marble_tile",3.78,"dbd8d0",6,.57],
	"resin":["tile",3.04,"a3b4b5",6,.48],
	"galvanized":["steel",1.13,"94a3ad",7,.58],
	"powder":["metal_painted",1.65,"404e5a",7,.68],
	"alpine":["metal_painted",1.62,"d6e1e0",7,.56],
	"stripe":["metal_painted",1.48,"e68742",7,.74],
	"sealed":["metal_painted",1.27,"40586c",7,.73],
}
const STANDARD := {
	"metal_galv":"galvanized","steel_dark":"powder","metal_white":"alpine",
	"wood_dark":"clapboard","wood":"pine","metal_grey":"galvanized"
}
static var materials := {}

static func _stock(key: String) -> ShaderMaterial:
	if materials.has(key):
		return materials[key]
	var stock: Array = STOCK[key]
	var mat := ShaderMaterial.new()
	mat.shader = COAT
	mat.resource_name = "Borealis "+key
	var root := "res://assets/materials/%s/%s_" % [stock[0],stock[0]]
	var files := ["albedo","normal","orm"]
	var mapped: bool = stock[0] in ["cracked_concrete_02","wood_floor_worn","marble_tile"]
	if mapped:
		root = MARKET+stock[0]+"_"
		files = ["diffuse","nor_gl","arm"]
		if stock[0]=="marble_tile":
			root = TILE
			files = ["","_nor_gl","_arm"]
	for j in files.size():
		mat.set_shader_parameter(["base","relief","pack"][j],load(root+files[j]+".jpg"))
	mat.set_shader_parameter("aggregate",Mats.texture("concrete_stained"))
	mat.set_shader_parameter("span",float(stock[1]))
	mat.set_shader_parameter("tint",Color(stock[2]))
	mat.set_shader_parameter("stock",int(stock[3]))
	mat.set_shader_parameter("strength",float(stock[4]))
	mat.set_shader_parameter("photographic",mapped)
	materials[key] = mat
	return mat

static func cast_panel(host: Node3D) -> ShaderMaterial:
	var mat: ShaderMaterial = _stock("screed").duplicate()
	mat.set_shader_parameter("stock",0)
	mat.set_shader_parameter("extent",host.footprint.size*.5)
	mat.set_shader_parameter("pitch",float(host.decks[0].h))
	mat.set_shader_parameter("tint",Color("b1a18d") if host.code.begins_with("A") else Color("97a4a7"))
	return mat

static func bind(node: MeshInstance3D, mesh: ArrayMesh, code: String, partitions: bool, floor_batch := false) -> void:
	var sealed := code in MEDICAL or code.begins_with("B2-")
	var lodge := code in RESIDENTIAL
	var yard := code in PLANT
	for index in mesh.get_surface_count():
		var key := mesh.surface_get_name(index)
		var model: String = STANDARD.get(key,"")
		match key:
			"concrete_dark":
				model = "pad" if yard or code.left(1) in ["D","G","H"] else "screed"
			"concrete_white","concrete_panel","concrete":
				if partitions:
					model = ("clean" if sealed else ("pinewall" if code in ["F01","F02","F05"] else "office" if lodge else "cladding"))
				elif yard or code.contains("-") or code in ["A00","C00","A03"]:
					model = "screed"
			"paint_orange","metal_blue","metal_black":
				if partitions or floor_batch or yard:
					model = {"paint_orange":"stripe","metal_blue":"sealed","metal_black":"powder"}[key]
			"fabric_tan","fabric_blue":
				if floor_batch:
					model = "linen" if key=="fabric_tan" else "teal"
			"tile","lino":
				model = "stone" if key=="tile" else "resin"
			"wood_floor":
				if floor_batch:
					model = "oak"
		if model!="":
			node.set_surface_override_material(index,_stock(model))
