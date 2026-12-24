extends RefCounted
## A bounded one-second median rejects isolated streaming stalls. Require
## consecutive valid windows for either direction. Only ray count may change.
var rays: int
var ceiling: int
var floor_rays: int
var budget: float
var samples: Array[float] = []
var valid := 0
var elapsed := 0.
var pressure := 0
var recovery := 0
var cooldown := 0
var median_ms := NAN
var transitions := 0

func _init(max_rays: int, min_rays: int, fps: int) -> void:
	ceiling = max_rays
	rays = max_rays
	floor_rays = mini(max_rays,min_rays)
	budget = 1000./fps

func interrupt() -> void:
	samples.clear()
	elapsed = 0.
	valid = 0
	pressure = 0
	recovery = 0
	median_ms = NAN

func sample(dt: float, gpu_ms: float, render_cpu_ms: float) -> bool:
	if dt<=0. or dt>.25 or not is_finite(dt):
		interrupt()
		return false
	elapsed += dt
	if samples.size()<512:
		# Missing GPU timestamps or a frame dominated by CPU work cannot
		# establish pressure or headroom. Use real elapsed time, not sim delta.
		if is_finite(gpu_ms) and gpu_ms>0. and is_finite(render_cpu_ms) and render_cpu_ms>0. \
				and (gpu_ms<budget or (gpu_ms>render_cpu_ms and gpu_ms>=dt*750.)):
			samples.append(gpu_ms)
			valid += 1
		else:
			samples.append(INF)
	if elapsed<1.:
		return false
	if valid<5 or valid<samples.size()*.8:
		interrupt()
		return false
	samples.sort()
	median_ms = samples[valid/2]
	samples.clear()
	valid = 0
	elapsed = 0.
	cooldown = maxi(0,cooldown-1)
	pressure = pressure+1 if median_ms>budget*1.05 else 0
	recovery = recovery+1 if median_ms<budget*.82 else 0
	if cooldown>0:
		return false
	if pressure>=5 and rays>floor_rays:
		rays = maxi(floor_rays,rays>>1)
	elif recovery>=15 and rays<ceiling:
		rays = mini(ceiling,rays<<1)
	else:
		return false
	transitions += 1
	cooldown = 12
	pressure = 0
	recovery = 0
	return true
