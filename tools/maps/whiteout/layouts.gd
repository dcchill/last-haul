extends RefCounted
## Fixed player-height comparisons, in room coordinates with +Z at the door.
## Site, deck, room, camera X/Z, point of interest X/Y/Z.
const SHOTS := {
	"twins":["F01",0,"Twin 01",0,2.84,0,.86,-1.18],
	"bunks":["F01",0,"Twin 03",0,2.74,0,.81,-1.5],
	"bedside":["F01",0,"Twin 03",0,-2.31,0,.75,-3.03],
	"wc":["F01",2,"WC",0,2.74,0,1.03,-1.45],
	"stall":["F01",2,"WC",.43,-1.02,-.8,.59,-1.1],
	"showers":["F01",0,"Showers",0,2.6,0,1.12,-1.88],
	"mixer":["F01",0,"Showers",-.29,-1.09,-1.56,1.42,-1.14],
	"washup":["F03",0,"Wash up",.13,3.31,0,.96,-2.25],
	"basin":["F03",0,"Wash up",-.48,-1.74,-1.24,.98,-2.36],
	"boards":["F03",0,"Wash up",.4,.17,1.73,1.41,0],
	"serving":["F03",0,"Serving",0,4.5,0,1.03,-1.92],
	"trays":["F03",0,"Serving",-.41,-.16,-1.48,1.11,-.99],
	"linen":["F06",0,"Clean issue",0,2.4,0,.98,-1.39],
	"folds":["F06",0,"Clean issue",-.7,-1.3,-1.8,.86,-1.51],
	"mess":["F03",0,"Dining west",.2,5.45,-1.37,1.01,-1.67],
	"intake":["F04",0,"Intake",0,3.18,0,.96,-2.25],
	"ward":["F04",1,"Ward 1",0,3.51,0,.93,-1.71],
	"gym":["F05",0,"Gym",0,2.8,2.1,.97,-1.95],
	"weights":["F05",0,"Gym",2.71,-1.94,3.22,.74,-2.91],
	"lounge":["F02",1,"Living 3",0,2.94,0,.85,-.96],
	"briefing":["B01",1,"Briefing",0,3.44,0,.94,-2.44],
	"legal":["A01",0,"Legal intake",0,3.35,0,.98,-1.55],
	"review":["C01",2,"Review",0,2.91,0,.93,-1.42],
	"recovery":["B1-04",0,"Heat recovery",0,3.82,-1.53,.95,-2.02],
	"mail":["F01",0,"Mail",0,2.74,-.94,1.31,-.55],
	"letters":["F01",0,"Mail",-.39,.17,-1.89,1.55,0],
}

const INTERIORS := {
	"personnel":["A01",0,"Personnel office",0,3.2,0,1.02,-1.68],
	"desk":["A01",0,"Personnel office",1.22,1.26,2.53,1.04,1.3],
	"files":["A01",0,"Personnel office",1.75,-2.12,2.72,1.0,-3.52],
	"payroll":["A01",0,"Payroll",0,3.16,0,.99,-1.03],
	"records":SHOTS.legal,
	"briefing":SHOTS.briefing,
	"lockers":["A01",0,"Lockers",0,3.28,.76,1.14,-2.72],
	"latch":["A01",0,"Lockers",1.49,-2.43,1.84,1.28,-3.71],
	"twin01":SHOTS.twins,
	"twin02":["F01",0,"Twin 02",0,2.74,0,.81,-1.5],
	"twin03":SHOTS.bunks,
	"twin04":["F01",0,"Twin 04",0,2.74,0,.81,-1.5],
	"sleep":["F01",0,"Twin 02",0,-1.61,-.89,.68,-2.41],
	"lamp":SHOTS.bedside,
	"lounge":SHOTS.lounge,
	"counter":SHOTS.serving,
	"meals":SHOTS.mess,
	"lab":["C02",1,"Research lab",0,3.16,2.75,1.14,-.91],
	"ward":SHOTS.ward,
	"rations":["B1-05",0,"Rations",0,3.8,-1.42,1.05,-2.12],
	"ice":["B1-05",0,"Ice making",0,3.8,-1.42,1.05,-2.12],
	"shelf":["B1-05",0,"Rations",-1.64,-.78,-3.08,1.13,-1.37],
	"writing":["A01",0,"Personnel office",-3.5,2.04,-2.52,1.04,1.3],
	"survey":["A01",0,"Legal intake",.17,-2.94,0,1.94,-4.11],
	"archive":["A01",0,"Personnel office",.2,-2.57,.32,1.06,-3.7],
	"docket":["C02",1,"Research lab",2.49,.36,3.56,1.03,.55],
	"cups":["F03",0,"Serving",-.41,2.26,-1.48,1.06,1.42],
	"flask":["F01",0,"Twin 04",0,-2.26,0,.74,-3.03],
}

