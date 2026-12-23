extends RefCounted
## Fit a scheduled room from its rear wall towards the doorway. The door
## swing, stair cuts, through aisle and work surface clearances take priority.
const Seating := preload("res://scripts/world/whiteout/seating.gd")
const Program := preload("res://scripts/world/whiteout/program.gd")
const Fixtures := preload("res://scripts/world/whiteout/room_fixtures.gd")
const Furniture := preload("res://scripts/world/whiteout/furniture.gd")
const EXEMPLARS := ["D01","B1-07","B2-07","B3-06","B3-07"]
# Working face on the return wall. Keep the painted aisle and all of the
# original allocations and furnishing positions, including the cable drums.
const HYDRONICS := {
	"A00":{"Mechanical room":["heat_station",1]},
	"B1-04":{"Filtration":["duplex_filter",-1],"Heat recovery":["heat_station",1]},
	"B1-08":{"Water heaters":["heat_station",-1],"Heat distribution":["heat_station",-1],
		"District header":["duplex_filter",1],"Pressure vessels":["duplex_filter",1]},
	"H01":{"Tailrace":["duplex_filter",-1]},
}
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
var seating := Seating.new()
var displays := {}
var _models := {}
var _counts := {}
var _tasks := []
var _room_seed := 0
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
var _approaches := []
var _fixed := []
var _windows := []
var _rotation := 0.0
var _rails := []
var _access := ""
var _title := ""
var _role := ""
var _needs_desk := false
var clusters := 0
var worktops := 0
var unplaced: Array[String] = []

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
		_models = {}
		displays[b.code] = _models
		_free = []
		for d in b.decks:
			_floor = d
			_fixed = []
			_windows = []
			for cut in d.cuts:
				_fixed.append(Rect2(cut[0],cut[1],cut[2]-cut[0],cut[3]-cut[1]).grow(.97))
			# Riser cupboards can open through the side of an adjoining
			# office. Reserve every physical opening, including its far side.
			for wall in d.walls:
				for gap in wall[5]:
					var p := Vector2(gap[0],wall[1]) if wall[0]==0 else Vector2(wall[1],gap[0])
					if gap[2]=="glass":
						var reveal := Vector2(gap[1]*.5,1.1) if wall[0]==0 else Vector2(1.1,gap[1]*.5)
						_windows.append(Rect2(p-reveal,reveal*2))
						continue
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
	if not unplaced.is_empty():
		print("Borealis storage skipped ",unplaced)
	operations = null
	print("FIT groups ",clusters," supported equipment sets ",worktops)

