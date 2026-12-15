extends Node
## Isolated raid for deterministic geometry, action and lifecycle checks.
const Boss := preload("res://scripts/ai/overseer.gd")
var raid: Raid
var boss: Boss
var p: Player
var failures := 0
var checks := 0
var args := OS.get_cmdline_user_args()
var camera: Camera3D
var prefix := ".tmp/os_dusk_" if args.has("dusk") else ".tmp/os_"

func _ready() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	checks += 1
	print("CHECK ",detail," ",ok)
	if not ok:
		failures += 1
		push_error(detail)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func run() -> void:
	if args.has("parse"):
		get_tree().quit()
		return
	Profile.save_path = "user://overseer_test_%s.json" % OS.get_process_id()
	Profile.new_profile()
	var c := Raid.roll_conditions(13,[],"whiteout")
	if not args.has("ridge"):
		c.erase("climate")
		c.merge({"time":"day","weather":"clear"},true)
	if args.has("dusk"):
		c.merge({"time":"dusk","weather":"fog"},true)
	if DisplayServer.get_name()!="headless":
		Game.settings.merge(Graphics.PRESETS.Low if args.has("dusk") else Graphics.PRESETS.High,true)
		if args.has("dusk"):
			Game.settings.post_fx = false
		Graphics.apply(get_tree())
		ScreenFx.apply()
	raid = Raid.new()
	raid.setup(c)
	raid.headless_test = true
	add_child(raid)
	await raid.ready_to_play
	boss = raid.zone.observatory.boss
	p = raid.player
	p.intent_override = DPMIntent.new()
	p.input_enabled = false
	var site = raid.zone.observatory
	var post: Vector3 = site.block.to_global(site.POST)
	check(is_instance_valid(boss) and boss.global_position.distance_to(post)<.3,"fixed spawn")
	check(boss.patrol.size()>=4,"patrol stops")
	print("POST ",post," patrol ",boss.patrol," drop ",site.drop.get_global_end_position())
	check(not boss.senses.track.has_contact,"blind before first scan")
	check(boss.hp==300 and is_equal_approx(boss.sprint(),Scavenger.SPEED*1.25),"base stats")
	check(boss._model!=null and boss._model.skeleton.find_bone("Head")>=0,"rig")
	check(boss.weapon_stack.id=="rifle_parallax" and boss.weapon_stack.rounds==5,"loadout")
	if boss._model:
		var sk := boss._model.skeleton
		var head := sk.find_bone("Head")
		if head >= 0:
			var goal := boss.eye_pos() + boss.global_basis * Vector3(.5,.2,-1)
			boss.gear.pose(boss,0.0,goal)
			var first := sk.get_bone_pose_rotation(head)
			boss.gear.pose(boss,0.0,goal)
			check(first.is_equal_approx(sk.get_bone_pose_rotation(head)),"steady gaze does not accumulate head rotation")
		check_shawl(boss._model)
	await frames(36)
	print("OBS ",boss.global_position," ",boss.action," ",boss.senses.visible," ",boss.senses.track.position)
	if args.has("photo"):
		await photograph()
	elif args.has("duration"):
		await endurance()
	else:
		await validate()
	print("OVERSEER ",checks," checks ",failures," failures")
	get_tree().quit(int(failures>0))

func check_shawl(model: ScavModel) -> void:
	var sk := model.skeleton
	var hem := sk.find_bone("Shawl3_1")
	check(hem >= 0,"shawl rig")
	if hem < 0:
		return
	var cloth := boss.gear.shawl
	var start := model.transform
	for i in 90:
		cloth.simulate(model,1.0/60)
	var resting := sk.get_bone_pose_position(hem)
	model.translate_object_local(Vector3.FORWARD * .08)
	cloth.simulate(model,1.0/60)
	var swing := resting.distance_to(sk.get_bone_pose_position(hem))
	check(swing > .02 and swing < .15,"shawl trails a forward step")
	model.transform = start
	for i in 180:
		cloth.simulate(model,1.0/60)
	check(resting.distance_to(sk.get_bone_pose_position(hem)) < .005,"shawl settles after motion")

