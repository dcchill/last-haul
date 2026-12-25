extends RefCounted
## Roads and streams of the Woodlands, baked from tools/maps/woodlands.

var t

func test_live_foliage_distance() -> void:
	var saved := Game.settings.duplicate()
	Game.settings.merge({"vegetation": 2, "foliage_distance": 50}, true)
	var terrain := DemTerrain.new()
	t.add_child(terrain)
	var at := Vector3(-2908, terrain.height_at(-2908, -2068) + 1.65, -2068)
	terrain.prime([at])
	var batch: MultiMeshInstance3D
	for tile: Node3D in terrain._grass.tiles.values():
		if tile.get_child_count():
			batch = tile.get_child(0)
			break
	var initial := batch.visibility_range_end
	var count: int = terrain._grass.tiles.size()
	var far_count: int = terrain._far_grass.tiles.size()
	var far_mesh := terrain._far_tuft
	var far_mat := far_mesh.surface_get_material(0) as ShaderMaterial
	t.check(far_mesh.get_faces().size() < terrain._plants.meshes.pasture0.get_faces().size(), "far grass uses fewer triangles")
	t.check(far_mat.get_shader_parameter("fade_far").y == 54.0, "distant grass uses saved distance")
	t.check(terrain._reach == 24.0, "deployment uses saved foliage distance")
	for percent: int in [150, 125, 100, 75, 50]:
		terrain._streamed_at = Vector2(at.x, at.z)
		Game.settings.foliage_distance = percent
		Game.settings_changed.emit()
		var reach := 48.0 * percent / 100.0
		var start: Vector2 = far_mat.get_shader_parameter("fade_near")
		var end: Vector2 = far_mat.get_shader_parameter("fade_far")
		t.check(start.x == reach * 0.5 and start.y < reach, "grass LOD overlaps the close fade")
		t.check(end.x > reach and end.y == reach * DemTerrain.FAR_GRASS_SCALE, "grass LOD extends coverage")
		t.check(terrain._streamed_at == Vector2.INF, "stationary camera refreshes")
		t.check(is_equal_approx(batch.visibility_range_end, initial + reach - 24.0), "existing batches retain padding")
		for mesh: Mesh in terrain._plants.ground:
			for i in mesh.get_surface_count():
				var mat := mesh.surface_get_material(i) as ShaderMaterial
				t.check(mat.get_shader_parameter("fade_far").y == reach, "ground fade follows distance")
		terrain._stream_plants(at, true)
		if percent == 150:
			t.check(terrain._grass.tiles.size() > count, "longer distance streams more tiles")
			t.check(terrain._far_grass.tiles.size() > far_count, "longer distance streams more distant grass")
			var batches := 0
			var valid := true
			for tile: Node3D in terrain._far_grass.tiles.values():
				for distant: MultiMeshInstance3D in tile.get_children():
					batches += 1
					valid = valid and distant.multimesh.mesh in [far_mesh,terrain._plants.meshes.edge_brush] and distant.visibility_range_end >= end.y
			t.check(batches > 0 and valid, "new and existing grass LOD batches cover the fade")
	terrain.free()
	Game.settings.merge(saved, true)
	Game.settings_changed.emit()

func _terrain() -> DemTerrain:
	var terrain := DemTerrain.new()
	terrain.load_data()
	return terrain

func test_mask_matches_features() -> void:
	var terrain := _terrain()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DemTerrain.FEATURES))
	t.check(data.roads.size() > 100 and data.rivers.size() > 500, "roads and streams are loaded")
	# The mask carries the cleaned spline roads, not every traced strand.
	var net := RoadNetwork.load_default()
	var on_road := 0
	for r in net.roads:
		var p: Vector3 = r.pts[r.pts.size() / 2]
		if terrain.feature_at(p.x, p.z).x > 0.5:
			on_road += 1
	var on_water := 0
	for line: Dictionary in data.rivers:
		var p: Array = line.p[line.p.size() / 2]
		if terrain.feature_at(p[0], p[1]).y > 0.3:
			on_water += 1
	t.check(on_road >= net.roads.size() * 0.95, "the road mask covers the spline roads (%d of %d)" % [on_road, net.roads.size()])
	t.check(on_water >= data.rivers.size() * 0.95, "the stream mask covers the traced streams (%d of %d)" % [on_water, data.rivers.size()])
	t.eq(terrain.feature_at(-4400, -6900), Vector2.ZERO, "open ground carries no feature")
	terrain.free()

func test_streams_lie_below_their_banks() -> void:
	var terrain := _terrain()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DemTerrain.FEATURES))
	var checked := 0
	var low := 0
	for k in range(0, data.rivers.size(), 7):
		var line: Dictionary = data.rivers[k]
		var p: Array = line.p[line.p.size() / 2]
		var bed := terrain.height_at(p[0], p[1])
		var bank := 0.0
		for d in [Vector2(9, 0), Vector2(-9, 0), Vector2(0, 9), Vector2(0, -9)]:
			bank = maxf(bank, terrain.height_at(p[0] + d.x, p[1] + d.y))
		checked += 1
		if bed <= bank - 0.2:
			low += 1
	t.check(low >= checked * 0.9, "stream beds are cut below the ground beside them (%d of %d)" % [low, checked])
	terrain.free()

func test_water_is_built() -> void:
	var terrain := _terrain()
	terrain.add_child(Node3D.new())
	terrain._build_water()
	var streams := terrain.get_children().filter(func(n): return n.name.begins_with("Stream_"))
	t.check(streams.size() > 10, "stream water is built in chunks (%d)" % streams.size())
	terrain.free()

func test_cove_scatter_keeps_trunk_collision_in_sync() -> void:
	var terrain := _terrain()
	var p := DemTerrain.OFFICE
	var area := Rect2(p.x-64,p.z-64,128,128)
	var trees := terrain._trees_in(area)
	t.check(not trees.is_empty(), "the surveyed roadside has a forest")
	t.eq(trees, terrain._trees_in(area), "repeat sampling for solids and MultiMeshes is deterministic")
	var in_yard := 0
	for tree in trees:
		var at: Vector3 = tree[0].origin
		if DemTerrain.YARD.has_point(Vector2(at.x,at.z)):
			in_yard += 1
	t.eq(in_yard, 0, "standing trunks leave the survey office clear")
	terrain.free()

