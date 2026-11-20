extends Node
## Procedural sound library. Every cue is synthesized once into an AudioStreamWAV
## (16-bit mono) and cached. Placeholder for a recorded library; the cue names and
## bus routing are the stable interface.

const RATE := 22050
var _cache: Dictionary = {}
var _rng := RandomNumberGenerator.new()
## Node that spatial sounds are parented to (set by the raid).
var world_root: Node = null
var _lowpass_idx := -1

func _ready() -> void:
	_rng.seed = 1337
	_setup_buses()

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

# ------------------------------------------------------------------ playback

func stream(cue: String) -> AudioStreamWAV:
	if not _cache.has(cue):
		_cache[cue] = _build(cue)
	return _cache[cue]

## Spatial one-shot at a world position.
func play_at(cue: String, pos: Vector3, volume_db := 0.0, max_distance := 60.0, pitch_var := 0.06) -> AudioStreamPlayer3D:
	if world_root == null or not is_instance_valid(world_root):
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = stream(cue)
	p.bus = "SFX"
	p.volume_db = volume_db
	p.max_distance = max_distance
	p.unit_size = 6.0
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
	var p := AudioStreamPlayer.new()
	p.stream = stream(cue)
	p.bus = bus
	p.volume_db = volume_db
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
	p.volume_db = volume_db
	p.max_distance = max_distance
	p.unit_size = 4.0
	p.autoplay = true
	return p

