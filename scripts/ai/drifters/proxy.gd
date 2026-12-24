extends Infected
## Pooled collision, rig and interaction adapter. No perception or brain loop.
const Pop := preload("res://scripts/ai/drifters/population.gd")
var manager: Node
var slot := -1
var uid := 0
var driver: InfectedSkin
var capsule: CollisionShape3D
var wounds := 0
var missing := 0
var look := 0
var anim_time := 0.0
var speed_factor := 1.0
var gait := {}
var posture := 0.0
var action := ""
var impact_at := .4
var loot_id := ""
var settled := false
var settle_at := 0.0
var destination := Vector3.ZERO
var remaining := 0.0

func _configure() -> void:
	kind = "drifter"
	max_hp = Scavenger.NORMAL_HEALTH*.5
	walk_speed = manager.cfg.walk
	run_speed = manager.cfg.run
	radius = .31
	height = 1.76
	harvest_item = "bio_adrenal"
	harvest_chance = .5

func _ready() -> void:
	super._ready()
	Stimuli.unregister(self)
	set_process(false)
	set_physics_process(false)
	driver = rig.get_node_or_null("SkinDriver")
	if driver:
		driver.set_process(false)
	capsule = get_child(0) as CollisionShape3D
	_anim_setup()
	for box in hitboxes:
		box.set_meta("limb",{"shoulder_l":1,"shoulder_r":2,"hip_l":4,"hip_r":8}.get(String(box.get_parent().name),0))

func contact_id() -> int:
	return -uid

func bind(p: Pop, i: int) -> void:
	slot = i
	uid = p.id[i]
	state = S.IDLE
	state_t = 0
	target = null
	awareness = 0
	harvested = false
	settled = false
	loot_id = ""
	action = ""
	_echo = 0
	_last_vocal = -10
	_last_hit_joint = ""
	_door_t = 0
	_door_pause = 0
	_move_s = 0
	_speed_prev = 0
	_turn_s = 0
	_accel_lean = 0
	_look = Vector2.ZERO
	_twitch = Vector3.ZERO
	_twitch_goal = Vector3.ZERO
	_twitch_t = 2
	_buckle = 0
	_buckle_v = 0
	last_known = Vector3.INF
	_move_speed = 0
	impact_at = .4
	settle_at = 0
	_anim_stagger = 0
	_flinch = Vector3.ZERO
	_flinch_v = Vector3.ZERO
	_flinch_head = Vector3.ZERO
	_flinch_head_v = Vector3.ZERO
	_pose_s.clear()
	debug_label.hide()
	set_echo(0)
	hp = p.hp[i]
	look = p.variant[i]
	if driver:
		driver.skeleton.reset_bone_poses()
		preload("res://scripts/ai/drifters/wardrobe.gd").dress(meshes[0],p.outfit[i],look)
	if p.impacts.has(i):
		meshes[0].set_instance_shader_parameter("impact",p.impacts[i])
	home = p.pos[i]
	destination = home
	remaining = 0.0
	global_position = home
	velocity = p.vel[i]
	_facing = p.heading[i]
	_prev_facing = _facing
	_seed = float(look%999)
	_phase = float(look%628)*.01
	_bad_leg = "l" if look&1 else "r"
	_bad_off = 0 if look&1 else PI
	_bad_sx = -1 if look&1 else 1
	_limp_arm = "l" if look&2 else "r"
	speed_factor = .84 + float(look%35)*.01
	gait = GAIT_DEFAULTS.merged({"step":.64+.028*(look%12),"run_step":1.7,"lean":7+look%11,"run_lean":24,"roll":3+look%6,
		"arm":11+look%20,"limp":.32+.05*(look%13),"drag":.26+.06*(look%11),"jitter":.18,"twitch":.35,
		"arm_lag":.12+.05*(look%9),"twist":4+look%8,"sway":.023+.003*(look%6)},true)
	var stature := .936+.009*(look%15)
	rig.scale = Vector3.ONE*stature
	rig.position = Vector3.ZERO
	rig.rotation = Vector3(0,_facing,0)
	heat.temp_c = 32
	thermal_signature._dead_at = -1
	collision_layer = 4
	collision_mask = 1|2|64
	posture = 1.0 if p.injury[i]&12 or p.fallen[i]>p.now else 0.0
	wounds = -1
	missing = -1
	update_injury(p)
	anim_time = .1
	pose(p,.01,true)
	reset_physics_interpolation()

