extends Scavenger
## Decisions own actions. Sensors publish evidence, locomotion owns translation
## and the rig reads the resulting pose. Hostility survives every transition.
const Gear := preload("res://scripts/ai/overseer_gear.gd")
var senses := preload("res://scripts/ai/overseer_senses.gd").new()
var route := preload("res://scripts/ai/overseer_route.gd").new()
var gear := Gear.new()
var frame := {"mobility":1.0,"left":1.0,"right":1.0,"load":1.0,"arms":1.0,"power":1.0,"sensors":1.0}
var hostile := false
var action := "watch"
var escaped := false
var meds := 2
var bleed := 0.0
var treating := 0.0
var cycle := 0.0
var tuning := {"relocate":.42,"relocate_delay":5.0,"treatment":2.8,"heal":55.0,"med_delay":18.0,"extra_loot":.42}
var _med_delay := 0.0
var _watch := 3.0
var _listen := 0.0
var _position_goal := Vector3.INF
var _relocate := 0.0
var _search_again := 0.0
var _animated := 0.0
var _clock := .0
var _firing := false
var _active_escape := false
var _debug_path: MeshInstance3D
var _debug_time := .0
var _look_point := Vector3.INF

func setup(raid: Raid, spawn: Dictionary, _weapon_id: String, seed_value: int) -> void:
	kind = "overseer"
	max_hp *= 3
	body_scale = 1.86 / HEIGHT
	corpse_label = "The Overseer"
	set_meta("faction","mercenary")
	set_meta("command","Eidolon Security")
	super.setup(raid,spawn,"rifle_parallax",seed_value)
	# Only squads actually on this shift can receive or originate reports.
	for member in raid.scavengers:
		if member.squad_id!="" and not raid.are_hostile(self,member) and member.squad_id not in senses.security:
			senses.security.append(member.squad_id)
	# Native squads on shift, with or without bodies right now.
	if raid.scav_director:
		for key in raid.scav_director.squad_keys(get_meta("faction")):
			if key not in senses.security:
				senses.security.append(key)
	_look = kind
	base_hit_chance = .38
	hit_chance_ceil = .53
	rotation.y = -1.35
	_select_patrol()

func _ready() -> void:
	super._ready()
	# The helmet is part of the supplied skin. Its physical item is separate.
	helmet_stack = ItemStack.create("helmet_overseer")
	_hitboxes[0].armor = 24
	_hitboxes[0].armor_pass = .65
	for sign_x in [-1,1]:
		var side := "l" if sign_x<0 else "r"
		for leg in [false,true]:
			var capsule := CapsuleShape3D.new()
			capsule.radius = .103 if leg else .087
			capsule.height = .87 if leg else .58
			_add_hitbox(("leg_" if leg else "arm_")+side,.74,capsule,Vector3(sign_x*(.118 if leg else .257),.46 if leg else 1.23,0))
	gear.attach(self)
	raid_ref.receiver()

func _apply_crouch() -> void:
	super._apply_crouch()
	for i in range(2,_hitboxes.size()):
		var leg := _hitboxes[i].zone.begins_with("leg")
		_hitboxes[i].position.y = _hitbox_stand[i].y-_crouch_blend*(.12 if leg else .44)

func transmit(id: String) -> void:
	if state!=S.DEAD and not escaped:
		raid_ref.receiver().request(id,self)

func aggress(event: String) -> void:
	if hostile or escaped or state==S.DEAD:
		return
	hostile = true
	state = S.COMBAT
	_watch = 0
	_search_again = 0
	route.reset()
	_change("engage")
	transmit(event)

func on_stimulus(pos: Vector3, rad: float, _skind: String, source: Node, distance: float) -> void:
	if state==S.DEAD or escaped or source==self or not raid_ref.are_hostile(self,source):
		return
	if distance>rad or (distance>.4*rad and not senses.clear(self,pos+Vector3.UP*.5)):
		return
	knowledge.heard(pos,distance,_rng)
	if knowledge.source==ScavKnowledge.Source.HEARD:
		_investigate = knowledge.position
		_listen = 7

