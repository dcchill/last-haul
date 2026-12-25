extends RefCounted
## Eastern Downtown only. Never include cosmetic state in saved parcel signatures.
const Profiles := preload("res://addons/peds/profiles.gd")
const EXAMPLES := {"main_1801":"searched","main_1799":"secured","n18_102":"searched",
	"n19_101":"breached","main_1785":"growth"}
const PRESET := {"flight":"occupied","searched":"neglected","growth":"abandoned",
	"secured":"occupied","breached":"abandoned"}
const TAKE := {"flight":16,"searched":78,"growth":41,"secured":53,"breached":63}
const SMALL := ["merchants/supply_carton","merchants/paper_bag","homestead/place",
	"lunch_room/cruet","lunch_room/napkins","valley_props/portable_radio",
	"valley_props/tool_box","valley_props/wash_bottle","valley_props/chipped_ceramic_mug"]
var plan: Dictionary
var state: String
var seed_key: String
var taken := 0
var woodlands := false
var traces := {}
static var props := {}


static func prop(key: String) -> Mesh:
	if not props.has(key):
		var scene: Node3D = load("res://assets/realism_props/"+key+".glb").instantiate()
		var body := scene.find_child("Body",true,false) as MeshInstance3D
		var mesh: ArrayMesh = body.mesh.duplicate()
		scene.free()
		for slot in mesh.get_surface_count():
			var name := mesh.surface_get_material(slot).resource_name
			if name.begins_with("pbr_wood") or name.begins_with("pbr_steel"):
				var finish := "pbr_wood_oak@weathered" if "wood" in name else "pbr_steel_dark@aged"
				mesh.surface_set_material(slot,PbrLib.get_mat(finish,PbrLib.Mapping.OBJECT))
		props[key] = mesh
	return props[key]


static func assign(host: Node3D, p: Dictionary) -> void:
	var args := OS.get_cmdline_user_args()
	if "city-before" in args:
		return
	var roll := str(p.id,"/",int(p.seed),"/vacancy").hash()%100
	var choice := "flight" if roll<15 else "searched" if roll<50 else "growth" if roll<75 else "secured" if roll<90 else "breached"
	host.set_meta("vacancy",EXAMPLES.get(p.id,choice))


static func weather(source: Resource, history: String, p: Dictionary) -> Resource:
	# Reuse the compiled opening masks, coordinates and rain receiver. Only
	# replace per-instance layer amplitudes on the private bundle.
	var usage: String = p.get("usage","commercial")
	var cfg := {"condition":PRESET[history],"climate":"woodlands","channels":{}}
	match history:
		"growth": cfg.channels = {"growth":72,"damage":19}
		"breached": cfg.channels = {"growth":25,"damage":56}
		"searched": cfg.channels = {"dirt":63,"wear":57}
		"secured": cfg.channels = {"wear":42,"dirt":39}
	var weights := Profiles.weights(cfg,"commercial" if usage=="civic" else usage)
	for item: Dictionary in source.get_meta("items").values():
		item.weights = weights
	return source


func _init(p: Dictionary, history: String) -> void:
	plan = p
	state = history
	seed_key = str(p.id,"/",int(p.seed),"/")


