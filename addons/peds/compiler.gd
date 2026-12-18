@tool
extends RefCounted
const Geo = preload("geometry.gd")
const Profiles = preload("profiles.gd")
const Placement = preload("placement.gd")
const Corners = preload("corners.gd")
const Lot = preload("res://scripts/world/terrain/cove_building.gd")
const Station = preload("res://scripts/world/terrain/cove_station.gd")
const STATION_FAMILIES := {"slab":"concrete","deck":"wood","panel":"metal","plaster":"plaster"}
const CACHE := "res://.godot/peds/"
const VERSION := 2
var report := {"errors":[],"skipped":[],"buildings":{},"hits":0}
var terrain: Node3D
var terrain_at := Transform3D.IDENTITY
var world_protected := []

static func xf(node: Node, root: Node) -> Transform3D:
	var result := Transform3D.IDENTITY
	while node!=root and node!=null:
		if node is Node3D:
			result = node.transform*result
		node = node.get_parent()
	return result

static func matches(node: Node, terms: Array) -> bool:
	var label := String(node.name).to_lower()
	if node.get_script():
		label += " "+node.get_script().resource_path.get_file()
	for term in terms:
		if term in label:
			return true
	return false

static func discover(root: Node) -> Array:
	var all := []
	for node in [root]+root.find_children("*","Node3D",true,false):
		if node is MapBuilding or node.get_meta("peds_building",false) or node is Lot or (node is Station and node.name=="Station07"):
			all.append(node)
	if all.is_empty() and root is Node3D and not root is Zone:
		all.append(root)
	return all

static func box_from(numbers: Array) -> AABB:
	return AABB(Vector3(numbers[0],numbers[1],numbers[2]),Vector3(numbers[3],numbers[4],numbers[5]))