static func room_frame(b: Node3D, deck: Dictionary, r: Array) -> Transform3D:
	var yaw: float = PI*.5*r[6] if r[5]==1 else (PI if r[6]<0 else 0.0)
	var center := Vector3((r[1]+r[3])*.5,deck.y,(r[2]+r[4])*.5)
	return b.global_transform*Transform3D(Basis(Vector3.UP,yaw),center)

static func views(zone: Node3D, shots := SHOTS) -> Dictionary:
	var result := {}
	for key in shots:
		var shot: Array = shots[key]
		var b: Node3D = zone.survey.catalogue[shot[0]]
		var deck: Dictionary = b.decks[shot[1]]
		for r in deck.rooms:
			if r[0]!=shot[2]:
				continue
			var xf := room_frame(b,deck,r)
			var eye := xf*Vector3(shot[3],1.62,shot[4])
			var at := xf*Vector3(shot[5],shot[6],shot[7])
			result[key] = [eye.x,eye.y,eye.z,at.x,at.y,at.z]
	return result

# The two checkpoint wings are only 3.35 m deep. Follow the aisle from
# the door in both directions to see the desks and storage at its ends.
static func checkpoint_views(zone: Node3D) -> Dictionary:
	return views(zone,{
		"E04_reader":["E04",0,"Identity",1.42,.71,1.98,1.01,-1.04],
		"E04_files":["E04",0,"Identity",-1.27,.61,-2.64,.89,-.72],
		"E04_bench":["E04",0,"Seals",-1.42,.72,-1.94,1.08,-1.08],
		"E04_drawers":["E04",0,"Seals",1.36,.56,2.34,.82,-.86],
		"E05_ledger":["E05",0,"Dispatch",-1.42,.76,-2.05,.98,-1.06],
		"E05_radio":["E05",0,"Dispatch",1.26,.68,1.65,1.16,-1.06],
		"E05_kit_left":["E05",0,"Ridge kit",-1.27,.68,-2.07,.98,-.89],
		"E05_kit_right":["E05",0,"Ridge kit",1.27,.68,2.07,.98,-.89],
	})

const Program := preload("res://scripts/world/whiteout/program.gd")
const Furniture := preload("res://scripts/world/whiteout/furniture.gd")
const DESKTOPS := ["computer_workstation"] + Furniture.JOBS
var failures := 0
var space: PhysicsDirectSpaceState3D
var body := PhysicsShapeQueryParameters3D.new()
var nav: RID
var stands := {}

func _expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures<=32:
			push_error("LAYOUT "+label)