func update_injury(p: Pop) -> void:
	if wounds==p.injury[slot] and missing==p.severed[slot]:
		return
	wounds = p.injury[slot]
	missing = p.severed[slot]
	meshes[0].set_instance_shader_parameter("trauma",Vector4(wounds&1,(wounds>>1)&1,(wounds>>2)&1,(wounds>>3)&1))
	for box in hitboxes:
		box.collision_layer = 0 if int(box.get_meta("limb"))&missing else 8
	if driver:
		for joint in ["shoulder_l","shoulder_r","hip_l","hip_r"]:
			var bit: int = {"shoulder_l":1,"shoulder_r":2,"hip_l":4,"hip_r":8}[joint]
			var bone := driver.skeleton.find_bone(driver.ragdoll_bone(joint))
			if bone>=0:
				driver.skeleton.set_bone_pose_scale(bone,Vector3.ONE*(.001 if bit&missing else 1.0))

func walk(p: Pop, dt: float, physical: bool) -> void:
	var v := p.vel[slot]
	_move_speed = v.length()
	_facing = lerp_angle(_facing,p.heading[slot],minf(1,dt*8))
	rig.rotation.y = _facing
	if physical:
		remaining = 0.0
		_door_pause -= dt
		if v.length_squared()>.02:
			_handle_doors(dt)
		velocity = v if _door_pause<=0 else Vector3.ZERO
		if manager.impulses.has(slot):
			var push: Vector3 = manager.impulses[slot]
			velocity += push
			if push.length_squared()<.01:
				manager.impulses.erase(slot)
			else:
				manager.impulses[slot] = push.move_toward(Vector3.ZERO,dt*16.0)
		velocity.y = -.6 if is_on_floor() else minf(-.6,manager.vertical.get(slot,0.0)-dt*12.0)
		manager.vertical[slot] = velocity.y
		_stay_out_of_water()
		var falling := -velocity.y
		move_and_slide()
		p.pos[slot] = global_position
		if is_on_floor() and falling>raid_ref.player.dpm.cfg.injury_speed:
			var harm := DamageInfo.new()
			harm.kind = DamageInfo.Kind.ENVIRONMENT
			harm.amount = (falling-raid_ref.player.dpm.cfg.injury_speed)*raid_ref.player.dpm.cfg.injury_per_speed
			apply_melee(harm)
	else:
		if remaining>0:
			p.pos[slot] = p.pos[slot].lerp(destination,minf(1.0,dt/remaining))
			remaining -= dt
		if global_position!=p.pos[slot]:
			global_position = p.pos[slot]
		velocity = v