func _react_to_attacker(info: DamageInfo) -> void:
	if info.source is Player and info.source in raid_ref.squad():
		aggress("strike")
	if not info.direction.is_zero_approx():
		knowledge.shot_from(global_position,-info.direction,_rng)
		_investigate = knowledge.position
		_listen = 6
	treating = 0
	_med_delay = maxf(1.6,_med_delay)
	_relocate = 0

func apply_hit(info: DamageInfo, hb: Hitbox) -> Dictionary:
	if state==S.DEAD or escaped or not raid_ref.are_hostile(self,info.source):
		return {"killed":false}
	var amount := info.amount
	if info.kind==DamageInfo.Kind.BALLISTIC and hb.armor>info.penetration and hb.armor>0:
		info.amount *= hb.armor_pass
		info.blocked_by_armor = true
	var result := super.apply_hit(info,hb)
	info.amount = amount
	if not result.killed and amount>0:
		var local := to_local(info.point)
		var part := "load"
		match hb.zone:
			"head": part = "sensors"
			"leg_l": part = "left"
			"leg_r": part = "right"
			"arm_l","arm_r": part = "arms"
			_: part = "mobility" if local.y<.91 else ("power" if local.z>.06 else "load")
		damage_component(part,amount/72.0)
		if not info.blocked_by_armor and amount>=22:
			bleed = .72
		_threshold()
	return result

func apply_damage(info: DamageInfo) -> void:
	if escaped or state==S.DEAD:
		return
	super.apply_damage(info)
	if state!=S.DEAD:
		if info.bleed_chance>_rng.randf():
			bleed = .72
		_threshold()

func damage_component(part: String, amount: float) -> void:
	if not frame.has(part) or frame[part]<=0 or amount<=0:
		return
	frame[part] = maxf(0,frame[part]-amount)
	gear.fault(self,part)
	if frame[part]<.5:
		transmit("fault")

func sprint() -> float:
	var drive: float = frame.mobility*frame.power
	var legs: float = (frame.left+frame.right)*.5
	return move_speed*(1.0+.25*drive)*lerpf(.62,1,legs)*lerpf(.78,1,frame.load)

func _threshold() -> void:
	if hp<.15*max_hp and not _active_escape:
		_active_escape = true
		hostile = true
		_position_goal = Vector3.INF
		route.reset()
		_reload_t = 0
		_change("withdraw")
		transmit("withdraw")
	elif hp>.15*max_hp and _active_escape:
		_active_escape = false
		route.abandon(self)
		_change("search")

func _change(next: String) -> void:
	if action==next:
		return
	action = next
	if raid_ref.debug_ai and OS.is_debug_build():
		print("B03 ",snappedf(raid_ref.elapsed,.01)," ",action," hostile ",hostile," hp ",hp," at ",global_position)

func _physics_process(dt: float) -> void:
	if state==S.DEAD or escaped or not raid_ref.started or raid_ref.finished:
		return
	_clock += dt
	_recently_hit_t = maxf(0,_recently_hit_t-dt)
	_under_fire_t = maxf(0,_under_fire_t-dt)
	_spot_t += dt
	_relocate -= dt
	_search_again -= dt
	_listen -= dt
	_shot_t -= dt
	_med_delay -= dt
	cycle = maxf(0,cycle-dt)
	route.tick(dt)
	knowledge.tick(dt)
	hp -= bleed*dt
	if hp<=0:
		die(DamageInfo.new())
		return
	senses.tick(self,dt)
	_threshold()
	_firing = false
	_look_point = Vector3.INF
	velocity.x = 0
	velocity.z = 0
	_decide(dt)
	if escaped:
		return
	state = S.RELOAD if _reload_t>0 else (S.COMBAT if hostile or target else S.PATROL)
	crouched = action=="treat" or route.landing>0 or route.climbing
	_update_crouch(dt)
	route.integrate(self,dt)
	if state==S.DEAD:
		return
	rotation.y = lerp_angle(rotation.y,_facing,clampf(dt*8,0,1))
	_present(dt)

