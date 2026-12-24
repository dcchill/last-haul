extends Node3D
## Placement adapter only. The survey, lots and shell signatures stay in their
## original frame. No second raid, play limit, atmosphere or insertion.
const District := preload("res://scripts/world/puas/city_zone.gd")
const City := preload("res://scripts/world/puas/city.gd")
const Binding := preload("res://scripts/world/puas/city_bindings.gd")
const Access := preload("res://scripts/world/puas/city_access.gd")
const History := preload("res://scripts/world/puas/city_history.gd")
const Layout := preload("res://scripts/world/puas/runtime.gd")
const Data := preload("res://data/puas/woodlands/district.json")
const Network := preload("cove_routes.gd")
const OUT := "res://assets/puas/woodlands/"
const PILOT := ["main_1783","main_1785","main_1787","main_1789","main_1791","main_1793","main_1795","main_1799","main_1801"]
var index := District.new()
var city: City
var owner_zone: Zone
var frame := Transform3D(Basis(Vector3.UP,deg_to_rad(Data.data.yaw)),Layout.point(Data.data.anchor)).translated_local(-Layout.point(Data.data.source))
var pending := []
var frontages := []
var palette: Node3D
var active := false
var complete := false
var practice := false
var network := Network.new()
var retired := {}
var regions: Array = []
var unloading := []


func properties() -> Array:
	return PILOT if "district-pilot" in OS.get_cmdline_user_args() else Data.data.properties


func _exit_tree() -> void:
	if palette:
		palette.free()
	index.free()


func build(zone: Zone, terrain: DemTerrain) -> bool:
	owner_zone = zone
	name = "WestEnd"
	var raid := zone.get_parent() as Raid
	if raid:
		raid.routes = Network.Valley.new()
	transform = frame
	var grade := load(OUT+"grade.res")
	if OS.has_feature("editor") and grade.get_meta("layout")!=FileAccess.get_sha256(Data.resource_path):
		push_error("Rebake Woodlands streets after a district change")
		return false
	var cuts: PackedVector3Array = grade.get_meta("cuts")
	terrain.grade_streets(cuts)
	var spans := {}
	for cut in cuts:
		var p := Vector2(cut.x,cut.z)
		var strip := Vector2(p.y,0)
		if p.x < -2510.:
			strip.y = 1
		elif p.x > -2220. and p.y < 72.:
			strip.y = 2
		spans[strip] = spans.get(strip,Rect2(p,Vector2.ZERO)).expand(p)
	for strip: Rect2 in spans.values():
		var grass: Array[Rect2] = [strip.grow(2.1)]
		for pad: Array in Data.data.groves:
			var dz := absf(strip.position.y-pad[1])+2.1
			var radius: float = pad[2]-1.2
			if dz>=radius:
				continue
			var half := sqrt(radius*radius-dz*dz)
			var opening := Rect2(pad[0]-half,strip.position.y-3,2*half,6)
			for patch in grass.duplicate():
				if patch.intersects(opening):
					grass.erase(patch)
					if patch.position.x<opening.position.x:
						grass.append(Rect2(patch.position,Vector2(opening.position.x-patch.position.x,patch.size.y)))
					if patch.end.x>opening.end.x:
						grass.append(Rect2(opening.end.x,patch.position.y,patch.end.x-opening.end.x,patch.size.y))
		for patch in grass:
			terrain.reserve_plot(patch)
		terrain.reserve_plot(strip.grow(5.),true)
	for pad: Array in Data.data.groves:
		var center := Vector2(pad[0],pad[1])
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(center)
		for i in range(1+int(pad[2]/4)):
			var spot: Vector2 = center + Vector2.from_angle(i*2.4)*sqrt(i)*pad[2]*.28
			terrain.plant_tree(spot,[0,2,3,4][rng.randi_range(0,3)],rng.randf_range(.84,1.6),rng.randf_range(0,TAU))
		for i in range(int(pad[2]*pad[2]*.6)):
			var spot: Vector2 = center+Vector2.from_angle(rng.randf_range(0,TAU))*sqrt(rng.randf())*(pad[2]-1.5)
			terrain.add_regrowth(spot,rng.randi_range(0,3),rng.randf_range(.78,1.54),rng.randf_range(0,TAU))
	for row: Array in Data.data.roads:
		_lane(row[1],row[0],null)
	for line: Array in Data.data.links:
		_lane(line,5.,terrain)
	index.map_data = zone.map_data
	index.thermal_rooms = zone.thermal_rooms
	index.interior_rooms = zone.interior_rooms
	for pair in Data.data.edge:
		index.ring.append(Vector2(pair[0]+Data.data.anchor[0],pair[1]+Data.data.anchor[2]))
	index.ring.append(index.ring[0])
	for key: String in properties():
		var path := City.PATH+("east/" if key.begins_with("east_") else "")+key+".json"
		var p: Dictionary = load(path).data.duplicate(true)
		var host := Node3D.new()
		add_child(host)
		host.transform = Transform3D(Basis(Vector3.UP,deg_to_rad(p.yaw)),Layout.point(p.origin))
		var v := host.global_position
		p.origin = [v.x,v.y,v.z]
		p.yaw += Data.data.yaw
		for point: Array in p.site.footprint:
			var at := frame*Vector3(point[0],0,point[1])
			point[0] = at.x
			point[1] = at.z
		var ok := index.parcel(host,p)
		host.free()
		if not ok:
			push_error("Invalid district parcel "+key)
			return false
	return true


