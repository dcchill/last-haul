extends Node3D
## Drive the real pose paths on a private profile in the existing movement range.
const LOOKS := ["hunter","redline_field","redline_heavy","redline_recon","collector","overseer"]
const DT := 1.0/60
var arena := DPMArena.new()
var camera := Camera3D.new()
var actors: Array[ScavModel] = []
var folder := ""
var route := 0
var frame := 0
var last := {}
var slip := {}
var stretch := {}
var jumps := {}
var sample_count := {}
var support_error := {}
var grips := {}
var last_lock := {}
var worst := {}
const Overlay := preload("res://tools/human/overlay.gd")
var overlay: Overlay
var selected := 1
var free_player := false
var reload_t := -1.0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := args[0] if args.size() else "live"
	Profile.save_path = "user://human_review_%s.json" % OS.get_process_id()
	Profile.new_profile()
	if mode=="region":
		arena.free()
		camera.free()
		if args.size()<3 or args[2] not in Raid.ZONE_STATES:
			printerr("Expected a capture directory and a registered zone id")
			get_tree().quit(1)
			return
		folder = args[1]
		DirAccess.make_dir_recursive_absolute(folder)
		await regional(args[2])
		return
	if mode in ["hub","indoor"]:
		arena.free()
		camera.free()
		var hub := preload("res://scripts/world/bunker_hub.gd").new()
		add_child(hub)
		if mode=="indoor" and args.size()>1:
			folder = args[1]
			DirAccess.make_dir_recursive_absolute(folder)
			await indoor(hub)
			get_tree().quit()
		return
	arena.spawn_player = mode != "bench"
	add_child(arena)
	add_child(camera)
	camera.cull_mask &= ~PlayerBody.FP_ONLY_LAYER
	camera.fov = 43
	camera.make_current()
	if mode == "bench":
		await benchmark()
		get_tree().quit()
		return
	arena.player.intent_override = DPMIntent.new()
	arena.player.position = Vector3(-13,.02,46)
	for i in 3:
		await get_tree().physics_frame
	if mode in ["seats","terrain","contact"]:
		if args.size()<2:
			printerr("Pass an absolute private output directory")
			get_tree().quit(1)
			return
		folder = args[1]
		DirAccess.make_dir_recursive_absolute(folder)
		if mode=="seats":
			await seats()
		elif mode=="terrain":
			await terrain_test()
		else:
			await contact_test(true)
		get_tree().quit(1 if failures else 0)
		return
	if mode == "audit":
		audit()
		get_tree().quit()
		return
	camera.look_at_from_position(Vector3(-1,1,36.3),Vector3(0,1,40))
	for i in 3:
		spawn(i,true)
	arena.player.intent_override.move = Vector2.UP
	if mode in ["check","metrics"]:
		for n in 480:
			frame=n
			route=n/120
			advance(n%120)
		print("METRICS ",JSON.stringify({"worst":worst,"grip_mm":grips,"plant_mm":support_error,"slip_mm_tick":slip,"shin_mm":stretch,"max_step_mm":jumps,"contacts":sample_count}))
		if mode=="check":
			check_routes()
			await contact_test(false)
			print("CHECKS ",checked," failures ",failures)
		get_tree().quit(1 if failures else 0)
		return
	if mode=="fall":
		folder = args[1]
		DirAccess.make_dir_recursive_absolute(folder)
		for n in 330:
			await get_tree().physics_frame
			frame = n
			if n<40:
				advance(n)
			if n==40:
				camera.look_at_from_position(Vector3(2,2.6,35),Vector3(0,.8,40))
				for m in actors:
					m._weapon.queue_free()
					var fallback := Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3.UP*.16)
					preload("res://scripts/human/fall.gd").new().begin(m,fallback,Vector3.FORWARD*.28,Vector3.BACK*1.6)
			if n%10==0:
				for m in actors:
					var hips := m.skeleton.global_transform*m.skeleton.get_bone_global_pose(m.rig.index.Hips)
					print("FALL ",n," ",m.kind," ",hips.origin)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [folder,n],.93)
		get_tree().quit()
		return
	var filming := mode == "film" or mode=="debug"
	if mode in ["live","debug"]:
		var layer := CanvasLayer.new()
		add_child(layer)
		overlay = Overlay.new()
		layer.add_child(overlay)
		overlay.subject = actors[selected]
		arena.player.intent_override.move = Vector2.ZERO
	if filming:
		folder = args[1]
		DirAccess.make_dir_recursive_absolute(folder)
	while is_inside_tree():
		await get_tree().physics_frame
		if free_player:
			continue
		if mode=="film":
			route = mini(5,frame / 120)
		elif frame>=240 and route in [0,1,2,3,7]:
			reset_route(route)
		advance(frame%120)
		await RenderingServer.frame_post_draw
		if filming:
			get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [folder,frame],.94)
			if frame == 719 or mode=="debug" and frame==89:
				print("METRICS ",JSON.stringify({"worst":worst,"grip_mm":grips,"plant_mm":support_error,"slip_mm_tick":slip,"shin_mm":stretch,"max_step_mm":jumps,"contacts":sample_count}))
				get_tree().quit()
				return
		frame += 1

