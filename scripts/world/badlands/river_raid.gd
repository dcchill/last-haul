extends "res://scripts/world/badlands/zone.gd"
## River Bend. Keep the four insertion keys, dispatch ledger and call posts.
## The measured room plans are also the source of container transforms.
const Land := preload("res://scripts/world/badlands/river_bend.gd")
const Ledger := preload("res://scripts/world/badlands/records.gd")
const OUTSIDE := preload("res://scripts/world/badlands/work_yard.gd")
const BUILD := {
	"cottage":preload("res://scripts/world/badlands/mercy_driver.gd"),
	"command":preload("res://scripts/world/badlands/command_court.gd"),
	"hangar":preload("res://scripts/world/badlands/repair18.gd"),
	"flight":preload("res://scripts/world/badlands/flight_ops.gd"),
	"quarters":preload("res://scripts/world/badlands/block_six.gd"),
	"exchange":preload("res://scripts/world/badlands/orchard.gd"),
	"intake":preload("res://scripts/world/badlands/lift_two.gd"),
	"custody":preload("res://scripts/world/badlands/site_nine.gd"),
	"shade":preload("res://scripts/world/badlands/dispatch_shade.gd"),
	"motor":preload("res://scripts/world/badlands/motor_pool.gd"),
	"weaver":preload("res://scripts/world/badlands/south_window.gd"),
	"haven":preload("res://scripts/world/badlands/haven_ward.gd")
}
const SERVICES := {"hangar":"bl_flightline","flight":"office_desk","quarters":"locker","motor":"vehicle"}
var land := Land.new()
var washes := preload("res://scripts/world/badlands/washes.gd").new()
var daylight_hour := 9.7
var basin_sky := ShaderMaterial.new()
var dust := ShaderMaterial.new()
# Bearing on arrival, junction, approach width and the first leg of
# each outgoing road. The last turn toward Site 09 follows the bridge.
const GUIDES := [
	[Vector2(683,1408),Vector2(785,1460),7.6,8,Vector2(824,1469),13,Vector2(778,1507)],
	[Vector2(800,1464),Vector2(785,1460),7.2,2,Vector2(752,1444),13,Vector2(778,1507)],
	[Vector2(-1491,-751),Vector2(-1544,-759),7.8,3,Vector2(-1544,-799),5,Vector2(-1572,-728)],
	[Vector2(-1544,-846),Vector2(-1544,-759),8.4,5,Vector2(-1572,-728),7,Vector2(-1508,-746)],
	[Vector2(-1544,-1079),Vector2(-1544,-1118),8.4,6,Vector2(-1742,-1099),3,Vector2(-1454,-1140)],
	[Vector2(-922,-368),Vector2(-865,-342),7.6,0,Vector2(-864,-301),1,Vector2(-750,-260)],
	[Vector2(-710,530),Vector2(-542,530),9.,2,Vector2(-500,529),13,Vector2(-541,571)],
	[Vector2(1102,-2162),Vector2(1171,-2110),6.6,9,Vector2(1440,-1934),10,Vector2(1207,-2129)],
	[Vector2(-173,337),Vector2(-154,378),7.6,0,Vector2(-196,382),2,Vector2(410,1220)]
]

