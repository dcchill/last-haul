extends Node
## Bake the actual centreline distances, crown influence and inundation depth.
## Run with --headless --path . res://tools/maps/everglades/tide_field.tscn after moving trees, roads or river channels.
const Coast := preload("res://tools/maps/everglades/layout.gd")
const Wild := preload("res://tools/maps/everglades_wilds/plan.gd")
const N := 2048
const STEP := 720./N
const ORIGIN := Vector2(-460.,-235.)
const TARGET := "res://assets/terrain/blackwater/basin.res"
var data := PackedByteArray()

func _line(path: Array, pixels: bool, channel: int, width: float) -> void:
	var last := Vector2.ZERO
	for pt in path:
		var pos := Coast.w(pt[0],pt[1]) if pixels else Vector2(pt[0],pt[1])
		if last!=Vector2.ZERO:
			var rect := Rect2(last,Vector2.ZERO).expand(pos).grow(width)
			var lo := Vector2i((rect.position-ORIGIN)/STEP).max(Vector2i.ZERO)
			var hi := Vector2i((rect.end-ORIGIN)/STEP).min(Vector2i(N-1,N-1))
			for z in range(lo.y,hi.y+1):
				for x in range(lo.x,hi.x+1):
					var p := ORIGIN+Vector2(x+.5,z+.5)*STEP
					var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p,last,pos))
					var k := (z*N+x)*4+channel
					data[k] = maxi(data[k],roundi(255.*(1.-d/width)))
		last = pos

func _ready() -> void:
	data.resize(N*N*4)
	for p in [Wild.HIGHWAY_NORTH,Wild.HIGHWAY_SOUTH]:
		_line(p,false,0,10.)
	_line(Coast.HIGHWAY,true,0,10.)
	for p in Coast.DIRT_ROADS:
		_line(p,true,1,3.6)
	var world := load(ZoneEverglades.SCENE).instantiate() as ZoneEverglades
	var ground: MapRiverTerrain
	var trees := 0
	for n in world.find_children("*","Node3D",true,false):
		if n is MapRiverTerrain:
			ground = n
		if not (n is MapProp or n is MapScatter) or not n.kind.begins_with("tree_"):
			continue
		var frame := world._rel_xform(n)
		var roots: PackedVector3Array = frame*n.points if n is MapScatter else PackedVector3Array([frame.origin])
		trees += roots.size()
		for p: Vector3 in roots:
			var center := (Vector2(p.x,p.z)-ORIGIN)/STEP
			var radius := (3.9 if "palm" in n.kind else 6.8)/STEP
			for z in range(maxi(0,floori(center.y-radius)),mini(N,ceili(center.y+radius))):
				for x in range(maxi(0,floori(center.x-radius)),mini(N,ceili(center.x+radius))):
					var q := Vector2(x+.5,z+.5).distance_to(center)/radius
					var k := (z*N+x)*4+2
					data[k] = mini(255,data[k]+roundi(243.*(1.-smoothstep(.03,1.,q))))
	ground.compute_heights()
	var origin := world._rel_xform(ground).origin
	for z in N:
		for x in N:
			var p := ORIGIN+Vector2(x+.5,z+.5)*STEP
			var y := ground.height_at(p-Vector2(origin.x,origin.z))+origin.y
			data[(z*N+x)*4+3] = clampi(roundi(-y*100.),0,255)
	world.free()
	var image := Image.create_from_data(N,N,false,Image.FORMAT_RGBA8,data)
	image.generate_mipmaps()
	var result := ResourceSaver.save(ImageTexture.create_from_image(image),TARGET,ResourceSaver.FLAG_COMPRESS)
	print("BASIN ", trees," trees, ",Coast.DIRT_ROADS.size()," tracks, status ",result)
	get_tree().quit(result)