func _room(r: Array) -> void:
	_title = r[0]
	_role = Program.purpose(_block.code,_title)
	_access = Program.access(_block.code,_title)
	var stock := Program.stock_role(_block.code,_title)
	var search_spec: Array = Program.ROOMS["pantry"] if _title in ["Operations","Operations director"] else Program.ROOMS[stock]
	var axis := int(r[5])
	_width = r[axis+3]-r[axis+1]
	_length = r[4-axis]-r[2-axis]
	_center = Vector3((r[1]+r[3])*.5,_floor.y,(r[2]+r[4])*.5)
	_rotation = PI*.5*r[6] if axis==1 else (PI if r[6]<0 else 0.0)
	_room_xf = Transform3D(Basis(Vector3.UP,_rotation),_center)
	_used = []
	_approaches = []
	_rails = [-_width*.5+.42,-_length*.5+1.62,-_length*.5+1.62]
	_room_seed = hash(str(_block.code)+_title+str(_center))
	var flip := _room_seed%2==0
	_counts = {}
	_tasks = Furniture.tasks(_role)
	var count := 0
	var manual: bool = _block.code in EXEMPLARS
	var compute: bool = _block.code in ["B3-02","B3-04","B3-06"] and (_title.begins_with("Core") or _title.begins_with("Compute"))
	if _needs_desk and _floor.y==0 and not compute and stock not in ["wash","riser","isolation","ward","cold","decon","thermal","water","waste","cooling"] and _width>4.0 and _length>4.6:
		var desk := _seat("desk",0,flip)
		if desk!=Transform3D.IDENTITY:
			operations.console_at(_block,desk)
			_reserve_front(desk,"desk")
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
	var reach := Transform3D.IDENTITY
	if _role=="twin" or _title in ["Single 21","Gym"] or (_role=="conference" and (_width<7 or _width>=12)):
		# Use the side return for tall lockers, clear of the window and
		# any service entrance in the rear corner.
		for side in [1,-1]:
			var z := 1.04 if _role=="conference" else .36
			reach = _station(cabinet,side*(_width*.5-.61),z,-side*PI*.5)
			if reach!=Transform3D.IDENTITY:
				break
	if reach==Transform3D.IDENTITY:
		reach = _seat(cabinet,0,flip)
	# Try a smaller fixture appropriate to the room. If there is no safe
	# approach, leave the room off the random manifest. Never add a bag.
	if reach==Transform3D.IDENTITY and not compute:
		match _role:
			"twin","suite","bedroom","lounge": cabinet = "nightstand"
			"refuge","laundry","wash": cabinet = "bathroom_cabinet"
			"transit","staff": cabinet = "suitcase"
			"office","reception","records","executive": cabinet = "filing_cabinet"
			"clinic","theatre","ward","decon": cabinet = "medical_case"
			"canteen","kitchen","pantry": cabinet = "food_box"
			"control","conference","watch": cabinet = "electronics_case"
			_: cabinet = search_spec[0]
		reach = _seat(cabinet,0,not flip)
	if reach==Transform3D.IDENTITY and not compute:
		unplaced.append(str(_block.code)+"/"+_title)
	if reach!=Transform3D.IDENTITY:
		_reserve_front(reach,cabinet)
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
	if compute or _title in ["Service descent","Restricted descent"]:
		count += 1
	else:
		var start := placed
		_furnish(flip)
		if HYDRONICS.has(_block.code) and HYDRONICS[_block.code].has(_title):
			var kit: Array = HYDRONICS[_block.code][_title]
			var added := _station(kit[0],2.04*kit[1],.87-_length*.5,0.)
			if added==Transform3D.IDENTITY:
				push_warning("Reserved service bay occupied at "+str(_block.code)+"/"+_title)
		count += placed-start
	if count>0:
		rooms_fitted += 1
	else:
		empty.append(str(_block.code)+"/"+_title)

func _reserve_front(xf: Transform3D, kind: String) -> void:
	# The choice of searchable sockets varies by raid. Reserve the same
	# standing space for every candidate so navigation stays deterministic.
	var bounds: AABB = Props.entry(kind).mesh.get_aabb()
	var p := bounds.get_center()
	p.z = bounds.end.z+.47
	var local := _room_xf.affine_inverse()*xf
	var box := local*AABB(p-Vector3(.42,0,.47),Vector3(.84,1,.94))
	_used.append(Rect2(box.position.x,box.position.z,box.size.x,box.size.z))
	# Keep several possible turns from the central aisle to a rear cabinet.
	# A clear patch at its handle alone can still be sealed off by islands.
	if local.basis.z.z<.99 or _role in ["wash","riser"]:
		return
	var front := local*Vector3(bounds.get_center().x,0,bounds.end.z)
	var x := clampf(front.x,-_width*.5+.91,_width*.5-.91)
	var choices := []
	var z := front.z+.76
	while z<=.36:
		var leg := Rect2(x-.71,front.z+.01,1.42,z-front.z+.7)
		var cross := Rect2(minf(x,0)-.71,z-.71,absf(x)+1.42,1.42)
		var middle := Rect2(-.71,z-.71,1.42,absf(z)+1.42)
		choices.append([leg,cross,middle])
		z += .32
	if not choices.is_empty():
		_approaches.append(choices)

func _preserves_access(span: Rect2) -> bool:
	var remaining := []
	for choices in _approaches:
		var clear := []
		for path in choices:
			if not (span.intersects(path[0]) or span.intersects(path[1]) or span.intersects(path[2])):
				clear.append(path)
		if clear.is_empty():
			return false
		remaining.append(clear)
	_approaches = remaining
	return true