func spawn(index: int, armed: bool) -> ScavModel:
	var root := Node3D.new()
	add_child(root)
	var actor := ScavModel.create(LOOKS[index%LOOKS.size()])
	root.add_child(actor)
	actors.append(actor)
	if armed:
		var stack := ItemStack.create("rifle_ak47")
		var gun := WeaponModels.build_stack(stack)
		root.add_child(gun)
		actor.hold(gun,stack)
	return actor

func audit() -> void:
	print("TRAVEL ",preload("res://assets/survivor/anim/travel.res").get_animation_list())
	for i in LOOKS.size():
		var actor := spawn(i,false)
		var s := actor.skeleton
		var bones := {}
		for j in s.get_bone_count():
			var id := String(s.get_bone_name(j))
			bones[id] = str(actor._rest_pos(id))
		print(actor.kind," ",bones if i==0 else [bones.Hips,bones["UpperLeg.L"],bones["LowerLeg.L"],bones["Foot.L"],bones.Head])
		
func advance(tick: int) -> void:
	var v: Vector3 = [Vector3.FORWARD*1.4,Vector3.RIGHT*1.3,Vector3.FORWARD*3.4,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.BACK*1.18][route]
	var start := Time.get_ticks_usec()
	if reload_t>=0:
		reload_t += DT*.5
		if reload_t>1:
			reload_t = -1
	for i in actors.size():
		var m := actors[i]
		var root: Node3D = m.get_parent()
		if frame==0:
			root.position = Vector3((i-1)*1.45,0,40)
			root.rotation.y = 0
			m.motion.reset()
			m.set_crouch(0)
		root.position += v*DT
		if route==3:
			root.rotation.y = smoothstep(12,65,tick)*1.8
			if tick in range(65,91):
				m.set_crouch((tick-65)/25.0)
		m.animate(DT,v.length(),Vector3.FORWARD if route in [1,3] else Vector3.ZERO,reload_t)
		if route<4 and not overlay:
			measure(m,tick)
	if overlay:
		overlay.pose_us = Time.get_ticks_usec()-start
		overlay.desired = v
	var target: Vector3 = actors[selected].global_position + Vector3.UP*.97
	var eye: Vector3 = [Vector3(-1,.15,-3.7),Vector3(0,.15,-3.7),Vector3(2.95,-.2,-1.2),Vector3(0,.18,3.9),Vector3(2.88,.06,0),Vector3.ZERO,Vector3(-.68,.25,-2.84),Vector3(-2.7,.19,-2.7)][route]
	if route == 2 and not overlay:
		target = actors[2].global_position + Vector3.UP*.95
	if route == 4:
		target = arena.player.global_position + Vector3.UP*.98
	if route == 5:
		if arena.player.view.third_person:
			arena.player.view.set_third_person(false)
		arena.player.camera.make_current()
	else:
		camera.make_current()
		camera.look_at_from_position(target+eye,target)

