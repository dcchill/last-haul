extends Node
## Reposition a seeded cohort on the Perimeter ballfield before play.
const Pop := preload("res://scripts/ai/drifters/population.gd")
var raid: Raid
var m: Node
var p: Pop
var failures := 0
var folder := ""
var field := Vector3.ZERO

func _ready() -> void:
	call_deferred("run")

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
	print("CHECK " if ok else "FAIL ",msg)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func shot(label: String) -> void:
	if folder.is_empty():
		return
	for i in 10:
		await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	check(frame.save_jpg(folder.path_join(label+".jpg"),.94)==OK,"saved "+label)

func run() -> void:
	seed(7451)
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and not args[0].begins_with("--") and DisplayServer.get_name()!="headless":
		folder = args[0]
		DirAccess.make_dir_recursive_absolute(folder)
		get_window().position = Vector2i(-5000,-5000)
		Game.settings.merge(Graphics.PRESETS.High,true)
		Game.settings.merge({"psx":false,"blocky_upscale":false,"upscaler":0},true)
		Graphics.apply(get_tree())
		ScreenFx.apply()
	Profile.save_path = "user://drift_test_%d.json"%OS.get_process_id()
	Profile.new_profile()
	var legacy := {"stats":{"kills":{"runner":2,"drifter":1,"brute":4}}}
	check(HelixProgression._career_kills(legacy,"drifter")==3 and HelixProgression._career_kills(legacy,"brute")==4 and legacy.stats.kills.runner==2,"legacy career totals remain readable")
	raid = Raid.new()
	var c := Raid.roll_conditions(1,[],"perimeter")
	c.merge({"drifter_count":100,"time":"day","weather":"clear","vehicles":true,"climate_forced":true},true)
	raid.setup(c)
	add_child(raid)
	while not raid.started:
		await get_tree().physics_frame
	raid.clear_scavengers()
	m = raid.drifters
	p = m.pop
	m.frozen = true
	field = raid.zone.landmarks.ai_field
	raid.player.global_position = field+Vector3.UP*.1
	raid.player._yaw = 0
	raid.player._pitch = -.08
	raid.player.condition.god_mode = true
	for i in 50:
		var x := float(i%10)-4.5
		p.pos[i] = field+Vector3(x*1.45,.08,-7-floori(i/10.0)*2)
		p.heading[i] = 0
		p.vel[i] = Vector3.ZERO
		if m.proxies.has(i):
			m.proxies[i].global_position = p.pos[i]
			m.proxies[i]._facing = 0
		p.groups[p.group[i]].mode = Pop.Mode.MIGRATE
	p.reindex()
	m._refresh_lod(true)
	await frames(6)
	print("FIELD ",JSON.stringify(m.metrics()))
	check(p.conserved() and p.id.size()==100,"initialized")
	check(p.hp[4]==Scavenger.NORMAL_HEALTH*.5,"half normal scav health")
	check(m.proxies.has(0) and m.proxies[0].hitboxes.size()==7,"full hit zones")
	Stimuli.emit(field,80,"gunshot",raid.player)
	m.frozen = false
	await frames(52)
	m.frozen = true
	await shot("approach")
	check(p.merges>0 and p.conserved(),"chain contact")
	check(p.groups[p.group[4]].confidence>0,"alert")
	var i := 4
	var unit: Infected = m.proxies[i]
	var uid := p.id[i]
	p.pos[i] = field+Vector3(.05,.06,-1.55)
	unit.global_position = p.pos[i]
	unit._facing = 0
	unit.rig.rotation.y = 0
	unit.reset_physics_interpolation()
	await frames(3)
	await shot("contact")
	print("SUBJECT ",p.hp[i]," ",unit.hp," ",unit.global_position," player ",raid.player.global_position)
	var leg: Hitbox = unit.hitboxes[3]
	var hit := DamageInfo.ballistic(34,1,leg.global_position,Vector3.FORWARD,raid.player)
	var result := unit.apply_hit(hit,leg)
	check(not result.killed and (p.injury[i]&12)!=0 and (p.severed[i]&12)!=0,"leg state")
	var health := p.hp[i]
	for tier in [0,1,2,3]:
		m.forced = tier
		m._refresh_lod(true)
		check(p.lod[i]==tier and p.id[i]==uid and p.hp[i]==health,"LOD "+str(tier))
		if tier:
			unit = m.proxies[i]
			check(unit.hitboxes[3].collision_layer==0 and unit.hp==health,"injured hitbox restored")
		if tier==Pop.Detail.STANDARD:
			_check_sweep(6)
	m.forced = 1
	m._refresh_lod(true)
	await frames(3)
	var far = m.proxies[6]
	check(far.hitboxes.size()==3,"simplified mesh and query zones")
	if not folder.is_empty():
		var overview := Camera3D.new()
		raid.add_child(overview)
		overview.global_position = field+Vector3(0,3.5,59)
		overview.look_at(field+Vector3(0,1,-7))
		overview.fov = 34
		overview.current = true
		await shot("distant")
		raid.player.camera.current = true
		overview.queue_free()
	var torso: Hitbox = far.hitboxes[1]
	var center: Vector3 = torso.get_child(0).global_position
	var q := PhysicsRayQueryParameters3D.create(center+Vector3.BACK*.48,center+Vector3.FORWARD*.48,8)
	q.collide_with_areas = true
	var ray := raid.get_world_3d().direct_space_state.intersect_ray(q)
	check(ray.get("collider")==torso,"ray found simplified torso")
	var far_id := p.id[6]
	var previous_hp := p.hp[6]
	p.armor[6] = ItemStack.create("armor_leather")
	var durability: float = p.armor[6].durability
	far.apply_hit(DamageInfo.ballistic(8,1,center,Vector3.FORWARD,raid.player),torso)
	check(p.armor[6].durability<durability and p.hp[6]>previous_hp-8,"existing armor mitigation and wear")
	check(m.proxies[6].uid==far_id and p.hp[6]<previous_hp and m.proxies[6].hitboxes.size()==7,"far hit promotes original identity")
	m.forced = 3
	m._refresh_lod(true)
	m.forced = -1
	# All tiers must route repeated external contacts through the same ledger.
	unit = m.proxies[i]
	m.encounters.begin_frame()
	p.stun[i] = 0
	p.pos[i] = field+Vector3(0,.07,-1.1)
	unit.global_position = p.pos[i]
	for n in [i,5]:
		p.pos[n] = field+Vector3(.4 if n==5 else 0,.07,-1.08)
		m.proxies[n].global_position = p.pos[n]
		m.encounters.active[n] = {"at":p.now-.56,"hit":false,"target":raid.player.get_instance_id(),"move":m.cfg.attacks[2]}
		m.encounters.fight(n,m.proxies[n])
	m.encounters.finish_frame()
	check(m.encounters.grips.size()==2 and raid.player.grab_speed==m.cfg.grip,"concurrent grips")
	m.interrupt(5,32)
	check(p.fallen[5]>p.now and m.encounters.grips.size()==1,"knockdown releases one")
	# The overlap above deliberately tests simultaneous contact. Separate
	# the two actors again to inspect each grounded silhouette.
	p.pos[5] = field+Vector3(1.56,.04,-2.35)
	m.proxies[5].global_position = p.pos[5]
	m.proxies[5].rig.rotation.y = -.7
	unit.rig.rotation.y = .36
	m.proxies[5].pose(p,.45,true)
	unit.pose(p,.45,true)
	if not folder.is_empty():
		raid.player.global_position = field+Vector3(0,.08,2.15)
		raid.player._pitch = -.51
		await frames(4)
		await shot("ground")
		raid.player._pitch = -.08
	var head: Hitbox = unit.hitboxes[0]
	check(unit.apply_hit(DamageInfo.ballistic(36,2,head.global_position,Vector3.FORWARD,raid.player),head).killed,"head death")
	check(raid.player.grab_speed==1 and p.conserved() and p.dead>=1,"death releases grab")
	var second: Infected = m.proxies[6]
	second.die(hit)
	check(m.ragdolls==1,"intact body ragdoll")
	# A protected driver receives no direct attack. Retest after the
	# vehicle's own damage model reports broken glass.
	var car := Vehicle.create("suv_utility")
	raid.add_child(car)
	car.global_position = field+Vector3(5,.12,4)
	raid.player.board(car)
	await frames(6)
	var damage_before := raid.player.condition.damage_taken
	var door := car.state.condition("door_fl")
	raid.player.condition.god_mode = false
	var witness: Infected = m.proxies[8]
	for window in ["closed","broken"]:
		if window=="broken":
			car.state.damage("window_fl",1.0)
		p.pos[8] = car.to_global(Vector3(-1.5,0,-.1))
		witness.global_position = p.pos[8]
		m.encounters.active[8] = {"at":p.now-.55,"hit":false,"target":raid.player.get_instance_id(),"move":m.cfg.attacks[3]}
		m.encounters.fight(8,witness)
		if window=="closed":
			check(car.state.condition("door_fl")<door and raid.player.condition.damage_taken==damage_before,"vehicle shields driver")
		else:
			check(raid.player.condition.damage_taken>damage_before,"vehicle exposure through broken window")
	m.encounters.cancel(8)
	raid.player.leave_vehicle(true)
	car.queue_free()
	var risk := []
	for index in [0,1]:
		var activity: float = Profile.infection.activity
		p.pos[8] = raid.player.global_position+Vector3.FORWARD*.9
		witness.global_position = p.pos[8]
		m.encounters.active[8] = {"at":p.now-.59,"hit":false,"target":raid.player.get_instance_id(),"move":m.cfg.attacks[index]}
		m.encounters.fight(8,witness)
		m.encounters.fight(8,witness)
		risk.append(Profile.infection.activity-activity)
		m.encounters.cancel(8)
	check(risk[0]>risk[1] and risk[1]>0 and risk[0]<=6.1,"one exposure per contact and higher bite risk")
	raid.player.condition.god_mode = true
	m.encounters.begin_frame()
	for n in range(10,15):
		p.pos[n] = raid.player.global_position+Vector3.FORWARD*.82
		m.proxies[n].global_position = p.pos[n]
		p.attack_ready[n] = p.now+3
		m.encounters.fight(n,m.proxies[n])
	m.encounters.finish_frame()
	check(raid.player.crowd_push.length()>0 and raid.player.crowd_push.length()<=m.cfg.push+.001,"crowd push bounded")
	m.encounters.begin_frame()
	m.encounters.finish_frame()
	check(raid.player.crowd_push==Vector3.ZERO,"pressure releases")
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.5,2.4,.08)
	shape.shape = box
	wall.add_child(shape)
	raid.add_child(wall)
	wall.global_position = raid.player.global_position+Vector3(0,1,-.55)
	p.pos[8] = raid.player.global_position+Vector3.FORWARD*1.13
	witness.global_position = p.pos[8]
	await frames(3)
	m.encounters.active[8] = {"at":p.now-.6,"hit":false,"target":raid.player.get_instance_id(),"move":m.cfg.attacks[2]}
	m.encounters.fight(8,witness)
	check(not m.encounters.active.has(8) and not m.encounters.grips.has(8),"wall interrupts grab before contact")
	check(not m.encounters.connected(p.pos[8],raid.player.global_position),"wall blocks group union")
	var blocked := Pop.Horde.new()
	blocked.mode = Pop.Mode.PURSUE
	blocked.goal = raid.player.global_position+Vector3.BACK*5
	check(m.routes.waypoint(p,m.habitat,blocked,8,m.encounters)==p.pos[8],"wall blocks direct pursuit without a route")
	wall.queue_free()
	var pool := WaterBody.new(Vector2(1,1),3)
	raid.add_child(pool)
	pool.global_position = p.pos[8]+Vector3.UP*1.9
	var fresh := p.hp[8]
	m.oxygen[8] = 0
	var old_tick: int = m.tick
	m.tick = 8
	m._water_tick(1.0/60)
	check(is_equal_approx(p.hp[8],fresh-PlayerCondition.DROWN_DPS*.5),"submersion uses survivor drowning rate")
	m.tick = old_tick
	pool.queue_free()
	var before := p.dead
	unit.die(hit)
	check(p.dead==before,"idempotent death")
	unit.interact(raid.player)
	unit.interact(raid.player)
	check(unit.harvested and unit.loot_id=="","one-shot harvest")
	await frames(135)
	var skel: Skeleton3D = second.driver.skeleton
	var head_id := skel.find_bone("Head")
	var skull := InfectedRagdoll.body(second.ragdoll,"Head")
	var fallen := skull.global_transform * skull.body_offset.affine_inverse()
	p.now += 2.5
	m._corpses()
	check(unit.ragdoll==null and second.ragdoll==null and m.ragdolls==0,"settled corpse")
	await frames(3)
	var baked := skel.global_transform * skel.get_bone_global_pose(head_id)
	check(baked.origin.distance_to(fallen.origin)<.05,"head stays at fallen position after physics stops")
	raid.player.hold_target = unit
	p.now += m.cfg.corpse
	m._corpses()
	check(not m.proxies.has(i) and not p.corpses.has(i) and raid.player.hold_target==null,"expired")
	var remote := 12
	p.pos[remote] = field+Vector3(0,0,235)
	m.park(m.proxies[remote])
	p.lod[remote] = 0
	var lethal := DamageInfo.ballistic(120,3,p.pos[remote]+Vector3.UP,Vector3.FORWARD,null)
	lethal.zone = "torso"
	var killed: bool = m.hurt(remote,lethal)
	check(killed and p.corpses.has(remote) and not m.proxies.has(remote),"severe central hit leaves a remote tombstone")
	p.pos[remote] = field+Vector3.RIGHT*8
	m._corpses()
	check(m.proxies[remote].settled and m.proxies[remote].state==Infected.S.DEAD and p.conserved(),"remote casualty arrives settled and never resurrects")
	p.now += m.cfg.corpse
	m._corpses()
	check(not m.proxies.has(remote) and not p.corpses.has(remote) and p.conserved(),"remote corpse expiry preserves accounting")
	var original := p.id.size()
	check(m.queue_debug_horde(5) and p.id.size()==original,"debug horde returns without synchronous placement")
	for n in 120:
		if m._spawns.is_empty():
			break
		m.step = true
		await frames(1)
	var added := p.id.size()-original
	check(added==5 and p.id.size()==original+5 and p.sealed and p.conserved(),"debug horde adds five persistent identities")
	if added==5:
		await _check_pursuit(original)
	print("END ",JSON.stringify(m.metrics()))
	await _check_spawn_queue()
	_check_surround()
	m.queue_debug_horde(3)
	raid.queue_free()
	await frames(3)
	check(Stimuli.listeners.is_empty(),"teardown")
	Profile.delete_save()
	print("FIELD failures ",failures)
	get_tree().quit(1 if failures else 0)