# Long simulation with a protected observer. Keep the normal population,
# climate, raid clock and combat logic enabled for the entire shift.
func endurance() -> void:
	p.condition.god_mode = true
	Engine.physics_ticks_per_second = 10 if args.has("ridge") else 15
	var site = raid.zone.observatory
	var next := 0
	var furthest := .0
	var actions := {}
	var origin := boss.global_position
	var hidden := false
	while not raid.finished and raid.elapsed<3002:
		await get_tree().physics_frame
		if raid.elapsed>30 and not hidden:
			hidden = true
			if args.has("ridge"):
				# Keep the observer behind actual terrain away from the
				# research ward. Let the rolled storm run to the deadline.
				var ridge := terrain_shadow()
				check(ridge.is_finite(),"screened ridge position")
				if not ridge.is_finite():
					break
				p.global_position = ridge
				p.set_physics_process(false)
				print("SHIFT ridge ",ridge)
			else:
				p.global_position = Vector3(-48,56.15,124)
			p.velocity = Vector3.ZERO
		if site.outcome!="active":
			break
		furthest = maxf(furthest,origin.distance_to(boss.global_position))
		actions[boss.action] = true
		if raid.elapsed>=next:
			next += 60 if args.has("ridge") else 300
			print("SHIFT ",raid.elapsed," ",boss.global_position," ",boss.action," hp ",boss.hp," scans ",boss.senses.scans," rays ",boss.senses.queries," paths ",boss.route.queries," us ",boss.route.query_usec)
	print("SHIFT END ",raid.elapsed," ",site.outcome," extent ",furthest," actions ",actions.keys())
	check(raid.finished and raid.get_meta("result",{}).get("outcome")=="mia" and absf(raid.elapsed-3000)<.3,"full Whiteout clock")
	check(site.outcome=="active" and site.boss==boss and raid.scavengers.count(boss)==1,"single surviving commander")
	check(furthest>5 and actions.has("patrol") and actions.has("watch"),"station patrol progressed")
	Profile.delete_save()

func capture(id: String, at: Vector3, point: Vector3) -> void:
	camera.global_position = at
	camera.look_at(point)
	raid.zone.stream_at(at,true)
	raid.zone.grade.snap()
	for i in 16:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(prefix+id+".jpg",.95)
	print("SHOT ",id)