func measure(m: ScavModel, tick: int) -> void:
	var key := str(route)
	for side in ["L","R"]:
		var id: String = m.kind+side
		var s := m.skeleton
		var foot := (m._to_body*s.get_bone_global_pose(s.find_bone("Foot."+side))).origin
		var knee := (m._to_body*s.get_bone_global_pose(s.find_bone("LowerLeg."+side))).origin
		var rest := m._rest_pos("Foot."+side)
		var shin := rest.distance_to(m._rest_pos("LowerLeg."+side))
		stretch[key] = maxf(stretch.get(key,0),1000*absf(shin-foot.distance_to(knee)))
		var point := m.global_transform*foot
		var index := 0 if side=="L" else 1
		if m.motion.contact[index]:
			if not last_lock.has(id):
				last_lock[id] = point
			var drift: Vector3 = point-last_lock[id]
			support_error[key] = maxf(support_error.get(key,0),1000*Vector2(drift.x,drift.z).length())
		else:
			last_lock.erase(id)
		var target := m._weapon.transform*(m._grip_l if index==0 else m._grip_r)
		grips[id] = maxf(grips.get(id,0),1000*m.palm_position(side).distance_to(target))
		if tick>0:
			var step: Vector3 = point-last[id]
			if step.length()*1000>jumps.get(key,0):
				worst[key] = [id,frame,str(step)]
			jumps[key] = maxf(jumps.get(key,0),1000*step.length())
			if foot.y-rest.y < .008 and last[id].y-rest.y < .008:
				slip[key] = slip.get(key,0.0)+1000*Vector2(step.x,step.z).length()
				sample_count[key] = sample_count.get(key,0)+1
		last[id] = point

func benchmark() -> void:
	camera.look_at_from_position(Vector3(0,1.6,44),Vector3(0,1,25))
	var viewport := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport,true)
	for count in [1,10,25,50,100,125]:
		while actors.size()<mini(count,100):
			var i := actors.size()
			var m := spawn(i%4,false)
			m.get_parent().position = Vector3(((i+5)%10-5)*2,0,39-5.4*(i/10))
		if count==125:
			for i in 25:
				var rig := InfectedModels.build("runner")
				add_child(rig)
				rig.position = Vector3(i%5-2,0,29-i/5)
		var rows := {"frame":[],"pose":[],"gpu":[],"render_cpu":[]}
		var previous := Time.get_ticks_usec()
		for n in 210:
			await get_tree().physics_frame
			var start := Time.get_ticks_usec()
			for m in actors:
				m.get_parent().position.z -= DT*1.4
				m.animate(DT,1.4,Vector3.ZERO)
			var elapsed := Time.get_ticks_usec()-start
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			if n>=60:
				rows.frame.append((now-previous)*.001)
				rows.pose.append(elapsed*.001)
				rows.gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
				rows.render_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport))
			previous=now
		var result := {"count":count,"static_mb":OS.get_static_memory_usage()/1048576,"vram_mb":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576,"calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}
		for key in rows:
			var series: Array = rows[key]
			series.sort()
			result[key]=[series.reduce(func(a,b): return a+b,0.0)/series.size(),series[142],series[148],series.back()]
		print("BENCH ",JSON.stringify(result))

func capture(n: int) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [folder,n],.94)

