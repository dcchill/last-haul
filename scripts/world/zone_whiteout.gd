extends ZoneOutdoor
## Borealis owns its terrain, lighting adjustments and local navigation extent.
const MANIFEST := preload("res://scripts/world/whiteout/manifest.gd")
const Terrain := preload("res://scripts/world/whiteout/terrain.gd")
const REVISION := 30
var observatory := preload("res://scripts/world/whiteout/observatory.gd").new()
const PLANS := "res://data/terrain/whiteout_plans.json"
var plans: Dictionary
var sectors: Array = []
var panes: Array = []
var bulkheads: Array = []
var security := {}
var service_exit: ExtractionPoint
var cable_exit: ExtractionPoint
var _departure: ColorRect
var survey := preload("res://scripts/world/whiteout/survey.gd").new()
var acoustics := preload("res://scripts/world/whiteout/acoustics.gd").new()
var population := preload("res://scripts/world/whiteout/population.gd").new()
var fitout := preload("res://scripts/world/whiteout/fitout.gd").new()
var archive := preload("res://scripts/world/whiteout/archive.gd").new()
var _stream_time := 0.0
var _solar_hour := 0.
var _under_rock := false
var _surface := []
const SECTOR_REACH := 57.0
const FITTING_REACH := 26.0
var _lift_sectors := {}

var terrain: Terrain
const Snow := preload("res://scripts/world/whiteout/snow.gd")
var snow: Snow
const FreightLift := preload("res://scripts/world/whiteout/lift.gd")
var lift: FreightLift

func districts() -> Array:
	return [{"rect":Terrain.AREA, "mood":"borealis"}]

func build(rng_: RandomNumberGenerator, conditions_: Dictionary) -> void:
	# Classify the surface using the chase camera's presented pose. Reading
	# its previous position on insertion can hide the entire mountainside.
	process_priority = 1
	plans = JSON.parse_string(FileAccess.get_file_as_string(PLANS))
	display_name = MANIFEST.TITLE
	bounds = Terrain.AREA
	nav_height = 268.0
	terrain = Terrain.new()
	terrain.name = "Terrain"
	add_child(terrain)
	for code: String in ["D01","E02","A01","C02"]:
		for cut in plans[code][0].cuts:
			var rect := Rect2(cut[0],cut[1],cut[2]-cut[0],cut[3]-cut[1])
			terrain.pits.append(flat_rect(get_node(code).transform,rect))
	terrain.build()
	for title: String in terrain.plan.insertions:
		var p: Array = terrain.plan.insertions[title]
		var point := Vector2(p[0],p[1])
		insertions.append({"name":title, "id":title.to_snake_case(), "pos":terrain.ground(point),
			"yaw":rad_to_deg(atan2(point.x,point.y))})
	build_outdoor(rng_, conditions_, insertions[0].id)
	snow = Snow.new()
	snow.name = "Snow"
	add_child(snow)
	snow.build(terrain)
	terrain.bind_drift(snow.drift)
	lift = FreightLift.new()
	lift.name = "FreightLift"
	add_child(lift)
	lift.build(self)
	for sector in sectors:
		for riser in sector.decks[0].get("risers",[]):
			var at := Vector3(riser[0]-2,0,riser[1]-2 if riser[2]>0 else riser[1]-riser[5]-1.72)
			var size := Vector3(4,riser[3],riser[5]+3.72)
			thermal_rooms.append({"aabb":sector.transform*AABB(at,size),"building":String(sector.name),
				"kind":"stairs","ruin":false})
	for r in thermal_rooms:
		var b := get_node_or_null(NodePath(String(r.building)))
		if b is MapBuilding:
			var top := float(b.decks[-1].h+b.decks[-1].y)
			var rect: Rect2 = b.footprint
			r["shell"] = b.transform*AABB(Vector3(rect.position.x,0,rect.position.y),Vector3(rect.size.x,top,rect.size.y))
	var works := preload("res://scripts/world/whiteout/works.gd").new()
	works.name = "Plant"
	add_child(works)
	works.build(self)
	var alpine := preload("res://scripts/world/whiteout/alpine.gd").new()
	alpine.name = "Alpine"
	add_child(alpine)
	alpine.build(terrain,insertions)
	grade.base_density = 0.005 if conditions_.get("weather","") == "fog" else 0.00132
	_env.tonemap_exposure = 1.08
	_env.adjustment_saturation = 1.0
	_env.glow_intensity = 0.19
	_env.glow_bloom = 0.01
	_env.volumetric_fog_length = 88.0
	_env.ssao_radius = 0.8
	_sun.directional_shadow_blend_splits = true
	_chart_routes(terrain.plan.walks,2.8,Color(.81,.72,.52,.74))
	_chart_routes(terrain.plan.roads,7.0,Color(.35,.32,.28,.8))
	for title: String in terrain.plan.exits:
		if title == "Cable Car":
			continue
		var p: Array = terrain.plan.exits[title]
		extraction(title.to_snake_case(),title,terrain.ground(Vector2(p[0],p[1])),Vector3.ZERO,"",4.0)
	survey.setup(self)
	observatory.build(self)
	acoustics.setup(self)
	preload("res://scripts/world/whiteout/operations.gd").new().build(self)
	archive.prepare(self)
	if not conditions_.get("whiteout_clear",false):
		population.build(self)
	_surface = [terrain,works,alpine,_sun]
	for b in survey.catalogue.values():
		if b.level=="":
			_surface.append(b)
	if lift.powered and DisplayServer.get_name() != "headless":
		_prepare_landings()