func build(rng_: RandomNumberGenerator, conditions_: Dictionary) -> void:
	display_name = Manifest.TITLE
	plan = JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain/river_bend.json"))
	survey = plan
	var b: Array = plan.bounds
	bounds = Rect2(b[0],b[1],b[2]-b[0],b[3]-b[1])
	for p in plan.edge:
		boundary.append(Vector2(p[0],p[1]))
	for i in plan.spawns.size():
		var row: Array = plan.spawns[i]
		var id: String = Manifest.INSERTIONS.keys()[i]
		insertions.append({"id":id,"name":Manifest.INSERTIONS[id],"pos":Vector3(row[0],row[1],row[2]),"yaw":row[3]})
	build_outdoor(rng_,conditions_,insertions[0].id)
	grade.base_density = .00063 if conditions.get("weather")=="fog" else .000081
	basin_sky.shader = preload("res://scripts/world/badlands/bend_sky.gdshader")
	_env.sky.sky_material = basin_sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color("acbfe2")
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.volumetric_fog_length = 26.
	_env.ssao_light_affect = .34
	_env.ssao_intensity = 2.43
	_env.volumetric_fog_ambient_inject = .23
	_sun.light_volumetric_fog_energy = .32
	_sun.directional_shadow_max_distance = 1650.
	_sun.directional_shadow_split_1 = .017
	_sun.directional_shadow_split_2 = .069
	_sun.directional_shadow_split_3 = .293
	_sun.shadow_bias = .031
	_sun.shadow_normal_bias = 1.15
	_env.ambient_light_sky_contribution = .29
	_env.tonemap_exposure = 1.06
	_env.adjustment_saturation = 1.025
	_env.adjustment_contrast = 1.016
	_env.glow_intensity = .17
	_env.glow_bloom = .012
	_sun.directional_shadow_blend_splits = true
	map_data.backdrop = load(Manifest.CHART)
	land.name = "Terrain"
	add_child(land)
	var cottage: Array = plan.buildings.cottage.anchor
	var layer := washes.read_survey()
	land.build(Land.Delivery.new(plan.chunks),Rect2(cottage[0]-3.,cottage[1]-4.,21.,20.),plan,washes.survey["clear"])
	washes.name = "Washes"
	land.add_child(washes)
	washes.install(land,self,layer)
	land.enable_collision()
	land.focus(player_spawn.origin)
	play_limit = preload("res://scripts/world/play_limit.gd").new()
	play_limit.setup(self,boundary)
	add_child(play_limit)
	var ground := _group("Districts")
	for site: Array in plan.sites:
		poi(site[0],Vector2(site[1],site[3]))
	for key: String in plan.buildings:
		_room(ground,key,plan.buildings[key])
	for key: String in plan.blocks:
		_room(ground,key,plan.blocks[key])
	OUTSIDE.populate(ground,plan.yards,false)
	_transfer(ground)
	var frontage := preload("res://scripts/world/badlands/frontage.gd").new()
	ground.add_child(frontage)
	frontage.install(self,land.plants,plan.frontages,land.parking)
	for index in plan.stops.size():
		var stop: Array = plan.stops[index]
		var at := Vector3(stop[1],stop[2],stop[3])
		var kit: Array = Ledger.STOPS[stop[0]]
		var box := container(ground,kit[0],at,15.,stop[0],kit[1])
		roadside_gear.append(box.get_parent())
		var pieces: Array = plan.laybys[stop[0]]
		var station: Array = pieces[2]
		roadside_gear.append(place(ground,kit[2],at+Vector3(pieces[0],0,pieces[1]),-7.))
		roadside_gear.append(preload("res://scripts/world/badlands/street.gd").roadside(ground,at,station,index))
		for prop: Array in station.slice(5):
			roadside_gear.append(place(ground,prop[0],Vector3(at.x+prop[1],prop[4],at.z+prop[2]),prop[3]))
	for ins in insertions:
		var xz: Array = plan.radios["return_"+ins.id]
		var pin := Vector3(xz[0],ins.pos.y,xz[1])
		_station("return_"+ins.id,ins.name,pin,true,pin.direction_to(ins.pos))
	for row: Array in plan.exits:
		var at := Vector3(row[2],row[3],row[4])
		_station(row[0],row[1],at,row[5],play_limit.sample(at))
	preload("res://scripts/world/badlands/encounters.gd").new().place(self,plan)
	finish_build()
	if DisplayServer.get_name()!="headless":
		_dust()
	get_tree().physics_frame.connect(_signs,CONNECT_ONE_SHOT)
	get_tree().physics_frame.connect(_ground_beacons,CONNECT_ONE_SHOT)
	light_for_hour(conditions.get("climate",{}).get("start_hour",9.7))

func _signs() -> void:
	preload("res://scripts/world/badlands/wayfinding.gd").place(get_node("Districts"),plan.sites,GUIDES)

func _dust() -> void:
	var strong: bool = conditions.get("weather")=="fog"
	dust.shader = preload("res://scripts/world/badlands/windblown.gdshader")
	dust.set_shader_parameter("opacity",.337 if strong else .19)
	var rng := RandomNumberGenerator.new()
	rng.seed = 322
	for at: Vector3 in [Vector3(1280,31.41,1679),Vector3(-1031,8.3,1308),Vector3(785,22.92,1467),Vector3(1598,37.3,2048)]:
		var patch := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		var quad := QuadMesh.new()
		quad.size = Vector2(23.,5.4) if strong else Vector2(13.,2.13)
		mm.mesh = quad
		mm.instance_count = 31 if strong else 9
		for j in mm.instance_count:
			mm.set_instance_transform(j,Transform3D(Basis.IDENTITY,Vector3(rng.randf_range(-27,24),rng.randf_range(-1.4,.2),rng.randf_range(-12,12))))
			mm.set_instance_custom_data(j,Color(rng.randf(),rng.randf(),0.,0.))
		patch.multimesh = mm
		patch.material_override = dust
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.position = at
		patch.extra_cull_margin = 44.
		patch.visibility_range_end = 336.
		add_child(patch)

func _physics_process(_delta: float) -> void:
	var raid := get_parent() as Raid
	if raid and raid.started and not raid.finished and is_instance_valid(raid.player):
		var eyes := PackedVector3Array()
		for player: Player in raid.field_squad():
			eyes.append(player.global_position)
		if eyes.is_empty():
			eyes.append(raid.player.global_position)
		land.focus_group(eyes)

func ambience_track_at(at: Vector3, previous: String = "") -> String:
	return washes.ambience(at,previous,daylight_hour)