func context(root: Node, host: Node3D, geo, cfg: Dictionary) -> void:
	var inv := xf(host,root).affine_inverse()
	geo.vegetation.append_array(host.get_meta("peds_vegetation",[]))
	if host is Station:
		var door := AABB(Vector3(-2.06,0,-2.12),Vector3(1.26,2.26,.24))
		geo.openings.append(door)
		geo.handles.append(door)
		geo.protected.append(door.grow(.6))
		geo.rooms.append({"box":AABB(Vector3(-2.35,0,-1.94),Vector3(4.7,2.76,3.88)),"recipe":"office"})
		for pane in [AABB(Vector3(-.8,1.04,-2.1),Vector3(3.2,1.24,.2)),AABB(Vector3(-2.5,1.04,-1.42),Vector3(.2,1.24,2.84))]:
			geo.windows.append(pane)
			geo.openings.append(pane)
			geo.protected.append(pane.grow(.26))
	for box in world_protected:
		var local: AABB = inv*box
		if local.intersects(AABB(Vector3(-180,-50,-180),Vector3(360,150,360))):
			geo.protected.append(local)
	for node in host.find_children("*","Node3D",true,false):
		var at := xf(node,host)
		if node is MeshInstance3D and node.mesh and matches(node,["furniture","prop","trim","light","sign","railing"]):
			geo.occluders.append(at*node.get_aabb())
		if node is MapRoom:
			var r: Rect2 = node.rect()
			var room_path := str(host.get_path_to(node))
			var room_usage: String = cfg.get("rooms",{}).get(room_path,Profiles.infer(node.recipe))
			geo.rooms.append({"box":at*AABB(Vector3(r.position.x,0,r.position.y),Vector3(r.size.x,3.25,r.size.y)),
				"recipe":node.recipe,"id":room_path,"usage":room_usage})
		elif node is MapDoor:
			geo.openings.append(at*AABB(Vector3(-.09,0,-.14),Vector3(node.width+.18,node.height,.28)))
			geo.handles.append(at*AABB(Vector3(node.width-.22,0,-.14),Vector3(.32,node.height,.28)))
			geo.protected.append(at*AABB(Vector3(-.4,-.1,-node.width-.42),Vector3(node.width+.8,node.height+.25,2*node.width+.84)))
		elif matches(node,["window","glaz","portal","door","ladder","stair","loot","quest","container","spawn","interact","loose","elevator","switch","landmark","furniture","vault"]):
			geo.protected.append(AABB(at.origin-Vector3(.88,.22,.88),Vector3(1.76,2.5,1.76)))
		if node.has_meta("peds_exclude"):
			geo.protected.append(at*node.get_meta("peds_exclude"))
		if matches(node,["stair","rail","ladder","switch"]):
			geo.handles.append(AABB(at.origin-Vector3(.45,0,.45),Vector3(.9,1.6,.9)))
		if matches(node,["gutter","drain","pipe"]):
			geo.drainage.append(AABB(at.origin,Vector3.ONE*.12))
		if node is CollisionShape3D and node.shape is BoxShape3D and node.get_parent().get_meta("surface","")=="glass":
			var pane: AABB = at*AABB(-node.shape.size*.5,node.shape.size)
			geo.windows.append(pane)
			geo.openings.append(pane)
			geo.protected.append(pane.grow(.24))
	if "decks" in host:
		for deck in host.decks:
			for line in deck.walls:
				for gap in line[5]:
					var p := Vector3(gap[0],deck.y+1.35,line[1]) if int(line[0])==0 else Vector3(line[1],deck.y+1.35,gap[0])
					var half := Vector3(gap[1]*.5,1.4,.22) if int(line[0])==0 else Vector3(.22,1.4,gap[1]*.5)
					geo.openings.append(AABB(p-half,half*2))
					if gap[2]=="glass":
						geo.windows.append(AABB(p-half+Vector3.UP*1.12,half*2-Vector3.UP*1.12))
					else:
						geo.handles.append(AABB(p-half,half*2))
					geo.protected.append(AABB(p-half,half*2).grow(.6))
	if "opened" in host and host.opened:
		geo.openings.append(AABB(Vector3(-.75,0,host.d-.12),Vector3(1.5,2.4,.24)))
		geo.handles.append(geo.openings.back())
		geo.protected.append(AABB(Vector3(-1.4,-.25,host.d-1.6),Vector3(2.8,3.1,6)))
		geo.rooms.append({"box":AABB(Vector3(-host.w+.1,0,-host.d+.1),Vector3(2*host.w-.2,2.8,2*host.d-.2)),"recipe":"cabin"})
	geo.grade = cfg.get("grade",0)
	for b in cfg.get("exclude",[]):
		geo.protected.append(box_from(b))
		geo.masks.append({"box":box_from(b),"value":0.0,"kind":1})
	for m in cfg.get("masks",[]):
		geo.masks.append({"box":box_from(m.box),"value":m.value,"kind":MASK_TYPES.find(m.get("type","weight"))})
		if m.get("type")=="protect":
			geo.protected.append(box_from(m.box))
	for p in cfg.get("vegetation",[]):
		geo.vegetation.append(Vector3(p[0],p[1],p[2]))

const MASK_TYPES := ["weight","protect","damage","fire","repair","helix","flood","add","subtract"]

func sample_ground(root: Node, host: Node3D, geo, meshes: Array) -> void:
	if not terrain:
		return
	var to_terrain := terrain_at.affine_inverse()*xf(host,root)
	var back := to_terrain.affine_inverse()
	for m in meshes:
		var b: AABB = m.slots[0].xf*m.bounds
		for x in range(floori(b.position.x/2.)-1,ceili(b.end.x/2.)+2):
			for z in range(floori(b.position.z/2.)-1,ceili(b.end.z/2.)+2):
				var cell := Vector2i(x,z)
				if geo.ground.has(cell):
					continue
				var pos := to_terrain*Vector3(x*2,0,z*2)
				if terrain is MapRiverTerrain:
					pos.y = terrain.height_at(Vector2(pos.x,pos.z))
				else:
					pos.y = terrain.height_at(pos.x,pos.z)
				geo.ground[cell] = (back*pos).y