func pose(p: Pop, dt: float, force := false) -> void:
	anim_time += dt
	var tier := p.lod[slot]
	var interval := .083 if tier==2 else .24
	if tier==3:
		interval = .0 if state==S.ATTACK or p.pos[slot].distance_squared_to(raid_ref.player.global_position)<25 else (.066 if manager.overloaded else .033)
	if manager.packed and tier==Pop.Detail.FULL:
		# Damage/contact timers still advance every physics tick.
		interval = .033 if state==S.ATTACK or p.stun[slot]>p.now else .066
	if not force and anim_time<interval:
		return
	var delta := anim_time
	anim_time = fmod(delta,interval) if interval>0 else 0.0
	if force:
		anim_time = interval*float(look%100)*.01
	var low: bool = (wounds&12)!=0 or p.fallen[slot]>p.now or (state==S.REST and look%4==3)
	posture = move_toward(posture,1.0 if low else 0.0,delta*2.7)
	if capsule:
		var size := lerpf(height,.65,posture)
		if not is_equal_approx(capsule.shape.height,size):
			capsule.shape.height = size
			capsule.position.y = size*.5
	# Reuse whole evaluated walk poses only beyond interaction distance.
	# Move the proxy joints and the skinned bones as one snapshot.
	var cache_key := -1
	if p.swarm and driver and tier==Pop.Detail.STANDARD and not force and not wounds and not posture and state in [S.PATROL,S.INVESTIGATE] and _move_speed>.65 and _move_speed<1.55 and p.combat[slot]<=p.now and not p.impacts.has(slot) and absf(angle_difference(_prev_facing,_facing))<.35 and p.pos[slot].distance_squared_to(raid_ref.player.global_position)>900 and not Coop.active():
		var step_length := _leg_len*float(gait.step)
		var predicted := fmod(_phase+_move_speed*PI*delta*speed_factor/step_length,TAU)
		var style := (look&3)*3+mini(2,int((look%12)/4.0))
		cache_key = style*24+roundi(predicted*24/TAU)%24
		if manager.gait_cache.has(cache_key):
			_apply_walk(manager.gait_cache[cache_key])
			_phase = predicted
			_prev_facing = _facing
			_move_s = _move_speed
			_speed_prev = _move_speed
			manager.pose_hits += 1
			return
	_animate(delta*speed_factor)
	rig.rotation.x = posture*1.49
	# Center the prone torso over its capsule instead of rotating about
	# the feet and leaving the head beyond the actual contact window.
	rig.position = (Vector3.UP*.15-Vector3(sin(_facing),0,cos(_facing))*.83)*posture
	if driver:
		driver.update_pose()
		if cache_key>=0 and absf(_move_s-_move_speed)<.12:
			var bucket := cache_key-cache_key%24+roundi(_phase*24/TAU)%24
			if not manager.gait_cache.has(bucket):
				manager.gait_cache[bucket] = _capture_walk()

func _capture_walk() -> Array:
	var rotations := PackedVector3Array()
	for joint in driver._order:
		rotations.append(joints[joint].rotation)
	var bones: Array[Quaternion] = []
	for b in driver._drive:
		bones.append(driver.skeleton.get_bone_pose_rotation(b))
	return [rotations,bones,joints.hips.position,driver.skeleton.get_bone_pose_position(driver._hips_bone)]

func _apply_walk(snapshot: Array) -> void:
	var k := 0
	var rotations: PackedVector3Array = snapshot[0]
	for joint in driver._order:
		joints[joint].rotation = rotations[k]
		k += 1
	joints.hips.position = snapshot[2]
	k = 0
	var bones: Array[Quaternion] = snapshot[1]
	for b in driver._drive:
		driver.skeleton.set_bone_pose_rotation(b,bones[k])
		k += 1
	driver.skeleton.set_bone_pose_position(driver._hips_bone,snapshot[3])

func _gait_params() -> Dictionary:
	return gait

func _gait_profile() -> Dictionary:
	return gait if not gait.is_empty() else GAIT_DEFAULTS

func _pose_override(_dt: float) -> Dictionary:
	var t: float = manager.pop.now + _seed
	var a := {"spine":6+look%12,"neck":12+sin(t)*6,"neck_z":sin(t*.47)*9,"arm_out":7,"rate":7+look%6}
	if state==S.REST:
		a.gait = 0
		a.still = .94
		a.spine = [12,38,51,2][look%4]
		a.hip = [0,-80,-36,0][look%4]
		a.knee = [3,95,45,0][look%4]
	elif state==S.ATTACK:
		var reach := _bump(state_t,impact_at,.17)
		a.rate = 32
		a.spine = -7 + reach*(44 if action=="bite" else 28)
		a.spine_y = -24*reach if action in ["strike","scratch"] else 0
		a.arm_l = (86 if action=="grab" or wounds&2 else 25)*reach
		a.arm_r = (120 if action=="scratch" else 87)*reach
		a.neck = -18*reach
	elif fmod(t,19.0)<1.15 and _move_speed<1.4:
		a.arm_r = 58
		a.elbow_r = 65
		a.neck_y = -22
	if posture>.4:
		var pulling := sin(t*4)*12 if state!=S.REST else 0.0
		var lunge := _bump(state_t,impact_at,.18) if state==S.ATTACK else 0.0
		a.gait = 0
		a.spine = -8+6*lunge
		a.neck = -34+12*lunge
		a.arm_l = 145+pulling+14*lunge
		a.arm_r = 145-pulling+14*lunge
		a.arm_out = 23
		a.elbow_l = 20-pulling
		a.elbow_r = 20+pulling
		a.knee = 15
		a.rate = 18
	for s in ["l","r"]:
		if wounds & (1 if s=="l" else 2):
			a["arm_"+s] = -18
			a["elbow_"+s] = -12
	return a