func photograph() -> void:
	boss.set_physics_process(false)
	raid.receiver().cancel(boss)
	camera = Camera3D.new()
	camera.fov = 60
	camera.far = 13000
	add_child(camera)
	camera.make_current()
	var at := boss.global_position
	var site = raid.zone.observatory
	var forward := -boss.global_basis.z
	print("LOOK ",forward)
	await capture("approach",site.block.to_global(Vector3(-6,1.57,-8)),at)
	await capture("valley",at+Vector3(0,1.65,-1.2),Vector3(-70,149,-190))
	await capture("near",at+Vector3.UP*1.6+forward*2.35,at+Vector3.UP*.96)
	await capture("profile",at+Vector3.UP*1.55+boss.global_basis.x*2.1,at+Vector3.UP*1.33)
	raid.receiver().cancel(boss)
	raid.receiver()._events.clear()
	raid.receiver()._senders.clear()
	boss.transmit("watch")
	await get_tree().create_timer(.56).timeout
	await capture("radio",at+Vector3.UP*1.54+forward*1.45+boss.global_basis.x*.44,at+Vector3.UP*1.36)
	boss.damage_component("arms",1.0)
	boss.action = "treat"
	boss.treating = 1.4
	boss.gear.pose(boss,.25,Vector3.INF)
	await capture("repair",at+Vector3.UP*1.4+forward*1.9,at+Vector3.UP*1.05)
	boss.action = "watch"
	boss.treating = 0
	boss.gear.pose(boss,.3,boss.eye_pos()+forward*35)
	raid.hud = load("res://scripts/ui/hud.gd").new()
	raid.hud.raid = raid
	raid.add_child(raid.hud)
	raid.hud.notes.clear()
	camera.queue_free()
	p.camera.make_current()
	p.global_position = at+Vector3.BACK*1.16+Vector3.LEFT*1.4+Vector3.UP*.03
	p._yaw = atan2(p.global_position.x-at.x,p.global_position.z-at.z)
	p._pitch = -.18
	p.reset_physics_interpolation()
	await frames(12)
	for id in ["first","third","interior"]:
		if id=="third":
			if args.has("dusk"):
				p.loadout.unequip("helmet")
				check(p.loadout.equip("helmet",ItemStack.create("helmet_overseer")),"wear recovered helmet")
			p.view.set_third_person(true)
		if id=="interior":
			p.view.set_third_person(false)
			p.global_position = site.block.to_global(Vector3(0,.09,3.75))
			p._yaw = -PI*.5
			p.reset_physics_interpolation()
			raid.zone.stream_at(p.global_position,true)
		await frames(15)
		var rx = raid.receiver()
		rx.cancel(boss)
		rx._events.clear()
		rx._senders.clear()
		boss.transmit("breach" if id=="first" else ("withdraw" if id=="third" else "lost"))
		await get_tree().create_timer(1.12).timeout
		await RenderingServer.frame_post_draw
		var shot := get_viewport().get_texture().get_image()
		shot.save_jpg(prefix+id+".jpg",.95)
		check(rx.strip.visible and not rx.strip.caption.is_empty(),"HUD "+id)
		if args.has("dusk") and id=="third":
			camera = Camera3D.new()
			camera.cull_mask = p.view.chase.cull_mask
			add_child(camera)
			camera.make_current()
			var head: Vector3 = p.body._parts.head.global_position
			await capture("worn",head+p.look_dir()*.84+p.global_basis.x*.46+Vector3.UP*.18,head)
			p.camera.make_current()
			camera.queue_free()
	p.ui_open = true
	await RenderingServer.frame_post_draw
	check(not raid.receiver().strip.visible,"UI hides strip")
	p.ui_open = false
	Game.settings.radio_subtitles = false
	Game.settings.ui_reduce_motion = true
	raid.receiver().cancel(boss)
	raid.receiver()._events.clear()
	boss.transmit("challenge")
	await get_tree().create_timer(.68).timeout
	await RenderingServer.frame_post_draw
	check(raid.receiver().strip.visible and raid.receiver().strip.caption.is_empty(),"subtitles disabled")
	var snow = raid.zone.snow
	var stamped := false
	for i in range(22,75):
		var ground: Vector3 = raid.zone.terrain.ground(Vector2(at.x+i,at.z))
		var next: Vector3 = raid.zone.terrain.ground(Vector2(at.x+i+1,at.z))
		boss.global_position = ground
		snow._track(boss,ground)
		var before: int = snow.cursor
		boss.global_position = next
		snow._track(boss,ground)
		if snow.cursor!=before:
			stamped = true
			break
	check(stamped,"shared snow track pool")
	Profile.delete_save()

func terrain_shadow() -> Vector3:
	var surface = raid.zone.terrain
	for x in range(-480,510,80):
		for z in range(-460,500,80):
			var pos: Vector3 = surface.ground(Vector2(x,z))
			var ray := PhysicsRayQueryParameters3D.create(boss.eye_pos(),pos+Vector3.UP*1.8,65)
			var hit := raid.get_world_3d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty() and hit.collider.get_parent()==surface:
				return pos
	return Vector3.INF

func roster_size() -> int:
	if raid.scav_director:
		return raid.scav_director.inventories.size()+int(raid.zone.observatory.outcome=="active")
	return raid.scavengers.size()