func collect(host: Node3D, geo, cfg: Dictionary) -> Array:
	var list := []
	for mi in [host]+host.find_children("*","MeshInstance3D",true,false):
		if not mi is MeshInstance3D or not mi.mesh or mi.skin or (mi.mesh is ArrayMesh and mi.mesh.get_blend_shape_count()>0):
			continue
		var cove: String = mi.get_meta("peds_slot","")
		var path := str(host.get_path_to(mi))
		if not cove.is_empty():
			if cove.begins_with("@") or cove in ["bark","moss","glass","pane","earth","grit","hay","bulb","straw"]:
				continue
			path = ":"+cove
		elif host is MapBuilding and path not in ["Mesh","Envelope","Partitions"] and not mi.has_meta("peds_shell"):
			continue
		elif host is Station or "opened" in host or matches(mi,["door","glass","decal","sign","prop","interior","furniture","window","trim"]):
			continue
		var slots := []
		var valid := true
		var useful := false
		for i in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.get_mesh_arrays() if mi.mesh is PrimitiveMesh else mi.mesh.surface_get_arrays(i)
			if a.is_empty() or a[Mesh.ARRAY_NORMAL]==null or a.slice(Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM3+1).any(func(v): return v!=null) or a[Mesh.ARRAY_BONES]!=null or (mi.mesh is ArrayMesh and mi.mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES):
				valid = false
				break
			var key := str(mi.mesh.surface_get_name(i)) if mi.mesh is ArrayMesh else ""
			var material: Material = mi.get_active_material(i)
			var name := key
			if cove!="":
				name = STATION_FAMILIES[cove] if host is Station else host.PALETTE[cove][0]
			elif name.is_empty():
				name = str(mi.name)+" "+(material.resource_name if material else "")
			var lookup := key if key!="" else path
			var family := Geo.family(cfg.get("materials",{}).get(lookup,name))
			var confidence := 1. if cfg.get("materials",{}).has(lookup) else (.95 if cove!="" or name.begins_with("pbr_") else .72)
			if family<0 and name in ["Wall","Floor","Shell"]:
				family = 0
				confidence = .45
			if material is BaseMaterial3D and (material.transparency!=0 or material.emission_enabled):
				family = -1
			if "glass" in name:
				var pane: PackedVector3Array = xf(mi,host) * a[Mesh.ARRAY_VERTEX]
				for j in range(0,pane.size(),4):
					var b := AABB(pane[j],Vector3.ZERO)
					for k in range(j+1,mini(j+4,pane.size())):
						b = b.expand(pane[k])
					if b.get_longest_axis_size()<=5.:
						geo.windows.append(b)
						geo.openings.append(b.grow(.08))
						geo.protected.append(b.grow(.24))
			useful = useful or family>=0
			slots.append({"key":key,"mat":family,"confidence":confidence if family>=0 else 0.,"xf":xf(mi,host),"arrays":a})
		if valid and useful:
			list.append({"path":path,"slots":slots,"bounds":mi.mesh.get_aabb(),"source":mi.mesh.resource_path})
	return list

