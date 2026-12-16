extends Node
## Pursuit benchmark: one horde charges a stationary survivor on a flat
## navigable platform above Perimeter, then mobs it. Reports manager cost per
## physics tick by phase, engine physics time and frame time.
##
##   godot --path . --position -4000,-4000 --fixed-fps 60 res://tools/drifters/horde.tscn -- [count ...] [--seconds 12] [--fallback]
const Director := preload("res://scripts/ai/drifters/director.gd")
const Pop := preload("res://scripts/ai/drifters/population.gd")
const ORIGIN := Vector3(0,100,0)
const PHASES := ["spatial","senses","detail","steer","distant","walk","pose","other"]
var raid: Raid
var manager: Director
var camera: Camera3D
var failures := 0
## Diagnostic toggles applied to standard-tier bodies each tick.
var experiments: PackedStringArray = []
## Frame stage stamps: physics start, process start, draw start, draw end.
var stamps := [0,0,0,0]
var stage := PackedFloat64Array([0,0,0,0])
var staging := false
var around := PackedFloat64Array([0,0])

func _on_stage(k: int) -> void:
	var now := Time.get_ticks_usec()
	stamps[k] = now
	if not staging:
		return
	if k==1:
		stage[0] += now-stamps[0]
		if manager and manager.traced_start>=stamps[0]:
			around[0] += manager.traced_start-stamps[0]
			around[1] += now-manager.traced_end
	elif k==2:
		stage[1] += now-stamps[1]
	elif k==3:
		stage[2] += now-stamps[2]
	elif k==0 and stamps[3]:
		stage[3] += now-stamps[3]

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	if not OS.is_debug_build() or DisplayServer.get_name()=="headless":
		get_tree().quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var counts: Array[int] = []
	var seconds := 20.0
	var n := 0
	while n<args.size():
		if args[n]=="--seconds":
			seconds = float(args[n+1])
			n += 1
		elif args[n].is_valid_int():
			counts.append(int(args[n]))
		n += 1
	if counts.is_empty():
		counts = [250]
	Profile.save_path = "user://drift_horde_%d.json"%OS.get_process_id()
	Profile.new_profile()
	seed(7451)
	Game.settings.merge(Graphics.PRESETS.High,true)
	Game.settings.merge({"psx":false,"blocky_upscale":false,"upscaler":0},true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_physics_steps_per_frame = 1
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	print("HOST ",Engine.get_version_info().string," ",OS.get_processor_name()," ",RenderingServer.get_video_adapter_name()," ",get_window().size)
	raid = Raid.new()
	var c := Raid.roll_conditions(1,[],"perimeter")
	c.merge({"time":"day","weather":"clear","climate_forced":true},true)
	raid.setup(c)
	add_child(raid)
	while not raid.started:
		await get_tree().physics_frame
	raid.clear_scavengers()
	raid.clear_infected()
	raid.player.set_physics_process(false)
	raid.player.global_position = ORIGIN
	raid.player.velocity = Vector3.ZERO
	raid.player.condition.god_mode = true
	camera = Camera3D.new()
	add_child(camera)
	camera.fov = 75
	camera.global_position = ORIGIN+Vector3(0,1.62,4)
	camera.look_at(ORIGIN+Vector3(0,1.2,-40))
	camera.current = true
	_platform()
	get_tree().physics_frame.connect(_on_stage.bind(0))
	get_tree().process_frame.connect(_on_stage.bind(1))
	RenderingServer.frame_pre_draw.connect(_on_stage.bind(2))
	RenderingServer.frame_post_draw.connect(_on_stage.bind(3))
	for k in 3:
		await get_tree().physics_frame
	for a in args:
		if a.begins_with("--x-"):
			experiments.append(a.substr(4))
	if "--micro" in args:
		await micro()
	for count in counts:
		await trial(count,seconds,rid)
	raid.queue_free()
	await get_tree().process_frame
	Profile.delete_save()
	print("HORDE failures ",failures)
	get_tree().quit(1 if failures else 0)

## A 240 by 240 m slab with a matching two-triangle navigation region.
func _platform() -> void:
	var base := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = Vector3(240,1,240)
	shape.shape = block
	base.add_child(shape)
	base.position = ORIGIN-Vector3.UP*.5
	add_child(base)
	var mesh := NavigationMesh.new()
	var h := 118.0
	mesh.vertices = PackedVector3Array([Vector3(-h,0,-h),Vector3(h,0,-h),Vector3(h,0,h),Vector3(-h,0,h)])
	mesh.add_polygon(PackedInt32Array([0,1,2,3]))
	mesh.cell_size = .25
	var region := NavigationRegion3D.new()
	region.navigation_mesh = mesh
	region.position = ORIGIN
	add_child(region)

func trial(count: int, seconds: float, rid: RID) -> void:
	raid.conditions.drifter_count = count
	raid.conditions.drifter_seed = 89
	manager = Director.new()
	raid.drifters = manager
	raid.add_child(manager)
	manager.begin(raid)
	var p := manager.pop
	if p.id.size()!=count:
		printerr("FAIL initialized ",p.id.size()," of ",count)
		failures += 1
		return
	manager.frozen = true
	manager.routes.stop()
	manager.encounters.events.clear()
	for body in manager.proxies.values():
		manager.park(body)
	p.groups.clear()
	p.rng.seed = 89
	var g := p.new_group()
	# A loose crowd 22 to 60 m ahead of the camera, spread across 50 m.
	for i in count:
		p.group[i] = g.id
		g.members.append(i)
		var a := p.rng.randf_range(-.6,.6)
		var r := p.rng.randf_range(22,60)
		p.pos[i] = ORIGIN+Vector3(sin(a)*r,.02,-cos(a)*r)
		p.vel[i] = Vector3.ZERO
		p.lod[i] = Pop.Detail.ABSTRACT
		p.steer_at[i] = p.rng.randf()*.25
	p.reindex()
	g.mode = Pop.Mode.PURSUE
	p.signal_at(g,raid.player.global_position,1.0,raid.player.get_instance_id())
	g.reaction = -10
	manager._refresh_lod(true)
	manager.frozen = false
	manager.trace = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	manager.durations.clear()
	manager.mean = 0
	manager.high = 0
	manager.tick = 0
	manager.phases.fill(0)
	var ticks := int(seconds*Engine.physics_ticks_per_second)
	var segments := {"approach":[], "contact":[]}
	var phase_at := {}
	var frames := PackedFloat64Array()
	var late := PackedFloat64Array()
	var physics := 0.0
	var process := 0.0
	var cpu := 0.0
	var gpu := 0.0
	var tiers := [0,0,0,0]
	var peak := [0,0,0,0]
	var near := 0
	var last := Time.get_ticks_usec()
	var split := ticks/2
	stage.fill(0)
	around.fill(0)
	for t in ticks:
		await get_tree().physics_frame
		if experiments.size():
			_experiment()
		var now := Time.get_ticks_usec()
		frames.append((now-last)*.001)
		last = now
		physics += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000
		process += Performance.get_monitor(Performance.TIME_PROCESS)*1000
		if t>=split:
			late.append(frames[-1])
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		var cost := manager.durations[-1] if manager.durations.size() else 0.0
		segments["approach" if t<split else "contact"].append(cost)
		for k in 4:
			tiers[k] += manager._lod_counts[k]
			peak[k] = maxi(peak[k],manager._lod_counts[k])
		if t==split:
			phase_at = {"phases":manager.phases.duplicate()}
			staging = true
	var close := 0
	for i in count:
		if p.group[i] and p.pos[i].distance_to(ORIGIN)<6:
			close += 1
	var result := {"total":count,"alive":count-p.dead,"ticks":ticks,"within_6m":close,"conserved":p.conserved()}
	for key in segments:
		var arr := PackedFloat64Array(segments[key])
		var sorted := arr.duplicate()
		sorted.sort()
		var sum := 0.0
		for v in arr:
			sum += v
		result[key] = {"mean_ms":sum/maxi(1,arr.size())*.001,"p95_ms":sorted[floori((sorted.size()-1)*.95)]*.001,"max_ms":sorted[-1]*.001}
	var breakdown := {}
	var contact_phase := {}
	for k in PHASES.size():
		breakdown[PHASES[k]] = snappedf(manager.phases[k]/ticks*.001,.001)
		contact_phase[PHASES[k]] = snappedf((manager.phases[k]-phase_at.phases[k])/(ticks-split-1)*.001,.001)
	staging = false
	var stages := {}
	for k in 4:
		stages[["physics","process","draw","idle"][k]] = snappedf(stage[k]/(ticks-split)*.001,.01)
	stages.before_manager = snappedf(around[0]/(ticks-split)*.001,.01)
	stages.after_manager = snappedf(around[1]/(ticks-split)*.001,.01)
	result.contact_stage_ms = stages
	frames.sort()
	late.sort()
	result.merge({
		"contact_frame_ms":{"mean":_mean(late),"p95":late[floori((late.size()-1)*.95)],"p99":late[floori((late.size()-1)*.99)]},
		"phase_ms":breakdown,
		"contact_phase_ms":contact_phase,
		"frame_ms":{"mean":_mean(frames),"p95":frames[floori((frames.size()-1)*.95)],"p99":frames[floori((frames.size()-1)*.99)]},
		"engine_physics_ms":physics/ticks,
		"engine_process_ms":process/ticks,
		"render_cpu_ms":cpu/ticks,
		"gpu_ms":gpu/ticks,
		"tiers_mean":tiers.map(func(v):return snappedf(float(v)/ticks,.1)),
		"tiers_peak":peak,
		"rays_per_tick":float(manager.encounters.rays)/ticks,
		"sweeps":manager.movement_sweeps,
		"misses":manager.misses,
		"overloaded":manager.overloaded,
	})
	print("HORDE ",JSON.stringify(result))
	if not p.conserved():
		failures += 1
	raid.clear_infected()
	await get_tree().physics_frame

## Per-call cost of the body operations a standard-tier member repeats.
func micro() -> void:
	raid.conditions.drifter_count = 60
	raid.conditions.drifter_seed = 89
	manager = Director.new()
	raid.drifters = manager
	raid.add_child(manager)
	manager.begin(raid)
	manager.frozen = true
	var p := manager.pop
	var bodies := []
	for i in 40:
		p.pos[i] = ORIGIN+Vector3(i%8*2.0,0,-20-floori(i/8.0)*2.0)
		p.vel[i] = Vector3(0,0,1.1)
		p.lod[i] = Pop.Detail.STANDARD
		if manager.proxies.has(i):
			manager.park(manager.proxies[i])
		bodies.append(manager.materialize(i))
	await get_tree().physics_frame
	var report := {}
	var kinds := {}
	for node in bodies[0].find_children("*","",true,false):
		var key: String = node.get_class()
		if node is CollisionObject3D or node is VisualInstance3D:
			key += "(notify)"
		kinds[key] = kinds.get(key,0)+1
	report.nodes = kinds
	report.bones = bodies[0].driver.skeleton.get_bone_count() if bodies[0].driver else 0
	var reps := 20
	var t0 := Time.get_ticks_usec()
	for r in reps:
		for b in bodies:
			b._animate(.083)
	report.animate_us = float(Time.get_ticks_usec()-t0)/(reps*bodies.size())
	t0 = Time.get_ticks_usec()
	for r in reps:
		for b in bodies:
			b.driver.update_pose()
	report.skin_us = float(Time.get_ticks_usec()-t0)/(reps*bodies.size())
	t0 = Time.get_ticks_usec()
	for r in reps:
		for b in bodies:
			b._pose_override(.083)
	report.override_us = float(Time.get_ticks_usec()-t0)/(reps*bodies.size())
	t0 = Time.get_ticks_usec()
	for r in reps:
		for b in bodies:
			b.global_position += Vector3(0,0,.01)
	report.move_us = float(Time.get_ticks_usec()-t0)/(reps*bodies.size())
	t0 = Time.get_ticks_usec()
	for r in reps:
		for b in bodies:
			b.rig.rotation.y += .01
	report.turn_us = float(Time.get_ticks_usec()-t0)/(reps*bodies.size())
	if raid.scav_director:
		t0 = Time.get_ticks_usec()
		for r in reps:
			raid.scav_director._sync_actors(1.0/60)
		report.scav_sync_per_actor_us = float(Time.get_ticks_usec()-t0)/(reps*raid.infected.size())
	# Same, with the hit zones out of the physics space.
	for b in bodies:
		for h in b.hitboxes:
			h.process_mode = Node.PROCESS_MODE_DISABLED
	t0 = Time.get_ticks_usec()
	for r in reps:
		for b in bodies:
			b._animate(.083)
	report.animate_no_zones_us = float(Time.get_ticks_usec()-t0)/(reps*bodies.size())
	t0 = Time.get_ticks_usec()
	for r in reps:
		for b in bodies:
			b.global_position += Vector3(0,0,.01)
	report.move_no_zones_us = float(Time.get_ticks_usec()-t0)/(reps*bodies.size())
	for b in bodies:
		for h in b.hitboxes:
			h.process_mode = Node.PROCESS_MODE_INHERIT
	print("MICRO ",JSON.stringify(report))
	raid.clear_infected()
	await get_tree().physics_frame

func _experiment() -> void:
	for i in manager.proxies:
		var body = manager.proxies[i]
		if manager.pop.lod[i]!=Pop.Detail.STANDARD or body is Director.Distant:
			continue
		if "zones" in experiments and body.hitboxes[0].process_mode!=Node.PROCESS_MODE_DISABLED:
			for h in body.hitboxes:
				h.process_mode = Node.PROCESS_MODE_DISABLED
		if "capsule" in experiments:
			body.collision_layer = 0
		if "shadow" in experiments:
			for m in body.meshes:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if "pose" in experiments:
			body.anim_time = -1.0e9

func _mean(values: PackedFloat64Array) -> float:
	var s := 0.0
	for v in values:
		s += v
	return s/maxi(1,values.size())
