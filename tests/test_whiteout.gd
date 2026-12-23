extends RefCounted
## Lightweight data and integration contracts. The real DPM walk, rays,
## departures and multi-raid tests live in tools/maps/whiteout/review.tscn.
const Manifest := preload("res://scripts/world/whiteout/manifest.gd")
const Program := preload("res://scripts/world/whiteout/program.gd")
const CaseFile := preload("res://scripts/world/whiteout/archive.gd")
const Terrain := preload("res://scripts/world/whiteout/terrain.gd")
var t

func test_rolls_have_consistent_services_and_clock() -> void:
	var profiles := {}
	var seen := {}
	var ids := Manifest.insertion_ids()
	t.eq(ids.size(),20,"perimeter start count")
	var state := Climate.State.new()
	for i in 48:
		var c := Raid.roll_conditions(i,[],"whiteout")
		var again := Raid.roll_conditions(i,[],"whiteout")
		profiles[c.profile] = true
		t.eq(c.profile,again.profile,"reproducible profile")
		t.eq(c.climate.bands,again.climate.bands,"reproducible forecast")
		t.check(c.insertion in ids,"the start is authored")
		t.check(not c.cable or c.facility.cable>0,"cable service has power")
		t.check("D" not in c.facility.disabled,"essential plant remains online")
		t.eq(c.deadline,3000.0,"raid duration")
		for band in c.climate.bands:
			Climate.sample(c.climate,band[0],state)
			seen[roundi(state.severity)] = true
		Climate.sample(c.climate,3000,state)
		t.check(absf(fposmod(state.hour-c.climate.start_hour,24.0)-5)<.001,"five-hour day progression")
	t.eq(profiles.size(),4,"facility alternatives")
	t.eq(seen.size(),5,"climate alternatives")

func test_operations_and_rations_have_distinct_furniture() -> void:
	t.eq(Program.purpose("H05","Operations"),"control","operations is a control room")
	t.eq(Program.purpose("A01","Operations director"),"executive","the director has an executive office")
	t.eq(Program.purpose("B1-05","Rations"),"pantry","the provisioning store still holds food")

func test_room_names_keep_their_department_and_stock() -> void:
	for row in [["A01","Legal intake","records"],["A01","Deposition","conference"],
			["H02","Intake","water"],["F04","Intake","triage"],["C02","Recovery","ward"],
			["B1-04","Heat recovery","cooling"],["B3-05","Recovery","hardware"],
			["B01","Network interchange","compute"],["F06","Clean issue","laundry"]]:
		t.eq(Program.purpose(row[0],row[1]),row[2],row[0]+" "+row[1])
	t.eq(Program.stock_role("A01","Legal intake"),"water","retain original tool cabinet stock")
	t.eq(Program.stock_role("B1-04","Heat recovery"),"ward","retain original search pool")
	t.eq(Program.stock_role("F03","Wash up"),"wash","retain original bathroom cabinet")

func test_local_fixtures() -> void:
	const Fixtures := preload("res://scripts/world/whiteout/room_fixtures.gd")
	for kind in Fixtures.KINDS:
		var item := Fixtures.entry(kind)
		var bounds: AABB = item.mesh.get_aabb()
		t.check(item.mesh==Fixtures.entry(kind).mesh,kind+" reuses its mesh")
		t.check(absf(bounds.position.y)<.004,kind+" rests on the floor")
		t.check(not item.cols.is_empty(),kind+" has collision")
		for box in item.cols:
			var solid := AABB(box[0]-box[1]*.5,box[1])
			t.check(solid.has_volume() and bounds.grow(.04).encloses(solid),kind+" collision fits mesh")
			if kind in ["shower_bay","wc_screen"]:
				t.check(not solid.intersects(AABB(Vector3(-.32,.02,-.32),Vector3(.64,1.78,.8))),kind+" open entry")