func _furnish(flip: bool) -> void:
	# Only after the original storage stand and through route are reserved.
	# These are workstation footprints. None participate in raid allocation.
	if _block.code=="B04" and _title=="Cable drums":
		_seat("reel_cradle",0,flip)
	if _block.code=="F07":
		_station("convector",1.5 if _title=="Drying" else -1.5,-_length*.5+.64,0)
		if _title=="Heated refuge":
			_station("bench",.48,-_length*.5+.71,0)
			_seat("water_cooler",2,flip)
		else:
			_station("bench",-.227,-_length*.5+.71,0)
	if _block.code=="E02" and _title=="Response bays":
		for kind in ["locker","locker","tool_trolley","compressor_unit","workbench"]:
			_seat(kind,2,flip)
	if _block.code=="D04" and _title=="Repair":
		_seat("workbench",2,flip)
	if _block.code=="C04" and _title in ["Dirty change","Clean change"]:
		_seat("bathroom_sink",2,flip)
	match _role:
		"wash":
			_washroom()
			return
		"twin","bedroom","suite":
			_sleeping(flip)
			return
		"conference","canteen":
			_tables(flip)
			return
		"ward","clinic","theatre":
			_care(flip)
			return
		"laundry":
			_laundry(flip)
			return
		"lounge":
			_lounge(flip)
			return
	if _title=="Gym":
		for side in [-1,1]:
			_station("weight_rack",side*_width*.245,-_length*.5+.79,0)
			_station("gym_bench",side*_width*.245,-.38,side*PI*.5)
		_seat("water_cooler",2,flip)
		_seat("locker",1,flip)
		return
	if _title=="Ice making" and _block.code=="B1-05":
		# Cold chain equipment and bins, with a clear working face.
		_seat("pharma_fridge",0,flip)
		_seat("compressor_unit",1,flip)
		_seat("shelf_metal",2,flip)
		_seat("food_cooler",2,flip)
		_seat("water_filtration",1,flip)
		return
	if _role=="office" and _width<4.5 and _length>5.45:
		# Run one desk across the end of a narrow office. A pair on the
		# side walls would put both operators in the path to the files.
		for s in [-1,1]:
			var desk := _station("desk",s*(_width*.5-1.06),-_length*.5+.67,0)
			if desk!=Transform3D.IDENTITY:
				_on_top(desk,"computer_workstation")
				_seat("bookshelf",1,flip)
				_seat("trash_can",2,flip)
				return
	if _length<4 and _role in ["control","tool","custody"]:
		# Short checkpoint wings are wider than they are deep. Use the
		# unoccupied end instead of the usual run along the back wall.
		for s in [-1,1]:
			var kind := "workbench" if _role=="tool" else "desk"
			var xf := _station(kind,s*(_width*.5-1.39),-_length*.5+.69,0)
			if xf!=Transform3D.IDENTITY:
				if kind=="desk":
					_on_top(xf,"computer_workstation")
				break
	if _role=="control" and _width<4.5:
		for s in [-1,1]:
			var xf := _station("control_console",s*(_width*.5-1.1),-_length*.5+.76,0)
			if xf!=Transform3D.IDENTITY:
				_chair(xf,.91)
				break
	if _title!="Shift desk":
		_workgroups(flip)
	if _role=="records" and _width>=7.1:
		_seat("shelf_metal",0,flip)
	var spec: Array = Program.ROOMS[_role]
	var target := mini(spec.size()-2,2+floori(_width*_length/10.5))
	for idx in target:
		var prop: String = spec[idx+2]
		var track: int = [0,1,2,0,2,1,0,2][idx%8]
		# A chair belongs at the working face of a desk or console.
		if prop=="chair":
			continue
		if prop in ["desk","computer_workstation"] and not _needs_station():
			continue
		# Share ancillary equipment between adjacent offices.
		if prop in ["copier","water_cooler"] and _role in ["office","records","conference"]:
			if (_room_seed+idx)%3!=0 and not _title.begins_with("Copy"):
				continue
		if prop in ["computer_workstation","sample_rack"]:
			var bench := _seat("desk",track,flip)
			if bench!=Transform3D.IDENTITY:
				_on_top(bench,prop)
			continue
		var xf := _seat(prop,track,flip)
		if xf==Transform3D.IDENTITY:
			if prop in ["nurse_station","reception_desk"]:
				var compact := _seat("desk",0,flip)
				if compact!=Transform3D.IDENTITY:
					_on_top(compact,"computer_workstation")
			continue
		if prop=="desk":
			_on_top(xf,"computer_workstation")
		elif prop in ["control_console","surveillance_station"]:
			_chair(xf,.91)