func _decide(dt: float) -> void:
	if route.climbing:
		_change("vault" if route.vault else "mantle")
		return
	if route.dropping or route.landing>0:
		_change("descend" if route.dropping else "land")
		return
	if treating>0:
		_treat(dt)
		return
	if _active_escape:
		_change("withdraw")
		route.seek_shelter(self)
		if route.hidden(self,dt):
			_escape()
			return
		if _can_treat() and (bleed>0 or hp<max_hp*.09) and _recently_hit_t<=0:
			_treat(dt)
			return
		route.move(self,route.shelter,dt,sprint())
		return
	if _reload_t>0:
		_change("reload")
		_reload_t -= dt
		if _reload_t<=0:
			_finish_reload()
		return
	if cycle<=0 and weapon_stack.rounds<=0:
		reserve_rounds = int(weapon_def.mag)
		_start_reload()
		_change("reload")
		return
	if _can_treat() and (bleed>0 or hp<max_hp*.61) and (not target or hp<max_hp*.32):
		_treat(dt)
		return
	if cycle>0 and not target:
		_change("cycle")
		return
	if _position_goal!=Vector3.INF:
		_change("relocate")
		if route.move(self,_position_goal,dt,sprint()):
			_position_goal = Vector3.INF
		return
	if target:
		_engage(dt)
		return
	if _listen>0:
		_change("investigate")
		if route.move(self,_investigate,dt,sprint()*.72):
			_listen = 0
		return
	if senses.visible:
		_change("suspicious" if senses.suspicious else "observe")
		_look_point = senses.sight
		_face(_look_point)
		_watch -= dt
		if _watch<=-9:
			_reposition(_look_point)
			_watch = _rng.randf_range(1,6)
		return
	if senses.track.has_contact and _search_again<=0 and (hostile or senses.confidence()>.6):
		_change("search")
		var last: Vector3 = senses.track.position
		_look_point = last+Vector3.UP
		if not hostile:
			_face(_look_point)
		elif route.move(self,last,dt,sprint()*.84):
			_search_again = _rng.randf_range(14,32)
			_reposition(last)
		return
	_observe(dt)

func _can_treat() -> bool:
	return meds>0 and _med_delay<=0 and cycle<=0 and _reload_t<=0

func _treat(dt: float) -> void:
	_change("treat")
	if treating<=0:
		meds -= 1
		treating = tuning.treatment
	treating -= dt
	if treating<=0:
		treating = 0
		hp = minf(max_hp,hp+tuning.heal)
		bleed = 0
		_med_delay = tuning.med_delay
		_threshold()

func _observe(dt: float) -> void:
	if _watch>0 or patrol.is_empty():
		_watch -= dt
		_change("watch")
		_facing = -1.49+.63*sin(_clock*.46)
		_look_point = eye_pos()+Vector3(-sin(_facing),-.15,-cos(_facing))*55
		return
	_change("patrol")
	if route.move(self,patrol[patrol_i],dt,sprint()*.48):
		_watch = _rng.randf_range(3,8)
		_select_patrol()

func _select_patrol() -> void:
	if patrol.size()>1:
		patrol_i = (patrol_i+_rng.randi_range(1,patrol.size()-1))%patrol.size()

func _engage(dt: float) -> void:
	_change("cycle" if cycle>0 else "engage")
	_look_point = senses.contact
	_face(_look_point)
	if cycle>0:
		return
	if _relocate<=0 and (_recently_hit_t>0 or _rng.randf()<tuning.relocate*dt):
		_reposition(_look_point)
		return
	_aim_t -= dt*lerpf(.62,1,frame.arms*frame.power)
	if _aim_t>0 or _shot_t>0 or absf(angle_difference(rotation.y,_facing))>.08:
		return
	# Refresh only at the firing boundary, including an occlusion recheck.
	var at := senses.spot(self,target)
	if at==Vector3.INF or at.distance_to(_look_point)>2.4:
		return
	hit_chance_ceil = lerpf(.24,.53,frame.arms*frame.power)
	_fire(at)
	_firing = true
	cycle = weapon_def.cycle
	_shot_t = maxf(60.0/float(weapon_def.rpm),cycle)
	_aim_t = _rng.randf_range(.48,1.0)
	Sfx.play_at(weapon_def.cycle_sfx,global_position,-9,22)
	if _rng.randf()<tuning.relocate and _relocate<=0:
		_reposition(at)