func test_borealis_furniture() -> void:
	const Furniture := preload("res://scripts/world/whiteout/furniture.gd")
	var examples := {
		"desk":["desk_steel","desk_oak"],"bed_single":[],"shelf_metal":[],
		"bookshelf":[],"locker":[],"lab_bench":["transfer_bench"]}
	for i in 6:
		examples.bed_single.append("cot_"+str(i))
		examples.bed_single.append("cot_%d_0" % i)
	for i in 4:
		examples.bookshelf.append("bookcase_"+str(i))
		examples.bookshelf.append("bookcase_%d_0" % i)
	for i in 3:
		examples.locker.append("locker_"+str(i))
		for bay in 3:
			examples.locker.append("locker_%d_%d" % [i,bay])
	for kind in ["desk_steel","desk_oak"]:
		for bay in 2:
			examples.desk.append(kind+"_"+str(bay))
	examples.lab_bench.append("transfer_open")
	for stock in ["food","cold","service","clinic","linen","archive"]:
		var shapes := {}
		for i in 3:
			var key := "shelf_%s_%d" % [stock,i]
			examples.shelf_metal.append(key)
			examples.shelf_metal.append(key+"_0")
			t.check(Furniture.entry(key+"_0").mesh.get_faces().size()<Furniture.entry(key).mesh.get_faces().size(),key+" depleted")
			shapes[hash(Furniture.entry(key).mesh.get_faces())] = true
		t.eq(shapes.size(),3,stock+" has distinct shelf loads")
	for kind in examples:
		var base: AABB = Props.entry(kind).mesh.get_aabb()
		for key in examples[kind]:
			var item := Furniture.entry(key)
			var bounds: AABB = item.mesh.get_aabb()
			t.check(item.mesh==Furniture.entry(key).mesh,key+" cached")
			t.check(absf(bounds.position.y)<.004,key+" grounded")
			t.check(base.grow(.025).encloses(bounds),key+" respects original bay")
	for key in Furniture.JOBS:
		var item := Furniture.entry(key)
		var bounds: AABB = item.mesh.get_aabb()
		t.check(absf(bounds.position.y)<.004,key+" supported")
		t.check(AABB(Vector3(-.699,-.004,-.349),Vector3(1.398,.6,.698)).encloses(bounds),key+" fits desktop")
		t.check(not item.cols.is_empty(),key+" has collision")
	for seed in 6:
		var title := "Twin %02d" % (seed+1)
		var first := Furniture.model("bed_single","twin",title,0,0)
		t.check(first!=Furniture.model("bed_single","twin",title,0,1),"distinct adjacent bedding")
		t.check(first!=Furniture.model("bed_single","twin","Twin %02d" % (seed+2),0,0),"distinct dorms")
	t.eq(Furniture.stock("pantry","Ice making"),"cold","sealed bins")
	t.eq(Furniture.stock("pantry","Rations"),"food","provisions")

func test_decontamination_fixtures() -> void:
	const Fixtures := preload("res://scripts/world/whiteout/room_fixtures.gd")
	var station := Fixtures.entry("rinse_station")
	var frame: ArrayMesh = station.mesh
	t.check(AABB(Vector3(-.74,-.002,-.38),Vector3(1.48,2.34,.76)).encloses(frame.get_aabb()),"rinse unit exceeds wet bay")
	for key in [Fixtures.WET,Fixtures.SEAL,Fixtures.COAT,Fixtures.WHEEL]:
		t.check(frame.surface_find_by_name(key)>=0,"missing rinse finish "+key)
	for kind in ["rinse_station","shower_bay","laundry_pair","folding_station","wash_sink"]:
		var mesh: ArrayMesh = Fixtures.entry(kind).mesh
		print("WET FIXTURE ",kind," ",mesh.get_aabb()," slots ",mesh.get_surface_count()," triangles ",mesh.get_faces().size()/3)
		for i in mesh.get_surface_count():
			t.check(mesh.surface_get_material(i)!=null,kind+" unbound "+mesh.surface_get_name(i))

