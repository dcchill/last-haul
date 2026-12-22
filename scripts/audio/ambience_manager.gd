extends Node

const TRACKS := {
	"wind": "res://audio/ambience/open_field_wind.wav",
	"forest_wind": "res://audio/ambience/forest_wind_trees.wav",
	"rain": "res://audio/ambience/rain_loop.ogg",
	"machinery": "res://audio/ambience/machinery_loop.mp3",
	"forest": "res://audio/ambience/forest_loop.mp3",
	"interior_hum": "res://audio/ambience/interior_hum.ogg",
	"birds": "res://audio/ambience/birds_loop.ogg",
	"crickets": "res://audio/ambience/crickets_loop.mp3",
	"fire": "res://audio/ambience/fire_loop.ogg",
	"water_drips": "res://audio/ambience/water_drips_loop.mp3",
	"underwater_bubbles": "res://audio/ambience/underwater_bubbles_loop.ogg",
	"fridge_hum": "res://audio/ambience/fridge_hum_loop.ogg",
}
const SILENCE_DB := -80.0
const TRACK_GAINS_DB := {
	"forest_wind": -16.0,
}

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _fade_tween: Tween

func _ready() -> void:
	_ensure_ambience_bus()
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = "Ambience"
		player.volume_db = SILENCE_DB
		add_child(player)
		_players.append(player)

func _ensure_ambience_bus() -> void:
	if AudioServer.get_bus_index("Ambience") >= 0:
		return
	AudioServer.add_bus()
	var bus_index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus_index, "Ambience")
	AudioServer.set_bus_send(bus_index, "Master")

## Regional beds only. Never raise a track above its authored gain or
## compete with a track change. The raid polls at one second intervals.
func trim_area(track: String, offset: float) -> void:
	if _fade_tween and _fade_tween.is_running():
		return
	for player in _players:
		if player.playing and player.get_meta("track_name","") == track:
			var target := float(TRACK_GAINS_DB.get(track,0.))+minf(offset,0.)
			if absf(target-player.volume_db) > .2:
				_fade_tween = create_tween()
				_fade_tween.tween_property(player,"volume_db",target,.85)
			return
	# A fast return across a boundary can request the outgoing track
	# while it is still fading. Restore it once that fade has finished.
	play_ambience(track,2.,offset)

func play_ambience(name: String, fade_time: float = 2.0, offset := 0.) -> void:
	if not TRACKS.has(name):
		push_warning("AmbienceManager: unknown ambience track '%s'" % name)
		return
	var stream := _stream_for_track(name)
	if stream == null:
		return
	var target_volume_db := float(TRACK_GAINS_DB.get(name, 0.0))+minf(offset,0.)
	for player in _players:
		if player.is_playing() and player.get_meta("track_name", "") == name:
			return

	var outgoing: AudioStreamPlayer
	for player in _players:
		if player.is_playing() and (outgoing == null or player.volume_db > outgoing.volume_db):
			outgoing = player

	if _fade_tween != null and _fade_tween.is_running():
		_fade_tween.kill()

	var incoming: AudioStreamPlayer
	if outgoing == _players[0]:
		incoming = _players[1]
	else:
		incoming = _players[0]
	if incoming.is_playing():
		incoming.stop()
	incoming.stream = stream
	incoming.set_meta("track_name", name)
	incoming.volume_db = SILENCE_DB
	incoming.play()

	var duration := maxf(fade_time, 0.0)
	if duration == 0.0:
		incoming.volume_db = target_volume_db
		if outgoing != null:
			outgoing.stop()
		return

	_fade_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if outgoing != null:
		_fade_tween.tween_property(outgoing, "volume_db", SILENCE_DB, duration)
		_fade_tween.parallel().tween_property(incoming, "volume_db", target_volume_db, duration)
		_fade_tween.tween_callback(outgoing.stop)
	else:
		_fade_tween.tween_property(incoming, "volume_db", target_volume_db, duration)

func stop_ambience(fade_time: float = 2.0) -> void:
	if _fade_tween != null and _fade_tween.is_running():
		_fade_tween.kill()
	var playing: Array[AudioStreamPlayer] = []
	for player in _players:
		if player.is_playing():
			playing.append(player)
	if playing.is_empty():
		return

	var duration := maxf(fade_time, 0.0)
	if duration == 0.0:
		_stop_players()
		return

	_fade_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fade_tween.tween_property(playing[0], "volume_db", SILENCE_DB, duration)
	for i in range(1, playing.size()):
		_fade_tween.parallel().tween_property(playing[i], "volume_db", SILENCE_DB, duration)
	_fade_tween.tween_callback(_stop_players)

func _stop_players() -> void:
	for player in _players:
		player.stop()

func _stream_for_track(name: String) -> AudioStream:
	if _streams.has(name):
		return _streams[name] as AudioStream
	var path: String = TRACKS[name]
	if not ResourceLoader.exists(path):
		push_error("AmbienceManager: missing ambience file %s" % path)
		return null
	var stream := load(path) as AudioStream
	if stream == null:
		push_error("AmbienceManager: could not load ambience file %s" % path)
		return null
	_set_loop(stream)
	_streams[name] = stream
	return stream

func _set_loop(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.loop = true
	elif stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