func _seat(kind: String, track: int, mirror: bool) -> Transform3D:
	var e := Fixtures.entry(kind)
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

func _needs_station() -> bool:
	var limit := 2
	if _role=="office":
		limit = clampi(roundi(_width*_length/24.0),1,4)
	elif _role in ["executive","custody","watch","reception","lab","triage"]:
		limit = 1
	return _counts.get("desk",0)<limit

func _on_top(xf: Transform3D, kind: String) -> void:
	if kind=="computer_workstation":
		var n: int = _counts.get("computer_workstation",0)
		if n>0:
			for task in _tasks:
				n += int(_counts.get(task,0))
			var job: String = _tasks[(_room_seed+n-1)%_tasks.size()]
			_place(job,xf.translated_local(Vector3.UP*.766))
			_chair(xf,.81)
			worktops += 1
			return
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
	if kind=="computer_workstation":
		_chair(xf,.81)
	worktops += 1

func _chair(xf: Transform3D, distance: float) -> void:
	var local := _room_xf.affine_inverse()*xf
	for offset in [-.095,.157,-.27]:
		var p := local*Vector3(offset,0,distance)
		if _station("chair",p.x,p.z,local.basis.get_euler().y+PI)!=Transform3D.IDENTITY:
			return

func _station(kind: String, x: float, z: float, angle: float) -> Transform3D:
	var box: AABB = Fixtures.entry(kind).mesh.get_aabb()
	if box.size.y>_floor.h-.4:
		return Transform3D.IDENTITY
	return _locate(kind,box,Vector3(x,0,z),angle)

func _washroom() -> void:
	var rear := -_length*.5
	var half := _width*.5
	if _title=="Wash up":
		# Keep the pass from the kitchen open. The original vanity is
		# the separate hand basin, the steel bowls take the dirty dishes.
		_station("wash_sink",-half+.56,rear+2.32,PI*.5)
		_station("trash_can",half-.61,-.33,-PI*.5)
		return
	var showers := _title in ["Shower","Showers"]
	var bath := _title.begins_with("Bath")
	# Use the wall opposite the connecting door. The narrowest apartment
	# bath has only 1.16 m beyond the reserved swing of that door.
	for s in [-1,1]:
		var x: float = (half-.65)*s
		var angle: float = -s*PI*.5
		var at := rear+2.53
		if showers:
			for j in clampi(floori((_length-4.4)/1.37),1,4):
				_station("shower_bay",x,at+j*1.41,angle)
			if _width<5:
				break
			continue
		if _length<6.0:
			at = -.09 if _width>4 else -.94
		var screen := _station("wc_screen",x,at,angle)
		if screen==Transform3D.IDENTITY:
			continue
		_place("toilet",screen.translated_local(Vector3(0,0,-.107)))
		if bath:
			_station("shower_bay",x,at+1.39,angle)
		elif _length>8.1 and _title!="Private WC":
			var next := _station("wc_screen",x,at+1.38,angle)
			if next!=Transform3D.IDENTITY:
				_place("toilet",next.translated_local(Vector3(0,0,-.107)))
		break
	# C04 has a hand basin in the existing vanity and a separate utility bath.
	if _width>4.35 and not (_block.code=="C04" and showers):
		_seat("bathroom_sink",0,false)
	if showers:
		if _block.code=="C04":
			_station("bench",-1.13,rear+.688,0.)
			_station("rinse_station",1.384,rear+.692,0.)
		else:
			_seat("bench",2,false)
	elif _width>4:
		_seat("trash_can",2,false)