func validate() -> void:
	var site = raid.zone.observatory
	var start := boss.global_position
	var roster := roster_size()
	var s := boss.senses
	var rx = raid.receiver()
	var insertion := p.global_position
	var blind: Vector3 = site.block.to_global(Vector3(-4,.12,1.8))
	print("EVIDENCE ",s.queries," ",rx.status()," ",s.visible," ",s.track.position)
	check(s.visible and s.track.position.distance_to(start)>100 and not boss.hostile,"distant sighting")
	check(rx._events.has("watch"),"first transmission")
	var last := s.track.position
	p.set_physics_process(false)
	p.weapons.set_process(false)
	p.global_position = blind
	await frames(26)
	check(not s.visible and not boss.hostile,"B03 walls block proximity")
	check(s.track.position==last and s.confidence()<1,"position retained and aging")
	var shadow := terrain_shadow()
	if shadow.is_finite():
		p.global_position = shadow
		s._scan = 0
		s.tick(boss,.016)
	check(shadow.is_finite() and not s.visible and s.track.position==last,"terrain blocks thermal contact")
	p.global_position = insertion
	s._scan = 0
	await frames(20)
	p.camera.look_at(boss.eye_pos())
	var stack := p.weapons.stack
	p.weapons.stack = null
	Input.action_press("survey_glasses")
	await frames(5)
	check(s.suspicious and not boss.hostile,"binocular suspicion")
	Input.action_release("survey_glasses")
	p.weapons.stack = stack if stack else ItemStack.create("rifle_parallax")
	p.weapons.ads_t = 1
	p.weapons.low_ready = false
	p.weapons.state = "idle"
	p.weapons.wdef = p.weapons.stack.def().weapon.duplicate()
	p.weapons.wdef.sway = 0
	Input.action_press("aim")
	await frames(28)
	check(not boss.hostile and s.aim_time>.2,"brief ADS")
	Input.action_release("aim")
	await frames(3)
	check(s.aim_time==0,"broken hold")
	Input.action_press("aim")
	p.weapons.low_ready = true
	await frames(4)
	check(s.aim_time==0,"lowered")
	p.weapons.low_ready = false
	if args.has("attack"):
		var info := DamageInfo.ballistic(20,10,boss.eye_pos(),Vector3.LEFT,p)
		info.zone = "head"
		boss.apply_hit(info,boss._hitboxes[1])
		check(info.blocked_by_armor and boss.hp>250 and boss.hp<300,"helmet reduction")
		check(boss.hostile and rx.active.get("id")=="strike","immediate attack warning")
	elif args.has("escape"):
		# Place the stationary test observer along the verified clear line.
		var axis := start.direction_to(insertion)
		p.global_position = start+axis*100.1
		s._scan = 0
		s.tick(boss,.016)
		check(s.visible and not boss.hostile,"outside 100 m remains neutral")
		p.global_position = start+axis*99.9
		s._scan = 0
		s.tick(boss,.016)
		check(boss.hostile and rx.active.get("id")=="perimeter","100 m confirmed warning")
	else:
		await frames(61)
		check(boss.hostile and rx.active.get("id")=="challenge","sustained ADS and warning")
	Input.action_release("aim")
	p.global_position = blind
	await frames(22)
	print("COVER ",s.visible," ",s.sight," player ",p.global_position," ",boss.action," ",boss.global_position," hostile ",boss.hostile)
	check(not s.visible and boss.hostile,"permanent after cover")
	check(roster_size()==roster,"no reinforcements")
	boss.set_physics_process(false)
	p.global_position = insertion
	s._scan = 0
	s.tick(boss,.016)
	s._orders = 0
	s.tick(boss,.016)
	check(not s.security.is_empty(),"security shift on duty")
	if raid.scav_director:
		var director := raid.scav_director
		for group in director.sim.list_groups():
			if group.dissolved or group.living<=0:
				continue
			if director.sim.relation(group.faction,"mercenary")<=0:
				check(group.key not in s.security,"excluded native crew "+str(group.key))
				continue
			var delivered := false
			for rec in director.sim.group_intel(group.key):
				if rec.actor==director.player_actor and rec.pos.distance_to(insertion)<.01:
					delivered = true
			check(delivered,"native security report "+str(group.key))
	for member in raid.scavengers:
		if member==boss or member.squad_id=="":
			continue
		var report: Dictionary = raid._squad_targets.get(member.squad_id,{})
		if raid.are_hostile(boss,member):
			check(member.squad_id not in s.security,"excluded opposing crew "+member.squad_id)
		else:
			check(report.get("actor")==p and report.pos.distance_to(insertion)<.01,"security report from sighting "+member.squad_id)
	boss._relocate = 10
	boss._aim_t = 0
	boss._face(s.contact)
	boss.rotation.y = boss._facing
	boss._engage(.016)
	check(boss.weapon_stack.rounds==4 and boss.cycle>1,"Parallax shot and bolt")
	boss._engage(.016)
	check(boss.weapon_stack.rounds==4,"cycle blocks follow-up")
	p.global_position = blind
	s._scan = 0
	s.tick(boss,.016)
	boss._shot_t = 0
	boss._position_goal = Vector3.INF
	boss.target = p
	for i in 4:
		boss.weapon_stack.rounds = 0
		boss.cycle = 0
		boss._decide(.01)
		check(boss._reload_t>=3.5 and boss.weapon_stack.rounds==0,"reload not instant")
		boss._decide(3.7)
		check(boss.weapon_stack.rounds==5 and boss.reserve_rounds==0,"finite magazine unlimited reserve")
	boss.target = null
	boss.hp = 45
	boss._threshold()
	check(not boss._active_escape,"15 percent boundary")
	boss.hp = 42
	boss.bleed = 1
	boss._threshold()
	check(boss._active_escape and rx.active.get("id")=="withdraw","escape onset")
	boss._med_delay = 0
	boss._recently_hit_t = 0
	boss._decide(.02)
	boss._decide(3)
	check(not boss._active_escape and boss.bleed==0 and boss.meds==1 and boss.hp>45 and boss.hostile,"medical recovery")
	boss.meds = 0
	boss.tuning.relocate = 0
	boss.global_position = start
	boss.velocity = Vector3.ZERO
	# This fixture returns to the post after an unrelated investigation.
	# Let any gate/route cooldown from that earlier destination elapse.
	print("GATE prior cooldown ",boss.route._drop_retry," retry ",boss.route._retry)
	boss.route.tick(13)
	boss.route.reset()
	boss._listen = 0
	boss._position_goal = site.drop.get_global_end_position()+Vector3.RIGHT*2
	check(boss.route._gate(boss,boss._position_goal),"valid hoist approach")
	boss.frame.mobility = .2
	check(not boss.route._gate(boss,boss._position_goal),"damaged mobility refuses hoist")
	boss.frame.mobility = 1.0
	boss.set_physics_process(true)
	var hopped := false
	var landed := false
	for i in 240:
		await get_tree().physics_frame
		if boss.route.dropping and i%10==0:
			print("DROP ",boss.global_position," velocity ",boss.velocity)
		hopped = hopped or boss.route.dropping
		landed = landed or boss.route.landing>0
		if landed:
			break
	print("DESCENT ",boss.global_position," ",boss.route.index,"/",boss.route.path.size()," ",boss.action," ",hopped," ",landed)
	check(hopped and landed,"exclusive descent landed")
	check(boss.hp==97,"validated landing protected")
	var floor_point := boss.global_position
	boss.route.landing = 0
	boss.global_position += Vector3.UP*6
	boss.velocity = Vector3.ZERO
	boss._position_goal = Vector3.INF
	boss._search_again = 5
	boss._watch = 4
	await frames(90)
	check(boss.hp<97 and boss.is_on_floor(),"ordinary fall damage")
	boss.route.reset()
	var unreachable := floor_point+Vector3.UP*22
	boss.route.move(boss,unreachable,.016,3)
	var failed_queries := boss.route.queries
	boss.route.move(boss,unreachable,.016,3)
	check(boss.route.queries==failed_queries,"retry throttled")
	boss.route.tick(.6)
	boss.route.move(boss,unreachable,.016,3)
	check(boss.route.goal==Vector3.INF and boss._search_again>0,"failed path abandoned")
	boss.route.tick(.6)
	boss.damage_component("left",.75)
	check(boss.sprint()<Scavenger.SPEED*1.25 and boss.frame.right==1,"component speed loss")
	if args.has("escape"):
		p.global_position = insertion
		boss.hp = 36
		boss._threshold()
		for i in 1800:
			await get_tree().physics_frame
			if site.outcome!="active":
				break
			if i%150==0:
				print("WITHDRAW ",boss.global_position," ",boss.route.shelter," path ",boss.route.index,"/",boss.route.path.size()," ",boss.action)
				for j in boss.get_slide_collision_count():
					var c := boss.get_slide_collision(j)
					print("SLIDE ",c.get_collider()," ",c.get_normal())
		check(site.outcome=="escaped" and roster_size()==roster-1 and boss not in raid.scavengers,"unobserved removal no corpse")
		check(rx.active.is_empty(),"terminal audio")
	else:
		boss.hp = 32
		boss._threshold()
		var before := boss.route.queries
		boss.route.seek_shelter(boss)
		print("SHELTER ",boss.route.shelter," queries ",boss.route.queries-before)
		check(boss.route.building==site.block,"nearest shelter")
		boss.global_position = boss.route.shelter
		p.global_position = boss.route.shelter+Vector3.LEFT*1.5
		check(boss.senses.observed(boss) and not boss.route.hidden(boss,2),"visible escape denied")
		boss.route._indoors = 1.43
		boss.route._screen = .16
		check(not boss.route.hidden(boss,.1) and boss.route._indoors==0,"visibility rechecked on completion tick")
		for part in boss.frame:
			boss.damage_component(part,1.0)
			check(boss.frame[part]==0,"independent fault "+part)
		check(boss.gear.drive.stream==boss.Gear.FAULT,"actuator failure cue")
		boss.tuning.extra_loot = 1
		boss.apply_damage(DamageInfo.melee(100,boss.eye_pos(),Vector3.LEFT,p))
		var grid := boss.corpse.grid
		check(Profile.tablet.guide.has("Eidolon Security / Overseer"),"security field guide entry")
		boss.die(DamageInfo.new())
		var ids := []
		for item in grid.stacks():
			var saved := ItemStack.from_dict(item.to_dict())
			check(saved.found_in_raid and saved.id==item.id,"serialized "+item.id)
			ids.append(saved.id)
			if saved.id=="helmet_overseer":
				check(saved.durability==120,"clean helmet")
		for id in ["rifle_parallax","eframe_mobility","helmet_overseer","overseer_orders","overseer_key","eframe_stabilizer"]:
			check(ids.count(id)==1,id+" once")
		check(ids.size()==6 and site.outcome=="dead","no armor or infinite ammo")
		var take: ItemStack = grid.stacks()[0]
		grid.remove(take)
		boss.die(DamageInfo.new())
		check(grid.stacks().size()==5,"no repeat loot")
		Profile.loadout.clear()
		check(Profile.loadout.add_auto(take),"take from corpse")
		for item in grid.stacks():
			check(grid.remove(item) and Profile.loadout.add_auto(item),"pickup "+item.id)
		check(EFrame.mobility(Profile.loadout)>1 and EFrame.for_loadout(Profile.loadout,boss.weapon_def).sway<1,"functional modules")
		var door := preload("res://scripts/world/whiteout/bulkhead.gd").new()
		for level in ["security","executive"]:
			door.required = level
			var key := door.credential(p)
			check(key!=null and key.id=="overseer_key","existing reader accepts "+level)
		door.free()
		var result := raid.build_result("extracted","Fixture")
		check(result.found.size()==ids.size(),"settle extraction")
		Profile.apply_raid_result(result)
		check(Profile.load_save(),"load isolated profile")
		var restored := Profile.loadout.all_stacks_flat().map(func(stack): return stack.id)
		for id in ids:
			check(restored.count(id)==1,"saved once "+id)
		print("PERF ",s.scans," scans ",s.queries," rays ",boss.route.queries," paths ",boss.route.query_usec," usec")
	site.deploy(raid)
	check(site.boss==null,"terminal raid")
	Profile.delete_save()
