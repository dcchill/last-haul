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

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := args[0] if args.size() else "live"
	Profile.save_path = "user://human_review_%s.json" % OS.get_process_id()
	Profile.new_profile()
	if mode=="hub":
		arena.free()
		camera.free()
		add_child(preload("res://scripts/world/bunker_hub.gd").new())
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
		get_tree().quit()
		return
	if mode == "audit":
		audit()
		get_tree().quit()
		return
	camera.look_at_from_position(Vector3(-1,1,36.3),Vector3(0,1,40))
	for i in 3:
		spawn(i,true)
	arena.player.intent_override.move = Vector2.UP
	if mode=="metrics":
		for n in 480:
			frame=n
			route=n/120
			advance(n%120)
		print("METRICS ",JSON.stringify({"worst":worst,"grip_mm":grips,"plant_mm":support_error,"slip_mm_tick":slip,"shin_mm":stretch,"max_step_mm":jumps,"contacts":sample_count}))
		get_tree().quit()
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
	var filming := mode == "film"
	if filming:
		folder = args[1]
		DirAccess.make_dir_recursive_absolute(folder)
	while is_inside_tree():
		await get_tree().physics_frame
		if filming:
			route = mini(5,frame / 120)
		advance(frame%120)
		await RenderingServer.frame_post_draw
		if filming:
			get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [folder,frame],.94)
			if frame == 719:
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
	var v: Vector3 = [Vector3.FORWARD*1.4,Vector3.RIGHT*1.3,Vector3.FORWARD*3.4,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO][route]
	for i in actors.size():
		var m := actors[i]
		var root: Node3D = m.get_parent()
		if frame==0:
			root.position = Vector3((i-1)*1.45,0,40)
		root.position += v*DT
		if route==3:
			root.rotation.y = smoothstep(12,65,tick)*1.8
			if tick in range(65,91):
				m.set_crouch((tick-65)/25.0)
		m.animate(DT,v.length(),Vector3.FORWARD if route in [1,3] else Vector3.ZERO)
		if route<4:
			measure(m,tick)
	var target: Vector3 = actors[1].global_position + Vector3.UP*.97
	var eye: Vector3 = [Vector3(-1,.15,-3.7),Vector3(0,.15,-3.7),Vector3(2.95,-.2,-1.2),Vector3(0,.18,3.9),Vector3(2.88,.06,0),Vector3.ZERO][route]
	if route == 2:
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
			if n%180>40:
				offset = Vector3(-direction*.64,.1,-.32)
			camera.look_at_from_position(center+offset,center)
		elif n%180==95:
			if p.vehicle_view:
				p.vehicle_view.camera.make_current()
			if p.aircraft_view:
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