func _sleeping(flip: bool) -> void:
	var head := -_length*.5
	var side := -1 if flip else 1
	var double := _role=="suite"
	var bed := "bed_double" if double else "bed_single"
	var gap := 1.25 if double else .945
	# The first two dorm floors have a riser door on the left in Twin 01
	# and Twin 11. Offset both beds together to leave its landing open.
	var pair := _role=="twin"
	var shift := .99 if _title in ["Twin 01","Twin 11"] else 0.0
	var first := gap+shift if pair else (.32 if _title=="Single 21" else 0.0)
	if _station(bed,first,head+1.45,0)==Transform3D.IDENTITY:
		_seat(bed,0,flip)
	if pair:
		_station(bed,shift-gap,head+1.45,0)
		_station("nightstand",shift,head+.68,0)
	else:
		for s in [side,-side]:
			if _station("nightstand",first+gap*s,head+.68,0)!=Transform3D.IDENTITY and not double:
				break
	if not pair or _width>=7.3:
		_seat("wardrobe",1,flip)
	if double:
		_seat("sofa",2,flip)
		_seat("armchair",1,flip)
		_seat("dresser",2,flip)
	elif _width>6.2:
		var desk := _seat("desk",2,flip)
		if desk!=Transform3D.IDENTITY:
			_chair(desk,.81)
	if _room_seed%3!=0:
		_seat("suitcase",1,not flip)

func _laundry(flip: bool) -> void:
	if _block.code=="F06":
		match _title:
			"Laundry":
				for i in 3:
					_seat("laundry_pair",0,flip)
			"Soiled intake":
				_seat("wash_sink",1,flip)
			"Sorting","Clean issue":
				_seat("folding_station",0,flip)
	elif _title=="Laundry":
		for i in 3:
			_seat("washer",0,flip)
	if _title in ["Laundry","Drying","Soiled intake"]:
		_seat("drying_rack",1,flip)
	_seat("linen_cart",2,flip)
	if _title!="Drying":
		_seat("shelf_metal",1,flip)
	if _title in ["Clean issue","Sorting","Soiled intake","Linen"]:
		_seat("linen_cart",0,not flip)
	if _block.code=="F02" and _title=="Linen" and not _counts.has("linen_cart"):
		# The short return beside the cabinet falls between the normal
		# .49 m placement increments. Use its surveyed parking recess.
		for s in [-1,1]:
			if _station("linen_cart",s*1.02,-1.74,-s*PI*.5)!=Transform3D.IDENTITY:
				break
	if _title=="Sorting":
		_seat("desk",1,flip)
	if _block.code=="F06":
		if _title=="Soiled intake":
			_seat("drying_rack",1,flip)
		elif _title=="Laundry":
			_seat("linen_cart",1,flip)
		else:
			_seat("linen_cart",2,flip)
			_seat("folding_station",1,flip)

func _lounge(flip: bool) -> void:
	var quiet := _title.begins_with("Reading") or _title.begins_with("Quiet")
	var side := -1 if flip else 1
	var x := minf(3.52,_width*.5-.81)
	for s in [side,-side]:
		var sofa := _station("sofa_red" if flip else "sofa",s*x,-.23,-s*PI*.5)
		if sofa==Transform3D.IDENTITY:
			continue
		_station("coffee_table",s*(x-1.24),-.23,-s*PI*.5)
		var opposite := "armchair" if quiet else "tv_stand"
		# A joining door can interrupt the facing wall. Stay opposite
		# the seats, even if it means omitting the television.
		for z in [-.23,.82,-1.29,1.97]:
			if _station(opposite,-s*x,z,s*PI*.5)!=Transform3D.IDENTITY:
				break
		break
	_seat("bookshelf",0,not flip)
	_seat("armchair",1,flip)
	if _width>8:
		_station("sofa",0,-_length*.5+.81,0)
		_seat("water_cooler",2,flip)