func test_store_verge() -> void:
	var terrain := _terrain()
	var site := preload("res://scripts/world/terrain/store_verge.gd").new()
	site.build(terrain)
	# Scatter starts at the preceding grid boundary. Keep the sample inside
	# the plot by one tree cell so the check does not include its neighbours.
	var sample := site.PLOT.grow(-DemTerrain.TREE_CELL)
	t.check(terrain._plan_trees(sample).is_empty(), "old trees cannot respawn inside the store grove")
	for distant in [false,true]:
		t.check(terrain._plan_grass(sample,distant).is_empty(), "old grass excluded at both detail levels")
	var trunks := site.get_node("Trunks")
	var count := 0
	for child in site.get_children():
		if child is MultiMeshInstance3D and child.name.begins_with("fir"):
			count += child.multimesh.instance_count
	t.eq(trunks.get_child_count(), count, "store fir colliders match the canopy instances")
	t.check(count > 0, "store surroundings include mature trees")
	for solid: CollisionShape3D in trunks.get_children():
		var at := site.position+solid.position
		var inside_lane := absf(at.z-255.)<1.8 and at.x > -2163.
		inside_lane = inside_lane or (absf(at.x+2164.6)<1.8 and at.z > 256.)
		t.check(not inside_lane,"store delivery lanes stay open")
	terrain.apply_rain(.57)
	for mat: ShaderMaterial in site.finishes.values():
		t.check(is_equal_approx(mat.get_shader_parameter("rain"),.57),"store plants receive rain")
		for channel in ["pigment","relief","arm"]:
			t.check(mat.get_shader_parameter(channel) is Texture2D, mat.resource_name+" "+channel)
	terrain.free()

func test_station_footpath_and_survey_network() -> void:
	Profile.new_profile()
	var raid := Raid.new()
	raid.headless_test = true
	raid.setup(Raid.roll_conditions(1, [], "woodlands"))
	t.add_child(raid)
	while not raid.started:
		await t.get_tree().process_frame
	var zone: ZoneWoodlands = raid.zone
	var office := zone.get_node("Station07/DispatchOffice")
	for part in ["workstation", "chair", "lockers", "shell", "shade"]:
		var mesh := office.get_node_or_null(part) as MeshInstance3D
		t.check(mesh != null, "Station 07 imported "+part)
		if not mesh:
			continue
		if part == "shade":
			t.eq(mesh.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "shadow proxy hidden")
		else:
			for slot in mesh.mesh.get_surface_count():
				t.check(mesh.get_surface_override_material(slot) != null, "station finish bound on "+part)
	t.eq(zone.extractions.size(), 0, "the survey office is not an exit")
	t.eq(zone.containers.size(), 0, "set dressing does not spawn loot")
	t.eq(zone.enemy_spawns.size(), 0, "no scene spawners needed on the terrain")
	t.check(raid.drifters.pop.id.size()>0 and raid.drifters.pop.conserved(), "settlement Drifters use terrain heights")
	var shoots := 0
	for ins in zone.insertions:
		var start := Vector2(ins.pos.x,ins.pos.z)
		var groups := []
		for i in DemTerrain.RECOVERY.BRUSH+1:
			groups.append([])
		DemTerrain.RECOVERY.edge_brush(zone.terrain, Rect2(start-Vector2.ONE*23.,Vector2.ONE*46.),groups)
		var clear := true
		for shoot: Transform3D in groups[DemTerrain.RECOVERY.BRUSH]:
			if Vector2(shoot.origin.x,shoot.origin.z).distance_to(start) <= 17.:
				shoots += 1
				clear = clear and shoot.basis.y.length() < 1.
		t.check(clear,"short coppice at the clearing edge for "+ins.id)
		var marker := zone.get_node_or_null("Survey_"+ins.id)
		t.check(marker != null, "survey marker for "+ins.id)
		if marker:
			t.check(marker.position.distance_to(ins.pos)>5.0, "clear player start at "+ins.id)
			if ins.id=="woodlands_southeast":
				for x in [.184,.789,1.394]:
					for z in [-.33,.33]:
						var edge: Vector3 = marker.to_global(Vector3(x,.712,z))
						t.check(zone.terrain.plot_at(Vector2(edge.x,edge.z),true),"sample bench clear of growth")
						t.check(edge.y-zone.terrain.height_at(edge.x,edge.z)>.35,"sample bench above grade")
	t.check(shoots > 0,"retain young growth around survey clearings")
	var p := raid.player
	var door := DemTerrain.OFFICE+Vector3(-1.43,0,-4.9)
	door.y = zone.terrain.height_at(door.x,door.z)+0.18
	zone.terrain._ensure_solid(door,1,100)
	p.global_position = door
	p._yaw = PI
	p.intent_override = DPMIntent.new()
	for frame in 16:
		await t.get_tree().physics_frame
	t.check(p.is_on_floor(),"solid road at approach")
	t.check(absf(p.position.y-zone.terrain.height_at(door.x,door.z))<0.02,"approach follows graded terrain")
	p.intent_override.move = Vector2(0,-1)
	for frame in 180:
		await t.get_tree().physics_frame
		if p.position.z>DemTerrain.OFFICE.z:
			break
	p.intent_override.move = Vector2.ZERO
	for frame in 18:
		await t.get_tree().physics_frame
	t.check(p.position.z>DemTerrain.OFFICE.z-1.5 and p.is_on_floor(),"player walks through open door")
	t.check(absf(p.position.y-DemTerrain.OFFICE.y)<0.04,"floor collision follows the visible office")
	zone.update_visited(p.position)
	t.check(zone.current_building>=0,"office shown on the raid map")
	p.intent_override.move = Vector2(0,-1)
	for frame in 80:
		await t.get_tree().physics_frame
	t.check(p.position.z<DemTerrain.OFFICE.z+2.0,"back wall blocks player")
	raid.free()