func test_shift_props() -> void:
	const Shift := preload("res://scripts/world/whiteout/shift_props.gd")
	var ids := {}
	var shapes := {}
	for key in Shift.STATIONS:
		var worktop: bool = Shift.STATIONS[key][2]=="workbench"
		var clear := Rect2(-.99,-.21,1.98,.54) if worktop else Rect2(-.72,-.23,1.44,.47)
		var occupied := {}
		if worktop:
			occupied.vice = Rect2(-.80,.09,.2,.20)
			occupied.toolbox = Rect2(.30,-.09,.50,.22)
		for article in Shift.LAYOUT[key]:
			var prop := Shift.new()
			var id: String = article[0]
			t.check(not ids.has(id) and prop.has_method(id),"unique builder "+id)
			ids[id] = true
			prop.call(id)
			var mesh := prop.m.build()
			var geometry := hash(mesh.get_faces())
			t.check(not shapes.has(geometry),id+" has its own geometry")
			shapes[geometry] = true
			var bounds := Shift.placement(article)*mesh.get_aabb()
			var rect := Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)
			t.check(clear.encloses(rect),id+" clears edges and rails "+str(rect))
			t.check(absf(bounds.position.y)<.002,id+" rests on support "+str(bounds.position.y))
			for other in occupied:
				t.check(not occupied[other].intersects(rect),id+" clears "+other)
			occupied[id] = rect
	t.eq(ids.size(),75,"Whiteout shift prop count")

func test_schedule_and_contents() -> void:
	var site: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Manifest.FILE))
	var plans: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain/whiteout_plans.json"))
	t.eq(site.sites.size(),37,"building register including open plants")
	t.eq(Terrain.AREA,Rect2(-600,-600,1200,1200),"playable crop")
	for name in site.insertions:
		var loc: Array = site.insertions[name]
		var radius := maxf(absf(loc[0]),absf(loc[1]))
		t.check(radius>=450 and radius<560,name+" is at the playable perimeter")
	var zone := Raid.make_zone("whiteout")
	var count := 0
	var floors := 0
	var labels := {}
	for id in plans:
		var station := zone.get_node_or_null(id)
		t.check(station is MapBuilding,id+" has an independent building")
		var rooms := 0
		labels[id]=[]
		for deck in plans[id]:
			floors += 1
			for r in deck.rooms:
				var role := Program.purpose(id,r[0])
				t.check(Program.ROOMS.has(role) and r[3]>r[1] and r[4]>r[2],"valid room programme "+id+" "+r[0])
				labels[id].append(r[0])
				rooms+=1
		if station:
			t.eq(station.get_child_count(),rooms,id+" matches the floor schedule")
		count += rooms
	t.eq(floors,80,"deck register")
	t.eq(count,857,"room register")
	for task in CaseFile.CASES:
		t.check(task[3] in labels[task[2]] and RecordNote.RECORDS.has(task[0]),"record destination "+task[1])
	for access in ["employee","research","security","technical","executive"]:
		t.check(access in ItemStack.create("wo_"+access).def().borealis,"matching credential "+access)
	for cue in ["wo_step_wet","wo_step_dry","wo_glass","wo_pa_lockdown","wo_pa_last"]:
		t.check(Sfx.has_cue(cue),"station sound "+cue)
	zone.free()

