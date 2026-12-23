extends RefCounted
## Only River Bend architecture uses these recipes. Texture sizes are in
## repeats per metre. All source sets come from assets/materials/CREDITS.md.
const SHADER := preload("res://scripts/world/badlands/building_finish.gdshader")
const Boards := preload("res://scripts/world/regional/boards.gd")
enum { EARTH, LAP, BATTEN, BRICK, BLOCK, ENAMEL, SHEET, PLASTER, SHINGLE, SEAM,
	FLOORBOARDS, TILE, SCREED, FELT, BEADBOARD, WALLPAPER }
const MAPS := [
	["soil",.56], ["wood",.68], ["wood",.48], ["brick",.69],
	["concrete",.67], ["tile",.81], ["metal_painted",.46], ["drywall",.82],
	["asphalt",.61], ["metal_painted",.62], ["wood",.84], ["tile",.405],
	["concrete",.39], ["asphalt",.42], ["wood",.61], ["drywall",.92]
]
# Exterior, finish, exposed material or second colour, painted joinery.
const ADOBE := [
	[EARTH,"b57853","804026","245351"], [EARTH,"d3ae75","945437","6a3328"],
	[EARTH,"cd8760","8f553d","314b5b"], [EARTH,"dbbf96","b67752","375646"]
]
const RANCH := [
	[LAP,"72908a","855738","472e24"], [BATTEN,"915331","bb9167","20494d"],
	[LAP,"d7c79c","936044","554735"], [LAP,"728391","90613e","402f24"]
]
const COTTAGE := [
	[BRICK,"815243","ccb086","324747"], [LAP,"a24d38","986e50","353b39"],
	[BATTEN,"717e59","99704b","48362b"], [BRICK,"a17251","cfb79a","353e46"]
]
const CLINIC := [
	[BLOCK,"b5b6a3","49665d","223f44"], [ENAMEL,"cad0be","43736e","285754"],
	[BLOCK,"ccc8ac","556574","3c4c58"]
]
const CIVIC := [
	[BRICK,"884c38","c1ae90","283e45"], [BLOCK,"ab987c","654c35","373e36"],
	[BRICK,"a46b46","dbc19a","443631"], [BLOCK,"979b90","424a42","343c35"]
]
const FRONT := [
	[BRICK,"9c5237","cca47d","324d54"], [EARTH,"bf8a54","8b4428","513329"],
	[BATTEN,"73543d","b7915e","273e42"], [ENAMEL,"c9bc9e","954435","7b302b"]
]
const STEEL := [
	[SHEET,"a8a58d","3e5045","384338"], [SHEET,"84897d","394951","303e45"],
	[SHEET,"baa481","80543e","59362b"], [SHEET,"798576","45493a","36372c"]
]
const WORKS := [
	[SHEET,"984f36","5a3e31","43342b"], [BLOCK,"a8967b","435968","28404a"],
	[BATTEN,"855938","bb8359","483529"], [SHEET,"647e88","353f43","2e373d"]
]
static var library := {}

static func tinted(slot: String, color: String) -> ShaderMaterial:
	var key := slot + "/" + color
	if not library.has(key):
		var mat := Mats.get_mat(slot).duplicate() as ShaderMaterial
		mat.set_shader_parameter("tint",Color(color))
		library[key] = mat
	return library[key]

static func material(kind: int, main: String, accent: String) -> ShaderMaterial:
	var key := "%s/%s/%s" % [kind,main,accent]
	if not library.has(key) and kind in [LAP,BATTEN,FLOORBOARDS]:
		var pitch := Boards.LAP if kind==LAP else Boards.BATTEN if kind==BATTEN else Boards.FLOOR
		var boards := Boards.make(pitch,main,accent,false)
		boards.resource_name = "River Bend " + key
		library[key] = boards
	if not library.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.resource_name = "River Bend " + key
		var source: String = MAPS[kind][0]
		for channel in ["albedo","normal","orm"]:
			mat.set_shader_parameter(channel+"_tex",load(PbrLib.MAPS % [source,source,channel]))
		mat.set_shader_parameter("wear_tex",load(PbrLib.WEAR))
		mat.set_shader_parameter("paint",Color(main))
		mat.set_shader_parameter("accent",Color(accent))
		mat.set_shader_parameter("finish",kind)
		mat.set_shader_parameter("repeats",MAPS[kind][1])
		library[key] = mat
	return library[key]

