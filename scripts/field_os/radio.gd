extends Node
## One receiver per listener. No AI contacts, timers or global sender registry.
signal started(id: String)
signal ended(id: String, interrupted: bool)

const Overlay := preload("res://scripts/field_os/radio_strip.gd")
const START := preload("res://assets/audio/field/open.wav")
const END := preload("res://assets/audio/field/close.wav")
enum Phase { SILENT, INCOMING, VOICE, TAIL }

var catalogue: Dictionary
var active := {}
var pending: Array[Dictionary] = []
var phase := Phase.SILENT
var listener: Node3D
var player := AudioStreamPlayer.new()
var strip := Overlay.new()
var _bus: String
var _low := AudioEffectLowPassFilter.new()
var _high := AudioEffectHighPassFilter.new()
var _meter: AudioEffectSpectrumAnalyzerInstance
var _events := {}
var _senders := {}
var _sample := 0.0

func _ready() -> void:
	catalogue = JSON.parse_string(FileAccess.get_file_as_string("res://data/radio.json"))
	_bus = "FIELD RX %s" % get_instance_id()
	var idx := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(idx, _bus)
	AudioServer.set_bus_send(idx, "Master")
	AudioServer.add_bus_effect(idx, _high)
	AudioServer.add_bus_effect(idx, _low)
	var spectrum := AudioEffectSpectrumAnalyzer.new()
	spectrum.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_1024
	AudioServer.add_bus_effect(idx, spectrum)
	_meter = AudioServer.get_bus_effect_instance(idx, 2)
	player.bus = _bus
	add_child(player)
	player.finished.connect(_advance)
	var layer := CanvasLayer.new()
	layer.layer = 11
	add_child(layer)
	layer.add_child(strip)
	strip.hide()
	set_process(false)
	Game.settings_changed.connect(_volume)
	_volume()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		strip.hide()

func _volume() -> void:
	Sfx.set_volume(_bus, Game.settings.radio_volume)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(_bus), Game.settings.radio_volume <= 0)

func _exit_tree() -> void:
	player.stop()
	var idx := AudioServer.get_bus_index(_bus)
	if idx > 0:
		AudioServer.remove_bus(idx)

func _valid(packet: Dictionary) -> bool:
	var source: Node = packet.owner.get_ref()
	if not is_instance_valid(source) or not source.is_inside_tree() or source.is_queued_for_deletion():
		return false
	if packet.has("range"):
		if not source is Node3D or not is_instance_valid(listener):
			return false
		var ratio: float = source.global_position.distance_to(listener.global_position) / maxf(.01, packet.range)
		if ratio > 1.0:
			return false
		packet.strength = packet.quality * (1.0 - .45*ratio)
	return true

func request(id: String, source: Node) -> bool:
	if not is_instance_valid(source) or not catalogue.events.has(id):
		return false
	var event: Dictionary = catalogue.events[id]
	if not catalogue.senders.has(event.get("sender","")):
		return false
	var packet: Dictionary = catalogue.senders[event.sender].duplicate()
	packet.merge(event, true)
	packet.merge({"priority":0,"profile":"standard","quality":1.0,"channel":"","text":"","name":"UNKNOWN"})
	packet.id = id
	packet.owner = weakref(source)
	packet.strength = packet.quality
	if not _valid(packet) or not catalogue.profiles.has(packet.profile):
		return false
	if not ResourceLoader.exists(packet.get("audio",""),"AudioStream"):
		return false
	var now := Time.get_ticks_msec() * .001
	if now < _events.get(id,0) or active.get("id","") == id:
		return false
	for queued in pending:
		if queued.id == id:
			return false
	var urgent: bool = packet.get("interrupt",false)
	if not urgent and now < _senders.get(packet.sender,0):
		return false
	packet.stream = load(packet.audio) as AudioStream
	if not packet.stream:
		return false
	return _enqueue(packet, now, urgent)

