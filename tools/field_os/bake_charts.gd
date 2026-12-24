extends Node
## Run headless after changing surveyed heights or river channels. No game actors are spawned.
const OUT := "res://data/field_maps/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var dem := DemTerrain.new()
	dem.load_data()
	var bounds := dem.extent()
	var size := Vector2i(1264,765)
	var cuts: PackedVector3Array = load("res://assets/puas/woodlands/grade.res").get_meta("cuts")
	dem.grade_streets(cuts)
	var yards := {}
	for cut in cuts:
		var pixel := Vector2i((Vector2(cut.x,cut.z)-bounds.position)/bounds.size * Vector2(size))
		yards[pixel] = true
	var aerial := Image.create_empty(size.x,size.y,false,Image.FORMAT_RGB8)
	for y in size.y:
		for x in size.x:
			var pos := bounds.position + (Vector2(x,y)+Vector2.ONE*0.5) / Vector2(size) * bounds.size
			var forest := dem.forest_at(pos.x,pos.y)
			var col := Color("807e57").lerp(Color("304f3a"),forest)
			if yards.has(Vector2i(x,y)):
				col = col.lerp(Color("978f7c"),.78)
			var shade := clampf((dem.height_at(pos.x+10,pos.y+10) - dem.height_at(pos.x-10,pos.y-10))/70.0,-0.32,0.33)
			col *= 1.0+shade
			var features := dem.feature_at(pos.x,pos.y)
			col = col.lerp(Color("50828b"),features.y)
			col = col.lerp(Color("b3a285"),features.x)
			aerial.set_pixel(x,y,col)
	_save("woodlands_aerial",aerial)
	dem.free()
	if OS.get_cmdline_user_args().has("woodlands"):
		get_tree().quit()
		return
	var zone := Raid.make_zone("everglades")
	bounds = ZoneEverglades.BOUNDS
	var relief := Image.create_empty(625,625,false,Image.FORMAT_RGB8)
	relief.fill(Color("566248"))
	aerial = relief.duplicate()
	var sources := 0
	for node in zone.find_children("*","Node3D",true,false):
		if not node is MapRiverTerrain:
			continue
		sources += 1
		node.compute_heights()
		var origin := zone._rel_xform(node).origin
		var offset := Vector2(origin.x,origin.z)
		var rect := Rect2(offset-node.size*0.5,node.size).intersection(bounds)
		for y in range(floori(rect.position.y-bounds.position.y),ceili(rect.end.y-bounds.position.y)):
			for x in range(floori(rect.position.x-bounds.position.x),ceili(rect.end.x-bounds.position.x)):
				var p := bounds.position+Vector2(x+0.5,y+0.5)-offset
				var h: float = node.height_at(p)
				var slope: float = node.height_at(p+Vector2.ONE)-node.height_at(p-Vector2.ONE)
				var col := Color("3e5637").lerp(Color("97865a"),smoothstep(0.0,1.3,h))
				if h < node.water_level:
					col = Color("294950")
				elif h < -0.05:
					col = Color("898465")
				aerial.set_pixel(x,y,col*(1+clampf(slope*0.25,-0.2,0.2)))
				var band := floorf(h/0.5)
				var edge := floorf(node.height_at(p+Vector2.ONE)/0.5) != band
				relief.set_pixel(x,y,Color("a59873") if edge else Color("51614c")*(1+clampf(band*0.06,-0.3,0.3)))
	zone.free()
	print("River sources ",sources)
	if sources == 0:
		get_tree().quit(1)
		return
	_save("everglades_aerial",aerial)
	_save("everglades_relief",relief)
	get_tree().quit()

func _save(id: String, image: Image) -> void:
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	var error := ResourceSaver.save(texture,OUT+id+".res",ResourceSaver.FLAG_COMPRESS)
	print(id,"  ",image.get_size(),"  ",error_string(error))
	assert(error == OK)
