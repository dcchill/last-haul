class_name ThermalWorld
extends Node
## Authoritative environment for one raid: climate, indoor air volumes and heat
## sources, advanced on a fixed step independent of frame rate. Everything else
## reads conditions through sample().

## Emitted once per fixed step, after the world has advanced.
signal ticked(dt: float)

var climate: Dictionary = {}
var state := Climate.State.new()
var volumes: Array[ThermalVolume] = []
var sources: Array[ThermalSource] = []
var sim_time := 0.0
var step_dt := 0.25
var last_tick_usec := 0
## Standing water, as boxes whose top is the water surface.
var water: Array[AABB] = []
## Swimmable water on the map.
var bodies: Array[WaterBody] = []

var _acc := 0.0
var _cells: Dictionary = {}
## Sources by the cells their radius touches, so sampling only checks nearby ones.
var _source_cells: Dictionary = {}
var _cell := 16.0
var _edge := 1.5
var _slices := 4
var _slice := 0
var _max_steps := 8
var _no_cell: Array = []
var _probe := ThermalSample.new()

func _ready() -> void:
	name = "ThermalWorld"

## rooms: [{aabb, kind, building, ruin}] from Zone.thermal_rooms. Test raids run in
## a neutral climate unless their conditions explicitly force one.
func setup(conditions: Dictionary, rooms: Array, neutral := false) -> void:
	step_dt = 1.0 / maxf(1.0, ThermalDB.num("tick_hz", 4.0))
	_cell = maxf(4.0, ThermalDB.num("cell_size_m", 16.0))
	_edge = ThermalDB.num("blend_edge_m", 1.5)
	_slices = maxi(1, int(ThermalDB.num("volume_slices", 4.0)))
	_max_steps = maxi(1, int(ThermalDB.num("max_catchup_steps", 8.0)))
	var use_rolled: bool = not neutral or bool(conditions.get("climate_forced", false))
	var c: Dictionary = conditions.get("climate", {}) if use_rolled else {}
	climate = c.duplicate() if not c.is_empty() else ThermalDB.neutral_climate()
	Climate.sample(climate, 0.0, state)
	_build_volumes(rooms)
	for v in volumes:
		v.settle(state)

func _build_volumes(rooms: Array) -> void:
	var shells: Dictionary = {}
	for r in rooms:
		var box: AABB = r.aabb
		var b: String = r.get("building", "")
		var ruin: bool = r.get("ruin", false)
		var profile := "ruin" if ruin else ThermalDB.room_profile_for(String(r.get("kind", "")))
		add_volume(ThermalVolume.new(box, profile, "%s/%s" % [b, r.get("kind", "room")]))
		if b != "" and not ruin:
			shells[b] = r.get("shell", (shells[b] as AABB).merge(box) if shells.has(b) else box)
	# A shell per building covers corridors, stair cores and atria between rooms.
	for b in shells:
		add_volume(ThermalVolume.new(shells[b], "building", b))
	for key in _cells:
		(_cells[key] as Array).sort_custom(func(x, y): return x.priority < y.priority)

func add_volume(v: ThermalVolume) -> void:
	volumes.append(v)
	var lo := _cell_of(v.aabb.position)
	var hi := _cell_of(v.aabb.end)
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			var k := Vector2i(x, z)
			if not _cells.has(k):
				_cells[k] = []
			_cells[k].append(v)

func _cell_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / _cell), floori(p.z / _cell))

## Links doors so an open door leaks outside air into the rooms it serves.
func link_doors(doors: Array) -> void:
	for d in doors:
		if not (d is Door) or ("weather_seal" in d and not d.weather_seal):
			continue
		var linked: Array = []
		var at: Vector3 = d.doorway_center()
		for v in _cells.get(_cell_of(at), _no_cell):
			if (v as ThermalVolume).aabb.grow(0.6).has_point(at):
				linked.append(v)
				if d.is_open:
					v.open_doors += 1
		if not linked.is_empty():
			d.toggled.connect(_on_door_toggled.bind(linked))

func _on_door_toggled(is_open: bool, linked: Array) -> void:
	for v in linked:
		v.open_doors = maxi(0, v.open_doors + (1 if is_open else -1))

func add_water(box: AABB) -> void:
	water.append(box)

func add_source(s: ThermalSource) -> void:
	if s in sources:
		return
	sources.append(s)
	var at := s.global_position if s.is_inside_tree() else s.position
	s.volume = innermost(at)
	var reach := Vector3(s.radius, 0.0, s.radius)
	var lo := _cell_of(at - reach)
	var hi := _cell_of(at + reach)
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			var k := Vector2i(x, z)
			if not _source_cells.has(k):
				_source_cells[k] = []
			_source_cells[k].append(s)

## Registers a source that isn't in the scene tree yet, using its local position.
func add_source_at(s: ThermalSource) -> void:
	add_source(s)

func remove_source(s: ThermalSource) -> void:
	sources.erase(s)
	for k in _source_cells:
		(_source_cells[k] as Array).erase(s)