func test_settlement_routes() -> void:
	Profile.new_profile()
	var raid := Raid.new()
	raid.headless_test = true
	raid.setup(Raid.roll_conditions(1, [], "woodlands"))
	t.add_child(raid)
	while not raid.started:
		await t.get_tree().process_frame
	var zone: ZoneWoodlands = raid.zone
	var lots := zone.get_node("Settlements")
	t.eq(lots.get_child_count(),26,"Woodlands settlement count")
	var p := raid.player
	p.intent_override = DPMIntent.new()
	var accessible := 0
	for lot in lots.get_children():
		var clear := true
		for i in range(-ceili(lot.w),ceili(lot.w)+1):
			for j in range(-ceili(lot.d),ceili(lot.d)+1):
				var pt: Vector3 = lot.to_global(Vector3(i,0,j))
				var feature := zone.terrain.feature_at(pt.x,pt.z)
				clear = clear and maxf(feature.x,feature.y)<0.5 and lot.land(i,j)<0
		t.check(clear,"dry footprint above ground and off road at "+lot.title)
		if not lot.ruin:
			t.check(zone.terrain.plot_at(Vector2(lot.position.x,lot.position.z),true),"clear floor at "+lot.title)
		if not lot.opened:
			continue
		accessible += 1
		var approach: Vector3 = lot.to_global(Vector3(0,0,lot.d+4.6))
		approach.y = zone.terrain.height_at(approach.x,approach.z)+0.25
		zone.terrain._ensure_solid(approach,1,100)
		p.global_position = approach
		p.velocity = Vector3.ZERO
		p._yaw = lot.rotation.y
		await _walk(p,lot,lot.d-1.1,0.0)
		zone.update_visited(p.position)
		t.check(zone.current_building>=0 and zone.map_data.buildings[zone.current_building].name==lot.title,"visit "+lot.title)
		if lot.title=="General Store":
			_market(zone,lot)
		if lot.title in ["Ridge Cabin","Hollow Cabin","Meadow Cabin"]:
			await _cabin_return(p,lot)
		if lot.title=="Meadow Cabin":
			t.eq(lot.window_spill.size(),4,"Meadow sash and door lights")
			zone.light_for_hour(22.)
			for light in lot.window_spill:
				t.check(light.light_energy<.05,"Meadow spill switches off at night")
			zone.light_for_hour(10.)
			for light in lot.window_spill:
				t.check(light.light_energy>.5,"daylight through Meadow openings")
		if lot.barn:
			# Keep the landing, troughs, cart and hay off the trailer path.
			for target in [3.6,-.8,-5.57]:
				await _walk(p,lot,target,0.)
			t.check(absf(lot.to_local(p.position).x)<.35,"clear feed aisle")
		if lot.home:
			p.global_position = lot.to_global(Vector3(4.78,0.12,3.92))
			p.velocity = Vector3.ZERO
			await _walk(p,lot,-3.58,3.0)
	t.eq(accessible,8,"open interiors")
	raid.free()

# A regenerated lot must still use the replacement shell and actual furniture
# extents. There is no live supply roll or rear door interaction on this map.
func _market(zone: ZoneWoodlands,lot) -> void:
	t.eq(zone.insertions.size(),4,"four Woodlands starts")
	t.check(zone.containers.is_empty() and zone.extractions.is_empty(),"exploration only")
	t.eq(lot.storage_locations.size(),7,"reserved storage count")
	var fixtures := {}
	for support: Dictionary in lot.storage_locations:
		fixtures[support.fixture] = fixtures.get(support.fixture,0)+1
		t.check(support.bounds.has_volume(),"storage uses real bounds")
	t.eq(fixtures,{"store_shelf":6,"crate":1},"six paired runs and one crate")
	var bays := {}
	for node in lot.get_children():
		if not node is MultiMeshInstance3D:
			continue
		var mesh: Mesh = node.multimesh.mesh
		if mesh.resource_name not in ["wall_bay","low_bay"]:
			continue
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i) as ShaderMaterial
			if mat and mat.shader == preload("res://shaders/cove_shelf.gdshader"):
				var atlas := mat.get_shader_parameter("contact") as Texture2D
				t.check(atlas and atlas.get_size()==Vector2(18*128,5*64),"shelf contact map")
				bays[mesh.resource_name] = node.multimesh.instance_count
	t.eq(bays,{"wall_bay":12,"low_bay":6},"one contact column per installed bay")
	var shell := lot.get_node("MillCreek") as Node3D
	for slot in ["Shell__brick","Shell__floor","Forecourt__paving","Entrance__pine"]:
		var mesh := shell.get_node(slot) as MeshInstance3D
		var finish := mesh.material_override as ShaderMaterial
		t.check(mesh.mesh.surface_get_array_len(0)>0,slot+" has imported geometry")
		for key in ["base","arm","relief"]:
			t.check(finish.get_shader_parameter(key) is Texture2D,slot+" "+key)
	var space := zone.get_world_3d().direct_space_state
	for probe in [[Vector3(3.,1.3,5.7), Vector3(3.,1.3,4.4),"glass"],
			[Vector3(3.51,1.22,-3.62), Vector3(3.51,1.22,-5.3),"concrete"],
			[Vector3(-.17,.7,0), Vector3(-2.3,.7,0),"wood"],
			[Vector3(.15,1.,0), Vector3(1.73,1.,0),"metal"]]:
		var ray := PhysicsRayQueryParameters3D.create(lot.to_global(probe[0]),lot.to_global(probe[1]),1)
		var hit := space.intersect_ray(ray)
		t.check(not hit.is_empty() and hit.collider.get_parent()==lot and hit.collider.get_meta("surface","")==probe[2],
				"store surface at "+str(probe[0]))