func seats() -> void:
	var p := arena.player
	var car := Vehicle.create("suv_utility")
	var air := Aircraft.create("kestrel")
	car.position = Vector3(0,.02,40)
	air.position = Vector3(14,.02,40)
	add_child(car)
	add_child(air)
	for n in 360:
		await get_tree().physics_frame
		if n==10:
			p.board(car)
		if n==162:
			p.leave_vehicle(true)
		if n==180:
			p.board_aircraft(air)
		if n==344:
			p.leave_aircraft(true)
		var carrier: Node3D = car if n<180 else air
		var direction := -1 if n<180 else 1
		var center := carrier.to_global(Vector3(direction*.38,1.28 if n<180 else 1.46,-.18 if n<180 else -.94))
		if n%180<95 or n%180>157:
			camera.make_current()
			var offset := Vector3(direction*1.95,0,-.35)
			if n%180>40 and n%180<80:
				offset = Vector3(-direction*.8,.16,-.25)
			if n%180>=80:
				offset = Vector3(.1,1.1,-2.75)
			camera.look_at_from_position(center+offset,center)
		elif n%180==95:
			if p.vehicle_view:
				p.vehicle_view.third_person = false
				p.vehicle_view.camera.make_current()
			if p.aircraft_view:
				p.aircraft_view.third_person = false
				p.aircraft_view.camera.make_current()
		if n in [32,210]:
			var pose := p.body.seat_pose
			if pose.skin:
				var skin := pose.skin
				for key in ["Head","Hips","RightHand","LeftHand","LeftFoot","LeftLeg"]:
					var at := skin.skeleton.global_transform*skin.skeleton.get_bone_global_pose(skin.skeleton.find_bone(key))
					print("SEAT ",p.seat_id," ",key," ",carrier.to_local(at.origin))
				if car.model._steering:
					print("WHEEL ",car.to_local(car.model._steering.global_position))
				print("WRISTS ",pose.joints.wrist_r," ",pose.joints.wrist_l)
			else:
				printerr("NO OCCUPANT ",p.seat_id)
		await capture(n)

var failures := 0
var checked := 0

func verify(ok: bool, reason: String) -> void:
	checked += 1
	if not ok:
		failures += 1
		printerr("FAIL ",reason)

func check_routes() -> void:
	for key in ["0","1","2","3"]:
		verify(support_error[key]<5,"locked ankle excursion "+key)
		verify(sample_count[key]>100 and slip[key]/sample_count[key]<2,"low ankle travel "+key)
		verify(stretch[key]<.5,"shin length "+key)
		verify(jumps[key]<(135 if key=="2" else 95),"single tick foot displacement "+key)
	for key in grips:
		verify(grips[key]<10,"AK palm "+key)
	for i in range(actors.size(),LOOKS.size()):
		spawn(i,false)
	for m in actors:
		verify(m.rig.chains.size()==5 and m.rig.lengths.size()==4,"bind "+m.kind)
		verify(m.skeleton.get_bone_global_pose(m.rig.index.Head).is_finite(),"finite "+m.kind)
	var invalid := Skeleton3D.new()
	var rig := preload("res://scripts/human/rig.gd").new()
	verify(not rig.bind(invalid,Transform3D.IDENTITY),"absent joints")
	verify(not rig.bind(actors[0].skeleton,Transform3D(Basis.from_scale(Vector3(1,2,1)),Vector3.ZERO)),"distorted scale")
	invalid.free()
	var model := actors[0]
	var node: Node3D = model.get_parent()
	var policy := preload("res://scripts/human/schedule.gd").new()
	camera.fov = 70
	camera.look_at_from_position(Vector3(0,1,10),Vector3.UP)
	for level in 5:
		node.position = Vector3(0,0,10-[3,16,32,60,-50][level])
		var count := policy.updates
		for tick in 120:
			policy.take(model,DT)
		var expected: int = [120,60,30,15,0][level]
		verify(policy.level==level and absi(policy.updates-count-expected)<8,"LOD "+str(level))
	node.position.z = -9
	verify(policy.take(model,DT,true)>0 and policy.level==0,"interaction priority")
	var a := preload("res://scripts/human/expression.gd").new()
	var b := preload("res://scripts/human/expression.gd").new()
	a.configure("jcc_north",123)
	b.configure("jcc_south",123)
	verify(a.identity=="jcc" and a.traits==b.traits and a.tempo==b.tempo,"stable personal traits")
	a.hit(Vector3.RIGHT,35)
	a.update(DT,model,true,Vector3.ZERO,true)
	verify(a.impact.x>0,"hit onset")
	for n in 120:
		a.update(DT,model,true,Vector3.ZERO,true)
	verify(a.impact.length()<.0001,"impulse recovery")