func _check_spawn_queue() -> void:
	var reports := []
	m.debug_horde_finished.connect(func(placed: int, requested: int): reports.append([placed,requested]))
	var before := p.id.size()
	check(not m.queue_debug_horde(0) and m._spawns.is_empty(),"invalid count leaves the queue empty")
	m.queue_debug_horde(8)
	# Force every candidate inside the minimum distance. The second job
	# must still succeed at its own original aim point.
	m._spawns.front().center = raid.player.global_position
	m.queue_debug_horde(2)
	var sealed := true
	for n in 200:
		if m._spawns.is_empty():
			break
		m.step = true
		await frames(1)
		sealed = sealed and p.sealed
		if n==0:
			check(reports.is_empty() and p.id.size()==before,"failed probes yield without empty groups")
	check(reports==[[0,8],[2,2]] and p.id.size()==before+2,"blocked horde reports failure and releases the next request")
	check(sealed and p.conserved(),"queued additions keep every completed tick sealed and conserved")

func _check_surround() -> void:
	var player := raid.player
	var center := player.global_position
	var slot := p.id.size()-1
	var uid := p.id[slot]
	for i in p.id.size():
		if not p.group[i]:
			continue
		p.pos[i] = center+Vector3(i%11-5,.02,-5-i/11)
		p.groups[p.group[i]].mode = Pop.Mode.PURSUE
	p.reindex()
	m.encounters.begin_frame()
	m._refresh_lod(true)
	check(m.packed and m.proxies[slot].hitboxes.size()==3,"surround keeps a damageable rear rank")
	var count := 0
	for i in p.id.size():
		if p.group[i] and m.proxies.has(i) and m.proxies[i].uid==p.id[i]:
			count += 1
	check(count+p.dead==p.id.size(),"every survivor keeps its own live proxy in a surround")
	# Exhaust the usual promotion budget ahead of this slot.
	for i in range(slot-6,slot):
		if p.group[i]:
			p.pos[i] = center+Vector3(2.7,0,0)
	p.pos[slot] = center+Vector3(0,0,-1.15)
	p.attack_ready[slot] = 0
	m._refresh_lod(false)
	var body = m.proxies[slot]
	check(p.lod[slot]==Pop.Detail.FULL and body.hitboxes.size()==7 and body.uid==uid,"contact promotes the same identity even under load")
	if p.lod[slot]==Pop.Detail.FULL:
		m.encounters.fight(slot,body)
		if m.encounters.active.has(slot):
			var attack: Dictionary = m.encounters.active[slot]
			attack.at = p.now-attack.move.contact-.01
			m.encounters.fight(slot,body)
		check(m.encounters.active.has(slot) and m.encounters.active[slot].hit,"promoted attacker completes contact")
	check(p.conserved(),"dense combat preserves population")

