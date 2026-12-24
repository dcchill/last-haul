extends Stalker
## Opt-in instrumentation for the four Orchard Court patrols. Timers include
## nested calls. All movement, sensing, routing and poses run in the base actor.
var _samples := {}
var _group := ""


static func measure(raid: Raid, origin: Vector3, goal: Vector3, group: String) -> Infected:
	# Mirror Raid.spawn_infected with just the timed subtype. The actual
	# encounter and ordinary patrol walks always use the shared spawner.
	var e := new()
	e.raid_ref = raid
	e.name = "Stalker_%d" % raid.infected.size()
	e._group = group
	e.patrol = [goal,origin]
	e.position = origin + Vector3.UP*.1
	e.rotation.y = raid.rng.randf_range(0,TAU)
	raid.add_child(e)
	raid.infected.append(e)
	return e


func _sample(key: String, start: int) -> void:
	var duration := Time.get_ticks_usec()-start
	var values: PackedInt64Array = _samples.get_or_add(key,PackedInt64Array())
	values.append(duration)


func _physics_process(dt: float) -> void:
	var start := Time.get_ticks_usec()
	super(dt)
	_sample("physics",start)


func _perceive(dt: float) -> void:
	var start := Time.get_ticks_usec()
	super(dt)
	_sample("perception",start)


func _think(dt: float) -> void:
	var start := Time.get_ticks_usec()
	super(dt)
	_sample("behaviour",start)


func _repath(goal: Vector3) -> void:
	var start := Time.get_ticks_usec()
	super(goal)
	_sample("route",start)


func _animate(dt: float) -> void:
	var start := Time.get_ticks_usec()
	super(dt)
	_sample("pose",start)


func thermal_update(world: ThermalWorld, s: ThermalSample, dt: float) -> void:
	var start := Time.get_ticks_usec()
	super(world,s,dt)
	_sample("thermal",start)


func report() -> void:
	var rows := {}
	for key: String in _samples:
		var values: PackedInt64Array = _samples[key]
		var total := 0
		for cost in values:
			total += cost
		values.sort()
		var n := values.size()
		rows[key] = [n,total,values[n/2],values[ceili(.95*n)-1],values[n-1]]
	print("CITY actor ",_group," calls_total_median_p95_max_us=",JSON.stringify(rows))