func contact_test(record: bool) -> void:
	var door := Door.new()
	door.setup(.8,2.2)
	door.position = Vector3(39.6,0,26)
	add_child(door)
	var m := spawn(0,false)
	var root: Node3D = m.get_parent()
	root.position = Vector3(40.24,0,26.39)
	camera.look_at_from_position(Vector3(38.7,1.26,27.5),Vector3(40.36,1.19,26.23))
	var anchor := Transform3D(Basis.IDENTITY,Vector3(.7,1,.045))
	await get_tree().physics_frame
	var claim := m.interaction
	verify(not claim.reserve(m,door.panel,anchor,"drink",1),"unsupported action")
	root.rotation.y = PI
	verify(not claim.reserve(m,door.panel,anchor,"open",1),"behind")
	root.rotation.y = -.58
	root.position.z += 1
	verify(not claim.reserve(m,door.panel,anchor,"open",1),"unreachable")
	root.position.z -= 1
	var obstruction := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(.2,.45,.06)
	obstruction.add_child(shape)
	obstruction.position = Vector3(40.27,1,26.23)
	add_child(obstruction)
	await get_tree().physics_frame
	verify(not claim.reserve(m,door.panel,anchor,"open",1),"blocked")
	obstruction.free()
	await get_tree().physics_frame
	var other := preload("res://scripts/human/interaction.gd").new()
	print("APPROACH ",m.to_local(door.panel.to_global(anchor.origin)), " reachable ",claim.reachable(m,door.panel.global_transform*anchor,"open")," clearance ",claim.clear(m,door.panel,door.panel.to_global(anchor.origin),.105))
	verify(claim.reserve(m,door.panel,anchor,"open",1),"handle accessible")
	verify(not other.reserve(m,door.panel,anchor,"open",1),"exclusive reservation")
	m.animate(DT,0,Vector3.FORWARD)
	verify(other.reserve(m,door.panel,anchor,"open",.1),"combat cancels")
	other.tick(.12,false)
	verify(claim.reserve(m,door.panel,anchor,"open",1.2),"claim expires")
	for n in 120:
		await get_tree().physics_frame
		if n==12 and record:
			camera.look_at_from_position(Vector3(39.59,1.22,26.29),Vector3(40.27,1.1,26.16))
		if n==40:
			door.force_open(m.global_position)
		if n==63 and record:
			camera.look_at_from_position(Vector3(40,1.5,24.7),Vector3(40.24,1.32,26.39))
		if n==78:
			m.expression.hit(Vector3.RIGHT,30)
		m.animate(DT,0,Vector3.ZERO)
		if n==35:
			var error := m.to_global(m.palm_position("L")).distance_to(door.panel.to_global(anchor.origin))
			print("HANDLE mm ",error*1000)
			verify(claim.weight==1 and error<.015,"handle alignment")
		if record:
			await capture(n)
	verify(claim.weight==0 and not door.panel.has_meta(claim.CLAIM),"released")
	door.free()

func terrain_test() -> void:
	var m := spawn(1,true)
	var root: Node3D = m.get_parent()
	for n in 540:
		await get_tree().physics_frame
		var leg := n/180
		var tick := n%180
		var start: Vector3 = [Vector3(0,0,24.6),Vector3(20,0,27.62),Vector3(50,0,28)][leg]
		var v := 1.08 if leg==1 else 1.62
		var p := start+Vector3.FORWARD*(tick*DT*v)
		var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*3,p+Vector3.DOWN,DPMEnv.WORLD_AND_DOORS)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		p.y = hit.position.y
		root.position = p
		camera.look_at_from_position(p+Vector3(2.98,1.14,-.6),p+Vector3.UP*.91)
		m.animate(DT,v,Vector3.ZERO)
		if n%10==0:
			print("TERRAIN ",n," ",p.y," ",m.motion.pelvis.y," ",m.motion._height," ",m.motion.contact)
		await capture(n)