func _check_sweep(i: int) -> void:
	var body = m.proxies[i]
	var start := p.pos[i]
	var previous := p.vel[i]
	var sweeps: int = m.movement_sweeps
	var dt := 1.0/60
	var period: float = m.PERIODS[Pop.Detail.STANDARD]
	p.vel[i] = Vector3.RIGHT*1.2
	body.destination = m._sweep(i,period,p.groups[p.group[i]])
	body.remaining = period
	var aligned := true
	for frame in 4:
		body.walk(p,dt,false)
		var expected := start.x+1.2*dt*(frame+1)
		if absf(p.pos[i].x-expected)>.001 or body.global_position!=p.pos[i]:
			aligned = false
	check(aligned and body.remaining<.0001 and m.movement_sweeps==sweeps+1,"one standard sweep covers four aligned physics steps")
	p.vel[i] = Vector3.ZERO
	check(m._sweep(i,period,p.groups[p.group[i]])==p.pos[i] and m.movement_sweeps==sweeps+1,"stationary proxies skip movement queries")
	p.pos[i] = start
	p.vel[i] = previous
	body.remaining = 0.0
	body.global_position = start

func _check_pursuit(front: int) -> void:
	# The front Drifter dies while the shared path is waiting for a retry.
	var g: Pop.Horde = p.groups[p.group[front]]
	var player := raid.player
	var goal := player.global_position
	var start := PackedFloat32Array()
	for i in g.members:
		var n := i-front
		p.pos[i] = goal+Vector3(-6 if n==0 else -9,.05,(n-2.5)*1.8 if n else 0.0)
		p.heading[i] = PI*.5
		# Staged spawns may already have a live body at the spawn point.
		if m.proxies.has(i):
			var body = m.proxies[i]
			body.global_position = p.pos[i]
			body.destination = p.pos[i]
			body.remaining = 0.0
			body._facing = p.heading[i]
			body.reset_physics_interpolation()
		start.append(p.pos[i].distance_to(goal))
	p.reindex()
	m._refresh_lod(true)
	m.encounters.events.clear()
	p.signal_at(g,goal,.8,player.get_instance_id())
	g.reaction = p.now-1
	g.retry = p.now+2
	Stimuli.emit(goal,110,"gunshot",player)
	m.hurt(front,DamageInfo.ballistic(150,1,p.pos[front]+Vector3.UP,Vector3.LEFT,player))
	check(g.members.size()==4 and g.clusters.values().all(func(sub): return front not in sub),"dead front member leaves perception immediately")
	m.encounters.hear()
	check(g.target==player.get_instance_id() and g.mode==Pop.Mode.PURSUE,"shot from pursued player preserves target")
	m.frozen = false
	await frames(60)
	m.frozen = true
	check(g.route.is_empty() and p.now<g.retry,"survivors still awaiting the shared route")
	for i in range(front+1,front+5):
		check(p.group[i]==g.id and p.pos[i].distance_to(goal)<start[i-front]-.35,"survivor %d advances during route retry"%(i-front))
	check(p.conserved(),"pursuit preserves population")