func audit(zone: Node3D, live: bool) -> int:
	space = zone.get_world_3d().direct_space_state
	if live:
		nav = zone.get_world_3d().navigation_map
	var capsule := CapsuleShape3D.new()
	capsule.radius = .32
	capsule.height = Player.STAND_H
	body.shape = capsule
	body.collision_mask = 1
	var cameras := views(zone)
	_expect(cameras.size()==SHOTS.size(),"Missing room view")
	var details := views(zone,INTERIORS)
	_expect(details.size()==INTERIORS.size(),"Missing interior view")
	cameras.merge(details)
	var checkpoints := checkpoint_views(zone)
	_expect(checkpoints.size()==8,"Missing checkpoint view")
	body.collision_mask = 1|64
	for key in checkpoints:
		var p: Array = checkpoints[key]
		_expect(_can_stand(Vector3(p[0],p[1]-1.62,p[2])),"Blocked camera "+key)
	body.collision_mask = 1
	for key in cameras:
		var p: Array = cameras[key]
		_expect(_can_stand(Vector3(p[0],p[1]-1.62,p[2])),"Blocked camera "+key)
	var rooms := 0
	var searches := 0
	var computers := 0
	var jobs := 0
	for b in zone.survey.catalogue.values():
		var items: Dictionary = zone.fitout.interiors[b.code]
		computers += items.get("computer_workstation",[]).size()
		for kind in Furniture.JOBS:
			jobs += items.get(kind,[]).size()
		var displayed := 0
		for group in zone.fitout.displays[b.code].values():
			displayed += group.size()
		for kind in Furniture.REPLACEMENTS:
			displayed -= items.get(kind,[]).size()
		_expect(displayed==0,b.code+" missing display furniture")
		for deck in b.decks:
			for r in deck.rooms:
				rooms += 1
				var rect := Rect2(r[1],r[2],r[3]-r[1],r[4]-r[2])
				var contents := []
				for kind in items:
					var y: float = deck.y+(.766 if kind in DESKTOPS else .0)
					for xf: Transform3D in items[kind]:
						if absf(xf.origin.y-y)<.15 and rect.has_point(Vector2(xf.origin.x,xf.origin.z)):
							contents.append(kind)
				_contents(b.code,r[0],contents)
				for child in b.get_children():
					if not child is LootContainer or absf(child.position.y-deck.y)>.1:
						continue
					if not rect.has_point(Vector2(child.position.x,child.position.z)):
						continue
					searches += 1
					var origin: Vector3 = b.to_global(Vector3(rect.get_center().x,deck.y,rect.get_center().y))
					_expect(_reachable(child,origin),b.code+" cannot reach "+child.label)
	_expect(rooms==857 and searches==zone.fitout.containers,"Incomplete room or container scan")
	print("DESKS ",computers," computer stations, ",jobs," other task sets")
	print("LAYOUT ",rooms," rooms, ",searches," search targets, navigation ",live,", failures ",failures)
	return failures

func _contents(code: String, title: String, items: Array) -> void:
	var label := code+" "+title+" "+str(items)
	if code=="F06":
		match title:
			"Laundry": _expect(items.count("laundry_pair")==3,label)
			"Soiled intake": _expect("wash_sink" in items,label)
			"Sorting","Clean issue": _expect("folding_station" in items,label)
	if code=="F07":
		_expect("convector" in items,label)
	if code=="B04" and title=="Cable drums":
		_expect("reel_cradle" in items,label)
	if code=="C04" and title=="Showers":
		_expect(items.count("rinse_station")==1 and items.count("shower_bay")==2,label)
	if code=="C04" and title in ["Dirty change","Clean change"]:
		_expect("bathroom_sink" in items,label)
	for kind in DESKTOPS:
		_expect(items.count(kind)<=1,label+" duplicate "+kind)
	_expect(items.count("transfer_bench")<=1,label+" duplicate transfer bench")
	if code=="B1-05" and title=="Ice making":
		_expect("water_filtration" in items and "compressor_unit" in items,label)
	if code=="C02" and title=="Research lab":
		_expect("transfer_bench" in items and "lab_bench" in items,label)
	match Program.purpose(code,title):
		"twin":
			_expect(items.count("bed_single")==2 and "nightstand" in items,label)
		"bedroom","suite":
			_expect(("bed_single" in items or "bed_double" in items) and "nightstand" in items,label)
		"wash":
			if title=="Wash up":
				_expect("wash_sink" in items and "toilet" not in items,label)
			elif title.begins_with("Shower"):
				_expect("shower_bay" in items and "toilet" not in items,label)
			else:
				_expect("toilet" in items and items.count("toilet")==items.count("wc_screen"),label)
				if title.begins_with("Bath"):
					_expect("shower_bay" in items,label)
		"conference":
			_expect(items.count("conference_table")>=(2 if title=="Boardroom" else 1),label)
		"lounge":
			_expect("sofa" in items or "sofa_red" in items,label)
		"canteen":
			if title=="Serving":
				_expect("meal_counter" in items and "tray_counter" in items,label)
			else:
				_expect(items.count("dining_table")>=(6 if code=="F03" else 1),label)
		"ward":
			_expect(items.count("hospital_bed")>=2,label)
		"clinic":
			_expect("hospital_bed" in items,label)
		"theatre":
			_expect("surgical_table" in items,label)
		"laundry":
			_expect("linen_cart" in items,label)
	if title=="Gym":
		_expect("weight_rack" in items and "gym_bench" in items,label)

func _can_stand(point: Vector3) -> bool:
	body.transform = Transform3D(Basis.IDENTITY,point+Vector3.UP*(Player.STAND_H*.5+.015))
	return space.intersect_shape(body,1).is_empty()

