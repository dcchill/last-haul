extends Node
## Optional timing for a walking player. No pauses, screenshots or fabricated
## steps. The first visible frame is reported separately from frame intervals.
var _raid: Raid
var _rid: RID
var _last := 0
var _first := 0
var _resolution := Vector2.ZERO
var _client := Vector2i.ZERO
var _arguments := OS.get_cmdline_user_args()
var _samples := {}
var _names := {-1:"pavement"}
var _high_water := 0.
var _video := 0.
var _max_actors := 0
var _actors := 0
const Network := preload("city_nav.gd")
var _routes: Network.DistrictRoutes
var _cells: Node
var _longest: Array[Dictionary] = []
var _tick := 0
var _path_us := 0
var _snap_us := 0
var _stream_us := 0
var _frames := 0
var _trip_count := 0
var _snap_count := 0
var _first_sample := 0


class Sample:
	var times := PackedFloat64Array()
	var cpu := 0.
	var gpu := 0.
	var elapsed := 0.
	var physics := 0.
	var calls := 0.
	var visible := 0.
	var late := 0
	var slow := 0

	func add(t: float, render: float, graphics: float, phys: float, draws: int, objects: int) -> void:
		times.append(t)
		elapsed += t
		cpu += render
		gpu += graphics
		physics += phys
		calls += draws
		visible += objects
		if t > 16.6667:
			late += 1
		if t > 33.3334:
			slow += 1

	func summary() -> Dictionary:
		var n := times.size()
		times.sort()
		return {"frames":n,"elapsed_ms":elapsed,"fps":n*1000./elapsed,"mean_ms":elapsed/n,
			"p95_ms":times[ceili(n*.95)-1],"p99_ms":times[ceili(n*.99)-1],"max_ms":times[-1],
			"over_16ms67":late,"over_33ms33":slow,"render_cpu_ms":cpu/n,"gpu_ms":gpu/n,
			"physics_monitor_ms":physics/n,"calls":calls/n,"objects":visible/n}


func begin(session: Raid) -> void:
	_raid = session
	_routes = session.routes as Network.DistrictRoutes
	_routes.recording = true
	_cells = session.find_child("ShopCells",true,false)
	var district: Dictionary = session.zone.get("lots")
	for id: String in district:
		if district[id].index >= 0:
			_names[district[id].index] = id
	# Window managers can trim the client area for panels even off screen.
	# Render to a fixed 1080p viewport and measure its actual output texture.
	get_window().content_scale_size = Vector2i(1920,1080)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	_rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_rid,true)
	RenderingServer.frame_post_draw.connect(_read)


func _read() -> void:
	if _raid.finished:
		return
	var now := Time.get_ticks_usec()
	if _last == 0:
		_client = get_window().size
		_resolution = get_viewport().get_texture().get_size()
		_first = now
		_first_sample = now
		_tick = Engine.get_physics_frames()
		_stream_us = int(_cells.get("work_us")) if _cells else 0
		_last = now
		return
	var t := (now-_last)*.001
	_last = now
	var cpu := RenderingServer.viewport_get_measured_render_time_cpu(_rid)
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(_rid)
	var phys := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.
	var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var objects := int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	_high_water = maxf(_high_water,Performance.get_monitor(Performance.MEMORY_STATIC))
	_video = maxf(_video,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
	_max_actors = maxi(_max_actors,_raid.infected.size())
	if not _raid.infected.is_empty():
		_actors += 1
	# Keep the dozen longest actual present intervals. The engine monitors
	# may lag the interval. Query and paging timers cover work between reads.
	var tick := Engine.get_physics_frames()
	var stream := int(_cells.get("work_us")) if _cells else 0
	_frames += 1
	if t>33.3334 and (_longest.size()<12 or t>float(_longest[-1].ms)):
		var row := {"ms":t,"frame":_frames,"after_ms":(now-_first_sample)*.001,"ticks":tick-_tick,
			"location":_names[_raid.zone.current_building],"position":str(_raid.player.global_position),
			"actors":_raid.infected.size(),"cpu_ms":cpu,"gpu_ms":gpu,"physics_monitor_ms":phys,
			"calls":calls,"path_us":_routes.trip_us-_path_us,"closest_us":_routes.snap_us-_snap_us,
			"paths":_routes.trips-_trip_count,"snaps":_routes.snaps-_snap_count,"stream_us":stream-_stream_us}
		_longest.append(row)
		_longest.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.ms > b.ms)
		if _longest.size()>12:
			_longest.pop_back()
	_tick = tick
	_path_us = _routes.trip_us
	_snap_us = _routes.snap_us
	_trip_count = _routes.trips
	_snap_count = _routes.snaps
	_stream_us = stream
	for key in ["all",_names[_raid.zone.current_building]]:
		if not _samples.has(key):
			_samples[key] = Sample.new()
		_samples[key].add(t,cpu,gpu,phys,calls,objects)


func _exit_tree() -> void:
	if _samples.is_empty():
		return
	var eastern: bool = _raid.get("east_only")
	var record := {"args":Array(_arguments),"first_frame_ms":_first*.001,
		"vsync":DisplayServer.window_get_vsync_mode(),"fps_limit":Engine.max_fps,
		"size":str(_resolution),"window":str(_client),"scale":get_viewport().scaling_3d_scale,
		"platform":OS.get_name(),"cpu":OS.get_processor_name(),"engine":Engine.get_version_info().string,
		"build_type":"debug" if OS.is_debug_build() else "release",
		"renderer":RenderingServer.get_current_rendering_method(),"device":RenderingServer.get_video_adapter_name(),
		"registry":FileAccess.get_sha256("res://data/puas/richmond/east.json" if eastern else "res://data/puas/richmond/stage.json"),
		"nav":FileAccess.get_sha256("res://assets/puas/downtown/baked/east_routes.res" if eastern else "res://assets/puas/downtown/baked/routes.res"),
		"heap_mib":_high_water/1048576.,"video_mib":_video/1048576.,
		"infected_peak":_max_actors,"frames_with_infected":_actors,"timing":{}}
	if _raid.zone is ZoneWoodlands:
		record.registry = FileAccess.get_sha256("res://data/puas/woodlands/district.json")
		record.nav = FileAccess.get_sha256("res://assets/puas/woodlands/routes.res")
	record["slow_intervals"] = _longest
	record["route_work"] = {"path_us":_path_us,"closest_us":_snap_us,
		"trips":_trip_count,"snaps":_snap_count,"largest_trip_us":_routes.worst_trip,
		"largest_trip":_routes.worst_pair}
	for key in _samples:
		record.timing[key] = _samples[key].summary()
	print("CITY measured ", JSON.stringify(record))