func indoor(hub: Node3D) -> void:
	var p: Player = hub.player
	p.intent_override = DPMIntent.new()
	for n in 310:
		await get_tree().physics_frame
		if n==8:
			p.intent_override.move = Vector2.UP
		if n==40:
			print("TABLET ",hub.inventory_ui.open("Inventory"))
		if n==127:
			hub.inventory_ui._set_open(false)
		if n==160 and hub.shopkeepers.size():
			p.intent_override.move = Vector2.ZERO
			var staff: ScavModel = hub.shopkeepers[0]
			var eye := staff.to_global(Vector3(0,1.54,-1.72))
			var cam := Camera3D.new()
			add_child(cam)
			cam.make_current()
			cam.look_at_from_position(eye,staff.to_global(Vector3(0,1.2,0)))
		await capture(n)

func reset_route(id: int) -> void:
	free_player = false
	route = id
	arena.player.intent_override = DPMIntent.new()
	arena.player.position = Vector3(-13,.02,46)
	if id in [4,5]:
		arena.player.intent_override.move = Vector2.UP
	frame = 0

func _unhandled_key_input(event: InputEvent) -> void:
	if not overlay or not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.keycode
	if key>=KEY_1 and key<=KEY_8:
		reset_route(key-KEY_1)
	match key:
		KEY_0:
			reset_route(0)
		KEY_9:
			free_player = true
			arena.player.intent_override = null
			arena.player.camera.make_current()
		KEY_N:
			var m := spawn(actors.size(),actors.size()%2==0)
			m.get_parent().position = actors[selected].global_position+Vector3.RIGHT*1.45
			selected = actors.size()-1
			overlay.subject = m
		KEY_TAB:
			selected = (selected+1)%actors.size()
			overlay.subject = actors[selected]
		KEY_L:
			var sun := arena.get_child(0) as DirectionalLight3D
			sun.light_energy = .18 if sun.light_energy>.3 else 1
			sun.rotation_degrees.x = -12 if sun.light_energy<.3 else -55
		KEY_B:
			overlay.skeleton = not overlay.skeleton
		KEY_I:
			actors[selected].expression.hit(Vector3.RIGHT,36)
		KEY_R:
			reload_t = 0
		KEY_H:
			overlay.show_help = not overlay.show_help
		KEY_F1:
			overlay.visible = not overlay.visible

func regional(zone: String) -> void:
	var raid := Raid.new()
	var conditions := Raid.roll_conditions(13,[],zone)
	conditions.merge({"population":"none","world_events":false,"time":"day"},true)
	if zone=="whiteout":
		for roll in range(13,113):
			var snow := Raid.roll_conditions(roll,[],zone)
			if snow.climate.bands[0][1]==2 and snow.time=="day":
				conditions = snow
				break
		conditions.merge({"population":"none","world_events":false,"whiteout_clear":true},true)
	raid.staged = true
	print("REGION ",zone," ",conditions.seed," ",conditions.insertion)
	raid.setup(conditions)
	add_child(raid)
	var deadline := Time.get_ticks_msec()+180000
	while not raid.started and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	if not raid.started:
		get_tree().quit(2)
		return
	var p := raid.player
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	p.intent_override = DPMIntent.new()
	p.view.set_third_person(true)
	var initial := p.global_position
	var angle := p._yaw
	for n in 180:
		await get_tree().physics_frame
		if n==10:
			p.intent_override.move = Vector2.UP
		if n>=100 and n<=136:
			p._yaw = angle+smoothstep(100,136,n)*1.65
		if n==139:
			p.view.set_third_person(false)
		if n==170:
			p.intent_override.move = Vector2.ZERO
		if n%30==0:
			print("ROUTE ",n," ",p.global_position," floor ",p.is_on_floor()," grade ",p.dpm.state.ground_normal," third ",p.view.third_person)
		await capture(n)
	var distance := p.global_position.distance_to(initial)
	print("DISTANCE ",distance)
	get_tree().quit(0 if distance>1 else 3)
