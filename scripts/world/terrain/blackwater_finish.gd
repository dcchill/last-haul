extends RefCounted
## Only Blackwater's fixed shells. Keep the surface names and baked UVs for
## PEDS, collision and editor operations. Never change the shared mesh.
const Boards := preload("res://scripts/world/regional/boards.gd")
const COVE := "res://assets/terrain/cove/"
const COLOR := {
	"blue":"528690","green":"728465","yellow":"dcc396","grey":"d6c8ab","white":"ebddc5",
	"red":"a94e38","bare":"91785c","dark":"594433"
}
# Stock, paint in daylight, repeat in metres, roughness gain, normal gain.
const FINISH := {
	"deck":["wood_floor_worn","b7cde3",1.72,.94,.67],
	"public":["marble_tile","e9e0ca",2.88,.9,.67],
	"brick":["painted_worn_brick","b26745",1.33,.98,.91],
	"wash":["painted_worn_brick","e3e0cf",1.47,.97,.93],
	"pier":["cracked_concrete_02","acafa4",2.35,.97,.64],
	"slab":["cracked_concrete_02","929390",3.42,.98,.53],
	"shell":["concrete","cecab8",2.7,.95,.48],
	"oxide":["concrete","887f6b",2.32,1.,.61],
	"paper":["drywall","fff4df",1.18,.93,.31],
	"lime":["drywall","e4dcbe",1.89,.95,.52],
	"mint":["drywall","bfd6c9",1.85,.96,.43],
	"tile":["tile","f1e6d9",1.42,.83,.76],
	"pool":["tile","86b4a7",1.22,.8,.91],
	"floor":["tile","ccbda4",2.45,.86,.71],
	"runner":["fabric","904738",.92,.98,.54],
	"mat":["fabric","626f71",.86,.99,.8],
	"check":["fabric","dadcc4",.53,.93,.71],
	"iron":["steel","484a42",1.,.81,.63],
	"tin":["steel","a8afa3",1.66,.86,.59],
	"teal":["metal_painted","316961",.92,.89,.5],
	"cream":["metal_painted","e6dcbe",1.31,.82,.56],
	"orange":["metal_painted","c46d37",1.09,.87,.56],
	"cypress":["wood","926747",1.31,.87,.8],
	"wood":["wood","ac7e51",1.8,.92,.67],
	"white":["wood","ede1c5",1.73,.88,.54]
}
var palette := {}

func get_finish(id: String) -> Material:
	if not palette.has(id):
		palette[id] = _make(id)
	return palette[id]

func _make(id: String) -> Material:
	if id.begins_with("board_"):
		return Boards.make(Boards.BATTEN,COLOR[id.trim_prefix("board_")],"835a3b",true)
	if id.begins_with("lap_"):
		return Boards.make(Boards.COVE_LAP,id.trim_prefix("lap_"),"714735",true)
	if id=="pine":
		return Boards.make(Boards.FLOOR,"a78862","5b402b",true)
	var p: Array = FINISH[id]
	var m := StandardMaterial3D.new()
	m.resource_name = "Blackwater_"+id
	var pack: String = p[0]
	var path := COVE+"market/"+pack
	if id in ["deck","brick","wash","slab","pier","public"]:
		if id=="public":
			path = COVE+"lunch/marble_tile"
		m.albedo_texture = load(path+(".jpg" if id=="public" else "_diffuse.jpg"))
		m.normal_texture = load(path+"_nor_gl.jpg")
		m.roughness_texture = load(path+"_arm.jpg")
		m.albedo_color = Color(p[1])
	else:
		path = "res://assets/materials/"+pack+"/"+pack
		m.albedo_texture = load(path+"_albedo.jpg")
		m.normal_texture = load(path+"_normal.jpg")
		m.roughness_texture = load(path+"_orm.jpg")
		# Shared stock is grey, centered around half intensity in sRGB.
		var color := Color(p[1]).srgb_to_linear()
		m.albedo_color = Color(color.r*3.7,color.g*3.7,color.b*3.7).linear_to_srgb()
		if id in ["check","paper"]:
			m.albedo_texture = load(COVE+"homestead/"+("check" if id=="check" else "dogwood")+".jpg")
			m.albedo_color = Color(p[1])
		if pack=="steel":
			m.metallic = .45
	m.normal_enabled = true
	m.normal_scale = p[4]
	m.roughness = p[3]
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.ao_enabled = true
	m.ao_texture = m.roughness_texture
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE/float(p[2])
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

func skin(shell: MeshInstance3D, key: String) -> void:
	var campus := key in ["headquarters","visitor_center","conservatory"]
	for i in shell.mesh.get_surface_count():
		var surface: String = shell.mesh.surface_get_name(i)
		var base := surface.get_slice("@",0).trim_prefix("pbr_")
		var stock := ""
		if base.begins_with("planks_") and COLOR.has(base.trim_prefix("planks_")):
			stock = "board_"+base.trim_prefix("planks_")
		match base:
			"brick_painted": stock = "wash"
			"brick_repair","brick_red": stock = "brick"
			"wood_oak":
				if surface.ends_with("@abandoned") or campus and surface.ends_with("@aged"):
					stock = "deck" if not key.begins_with("wreck_") else "pine"
			"drywall_white","plaster": stock = "lime"
			"drywall_green": stock = "mint"
			"drywall_cream": stock = "paper" if key=="family_cabin" else "lime"
			"fabric_olive","fabric_blue": stock = "mat" if campus or base=="fabric_olive" else "check"
			"fabric_tan": stock = "check"
			"fabric_red": stock = "runner"
			"concrete": stock = "pier" if surface.ends_with("@weathered") else "slab"
			"concrete_light": stock = "shell"
			"concrete_dark": stock = "oxide"
			"tile_white","tile_grey","tile_teal": stock = "pool" if base=="tile_teal" else "tile"
			"tile_cream": stock = "tile" if campus else "floor"
			"plastic_beige": stock = "public" if key in ["gulf_lodge","cook_shack","family_cabin","bunkhouse"] else "floor"
			"metal_painted_green": stock = "teal"
		if stock!="":
			shell.set_surface_override_material(i,get_finish(stock))