func _streets() -> bool:
	var streets: Node3D = load(OUT+"streets.scn").instantiate()
	add_child(streets)
	var finishes := City.Streets.new()
	for tile: MeshInstance3D in streets.get_children():
		for slot in tile.mesh.get_surface_count():
			var mat := finishes.finish(tile.mesh.surface_get_name(slot))
			if not mat:
				finishes.free()
				return false
			tile.set_surface_override_material(slot,mat)
	finishes.free()
	if not preload("res://scripts/world/puas/streets_fittings.gd").install(streets,streets.get_meta("fittings")):
		return false
	var ruins: Node3D = load("res://assets/puas/downtown/baked/east_damage.scn").instantiate()
	for node in ruins.get_children():
		if node.name.begins_with("Tile_"):
			node.free()
		elif node.name!=&"Shops":
			node.position = streets.get_meta("ruins")[str(node.name)]
	# Keep the three rubble bowls out of actor spawning and route sampling.
	for body in ruins.find_children("*","StaticBody3D",true,false):
		if body.is_in_group("city_surface"):
			body.remove_from_group("city_surface")
	streets.add_child(ruins)
	return true


func _lane(line: Array, width: float, terrain: DemTerrain) -> void:
	var points := PackedVector2Array()
	for pair: Array in line:
		var p := Vector2(pair[0],pair[1])
		if terrain and points.size():
			terrain.wear_lane(points[-1],p,width*.5)
		points.append(p)
	owner_zone.map_data.shapes.append({"points":points,"color":Color("a9a58e"),"width":width,"road":true,"filled":false})


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	var p := cam.global_position
	var distance := Vector2(p.x+2300,p.z-175).length()
	if unloading.size():
		var lot: String = unloading.pop_back()
		var wear := owner_zone.get_node_or_null("Wear_"+lot)
		if wear:
			wear.rollback()
			wear.free()
		city.buildings[lot].host.free()
		if unloading.is_empty():
			city.free()
			get_node("LocalStreets").free()
			city = null
			active = false
		return
	if complete:
		if distance>1050. and not practice and not Coop.active():
			_retire()
		return
	if not active:
		if distance>840.:
			return
		if not _streets():
			set_process(false)
			push_error("Unable to attach local street deck")
			return
		active = true
		city = City.new()
		city.name = "Blocks"
		add_child(city)
		city._cells = load("res://scripts/world/puas/city_cells.gd").new()
		city._cells.name = "ShopCells"
		city._cells.local_ranges = true
		city.add_child(city._cells)
		palette = City.Palette.new()
		pending = properties().duplicate()
		frontages = pending.duplicate()
	if pending.size():
		var key: String = pending.pop_front()
		if not _add_lot(key):
			push_error("Failed Woodlands bindings at "+key)
			set_process(false)
		return
	# Probe the yards only once all neighbouring walls exist. Spread the
	# existing condition work across frames during the approach.
	if frontages.size():
		var group := {}
		for i in mini(5,frontages.size()):
			var key: String = frontages.pop_front()
			group[key] = city.buildings[key]
		History.frontages(group)
		return
	palette.free()
	palette = null
	if not Access.validate_catalog(city.buildings) or not Access.connect_readers(city.buildings):
		set_process(false)
		push_error("Invalid district credential routes")
		return
	var raid := owner_zone.get_parent() as Raid
	if raid and raid.thermal:
		for door: Door in city.find_children("*","Door",true,false):
			var path := city.get_path_to(door)
			if retired.has(path):
				var state: Array = retired[path]
				door.locked = state[0]
				door.is_open = state[1]
				door.panel.rotation.y = state[2]
		raid.thermal.link_doors(city.find_children("*","Door",true,false))
		var args := OS.get_cmdline_user_args()
		if not args.has("district-bake") and not args.has("district-pilot"):
			var first := raid.nav_regions.size()
			if not network.attach(raid,self):
				push_error("West End navigation is stale")
			else:
				regions = raid.nav_regions.slice(first)
				raid.routes.enabled = true
	complete = true
	print("WOODLANDS district ",city.buildings.size()," lots ",index.thermal_rooms.size()," thermal volumes")