func deplete(f: Dictionary) -> Dictionary:
	if f.stock.is_empty():
		return f
	var kept := []
	var key := seed_key+str(f.room,"/",f.id)
	var rate := int(TAKE[state])-5+int((seed_key+f.room).hash()%25)-12
	# These are the decorative facings only. Search records live in the supports.
	if woodlands and plan.id=="main_1801":
		match f.id:
			"aisle_0_1_1","aisle_1_2_-1","aisle_1_3_1","back_0": rate = 12
			"aisle_0_3_1","aisle_0_2_-1","aisle_1_0_1": rate = 35
			"aisle_0_0_1","aisle_1_0_-1","aisle_1_1_-1": rate = 97
	for row: Array in f.stock:
		var asset: String = row[0]
		var goods := asset.begins_with("market/sku_") or asset.begins_with("merchants/sundry")
		if goods or asset in SMALL:
			# Take rows together, leaving occasional stragglers and the price strip.
			var group := str(key,"/",asset,"/",snappedf(row[2],.1))
			var score := (group.hash()%100)*.86+(key+str(row)).hash()%100*.14
			if goods and woodlands and plan.id=="main_1801" and f.id.begins_with("aisle_"):
				# The middle of each facing was picked through first.
				var remaining := int((key+str(row)).hash()%100)
				if remaining < (57 if absf(row[1])<.28 else 24):
					taken += 1
					continue
			if score<rate:
				taken += 1
				continue
		kept.append(row)
	var copy := f.duplicate()
	copy.stock = kept
	return copy


func _clear(pt: Vector3, room: Dictionary, radius: float) -> bool:
	var b: Array = room.rect
	var q := Vector2(pt.x,pt.z)
	if not Rect2(b[0],b[1],b[2]-b[0],b[3]-b[1]).grow(-radius).has_point(q):
		return false
	for stair: Dictionary in plan.stairs:
		if room.floor in stair.floors:
			var span: Array = stair.rect
			if Rect2(span[0],span[1],span[2]-span[0],span[3]-span[1]).grow(radius).has_point(q):
				return false
	for o: Dictionary in plan.openings:
		if o.floor == room.floor and o.kind in ["door","passage"] and q.distance_to(Vector2(o.at[0],o.at[2]))<o.width+radius+.22:
			return false
	for s: Dictionary in plan.searches:
		if s.room == room.id and q.distance_to(Vector2(s.stand[0],s.stand[1]))<radius+.42:
			return false
	for f: Dictionary in plan.fixtures:
		if f.room != room.id:
			continue
		var local := (pt-Vector3(f.at[0],f.at[1],f.at[2])).rotated(Vector3.UP,-deg_to_rad(f.yaw))
		if f.has("size"):
			if absf(local.x-f.center[0])<radius+f.size[0]*.5 and absf(local.z-f.center[2])<radius+f.size[2]*.5:
				return false
		elif absf(local.y)<.5 and Vector2(local.x,local.z).length()<.44+radius:
			return false
	return true


