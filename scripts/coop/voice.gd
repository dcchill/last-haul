extends Node
## Microphone capture is opt-in. Only a short live PCM buffer is decoded.
## 40 ms mono frames, 8 kHz logarithmic companding. No disk or transcripts.
const HZ := 8000
const SAMPLES := 320
const RADIO_LIMIT := 1800.0
const PROXIMITY := 35.0
var enabled := false
var automatic := false
var threshold := 0.045
var channel := 0
var near_volume := 1.0
var radio_volume := 0.85
var muted := {}
var testing := false
var capturing := false
var peak := 0.0
var transmitting := false
var _gate := 0.0
var _streams := {}
var _incoming := {}
var _last := {}
var _noise := {}
var _radios := {}
var _level := {}

static func encode(pcm: PackedVector2Array) -> PackedByteArray:
	var bytes := PackedByteArray()
	if pcm.is_empty():
		return bytes
	bytes.resize(SAMPLES)
	for i in SAMPLES:
		var f := pcm[i*pcm.size()/SAMPLES]
		var x := clampf((f.x+f.y)*0.5,-1,1)
		bytes[i] = 128 + roundi(127*signf(x)*log(1.0+255*absf(x))/log(256.0))
	return bytes

static func decode(bytes: PackedByteArray, gain: float, radio: bool, interference: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if bytes.size()!=SAMPLES:
		return out
	out.resize(SAMPLES)
	var low := 0.0
	var high := 0.0
	for i in SAMPLES:
		var y := (bytes[i]-128)/127.0
		var x := signf(y)*(pow(256.0,absf(y))-1.0)/255.0
		if radio:
			low += 0.19*(x-low)
			high += (0.87-interference*0.28)*(x-high)
			x = high-low+randf_range(-0.012,0.012)*interference
		out[i] = Vector2.ONE*clampf(x*gain,-1.0,1.0)
	return out

func _stop() -> void:
	if capturing:
		AudioServer.set_input_device_active(false)
	capturing = false
	transmitting = false
	peak = 0
	_gate = 0

func clear() -> void:
	_stop()
	testing = false
	for stream in _streams.values():
		if is_instance_valid(stream):
			stream.queue_free()
	_streams.clear()
	_incoming.clear()
	_last.clear()
	_noise.clear()
	_radios.clear()
	_level.clear()

func _exit_tree() -> void:
	_stop()

func eligible(slot: String) -> bool:
	if not Coop.world or not Coop.world.actors.has(slot) or not Coop.roster.has(slot):
		return false
	var member: Dictionary = Coop.roster[slot]
	return member.live and (Coop.phase == "bunker" or (Coop.phase == "active" and member.loaded and member.state in ["alive","down"]))

func _process(dt: float) -> void:
	if not (testing or (enabled and eligible(Coop.mine))) or not get_window().has_focus():
		_stop()
		return
	var radio := Input.is_key_pressed(KEY_F10)
	var nearby := Input.is_key_pressed(KEY_F9)
	if Coop.world and Coop.world.scene.player.ui_open and not testing:
		_stop()
		return
	if not testing and not automatic and not radio and not nearby:
		_stop()
		return
	if not capturing:
		if AudioServer.set_input_device_active(true)!=OK:
			enabled = false
			testing = false
			Coop.report("Microphone unavailable")
			return
		capturing = true
		if AudioServer.get_input_frames_available()>0:
			AudioServer.get_input_frames(AudioServer.get_input_frames_available())
		return
	var size := maxi(1,roundi(AudioServer.get_input_mix_rate()*SAMPLES/HZ))
	var available := AudioServer.get_input_frames_available()
	if available<size:
		return
	if available>size*2:
		AudioServer.get_input_frames(available-size)
	var pcm := AudioServer.get_input_frames(size)
	peak = 0
	for frame in pcm:
		peak = maxf(peak,absf(frame.x))
	_gate = 0.22 if peak>threshold else maxf(0,_gate-0.04)
	transmitting = not testing and (nearby or radio or (automatic and _gate>0))
	if transmitting and not pcm.is_empty():
		Coop.request("voice",{"voice":Marshalls.raw_to_base64(encode(pcm)),"radio":radio})

func _signal() -> float:
	if not Coop.world:
		return 0.0
	if not Coop.world.raid:
		return 1.0
	var ui = Coop.world.scene.inventory_ui
	return clampf(ui.svc.gain(),0,1) if ui else 0.0

func settings() -> Dictionary:
	return {"band":channel,"gain":_signal()}

func update(slot: String, msg: Dictionary) -> void:
	if Coop.Manifest.integer(msg.get("band"),0,3) and Coop.Manifest.number(msg.get("gain"),0,1):
		_radios[slot] = int(msg.band)
		_level[slot] = float(msg.gain)

func radio_limit(slot: String, gps := false) -> float:
	if not eligible(slot):
		return 0.0
	var p: Player = Coop.world.actors[slot]
	var level := float(_level.get(slot,0.0))
	for area in p.get_meta("signal_areas",{}).values():
		if not is_instance_valid(area):
			continue
		if area.deny_radio or (gps and (area.deny_gps or area.local_position_only)):
			return 0.0
		level = minf(level,area.radio_factor)
	return level

func connection(sender: String, listener: String, distance: float) -> float:
	if distance>=RADIO_LIMIT or _radios.get(sender,0)!=_radios.get(listener,0):
		return 0.0
	return minf(radio_limit(sender),radio_limit(listener))*(1.0-distance/RADIO_LIMIT)

func receive(slot: String, msg: Dictionary) -> void:
	if not eligible(slot) or not msg.get("voice") is String or msg.voice.length()!=428 or not msg.get("radio") is bool:
		return
	if not Coop.authority():
		if eligible(Coop.mine) and msg.get("from") is String and eligible(msg.from):
			_play(msg)
		return
	var now := Time.get_ticks_msec()
	if now-_last.get(slot,-1000)<28:
		return
	_last[slot] = now
	_incoming[slot] = {"time":now,"voice":msg.voice,"radio":msg.radio}

func _physics_process(_dt: float) -> void:
	if _incoming.is_empty() or not Coop.authority() or not Coop.world:
		return
	update(Coop.mine,settings())
	for slot in _incoming:
		var data: Dictionary = _incoming[slot]
		if eligible(slot) and Time.get_ticks_msec()-data.time<150:
			_route(slot,data)
	_incoming.clear()

func _route(slot: String, data: Dictionary) -> void:
	var p: Player = Coop.world.actors[slot]
	var source := p.eye_pos()
	var radio: bool = data.radio
	if not radio and Coop.world.raid and data.time-_noise.get(slot,-1000)>550:
		_noise[slot] = data.time
		Stimuli.emit(p.global_position,12.0,"voice",p)
	for listener in Coop.world.actors:
		if listener==slot or not eligible(listener):
			continue
		var other: Player = Coop.world.actors[listener]
		var d := source.distance_to(other.eye_pos())
		if d>(RADIO_LIMIT if radio else PROXIMITY):
			continue
		var gain := 1.0
		if radio:
			gain = connection(slot,listener,d)
		var query := PhysicsRayQueryParameters3D.create(source,other.eye_pos(),1|64)
		if not p.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			gain *= 0.72 if radio else 0.24
		if gain < 0.08:
			continue
		var msg := {"op":"voice","from":slot,"radio":radio,"gain":gain,"voice":data.voice,"raid":Coop.raid_id}
		if listener==Coop.mine:
			_play(msg)
		else:
			Coop.send_to(listener,msg,3)

func _play(msg: Dictionary) -> void:
	if muted.get(msg.from,false) or not Coop.Manifest.number(msg.get("gain"),0,1):
		return
	var radio: bool = msg.radio
	if radio and _signal()<=0:
		return
	var key := str(msg.from,radio)
	var node = _streams.get(key)
	if not is_instance_valid(node):
		var gen := AudioStreamGenerator.new()
		gen.mix_rate = HZ
		gen.buffer_length = 0.18
		if radio:
			node = AudioStreamPlayer.new()
			add_child(node)
		else:
			node = AudioStreamPlayer3D.new()
			node.max_distance = PROXIMITY
			Coop.world.actors[msg.from].head.add_child(node)
		node.stream = gen
		node.play()
		_streams[key] = node
	var playback: AudioStreamGeneratorPlayback = node.get_stream_playback()
	if not playback or not playback.can_push_buffer(SAMPLES):
		return
	var bytes := Marshalls.base64_to_raw(msg.voice)
	if bytes.size() == SAMPLES:
		var gain: float = msg.gain*(radio_volume if radio else near_volume)
		playback.push_buffer(decode(bytes,gain,radio,1.0-msg.gain))
