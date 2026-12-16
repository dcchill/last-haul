extends RefCounted
## Player track is independent of the current opponent and acoustic leads.
var security: Array[String] = []
var track := ScavKnowledge.new()
var visible := false
var sight := Vector3.INF
var contact := Vector3.INF
var detected := false
var suspicious := false
var aim_time := 0.0
var aim_required := 1.0
var aim_radius := .32
var perimeter := 100.0
var queries := 0
var scans := 0
var _scan := .0
var _other := .15
var _orders := .0
var _report_time := -INF
var _cursor := 0
var _other_actor: Node3D
var _other_eye := Vector3.INF
var _last_loss := 0.0
var thermal_contrast := .0
var _signature: ThermalSignature
var _last_weapon: ItemStack
var _tracked: Player

func confidence() -> float:
	return (1.0 if track.source==ScavKnowledge.Source.SEEN else .66) / (1.0+track.age/24.0) if track.has_contact else 0.0

func clear(unit: Scavenger, point: Vector3) -> bool:
	queries += 1
	return unit.line_of_sight(unit.eye_pos(),point)

func spot(unit: Scavenger, actor: Node3D) -> Vector3:
	if not unit.raid_ref.is_valid_combatant(actor):
		return Vector3.INF
	var eye := unit.raid_ref.actor_eye_pos(actor)
	if clear(unit,eye):
		return eye
	var chest := eye.lerp(actor.global_position,.33)
	return chest if clear(unit,chest) else Vector3.INF

func _intent(unit: Scavenger, p: Player, dt: float) -> bool:
	var w := p.weapons
	if not visible or p.ui_open or p.dead or p.sprinting or p.traversing() or p.condition.using_item():
		aim_time = 0
		return false
	var glasses := not p.remote and p.binoculars_active()
	var armed := w.stack != null and w.is_aiming() and w.state=="idle" and not w.low_ready and (p.remote or Input.is_action_pressed("aim"))
	if not glasses and not armed:
		aim_time = 0
		return false
	var origin := p.eye_pos()
	var forward := -p.camera.global_basis.z if glasses else w._aim_direction()
	# Intersect the actual sight line with the silhouette, not an angular
	# cone that grows wider than the entire station across the valley.
	var direct := false
	for point in [unit.eye_pos(),unit.global_position+Vector3.UP*1.17,unit.global_position+Vector3.UP*.73]:
		var toward: Vector3 = point-origin
		if toward.dot(forward)>0 and toward.cross(forward).length() < (1.1 if glasses else aim_radius):
			queries += 1
			if unit.line_of_sight(origin,point):
				direct = true
				break
	if glasses and direct:
		suspicious = true
	if _last_weapon != w.stack:
		aim_time = 0
		_last_weapon = w.stack
	aim_time = aim_time+dt if direct and armed and not glasses else 0.0
	return aim_time+.00001 >= aim_required

func _scan_opponents(unit: Scavenger) -> void:
	var raid := unit.raid_ref
	var closest := 110.0*110.0
	var candidate: Node3D
	# Rotate the starting point so a nearer occluded actor cannot mask a
	# visible one. Only the candidate consumes rays.
	var total := raid.scavengers.size()+raid.infected.size()
	for j in mini(24,total):
		_cursor = (_cursor+1)%total
		var actor: Node3D = raid.scavengers[_cursor] if _cursor<raid.scavengers.size() else raid.infected[_cursor-raid.scavengers.size()]
		if not raid.is_valid_combatant(actor) or not raid.are_hostile(unit,actor):
			continue
		var d := unit.global_position.distance_squared_to(actor.global_position)
		if d<closest and (d<144 or -unit.global_basis.z.dot(unit.global_position.direction_to(actor.global_position))>.15):
			candidate = actor
			closest = d
	if raid.is_valid_combatant(_other_actor) and unit.global_position.distance_to(_other_actor.global_position)<115:
		var current := spot(unit,_other_actor)
		if current!=Vector3.INF and current.distance_squared_to(unit.eye_pos()) <= closest*1.5:
			_other_eye = current
			return
	_other_eye = spot(unit,candidate)
	_other_actor = candidate if _other_eye!=Vector3.INF else null

