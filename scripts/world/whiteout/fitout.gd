extends RefCounted
## Fit a scheduled room from its rear wall towards the doorway. The door
## swing, stair cuts, through aisle and work surface clearances take priority.
const Program := preload("res://scripts/world/whiteout/program.gd")
const EXEMPLARS := ["D01","B1-07","B2-07","B3-06","B3-07"]
const PASSES := {
	"employee":["F01","F03","F05","G03","F06"],
	"security":["E02","E03","E04","E05","B1-01"],
	"research":["C01","C02","C04","F04","B2-02"],
	"executive":["A01","A02","E01","C01"]
}
var zone: Zone
var operations
var tickets := {}
var interiors := {}
var rooms_fitted := 0
var placed := 0
var empty := []
var containers := 0
var _roll := RandomNumberGenerator.new()
var _block: Node3D
var _floor: Dictionary
var _geometry: Dictionary
var _solids := {}
var _free := []
var _center := Vector3.ZERO
var _room_xf := Transform3D.IDENTITY
var _width := 0.0
var _length := 0.0
var _used := []
var _fixed := []
var _rotation := 0.0
var _rails := []
var _access := ""
var _title := ""
var _role := ""
var _needs_desk := false
var clusters := 0
var worktops := 0

func populate(owner: Zone, manager) -> void:
	zone = owner
	operations = manager
	_roll.seed = hash("Borealis manifest/"+str(zone.conditions.seed))
	for key in PASSES:
		tickets[key]=[]
	for b in zone.survey.catalogue.values():
		_block = b
		_needs_desk = b.code in manager.REMOTE
		_solids = {}
		_geometry = {}
		interiors[b.code] = _geometry
		_free = []
		for d in b.decks:
			_floor = d
			_fixed = []
			for cut in d.cuts:
				_fixed.append(Rect2(cut[0],cut[1],cut[2]-cut[0],cut[3]-cut[1]).grow(.97))
			# Riser cupboards can open through the side of an adjoining
			# office. Reserve every physical opening, including its far side.
			for wall in d.walls:
				for gap in wall[5]:
					if gap[2]=="glass":
						continue
					var p := Vector2(gap[0],wall[1]) if wall[0]==0 else Vector2(wall[1],gap[0])
					var half := Vector2(gap[1]*.5+.12,1.88) if wall[0]==0 else Vector2(1.88,gap[1]*.5+.12)
					_fixed.append(Rect2(p-half,half*2))
			for riser in d.stairs:
				var end: float = riser[1]+riser[2]*(riser[4]+1.74)
				_fixed.append(Rect2(riser[0]-2.0,minf(end,riser[1]),4,absf(end-riser[1])).grow(.87))
			for r in d.rooms:
				_room(r)
		if _free.size():
			var quota := clampi(roundi(_free.size()*.32),1,12)
			# Draw individual room sockets without replacement. Geometry stays
			# identical across raids, searchable records do not affect the bake.
			for j in quota:
				var slot: Array = _free.pop_at(_roll.randi_range(0,_free.size()-1))
				_search(slot)
	for key in PASSES:
		var choices: Array = tickets[key]
		if choices.is_empty():
			push_error("Missing public credential location for "+key)
			continue
		var j := _roll.randi_range(0,choices.size()-1)
		operations._insert(choices[j],"wo_"+key)
		if key=="employee" and choices.size()>1:
			operations._insert(choices[(j+1)%choices.size()],"wo_probe")
	print("FIT ",rooms_fitted," rooms, ",placed," articles, ",containers," active searches, empty ",empty.size()," ",empty.slice(0,10))
	operations = null
	print("FIT groups ",clusters," supported equipment sets ",worktops)