func make_loop(cue: String, volume_db := 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream(cue)
	p.bus = "Ambience"
	p.volume_db = volume_db
	p.autoplay = true
	return p

# ------------------------------------------------------------------ synthesis

func _build(cue: String) -> AudioStreamWAV:
	var s: PackedFloat32Array
	var loop := false
	match cue:
		"shot_rifle": s = _gunshot(1.3, 0.22, 2600.0, 70.0, 1.0, 0.9)
		"shot_smg": s = _gunshot(0.45, 0.06, 1500.0, 90.0, 0.55, 0.35)
		"shot_shotgun": s = _gunshot(1.1, 0.3, 1800.0, 55.0, 1.0, 1.0)
		"shot_pistol": s = _gunshot(0.6, 0.1, 3000.0, 110.0, 0.7, 0.5)
		"dry_fire": s = _click(0.05, 4200.0, 0.5)
		"mag_out": s = _mix([_click(0.04, 1800.0, 0.6), _delay(_noise_burst(0.12, 900.0, 0.25), 0.03)])
		"mag_in": s = _mix([_click(0.05, 1400.0, 0.9), _delay(_click(0.03, 3000.0, 0.5), 0.07)])
		"bolt": s = _mix([_click(0.05, 2200.0, 0.8), _delay(_click(0.06, 1600.0, 0.9), 0.16)])
		"pump": s = _mix([_noise_burst(0.1, 1400.0, 0.4), _click(0.05, 1200.0, 0.9), _delay(_click(0.06, 1000.0, 1.0), 0.2), _delay(_noise_burst(0.1, 1200.0, 0.4), 0.18)])
		"shell_in": s = _mix([_click(0.04, 2400.0, 0.6), _delay(_click(0.04, 900.0, 0.7), 0.05)])
		"weapon_raise": s = _noise_burst(0.22, 1600.0, 0.25)
		"step_concrete": s = _footstep(2400.0, 0.06, 0.5)
		"step_grass": s = _footstep(800.0, 0.11, 0.42)
		"step_metal": s = _mix([_footstep(3000.0, 0.05, 0.4), _ring(0.25, [310.0, 740.0, 1220.0], 0.18)])
		"step_wood": s = _mix([_footstep(1300.0, 0.07, 0.5), _ring(0.12, [180.0, 420.0], 0.2)])
		"land": s = _mix([_footstep(900.0, 0.14, 0.8), _thump(0.18, 80.0, 0.6)])
		"impact_concrete": s = _mix([_click(0.03, 5000.0, 0.8), _noise_burst(0.18, 2200.0, 0.5)])
		"impact_metal": s = _mix([_click(0.02, 6000.0, 0.7), _ring(0.4, [1800.0, 2700.0, 4100.0], 0.35)])
		"impact_wood": s = _mix([_click(0.03, 1800.0, 0.8), _noise_burst(0.12, 1200.0, 0.4)])
		"impact_flesh": s = _mix([_thump(0.12, 120.0, 0.9), _noise_burst(0.1, 700.0, 0.5)])
		"impact_armor": s = _mix([_click(0.03, 3800.0, 0.9), _ring(0.25, [900.0, 1600.0], 0.3), _thump(0.1, 90.0, 0.5)])
		"ricochet": s = _sweep(0.35, 4200.0, 1900.0, 0.3, 0.35)
		"hitmarker": s = _ring(0.07, [2800.0], 0.6)
		"hitmarker_head": s = _mix([_ring(0.09, [3300.0], 0.6), _delay(_ring(0.06, [4100.0], 0.4), 0.03)])
		"bullet_crack": s = _mix([_click(0.02, 7000.0, 1.0), _noise_burst(0.08, 5000.0, 0.4)])
		"bullet_whiz": s = _sweep(0.18, 2600.0, 900.0, 0.4, 0.25)
		"stalker_click": s = _clicks(0.9, 7, 2600.0)
		"stalker_hiss": s = _breath(0.9, 2400.0, 0.5)
		"stalker_lunge": s = _mix([_sweep(0.5, 900.0, 2400.0, 0.5, 0.6), _breath(0.5, 3000.0, 0.5)])
		"runner_shriek": s = _scream(1.1, 700.0, 1300.0, 0.7)
		"runner_breath": s = _breath(0.7, 900.0, 0.55)
		"runner_pain": s = _scream(0.4, 500.0, 900.0, 0.6)
		"brute_roar": s = _roar(1.8, 55.0, 0.9)
		"brute_grunt": s = _roar(0.6, 70.0, 0.7)
		"brute_step": s = _thump(0.35, 45.0, 1.0)
		"brute_slam": s = _mix([_thump(0.5, 40.0, 1.0), _noise_burst(0.4, 600.0, 0.7)])
		"infected_death": s = _mix([_roar(0.8, 110.0, 0.5), _breath(0.9, 700.0, 0.4)])
		"swipe": s = _sweep(0.25, 600.0, 2400.0, 0.45, 0.4)
		"door_open": s = _mix([_creak(0.7), _delay(_click(0.04, 900.0, 0.6), 0.02)])
		"door_bash": s = _mix([_thump(0.3, 70.0, 1.0), _noise_burst(0.3, 1500.0, 0.7), _creak(0.5)])
		"rummage": s = _rummage(1.2)
		"zip": s = _sweep(0.3, 1800.0, 3200.0, 0.25, 0.2)
		"pickup": s = _mix([_noise_burst(0.12, 1600.0, 0.3), _click(0.03, 1200.0, 0.4)])
		"bandage": s = _rummage(0.9)
		"inject": s = _mix([_click(0.03, 3600.0, 0.6), _delay(_breath(0.3, 1500.0, 0.3), 0.1)])
		"hurt": s = _mix([_thump(0.18, 110.0, 0.8), _breath(0.25, 600.0, 0.4)])
		"heartbeat": s = _mix([_thump(0.1, 55.0, 1.0), _delay(_thump(0.1, 50.0, 0.7), 0.22)])
		"cough": s = _cough()
		"breath_heavy": s = _breath(1.4, 700.0, 0.35)
		"tinnitus": s = _tone(3.0, 3900.0, 0.18, 2.2)
		"sense_pulse": s = _sweep(0.6, 160.0, 90.0, 0.35, 0.5)
		"ui_click": s = _click(0.03, 2200.0, 0.4)
		"ui_hover": s = _click(0.015, 3200.0, 0.15)
		"ui_error": s = _mix([_tone(0.12, 180.0, 0.35, 0.1), _delay(_tone(0.12, 150.0, 0.35, 0.1), 0.13)])
		"ui_buy": s = _mix([_ring(0.25, [880.0], 0.35), _delay(_ring(0.3, [1320.0], 0.3), 0.08)])
		"ui_place": s = _click(0.04, 1500.0, 0.35)
		"extract_beep": s = _ring(0.18, [1046.0], 0.35)
		"extract_done": s = _mix([_ring(0.3, [784.0], 0.3), _delay(_ring(0.3, [1046.0], 0.3), 0.15), _delay(_ring(0.5, [1568.0], 0.3), 0.3)])
		"radio_static": s = _noise_burst(0.8, 3000.0, 0.25)
		"power_on": s = _mix([_thump(0.4, 50.0, 0.9), _sweep(1.6, 40.0, 120.0, 0.5, 0.8), _delay(_click(0.05, 2000.0, 0.8), 0.05)])
		"relay_click": s = _mix([_click(0.05, 1600.0, 1.0), _ring(0.2, [600.0, 1400.0], 0.2)])
		"wind_loop":
			s = _wind(6.0)
			loop = true
		"hum_loop":
			s = _hum(2.0, 60.0)
			loop = true
		"buzz_loop":
			s = _hum(1.0, 120.0, 0.12)
			loop = true
		"drone_loop":
			s = _drone(8.0)
			loop = true
		_:
			push_warning("Sfx: unknown cue %s" % cue)
			s = _click(0.02, 1000.0, 0.1)
	return _to_wav(s, loop)

func _to_wav(s: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(s.size() * 2)
	for i in s.size():
		var v := int(clampf(s[i], -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = s.size()
	return w

func _n(dur: float) -> int:
	return int(dur * RATE)

func _mix(parts: Array) -> PackedFloat32Array:
	var n := 0
	for p in parts:
		n = max(n, p.size())
	var out := PackedFloat32Array()
	out.resize(n)
	for p in parts:
		for i in p.size():
			out[i] += p[i]
	return out

func _delay(s: PackedFloat32Array, t: float) -> PackedFloat32Array:
	var pad := _n(t)
	var out := PackedFloat32Array()
	out.resize(pad + s.size())
	for i in s.size():
		out[pad + i] = s[i]
	return out

## One-pole lowpass noise burst with exponential decay.
func _noise_burst(dur: float, cutoff: float, amp: float, decay := 6.0) -> PackedFloat32Array:
	var n := _n(dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var a := clampf(cutoff / RATE * 6.28, 0.001, 1.0)
	var y := 0.0
	for i in n:
		var t := float(i) / n
		y += a * (_rng.randf_range(-1, 1) - y)
		out[i] = y * amp * exp(-decay * t) * 2.0
	return out

func _click(dur: float, freq: float, amp: float) -> PackedFloat32Array:
	var n := _n(dur)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env := exp(-t / dur * 7.0)
		out[i] = (sin(TAU * freq * t) * 0.6 + _rng.randf_range(-1, 1) * 0.5) * env * amp
	return out

func _thump(dur: float, freq: float, amp: float) -> PackedFloat32Array:
	var n := _n(dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		var f := freq * (1.6 - 0.6 * t)
		ph += TAU * f / RATE
		out[i] = sin(ph) * exp(-5.0 * t) * amp
	return out

func _ring(dur: float, freqs: Array, amp: float) -> PackedFloat32Array:
	var n := _n(dur)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for k in freqs.size():
			v += sin(TAU * freqs[k] * t) / (k + 1)
		out[i] = v * exp(-t / dur * 5.0) * amp
	return out

func _sweep(dur: float, f0: float, f1: float, amp: float, noise: float) -> PackedFloat32Array:
	var n := _n(dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var y := 0.0
	for i in n:
		var t := float(i) / n
		var f := lerpf(f0, f1, t)
		ph += TAU * f / RATE
		y += 0.2 * (_rng.randf_range(-1, 1) - y)
		var env := sin(PI * t)
		out[i] = (sin(ph) * (1.0 - noise) + y * noise * 2.0) * env * amp
	return out

func _tone(dur: float, freq: float, amp: float, fade: float) -> PackedFloat32Array:
	var n := _n(dur)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env := minf(1.0, t / 0.02) * minf(1.0, (dur - t) / maxf(fade, 0.01))
		out[i] = sin(TAU * freq * t) * env * amp
	return out

func _gunshot(dur: float, tail: float, crack: float, body: float, amp: float, size: float) -> PackedFloat32Array:
	var parts := [
		_click(0.012, crack * 1.5, 0.9 * amp),
		_noise_burst(0.09 + 0.06 * size, crack, 0.9 * amp, 9.0),
		_thump(0.16 + 0.12 * size, body, 0.95 * amp),
		_delay(_noise_burst(dur, 700.0 + 500.0 * (1.0 - size), tail * amp, 4.0), 0.03),
	]
	var s := _mix(parts)
	# Soft saturation for weight.
	for i in s.size():
		s[i] = tanh(s[i] * 1.6) * 0.85
	return s

func _footstep(cutoff: float, dur: float, amp: float) -> PackedFloat32Array:
	return _mix([_noise_burst(dur, cutoff, amp, 9.0), _thump(dur * 0.8, 95.0, amp * 0.6)])

func _clicks(dur: float, count: int, freq: float) -> PackedFloat32Array:
	var parts := []
	var t := 0.0
	for i in count:
		parts.append(_delay(_click(0.018, freq * _rng.randf_range(0.8, 1.2), 0.55), t))
		t += _rng.randf_range(0.04, dur / count * 1.4)
	return _mix(parts)

func _breath(dur: float, cutoff: float, amp: float) -> PackedFloat32Array:
	var n := _n(dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var a := clampf(cutoff / RATE * 6.28, 0.001, 1.0)
	var y := 0.0
	for i in n:
		var t := float(i) / n
		y += a * (_rng.randf_range(-1, 1) - y)
		out[i] = y * amp * 2.5 * pow(sin(PI * t), 1.5)
	return out

func _scream(dur: float, f0: float, f1: float, amp: float) -> PackedFloat32Array:
	var n := _n(dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var ph2 := 0.0
	for i in n:
		var t := float(i) / n
		var f := lerpf(f0, f1, sin(PI * t * 0.8)) * (1.0 + 0.03 * sin(TAU * 31.0 * t * dur))
		ph += TAU * f / RATE
		ph2 += TAU * f * 2.01 / RATE
		var v := sin(ph + 2.2 * sin(ph2)) * 0.7 + _rng.randf_range(-1, 1) * 0.35
		out[i] = tanh(v * 1.5) * amp * pow(sin(PI * t), 0.6)
	return out

func _roar(dur: float, freq: float, amp: float) -> PackedFloat32Array:
	var n := _n(dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var y := 0.0
	for i in n:
		var t := float(i) / n
		var f := freq * (1.0 + 0.25 * sin(PI * t)) * (1.0 + 0.06 * sin(TAU * 7.0 * t * dur))
		ph += TAU * f / RATE
		var saw := fmod(ph / TAU, 1.0) * 2.0 - 1.0
		y += 0.08 * (_rng.randf_range(-1, 1) - y)
		out[i] = tanh((saw * 0.8 + y * 3.0) * 1.8) * amp * pow(sin(PI * t), 0.7) * 0.8
	return out

func _creak(dur: float) -> PackedFloat32Array:
	var n := _n(dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		var f := 220.0 + 90.0 * sin(TAU * 2.3 * t) + 40.0 * sin(TAU * 11.0 * t)
		ph += TAU * f / RATE
		var pulse := 1.0 if fmod(ph, TAU) < 0.9 else 0.0
		out[i] = (pulse - 0.3) * 0.18 * sin(PI * t)
	return out

func _rummage(dur: float) -> PackedFloat32Array:
	var parts := []
	var t := 0.0
	while t < dur:
		parts.append(_delay(_noise_burst(_rng.randf_range(0.05, 0.14), _rng.randf_range(900, 2600), _rng.randf_range(0.15, 0.35)), t))
		t += _rng.randf_range(0.06, 0.16)
	return _mix(parts)

func _cough() -> PackedFloat32Array:
	var parts := []
	var t := 0.0
	for i in 3:
		parts.append(_delay(_mix([_noise_burst(0.16, 1100.0, 0.6, 5.0), _thump(0.12, 140.0, 0.4)]), t))
		t += _rng.randf_range(0.22, 0.32)
	return _mix(parts)

func _wind(dur: float) -> PackedFloat32Array:
	var n := _n(dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	var y2 := 0.0
	for i in n:
		var t := float(i) / n
		y += 0.02 * (_rng.randf_range(-1, 1) - y)
		y2 += 0.004 * (_rng.randf_range(-1, 1) - y2)
		var gust := 0.6 + 0.4 * sin(TAU * t * 2.0) * sin(TAU * t * 3.0 + 1.0)
		out[i] = (y * 3.0 + y2 * 6.0) * gust * 0.5
	# Crossfade the ends so the loop is seamless.
	var xf := _n(0.25)
	for i in xf:
		var k := float(i) / xf
		out[i] = out[i] * k + out[n - xf + i] * (1.0 - k)
	return out

func _hum(dur: float, freq: float, amp := 0.25) -> PackedFloat32Array:
	var n := _n(dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		y += 0.05 * (_rng.randf_range(-1, 1) - y)
		var v := sin(TAU * freq * t) + 0.5 * sin(TAU * freq * 2.0 * t) + 0.3 * sin(TAU * freq * 3.0 * t) + y
		out[i] = v * amp * 0.5
	return out

func _drone(dur: float) -> PackedFloat32Array:
	var n := _n(dur)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var lfo := 0.5 + 0.5 * sin(TAU * t / dur)
		out[i] = (sin(TAU * 55.0 * t) * 0.5 + sin(TAU * 82.5 * t) * 0.3 * lfo + sin(TAU * 110.0 * t) * 0.15) * 0.12
	return out