func scatter(shop) -> bool:
	var levels := {}
	for floor_row: Dictionary in plan.floors:
		levels[floor_row.id] = floor_row.y
	for r: Dictionary in plan.rooms:
		if not r.reachable or r.use in ["stair_hall","passage","landing","vestibule","washroom","bathroom"]:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = (seed_key+r.id).hash()
		var pieces := ["homestead/loose_pages","valley_props/torn_shipping_envelope","valley_props/papers_caught_against_obstacles"]
		match r.use:
			"kitchen","diner","private_dining","break_room","market","retail","pharmacy":
				pieces = ["merchants/paper_bag","valley_props/chipped_ceramic_mug","lunch_room/napkins"]
			"workshop","repair","maintenance","warehouse","stockroom","packing_room":
				pieces = ["valley_props/torn_shipping_envelope","valley_props/tangled_wire_scraps","valley_props/old_fuse_cartridge"]
			"bedroom","living_room","parlor":
				pieces = ["homestead/loose_pages","valley_props/chipped_ceramic_mug","valley_props/torn_shipping_envelope"]
		var anchors := []
		for f: Dictionary in plan.fixtures:
			if f.room == r.id and f.has("size") and f.at[1]<levels[r.floor]+.2:
				anchors.append(f)
		if anchors.is_empty():
			continue
		var count := rng.randi_range(5,8) if state=="searched" else rng.randi_range(2,4)
		var cabinets := anchors.filter(func(a): return a.asset in ["valley_props/kitchen_counter","kit/office_desk","valley_props/dresser","valley_props/tool_chest"])
		if state=="flight":
			count = rng.randi_range(0,1)
		var large := "torn_cardboard_packaging"
		match r.use:
			"market","receiving": large = "broken_produce_crate"
			"kitchen","diner","private_dining": large = "empty_egg_carton"
			"office","management","bedroom","records": large = "detached_drawer"
		if state=="breached" and r.use in ["workshop","warehouse","stockroom"]:
			large = "broken_drywall_chunks"
		if state=="flight" or (state=="secured" and large=="detached_drawer"):
			large = ""
		if r.use=="market":
			count *= 3
		var placed := []
		var pivot := Vector3.ZERO
		for attempt in 48:
			if placed.size()>=count:
				break
			var pt: Vector3
			if placed.is_empty() or attempt%6==0:
				var f: Dictionary = anchors[rng.randi()%anchors.size()]
				if cabinets and attempt<6:
					f = cabinets[0]
				var offset := Vector3(f.center[0]+rng.randf_range(-.45,.45)*f.size[0],0,f.center[2]+f.size[2]*.5+rng.randf_range(.48,1.03))
				pt = Vector3(f.at[0],levels[r.floor]+.004,f.at[2])+offset.rotated(Vector3.UP,deg_to_rad(f.yaw))
			else:
				pt = pivot+Vector3(rng.randf_range(-1.,1.),0,rng.randf_range(-1.,1.))
			var asset: String = pieces[rng.randi()%pieces.size()]
			if r.use=="market":
				asset = "market/sku_%02d" % (rng.randi()%24)
			if placed.is_empty() and large and attempt<14:
				asset = large
			var radius := .15 if asset.begins_with("market/") else .22
			var mesh: Mesh
			if "/" not in asset:
				mesh = prop(asset)
				var box := mesh.get_aabb()
				radius = Vector2(box.size.x,box.size.z).length()*.5+box.get_center().length()*.25
				pt.y -= box.position.y
			elif asset.ends_with("obstacles"):
				radius = .5
			elif asset.ends_with("scraps"):
				radius = .32
			elif asset.ends_with("cartridge"):
				pt.y += .009
			if not _clear(pt,r,radius) or placed.any(func(a): return a[0].distance_to(pt)<radius+a[1]):
				continue
			if placed.is_empty():
				pivot = pt
			var pose := Transform3D(Basis(Vector3.UP,rng.randf_range(-PI,PI)),pt)
			if woodlands and (asset.begins_with("market/sku_") or asset=="merchants/paper_bag"):
				var bank := asset.get_slice("/",0)
				if not shop._libraries.has(bank):
					shop._libraries[bank] = preload("res://scripts/world/terrain/cove_fittings.gd").acquire(bank)
				var source: Mesh = shop._libraries[bank].meshes[asset.get_slice("/",1)]
				pose.basis *= Basis(Vector3.RIGHT,PI*.5)
				var bounds := Transform3D(pose.basis,Vector3.ZERO)*source.get_aabb()
				pose.origin -= Vector3(bounds.get_center().x,bounds.position.y+.003,bounds.get_center().z)
			if asset=="valley_props/chipped_ceramic_mug":
				pose.basis *= Basis(Vector3.BACK,PI*.5)
				pose.origin.y += .045
			if mesh:
				shop._emit(mesh,pose)
			elif not shop._part(asset,pose):
				return false
			placed.append([pt,radius])
		if placed:
			traces[r.id] = placed.size()
	if "city-history-report" in OS.get_cmdline_user_args():
		print("VACANCY ",JSON.stringify([plan.id,state,taken,traces]))
	return true


