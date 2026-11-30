extends Node
## Sound library. Every cue maps to one or more recorded clips (CC0 / CC-BY, see
## assets/audio/CREDITS.md) listed in data/sfx.json, which tools/audio/build_sfx.py
## generates. Each play picks a random variant. The cue names and bus routing are
## the stable interface. New sounds must be downloaded free-to-use recordings added
## through the build tool, not synthesised.

const MANIFEST := "res://data/sfx.json"
## cue -> {"files": [...], "gain_db": float, "loop": bool}
var _cues: Dictionary = {}
## cue -> Array[AudioStream], loaded on first use.
var _cache: Dictionary = {}
var _last: Dictionary = {}
var _rng := RandomNumberGenerator.new()
## Node that spatial sounds are parented to (set by the raid).
var world_root: Node = null
var _lowpass_idx := -1

func _ready() -> void:
	_rng.randomize()
	_load_manifest()
	_setup_buses()

func _load_manifest() -> void:
	var f := FileAccess.open(MANIFEST, FileAccess.READ)
	if f == null:
		push_error("Sfx: missing %s" % MANIFEST)
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		_cues = parsed
	else:
		push_error("Sfx: could not parse %s" % MANIFEST)

func _setup_buses() -> void:
	for bus_name in ["SFX", "UI", "Ambience"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus_name)
			AudioServer.set_bus_send(i, "Master")
	var sfx := AudioServer.get_bus_index("SFX")
	var rev := AudioEffectReverb.new()
	rev.room_size = 0.45
	rev.damping = 0.6
	rev.wet = 0.08
	rev.dry = 1.0
	AudioServer.add_bus_effect(sfx, rev)
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 900.0
	AudioServer.add_bus_effect(sfx, lp)
	_lowpass_idx = AudioServer.get_bus_effect_count(sfx) - 1
	AudioServer.set_bus_effect_enabled(sfx, _lowpass_idx, false)

## Muffles world sound (sensory overload, heavy concussion).
func set_muffled(on: bool) -> void:
	var sfx := AudioServer.get_bus_index("SFX")
	if _lowpass_idx >= 0:
		AudioServer.set_bus_effect_enabled(sfx, _lowpass_idx, on)

func set_volume(bus_name: String, linear: float) -> void:
	var i := AudioServer.get_bus_index(bus_name)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(linear, 0.0001)))

# ------------------------------------------------------------------ library

func has_cue(cue: String) -> bool:
	return _cues.has(cue)

func cue_names() -> Array:
	return _cues.keys()

## All variants of a cue, loaded and cached.
func variants(cue: String) -> Array:
	if not _cache.has(cue):
		var list: Array = []
		if _cues.has(cue):
			var loop := bool(_cues[cue].get("loop", false))
			for path in _cues[cue].files:
				var s := load(path) as AudioStream
				if s == null:
					push_warning("Sfx: could not load %s" % path)
					continue
				if loop:
					_set_loop(s)
				list.append(s)
		else:
			push_warning("Sfx: unknown cue %s" % cue)
		_cache[cue] = list
	return _cache[cue]

## A random variant of the cue, avoiding an immediate repeat. Null if the cue is unknown.
func stream(cue: String) -> AudioStream:
	var list := variants(cue)
	if list.is_empty():
		return null
	var i := _rng.randi_range(0, list.size() - 1)
	if list.size() > 1 and i == _last.get(cue, -1):
		i = (i + 1) % list.size()
	_last[cue] = i
	return list[i]

func gain_db(cue: String) -> float:
	return float(_cues[cue].get("gain_db", 0.0)) if _cues.has(cue) else 0.0

func _set_loop(s: AudioStream) -> void:
	if s is AudioStreamOggVorbis or s is AudioStreamMP3:
		s.loop = true
	elif s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)

# ------------------------------------------------------------------ playback

## Spatial one-shot at a world position.
## How far the listener's ears reach. Set from the local survivor; 1 outside raids.
var hearing := 1.0

func play_at(cue: String, pos: Vector3, volume_db := 0.0, max_distance := 60.0, pitch_var := 0.06) -> AudioStreamPlayer3D:
	if world_root == null or not is_instance_valid(world_root):
		return null
	var s := stream(cue)
	if s == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = "SFX"
	p.volume_db = volume_db + gain_db(cue)
	p.max_distance = max_distance * hearing
	p.unit_size = 6.0 * hearing
	p.attenuation_filter_cutoff_hz = 6000.0
	p.attenuation_filter_db = -18.0
	p.pitch_scale = 1.0 + _rng.randf_range(-pitch_var, pitch_var)
	world_root.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()
	return p

## Non-spatial one-shot (player's own weapon, UI, body).
func play(cue: String, volume_db := 0.0, pitch_var := 0.04, bus := "SFX") -> AudioStreamPlayer:
	var s := stream(cue)
	if s == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = bus
	p.volume_db = volume_db + gain_db(cue)
	p.pitch_scale = 1.0 + _rng.randf_range(-pitch_var, pitch_var)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p

func ui(cue: String, volume_db := -6.0) -> void:
	play(cue, volume_db, 0.02, "UI")

## Looping spatial emitter (generator hum, fluorescent buzz). Caller owns the node.
func make_loop_3d(cue: String, volume_db := 0.0, max_distance := 30.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream(cue)
	p.bus = "Ambience"
	p.volume_db = volume_db + gain_db(cue)
	p.max_distance = max_distance
	p.unit_size = 4.0
	p.autoplay = true
	return p

func make_loop(cue: String, volume_db := 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream(cue)
	p.bus = "Ambience"
	p.volume_db = volume_db + gain_db(cue)
	p.autoplay = true
	return p