static func facade(use: String, family: String, military: bool, n: int) -> Array:
	match use:
		"adobe": return ADOBE[(n+1)%4]
		"ranch": return RANCH[(n+2)%4]
		"bungalow": return COTTAGE[n%4]
		"chapel": return [PLASTER,"e6cca0","a88059","613e2e"]
		"cafe": return [ENAMEL,"c4ae85","8f382b","812f23"] if n%2 else [BRICK,"803e2c","c6a685","592b25"]
		"pharmacy","barber": return [ENAMEL,"a0c1b4","215956","204643"]
		"market": return [BRICK,"895039","c3a680","264847"]
		"outfitter","laundry": return RANCH[(n+1)%4]
		"motel": return ADOBE[n%4]
		"clinic","lab","ward","dental": return CLINIC[n%3]
		"rescue": return [SHEET,"bca689","923c2c","632d24"]
		"gym","comms","supply": return STEEL[n%4]
		"mess": return [BRICK,"935338","cfb488","414837"]
	match family:
		"hangar": return STEEL[n%4]
		"depot","shed": return STEEL[n%4] if military else WORKS[n%4]
		"trade": return FRONT[n%4]
	return CIVIC[n%4]

static func flat_roof(plan: Dictionary) -> bool:
	return plan.family=="trade" or plan.use in ["adobe","clinic","lab","records","dental","comms","police","admin"]

static func schedule(plan: Dictionary) -> Dictionary:
	var n := int(plan.serial)
	var military: bool = plan.site==0
	var home: bool = plan.family=="house"
	var large: bool = plan.family in ["hangar","depot","shed"]
	# Stagger repeated types along a row. The lot is stable across raids.
	var variant := (n+int(plan.site)*5+floori(n/5.))%12
	var wall := facade(plan.use,plan.family,military,variant)
	var roof := material(SEAM,["64584a","744331","4c595c","787967"][n%4],"63402b")
	if flat_roof(plan):
		roof = material(FELT,"766350","4f4135")
	elif home and (plan.use=="bungalow" or variant%3==0):
		roof = material(SHINGLE,["51453d","654235","454344"][n%3],"38291d")
	elif large or military:
		roof = material(SEAM,["78786b","555e61","66594a","918673"][n%4],"514537")
	var floor_mat := material(SCREED,["82796a","988d78","7e7970"][n%3],"44372b")
	var lining := material(PLASTER,"cdc4a7",["7e8979","747e7d","a28366"][n%3])
	if home:
		# Interior renovations follow a different cycle from the cladding.
		var room := (n+floori(n/3.)+int(plan.site))%4
		if plan.use=="adobe":
			floor_mat = material(TILE,["ac6c4e","976044","ae714b","ba9465"][room],["92543c","b67753","a16846","ac7c55"][room])
			lining = material(PLASTER,["ddc59d","e0c396","c5bc96","d8b687"][room],["ad7956","996244","687366","ad7856"][room])
		else:
			floor_mat = material(FLOORBOARDS,["865337","795744","af8c61","72503c"][variant%4],"b68860")
			if room==0:
				lining = material(BEADBOARD,"d4bf9c","586c64")
			elif room==1:
				lining = material(WALLPAPER,"d3bf97","8b614e")
			elif room==2:
				lining = material(BEADBOARD,"b7c2b2","865a3c")
			else:
				lining = material(WALLPAPER,"c1c2af","526b6d")
	elif plan.family=="trade":
		var stone: String = ["645449","817660","6d8074","ac987a"][n%4]
		floor_mat = material(TILE,"bdac8e",stone)
		lining = material(BEADBOARD if plan.use in ["cafe","barber","outfitter"] else PLASTER,"e2cda8",wall[3])
	elif large:
		lining = material(BLOCK,"9e9988",wall[3])
	elif plan.use in ["lab","ward","dental","clinic","motel"]:
		floor_mat = material(TILE,"a8ab96","999c89")
		lining = material(PLASTER,"ded6bc","73928a")
	elif plan.use=="chapel":
		floor_mat = material(FLOORBOARDS,"75412d","ad8351")
	return {"wall":_outside(wall),"trim":wall[3],
			"lining":lining,"roof":roof,"floor":floor_mat,"kind":wall[0]}

static func _outside(wall: Array) -> ShaderMaterial:
	if wall[0] not in [BRICK,EARTH,PLASTER]:
		return material(wall[0],wall[1],wall[2])
	var kind := "brick_wall_001" if wall[0]==BRICK else "cracked_concrete_02"
	var key: String = kind+"/"+wall[1]
	if not library.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/world/badlands/street_masonry.gdshader")
		mat.resource_name = "River Bend "+key
		var path := "res://assets/terrain/cove/market/"+kind
		mat.set_shader_parameter("diffuse_tex",load(path+"_diffuse.jpg"))
		mat.set_shader_parameter("normal_tex",load(path+"_nor_gl.jpg"))
		mat.set_shader_parameter("arm_tex",load(path+"_arm.jpg"))
		mat.set_shader_parameter("wear_tex",load(PbrLib.WEAR))
		mat.set_shader_parameter("paint",Color(wall[1]))
		mat.set_shader_parameter("render_coat",wall[0]!=BRICK)
		library[key] = mat
	return library[key]
