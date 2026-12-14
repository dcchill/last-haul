extends Node
## Run res://tools/maps/everglades/bake_cover.tscn after changing roads, channels or building footprints.
const RECT := ZoneEverglades.BOUNDS
const RES := 2
const WIDTH := 1250
var clear := PackedByteArray()
var equipment := PackedByteArray()
var rng := RandomNumberGenerator.new()
var tiles := {}

func _ready() -> void:
	var zone := load(ZoneEverglades.SCENE).instantiate() as ZoneEverglades
	var terrain: MapRiverTerrain
	clear.resize(WIDTH * WIDTH)
	equipment.resize(WIDTH * WIDTH)
	for n in zone.find_children("*", "Node3D", true, false):
		if n is MapRiverTerrain:
			terrain = n
		elif n is MapProp and n.kind in ["skiff","outboard_motor","buoy","crab_trap","fishing_net_rack","driftwood"]:
			var box: AABB = Props.entry(n.kind).mesh.get_aabb().grow(0.22)
			var a := Vector2(box.position.x,box.position.z)
			var b := Vector2(box.end.x,box.end.z)
			mark(zone._rel_xform(n),[a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)],true)
		elif n is MapBuilding:
			var r: Rect2 = n.footprint.grow(1.2)
			mark(zone._rel_xform(n),[r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
			# Porches and yard objects reach past the rooms. They go in the equipment mask, which
			# leaves every other plant on the map where it was.
			if n.has_node("Exterior"):
				for cs: CollisionShape3D in n.find_children("*","CollisionShape3D",true,false):
					var box := cs.shape as BoxShape3D
					var at := zone._rel_xform(cs)
					var foot := at.origin.y-n_floor(zone,n)-absf((at.basis*Vector3(0,box.size.y*0.5,0)).y) if box else 1.0
					if foot < 0.35:
						var h := box.size*0.5+Vector3.ONE*0.2
						mark(at,[Vector2(-h.x,-h.z),Vector2(h.x,-h.z),Vector2(h.x,h.z),Vector2(-h.x,h.z)],true)
		elif n is MapMesh:
			var path: String = n.mesh.resource_path.get_file()
			if path in ["everglades_ground_roads.res","everglades_ground_yard.res","wilds_roads.res","grounds_paving.res","airboat_landing_mesh.res","marina_pier_mesh.res"] or "bridge" in path or "_dock_" in path:
				var xf := zone._rel_xform(n)
				var faces: PackedVector3Array = n.mesh.get_faces()
				for i in range(0,faces.size(),3):
					var points := []
					for j in 3:
						var p := faces[i+j]
						points.append(Vector2(p.x,p.z))
					mark(xf,points)
	terrain.compute_heights()
	var origin := zone._rel_xform(terrain).origin
	var noise := FastNoiseLite.new()
	noise.seed = 7831
	noise.frequency = 0.108
	rng.seed = 67201
	var total := 0
	for iz in WIDTH:
		for ix in WIDTH:
			var k := iz*WIDTH+ix
			if clear[k] or rng.randf() > 0.48:
				continue
			var p := RECT.position + Vector2(ix+rng.randf(),iz+rng.randf())/RES
			# Keep the existing marked airboat assembly area visible.
			if p.distance_squared_to(Vector2(140.625,123.25)) < 20.25:
				continue
			var y := terrain.height_at(p-Vector2(origin.x,origin.z))+origin.y
			if y < -0.48:
				continue
			var edge := y < -0.015
			var patch := noise.get_noise_2dv(p)
			if rng.randf() > (0.83 if edge else 0.52)+patch*1.35:
				continue
			var pick := rng.randf()
			var kind := 0
			var s := rng.randf_range(0.6,1.34)
			var h := s*clampf(0.63+patch*1.3,0.3,1.3)
			if edge:
				h = s*rng.randf_range(1.2,2.3)
			elif pick < 0.065:
				kind = 1
				h = s
			elif pick < 0.086 and patch > 0.1:
				kind = 2
				h = s*0.78
			elif pick < 0.1:
				kind = 5
				s *= 0.32
				h = s*0.55
			var a := rng.randf()*TAU
			# Consume the same random sequence outside the affected footprints.
			if equipment[k]:
				continue
			var x := cos(a)*s
			var z := sin(a)*s
			var tile := Vector3i(ix/64,iz/64,kind)
			if not tiles.has(tile):
				tiles[tile] = PackedFloat32Array()
			tiles[tile].append_array(PackedFloat32Array([x,0,z,p.x,0,h,0,y-0.012,-z,0,x,p.y]))
			total += 1
	var data := preload("res://scripts/world/terrain/blackwater_cover.gd").new()
	data.tiles = tiles
	print("Blackwater plants ",total," tiles ",tiles.size())
	var err := ResourceSaver.save(data,"res://scenes/maps/everglades/meshes/cover.res",ResourceSaver.FLAG_COMPRESS)
	zone.free()
	get_tree().quit(err)

func n_floor(zone: ZoneEverglades, building: Node3D) -> float:
	return zone._rel_xform(building).origin.y

func mark(xf: Transform3D, polygon: Array, gear := false) -> void:
	var mask := equipment if gear else clear
	var points := PackedVector2Array()
	for p in polygon:
		var v := xf*Vector3(p.x,0,p.y)
		points.append((Vector2(v.x,v.z)-RECT.position)*RES)
	var box := Rect2(points[0],Vector2.ZERO)
	for p in points:
		box = box.expand(p)
	for j in range(maxi(0,floori(box.position.y)),mini(WIDTH,ceili(box.end.y))):
		for i in range(maxi(0,floori(box.position.x)),mini(WIDTH,ceili(box.end.x))):
			if Geometry2D.is_point_in_polygon(Vector2(i+0.5,j+0.5),points):
				for row in range(maxi(0,j-1),mini(WIDTH,j+2)):
					for col in range(maxi(0,i-1),mini(WIDTH,i+2)):
						mask[row*WIDTH+col] = 1