# Check the waist-high fixtures, the route to the back wall and the return
# over the ramp with the same controller used on the approach.
func _cabin_return(p: Player,lot) -> void:
	var label: String = lot.title
	t.eq(lot.storage_locations.size(),1,"one dormant table support at "+label)
	if lot.storage_locations.size()==1:
		t.eq(lot.storage_locations[0].fixture,"dining_table","dormant fixture identity at "+label)
	var space: PhysicsDirectSpaceState3D = lot.get_world_3d().direct_space_state
	for probe in [[Vector3(0,1.6,-1.),Vector3(0,1.6,-lot.d-.4),"glass"],
			[Vector3(0,.71,-1.),Vector3(0,.71,-lot.d+.35),"wood"],
			[Vector3(-lot.w+.91,.57,-.51),Vector3(-lot.w+.91,.57,-lot.d+.34),"concrete"],
			[Vector3(-lot.w+1.25,.47,-lot.d-2.),Vector3(-lot.w+1.25,.47,-lot.d-.1),"wood"]]:
		var ray := PhysicsRayQueryParameters3D.create(lot.to_global(probe[0]),lot.to_global(probe[1]),1)
		var hit := space.intersect_ray(ray)
		t.check(not hit.is_empty() and hit.collider.get_parent()==lot and hit.collider.get_meta("surface","")==probe[2],
				"surface at %s %s" % [label,probe[0]])
	await _walk(p,lot,-.93,0.)
	p._yaw = lot.rotation.y + PI
	p.intent_override.move = Vector2(0,-1)
	for frame in 230:
		await t.get_tree().physics_frame
		if lot.to_local(p.position).z > lot.d+3.93:
			break
	p.intent_override.move = Vector2.ZERO
	for i in 24:
		await t.get_tree().physics_frame
	t.check(p.is_on_floor() and lot.to_local(p.position).z > lot.d+3.93,"returned from "+label)

func test_valley_routes_and_chart() -> void:
	Profile.new_profile()
	var raid := Raid.new()
	raid.headless_test = true
	raid.setup(Raid.roll_conditions(1, [], "woodlands"))
	t.add_child(raid)
	while not raid.started:
		await t.get_tree().process_frame
	var zone: ZoneWoodlands = raid.zone
	var terrain := zone.terrain
	t.eq(zone.bounds,Rect2(-4436,-3172,9884,5980),"inside the red line")
	t.check(terrain.survey_extent().encloses(zone.bounds),"backdrop extends beyond play")
	var relief: AtlasTexture = zone.map_data.backdrop
	t.check(absf(relief.get_size().aspect()-zone.bounds.size.aspect())<0.005,"chart scale")
	var aerial := load("res://data/field_maps/woodlands_aerial.res") as Texture2D
	t.check(absf(aerial.get_size().aspect()-zone.bounds.size.aspect())<0.005,"FIELD OS aerial scale")
	var walls := terrain.get_node("Boundary")
	t.eq(walls.get_child_count(),4,"four physical bounds")
	for ins in zone.insertions:
		t.check(zone.bounds.has_point(Vector2(ins.pos.x,ins.pos.z)),"insertion inside playable chart")
	for wall in walls.get_children():
		var point := Vector2(wall.position.x,wall.position.z)
		t.check(not zone.bounds.grow(-1).has_point(point) and zone.bounds.grow(1).has_point(point),"wall on chart edge")
	var p := raid.player
	p.intent_override = DPMIntent.new()
	await _check_school(zone,p)
	var keys := ["Eidolon bunker","Relay Station","Industrial Sawmill","Quarantine Zone","Small Town"]
	var marks := [Vector2(254,715),Vector2(282,982),Vector2(556,782),Vector2(693,740),Vector2(800,685)]
	for i in keys.size():
		var lot = zone.get_node("Valley/"+keys[i])
		var center := Vector2(lot.position.x,lot.position.z)
		var px := Vector2(50,50)+(center-terrain.survey_extent().position)*Vector2(986,1597)/terrain.survey_extent().size
		t.check(px.distance_to(marks[i])<10,"plan alignment "+keys[i])
		t.check(zone.map_data.pois.any(func(site): return site.name==lot.title and site.pos==center),"discovery "+keys[i])
		var start: Vector3 = lot.to_global(Vector3(0,0,lot.d+4.6))
		start.y = terrain.height_at(start.x,start.z)+0.25
		terrain._ensure_solid(start,1,100)
		p.global_position = start
		p.velocity = Vector3.ZERO
		p._yaw = lot.rotation.y
		await _walk(p,lot,lot.d-2.3,0.0)
		zone.update_visited(p.position)
		t.check(zone.current_building>=0,"entered "+keys[i])
		if keys[i]=="Small Town":
			var stock := 0
			var bays := 0
			for batch in lot.get_children():
				if batch is MultiMeshInstance3D:
					var id: String = batch.multimesh.mesh.resource_name
					if id.begins_with("sku_"):
						stock += batch.multimesh.instance_count
					if id=="wall_bay":
						bays += batch.multimesh.instance_count
			t.eq(bays,6,"cooperative display bays retained")
			t.check(stock>5 and stock<100,"limited cooperative display stock")
		if keys[i]=="Eidolon bunker":
			for side in [-1.,1.]:
				for z in [9.4,10.6,11.8,13.]:
					var a: Vector3 = lot.to_global(Vector3(9.8*side,7.,z))
					var ray := PhysicsRayQueryParameters3D.create(a,a-Vector3.UP*10.)
					var hit := p.get_world_3d().direct_space_state.intersect_ray(ray)
					t.check(not hit.is_empty() and hit.collider.get_meta("surface","")=="grass"
						and hit.position.y>lot.position.y+.12,"solid earth beside wing wall "+str(z))
	for name in ["Potter House","Orchard Cottage","Motor Service"]:
		var annex = zone.get_node("Valley/"+name)
		for fixture: Light3D in annex.find_children("*","Light3D",true,false):
			t.check(not fixture.visible,"unpowered "+name+" fixture")
		var start: Vector3 = annex.to_global(Vector3(0,0,annex.d+4.6))
		if name=="Motor Service":
			start.x -= 2.2
		start.y = terrain.height_at(start.x,start.z)+0.25
		terrain._ensure_solid(start,1,100)
		p.global_position = start
		p.velocity = Vector3.ZERO
		p._yaw = annex.rotation.y
		await _walk(p,annex,annex.d-1.4,0.0)
		zone.update_visited(p.position)
		t.check(zone.current_building>=0,"entered "+name)
		if name!="Motor Service":
			await _cabin_return(p,annex)
	# Both approaches to the timber crossing, including the off-deck transitions.
	for side in [-1,1]:
		var start := Vector3(646+side*22,0,412)
		start.y = terrain.height_at(start.x,start.z)+0.25
		terrain._ensure_solid(start,1,100)
		p.global_position = start
		p.velocity = Vector3.ZERO
		p._yaw = side*PI/2
		for frame in 20:
			await t.get_tree().physics_frame
		p.intent_override.move = Vector2(0,-1)
		for frame in 1100:
			await t.get_tree().physics_frame
			if (p.position.x-646)*side < -20:
				break
		p.intent_override.move = Vector2.ZERO
		for frame in 20:
			await t.get_tree().physics_frame
		t.check((p.position.x-646)*side < -20 and p.is_on_floor(),"mill crossing "+str(p.position))
	for route in zone.map_data.shapes:
		if route.filled:
			continue
		var pts: PackedVector2Array = route.points
		var clear := true
		var steepest := 0.0
		for j in range(1,pts.size()):
			var a := pts[j-1]
			var b := pts[j]
			var count := ceili(a.distance_to(b)/2)
			var height := terrain.height_at(a.x,a.y)
			for k in range(1,count+1):
				var at := a.lerp(b,float(k)/count)
				clear = clear and terrain.plot_at(at) and terrain.feature_at(at.x,at.y).y<0.5
				var h := terrain.height_at(at.x,at.y)
				steepest = maxf(steepest,absf(h-height)*count/a.distance_to(b))
				height = h
		t.check(clear,"dry lane clear of trunks from "+str(pts[0]))
		t.check(steepest<0.55,"grade from %s is %.2f" % [pts[0],steepest])
	raid.free()