# Short decoded traffic belongs to the existing receiver. A burst has no
# spoken track, so keep the copy readable even with voice subtitles off.
func burst(id: String, source: Node, sender: String, words: String, gain: float) -> bool:
	if gain <= 0 or words.is_empty() or not is_instance_valid(source):
		return false
	var packet := {"id": id, "owner": weakref(source), "name": sender, "sender": "packet",
		"channel": "FIELD DATA", "strength": minf(.9,gain), "profile": "weak", "no_meter": true,
		"text": words, "priority": 5, "ttl": 8.0, "hold": clampf(words.length()/14.0,5,14)}
	return _enqueue(packet, Time.get_ticks_msec()*.001, false)

func _enqueue(packet: Dictionary, now: float, urgent: bool) -> bool:
	packet.expiry = now + float(packet.get("ttl",12.0))
	# Text remains in the inbox. Don't make an approaching patrol wait
	# behind it to warn the player, even on a normal priority channel.
	if (urgent or active.has("hold")) and not active.is_empty() and packet.priority > active.priority and active.get("interruptible",true):
		_stop(true)
	if active.is_empty():
		_begin(packet)
	else:
		pending.append(packet)
		pending.sort_custom(func(a,b): return a.priority > b.priority)
	return true

func _begin(packet: Dictionary) -> void:
	active = packet
	var now := Time.get_ticks_msec() * .001
	_events[packet.id] = now + float(packet.get("cooldown",1))
	_senders[packet.sender] = now + float(packet.get("spacing",1))
	var fx: Dictionary = catalogue.profiles[packet.profile]
	_low.cutoff_hz = fx.high
	_high.cutoff_hz = fx.low
	strip.reset(packet)
	set_process(true)
	_play(Phase.INCOMING, START)
	started.emit(packet.id)

func _play(next_phase: int, stream: AudioStream, pitch := 1.0) -> void:
	phase = next_phase
	player.stream = stream
	player.pitch_scale = pitch
	player.play()
	_sample = 0.0

func _advance() -> void:
	match phase:
		Phase.INCOMING:
			if active.has("hold"):
				phase = Phase.VOICE
				_sample = 0
			else:
				_play(Phase.VOICE, active.stream, catalogue.profiles[active.profile].pitch)
		Phase.VOICE:
			_play(Phase.TAIL, END)
		Phase.TAIL:
			_stop(false)
			_next()

func cancel(source: Node) -> void:
	pending = pending.filter(func(p): return p.owner.get_ref() != source)
	if not active.is_empty() and active.owner.get_ref() == source:
		_stop(true)
		_next()

func _stop(interrupted: bool) -> void:
	var id: String = active.id
	player.stop()
	player.stream = null
	strip.hide()
	strip.reset({})
	active = {}
	phase = Phase.SILENT
	set_process(false)
	ended.emit(id, interrupted)

func _next() -> void:
	while not pending.is_empty() and active.is_empty():
		var packet: Dictionary = pending.pop_front()
		var now := Time.get_ticks_msec()*.001
		# An urgent call can overtake an older remark from the same sender.
		# Never resume stale chatter inside that call's quiet period.
		if not packet.get("interrupt",false) and now < _senders.get(packet.sender,0):
			continue
		if packet.expiry >= now and _valid(packet):
			_begin(packet)

func _process(dt: float) -> void:
	if active.is_empty():
		return
	if not _valid(active):
		_stop(true)
		_next()
		return
	_sample -= dt
	var blocked: bool = listener is Player and (listener.ui_open or listener.dead)
	strip.visible = not blocked and phase != Phase.INCOMING
	if phase == Phase.VOICE and active.has("hold"):
		active.hold -= dt
		strip.sample(0, tr(active.text))
		if active.hold <= 0:
			_advance()
		return
	if _sample > 0 or not strip.visible:
		return
	_sample = .08 if Game.settings.ui_reduce_motion else .033
	var amplitude := 0.0
	if _meter and phase == Phase.VOICE:
		var bands := _meter.get_magnitude_for_frequency_range(220,4200,AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_MAX)
		amplitude = clampf(sqrt(bands.length()*4.5),0,1)
	var t := player.get_playback_position()
	var caption := ""
	if phase == Phase.VOICE and Game.settings.radio_subtitles:
		if t >= active.get("subtitle_start",0) and t < active.get("subtitle_end",INF):
			caption = tr(active.text)
	strip.sample(amplitude,caption)

func status() -> String:
	return "%s  %s  +%d" % [Phase.keys()[phase],active.get("id",""),pending.size()]