func _tables(flip: bool) -> void:
	var side := -1 if flip else 1
	# Both table meshes include their own chairs. Align the two cafeteria
	# banks to the six pendants, keeping an unbroken lane between them.
	if _title=="Serving":
		_station("meal_counter",-_width*.5+1.35,-.86,PI*.5)
		_station("tray_counter",-_width*.5+1.35,1.42,PI*.5)
		_seat("water_cooler",0,flip)
		_seat("fridge",2,flip)
		_seat("trash_can",2,flip)
		return
	var meeting := _role=="conference"
	var kind := "conference_table" if meeting else "dining_table"
	var n := placed
	for s in [side,-side]:
		if _block.code=="F03":
			for j in [-1,0,1]:
				_station(kind,s*_width*.274,j*_length*.247,PI*.5)
		elif meeting:
			var x := maxf(2.72,minf(_width*.26,3.86))
			_station(kind,s*x,minf(-.18,_length*.5-4.29),PI*.5)
			if placed>n and _width<12:
				break
		else:
			_station(kind,s*maxf(_width*.255,2.12),-.27,PI*.5)
	if meeting and placed==n:
		_station(kind,0,-2.38,0)
	if placed==n:
		_seat(kind,0,flip)
	if meeting:
		_seat("television",0,not flip)
		_seat("bookshelf",1,flip)
	else:
		if _block.code in ["F03","B2-10"]:
			_seat("vending",1,flip)
		_seat("trash_can",2,flip)
	_seat("water_cooler",0,flip)

func _care(flip: bool) -> void:
	var side := -1 if flip else 1
	var surgery := _role=="theatre"
	var bed := "surgical_table" if surgery else "hospital_bed"
	var count := placed
	if _width>=7.3:
		for s in [side,-side]:
			var x: float = s*(_width*.5-(2.29 if surgery else 1.54))
			var z := -_length*.5+2.49
			while z<_length*.5-2.13:
				if _station(bed,x,z,-s*PI*.5)!=Transform3D.IDENTITY:
					_station("iv_stand",x+s*.41,z+.96,0)
					if _role!="ward":
						_station("patient_monitor",x+s*.42,z-.99,-s*PI*.5)
						break
				z += 3.04
			if surgery and placed>count:
				break
	if placed==count:
		if _role=="ward":
			# A narrow ward has space for a pair along the walls with a
			# cross aisle behind the headboards to reach the medical case.
			for s in [-1,1]:
				_station(bed,s*(_width*.5-1.03),-.69,0)
			_seat("patient_monitor",0,flip)
		else:
			_seat(bed,0,flip)
			_seat("patient_monitor",1,flip)
	_seat("medical_cart",2,flip)
	_seat("oxygen_rack",0,flip)
	_seat("wheelchair" if _role=="ward" else "med_cabinet",1,flip)
	if surgery:
		_seat("xray_unit",2,flip)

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
	if _role in ["office","records","executive","control","watch","hardware","links","reception","custody"]:
		if _width>=7:
			for s in [side,-side]:
				if s!=side and (_width<10.2 or _role in ["executive","custody"]):
					continue
				var row := -1.08 if _length>8 else -.48
				while row<last and _needs_station():
					var desk := _station("desk",x*s,row,PI*.5*s)
					if desk!=Transform3D.IDENTITY:
						_on_top(desk,"computer_workstation")
					if _role!="office":
						break
					row += 2.38
	elif _role in ["lab","cold","dispensary","isolation","decon"]:
		if _width>=7.4:
			for s in [side,-side]:
				var place_x: float = x*s
				var kind := "lab_bench"
				var interval := 2.73
				if _role=="cold" or _role=="dispensary":
					kind = "pharma_fridge" if s==side else "lab_bench"
					interval = .874 if s==side else 2.73
				elif _role=="isolation":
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
	elif _role in ["refuge","transit","staff","triage"]:
		if _title=="Ticketing":
			_station("desk",0,-1.86,0)
		if _width>=7.3:
			_station("bench",x*side,-.38,-side*PI*.5)
			_station("bench",-x*side,-.38,side*PI*.5)
	if placed>count:
		clusters += 1