# Use the same first-hit mask and reach as Player. In a raid also require
# a route from the room centre to the standing point used for the ray.
func _reachable(target: LootContainer, origin: Vector3) -> bool:
	var shape := target.get_child(0).get_child(0) as CollisionShape3D
	var size := (shape.shape as BoxShape3D).size
	var angles := [0,35,-35,65,-65,90,-90]
	if not target.has_meta("fixture"):
		# A free-standing case has a trigger around the entire portable
		# object. A fixed drawer has its handle only on the working face.
		angles.append_array([115,-115,145,-145,180])
	for angle in angles:
		for distance in [.68,1.1,1.46]:
			var offset := Vector3.BACK.rotated(Vector3.UP,deg_to_rad(angle))
			var point := target.to_global(offset*(size.z*.5+distance))
			if nav.is_valid():
				var path := NavigationServer3D.map_get_path(nav,origin,point,true)
				if path.is_empty() or path[0].distance_to(origin)>1.0 or path[-1].distance_to(point)>.48:
					continue
				point = path[-1]
			var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*.28,point-Vector3.UP*.35,1))
			if floor_hit.is_empty() or absf(floor_hit.position.y-origin.y)>.16:
				continue
			point.y = floor_hit.position.y
			if not _can_stand(point):
				continue
			var eye := point+Vector3.UP*1.62
			var ray := PhysicsRayQueryParameters3D.create(eye,eye+eye.direction_to(shape.global_position)*Player.INTERACT_RANGE,1|16|64)
			ray.collide_with_areas = true
			var hit := space.intersect_ray(ray)
			if not hit.is_empty() and hit.collider.has_meta("interactable") and hit.collider.get_meta("interactable")==target:
				stands[target] = [point,shape.global_position]
				return true
	return false

## Isolated, headless raid only. Use the exact verified standing point and
## player first-hit ray and invoke the target's hold callbacks at 60 Hz
## without waiting for physics. Haul separately walks and holds in real time.
func search_all(raid: Raid) -> int:
	if audit(raid.zone,true):
		return failures
	var player := raid.player
	player.view.third_person = false
	# Credential caches and the shift bag belong to individual prop nodes,
	# outside the room register. Start on their navigation polygon.
	for target: LootContainer in raid.zone.containers:
		if stands.has(target):
			continue
		var origin := NavigationServer3D.map_get_closest_point(nav,target.to_global(Vector3.BACK*1.21))
		origin.y = target.global_position.y
		var block: Node3D = target.get_parent().get_parent()
		var local := block.to_local(target.global_position)
		for r in block.decks[0].rooms:
			var bounds := Rect2(r[1],r[2],r[3]-r[1],r[4]-r[2])
			if bounds.has_point(Vector2(local.x,local.z)):
				origin = block.to_global(Vector3(bounds.get_center().x,local.y,bounds.get_center().y))
				break
		_expect(_reachable(target,origin),"cannot reach "+target.label)
	var opened := 0
	var empties := 0
	var stock := 0
	var locked := 0
	for target: LootContainer in stands:
		var where: Array = stands[target]
		player.global_position = where[0]
		player.camera.global_position = where[0]+Vector3.UP*1.62
		player.camera.look_at(where[1])
		player._update_interaction(0,false)
		var label := str(target.get_parent().name)+" "+target.label
		_expect(player.focus==target and player.focus_prompt.contains(target.label),label+" no focus")
		if player.focus!=target:
			continue
		var held := target.get_interact_time(player)
		var contents := target.grid.stacks()
		empties += int(contents.is_empty())
		stock += contents.size()
		locked += int(target.locked)
		player.focus.on_hold_start(player)
		for tick in ceili(held*60):
			player.focus.on_hold_tick(player,1./60.)
		player.focus.interact(player)
		player._update_interaction(0,false)
		_expect(target.searched and not target.locked and target.get_interact_time(player)==0,label+" did not open")
		_expect(player.focus==target and player.focus_prompt.begins_with("Open "),label+" no open prompt")
		target.interact(player)
		_expect(target.grid.stacks()==contents,label+" changed stock on re-open")
		opened += int(target.searched)
		if not target.has_meta("fixture") or str(target.get_parent().name) in ["B04","C04","D04","E02","F02","F06","F07","G02"]:
			print("SEARCH ",label," ",target.table_id," hold ",held," stacks ",contents.size()," ",player.focus_prompt)
	_expect(opened==raid.zone.containers.size(),"Missed search target")
	print("SEARCH total ",opened," locked ",locked," initially empty ",empties," stacks ",stock," failures ",failures)
	return failures
