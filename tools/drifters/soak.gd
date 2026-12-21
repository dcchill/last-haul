extends Node
## Headless raid exercise. Keep normal scavengers, population rules, weather,
## damage and world events enabled. Never use these numbers for rendered FPS.
const Director := preload("res://scripts/ai/drifters/director.gd")
var failed := false

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	if not OS.is_debug_build() or DisplayServer.get_name()!="headless":
		get_tree().quit(2)
		return
	Profile.save_path = "user://ehis_soak_%s.json"%OS.get_process_id()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--"):
			continue
		var spec := arg.split(",")
		await deploy(spec[0],int(spec[1]) if spec.size()>1 else 0,int(spec[2]) if spec.size()>2 else 8)
	Profile.delete_save()
	print("SOAK failures ",int(failed))
	get_tree().quit(1 if failed else 0)

func deploy(zone: String, count: int, seconds: int) -> void:
	seed(7451)
	Profile.new_profile()
	var raid := Raid.new()
	var c := Raid.roll_conditions(1,[],zone)
	c.merge({"ehis":true,"drifter_seed":89,"drifter_count":count},true)
	raid.setup(c)
	add_child(raid)
	while not raid.started:
		await get_tree().physics_frame
	raid.player.condition.god_mode = true
	var m: Director = raid.drifters
	m.trace = "--trace-phases" in OS.get_cmdline_user_args()
	var p := m.pop
	var total := p.id.size()
	var ids := p.id.duplicate()
	var snapshots := []
	var peak := 0
	var max_events := 0
	var max_pending := 0
	var max_backlog := 0
	var start := Time.get_ticks_msec()
	var ok := p.swarm!=null and total==m.habitat.requested and total>0
	var hz := Engine.physics_ticks_per_second
	for t in seconds*hz:
		if t%(hz*30)==2:
			for event in 80:
				var pos := raid.player.global_position+Vector3.RIGHT*(30 if event%2 else -30)
				m.encounters.emit_at(pos,80,"gunshot",null)
			max_events = maxi(max_events,m.encounters.events.size())
		if t%(hz*10)==0:
			raid.player.camera.fov = 25 if t%(hz*20)==0 else 75
			raid.player._yaw += PI*.73
		await get_tree().physics_frame
		peak = maxi(peak,m.proxies.size())
		max_pending = maxi(max_pending,m.routes.pending.size()+m.routes.active.size())
		max_backlog = maxi(max_backlog,m.backlog)
		if t%hz==0:
			ok = ok and p.id==ids and p.conserved() and m.encounters.events.size()<=p.swarm.cfg.event_limit
			for i in m.proxies:
				if m.proxies[i].uid!=p.id[i]:
					ok = false
			if t%(10*hz)==0:
				snapshots.append([t/hz,OS.get_static_memory_usage(),get_tree().get_node_count(),p.dead,m.proxies.size(),m.backlog,m.routes.pending.size()])
	var stats := m.metrics()
	ok = ok and stats.conserved and m.tick>=seconds*hz and p.swarm.peak_scan<=9*p.swarm.cfg.cell_samples
	var result := {"zone":zone,"count":total,"seconds":seconds,"elapsed_ms":Time.get_ticks_msec()-start,"peak_bodies":peak,"peak_backlog":max_backlog,"peak_pending":max_pending,"peak_events":max_events,"history":snapshots,"horde":stats}
	if m.trace:
		result.phase_us_per_tick = []
		for cost in m.phases:
			result.phase_us_per_tick.append(cost/maxi(1,m.tick))
	raid.queue_free()
	for frame in 3:
		await get_tree().physics_frame
	result.clean = Stimuli.listeners.is_empty() and not is_instance_valid(m)
	result.passed = ok and result.clean
	if not result.passed:
		failed = true
	print("SOAK ",JSON.stringify(result))
