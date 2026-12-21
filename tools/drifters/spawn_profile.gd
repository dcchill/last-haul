extends Node
## Exercise the real console, including the first unpaused frame and LOD backlog.
func _ready() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var count := int(args[0]) if args.size() and args[0].is_valid_int() else 100
	var headless := DisplayServer.get_name()=="headless"
	if not headless:
		get_window().mode = Window.MODE_WINDOWED
		get_window().size = Vector2i(1920,1080)
		get_window().position = Vector2i(-5000,-5000)
		Game.settings.merge(Graphics.PRESETS.High,true)
		Game.settings.merge({"fps_limit":0,"fps_background":0,"vsync":false,"upscaler":0,"psx":false,"blocky_upscale":false},true)
		Graphics.apply(get_tree())
		ScreenFx.apply()
		Engine.max_fps = 0
	Profile.save_path = "user://spawn_test_%d.json"%OS.get_process_id()
	Profile.new_profile()
	seed(7451)
	var raid := Raid.new()
	var c := Raid.roll_conditions(1,[],"perimeter")
	c.merge({"time":"day","weather":"clear","climate_forced":true,"drifter_seed":89},true)
	raid.setup(c)
	add_child(raid)
	while not raid.started:
		await get_tree().physics_frame
	Game.raid = raid
	var console := DevConsole.new()
	add_child(console)
	raid.player.global_position = raid.zone.landmarks.ai_field+Vector3.UP*.1
	raid.player.set_process_unhandled_input(false)
	raid.player._yaw = 0
	raid.player._pitch = -.08
	raid.player.condition.god_mode = true
	var m = raid.drifters
	var frame := get_tree().physics_frame if headless else RenderingServer.frame_post_draw
	for n in 90:
		await frame
	var original: int = m.pop.id.size()
	var samples := PackedFloat64Array()
	var last := Time.get_ticks_usec()
	for n in 60:
		await frame
		var now := Time.get_ticks_usec()
		samples.append((now-last)*.001)
		last = now
	samples.sort()
	print("SPAWN before p95 ms ",samples[56]," population ",original," lod ",m._lod_counts)
	samples.clear()
	var reports := []
	m.debug_horde_finished.connect(func(placed: int, requested: int): reports.append([placed,requested]))
	console.set_open(true)
	print("SPAWN open ms ",(Time.get_ticks_usec()-last)*.001)
	var start := Time.get_ticks_usec()
	var msg := console.run("horde %d"%count)
	print("SPAWN command ms ",(Time.get_ticks_usec()-start)*.001," ",msg)
	var ok: bool = m.pop.id.size()==original and get_tree().paused and reports.is_empty()
	var close := Time.get_ticks_usec()
	console.set_open(false)
	print("SPAWN close ms ",(Time.get_ticks_usec()-close)*.001)
	var settled := 0
	var ready_ms := -1.0
	var slowest := 0.0
	var peak_info := []
	m.trace = true
	var tick: int = m.tick
	var previous := 0
	var max_batch := 0
	for n in maxi(2400,count*8):
		await frame
		var now := Time.get_ticks_usec()
		var dt := (now-last)*.001
		last = now
		samples.append(dt)
		var added: int = m.pop.id.size()-original
		max_batch = maxi(max_batch,added-previous)
		previous = added
		ok = ok and m.pop.sealed
		if dt>slowest:
			slowest = dt
			peak_info = [n,added,m.backlog,m.tick-tick,m.phases.duplicate()]
		tick = m.tick
		m.phases.fill(0)
		if n%60==0:
			print("SPAWN frame ",n," ms ",dt," added ",added," backlog ",m.backlog," lod ",m._lod_counts," cpu us ",roundi(m.smoothed))
		if not reports.is_empty() and added<count:
			break
		if added==count and m.backlog==0:
			if ready_ms<0:
				ready_ms = (now-start)*.001
			settled += 1
			if settled>=120:
				break
		else:
			settled = 0
	var tail := samples.slice(maxi(0,samples.size()-120))
	tail.sort()
	samples.sort()
	print("SPAWN ready ms ",ready_ms," p95 ",samples[floori(.95*samples.size())]," peak ",slowest," info ",peak_info," tail p95 ",tail[floori(.95*tail.size())])
	print("SPAWN draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	if not headless:
		for arg in args:
			if arg.begins_with("--capture="):
				get_viewport().get_texture().get_image().save_jpg(arg.trim_prefix("--capture="),.95)
	ok = ok and settled>=120 and reports==[[count,count]] and max_batch<=int(m.cfg.promotions) and m.pop.conserved()
	print("SPAWN result ",ok," batches up to ",max_batch," completion ",reports)
	if "--chase" in args and ok:
		ok = await chase(raid,m,original,count,frame)
	if "--combat" in args and ok:
		ok = await combat(raid,m,original,frame,args)
	Game.raid = null
	raid.queue_free()
	for i in 3:
		await get_tree().physics_frame
	Profile.delete_save()
	get_tree().quit(0 if ok else 1)

## A second stress case keeps every spawn position and lets the crowd
## close the gap under its own steering, without a forced LOD refresh.
func chase(raid: Raid, m: Node, original: int, count: int, frame: Signal) -> bool:
	var first: int = m.tick
	var next_sound := first
	var samples := PackedFloat64Array()
	var last := Time.get_ticks_usec()
	var start := last
	var entered := false
	while m.tick-first<2100:
		if m.tick>=next_sound:
			Stimuli.emit(raid.player.global_position,110,"gunshot",raid.player)
			next_sound = m.tick+120
			print("CHASE tick ",m.tick-first," lod ",m._lod_counts," backlog ",m.backlog," attacks ",m.encounters.active.size()," cpu us ",roundi(m.smoothed))
		await frame
		var now := Time.get_ticks_usec()
		samples.append((now-last)*.001)
		last = now
		entered = entered or m.packed
		if now-start>100000000:
			break
	samples.sort()
	var ok: bool = entered and m.tick-first>=2100 and m.pop.conserved() and m.pop.id.size()==original+count
	print("CHASE result ",ok," frames ",samples.size()," p50 ",samples[samples.size()/2]," p95 ",samples[floori(samples.size()*.95)]," worst ",samples[-1])
	return ok

## Surround the player with the live additions on the same open field. Allow
## normal attacks, movement and targeting. Exclude fixture setup from timing.
func combat(raid: Raid, m: Node, original: int, frame: Signal, args: PackedStringArray) -> bool:
	var p = m.pop
	var player := raid.player
	var center := player.global_position
	var added: int = p.id.size()-original
	for n in added:
		var i := n+original
		if not p.group[i]:
			continue
		var offset := Vector3.RIGHT.rotated(Vector3.UP,n*2.399963)*sqrt(1.05+n*.29)
		p.pos[i] = center+offset
		p.heading[i] = atan2(-offset.x,-offset.z)
		p.vel[i] = Vector3.ZERO
		if m.proxies.has(i):
			var body = m.proxies[i]
			body.global_position = p.pos[i]
			body.destination = p.pos[i]
			body.remaining = 0.0
			body._facing = p.heading[i]
			body.reset_physics_interpolation()
		if p.swarm:
			p.swarm.observe(p,i,center,1.0,player.get_instance_id())
	p.reindex()
	for g in p.groups.values():
		if g.center.distance_to(center)<15:
			p.signal_at(g,center,1.0,player.get_instance_id())
			g.reaction = p.now-1
	m._refresh_lod(true)
	var first: int = m.tick
	while m.tick-first<45:
		await frame
	print("COMBAT start ",added," lod ",m._lod_counts)
	var samples := PackedFloat64Array()
	var peak_attacks := 0
	var peak_grips := 0
	var contacts := 0
	var prev: int = m.tick
	first = prev
	m.phases.fill(0)
	var last := Time.get_ticks_usec()
	var start := last
	while m.tick-first<600:
		await frame
		var now := Time.get_ticks_usec()
		samples.append((now-last)*.001)
		last = now
		peak_attacks = maxi(peak_attacks,m.encounters.active.size())
		peak_grips = maxi(peak_grips,m.encounters.grips.size())
		if not m.encounters.active.is_empty():
			contacts += m.tick-prev
		if (m.tick-first)/120>(prev-first)/120:
			print("COMBAT ticks ",m.tick-first," frames ",samples.size()," elapsed ms ",(now-start)*.001," lod ",m._lod_counts," attacks ",m.encounters.active.size()," cpu us ",roundi(m.smoothed))
		prev = m.tick
		if now-start>90000000:
			break
	samples.sort()
	var ticks: int = m.tick-first
	var phases := []
	for us in m.phases:
		phases.append(roundi(us/ticks))
	print("COMBAT p50 ",samples[samples.size()/2]," p95 ",samples[floori(samples.size()*.95)]," worst ",samples[-1]," phases us ",phases," peak attacks ",peak_attacks," grips ",peak_grips," attacking ticks ",contacts," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	if DisplayServer.get_name()!="headless":
		for arg in args:
			if arg.begins_with("--capture="):
				get_viewport().get_texture().get_image().save_jpg(arg.trim_prefix("--capture=").get_basename()+"_combat.jpg",.95)
	var ok: bool = ticks>=600 and contacts>0 and p.conserved() and p.id.size()==original+added
	print("COMBAT result ",ok)
	return ok