func _room(r: Array) -> void:
	_title = r[0]
	_role = Program.purpose(_block.code,_title)
	_access = Program.access(_block.code,_title)
	var spec: Array = Program.ROOMS[_role]
	# Operations used to match "rations". Keep the original provision box
	# and loot pool in place while fitting the room for its actual purpose.
	var search_spec: Array = Program.ROOMS["pantry"] if _title in ["Operations","Operations director"] else spec
	var axis := int(r[5])
	_width = r[axis+3]-r[axis+1]
	_length = r[4-axis]-r[2-axis]
	_center = Vector3((r[1]+r[3])*.5,_floor.y,(r[2]+r[4])*.5)
	_rotation = PI*.5*r[6] if axis==1 else (PI if r[6]<0 else 0.0)
	_room_xf = Transform3D(Basis(Vector3.UP,_rotation),_center)
	_used = []
	_rails = [-_width*.5+.42,-_length*.5+1.62,-_length*.5+1.62]
	var flip := posmod(hash(str(_block.code)+_title+str(_center)),2)==0
	var count := 0
	var manual: bool = _block.code in EXEMPLARS
	var compute: bool = _block.code in ["B3-02","B3-04","B3-06"] and (_title.begins_with("Core") or _title.begins_with("Compute"))
	if _needs_desk and _floor.y==0 and not compute and _role not in ["wash","riser","isolation","ward","cold","decon","thermal","water","waste","cooling"] and _width>4.0 and _length>4.6:
		var desk := _seat("desk",0,flip)
		if desk!=Transform3D.IDENTITY:
			operations.console_at(_block,desk)
			_needs_desk = false
			count += 1
	# Preserve the shift desk, hoists, access landings and transfer cases.
	if manual and _floor.y==0 and r==_floor.rooms[0]:
		match str(_block.code):
			"D01":
				for at in [Vector2(-25,5.5),Vector2(-29,14.4),Vector2(-31,10),Vector2(-26,15.9),Vector2(27,-15),Vector2(26,-6),Vector2(25,14)]:
					_fixed.append(Rect2(at-Vector2(2.7,2.5),Vector2(5.4,5)))
			"B1-07":
				_fixed.append(Rect2(-18,-22.5,9,2.6))
			"B3-06":
				_fixed.append(Rect2(-6,6.4,3.6,3.8))
			"B2-07":
				_fixed.append(Rect2(3,-12,2.2,2))
	# Outside the repeatable circulation blocks, authored landings can
	# interrupt a wall. Fit only where the walkable envelope permits.
	var cabinet: String = search_spec[0]
	var reach := _seat(cabinet,0,flip)
	if reach==Transform3D.IDENTITY and not compute:
		cabinet = "duffel_bag" if _role in ["twin","refuge","bedroom"] else "tool_box"
		reach = _seat(cabinet,0,not flip)
	if reach!=Transform3D.IDENTITY:
		var table: String = search_spec[1]
		if _access=="technical" and _block.level=="B3":
			table = "wo_compute"
		elif _access in ["executive","research"]:
			table = "wo_restricted"
		elif _access=="security":
			table = "high_security"
		elif table=="wo_compute":
			table = "electronics_case"
		var socket := [cabinet,reach,_title,table,_access]
		if _access!="" and _roll.randf()<.58:
			_search(socket)
		else:
			_free.append(socket)
		count += 1
	if compute:
		count += 1
	elif _title in ["Service descent","Restricted descent"]:
		count += 1
	else:
		if not compute and _title!="Shift desk":
			_workgroups(flip)
		var target := mini(spec.size()-2,2+floori(_width*_length/10.5))
		for idx in target:
			var prop: String = spec[idx+2]
			var track: int = [0,1,2,0,2,1,0,2][idx%8]
			if prop in ["computer_workstation","sample_rack"]:
				var bench := _seat("desk",track,flip)
				if bench!=Transform3D.IDENTITY:
					_on_top(bench,prop)
					count += 1
				continue
			var xf := _seat(prop,track,flip)
			if xf!=Transform3D.IDENTITY:
				if prop=="desk" and _role in ["office","records","executive","hardware","reception"]:
					_on_top(xf,"computer_workstation")
				count += 1
	if count>0:
		rooms_fitted += 1
	else:
		empty.append(str(_block.code)+"/"+_title)

