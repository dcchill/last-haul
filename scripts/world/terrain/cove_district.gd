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
const Brick := preload("cove_brick.gd")
const Fidelity := preload("cove_fidelity.gd")
const Details := preload("cove_fidelity_details.gd")
const OUT := "res://assets/puas/woodlands/"
const PILOT := ["main_1783","main_1785","main_1787","main_1789","main_1791","main_1793","main_1795","main_1799","main_1801"]
var index := District.new()
var discovery_area := Rect2()
var city: City
var owner_zone: Zone
var pending := []
var frontages := []
var palette: Node3D
var active := false
var complete := false
var practice := false
var network := Network.new()
var fidelity := Fidelity.new()
var deane := preload("cove_deane.gd").new()
var vacancy := preload("cove_vacancy.gd").new()
var details := Details.new()
var retired := {}
var regions: Array = []
var unloading := []
var aerial_view := false
var aerial_ranges := {}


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
	var grade := load(OUT+"grade.res")
	if OS.has_feature("editor") and grade.get_meta("layout")!=FileAccess.get_sha256(Data.resource_path):
		push_error("Rebake Woodlands streets after a district change")
		return false
	var cuts: PackedVector3Array = grade.get_meta("cuts")
	terrain.grade_streets(cuts)
	# Follow the physical strips, preserving vegetation between the streets.
	for run: Array in grade.get_meta("mask"):
		var strip := Rect2(run[0],run[1]-1.,run[2],2.)
		terrain.reserve_plot(strip.grow(.52))
		terrain.reserve_plot(strip.grow(3.),true)
	for scar: Dictionary in preload("res://data/puas/richmond/blasts.json").data:
		var at: Array = Data.data.ruins[scar.id.capitalize()]
		terrain.reserve_plot(Rect2(at[0],at[1],0,0).grow(scar.radius*1.25))
	for pin: Array in Data.data.grey.values():
		var rect := Rect2(-pin[2]/2.,-pin[3]/2.,pin[2],pin[3])
		var xf := Transform2D(-deg_to_rad(pin[4]),Vector2(pin[0],pin[1]))
		var poly := xf * PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),
			rect.end,Vector2(rect.position.x,rect.end.y)])
		terrain.reserve_plot((xf*rect).grow(.55))
		terrain.reserve_plot((xf*rect).grow(2.5),true)
		zone.map_data.shapes.append({"points":poly,"filled":true,"color":Color("777d78"),"width":1.})
	for row: Array in Data.data.roads:
		# The deck stops at the regional ribbon. Keep both tie-ins clear
		# of trunks up to the centreline, including the unpaved shoulder.
		for end in [row[1].front(),row[1].back()]:
			terrain.reserve_plot(Rect2(end[0],end[1],0,0).grow(row[0]*.5+2.1),true)
		_lane(row[1],row[0],null)
	for line: Array in Data.data.links:
		_lane(line,5.,terrain)
	for tree: Array in grade.get_meta("trees"):
		terrain.plant_tree(Vector2(tree[0],tree[1]),tree[2],tree[3],tree[4])
	# Clear grass under the apron loads where the tyres leave the hardstand.
	for rect in [Rect2(-2042.16,2.,3.,8.6),Rect2(-2015.65,18.,3.7,6.4),
			Rect2(-1979.07,-94.96,2.86,5.19),Rect2(-2111.75,9.8,2.72,5.16),
			Rect2(-2148.42,314.64,2.54,5.05),Rect2(-1997.67,-1.46,2.9,6.08),
			Rect2(-2231.17,558.24,6.56,3.78),Rect2(-2191.2,544.53,2.8,5.29)]:
		terrain.reserve_plot(rect)
	for bed: Array in grade.get_meta("herbs"):
		terrain.add_regrowth(Vector2(bed[0],bed[1]),bed[2],bed[3],bed[4])
	index.map_data = zone.map_data
	index.thermal_rooms = zone.thermal_rooms
	index.interior_rooms = zone.interior_rooms
	for pair in Data.data.edge:
		index.ring.append(Vector2(pair[0],pair[1]))
	index.ring.append(index.ring[0])
	for key: String in properties():
		var path := City.PATH+("east/" if key.begins_with("east_") else "")+key+".json"
		var p: Dictionary = load(path).data.duplicate(true)
		var host := Node3D.new()
		add_child(host)
		var pose: Array = Data.data.placements[key]
		var source := Transform3D(Basis(Vector3.UP,deg_to_rad(p.yaw)),Layout.point(p.origin))
		host.transform = Transform3D(Basis(Vector3.UP,deg_to_rad(pose[3])),Layout.point(pose))
		var frame := host.transform * source.affine_inverse()
		p.origin = pose.slice(0,3)
		p.yaw = pose[3]
		for point: Array in p.site.footprint:
			var at := frame*Vector3(point[0],0,point[1])
			point[0] = at.x
			point[1] = at.z
		var ok := index.parcel(host,p)
		host.free()
		if not ok:
			push_error("Invalid district parcel "+key)
			return false
		var envelope: Rect2 = index.lots[key].envelope
		discovery_area = discovery_area.merge(envelope) if discovery_area.has_area() else envelope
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
			tile.set_surface_override_material(slot,fidelity.street(mat))
	finishes.free()
	deane.load_kit()
	vacancy.market_kit = deane.models
	var fixtures := deane.crossing(streets,streets.get_meta("fittings"))
	if not preload("res://scripts/world/puas/streets_fittings.gd").install(streets,fixtures):
		return false
	details.drains(streets,streets.get_meta("fittings"))
	var ruins: Node3D = load("res://assets/puas/downtown/baked/east_damage.scn").instantiate()
	for node in ruins.get_children():
		if node.name.begins_with("Tile_"):
			node.free()
		else:
			node.transform = streets.get_meta("ruins")[str(node.name)]
	# Keep the three rubble bowls out of actor spawning and route sampling.
	for body in ruins.find_children("*","StaticBody3D",true,false):
		if body.is_in_group("city_surface"):
			body.remove_from_group("city_surface")
	streets.add_child(ruins)
	var blocks: Node3D = load(OUT+"sites.scn").instantiate()
	streets.add_child(blocks)
	if OS.has_feature("editor") and blocks.get_meta("layout")!=FileAccess.get_sha256(Data.resource_path):
		push_error("Stale Woodlands sites")
		return false
	blocks.equip()
	deane.street(streets,blocks)
	blocks.get_node("Service/Curb").material_override = fidelity.streets.granite
	details.market_joints(streets,owner_zone.terrain,blocks.get_meta("deane").joints)
	vacancy.deane = blocks.get_meta("deane")
	fidelity.studies(blocks)
	details.study_plants(blocks,owner_zone.terrain)
	details.yards(blocks,owner_zone.terrain)
	for part: Node in blocks.get_children():
		if part is GeometryInstance3D and part.name.begins_with("shell_"):
			_aerial_shell(part)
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
	var distance := Vector2(p.x+2340,p.z-155).length()
	var high: bool = owner_zone.terrain._aerial_active
	if high!=aerial_view:
		aerial_view=high
		for node: GeometryInstance3D in aerial_ranges:
			if is_instance_valid(node):
				node.visibility_range_end=1380. if high else aerial_ranges[node]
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
		if distance>(1350. if aerial_view else 1050.) and not practice and not Coop.active():
			_retire()
		return
	if not active:
		if distance>(1100. if aerial_view else 840.):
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
		city._cells.vacancy = vacancy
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
		History.frontages(group,details.scanned_plants(owner_zone.terrain))
		details.leaders(group)
		vacancy.frontages(group,owner_zone.terrain,details)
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
	aerial_ranges.clear()
	var raid := owner_zone.get_parent() as Raid
	if raid:
		raid.routes.enabled = false
		raid.routes.search_polygons = 0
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
	if not city._place(key,palette,true,Data.data.placements[key],Brick.finish(key)):
		return false
	var row: Dictionary = city.buildings[key]
	var host: Node3D = row.host
	var plan: Dictionary = row.plan
	fidelity.property(host,plan)
	vacancy.blackout(host)
	if key=="main_1801":
		deane.frontage(host)
		fidelity.streets.asphalt.set_shader_parameter("parked",deane.footprints)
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
	for node: GeometryInstance3D in host.find_children("*","GeometryInstance3D",true,false):
		if node.name in [&"Shell",&"Roof",&"Grade",&"Glazing"]:
			_aerial_shell(node)
	for lamp: OmniLight3D in host.find_children("*","OmniLight3D",true,false):
		if not lamp.distance_fade_enabled:
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = 32.
			lamp.distance_fade_length = 7.
			lamp.distance_fade_shadow = 9.
	return true


## Continue the original structural shells at helicopter survey altitude.
## Keep the ground/indoor trim ranges and original imported geometry.
func _aerial_shell(node: GeometryInstance3D) -> void:
	aerial_ranges[node]=node.visibility_range_end
	if aerial_view:
		node.visibility_range_end=1380.