func _locate(kind: String, bounds: AABB, center: Vector3, yaw: float) -> Transform3D:
	var basis := Basis(Vector3.UP,yaw)
	var foot := bounds.get_center()
	foot.y = bounds.position.y
	var local := Transform3D(basis,center-basis*foot)
	var box := local*bounds
	var span := Rect2(box.position.x,box.position.z,box.size.x,box.size.z)
	var wall_mount := kind in ["shower_bay","wc_screen","wash_sink"]
	if not Rect2(-_width*.5,-_length*.5,_width,_length).grow(-.14 if wall_mount else -.28).encloses(span):
		return Transform3D.IDENTITY
	var aisle := Rect2(-1.14,-.98,2.28,_length*.5+1.1)
	if wall_mount:
		# Narrow bathrooms use an offset lane beside their stalls. Keep the
		# room centre, all actual door swings and stair margins protected.
		aisle = Rect2(-.35,-.35,.70,_length*.5+.35)
	if span.intersects(aisle) or span.intersects(Rect2(-2,_length*.5-2.2,4,2.2)):
		return Transform3D.IDENTITY
	for rect: Rect2 in _used:
		if rect.intersects(span):
			return Transform3D.IDENTITY
	var xf := _room_xf*local
	var b := xf*bounds
	var footprint := Rect2(b.position.x,b.position.z,b.size.x,b.size.z)
	for rect: Rect2 in _fixed:
		if rect.intersects(footprint):
			return Transform3D.IDENTITY
	if kind in ["wardrobe","bookshelf","dresser","shelf_metal","fridge","pantry_cabinet","vending","duplex_filter","heat_station"]:
		for window: Rect2 in _windows:
			if window.intersects(footprint):
				return Transform3D.IDENTITY
	if not _approaches.is_empty() and not _preserves_access(span):
		return Transform3D.IDENTITY
	_used.append(span.grow(.14))
	# Give each multi-bench lab one open dispatch surface. Its
	# footprint fits inside the same reserved aisle and equipment bay.
	if kind=="lab_bench" and _counts.get(kind,0)==1 and not _counts.has("transfer_bench"):
		kind = "transfer_bench"
		xf.origin.y = _floor.y
	_place(kind,xf)
	return xf

func _place(kind: String, xf: Transform3D) -> void:
	placed += 1
	var index: int = _counts.get(kind,0)
	_counts[kind] = index+1
	if kind in Seating.KINDS:
		seating.reserve(_block.code,_title,_role,_room_seed,kind,index,xf,_floor.y)
	elif kind in Furniture.REPLACEMENTS:
		var model := Furniture.model(kind,_role,_title,_room_seed,index)
		if _block.level=="":
			var bay := Furniture.stripped(kind,xf)
			if bay>=0:
				model += "_"+str(bay)
		_models.get_or_add(model,[]).append(xf)
	_geometry.get_or_add(kind,[]).append(xf)
	var e := Fixtures.entry(kind)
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
	base.y = aabb.position.y+.018
	base.z = aabb.end.z+.049
	var stand := xf*(base+Vector3.BACK*.68)
	xf.origin = xf*base
	var size := Vector3(minf(aabb.size.x,.94),minf(aabb.size.y,1.48),.14)
	var node := zone.search_at(_block,xf,size,str(slot[2])+" / "+str(slot[0]).replace("_"," "),slot[3])
	node.set_meta("stand",stand)
	node.set_meta("fixture",slot[0])
	node.set_meta("room",slot[2])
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
	# Keep the canonical props available to searches, story anchors and tests.
	var visible := groups.duplicate()
	for key in Furniture.REPLACEMENTS:
		visible.erase(key)
	if seating.rooms.has(b.code):
		for kind in Seating.KINDS:
			visible.erase(kind)
		var seats := seating.batches(b.code)
		for mesh: Mesh in seats:
			_display(root,"Parlor",mesh,seats[mesh])
	visible.merge(displays[b.code])
	for kind in visible:
		var mesh: Mesh
		if b.code=="C02" and kind=="transfer_bench":
			mesh = Furniture.entry("transfer_open").mesh
		else:
			mesh = Furniture.entry(kind).mesh if displays[b.code].has(kind) else Fixtures.entry(kind).mesh
		_display(root,kind,mesh,visible[kind])

func _display(root: Node3D, kind: String, mesh: Mesh, xforms: Array) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = xforms.size()
	for i in xforms.size():
		batch.set_instance_transform(i,xforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.name = kind
	if kind in Fixtures.KINDS:
		node.visibility_range_end = 36.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