func apply_hit(info: DamageInfo, hb: Hitbox) -> Dictionary:
	if state==S.DEAD or slot<0:
		return {"killed":false}
	info.zone = hb.zone
	manager.pop.impacts[slot] = rig.to_local(info.point)
	meshes[0].set_instance_shader_parameter("impact",manager.pop.impacts[slot])
	_last_hit_joint = String(hb.get_parent().name)
	return {"killed":manager.hurt(slot,info,hb.multiplier,int(hb.get_meta("limb",0)))}

func apply_melee(info: DamageInfo) -> void:
	if slot>=0 and state!=S.DEAD:
		manager.hurt(slot,info)

func unbalance(amount: float) -> void:
	if amount>0 and slot>=0 and state!=S.DEAD:
		var push: Vector3 = velocity-manager.pop.vel[slot]
		push.y = 0
		manager.interrupt(slot,amount)
		manager.impulses[slot] = push.limit_length(6.0)

func break_attack() -> void:
	if slot>=0 and state==S.ATTACK:
		manager.interrupt(slot,16)

func die(info: DamageInfo) -> void:
	if state!=S.DEAD and slot>=0:
		manager.casualty(slot,info)

func fall(info: DamageInfo, dynamic: bool, loot: String, historical := false) -> void:
	state = S.DEAD
	hp = 0
	target = null
	collision_layer = 0
	collision_mask = 0
	for h in hitboxes:
		h.collision_layer = 0
	debug_label.hide()
	set_echo(0)
	thermal_signature.mark_dead(ThermalSignature.now(),_air_c)
	loot_id = loot
	_harvest_box = Interactables.add_trigger_box(self,Vector3(1.4,.8,1.8),Vector3(0,.3,0))
	settle_at = manager.pop.now + 2.2
	if historical:
		rig.rotation.x = PI*.5
		rig.position.y = .22
		settled = true
		return
	if missing or not dynamic or not _start_ragdoll(info):
		if driver:
			driver.set_process(true)
		_collapse(info)
	Effects.blood_splat(manager,global_position)
	died.emit(self)

func settle() -> void:
	settled = true
	if ragdoll:
		_follow_corpse()
		var skel := driver.skeleton
		# Outside the modifier pass the skeleton still holds the living pose.
		# Capture the bodies before stopping physics resets their transforms.
		var to_skeleton := skel.global_transform.affine_inverse()
		var poses := {}
		for body: PhysicalBone3D in ragdoll.get_children():
			poses[body.get_bone_id()] = to_skeleton * body.global_transform * body.body_offset.affine_inverse()
		ragdoll.physical_bones_stop_simulation()
		# Apply parents first. Unsimulated bones keep their local offsets.
		for b in skel.get_bone_count():
			if poses.has(b):
				skel.set_bone_global_pose(b,poses[b])
		ragdoll.queue_free()
		ragdoll = null
	if driver:
		driver.set_process(false)

func get_prompt(p) -> String:
	return "Search Drifter" if state==S.DEAD and not harvested and loot_id!="" else super.get_prompt(p)

func interact(p) -> void:
	if state!=S.DEAD or harvested or slot<0:
		return
	# Atomic existing harvest interaction. No second container or transaction.
	var item := loot_id
	loot_id = ""
	super.interact(p)
	if item!="":
		var stack := ItemStack.create(item)
		stack.found_in_raid = true
		if p.loadout.add_auto(stack):
			raid_ref.on_item_picked(stack,p)
			raid_ref.notify("Recovered "+ItemDB.display_name(item),"good")
		else:
			raid_ref.spawn_loose_item(stack,global_position+Vector3.UP*.3)
