extends Node
## One receiver per listener. Live FIELD traffic and combat take priority.
## Ambient copies need line of sight and play at most once per site per visit.
const Evidence := preload("res://scripts/lore/evidence.gd")
const Strip := preload("res://scripts/field_os/radio_strip.gd")
const HEAR := 6.0
const RANGE := 10.0

var listener: Player
var stations: Array
var playing_id := ""
var spatial := AudioStreamPlayer3D.new()
var archive := AudioStreamPlayer.new()
var strip := Strip.new()
var _played := {}
var _quiet := 0.0
var _check := 0.0
var _world := false
var _remaining := 0.0
var _raid: Raid

func _ready() -> void:
	_raid = get_parent() as Raid
	spatial.unit_size = 2.5
	spatial.max_distance = RANGE
	add_child(spatial)
	add_child(archive)
	spatial.finished.connect(stop)
	archive.finished.connect(stop)
	var overlay := CanvasLayer.new()
	overlay.layer = 11
	add_child(overlay)
	overlay.add_child(strip)
	strip.hide()
	listener.weapons.fired.connect(func(_w): _combat())
	listener.condition.damaged.connect(func(_amount, _direction, _info): _combat())
	listener.died.connect(stop)
	Game.settings_changed.connect(_volume)
	_volume()
	Evidence.attach(self)

func _volume() -> void:
	var volume := linear_to_db(float(Game.settings.radio_volume))
	spatial.volume_db = volume - 7.0
	archive.volume_db = volume - 4.0

func _combat() -> void:
	stop()
	_quiet = 12.0

func _priority_traffic() -> bool:
	return _raid != null and _raid.radio != null and not _raid.radio.active.is_empty()

func played(site: String) -> bool:
	return _played.has(site)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(listener) or listener.dead or (_raid and _raid.finished):
		stop()
		set_physics_process(false)
		return
	_quiet = maxf(_quiet - delta, 0)
	_check -= delta
	if _priority_traffic():
		stop()
		_quiet = maxf(_quiet, 3)
		return
	if playing_id != "":
		_remaining -= delta
		if _remaining <= 0 or (_world and listener.ui_open) or (not _world and not listener.tablet_active):
			stop()
		elif _world and _check <= 0:
			_check = .12
			if listener.eye_pos().distance_to(spatial.global_position) > RANGE:
				stop()
			else:
				strip.sample(0, Evidence.record(playing_id).body if Game.settings.radio_subtitles else "")
		return
	if _quiet > 0 or _check > 0 or listener.ui_open:
		return
	_check = .33
	for station in stations:
		if not is_instance_valid(station) or _played.has(station.site) or station.has_meta("receiver_fault"):
			continue
		var at: Vector3 = station.to_global(station.speaker)
		if listener.eye_pos().distance_squared_to(at) > HEAR * HEAR:
			continue
		var ray := PhysicsRayQueryParameters3D.create(listener.eye_pos(), at, 1 | (1 << 6))
		var hit := listener.get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and not station.is_ancestor_of(hit.collider):
			continue
		for id: String in station.radio_ids:
			var row := Evidence.record(id)
			# Internal and restricted recordings require deliberate playback.
			# A copied archival loop stays silent on later deployments.
			if row.mode == "archive" and id in Profile.tablet.evidence:
				continue
			if row.visibility != "public" or row.tier > 0 or not Evidence.voiced(id):
				continue
			_played[station.site] = true
			spatial.global_position = at
			_start(row, true)
			return

func replay(id: String) -> void:
	if _priority_traffic() or not listener.tablet_active or listener.dead:
		return
	_start(Evidence.record(id), false)

func _start(row: Dictionary, in_world: bool) -> void:
	stop()
	playing_id = row.id
	_world = in_world
	var stream: AudioStream
	if Evidence.voiced(row.id):
		stream = load(Evidence.AUDIO % row.id)
	# Audio finishes on the mixer clock, independent of the rendering rate.
	_remaining = INF if stream else maxf(4.0, row.body.length() / 14.0)
	if in_world:
		var channel := "LOCAL" if row.mode == "current" else "ARCHIVE"
		strip.reset({"name": row.source, "channel": channel + "   " + row.date, "strength": .8, "no_meter": true})
		strip.sample(0, row.body if Game.settings.radio_subtitles else "")
		strip.show()
		spatial.stream = stream
		if stream:
			spatial.play()
	else:
		archive.stream = stream
		if stream:
			archive.play()

func stop() -> void:
	if playing_id == "":
		return
	archive.stop()
	spatial.stop()
	strip.hide()
	playing_id = ""
	_quiet = 25.0

func _exit_tree() -> void:
	stop()