func _seat(kind: String, track: int, mirror: bool) -> Transform3D:
	var e := Props.entry(kind)
	var aabb: AABB = e.mesh.get_aabb()
	if aabb.size.y>_floor.h-.32:
		return Transform3D.IDENTITY
	var w := aabb.size.x
	var d := aabb.size.z
	for i in 3:
		var line := (track+i)%3
		var side := (1 if line==1 else -1)*(-1 if mirror else 1)
		var end := _width*.5-.39 if line==0 else _length*.5-.62
		var limit := _length if line==0 else _width
		if d+.98>limit*.5:
			continue
		var t := float(_rails[line])+w*.5
		while t+w*.5<=end:
			var x := (-t if mirror else t) if line==0 else side*(-_width*.5+.31+d*.5)
			var z := -_length*.5+.31+d*.5 if line==0 else t
			var rot := .0 if line==0 else PI*.5*side
			var xf := _locate(kind,aabb,Vector3(x,0,z),rot)
			if xf!=Transform3D.IDENTITY:
				_rails[line] = t+w*.5+.22
				return xf
			t += .49
	return Transform3D.IDENTITY

func _on_top(xf: Transform3D, kind: String) -> void:
	# Steel desk has a 760 mm worktop. Give the back edge of the CRT
	# clearance and keep its keyboard within the front lip.
	var bounds: AABB = Props.entry(kind).mesh.get_aabb()
	var p := bounds.get_center()
	p.y = bounds.position.y
	var origin := Vector3(-.05,.766,0)-p
	if kind=="sample_rack":
		origin.x = .32
		_place("research_case",xf*Transform3D(Basis.IDENTITY,Vector3(-.217,.766,.01)))
	_place(kind,xf*Transform3D(Basis.IDENTITY,origin))
	worktops += 1

func _station(kind: String, x: float, z: float, angle: float) -> Transform3D:
	var box: AABB = Props.entry(kind).mesh.get_aabb()
	if box.size.y>_floor.h-.4:
		return Transform3D.IDENTITY
	return _locate(kind,box,Vector3(x,0,z),angle)

func _workgroups(flip: bool) -> void:
	if _width<5.1 or _length<5.6:
		return
	# Deep rooms have opposing islands, shallow wings use one return.
	# All elements pass the same door, stair and working aisle checks.
	var side := -1 if flip else 1
	var count := placed
	var x := clampf(_width*.228,1.73,3.86)
	var rear := -_length*.5+2.32
	var last := _length*.5-2.29
	if _role in ["conference","canteen"] and _width>=8:
		for s in [-1,1]:
			var furniture := "conference_table" if _role=="conference" else "dining_table"
			if _width>9.4 or s==side:
				_station(furniture,s*maxf(x,2.78),-.14,PI*.5)
	elif _role in ["office","records","executive","control","watch","hardware","links","reception","custody"]:
		if _width>=7:
			for s in [side,-side]:
				if s!=side and (_width<10.2 or _role in ["executive","custody"]):
					continue
				var row := -1.08 if _length>8 else -.48
				while row<last:
					var desk := _station("desk",x*s,row,PI*.5*s)
					if desk!=Transform3D.IDENTITY:
						_on_top(desk,"computer_workstation")
						_station("chair",(x+.85)*s,row+.06,-s*PI*.5+.16*side)
					if _role!="office":
						break
					row += 2.38
	elif _role in ["lab","cold","dispensary","isolation","clinic","ward","decon"]:
		if _width>=7.4:
			for s in [side,-side]:
				var place_x: float = x*s
				var kind := "lab_bench"
				var interval := 2.73
				if _role=="cold" or _role=="dispensary":
					kind = "pharma_fridge" if s==side else "lab_bench"
					interval = .874 if s==side else 2.73
				elif _role in ["isolation","ward","clinic"]:
					kind = "hospital_bed"
					interval = 2.97
					place_x = maxf(x,2.36)*s
				elif _role=="decon":
					kind = "locker"
					interval = .78
				var row := maxf(rear,-3.82)
				while row<last:
					var elem := _station(kind,place_x,row,-s*PI*.5)
					if elem!=Transform3D.IDENTITY and kind=="hospital_bed":
						_station("iv_stand",place_x,row+.91,.29*s)
					row += interval
	elif _role in ["freight","store","power","compute","tool","fabrication","thermal","water","cooling","truck"]:
		var equipment := {
			"freight":["rack_pallet","pallet_stack"],"store":["shelf_metal","boxes"],
			"power":["switchgear_cab","battery_bank"],"compute":["server_rack","server_rack"],
			"tool":["workbench","tool_trolley"],"fabrication":["hydraulic_press","workbench"],
			"thermal":["pressure_vessel","water_pump"],"water":["water_pump","water_filtration"],
			"cooling":["compressor_unit","pressure_vessel"],"truck":["welding_station","workbench"]}
		if _width>=7.2:
			for s in [side,-side]:
				var kind: String = equipment[_role][0 if s==side else 1]
				var item: AABB = Props.entry(kind).mesh.get_aabb()
				var pitch := item.size.x+(.19 if _role in ["compute","power"] else .61)
				var z := maxf(rear,-6.3)+item.size.x*.3
				while z<last:
					_station(kind,x*s,z,-s*PI*.5)
					z+=pitch
	elif _role in ["lounge","suite","refuge","transit","staff","triage"]:
		if _title=="Ticketing":
			_station("desk",0,-1.86,0)
		if _width>=7.3:
			var kind := "bench" if _role!="lounge" else "sofa"
			_station(kind,x*side,-.38,-side*PI*.5)
			_station("coffee_table" if _role=="lounge" else "bench",-x*side,-.38,side*PI*.5)
	if placed>count:
		clusters += 1

