extends RefCounted
## Fold the room schedule into the normal Whiteout review cameras. The pilot
## also includes two service buildings, an open yard, and underground decks.
const Elevations := preload("res://tools/maps/whiteout/elevations.gd")
const Layouts := preload("res://tools/maps/whiteout/layouts.gd")
const PILOT := ["A01_street","A01_door","A01_lobby","A01_room","A01_director","C02_street","C02_quarter","C02_door","C02_room","F01_street","F01_door","F01_room","G01_street","G01_room","H03_transformer","B2-04_room","B3_aisle","D01_nave","F01_rear","F01_right","F01_quarter","F01_front","F01_left","C02_right","C02_rear"]
const DETAIL := ["twins","flask","lounge","personnel","writing","lab","docket","trays","folds","legal","rations","weights","mail","meals","recovery","ward","bedside"]
static func compose(review) -> Dictionary:
	var views := {}
	if review.args.has("proof"):
		views = Elevations.compose(review.zone,PackedStringArray(["all_sites"]))
		views.merge(Layouts.views(review.zone,Layouts.INTERIORS))
	if review.args.has("returns"):
		for code in review.zone.plans:
			var block: Node3D = review.zone.get_node(code)
			if block.level!="":
				continue
			var d := float(block.footprint.size.y)*.5
			var w := float(block.footprint.size.x)*.5
			var side := -1 if code in ["C01","D01","E02","F03","H02"] else 1
			var end := (.71 if code in ["C01","C02"] else -.7)*d
			var back := -1 if code in ["B01","F03","H02","D03","E01"] else 1
			_frame(views,code+"_back",block,Vector3(-3.4*back,1.64,-d-4.2),Vector3(-1.26*back,1.68,-d))
			_frame(views,code+"_side",block,Vector3(side*(w+7.7),1.64,-side*end+.27*d),Vector3(side*w,minf(5.,float(block.decks[0].h)*.84),-side*end))
			_frame(views,code+"_call",block,Vector3(-1.21,1.58,d+1.56),Vector3(-1.867,1.444,d+.28))
			_frame(views,code+"_bay",block,Vector3(4.19,1.65,d+11.21),Vector3(minf(w*.65,12.9),2.5,d+.47))
	elif review.args.has("pilot"):
		var sample := Elevations.compose(review.zone,PackedStringArray(["all_sites"]))
		for key in PILOT:
			views[key]=sample[key]
		var details := Layouts.views(review.zone,Layouts.INTERIORS)
		details.merge(Layouts.views(review.zone))
		for key in DETAIL:
			if details.has(key):
				views[key]=details[key]
	elif not review.args.has("proof"):
		var roster := {}
		for code in review.zone.plans:
			var block: Node3D = review.zone.get_node(code)
			for deck in block.decks:
				for room in deck.rooms:
					var id := "%s_%02d_%02d" % [code,block.decks.find(deck),deck.rooms.find(room)]
					var frame := Layouts.room_frame(block,deck,room)
					var depth := float(room[4-int(room[5])]-room[2-int(room[5])])
					var eye := frame*Vector3(0,1.62,depth*.5-.86)
					var target := frame*Vector3(0,1.28,-depth*.2)
					views[id]=[eye.x,eye.y,eye.z,target.x,target.y,target.z]
					roster[id]=room[0]
		var names := FileAccess.open(review.folder.path_join("schedule.json"),FileAccess.WRITE)
		names.store_string(JSON.stringify(roster," ",false))
		names.close()
	for arg in review.args:
		if arg.begins_with("sites="):
			var selected: PackedStringArray = arg.trim_prefix("sites=").split(",")
			for id in views.keys():
				if id.get_slice("_",0) not in selected:
					views.erase(id)
	var output := FileAccess.open(review.folder.path_join("views.json"),FileAccess.WRITE)
	output.store_string(JSON.stringify(views," ",false))
	output.close()
	return views

static func _frame(views: Dictionary, key: String, block: Node3D, p: Vector3, q: Vector3) -> void:
	var eye := block.to_global(p)
	var target := block.to_global(q)
	var terrain = block.get_parent().terrain
	eye.y = maxf(eye.y,terrain.height_at(eye.x,eye.z)+1.62)
	views[key] = [eye.x,eye.y,eye.z,target.x,target.y,target.z]

# Check the actual mesh overrides after the stream controller has selected
# a room. A source key alone would miss a stale or unbound streamed sector.
static func inspect(review, id: String) -> void:
	var code := id.get_slice("_",0)
	var block: Node3D = review.zone.get_node(code)
	var host := block if block.level=="" else block.scenery as Node3D
	var count := 0
	if host:
		var mesh := host.get_node_or_null("Partitions") as MeshInstance3D
		if mesh:
			for i in mesh.mesh.get_surface_count():
				var stock := mesh.get_surface_override_material(i) as ShaderMaterial
				if stock and stock.shader==preload("res://shaders/whiteout_precast.gdshader"):
					count += 1
	review.check(count>0,"Missing installed finish "+id)