func _retire() -> void:
	var raid := owner_zone.get_parent() as Raid
	if raid:
		raid.routes.enabled = false
		for region: NavigationRegion3D in regions:
			raid.nav_regions.erase(region)
			region.free()
		regions.clear()
	for door: Door in city.find_children("*","Door",true,false):
		retired[city.get_path_to(door)] = [door.locked,door.is_open,door.panel.rotation.y]
		if door.is_open:
			# Detach this door's contribution to the thermal volume.
			door.toggled.emit(false)
	city._cells.set_process(false)
	unloading = city.buildings.keys()
	complete = false


func _add_lot(key: String) -> bool:
	if not city._place(key,palette,true):
		return false
	var row: Dictionary = city.buildings[key]
	var host: Node3D = row.host
	var plan: Dictionary = row.plan
	if not Binding.station(host,plan,"woodlands",OUT) or not Access.doors(host,plan):
		return false
	var raid := owner_zone.get_parent() as Raid
	if raid and raid.thermal and not Binding.wear(host,plan,raid,Graphics.level("environment_detail",2)):
		return false
	for o: Dictionary in plan.openings:
		if o.state in ["operable","conditional"]:
			var door := host.get_node("Door_"+o.id)
			door.set_meta("rooms",[key+"/"+o.a,key+"/"+o.b])
	Binding.screens(host)
	for node: GeometryInstance3D in host.find_children("*","GeometryInstance3D",true,false):
		if node.visibility_range_end>0.:
			continue
		var span := node.get_aabb().size.length()
		if span<3.:
			DistanceFade.settle(node,54.,6.)
		elif node.name in [&"Interiors",&"Privacy",&"Shower",&"Porcelain",&"Register",&"Dispatch",&"Mail",
				&"Hall",&"Winding",&"Ceiling",&"Cashiers",&"Concierge",&"Lighting",&"Tackle",&"HallJoinery"]:
			DistanceFade.settle(node,62.,8.)
		elif node.name in [&"Sashes",&"DoorTrim",&"Lantern",&"Tenancy",&"Basket",&"TreeWell",&"Hydrant",
				&"Cycles",&"Reader",&"Letterpress",&"ServiceTrim",&"Lock",&"Hardware",&"Castings",&"Display"]:
			DistanceFade.settle(node,96.,12.)
		elif span < 7.:
			DistanceFade.settle(node,150.,16.)
		else:
			DistanceFade.settle(node,515.,32.)
	for lamp: OmniLight3D in host.find_children("*","OmniLight3D",true,false):
		if not lamp.distance_fade_enabled:
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = 32.
			lamp.distance_fade_length = 7.
			lamp.distance_fade_shadow = 9.
	return true