## Highest-priority volume containing `p`, or null when outdoors.
func innermost(p: Vector3) -> ThermalVolume:
	var best: ThermalVolume = null
	for v in _cells.get(_cell_of(p), _no_cell):
		if v.weight(p, _edge) > 0.0 and (best == null or v.priority >= best.priority):
			best = v
	return best

## Interpolate visual drift between fixed simulation ticks without
## advancing weather, body temperature or the gameplay clock.
func presentation_seconds() -> float:
	return sim_time + _acc

func _physics_process(dt: float) -> void:
	_acc += dt
	var n := 0
	while _acc >= step_dt and n < _max_steps:
		_acc -= step_dt
		n += 1
		advance(step_dt)
	# After a long hitch, drop the backlog rather than spiralling.
	if n >= _max_steps:
		_acc = 0.0

## One fixed step. Volumes update in rotating slices at their own coarser rate.
func advance(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	sim_time += dt
	Climate.sample(climate, sim_time, state)
	var count := volumes.size()
	for i in count:
		if i % _slices == _slice:
			volumes[i].step(state, dt * _slices)
	_slice = (_slice + 1) % _slices
	ticked.emit(dt)
	last_tick_usec = Time.get_ticks_usec() - t0

## Conditions at a world point, written into `s`. Allocates nothing.
func sample(p: Vector3, s: ThermalSample) -> void:
	var air := state.ambient_c
	if climate.has("lapse"):
		air -= clampf(p.y,0,220)*float(climate.lapse)
	var shelter := 0.0
	var hum := state.humidity
	var inner: ThermalVolume = null
	var inner_w := 0.0
	# Cells are sorted by ascending priority, so inner volumes blend last.
	for v: ThermalVolume in _cells.get(_cell_of(p), _no_cell):
		var w := v.weight(p, _edge)
		if w <= 0.0:
			continue
		air = lerpf(air, v.air_c, w)
		shelter = lerpf(shelter, v.shelter, w)
		hum = lerpf(hum, v.humidity, w)
		if inner == null or v.priority > inner.priority or w >= inner_w:
			inner = v
			inner_w = w
	var src := 0.0
	for so: ThermalSource in _source_cells.get(_cell_of(p), _no_cell):
		src += so.delta_at(p, inner)
	s.air_c = air
	s.ground_c = lerpf(state.ground_c, air, shelter)
	s.wind = state.wind * (1.0 - shelter)
	s.humidity = hum
	s.rain = state.rain * (1.0 - shelter)
	s.snow = state.snow * (1.0 - shelter)
	s.shelter = shelter
	s.source_c = src
	s.volume = inner
	s.immersion = 0.0
	s.water_c = NAN
	for box in water:
		# Sampled about a metre above the feet, so measure depth from there.
		var feet := p.y - 1.0
		if p.x >= box.position.x and p.x <= box.end.x and p.z >= box.position.z and p.z <= box.end.z and feet < box.end.y and feet >= box.position.y - 0.4:
			s.immersion = clampf((box.end.y - feet) / 1.2, 0.0, 1.0)
			s.water_c = maxf(0.5, state.mass_c)
			break
	for w in bodies:
		var foot := Vector3(p.x, p.y - 1.0, p.z)
		var level := w.level_at(foot)
		if not is_nan(level) and level > foot.y:
			s.immersion = maxf(s.immersion, clampf((level - foot.y) / 1.2, 0.0, 1.0))
			s.water_c = maxf(0.5, state.mass_c)

## The best nearby place to warm up or cool down, or Vector3.INF if nothing within
## `radius` beats the current spot by at least `min_gain` degrees.
func find_refuge(from: Vector3, radius: float, want_warm: bool, min_gain: float) -> Vector3:
	sample(from + Vector3.UP, _probe)
	var here := _probe.effective_c()
	var sign_c := 1.0 if want_warm else -1.0
	var best := Vector3.INF
	var best_score := 0.0
	var r2 := radius * radius
	for so in sources:
		if not so.running:
			continue
		var p: Vector3 = so.global_position if so.is_inside_tree() else so.position
		var d2 := p.distance_squared_to(from)
		var gain: float = so.delta_c * sign_c
		if d2 > r2 or gain < min_gain:
			continue
		var score: float = gain - sqrt(d2) * 0.1
		if score > best_score:
			best_score = score
			best = p
	for v in volumes:
		var c: Vector3 = v.aabb.get_center()
		var d2 := Vector2(c.x - from.x, c.z - from.z).length_squared()
		if d2 > r2 or absf(v.aabb.position.y - from.y) > 3.0:
			continue
		var gain: float = (v.air_c - here) * sign_c
		if gain < min_gain:
			continue
		var score: float = gain - sqrt(d2) * 0.1
		if score > best_score:
			best_score = score
			best = Vector3(c.x, v.aabb.position.y + 0.1, c.z)
	return best