static func _closure(host: Node3D, o: Dictionary, rng: RandomNumberGenerator) -> void:
	# Cross rails span the jambs. The display and transom remain visible.
	var mk := MeshKit.new()
	var count := rng.randi_range(2,4)
	var braced: bool = host.get_meta("vacancy")=="breached"
	if braced:
		count = 2
	for side in [-1,1]:
		mk.box("wood",Vector3(side*(o.width*.5+.044),o.height*.41,.034),Vector3(.087,o.height*.78,.114),.004)
	for i in count:
		var y: float = o.height*(.18+.47*i/(count-1))
		mk.push_at(Vector3(0,y,.108),Vector3(0,0,rng.randf_range(-4,4)))
		mk.box("wood",Vector3.ZERO,Vector3(o.width+rng.randf_range(.16,.24),rng.randf_range(.14,.21),.034),.003)
		for side in [-1,1]:
			for h in [-.043,.043]:
				mk.cyl("steel",Vector3(side*(o.width*.5+.044),h,.019),.009,.006,10,Vector3.BACK)
		mk.pop()
	if braced:
		var run: float = o.width+.088
		var rise: float = o.height*.47
		var length := Vector2(run,rise).length()
		mk.push_at(Vector3(0,o.height*.415,.141),Vector3(0,0,rad_to_deg(atan2(rise,run))))
		mk.box("worn",Vector3.ZERO,Vector3(length+.094,.124,.032),.003)
		for side in [-1,1]:
			mk.cyl("steel",Vector3(side*length*.5,0,.018),.012,.006,10,Vector3.BACK)
		mk.pop()
	var part := MeshInstance3D.new()
	part.mesh = mk.build()
	for i in part.mesh.get_surface_count():
		var key: String = {"wood":"pbr_wood_oak@weathered","worn":"pbr_wood_dark@weathered",
			"steel":"pbr_steel_dark@aged"}[part.mesh.surface_get_name(i)]
		part.mesh.surface_set_material(i,PbrLib.get_mat(key,PbrLib.Mapping.OBJECT))
	part.position = Vector3(o.at[0],o.at[1],0)
	DistanceFade.settle(part,82,8)
	host.add_child(part)


# Windowless loading walls have no sill markers. Find a continuous stretch
# of wall outside the service aprons. Probe from the alley so a party wall
# inside the next building cannot acquire a plant bed.
static func _yard(host: Node3D, p: Dictionary, rng: RandomNumberGenerator) -> Array:
	var runs := []
	var world := host.get_world_3d().direct_space_state
	var portals := []
	for opening: Dictionary in p.openings:
		if opening.wall!="rear" or opening.a!="exterior" or opening.at[1]>2.1:
			continue
		if opening.kind=="window":
			return []
		portals.append(opening)
	var start := rng.randf_range(-p.width*.5+1.3,-p.width*.5+2.8)
	while start<p.width*.5-1.2:
		var x := start
		start += rng.randf_range(3.4,6.2)
		if portals.any(func(o): return absf(o.at[0]-x)<o.width*.5+2.25):
			continue
		var wall := host.to_global(Vector3(x,.72,-p.depth))
		var ray := PhysicsRayQueryParameters3D.create(wall-host.global_basis.z*1.6,wall+host.global_basis.z*.15,1)
		ray.hit_from_inside = true
		var hit := world.intersect_ray(ray)
		if not hit or hit.collider.get_parent()!=host or hit.normal.dot(-host.global_basis.z)<.93:
			continue
		if hit.position.distance_to(wall)>.09:
			continue
		runs.append({"wall":"rear","at":[x,0,-p.depth],"width":1.68})
	return runs