func light_for_hour(hour: float) -> void:
	daylight_hour = hour
	super.light_for_hour(hour)
	if not basin_sky.shader:
		return
	var late := DayCycle.lateness(hour)
	var night := DayCycle.darkness(hour)
	var daylight := 1.-night
	var fog: bool = conditions.get("weather")=="fog"
	basin_sky.set_shader_parameter("twilight",late)
	basin_sky.set_shader_parameter("night",night)
	basin_sky.set_shader_parameter("drift",(hour-9.7)*.13)
	basin_sky.set_shader_parameter("sunlight",_sun.basis.z)
	basin_sky.set_shader_parameter("storm",.913 if fog else .13*late)
	if land.strip:
		land.strip.material_override.set_shader_parameter("night",night)
	if dust.shader:
		dust.set_shader_parameter("sunlight",Color("c29975").lerp(Color("cd7341"),late).lerp(Color("283145"),night))
	var strength := lerpf(1.697,1.464,late)*smoothstep(-1.,5.,DayCycle.sun_elevation(hour))
	_sun.light_energy = (strength+night*.174)*(.54 if fog else 1.)
	washes.update_daylight(_sun.light_energy*daylight)
	_sun.light_color = Color("fff2dc").lerp(Color("ffac72"),late).lerp(Color("a2b6ed"),night)
	_env.ambient_light_color = Color("acbfe2").lerp(Color("8ba5cf"),night)
	grade.set_time(late,night,lerpf(lerpf(.384,.489,late),.103,night),.049)
	for lamp in get_tree().get_nodes_in_group("river_streetlights"):
		if is_ancestor_of(lamp):
			lamp.light_energy = 1.86*night
	for lamp in get_tree().get_nodes_in_group("mercy_daylight"):
		if is_ancestor_of(lamp):
			lamp.light_energy = daylight*.53

func _room(root: Node3D, key: String, info: Dictionary) -> void:
	var room: MapBuilding = BUILD[key].new() if BUILD.has(key) else preload("res://scripts/world/badlands/street_block.gd").new()
	room.name = key
	room.position = Vector3(info.anchor[0],info.floor_y,info.anchor[1])
	room.rotation_degrees.y = info.yaw
	root.add_child(room)
	if "preview" in room:
		room.preview = false
	room.build(info)
	room.set_meta("building",true)
	if key=="cottage":
		room.footprint = Rect2(0,0,14.62,10.13)
	bld(info.role,flat_rect(room.transform,room.footprint))
	if key!="shade":
		for r: Array in info.rooms:
			var area := Rect2(r[-5],r[-4],r[-3]-r[-5],r[-2]-r[-4])
			add_thermal_room(room.transform,area,"office",info.role,false)
	# Allocate in the same district order as the original stores roll.
	# Mission cargo and the locked isolation case retain their own grids.
	var supply: String = info.get("stock",SERVICES.get(key,Ledger.TABLES[int(info.site)]))
	if key not in ["shade","custody"]:
		preload("res://scripts/world/environmental_loot.gd").install(self,room,info,supply)
	for id: String in info.containers:
		var at: Array = info.points[id]
		var p := Vector3(at[0],.008,at[1])
		if id=="stores":
			if key!="custody":
				push_error("Obsolete centralized supplies in "+key+" — rebuild River Bend")
				continue
			var box := container(room,info.containers[id],p,at[2],info.role,supply)
			box.locked = supply=="bl_isolation"
		else:
			_cargo(room,int(info.site),info.containers[id],p,at[2])

func _cargo(root: Node3D, index: int, kind: String, pos: Vector3, yaw: float) -> void:
	var label: String = plan.sites[index][0]
	var required := Ledger.CARGO.has(index)
	if required:
		label += " driver's suitcase" if kind=="suitcase" else " courier crate"
	var box := container(root,kind,pos,yaw,label,"bl_courier" if required else "quick_bag")
	if required:
		var item := ItemStack.create(Ledger.CARGO[index])
		item.found_in_raid = true
		if not box.grid.add_auto(item):
			push_error("Missing space for "+item.id)

func _transfer(root: Node3D) -> void:
	for group: Dictionary in plan.yards:
		var origin := Vector3(group.anchor[0],group.anchor[1],group.anchor[2])
		var pose := Transform3D(Basis(Vector3.UP,deg_to_rad(group.yaw)),origin)
		for row: Array in group.items:
			var p := pose*Vector3(row[1],.006,row[2])
			var yaw: float = group.yaw+row[3]
			if row[0]=="stores":
				container(root,"metal_crate",p,yaw,group.name,Ledger.TABLES[int(group.site)])
			if row[0]=="cargo":
				_cargo(root,int(group.site),"crate",p,yaw)

func road_navigation() -> NavigationMesh:
	_bytes.data_array = FileAccess.get_file_as_bytes("res://data/terrain/river_bend_nav.gz").decompress_dynamic(-1,FileAccess.COMPRESSION_GZIP)
	var nav := NavigationMesh.new()
	nav.vertices = _block().to_vector3_array()
	var triangles := _block().to_int32_array()
	for i in range(0,triangles.size(),3):
		nav.add_polygon(triangles.slice(i,i+3))
	_bytes.clear()
	return nav