func bake(root: Node, cfg: Dictionary, previous: Resource=null) -> Resource:
	var out := Resource.new()
	report = {"errors":[],"skipped":[],"buildings":{},"hits":0}
	world_protected.clear()
	terrain = null
	if not valid(cfg):
		report.errors.append("Invalid configuration")
		return out
	var items := {}
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	for f in ["compiler.gd","geometry.gd","placement.gd","corners.gd","library/corners.json","library/fragments.json"]:
		digest.update(FileAccess.get_file_as_bytes("res://addons/peds/"+f))
	var revision := digest.finish().hex_encode()
	for n in root.find_children("*","Node3D",true,false):
		if n is MapRiverTerrain or n is DemTerrain or (n.name=="Terrain" and n.has_method("height_at")):
			terrain = n
			terrain_at = xf(n,root)
			if n is MapRiverTerrain:
				n.compute_heights()
		if matches(n,["extract","vehicle","helicopter","helipad","insertion","quest","traversal"]):
			world_protected.append(AABB(xf(n,root).origin-Vector3(5,2,5),Vector3(10,7,10)))
	var filter: String = cfg.get("select","*")
	DirAccess.make_dir_recursive_absolute(CACHE)
	for host in discover(root):
		var path := str(root.get_path_to(host))
		if not path.matchn(filter) and not str(host.name).matchn(filter):
			continue
		var opt := cfg.duplicate(true)
		opt.merge(cfg.get("overrides",{}).get(path,{}),true)
		var old: Dictionary = previous.get_meta("items").get(path,{}) if previous else {}
		if not valid(opt):
			report.errors.append(path+" invalid profile")
			continue
		var geo := Geo.new()
		context(root,host,geo,opt)
		var meshes := collect(host,geo,opt)
		if meshes.is_empty():
			report.skipped.append(path+" no supported shell")
			continue
		var streamed := bool("level" in host and host.level!="")
		if not opt.has("grade") and not streamed:
			sample_ground(root,host,geo,meshes)
		geo.drainage.append_array(geo.windows)
		var label := str(host.name)
		if host is MapBuilding:
			label += " "+host.map_title
		var usage: String = opt.get("usage","auto")
		if usage=="auto":
			usage = Profiles.infer(label+" "+str(geo.rooms.map(func(r): return r.recipe)))
		var weights := Profiles.weights(opt,usage)
		var salt := (str(int(opt.seed))+"|"+path+"|"+str(xf(host,root).origin)).sha256_text().left(7).hex_to_int()
		var corner_gain := float(weights.chips)*float(weights.spall)
		var corner_seed := hash([salt,opt.get("layer_seeds",{}).get("chips",0)])
		if (opt.get("locked_layers",[]).has("chips") or cfg.get("only_layer","chips")!="chips") and not old.is_empty():
			corner_gain = old.get("corner_gain",corner_gain)
			corner_seed = old.get("corner_seed",corner_seed)
		var hash_ctx := HashingContext.new()
		hash_ctx.start(HashingContext.HASH_SHA256)
		hash_ctx.update(var_to_bytes([meshes,geo.rooms,geo.protected,geo.openings,geo.masks,geo.grade,
			geo.ground,geo.handles,geo.drainage,geo.vegetation,geo.occluders]))
		var original_hash := hash_ctx.finish().hex_encode()
		if opt.get("locked",false) and not old.is_empty():
			if original_hash!=old.get("source_hash",""):
				report.errors.append("Revalidate locked building after geometry change at "+path)
				continue
			items[path] = old.duplicate()
			report.buildings[path] = old.summary
			continue
		hash_ctx.start(HashingContext.HASH_SHA256)
		hash_ctx.update(var_to_bytes([revision,original_hash,corner_gain,corner_seed]))
		var hash_id := hash_ctx.finish().hex_encode()
		var cache_path := CACHE+hash_id+".res"
		var data: Resource
		if FileAccess.file_exists(cache_path) and not opt.get("refresh",false):
			data = ResourceLoader.load(cache_path,"",ResourceLoader.CACHE_MODE_IGNORE)
		if not data or not data.has_meta("surfaces"):
			data = Resource.new()
			geo.stats.corners = 0
			for m in meshes:
				for slot in m.slots:
					geo.stats.corners += Corners.replace(slot,geo,corner_seed,corner_gain)
					geo.scan(slot)
			geo.classify()
			var built := []
			for m in meshes:
				var output := ArrayMesh.new()
				var families := []
				for slot in m.slots:
					geo.append(output,slot)
					families.append(slot.mat)
				built.append({"mesh":output,"path":m.path,"families":families,"bounds":m.bounds,"source":m.source})
			data.set_meta("surfaces",built)
			data.set_meta("sites",Placement.sites(geo))
			data.set_meta("stats",geo.stats)
			if ResourceSaver.save(data,cache_path,ResourceSaver.FLAG_COMPRESS)!=OK:
				report.errors.append("Cache write failure "+path)
				continue
		else:
			report.hits += 1
		var extent := 0.
		for m in meshes:
			extent = maxf(extent,m.bounds.get_longest_axis_size())
		var importance := clampf(float(opt.get("importance",1)),.25,2.)
		var decal_limit := clampi(ceili(extent*.3*importance),1,12)
		if not opt.has("budget"):
			opt.budget = clampi(ceili(extent*2.*importance),6,96)
		var details := Placement.select_sites(data.get_meta("sites"),weights,salt,opt)
		var locked: Array = opt.get("locked_layers",[]).duplicate()
		if cfg.has("only_layer"):
			if cfg.only_layer in locked:
				report.errors.append("Layer locked at "+path)
				continue
			locked = Profiles.LAYERS.duplicate()
			locked.erase(cfg.only_layer)
		if locked and not old.is_empty():
			if original_hash!=old.get("source_hash",old.hash):
				report.errors.append("Revalidate locked layers after geometry change at "+path)
				continue
			for layer in locked:
				weights[layer] = old.weights[layer]
			var retained: Array = old.details.filter(func(d): return d.kind in locked)
			for entry in details:
				if not entry.kind in locked and not retained.any(func(d): return d.point.distance_to(entry.point)<.43):
					retained.append(entry)
			details = retained
		# A narrow loss pocket seats exposed reinforcement in the same substrate.
		for detail in details:
			if detail.kind=="rebar":
				var half := Vector3(.052,.11,.052)
				geo.masks.append({"box":AABB(detail.point-half,2.*half),"value":1.,"kind":2})
		var classes := []
		for mesh in meshes:
			for slot in mesh.slots:
				classes.append([slot.key,Geo.FAMILY[slot.mat] if slot.mat>=0 else "preserve",slot.confidence])
		var summary := {"hash":hash_id,"seed":salt,"climate":opt.climate,"condition":opt.condition,"usage":usage,
			"weights":weights,"rooms":geo.rooms.map(func(r): return r.recipe),"openings":geo.openings.size(),"classification":classes,
			"decal_limit":decal_limit,"samples":geo.ground.size(),"physical":details.map(func(d): return d.kind),
			"stats":data.get_meta("stats"),"protected":geo.protected.size(),"details":details.size(),
			"sources":meshes.map(func(m): return [m.path,m.source,m.slots.map(func(s): return s.key)])}
		report.buildings[path] = summary
		items[path] = {"surfaces":data.get_meta("surfaces"),"weights":weights,"salt":salt,"details":details,
			"streamed":streamed,
			"corner_gain":corner_gain,"corner_seed":corner_seed,"source_hash":original_hash,
			"masks":geo.masks,"hash":hash_id,"label":label,"summary":summary,"decal_limit":decal_limit,
			"usage":Profiles.USAGE.keys().find(usage),"climate":Profiles.CLIMATES.keys().find(opt.climate),"wind":float(opt.get("wind",0))}
	# A shared 2-pixel-wide float table holds brush and history boxes. Evaluate
	# in the fragment stage so a brush works in the middle of a single large quad.
	var rows := 0
	for item in items.values():
		item.offset = rows
		rows += item.masks.size()
	if rows>16384:
		report.errors.append("Too many mask volumes for this batch")
	elif rows>0:
		var atlas := Image.create(2,rows,false,Image.FORMAT_RGBAF)
		for item in items.values():
			var row: int = item.offset
			for m in item.masks:
				var start: Vector3 = m.box.position
				var end: Vector3 = m.box.end
				atlas.set_pixel(0,row,Color(start.x,start.y,start.z,m.kind))
				atlas.set_pixel(1,row,Color(end.x,end.y,end.z,m.value))
				row += 1
		out.set_meta("atlas",ImageTexture.create_from_image(atlas))
	out.set_meta("items",items)
	out.set_meta("version",VERSION)
	var recipe := cfg.duplicate(true)
	recipe.erase("only_layer")
	out.set_meta("config",recipe)
	report.version = VERSION
	report.dependencies = {"analysis":revision,"profiles":FileAccess.get_sha256("res://addons/peds/profiles.gd"),
		"climate":FileAccess.get_sha256("res://addons/peds/library/profiles.json"),
		"library":FileAccess.get_sha256("res://addons/peds/library/details.res"),
		"shader":FileAccess.get_sha256("res://addons/peds/weather.gdshaderinc"),
		"adapter":FileAccess.get_sha256("res://addons/peds/standard.gdshader"),
		"relief":FileAccess.get_sha256("res://addons/peds/library/relief.png"),
		"normals":FileAccess.get_sha256("res://addons/peds/library/relief_n.png")}
	out.set_meta("dependencies",report.dependencies)
	if items.is_empty():
		report.errors.append("No eligible buildings")
	return out