func test_surface_routes_match_the_baked_ground() -> void:
	var site: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Manifest.FILE))
	var ground := Terrain.new()
	ground._raw = FileAccess.get_file_as_bytes(Terrain.HEIGHTS).decompress_dynamic(
		Terrain.MASK_OFFSET+3*Terrain.N*Terrain.N,FileAccess.COMPRESSION_GZIP)
	for code in site.sites:
		if code != "A03": # buried shelter
			t.check(code in site.walks,"swept approach to "+code)
			var pad: Dictionary = site.sites[code]
			t.check(absf(ground.height_at(pad.x,pad.z)-pad.y)<.015,"level yard "+code)
	for label in site.walks:
		var line: Array = site.walks[label]
		# Probe the final collision surface too. A level road or building
		# apron can change the grade between adjacent design stations.
		var peak := 0.0
		for i in range(1,line.size()):
			var a := Vector2(line[i-1][0],line[i-1][1])
			var b := Vector2(line[i][0],line[i][1])
			var run := a.distance_to(b)
			var limit := .4 if label in site.stairs else .201
			t.check(run>0 and absf(line[i][2]-line[i-1][2])<=limit*run,"approach grade "+label)
			var samples := ceili(run*2)
			var last := ground.height_at(a.x,a.y)
			for j in range(1,samples+1):
				var at := a.lerp(b,float(j)/samples)
				var y := ground.height_at(at.x,at.y)
				peak = maxf(peak,absf(y-last)*samples/run)
				last = y
		# Beneath steel flights the recessed snow bed is not the walking surface.
		if label not in site.stairs:
			t.check(peak<.35,"no abrupt step on "+label)
	for label in site.stairs:
		var points: Array = site.stairs[label]
		t.check(label in site.walks and points.size()>=2,"stair belongs to a walk "+label)
		for i in points.size():
			var p: Array = points[i]
			var gap: float = p[2]-ground.height_at(p[0],p[1])
			var end := i==0 or i==points.size()-1
			t.check(absf(gap-(0.0 if end else .24))<.015,"stair bed and landings "+label)
			if i>0:
				var prev: Array = points[i-1]
				var run := Vector2(p[0]-prev[0],p[1]-prev[1]).length()
				var rise: float = p[2]-prev[2]
				t.check(run>0 and rise>=0 and rise<=run*.4,"walkable grade "+label)
	ground.free()

func test_stairs_meet_the_next_slab() -> void:
	var plans: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain/whiteout_plans.json"))
	for code in plans:
		var floors: Array = plans[code]
		for i in floors.size():
			for stair in floors[i].stairs:
				# The upper floor overlaps the ramp by 2 cm at the sill.
				# A shifted corridor must never cap the return flight.
				var foot := Vector2(stair[0]+1,stair[1]+.025*stair[2])
				var turn := Vector2(foot.x,stair[1]+stair[4]*stair[2])
				var clear := false
				if i+1 < floors.size():
					for cut in floors[i+1].cuts:
						var opening := Rect2(cut[0],cut[1],cut[2]-cut[0],cut[3]-cut[1])
						if opening.has_point(foot) and opening.has_point(turn):
							clear = true
							break
				t.check(clear,"%s L%d return stair has an aligned opening" % [code,i+1])

func test_snowpack_centres_match_service_routes() -> void:
	const Pack := preload("res://scripts/world/whiteout/snowpack.gd")
	var site: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Manifest.FILE))
	var width := Pack.WIDTH
	var count := width*width*3
	var sweep := FileAccess.get_file_as_bytes(Pack.SWEEP).decompress_dynamic(count,FileAccess.COMPRESSION_GZIP)
	t.eq(sweep.size(),count,"one RGB8 texel per half metre of Whiteout")
	if sweep.size()!=count:
		return
	# The nearest half-metre texel to a segment centre can be at most
	# sqrt(2)/4 m away, plus half a quantization interval of 8/255 m.
	for channel in 2:
		var routes: Dictionary = site.roads if channel==0 else site.walks
		for label: String in routes:
			var line: Array = routes[label]
			for i in range(1,line.size()):
				var mid := Vector2(line[i-1][0]+line[i][0],line[i-1][1]+line[i][1])*.5
				var px := Vector2i((mid+Vector2(600,600))*2.)
				var d: float = sweep[3*(width*px.y+px.x)+channel]*8./255.
				t.check(d<.37,"snow sweep misses "+label+" at "+str(mid))
