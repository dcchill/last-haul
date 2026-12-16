extends RefCounted
## Time the replication step separately from the rest of the game. Frame
## spacing includes load elsewhere in the process. Samples cover 30 seconds.
var cost := PackedFloat32Array()
var interval := PackedFloat32Array()
var last := 0
var cursor := 0
var slow := 0
var overloaded := false
var overruns := 0

func sample(start: int) -> void:
	var usec := Time.get_ticks_usec()
	var ms := (usec-start)*0.001
	var elapsed := (start-last)*0.001 if last else 0.0
	last = start
	if cost.size()<900:
		cost.append(ms)
		interval.append(elapsed)
	else:
		cost[cursor] = ms
		interval[cursor] = elapsed
	cursor = (cursor+1)%900
	if elapsed>40.0:
		overruns += 1
	slow = clampi(slow+(2 if elapsed>45.0 else -1),0,90)
	overloaded = slow>45 or (overloaded and slow>15)

func percentiles(samples: PackedFloat32Array) -> Array:
	var sorted := samples.duplicate()
	sorted.sort()
	var values := []
	for k in [.50,.95,.99]:
		if not sorted.is_empty():
			values.append(snappedf(sorted[int((sorted.size()-1)*k)],0.001))
	return values

func report() -> Dictionary:
	return {"replication_ms":percentiles(cost),"tick_spacing_ms":percentiles(interval),
		"late_ticks":overruns,"samples":cost.size(),"static_memory":Performance.get_monitor(Performance.MEMORY_STATIC)}