static func numbers(a: Variant, size: int) -> bool:
	return a is Array and a.size()==size and a.all(func(v): return (v is int or v is float) and is_finite(v))

static func valid_box(a: Variant) -> bool:
	return numbers(a,6) and minf(a[3],minf(a[4],a[5]))>0

static func valid(o: Dictionary) -> bool:
	if not o.get("select","*") is String or not o.get("only_layer","chips") in Profiles.LAYERS:
		return false
	if not (o.get("climate") in Profiles.CLIMATES and o.get("condition") in Profiles.CONDITIONS and o.get("usage","auto") in Profiles.USAGE.keys()+["auto"] and o.get("faction","neutral") in Profiles.DATA.data.maintenance and o.has("seed")):
		return false
	if not numbers([o.seed,o.get("importance",1),o.get("wind",0),o.get("budget",0),o.get("grade",0)],5):
		return false
	for key in ["layers","channels","materials","environment","rooms","overrides","layer_seeds"]:
		if not o.get(key,{}) is Dictionary:
			return false
	for key in ["locked_layers","vegetation","exclude","masks"]:
		if not o.get(key,[]) is Array:
			return false
	for override in o.get("overrides",{}).values():
		if not override is Dictionary:
			return false
	for material in o.get("materials",{}).values():
		if not material is String or (Geo.family(material)<0 and material!="preserve"):
			return false
	for k in o.get("layer_seeds",{}):
		if not k in Profiles.LAYERS or not numbers([o.layer_seeds[k]],1):
			return false
	for k in o.get("channels",{}):
		if not k in Profiles.CHANNELS or not numbers([o.channels[k]],1) or o.channels[k]<0 or o.channels[k]>100:
			return false
	for k in o.get("environment",{}):
		if not k in ["dust","moisture","iron","frost"] or not numbers([o.environment[k]],1) or o.environment[k]<0 or o.environment[k]>1:
			return false
	for room in o.get("rooms",{}).values():
		if not room in Profiles.USAGE:
			return false
	for layer in o.get("locked_layers",[]):
		if not layer in Profiles.LAYERS:
			return false
	for point in o.get("vegetation",[]):
		if not numbers(point,3):
			return false
	for k in o.get("layers",{}):
		if k not in Profiles.LAYERS or not (o.layers[k] is float or o.layers[k] is int) or o.layers[k]<0 or o.layers[k]>2:
			return false
	for m in o.get("masks",[]):
		if not m is Dictionary or not valid_box(m.get("box")) or not m.get("type","weight") in MASK_TYPES or not numbers([m.get("value")],1) or m.value<0 or m.value>1:
			return false
	for b in o.get("exclude",[]):
		if not valid_box(b):
			return false
	return true