func _reposition(point: Vector3) -> void:
	_relocate = tuning.relocate_delay
	var right := global_position.direction_to(point).cross(Vector3.UP).normalized()
	if right.is_zero_approx():
		right = Vector3.RIGHT
	var candidate := global_position+right*_rng.randf_range(4,9)*(-1 if _rng.randf()<.5 else 1)
	var dest := raid_ref.routes.closest(get_world_3d().navigation_map,candidate)
	if dest.distance_to(candidate)<3 and dest.distance_to(global_position)>2:
		_position_goal = dest

func alternate(_missed: Vector3) -> void:
	_position_goal = Vector3.INF
	_listen = 0
	if _active_escape:
		route.abandon(self,true)
	else:
		_search_again = 12
		_select_patrol()
		_watch = 1.5

func _present(dt: float) -> void:
	_animated += dt
	var distance := raid_ref.field_distance(global_position)
	if _model and (_animated>=.22 or distance<55 or (distance<180 and _animated>.065) or _firing):
		gear.pose(self,_animated,_look_point)
		_animated = 0
	if OS.is_debug_build():
		_debug(dt)

func _debug(dt: float) -> void:
	_debug_label.visible = raid_ref.debug_ai
	if _debug_path:
		_debug_path.visible = raid_ref.debug_ai
	_debug_time -= dt
	if not raid_ref.debug_ai or _debug_time>0:
		return
	_debug_time = .25
	_debug_label.text = "%s  hostile=%s  HP %.1f  meds %d\nLOS=%s  confidence %.2f  rays %d\nlast %s   exit %s\n%s\nRX %s" % [action,hostile,hp,meds,senses.visible,senses.confidence(),senses.queries,senses.track.position,route.shelter,frame,raid_ref.receiver().status()]
	if not _debug_path:
		_debug_path = MeshInstance3D.new()
		_debug_path.mesh = ImmediateMesh.new()
		add_child(_debug_path)
		_debug_path.top_level = true
		_debug_path.global_transform = Transform3D.IDENTITY
	var path_mesh := _debug_path.mesh as ImmediateMesh
	path_mesh.clear_surfaces()
	if route.index<route.path.size():
		path_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		path_mesh.surface_add_vertex(global_position+Vector3.UP*.22)
		for i in range(route.index,route.path.size()):
			path_mesh.surface_add_vertex(route.path[i]+Vector3.UP*.22)
		path_mesh.surface_end()

func _escape() -> void:
	escaped = true
	_change("escaped")
	raid_ref.zone.observatory.finish("escaped")
	raid_ref.receiver().cancel(self)
	raid_ref.scavengers.erase(self)
	gear.stop()
	set_physics_process(false)
	queue_free()

func die(info: DamageInfo) -> void:
	if state==S.DEAD or escaped:
		return
	_change("dead")
	raid_ref.zone.observatory.finish("dead")
	raid_ref.receiver().cancel(self)
	gear.stop()
	if _debug_path:
		_debug_path.hide()
	reserve_rounds = 0
	helmet_stack = ItemStack.create("helmet_overseer")
	super.die(info)

func _extra_loot() -> void:
	var ids := ["eframe_mobility","overseer_orders","overseer_key"]
	if _rng.randf()<tuning.extra_loot:
		ids.append("eframe_stabilizer")
	for id in ids:
		var item := ItemStack.create(id)
		item.found_in_raid = true
		_stow(item)