# Unlabelled surface routes share the FIELD OS Roads toggle. Leave plans
# and discoveries to the survey system.
func _chart_routes(lines: Dictionary, width: float, color: Color) -> void:
	for line: Array in lines.values():
		var points := PackedVector2Array()
		for vertex: Array in line:
			points.append(Vector2(vertex[0],vertex[1]))
		map_data.shapes.append({"points":points,"width":width,"color":color,"filled":false,"road":true})

# A through ride can cross three visibility boundaries. Prepare the geometry
# in sight of the car once during deployment. Only the camera changes which
# levels are visible, including when the car is called from another floor.
func _prepare_landings() -> void:
	const CAR_RADIUS := 3.0
	for sector in sectors:
		var p: Vector3 = sector.to_local(lift.global_position)
		var pos := Vector2(p.x,p.z)
		var rect: Rect2 = sector.footprint
		if pos.distance_to(pos.clamp(rect.position,rect.end)) > SECTOR_REACH+CAR_RADIUS:
			continue
		_lift_sectors[sector] = true
		sector.visible = false
		sector.load_visuals()
		if rect.grow(FITTING_REACH+CAR_RADIUS).has_point(pos):
			fitout.show_fittings(sector)
			sector.fittings.visible = false
	var hall := get_node("D01")
	fitout.show_fittings(hall)
	hall.fittings.visible = false

func update_visited(pos: Vector3) -> void:
	survey.record(pos)
	if not survey.below:
		super.update_visited(pos)
	else:
		current_building = -1

func nav_aabb() -> AABB:
	return AABB(Vector3(-600,-8,-600),Vector3(1200,nav_height+8.0,1200))

func nav_key() -> String:
	return super.nav_key() + "#borealis-%d" % REVISION

func has_shaft(tile: Rect2) -> bool:
	for pit: Rect2 in terrain.pits:
		if tile.intersects(pit):
			return true
	return false

func routes_ready(map: RID, regions: Array) -> bool:
	for region: NavigationRegion3D in regions:
		if NavigationServer3D.region_get_iteration_id(region.get_rid()) == 0:
			return false
	for ins in insertions:
		if NavigationServer3D.map_get_closest_point(map,ins.pos).distance_to(ins.pos) > 1.0:
			return false
	return true