func tick(unit, dt: float) -> void:
	var raid: Raid = unit.raid_ref
	var p := _tracked if is_instance_valid(_tracked) else raid.player
	track.tick(dt)
	_scan -= dt
	_other -= dt
	_orders -= dt
	if _scan<=0 or (visible and not raid.is_valid_combatant(p)):
		scans += 1
		# Distance schedules candidate tests only. Neither direction nor
		# range enters the decision state until a world ray succeeds.
		var far: bool = raid.field_distance(unit.global_position)>125
		_scan = (.24 if far else .083) * (1.0+.85*(1.0-unit.frame.sensors))
		if unit.frame.sensors<.35 and far:
			_scan *= 1.6
		var had := visible
		sight = Vector3.INF
		var best := INF
		for actor: Player in raid.squad():
			var seen := spot(unit,actor)
			if seen==Vector3.INF:
				continue
			# Prefer a current visible threat over slight changes of distance.
			var score: float = unit.global_position.distance_to(seen)
			if actor==_tracked:
				score *= 0.82
			if actor.weapons and actor.weapons.is_aiming():
				score *= 0.75
			if score<best:
				best = score
				p = actor
				sight = seen
		if p!=_tracked:
			_tracked = p
			_signature = null
			aim_time = 0
		visible = sight!=Vector3.INF
		if visible:
			# Use the same atmosphere and signature as the scope, without
			# allocating a viewport or enabling thermal proxy rendering.
			if not _signature:
				for child in p.get_children():
					if child is ThermalSignature:
						_signature = child
						break
			if _signature and raid.thermal:
				var climate := raid.thermal.state
				var air := climate.ambient_c
				var heat := _signature.surface_c(air,ThermalSignature.now())
				var t := ThermalOptic.apparent_c(heat,air,unit.eye_pos().distance_to(sight),0,climate.snow)
				thermal_contrast = absf(t-air)*unit.frame.sensors
				if thermal_contrast<2:
					_scan *= 1.13
			var first := not detected
			detected = true
			track.seen(p,p.global_position)
			if unit.global_position.distance_to(track.position)<=perimeter and not unit.hostile:
				unit.aggress("breach" if first else "perimeter")
			elif first and not unit.hostile:
				unit.transmit("watch")
			_last_loss = 0.0
		elif had:
			_last_loss = 1.5
	if not visible and _last_loss>0:
		_last_loss -= dt
		if _last_loss<=0 and unit.hostile:
			unit.transmit("lost")
	if not unit.hostile:
		var prior := suspicious
		if _intent(unit,p,dt):
			unit.aggress("challenge")
		elif suspicious and not prior:
			unit.transmit("glass")
	if _other<=0:
		_other = .28
		_scan_opponents(unit)
	var focus: Node3D = p if visible and unit.hostile else null
	contact = sight if focus else Vector3.INF
	if raid.is_valid_combatant(_other_actor) and (not focus or _other_eye.distance_to(unit.eye_pos())<minf(18,contact.distance_to(unit.eye_pos()))):
		focus = _other_actor
		contact = _other_eye
	if focus:
		if unit.target!=focus:
			unit._aim_t = unit._rng.randf_range(.52,1.05)
			unit._spot_t = 0
		unit.target = focus
		if focus==p:
			unit.knowledge.seen(focus,track.position)
		else:
			unit.knowledge.seen(focus,contact-Vector3.UP*1.4)
	else:
		unit.target = null
	if _orders<=0:
		_orders = 1.25
		for squad in security:
			if focus:
				raid.share_squad_target(squad,focus,unit.knowledge.position)
			elif not visible:
				var report := raid.squad_target_entry(squad)
				if report.get("actor") is Player and raid.is_valid_combatant(report.actor) and report.time>_report_time and (not track.has_contact or raid.elapsed-report.time<track.age):
					_report_time = report.time
					track.shared(report.actor,report.pos,raid.elapsed-report.time)

func observed(unit: Scavenger) -> bool:
	# Conservative at the screen edge, including the actual chase camera.
	var p := unit.raid_ref.player
	var cam := p.get_viewport().get_camera_3d()
	if not cam:
		cam = p.camera
	var origins := [cam.global_position]
	for member in unit.raid_ref.field_squad():
		origins.append(member.eye_pos())
	for from in origins:
		for offset in [Vector3.UP*1.78,Vector3.UP*.35,Vector3.UP*1.05,Vector3(.33,1,0),Vector3(-.33,1,0),Vector3(0,1,.33),Vector3(0,1,-.33)]:
			queries += 1
			if unit.line_of_sight(from,unit.global_position+offset):
				return true
	return false