func test_backcountry_routes() -> void:
	const Sites := preload("res://scripts/world/terrain/cove_backcountry.gd")
	Profile.new_profile()
	var raid := Raid.new()
	raid.headless_test = true
	var conditions := Raid.roll_conditions(1, [], "woodlands")
	conditions.climate = {"precip":"rain","precip_rate":0.75}
	conditions.population = "none"
	raid.setup(conditions)
	t.add_child(raid)
	while not raid.started:
		await t.get_tree().process_frame
	var zone: ZoneWoodlands = raid.zone
	var terrain := zone.terrain
	t.check(zone.extractions.is_empty() and zone.containers.is_empty(),"paths have no raid allocation or exit")
	t.eq(zone.insertions.size(),4,"four original starts")
	for path: Array in Sites.PATHS:
		var points := PackedVector2Array(path)
		t.check(zone.map_data.shapes.any(func(s): return s.get("road",false) and s.points==points),
			"trail drawn at "+str(points[0]))
	t.check(Rect2(-2720,1095,18,2) in zone.map_data.roads,"deck crosses the water on the chart")
	t.eq(terrain.rain,0.75,"rain fed into the headwater material")
	var pilot := preload("res://addons/peds/runtime.gd").new()
	zone.add_child(pilot)
	t.check(pilot.install(zone,load("res://addons/peds/published/woodlands.res"),2),"PEDS High installs")
	t.check(pilot.warnings.is_empty() and pilot.receivers.has(zone.get_node("Settlements/Meadow Cabin")),"Meadow Cabin weathering retained")
	pilot.rollback()
	var bridge := zone.get_node("Backcountry/Creek Footbridge") as Node3D
	t.check(bridge.get_children().any(func(c): return c is AudioStreamPlayer3D and c.bus=="Ambience"),"rain drips under deck")
	for i in 3:
		var water := terrain.get_node("Riffle_%d" % i) as MeshInstance3D
		t.check(water.mesh.get_surface_count()==1 and water.material_override.get_shader_parameter("rain")==0.75,"surveyed reach "+str(i))
		var arrays := water.mesh.surface_get_arrays(0)
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var pts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		t.check(signf(uvs[-1].y-uvs[0].y)==signf(pts[0].y-pts[-1].y),"downhill flow "+str(i))
	var p := raid.player
	p.intent_override = DPMIntent.new()
	for route in [[Sites.CROSSING,Vector2.RIGHT,12.0],[Sites.FORD,Vector2.DOWN,13.0]]:
		for side: int in [-1,1]:
			var start: Vector2 = route[0] + route[1]*side*route[2]
			var spawn := Vector3(start.x,terrain.height_at(start.x,start.y)+0.25,start.y)
			terrain._ensure_solid(spawn,1,100)
			p.global_position = spawn
			p.velocity = Vector3.ZERO
			p._yaw = side*PI/2 if route[1]==Vector2.RIGHT else (0.0 if side==1 else PI)
			for i in 20:
				await t.get_tree().physics_frame
			p.intent_override.move = Vector2(0,-1)
			var on_deck: bool = route[0]!=Sites.CROSSING
			var crossed := false
			for i in 650:
				await t.get_tree().physics_frame
				var progress: float = (Vector2(p.position.x,p.position.z)-route[0]).dot(route[1])*side
				if absf(progress)<1 and route[0]==Sites.CROSSING and p.is_on_floor():
					on_deck = absf(p.position.y-bridge.position.y)<0.04
				if progress<1-route[2]:
					crossed = true
					break
			p.intent_override.move = Vector2.ZERO
			for frame in 20:
				await t.get_tree().physics_frame
			t.check(crossed and on_deck and p.is_on_floor(),"crossed from %s to %s" % [start,p.position])
	# Cross the whole creek trail without replacing the player between
	# dry legs. This also exercises collision streaming across tile edges.
	await _walk_trail(p,terrain,Sites.PATHS[0]+Sites.PATHS[1]+Sites.PATHS[2])
	await _walk_trail(p,terrain,Sites.PATHS[-1])
	# Climb the open western shoulder from the southeast start.
	await _walk_trail(p,terrain,[Vector2(2328,2184),Vector2(2330,2192),Vector2(2333,2199),
		Vector2(2337,2208),Vector2(2340,2213)])
	# Walk the west loading lane, return along Main Street and take
	# the east lane back to the starting junction in the same rain.
	const Street := preload("res://scripts/world/terrain/cove_settlements.gd")
	var back: Array = Street.LANES[1].duplicate()
	back.reverse()
	await _walk_trail(p,terrain,Street.LANES[0]+back+[Street.LANES[0][0]])
	raid.free()