func _locate(kind: String, bounds: AABB, center: Vector3, yaw: float) -> Transform3D:
	var basis := Basis(Vector3.UP,yaw)
	var foot := bounds.get_center()
	foot.y = bounds.position.y
	var local := Transform3D(basis,center-basis*foot)
	var box := local*bounds
	var span := Rect2(box.position.x,box.position.z,box.size.x,box.size.z)
	if not Rect2(-_width*.5,-_length*.5,_width,_length).grow(-.28).encloses(span):
		return Transform3D.IDENTITY
	if span.intersects(Rect2(-1.14,-.98,2.28,_length*.5+1.1)) or span.intersects(Rect2(-2,_length*.5-2.2,4,2.2)):
		return Transform3D.IDENTITY
	for rect: Rect2 in _used:
		if rect.intersects(span):
			return Transform3D.IDENTITY
	var xf := _room_xf*local
	var b := xf*bounds
	for rect: Rect2 in _fixed:
		if rect.intersects(Rect2(b.position.x,b.position.z,b.size.x,b.size.z)):
			return Transform3D.IDENTITY
	_used.append(span.grow(.14))
	_place(kind,xf)
	return xf

func _place(kind: String, xf: Transform3D) -> void:
	placed += 1
	_geometry.get_or_add(kind,[]).append(xf)
	var e := Props.entry(kind)
	if e.cols.is_empty():
		return
	var mat: String = e.info.surface
	if not _solids.has(mat):
		var body := StaticBody3D.new()
		body.name = "Fixtures_"+mat
		body.collision_mask = 0
		body.set_meta("surface",mat)
		_block.add_child(body)
		_solids[mat]=body
	Zone.add_boxes(_solids[mat],e.cols,xf)

func _search(slot: Array) -> void:
	var aabb: AABB = Props.entry(slot[0]).mesh.get_aabb()
	var xf: Transform3D = slot[1]
	var base := aabb.get_center()
	base.y = aabb.position.y
	xf.origin = xf*base
	var node := zone.search_at(_block,xf,aabb.size+Vector3(.096,.05,.096),str(slot[2])+" / "+str(slot[0]).replace("_"," "),slot[3])
	containers += 1
	if slot[4]=="":
		for access in PASSES:
			if _block.code in PASSES[access]:
				tickets[access].append(node)

func show_fittings(b: Node3D) -> void:
	var root := Node3D.new()
	root.name = "Fittings"
	b.add_child(root)
	b.fittings = root
	preload("res://scripts/world/whiteout/signage.gd").new().attach(b,root)
	var groups: Dictionary = interiors[b.code]
	preload("res://scripts/world/whiteout/finishes.gd").new().finish(b,root,groups)
	for kind in groups:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = Props.entry(kind).mesh
		var xforms: Array = groups[kind]
		batch.instance_count = xforms.size()
		for i in xforms.size():
			batch.set_instance_transform(i,xforms[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.name = kind
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
