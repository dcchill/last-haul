extends "res://scripts/world/puas/city_nav.gd"
## Use the same nav solids and portal cuts as the source. Include connector
## strips on the surveyed heights. Leave the wilderness on terrain routing.
const Data := preload("res://data/puas/woodlands/district.json")
const CACHE := "res://assets/puas/woodlands/routes.res"


func _init() -> void:
	_routes = CACHE
	base_height = 210.


func scan(city: Node3D, buildings: Dictionary, compiling: bool) -> String:
	var key := super(city,buildings,compiling)
	if key.is_empty():
		return ""
	var terrain: DemTerrain = city.owner_zone.terrain
	var stripes := PackedVector3Array()
	for lane: Array in Data.data.links + Data.data.regional:
		for i in range(1,lane.size()):
			var a := Vector2(lane[i-1][0],lane[i-1][1])
			var b := Vector2(lane[i][0],lane[i][1])
			var tangent := (a-b).normalized()
			var side := tangent.orthogonal()
			var width := 1.8
			if lane in Data.data.regional:
				var nearest := terrain._roads.nearest((a.x+b.x)*.5,(a.y+b.y)*.5,7.)
				if not nearest.is_empty():
					width = nearest.half+1.1
			side *= width
			var steps := ceili(a.distance_to(b)/1.5)
			for j in steps:
				var p := a.lerp(b,float(j)/steps)
				var q := a.lerp(b,float(j+1)/steps)
				for at: Vector2 in [p-side,q-side,p+side,p+side,q-side,q+side]:
					var deck := terrain._roads.span_height(at)
					stripes.append(Vector3(at.x,deck if is_finite(deck) else terrain.height_at(at.x,at.y),at.y))
	if compiling:
		_floor(stripes,Transform3D.IDENTITY)
	return (key+str(hash(stripes))).sha256_text()


func attach(raid: Raid, district: Node3D) -> bool:
	if not install(raid,district,district.city.buildings):
		return false
	# Once drives and yards join the deck, two long approaches exceed
	# the default polygon search limit. Use the installed district size,
	# including the return half of a route round a closed frontage.
	raid.routes.search_polygons = 2*raid.nav_polygon_count()
	for door: Door in district.city.find_children("*","Door",true,false):
		var link := NavigationLink3D.new()
		link.name = "Threshold"
		link.start_position = Vector3(door.width*.5,.1,.76)
		link.end_position = Vector3(door.width*.5,.1,-.76)
		link.enabled = door.is_open
		door.add_child(link)
		door.toggled.connect(_swing.bind(door,link))
	return true


func _swing(open: bool, door: Door, link: NavigationLink3D) -> void:
	link.enabled = false
	if open:
		await door.get_tree().create_timer(.46,false).timeout
		if is_instance_valid(door) and door.is_open and absf(door.panel.rotation_degrees.y)>=85:
			link.enabled = true


class Valley extends "res://scripts/raid/raid_routes.gd":
	# Join the ordinary terrain sampler and the local Recast tiles without
	# snapping remote forest destinations onto a city street.
	var enabled := false
	const EXTENT := Rect2(-2670,-420,950,1075)

	func _on_street(map: RID, at: Vector3) -> bool:
		return enabled and EXTENT.has_point(Vector2(at.x,at.z)) \
			and NavigationServer3D.map_get_iteration_id(map)>0 \
			and NavigationServer3D.map_get_closest_point(map,at).distance_to(at)<3.

	func closest(map: RID, point: Vector3) -> Vector3:
		if _on_street(map,point):
			return NavigationServer3D.map_get_closest_point(map,point)
		return super(map,point)

	func path(map: RID, start: Vector3, goal: Vector3) -> PackedVector3Array:
		var inside := _on_street(map,start)
		var outside := not _on_street(map,goal)
		if not inside and outside:
			return super(map,start,goal)
		var a := NavigationServer3D.map_get_closest_point(map,start)
		var b := NavigationServer3D.map_get_closest_point(map,goal)
		var points := PackedVector3Array()
		if not inside:
			points = super(map,start,a)
			if points.is_empty() or points[-1].distance_to(a)>.5:
				return points
		var urban := path_on_mesh(map,a,b)
		points.append_array(urban)
		if outside and not urban.is_empty() and urban[-1].distance_to(b)<.5:
			points.append_array(super(map,b,goal))
		return points