func _walk_trail(p: Player,terrain: DemTerrain,points: Array) -> void:
	var start: Vector2 = points[0]
	p.global_position = Vector3(start.x,terrain.height_at(start.x,start.y)+0.27,start.y)
	terrain._ensure_solid(p.position,1,100)
	p.velocity = Vector3.ZERO
	for i in 20:
		await t.get_tree().physics_frame
	p.intent_override.move = Vector2(0,-1)
	for waypoint: Vector2 in points.slice(1):
		var reached := false
		for i in 960:
			var delta := waypoint-Vector2(p.position.x,p.position.z)
			if delta.length()<0.64:
				reached = true
				break
			p._yaw = atan2(-delta.x,-delta.y)
			await t.get_tree().physics_frame
		t.check(reached,"trail to %s reached %s" % [waypoint,p.position])
		if not reached:
			break
	p.intent_override.move = Vector2.ZERO
	for i in 18:
		await t.get_tree().physics_frame
	t.check(p.is_on_floor(),"grounded on arrival from "+str(start))

func _check_school(zone: ZoneWoodlands,p: Player) -> void:
	const Layout := preload("res://scripts/world/terrain/school/layout.gd")
	var lot := zone.get_node("Valley/"+Layout.NAME) as Node3D
	zone.terrain._ensure_solid(lot.position,1,100)
	var routes := [[Vector2(0,14.5),Vector2(0,7.8)], [Vector2(-31,0),Vector2(-26,0)], [Vector2(29,0),Vector2(24,0)]]
	for room in Layout.NORTH+Layout.SOUTH:
		for x in room[3]:
			routes.append([Vector2(x,0),Vector2(x,signf(room[2])*2.55)])
	for route in routes:
		var start: Vector2 = route[0]
		var end: Vector2 = route[1]
		var direction := start.direction_to(end)
		p.global_position = lot.to_global(Vector3(start.x,0.21,start.y))
		p.velocity = Vector3.ZERO
		p.intent_override.move = Vector2.ZERO
		p._yaw = atan2(-direction.x,-direction.y)
		for frame in 20:
			await t.get_tree().physics_frame
		p.intent_override.move = Vector2(0,-1)
		for frame in 225:
			await t.get_tree().physics_frame
			var at := lot.to_local(p.position)
			if (Vector2(at.x,at.z)-end).dot(direction)>=0:
				break
		p.intent_override.move = Vector2.ZERO
		for frame in 8:
			await t.get_tree().physics_frame
		var reached := lot.to_local(p.position)
		zone.update_visited(p.position)
		t.check(p.is_on_floor() and absf(reached.y)<0.05 and zone.current_building>=0 and
			Vector2(reached.x,reached.z).distance_to(end)<0.6,"school door "+str(end)+" reached "+str(reached))
	_school_services(zone,p,lot)
	# Verify both wheel paths and the middle seam from the turnoff to the lot.
	var drive := Layout.driveway()
	var space := zone.get_world_3d().direct_space_state
	for offset in [-2.8,0.0,2.8]:
		var continuous := true
		for metre in range(4,ceili(drive.get_baked_length())):
			var tangent := drive.sample_baked(metre+0.2)-drive.sample_baked(metre-0.2)
			var pt: Vector2 = drive.sample_baked(metre)+tangent.normalized().orthogonal()*offset
			var origin := Vector3(pt.x,lot.position.y+1,pt.y)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin,origin+Vector3.DOWN*3,1))
			if hit.is_empty() or hit.collider.get_parent()!=lot.get_node("ConcreteDrive"):
				continuous = false
				t.check(false,"missing concrete at "+str(pt))
				break
		t.check(continuous,"school road across offset "+str(offset))

func _school_services(zone: ZoneWoodlands,p: Player,lot: Node3D) -> void:
	const Layout := preload("res://scripts/world/terrain/school/layout.gd")
	const Watch := preload("res://scripts/world/terrain/school/watch.gd")
	const Records := preload("res://scripts/lore/evidence.gd")
	var service := preload("res://scripts/field_os/service.gd").new()
	p.global_position = lot.to_global(Vector3(-2.07,0,7.46))
	zone.update_visited(p.position)
	service.setup(p,zone.get_parent(),null)
	t.check(lot.has_node("EastWatch") and lot.get_meta("faction")==Layout.FACTION,"occupied Eastern post")
	var olive := false
	for item in lot.get_children():
		if item is MeshInstance3D and item.mesh:
			for slot in item.mesh.get_surface_count():
				var coat: Material = item.mesh.surface_get_material(slot)
				if coat is ShaderMaterial and coat.resource_name=="road_olive":
					olive = coat.shader==preload("res://shaders/cove_motor.gdshader") and coat.get_shader_parameter("tint")==Color("7a805c")
	t.check(olive,"olive canvas pickup retains road wear at the school")
	var fleet = preload("res://scripts/world/terrain/cove_fittings.gd").acquire("fleet")
	t.eq(fleet.palette.road_red.get_shader_parameter("tint"),Color("8b251e"),"civilian pickup retains red paint")
	t.eq(service.station,lot.get_node("VisitorTerminal"),"reception link")
	lot.set_local_power(false)
	t.check(not service.station.live() and not lot.materials.bulb.emission_enabled,"local generator disconnect")
	lot.set_local_power(true)
	t.check(service.station.live() and lot.materials.bulb.emission_enabled,"local generator restart")
	var id := "plan/"+Layout.ID
	t.eq(service.request(id),"","read plan")
	service.tick(4.0)
	t.check(service.chart.plans.has(id) and ResourceLoader.exists(Layout.PLAN.path),"floor plan stored")
	t.check(service.chart.pois.has(Layout.NAME),"discovered on approach")
	t.check(service.providers.quests.visible_assignments().is_empty(),"no assignment before reading the roster")
	var space := zone.get_world_3d().direct_space_state
	for key in ["school_desk","school_aid","school_clinic"]:
		var station = zone.get_node("FieldRecords/Evidence_"+key)
		var spot: Vector3 = station.to_global(Vector3(0,1.6,1.32))
		var query := PhysicsRayQueryParameters3D.create(spot,station.to_global(Vector3(0,0.79,0)),81)
		query.collide_with_areas = true
		var hit := space.intersect_ray(query)
		t.check(not hit.is_empty() and p._resolve_interactable(hit.collider)==station,"reach "+key)
		t.check(Records.copy(station.records),"reader copy "+key)
		t.check(station.radio_ids.size()==1 and not station.radio_ids[0] in Records.discovered(),"no automatic radio credit")
		var tasks: Array = service.providers.quests.visible_assignments()
		t.eq(tasks[0].state if tasks.size()==1 else "Missing","Filed" if key=="school_clinic" else "Open","orientation "+key)
	t.eq(Records.discovered().size(),6,"six visitor records")
	# Sweep the full height of an adult along each authored station route.
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.76
	shape.radius = 0.293
	query.shape = shape
	query.collision_mask = 1
	for post in Watch.POSTS:
		var clear := true
		for i in 35:
			query.transform.origin = lot.to_global(post[2].lerp(post[3],i/34.0)+Vector3.UP*0.94)
			if not space.intersect_shape(query,1).is_empty():
				clear = false
				break
		t.check(clear,"watch route "+post[0]+" at "+str(lot.to_local(query.transform.origin)))

