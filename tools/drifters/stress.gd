extends Node
## Render diagnostic only. Elevate the camera and floor above Perimeter so
## occluding trees and POI variation cannot change the frustum count.
const Director := preload("res://scripts/ai/drifters/director.gd")
const Pop := preload("res://scripts/ai/drifters/population.gd")
const MATRIX := {100:[10,50,100],250:[25,100,250],500:[50,150,300,500],1000:[50,150,300,500,1000]}
const SAMPLES := 100
const ORIGIN := Vector3(0,100,0)
var raid: Raid
var manager: Director
var camera: Camera3D
var failures := 0

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	if not OS.is_debug_build() or DisplayServer.get_name()=="headless":
		get_tree().quit(2)
		return
	Profile.save_path = "user://drift_stress_%d.json"%OS.get_process_id()
	Profile.new_profile()
	seed(7451)
	get_window().position = Vector2i(-5000,-5000)
	Game.settings.merge(Graphics.PRESETS.High,true)
	Game.settings.merge({"psx":false,"blocky_upscale":false,"upscaler":0},true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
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
	camera.global_position = ORIGIN+Vector3.UP*16
	camera.look_at(ORIGIN+Vector3.FORWARD*86)
	camera.current = true
	var base := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = Vector3(240,1,600)
	shape.shape = block
	base.add_child(shape)
	base.position = ORIGIN-Vector3.UP*.5
	add_child(base)
	await get_tree().physics_frame
	for count: int in MATRIX:
		raid.conditions.drifter_count = count
		manager = Director.new()
		raid.drifters = manager
		raid.add_child(manager)
		manager.begin(raid)
		manager.frozen = true
		if manager.pop.id.size()!=count:
			failures += 1
		else:
			for target: int in MATRIX[count]:
				for repeat in 2:
					await sample(count,target,repeat,rid)
		raid.clear_infected()
		await get_tree().physics_frame
	raid.queue_free()
	await get_tree().process_frame
	Profile.delete_save()
	print("STRESS failures ",failures)
	get_tree().quit(1 if failures else 0)

func arrange(count: int, target: int) -> void:
	var p := manager.pop
	manager.routes.stop()
	manager.encounters.events.clear()
	p.groups.clear()
	p.now = 0
	p.rng.seed = 89
	# Use two complete groups on a straight test corridor. No warp occurs
	# during a sample. Every trial starts with the same ID and appearance.
	for span in [[0,target,-72],[target,count,185]]:
		if span[0]==span[1]:
			continue
		var g := p.new_group()
		var width := ceili(sqrt(span[1]-span[0])*1.3)
		for i in range(span[0],span[1]):
			var n: int = i-span[0]
			p.group[i] = g.id
			g.members.append(i)
			p.pos[i] = ORIGIN+Vector3((n%width-width*.5)*1.45,.02,span[2]-floori(float(n)/width)*1.45)
			p.heading[i] = 0
			p.vel[i] = Vector3.ZERO
			p.steer_at[i] = p.rng.randf()*.25
			p.burst_ready[i] = 5
	p.reindex()
	for g: Pop.Horde in p.groups.values():
		g.redirect(g.center+Vector3.BACK*38)
		g.route = PackedVector3Array([g.center,g.goal])
		g.cursor = 1
	manager._refresh_lod(true)
	for body in manager.proxies.values():
		if body is Director.Distant:
			body.remaining = 0
			body.destination = p.pos[body.slot]

func sample(count: int, target: int, repeat: int, rid: RID) -> void:
	var start := Time.get_ticks_usec()
	var misses := manager.misses
	arrange(count,target)
	var setup := (Time.get_ticks_usec()-start)*.001
	for i in 30:
		manager.step = true
		await RenderingServer.frame_post_draw
	manager.durations.clear()
	manager.mean = 0
	manager.high = 0
	manager.tick = 0
	manager.motion.fill(0)
	manager.encounters.rays = 0
	var stats := {"total":count,"requested_visible":target,"repeat":repeat,"setup_ms":setup,"pool_growth":manager.misses-misses,"objects":Performance.get_monitor(Performance.OBJECT_COUNT)}
	var samples := PackedFloat64Array()
	var total := 0.0
	var cpu := 0.0
	var gpu := 0.0
	var physics := 0.0
	var last := Time.get_ticks_usec()
	for i in SAMPLES:
		manager.step = true
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var ms := (now-last)*.001
		samples.append(ms)
		last = now
		total += ms
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		physics += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000
	samples.sort()
	var visible := 0
	for i in manager.proxies:
		if camera.is_position_in_frustum(manager.pop.pos[i]+Vector3.UP):
			visible += 1
	if visible!=target or not manager.pop.conserved() or manager.pop.id.size()!=count:
		failures += 1
	stats.merge({"visible":visible,"ms":total/SAMPLES,"median":samples[49],"p95":samples[94],"p99":samples[98],"low1":1000/samples[-1],"cpu":cpu/SAMPLES,"gpu":gpu/SAMPLES,"physics":physics/SAMPLES,"calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"prims":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"ram":OS.get_static_memory_usage(),"vram":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),"textures":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),"horde":manager.metrics()})
	print("SWEEP ",JSON.stringify(stats))
