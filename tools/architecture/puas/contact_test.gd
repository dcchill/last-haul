extends SceneTree
## Verify the baked floor layers independently of navigation and furniture streaming.
const Ground = preload("res://scripts/world/puas/city_ground.gd")
const STAGE = preload("res://data/puas/richmond/stage.json")
var total := 0
var sections := 0
var stations := 0


func _initialize() -> void:
	for key: String in STAGE.data.properties:
		var plan: Dictionary = load("res://assets/puas/downtown/"+key+".json").data
		if plan.access == "inaccessible":
			continue
		if not _check(plan):
			push_error("Bad contact bake at "+key)
			quit(1)
			return
	print("CITY contacts OK ",total," buildings, ",sections," floor sections, ",stations," contact points")
	quit(0)


func _check(plan: Dictionary) -> bool:
	var resource := Ground.BAKED+str(plan.id)+".res"
	if not ResourceLoader.exists(resource):
		return false
	var host := Node3D.new()
	var changed := plan.duplicate(true)
	changed.width += .125
	var valid := not Ground.install(host,changed) and not host.get_child_count() and Ground.install(host,plan)
	if not valid:
		host.free()
		return false
	var layer: ArrayMesh = host.get_node("Contact").mesh
	host.free()
	if layer.get_surface_count()!=1 or layer.get_meta("stations",0)<1:
		return false
	var mat := layer.surface_get_material(0) as ShaderMaterial
	if not mat or mat.shader!=Ground.MATERIAL or not mat.get_shader_parameter("wear"):
		return false
	var texture := mat.get_shader_parameter("floor_contacts") as Texture2D
	var levels := []
	for floor_spec: Dictionary in plan.floors:
		if plan.rooms.any(func(r): return r.reachable and r.floor==floor_spec.id):
			levels.append(floor_spec)
	var span := Vector2i(ceili(plan.width*Ground.PPM)+14,ceili(plan.depth*Ground.PPM)+14)
	var extent := Vector2i(span.x,span.y*levels.size())
	if not levels or not texture or texture.get_size()!=Vector2(extent):
		return false
	# Dummy rendering has no readback, so run the pixel checks on a rendered device.
	if DisplayServer.get_name()!="headless":
		var picture := texture.get_image()
		if not picture or not picture.has_mipmaps() or picture.get_format()!=Image.FORMAT_RGB8:
			return false
		for i in levels.size():
			var mask := picture.get_region(Rect2i(0,i*span.y,span.x,span.y)).get_data()
			var peaks := [0,0,0]
			for pixel in range(0,mask.size(),3):
				for c in 3:
					peaks[c]=maxi(peaks[c],mask[pixel+c])
			if peaks.min()<15:
				print("empty mask ",levels[i].id," ",peaks)
				return false
	var arrays := layer.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	if vertices.size()!=uvs.size() or vertices.size()%3 or vertices.is_empty():
		return false
	var area := PackedFloat64Array()
	area.resize(levels.size())
	for i in range(0,vertices.size(),3):
		var normal := (vertices[i+2]-vertices[i]).cross(vertices[i+1]-vertices[i])
		var slot := floori(uvs[i].y*levels.size())
		if slot<0 or slot>=levels.size() or normal.y<=0 or normal.normalized().y<.99998:
			return false
		for j in range(i,i+3):
			var v := vertices[j]
			var expected := Vector2(.5*span.x+v.x*Ground.PPM,slot*span.y+6-v.z*Ground.PPM)
			if not v.is_finite() or not uvs[j].is_finite() or absf(v.y-levels[slot].y)>.016 or \
					(uvs[j]*Vector2(extent)).distance_to(expected)>.01:
				return false
		area[slot]+=normal.y*.5
	for size in area:
		if size<1 or size>plan.width*plan.depth*1.005:
			print("overlapping or empty section ",area)
			return false
	total+=1
	sections+=levels.size()
	stations+=layer.get_meta("stations")
	return true