func _walk(p,lot,target: float,height: float) -> void:
	for i in 18:
		await t.get_tree().physics_frame
	p.intent_override.move = Vector2(0,-1)
	for i in 220:
		await t.get_tree().physics_frame
		if lot.to_local(p.position).z < target:
			break
	p.intent_override.move = Vector2.ZERO
	for i in 20:
		await t.get_tree().physics_frame
	var local: Vector3 = lot.to_local(p.position)
	t.check(p.is_on_floor() and local.z<target and absf(local.y-height)<0.05,"walk "+lot.title+" floor "+str(height)+" reached "+str(local))

func test_woodlands_kits() -> void:
	const LOTS := preload("res://scripts/world/terrain/cove_lots.gd")
	const COMMERCE := preload("res://scripts/world/terrain/cove_commerce.gd")
	const TOWN := preload("res://scripts/world/terrain/cove_settlements.gd")
	const PLAN := preload("res://scripts/world/terrain/cove_plan.gd")
	const LIBRARY := preload("res://scripts/world/terrain/cove_fittings.gd")
	var seen := {}
	for lot: Array in TOWN.SITES+PLAN.HOUSES:
		var key := LOTS.resolve(lot)
		t.check(key!="" and not seen.has(lot[0]),"qualified envelope and identity "+lot[0])
		seen[lot[0]] = true
		var changed := lot.duplicate()
		changed[6] = not lot[6]
		t.eq(LOTS.resolve(changed),"","access is part of the assembly "+lot[0])
		changed = lot.duplicate()
		changed[5] += 1
		t.eq(LOTS.resolve(changed),"","a resized lot needs a new fit "+lot[0])
	t.eq(LOTS.resolve(["Unknown",0,0,0,10,10,false]),"","no silent cottage fallback")
	t.eq(seen.size(),LOTS.FIT.size()+COMMERCE.PLANS.size(),"no orphan plans")
	var street = LIBRARY.acquire("main_street")
	var fleet = LIBRARY.acquire("fleet")
	var shops = LIBRARY.acquire(COMMERCE.SHOPS)
	for id in COMMERCE.PLANS:
		var fascia: String = COMMERCE.SIGNS[COMMERCE.PLANS[id][6]]
		t.check(shops.meshes.has(fascia),"business fascia "+id)
		t.check(shops.meshes[fascia].get_aabb().size.x<=2.*COMMERCE.PLANS[id][0],"sign stays within lot "+id)
	for bay in COMMERCE.DEPARTMENTS:
		for shelf in bay:
			for i in shelf:
				var pack: AABB = shops.meshes["sundry"+str(i)].get_aabb()
				t.check(absf(pack.position.y)<.001 and pack.size.y*1.044<.27,"sundry fits shelf "+str(i))
	for mesh in ["dispensary","lunch_counter","script_counter","point_of_sale","kitchen_rack","lockup","pressed_cap"]:
		t.check(street.meshes.has(mesh),"installed Main Street geometry "+mesh)
	for id in LIBRARY.VEHICLES+["tractor"]:
		t.check(fleet.meshes.has(id),"fitted roadside body "+id)
	for key in ["sofa_03","painted_wooden_cabinet_02","modern_arm_chair_01","painted_wooden_chair_02","bar_chair_round_01"]:
		var parts: Array = street.furniture_parts(key)
		t.check((parts[0] as AABB).size.y>.6 and not parts[1].is_empty(),"metre-scale furniture "+key)

func test_woodlands_sources() -> void:
	const TREES := preload("res://scripts/world/terrain/cove_woodlot.gd")
	var ground := _terrain()
	ground._prepare_material()
	ground._load_meshes()
	var woods = ground._plants
	for channel in TREES.SOIL:
		for suffix in ["","_n","_orm"]:
			var expected: String = TREES.SOIL[channel]+{"":"_diffuse","_n":"_nor_gl","_orm":"_arm"}[suffix]+".jpg"
			for surface in [ground._material,ground._road_material("main"),ground._road_material("gravel")]:
				var scan: Texture2D = surface.get_shader_parameter(channel+suffix)
				t.check(scan and scan.resource_path.get_file()==expected,"live ground and ribbon scan "+expected)
	for i in DemTerrain.CANOPY.SPECIES.size():
		var id: String = DemTerrain.CANOPY.SPECIES[i]
		var near: Mesh = woods.trees[i][0]
		var far: Mesh = woods.trees[i][1]
		t.eq(near.resource_name,id,"streamed crown")
		t.eq(far.resource_name,id+"_far","same crown in the distant stand")
		t.check(near.get_aabb().size.y>4. and absf(near.get_aabb().end.y-far.get_aabb().end.y)<.12,"matched tree height "+id)
		var horizon: ShaderMaterial = far.surface_get_material(0)
		t.check(horizon.get_shader_parameter("horizon") and horizon.get_shader_parameter("pigment").resource_path.ends_with(id+"_far.png"),"baked bearings "+id)
	for i in TREES.BED.size():
		t.eq(woods.ground[i].resource_name,TREES.BED[i],"seeded ground slot %d"%i)
	t.eq(ground._far_tuft.resource_name,"pasture_far","reduced stolon group beyond near fade")
	ground.apply_rain(.67)
	for mat: ShaderMaterial in woods.palette.values():
		t.check(is_equal_approx(mat.get_shader_parameter("rain"),.67),"rain reaches "+mat.resource_name)
		var canopy := mat.shader==DemTerrain.CANOPY.SHADER
		var channels := ["pigment","relief","arm"]
		if canopy and mat.get_shader_parameter("horizon"):
			channels = ["pigment","bearing_normals"]
		for slot in channels:
			var map: Texture2D = mat.get_shader_parameter(slot)
			var scoped := canopy or mat.resource_name=="edge_brush"
			var roots := [DemTerrain.CANOPY.ROOT] if scoped else [TREES.ROOT,TREES.VERGE]
			t.check(map and roots.any(func(path): return map.resource_path.begins_with(path)),"scan bound to "+mat.resource_name+" "+slot)
	ground.free()

