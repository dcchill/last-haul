extends SceneTree
## Bake only Whiteout's FIELD OS relief from the playable height band. No
## geotags, off-map land, placement sockets or room data enter this layer.
const Surface := preload("res://scripts/world/whiteout/terrain.gd")
const OUT := "res://data/field_maps/whiteout_relief.res"

func _initialize() -> void:
	var field := Surface.new()
	field.build()
	var chart := Image.create_empty(601,601,false,Image.FORMAT_RGB8)
	for y in 601:
		for x in 601:
			var p := Vector2(x*2-600,y*2-600)
			var h := field.height_at(p.x,p.y)
			var grade := field.height_at(p.x+4,p.y+5)-field.height_at(p.x-4,p.y-5)
			var tone := Color("3b5359").lerp(Color("abb6b7"),smoothstep(0,242,h))
			tone *= clampf(1.0+grade*.08,.48,1.35)
			var contour := smoothstep(.85,1.0,fposmod(h,20)*.05)
			tone = tone.lerp(Color("20383d"),contour*.63)
			tone = tone.lerp(Color("417faa"),field.features_at(p).y)
			chart.set_pixel(x,y,tone)
	field.free()
	chart.generate_mipmaps()
	var texture := ImageTexture.create_from_image(chart)
	var err := ResourceSaver.save(texture,OUT,ResourceSaver.FLAG_COMPRESS)
	print("RELIEF ",texture.get_size()," ",error_string(err))
	quit(err)