func stream_at(point: Vector3, immediate := false) -> void:
	# Keep navigation solids and the thermal/interaction records resident.
	# Assemble one nearby station per update. Hysteresis prevents oscillation
	# on a bulkhead, and the shaft envelope is available above a landing.
	var selected: Node3D
	var best := INF
	# Only cull beyond the roof of a sealed level. Leave headroom for the
	# daylight landing at each shaft. Neither collision nor AI follows visibility.
	var covered := point.y+5.2<terrain.height_at(point.x,point.z)
	if covered!=_under_rock and DisplayServer.get_name()!="headless":
		_under_rock = covered
		for obj in _surface:
			obj.visible = not covered
	for sector in sectors:
		var p: Vector3 = sector.to_local(point)
		var dy := absf(p.y-2.0)
		var dx := maxf(0,absf(p.x)-sector.footprint.size.x*.5)
		var dz := maxf(0,absf(p.z)-sector.footprint.size.y*.5)
		var dist := Vector2(dx,dz).length()
		var shaft: bool = sector.decks[0].has("risers") and dist < 10 and p.y > -2 and p.y < sector.decks[0].risers[0][3]+5
		var near: bool = shaft or (covered and dist < SECTOR_REACH and dy < 5.8)
		sector.visible = near
		if not shaft and (dist > 68 or dy > 13) and not _lift_sectors.has(sector):
			sector.unload_visuals()
		elif not sector.scenery and near:
			if immediate:
				sector.load_visuals()
			elif dist+dy < best:
				selected = sector
				best = dist+dy
	if DisplayServer.get_name()!="headless":
		for block in survey.catalogue.values():
			var local: Vector3 = block.to_local(point)
			var see: bool = block.visible and block.footprint.grow(FITTING_REACH).has_point(Vector2(local.x,local.z))
			if see and not block.fittings:
				fitout.show_fittings(block)
			if block.fittings:
				block.fittings.visible = see
	if selected:
		selected.load_visuals()

func condition_rooms(world: ThermalWorld) -> void:
	if world.climate.get("id","") != "borealis":
		return
	var session := get_parent() as Raid
	if session and not session.started:
		world.set_physics_process(false)
		session.ready_to_play.connect(world.set_physics_process.bind(true),CONNECT_ONE_SHOT)
	snow.world = world
	var heat: Dictionary = conditions.heat
	var profile: Dictionary = conditions.facility
	for v in world.volumes:
		var code := v.label.get_slice("/",0)
		var b := get_node_or_null(code)
		if not b is MapBuilding:
			continue
		var serviced: bool = not code.left(1) in profile.disabled
		var target := float(heat.shelter if serviced else heat.unheated)
		v.control = .87*float(profile.heating) if serviced else .24
		v.tau = 145.0
		if b.level != "":
			target = heat[b.level]
			v.control = .98
			v.leak = .03
			v.shelter = 1.0
		elif code=="F07":
			v.control = .98
			target = heat.shelter
		elif code=="D01":
			target = heat.plant
			v.control = .89
			v.heat_bias = 5.0
			if v.kind != "building" and v.aabb.get_center().z < 166.0:
				target = heat["return"]
		v.setpoint_c = target
		v.settle(world.state)
	world.ticked.connect(_weather_tick.bind(world))

func _weather_tick(dt: float, world: ThermalWorld) -> void:
	grade.base_density = .00132+.0018*world.state.cloud+.036*pow(world.state.snow,3)
	terrain.accumulate(dt,world.state.snow)

func local_weather(raid: Raid) -> String:
	var air := ThermalSample.new()
	raid.thermal.sample(raid.player.global_position+Vector3.UP,air)
	var t := air.air_c
	var value := "Warm" if t>21 else ("Cool" if t>8 else ("Cold" if t>0 else ("Freezing" if t> -20 else "Extreme cold")))
	if raid.player.loadout.count_item("wo_probe")>0:
		value = "%.1f Â°C" % t
	var sky: String = ["Clear","Overcast","Light snow","Heavy snow","Whiteout"][clampi(roundi(raid.thermal.state.severity),0,4)]
	return "%s  /  %s" % [sky,value]

func deadline_reached(raid: Raid, dt: float) -> bool:
	population.step(dt)
	if cable_exit and (cable_exit.state=="calling" or _departure) and DisplayServer.get_name()!="headless":
		_fade_cable(raid.player.dead)
	if service_exit and service_exit.state=="locked" and raid.player.global_position.distance_squared_to(service_exit.global_position)<49 and raid.player.loadout.count_item("wo_security")>0:
		service_exit.unlock()
	var left := float(conditions.get("deadline",3000))-raid.elapsed
	acoustics.tick(raid,left)
	return left <= 0 and not raid.player.dead