func test_recovery_bindings() -> void:
	const REGION := DemTerrain.RECOVERY
	const CROWNS := DemTerrain.CANOPY
	const KIT := preload("res://scripts/world/terrain/cove_fittings.gd")
	var ground := _terrain()
	ground._roads = RoadNetwork.load_default()
	ground._prepare_material()
	ground._load_meshes()
	var woods = ground._plants
	for surface in [ground._material,ground._road_material("main"),ground._road_material("gravel")]:
		t.check(surface.get_shader_parameter("plots")==null,"soil is independent of location")
		for slot: String in REGION.SOIL:
			for channel in ["_diffuse","_nor_gl","_arm"]:
				var tex: Texture2D = surface.get_shader_parameter(slot+channel)
				t.check(tex and tex.resource_path==REGION.ROOT+REGION.SOIL[slot]+channel+".jpg","Woodlands "+slot+channel)
	for i in CROWNS.SPECIES.size():
		var pair: Array = ground._tree_kinds[i]
		t.eq(pair[0].resource_name,CROWNS.SPECIES[i],"Woodlands tree")
		t.eq(pair[1].resource_name,CROWNS.SPECIES[i]+"_far","matched impostor")
		t.check(pair[1].surface_get_material(0).get_shader_parameter("horizon"),"baked canopy bearing")
	for i in REGION.BED.size():
		t.eq(woods.ground[REGION.FIRST+i].resource_name,REGION.BED[i],"recovery ground slot")
	t.eq(woods.trees.size(),CROWNS.SPECIES.size(),"no alternate canopy table")
	for id in ["fir0","hardwood0_far","sod2","rough0","grass0","stone0","shrub0"]:
		t.check(not woods.meshes.has(id),"retired mesh "+id)
	for id in ["tuft0","tuft1","tuft2"]:
		t.check(woods.meshes[id].surface_get_material(0)==woods.palette.margin,"fixed margin "+id)
	var centers := [Vector2(-1204,-875),Vector2(-402,-1877),Vector2(-298,-184),Vector2(1634,-2609)]
	for row in 6:
		for col in 10:
			centers.append(ground.extent().position+ground.extent().size*Vector2((col+.5)/10.,(row+.5)/6.))
	for center: Vector2 in centers:
		var area := Rect2(center-Vector2(32,32),Vector2(64,64))
		var groups := ground._plan_trees(area)
		t.eq(groups,ground._plan_trees(area),"repeatable tree groups "+str(center))
		var count := 0
		for group in groups:
			t.check(group[0] in range(CROWNS.SPECIES.size()),"superseded crown in recovery area")
			count += group[1].size()/12
		t.eq(count,ground._trees_in(area).size(),"seeded trunk collision count")
		var bed := Rect2(center-Vector2(8,8),Vector2(16,16))
		for far in [false,true]:
			var batch := ground._plan_grass(bed,far)
			t.eq(batch,ground._plan_grass(bed,far),"repeatable bed "+str(center))
			for group in batch:
				var kind: int = group[0]
				t.check(kind in [REGION.FAR,REGION.BRUSH] if far else kind in range(woods.ground.size()) or kind in [REGION.BRUSH,REGION.TWIGS],"no previous grass/stone/shrub")
				var mmi := MultiMeshInstance3D.new()
				mmi.multimesh = MultiMesh.new()
				if far:
					ground._dress_far_grass(mmi,kind)
				else:
					ground._dress_grass(mmi,kind)
				t.check(mmi.multimesh.mesh!=null,"stream dressing")
				if kind==REGION.TWIGS:
					t.check(not far and mmi.multimesh.mesh==woods.meshes.windfall,"close windfall mesh")
				if kind==REGION.FAR:
					t.eq(mmi.multimesh.mesh.resource_name,"pasture_far","no distant sod fallback")
				if kind>=REGION.FIRST and kind<REGION.FLOWER:
					var close: MultiMeshInstance3D = mmi.get_child(0)
					t.eq(close.multimesh.mesh.resource_name,"basal"+str(kind-REGION.FIRST),"three-dimensional roots")
					t.eq(close.multimesh.mesh.surface_get_material(0).get_shader_parameter("fade_far"),REGION.CLOSE,"foot-level fade")
				mmi.free()
	ground.free()
	var diner = KIT.acquire("lunch_room")
	var booth: Mesh = diner.meshes.diner_booth
	var slots := []
	for i in booth.get_surface_count():
		slots.append(booth.surface_get_material(i).resource_name)
	t.check(slots.has("oxblood") and slots.has("lunch_welt") and not slots.has("vinyl"),"stitched diner seat")
	var fleet = KIT.acquire("fleet")
	var tractor: Mesh = fleet.meshes.tractor
	var finishes := []
	for i in tractor.get_surface_count():
		var mat := tractor.surface_get_material(i)
		if mat is ShaderMaterial and mat.shader==preload("res://shaders/cove_tractor.gdshader"):
			finishes.append(mat.resource_name)
			for key in ["paint","relief","orm","oxide","pitting","damage"]:
				t.check(mat.get_shader_parameter(key) is Texture2D,"tractor "+key)
	for slot in ["farm_vermilion","farm_cast","farm_enamel","farm_tire","farm_iron"]:
		t.check(slot in finishes,"tractor material "+slot)