static func frontages(buildings: Dictionary, greenery := {}) -> void:
	if "city-before" in OS.get_cmdline_user_args():
		return
	var bank = preload("city_finish.gd").valley()
	for entry: Dictionary in buildings.values():
		var host: Node3D = entry.host
		if not host.has_meta("vacancy"):
			continue
		var p: Dictionary = entry.plan
		var history: String = host.get_meta("vacancy")
		var world := host.get_world_3d().direct_space_state
		var rng := RandomNumberGenerator.new()
		rng.seed = str(p.id,int(p.seed),"seams").hash()
		var closed := false
		var batches := {}
		var piers := []
		var seams := []
		for o: Dictionary in p.openings:
			if o.a!="exterior" or o.wall not in ["front","rear"] or o.has("angle"):
				continue
			if o.kind not in ["shopfront","window"] or o.at[1]>2.1:
				continue
			seams.append(o)
		var yard_rng := RandomNumberGenerator.new()
		yard_rng.seed = str(p.id,int(p.seed),"yard").hash()
		seams.append_array(_yard(host,p,yard_rng))
		for o: Dictionary in seams:
			var yard := not o.has("kind")
			if not yard and not closed and history in ["secured","breached"] and o.wall=="front" \
					and o.width<3.6 and o.height>1.2 and o.at[1]>.4 and o.state=="glazed":
				_closure(host,o,rng)
				closed = true
			var chance := .94 if history=="growth" else .26 if history=="flight" else .64
			if rng.randf()>chance and not yard:
				continue
			var edge: float = rng.randf_range(-.35,.35)*o.width+o.at[0]
			var pier := INF
			for side in [-1,1]:
				var candidate: float = o.at[0]+side*(o.width*.5+.31)
				if absf(candidate)>p.width*.5-.34:
					continue
				var clear := true
				for neighbor: Dictionary in p.openings:
					if neighbor.wall==o.wall and neighbor.a=="exterior" and neighbor.at[1]<2.5 and absf(candidate-neighbor.at[0])<neighbor.width*.5+(.28 if neighbor.kind in ["window","shopfront"] else .91):
						clear = false
				if clear and not piers.any(func(v): return absf(v-candidate)<.55):
					pier = candidate
					break
			if yard:
				pier = edge
			var many: bool = history=="growth" or o.wall=="rear"
			for i in rng.randi_range(5,10) if many else rng.randi_range(2,5):
				var x := clampf(edge+rng.randfn(0,.49),o.at[0]-o.width*.48,o.at[0]+o.width*.48)
				if i==0 and many and is_finite(pier):
					x = pier
				var z := rng.randf_range(.15,.42) if not yard else rng.randf_range(.18,.69)
				var pos := host.to_global(Vector3(x,.24,z if o.wall=="front" else -p.depth-z))
				var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(pos,pos-Vector3.UP*2.8,1))
				if not hit or hit.normal.y<.88:
					continue
				var key := "dry_grass_tufts" if rng.randf()<.34 else "foundation_broadleaf_weeds"
				if many and i%4==1:
					key = "shaded_fern_cluster"
				var scale := rng.randf_range(.83,1.92 if many else 1.36)
				var axes := Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3.ONE*scale)
				if not batches.has(key):
					batches[key] = []
				batches[key].append(Transform3D(axes,host.to_local(hit.position)-Vector3.UP*.022))
				if i==0 and many and is_finite(pier):
					piers.append(pier)
					var foot := host.to_local(hit.position)
					var rear: bool = o.wall=="rear"
					foot.z = -p.depth-.02 if rear else .02
					var facing := Basis(Vector3.UP,PI if rear else 0.)
					if not batches.has("wall_ivy"):
						batches.wall_ivy = []
					for stem in rng.randi_range(2,5):
						var growth := Vector3(rng.randf_range(.54,.9),rng.randf_range(.82,2.02),1.)
						var root := foot+Vector3(rng.randf_range(-.11,.11),-.05,0)
						batches.wall_ivy.append(Transform3D(facing.scaled(growth),root))
		if "city-history-report" in OS.get_cmdline_user_args():
			print("FACADE ",JSON.stringify([p.id,history,closed,batches.keys().map(func(k): return [k,batches[k].size()])]))
		for key: String in batches:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = greenery[key] if key in greenery else (bank.meshes[key] if key in bank.meshes else prop(key))
			mm.instance_count = batches[key].size()
			for i in mm.instance_count:
				mm.set_instance_transform(i,batches[key][i])
			var plants := MultiMeshInstance3D.new()
			plants.multimesh = mm
			DistanceFade.settle(plants,53,8)
			host.add_child(plants)