func _fade_cable(dead: bool) -> void:
	if not _departure:
		var shade := CanvasLayer.new()
		shade.layer = 45
		add_child(shade)
		_departure = ColorRect.new()
		_departure.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.add_child(_departure)
		_departure.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var alpha := 0.0 if dead else smoothstep(.89,.991,cable_exit.progress())
	_departure.visible = alpha>0
	_departure.color = Color(.008,.013,.022,alpha)

func _process(dt: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		_stream_time -= dt
		if _stream_time <= 0 and DisplayServer.get_name() != "headless":
			stream_at(camera.global_position)
			_stream_time = .1
		camera.far = 96.0 if _under_rock else 13000.0

func sun_height() -> float:
	return 0.71

func _fog_colour(hour: float) -> Color:
	return Color(.53,.63,.76).lerp(Color(.32,.40,.52),DayCycle.lateness(hour)).lerp(Color(.14,.20,.28),DayCycle.darkness(hour))

func light_for_hour(hour: float) -> void:
	_solar_hour = hour
	super.light_for_hour(hour)

func adjust_look(look: Dictionary, late: float) -> void:
	var day := 1.0-late
	var fog: bool = conditions.get("weather","") == "fog"
	var cover := 1. if fog else 0.
	var climate: Dictionary = conditions.get("climate",{})
	var rate := snow.precipitation if snow else 0.
	if climate.has("bands"):
		# The raid packet describes the first band only. Sample it at
		# insertion, then use the thermal clock's interpolated storm state.
		var state := Climate.State.new()
		if snow and snow.world:
			state = snow.world.state
		else:
			Climate.sample(climate,0.,state)
		rate = state.snow
		cover = maxf(cover,state.cloud)
	elif climate.get("precip","") == "snow":
		rate = maxf(rate,climate.get("precip_rate",0.))
	cover = maxf(cover,rate)
	if climate.has("bands") or rate>0.:
		var local := {"weather":"fog" if fog else "clear"}
		var dry := sky_look(local,_solar_hour)
		local.climate = {"precip":"snow","precip_rate":rate}
		look.merge(_mix_looks(dry,sky_look(local,_solar_hour),cover),true)
	var clear := day*(1.-smoothstep(.05,.84,cover))
	# Keep the reflected blue of the snowfield while the sun is below the
	# ridge and the moon has yet to rise. The moon takes over gradually.
	var twilight := late*(1.0-smoothstep(.58,2.4,look.ambient_gain))
	look.sun_energy *= 1.55+day*0.43
	look.ambient *= 1.55+day*0.4
	look.ambient_gain *= 1.17
	look.shadow_blur *= 0.86
	look.sun_scatter *= 0.55
	look.sun_color = (look.sun_color as Color).lerp(Color(0.92,0.955,1.0), day*0.85)
	look.cloud_color = (look.cloud_color as Color).lerp(Color(0.65,0.72,0.83),day*.72)
	look.belly_color = (look.belly_color as Color).lerp(Color(0.36,0.43,0.54),day*.74)
	look.gap_color = (look.gap_color as Color).lerp(Color(0.86,0.94,1.0),day*.86)
	look.ambient_gain = lerpf(look.ambient_gain,1.88,twilight)
	look.cloud_color = (look.cloud_color as Color).lerp(Color(.29,.35,.43),twilight)
	look.belly_color = (look.belly_color as Color).lerp(Color(.20,.23,.29),twilight)
	look.gap_color = (look.gap_color as Color).lerp(Color(.43,.50,.61),twilight)
	look.ground_color = (look.ground_color as Color).lerp(Color(.13,.16,.23),twilight)
	# Colder sky openings between fronts and a warm, directional key.
	# Retain the existing twilight fill and full storm veil.
	look.sun_disc_radius = lerpf(look.sun_disc_radius,.32,clear)
	look.cloud_color = (look.cloud_color as Color).lerp(Color(.49,.65,.81),clear*.86)
	look.belly_color = (look.belly_color as Color).lerp(Color(.28,.47,.67),clear*.91)
	look.gap_color = (look.gap_color as Color).lerp(Color(.91,.94,.98),clear)
	look.ground_color = (look.ground_color as Color).lerp(Color(.43,.49,.56),day*.67)
	look.sun_color = (look.sun_color as Color).lerp(Color(1.,.965,.91),clear*.92)
	look.sun_energy *= 1.+.24*clear
	look.shadow_blur *= 1.-.29*clear
